package monitor

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"math"
	"math/rand/v2"
	"sync"
	"time"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/live"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/service"
)

const (
	tickInterval   = time.Second      // the stale check and the status refresh
	statusInterval = 10 * time.Second // machine_live_status refresh while nothing else changes
	writeTimeout   = 5 * time.Second  // one database write
	rateInterval   = 10 * time.Second // how often the reading rate is logged
)

// stopReason says why a connection ended.
type stopReason int

const (
	stopRequested       stopReason = iota // the worker was stopped (collector stop, machine changed)
	stopConnectionStale                   // no usable reading for CNC_STALE_SEC
	stopConnectionQuiet                   // no callback for CNC_QUIET_SEC after a connected reading
)

// boundVariable is a configured variable and the snapshot field it is read from.
type boundVariable struct {
	config model.VariableConfig
	field  int
}

// worker collects one machine: it connects, stores every reading right away (directly, or through
// the telemetry queue when RABBITMQ_ENABLED, ADR 0024), writes mode periods and events, and
// reconnects with backoff when the connection is lost.
type worker struct {
	collector               *Collector
	machine                 model.MonitoredMachine // owned by the worker goroutine
	appliedMachine          model.MonitoredMachine // owned by the collector's sync loop goroutine
	variableReloadRequested chan struct{}          // holds one request; more requests collapse into it
	cancel                  context.CancelFunc
	done                    chan struct{}

	pendingMu      sync.Mutex
	pendingMachine *model.MonitoredMachine // a new controller version / name, taken on reload

	variables []boundVariable

	mode                   int
	program                string
	alarm                  float64
	emergency              float64
	alarmsKnown            bool
	connectedSince         *time.Time
	lastSeenAt             *time.Time
	lastConnectedReadingAt time.Time // the stale and quiet checks measure from here
	lastReadingConnected   bool      // the newest reading said the DLL reaches the controller
	lastChangeAt           *time.Time
	sampleAt               *time.Time
	missingNodes           string
	storedCount            int64 // telemetry rows queued or written
	droppedCount           int64 // telemetry rows that could be neither queued nor written
	processedCount         int64 // readings processReading handled
	reportedError          string
	statusDirty            bool
	statusSavedAt          time.Time // when machine_live_status was last written
	connection             *cnc.Connection
	waitingLogged          bool // "controller not sending data" was logged for this connection

	liveValues      map[int]model.LiveValue // cache of current live values by variable_id
	liveRefreshedAt time.Time               // when every live value was last stored; zero = due (LiveRefresh)

	// cycles follows the machine's part program cycles (machine_cycle.go).
	cycles cycleTracker

	// lastModeCheck is the decision last logged by logModeCheck (cnc_log.go): mode, rule and
	// condition values.
	lastModeCheck string

	// lastSnapshot is the DLL status last logged by logSnapshot (cnc_log.go).
	lastSnapshot *snapshotStatus

	// lastDowntimeCheck is the Downtime decision last logged by logDowntimeCheck (cnc_log.go).
	lastDowntimeCheck *downtimeCheck

	// The counters at the last reading rate log; logReadingRate reports the change since then.
	rateLoggedAt  time.Time
	rateCallbacks int64
	rateProcessed int64
	rateStored    int64
}

// newMachineWorker creates the worker of machine; cancel stops it.
func newMachineWorker(collector *Collector, machine model.MonitoredMachine, cancel context.CancelFunc) *worker {
	return &worker{
		collector:               collector,
		machine:                 machine,
		appliedMachine:          machine,
		variableReloadRequested: make(chan struct{}, 1),
		cancel:                  cancel,
		done:                    make(chan struct{}),
		mode:                    model.ModeOffline, // the collector starts every machine offline
		cycles:                  cycleTracker{mode: model.ModeOffline},
	}
}

// queueMachineUpdate hands the worker machine details that need no reconnect (controller version,
// name) and asks it to reload its variables. Called from the collector's sync loop goroutine;
// the worker takes the details on its own goroutine (applyPendingMachineUpdate).
func (machineWorker *worker) queueMachineUpdate(machine model.MonitoredMachine) {
	machineWorker.appliedMachine = machine
	machineWorker.pendingMu.Lock()
	machineWorker.pendingMachine = &machine
	machineWorker.pendingMu.Unlock()
	machineWorker.requestVariableReload()
}

