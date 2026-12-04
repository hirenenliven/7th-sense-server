package monitor

import (
	"context"
	"errors"
	"log/slog"
	"math"
	"time"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/live"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/response"
)

// A cycle is one run of the part program (machine_cycles, migration 030). It is followed from
// the same DLL readings that decide the mode:
//
//	reset -> running                       a cycle opens
//	ProgramPartCount steps up              completed (part_count); still running: the next opens
//	CurProgLine jumps back to the start    completed (program_loop), the next opens; only while
//	  of the cycle's program while running the counter has not counted for this program
//	running -> reset, no alarm             completed (program_end)
//	alarm or E-stop -> reset               unfinished (alarm_reset); an IsEmergency alone must
//	                                       stay on emergencyResetGrace (RESET shows it briefly)
//	held -> reset                          unfinished (operator_reset)
//	open past CNC_CYCLE_MAX_HOURS          unfinished (timeout)
//	after Offline / a restart:
//	  reset                                unfinished (offline_reset / collector_stop)
//	  another program                      unfinished (program_changed)
//	  running or held, same program        the same cycle goes on, the gap counts as offline
//
// A cycle closed after Offline ends when the machine went offline; the gap is not counted. The
// program name is compared only after a gap: a main program cannot change while it runs, and
// a sub program call (M98) may show its own name. For the same reason a line jump is a loop only
// while the cycle's own program shows: a call into a sub program also jumps back to its first
// lines. The counter steps only at M30, at most one part per cycle, and can reach us late: a
// step while no cycle is open (often in the very reading the next run starts, machine 195
// cycles 568 / 570) or within cycleCounterGrace of the next cycle's start is the part of the
// cycle closed last, if that one has none yet. The other way round, the counter can count a
// reading before M30 resets the program: the cycle that follows a part count or a loop opens
// only once the program is still on cycleStartGrace later, and a reset before that drops it.
//
// The time of each mode inside the cycle is added up in memory as the mode changes and
// written at each mode change, every cycleCheckpointInterval while a mode lasts and when the
// cycle closes; a cycle a previous run left open is rebuilt from machine_mode_log when the
// worker starts.

const (
	// cycleCheckpointInterval is how often a running cycle's seconds are written while its mode
	// does not change (a mode change writes them at once).
	cycleCheckpointInterval = 5 * time.Minute
	// loopMinimumDropFraction: CurProgLine falling by at least this share of the program's
	// lines while running is the program starting over (machine 195: line 15 -> 3 of 15).
	// Smaller jumps back are loops inside the program.
	loopMinimumDropFraction = 0.5
	// maxPartCountStep: the controller counts at most one part per M30, so a bigger jump of
	// ProgramPartCount is the counter being set on the control, not parts made; it only moves
	// the baseline.
	maxPartCountStep = 1
	// cycleCounterGrace: a counter step this soon after a cycle closed, in a cycle that opened
	// since, is the closed cycle's part.
	cycleCounterGrace = 5 * time.Second
	// cycleStartGrace: the cycle that follows a part count or a loop opens only when the program
	// has not reset this long after it (machine 195: counter 17:41:29.13, M30 reset .26 is the
	// end of the same part, not a 0 s cycle).
	cycleStartGrace = 5 * time.Second
	// emergencyResetGrace: an IsEmergency that is on for less than this at a program reset is
	// the RESET key, not an E-stop (machine 195: every RESET shows IsEmergency 1 for 0.2 - 0.6 s);
	// one still on this long after the reset makes the cycle alarm_reset.
	emergencyResetGrace = 2 * time.Second
)

// cycleReading is the part of a DLL reading a cycle is followed from.
type cycleReading struct {
	at          time.Time
	program     programState
	programName string
	partCount   int
	programLine int
	totalLines  int
	alarm       bool // AlarmNo ≠ 0
	emergency   bool // IsEmergency
}

