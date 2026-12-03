package monitor

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/live"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/plc"
	"7th-sense-server/internal/service"
)

// plcRetryMax is the longest wait between two subscribes of a machine the DLL refused.
const plcRetryMax = 5 * time.Minute

// errPlcReload ends a collection to subscribe again with new variables or machine details.
var errPlcReload = errors.New("plc variables reloaded")

// plcRead is one value the DLL sent for a variable: the value when status is "", else why not.
type plcRead struct {
	variableID int
	value      cnc.Value
	isText     bool
	status     string
}

// plcWorker reads one Fanuc or Siemens machine's PLC variables through the CNC DLL's ReadAnyBitData / SiemensReadAnyBit (ADR 0034):
// it subscribes every active PLC variable (code + node id) in one call, and the DLL then sends each
// value first and on every change; nothing is polled. Each value goes to the live hub first, then
// is stored like the CNC worker stores snapshot values (machine_variable_values every value,
// machine_telementry only a changed number; text is published, not stored), through the telemetry
// queue when it is on. A subscribe the DLL refuses is tried again with backoff; reaching the
// controller after that is the DLL's job.
type plcWorker struct {
	collector *PlcCollector
	cancel    context.CancelFunc
	reload    chan struct{} // holds one reload request; more collapse into it

	// appliedMachine is what the collector last handed over; only the sync loop goroutine uses it.
	appliedMachine model.MonitoredMachine

	pendingMu      sync.Mutex
	pendingMachine *model.MonitoredMachine

	// The rest belongs to the worker goroutine.
	machine    model.MonitoredMachine
	variables  map[int]model.VariableConfig    // by variable id
	byCode     map[string]model.VariableConfig // the same, by code (the label the DLL sends back)
	stored     map[int]float64                 // last number in machine_variable_values, by variable id
	lastReads  map[int]plcRead                 // last value of each variable, by variable id
	hubCodes   string                          // the codes last told to the hub, joined
	connected  bool                            // the last word from the DLL was a good value
	failedWith string                          // the failure the status shows now ("" = none)
	dllErrors  int64                           // onError calls already handled
}

func newPlcWorker(collector *PlcCollector, machine model.MonitoredMachine, cancel context.CancelFunc) *plcWorker {
	return &plcWorker{collector: collector, cancel: cancel, reload: make(chan struct{}, 1),
		appliedMachine: machine, machine: machine}
}

// requestReload asks the worker to load its variables and subscribe again.
func (plcWorker *plcWorker) requestReload() {
	select {
	case plcWorker.reload <- struct{}{}:
	default:
	}
}

// queueMachineUpdate hands new machine details (name, controller version) to the worker and
// reloads its variables, which depend on the controller version.
func (plcWorker *plcWorker) queueMachineUpdate(machine model.MonitoredMachine) {
	plcWorker.pendingMu.Lock()
	plcWorker.pendingMachine = &machine
	plcWorker.pendingMu.Unlock()
	plcWorker.requestReload()
}

func (plcWorker *plcWorker) applyPendingMachineUpdate() {
	plcWorker.pendingMu.Lock()
	defer plcWorker.pendingMu.Unlock()
	if plcWorker.pendingMachine != nil {
		plcWorker.machine = *plcWorker.pendingMachine
		plcWorker.pendingMachine = nil
	}
}

// run is the worker goroutine: load variables, collect, and on failure wait and try again,
// until ctx is cancelled.
func (plcWorker *plcWorker) run(ctx context.Context) {
	retry := backoff{max: plcRetryMax}
	plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
		status.State = plc.StateConnecting
		status.Endpoint = plc.Endpoint(plcWorker.machine.CNCEngine, plcWorker.machine.LiveIP, plcWorker.machine.Port)
		status.SecurityMode = plcWorker.machine.SecurityMode
	})
	for ctx.Err() == nil {
		plcWorker.applyPendingMachineUpdate()
		count, err := plcWorker.loadVariables(ctx)
		if err == nil && count == 0 {
			plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
				status.State, status.ConnectedSince = plc.StateNoVariables, nil
			})
			plcWorker.log(slog.LevelInfo, "plc: no PLC variable to read, not connecting")
			plcWorker.waitForReload(ctx, 0)
			continue
		}
		if err == nil {
			err = plcWorker.collect(ctx, &retry)
		}
		if ctx.Err() != nil {
			return
		}
		if errors.Is(err, errPlcReload) {
			continue
		}
		wait := retry.nextWait()
		now := time.Now()
		plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
			status.State, status.ConnectedSince = plc.StateFailed, nil
			status.LastError, status.LastErrorAt = err.Error(), &now
		})
		plcWorker.log(slog.LevelWarn, "plc: not reading, retrying", "retryIn", wait.String(), "error", err)
		plcWorker.waitForReload(ctx, wait)
	}
}

