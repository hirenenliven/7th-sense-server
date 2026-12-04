# Graph Report - 7th-sense-server  (2026-12-04)

## Corpus Check
- 412 files · ~361,603 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 5, .toml 1)

## Summary
- 3710 nodes · 34800 edges · 152 communities (129 shown, 23 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 1579 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `145f1229`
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
- HolidayService
- config.go
- UserCountryRepository
- plcWorker
- worker
- Hub
- DashboardHandler
- mode-chart.js
- MachineRepository
- PartService
- net/http.ServeMux
- UserShopService
- SessionService
- §10 Diagnostics & Troubleshooting
- OperatorTaskService
- decideMachineMode
- statusRecorder
- BrandRepository
- .GetHomeDashboard
- UserSupervisorService
- TelemetryQueue
- .startSession
- Worker (internal/monitor/worker.go)
- .GetProductionReport
- run
- UserService
- DowntimeReasonService
- 30. Telemetry queue messages are gzip-compressed
- 0016. A Task List screen for the operator tasks' master list
- pathID
- CncCommunication.dll API & Integration G
- UserCellService
- Break
- CncCommunication.dll API & Integration G
- 0022. Test PLC node IDs in a short OPC UA session of their own
- UserStateRepository
- MachineAccuracyRepository
- NewError
- Machines API (/machines)
- testing.T
- ProductionScheduleRepository
- time.Time
- BranchService
- executeAffected
- MachineCycleRepository
- newDashboardRouter
- 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log
- OEEReportResponse
- UserLocationService
- SessionHandler
- UserProfileRepository
- Test list
- 0001. Go standard library net/http, no web framework
- 0003. PostgreSQL with pgx and hand-written SQL
- .Update
- downtimeTally
- 32. Database, queue and web front in Linux containers, server native on Windows
- MachineModelRepository
- README.md
- LiveHandler
- Shift
- onDataCallback(ptr uintptr) uintptr
- VariableConfig
- Decision
- .validate
- UserLineService
- 0008. "Log in as customer" uses a separate session with a path-scoped cookie
- 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise
- MonitoredMachine
- TelemetryQueue
- Event-driven data flow (no polling in client)
- MachineCycleListRequest
- DashboardService
- ProductionScheduleService
- 0004. Opaque session token in an HttpOnly cookie
- Execute
- auth_tokens SHA-256 Hashed Sessions (mig
- .validate
- Live data — how a machine value reaches the screen
- Create Customer in One Transaction (user
- 7th-sense-server
- Fixed values and why they are needed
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
- AuthUser
- 0010. Machine access by an organization filter, worked out on every request
- 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server
- 0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch)
- user_access_test.go
- 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored
- 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman
- 0002. Layered architecture: handler, DTO, service, repository
- run
- 0014. Session modes and the login conflict, on the existing auth_tokens sessions
- context.Context
- nodeList
- 0017. Machine accuracy as one shared list, managed by the superadmin
- MachineHealthRepository
- MachineModeStatus
- .GetByID
- shiftsWithBreaks
- VariableSubscription
- SessionRevokedError
- pathID
- OpenModePeriod
- LicenceKeyService
- ProductionReportResponse
- 33. Report endpoints computed in Go with the dashboard rules
- .GetDiagnostics
- net/http.ResponseWriter
- 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector
- validText
- uniqueSuffix
- plcwatch/main.go
- logger/logger.go
- 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor
- MachineTelemetryService
- MachineTelemetryRepository
- 0024-rabbitmq-telemetry-queue.md
- RoleService
- ownCompanyCustomer
- .validate
- 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes
- LocationRepository
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- UserStateService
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
- `Context` --references--> `LoadDriver()`  [INFERRED]
  docs/adr/0032-linux-containers-with-native-server.md → internal/cnc/cnc.go
- `Consequences` --references--> `VariableSubscriber`  [INFERRED]
  docs/adr/0034-plc-variables-through-dll-readanybitdata.md → internal/cnc/variable_subscription.go
- `Step 7: Wiring, start and stop order` --references--> `Supervisor`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/collector/supervisor.go
- `Alternatives considered` --references--> `RabbitMQConfig`  [INFERRED]
  docs/adr/0028-telemetry-queue-settings-from-env.md → internal/config/config.go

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

## Communities (152 total, 23 thin omitted)

### Community 0 - "TestTelemetryLoad"
Cohesion: 0.08
Nodes (37): 0027. Telemetry queue under overload: larger confirm groups, the writers' own database pool; the 2 lakh values/s ceiling, Alternatives considered (each needs a decision first), Consequences, Context, Decision, What no setting or code change can reach on this disk, 1. What the script does, 2. Before every run (+29 more)

### Community 1 - "newUserServices"
Cohesion: 0.22
Nodes (13): NewAddressRepository(), NewCompanyProfileRepository(), NewUserProfileRepository(), NewAddressService(), NewCompanyProfileService(), NewUserProfileService(), newUserServices(), TestAddressCRUD() (+5 more)

### Community 2 - "telemetry_load_test.go"
Cohesion: 0.08
Nodes (31): Decision, RabbitMQConfig, liveRefreshInterval(), DeadLetterQueue(), declareTopology(), dial(), openChannel(), queueDeclareError() (+23 more)

### Community 3 - "ControllerService"
Cohesion: 0.19
Nodes (4): Controller, ControllerRepository, mapControllerError(), toControllerResponseError()

### Community 4 - ".Validate"
Cohesion: 0.18
Nodes (14): UpdateThemeRequest, MachineFilter, UpdateUserRequest, normalizeTheme(), TestCreateUserRequestValidate(), TestCreateUserRequestValidateDropsDuplicateMachines(), TestCreateUserRequestValidateNormalizes(), TestCustomerFiltersValidate() (+6 more)

### Community 5 - "Product"
Cohesion: 0.16
Nodes (9): CreateProductRequest, UpdateProductRequest, validateProductFields(), Product, ProductRepository, mapProductError(), ProductService, productImageOrDefault() (+1 more)

### Community 6 - "apidocs/main.go"
Cohesion: 0.09
Nodes (34): request, Paths, EnsureCertificates(), existingCertificateExpiry(), generateCertificates(), writePEM(), addExamples(), atoi() (+26 more)

### Community 7 - "MachineModeReasonService"
Cohesion: 0.13
Nodes (14): CreateMachineModeReasonRequest, MachineModeReasonFields, MachineModeReasonsResponse, UpdateMachineModeReasonRequest, MachineModeReason, ReasonPeriod, MachineModeReasonRepository, mapMachineModeReasonError() (+6 more)

### Community 8 - "api_helpers_test.go"
Cohesion: 0.38
Nodes (10): cncMasterSnapshot, LanguageResponse, MachineLocationFiltersResponse, RevokeSessionsResponse, ThemeResponse, authUserKey, loginAsKey, sessionIDKey (+2 more)

### Community 9 - "CncMasterSnapshot (34,440 bytes, #pragma"
Cohesion: 0.09
Nodes (47): CncMasterSnapshot (34,440 bytes, #pragma pack(8), x86), AbsPos ([5]float64, Inches / Degrees, Work Coordinate System (WCS) positions), ActiveGCode ([16]byte, ASCII, Currently active G-code group), ActiveProgPath ([256]byte, ASCII Path, Storage path of active NC artifact), AlarmMsg ([128]byte, UTF-8 / ASCII, Alarm description message), AlarmNo (int32, Code (0 = OK), Primary alarm or fault number), AxisLoadXPercentage (int16, Percent (%), Servo X axis drive load (AxisLoadX/Y/ZPercentage)), AxisLoadYPercentage (int16, Percent (%), Servo Y axis drive load (AxisLoadX/Y/ZPercentage)) (+39 more)

### Community 10 - "HolidayService"
Cohesion: 0.17
Nodes (9): CreateHolidayRequest, HolidayFields, UpdateHolidayRequest, Holiday, HolidayRepository, mapHolidayError(), HolidayService, holidayFromFields() (+1 more)

### Community 11 - "config.go"
Cohesion: 0.06
Nodes (46): main(), run(), MachineSelection, 0024. Telemetry rows through a RabbitMQ queue, written in batches, Alternatives considered, Consequences, Context, Load test after migration 039 (2026-11-23) (+38 more)

### Community 12 - "UserCountryRepository"
Cohesion: 0.27
Nodes (3): UserCountry, UserCountryRepository, mapUserCountryError()

### Community 13 - "plcWorker"
Cohesion: 0.10
Nodes (15): Decision, Step 6: Workers publish instead of writing, ReadsPLCVariables(), samePLCConnection(), changedReads(), newPlcWorker(), previousText(), TestChangedReads() (+7 more)

### Community 14 - "worker"
Cohesion: 0.06
Nodes (32): 5. Connect and collect, per machine: steps 10 – 17, Retry and timing summary, Step 10 — Get ready to connect, Step 11 — Connect, a few machines at a time, Step 14 — The data collection loop, Step 15 — Store the reading, Step 16 — Every second: dead connection check and live status, Step 17 — Disconnect and try again (+24 more)

### Community 15 - "Hub"
Cohesion: 0.07
Nodes (38): 2. Worker → hub (before the database), 3. Hub → rooms, 4. Socket.IO → browser, Connecting the socket, Files, How the variable list works, Live data — how a machine value reaches the screen, Showing a new variable on a screen (+30 more)

### Community 16 - "DashboardHandler"
Cohesion: 0.15
Nodes (7): axisValuesQuery(), dashboardQuery(), DashboardHandler, queryIDList(), readDashboardRequest(), ReportHandler, readReportRequest()

### Community 17 - "mode-chart.js"
Cohesion: 0.10
Nodes (64): card(), cell(), chartData(), chartRows(), countByGroup(), currentSpan(), currentWindow(), cycleData() (+56 more)

### Community 18 - "MachineRepository"
Cohesion: 0.15
Nodes (8): Decision, Decision, validOrganizationPath(), MachineScope, OrganizationPath, accessibleMachine(), MachineRepository, mapMachineError()

### Community 19 - "PartService"
Cohesion: 0.12
Nodes (14): CreatePartRequest, PartFields, UpdatePartRequest, ValidPartDrawingFile(), Part, PartProcess, PartSubProgram, PartRepository (+6 more)

### Community 20 - "net/http.ServeMux"
Cohesion: 0.12
Nodes (42): Decision, RequireRole(), registerAuthRoutes(), registerBranchRoutes(), registerBrandRoutes(), registerBreakRoutes(), registerCategoryRoutes(), registerClienteleRoutes() (+34 more)

### Community 21 - "UserShopService"
Cohesion: 0.16
Nodes (8): CreateUserShopRequest, UpdateUserShopRequest, validateUserShop(), UserShop, UserShopRepository, mapUserShopError(), UserShopService, toUserShopResponseError()

### Community 22 - "SessionService"
Cohesion: 0.07
Nodes (17): describeDevice(), SessionConflictResponse, SessionResponse, NewSessionResponse(), NewSessionResponses(), CreateUserCityRequest, UpdateUserCityRequest, validateUserCity() (+9 more)

### Community 23 - "§10 Diagnostics & Troubleshooting"
Cohesion: 0.12
Nodes (24): Check mode: go run sinumerik_client.go check (OPC UA node existence report), Go Client (sinumerik_client.go, callback -> copy -> render), Prerequisite: 32-bit x86 DLL, compile Go with GOARCH=386, Prerequisite: SIEMENS_USER / SIEMENS_PASS env vars before CNCConnect, Run: go run sinumerik_client.go (live dashboard), §3.1 Environment & Prerequisites, §8 Running the Go Client, §10 Diagnostics & Troubleshooting (+16 more)

### Community 24 - "OperatorTaskService"
Cohesion: 0.09
Nodes (15): CreateMaintenanceTaskRequest, CreateOperatorTaskRequest, OperatorTaskFields, UpdateMaintenanceTaskRequest, UpdateOperatorTaskRequest, MaintenanceTask, OperatorTask, MaintenanceTaskRepository (+7 more)

### Community 25 - "decideMachineMode"
Cohesion: 0.16
Nodes (18): decideMachineMode(), holdReason(), machineStateFromReading(), numberingEngine(), programStateFromProcStatus(), ncReading(), TestDecideMachineMode(), TestDecideMachineModeConditions() (+10 more)

### Community 27 - "BrandRepository"
Cohesion: 0.07
Nodes (17): CreateBrandRequest, UpdateBrandRequest, validateCatalogFields(), CreateCategoryRequest, UpdateCategoryRequest, CreateControllerRequest, UpdateControllerRequest, validateControllerFields() (+9 more)

### Community 28 - ".GetHomeDashboard"
Cohesion: 0.11
Nodes (18): HomeCycles, HomeFleet, HomeMachine, HomePlan, HomeTime, HomeDashboardResponse, HomeHour, HomeModeCount (+10 more)

### Community 29 - "UserSupervisorService"
Cohesion: 0.16
Nodes (8): CreateUserSupervisorRequest, UpdateUserSupervisorRequest, validateUserSupervisor(), UserSupervisor, UserSupervisorRepository, mapUserSupervisorError(), UserSupervisorService, toUserSupervisorResponseError()

### Community 30 - "TelemetryQueue"
Cohesion: 0.07
Nodes (37): 30. Telemetry queue messages are gzip-compressed, Alternatives considered, Consequences, Context, Decision, Status, Step 2: Message model, LiveValue (+29 more)

### Community 31 - ".startSession"
Cohesion: 0.13
Nodes (11): LoginRequest, SessionClient, hashToken(), newLoginAsKey(), newSessionToken(), sessionIDs(), truncate(), newLoginThrottle() (+3 more)

### Community 32 - "Worker (internal/monitor/worker.go)"
Cohesion: 0.06
Nodes (29): CNC Data Collection (in-process), writeLog CNC Log Types and Switches, .env Configuration (internal/config), Health Mode History API (public), 7th Sense Server Claude Context, response.SendResponse Format, User CRUD Golden Reference, CncCommunication.dll (32-bit vendor DLL) (+21 more)

### Community 33 - ".GetProductionReport"
Cohesion: 0.16
Nodes (14): Decision, ReportRequest, NewReportMachine(), Machine, addPartCycle(), addPrograms(), addShiftCycle(), ReportService (+6 more)

### Community 34 - "run"
Cohesion: 0.04
Nodes (150): run(), Decision, Handler(), NewSupervisor(), SessionConfig, Querier, NewAuthHandler(), NewBranchHandler() (+142 more)

### Community 35 - "UserService"
Cohesion: 0.06
Nodes (30): Decision, CustomerDetails, UserListFilter, UserResponse, isTimeZone(), isWebsite(), normalizeFilters(), ParseDayStart() (+22 more)

### Community 36 - "DowntimeReasonService"
Cohesion: 0.17
Nodes (9): CreateDowntimeReasonRequest, DowntimeReasonFields, UpdateDowntimeReasonRequest, DowntimeReason, DowntimeReasonRepository, mapDowntimeReasonError(), downtimeReasonFromFields(), DowntimeReasonService (+1 more)

### Community 37 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.18
Nodes (9): 2026-11-26: 40,000 values/s target (ADR 0030), 2026-11-26: ceiling check, 5 minutes at 60,000 values/s, 2026-11-26: verification run, 5 minutes at 40,000 values/s, `.env` settings these results used, How to read the result, How to run, Results log, Telemetry load test results (+1 more)

### Community 38 - "0016. A Task List screen for the operator tasks' master list"
Cohesion: 0.40
Nodes (5): 0016. A Task List screen for the operator tasks' master list, Alternatives considered, Consequences, Context, Decision

### Community 39 - "pathID"
Cohesion: 0.07
Nodes (16): BreakHandler, ClienteleHandler, DowntimeReasonHandler, NewDowntimeReasonHandler(), HolidayHandler, IdleReasonHandler, MachineCycleHandler, MachineHandler (+8 more)

### Community 40 - "CncCommunication.dll API & Integration G"
Cohesion: 0.22
Nodes (18): CncCommunication.dll (C++ core runtime, x86, OPC UA inside), Fanuc profile (engine 1, port 8193, Fwlib32.dll + fwlibe1.dll), Fwlib32.dll (Fanuc FOCAS2), fwlibe1.dll (Fanuc FOCAS2), libcrypto-3.dll (OpenSSL), libssl-3.dll (OpenSSL), Engine 1: Fanuc (FOCAS2 Ethernet, fwlib32), OPC UA (Siemens transport, port 4840) (+10 more)

### Community 41 - "UserCellService"
Cohesion: 0.15
Nodes (9): CreateUserCellRequest, UpdateUserCellRequest, validateUserCell(), NewUserCellHandler(), UserCell, UserCellRepository, mapUserCellError(), UserCellService (+1 more)

### Community 42 - "Break"
Cohesion: 0.20
Nodes (6): Break, BreakRepository, mapBreakError(), breakFromFields(), BreakService, toBreakResponseError()

### Community 43 - "CncCommunication.dll API & Integration G"
Cohesion: 0.13
Nodes (23): client_cert.der/.pem (X.509 client cert for Siemens OPC UA), client_key.der/.pem (client private key), CNCConnect param machineType (int32 engine id, see §4.2), Engine 0: Simulator (local loopback mock engine), Engine 2: Siemens (Sinumerik OPC UA, active profile), Engine 3: Syntec (Open API / TCP), Engine 4: Mitsubishi (driver not specified), Machine identifier mapping (engine id enum 0-4) (+15 more)

### Community 44 - "0022. Test PLC node IDs in a short OPC UA session of their own"
Cohesion: 0.29
Nodes (7): 0022. Test PLC node IDs in a short OPC UA session of their own, Alternatives considered, Consequences, Context, Decision, plcErrorHint(), plcVerdict()

### Community 45 - "UserStateRepository"
Cohesion: 0.27
Nodes (3): UserState, UserStateRepository, mapUserStateError()

### Community 46 - "MachineAccuracyRepository"
Cohesion: 0.19
Nodes (5): MachineAccuracyRequest, MachineAccuracy, MachineAccuracyRepository, mapMachineAccuracyError(), toMachineAccuracyResponseError()

### Community 47 - "NewError"
Cohesion: 0.13
Nodes (13): CreateAddressRequest, UpdateAddressRequest, UpdateLanguageRequest, UpdateLicenceKeyRequest, validDuration(), ValidLicenceKey(), NewError(), newResponse() (+5 more)

### Community 48 - "Machines API (/machines)"
Cohesion: 0.16
Nodes (18): Clienteles API, Company Scope (companyOwner / ownCompanyCustomer), Current User API (/me theme, language), Customer Display Names (customerName / companyName), Holidays API, Licence Keys API, Machine Catalog Brand-Controller-Model, Machines API (/machines) (+10 more)

### Community 49 - "testing.T"
Cohesion: 0.06
Nodes (125): TestBitValueLayout(), TestSnapshotModeFieldOffsets(), TestSnapshotSize(), CreateUserRequest, TestParseDayStart(), TestPLCSection(), engineOf(), expectDiagnostic() (+117 more)

### Community 50 - "ProductionScheduleRepository"
Cohesion: 0.12
Nodes (12): WithTransaction(), MachineDayQuantity, MachineQuantity, ProductionSchedule, ProductionScheduleItem, ProductionScheduleRepository, mapProductionScheduleError(), ProductionScheduleService (+4 more)

### Community 51 - "time.Time"
Cohesion: 0.07
Nodes (30): DiagnosticPLCVariable, HomeAlarm, PlcNodeTestResult, TimelinePeriod, VirtualScreenCycle, VirtualScreenLive, ModeTimelineResponse, ModeTotalsResponse (+22 more)

### Community 52 - "BranchService"
Cohesion: 0.16
Nodes (9): CreateBranchRequest, UpdateBranchRequest, validateBranchFields(), Branch, BranchRepository, mapBranchError(), cityOwner(), BranchService (+1 more)

### Community 53 - "executeAffected"
Cohesion: 0.16
Nodes (3): ClienteleRepository, mapClienteleError(), executeAffected()

### Community 54 - "MachineCycleRepository"
Cohesion: 0.12
Nodes (11): One running cycle per machine, MachineCyclesResponse, NewMachineCycleHandler(), CycleJob, MachineCycle, JobProgress, MachineCycleRepository, mapMachineCycleError() (+3 more)

### Community 55 - "newDashboardRouter"
Cohesion: 0.43
Nodes (7): NewDashboardHandler(), mustDecode(), newDashboardRouter(), TestAxisValues(), TestDashboardCharts(), TestHomeDashboard(), TestVirtualScreen()

### Community 56 - "0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log"
Cohesion: 0.33
Nodes (5): 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log, Alternatives considered, Consequences, Context, Decision

### Community 57 - "OEEReportResponse"
Cohesion: 0.48
Nodes (7): ReportOEEDay, ReportOEEMachine, ReportOEEShift, OEEReportResponse, ReportOEE, NewReportOEE(), reportOEE()

### Community 58 - "UserLocationService"
Cohesion: 0.16
Nodes (8): CreateUserLocationRequest, UpdateUserLocationRequest, validateUserLocation(), UserLocation, UserLocationRepository, mapUserLocationError(), UserLocationService, toUserLocationResponseError()

### Community 60 - "UserProfileRepository"
Cohesion: 0.19
Nodes (5): UserProfile, UserProfileRepository, mapProfileError(), toUserProfileResponseError(), UserProfileService

### Community 61 - "Test list"
Cohesion: 0.05
Nodes (38): 1. The rows are consistent (SQL, no machine needed), 2. The rows agree with the mode log (SQL), 3. The raw signals around one cycle (telemetry and logs), 4. At the machine (floor test), Before the tests (once), Check query, Completed, Floor tests on the HUMA panel (Fanuc) (+30 more)

### Community 62 - "0001. Go standard library net/http, no web framework"
Cohesion: 0.33
Nodes (5): 0001. Go standard library net/http, no web framework, Alternatives considered, Consequences, Context, Decision

### Community 63 - "0003. PostgreSQL with pgx and hand-written SQL"
Cohesion: 0.33
Nodes (5): 0003. PostgreSQL with pgx and hand-written SQL, Alternatives considered, Consequences, Context, Decision

### Community 64 - ".Update"
Cohesion: 0.29
Nodes (3): Decision, MachineModelRequest, toMachineModelResponseError()

### Community 65 - "downtimeTally"
Cohesion: 0.17
Nodes (15): ReportMachine, ReportModeTime, DowntimeReportMachine, DowntimeReportResponse, DowntimeReportSummary, ReportReason, ReportStop, ReportTimeDay (+7 more)

### Community 66 - "32. Database, queue and web front in Linux containers, server native on Windows"
Cohesion: 0.33
Nodes (6): 32. Database, queue and web front in Linux containers, server native on Windows, Alternatives considered, Consequences, Context, Decision, Status

### Community 67 - "MachineModelRepository"
Cohesion: 0.31
Nodes (3): MachineModel, MachineModelRepository, mapMachineModelError()

### Community 68 - "README.md"
Cohesion: 0.20
Nodes (5): 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go, Alternatives considered, Consequences, Context, Architecture Decision Records

### Community 69 - "LiveHandler"
Cohesion: 0.07
Nodes (24): Decision, liveSocket, liveSubscription, LiveSessionExpired, AuthHandler, channelRoom(), closeLiveSocket(), decodeLiveMessage() (+16 more)

### Community 70 - "Shift"
Cohesion: 0.20
Nodes (12): CreateShiftRequest, ShiftFields, UpdateShiftRequest, Shift, ShiftBreak, NewBreakRepository(), ShiftRepository, mapShiftError() (+4 more)

### Community 71 - "onDataCallback(ptr uintptr) uintptr"
Cohesion: 0.14
Nodes (21): Package-level callback singletons (syscall.NewCallback), CNCConnect(ip, port, dataCb, errCb, machineType) int32, CNCConnect param dataCb (uintptr stdcall OnData(const CncMasterSnapshot*)), CNCConnect param errCb (uintptr stdcall OnErr(int32 code, const char* msg)), CNCConnect param ip (const char*, ANSI NUL-terminated), CNCConnect param port (int32, e.g. 4840), CNCdisconnect(machineId int32), CncCommunication.dll API & Integration Guide (Go Client) - text version (+13 more)

### Community 72 - "VariableConfig"
Cohesion: 0.24
Nodes (7): VariableConfig, formatPreviousValue(), formatValue(), newValueChangeLog(), boundVariable, valueChange, valueChangeLog

### Community 73 - "Decision"
Cohesion: 0.40
Nodes (6): Decision, FinishCyclesSummary, FinishedCycle, FinishCyclesResponse, NewFinishCyclesSummary(), NewFinishedCycle()

### Community 74 - ".validate"
Cohesion: 0.47
Nodes (3): BreakFields, CreateBreakRequest, UpdateBreakRequest

### Community 75 - "UserLineService"
Cohesion: 0.16
Nodes (8): CreateUserLineRequest, UpdateUserLineRequest, validateUserLine(), UserLine, UserLineRepository, mapUserLineError(), UserLineService, toUserLineResponseError()

### Community 76 - "0008. "Log in as customer" uses a separate session with a path-scoped cookie"
Cohesion: 0.40
Nodes (4): 0008. "Log in as customer" uses a separate session with a path-scoped cookie, Alternatives considered, Consequences, Context

### Community 77 - "0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise"
Cohesion: 0.33
Nodes (5): 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise, Alternatives considered, Consequences, Context, Decision

### Community 78 - "MonitoredMachine"
Cohesion: 0.06
Nodes (46): connectFanucCounter(), main(), run(), 31. Deployment in Windows containers on Docker Desktop, Alternatives considered, Consequences, Context, Decision (+38 more)

### Community 79 - "TelemetryQueue"
Cohesion: 0.16
Nodes (5): Supervisor, TelemetryQueue, roundToTenth(), writerCounts, writerStats

### Community 80 - "Event-driven data flow (no polling in client)"
Cohesion: 0.48
Nodes (5): Flow 1: load DLL, register two stdcall callbacks (syscall.NewCallback), Flow 2: CNCConnect starts DLL background worker thread, Flow 3: worker polls controller, assembles snapshot, invokes data callback, Flow 4: callback copies payload, signals renderer via buffered channel, Flow 5: main goroutine renders live ANSI dashboard

### Community 82 - "DashboardService"
Cohesion: 0.14
Nodes (24): Context, CycleCountRow, DashboardRequest, MachineSummary, MachineTimeRow, OEEResponse, OEERow, NewMachineSummary() (+16 more)

### Community 83 - "ProductionScheduleService"
Cohesion: 0.18
Nodes (10): validDate(), CreateProductionScheduleRequest, ProductionScheduleFields, ProductionScheduleItemFields, UpdateProductionScheduleRequest, ScheduleDay(), asInvalidSelection(), checkJobsOverlap() (+2 more)

### Community 84 - "0004. Opaque session token in an HttpOnly cookie"
Cohesion: 0.40
Nodes (4): 0004. Opaque session token in an HttpOnly cookie, Alternatives considered, Consequences, Context

### Community 85 - "Execute"
Cohesion: 0.16
Nodes (6): Execute(), SessionState, User, AuthRepository, mapAuthError(), mapUserError()

### Community 86 - "auth_tokens SHA-256 Hashed Sessions (mig"
Cohesion: 0.67
Nodes (3): auth_tokens SHA-256 Hashed Sessions (migration 014), Per-Request Session and User Re-check, ts_session Cookie (HttpOnly, SameSite=Strict)

### Community 88 - ".validate"
Cohesion: 0.47
Nodes (3): CreateIdleReasonRequest, IdleReasonFields, UpdateIdleReasonRequest

### Community 89 - "Live data — how a machine value reaches the screen"
Cohesion: 0.13
Nodes (12): 0009. Socket.IO live data: the collector pushes each screen's variables, checked per user, Alternatives considered, Consequences, Context, Adding a variable to a screen, Browser → server, Connecting, Live data — Socket.IO event contract (+4 more)

### Community 93 - "Fixed values and why they are needed"
Cohesion: 0.29
Nodes (7): `CNC_CYCLE_MAX_HOURS` (24 hours), `CNC_STALE_SEC` (30 s) and `CNC_QUIET_SEC` (300 s), `cycleCounterGrace` and `cycleStartGrace` (5 seconds each), `emergencyResetGrace` (2 seconds), Fixed values and why they are needed, `loopMinimumDropFraction` (0.5), `maxPartCountStep` (1)

### Community 104 - "TestPLCCollector"
Cohesion: 0.16
Nodes (19): Decision, VariableSubscriber, NewMachineDiagnosticsHandler(), NewMachinePlcVariableHandler(), NewPlcCollector(), MachineStatus, StatusBoard, NewStatusBoard() (+11 more)

### Community 105 - "0005. CNC collector runs inside the API process"
Cohesion: 0.33
Nodes (5): 0005. CNC collector runs inside the API process, Alternatives considered, Consequences, Context, Decision

### Community 106 - "0006. Page-wise dashboard endpoints returning only chart fields"
Cohesion: 0.40
Nodes (4): 0006. Page-wise dashboard endpoints returning only chart fields, Alternatives considered, Consequences, Context

### Community 107 - "0011. Ponytail plugin for Claude Code, under this repo's rules"
Cohesion: 0.33
Nodes (5): 0011. Ponytail plugin for Claude Code, under this repo's rules, Alternatives considered, Consequences, Context, Decision

### Community 108 - "AuthUser"
Cohesion: 0.19
Nodes (9): LoginAsResponse, OperatorJobFilter, AuthUser, Clientele, OperatorJob, clienteleFromFields(), ClienteleService, toClienteleResponseError() (+1 more)

### Community 109 - "0010. Machine access by an organization filter, worked out on every request"
Cohesion: 0.40
Nodes (4): 0010. Machine access by an organization filter, worked out on every request, Alternatives considered, Consequences, Context

### Community 110 - "0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server"
Cohesion: 0.40
Nodes (4): 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server, Alternatives considered, Consequences, Context

### Community 111 - "0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch)"
Cohesion: 0.50
Nodes (4): 0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch), Alternatives considered, Consequences, Context

### Community 112 - "user_access_test.go"
Cohesion: 0.35
Nodes (7): LicenceKeyDuration, LiveAccessChanged, LiveUnsubscribeRequest, licenceKeyDurations(), Envelope, liveValues, subscribeAnswer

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

### Community 117 - "0014. Session modes and the login conflict, on the existing auth_tokens sessions"
Cohesion: 0.29
Nodes (6): 0014. Session modes and the login conflict, on the existing auth_tokens sessions, Alternatives considered, Consequences, Context, Decision, ParseUserAgent()

### Community 118 - "context.Context"
Cohesion: 0.15
Nodes (4): SessionUser, levelHasMachines(), SessionRepository, levelInMachineFilter()

### Community 120 - "0017. Machine accuracy as one shared list, managed by the superadmin"
Cohesion: 0.40
Nodes (4): 0017. Machine accuracy as one shared list, managed by the superadmin, Alternatives considered, Consequences, Context

### Community 122 - "MachineHealthRepository"
Cohesion: 0.13
Nodes (14): Decision, AxisPoint, FindAxisSet(), AxisSeries, AxisSet, AxisStats, AxisValuesRequest, AxisValuesResponse (+6 more)

### Community 124 - ".GetByID"
Cohesion: 0.08
Nodes (22): Decision, PlcReaderResponse, CreateMachineRequest, MachineFields, UpdateMachineRequest, validCoordinate(), validHealthIDs(), validIPv4() (+14 more)

### Community 125 - "shiftsWithBreaks"
Cohesion: 0.60
Nodes (5): clockMinutes(), MinutesBetween(), checkBreaksFit(), minutesFromShiftStart(), shiftsWithBreaks()

### Community 126 - "VariableSubscription"
Cohesion: 0.05
Nodes (38): bitWatch, bitWatches, cncBitValue, dllDriver, slot, watchedController, watchEntry, watchItem (+30 more)

### Community 128 - "pathID"
Cohesion: 0.08
Nodes (15): MachineDiagnosticsHandler, MachinePlcVariableHandler, pathID(), targetUserID(), RoleHandler, UserCellHandler, UserCityHandler, UserCountryHandler (+7 more)

### Community 130 - "LicenceKeyService"
Cohesion: 0.14
Nodes (11): NewLicenceKey, CreateLicenceKeysRequest, GenerateLicenceKeysRequest, GeneratedLicenceKeys, LicenceKey, LicenceKeyRepository, mapLicenceKeyError(), LicenceKeyService (+3 more)

### Community 131 - "ProductionReportResponse"
Cohesion: 0.27
Nodes (9): ProductionReportDay, ProductionReportMachine, ProductionReportShift, ProductionReportHour, ProductionReportPart, ProductionReportResponse, ReportCycleCounts, NewReportCycleCounts() (+1 more)

### Community 132 - "33. Report endpoints computed in Go with the dashboard rules"
Cohesion: 0.40
Nodes (4): 33. Report endpoints computed in Go with the dashboard rules, Alternatives considered, Consequences, Status

### Community 133 - ".GetDiagnostics"
Cohesion: 0.09
Nodes (29): DiagnosticCheck, DiagnosticMachine, DiagnosticVariableRow, MachineDiagnosticsResponse, MachineNetworkResponse, DiagnosticEvent, DiagnosticLiveStatus, DiagnosticMode (+21 more)

### Community 134 - "net/http.ResponseWriter"
Cohesion: 0.06
Nodes (22): validator, BranchHandler, BrandHandler, CategoryHandler, ControllerHandler, HealthHandler, LicenceKeyHandler, isSameOrigin() (+14 more)

### Community 135 - "0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector"
Cohesion: 0.50
Nodes (4): 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector, Alternatives considered, Consequences, Context

### Community 137 - "validText"
Cohesion: 0.14
Nodes (7): PartProcessFields, PartSubProgramFields, UploadPartDrawingRequest, uniquePositiveIDs(), validText(), validWorkingDays(), PartDrawing

### Community 138 - "uniqueSuffix"
Cohesion: 0.15
Nodes (28): authRequest(), createAuthTestUser(), login(), newAuthRouter(), sessionCookieOf(), TestAuthentication(), dialLive(), newLiveTestServer() (+20 more)

### Community 140 - "plcwatch/main.go"
Cohesion: 0.11
Nodes (26): PMCAddress, ParsePMCAddress(), TestParsePMCAddress(), TestWatchItemOfFanuc(), TestWatchItemOfSiemens(), watchItemOf(), checkPlcNodeID(), TestPlcNodeIDsRequest (+18 more)

### Community 142 - "logger/logger.go"
Cohesion: 0.40
Nodes (3): main(), Init(), InitFile()

### Community 144 - "0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor"
Cohesion: 0.40
Nodes (5): 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor, Alternatives considered, Consequences, Context, Decision

### Community 145 - "MachineTelemetryService"
Cohesion: 0.11
Nodes (10): 4. Find the machines: steps 5 – 9, Step 5 — Prepare the database, Step 7 — Listen for database changes, Step 8 — Load all active machines, ListenForDatabaseNotifications(), equalEngine(), MonitoredMachine, mapMachineTelemetryError() (+2 more)

### Community 146 - "MachineTelemetryRepository"
Cohesion: 0.12
Nodes (8): Decision, Decision, MachineEvent, MachineLiveStatus, ModeChange, MachineTelemetryRepository, mapTelemetryError(), execute()

### Community 147 - "0024-rabbitmq-telemetry-queue.md"
Cohesion: 0.19
Nodes (9): 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings, Alternatives considered, Consequences, Context, Measurements (this PC, PostgreSQL alone, 200 batches × 5,000 values, insert + upsert), 0029. Telemetry queue batches are stored with COPY, Alternatives considered, Consequences (+1 more)

### Community 152 - "RoleService"
Cohesion: 0.33
Nodes (3): Role, mapRoleError(), toRoleResponseError()

### Community 157 - "ownCompanyCustomer"
Cohesion: 0.21
Nodes (8): NewIdleReasonHandler(), IdleReason, IdleReasonRepository, mapIdleReasonError(), ownCompanyCustomer(), IdleReasonService, idleReasonFromFields(), toIdleReasonResponseError()

### Community 158 - ".validate"
Cohesion: 0.38
Nodes (4): ClienteleFields, CreateClienteleRequest, UpdateClienteleRequest, validClienteleEmail()

### Community 159 - "0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes"
Cohesion: 0.18
Nodes (9): 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes, Alternatives considered, Consequences, Context, 0019. Axis values: every stored value when it fits, and zoom by loading the window again, Alternatives considered, Consequences, Context (+1 more)

### Community 163 - "LocationRepository"
Cohesion: 0.50
Nodes (3): mapLocationError(), NewLocationRepository(), LocationRepository

### Community 164 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.50
Nodes (4): 0015. Operator tasks: a shared task list, assigned per customer and machine model, Alternatives considered, Consequences, Context

### Community 166 - "UserStateService"
Cohesion: 0.19
Nodes (6): CreateUserCountryRequest, CreateUserStateRequest, validateUserState(), UserCountryService, UserStateService, toUserStateResponseError()

## Ambiguous Edges - Review These
- `CncCommunication.dll (32-bit vendor DLL)` → `FanucCncCommunication.dll`  [AMBIGUOUS]
  docs/setup-guide.txt · relation: semantically_similar_to
- `Machines API (/machines)` → `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`  [AMBIGUOUS]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf · relation: conceptually_related_to

## Knowledge Gaps
- **33 isolated node(s):** `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse`, `Test Auth (asTestUser, tests/auth_test.go)`, `user_filters Filter Checklist` (+28 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 305 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CNC Data Collection Flow` connect `MonitoredMachine` to `Worker (internal/monitor/worker.go)`, `Live data — how a machine value reaches the screen`, `MachineTelemetryService`, `worker`?**
  _High betweenness centrality (0.108) - this node is a cross-community bridge._
- **What connects `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse` to the rest of the system?**
  _33 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TestTelemetryLoad` be split into smaller, more focused modules?**
  _Cohesion score 0.07678075855689177 - nodes in this community are weakly interconnected._
- **Why does `2. All steps at a glance` connect `MonitoredMachine` to `worker`, `VariableSubscription`, `TelemetryQueue`?**
  _High betweenness centrality (0.093) - this node is a cross-community bridge._
- **Should `telemetry_load_test.go` be split into smaller, more focused modules?**
  _Cohesion score 0.07831677381648158 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `CncCommunication.dll (32-bit vendor DLL)` and `FanucCncCommunication.dll`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Machines API (/machines)` and `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._