// cycleReadingFrom takes the cycle values out of reading, whose NC state is state. ok is false
// for the DLL's first snapshot of a connection, which is all zeros (no program, no counter, no
// lines) until the real values follow a second later: it would look like a reset and a counter
// drop.
func cycleReadingFrom(state machineState, reading cnc.Reading) (cycleReading, bool) {
	current := cycleReading{
		at:          reading.ReceivedAt,
		program:     state.program,
		programName: state.programName,
		partCount:   int(reading.Values[cnc.FieldProgramPartCount].Number),
		programLine: int(reading.Values[cnc.FieldCurProgLine].Number),
		totalLines:  int(reading.Values[cnc.FieldTotalProgLines].Number),
		alarm:       state.alarmNumber != 0,
		emergency:   state.emergency,
	}
	emptySnapshot := state.procStatus == 0 && current.programName == "" && current.partCount == 0 && current.totalLines == 0
	return current, !emptySnapshot
}

// cycleStep is what one reading does to the machine's cycle.
type cycleStep struct {
	closeReason  string // close the open cycle for this reason ("" = keep it)
	open         bool   // open a new cycle at the reading
	openedByLoop bool   // the new cycle starts at a program loop
	parts        int    // parts the counter counted at this reading
}

// decideCycleStep returns what current does, given the last usable reading before it (nil after
// Offline or a restart, when what happened in between is unknown), the open cycle's program
// (hasOpen false when none) and whether the part counter has counted for this program. First
// match wins; a cycle opens only where its start is seen.
func decideCycleStep(previous *cycleReading, current cycleReading, hasOpen bool, openProgram string, counterCounts bool) cycleStep {
	if previous == nil {
		switch {
		case !hasOpen:
			return cycleStep{}
		case current.program == programReset:
			return cycleStep{closeReason: model.CycleEndOfflineReset}
		case current.programName != "" && openProgram != "" && current.programName != openProgram:
			return cycleStep{closeReason: model.CycleEndProgramChanged}
		}
		return cycleStep{}
	}

	running := current.program == programRunning
	var step cycleStep
	parts := current.partCount - previous.partCount
	switch {
	case parts > 0 && parts <= maxPartCountStep:
		step = cycleStep{closeReason: model.CycleEndPartCount, open: running, parts: parts}
	case running && previous.program == programRunning && !counterCounts && isProgramLoop(*previous, current, openProgram):
		step = cycleStep{closeReason: model.CycleEndProgramLoop, open: true, openedByLoop: true}
	case running && previous.program == programReset:
		step = cycleStep{open: true}
	case current.program == programReset && previous.program != programReset:
		step = cycleStep{closeReason: resetReason(*previous, current)}
	}
	if !hasOpen {
		step.closeReason = ""
	} else if step.closeReason == "" {
		step.open = false // the open cycle goes on
	}
	return step
}

// isProgramLoop reports whether CurProgLine jumped from previous back to the start of the open
// cycle's program (openProgram, "" when unknown): by at least loopMinimumDropFraction of its
// lines, with the line count and the program name unchanged. A call into a sub program (M98)
// jumps back to the sub program's first lines and shows its name, while TotalProgLines can stay
// the main program's (machine 195: O1002 line 6 -> O9001 line 2).
func isProgramLoop(previous, current cycleReading, openProgram string) bool {
	if current.totalLines <= 0 || current.totalLines != previous.totalLines {
		return false
	}
	if current.programName != previous.programName || (openProgram != "" && current.programName != openProgram) {
		return false
	}
	drop := previous.programLine - current.programLine
	return drop > 0 && float64(drop) >= float64(current.totalLines)*loopMinimumDropFraction
}

// resetReason is why a program that went to reset between previous and current ended.
func resetReason(previous, current cycleReading) string {
	switch {
	case previous.alarm || current.alarm || previous.emergency || current.emergency:
		return model.CycleEndAlarmReset
	case previous.program == programRunning:
		return model.CycleEndProgramEnd
	}
	return model.CycleEndOperatorReset
}