// waitForReload waits for a reload request, wait (0 = no limit) or the end of ctx.
func (plcWorker *plcWorker) waitForReload(ctx context.Context, wait time.Duration) {
	var timeout <-chan time.Time
	if wait > 0 {
		timer := time.NewTimer(wait)
		defer timer.Stop()
		timeout = timer.C
	}
	select {
	case <-ctx.Done():
	case <-plcWorker.reload:
	case <-timeout:
	}
}

// loadVariables reads the machine's PLC variables: the active variables whose address the
// collector would read from source plc (service.VariableSources), and returns how many.
func (plcWorker *plcWorker) loadVariables(ctx context.Context) (int, error) {
	sources := service.VariableSources(plcWorker.machine.CNCEngine, true)
	configs, err := plcWorker.collector.service.GetVariableConfig(ctx, plcWorker.machine, sources)
	if err != nil {
		return 0, fmt.Errorf("load variables: %w", err)
	}
	plcWorker.variables = map[int]model.VariableConfig{}
	plcWorker.byCode = map[string]model.VariableConfig{}
	for _, variable := range configs {
		if variable.Source == model.VariableSourcePLC && variable.Address != "" {
			plcWorker.variables[variable.ID] = variable
			plcWorker.byCode[variable.Code] = variable
		}
	}
	return len(plcWorker.variables), nil
}

// collect subscribes every variable (one ReadAnyBitData / SiemensReadAnyBit call each) and stores what the DLL
// sends, until a reload is asked for (errPlcReload) or ctx ends. A refused subscribe is returned,
// so run retries it with backoff; retry is reset once subscribed.
func (plcWorker *plcWorker) collect(ctx context.Context, retry *backoff) error {
	machine := plcWorker.machine
	endpoint := plc.Endpoint(machine.CNCEngine, machine.LiveIP, machine.Port)
	plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
		status.State, status.Endpoint, status.SecurityMode = plc.StateConnecting, endpoint, machine.SecurityMode
		status.Nodes = map[int]plc.NodeStatus{}
	})
	plcWorker.lastReads = map[int]plcRead{}
	plcWorker.hubCodes, plcWorker.connected, plcWorker.failedWith, plcWorker.dllErrors = "", false, "", 0
	plcWorker.loadStoredValues(ctx)

	target := cnc.Target{IP: machine.LiveIP, Port: machine.Port, Engine: *machine.CNCEngine,
		Username: machine.Username, Password: machine.Password}
	subscription, err := plcWorker.collector.subscriber.SubscribeVariables(target, plcWorker.nodes())
	if err != nil {
		return fmt.Errorf("subscribe: %w", err)
	}
	defer subscription.Close()
	retry.reset()
	plcWorker.tellHubReadCodes()
	plcWorker.log(slog.LevelInfo, "plc: subscribed", "endpoint", endpoint, "variables", len(plcWorker.variables))

	for {
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-plcWorker.reload:
			plcWorker.log(slog.LevelInfo, "plc: variables changed, subscribing again")
			return errPlcReload
		case <-subscription.Signal():
			plcWorker.recordDLLError(ctx, subscription.Stats())
			plcWorker.takeValues(ctx, subscription.TakeValues())
		}
	}
}

// nodes lists every variable to subscribe: its code as the label, its address as the node id.
func (plcWorker *plcWorker) nodes() []cnc.VariableNode {
	nodes := make([]cnc.VariableNode, 0, len(plcWorker.variables))
	for _, variable := range plcWorker.variables {
		nodes = append(nodes, cnc.VariableNode{Label: variable.Code, NodeID: variable.Address})
	}
	return nodes
}

// takeValues handles the values the DLL sent since the last wake-up: a value saying the controller
// cannot be reached marks the reader failed (the DLL keeps trying), a good one connected, and the
// values and node statuses that changed are published and stored.
func (plcWorker *plcWorker) takeValues(ctx context.Context, values []cnc.VariableValue) {
	reads := make([]plcRead, 0, len(values))
	unreachable, good := "", false
	for _, value := range values {
		variable, found := plcWorker.byCode[value.Label]
		if !found {
			continue
		}
		if value.Unreachable {
			unreachable = value.Status
			continue
		}
		good = good || value.Status == ""
		reads = append(reads, plcRead{variableID: variable.ID, value: value.Value, isText: value.IsText, status: value.Status})
	}
	switch {
	case good:
		plcWorker.markConnected(ctx)
	case unreachable != "":
		plcWorker.markFailed(ctx, "cannot reach the controller: "+unreachable)
	}
	changes := changedReads(reads, plcWorker.lastReads)
	if len(changes) == 0 {
		return
	}
	plcWorker.tellHubReadCodes()
	plcWorker.logUnreadNodes(changes)
	plcWorker.handleChanges(ctx, changes)
}

