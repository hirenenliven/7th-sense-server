package routes

import (
	"net/http"

	"7th-sense-server/internal/handler"
	"7th-sense-server/internal/middleware"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/response"
)

const apiPrefix = "/api"

// Handlers groups every handler the router needs.
type Handlers struct {
	Auth       *handler.AuthHandler
	User       *handler.UserHandler
	Branch     *handler.BranchHandler
	Category   *handler.CategoryHandler
	Brand      *handler.BrandHandler
	Product    *handler.ProductHandler
	Controller *handler.ControllerHandler
	// MachineModel serves /models (machine models of a controller)
	MachineModel *handler.MachineModelHandler
	Machine      *handler.MachineHandler
	Part         *handler.PartHandler
	Clientele    *handler.ClienteleHandler
	// DowntimeReason / IdleReason serve /downtime-reasons and /idle-reasons
	DowntimeReason *handler.DowntimeReasonHandler
	IdleReason     *handler.IdleReasonHandler
	// MachineDiagnostics serves /machines/{id}/diagnostics (superadmin)
	MachineDiagnostics *handler.MachineDiagnosticsHandler
	// MachinePlcVariable serves /machines/{id}/plc-variables (superadmin)
	MachinePlcVariable *handler.MachinePlcVariableHandler
	// MachineModeReason serves /machine-mode-reasons (a reason recorded against a mode period)
	MachineModeReason *handler.MachineModeReasonHandler
	Shift             *handler.ShiftHandler
	Break             *handler.BreakHandler
	Holiday           *handler.HolidayHandler
	LicenceKey        *handler.LicenceKeyHandler
	// ProductionSchedule serves /production-schedules
	ProductionSchedule *handler.ProductionScheduleHandler
	// Organization (per user): country → state → city → … → supervisor
	UserCountry    *handler.UserCountryHandler
	UserState      *handler.UserStateHandler
	UserCity       *handler.UserCityHandler
	UserLocation   *handler.UserLocationHandler
	UserShop       *handler.UserShopHandler
	UserLine       *handler.UserLineHandler
	UserCell       *handler.UserCellHandler
	UserSupervisor *handler.UserSupervisorHandler
	Role           *handler.RoleHandler
	// Health serves /health/machines/{id}/modes (mode history of a machine)
	Health *handler.HealthHandler
	// MachineCycle serves /machine-cycles (cycles the CNC collector recorded; read only)
	MachineCycle *handler.MachineCycleHandler
	// Dashboard serves the page-wise charts /productivity/... and /machine-health/...
	Dashboard *handler.DashboardHandler
	// Report serves the Reports pages /reports/oee, /reports/downtime and /reports/production
	Report *handler.ReportHandler
	// Session serves /sessions (own sessions) and /admin/.../sessions (superadmin)
	Session *handler.SessionHandler
	// MaintenanceTask / OperatorTask serve /maintenance-tasks and /operator-tasks (superadmin writes)
	MaintenanceTask *handler.MaintenanceTaskHandler
	OperatorTask    *handler.OperatorTaskHandler
	// MachineAccuracy serves /machine-accuracies (superadmin writes)
	MachineAccuracy *handler.MachineAccuracyHandler
	// Live serves the Socket.IO live data at /socket.io/ (nil = off, see config.LiveConfig)
	Live *handler.LiveHandler
	// APIDocs serves Swagger UI and the OpenAPI spec at /api-docs/ (nil = off, see config.APIDocs)
	APIDocs http.Handler
}

// New builds the main router with all routes and global middleware.
// authenticate resolves the logged-in user (middleware.Authenticate in the
// server). Only /health, the machine mode history and its chart page (/mode-chart/),
// login and logout work without a session; /api/as/<key>/... serves the same
// routes for a "log in as" session (middleware.RouteLoginAs); every other
// /api route answers 401 until the user logs in.
func New(handlers Handlers, authenticate middleware.Middleware) http.Handler {
	router := http.NewServeMux()

	router.HandleFunc("GET /health", func(writer http.ResponseWriter, request *http.Request) {
		response.SendResponse(writer, request, response.Success, nil)
	})

	if handlers.Auth != nil {
		registerAuthRoutes(router, apiPrefix+"/v1", handlers.Auth, authenticate)
	}
	if handlers.Health != nil {
		registerHealthRoutes(router, apiPrefix+"/v1", handlers.Health)
	}

	if handlers.APIDocs != nil {
		router.Handle("GET /api-docs/", handlers.APIDocs)
		router.Handle("GET /api-docs", http.RedirectHandler("/api-docs/index.html", http.StatusMovedPermanently))
	}

	// Register API versions behind authentication
	protectedRouter := http.NewServeMux()
	registerV1Routes(protectedRouter, handlers)
	router.Handle(apiPrefix+"/", authenticate(protectedRouter))

	// RouteLoginAs is innermost: the log shows the path the browser asked for (/api/as/<key>/...)
	return middleware.Chain(router, middleware.Logger, middleware.Recoverer, middleware.CrossOrigin, middleware.RouteLoginAs)
}

// managersOnly lets only the roles that manage a company (superadmin, customer,
// admin) call handlerFunc; other users get 403. The services limit each of them
// to their own company's data.
func managersOnly(handlerFunc http.HandlerFunc) http.Handler {
	return middleware.RequireRole(model.ManagerRoles...)(handlerFunc)
}

