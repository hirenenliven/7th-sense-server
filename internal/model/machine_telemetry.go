package model

import "time"

// Machine modes (machine_modes, the ids of the old machines_modes table) the collector sets.
// The user modes (2 Loading / Unloading, 7 Planned Downtime, 13 Leave Planned Downtime) and
// the cycle modes (8, 10, 11) are not set by the collector.
const (
	ModeSetup        = 1
	ModeInProduction = 3
	ModeHold         = 4
	ModeIdle         = 5
	ModeDowntime     = 6
	ModeOffline      = 9
	ModeRapid        = 12
)

// CNC engines (controllers.cnc_engine, the DLL's machineType).
const (
	EngineSimulator  = 0
	EngineFanuc      = 1
	EngineSiemens    = 2
	EngineSyntec     = 3
	EngineMitsubishi = 4
)

// OpModeNamesByEngine names a MachineMode (opMode) value the way each engine numbers it.
var OpModeNamesByEngine = map[int]map[int]string{
	EngineFanuc:   {0: "MDI", 1: "AUTO", 3: "EDIT", 5: "JOG", 9: "REF"},
	EngineSiemens: {0: "JOG", 1: "MDA", 2: "AUTO"},
}

// Machine event types (machine_events.event_type).
const (
	EventCollectorStart = "collector_start"
	EventCollectorStop  = "collector_stop"
	EventValuesDropped  = "values_dropped"
	EventConfigError    = "config_error"
	EventConnectOK      = "connect_ok"
	EventConnectFailed  = "connect_failed"
	EventDisconnected   = "disconnected"
	EventStale          = "stale"
	EventReconnect      = "reconnect"
	EventDLLError       = "dll_error"
	EventAlarmOn        = "alarm_on"
	EventAlarmOff       = "alarm_off"
	EventEmergencyOn    = "emergency_on"
	EventEmergencyOff   = "emergency_off"
)

// MonitoredMachine is a machine a collector connects to: active and not deleted.
// Password is what the collector logs in to the controller with; it is never logged.
type MonitoredMachine struct {
	ID                    int64  `db:"id"`
	Name                  string `db:"name"`
	LiveIP                string `db:"live_ip"`
	Port                  int    `db:"port"`
	Username              string `db:"username"`
	Password              string `db:"password" json:"-"`
	ControllerVersionType int    `db:"controller_version_type"` // 1 = 828D, 2 = 840D, 0 = not set
	CNCEngine             *int   `db:"cnc_engine"`              // NULL = the controller has no engine set
	SecurityMode          string `db:"security_mode"`           // OPC UA: None | Basic256Sha256 (PLC reader)
}

// ReadsPLCVariables reports whether the PLC reader reads the PLC variables of machines of engine:
// Fanuc and Siemens, whose PLC the CNC DLL's ReadAnyBitData / SiemensReadAnyBit reads (FOCAS / OPC UA inside the DLL).
func ReadsPLCVariables(engine *int) bool {
	return engine != nil && (*engine == EngineFanuc || *engine == EngineSiemens)
}

// SameConnection reports whether other is reached the same way (a change needs a reconnect).
func (machine MonitoredMachine) SameConnection(other MonitoredMachine) bool {
	return machine.LiveIP == other.LiveIP && machine.Port == other.Port &&
		machine.Username == other.Username && machine.Password == other.Password &&
		equalEngine(machine.CNCEngine, other.CNCEngine)
}

func equalEngine(a, b *int) bool {
	if a == nil || b == nil {
		return a == b
	}
	return *a == *b
}

// VariableConfig is one variable a machine reads, with its machine overrides applied
// (cnc_variables + cnc_variable_addresses + machine_variables).
type VariableConfig struct {
	ID            int      `db:"id"`
	Code          string   `db:"code"`
	DataType      string   `db:"data_type"` // number | bool | text
	StoreMode     int      `db:"store_mode"`
	Deadband      *float64 `db:"deadband"`
	MinIntervalMs int      `db:"min_interval_ms"`
	Source        string   `db:"source"` // snapshot | plc | nc
	Address       string   `db:"address"`
}

// IsText reports whether the variable holds text (machine_telementry.value_text).
func (variable VariableConfig) IsText() bool {
	return variable.DataType == "text"
}

// LiveValue is one row of machine_variable_values: the latest value for a machine-variable.
// Only numeric values are cached here (value_text is not stored in this table).
type LiveValue struct {
	MachineID  int64
	VariableID int
	Value      *float64
	UpdatedAt  time.Time
}

// TelemetryValue is one row of machine_telementry: Value for number / bool variables only.
type TelemetryValue struct {
	MachineID  int64
	VariableID int
	Value      *float64
	RecordedAt time.Time
}

// Readers a TelemetryReading comes from.
const (
	TelemetrySourceCNC = "cnc" // the CNC DLL snapshot (monitor/worker.go)
	TelemetrySourcePLC = "plc" // the OPC UA PLC reader (monitor/plc_worker.go)
)

// TelemetryReading is one message of the telemetry queue (ADR 0024): the machine_variable_values
// rows (Live) and machine_telementry rows (Telemetry) of one reading of one machine, all read at
// ReadAt. One message per reading, not per value, keeps the message rate at the reading rate.
type TelemetryReading struct {
	MachineID int64          `json:"machineId"`
	ReadAt    time.Time      `json:"readAt"`
	Source    string         `json:"source"`
	Live      []ReadingValue `json:"live"`
	Telemetry []ReadingValue `json:"telemetry"`
}