// recordDLLError shows a new error of the subscription (onError) in the status and the log.
func (plcWorker *plcWorker) recordDLLError(ctx context.Context, stats cnc.Stats) {
	if stats.Errors == plcWorker.dllErrors {
		return
	}
	plcWorker.dllErrors = stats.Errors
	plcWorker.markFailed(ctx, stats.LastError)
}

// changedReads returns the reads that differ from last, the previous read of each variable, and
// moves last on: an unchanged value or status is left out, so only changes are published and stored.
func changedReads(reads []plcRead, last map[int]plcRead) []plcRead {
	var changes []plcRead
	for _, read := range reads {
		if previous, found := last[read.variableID]; found && previous == read {
			continue
		}
		last[read.variableID] = read
		changes = append(changes, read)
	}
	return changes
}

// tellHubReadCodes tells the live hub which codes the reader reads (every subscribed variable but
// the ones the DLL could not read), whenever that list changes.
func (plcWorker *plcWorker) tellHubReadCodes() {
	codes := make([]string, 0, len(plcWorker.variables))
	for _, variable := range plcWorker.variables {
		if read, found := plcWorker.lastReads[variable.ID]; !found || read.status == "" {
			codes = append(codes, variable.Code)
		}
	}
	slices.Sort(codes)
	if joined := strings.Join(codes, ","); joined != plcWorker.hubCodes {
		plcWorker.hubCodes = joined
		plcWorker.collector.hub.SetMachineCodes(plcWorker.machine.ID, live.ReaderPLC, codes)
	}
}

// markConnected marks the worker connected for the diagnostics and logs it, once per change.
func (plcWorker *plcWorker) markConnected(ctx context.Context) {
	if plcWorker.connected {
		return
	}
	plcWorker.connected, plcWorker.failedWith = true, ""
	now := time.Now()
	plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
		status.State, status.ConnectedSince = plc.StateConnected, &now
	})
	plcWorker.log(slog.LevelInfo, "plc: receiving values", "variables", len(plcWorker.variables))
}

// markFailed marks the worker failed with reason for the diagnostics and logs it, unless it shows
// that already; the subscription stays, the DLL reconnects by itself.
func (plcWorker *plcWorker) markFailed(ctx context.Context, reason string) {
	if reason == plcWorker.failedWith {
		return
	}
	plcWorker.connected, plcWorker.failedWith = false, reason
	now := time.Now()
	plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
		status.State, status.ConnectedSince = plc.StateFailed, nil
		status.LastError, status.LastErrorAt = reason, &now
	})
	plcWorker.log(slog.LevelWarn, "plc: controller not answering", "error", reason)
}

// logUnreadNodes logs the variables of changes the controller did not give a value for.
func (plcWorker *plcWorker) logUnreadNodes(changes []plcRead) {
	var unread []string
	for _, read := range changes {
		if read.status != "" {
			variable := plcWorker.variables[read.variableID]
			unread = append(unread, fmt.Sprintf("%d:%s %s (%s)", variable.ID, variable.Code, variable.Address, read.status))
		}
	}
	if len(unread) > 0 {
		plcWorker.log(slog.LevelWarn, "plc: nodes not read", "count", len(unread), "nodes", unread)
	}
}

// loadStoredValues reads the last stored numbers, so the first change of each variable after a
// restart is stored in machine_telementry only when it differs.
func (plcWorker *plcWorker) loadStoredValues(ctx context.Context) {
	variableIDs := make([]int, 0, len(plcWorker.variables))
	for _, variable := range plcWorker.variables {
		variableIDs = append(variableIDs, variable.ID)
	}
	plcWorker.stored = map[int]float64{}
	readCtx, cancel := context.WithTimeout(ctx, writeTimeout)
	defer cancel()
	values, err := plcWorker.collector.service.GetLiveValues(readCtx, plcWorker.machine.ID, variableIDs)
	if err != nil {
		plcWorker.log(slog.LevelError, "plc: load stored values", "error", err)
		return
	}
	for variableID, value := range values {
		if value.Value != nil {
			plcWorker.stored[variableID] = *value.Value
		}
	}
}