// cycleTracker is a worker's cycle state; only the worker goroutine touches it.
type cycleTracker struct {
	loaded        bool                // the open cycle of a previous run was looked for
	open          *model.MachineCycle // the running cycle, nil when none
	lastClosed    *model.MachineCycle // the cycle closed last, for a part counted late
	previous      *cycleReading       // the last usable reading; nil after Offline or a restart
	restored      bool                // open was left by a previous run (no reading since)
	counterCounts bool                // ProgramPartCount counted for the current program
	checkpointAt  time.Time           // open's seconds were last written then
	// next is where the cycle that follows a part count or a loop starts; it waits there for
	// cycleStartGrace (awaitNext). nextByLoop: it starts at a program loop.
	next       *cycleReading
	nextByLoop bool
	// emergencySince is when IsEmergency came on (nil while off). checkEmergency: the cycle
	// closed last ended at a reset with a fresh IsEmergency and becomes alarm_reset if it stays
	// on for emergencyResetGrace (confirmEmergencyStop).
	emergencySince *time.Time
	checkEmergency bool

	mode         int                   // the machine mode time is being counted in
	countedUntil time.Time             // mode time is counted into open up to here
	modeTime     map[int]time.Duration // time per machine_modes id inside open
	// offlineSince is when the machine went Offline; it is kept until the next usable reading,
	// so the all-zero snapshot that follows a reconnect (decided Idle) does not lose it.
	offlineSince *time.Time
}

// changeMode counts the time up to at in the old mode and goes on in mode. Offline forgets the
// last reading: what happens while offline is not seen.
func (tracker *cycleTracker) changeMode(at time.Time, mode int) {
	tracker.countUntil(at)
	if mode == model.ModeOffline {
		if tracker.offlineSince == nil {
			since := at
			tracker.offlineSince = &since
		}
		tracker.previous, tracker.next = nil, nil
		tracker.emergencySince, tracker.checkEmergency = nil, false
	}
	tracker.mode = mode
}

// countUntil adds the time from countedUntil to at to the current mode of the open cycle, or of
// the next one while it waits. An earlier at (a reading timestamped before the last tick) counts
// nothing and moves nothing back.
func (tracker *cycleTracker) countUntil(at time.Time) {
	if !at.After(tracker.countedUntil) {
		return
	}
	if tracker.open != nil || tracker.next != nil {
		tracker.modeTime[tracker.mode] += at.Sub(tracker.countedUntil)
	}
	tracker.countedUntil = at
}

// begin makes cycle the open cycle, counting from its start.
func (tracker *cycleTracker) begin(cycle model.MachineCycle) {
	tracker.open = &cycle
	tracker.modeTime = map[int]time.Duration{}
	tracker.countedUntil = cycle.StartedAt
	tracker.checkpointAt = cycle.StartedAt
	tracker.restored = false
}

// followEmergency notes when IsEmergency came on, from current. When it goes off, a cycle closed
// while it was on keeps its end reason.
func (tracker *cycleTracker) followEmergency(current cycleReading) {
	switch {
	case !current.emergency:
		tracker.emergencySince, tracker.checkEmergency = nil, false
	case tracker.emergencySince == nil:
		since := current.at
		tracker.emergencySince = &since
	}
}

// isResetKeyEmergency reports whether the alarm of the reset at current is only an IsEmergency
// that has been on for less than emergencyResetGrace: the RESET key, until it stays on longer.
// An AlarmNo in either reading is a real alarm.
func (tracker *cycleTracker) isResetKeyEmergency(current cycleReading) bool {
	previous := tracker.previous
	if previous == nil || previous.alarm || current.alarm {
		return false
	}
	since := current.at
	if tracker.emergencySince != nil {
		since = *tracker.emergencySince
	}
	return current.at.Sub(since) < emergencyResetGrace
}

// awaitNext makes start the start of the next cycle, which opens if the program has not reset
// cycleStartGrace later; its time per mode is counted from start meanwhile.
func (tracker *cycleTracker) awaitNext(start cycleReading, byLoop bool) {
	tracker.next, tracker.nextByLoop = &start, byLoop
	tracker.modeTime = map[int]time.Duration{}
	tracker.countedUntil = start.at
}

// progress returns the open cycle with its seconds counted up to at.
func (tracker *cycleTracker) progress(at time.Time) model.MachineCycle {
	tracker.countUntil(at)
	cycle := *tracker.open
	tracker.fillSeconds(&cycle)
	return cycle
}