// requestVariableReload asks the worker to read its variable configuration again (no reconnect).
func (machineWorker *worker) requestVariableReload() {
	select {
	case machineWorker.variableReloadRequested <- struct{}{}:
	default:
	}
}

// runConnectionLoop is the worker goroutine: it connects the machine, collects its readings and,
// when the connection ends, reconnects after a backoff (1 s doubling to 5 min, jittered; reset
// once a connection delivered data) until ctx is cancelled. done is closed when it returns.
func (machineWorker *worker) runConnectionLoop(ctx context.Context) {
	defer close(machineWorker.done)

	// DATA_COLLECTION_STEP_10: Check the machine can be connected and load its variable
	// configuration before every connect attempt.
	if machineWorker.machine.CNCEngine == nil {
		machineWorker.recordEvent(model.EventConfigError, nil,
			"the machine's controller has no cnc_engine; set controllers.cnc_engine and save the machine")
		<-ctx.Done()
		return
	}

	// A cycle a previous run left open is picked up before the first reading, while the mode
	// log still holds the Offline period the collector opened at start (retried on a reading
	// when the database cannot be read now).
	machineWorker.loadOpenCycle()

	retry := backoff{max: 5 * time.Minute}
	for attempt := 0; ctx.Err() == nil; attempt++ {
		if attempt > 0 {
			sleepUnlessCancelled(ctx, retry.nextWait())
			if ctx.Err() != nil {
				return
			}
			machineWorker.recordEvent(model.EventReconnect, nil, fmt.Sprintf("attempt %d", attempt+1))
		}
		if err := machineWorker.loadVariableConfig(ctx); err != nil {
			machineWorker.log(logTypeOther, slog.LevelError, "cnc: load variable config", "error", err)
			continue
		}

		// DATA_COLLECTION_STEP_11: Connect the machine, waiting for a free connect slot.
		connection, id, err := machineWorker.connectWithinLimit(ctx)
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			// Every callback slot taken (CNC_SLOTS) or a missing Siemens login is a configuration
			// problem, not a machine fault.
			eventType := model.EventConnectFailed
			if errors.Is(err, cnc.ErrNoFreeSlot) || errors.Is(err, cnc.ErrNoSiemensLogin) {
				eventType = model.EventConfigError
			}
			machineWorker.recordEvent(eventType, &id, err.Error())
			// A quiet reconnect kept the machine's mode; a failed connect ends it.
			machineWorker.recordModeChange(time.Now(), offlineDecision)
			continue
		}
		machineWorker.recordEvent(model.EventConnectOK, &id, fmt.Sprintf("connection %d (%s:%d, engine %d)",
			id, machineWorker.machine.LiveIP, machineWorker.machine.Port, *machineWorker.machine.CNCEngine))
		machineWorker.log(logTypeOther, slog.LevelInfo, "cnc: machine subscribed",
			"ip", machineWorker.machine.LiveIP, "port", machineWorker.machine.Port, "engine", *machineWorker.machine.CNCEngine,
			"connectionId", id, "variables", len(machineWorker.variables))

		reason, gotData := machineWorker.collectReadings(ctx, connection)
		// DATA_COLLECTION_STEP_17: Disconnect, record the machine offline (not when quiet), then retry.
		connection.Disconnect()
		machineWorker.recordDisconnection(reason)
		if gotData {
			retry.reset()
		}
	}
}

// connectWithinLimit calls the driver, at most CNC_MAX_CONNECTING machines at a time per
// collector: CNCConnect may block while the DLL connects, so a start with many machines does not
// open every connection at once.
func (machineWorker *worker) connectWithinLimit(ctx context.Context) (*cnc.Connection, int, error) {
	select {
	case machineWorker.collector.connectLimiter <- struct{}{}:
	case <-ctx.Done():
		return nil, 0, ctx.Err()
	}
	defer func() { <-machineWorker.collector.connectLimiter }()
	return machineWorker.collector.driver.Connect(machineWorker.machine)
}

