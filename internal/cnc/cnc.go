// Package cnc talks to CNC controllers through the vendor DLL (docs/cnc-communication.md).
// It only connects, receives readings and disconnects: no database code, no business rules.
//
// The DLL is 32-bit: it is loaded only in windows/386 builds (dll_windows_386.go). Every other
// build returns ErrNotSupported from LoadDriver.
package cnc

import (
	"errors"
	"fmt"
	"sync"
	"time"

	"7th-sense-server/internal/config"
	"7th-sense-server/internal/model"
)

var (
	// ErrNotSupported is returned by LoadDriver when the DLL cannot be used in this build.
	ErrNotSupported = errors.New("cnc: the CNC DLL is 32-bit; build the server with GOARCH=386 on Windows")
	// ErrNoFreeSlot is returned by Connect when every callback slot is in use (CNC_SLOTS).
	ErrNoFreeSlot = errors.New("cnc: no free callback slot")
	// ErrNoEngine is returned by Connect when the machine's controller has no cnc_engine.
	ErrNoEngine = errors.New("cnc: the machine's controller has no cnc_engine")
	// ErrNoSiemensLogin is returned by Connect when a Siemens machine has no username or password.
	ErrNoSiemensLogin = errors.New("cnc: Siemens machine has no username or password; set them on the machine")
)

// SourceSnapshot is the variable source of a CncMasterSnapshot field. 'plc' addresses are read
// on the DLL's bit watch (variable_subscription.go); 'nc' ones need a DLL read function.
const SourceSnapshot = "snapshot"

// Value is one snapshot field: Text for text fields, Number for the rest.
type Value struct {
	Number float64
	Text   string
}

// Reading is one DLL callback.
type Reading struct {
	ReceivedAt   time.Time // server clock
	SampleAt     time.Time // DLL clock (zero when the DLL sent none)
	Connected    bool      // the DLL reaches the controller
	MissingNodes string    // nodes the controller does not have
	Values       [FieldCount]Value
	Status       Status // snapshot fields no variable reads, for the CNC_LOG_SNAPSHOT log
}

// Status holds the snapshot's status and message fields that no variable reads. They are only
// logged (CNC_LOG_SNAPSHOT) to see what the DLL sends a controller, e.g. whether a Siemens
// PLC alarm arrives as an operator message.
type Status struct {
	ResultStatus       int
	OperatorMessageNo  int    // OpMsgNo
	OperatorMessage    string // OpMsg
	ActiveGCode        string
	CmdFeedOverride    string // CmdFeedOvr
	CmdSpindleOverride string // CmdSpOvr
}

// Stats are a connection's counters since it was opened.
type Stats struct {
	Callbacks int64
	Errors    int64
	LastError string
}

// Connection is one connected machine. The DLL thread publishes readings into it;
// the machine's worker waits on Signal and takes the newest reading with Latest.
type Connection struct {
	mu         sync.Mutex
	latest     Reading
	hasReading bool
	stats      Stats
	signal     chan struct{}
	disconnect func()
	once       sync.Once
}

func newConnection() *Connection {
	return &Connection{signal: make(chan struct{}, 1)}
}

// Signal receives a value when a new reading or error arrived. Several arrivals before the
// worker wakes collapse into one; Latest always returns the newest reading.
func (connection *Connection) Signal() <-chan struct{} {
	return connection.signal
}

// Latest returns the newest reading and whether there is one yet.
func (connection *Connection) Latest() (Reading, bool) {
	connection.mu.Lock()
	defer connection.mu.Unlock()
	return connection.latest, connection.hasReading
}

// Stats returns the connection's counters.
func (connection *Connection) Stats() Stats {
	connection.mu.Lock()
	defer connection.mu.Unlock()
	return connection.stats
}

// Disconnect closes the connection. Later calls do nothing.
func (connection *Connection) Disconnect() {
	connection.once.Do(func() {
		if connection.disconnect != nil {
			connection.disconnect()
		}
	})
}

// publishReading stores a reading and wakes the worker. It never blocks (it runs on the DLL thread).
func (connection *Connection) publishReading(reading Reading) {
	connection.mu.Lock()
	connection.latest, connection.hasReading = reading, true
	connection.stats.Callbacks++
	connection.mu.Unlock()
	connection.signalWorker()
}

// publishError stores a DLL error and wakes the worker. It never blocks.
func (connection *Connection) publishError(code int, message string) {
	connection.mu.Lock()
	connection.stats.Errors++
	connection.stats.LastError = fmt.Sprintf("%d: %s", code, message)
	connection.mu.Unlock()
	connection.signalWorker()
}

// signalWorker wakes the worker without blocking the DLL thread: the channel holds one value,
// so arrivals while the worker is busy collapse into one wake-up.
func (connection *Connection) signalWorker() {
	select {
	case connection.signal <- struct{}{}:
	default:
	}
}

// Driver connects machines through the DLL.
type Driver struct {
	dll  *dllDriver
	name string
}

// LoadDriver loads the CNC DLL and prepares its callback slots (CNC_SLOTS). A collector cannot
// work without it.
func LoadDriver(cncConfig config.CNCConfig) (*Driver, error) {
	dll, err := loadDLL(cncConfig)
	if err != nil {
		return nil, err
	}
	return &Driver{dll: dll, name: cncConfig.DLLName}, nil
}

// Name describes the driver for logs and events.
func (driver *Driver) Name() string {
	return driver.name
}

// Sources returns the variable sources a Connection reads (the snapshot).
func (driver *Driver) Sources() []string {
	return []string{SourceSnapshot}
}

// Connect starts receiving readings from machine. It returns the DLL connection id
// (CNCConnect's result, also on failure) for events. It may block while the DLL connects.
func (driver *Driver) Connect(machine model.MonitoredMachine) (*Connection, int, error) {
	// DATA_COLLECTION_STEP_12: Connect the machine through the DLL (callback slot + CNCConnect).
	if machine.CNCEngine == nil {
		return nil, 0, ErrNoEngine
	}
	return driver.dll.connectMachine(machine)
}