// close ends the open cycle at now for reason, with the counter at partCount and parts
// counted at the end, and returns it as it is to be saved. A cycle closed for the gap after
// Offline (endAtOffline) ends when the machine went offline and the gap is taken off its
// offline time.
func (tracker *cycleTracker) close(now time.Time, reason string, partCount, parts int, endAtOffline bool) model.MachineCycle {
	tracker.countUntil(now)
	end := now
	if endAtOffline && tracker.offlineSince != nil && tracker.offlineSince.Before(now) {
		end = *tracker.offlineSince
		gap := now.Sub(end)
		tracker.modeTime[model.ModeOffline] = max(0, tracker.modeTime[model.ModeOffline]-gap)
	}
	if end.Before(tracker.open.StartedAt) {
		end = tracker.open.StartedAt
	}
	cycle := *tracker.open
	tracker.fillSeconds(&cycle)
	cycle.Status, cycle.EndReason, cycle.EndedAt = model.CycleStatusFor(reason), reason, &end
	cycle.PartCountEnd = &partCount
	cycle.PartsMade += parts
	tracker.lastClosed = &cycle
	tracker.open = nil
	return cycle
}

// fillSeconds writes the counted time per mode into cycle's seconds. Idle and the user modes do
// not happen inside a cycle (a reset ends it), so they are not kept.
func (tracker *cycleTracker) fillSeconds(cycle *model.MachineCycle) {
	cycle.ProductionSec = secondsOf(tracker.modeTime[model.ModeInProduction])
	cycle.HoldSec = secondsOf(tracker.modeTime[model.ModeHold])
	cycle.DowntimeSec = secondsOf(tracker.modeTime[model.ModeDowntime])
	cycle.OfflineSec = secondsOf(tracker.modeTime[model.ModeOffline])
}

// secondsOf rounds duration to whole seconds, never below 0.
func secondsOf(duration time.Duration) int {
	return max(0, int(math.Round(duration.Seconds())))
}

// lateParts reports whether parts counted at current belong to the cycle closed last, which has
// no part yet (one part per cycle): no cycle is open (the DLL may send the step only with the
// next start, machine 195: cycle 568 ended 17:09:40, its 288 came at 17:10:01 with the next
// start), or the open one began at or after that end and the step came within
// cycleCounterGrace of the open one's start (too soon to be a part of its own).
func (tracker *cycleTracker) lateParts(current cycleReading) bool {
	closed := tracker.lastClosed
	if closed == nil || closed.EndedAt == nil || closed.PartsMade > 0 {
		return false
	}
	if tracker.open == nil {
		return true
	}
	return !tracker.open.StartedAt.Before(*closed.EndedAt) && current.at.Sub(tracker.open.StartedAt) <= cycleCounterGrace
}

// restore goes on with cycle, left open by a previous run: the time per mode since its start is
// rebuilt from the machine's mode periods, and counting goes on in the period still open (the
// Offline one the collector opened at start) from its start.
func (tracker *cycleTracker) restore(cycle model.MachineCycle, periods []model.MachineModePeriod) {
	tracker.begin(cycle)
	tracker.restored = true
	for _, period := range periods {
		start := period.StartedAt
		if start.Before(cycle.StartedAt) {
			start = cycle.StartedAt
		}
		if period.EndedAt == nil {
			tracker.mode, tracker.countedUntil = period.ModeID, start
			continue
		}
		if period.EndedAt.After(start) {
			tracker.modeTime[period.ModeID] += period.EndedAt.Sub(start)
		}
	}
	tracker.offlineSince = nil
	if tracker.mode == model.ModeOffline {
		since := tracker.countedUntil
		tracker.offlineSince = &since
	}
}

// ---------------------------------------------------------------- worker