// loadVariableConfig reads the machine's variable configuration and binds each variable to its
// snapshot field. It first takes machine details queued by queueMachineUpdate, because the
// variables depend on the controller version. Variables whose address is a PLC node id are read
// by the OPC UA PLC worker (plc_worker.go) and skipped here.
func (machineWorker *worker) loadVariableConfig(ctx context.Context) error {
	machineWorker.applyPendingMachineUpdate()

	sources := service.VariableSources(machineWorker.machine.CNCEngine, machineWorker.collector.config.PLC.Enabled)
	configs, err := machineWorker.collector.service.GetVariableConfig(ctx, machineWorker.machine, sources)
	if err != nil {
		return err
	}
	variables := make([]boundVariable, 0, len(configs))
	variableMap := make([]string, 0, len(configs)) // "14:opMode<-MachineMode", for the log
	codes := make([]string, 0, len(configs))       // the codes screens may subscribe to (live.Hub)
	var unreadable []string                        // active variables without a readable address
	plcCount := 0                                  // read by the PLC worker
	for _, variable := range configs {
		if variable.Source == model.VariableSourcePLC {
			plcCount++
			continue
		}
		if variable.Address == "" {
			unreadable = append(unreadable, fmt.Sprintf("%d:%s", variable.ID, variable.Code))
			continue
		}
		field, ok := cnc.FieldIndex(variable.Address)
		if !ok {
			machineWorker.recordEvent(model.EventConfigError, nil,
				fmt.Sprintf("variable %d (%s): the DLL snapshot has no field %q", variable.ID, variable.Code, variable.Address))
			continue
		}
		variables = append(variables, boundVariable{config: variable, field: field})
		variableMap = append(variableMap, fmt.Sprintf("%d:%s<-%s", variable.ID, variable.Code, variable.Address))
		codes = append(codes, variable.Code)
	}
	machineWorker.variables = variables
	machineWorker.collector.hub.SetMachineCodes(machineWorker.machine.ID, live.ReaderCNC, codes)
	// Clear live values cache on reload - will be reloaded on next reading
	machineWorker.liveValues = nil
	machineWorker.liveRefreshedAt = time.Time{}
	machineWorker.log(logTypeOther, slog.LevelInfo, "cnc: variables loaded", "variables", len(variables), "map", variableMap,
		"readByPlcWorker", plcCount)
	if len(unreadable) > 0 {
		// Logged, not stored as events: it would repeat on every reconnect.
		machineWorker.log(logTypeOther, slog.LevelWarn, "cnc: active variables not readable",
			"engine", *machineWorker.machine.CNCEngine,
			"reason", "no address in a source the server can read (only DLL snapshot fields today)",
			"count", len(unreadable), "variables", unreadable)
	}
	return nil
}

// applyPendingMachineUpdate takes the machine details queued by queueMachineUpdate, if any.
func (machineWorker *worker) applyPendingMachineUpdate() {
	machineWorker.pendingMu.Lock()
	defer machineWorker.pendingMu.Unlock()
	if machineWorker.pendingMachine != nil {
		machineWorker.machine = *machineWorker.pendingMachine
		machineWorker.pendingMachine = nil
	}
}

// collectReadings handles readings until the worker stops or the connection goes stale. gotData
// reports whether the controller sent a usable reading.
func (machineWorker *worker) collectReadings(ctx context.Context, connection *cnc.Connection) (reason stopReason, gotData bool) {
	machineWorker.connection = connection
	machineWorker.alarmsKnown = false
	machineWorker.lastConnectedReadingAt = time.Now()
	machineWorker.lastReadingConnected = false
	machineWorker.reportedError = ""
	machineWorker.waitingLogged = false
	machineWorker.lastSnapshot = nil                    // the first reading of every connection is logged
	machineWorker.lastDowntimeCheck = nil               // and so is its first Downtime check
	machineWorker.startReadingRateWindow(time.Now(), 0) // a new connection's callbacks count from 0

	ticker := time.NewTicker(tickInterval)
	defer ticker.Stop()
	var lastReading time.Time

	// DATA_COLLECTION_STEP_14: Wait for DLL readings, variable reloads and the 1 s tick on the
	// worker goroutine; only this goroutine touches the worker's state.
	for {
		select {
		case <-ctx.Done():
			return stopRequested, gotData
		case <-machineWorker.variableReloadRequested:
			if err := machineWorker.loadVariableConfig(ctx); err != nil {
				machineWorker.log(logTypeOther, slog.LevelError, "cnc: reload variable config", "error", err)
			}
		case <-connection.Signal():
			machineWorker.recordDLLError(connection.Stats())
			// Signals collapse, so take the newest reading and skip one already processed.
			reading, ok := connection.Latest()
			if !ok || !reading.ReceivedAt.After(lastReading) {
				continue
			}
			lastReading = reading.ReceivedAt
			machineWorker.processedCount++
			if machineWorker.processReading(reading) {
				gotData = true
			}
		case now := <-ticker.C:
			// DATA_COLLECTION_STEP_16: Drop a lost connection (checkConnectionLost), refresh
			// machine_live_status when it changed or every 10 s, and checkpoint / time out the
			// open cycle (checkCycle).
			if reason, lost := machineWorker.checkConnectionLost(now); lost {
				return reason, gotData
			}
			if machineWorker.statusDirty || now.Sub(machineWorker.statusSavedAt) >= statusInterval {
				machineWorker.saveLiveStatus(now)
			}
			if now.Sub(machineWorker.rateLoggedAt) >= rateInterval {
				machineWorker.logReadingRate(now, connection.Stats())
			}
			machineWorker.checkCycle(now)
		}
	}
}

