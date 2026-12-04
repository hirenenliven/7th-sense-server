# Graph Report - 7th-sense-server  (2026-12-04)

## Corpus Check
- 411 files · ~359,188 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 5, .toml 1)

## Summary
- 3681 nodes · 34648 edges · 158 communities (137 shown, 21 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 1549 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f17703df`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TestTelemetryLoad
- newUserServices
- telemetry_load_test.go
- ControllerService
- .Validate
- runTelemetryLoad
- apidocs/main.go
- MachineModeReasonService
- api_helpers_test.go
- CncMasterSnapshot (34,440 bytes, #pragma
- Supervisor
- config.go
- UserCountryRepository
- plcWorker
- worker
- Hub
- net/http.Request
- mode-chart.js
- MachineService
- executeAffected
- net/http.ServeMux
- 0010. Machine access by an organization filter, worked out on every request
- UserCityService
- §10 Diagnostics & Troubleshooting
- OperatorTaskService
- decideMachineMode
- AuthHandler
- Category
- .GetHomeDashboard
- WithTransaction
- TelemetryQueue
- SessionService
- Worker (internal/monitor/worker.go)
- .GetProductionReport
- run
- UserService
- HolidayService
- 30. Telemetry queue messages are gzip-compressed
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- pathID
- CncCommunication.dll API & Integration G
- UserCellService
- TestLiveData
- CncCommunication.dll API & Integration G
- 0022. Test PLC node IDs in a short OPC UA session of their own
- LiveValue
- UserSupervisorService
- NewError
- Machines API (/machines)
- TestMachineFilterMatrix
- ProductionScheduleRepository
- time.Time
- BranchService
- AuthUser
- MachineCycleRepository
- newUserServices
- CompanyProfile
- OEEReportResponse
- UserLocationService
- MachineAccuracyService
- UserProfileRepository
- Test list
- 0001. Go standard library net/http, no web framework
- 0003. PostgreSQL with pgx and hand-written SQL
- CNC Data Collection Flow
- downtimeTally
- MachineModePeriod
- newLiveTestServerWith
- README.md
- LiveHandler
- Execute
- onDataCallback(ptr uintptr) uintptr
- checkPlcNodeID
- Break
- 0029. Telemetry queue batches are stored with COPY
- UserLineService
- 0008. "Log in as customer" uses a separate session with a path-scoped cookie
- 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise
- Collector
- 31. Deployment in Windows containers on Docker Desktop
- Event-driven data flow (no polling in client)
- MachineCycleListRequest
- DashboardService
- ProductionScheduleService
- 0004. Opaque session token in an HttpOnly cookie
- context.Context
- auth_tokens SHA-256 Hashed Sessions (mig
- DowntimeReasonService
- testDelivery
- Create Customer in One Transaction (user
- 7th-sense-server
- PartService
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
- StatusBoard
- 0005. CNC collector runs inside the API process
- 0006. Page-wise dashboard endpoints returning only chart fields
- 0011. Ponytail plugin for Claude Code, under this repo's rules
- ClienteleService
- BrandRepository
- UserMachineFilter
- PlcCollector
- user_access_test.go
- 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored
- 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman
- 0002. Layered architecture: handler, DTO, service, repository
- run
- Authenticate
- UserState
- 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log
- 0017. Machine accuracy as one shared list, managed by the superadmin
- MachineHealthRepository
- .validate
- .validate
- writeLog
- VariableSubscription
- SessionRevokedError
- pathID
- 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server
- LicenceKeyService
- ProductionReportResponse
- 33. Report endpoints computed in Go with the dashboard rules
- .GetDiagnostics
- net/http.ResponseWriter
- .validate
- .validate
- validText
- testing.T
- expectDiagnostic
- main
- TestMachineLocation
- logger/logger.go
- Decision
- 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor
- MachineTelemetryService
- MachineTelemetryRepository
- 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings
- .validate
- .validate
- PartDrawingStorage
- 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector
- 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go
- nodeList
- containsID
- IdleReasonService
- UserService
- 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes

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

## Communities (158 total, 21 thin omitted)

### Community 0 - "TestTelemetryLoad"
Cohesion: 0.15
Nodes (17): 1. What the script does, 2. Before every run, 3. Pass criteria (every test case), 4. Test cases: step up (worst case, every value changes), 5. Test cases: faster readings (only after LT-08 passes), 6. Test cases: tuning (at the first step that fell behind, or LT-07), 7. Optional: realistic load (not every value changes), 8. Manual resilience checks (with the real server, not the script) (+9 more)

### Community 1 - "newUserServices"
Cohesion: 0.18
Nodes (15): NewAddressRepository(), NewCompanyProfileRepository(), NewUserMachineFilterRepository(), NewUserProfileRepository(), NewAddressService(), NewCompanyProfileService(), NewUserProfileService(), NewUserService() (+7 more)

### Community 2 - "telemetry_load_test.go"
Cohesion: 0.13
Nodes (24): RabbitMQConfig, DeadLetterQueue(), declareTopology(), dial(), openChannel(), queueDeclareError(), QueueDepth(), SafeURL() (+16 more)

### Community 3 - "ControllerService"
Cohesion: 0.08
Nodes (15): Decision, CreateControllerRequest, UpdateControllerRequest, validateControllerFields(), MachineModelRequest, Controller, MachineModel, ControllerRepository (+7 more)

### Community 4 - ".Validate"
Cohesion: 0.19
Nodes (13): UpdateThemeRequest, MachineFilter, normalizeTheme(), TestCreateUserRequestValidate(), TestCreateUserRequestValidateDropsDuplicateMachines(), TestCreateUserRequestValidateNormalizes(), TestCustomerFiltersValidate(), TestUpdateThemeRequestValidate() (+5 more)

### Community 5 - "runTelemetryLoad"
Cohesion: 0.09
Nodes (34): 0027. Telemetry queue under overload: larger confirm groups, the writers' own database pool; the 2 lakh values/s ceiling, Alternatives considered (each needs a decision first), Consequences, Context, Decision, What no setting or code change can reach on this disk, NewDashboardHandler(), NewReportHandler() (+26 more)

### Community 6 - "apidocs/main.go"
Cohesion: 0.09
Nodes (34): request, Paths, EnsureCertificates(), existingCertificateExpiry(), generateCertificates(), writePEM(), addExamples(), atoi() (+26 more)

### Community 7 - "MachineModeReasonService"
Cohesion: 0.12
Nodes (16): CreateMachineModeReasonRequest, MachineModeReasonFields, MachineModeReasonsResponse, UpdateMachineModeReasonRequest, NewMachineModeReasonHandler(), MachineModeReason, ReasonPeriod, MachineModeReasonRepository (+8 more)

### Community 8 - "api_helpers_test.go"
Cohesion: 0.37
Nodes (7): cncMasterSnapshot, authUserKey, loginAsKey, sessionIDKey, liveValues, machineModelRecord, subscribeAnswer

### Community 9 - "CncMasterSnapshot (34,440 bytes, #pragma"
Cohesion: 0.09
Nodes (47): CncMasterSnapshot (34,440 bytes, #pragma pack(8), x86), AbsPos ([5]float64, Inches / Degrees, Work Coordinate System (WCS) positions), ActiveGCode ([16]byte, ASCII, Currently active G-code group), ActiveProgPath ([256]byte, ASCII Path, Storage path of active NC artifact), AlarmMsg ([128]byte, UTF-8 / ASCII, Alarm description message), AlarmNo (int32, Code (0 = OK), Primary alarm or fault number), AxisLoadXPercentage (int16, Percent (%), Servo X axis drive load (AxisLoadX/Y/ZPercentage)), AxisLoadYPercentage (int16, Percent (%), Servo Y axis drive load (AxisLoadX/Y/ZPercentage)) (+39 more)

### Community 10 - "Supervisor"
Cohesion: 0.16
Nodes (10): Supervisor, 3. Startup: steps 1 – 4, Step 1 — Start collection with the server, Step 3 — Run the collector in the background, Driver, LoadDriver(), loadDLL(), LoadCNCDriver() (+2 more)

### Community 11 - "config.go"
Cohesion: 0.11
Nodes (26): main(), run(), MachineSelection, 0024. Telemetry rows through a RabbitMQ queue, written in batches, Alternatives considered, Consequences, Context, Decision (+18 more)

### Community 12 - "UserCountryRepository"
Cohesion: 0.25
Nodes (3): CreateUserCountryRequest, UserCountry, mapUserCountryError()

### Community 13 - "plcWorker"
Cohesion: 0.17
Nodes (7): changedReads(), previousText(), TestChangedReads(), Endpoint(), backoff, plcRead, plcWorker

### Community 14 - "worker"
Cohesion: 0.06
Nodes (32): 5. Connect and collect, per machine: steps 10 – 17, Step 10 — Get ready to connect, Step 11 — Connect, a few machines at a time, Step 14 — The data collection loop, Step 15 — Store the reading, Step 16 — Every second: dead connection check and live status, Step 17 — Disconnect and try again, `cycleCheckpointInterval` (5 minutes) (+24 more)

### Community 15 - "Hub"
Cohesion: 0.07
Nodes (39): 1. Machine → DLL → server, 2. Worker → hub (before the database), 3. Hub → rooms, 4. Socket.IO → browser, Connecting the socket, Files, How the variable list works, Live data — how a machine value reaches the screen (+31 more)

### Community 16 - "net/http.Request"
Cohesion: 0.09
Nodes (14): axisValuesQuery(), dashboardQuery(), DashboardHandler, queryIDList(), readDashboardRequest(), isSameOrigin(), MachineHandler, ProductionScheduleHandler (+6 more)

### Community 17 - "mode-chart.js"
Cohesion: 0.10
Nodes (64): card(), cell(), chartData(), chartRows(), countByGroup(), currentSpan(), currentWindow(), cycleData() (+56 more)

### Community 18 - "MachineService"
Cohesion: 0.06
Nodes (38): Decision, Decision, PlcReaderResponse, VariableSubscriber, PLCConfig, CreateMachineRequest, MachineFields, UpdateMachineRequest (+30 more)

### Community 19 - "executeAffected"
Cohesion: 0.19
Nodes (6): Part, PartProcess, PartSubProgram, executeAffected(), PartRepository, mapPartError()

### Community 20 - "net/http.ServeMux"
Cohesion: 0.12
Nodes (42): Decision, RequireRole(), registerAuthRoutes(), registerBranchRoutes(), registerBrandRoutes(), registerBreakRoutes(), registerCategoryRoutes(), registerClienteleRoutes() (+34 more)

### Community 21 - "0010. Machine access by an organization filter, worked out on every request"
Cohesion: 0.40
Nodes (4): 0010. Machine access by an organization filter, worked out on every request, Alternatives considered, Consequences, Context

### Community 22 - "UserCityService"
Cohesion: 0.25
Nodes (6): CreateUserCityRequest, UpdateUserCityRequest, validateUserCity(), UserCity, UserCityService, toUserCityResponseError()

### Community 23 - "§10 Diagnostics & Troubleshooting"
Cohesion: 0.12
Nodes (24): Check mode: go run sinumerik_client.go check (OPC UA node existence report), Go Client (sinumerik_client.go, callback -> copy -> render), Prerequisite: 32-bit x86 DLL, compile Go with GOARCH=386, Prerequisite: SIEMENS_USER / SIEMENS_PASS env vars before CNCConnect, Run: go run sinumerik_client.go (live dashboard), §3.1 Environment & Prerequisites, §8 Running the Go Client, §10 Diagnostics & Troubleshooting (+16 more)

### Community 24 - "OperatorTaskService"
Cohesion: 0.09
Nodes (15): CreateMaintenanceTaskRequest, CreateOperatorTaskRequest, OperatorTaskFields, UpdateMaintenanceTaskRequest, UpdateOperatorTaskRequest, MaintenanceTask, OperatorTask, MaintenanceTaskRepository (+7 more)

### Community 25 - "decideMachineMode"
Cohesion: 0.12
Nodes (23): Status, snapshotStatusOf(), decideMachineMode(), holdReason(), machineStateFromReading(), numberingEngine(), programStateFromProcStatus(), ncReading() (+15 more)

### Community 26 - "AuthHandler"
Cohesion: 0.09
Nodes (18): Decision, 0009. Socket.IO live data: the collector pushes each screen's variables, checked per user, Alternatives considered, Consequences, Context, Decision, AuthHandler, CurrentUser() (+10 more)

### Community 27 - "Category"
Cohesion: 0.06
Nodes (20): CreateBrandRequest, UpdateBrandRequest, validateCatalogFields(), CreateCategoryRequest, UpdateCategoryRequest, CreateProductRequest, UpdateProductRequest, validateProductFields() (+12 more)

### Community 28 - ".GetHomeDashboard"
Cohesion: 0.09
Nodes (23): HomeCycles, HomeFleet, HomeMachine, HomePlan, HomeTime, HomeDashboardResponse, HomeHour, HomeModeCount (+15 more)

### Community 29 - "WithTransaction"
Cohesion: 0.16
Nodes (15): WithTransaction(), clockMinutes(), MinutesBetween(), NewShiftHandler(), Shift, NewBreakRepository(), ShiftRepository, mapShiftError() (+7 more)

### Community 30 - "TelemetryQueue"
Cohesion: 0.07
Nodes (24): 30. Telemetry queue messages are gzip-compressed, Alternatives considered, Consequences, Context, Decision, Status, TelemetryReading, TelemetryQueue (+16 more)

### Community 31 - "SessionService"
Cohesion: 0.06
Nodes (23): LoginRequest, describeDevice(), SessionClient, SessionConflictResponse, SessionResponse, NewSessionResponse(), NewSessionResponses(), NewLiveHandler() (+15 more)

### Community 32 - "Worker (internal/monitor/worker.go)"
Cohesion: 0.06
Nodes (29): CNC Data Collection (in-process), writeLog CNC Log Types and Switches, .env Configuration (internal/config), Health Mode History API (public), 7th Sense Server Claude Context, response.SendResponse Format, User CRUD Golden Reference, CncCommunication.dll (32-bit vendor DLL) (+21 more)

### Community 33 - ".GetProductionReport"
Cohesion: 0.17
Nodes (13): Decision, ReportRequest, NewReportMachine(), addPartCycle(), addPrograms(), addShiftCycle(), ReportService, pickShifts() (+5 more)

### Community 34 - "run"
Cohesion: 0.06
Nodes (89): run(), Handler(), Step 0: Measure first, and fix the pool (no RabbitMQ yet), NewSupervisor(), DBConfig, SessionConfig, Connect(), Querier (+81 more)

### Community 35 - "UserService"
Cohesion: 0.24
Nodes (11): CreateUserRequest, CustomerDetails, UpdateUserRequest, UserResponse, ParseDayStart(), TestParseDayStart(), companyProfileFrom(), primaryAddress() (+3 more)

### Community 36 - "HolidayService"
Cohesion: 0.22
Nodes (7): Holiday, HolidayRepository, mapHolidayError(), HolidayService, holidayFromFields(), toHolidayResponseError(), optionalText()

### Community 37 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.22
Nodes (9): 2026-11-26: 40,000 values/s target (ADR 0030), 2026-11-26: ceiling check, 5 minutes at 60,000 values/s, 2026-11-26: verification run, 5 minutes at 40,000 values/s, `.env` settings these results used, How to read the result, How to run, Results log, Telemetry load test results (+1 more)

### Community 38 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.18
Nodes (9): 0015. Operator tasks: a shared task list, assigned per customer and machine model, Alternatives considered, Consequences, Context, 0016. A Task List screen for the operator tasks' master list, Alternatives considered, Consequences, Context (+1 more)

### Community 39 - "pathID"
Cohesion: 0.08
Nodes (13): BreakHandler, ClienteleHandler, DowntimeReasonHandler, HolidayHandler, IdleReasonHandler, MachineDiagnosticsHandler, MachinePlcVariableHandler, plcVariablePath() (+5 more)

### Community 40 - "CncCommunication.dll API & Integration G"
Cohesion: 0.22
Nodes (18): CncCommunication.dll (C++ core runtime, x86, OPC UA inside), Fanuc profile (engine 1, port 8193, Fwlib32.dll + fwlibe1.dll), Fwlib32.dll (Fanuc FOCAS2), fwlibe1.dll (Fanuc FOCAS2), libcrypto-3.dll (OpenSSL), libssl-3.dll (OpenSSL), Engine 1: Fanuc (FOCAS2 Ethernet, fwlib32), OPC UA (Siemens transport, port 4840) (+10 more)

### Community 41 - "UserCellService"
Cohesion: 0.14
Nodes (11): CreateUserCellRequest, UpdateUserCellRequest, validateUserCell(), NewUserCellHandler(), UserCell, UserCellRepository, mapUserCellError(), NewUserCellRepository() (+3 more)

### Community 42 - "TestLiveData"
Cohesion: 0.23
Nodes (6): dialLive(), newLiveTestServer(), TestLiveData(), liveTestClient, liveTestEvent, liveTestServer

### Community 43 - "CncCommunication.dll API & Integration G"
Cohesion: 0.13
Nodes (23): client_cert.der/.pem (X.509 client cert for Siemens OPC UA), client_key.der/.pem (client private key), CNCConnect param machineType (int32 engine id, see §4.2), Engine 0: Simulator (local loopback mock engine), Engine 2: Siemens (Sinumerik OPC UA, active profile), Engine 3: Syntec (Open API / TCP), Engine 4: Mitsubishi (driver not specified), Machine identifier mapping (engine id enum 0-4) (+15 more)

### Community 44 - "0022. Test PLC node IDs in a short OPC UA session of their own"
Cohesion: 0.40
Nodes (5): 0022. Test PLC node IDs in a short OPC UA session of their own, Alternatives considered, Consequences, Context, Decision

### Community 45 - "LiveValue"
Cohesion: 0.09
Nodes (26): Decision, Known issue, 1. Why, and what today looks like, 2. Scope, 3. Design decisions (put these in the ADR), 4. Step-by-step, 5. Later, not in this task, 6. Rules the implementer must keep (+18 more)

### Community 46 - "UserSupervisorService"
Cohesion: 0.15
Nodes (10): CreateUserSupervisorRequest, UpdateUserSupervisorRequest, validateUserSupervisor(), NewUserSupervisorHandler(), UserSupervisor, UserSupervisorRepository, mapUserSupervisorError(), UserSupervisorService (+2 more)

### Community 47 - "NewError"
Cohesion: 0.10
Nodes (14): CreateAddressRequest, UpdateAddressRequest, UpdateLanguageRequest, UpdateLicenceKeyRequest, validDuration(), ValidLicenceKey(), CreateUserStateRequest, validateUserState() (+6 more)

### Community 48 - "Machines API (/machines)"
Cohesion: 0.16
Nodes (18): Clienteles API, Company Scope (companyOwner / ownCompanyCustomer), Current User API (/me theme, language), Customer Display Names (customerName / companyName), Holidays API, Licence Keys API, Machine Catalog Brand-Controller-Model, Machines API (/machines) (+10 more)

### Community 49 - "TestMachineFilterMatrix"
Cohesion: 0.09
Nodes (51): NewMachineHandler(), WithAuthUser(), asTestUser(), clienteleBody(), TestClienteleCRUD(), filterTree, gujaratSeed, levelCase (+43 more)

### Community 50 - "ProductionScheduleRepository"
Cohesion: 0.11
Nodes (6): MachineDayQuantity, MachineQuantity, OperatorJob, ProductionScheduleItem, ProductionScheduleRepository, mapProductionScheduleError()

### Community 51 - "time.Time"
Cohesion: 0.07
Nodes (26): Decision, HomeAlarm, VirtualScreenCycle, VirtualScreenLive, ModeTotalsResponse, NewHomeAlarm(), AxisBucketSeconds(), VirtualScreenResponse (+18 more)

### Community 52 - "BranchService"
Cohesion: 0.14
Nodes (9): CreateBranchRequest, UpdateBranchRequest, validateBranchFields(), Branch, BranchRepository, mapBranchError(), cityOwner(), BranchService (+1 more)

### Community 53 - "AuthUser"
Cohesion: 0.27
Nodes (10): LoginAsResponse, AuthUser, ProductionSchedule, companyOwner(), ownCompanyCustomer(), ProductionScheduleService, saveScheduleItems(), scheduleDetails() (+2 more)

### Community 54 - "MachineCycleRepository"
Cohesion: 0.15
Nodes (8): MachineCyclesResponse, CycleJob, MachineCycle, MachineCycleRepository, mapMachineCycleError(), MachineCycleService, sameID(), toMachineCycleResponseError()

### Community 55 - "newUserServices"
Cohesion: 0.27
Nodes (5): Address, AddressRepository, mapAddressError(), toAddressResponseError(), AddressService

### Community 56 - "CompanyProfile"
Cohesion: 0.28
Nodes (5): CompanyProfile, CompanyProfileRepository, mapCompanyProfileError(), toCompanyProfileResponseError(), CompanyProfileService

### Community 57 - "OEEReportResponse"
Cohesion: 0.48
Nodes (7): ReportOEEDay, ReportOEEMachine, ReportOEEShift, OEEReportResponse, ReportOEE, NewReportOEE(), reportOEE()

### Community 58 - "UserLocationService"
Cohesion: 0.07
Nodes (18): CreateUserLocationRequest, UpdateUserLocationRequest, validateUserLocation(), CreateUserShopRequest, UpdateUserShopRequest, validateUserShop(), NewUserShopHandler(), UserLocation (+10 more)

### Community 59 - "MachineAccuracyService"
Cohesion: 0.18
Nodes (7): MachineAccuracyRequest, NewMachineAccuracyHandler(), MachineAccuracy, MachineAccuracyRepository, mapMachineAccuracyError(), MachineAccuracyService, toMachineAccuracyResponseError()

### Community 60 - "UserProfileRepository"
Cohesion: 0.19
Nodes (5): UserProfile, UserProfileRepository, mapProfileError(), toUserProfileResponseError(), UserProfileService

### Community 61 - "Test list"
Cohesion: 0.04
Nodes (46): 1. The rows are consistent (SQL, no machine needed), 2. The rows agree with the mode log (SQL), 3. The raw signals around one cycle (telemetry and logs), 4. At the machine (floor test), Before the tests (once), Check query, `CNC_CYCLE_MAX_HOURS` (24 hours), `CNC_STALE_SEC` (30 s) and `CNC_QUIET_SEC` (300 s) (+38 more)

### Community 62 - "0001. Go standard library net/http, no web framework"
Cohesion: 0.33
Nodes (5): 0001. Go standard library net/http, no web framework, Alternatives considered, Consequences, Context, Decision

### Community 63 - "0003. PostgreSQL with pgx and hand-written SQL"
Cohesion: 0.33
Nodes (5): 0003. PostgreSQL with pgx and hand-written SQL, Alternatives considered, Consequences, Context, Decision

### Community 64 - "CNC Data Collection Flow"
Cohesion: 0.13
Nodes (15): 1. The big picture, 6. When data is edited: step 18, 7. Shutdown: steps 19 – 20, 8. Reference, 9. Data Reading Flow (Function Names Only), docs/cnc-communication.md, CNC Data Collection Flow, Events in `machine_events` (+7 more)

### Community 65 - "downtimeTally"
Cohesion: 0.23
Nodes (13): ReportMachine, ReportModeTime, DowntimeReportMachine, DowntimeReportResponse, DowntimeReportSummary, ReportReason, ReportStop, ReportTimeDay (+5 more)

### Community 66 - "MachineModePeriod"
Cohesion: 0.20
Nodes (9): TimelinePeriod, ModeTimelineResponse, NewTimelinePeriod(), MachineModeHistoryResponse, MachineModeTotal, MachineModePeriod, maxTime(), periodSpan() (+1 more)

### Community 67 - "newLiveTestServerWith"
Cohesion: 0.14
Nodes (32): NewAuthHandler(), NewBranchHandler(), RoleHandler, NewRoleHandler(), NewSessionHandler(), NewUserCityHandler(), NewUserCountryHandler(), NewUserLocationHandler() (+24 more)

### Community 69 - "LiveHandler"
Cohesion: 0.11
Nodes (12): liveSocket, liveSubscription, LiveSessionExpired, channelRoom(), closeLiveSocket(), decodeLiveMessage(), LiveHandler, liveAck() (+4 more)

### Community 70 - "Execute"
Cohesion: 0.09
Nodes (12): Execute(), SessionState, SessionUser, User, AuthRepository, mapAuthError(), mapLocationError(), NewLocationRepository() (+4 more)

### Community 71 - "onDataCallback(ptr uintptr) uintptr"
Cohesion: 0.14
Nodes (21): Package-level callback singletons (syscall.NewCallback), CNCConnect(ip, port, dataCb, errCb, machineType) int32, CNCConnect param dataCb (uintptr stdcall OnData(const CncMasterSnapshot*)), CNCConnect param errCb (uintptr stdcall OnErr(int32 code, const char* msg)), CNCConnect param ip (const char*, ANSI NUL-terminated), CNCConnect param port (int32, e.g. 4840), CNCdisconnect(machineId int32), CncCommunication.dll API & Integration Guide (Go Client) - text version (+13 more)

### Community 72 - "checkPlcNodeID"
Cohesion: 0.33
Nodes (4): checkPlcNodeID(), TestPlcNodeIDsRequest, UpdatePlcNodeIDRequest, TestCheckPlcNodeID()

### Community 73 - "Break"
Cohesion: 0.16
Nodes (8): NewBreakHandler(), Break, ShiftBreak, BreakRepository, mapBreakError(), breakFromFields(), BreakService, toBreakResponseError()

### Community 74 - "0029. Telemetry queue batches are stored with COPY"
Cohesion: 0.50
Nodes (4): 0029. Telemetry queue batches are stored with COPY, Alternatives considered, Consequences, Context

### Community 75 - "UserLineService"
Cohesion: 0.14
Nodes (10): CreateUserLineRequest, UpdateUserLineRequest, validateUserLine(), NewUserLineHandler(), UserLine, UserLineRepository, mapUserLineError(), UserLineService (+2 more)

### Community 76 - "0008. "Log in as customer" uses a separate session with a path-scoped cookie"
Cohesion: 0.40
Nodes (4): 0008. "Log in as customer" uses a separate session with a path-scoped cookie, Alternatives considered, Consequences, Context

### Community 77 - "0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise"
Cohesion: 0.33
Nodes (5): 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise, Alternatives considered, Consequences, Context, Decision

### Community 78 - "Collector"
Cohesion: 0.25
Nodes (9): 2. All steps at a glance, Step 18 — React to machine and variable changes, Step 20 — Stop the workers and mark machines offline, Step 6 — Record the start and begin following the database, Step 9 — Start one worker per machine, isMachineUnchanged(), newMachineWorker(), sleepUnlessCancelled() (+1 more)

### Community 79 - "31. Deployment in Windows containers on Docker Desktop"
Cohesion: 0.14
Nodes (12): 31. Deployment in Windows containers on Docker Desktop, Alternatives considered, Consequences, Context, Decision, Status, 32. Database, queue and web front in Linux containers, server native on Windows, Alternatives considered (+4 more)

### Community 80 - "Event-driven data flow (no polling in client)"
Cohesion: 0.48
Nodes (5): Flow 1: load DLL, register two stdcall callbacks (syscall.NewCallback), Flow 2: CNCConnect starts DLL background worker thread, Flow 3: worker polls controller, assembles snapshot, invokes data callback, Flow 4: callback copies payload, signals renderer via buffered channel, Flow 5: main goroutine renders live ANSI dashboard

### Community 81 - "MachineCycleListRequest"
Cohesion: 0.33
Nodes (3): DashboardRequest, HomeDashboardRequest, MachineCycleListRequest

### Community 82 - "DashboardService"
Cohesion: 0.17
Nodes (19): Context, CycleCountRow, MachineTimeRow, clipWindows(), cyclesIn(), dayWindows(), DashboardService, hours() (+11 more)

### Community 83 - "ProductionScheduleService"
Cohesion: 0.16
Nodes (11): validDate(), CreateProductionScheduleRequest, OperatorJobFilter, ProductionScheduleFields, ProductionScheduleItemFields, UpdateProductionScheduleRequest, ScheduleDay(), asInvalidSelection() (+3 more)

### Community 84 - "0004. Opaque session token in an HttpOnly cookie"
Cohesion: 0.40
Nodes (4): 0004. Opaque session token in an HttpOnly cookie, Alternatives considered, Consequences, Context

### Community 85 - "context.Context"
Cohesion: 0.11
Nodes (8): MachineModesResponse, MachineModeStatus, Role, levelHasMachines(), mapRoleError(), SessionRepository, levelInMachineFilter(), toRoleResponseError()

### Community 86 - "auth_tokens SHA-256 Hashed Sessions (mig"
Cohesion: 0.67
Nodes (3): auth_tokens SHA-256 Hashed Sessions (migration 014), Per-Request Session and User Re-check, ts_session Cookie (HttpOnly, SameSite=Strict)

### Community 88 - "DowntimeReasonService"
Cohesion: 0.24
Nodes (6): DowntimeReason, DowntimeReasonRepository, mapDowntimeReasonError(), downtimeReasonFromFields(), DowntimeReasonService, toDowntimeReasonResponseError()

### Community 89 - "testDelivery"
Cohesion: 0.11
Nodes (20): Adding a variable to a screen, Browser → server, Connecting, Live data — Socket.IO event contract, Ordering, Rooms (server side), Server → browser, Settings (+12 more)

### Community 93 - "PartService"
Cohesion: 0.23
Nodes (10): CreatePartRequest, PartFields, UpdatePartRequest, ValidPartDrawingFile(), NewPartHandler(), NewPartRepository(), PartService, partFromFields() (+2 more)

### Community 104 - "StatusBoard"
Cohesion: 0.20
Nodes (9): Decision, Decision, ReadsPLCVariables(), NewPlcCollector(), MachineStatus, StatusBoard, NewStatusBoard(), VariableSources() (+1 more)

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
Cohesion: 0.13
Nodes (11): ClienteleFields, CreateClienteleRequest, UpdateClienteleRequest, validClienteleEmail(), NewClienteleHandler(), Clientele, ClienteleRepository, mapClienteleError() (+3 more)

### Community 109 - "BrandRepository"
Cohesion: 0.27
Nodes (3): Brand, BrandRepository, mapBrandError()

### Community 110 - "UserMachineFilter"
Cohesion: 0.38
Nodes (3): UserMachineFilter, UserMachineFilterRepository, userServices

### Community 112 - "user_access_test.go"
Cohesion: 0.34
Nodes (10): LanguageResponse, LicenceKeyDuration, LiveAccessChanged, LiveUnsubscribeRequest, LoginAsRequest, MachineLocationFiltersResponse, RevokeSessionsResponse, ThemeResponse (+2 more)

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

### Community 117 - "Authenticate"
Cohesion: 0.25
Nodes (7): 0014. Session modes and the login conflict, on the existing auth_tokens sessions, Alternatives considered, Consequences, Context, Decision, ParseUserAgent(), Authenticate()

### Community 118 - "UserState"
Cohesion: 0.21
Nodes (5): UserState, UserStateRepository, mapUserStateError(), UserStateService, toUserStateResponseError()

### Community 119 - "0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log"
Cohesion: 0.33
Nodes (5): 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log, Alternatives considered, Consequences, Context, Decision

### Community 120 - "0017. Machine accuracy as one shared list, managed by the superadmin"
Cohesion: 0.33
Nodes (5): 0017. Machine accuracy as one shared list, managed by the superadmin, Alternatives considered, Consequences, Context, Decision

### Community 122 - "MachineHealthRepository"
Cohesion: 0.18
Nodes (10): AxisPoint, FindAxisSet(), AxisSeries, AxisSet, AxisStats, AxisValuesRequest, AxisValuesResponse, minTimeOf() (+2 more)

### Community 123 - ".validate"
Cohesion: 0.47
Nodes (3): BreakFields, CreateBreakRequest, UpdateBreakRequest

### Community 124 - ".validate"
Cohesion: 0.47
Nodes (3): CreateIdleReasonRequest, IdleReasonFields, UpdateIdleReasonRequest

### Community 125 - "writeLog"
Cohesion: 0.46
Nodes (6): Log lines (in `logs/app.log`, search for the message), CNCLogSettings, isLogTypeOn(), TestWriteLog(), writeLog(), logType

### Community 126 - "VariableSubscription"
Cohesion: 0.04
Nodes (39): connectFanucCounter(), main(), run(), bitNode, bitSubscriptions, dllDriver, PMCBitAddress, slot (+31 more)

### Community 128 - "pathID"
Cohesion: 0.08
Nodes (11): MachineCycleHandler, targetUserID(), UserCellHandler, UserCityHandler, UserCountryHandler, UserLineHandler, UserLocationHandler, UserShopHandler (+3 more)

### Community 129 - "0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server"
Cohesion: 0.33
Nodes (5): 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server, Alternatives considered, Consequences, Context, Decision

### Community 130 - "LicenceKeyService"
Cohesion: 0.13
Nodes (12): NewLicenceKey, CreateLicenceKeysRequest, GenerateLicenceKeysRequest, NewLicenceKeyHandler(), GeneratedLicenceKeys, LicenceKey, LicenceKeyRepository, mapLicenceKeyError() (+4 more)

### Community 131 - "ProductionReportResponse"
Cohesion: 0.33
Nodes (8): ProductionReportDay, ProductionReportMachine, ProductionReportShift, ProductionReportHour, ProductionReportPart, ProductionReportResponse, ReportCycleCounts, addHour()

### Community 132 - "33. Report endpoints computed in Go with the dashboard rules"
Cohesion: 0.40
Nodes (4): 33. Report endpoints computed in Go with the dashboard rules, Alternatives considered, Consequences, Status

### Community 133 - ".GetDiagnostics"
Cohesion: 0.07
Nodes (39): DiagnosticPLCVariable, PlcNodeTestResult, DiagnosticCheck, DiagnosticMachine, DiagnosticPLC, DiagnosticVariableRow, MachineDiagnosticsResponse, MachineNetworkResponse (+31 more)

### Community 134 - "net/http.ResponseWriter"
Cohesion: 0.06
Nodes (19): validator, BranchHandler, BrandHandler, CategoryHandler, ControllerHandler, HealthHandler, LicenceKeyHandler, MachineAccuracyHandler (+11 more)

### Community 135 - ".validate"
Cohesion: 0.32
Nodes (5): uniquePositiveIDs(), CreateShiftRequest, ShiftFields, UpdateShiftRequest, validWorkingDays()

### Community 136 - ".validate"
Cohesion: 0.50
Nodes (3): isTimeZone(), isWebsite(), normalizeFilters()

### Community 137 - "validText"
Cohesion: 0.20
Nodes (5): PartProcessFields, PartSubProgramFields, UploadPartDrawingRequest, validText(), PartDrawing

### Community 138 - "testing.T"
Cohesion: 0.09
Nodes (79): TestSnapshotModeFieldOffsets(), TestSnapshotSize(), decodeData(), expectStatus(), newCatalogRouter(), runCatalogCRUD(), sendRequest(), uniqueSuffix() (+71 more)

### Community 139 - "expectDiagnostic"
Cohesion: 0.32
Nodes (8): TestPLCSection(), engineOf(), expectDiagnostic(), TestCollectorCheck(), TestModeCheck(), TestSetupCheck(), TestVariablesCheck(), TestVariableUnreadableReason()

### Community 140 - "main"
Cohesion: 0.43
Nodes (8): cncBitValue, bitItem(), cString(), goString(), itemName(), main(), serverReading(), TestBitItem()

### Community 141 - "TestMachineLocation"
Cohesion: 0.29
Nodes (7): NewUserSupervisorRepository(), equalID(), savedLevel(), setCustomerFilters(), TestMachineLocation(), containsMachineID(), machineRecord

### Community 142 - "logger/logger.go"
Cohesion: 0.40
Nodes (3): main(), Init(), InitFile()

### Community 143 - "Decision"
Cohesion: 0.40
Nodes (6): Decision, FinishCyclesSummary, FinishedCycle, FinishCyclesResponse, NewFinishCyclesSummary(), NewFinishedCycle()

### Community 144 - "0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor"
Cohesion: 0.40
Nodes (5): 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor, Alternatives considered, Consequences, Context, Decision

### Community 145 - "MachineTelemetryService"
Cohesion: 0.14
Nodes (9): 4. Find the machines: steps 5 – 9, Step 5 — Prepare the database, Step 7 — Listen for database changes, Step 8 — Load all active machines, ListenForDatabaseNotifications(), equalEngine(), MonitoredMachine, samePLCConnection() (+1 more)

### Community 146 - "MachineTelemetryRepository"
Cohesion: 0.10
Nodes (9): MachineEvent, MachineLiveStatus, ModeChange, MachineTelemetryRepository, mapMachineTelemetryError(), mapTelemetryError(), execute(), UserMachineAccessRepository (+1 more)

### Community 147 - "0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings"
Cohesion: 0.33
Nodes (6): 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings, Alternatives considered, Consequences, Context, Decision, Measurements (this PC, PostgreSQL alone, 200 batches × 5,000 values, insert + upsert)

### Community 148 - ".validate"
Cohesion: 0.47
Nodes (3): CreateDowntimeReasonRequest, DowntimeReasonFields, UpdateDowntimeReasonRequest

### Community 149 - ".validate"
Cohesion: 0.47
Nodes (3): CreateHolidayRequest, HolidayFields, UpdateHolidayRequest

### Community 151 - "0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector"
Cohesion: 0.50
Nodes (4): 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector, Alternatives considered, Consequences, Context

### Community 152 - "0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go"
Cohesion: 0.50
Nodes (4): 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go, Alternatives considered, Consequences, Context

### Community 157 - "IdleReasonService"
Cohesion: 0.22
Nodes (7): NewIdleReasonHandler(), IdleReason, IdleReasonRepository, mapIdleReasonError(), IdleReasonService, idleReasonFromFields(), toIdleReasonResponseError()

### Community 158 - "UserService"
Cohesion: 0.16
Nodes (8): UserListFilter, NewUserHandler(), AssignableRoles(), CanAssignRole(), canSee(), UserService, toUserResponseError(), userAccess

### Community 159 - "0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes"
Cohesion: 0.18
Nodes (9): 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes, Alternatives considered, Consequences, Context, 0019. Axis values: every stored value when it fits, and zoom by loading the window again, Alternatives considered, Consequences, Context (+1 more)

## Ambiguous Edges - Review These
- `CncCommunication.dll (32-bit vendor DLL)` → `FanucCncCommunication.dll`  [AMBIGUOUS]
  docs/setup-guide.txt · relation: semantically_similar_to
- `Machines API (/machines)` → `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`  [AMBIGUOUS]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf · relation: conceptually_related_to

## Knowledge Gaps
- **33 isolated node(s):** `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse`, `Test Auth (asTestUser, tests/auth_test.go)`, `user_filters Filter Checklist` (+28 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 301 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **21 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CNC Data Collection Flow` connect `CNC Data Collection Flow` to `Worker (internal/monitor/worker.go)`, `Supervisor`, `Collector`, `worker`, `MachineTelemetryService`, `testDelivery`?**
  _High betweenness centrality (0.107) - this node is a cross-community bridge._
- **What connects `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse` to the rest of the system?**
  _33 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `telemetry_load_test.go` be split into smaller, more focused modules?**
  _Cohesion score 0.12682926829268293 - nodes in this community are weakly interconnected._
- **Why does `7th Sense Server Install and Setup Guide` connect `Worker (internal/monitor/worker.go)` to `CNC Data Collection Flow`, `Machines API (/machines)`?**
  _High betweenness centrality (0.098) - this node is a cross-community bridge._
- **Should `ControllerService` be split into smaller, more focused modules?**
  _Cohesion score 0.08080808080808081 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `CncCommunication.dll (32-bit vendor DLL)` and `FanucCncCommunication.dll`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Machines API (/machines)` and `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._