// ReadingValue is one variable's number in a TelemetryReading.
type ReadingValue struct {
	VariableID int      `json:"variableId"`
	Value      *float64 `json:"value"`
}

// NewTelemetryReading builds the message of one reading of machineID from its rows; every row is
// read at readAt.
func NewTelemetryReading(machineID int64, readAt time.Time, source string, live []LiveValue, telemetry []TelemetryValue) TelemetryReading {
	reading := TelemetryReading{MachineID: machineID, ReadAt: readAt, Source: source,
		Live: make([]ReadingValue, len(live)), Telemetry: make([]ReadingValue, len(telemetry))}
	for i, row := range live {
		reading.Live[i] = ReadingValue{VariableID: row.VariableID, Value: row.Value}
	}
	for i, row := range telemetry {
		reading.Telemetry[i] = ReadingValue{VariableID: row.VariableID, Value: row.Value}
	}
	return reading
}

// RowCount is how many database rows the reading writes.
func (reading TelemetryReading) RowCount() int {
	return len(reading.Live) + len(reading.Telemetry)
}

// LiveValues returns the reading's machine_variable_values rows.
func (reading TelemetryReading) LiveValues() []LiveValue {
	rows := make([]LiveValue, len(reading.Live))
	for i, value := range reading.Live {
		rows[i] = LiveValue{MachineID: reading.MachineID, VariableID: value.VariableID, Value: value.Value, UpdatedAt: reading.ReadAt}
	}
	return rows
}

// TelemetryValues returns the reading's machine_telementry rows.
func (reading TelemetryReading) TelemetryValues() []TelemetryValue {
	rows := make([]TelemetryValue, len(reading.Telemetry))
	for i, value := range reading.Telemetry {
		rows[i] = TelemetryValue{MachineID: reading.MachineID, VariableID: value.VariableID, Value: value.Value, RecordedAt: reading.ReadAt}
	}
	return rows
}

// ModeChange closes the machine's open machine_mode_log period at At and opens one in ModeID.
type ModeChange struct {
	MachineID   int64
	ModeID      int
	ProgramName string
	At          time.Time
}

// MachineModePeriod is one row of machine_mode_log with its mode name. EndedAt is nil for the
// current period, whose DurationSec runs up to now.
type MachineModePeriod struct {
	ID          int64      `db:"id" json:"id"`
	ModeID      int        `db:"mode_id" json:"modeId"`
	ModeName    string     `db:"mode_name" json:"modeName"`
	ProgramName string     `db:"program_name" json:"programName"`
	StartedAt   time.Time  `db:"started_at" json:"startedAt"`
	EndedAt     *time.Time `db:"ended_at" json:"endedAt"`
	DurationSec int        `db:"duration_sec" json:"durationSec"`
}

// ModeDuration is the time a machine spent in one mode within a time range (periods clipped to
// it); FirstAt is when the first of those periods began (clipped to the range start).
type ModeDuration struct {
	ModeID      int       `db:"mode_id" json:"modeId"`
	ModeName    string    `db:"mode_name" json:"modeName"`
	DurationSec int64     `db:"duration_sec" json:"durationSec"`
	FirstAt     time.Time `db:"first_at" json:"-"`
}

// MachineModeStatus is a machine and the mode it is in now: its open machine_mode_log period
// (machines.mode_id when it has none). ModeID is nil for a machine never collected; ModeSince
// and ModeDurationSec are nil without an open period.
type MachineModeStatus struct {
	MachineID       int64      `db:"machine_id" json:"machineId"`
	MachineName     string     `db:"machine_name" json:"machineName"`
	CustomerName    string     `db:"customer_name" json:"customerName"`
	CompanyName     string     `db:"company_name" json:"companyName"`
	ModeID          *int       `db:"mode_id" json:"modeId"`
	ModeName        string     `db:"mode_name" json:"modeName"`
	OnlineStatus    bool       `db:"online_status" json:"onlineStatus"`
	ProgramName     string     `db:"program_name" json:"programName"`
	ModeSince       *time.Time `db:"mode_since" json:"modeSince"`
	ModeDurationSec *int       `db:"mode_duration_sec" json:"modeDurationSec"`
}

// MachineEvent is one row of machine_events. MachineID is nil for collector events.
type MachineEvent struct {
	MachineID *int64
	Shard     int
	Type      string
	Code      *int
	Message   string
	At        time.Time
}

// MachineLiveStatus is one row of machine_live_status.
type MachineLiveStatus struct {
	MachineID      int64
	Shard          int
	IsConnected    bool
	ModeID         int
	ConnectedSince *time.Time
	LastSeenAt     *time.Time
	LastChangeAt   *time.Time
	SampleAt       *time.Time
	MissingNodes   string
	CallbackCount  int64
	StoredCount    int64
	DroppedCount   int64
	ErrorCount     int64
	LastError      string
}

// OpenModePeriod is a machine's open machine_mode_log period: the mode it is in now and since when.
type OpenModePeriod struct {
	MachineID int64     `db:"machine_id"`
	ModeID    int       `db:"mode_id"`
	StartedAt time.Time `db:"started_at"`
}

// AlarmCount is one alarm code raised (machine_events alarm_on) within a time range: how often,
// on how many machines, its latest message and when it was last raised.
type AlarmCount struct {
	Code         int       `db:"code"`
	Message      string    `db:"message"`
	Count        int       `db:"count"`
	MachineCount int       `db:"machine_count"`
	LastAt       time.Time `db:"last_at"`
}
