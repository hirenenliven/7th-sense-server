# Graph Report - 7th-sense-server  (2026-12-02)

## Corpus Check
- 405 files · ~355,259 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 5, .toml 1)

## Summary
- 3653 nodes · 34168 edges · 144 communities (122 shown, 22 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 1546 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `06edab99`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- MachineRepository
- UserCityRepository
- telemetry_load_test.go
- ControllerRepository
- .Validate
- config.go
- apidocs/main.go
- MachineModeReasonService
- api_helpers_test.go
- CncMasterSnapshot (34,440 bytes, #pragma
- AuthHandler
- MachineModelRepository
- UserCountryRepository
- MachineModeStatus
- worker
- Hub
- net/http.Request
- mode-chart.js
- net/http.Request
- DowntimeReasonService
- net/http.ServeMux
- MachinePlcVariableService
- SendResponse
- §10 Diagnostics & Troubleshooting
- OperatorTaskService
- machine_mode.go
- MachineTelemetryService
- Product
- HomeDashboardResponse
- github.com/jackc/pgx/v5/pgxpool.Pool
- TelemetryQueue
- Session
- Worker (internal/monitor/worker.go)
- 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes
- run
- testing.T
- BrandRepository
- 30. Telemetry queue messages are gzip-compressed
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- time.Time
- CncCommunication.dll API & Integration G
- AuthService
- createAuthTestUser
- CncCommunication.dll API & Integration G
- UserShopService
- Querier
- UserCellService
- NewError
- Machines API (/machines)
- LiveValue
- UserLocationRepository
- .GetProductionReport
- BranchService
- validDate
- connection_test.go
- Execute
- MachineCycle
- UserService
- UserLineService
- PartService
- UserProfileRepository
- Test list
- 0001. Go standard library net/http, no web framework
- 0003. PostgreSQL with pgx and hand-written SQL
- MachineService
- ownCompanyCustomer
- Fixed values and why they are needed
- VariableConfig
- README.md
- LiveHandler
- Break
- onDataCallback(ptr uintptr) uintptr
- Machine
- .Update
- downtimeTally
- Address
- 0008. "Log in as customer" uses a separate session with a path-scoped cookie
- 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise
- MonitoredMachine
- 31. Deployment in Windows containers on Docker Desktop
- Event-driven data flow (no polling in client)
- .validate
- MachineModePeriod
- ProductionScheduleRepository
- 0004. Opaque session token in an HttpOnly cookie
- MachineTelemetryRepository
- auth_tokens SHA-256 Hashed Sessions (mig
- HolidayService
- CNC Data Collection Flow
- Create Customer in One Transaction (user
- 7th-sense-server
- LoginAsRequest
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
- connection.go
- 0005. CNC collector runs inside the API process
- 0006. Page-wise dashboard endpoints returning only chart fields
- 0011. Ponytail plugin for Claude Code, under this repo's rules
- ClienteleService
- 0010. Machine access by an organization filter, worked out on every request
- 0022. Test PLC node IDs in a short OPC UA session of their own
- CompanyProfile
- plc_collector_test.go
- 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored
- 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman
- 0002. Layered architecture: handler, DTO, service, repository
- run
- context.Context
- UserStateService
- 0017. Machine accuracy as one shared list, managed by the superadmin
- validDate
- VirtualScreenResponse
- UserRepository
- AuthUser
- probeNetwork
- dllDriver
- SessionRevokedError
- .Create
- 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings
- LicenceKeyService
- ProductionReportResponse
- UserMachineFilter
- .GetDiagnostics
- pathID
- .validate
- Decision
- AxisValuesRequest
- Supervisor
- Role
- 33. Report endpoints computed in Go with the dashboard rules
- LocationRepository
- containsID
- filterTree

## God Nodes (most connected - your core abstractions)
1. `Execute()` - 230 edges
2. `SendResponse()` - 195 edges
3. `NewError()` - 163 edges
4. `run()` - 123 edges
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
- `Step 7: Wiring, start and stop order` --references--> `Supervisor`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/collector/supervisor.go
- `Step 1: ADR and configuration` --references--> `RabbitMQConfig`  [INFERRED]
  docs/rabbitmq-telemetry-queue-guide.md → internal/config/config.go
- `4. Socket.IO → browser` --references--> `LiveHandler`  [INFERRED]
  docs/live-data-flow.md → internal/handler/live_handler.go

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

## Communities (144 total, 22 thin omitted)

### Community 0 - "MachineRepository"
Cohesion: 0.16
Nodes (7): Decision, Decision, MachineScope, OrganizationPath, accessibleMachine(), MachineRepository, mapMachineError()

### Community 1 - "UserCityRepository"
Cohesion: 0.15
Nodes (8): CreateUserCityRequest, UpdateUserCityRequest, validateUserCity(), UserCity, UserCityRepository, mapUserCityError(), UserCityService, toUserCityResponseError()

### Community 2 - "telemetry_load_test.go"
Cohesion: 0.08
Nodes (27): Decision, newTestWriter(), runWriter(), testDelivery(), TestWriterAcksOnlyAfterSuccess(), TestWriterDeadLettersRefusedAndUndecodableReadings(), TestWriterFlushesBySize(), TestWriterFlushesByTime() (+19 more)

### Community 3 - "ControllerRepository"
Cohesion: 0.14
Nodes (7): CreateControllerRequest, UpdateControllerRequest, validateControllerFields(), Controller, ControllerRepository, mapControllerError(), toControllerResponseError()

### Community 4 - ".Validate"
Cohesion: 0.20
Nodes (12): UpdateThemeRequest, normalizeTheme(), TestCreateUserRequestValidate(), TestCreateUserRequestValidateDropsDuplicateMachines(), TestCreateUserRequestValidateNormalizes(), TestCustomerFiltersValidate(), TestUpdateThemeRequestValidate(), TestUpdateUserRequestValidateStatus() (+4 more)

### Community 5 - "config.go"
Cohesion: 0.05
Nodes (63): main(), run(), MachineSelection, 0024. Telemetry rows through a RabbitMQ queue, written in batches, Alternatives considered, Consequences, Context, Load test after migration 039 (2026-11-23) (+55 more)

### Community 6 - "apidocs/main.go"
Cohesion: 0.08
Nodes (37): request, main(), EnsureCertificates(), existingCertificateExpiry(), generateCertificates(), Paths, writePEM(), Init() (+29 more)

### Community 7 - "MachineModeReasonService"
Cohesion: 0.10
Nodes (20): 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log, Alternatives considered, Consequences, Context, Decision, CreateMachineModeReasonRequest, MachineModeReasonFields, MachineModeReasonsResponse (+12 more)

### Community 8 - "api_helpers_test.go"
Cohesion: 0.41
Nodes (8): cncMasterSnapshot, LanguageResponse, RevokeSessionsResponse, ThemeResponse, authUserKey, loginAsKey, sessionIDKey, machineModelRecord

### Community 9 - "CncMasterSnapshot (34,440 bytes, #pragma"
Cohesion: 0.09
Nodes (47): CncMasterSnapshot (34,440 bytes, #pragma pack(8), x86), AbsPos ([5]float64, Inches / Degrees, Work Coordinate System (WCS) positions), ActiveGCode ([16]byte, ASCII, Currently active G-code group), ActiveProgPath ([256]byte, ASCII Path, Storage path of active NC artifact), AlarmMsg ([128]byte, UTF-8 / ASCII, Alarm description message), AlarmNo (int32, Code (0 = OK), Primary alarm or fault number), AxisLoadXPercentage (int16, Percent (%), Servo X axis drive load (AxisLoadX/Y/ZPercentage)), AxisLoadYPercentage (int16, Percent (%), Servo Y axis drive load (AxisLoadX/Y/ZPercentage)) (+39 more)

### Community 10 - "AuthHandler"
Cohesion: 0.10
Nodes (16): Decision, 0009. Socket.IO live data: the collector pushes each screen's variables, checked per user, Alternatives considered, Consequences, Context, Decision, AuthHandler, isLoginAsKey() (+8 more)

### Community 11 - "MachineModelRepository"
Cohesion: 0.20
Nodes (6): MachineModelRequest, MachineModel, MachineModelRepository, mapMachineModelError(), MachineModelService, toMachineModelResponseError()

### Community 12 - "UserCountryRepository"
Cohesion: 0.18
Nodes (6): CreateUserCountryRequest, UserCountry, UserCountryRepository, mapUserCountryError(), UserCountryService, toUserCountryResponseError()

### Community 14 - "worker"
Cohesion: 0.06
Nodes (36): 2. All steps at a glance, 5. Connect and collect, per machine: steps 10 – 17, Retry and timing summary, Step 10 — Get ready to connect, Step 11 — Connect, a few machines at a time, Step 12 — Call the DLL's CNCConnect, Step 13 — The DLL sends data, Step 14 — The data collection loop (+28 more)

### Community 15 - "Hub"
Cohesion: 0.06
Nodes (41): 1. Machine → DLL → server, 2. Worker → hub (before the database), 3. Hub → rooms, 4. Socket.IO → browser, Connecting the socket, Files, How the variable list works, Live data — how a machine value reaches the screen (+33 more)

### Community 16 - "net/http.Request"
Cohesion: 0.07
Nodes (20): BreakHandler, ClienteleHandler, DowntimeReasonHandler, HolidayHandler, IdleReasonHandler, NewIdleReasonHandler(), MachineDiagnosticsHandler, MachineHandler (+12 more)

### Community 17 - "mode-chart.js"
Cohesion: 0.10
Nodes (64): card(), cell(), chartData(), chartRows(), countByGroup(), currentSpan(), currentWindow(), cycleData() (+56 more)

### Community 18 - "net/http.Request"
Cohesion: 0.08
Nodes (16): ControllerHandler, axisValuesQuery(), dashboardQuery(), DashboardHandler, queryIDList(), readDashboardRequest(), MachineCycleHandler, NewMachineCycleHandler() (+8 more)

### Community 19 - "DowntimeReasonService"
Cohesion: 0.15
Nodes (11): CreateDowntimeReasonRequest, DowntimeReasonFields, UpdateDowntimeReasonRequest, NewDowntimeReasonHandler(), DowntimeReason, DowntimeReasonRepository, mapDowntimeReasonError(), downtimeReasonFromFields() (+3 more)

### Community 20 - "net/http.ServeMux"
Cohesion: 0.12
Nodes (42): Decision, RequireRole(), registerAuthRoutes(), registerBranchRoutes(), registerBrandRoutes(), registerBreakRoutes(), registerCategoryRoutes(), registerClienteleRoutes() (+34 more)

### Community 21 - "MachinePlcVariableService"
Cohesion: 0.12
Nodes (15): PlcNodeTestResult, PlcReaderResponse, checkPlcNodeID(), MachinePlcVariableResponse, MachinePlcVariablesResponse, PlcNodeTestResponse, TestPlcNodeIDsRequest, UpdatePlcNodeIDRequest (+7 more)

### Community 22 - "SendResponse"
Cohesion: 0.06
Nodes (15): validator, BranchHandler, BrandHandler, CategoryHandler, HealthHandler, LicenceKeyHandler, MachineAccuracyHandler, NewMachineAccuracyHandler() (+7 more)

### Community 23 - "§10 Diagnostics & Troubleshooting"
Cohesion: 0.12
Nodes (24): Check mode: go run sinumerik_client.go check (OPC UA node existence report), Go Client (sinumerik_client.go, callback -> copy -> render), Prerequisite: 32-bit x86 DLL, compile Go with GOARCH=386, Prerequisite: SIEMENS_USER / SIEMENS_PASS env vars before CNCConnect, Run: go run sinumerik_client.go (live dashboard), §3.1 Environment & Prerequisites, §8 Running the Go Client, §10 Diagnostics & Troubleshooting (+16 more)

### Community 24 - "OperatorTaskService"
Cohesion: 0.09
Nodes (17): CreateMaintenanceTaskRequest, CreateOperatorTaskRequest, OperatorTaskFields, UpdateMaintenanceTaskRequest, UpdateOperatorTaskRequest, MaintenanceTask, OperatorTask, MaintenanceTaskRepository (+9 more)

### Community 25 - "machine_mode.go"
Cohesion: 0.15
Nodes (20): decideMachineMode(), holdReason(), machineStateFromReading(), numberingEngine(), programStateFromProcStatus(), ncReading(), TestDecideMachineMode(), TestDecideMachineModeConditions() (+12 more)

### Community 26 - "MachineTelemetryService"
Cohesion: 0.11
Nodes (8): Decision, 4. Find the machines: steps 5 – 9, Step 5 — Prepare the database, Step 7 — Listen for database changes, Step 8 — Load all active machines, ListenForDatabaseNotifications(), MachineTelemetryService, toMachineTelemetryResponseError()

### Community 27 - "Product"
Cohesion: 0.16
Nodes (9): CreateProductRequest, UpdateProductRequest, validateProductFields(), Product, ProductRepository, mapProductError(), ProductService, productImageOrDefault() (+1 more)

### Community 28 - "HomeDashboardResponse"
Cohesion: 0.07
Nodes (29): HomeCycles, HomeFleet, HomeMachine, HomePlan, HomeTime, ReportOEEDay, ReportOEEMachine, ReportOEEShift (+21 more)

### Community 29 - "github.com/jackc/pgx/v5/pgxpool.Pool"
Cohesion: 0.08
Nodes (25): WithTransaction(), uniquePositiveIDs(), clockMinutes(), CreateShiftRequest, ShiftFields, UpdateShiftRequest, MinutesBetween(), validWorkingDays() (+17 more)

### Community 30 - "TelemetryQueue"
Cohesion: 0.08
Nodes (23): 30. Telemetry queue messages are gzip-compressed, Alternatives considered, Consequences, Context, Decision, Status, TelemetryReading, TelemetryQueue (+15 more)

### Community 31 - "Session"
Cohesion: 0.14
Nodes (9): describeDevice(), SessionConflictResponse, SessionResponse, NewSessionResponse(), NewSessionResponses(), Session, SessionService, toSessionResponseError() (+1 more)

### Community 32 - "Worker (internal/monitor/worker.go)"
Cohesion: 0.06
Nodes (29): CNC Data Collection (in-process), writeLog CNC Log Types and Switches, .env Configuration (internal/config), Health Mode History API (public), 7th Sense Server Claude Context, response.SendResponse Format, User CRUD Golden Reference, CncCommunication.dll (32-bit vendor DLL) (+21 more)

### Community 33 - "0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes"
Cohesion: 0.18
Nodes (9): 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes, Alternatives considered, Consequences, Context, 0019. Axis values: every stored value when it fits, and zoom by loading the window again, Alternatives considered, Consequences, Context (+1 more)

### Community 34 - "run"
Cohesion: 0.05
Nodes (111): run(), Handler(), NewBranchHandler(), NewBrandHandler(), NewBreakHandler(), NewCategoryHandler(), NewClienteleHandler(), NewControllerHandler() (+103 more)

### Community 35 - "testing.T"
Cohesion: 0.07
Nodes (110): TestSnapshotModeFieldOffsets(), TestSnapshotSize(), WithAuthUser(), NewUserSupervisorRepository(), decodeData(), expectStatus(), newCatalogRouter(), runCatalogCRUD() (+102 more)

### Community 36 - "BrandRepository"
Cohesion: 0.10
Nodes (11): CreateBrandRequest, UpdateBrandRequest, validateCatalogFields(), CreateCategoryRequest, UpdateCategoryRequest, Category, CategoryRepository, mapCategoryError() (+3 more)

### Community 37 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.22
Nodes (9): 2026-11-26: 40,000 values/s target (ADR 0030), 2026-11-26: ceiling check, 5 minutes at 60,000 values/s, 2026-11-26: verification run, 5 minutes at 40,000 values/s, `.env` settings these results used, How to read the result, How to run, Results log, Telemetry load test results (+1 more)

### Community 38 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.18
Nodes (9): 0015. Operator tasks: a shared task list, assigned per customer and machine model, Alternatives considered, Consequences, Context, 0016. A Task List screen for the operator tasks' master list, Alternatives considered, Consequences, Context (+1 more)

### Community 39 - "time.Time"
Cohesion: 0.08
Nodes (26): Decision, AxisPoint, HomeAlarm, ModeTotalsResponse, NewHomeAlarm(), MachineNetworkResponse, AxisBucketSeconds(), FindAxisSet() (+18 more)

### Community 40 - "CncCommunication.dll API & Integration G"
Cohesion: 0.22
Nodes (18): CncCommunication.dll (C++ core runtime, x86, OPC UA inside), Fanuc profile (engine 1, port 8193, Fwlib32.dll + fwlibe1.dll), Fwlib32.dll (Fanuc FOCAS2), fwlibe1.dll (Fanuc FOCAS2), libcrypto-3.dll (OpenSSL), libssl-3.dll (OpenSSL), Engine 1: Fanuc (FOCAS2 Ethernet, fwlib32), OPC UA (Siemens transport, port 4840) (+10 more)

### Community 41 - "AuthService"
Cohesion: 0.08
Nodes (26): 0014. Session modes and the login conflict, on the existing auth_tokens sessions, Alternatives considered, Consequences, Context, Decision, SessionConfig, LoginRequest, SessionClient (+18 more)

### Community 42 - "createAuthTestUser"
Cohesion: 0.15
Nodes (28): authRequest(), createAuthTestUser(), login(), newAuthRouter(), sessionCookieOf(), TestAuthentication(), dialLive(), newLiveTestServer() (+20 more)

### Community 43 - "CncCommunication.dll API & Integration G"
Cohesion: 0.13
Nodes (23): client_cert.der/.pem (X.509 client cert for Siemens OPC UA), client_key.der/.pem (client private key), CNCConnect param machineType (int32 engine id, see §4.2), Engine 0: Simulator (local loopback mock engine), Engine 2: Siemens (Sinumerik OPC UA, active profile), Engine 3: Syntec (Open API / TCP), Engine 4: Mitsubishi (driver not specified), Machine identifier mapping (engine id enum 0-4) (+15 more)

### Community 44 - "UserShopService"
Cohesion: 0.16
Nodes (8): CreateUserShopRequest, UpdateUserShopRequest, validateUserShop(), UserShop, UserShopRepository, mapUserShopError(), UserShopService, toUserShopResponseError()

### Community 45 - "Querier"
Cohesion: 0.21
Nodes (16): Querier, NewAddressRepository(), NewCompanyProfileRepository(), NewUserMachineAccessRepository(), NewUserMachineFilterRepository(), NewUserProfileRepository(), NewAddressService(), NewCompanyProfileService() (+8 more)

### Community 46 - "UserCellService"
Cohesion: 0.08
Nodes (19): CreateUserCellRequest, UpdateUserCellRequest, validateUserCell(), CreateUserSupervisorRequest, UpdateUserSupervisorRequest, validateUserSupervisor(), UserCell, UserSupervisor (+11 more)

### Community 47 - "NewError"
Cohesion: 0.15
Nodes (11): CreateAddressRequest, UpdateAddressRequest, UpdateLanguageRequest, UpdateLicenceKeyRequest, validDuration(), ValidLicenceKey(), NewError(), newResponse() (+3 more)

### Community 48 - "Machines API (/machines)"
Cohesion: 0.16
Nodes (18): Clienteles API, Company Scope (companyOwner / ownCompanyCustomer), Current User API (/me theme, language), Customer Display Names (customerName / companyName), Holidays API, Licence Keys API, Machine Catalog Brand-Controller-Model, Machines API (/machines) (+10 more)

### Community 49 - "LiveValue"
Cohesion: 0.10
Nodes (23): 1. Why, and what today looks like, 2. Scope, 3. Design decisions (put these in the ADR), 4. Step-by-step, 5. Later, not in this task, 6. Rules the implementer must keep, RabbitMQ telemetry queue: step-by-step implementation guide, Step 10: Documentation (same task, before saying done) (+15 more)

### Community 50 - "UserLocationRepository"
Cohesion: 0.15
Nodes (8): CreateUserLocationRequest, UpdateUserLocationRequest, validateUserLocation(), UserLocation, UserLocationRepository, mapUserLocationError(), UserLocationService, toUserLocationResponseError()

### Community 51 - ".GetProductionReport"
Cohesion: 0.17
Nodes (15): Decision, ReportRequest, NewReportMachine(), sortedKeys(), addPartCycle(), addPrograms(), addShiftCycle(), ReportService (+7 more)

### Community 52 - "BranchService"
Cohesion: 0.14
Nodes (9): CreateBranchRequest, UpdateBranchRequest, validateBranchFields(), Branch, BranchRepository, mapBranchError(), cityOwner(), BranchService (+1 more)

### Community 53 - "validDate"
Cohesion: 0.19
Nodes (12): CreateProductionScheduleRequest, ProductionScheduleFields, ProductionScheduleItemFields, UpdateProductionScheduleRequest, ScheduleDay(), checkJobsOverlap(), saveScheduleItems(), scheduleDetails() (+4 more)

### Community 54 - "connection_test.go"
Cohesion: 0.15
Nodes (9): TestPolledChanges(), startTestServer(), TestConnectionSubscribe(), TestValueOf(), Value, scalarValueOf(), ValueOf(), plcValueOf() (+1 more)

### Community 55 - "Execute"
Cohesion: 0.16
Nodes (6): Execute(), Brand, SessionState, AuthRepository, mapAuthError(), mapBrandError()

### Community 56 - "MachineCycle"
Cohesion: 0.15
Nodes (8): MachineCyclesResponse, CycleJob, MachineCycle, MachineCycleRepository, mapMachineCycleError(), MachineCycleService, sameID(), toMachineCycleResponseError()

### Community 57 - "UserService"
Cohesion: 0.15
Nodes (9): MachineFilter, UserListFilter, UserResponse, AssignableRoles(), CanAssignRole(), SeesAllCompanyMachines(), canSee(), UserService (+1 more)

### Community 58 - "UserLineService"
Cohesion: 0.16
Nodes (8): CreateUserLineRequest, UpdateUserLineRequest, validateUserLine(), UserLine, UserLineRepository, mapUserLineError(), UserLineService, toUserLineResponseError()

### Community 59 - "PartService"
Cohesion: 0.05
Nodes (29): Decision, PartProcessFields, PartSubProgramFields, MachineAccuracyRequest, CreatePartRequest, PartFields, UpdatePartRequest, UploadPartDrawingRequest (+21 more)

### Community 60 - "UserProfileRepository"
Cohesion: 0.19
Nodes (5): UserProfile, UserProfileRepository, mapProfileError(), toUserProfileResponseError(), UserProfileService

### Community 61 - "Test list"
Cohesion: 0.05
Nodes (39): 1. The rows are consistent (SQL, no machine needed), 2. The rows agree with the mode log (SQL), 3. The raw signals around one cycle (telemetry and logs), 4. At the machine (floor test), Before the tests (once), Check query, Completed, Floor tests on the HUMA panel (Fanuc) (+31 more)

### Community 62 - "0001. Go standard library net/http, no web framework"
Cohesion: 0.33
Nodes (5): 0001. Go standard library net/http, no web framework, Alternatives considered, Consequences, Context, Decision

### Community 63 - "0003. PostgreSQL with pgx and hand-written SQL"
Cohesion: 0.33
Nodes (5): 0003. PostgreSQL with pgx and hand-written SQL, Alternatives considered, Consequences, Context, Decision

### Community 64 - "MachineService"
Cohesion: 0.16
Nodes (13): MachineModeHistoryResponse, MachineModeTotal, NewHealthHandler(), SortOrganizationLevels(), HealthService, modeTotals(), NewHealthService(), asInvalidSelection() (+5 more)

### Community 65 - "ownCompanyCustomer"
Cohesion: 0.23
Nodes (8): IdleReason, IdleReasonRepository, mapIdleReasonError(), ownCompanyCustomer(), IdleReasonService, idleReasonFromFields(), NewIdleReasonService(), toIdleReasonResponseError()

### Community 66 - "Fixed values and why they are needed"
Cohesion: 0.29
Nodes (7): `CNC_CYCLE_MAX_HOURS` (24 hours), `CNC_STALE_SEC` (30 s) and `CNC_QUIET_SEC` (300 s), `cycleCounterGrace` and `cycleStartGrace` (5 seconds each), `emergencyResetGrace` (2 seconds), Fixed values and why they are needed, `loopMinimumDropFraction` (0.5), `maxPartCountStep` (1)

### Community 67 - "VariableConfig"
Cohesion: 0.24
Nodes (7): VariableConfig, formatPreviousValue(), formatValue(), newValueChangeLog(), boundVariable, valueChange, valueChangeLog

### Community 69 - "LiveHandler"
Cohesion: 0.09
Nodes (15): Browser → server, liveSocket, liveSubscription, LiveSessionExpired, closeLiveSocket(), decodeLiveMessage(), LiveHandler, isSameOrigin() (+7 more)

### Community 70 - "Break"
Cohesion: 0.26
Nodes (7): BreakFields, CreateBreakRequest, UpdateBreakRequest, Break, breakFromFields(), BreakService, toBreakResponseError()

### Community 71 - "onDataCallback(ptr uintptr) uintptr"
Cohesion: 0.14
Nodes (21): Package-level callback singletons (syscall.NewCallback), CNCConnect(ip, port, dataCb, errCb, machineType) int32, CNCConnect param dataCb (uintptr stdcall OnData(const CncMasterSnapshot*)), CNCConnect param errCb (uintptr stdcall OnErr(int32 code, const char* msg)), CNCConnect param ip (const char*, ANSI NUL-terminated), CNCConnect param port (int32, e.g. 4840), CNCdisconnect(machineId int32), CncCommunication.dll API & Integration Guide (Go Client) - text version (+13 more)

### Community 72 - "Machine"
Cohesion: 0.13
Nodes (21): Context, CycleCountRow, DashboardRequest, MachineTimeRow, Machine, OpenModePeriod, clipWindows(), currentMode() (+13 more)

### Community 73 - ".Update"
Cohesion: 0.22
Nodes (12): CreateUserRequest, CustomerDetails, UpdateUserRequest, isTimeZone(), isWebsite(), normalizeFilters(), ParseDayStart(), TestParseDayStart() (+4 more)

### Community 74 - "downtimeTally"
Cohesion: 0.23
Nodes (13): ReportMachine, ReportModeTime, DowntimeReportMachine, DowntimeReportResponse, DowntimeReportSummary, ReportReason, ReportStop, ReportTimeDay (+5 more)

### Community 75 - "Address"
Cohesion: 0.24
Nodes (6): Address, AddressRepository, mapAddressError(), toAddressResponseError(), primaryAddress(), AddressService

### Community 76 - "0008. "Log in as customer" uses a separate session with a path-scoped cookie"
Cohesion: 0.40
Nodes (4): 0008. "Log in as customer" uses a separate session with a path-scoped cookie, Alternatives considered, Consequences, Context

### Community 77 - "0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise"
Cohesion: 0.33
Nodes (5): 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise, Alternatives considered, Consequences, Context, Decision

### Community 78 - "MonitoredMachine"
Cohesion: 0.10
Nodes (21): Log lines (in `logs/app.log`, search for the message), Step 18 — React to machine and variable changes, Step 20 — Stop the workers and mark machines offline, Step 3 — Run the collector in the background, Step 6 — Record the start and begin following the database, Step 9 — Start one worker per machine, Driver, CNCLogSettings (+13 more)

### Community 79 - "31. Deployment in Windows containers on Docker Desktop"
Cohesion: 0.15
Nodes (11): 31. Deployment in Windows containers on Docker Desktop, Alternatives considered, Consequences, Decision, Status, 32. Database, queue and web front in Linux containers, server native on Windows, Alternatives considered, Consequences (+3 more)

### Community 80 - "Event-driven data flow (no polling in client)"
Cohesion: 0.48
Nodes (5): Flow 1: load DLL, register two stdcall callbacks (syscall.NewCallback), Flow 2: CNCConnect starts DLL background worker thread, Flow 3: worker polls controller, assembles snapshot, invokes data callback, Flow 4: callback copies payload, signals renderer via buffered channel, Flow 5: main goroutine renders live ANSI dashboard

### Community 81 - ".validate"
Cohesion: 0.47
Nodes (3): CreateIdleReasonRequest, IdleReasonFields, UpdateIdleReasonRequest

### Community 82 - "MachineModePeriod"
Cohesion: 0.27
Nodes (8): TimelinePeriod, ModeTimelineResponse, NewTimelinePeriod(), MachineModePeriod, maxTime(), minTime(), overlapSeconds(), periodSpan()

### Community 83 - "ProductionScheduleRepository"
Cohesion: 0.12
Nodes (7): MachineDayQuantity, MachineQuantity, OperatorJob, ProductionSchedule, ProductionScheduleItem, ProductionScheduleRepository, mapProductionScheduleError()

### Community 84 - "0004. Opaque session token in an HttpOnly cookie"
Cohesion: 0.40
Nodes (4): 0004. Opaque session token in an HttpOnly cookie, Alternatives considered, Consequences, Context

### Community 85 - "MachineTelemetryRepository"
Cohesion: 0.10
Nodes (9): Decision, MachineEvent, MachineLiveStatus, ModeChange, MachineTelemetryRepository, mapMachineTelemetryError(), mapTelemetryError(), execute() (+1 more)

### Community 86 - "auth_tokens SHA-256 Hashed Sessions (mig"
Cohesion: 0.67
Nodes (3): auth_tokens SHA-256 Hashed Sessions (migration 014), Per-Request Session and User Re-check, ts_session Cookie (HttpOnly, SameSite=Strict)

### Community 88 - "HolidayService"
Cohesion: 0.16
Nodes (10): CreateHolidayRequest, HolidayFields, UpdateHolidayRequest, Holiday, HolidayRepository, mapHolidayError(), HolidayService, holidayFromFields() (+2 more)

### Community 89 - "CNC Data Collection Flow"
Cohesion: 0.08
Nodes (22): 1. The big picture, 6. When data is edited: step 18, 7. Shutdown: steps 19 – 20, 8. Reference, 9. Data Reading Flow (Function Names Only), docs/cnc-communication.md, CNC Data Collection Flow, Events in `machine_events` (+14 more)

### Community 104 - "connection.go"
Cohesion: 0.07
Nodes (24): 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor, Alternatives considered, Consequences, Context, Decision, polledChanges(), previousText(), changeOf() (+16 more)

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
Cohesion: 0.18
Nodes (7): Clientele, ClienteleRepository, mapClienteleError(), clienteleFromFields(), ClienteleService, NewClienteleService(), toClienteleResponseError()

### Community 109 - "0010. Machine access by an organization filter, worked out on every request"
Cohesion: 0.40
Nodes (4): 0010. Machine access by an organization filter, worked out on every request, Alternatives considered, Consequences, Context

### Community 110 - "0022. Test PLC node IDs in a short OPC UA session of their own"
Cohesion: 0.40
Nodes (4): 0022. Test PLC node IDs in a short OPC UA session of their own, Alternatives considered, Consequences, Context

### Community 111 - "CompanyProfile"
Cohesion: 0.28
Nodes (5): CompanyProfile, CompanyProfileRepository, mapCompanyProfileError(), toCompanyProfileResponseError(), CompanyProfileService

### Community 112 - "plc_collector_test.go"
Cohesion: 0.34
Nodes (8): LicenceKeyDuration, LiveAccessChanged, LiveUnsubscribeRequest, MachineLocationFiltersResponse, licenceKeyDurations(), Envelope, liveValues, subscribeAnswer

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

### Community 117 - "context.Context"
Cohesion: 0.13
Nodes (4): SessionUser, levelHasMachines(), SessionRepository, levelInMachineFilter()

### Community 118 - "UserStateService"
Cohesion: 0.18
Nodes (7): CreateUserStateRequest, validateUserState(), UserState, UserStateRepository, mapUserStateError(), UserStateService, toUserStateResponseError()

### Community 119 - "0017. Machine accuracy as one shared list, managed by the superadmin"
Cohesion: 0.40
Nodes (4): 0017. Machine accuracy as one shared list, managed by the superadmin, Alternatives considered, Consequences, Context

### Community 120 - "validDate"
Cohesion: 0.25
Nodes (4): HomeDashboardRequest, MachineCycleListRequest, validDate(), OperatorJobFilter

### Community 122 - "VirtualScreenResponse"
Cohesion: 0.20
Nodes (7): VirtualScreenCycle, VirtualScreenLive, VirtualScreenResponse, NewVirtualScreenLive(), JobProgress, LiveVariable, MachineAlarm

### Community 123 - "UserRepository"
Cohesion: 0.31
Nodes (4): Decision, User, UserRepository, mapUserError()

### Community 124 - "AuthUser"
Cohesion: 0.38
Nodes (4): LoginAsResponse, AuthUser, companyOwner(), ProductionScheduleService

### Community 125 - "probeNetwork"
Cohesion: 0.29
Nodes (10): TestMachineStateOf(), classifyDialError(), dialPort(), ipCheck(), machineStateOf(), pingHost(), portCheck(), probeNetwork() (+2 more)

### Community 126 - "dllDriver"
Cohesion: 0.09
Nodes (17): connectFanucCounter(), main(), run(), dllDriver, slot, Context, 3. Startup: steps 1 – 4, Step 1 — Start collection with the server (+9 more)

### Community 128 - ".Create"
Cohesion: 0.24
Nodes (7): CreateMachineRequest, MachineFields, UpdateMachineRequest, validCoordinate(), validHealthIDs(), validIPv4(), validOrganizationPath()

### Community 129 - "0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings"
Cohesion: 0.19
Nodes (9): 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings, Alternatives considered, Consequences, Context, Measurements (this PC, PostgreSQL alone, 200 batches × 5,000 values, insert + upsert), 0029. Telemetry queue batches are stored with COPY, Alternatives considered, Consequences (+1 more)

### Community 130 - "LicenceKeyService"
Cohesion: 0.13
Nodes (11): NewLicenceKey, CreateLicenceKeysRequest, GenerateLicenceKeysRequest, GeneratedLicenceKeys, LicenceKey, LicenceKeyRepository, mapLicenceKeyError(), LicenceKeyService (+3 more)

### Community 131 - "ProductionReportResponse"
Cohesion: 0.33
Nodes (8): ProductionReportDay, ProductionReportMachine, ProductionReportShift, ProductionReportHour, ProductionReportPart, ProductionReportResponse, ReportCycleCounts, addHour()

### Community 132 - "UserMachineFilter"
Cohesion: 0.32
Nodes (4): UserMachineFilter, UserMachineFilterRepository, userAccess, userServices

### Community 133 - ".GetDiagnostics"
Cohesion: 0.06
Nodes (51): 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server, Alternatives considered, Consequences, Context, Decision, 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector, Alternatives considered, Consequences (+43 more)

### Community 134 - "pathID"
Cohesion: 0.07
Nodes (13): targetUserID(), RoleHandler, UserCellHandler, NewUserCellHandler(), UserCityHandler, UserCountryHandler, UserLineHandler, UserLocationHandler (+5 more)

### Community 135 - ".validate"
Cohesion: 0.38
Nodes (4): ClienteleFields, CreateClienteleRequest, UpdateClienteleRequest, validClienteleEmail()

### Community 136 - "Decision"
Cohesion: 0.40
Nodes (6): Decision, FinishCyclesSummary, FinishedCycle, FinishCyclesResponse, NewFinishCyclesSummary(), NewFinishedCycle()

### Community 138 - "Supervisor"
Cohesion: 0.08
Nodes (35): Supervisor, 0027. Telemetry queue under overload: larger confirm groups, the writers' own database pool; the 2 lakh values/s ceiling, Alternatives considered (each needs a decision first), Consequences, Context, Decision, What no setting or code change can reach on this disk, Step 0: Measure first, and fix the pool (no RabbitMQ yet) (+27 more)

### Community 139 - "Role"
Cohesion: 0.33
Nodes (3): Role, mapRoleError(), toRoleResponseError()

### Community 140 - "33. Report endpoints computed in Go with the dashboard rules"
Cohesion: 0.40
Nodes (4): 33. Report endpoints computed in Go with the dashboard rules, Alternatives considered, Consequences, Status

### Community 141 - "LocationRepository"
Cohesion: 0.50
Nodes (3): mapLocationError(), NewLocationRepository(), LocationRepository

## Ambiguous Edges - Review These
- `CncCommunication.dll (32-bit vendor DLL)` → `FanucCncCommunication.dll`  [AMBIGUOUS]
  docs/setup-guide.txt · relation: semantically_similar_to
- `Machines API (/machines)` → `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`  [AMBIGUOUS]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf · relation: conceptually_related_to

## Knowledge Gaps
- **33 isolated node(s):** `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse`, `Test Auth (asTestUser, tests/auth_test.go)`, `user_filters Filter Checklist` (+28 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 303 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **22 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CNC Data Collection Flow` connect `CNC Data Collection Flow` to `Worker (internal/monitor/worker.go)`, `dllDriver`, `MachineTelemetryService`, `worker`?**
  _High betweenness centrality (0.117) - this node is a cross-community bridge._
- **What connects `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse` to the rest of the system?**
  _33 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `telemetry_load_test.go` be split into smaller, more focused modules?**
  _Cohesion score 0.08080808080808081 - nodes in this community are weakly interconnected._
- **Why does `2. All steps at a glance` connect `worker` to `CNC Data Collection Flow`, `MonitoredMachine`, `Supervisor`, `dllDriver`?**
  _High betweenness centrality (0.102) - this node is a cross-community bridge._
- **Should `ControllerRepository` be split into smaller, more focused modules?**
  _Cohesion score 0.1383399209486166 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `CncCommunication.dll (32-bit vendor DLL)` and `FanucCncCommunication.dll`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Machines API (/machines)` and `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._