# Graph Report - 7th-sense-server  (2026-12-04)

## Corpus Check
- 412 files · ~361,826 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 5, .toml 1)

## Summary
- 3711 nodes · 34766 edges · 161 communities (134 shown, 27 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 1578 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2ee4cdb9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TestTelemetryLoad
- newUserServices
- telemetry_load_test.go
- ControllerService
- .Validate
- Product
- apidocs/main.go
- MachineModeReasonService
- api_helpers_test.go
- CncMasterSnapshot (34,440 bytes, #pragma
- testing.T
- config.go
- UserCountry
- plcWorker
- worker
- Hub
- AuthUser
- mode-chart.js
- UserCityRepository
- PartService
- net/http.ServeMux
- UserShopService
- AuthService
- §10 Diagnostics & Troubleshooting
- OperatorTaskService
- decideMachineMode
- AuthHandler
- BrandService
- CompanyProfile
- TestMachineFilterMatrix
- TelemetryQueue
- SendResponse
- Worker (internal/monitor/worker.go)
- NewError
- newLiveTestServerWith
- UserService
- companyOwner
- 30. Telemetry queue messages are gzip-compressed
- 0016. A Task List screen for the operator tasks' master list
- net/http.Request
- CncCommunication.dll API & Integration G
- UserCellService
- MachineService
- CncCommunication.dll API & Integration G
- UserLineService
- run
- MachineAccuracyRepository
- UserMachineFilter
- Machines API (/machines)
- expectStatus
- ProductionScheduleRepository
- time.Time
- BranchService
- .GetProductionReport
- MachineCycleRepository
- github.com/jackc/pgx/v5/pgxpool.Pool
- 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log
- New
- UserLocationService
- SessionHandler
- .details
- Test list
- 0001. Go standard library net/http, no web framework
- 0003. PostgreSQL with pgx and hand-written SQL
- MachineModelService
- validateCatalogFields
- 32. Database, queue and web front in Linux containers, server native on Windows
- .GetOperatorJobs
- MachinePlcVariableService
- liveSocket
- executeAffected
- onDataCallback(ptr uintptr) uintptr
- LiveHandler
- .PublishStatus
- MachineCycleRepository
- TestLiveData
- Querier
- 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise
- MonitoredMachine
- Category
- Event-driven data flow (no polling in client)
- .Update
- .GetHomeDashboard
- validDate
- 0004. Opaque session token in an HttpOnly cookie
- Execute
- auth_tokens SHA-256 Hashed Sessions (mig
- newUserServices
- Live data — how a machine value reaches the screen
- Create Customer in One Transaction (user
- 7th-sense-server
- run
- Adding a New Entity (README steps)
- middleware.CrossOrigin (http.CrossOrigin
- middleware.CurrentUser / currentUserID
- GET /health
- Login Lockout (5 wrong passwords, 15 min
- Naming Conventions
- middleware.RequireRole / routes.adminOnl
- response.SendResponse
- Test Auth (asTestUser, tests/auth_test.g
- user_filters Filter Checklist
- TestPLCCollector
- 0005. CNC collector runs inside the API process
- 0006. Page-wise dashboard endpoints returning only chart fields
- 0011. Ponytail plugin for Claude Code, under this repo's rules
- ClienteleService
- newDashboardRouter
- Live data — how a machine value reaches the screen
- TestMachineLocation
- apidocs.go
- 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored
- 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman
- 0002. Layered architecture: handler, DTO, service, repository
- run
- probeNetwork
- context.Context
- nodeList
- 0017. Machine accuracy as one shared list, managed by the superadmin
- AxisValuesRequest
- .checkState
- .GetByID
- MachineCycleListRequest
- VariableSubscription
- SessionRevokedError
- pathID
- Machine
- LicenceKeyService
- Fixed values and why they are needed
- .Create
- .GetDiagnostics
- net/http.ResponseWriter
- MachinePlcVariableHandler
- 31. Deployment in Windows containers on Docker Desktop
- What a screen asks for (subscribing)
- uniqueSuffix
- .readNodeIDs
- plcwatch/main.go
- readReportRequest
- go_pkg_os
- 0008. "Log in as customer" uses a separate session with a path-scoped cookie
- 0034-plc-variables-through-dll-readanybitdata.md
- 4. Step-by-step
- MachineTelemetryService
- README.md
- 0010. Machine access by an organization filter, worked out on every request
- 0014. Session modes and the login conflict, on the existing auth_tokens sessions
- 30. Telemetry queue messages are gzip-compressed
- 33. Report endpoints computed in Go with the dashboard rules
- RoleService
- 0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch)
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- 0029. Telemetry queue batches are stored with COPY
- LicenceKeyDuration
- LiveUnsubscribeRequest
- 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes
- LocationRepository
- LoginAsRequest

## God Nodes (most connected - your core abstractions)
1. `Execute()` - 230 edges
2. `SendResponse()` - 195 edges
3. `NewError()` - 163 edges
4. `run()` - 124 edges
5. `AuthUser` - 120 edges
6. `pathID()` - 99 edges
7. `currentUser()` - 87 edges
8. `Querier` - 80 edges
9. `decodeAndValidate()` - 69 edges
10. `worker` - 61 edges

## Surprising Connections (you probably didn't know these)
- `Machine Identifier Mapping (0 Simulator,1 Fanuc,2 Siemens,3 Syntec,4 Mitsubishi)` --semantically_similar_to--> `Machine Catalog Brand-Controller-Model`  [INFERRED] [semantically similar]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf → .claude/CLAUDE.md
- `Step 7: Wiring, start and stop order` --references--> `Supervisor`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/collector/supervisor.go
- `3. Design decisions (put these in the ADR)` --references--> `MachineTelemetryService`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/service/machine_telemetry_service.go
- `Alternatives considered` --references--> `RabbitMQConfig`  [INFERRED]
  docs/adr/0028-telemetry-queue-settings-from-env.md → internal/config/config.go
- `Step 1: ADR and configuration` --references--> `RabbitMQConfig`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/config/config.go

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **CNC collection pipeline: Supervisor -> Collector -> Worker -> Driver -> DLL** — docs_cnc_data_collection_flow_supervisor, docs_cnc_data_collection_flow_collector, docs_cnc_data_collection_flow_worker, docs_cnc_data_collection_flow_driver, docs_cnc_data_collection_flow_cnc_communication_dll [EXTRACTED 1.00]
- **Event-driven telemetry pipeline (CNCConnect -> worker -> callback -> mutex copy -> render)** — docs_cnc_communication_cncconnect, docs_cnc_communication_flow_step1_register_callbacks, docs_cnc_communication_flow_step2_worker_thread, docs_cnc_communication_flow_step3_poll_and_invoke, docs_cnc_communication_flow_step4_copy_and_signal, docs_cnc_communication_flow_step5_render_dashboard, docs_cnc_communication_ondatacallback, docs_cnc_communication_mutex_copy, docs_cnc_communication_cncmastersnapshot [EXTRACTED 1.00]
- **Siemens OPC UA connection requirements (GOARCH=386, credentials, trusted certs)** — docs_cnc_communication_prereq_goarch_386, docs_cnc_communication_prereq_siemens_credentials, docs_cnc_communication_siemens_certificates, docs_cnc_communication_siemens_trust, docs_cnc_communication_client_cert_der, docs_cnc_communication_client_key_der, docs_cnc_communication_siemens_sinumerik_profile [EXTRACTED 1.00]
- **CNC telemetry callback data flow** — docs_cnccommunication_dll_api_integration_guide_go_client_cncconnect, docs_cnccommunication_dll_api_integration_guide_go_client_stdcall_callbacks, docs_cnccommunication_dll_api_integration_guide_go_client_ondatacallback, docs_cnccommunication_dll_api_integration_guide_go_client_cncmastersnapshot, docs_cnccommunication_dll_api_integration_guide_go_client_event_driven_data_flow [EXTRACTED 1.00]
- **Company-scoped customer entities sharing companyOwner access** — _claude_claude_company_scope, _claude_claude_parts_api, _claude_claude_clienteles_api, _claude_claude_shifts_breaks_api, _claude_claude_holidays_api, _claude_claude_reasons_api [EXTRACTED 1.00]
- **Struct ABI compatibility (pack(8) x86, size 34440, GOARCH=386)** — docs_cnc_communication_cncmastersnapshot, docs_cnc_communication_struct_size_assertion, docs_cnc_communication_prereq_goarch_386, docs_cnc_communication_ts_memory_panic [INFERRED 0.85]
- **Session authentication and authorization flow** — readme_session_cookie, readme_auth_tokens_hashed, readme_per_request_session_check, readme_login_lockout, readme_csrf_cross_origin, _claude_claude_role_guards [INFERRED 0.85]

## Communities (161 total, 27 thin omitted)

### Community 0 - "TestTelemetryLoad"
Cohesion: 0.09
Nodes (30): 0024. Telemetry rows through a RabbitMQ queue, written in batches, Alternatives considered, Consequences, Context, Load test after migration 039 (2026-11-23), Load test (Step 8), 1. What the script does, 2. Before every run (+22 more)

### Community 1 - "newUserServices"
Cohesion: 0.24
Nodes (6): Address, AddressRepository, mapAddressError(), toAddressResponseError(), primaryAddress(), AddressService

### Community 2 - "telemetry_load_test.go"
Cohesion: 0.07
Nodes (45): RabbitMQConfig, liveRefreshInterval(), NewTelemetryQueue(), newTestWriter(), runWriter(), testDelivery(), TestWriterAcksOnlyAfterSuccess(), TestWriterDeadLettersRefusedAndUndecodableReadings() (+37 more)

### Community 3 - "ControllerService"
Cohesion: 0.21
Nodes (5): Controller, ControllerRepository, mapControllerError(), ControllerService, toControllerResponseError()

### Community 4 - ".Validate"
Cohesion: 0.16
Nodes (16): UpdateThemeRequest, MachineFilter, UpdateUserRequest, normalizeTheme(), TestCreateUserRequestValidate(), TestCreateUserRequestValidateDropsDuplicateMachines(), TestCreateUserRequestValidateNormalizes(), TestCustomerFiltersValidate() (+8 more)

### Community 5 - "Product"
Cohesion: 0.23
Nodes (6): Product, ProductRepository, mapProductError(), ProductService, productImageOrDefault(), toProductResponseError()

### Community 6 - "apidocs/main.go"
Cohesion: 0.16
Nodes (29): request, addExamples(), atoi(), authFolder(), blockStyle(), convertOperation(), dropNulls(), exampleOf() (+21 more)

### Community 7 - "MachineModeReasonService"
Cohesion: 0.20
Nodes (12): CreateMachineModeReasonRequest, MachineModeReasonFields, MachineModeReasonsResponse, UpdateMachineModeReasonRequest, MachineModeReason, ReasonPeriod, checkInsidePeriod(), checkNoOverlap() (+4 more)

### Community 8 - "api_helpers_test.go"
Cohesion: 0.29
Nodes (14): cncMasterSnapshot, LanguageResponse, LiveAccessChanged, MachineLocationFiltersResponse, RevokeSessionsResponse, ThemeResponse, authUserKey, loginAsKey (+6 more)

### Community 9 - "CncMasterSnapshot (34,440 bytes, #pragma"
Cohesion: 0.09
Nodes (47): CncMasterSnapshot (34,440 bytes, #pragma pack(8), x86), AbsPos ([5]float64, Inches / Degrees, Work Coordinate System (WCS) positions), ActiveGCode ([16]byte, ASCII, Currently active G-code group), ActiveProgPath ([256]byte, ASCII Path, Storage path of active NC artifact), AlarmMsg ([128]byte, UTF-8 / ASCII, Alarm description message), AlarmNo (int32, Code (0 = OK), Primary alarm or fault number), AxisLoadXPercentage (int16, Percent (%), Servo X axis drive load (AxisLoadX/Y/ZPercentage)), AxisLoadYPercentage (int16, Percent (%), Servo Y axis drive load (AxisLoadX/Y/ZPercentage)) (+39 more)

### Community 10 - "testing.T"
Cohesion: 0.07
Nodes (41): TestBitValueLayout(), TestSnapshotModeFieldOffsets(), TestSnapshotSize(), TestWatchItemOfFanuc(), TestWatchItemOfSiemens(), watchItemOf(), TestParseDayStart(), TestBitValueLayout() (+33 more)

### Community 11 - "config.go"
Cohesion: 0.09
Nodes (26): main(), run(), MachineSelection, 0028. Telemetry queue tuning settings come from the environment, Alternatives considered, Consequences, Context, Decision (+18 more)

### Community 12 - "UserCountry"
Cohesion: 0.22
Nodes (3): CreateUserCountryRequest, UserCountry, mapUserCountryError()

### Community 13 - "plcWorker"
Cohesion: 0.08
Nodes (20): Decision, Decision, Step 6: Workers publish instead of writing, ReadsPLCVariables(), NewPlcCollector(), samePLCConnection(), changedReads(), newPlcWorker() (+12 more)

### Community 14 - "worker"
Cohesion: 0.06
Nodes (38): 2. All steps at a glance, 5. Connect and collect, per machine: steps 10 – 17, Retry and timing summary, Step 10 — Get ready to connect, Step 11 — Connect, a few machines at a time, Step 14 — The data collection loop, Step 15 — Store the reading, Step 16 — Every second: dead connection check and live status (+30 more)

### Community 15 - "Hub"
Cohesion: 0.22
Nodes (12): Hub, newRecordingHub(), TestHubJoinValuesSharesRoomsAndReportsUnknownCodes(), TestHubKeepsNewestValueAndRespectsInterval(), TestHubLeaveValuesStopsBuildingTheRoom(), TestHubSendsOnlyTheRoomsCodes(), TestHubSkipsUnchangedValues(), TestHubSnapshotHasOnlyRequestedCodes() (+4 more)

### Community 16 - "AuthUser"
Cohesion: 0.15
Nodes (16): Decision, FinishCyclesSummary, FinishedCycle, LoginAsResponse, CycleCountRow, DashboardRequest, FinishCyclesResponse, MachineTimeRow (+8 more)

### Community 17 - "mode-chart.js"
Cohesion: 0.10
Nodes (64): card(), cell(), chartData(), chartRows(), countByGroup(), currentSpan(), currentWindow(), cycleData() (+56 more)

### Community 18 - "UserCityRepository"
Cohesion: 0.27
Nodes (3): UserCity, UserCityRepository, mapUserCityError()

### Community 19 - "PartService"
Cohesion: 0.08
Nodes (19): PartProcessFields, PartSubProgramFields, CreatePartRequest, PartFields, UpdatePartRequest, UploadPartDrawingRequest, ValidPartDrawingFile(), validText() (+11 more)

### Community 20 - "net/http.ServeMux"
Cohesion: 0.12
Nodes (42): Decision, RequireRole(), registerAuthRoutes(), registerBranchRoutes(), registerBrandRoutes(), registerBreakRoutes(), registerCategoryRoutes(), registerClienteleRoutes() (+34 more)

### Community 21 - "UserShopService"
Cohesion: 0.14
Nodes (9): CreateUserShopRequest, UpdateUserShopRequest, validateUserShop(), NewUserShopHandler(), UserShop, UserShopRepository, mapUserShopError(), UserShopService (+1 more)

### Community 22 - "AuthService"
Cohesion: 0.06
Nodes (25): Decision, LoginRequest, describeDevice(), SessionClient, SessionConflictResponse, SessionResponse, NewSessionResponse(), NewSessionResponses() (+17 more)

### Community 23 - "§10 Diagnostics & Troubleshooting"
Cohesion: 0.12
Nodes (24): Check mode: go run sinumerik_client.go check (OPC UA node existence report), Go Client (sinumerik_client.go, callback -> copy -> render), Prerequisite: 32-bit x86 DLL, compile Go with GOARCH=386, Prerequisite: SIEMENS_USER / SIEMENS_PASS env vars before CNCConnect, Run: go run sinumerik_client.go (live dashboard), §3.1 Environment & Prerequisites, §8 Running the Go Client, §10 Diagnostics & Troubleshooting (+16 more)

### Community 24 - "OperatorTaskService"
Cohesion: 0.09
Nodes (16): CreateMaintenanceTaskRequest, CreateOperatorTaskRequest, OperatorTaskFields, UpdateMaintenanceTaskRequest, UpdateOperatorTaskRequest, MaintenanceTask, OperatorTask, MaintenanceTaskRepository (+8 more)

### Community 25 - "decideMachineMode"
Cohesion: 0.15
Nodes (19): decideMachineMode(), holdReason(), machineStateFromReading(), numberingEngine(), programStateFromProcStatus(), ncReading(), TestDecideMachineMode(), TestDecideMachineModeConditions() (+11 more)

### Community 26 - "AuthHandler"
Cohesion: 0.15
Nodes (12): Decision, AuthHandler, CurrentUser(), isLoginAsKey(), LoginAsKey(), RouteLoginAs(), SessionToken(), UserID() (+4 more)

### Community 27 - "BrandService"
Cohesion: 0.20
Nodes (5): Brand, BrandRepository, mapBrandError(), BrandService, toBrandResponseError()

### Community 28 - "CompanyProfile"
Cohesion: 0.28
Nodes (5): CompanyProfile, CompanyProfileRepository, mapCompanyProfileError(), toCompanyProfileResponseError(), CompanyProfileService

### Community 29 - "TestMachineFilterMatrix"
Cohesion: 0.15
Nodes (33): CreateUserRequest, WithAuthUser(), apiResponse, gujaratSeed, loadGujaratSeed(), logResponse(), machineNames(), softDeleteUser() (+25 more)

### Community 30 - "TelemetryQueue"
Cohesion: 0.06
Nodes (34): 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings, Alternatives considered, Consequences, Context, Decision, Measurements (this PC, PostgreSQL alone, 200 batches × 5,000 values, insert + upsert), Decision, Decision (+26 more)

### Community 31 - "SendResponse"
Cohesion: 0.11
Nodes (8): BrandHandler, ControllerHandler, DashboardHandler, readDashboardRequest(), HealthHandler, MaintenanceTaskHandler, SendResponse(), registerHealthRoutes()

### Community 32 - "Worker (internal/monitor/worker.go)"
Cohesion: 0.06
Nodes (29): CNC Data Collection (in-process), writeLog CNC Log Types and Switches, .env Configuration (internal/config), Health Mode History API (public), 7th Sense Server Claude Context, response.SendResponse Format, User CRUD Golden Reference, CncCommunication.dll (32-bit vendor DLL) (+21 more)

### Community 33 - "NewError"
Cohesion: 0.13
Nodes (14): CreateAddressRequest, UpdateAddressRequest, UpdateLanguageRequest, UpdateLicenceKeyRequest, validDuration(), ValidLicenceKey(), NewError(), newResponse() (+6 more)

### Community 34 - "newLiveTestServerWith"
Cohesion: 0.15
Nodes (30): NewBranchHandler(), RoleHandler, NewRoleHandler(), NewUserCityHandler(), NewUserCountryHandler(), NewUserLocationHandler(), NewUserStateHandler(), NewBranchRepository() (+22 more)

### Community 35 - "UserService"
Cohesion: 0.15
Nodes (9): UserListFilter, NewUserHandler(), AssignableRoles(), CanAssignRole(), SeesAllCompanyMachines(), canSee(), UserService, toUserResponseError() (+1 more)

### Community 36 - "companyOwner"
Cohesion: 0.06
Nodes (32): CreateDowntimeReasonRequest, DowntimeReasonFields, UpdateDowntimeReasonRequest, CreateHolidayRequest, HolidayFields, UpdateHolidayRequest, CreateIdleReasonRequest, IdleReasonFields (+24 more)

### Community 37 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.22
Nodes (9): 2026-11-26: 40,000 values/s target (ADR 0030), 2026-11-26: ceiling check, 5 minutes at 60,000 values/s, 2026-11-26: verification run, 5 minutes at 40,000 values/s, `.env` settings these results used, How to read the result, How to run, Results log, Telemetry load test results (+1 more)

### Community 38 - "0016. A Task List screen for the operator tasks' master list"
Cohesion: 0.40
Nodes (5): 0016. A Task List screen for the operator tasks' master list, Alternatives considered, Consequences, Context, Decision

### Community 39 - "net/http.Request"
Cohesion: 0.07
Nodes (16): BreakHandler, ClienteleHandler, axisValuesQuery(), dashboardQuery(), DowntimeReasonHandler, HolidayHandler, IdleReasonHandler, isSameOrigin() (+8 more)

### Community 40 - "CncCommunication.dll API & Integration G"
Cohesion: 0.22
Nodes (18): CncCommunication.dll (C++ core runtime, x86, OPC UA inside), Fanuc profile (engine 1, port 8193, Fwlib32.dll + fwlibe1.dll), Fwlib32.dll (Fanuc FOCAS2), fwlibe1.dll (Fanuc FOCAS2), libcrypto-3.dll (OpenSSL), libssl-3.dll (OpenSSL), Engine 1: Fanuc (FOCAS2 Ethernet, fwlib32), OPC UA (Siemens transport, port 4840) (+10 more)

### Community 41 - "UserCellService"
Cohesion: 0.07
Nodes (20): CreateUserCellRequest, UpdateUserCellRequest, validateUserCell(), CreateUserSupervisorRequest, UpdateUserSupervisorRequest, validateUserSupervisor(), NewUserCellHandler(), NewUserSupervisorHandler() (+12 more)

### Community 42 - "MachineService"
Cohesion: 0.11
Nodes (25): NewBreakHandler(), NewHealthHandler(), NewHolidayHandler(), NewLiveHandler(), NewMachineAccuracyHandler(), NewShiftHandler(), NewHolidayRepository(), NewProductionScheduleRepository() (+17 more)

### Community 43 - "CncCommunication.dll API & Integration G"
Cohesion: 0.13
Nodes (23): client_cert.der/.pem (X.509 client cert for Siemens OPC UA), client_key.der/.pem (client private key), CNCConnect param machineType (int32 engine id, see §4.2), Engine 0: Simulator (local loopback mock engine), Engine 2: Siemens (Sinumerik OPC UA, active profile), Engine 3: Syntec (Open API / TCP), Engine 4: Mitsubishi (driver not specified), Machine identifier mapping (engine id enum 0-4) (+15 more)

### Community 44 - "UserLineService"
Cohesion: 0.14
Nodes (10): CreateUserLineRequest, UpdateUserLineRequest, validateUserLine(), NewUserLineHandler(), UserLine, UserLineRepository, mapUserLineError(), UserLineService (+2 more)

### Community 45 - "run"
Cohesion: 0.18
Nodes (23): run(), NewBrandHandler(), NewCategoryHandler(), NewControllerHandler(), NewMachineModelHandler(), NewMaintenanceTaskHandler(), NewOperatorTaskHandler(), NewProductHandler() (+15 more)

### Community 46 - "MachineAccuracyRepository"
Cohesion: 0.19
Nodes (5): MachineAccuracyRequest, MachineAccuracy, MachineAccuracyRepository, mapMachineAccuracyError(), toMachineAccuracyResponseError()

### Community 47 - "UserMachineFilter"
Cohesion: 0.32
Nodes (3): UserMachineFilter, UserMachineFilterRepository, NewUserMachineFilterRepository()

### Community 48 - "Machines API (/machines)"
Cohesion: 0.16
Nodes (18): Clienteles API, Company Scope (companyOwner / ownCompanyCustomer), Current User API (/me theme, language), Customer Display Names (customerName / companyName), Holidays API, Licence Keys API, Machine Catalog Brand-Controller-Model, Machines API (/machines) (+10 more)

### Community 49 - "expectStatus"
Cohesion: 0.15
Nodes (45): decodeData(), expectStatus(), newCatalogRouter(), sendRequest(), uniqueSuffix(), createTestRecord(), TestControllerBrand(), TestProductCategoryAndImage() (+37 more)

### Community 50 - "ProductionScheduleRepository"
Cohesion: 0.10
Nodes (14): CreateProductionScheduleRequest, ProductionScheduleFields, UpdateProductionScheduleRequest, MachineDayQuantity, MachineQuantity, ProductionSchedule, ProductionScheduleItem, ProductionScheduleRepository (+6 more)

### Community 51 - "time.Time"
Cohesion: 0.08
Nodes (30): HomeAlarm, TimelinePeriod, VirtualScreenCycle, VirtualScreenLive, ModeTimelineResponse, ModeTotalsResponse, NewHomeAlarm(), NewTimelinePeriod() (+22 more)

### Community 52 - "BranchService"
Cohesion: 0.15
Nodes (9): CreateBranchRequest, UpdateBranchRequest, validateBranchFields(), Branch, BranchRepository, mapBranchError(), cityOwner(), BranchService (+1 more)

### Community 53 - ".GetProductionReport"
Cohesion: 0.15
Nodes (17): ProductionReportDay, ProductionReportMachine, ProductionReportShift, MachineCycleSummary, ProductionReportHour, ProductionReportPart, ProductionReportResponse, ReportCycleCounts (+9 more)

### Community 54 - "MachineCycleRepository"
Cohesion: 0.25
Nodes (7): One running cycle per machine, MachineCyclesResponse, NewMachineCycleHandler(), MachineCycle, MachineCycleService, sameID(), toMachineCycleResponseError()

### Community 55 - "github.com/jackc/pgx/v5/pgxpool.Pool"
Cohesion: 0.15
Nodes (17): Supervisor, Decision, 0027. Telemetry queue under overload: larger confirm groups, the writers' own database pool; the 2 lakh values/s ceiling, Alternatives considered (each needs a decision first), Consequences, Context, Decision, What no setting or code change can reach on this disk (+9 more)

### Community 56 - "0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log"
Cohesion: 0.33
Nodes (5): 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log, Alternatives considered, Consequences, Context, Decision

### Community 57 - "New"
Cohesion: 0.14
Nodes (20): NewClienteleHandler(), NewLicenceKeyHandler(), NewMachineModeReasonHandler(), NewPartHandler(), NewProductionScheduleHandler(), Authenticate(), Middleware, NewLicenceKeyRepository() (+12 more)

### Community 58 - "UserLocationService"
Cohesion: 0.17
Nodes (8): CreateUserLocationRequest, UpdateUserLocationRequest, validateUserLocation(), UserLocation, UserLocationRepository, mapUserLocationError(), UserLocationService, toUserLocationResponseError()

### Community 60 - ".details"
Cohesion: 0.23
Nodes (5): UserResponse, UserProfile, toUserProfileResponseError(), UserProfileService, userServices

### Community 61 - "Test list"
Cohesion: 0.05
Nodes (38): 1. The rows are consistent (SQL, no machine needed), 2. The rows agree with the mode log (SQL), 3. The raw signals around one cycle (telemetry and logs), 4. At the machine (floor test), Before the tests (once), Check query, Completed, Floor tests on the HUMA panel (Fanuc) (+30 more)

### Community 62 - "0001. Go standard library net/http, no web framework"
Cohesion: 0.29
Nodes (6): 0001. Go standard library net/http, no web framework, Alternatives considered, Consequences, Context, Decision, Chain()

### Community 63 - "0003. PostgreSQL with pgx and hand-written SQL"
Cohesion: 0.33
Nodes (5): 0003. PostgreSQL with pgx and hand-written SQL, Alternatives considered, Consequences, Context, Decision

### Community 64 - "MachineModelService"
Cohesion: 0.18
Nodes (7): Decision, MachineModelRequest, MachineModel, MachineModelRepository, mapMachineModelError(), MachineModelService, toMachineModelResponseError()

### Community 65 - "validateCatalogFields"
Cohesion: 0.11
Nodes (11): CreateBrandRequest, UpdateBrandRequest, validateCatalogFields(), CreateCategoryRequest, UpdateCategoryRequest, CreateControllerRequest, UpdateControllerRequest, validateControllerFields() (+3 more)

### Community 66 - "32. Database, queue and web front in Linux containers, server native on Windows"
Cohesion: 0.33
Nodes (6): 32. Database, queue and web front in Linux containers, server native on Windows, Alternatives considered, Consequences, Context, Decision, Status

### Community 68 - "MachinePlcVariableService"
Cohesion: 0.25
Nodes (9): PlcReaderResponse, MachinePlcVariableResponse, MachinePlcVariablesResponse, NewMachinePlcVariableResponse(), NewMachinePlcVariablesResponse(), MachinePlcVariable, plcDefaultOrder(), MachinePlcVariableService (+1 more)

### Community 69 - "liveSocket"
Cohesion: 0.19
Nodes (10): liveSocket, liveSubscription, channelRoom(), closeLiveSocket(), decodeLiveMessage(), liveAck(), sessionRoom(), uniqueIDs() (+2 more)

### Community 70 - "executeAffected"
Cohesion: 0.06
Nodes (30): WithTransaction(), BreakFields, CreateBreakRequest, UpdateBreakRequest, uniquePositiveIDs(), clockMinutes(), CreateShiftRequest, ShiftFields (+22 more)

### Community 71 - "onDataCallback(ptr uintptr) uintptr"
Cohesion: 0.14
Nodes (21): Package-level callback singletons (syscall.NewCallback), CNCConnect(ip, port, dataCb, errCb, machineType) int32, CNCConnect param dataCb (uintptr stdcall OnData(const CncMasterSnapshot*)), CNCConnect param errCb (uintptr stdcall OnErr(int32 code, const char* msg)), CNCConnect param ip (const char*, ANSI NUL-terminated), CNCConnect param port (int32, e.g. 4840), CNCdisconnect(machineId int32), CncCommunication.dll API & Integration Guide (Go Client) - text version (+13 more)

### Community 73 - ".PublishStatus"
Cohesion: 0.16
Nodes (11): LiveSubscribeResponse, EventRoom(), Snapshot, StatusRoom(), TestHubStatusAndEvents(), TestNilHubIgnoresPublishing(), TestReadersKeepTheirCodes(), machineState (+3 more)

### Community 74 - "MachineCycleRepository"
Cohesion: 0.19
Nodes (4): CycleJob, JobProgress, MachineCycleRepository, mapMachineCycleError()

### Community 75 - "TestLiveData"
Cohesion: 0.25
Nodes (7): dialLive(), newLiveTestServer(), TestLiveData(), liveTestClient, liveTestEvent, liveTestServer, TestSessionRevokeClosesSockets()

### Community 76 - "Querier"
Cohesion: 0.17
Nodes (15): SessionConfig, Querier, NewAuthRepository(), NewClienteleRepository(), NewDowntimeReasonRepository(), NewIdleReasonRepository(), NewMachineModeReasonRepository(), NewSessionRepository() (+7 more)

### Community 77 - "0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise"
Cohesion: 0.33
Nodes (5): 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise, Alternatives considered, Consequences, Context, Decision

### Community 78 - "MonitoredMachine"
Cohesion: 0.07
Nodes (35): 1. The big picture, 3. Startup: steps 1 – 4, 4. Find the machines: steps 5 – 9, 6. When data is edited: step 18, 7. Shutdown: steps 19 – 20, 8. Reference, 9. Data Reading Flow (Function Names Only), docs/cnc-communication.md (+27 more)

### Community 79 - "Category"
Cohesion: 0.25
Nodes (5): Category, CategoryRepository, mapCategoryError(), CategoryService, toCategoryResponseError()

### Community 80 - "Event-driven data flow (no polling in client)"
Cohesion: 0.48
Nodes (5): Flow 1: load DLL, register two stdcall callbacks (syscall.NewCallback), Flow 2: CNCConnect starts DLL background worker thread, Flow 3: worker polls controller, assembles snapshot, invokes data callback, Flow 4: callback copies payload, signals renderer via buffered channel, Flow 5: main goroutine renders live ANSI dashboard

### Community 81 - ".Update"
Cohesion: 0.26
Nodes (10): Decision, CustomerDetails, isTimeZone(), isWebsite(), normalizeFilters(), ParseDayStart(), companyProfileFrom(), setCustomerAddress() (+2 more)

### Community 82 - ".GetHomeDashboard"
Cohesion: 0.07
Nodes (39): Context, HomeCycles, HomeFleet, HomeMachine, HomePlan, HomeTime, ReportOEEDay, ReportOEEMachine (+31 more)

### Community 83 - "validDate"
Cohesion: 0.24
Nodes (6): validDate(), ProductionScheduleItemFields, ScheduleDay(), checkJobsOverlap(), shiftSpan(), jobSpan

### Community 84 - "0004. Opaque session token in an HttpOnly cookie"
Cohesion: 0.40
Nodes (4): 0004. Opaque session token in an HttpOnly cookie, Alternatives considered, Consequences, Context

### Community 85 - "Execute"
Cohesion: 0.07
Nodes (13): Execute(), AxisVariable, SessionState, SessionUser, User, AuthRepository, mapAuthError(), MachineDiagnosticsRepository (+5 more)

### Community 86 - "auth_tokens SHA-256 Hashed Sessions (mig"
Cohesion: 0.67
Nodes (3): auth_tokens SHA-256 Hashed Sessions (migration 014), Per-Request Session and User Re-check, ts_session Cookie (HttpOnly, SameSite=Strict)

### Community 88 - "newUserServices"
Cohesion: 0.22
Nodes (13): NewAddressRepository(), NewCompanyProfileRepository(), NewUserProfileRepository(), NewAddressService(), NewCompanyProfileService(), NewUserProfileService(), newUserServices(), TestAddressCRUD() (+5 more)

### Community 89 - "Live data — how a machine value reaches the screen"
Cohesion: 0.13
Nodes (12): 0009. Socket.IO live data: the collector pushes each screen's variables, checked per user, Alternatives considered, Consequences, Context, Adding a variable to a screen, Browser → server, Connecting, Live data — Socket.IO event contract (+4 more)

### Community 93 - "run"
Cohesion: 0.36
Nodes (4): connectFanucCounter(), main(), run(), fanucCounter

### Community 104 - "TestPLCCollector"
Cohesion: 0.26
Nodes (12): NewMachineDiagnosticsHandler(), NewMachinePlcVariableHandler(), NewHub(), NewStatusBoard(), NewMachineDiagnosticsRepository(), MachinePlcVariableRepository, NewMachinePlcVariableRepository(), NewMachineDiagnosticsService() (+4 more)

### Community 105 - "0005. CNC collector runs inside the API process"
Cohesion: 0.33
Nodes (5): 0005. CNC collector runs inside the API process, Alternatives considered, Consequences, Context, Decision

### Community 106 - "0006. Page-wise dashboard endpoints returning only chart fields"
Cohesion: 0.40
Nodes (4): 0006. Page-wise dashboard endpoints returning only chart fields, Alternatives considered, Consequences, Context

### Community 107 - "0011. Ponytail plugin for Claude Code, under this repo's rules"
Cohesion: 0.33
Nodes (5): 0011. Ponytail plugin for Claude Code, under this repo's rules, Alternatives considered, Consequences, Context, Decision

### Community 108 - "ClienteleService"
Cohesion: 0.14
Nodes (10): ClienteleFields, CreateClienteleRequest, UpdateClienteleRequest, validClienteleEmail(), Clientele, ClienteleRepository, mapClienteleError(), clienteleFromFields() (+2 more)

### Community 109 - "newDashboardRouter"
Cohesion: 0.25
Nodes (11): Decision, NewDashboardHandler(), NewReportHandler(), NewMachineCycleRepository(), MachineHealthRepository, NewMachineHealthRepository(), NewDashboardService(), NewMachineCycleService() (+3 more)

### Community 110 - "Live data — how a machine value reaches the screen"
Cohesion: 0.18
Nodes (10): 2. Worker → hub (before the database), 3. Hub → rooms, 4. Socket.IO → browser, Connecting the socket, Files, Live data — how a machine value reaches the screen, Showing a new variable on a screen, Step by step (+2 more)

### Community 111 - "TestMachineLocation"
Cohesion: 0.20
Nodes (11): NewMachineHandler(), equalID(), locationBody(), newOrganizationFixture(), savedLevel(), setCustomerFilters(), TestMachineLocation(), containsMachineID() (+3 more)

### Community 113 - "0025. A machine is saved at one level of its customer's organization; the path above is read, not stored"
Cohesion: 0.40
Nodes (4): 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored, Alternatives considered, Consequences, Context

### Community 114 - "0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman"
Cohesion: 0.33
Nodes (5): 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman, Alternatives considered, Consequences, Context, Decision

### Community 115 - "0002. Layered architecture: handler, DTO, service, repository"
Cohesion: 0.33
Nodes (5): 0002. Layered architecture: handler, DTO, service, repository, Alternatives considered, Consequences, Context, Decision

### Community 116 - "run"
Cohesion: 0.36
Nodes (10): checkNotTaken(), createSuperadmin(), ensureProfile(), execute(), main(), parseFlags(), run(), superadminRoleID() (+2 more)

### Community 117 - "probeNetwork"
Cohesion: 0.29
Nodes (10): TestMachineStateOf(), classifyDialError(), dialPort(), ipCheck(), machineStateOf(), pingHost(), portCheck(), probeNetwork() (+2 more)

### Community 118 - "context.Context"
Cohesion: 0.11
Nodes (8): Step 7 — Listen for database changes, ListenForDatabaseNotifications(), UserState, levelHasMachines(), SessionRepository, levelInMachineFilter(), UserStateRepository, mapUserStateError()

### Community 120 - "0017. Machine accuracy as one shared list, managed by the superadmin"
Cohesion: 0.40
Nodes (4): 0017. Machine accuracy as one shared list, managed by the superadmin, Alternatives considered, Consequences, Context

### Community 122 - "AxisValuesRequest"
Cohesion: 0.21
Nodes (9): AxisPoint, FindAxisSet(), AxisSeries, AxisSet, AxisStats, AxisValuesRequest, AxisValuesResponse, minTimeOf() (+1 more)

### Community 123 - ".checkState"
Cohesion: 0.25
Nodes (3): CreateUserCityRequest, UpdateUserCityRequest, validateUserCity()

### Community 124 - ".GetByID"
Cohesion: 0.07
Nodes (20): Decision, Decision, Decision, CreateMachineRequest, MachineFields, UpdateMachineRequest, validCoordinate(), validHealthIDs() (+12 more)

### Community 126 - "VariableSubscription"
Cohesion: 0.05
Nodes (38): bitWatch, bitWatches, cncBitValue, dllDriver, Driver, slot, Target, VariableNode (+30 more)

### Community 128 - "pathID"
Cohesion: 0.08
Nodes (14): MachineCycleHandler, MachineDiagnosticsHandler, PartHandler, pathID(), targetUserID(), UserCellHandler, UserCityHandler, UserCountryHandler (+6 more)

### Community 129 - "Machine"
Cohesion: 0.12
Nodes (23): Decision, ReportMachine, ReportModeTime, DowntimeReportMachine, DowntimeReportResponse, DowntimeReportSummary, ReportReason, ReportRequest (+15 more)

### Community 130 - "LicenceKeyService"
Cohesion: 0.13
Nodes (11): NewLicenceKey, CreateLicenceKeysRequest, GenerateLicenceKeysRequest, GeneratedLicenceKeys, LicenceKey, LicenceKeyRepository, mapLicenceKeyError(), LicenceKeyService (+3 more)

### Community 131 - "Fixed values and why they are needed"
Cohesion: 0.29
Nodes (7): `CNC_CYCLE_MAX_HOURS` (24 hours), `CNC_STALE_SEC` (30 s) and `CNC_QUIET_SEC` (300 s), `cycleCounterGrace` and `cycleStartGrace` (5 seconds each), `emergencyResetGrace` (2 seconds), Fixed values and why they are needed, `loopMinimumDropFraction` (0.5), `maxPartCountStep` (1)

### Community 132 - ".Create"
Cohesion: 0.33
Nodes (3): CreateUserStateRequest, validateUserState(), toUserStateResponseError()

### Community 133 - ".GetDiagnostics"
Cohesion: 0.09
Nodes (38): 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server, Alternatives considered, Consequences, Context, Decision, Decision, DiagnosticPLCVariable, DiagnosticCheck (+30 more)

### Community 134 - "net/http.ResponseWriter"
Cohesion: 0.06
Nodes (13): validator, BranchHandler, CategoryHandler, LicenceKeyHandler, MachineAccuracyHandler, MachineModeReasonHandler, MachineModelHandler, OperatorTaskHandler (+5 more)

### Community 136 - "31. Deployment in Windows containers on Docker Desktop"
Cohesion: 0.33
Nodes (6): 31. Deployment in Windows containers on Docker Desktop, Alternatives considered, Consequences, Context, Decision, Status

### Community 137 - "What a screen asks for (subscribing)"
Cohesion: 0.33
Nodes (4): How the variable list works, What a screen asks for (subscribing), What the server reads (the machine's variable list), LiveSubscribeRequest

### Community 138 - "uniqueSuffix"
Cohesion: 0.21
Nodes (26): CrossOrigin(), Logger(), Recoverer(), asTestUser(), authRequest(), createAuthTestUser(), login(), newAuthRouter() (+18 more)

### Community 139 - ".readNodeIDs"
Cohesion: 0.40
Nodes (4): PlcNodeTestResult, PlcNodeTestResponse, plcValueOf(), waitForFirstValues()

### Community 140 - "plcwatch/main.go"
Cohesion: 0.13
Nodes (23): PMCAddress, ParsePMCAddress(), TestParsePMCAddress(), checkPlcNodeID(), TestPlcNodeIDsRequest, UpdatePlcNodeIDRequest, TestCheckPlcNodeID(), cncBitValue (+15 more)

### Community 141 - "readReportRequest"
Cohesion: 0.47
Nodes (3): queryIDList(), ReportHandler, readReportRequest()

### Community 142 - "go_pkg_os"
Cohesion: 0.13
Nodes (8): Paths, main(), EnsureCertificates(), existingCertificateExpiry(), generateCertificates(), writePEM(), Init(), InitFile()

### Community 143 - "0008. "Log in as customer" uses a separate session with a path-scoped cookie"
Cohesion: 0.40
Nodes (4): 0008. "Log in as customer" uses a separate session with a path-scoped cookie, Alternatives considered, Consequences, Context

### Community 144 - "0034-plc-variables-through-dll-readanybitdata.md"
Cohesion: 0.10
Nodes (17): 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector, Alternatives considered, Consequences, Context, 0022. Test PLC node IDs in a short OPC UA session of their own, Alternatives considered, Consequences, Context (+9 more)

### Community 145 - "4. Step-by-step"
Cohesion: 0.13
Nodes (14): 1. Why, and what today looks like, 2. Scope, 3. Design decisions (put these in the ADR), 4. Step-by-step, 5. Later, not in this task, 6. Rules the implementer must keep, RabbitMQ telemetry queue: step-by-step implementation guide, Step 10: Documentation (same task, before saying done) (+6 more)

### Community 146 - "MachineTelemetryService"
Cohesion: 0.07
Nodes (14): Step 5 — Prepare the database, MachineModesResponse, MachineEvent, MachineLiveStatus, MachineModeStatus, ModeChange, OpenModePeriod, MachineTelemetryRepository (+6 more)

### Community 148 - "0010. Machine access by an organization filter, worked out on every request"
Cohesion: 0.40
Nodes (4): 0010. Machine access by an organization filter, worked out on every request, Alternatives considered, Consequences, Context

### Community 149 - "0014. Session modes and the login conflict, on the existing auth_tokens sessions"
Cohesion: 0.40
Nodes (4): 0014. Session modes and the login conflict, on the existing auth_tokens sessions, Alternatives considered, Consequences, Context

### Community 150 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.40
Nodes (5): 30. Telemetry queue messages are gzip-compressed, Alternatives considered, Consequences, Context, Status

### Community 151 - "33. Report endpoints computed in Go with the dashboard rules"
Cohesion: 0.40
Nodes (4): 33. Report endpoints computed in Go with the dashboard rules, Alternatives considered, Consequences, Status

### Community 152 - "RoleService"
Cohesion: 0.33
Nodes (3): Role, mapRoleError(), toRoleResponseError()

### Community 153 - "0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch)"
Cohesion: 0.40
Nodes (4): 0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch), Alternatives considered, Consequences, Context

### Community 154 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.50
Nodes (4): 0015. Operator tasks: a shared task list, assigned per customer and machine model, Alternatives considered, Consequences, Context

### Community 155 - "0029. Telemetry queue batches are stored with COPY"
Cohesion: 0.50
Nodes (4): 0029. Telemetry queue batches are stored with COPY, Alternatives considered, Consequences, Context

### Community 159 - "0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes"
Cohesion: 0.18
Nodes (9): 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes, Alternatives considered, Consequences, Context, 0019. Axis values: every stored value when it fits, and zoom by loading the window again, Alternatives considered, Consequences, Context (+1 more)

### Community 163 - "LocationRepository"
Cohesion: 0.50
Nodes (3): mapLocationError(), NewLocationRepository(), LocationRepository

## Ambiguous Edges - Review These
- `CncCommunication.dll (32-bit vendor DLL)` → `FanucCncCommunication.dll`  [AMBIGUOUS]
  docs/setup-guide.txt · relation: semantically_similar_to
- `Machines API (/machines)` → `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`  [AMBIGUOUS]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf · relation: conceptually_related_to

## Knowledge Gaps
- **34 isolated node(s):** `Driver`, `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse`, `Test Auth (asTestUser, tests/auth_test.go)` (+29 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 308 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CNC Data Collection Flow` connect `MonitoredMachine` to `Worker (internal/monitor/worker.go)`, `Live data — how a machine value reaches the screen`, `worker`?**
  _High betweenness centrality (0.116) - this node is a cross-community bridge._
- **What connects `Driver`, `7th-sense-server`, `middleware.RequireRole / routes.adminOnly` to the rest of the system?**
  _34 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TestTelemetryLoad` be split into smaller, more focused modules?**
  _Cohesion score 0.09103840682788052 - nodes in this community are weakly interconnected._
- **Why does `2. All steps at a glance` connect `worker` to `MonitoredMachine`, `config.go`, `VariableSubscription`, `github.com/jackc/pgx/v5/pgxpool.Pool`?**
  _High betweenness centrality (0.097) - this node is a cross-community bridge._
- **Should `telemetry_load_test.go` be split into smaller, more focused modules?**
  _Cohesion score 0.06660006660006661 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `CncCommunication.dll (32-bit vendor DLL)` and `FanucCncCommunication.dll`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Machines API (/machines)` and `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._