// followCycle applies one connected reading to the machine's cycle: it opens, closes and counts
// parts as decideCycleStep says, and writes each change.
func (machineWorker *worker) followCycle(reading cnc.Reading) {
	state := machineStateFromReading(machineWorker.machine.CNCEngine, reading)
	current, ok := cycleReadingFrom(state, reading)
	if !ok || !machineWorker.loadOpenCycle() {
		return
	}
	tracker := &machineWorker.cycles
	if tracker.next != nil {
		switch {
		case current.program == programReset:
			machineWorker.dropNextCycle(current)
		case current.at.Sub(tracker.next.at) >= cycleStartGrace:
			machineWorker.openNextCycle(current.at)
		}
	}
	openProgram := ""
	if tracker.open != nil {
		openProgram = tracker.open.ProgramName
	}
	step := decideCycleStep(tracker.previous, current, tracker.open != nil, openProgram, tracker.counterCounts)
	machineWorker.applyCycleStep(current, step)
	tracker.followEmergency(current)
	machineWorker.confirmEmergencyStop(current.at)
	tracker.previous, tracker.restored, tracker.offlineSince = &current, false, nil
}

// applyCycleStep counts parts, closes and opens cycles as step says. The cycle that follows the
// one closed at this reading waits cycleStartGrace before it opens (awaitNext).
func (machineWorker *worker) applyCycleStep(current cycleReading, step cycleStep) {
	tracker := &machineWorker.cycles
	if step.parts > 0 {
		tracker.counterCounts = true
		if tracker.lateParts(current) {
			machineWorker.countLateParts(current, step.parts)
			step.closeReason = ""
			step.open = step.open && tracker.open == nil
		}
	}
	if tracker.next != nil {
		step.open = false // the next cycle has already started and waits to open
	}
	if step.closeReason != "" {
		machineWorker.closeCycle(current, step)
	}
	switch {
	case step.open && step.closeReason != "":
		tracker.awaitNext(current, step.openedByLoop)
	case step.open:
		machineWorker.openCycle(current, step.openedByLoop)
	}
}

// confirmEmergencyStop makes the cycle closed last alarm_reset when the IsEmergency of its reset
// (closeCycle) is still on emergencyResetGrace after it came on: an E-stop, not the RESET key.
func (machineWorker *worker) confirmEmergencyStop(now time.Time) {
	tracker := &machineWorker.cycles
	if !tracker.checkEmergency || tracker.emergencySince == nil || now.Sub(*tracker.emergencySince) < emergencyResetGrace {
		return
	}
	tracker.checkEmergency = false
	closed := tracker.lastClosed
	if closed == nil {
		return
	}
	previousReason := closed.EndReason
	closed.Status, closed.EndReason = model.CycleStatusFor(model.CycleEndAlarmReset), model.CycleEndAlarmReset
	machineWorker.saveCycle(*closed, "cnc: mark cycle stopped by emergency")
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: cycle stopped by emergency stop", "cycleId", closed.ID,
		"previousEndReason", previousReason, "emergencySince", *tracker.emergencySince)
}

// openNextCycle opens the cycle that waited (awaitNext) at its start, keeping the time per mode
// counted since then up to now, and writes that time at once (the row is created with none).
func (machineWorker *worker) openNextCycle(now time.Time) {
	tracker := &machineWorker.cycles
	tracker.countUntil(now)
	start, byLoop := *tracker.next, tracker.nextByLoop
	modeTime, countedUntil := tracker.modeTime, tracker.countedUntil
	tracker.next = nil
	machineWorker.openCycle(start, byLoop)
	if tracker.open == nil {
		return
	}
	tracker.modeTime, tracker.countedUntil = modeTime, countedUntil
	machineWorker.saveCycleProgress(now)
}

// dropNextCycle forgets the cycle that waited (awaitNext): the program reset at current, within
// cycleStartGrace of the part count or loop, so that was the end of the cycle closed there.
func (machineWorker *worker) dropNextCycle(current cycleReading) {
	tracker := &machineWorker.cycles
	start := *tracker.next
	tracker.next = nil
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: next cycle not opened, program reset", "program", start.programName,
		"startedAt", start.at, "resetAt", current.at, "byLoop", tracker.nextByLoop)
}