// checkConnectionLost reports whether the connection should be dropped at now and why. Silence
// alone does not mean the controller is gone: the DLL stops calling back while nothing changes
// (a held or idle machine), and it reports a lost controller with IsConnected=0 readings. So a
// connection whose last reading was connected is dropped only after CNC_QUIET_SEC, and one that
// never connected or reported the controller lost after CNC_STALE_SEC.
func (machineWorker *worker) checkConnectionLost(now time.Time) (stopReason, bool) {
	silence := now.Sub(machineWorker.lastConnectedReadingAt)
	if machineWorker.lastReadingConnected {
		return stopConnectionQuiet, silence > machineWorker.collector.config.Quiet
	}
	return stopConnectionStale, silence > machineWorker.collector.config.Stale
}

// processReading stores one reading: the numeric values are upserted into
// machine_variable_values (the changed ones on every reading, all of them every
// LiveRefresh, 30 s), only the values that changed are inserted
// into machine_telementry, and when something changed the alarm events are worked out. Text
// variables are not stored.
// The cycle (machine_cycle.go) and the mode (machine_mode.go) are followed on every connected
// reading. It returns whether the controller was connected.
func (machineWorker *worker) processReading(reading cnc.Reading) bool {
	// DATA_COLLECTION_STEP_15: Store the reading (change detection against the cached live values).
	now := reading.ReceivedAt
	machineWorker.logSnapshot(reading)
	machineWorker.lastSeenAt = &now
	if !reading.SampleAt.IsZero() {
		sampleAt := reading.SampleAt
		machineWorker.sampleAt = &sampleAt
	}
	if reading.MissingNodes != machineWorker.missingNodes {
		machineWorker.missingNodes = reading.MissingNodes
		machineWorker.statusDirty = true
	}
	machineWorker.lastReadingConnected = reading.Connected
	if !reading.Connected {
		if machineWorker.connectedSince != nil {
			machineWorker.connectedSince = nil
			machineWorker.statusDirty = true
			machineWorker.log(logTypeOther, slog.LevelWarn, "cnc: controller data stopped (the DLL reports it lost the controller)")
		}
		machineWorker.logWaitingForController(reading)
		machineWorker.recordModeChange(now, offlineDecision)
		return false
	}
	machineWorker.lastConnectedReadingAt = now
	if machineWorker.connectedSince == nil {
		machineWorker.connectedSince = &now
		machineWorker.statusDirty = true
		machineWorker.log(logTypeOther, slog.LevelInfo, "cnc: controller data started", "missingNodes", reading.MissingNodes)
	}
	// The screens get the reading before any database write, so they never wait for one.
	machineWorker.publishValues(reading)

	// Load live values if not already cached
	if machineWorker.liveValues == nil {
		variableIDs := make([]int, len(machineWorker.variables))
		for i, variable := range machineWorker.variables {
			variableIDs[i] = variable.config.ID
		}
		ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
		defer cancel()
		liveValues, err := machineWorker.collector.service.GetLiveValues(ctx, machineWorker.machine.ID, variableIDs)
		if err != nil {
			machineWorker.log(logTypeOther, slog.LevelError, "cnc: load live values", "error", err)
			// Continue without live values - we'll still upsert them
		} else {
			machineWorker.liveValues = liveValues
		}
	}

	refreshAll := machineWorker.isLiveRefreshDue(now)
	numbers := make(map[int]float64, len(machineWorker.variables))
	alarmMessage := ""
	telemetryRows := make([]model.TelemetryValue, 0, len(machineWorker.variables))
	liveValueRows := make([]model.LiveValue, 0, len(machineWorker.variables))
	changeLog := newValueChangeLog(machineWorker.collector.config.Logs.Variables)
	for _, variable := range machineWorker.variables {
		value := reading.Values[variable.field]
		currentLive := machineWorker.liveValues[variable.config.ID]

		// Only process numeric variables
		if variable.config.IsText() {
			// Text variables are not stored - skip
			switch {
			case variable.config.ID == variableProgName:
				machineWorker.program = value.Text
			case variable.config.ID == variableAlarmMsg:
				alarmMessage = value.Text
			}
			continue
		}

		// Check if value changed
		valueChanged := false
		if currentLive.Value == nil || *currentLive.Value != value.Number {
			valueChanged = true
		}

		// Unchanged values are stored only when the refresh is due, so updated_at stays fresh
		// for the screens without upserting every value of every reading.
		if valueChanged || refreshAll {
			liveValueRows = append(liveValueRows, machineWorker.liveValueRow(variable.config, value, now))
		}

		// Insert into time-series if value changed
		if valueChanged {
			telemetryRows = append(telemetryRows, machineWorker.telemetryRow(variable.config, value, now))
			changeLog.add(variable.config, currentLive.Value, value.Number)
		}

		numbers[variable.config.ID] = value.Number
	}
	changeLog.flush(machineWorker, now)

	// Alarm events are derived from the stored values, so they are rechecked only when a value
	// changed. The mode is decided on every reading from the NC state itself, so it is right
	// from the first reading of a connection even when nothing changed since the last run.
	machineWorker.storeReading(liveValueRows, telemetryRows, now, refreshAll)
	if len(telemetryRows) > 0 {
		machineWorker.recordAlarmChanges(now, numbers, alarmMessage)
	}
	// The cycle goes first: after Offline it must still see the machine as offline, to end a
	// cycle reset meanwhile when the machine went offline.
	machineWorker.followCycle(reading)
	machineWorker.recordModeFromReading(now, reading)
	return true
}