// handleChanges takes the values that changed: the screens get them first,
// then every number is upserted and the changed ones are added to the time series.
func (plcWorker *plcWorker) handleChanges(ctx context.Context, changes []plcRead) {
	now := time.Now()
	published := make(map[string]any, len(changes))
	liveRows := make([]model.LiveValue, 0, len(changes))
	telemetryRows := make([]model.TelemetryValue, 0, len(changes))
	var changeLog []string
	nodes := make(map[int]plc.NodeStatus, len(changes))
	for _, read := range changes {
		variable, found := plcWorker.variables[read.variableID]
		if !found {
			continue
		}
		nodes[variable.ID] = plc.NodeStatus{NodeID: variable.Address, Status: read.status, At: now}
		if read.status != "" {
			continue
		}
		if read.isText {
			published[variable.Code] = read.value.Text
			continue
		}
		number := read.value.Number
		published[variable.Code] = number
		if variable.IsText() {
			continue // a text variable is published, never stored (as the CNC worker does)
		}
		liveRows = append(liveRows, model.LiveValue{MachineID: plcWorker.machine.ID, VariableID: variable.ID, Value: &number, UpdatedAt: now})
		if previous, found := plcWorker.stored[variable.ID]; !found || previous != number {
			telemetryRows = append(telemetryRows, model.TelemetryValue{MachineID: plcWorker.machine.ID, VariableID: variable.ID, Value: &number, RecordedAt: now})
			changeLog = append(changeLog, fmt.Sprintf("%d:%s %s -> %s", variable.ID, variable.Code, previousText(plcWorker.stored, variable.ID),
				strconv.FormatFloat(number, 'g', -1, 64)))
		}
	}

	plcWorker.collector.hub.PublishValues(plcWorker.machine.ID, now, published)
	plcWorker.store(ctx, now, liveRows, telemetryRows)
	plcWorker.setStatus(ctx, func(status *plc.MachineStatus) {
		status.LastChangeAt = &now
		status.ChangeCount += int64(len(changes))
		for variableID, node := range nodes {
			status.Nodes[variableID] = node
		}
	})
	if len(changeLog) > 0 {
		writeLog(plcWorker.collector.config.Logs, logTypeVariable, slog.LevelInfo, &plcWorker.machine,
			"plc: variable values changed", "count", len(changeLog), "changes", changeLog)
	}
}

// previousText is the stored number of variableID for the change log, "none" before the first.
func previousText(stored map[int]float64, variableID int) string {
	if value, found := stored[variableID]; found {
		return strconv.FormatFloat(value, 'g', -1, 64)
	}
	return "none"
}

// store hands liveRows and telemetryRows, read at readAt, to the telemetry queue
// (RABBITMQ_ENABLED), or upserts and inserts them directly when the queue is off or cannot take
// them; the stored numbers move on only when the rows are queued or written, so a failed insert
// is retried with the next change.
func (plcWorker *plcWorker) store(ctx context.Context, readAt time.Time, liveRows []model.LiveValue, telemetryRows []model.TelemetryValue) {
	if len(liveRows) == 0 {
		return
	}
	telemetryQueue := plcWorker.collector.queue
	if telemetryQueue != nil &&
		telemetryQueue.Enqueue(model.NewTelemetryReading(plcWorker.machine.ID, readAt, model.TelemetrySourcePLC, liveRows, telemetryRows)) {
		plcWorker.moveStoredOn(liveRows)
		return
	}
	writeCtx, cancel := context.WithTimeout(ctx, writeTimeout)
	defer cancel()
	if err := plcWorker.collector.service.UpsertLiveValues(writeCtx, liveRows); err != nil {
		plcWorker.log(slog.LevelError, "plc: upsert live values", "rows", len(liveRows), "error", err)
		return
	}
	if len(telemetryRows) > 0 {
		if err := plcWorker.collector.service.InsertTelemetry(writeCtx, telemetryRows); err != nil {
			plcWorker.log(slog.LevelError, "plc: insert telemetry", "rows", len(telemetryRows), "error", err)
			return
		}
	}
	plcWorker.moveStoredOn(liveRows)
}

// moveStoredOn takes the numbers of liveRows as the stored ones (change detection).
func (plcWorker *plcWorker) moveStoredOn(liveRows []model.LiveValue) {
	for _, row := range liveRows {
		plcWorker.stored[row.VariableID] = *row.Value
	}
}

// setStatus updates the machine's diagnostics status, unless the worker is stopping (a newer
// worker of the same machine may already report).
func (plcWorker *plcWorker) setStatus(ctx context.Context, change func(status *plc.MachineStatus)) {
	if ctx.Err() != nil {
		return
	}
	plcWorker.collector.board.Update(plcWorker.machine.ID, change)
}

// log writes a PLC line about this machine (CNC_LOG_PLC).
func (plcWorker *plcWorker) log(level slog.Level, message string, attributes ...any) {
	writeLog(plcWorker.collector.config.Logs, logTypePLC, level, &plcWorker.machine, message, attributes...)
}