// loadOpenCycle looks once per worker for a cycle a previous run left open and goes on with it.
// It reports whether the cycle state is known (false while the database cannot be read).
func (machineWorker *worker) loadOpenCycle() bool {
	tracker := &machineWorker.cycles
	if tracker.loaded {
		return true
	}
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	cycle, err := machineWorker.collector.cycleService.GetOpenCycle(ctx, machineWorker.machine.ID)
	if err != nil {
		machineWorker.log(logTypeCycle, slog.LevelError, "cnc: load open cycle", "error", err)
		return false
	}
	tracker.loaded = true
	if cycle == nil {
		return true
	}
	periods, err := machineWorker.collector.service.GetModePeriods(ctx, machineWorker.machine.ID, cycle.StartedAt)
	if err != nil {
		machineWorker.log(logTypeCycle, slog.LevelError, "cnc: rebuild open cycle", "cycleId", cycle.ID, "error", err)
	}
	tracker.restore(*cycle, periods)
	restored := *tracker.open
	tracker.fillSeconds(&restored)
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: cycle restored", "cycleId", cycle.ID, "program", cycle.ProgramName,
		"startedAt", cycle.StartedAt, "mode", modeName(tracker.mode), "productionSec", restored.ProductionSec,
		"holdSec", restored.HoldSec, "downtimeSec", restored.DowntimeSec, "offlineSec", restored.OfflineSec)
	return true
}

// countLateParts gives parts to the cycle closed last (lateParts): a program loop it ended at
// becomes a counted part. A cycle opened since starts from the new count.
func (machineWorker *worker) countLateParts(current cycleReading, parts int) {
	tracker := &machineWorker.cycles
	closed := tracker.lastClosed
	closed.PartsMade += parts
	closed.PartCountEnd = &current.partCount
	if closed.EndReason == model.CycleEndProgramLoop {
		closed.EndReason = model.CycleEndPartCount
	}
	machineWorker.saveCycle(*closed, "cnc: count part on closed cycle")
	if tracker.open != nil {
		partCountStart := current.partCount
		tracker.open.PartCountStart, tracker.open.PartCountEnd = &partCountStart, &partCountStart
		machineWorker.saveCycle(tracker.progress(current.at), "cnc: move cycle part count start")
	}
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: cycle part counted after its end", "cycleId", closed.ID,
		"parts", parts, "partCount", current.partCount, "endReason", closed.EndReason)
}

// openCycle opens a cycle at current: the service matches its job and shift and stores it. The
// counter's habit is learned again for a program other than the last cycle's.
func (machineWorker *worker) openCycle(current cycleReading, openedByLoop bool) {
	tracker := &machineWorker.cycles
	if tracker.lastClosed == nil || tracker.lastClosed.ProgramName != current.programName {
		tracker.counterCounts = false
	}
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	cycle, err := machineWorker.collector.cycleService.Create(ctx, model.MachineCycle{
		MachineID: machineWorker.machine.ID, ProgramName: current.programName,
		StartedAt: current.at, PartCountStart: &current.partCount,
	})
	if err != nil {
		// One running cycle per machine (machine_cycles_open_key): a close that could not be
		// saved left the old one running, so it is loaded again and closed by the rules.
		if errors.Is(err, response.MachineCycleRunning) {
			tracker.loaded = false
		}
		machineWorker.log(logTypeCycle, slog.LevelError, "cnc: open cycle", "program", current.programName, "error", err)
		return
	}
	tracker.begin(cycle)
	machineWorker.collector.hub.PublishEvent(machineWorker.machine.ID, live.EventCycleOpened, nil, "", current.at)
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: cycle opened", "cycleId", cycle.ID, "program", cycle.ProgramName,
		"partCount", current.partCount, "byLoop", openedByLoop, "scheduleItemId", cycle.ScheduleItemID,
		"partId", cycle.PartID, "processId", cycle.ProcessID, "shiftId", cycle.ShiftID, "shiftDate", cycle.ShiftDate,
		"standardCycleSec", cycle.StandardCycleSec, "loadingSec", cycle.LoadingSec)
}