// logWaitingForController logs once per connection that the DLL sends readings but does not
// reach the controller: until it does, no values are read, stored or logged (CNC_LOG_VARIABLES).
func (machineWorker *worker) logWaitingForController(reading cnc.Reading) {
	if machineWorker.waitingLogged || machineWorker.connectedSince != nil {
		return
	}
	machineWorker.waitingLogged = true
	attributes := []any{"ip", machineWorker.machine.LiveIP, "port", machineWorker.machine.Port,
		"reason", "the DLL reports IsConnected=0; check the controller is on and reachable"}
	if machineWorker.connection != nil {
		if lastError := machineWorker.connection.Stats().LastError; lastError != "" {
			attributes = append(attributes, "dllError", lastError)
		}
	}
	if reading.MissingNodes != "" {
		attributes = append(attributes, "missingNodes", reading.MissingNodes)
	}
	machineWorker.log(logTypeOther, slog.LevelWarn, "cnc: controller not sending data, no values read", attributes...)
}

// startReadingRateWindow starts counting the reading rate from now; callbacks is the
// connection's callback count at that moment.
func (machineWorker *worker) startReadingRateWindow(now time.Time, callbacks int64) {
	machineWorker.rateLoggedAt = now
	machineWorker.rateCallbacks = callbacks
	machineWorker.rateProcessed = machineWorker.processedCount
	machineWorker.rateStored = machineWorker.storedCount
}

// logReadingRate logs how many readings the DLL sent since the last log, how many the worker
// processed and how many values it stored. skipped readings arrived while the worker was still
// busy with an earlier one: only the newest reading is processed (Connection.Signal collapses),
// so a growing skipped count means the worker (mostly its database writes) is slower than the DLL.
func (machineWorker *worker) logReadingRate(now time.Time, stats cnc.Stats) {
	seconds := now.Sub(machineWorker.rateLoggedAt).Seconds()
	callbacks := stats.Callbacks - machineWorker.rateCallbacks
	processed := machineWorker.processedCount - machineWorker.rateProcessed
	stored := machineWorker.storedCount - machineWorker.rateStored
	machineWorker.log(logTypeOther, slog.LevelInfo, "cnc: reading rate",
		"seconds", roundToTenth(seconds), "callbacks", callbacks, "callbacksPerSecond", roundToTenth(float64(callbacks)/seconds),
		"processed", processed, "skipped", callbacks-processed,
		"storedValues", stored, "storedValuesPerSecond", roundToTenth(float64(stored)/seconds))
	machineWorker.startReadingRateWindow(now, stats.Callbacks)
}

