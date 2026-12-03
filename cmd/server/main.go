package main

import (
	"context"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"runtime"
	"syscall"
	"time"

	"7th-sense-server/docs/api"
	"7th-sense-server/internal/cert"
	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/collector"
	"7th-sense-server/internal/config"
	"7th-sense-server/internal/db"
	"7th-sense-server/internal/handler"
	"7th-sense-server/internal/live"
	"7th-sense-server/internal/logger"
	"7th-sense-server/internal/middleware"
	"7th-sense-server/internal/plc"
	"7th-sense-server/internal/repository"
	"7th-sense-server/internal/routes"
	"7th-sense-server/internal/service"
)

// @title                       7th Sense API
// @version                     1.0
// @description                 REST API of the 7th Sense CNC monitoring platform. Every response is a JSON envelope {statusCode, success, message, data}.
// @description                 Log in with POST /v1/auth/login: the server sets the HttpOnly session cookie ts_session, which every other call sends.
// @BasePath                    /api
// @securityDefinitions.apikey  cookieAuth
// @in                          header
// @name                        Cookie
// @description                 Session cookie ts_session set by POST /v1/auth/login (OpenAPI 3: in cookie).
func main() {
	logger.Init()
	if err := run(); err != nil {
		slog.Error("server exited with error", "error", err)
		os.Exit(1)
	}
}

