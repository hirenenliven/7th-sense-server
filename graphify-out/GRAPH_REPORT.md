# Graph Report - 7th-sense-server  (2026-12-02)

## Corpus Check
- 409 files · ~356,977 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 5, .toml 1)

## Summary
- 3664 nodes · 34498 edges · 152 communities (132 shown, 20 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 1546 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a20216d1`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TestTelemetryLoad
- newFilterLevelRouter
- telemetry_load_test.go
- MachineModel
- .Validate
- config.go
- apidocs/main.go
- MachineModeReasonService
- api_helpers_test.go
- CncMasterSnapshot (34,440 bytes, #pragma
- AuthHandler
- Querier
- UserCountryRepository
- plcWorker
- worker
- Hub
- net/http.Request
- mode-chart.js
- MachineService
- AuthUser
- net/http.ServeMux
- MachineRepository
- run
- §10 Diagnostics & Troubleshooting
- OperatorTaskService
- decideMachineMode
- .GetOEE
- Product
- HomeDashboardResponse
- WithTransaction
- TelemetryQueue
- sync.Mutex
- Worker (internal/monitor/worker.go)
- 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log
- run
- Execute
- BrandRepository
- 30. Telemetry queue messages are gzip-compressed
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- .validate
- CncCommunication.dll API & Integration G
- Connection
- expectStatus
- CncCommunication.dll API & Integration G
- github.com/jackc/pgx/v5/pgxpool.Pool
- 0029. Telemetry queue batches are stored with COPY
- UserSupervisorService
- NewError
- Machines API (/machines)
- CNC Data Collection Flow
- UserShopService
- Machine
- BranchService
- MaintenanceTaskRepository
- MachineCycleRepository
- newUserServices
- CompanyProfile
- runCatalogCRUD
- UserLineService
- executeAffected
- UserProfileRepository
- Test list
- 0001. Go standard library net/http, no web framework
- 0003. PostgreSQL with pgx and hand-written SQL
- TestLiveData
- Category
- Fixed values and why they are needed
- newLiveTestServerWith
- README.md
- LiveHandler
- New
- onDataCallback(ptr uintptr) uintptr
- testDelivery
- UserService
- downtimeTally
- ProductionScheduleService
- 0008. "Log in as customer" uses a separate session with a path-scoped cookie
- 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise
- plcWorker
- 31. Deployment in Windows containers on Docker Desktop
- Event-driven data flow (no polling in client)
- OEEReportResponse
- MachineModePeriod
- ProductionScheduleRepository
- 0004. Opaque session token in an HttpOnly cookie
- MachineTelemetryRepository
- auth_tokens SHA-256 Hashed Sessions (mig
- HolidayService
- Live data — Socket.IO event contract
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
- TestMachineLocation
- 0005. CNC collector runs inside the API process
- 0006. Page-wise dashboard endpoints returning only chart fields
- 0011. Ponytail plugin for Claude Code, under this repo's rules
- ClienteleService
- UserRepository
- UserMachineFilter
- VirtualScreenResponse
- user_access_test.go
- 0025. A machine is saved at one level of its customer's organization; the path above is read, not stored
- 0007. OpenAPI 3 from swag annotations, Swagger UI behind API_DOCS, generated Postman
- 0002. Layered architecture: handler, DTO, service, repository
- run
- context.Context
- UserState
- 0017. Machine accuracy as one shared list, managed by the superadmin
- validDate
- AxisValuesRequest
- DowntimeReason
- UserCellRepository
- MachineTelemetryService
- VariableSubscription
- SessionRevokedError
- pathID
- .GetMachineSummaries
- LicenceKeyService
- ProductionReportResponse
- 0015. Operator tasks: a shared task list, assigned per customer and machine model
- .GetDiagnostics
- net/http.ResponseWriter
- .validate
- 0014. Session modes and the login conflict, on the existing auth_tokens sessions
- validText
- testing.T
- MachineModeStatus
- 33. Report endpoints computed in Go with the dashboard rules
- LocationRepository
- 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector
- 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go
- 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor
- .FindVariableConfig
- AuthRepository
- .Validate
- net/http.Request
- IdleReasonService
- NewUserService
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

## Communities (152 total, 20 thin omitted)

### Community 0 - "TestTelemetryLoad"
Cohesion: 0.11
Nodes (27): 1. What the script does, 2. Before every run, 3. Pass criteria (every test case), 4. Test cases: step up (worst case, every value changes), 5. Test cases: faster readings (only after LT-08 passes), 6. Test cases: tuning (at the first step that fell behind, or LT-07), 7. Optional: realistic load (not every value changes), 8. Manual resilience checks (with the real server, not the script) (+19 more)

### Community 1 - "newFilterLevelRouter"
Cohesion: 0.14
Nodes (29): NewBranchHandler(), NewUserCityHandler(), NewUserCountryHandler(), NewUserHandler(), NewUserLineHandler(), NewUserLocationHandler(), NewUserShopHandler(), NewUserStateHandler() (+21 more)

### Community 2 - "telemetry_load_test.go"
Cohesion: 0.09
Nodes (27): RabbitMQConfig, DeadLetterQueue(), declareTopology(), dial(), openChannel(), queueDeclareError(), QueueDepth(), SafeURL() (+19 more)

### Community 3 - "MachineModel"
Cohesion: 0.20
Nodes (6): MachineModelRequest, MachineModel, MachineModelRepository, mapMachineModelError(), MachineModelService, toMachineModelResponseError()

### Community 4 - ".Validate"
Cohesion: 0.22
Nodes (14): CreateUserRequest, CustomerDetails, MachineFilter, UpdateUserRequest, normalizeTheme(), TestCreateUserRequestValidate(), TestCreateUserRequestValidateDropsDuplicateMachines(), TestCreateUserRequestValidateNormalizes() (+6 more)

### Community 5 - "config.go"
Cohesion: 0.12
Nodes (24): MachineSelection, 0024. Telemetry rows through a RabbitMQ queue, written in batches, Alternatives considered, Consequences, Context, Load test after migration 039 (2026-11-23), Load test (Step 8), 0028. Telemetry queue tuning settings come from the environment (+16 more)

### Community 6 - "apidocs/main.go"
Cohesion: 0.08
Nodes (37): request, Paths, main(), EnsureCertificates(), existingCertificateExpiry(), generateCertificates(), writePEM(), Init() (+29 more)

### Community 7 - "MachineModeReasonService"
Cohesion: 0.13
Nodes (14): CreateMachineModeReasonRequest, MachineModeReasonFields, MachineModeReasonsResponse, UpdateMachineModeReasonRequest, MachineModeReason, ReasonPeriod, MachineModeReasonRepository, mapMachineModeReasonError() (+6 more)

### Community 8 - "api_helpers_test.go"
Cohesion: 0.38
Nodes (9): cncMasterSnapshot, MachineLocationFiltersResponse, RevokeSessionsResponse, authUserKey, loginAsKey, sessionIDKey, liveValues, machineModelRecord (+1 more)

### Community 9 - "CncMasterSnapshot (34,440 bytes, #pragma"
Cohesion: 0.09
Nodes (47): CncMasterSnapshot (34,440 bytes, #pragma pack(8), x86), AbsPos ([5]float64, Inches / Degrees, Work Coordinate System (WCS) positions), ActiveGCode ([16]byte, ASCII, Currently active G-code group), ActiveProgPath ([256]byte, ASCII Path, Storage path of active NC artifact), AlarmMsg ([128]byte, UTF-8 / ASCII, Alarm description message), AlarmNo (int32, Code (0 = OK), Primary alarm or fault number), AxisLoadXPercentage (int16, Percent (%), Servo X axis drive load (AxisLoadX/Y/ZPercentage)), AxisLoadYPercentage (int16, Percent (%), Servo Y axis drive load (AxisLoadX/Y/ZPercentage)) (+39 more)

### Community 10 - "AuthHandler"
Cohesion: 0.10
Nodes (16): Decision, 0009. Socket.IO live data: the collector pushes each screen's variables, checked per user, Alternatives considered, Consequences, Context, Decision, AuthHandler, isLoginAsKey() (+8 more)

### Community 11 - "Querier"
Cohesion: 0.15
Nodes (21): Querier, NewDashboardHandler(), NewReportHandler(), NewDowntimeReasonRepository(), NewIdleReasonRepository(), NewMachineCycleRepository(), MachineHealthRepository, NewMachineHealthRepository() (+13 more)

### Community 12 - "UserCountryRepository"
Cohesion: 0.22
Nodes (4): CreateUserCountryRequest, UserCountry, mapUserCountryError(), toUserCountryResponseError()

### Community 13 - "plcWorker"
Cohesion: 0.13
Nodes (9): changedReads(), previousText(), TestChangedReads(), Endpoint(), MachineStatus, backoff, plcRead, plcWorker (+1 more)

### Community 14 - "worker"
Cohesion: 0.07
Nodes (30): 2. All steps at a glance, 5. Connect and collect, per machine: steps 10 – 17, Known issue, Retry and timing summary, Step 10 — Get ready to connect, Step 11 — Connect, a few machines at a time, Step 14 — The data collection loop, Step 15 — Store the reading (+22 more)

### Community 15 - "Hub"
Cohesion: 0.07
Nodes (36): 2. Worker → hub (before the database), 3. Hub → rooms, 4. Socket.IO → browser, Connecting the socket, How the variable list works, Live data — how a machine value reaches the screen, Showing a new variable on a screen, Step by step (+28 more)

### Community 16 - "net/http.Request"
Cohesion: 0.07
Nodes (17): BreakHandler, ClienteleHandler, DowntimeReasonHandler, HolidayHandler, IdleReasonHandler, MachineDiagnosticsHandler, MachineModeReasonHandler, MachinePlcVariableHandler (+9 more)

### Community 17 - "mode-chart.js"
Cohesion: 0.10
Nodes (64): card(), cell(), chartData(), chartRows(), countByGroup(), currentSpan(), currentWindow(), cycleData() (+56 more)

### Community 18 - "MachineService"
Cohesion: 0.07
Nodes (28): Decision, Decision, Decision, PlcReaderResponse, CreateMachineRequest, MachineFields, UpdateMachineRequest, validCoordinate() (+20 more)

### Community 19 - "AuthUser"
Cohesion: 0.25
Nodes (8): LoginAsResponse, NewDowntimeReasonHandler(), AuthUser, companyOwner(), ownCompanyCustomer(), downtimeReasonFromFields(), DowntimeReasonService, toDowntimeReasonResponseError()

### Community 20 - "net/http.ServeMux"
Cohesion: 0.12
Nodes (42): Decision, RequireRole(), registerAuthRoutes(), registerBranchRoutes(), registerBrandRoutes(), registerBreakRoutes(), registerCategoryRoutes(), registerClienteleRoutes() (+34 more)

### Community 21 - "MachineRepository"
Cohesion: 0.13
Nodes (11): 0010. Machine access by an organization filter, worked out on every request, Alternatives considered, Consequences, Context, Decision, SeesAllCompanyMachines(), MachineScope, accessibleMachine() (+3 more)

### Community 22 - "run"
Cohesion: 0.43
Nodes (4): connectFanucCounter(), main(), run(), fanucCounter

### Community 23 - "§10 Diagnostics & Troubleshooting"
Cohesion: 0.12
Nodes (24): Check mode: go run sinumerik_client.go check (OPC UA node existence report), Go Client (sinumerik_client.go, callback -> copy -> render), Prerequisite: 32-bit x86 DLL, compile Go with GOARCH=386, Prerequisite: SIEMENS_USER / SIEMENS_PASS env vars before CNCConnect, Run: go run sinumerik_client.go (live dashboard), §3.1 Environment & Prerequisites, §8 Running the Go Client, §10 Diagnostics & Troubleshooting (+16 more)

### Community 24 - "OperatorTaskService"
Cohesion: 0.19
Nodes (9): CreateOperatorTaskRequest, OperatorTaskFields, UpdateOperatorTaskRequest, OperatorTask, OperatorTaskRepository, mapOperatorTaskError(), OperatorTaskService, operatorTaskFromFields() (+1 more)

### Community 25 - "decideMachineMode"
Cohesion: 0.15
Nodes (20): decideMachineMode(), holdReason(), machineStateFromReading(), numberingEngine(), programStateFromProcStatus(), ncReading(), TestDecideMachineMode(), TestDecideMachineModeConditions() (+12 more)

### Community 26 - ".GetOEE"
Cohesion: 0.17
Nodes (11): Decision, FinishCyclesSummary, FinishedCycle, CycleCountRow, DashboardRequest, FinishCyclesResponse, OEEResponse, NewFinishCyclesSummary() (+3 more)

### Community 27 - "Product"
Cohesion: 0.16
Nodes (9): CreateProductRequest, UpdateProductRequest, validateProductFields(), Product, ProductRepository, mapProductError(), ProductService, productImageOrDefault() (+1 more)

### Community 28 - "HomeDashboardResponse"
Cohesion: 0.12
Nodes (22): HomeAlarm, HomeCycles, HomeFleet, HomeMachine, HomePlan, HomeTime, HomeDashboardResponse, HomeHour (+14 more)

### Community 29 - "WithTransaction"
Cohesion: 0.07
Nodes (30): WithTransaction(), BreakFields, CreateBreakRequest, UpdateBreakRequest, clockMinutes(), CreateShiftRequest, ShiftFields, UpdateShiftRequest (+22 more)

### Community 30 - "TelemetryQueue"
Cohesion: 0.04
Nodes (51): 0026. Telemetry writes: one asynchronous commit per batch, one index less, PostgreSQL settings, Alternatives considered, Consequences, Context, Measurements (this PC, PostgreSQL alone, 200 batches × 5,000 values, insert + upsert), 30. Telemetry queue messages are gzip-compressed, Alternatives considered, Consequences (+43 more)

### Community 31 - "sync.Mutex"
Cohesion: 0.06
Nodes (23): Decision, LoginRequest, describeDevice(), SessionClient, SessionConflictResponse, SessionResponse, NewSessionResponse(), NewSessionResponses() (+15 more)

### Community 32 - "Worker (internal/monitor/worker.go)"
Cohesion: 0.06
Nodes (29): CNC Data Collection (in-process), writeLog CNC Log Types and Switches, .env Configuration (internal/config), Health Mode History API (public), 7th Sense Server Claude Context, response.SendResponse Format, User CRUD Golden Reference, CncCommunication.dll (32-bit vendor DLL) (+21 more)

### Community 33 - "0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log"
Cohesion: 0.33
Nodes (5): 0012. Downtime and idle reasons on a period: one table, tied to machine_mode_log, Alternatives considered, Consequences, Context, Decision

### Community 34 - "run"
Cohesion: 0.11
Nodes (42): run(), NewBrandHandler(), NewBreakHandler(), NewCategoryHandler(), NewClienteleHandler(), NewControllerHandler(), NewHolidayHandler(), NewMachineModelHandler() (+34 more)

### Community 35 - "Execute"
Cohesion: 0.15
Nodes (4): Execute(), AxisVariable, ClienteleRepository, mapClienteleError()

### Community 36 - "BrandRepository"
Cohesion: 0.07
Nodes (18): CreateBrandRequest, UpdateBrandRequest, validateCatalogFields(), CreateCategoryRequest, UpdateCategoryRequest, CreateControllerRequest, UpdateControllerRequest, validateControllerFields() (+10 more)

### Community 37 - "30. Telemetry queue messages are gzip-compressed"
Cohesion: 0.22
Nodes (9): 2026-11-26: 40,000 values/s target (ADR 0030), 2026-11-26: ceiling check, 5 minutes at 60,000 values/s, 2026-11-26: verification run, 5 minutes at 40,000 values/s, `.env` settings these results used, How to read the result, How to run, Results log, Telemetry load test results (+1 more)

### Community 38 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.29
Nodes (5): 0016. A Task List screen for the operator tasks' master list, Alternatives considered, Consequences, Context, Decision

### Community 39 - ".validate"
Cohesion: 0.47
Nodes (3): CreateHolidayRequest, HolidayFields, UpdateHolidayRequest

### Community 40 - "CncCommunication.dll API & Integration G"
Cohesion: 0.22
Nodes (18): CncCommunication.dll (C++ core runtime, x86, OPC UA inside), Fanuc profile (engine 1, port 8193, Fwlib32.dll + fwlibe1.dll), Fwlib32.dll (Fanuc FOCAS2), fwlibe1.dll (Fanuc FOCAS2), libcrypto-3.dll (OpenSSL), libssl-3.dll (OpenSSL), Engine 1: Fanuc (FOCAS2 Ethernet, fwlib32), OPC UA (Siemens transport, port 4840) (+10 more)

### Community 41 - "Connection"
Cohesion: 0.08
Nodes (20): dllDriver, slot, Step 12 — Call the DLL's CNCConnect, Step 13 — The DLL sends data, Step 17 — Disconnect and try again, Step 2 — Load the DLL, 1. Machine → DLL → server, Connection (+12 more)

### Community 42 - "expectStatus"
Cohesion: 0.12
Nodes (56): NewMachineHandler(), CrossOrigin(), Logger(), Recoverer(), asTestUser(), decodeData(), expectStatus(), uniqueSuffix() (+48 more)

### Community 43 - "CncCommunication.dll API & Integration G"
Cohesion: 0.13
Nodes (23): client_cert.der/.pem (X.509 client cert for Siemens OPC UA), client_key.der/.pem (client private key), CNCConnect param machineType (int32 engine id, see §4.2), Engine 0: Simulator (local loopback mock engine), Engine 2: Siemens (Sinumerik OPC UA, active profile), Engine 3: Syntec (Open API / TCP), Engine 4: Mitsubishi (driver not specified), Machine identifier mapping (engine id enum 0-4) (+15 more)

### Community 44 - "github.com/jackc/pgx/v5/pgxpool.Pool"
Cohesion: 0.17
Nodes (15): main(), run(), Supervisor, Decision, 0027. Telemetry queue under overload: larger confirm groups, the writers' own database pool; the 2 lakh values/s ceiling, Alternatives considered (each needs a decision first), Consequences, Context (+7 more)

### Community 45 - "0029. Telemetry queue batches are stored with COPY"
Cohesion: 0.50
Nodes (4): 0029. Telemetry queue batches are stored with COPY, Alternatives considered, Consequences, Context

### Community 46 - "UserSupervisorService"
Cohesion: 0.09
Nodes (17): CreateUserCellRequest, UpdateUserCellRequest, validateUserCell(), CreateUserSupervisorRequest, UpdateUserSupervisorRequest, validateUserSupervisor(), NewUserCellHandler(), NewUserSupervisorHandler() (+9 more)

### Community 47 - "NewError"
Cohesion: 0.09
Nodes (21): CreateAddressRequest, UpdateAddressRequest, UpdateLanguageRequest, UpdateLicenceKeyRequest, validDuration(), ValidLicenceKey(), CreateProductionScheduleRequest, ProductionScheduleFields (+13 more)

### Community 48 - "Machines API (/machines)"
Cohesion: 0.16
Nodes (18): Clienteles API, Company Scope (companyOwner / ownCompanyCustomer), Current User API (/me theme, language), Customer Display Names (customerName / companyName), Holidays API, Licence Keys API, Machine Catalog Brand-Controller-Model, Machines API (/machines) (+10 more)

### Community 49 - "CNC Data Collection Flow"
Cohesion: 0.11
Nodes (16): 1. The big picture, 3. Startup: steps 1 – 4, 6. When data is edited: step 18, 7. Shutdown: steps 19 – 20, 8. Reference, 9. Data Reading Flow (Function Names Only), docs/cnc-communication.md, CNC Data Collection Flow (+8 more)

### Community 50 - "UserShopService"
Cohesion: 0.15
Nodes (8): CreateUserShopRequest, UpdateUserShopRequest, validateUserShop(), UserShop, UserShopRepository, mapUserShopError(), UserShopService, toUserShopResponseError()

### Community 51 - "Machine"
Cohesion: 0.17
Nodes (12): Decision, AxisBucketSeconds(), ReportRequest, Machine, ReasonSpan, currentMode(), DashboardService, addPrograms() (+4 more)

### Community 52 - "BranchService"
Cohesion: 0.05
Nodes (27): CreateBranchRequest, UpdateBranchRequest, validateBranchFields(), CreateUserCityRequest, UpdateUserCityRequest, validateUserCity(), CreateUserLocationRequest, UpdateUserLocationRequest (+19 more)

### Community 53 - "MaintenanceTaskRepository"
Cohesion: 0.14
Nodes (6): CreateMaintenanceTaskRequest, UpdateMaintenanceTaskRequest, MaintenanceTask, MaintenanceTaskRepository, mapMaintenanceTaskError(), toMaintenanceTaskResponseError()

### Community 54 - "MachineCycleRepository"
Cohesion: 0.12
Nodes (11): One running cycle per machine, MachineCyclesResponse, NewMachineCycleHandler(), CycleJob, MachineCycle, JobProgress, MachineCycleRepository, mapMachineCycleError() (+3 more)

### Community 55 - "newUserServices"
Cohesion: 0.21
Nodes (9): Address, AddressRepository, mapAddressError(), NewAddressRepository(), NewAddressService(), toAddressResponseError(), newUserServices(), AddressService (+1 more)

### Community 56 - "CompanyProfile"
Cohesion: 0.23
Nodes (8): CompanyProfile, CompanyProfileRepository, mapCompanyProfileError(), NewCompanyProfileRepository(), NewCompanyProfileService(), toCompanyProfileResponseError(), CompanyProfileService, TestCompanyProfileCRUD()

### Community 57 - "runCatalogCRUD"
Cohesion: 0.23
Nodes (15): containsID(), newCatalogRouter(), runCatalogCRUD(), createTestRecord(), TestBrandCRUD(), TestCategoryCRUD(), TestControllerBrand(), TestControllerCRUD() (+7 more)

### Community 58 - "UserLineService"
Cohesion: 0.15
Nodes (8): CreateUserLineRequest, UpdateUserLineRequest, validateUserLine(), UserLine, UserLineRepository, mapUserLineError(), UserLineService, toUserLineResponseError()

### Community 59 - "executeAffected"
Cohesion: 0.06
Nodes (28): PartProcessFields, PartSubProgramFields, MachineAccuracyRequest, CreatePartRequest, PartFields, UpdatePartRequest, ValidPartDrawingFile(), NewMachineAccuracyHandler() (+20 more)

### Community 60 - "UserProfileRepository"
Cohesion: 0.14
Nodes (10): UserProfile, UserProfileRepository, mapProfileError(), NewUserProfileRepository(), NewUserProfileService(), toUserProfileResponseError(), UserProfileService, sameClock() (+2 more)

### Community 61 - "Test list"
Cohesion: 0.05
Nodes (38): 1. The rows are consistent (SQL, no machine needed), 2. The rows agree with the mode log (SQL), 3. The raw signals around one cycle (telemetry and logs), 4. At the machine (floor test), Before the tests (once), Check query, Completed, Floor tests on the HUMA panel (Fanuc) (+30 more)

### Community 62 - "0001. Go standard library net/http, no web framework"
Cohesion: 0.29
Nodes (6): 0001. Go standard library net/http, no web framework, Alternatives considered, Consequences, Context, Decision, Chain()

### Community 63 - "0003. PostgreSQL with pgx and hand-written SQL"
Cohesion: 0.33
Nodes (5): 0003. PostgreSQL with pgx and hand-written SQL, Alternatives considered, Consequences, Context, Decision

### Community 64 - "TestLiveData"
Cohesion: 0.25
Nodes (6): dialLive(), newLiveTestServer(), TestLiveData(), liveTestClient, liveTestEvent, liveTestServer

### Community 65 - "Category"
Cohesion: 0.25
Nodes (5): Category, CategoryRepository, mapCategoryError(), CategoryService, toCategoryResponseError()

### Community 66 - "Fixed values and why they are needed"
Cohesion: 0.29
Nodes (7): `CNC_CYCLE_MAX_HOURS` (24 hours), `CNC_STALE_SEC` (30 s) and `CNC_QUIET_SEC` (300 s), `cycleCounterGrace` and `cycleStartGrace` (5 seconds each), `emergencyResetGrace` (2 seconds), Fixed values and why they are needed, `loopMinimumDropFraction` (0.5), `maxPartCountStep` (1)

### Community 67 - "newLiveTestServerWith"
Cohesion: 0.30
Nodes (11): SessionConfig, NewAuthHandler(), NewLiveHandler(), NewSessionHandler(), Authenticate(), NewAuthRepository(), AuthService, NewAuthService() (+3 more)

### Community 69 - "LiveHandler"
Cohesion: 0.09
Nodes (15): liveSocket, liveSubscription, LiveSessionExpired, channelRoom(), closeLiveSocket(), decodeLiveMessage(), LiveHandler, isSameOrigin() (+7 more)

### Community 70 - "New"
Cohesion: 0.23
Nodes (13): NewLicenceKeyHandler(), NewMachineModeReasonHandler(), NewProductionScheduleHandler(), Middleware, NewLicenceKeyRepository(), NewMachineDiagnosticsRepository(), New(), NewLicenceKeyService() (+5 more)

### Community 71 - "onDataCallback(ptr uintptr) uintptr"
Cohesion: 0.14
Nodes (21): Package-level callback singletons (syscall.NewCallback), CNCConnect(ip, port, dataCb, errCb, machineType) int32, CNCConnect param dataCb (uintptr stdcall OnData(const CncMasterSnapshot*)), CNCConnect param errCb (uintptr stdcall OnErr(int32 code, const char* msg)), CNCConnect param ip (const char*, ANSI NUL-terminated), CNCConnect param port (int32, e.g. 4840), CNCdisconnect(machineId int32), CncCommunication.dll API & Integration Guide (Go Client) - text version (+13 more)

### Community 72 - "testDelivery"
Cohesion: 0.42
Nodes (10): newTestWriter(), runWriter(), testDelivery(), TestWriterAcksOnlyAfterSuccess(), TestWriterDeadLettersRefusedAndUndecodableReadings(), TestWriterFlushesBySize(), TestWriterFlushesByTime(), TestWriterWritesLastBatchAtStop() (+2 more)

### Community 73 - "UserService"
Cohesion: 0.17
Nodes (13): UserResponse, ParseDayStart(), TestParseDayStart(), AssignableRoles(), CanAssignRole(), canSee(), companyProfileFrom(), UserService (+5 more)

### Community 74 - "downtimeTally"
Cohesion: 0.20
Nodes (15): ReportMachine, ReportModeTime, DowntimeReportMachine, DowntimeReportResponse, DowntimeReportSummary, ReportReason, ReportStop, ReportTimeDay (+7 more)

### Community 75 - "ProductionScheduleService"
Cohesion: 0.40
Nodes (6): ProductionSchedule, ProductionScheduleService, saveScheduleItems(), scheduleDetails(), scheduleFromFields(), toProductionScheduleResponseError()

### Community 76 - "0008. "Log in as customer" uses a separate session with a path-scoped cookie"
Cohesion: 0.40
Nodes (4): 0008. "Log in as customer" uses a separate session with a path-scoped cookie, Alternatives considered, Consequences, Context

### Community 77 - "0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise"
Cohesion: 0.33
Nodes (5): 0020. Machine PLC node IDs: the machine's own node ID in machine_variables, default otherwise, Alternatives considered, Consequences, Context, Decision

### Community 78 - "plcWorker"
Cohesion: 0.10
Nodes (22): 4. Find the machines: steps 5 – 9, Log lines (in `logs/app.log`, search for the message), Step 18 — React to machine and variable changes, Step 20 — Stop the workers and mark machines offline, Step 3 — Run the collector in the background, Step 6 — Record the start and begin following the database, Step 7 — Listen for database changes, Step 8 — Load all active machines (+14 more)

### Community 79 - "31. Deployment in Windows containers on Docker Desktop"
Cohesion: 0.15
Nodes (11): 31. Deployment in Windows containers on Docker Desktop, Alternatives considered, Consequences, Decision, Status, 32. Database, queue and web front in Linux containers, server native on Windows, Alternatives considered, Consequences (+3 more)

### Community 80 - "Event-driven data flow (no polling in client)"
Cohesion: 0.48
Nodes (5): Flow 1: load DLL, register two stdcall callbacks (syscall.NewCallback), Flow 2: CNCConnect starts DLL background worker thread, Flow 3: worker polls controller, assembles snapshot, invokes data callback, Flow 4: callback copies payload, signals renderer via buffered channel, Flow 5: main goroutine renders live ANSI dashboard

### Community 81 - "OEEReportResponse"
Cohesion: 0.48
Nodes (7): ReportOEEDay, ReportOEEMachine, ReportOEEShift, OEEReportResponse, ReportOEE, NewReportOEE(), reportOEE()

### Community 82 - "MachineModePeriod"
Cohesion: 0.14
Nodes (20): Context, TimelinePeriod, MachineTimeRow, ModeTimelineResponse, NewTimelinePeriod(), MachineModeHistoryResponse, MachineModeTotal, MachineModePeriod (+12 more)

### Community 83 - "ProductionScheduleRepository"
Cohesion: 0.13
Nodes (5): MachineDayQuantity, MachineQuantity, ProductionScheduleItem, ProductionScheduleRepository, mapProductionScheduleError()

### Community 84 - "0004. Opaque session token in an HttpOnly cookie"
Cohesion: 0.40
Nodes (4): 0004. Opaque session token in an HttpOnly cookie, Alternatives considered, Consequences, Context

### Community 85 - "MachineTelemetryRepository"
Cohesion: 0.06
Nodes (17): Decision, Decision, Step 5 — Prepare the database, ModeTotalsResponse, AlarmCount, MachineEvent, MachineLiveStatus, ModeChange (+9 more)

### Community 86 - "auth_tokens SHA-256 Hashed Sessions (mig"
Cohesion: 0.67
Nodes (3): auth_tokens SHA-256 Hashed Sessions (migration 014), Per-Request Session and User Re-check, ts_session Cookie (HttpOnly, SameSite=Strict)

### Community 88 - "HolidayService"
Cohesion: 0.22
Nodes (7): Holiday, HolidayRepository, mapHolidayError(), HolidayService, holidayFromFields(), toHolidayResponseError(), optionalText()

### Community 89 - "Live data — Socket.IO event contract"
Cohesion: 0.18
Nodes (8): Adding a variable to a screen, Browser → server, Connecting, Live data — Socket.IO event contract, Ordering, Rooms (server side), Server → browser, Settings

### Community 104 - "TestMachineLocation"
Cohesion: 0.20
Nodes (11): locationRecord, createLocatedMachine(), equalID(), locationBody(), newOrganizationFixture(), savedLevel(), setCustomerFilters(), TestMachineLocation() (+3 more)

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
Cohesion: 0.21
Nodes (8): ClienteleFields, CreateClienteleRequest, UpdateClienteleRequest, validClienteleEmail(), Clientele, clienteleFromFields(), ClienteleService, toClienteleResponseError()

### Community 109 - "UserRepository"
Cohesion: 0.31
Nodes (4): UserListFilter, User, UserRepository, mapUserError()

### Community 110 - "UserMachineFilter"
Cohesion: 0.24
Nodes (6): UserMachineFilter, UserMachineFilterRepository, NewUserMachineFilterRepository(), userAccess, userServices, userAccess

### Community 111 - "VirtualScreenResponse"
Cohesion: 0.25
Nodes (6): VirtualScreenCycle, VirtualScreenLive, VirtualScreenResponse, NewVirtualScreenLive(), LiveVariable, MachineAlarm

### Community 112 - "user_access_test.go"
Cohesion: 0.35
Nodes (7): LanguageResponse, LicenceKeyDuration, LiveAccessChanged, LiveUnsubscribeRequest, ThemeResponse, licenceKeyDurations(), Envelope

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
Cohesion: 0.14
Nodes (4): ListenForDatabaseNotifications(), levelHasMachines(), SessionRepository, levelInMachineFilter()

### Community 118 - "UserState"
Cohesion: 0.19
Nodes (5): CreateUserStateRequest, validateUserState(), UserState, mapUserStateError(), toUserStateResponseError()

### Community 119 - "0017. Machine accuracy as one shared list, managed by the superadmin"
Cohesion: 0.40
Nodes (4): 0017. Machine accuracy as one shared list, managed by the superadmin, Alternatives considered, Consequences, Context

### Community 120 - "validDate"
Cohesion: 0.17
Nodes (5): HomeDashboardRequest, MachineCycleListRequest, validDate(), OperatorJobFilter, OperatorJob

### Community 122 - "AxisValuesRequest"
Cohesion: 0.10
Nodes (17): 0019. Axis values: every stored value when it fits, and zoom by loading the window again, Alternatives considered, Consequences, Context, Decision, AxisPoint, FindAxisSet(), AxisSeries (+9 more)

### Community 123 - "DowntimeReason"
Cohesion: 0.36
Nodes (4): DowntimeReason, DowntimeReasonRepository, mapDowntimeReasonError(), NewDowntimeReasonService()

### Community 124 - "UserCellRepository"
Cohesion: 0.36
Nodes (3): UserCell, UserCellRepository, mapUserCellError()

### Community 125 - "MachineTelemetryService"
Cohesion: 0.11
Nodes (27): Decision, Context, Driver, LoadDriver(), VariableSubscriber, LoadCNCDriver(), CNCConfig, PLCConfig (+19 more)

### Community 126 - "VariableSubscription"
Cohesion: 0.08
Nodes (25): bitNode, bitSubscriptions, 0022. Test PLC node IDs in a short OPC UA session of their own, Alternatives considered, Consequences, Context, Decision, newBitSubscriptions() (+17 more)

### Community 128 - "pathID"
Cohesion: 0.08
Nodes (11): MachineCycleHandler, targetUserID(), UserCellHandler, UserCityHandler, UserCountryHandler, UserLineHandler, UserLocationHandler, UserShopHandler (+3 more)

### Community 129 - ".GetMachineSummaries"
Cohesion: 0.36
Nodes (5): MachineSummary, NewMachineSummary(), addOEEDay(), machineOEE, oeeSum

### Community 130 - "LicenceKeyService"
Cohesion: 0.14
Nodes (11): NewLicenceKey, CreateLicenceKeysRequest, GenerateLicenceKeysRequest, GeneratedLicenceKeys, LicenceKey, LicenceKeyRepository, mapLicenceKeyError(), LicenceKeyService (+3 more)

### Community 131 - "ProductionReportResponse"
Cohesion: 0.18
Nodes (14): ProductionReportDay, ProductionReportMachine, ProductionReportShift, ProductionReportHour, ProductionReportPart, ProductionReportResponse, ReportCycleCounts, NewReportCycleCounts() (+6 more)

### Community 132 - "0015. Operator tasks: a shared task list, assigned per customer and machine model"
Cohesion: 0.33
Nodes (5): 0015. Operator tasks: a shared task list, assigned per customer and machine model, Alternatives considered, Consequences, Context, Decision

### Community 133 - ".GetDiagnostics"
Cohesion: 0.06
Nodes (45): 0013. Machine diagnostics: reasons from what the collector recorded, network tested from the server, Alternatives considered, Consequences, Context, DiagnosticPLCVariable, DiagnosticCheck, DiagnosticMachine, DiagnosticPLC (+37 more)

### Community 134 - "net/http.ResponseWriter"
Cohesion: 0.06
Nodes (15): validator, BranchHandler, BrandHandler, CategoryHandler, ControllerHandler, HealthHandler, LicenceKeyHandler, MachineAccuracyHandler (+7 more)

### Community 135 - ".validate"
Cohesion: 0.47
Nodes (3): CreateDowntimeReasonRequest, DowntimeReasonFields, UpdateDowntimeReasonRequest

### Community 136 - "0014. Session modes and the login conflict, on the existing auth_tokens sessions"
Cohesion: 0.40
Nodes (4): 0014. Session modes and the login conflict, on the existing auth_tokens sessions, Alternatives considered, Consequences, Context

### Community 137 - "validText"
Cohesion: 0.20
Nodes (4): UploadPartDrawingRequest, uniquePositiveIDs(), validText(), validWorkingDays()

### Community 138 - "testing.T"
Cohesion: 0.07
Nodes (69): Handler(), TestSnapshotModeFieldOffsets(), TestSnapshotSize(), WithAuthUser(), sendRequest(), TestAPIDocs(), mustDecode(), TestAxisValues() (+61 more)

### Community 140 - "33. Report endpoints computed in Go with the dashboard rules"
Cohesion: 0.40
Nodes (4): 33. Report endpoints computed in Go with the dashboard rules, Alternatives considered, Consequences, Status

### Community 141 - "LocationRepository"
Cohesion: 0.50
Nodes (3): mapLocationError(), NewLocationRepository(), LocationRepository

### Community 142 - "0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector"
Cohesion: 0.50
Nodes (4): 0021. Read PLC variables over OPC UA with gopcua, in-process beside the CNC collector, Alternatives considered, Consequences, Context

### Community 143 - "0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go"
Cohesion: 0.50
Nodes (4): 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go, Alternatives considered, Consequences, Context

### Community 144 - "0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor"
Cohesion: 0.40
Nodes (5): 0023. PLC reader: short session timeout, and read the nodes the controller has no room to monitor, Alternatives considered, Consequences, Context, Decision

### Community 145 - ".FindVariableConfig"
Cohesion: 0.08
Nodes (20): PMCBitAddress, Decision, Files, PlcNodeTestResult, ParsePMCBitAddress(), TestParsePMCBitAddress(), checkPlcNodeID(), PlcNodeTestResponse (+12 more)

### Community 146 - "AuthRepository"
Cohesion: 0.27
Nodes (4): SessionState, SessionUser, AuthRepository, mapAuthError()

### Community 149 - "net/http.Request"
Cohesion: 0.10
Nodes (13): axisValuesQuery(), dashboardQuery(), DashboardHandler, queryIDList(), readDashboardRequest(), MachineHandler, OperatorTaskHandler, readOperatorJobFilter() (+5 more)

### Community 157 - "IdleReasonService"
Cohesion: 0.15
Nodes (11): CreateIdleReasonRequest, IdleReasonFields, UpdateIdleReasonRequest, NewIdleReasonHandler(), IdleReason, IdleReasonRepository, mapIdleReasonError(), IdleReasonService (+3 more)

### Community 158 - "NewUserService"
Cohesion: 0.20
Nodes (10): RoleHandler, NewRoleHandler(), Role, RoleRepository, mapRoleError(), NewRoleRepository(), RoleService, NewRoleService() (+2 more)

### Community 159 - "0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes"
Cohesion: 0.29
Nodes (5): 0018. Machine Health X / Y / Z charts: downsampled in SQL, timed, on the machine-health routes, Alternatives considered, Consequences, Context, Decision

## Ambiguous Edges - Review These
- `CncCommunication.dll (32-bit vendor DLL)` → `FanucCncCommunication.dll`  [AMBIGUOUS]
  docs/setup-guide.txt · relation: semantically_similar_to
- `Machines API (/machines)` → `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`  [AMBIGUOUS]
  docs/CncCommunication.dll — API & Integration Guide (Go Client).pdf · relation: conceptually_related_to

## Knowledge Gaps
- **33 isolated node(s):** `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse`, `Test Auth (asTestUser, tests/auth_test.go)`, `user_filters Filter Checklist` (+28 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 299 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CNC Data Collection Flow` connect `CNC Data Collection Flow` to `Worker (internal/monitor/worker.go)`, `Live data — Socket.IO event contract`, `worker`, `plcWorker`?**
  _High betweenness centrality (0.117) - this node is a cross-community bridge._
- **What connects `7th-sense-server`, `middleware.RequireRole / routes.adminOnly`, `response.SendResponse` to the rest of the system?**
  _33 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TestTelemetryLoad` be split into smaller, more focused modules?**
  _Cohesion score 0.1092436974789916 - nodes in this community are weakly interconnected._
- **Why does `2. All steps at a glance` connect `worker` to `Connection`, `MachineTelemetryService`, `plcWorker`, `CNC Data Collection Flow`?**
  _High betweenness centrality (0.100) - this node is a cross-community bridge._
- **Should `newFilterLevelRouter` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `CncCommunication.dll (32-bit vendor DLL)` and `FanucCncCommunication.dll`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Machines API (/machines)` and `Snapshot Fields (positions, spindle, feed, program, tool, alarms)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._