// roundToTenth rounds value to one decimal for logs.
func roundToTenth(value float64) float64 {
	return math.Round(value*10) / 10
}

// publishValues hands every variable of a connected reading, numbers and text, to the live hub,
// which keeps the latest values and pushes the changed ones to the screens watching them.
func (machineWorker *worker) publishValues(reading cnc.Reading) {
	if machineWorker.collector.hub == nil {
		return
	}
	values := make(map[string]any, len(machineWorker.variables))
	for _, variable := range machineWorker.variables {
		value := reading.Values[variable.field]
		if variable.config.IsText() {
			values[variable.config.Code] = value.Text
		} else {
			values[variable.config.Code] = value.Number
		}
	}
	machineWorker.collector.hub.PublishValues(machineWorker.machine.ID, reading.ReceivedAt, values)
}

// liveValueRow is the machine_variable_values row of value, read at readAt.
// Only numeric values are cached here (text variables are not stored in this table).
func (machineWorker *worker) liveValueRow(variable model.VariableConfig, value cnc.Value, readAt time.Time) model.LiveValue {
	row := model.LiveValue{MachineID: machineWorker.machine.ID, VariableID: variable.ID, UpdatedAt: readAt}
	row.Value = &value.Number
	return row
}

// telemetryRow is the machine_telementry row of value, read at readAt.
func (machineWorker *worker) telemetryRow(variable model.VariableConfig, value cnc.Value, readAt time.Time) model.TelemetryValue {
	row := model.TelemetryValue{MachineID: machineWorker.machine.ID, VariableID: variable.ID, RecordedAt: readAt}
	row.Value = &value.Number
	return row
}

// isLiveRefreshDue reports whether the reading at now stores every live value, changed or not:
// on the first reading after the variables were loaded and then every LiveRefresh (30 s; on
// every reading when it is 0).
func (machineWorker *worker) isLiveRefreshDue(now time.Time) bool {
	refresh := machineWorker.collector.config.LiveRefresh
	return refresh <= 0 || machineWorker.liveRefreshedAt.IsZero() || now.Sub(machineWorker.liveRefreshedAt) >= refresh
}

// storeReading hands the rows of one reading to the telemetry queue (RABBITMQ_ENABLED); when the
// queue is off or cannot take them (buffer full, broker down) they are written directly, as
// before. The live value cache moves on once the rows are accepted, queued or written.
func (machineWorker *worker) storeReading(liveRows []model.LiveValue, telemetryRows []model.TelemetryValue, readAt time.Time, refreshAll bool) {
	if len(liveRows) == 0 && len(telemetryRows) == 0 {
		return
	}
	telemetryQueue := machineWorker.collector.telemetryQueue
	if telemetryQueue != nil &&
		telemetryQueue.Enqueue(model.NewTelemetryReading(machineWorker.machine.ID, readAt, model.TelemetrySourceCNC, liveRows, telemetryRows)) {
		machineWorker.acceptLiveValues(liveRows, readAt, refreshAll)
		machineWorker.storedCount += int64(len(telemetryRows))
		if len(telemetryRows) > 0 {
			machineWorker.lastChangeAt = &readAt
		}
		return
	}
	machineWorker.upsertLiveValues(liveRows, readAt, refreshAll)
	machineWorker.insertTelemetry(telemetryRows, readAt)
}

// acceptLiveValues moves the live value cache on to rows, read at readAt.
func (machineWorker *worker) acceptLiveValues(rows []model.LiveValue, readAt time.Time, refreshAll bool) {
	if len(rows) == 0 {
		return
	}
	if machineWorker.liveValues == nil {
		// The cache could not be loaded (database error); the rows stored now start it.
		machineWorker.liveValues = make(map[int]model.LiveValue, len(rows))
	}
	for _, row := range rows {
		machineWorker.liveValues[row.VariableID] = row
	}
	if refreshAll {
		machineWorker.liveRefreshedAt = readAt
	}
	machineWorker.lastChangeAt = &readAt
	machineWorker.statusDirty = true
}