// run starts the server and blocks until Ctrl+C / SIGTERM or a fatal error.
// It returns instead of exiting so every defer (like closing the database) runs.
func run() error {
	appConfig := config.Load()

	// The OPC UA client certificate the CNC DLL presents to Siemens controllers: kept across
	// restarts (the NCU trusts this exact certificate), created when missing.
	if _, err := cert.EnsureCertificates(appConfig.CNC.CertDir); err != nil {
		slog.Warn("client certificate unavailable: Siemens connections that need it will fail", "error", err)
	}
	// What each machine's PLC reader is doing, written by the PLC workers and read by the
	// diagnostics; nil when PLC reading is off.
	var plcBoard *plc.StatusBoard
	if appConfig.CNC.PLC.Enabled {
		plcBoard = plc.NewStatusBoard()
	}
	// The CNC DLL, loaded once: the collectors and the PLC node test go through it. A nil driver
	// must stay a nil interface for the service, which then answers that it cannot test.
	cncDriver := collector.LoadCNCDriver(appConfig.CNC)
	var variableSubscriber cnc.VariableSubscriber
	if cncDriver != nil {
		variableSubscriber = cncDriver
	}

	// ctx is cancelled on Ctrl+C / SIGTERM.
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	dbPool, err := db.Connect(ctx, appConfig.DB)
	if err != nil {
		return fmt.Errorf("connect database: %w", err)
	}
	defer dbPool.Close()
	slog.Info("connected to database", "name", appConfig.DB.Name, "maxConns", appConfig.DB.MaxConns)

	categoryRepository := repository.NewCategoryRepository(dbPool)
	brandRepository := repository.NewBrandRepository(dbPool)
	productRepository := repository.NewProductRepository(dbPool)
	controllerRepository := repository.NewControllerRepository(dbPool)
	machineRepository := repository.NewMachineRepository(dbPool)
	telemetryRepository := repository.NewMachineTelemetryRepository(dbPool)
	// Organization: each service checks its parent with the service above it
	userCountryService := service.NewUserCountryService(repository.NewUserCountryRepository(dbPool))
	userStateService := service.NewUserStateService(repository.NewUserStateRepository(dbPool), userCountryService)
	userCityService := service.NewUserCityService(repository.NewUserCityRepository(dbPool), userStateService)
	branchService := service.NewBranchService(repository.NewBranchRepository(dbPool), userCityService)
	userLocationService := service.NewUserLocationService(repository.NewUserLocationRepository(dbPool), branchService)
	userShopService := service.NewUserShopService(repository.NewUserShopRepository(dbPool), userLocationService)
	userLineService := service.NewUserLineService(repository.NewUserLineRepository(dbPool), userShopService)
	userCellService := service.NewUserCellService(repository.NewUserCellRepository(dbPool), userLineService)
	userSupervisorService := service.NewUserSupervisorService(repository.NewUserSupervisorRepository(dbPool), userCellService)
	authService := service.NewAuthService(dbPool, appConfig.Session)
	sessionService := service.NewSessionService(dbPool, appConfig.Session)
	brandService := service.NewBrandService(brandRepository)
	productService := service.NewProductService(productRepository)
	// Machine catalog: Brand → Controller → Model
	controllerService := service.NewControllerService(controllerRepository, brandService)
	machineModelService := service.NewMachineModelService(repository.NewMachineModelRepository(dbPool), controllerService)
	// Machine accuracies: one list for every customer (machine and part process accuracy)
	machineAccuracyService := service.NewMachineAccuracyService(repository.NewMachineAccuracyRepository(dbPool))
	// A machine checks its customer, brand, controller, model, its place in the customer's organization and its accuracy
	machineService := service.NewMachineService(machineRepository, repository.NewUserRepository(dbPool),
		machineModelService, brandService, controllerService, machineAccuracyService)
	telemetryService := service.NewMachineTelemetryService(dbPool, telemetryRepository)
	healthService := service.NewHealthService(machineService, telemetryService)
	// Cycles are written by the CNC collector and read through the API with machine access
	cycleService := service.NewMachineCycleService(repository.NewMachineCycleRepository(dbPool), machineService)
	roleService := service.NewRoleService(repository.NewRoleRepository(dbPool))
	clienteleService := service.NewClienteleService(repository.NewClienteleRepository(dbPool), repository.NewUserRepository(dbPool))
	// A part checks its customer, clientele and applicable machines; drawings are files under UPLOAD_DIR
	partService := service.NewPartService(dbPool, repository.NewUserRepository(dbPool), machineService, clienteleService,
		repository.NewPartDrawingStorage(filepath.Join(appConfig.UploadDir, "part-drawings")), machineAccuracyService)
	var apiDocs http.Handler
	if appConfig.APIDocs {
		apiDocs = apidocs.Handler()
		slog.Info("API docs at /api-docs/")
	}
	userService := service.NewUserService(dbPool, branchService, roleService, machineService)
	// Operator tasks: the maintenance task list and which tasks apply to a customer's machine model
	maintenanceTaskService := service.NewMaintenanceTaskService(repository.NewMaintenanceTaskRepository(dbPool))
	operatorTaskService := service.NewOperatorTaskService(repository.NewOperatorTaskRepository(dbPool),
		repository.NewUserRepository(dbPool), machineModelService, maintenanceTaskService)
	authHandler := handler.NewAuthHandler(authService, appConfig.CookieSecure)
	authHandler.SetTrustedProxies(appConfig.TrustedProxies)
	sessionHandler := handler.NewSessionHandler(sessionService)
	// Marks overdue sessions expired and purges old ended ones until shutdown (server ADR 0014).
	go sessionService.RunCleanup(ctx)
	slog.Info("session limits", "mode", appConfig.Session.Mode, "maxSessions", appConfig.Session.MaxSessions)
	// Live data (ADR 0009): the collector publishes every reading to the hub, which pushes the
	// changed values to the Socket.IO rooms of the screens watching them. Off, both stay nil.
	var liveHub *live.Hub
	var liveHandler *handler.LiveHandler
	if appConfig.Live.Enabled {
		liveHub = live.NewHub(appConfig.Live.MinInterval)
		liveHandler = handler.NewLiveHandler(appConfig.Live, liveHub, authService, machineService, userService)
		authHandler.SetLiveHandler(liveHandler)
		sessionHandler.SetLiveHandler(liveHandler)
		go liveHub.Run(ctx)
		go liveHandler.Run(ctx)
		defer liveHandler.Close()
		slog.Info("live data at /api/v1/socket.io/")
	}
	dashboardService := service.NewDashboardService(machineService, telemetryService, cycleService,
		repository.NewShiftRepository(dbPool), repository.NewProductionScheduleRepository(dbPool),
		repository.NewMachineHealthRepository(dbPool))
	router := routes.New(routes.Handlers{
		APIDocs:      apiDocs,
		Auth:         authHandler,
		Session:      sessionHandler,
		User:         handler.NewUserHandler(userService),
		Live:         liveHandler,
		Branch:       handler.NewBranchHandler(branchService),
		Category:     handler.NewCategoryHandler(service.NewCategoryService(categoryRepository)),
		Brand:        handler.NewBrandHandler(brandService),
		Product:      handler.NewProductHandler(productService),
		Controller:   handler.NewControllerHandler(controllerService),
		MachineModel: handler.NewMachineModelHandler(machineModelService),
		Machine:      handler.NewMachineHandler(machineService),
		Part:         handler.NewPartHandler(partService),
		Clientele:    handler.NewClienteleHandler(clienteleService),
		DowntimeReason: handler.NewDowntimeReasonHandler(service.NewDowntimeReasonService(
			repository.NewDowntimeReasonRepository(dbPool), repository.NewUserRepository(dbPool))),
		IdleReason: handler.NewIdleReasonHandler(service.NewIdleReasonService(
			repository.NewIdleReasonRepository(dbPool), repository.NewUserRepository(dbPool))),
		MachineDiagnostics: handler.NewMachineDiagnosticsHandler(service.NewMachineDiagnosticsService(repository.NewMachineDiagnosticsRepository(dbPool),
			machineService, telemetryService, liveHub, appConfig.CNC, runtime.GOARCH, plcBoard)),
		MachinePlcVariable: handler.NewMachinePlcVariableHandler(service.NewMachinePlcVariableService(dbPool,
			repository.NewMachinePlcVariableRepository(dbPool), machineService, repository.NewMachineDiagnosticsRepository(dbPool),
			appConfig.CNC.PLC, plcBoard, variableSubscriber)),
		MachineModeReason: handler.NewMachineModeReasonHandler(service.NewMachineModeReasonService(dbPool, machineService)),
		Shift:             handler.NewShiftHandler(service.NewShiftService(dbPool, repository.NewUserRepository(dbPool))),
		Break:             handler.NewBreakHandler(service.NewBreakService(dbPool, repository.NewUserRepository(dbPool))),
		Holiday: handler.NewHolidayHandler(service.NewHolidayService(repository.NewHolidayRepository(dbPool),
			repository.NewUserRepository(dbPool))),
		LicenceKey: handler.NewLicenceKeyHandler(service.NewLicenceKeyService(repository.NewLicenceKeyRepository(dbPool),
			repository.NewUserRepository(dbPool))),
		ProductionSchedule: handler.NewProductionScheduleHandler(service.NewProductionScheduleService(dbPool,
			repository.NewUserRepository(dbPool), machineService)),
		UserCountry:    handler.NewUserCountryHandler(userCountryService),
		UserState:      handler.NewUserStateHandler(userStateService),
		UserCity:       handler.NewUserCityHandler(userCityService),
		UserLocation:   handler.NewUserLocationHandler(userLocationService),
		UserShop:       handler.NewUserShopHandler(userShopService),
		UserLine:       handler.NewUserLineHandler(userLineService),
		UserCell:       handler.NewUserCellHandler(userCellService),
		UserSupervisor: handler.NewUserSupervisorHandler(userSupervisorService),
		Role:           handler.NewRoleHandler(roleService),
		Health:         handler.NewHealthHandler(healthService, cycleService),
		MachineCycle:   handler.NewMachineCycleHandler(cycleService),
		Dashboard:      handler.NewDashboardHandler(dashboardService),
		Report: handler.NewReportHandler(service.NewReportService(dashboardService,
			repository.NewMachineModeReasonRepository(dbPool))),
		MaintenanceTask: handler.NewMaintenanceTaskHandler(maintenanceTaskService),
		OperatorTask:    handler.NewOperatorTaskHandler(operatorTaskService),
		MachineAccuracy: handler.NewMachineAccuracyHandler(machineAccuracyService),
	}, middleware.Authenticate(authService))

	server := &http.Server{
		Addr:         ":" + appConfig.Port,
		Handler:      router,
		ReadTimeout:  10 * time.Second,
		WriteTimeout: 10 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	// collectors manages CNC data collection from machines: loads the 32-bit CNC DLL, runs the collector
	// in a background goroutine, handles restarts on failure, and gracefully stops on shutdown.
	// Needed because collection runs inside this API server process (no separate service).
	collectors := collector.NewSupervisor(appConfig.CNC, appConfig.RabbitMQ, appConfig.DB, dbPool, cycleService, liveHub)

	// With RABBITMQ_ENABLED the collectors hand their high-volume rows to RabbitMQ and a writer
	// stores them in batches (ADR 0024); started first, so both collectors get the queue.
	collectors.StartTelemetryQueue()

	// CNC data collection runs inside this process: starting the server connects the machines
	// (CNC_ENABLED, needs a GOARCH=386 build for the 32-bit DLL; docs/cnc-telemetry-collector-plan.md)
	// DATA_COLLECTION_STEP_1: Start CNC data collection before the HTTP server listens.
	if err := collectors.StartCNCDataCollection(cncDriver); err != nil {
		return err
	}
	// The PLC reader subscribes the PLC variables of every active Fanuc / Siemens machine through the DLL's
	// ReadAnyBitData / SiemensReadAnyBit, which then sends their changes (PLC_ENABLED; ADR 0034).
	collectors.StartPLCDataCollection(plcBoard, cncDriver)
	// DATA_COLLECTION_STEP_19: Stop collection on shutdown: this defer runs after server.Shutdown
	// and before dbPool.Close, so the collector can still mark the machines offline.
	defer collectors.Stop()

	serverErrors := make(chan error, 1)
	go func() {
		slog.Info("server started", "port", appConfig.Port)
		serverErrors <- server.ListenAndServe()
	}()

	// Wait for a startup failure (e.g. port in use) or a shutdown signal.
	select {
	case err := <-serverErrors:
		return fmt.Errorf("listen: %w", err)
	case <-ctx.Done():
	}

	slog.Info("shutting down server")
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := server.Shutdown(shutdownCtx); err != nil {
		return fmt.Errorf("shutdown: %w", err)
	}
	slog.Info("server stopped")
	return nil
}