// closeCycle ends the open cycle for step.closeReason. One closed for what happened during
// Offline ends when the machine went offline; one a previous run left ends as collector_stop.
// A reset whose only alarm is a fresh IsEmergency ends as if it had no alarm, until
// confirmEmergencyStop sees it stay on.
func (machineWorker *worker) closeCycle(current cycleReading, step cycleStep) {
	tracker := &machineWorker.cycles
	reason := step.closeReason
	if reason == model.CycleEndAlarmReset && tracker.isResetKeyEmergency(current) {
		reason = resetReason(cycleReading{program: tracker.previous.program}, cycleReading{program: current.program})
		tracker.checkEmergency = true
	}
	afterGap := reason == model.CycleEndOfflineReset || reason == model.CycleEndProgramChanged
	if reason == model.CycleEndOfflineReset && machineWorker.cycles.restored {
		reason = model.CycleEndCollectorStop
	}
	machineWorker.finishCycle(current.at, reason, current.partCount, step.parts, afterGap)
}

// finishCycle closes the open cycle at now for reason (see cycleTracker.close), saves and logs it.
func (machineWorker *worker) finishCycle(now time.Time, reason string, partCount, parts int, endAtOffline bool) {
	cycle := machineWorker.cycles.close(now, reason, partCount, parts, endAtOffline)
	machineWorker.saveCycle(cycle, "cnc: close cycle")
	// After the write: the screens reload the cycle and job from the REST API on this event.
	machineWorker.collector.hub.PublishEvent(machineWorker.machine.ID, live.EventCycleClosed, nil, "", now)
	machineWorker.log(logTypeCycle, slog.LevelInfo, "cnc: cycle "+cycle.Status, "cycleId", cycle.ID, "endReason", reason,
		"program", cycle.ProgramName, "startedAt", cycle.StartedAt, "endedAt", *cycle.EndedAt,
		"durationSec", secondsOf(cycle.EndedAt.Sub(cycle.StartedAt)), "productionSec", cycle.ProductionSec,
		"holdSec", cycle.HoldSec, "downtimeSec", cycle.DowntimeSec, "offlineSec", cycle.OfflineSec,
		"partsMade", cycle.PartsMade)
}

// checkCycle runs on the worker's tick: an E-stop still on after a reset is confirmed, the next
// cycle opens once it waited cycleStartGrace (a dwell sends no reading), a cycle open past
// CNC_CYCLE_MAX_HOURS is closed as timeout, a running one has its seconds written every
// cycleCheckpointInterval.
func (machineWorker *worker) checkCycle(now time.Time) {
	tracker := &machineWorker.cycles
	// An E-stop held down sends no reading while nothing changes.
	machineWorker.confirmEmergencyStop(now)
	if tracker.next != nil && now.Sub(tracker.next.at) >= cycleStartGrace {
		machineWorker.openNextCycle(now)
	}
	if tracker.open == nil {
		return
	}
	if now.Sub(tracker.open.StartedAt) >= machineWorker.collector.config.CycleMaxDuration {
		partCount := 0
		if tracker.previous != nil {
			partCount = tracker.previous.partCount
		} else if tracker.open.PartCountEnd != nil {
			partCount = *tracker.open.PartCountEnd
		}
		machineWorker.finishCycle(now, model.CycleEndTimeout, partCount, 0, false)
		return
	}
	if now.Sub(tracker.checkpointAt) >= cycleCheckpointInterval {
		machineWorker.saveCycleProgress(now)
	}
}

// saveCycleProgress writes the open cycle's seconds counted up to now.
func (machineWorker *worker) saveCycleProgress(now time.Time) {
	tracker := &machineWorker.cycles
	if tracker.open == nil {
		return
	}
	tracker.checkpointAt = now
	machineWorker.saveCycle(tracker.progress(now), "cnc: save cycle progress")
}

// saveCycle writes cycle; an open cycle deleted with its machine is dropped from the tracker.
func (machineWorker *worker) saveCycle(cycle model.MachineCycle, operation string) {
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	err := machineWorker.collector.cycleService.Update(ctx, cycle)
	if err == nil {
		return
	}
	if tracker := &machineWorker.cycles; errors.Is(err, response.MachineCycleNotFound) && tracker.open != nil && tracker.open.ID == cycle.ID {
		tracker.open = nil
	}
	machineWorker.log(logTypeCycle, slog.LevelError, operation, "cycleId", cycle.ID, "error", err)
}