// upsertLiveValues writes the live values of one reading directly.
func (machineWorker *worker) upsertLiveValues(rows []model.LiveValue, readAt time.Time, refreshAll bool) {
	if len(rows) == 0 {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	if err := machineWorker.collector.service.UpsertLiveValues(ctx, rows); err != nil {
		machineWorker.reportedError = err.Error()
		machineWorker.statusDirty = true
		machineWorker.log(logTypeOther, slog.LevelError, "cnc: upsert live values", "rows", len(rows), "error", err)
		return
	}
	machineWorker.acceptLiveValues(rows, readAt, refreshAll)
}

// insertTelemetry writes the telemetry rows of one reading directly. When the insert fails the
// rows are lost (counted in machine_live_status.dropped_count); the next reading is stored again.
func (machineWorker *worker) insertTelemetry(rows []model.TelemetryValue, readAt time.Time) {
	if len(rows) == 0 {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	if err := machineWorker.collector.service.InsertTelemetry(ctx, rows); err != nil {
		machineWorker.droppedCount += int64(len(rows))
		machineWorker.reportedError = err.Error()
		machineWorker.statusDirty = true
		machineWorker.log(logTypeOther, slog.LevelError, "cnc: insert telemetry", "rows", len(rows), "error", err)
		return
	}
	machineWorker.storedCount += int64(len(rows))
	machineWorker.lastChangeAt = &readAt
}

// recordAlarmChanges writes alarm_on / alarm_off and emergency_on / emergency_off when they change.
func (machineWorker *worker) recordAlarmChanges(now time.Time, numbers map[int]float64, alarmMessage string) {
	alarm, emergency := numbers[variableAlarm], numbers[variableEmergency]
	previousAlarm, previousEmergency := machineWorker.alarm, machineWorker.emergency
	if !machineWorker.alarmsKnown {
		previousAlarm, previousEmergency = 0, 0
		machineWorker.alarmsKnown = true
	}
	if alarm != previousAlarm {
		if previousAlarm != 0 {
			code := int(previousAlarm)
			machineWorker.recordEventAt(now, model.EventAlarmOff, &code, "")
		}
		if alarm != 0 {
			code := int(alarm)
			machineWorker.recordEventAt(now, model.EventAlarmOn, &code, alarmMessage)
		}
	}
	if (emergency != 0) != (previousEmergency != 0) {
		eventType := model.EventEmergencyOff
		if emergency != 0 {
			eventType = model.EventEmergencyOn
		}
		machineWorker.recordEventAt(now, eventType, nil, "")
	}
	machineWorker.alarm, machineWorker.emergency = alarm, emergency
}

// recordModeChange opens a new mode period when decision changes the mode and logs it
// (CNC_LOG_MODES): the final mode, the rule that decided it and the inputs that rule checks.
func (machineWorker *worker) recordModeChange(at time.Time, decision modeDecision) {
	mode := decision.mode
	if mode == machineWorker.mode {
		return
	}
	machineWorker.logModeChange(decision)
	machineWorker.mode = mode
	machineWorker.collector.hub.PublishStatus(machineWorker.machine.ID, live.Status{
		Online: mode != model.ModeOffline, ModeID: mode, ModeSince: at, ProgramName: machineWorker.program,
	})
	machineWorker.cycles.changeMode(at, mode)
	// The open cycle's row follows each mode change, so its seconds per mode are never older than
	// the last change (the checkpoint only covers a mode that lasts long).
	machineWorker.saveCycleProgress(at)
	machineWorker.statusDirty = true
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	err := machineWorker.collector.service.ChangeMode(ctx, model.ModeChange{
		MachineID: machineWorker.machine.ID, ModeID: mode, ProgramName: machineWorker.program, At: at,
	})
	if err != nil {
		machineWorker.log(logTypeMode, slog.LevelError, "cnc: change mode", "mode", mode, "error", err)
	}
}

// recordDLLError writes a dll_error event when the DLL reports a new error message.
func (machineWorker *worker) recordDLLError(stats cnc.Stats) {
	if stats.LastError == "" || stats.LastError == machineWorker.reportedError {
		return
	}
	machineWorker.reportedError = stats.LastError
	machineWorker.statusDirty = true
	machineWorker.recordEvent(model.EventDLLError, nil, stats.LastError)
}

// saveLiveStatus writes the machine's machine_live_status row.
func (machineWorker *worker) saveLiveStatus(now time.Time) {
	status := model.MachineLiveStatus{
		MachineID:      machineWorker.machine.ID,
		Shard:          machineWorker.collector.shard,
		IsConnected:    machineWorker.connectedSince != nil,
		ModeID:         machineWorker.mode,
		ConnectedSince: machineWorker.connectedSince,
		LastSeenAt:     machineWorker.lastSeenAt,
		LastChangeAt:   machineWorker.lastChangeAt,
		SampleAt:       machineWorker.sampleAt,
		MissingNodes:   machineWorker.missingNodes,
		StoredCount:    machineWorker.storedCount,
		DroppedCount:   machineWorker.droppedCount,
	}
	if machineWorker.connection != nil {
		stats := machineWorker.connection.Stats()
		status.CallbackCount, status.ErrorCount, status.LastError = stats.Callbacks, stats.Errors, stats.LastError
	}
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	if err := machineWorker.collector.service.SaveStatus(ctx, status); err != nil {
		machineWorker.log(logTypeOther, slog.LevelError, "cnc: save live status", "error", err)
	}
	machineWorker.statusDirty = false
	machineWorker.statusSavedAt = now
}

// recordDisconnection records the end of a connection: a stale event when it went stale or
// quiet, a disconnected event, the Offline mode and the live status. A quiet connection keeps its
// mode: the controller was last seen connected, so the reconnect (or its failure, or an
// IsConnected=0 reading) decides the next mode, and a held machine shows no Offline gaps.
func (machineWorker *worker) recordDisconnection(reason stopReason) {
	now := time.Now()
	switch reason {
	case stopConnectionStale:
		machineWorker.recordEvent(model.EventStale, nil, fmt.Sprintf("no usable reading for %s", machineWorker.collector.config.Stale))
	case stopConnectionQuiet:
		machineWorker.recordEvent(model.EventStale, nil, fmt.Sprintf("no reading for %s after a connected one; reconnecting, mode kept",
			machineWorker.collector.config.Quiet))
	}
	machineWorker.recordEvent(model.EventDisconnected, nil, "")
	if reason != stopConnectionQuiet {
		machineWorker.recordModeChange(now, offlineDecision)
	}
	// The cycle stays open; its seconds are written so a stop loses nothing
	machineWorker.saveCycleProgress(now)
	machineWorker.connectedSince = nil
	machineWorker.saveLiveStatus(now)
	machineWorker.connection = nil
}

// recordEvent stores and logs a machine event at the current time.
func (machineWorker *worker) recordEvent(eventType string, code *int, message string) {
	machineWorker.recordEventAt(time.Now(), eventType, code, message)
}

// recordEventAt stores a machine event and logs it (CNC_LOG_EVENTS).
func (machineWorker *worker) recordEventAt(at time.Time, eventType string, code *int, message string) {
	machineID := machineWorker.machine.ID
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	err := machineWorker.collector.service.AddEvent(ctx, model.MachineEvent{
		MachineID: &machineID, Shard: machineWorker.collector.shard, Type: eventType, Code: code, Message: message, At: at,
	})
	if err != nil {
		machineWorker.log(logTypeEvent, slog.LevelError, "cnc: store event", "event", eventType, "error", err)
	}
	// After the write: a screen reloads its REST data on an alarm event and must find it stored.
	machineWorker.collector.hub.PublishEvent(machineID, eventType, code, message, at)

	machineWorker.logMachineEvent(eventType, code, message)
}

// backoff gives waits that double from 1 s up to max, with ±20 % jitter so machines that
// failed together do not retry together.
type backoff struct {
	current time.Duration
	max     time.Duration
}

// nextWait returns the next wait: 1 s first, then double the previous one up to max, ±20 %.
func (retry *backoff) nextWait() time.Duration {
	if retry.current == 0 {
		retry.current = time.Second
	} else {
		retry.current = min(retry.current*2, retry.max)
	}
	jitter := time.Duration((rand.Float64()*0.4 - 0.2) * float64(retry.current))
	return retry.current + jitter
}

// reset makes the next wait 1 s again.
func (retry *backoff) reset() {
	retry.current = 0
}

// sleepUnlessCancelled waits for duration or until ctx ends.
func sleepUnlessCancelled(ctx context.Context, duration time.Duration) {
	timer := time.NewTimer(duration)
	defer timer.Stop()
	select {
	case <-ctx.Done():
	case <-timer.C:
	}
}