// superAdminOnly lets only the superadmin call handlerFunc; everyone else (admins
// included) gets 403.
func superAdminOnly(handlerFunc http.HandlerFunc) http.Handler {
	return middleware.RequireRole(model.RoleSuperAdmin)(handlerFunc)
}

// registerV1Routes registers all v1 API routes.
func registerV1Routes(router *http.ServeMux, handlers Handlers) {
	v1Prefix := apiPrefix + "/v1"

	if handlers.User != nil {
		registerUserRoutes(router, v1Prefix, handlers.User)
	}
	if handlers.Branch != nil {
		registerBranchRoutes(router, v1Prefix, handlers.Branch)
	}
	if handlers.Category != nil {
		registerCategoryRoutes(router, v1Prefix, handlers.Category)
	}
	if handlers.Brand != nil {
		registerBrandRoutes(router, v1Prefix, handlers.Brand)
	}
	if handlers.Product != nil {
		registerProductRoutes(router, v1Prefix, handlers.Product)
	}
	if handlers.Controller != nil {
		registerControllerRoutes(router, v1Prefix, handlers.Controller)
	}
	if handlers.MachineModel != nil {
		registerMachineModelRoutes(router, v1Prefix, handlers.MachineModel)
	}
	if handlers.Machine != nil {
		registerMachineRoutes(router, v1Prefix, handlers.Machine)
	}
	if handlers.Part != nil {
		registerPartRoutes(router, v1Prefix, handlers.Part)
	}
	if handlers.Clientele != nil {
		registerClienteleRoutes(router, v1Prefix, handlers.Clientele)
	}
	if handlers.DowntimeReason != nil {
		registerDowntimeReasonRoutes(router, v1Prefix, handlers.DowntimeReason)
	}
	if handlers.IdleReason != nil {
		registerIdleReasonRoutes(router, v1Prefix, handlers.IdleReason)
	}
	if handlers.MachineDiagnostics != nil {
		registerMachineDiagnosticsRoutes(router, v1Prefix, handlers.MachineDiagnostics)
	}
	if handlers.MachinePlcVariable != nil {
		registerMachinePlcVariableRoutes(router, v1Prefix, handlers.MachinePlcVariable)
	}
	if handlers.MachineModeReason != nil {
		registerMachineModeReasonRoutes(router, v1Prefix, handlers.MachineModeReason)
	}
	if handlers.Shift != nil {
		registerShiftRoutes(router, v1Prefix, handlers.Shift)
	}
	if handlers.Break != nil {
		registerBreakRoutes(router, v1Prefix, handlers.Break)
	}
	if handlers.Holiday != nil {
		registerHolidayRoutes(router, v1Prefix, handlers.Holiday)
	}
	if handlers.ProductionSchedule != nil {
		registerProductionScheduleRoutes(router, v1Prefix, handlers.ProductionSchedule)
	}
	if handlers.LicenceKey != nil {
		registerLicenceKeyRoutes(router, v1Prefix, handlers.LicenceKey)
	}
	if handlers.UserCountry != nil {
		registerUserCountryRoutes(router, v1Prefix, handlers.UserCountry)
	}
	if handlers.UserState != nil {
		registerUserStateRoutes(router, v1Prefix, handlers.UserState)
	}
	if handlers.UserCity != nil {
		registerUserCityRoutes(router, v1Prefix, handlers.UserCity)
	}
	if handlers.UserLocation != nil {
		registerUserLocationRoutes(router, v1Prefix, handlers.UserLocation)
	}
	if handlers.UserShop != nil {
		registerUserShopRoutes(router, v1Prefix, handlers.UserShop)
	}
	if handlers.UserLine != nil {
		registerUserLineRoutes(router, v1Prefix, handlers.UserLine)
	}
	if handlers.UserCell != nil {
		registerUserCellRoutes(router, v1Prefix, handlers.UserCell)
	}
	if handlers.UserSupervisor != nil {
		registerUserSupervisorRoutes(router, v1Prefix, handlers.UserSupervisor)
	}
	if handlers.Role != nil {
		registerRoleRoutes(router, v1Prefix, handlers.Role)
	}
	if handlers.MachineCycle != nil {
		registerMachineCycleRoutes(router, v1Prefix, handlers.MachineCycle)
	}
	if handlers.Dashboard != nil {
		registerDashboardRoutes(router, v1Prefix, handlers.Dashboard)
	}
	if handlers.Report != nil {
		registerReportRoutes(router, v1Prefix, handlers.Report)
	}
	if handlers.Session != nil {
		registerSessionRoutes(router, v1Prefix, handlers.Session)
	}
	if handlers.MaintenanceTask != nil && handlers.OperatorTask != nil {
		registerOperatorTaskRoutes(router, v1Prefix, handlers.MaintenanceTask, handlers.OperatorTask)
	}
	if handlers.MachineAccuracy != nil {
		registerMachineAccuracyRoutes(router, v1Prefix, handlers.MachineAccuracy)
	}
	if handlers.Live != nil {
		registerLiveRoutes(router, v1Prefix, handlers.Live)
	}
}
