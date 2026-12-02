package service

import (
	"cmp"
	"context"
	"fmt"
	"maps"
	"slices"
	"time"

	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/repository"
)

// Words of the report rows that have no master row behind them.
const (
	reportNoReason = "No reason given"
	reportNoShift  = "No shift"
)

// ReportService serves the Reports pages (OEE, Downtime, Production) from what the CNC collector
// recorded: mode periods, cycles and the reasons users gave, over several machines and days. It
// counts with the same rules as the Home and Productivity charts (DashboardService: planned time,
// OEE weighting, mode groups), so a report and a chart of the same machines and days agree.
type ReportService struct {
	dashboardService *DashboardService
	reasonRepository *repository.MachineModeReasonRepository
}

// NewReportService creates a ReportService.
func NewReportService(dashboardService *DashboardService, reasonRepository *repository.MachineModeReasonRepository) *ReportService {
	return &ReportService{dashboardService: dashboardService, reasonRepository: reasonRepository}
}

// reportMachine is one machine of a report with what was recorded for it over the report's days
// (and the day after, for a shift past midnight) and the shifts its customer has.
type reportMachine struct {
	machine model.Machine
	periods []model.MachineModePeriod
	cycles  []model.MachineCycle
	shifts  []model.Shift
}

// GetOEEReport returns the OEE report: availability, performance, quality and OEE of the machines
// together, per day, per machine and per shift, with the GetOEE rules.
func (reportService *ReportService) GetOEEReport(ctx context.Context, actor model.AuthUser, reportRequest dto.ReportRequest) (dto.OEEReportResponse, error) {
	now := time.Now()
	from, to := reportRequest.Range(now)
	machines, err := reportService.loadMachines(ctx, actor, reportRequest, from, to)
	if err != nil {
		return dto.OEEReportResponse{}, err
	}
	report := dto.OEEReportResponse{From: from.Format(shiftDateLayout), To: to.AddDate(0, 0, -1).Format(shiftDateLayout),
		ServerTime: now, MachineCount: len(machines), Days: []dto.ReportOEEDay{}, Machines: []dto.ReportOEEMachine{},
		Shifts: []dto.ReportOEEShift{}}

	total, daySums := oeeSum{}, map[string]*oeeSum{}
	shiftSums, shiftOrder, shiftByID := map[int64]*oeeSum{}, []int64{}, map[int64]model.Shift{}
	programs := map[string]bool{}
	for _, data := range machines {
		counted := pickShifts(data.shifts, reportRequest.ShiftIDs, reportRequest.WithSchedule)
		// The shift table lists the shifts picked, else every active shift of the customer
		listed := pickShifts(data.shifts, reportRequest.ShiftIDs, true)
		machineSum := oeeSum{}
		for day := from; day.Before(to) && day.Before(now); day = day.AddDate(0, 0, 1) {
			windows := dayWindows(day, counted, reportRequest.WithSchedule, now)
			addPrograms(programs, cyclesIn(data.cycles, windows, ""))
			if dayOEE, ok := machineDayOEE(data.periods, cyclesIn(data.cycles, windows, reportRequest.Program), windows, reportRequest.Program, now); ok {
				machineSum.add(dayOEE)
				total.add(dayOEE)
				addOEEDay(daySums, day.Format(shiftDateLayout), dayOEE)
			}
			for _, shift := range listed {
				shiftWindows := dayWindows(day, []model.Shift{shift}, reportRequest.WithSchedule, now)
				shiftOEE, ok := machineDayOEE(data.periods, cyclesIn(data.cycles, shiftWindows, reportRequest.Program), shiftWindows, reportRequest.Program, now)
				if !ok {
					continue
				}
				if shiftSums[shift.ID] == nil {
					shiftSums[shift.ID], shiftByID[shift.ID] = &oeeSum{}, shift
					shiftOrder = append(shiftOrder, shift.ID)
				}
				shiftSums[shift.ID].add(shiftOEE)
			}
		}
		if machineSum.plannedSec > 0 {
			report.Machines = append(report.Machines, dto.ReportOEEMachine{
				ReportMachine: dto.NewReportMachine(data.machine), ReportOEE: reportOEE(machineSum)})
		}
	}

	if total.plannedSec > 0 {
		summary := reportOEE(total)
		report.Summary = &summary
	}
	for day := from; day.Before(to); day = day.AddDate(0, 0, 1) {
		date := day.Format(shiftDateLayout)
		if sum := daySums[date]; sum != nil {
			report.Days = append(report.Days, dto.ReportOEEDay{Date: date, ReportOEE: reportOEE(*sum)})
		}
	}
	for _, shiftID := range shiftOrder {
		shift := shiftByID[shiftID]
		report.Shifts = append(report.Shifts, dto.ReportOEEShift{ShiftID: shift.ID, ShiftName: shift.Name,
			CustomerName: shift.CustomerName, ReportOEE: reportOEE(*shiftSums[shiftID])})
	}
	report.Programs = sortedKeys(programs)
	return report, nil
}

// GetDowntimeReport returns the downtime report: time per mode group and per mode, downtime
// periods, the reasons users gave for Downtime and Idle time (and the time without one) and the
// longest downtime periods, over the days (or the shifts picked) up to now.
func (reportService *ReportService) GetDowntimeReport(ctx context.Context, actor model.AuthUser, reportRequest dto.ReportRequest) (dto.DowntimeReportResponse, error) {
	now := time.Now()
	from, to := reportRequest.Range(now)
	machines, err := reportService.loadMachines(ctx, actor, reportRequest, from, to)
	if err != nil {
		return dto.DowntimeReportResponse{}, err
	}
	report := dto.DowntimeReportResponse{From: from.Format(shiftDateLayout), To: to.AddDate(0, 0, -1).Format(shiftDateLayout),
		ServerTime: now, MachineCount: len(machines), Days: []dto.ReportTimeDay{}, Modes: []dto.ReportModeTime{},
		Machines: []dto.DowntimeReportMachine{}, DowntimeReasons: []dto.ReportReason{}, IdleReasons: []dto.ReportReason{},
		LongestStops: []dto.ReportStop{}}

	for day := from; day.Before(to) && day.Before(now); day = day.AddDate(0, 0, 1) {
		report.Days = append(report.Days, dto.ReportTimeDay{Date: day.Format(shiftDateLayout)})
	}
	tally := newDowntimeTally()
	for _, data := range machines {
		machineRow := dto.DowntimeReportMachine{ReportMachine: dto.NewReportMachine(data.machine)}
		counted := pickShifts(data.shifts, reportRequest.ShiftIDs, false)
		for index := range report.Days {
			windows := dayWindows(from.AddDate(0, 0, index), counted, false, now)
			tally.addDay(&report.Days[index], &machineRow, data, windows, now)
		}
		report.Machines = append(report.Machines, machineRow)
	}

	spans, err := reportService.machineReasonSpans(ctx, machines, from, to)
	if err != nil {
		return dto.DowntimeReportResponse{}, err
	}
	tally.addReasons(spans, report.Machines)
	tally.fill(&report)
	return report, nil
}

// GetProductionReport returns the production report: cycles and parts of the machines together,
// per day, per hour of the day, per machine, per part process (or program) and per shift, with
// the quantity the production schedules planned.
func (reportService *ReportService) GetProductionReport(ctx context.Context, actor model.AuthUser, reportRequest dto.ReportRequest) (dto.ProductionReportResponse, error) {
	now := time.Now()
	from, to := reportRequest.Range(now)
	machines, err := reportService.loadMachines(ctx, actor, reportRequest, from, to)
	if err != nil {
		return dto.ProductionReportResponse{}, err
	}
	report := dto.ProductionReportResponse{From: from.Format(shiftDateLayout), To: to.AddDate(0, 0, -1).Format(shiftDateLayout),
		ServerTime: now, MachineCount: len(machines), Days: []dto.ProductionReportDay{}, Hours: make([]dto.ProductionReportHour, 24),
		Machines: []dto.ProductionReportMachine{}, Parts: []dto.ProductionReportPart{}, Shifts: []dto.ProductionReportShift{}}
	for hour := range report.Hours {
		report.Hours[hour].Hour = hour
	}
	planned, err := reportService.plannedQuantities(ctx, machines, reportRequest, report.From, report.To)
	if err != nil {
		return dto.ProductionReportResponse{}, err
	}

	total, days := cycleTally{}, []cycleTally{}
	for day := from; day.Before(to) && day.Before(now); day = day.AddDate(0, 0, 1) {
		days = append(days, cycleTally{})
	}
	parts, partOrder := map[string]*partTally{}, []string{}
	shifts, shiftOrder := map[string]*shiftTally{}, []string{}
	programs := map[string]bool{}
	for _, data := range machines {
		machineTally := cycleTally{}
		counted := pickShifts(data.shifts, reportRequest.ShiftIDs, false)
		for index := range days {
			day := from.AddDate(0, 0, index)
			date := day.Format(shiftDateLayout)
			windows := dayWindows(day, counted, false, now)
			addPrograms(programs, cyclesIn(data.cycles, windows, ""))
			if quantity, found := planned[data.machine.ID][date]; found {
				machineTally.addPlanned(quantity)
				days[index].addPlanned(quantity)
				total.addPlanned(quantity)
			}
			for _, cycle := range cyclesIn(data.cycles, windows, reportRequest.Program) {
				machineTally.add(cycle)
				days[index].add(cycle)
				total.add(cycle)
				addHour(report.Hours, cycle, day.Location())
				partOrder = addPartCycle(parts, partOrder, data.machine.ID, cycle)
				shiftOrder = addShiftCycle(shifts, shiftOrder, cycle)
			}
		}
		report.Machines = append(report.Machines, dto.ProductionReportMachine{
			ReportMachine: dto.NewReportMachine(data.machine), ReportCycleCounts: machineTally.counts()})
	}

	report.Summary = total.counts()
	for index, day := range days {
		report.Days = append(report.Days, dto.ProductionReportDay{
			Date: from.AddDate(0, 0, index).Format(shiftDateLayout), ReportCycleCounts: day.counts()})
	}
	for _, key := range partOrder {
		report.Parts = append(report.Parts, parts[key].row())
	}
	for _, key := range shiftOrder {
		report.Shifts = append(report.Shifts, dto.ProductionReportShift{
			ShiftID: shifts[key].shiftID, ShiftName: shifts[key].shiftName, ReportCycleCounts: shifts[key].tally.counts()})
	}
	report.Programs = sortedKeys(programs)
	return report, nil
}

// loadMachines returns the report's machines with their periods, cycles and customer shifts: the
// machines named (each one actor may read, else "Machine not found"; with a customer only that
// customer's), else every active machine actor may read (of the customer, for the superadmin).
func (reportService *ReportService) loadMachines(ctx context.Context, actor model.AuthUser, reportRequest dto.ReportRequest, from, to time.Time) ([]reportMachine, error) {
	machines, err := reportService.reportMachines(ctx, actor, reportRequest)
	if err != nil {
		return nil, err
	}
	dashboardService := reportService.dashboardService
	shiftsByCustomer := map[int64][]model.Shift{}
	loaded := make([]reportMachine, 0, len(machines))
	for _, machine := range machines {
		// A shift past midnight runs into the day after To
		periods, err := dashboardService.periodsBetween(ctx, machine.ID, from, to.Add(dayDuration))
		if err != nil {
			return nil, err
		}
		cycles, err := dashboardService.cycleService.cycleRepository.FindAll(ctx, machine.ID, from, to.Add(dayDuration))
		if err != nil {
			return nil, err
		}
		shifts, err := reportService.customerShifts(ctx, shiftsByCustomer, machine)
		if err != nil {
			return nil, err
		}
		loaded = append(loaded, reportMachine{machine: machine, periods: periods, cycles: cycles, shifts: shifts})
	}
	return loaded, nil
}

// reportMachines returns the machines the report covers (see loadMachines).
func (reportService *ReportService) reportMachines(ctx context.Context, actor model.AuthUser, reportRequest dto.ReportRequest) ([]model.Machine, error) {
	if len(reportRequest.MachineIDs) > 0 {
		named, err := reportService.dashboardService.machinesFor(ctx, actor, reportRequest.MachineIDs)
		if err != nil {
			return nil, err
		}
		return slices.DeleteFunc(named, func(machine model.Machine) bool {
			return reportRequest.CustomerID != nil && (machine.UserID == nil || *machine.UserID != *reportRequest.CustomerID)
		}), nil
	}
	all, err := reportService.dashboardService.machineService.GetAll(ctx, actor, reportRequest.CustomerID)
	if err != nil {
		return nil, err
	}
	return slices.DeleteFunc(all, func(machine model.Machine) bool {
		return machine.Status != dto.MachineStatusActive
	}), nil
}

// customerShifts returns every shift of machine's customer, read once per customer.
func (reportService *ReportService) customerShifts(ctx context.Context, shiftsByCustomer map[int64][]model.Shift, machine model.Machine) ([]model.Shift, error) {
	if machine.UserID == nil {
		return nil, nil
	}
	if shifts, found := shiftsByCustomer[*machine.UserID]; found {
		return shifts, nil
	}
	shifts, err := reportService.dashboardService.shiftRepository.FindAll(ctx, machine.UserID)
	if err != nil {
		return nil, err
	}
	shiftsByCustomer[*machine.UserID] = shifts
	return shifts, nil
}

// machineReasonSpans returns the reasons given on the machines' periods in from … to (and the
// day after, for a shift past midnight).
func (reportService *ReportService) machineReasonSpans(ctx context.Context, machines []reportMachine, from, to time.Time) ([]model.ReasonSpan, error) {
	if len(machines) == 0 {
		return nil, nil
	}
	return reportService.reasonRepository.FindSpansBetween(ctx, reportMachineIDs(machines), from, to.Add(dayDuration))
}

// plannedQuantities returns the quantity the active schedules plan per machine and day
// (YYYY-MM-DD) in the shifts picked (none = every job).
func (reportService *ReportService) plannedQuantities(ctx context.Context, machines []reportMachine, reportRequest dto.ReportRequest, fromDay, toDay string) (map[int64]map[string]int, error) {
	planned := map[int64]map[string]int{}
	if len(machines) == 0 {
		return planned, nil
	}
	quantities, err := reportService.dashboardService.scheduleRepository.SumMachineDayQuantities(ctx,
		reportMachineIDs(machines), fromDay, toDay, reportRequest.ShiftIDs)
	if err != nil {
		return nil, err
	}
	for _, quantity := range quantities {
		if planned[quantity.MachineID] == nil {
			planned[quantity.MachineID] = map[string]int{}
		}
		planned[quantity.MachineID][quantity.ScheduleDate] += quantity.Quantity
	}
	return planned, nil
}

func reportMachineIDs(machines []reportMachine) []int64 {
	ids := make([]int64, 0, len(machines))
	for _, data := range machines {
		ids = append(ids, data.machine.ID)
	}
	return ids
}

// pickShifts returns the shifts a report counts, with the shiftsFor rules: the ones picked
// (other customers' ids match none), every active shift when none is picked and withSchedule,
// else none (the whole day).
func pickShifts(shifts []model.Shift, shiftIDs []int64, withSchedule bool) []model.Shift {
	if len(shiftIDs) == 0 && !withSchedule {
		return nil
	}
	picked := []model.Shift{}
	for _, shift := range shifts {
		if len(shiftIDs) > 0 && !slices.Contains(shiftIDs, shift.ID) {
			continue
		}
		if len(shiftIDs) == 0 && shift.Status != "active" {
			continue
		}
		picked = append(picked, shift)
	}
	return picked
}

func addPrograms(programs map[string]bool, cycles []model.MachineCycle) {
	for _, cycle := range cycles {
		if cycle.ProgramName != "" {
			programs[cycle.ProgramName] = true
		}
	}
}

func addOEEDay(daySums map[string]*oeeSum, date string, value machineOEE) {
	if daySums[date] == nil {
		daySums[date] = &oeeSum{}
	}
	daySums[date].add(value)
}

// reportOEE returns sum as a report figure (sum has planned time).
func reportOEE(sum oeeSum) dto.ReportOEE {
	return dto.NewReportOEE(sum.row(""), sum.plannedSec, sum.runSec, sum.completed, sum.closed)
}

// downtimeTally adds up the downtime report while the machines and days are walked: mode seconds,
// the downtime periods (each counted once, clipped to the windows) and every machine's windows,
// which the reasons are clipped to afterwards.
type downtimeTally struct {
	summary        dto.DowntimeReportSummary
	modeSeconds    map[int]float64
	modeNames      map[int]string
	stops          map[int64]*dto.ReportStop
	counted        map[int64]bool
	windows        map[int64][]timeWindow
	downtimeReason map[int64]*reasonTally
	idleReason     map[int64]*reasonTally
	periodReasons  map[int64][]string
}

// reasonTally adds up one master reason.
type reasonTally struct {
	row      dto.ReportReason
	seconds  float64
	machines map[int64]bool
}

func newDowntimeTally() *downtimeTally {
	return &downtimeTally{modeSeconds: map[int]float64{}, modeNames: map[int]string{}, stops: map[int64]*dto.ReportStop{},
		counted: map[int64]bool{}, windows: map[int64][]timeWindow{}, downtimeReason: map[int64]*reasonTally{},
		idleReason: map[int64]*reasonTally{}, periodReasons: map[int64][]string{}}
}

// addDay adds one machine's day (its windows) to the day row, the machine row and the totals.
// Time inside the windows without a mode period counts as offline.
func (tally *downtimeTally) addDay(day *dto.ReportTimeDay, machineRow *dto.DowntimeReportMachine, data reportMachine, windows []timeWindow, now time.Time) {
	tally.windows[data.machine.ID] = append(tally.windows[data.machine.ID], windows...)
	dayCounted := map[int64]bool{}
	for _, window := range windows {
		span := window.To.Sub(window.From).Seconds()
		recorded := 0.0
		tally.summary.SpanSec += int64(span)
		for _, period := range data.periods {
			overlap := overlapSeconds(period, window, now)
			if overlap <= 0 {
				continue
			}
			recorded += overlap
			tally.modeSeconds[period.ModeID] += overlap
			tally.modeNames[period.ModeID] = period.ModeName
			group := modeGroup(period.ModeID)
			addGroupSeconds(day, machineRow, group, overlap)
			switch period.ModeID {
			case model.ModeDowntime:
				tally.summary.DowntimeModeSec += int64(overlap)
			case model.ModeIdle:
				tally.summary.IdleModeSec += int64(overlap)
			}
			if group != dto.ModeGroupDowntime {
				continue
			}
			if !dayCounted[period.ID] {
				dayCounted[period.ID] = true
				day.DowntimeCount++
			}
			if !tally.counted[period.ID] {
				tally.counted[period.ID] = true
				machineRow.DowntimeCount++
			}
			tally.addStop(data.machine, period, window, overlap, now)
		}
		addGroupSeconds(day, machineRow, dto.ModeGroupOffline, max(0, span-recorded))
	}
}

// addStop adds overlap seconds of downtime period to its stop, clipped to window.
func (tally *downtimeTally) addStop(machine model.Machine, period model.MachineModePeriod, window timeWindow, overlap float64, now time.Time) {
	start, end := periodSpan(period, now)
	start, end = maxTime(start, window.From), minTime(end, window.To)
	stop := tally.stops[period.ID]
	if stop == nil {
		stop = &dto.ReportStop{ReportMachine: dto.NewReportMachine(machine), PeriodID: period.ID, ModeID: period.ModeID,
			ModeName: period.ModeName, StartedAt: start, Reasons: []string{}}
		tally.stops[period.ID] = stop
	}
	stop.StartedAt = minTime(stop.StartedAt, start)
	// The open period stays open (no end) while it runs into now
	if period.EndedAt != nil || end.Before(now) {
		if stop.EndedAt == nil || end.After(*stop.EndedAt) {
			stop.EndedAt = &end
		}
	}
	stop.DurationSec += int64(overlap)
}

// addGroupSeconds adds seconds of mode group to the day and machine rows.
func addGroupSeconds(day *dto.ReportTimeDay, machineRow *dto.DowntimeReportMachine, group string, seconds float64) {
	whole := int64(seconds)
	switch group {
	case dto.ModeGroupProduction:
		day.ProductionSec += whole
		machineRow.ProductionSec += whole
	case dto.ModeGroupHold:
		day.HoldSec += whole
		machineRow.HoldSec += whole
	case dto.ModeGroupIdle:
		day.IdleSec += whole
		machineRow.IdleSec += whole
	case dto.ModeGroupDowntime:
		day.DowntimeSec += whole
		machineRow.DowntimeSec += whole
	default:
		day.OfflineSec += whole
		machineRow.OfflineSec += whole
	}
}

// addReasons clips each reason to its machine's windows and adds it to its master reason, its
// machine row and the stop it explains.
func (tally *downtimeTally) addReasons(spans []model.ReasonSpan, machineRows []dto.DowntimeReportMachine) {
	rowIndex := map[int64]int{}
	for index, row := range machineRows {
		rowIndex[row.MachineID] = index
	}
	for _, span := range spans {
		seconds := 0.0
		for _, window := range tally.windows[span.MachineID] {
			start, end := maxTime(span.StartedAt, window.From), minTime(span.EndedAt, window.To)
			if end.After(start) {
				seconds += end.Sub(start).Seconds()
			}
		}
		if seconds <= 0 {
			continue
		}
		reasons := tally.idleReason
		if span.ReasonType == model.ReasonTypeDowntime {
			reasons = tally.downtimeReason
			tally.summary.DowntimeReasonSec += int64(seconds)
			if index, found := rowIndex[span.MachineID]; found {
				machineRows[index].DowntimeReasonSec += int64(seconds)
			}
		} else {
			tally.summary.IdleReasonSec += int64(seconds)
		}
		reason := reasons[span.ReasonID]
		if reason == nil {
			reasonID := span.ReasonID
			reason = &reasonTally{row: dto.ReportReason{ReasonID: &reasonID, ReasonCode: span.ReasonCode, Reason: span.Reason},
				machines: map[int64]bool{}}
			reasons[span.ReasonID] = reason
		}
		reason.seconds += seconds
		reason.row.Count++
		reason.machines[span.MachineID] = true
		if !slices.Contains(tally.periodReasons[span.PeriodID], span.Reason) {
			tally.periodReasons[span.PeriodID] = append(tally.periodReasons[span.PeriodID], span.Reason)
		}
	}
}

// fill writes the totals into report: summary, modes, reasons (most time first, then the time
// without a reason) and the longest stops.
func (tally *downtimeTally) fill(report *dto.DowntimeReportResponse) {
	summary := tally.summary
	for _, day := range report.Days {
		summary.ProductionSec += day.ProductionSec
		summary.HoldSec += day.HoldSec
		summary.IdleSec += day.IdleSec
		summary.DowntimeSec += day.DowntimeSec
		summary.OfflineSec += day.OfflineSec
	}
	stops := slices.Collect(maps.Values(tally.stops))
	summary.DowntimeCount = len(stops)
	if len(stops) > 0 {
		summary.AverageDowntimeSec = summary.DowntimeSec / int64(len(stops))
	}
	slices.SortFunc(stops, func(first, second *dto.ReportStop) int {
		return cmp.Or(cmp.Compare(second.DurationSec, first.DurationSec), cmp.Compare(first.PeriodID, second.PeriodID))
	})
	for index, stop := range stops {
		if index == 0 {
			summary.LongestDowntimeSec = stop.DurationSec
		}
		if index == dto.ReportTopStops {
			break
		}
		if reasons := tally.periodReasons[stop.PeriodID]; reasons != nil {
			stop.Reasons = reasons
		}
		report.LongestStops = append(report.LongestStops, *stop)
	}
	report.Summary = summary

	for _, modeID := range slices.Sorted(maps.Keys(tally.modeSeconds)) {
		if seconds := int64(tally.modeSeconds[modeID]); seconds > 0 {
			report.Modes = append(report.Modes, dto.ReportModeTime{ModeID: modeID, ModeName: tally.modeNames[modeID], DurationSec: seconds})
		}
	}
	report.DowntimeReasons = reasonRows(tally.downtimeReason, summary.DowntimeModeSec-summary.DowntimeReasonSec)
	report.IdleReasons = reasonRows(tally.idleReason, summary.IdleModeSec-summary.IdleReasonSec)
}

// reasonRows returns the reasons, most time first, then unexplainedSec (when there is any) as
// the time without a reason.
func reasonRows(reasons map[int64]*reasonTally, unexplainedSec int64) []dto.ReportReason {
	rows := make([]dto.ReportReason, 0, len(reasons)+1)
	for _, reason := range reasons {
		row := reason.row
		row.DurationSec = int64(reason.seconds)
		row.MachineCount = len(reason.machines)
		rows = append(rows, row)
	}
	slices.SortFunc(rows, func(first, second dto.ReportReason) int {
		return cmp.Or(cmp.Compare(second.DurationSec, first.DurationSec), cmp.Compare(first.Reason, second.Reason))
	})
	if unexplainedSec > 0 {
		rows = append(rows, dto.ReportReason{Reason: reportNoReason, DurationSec: unexplainedSec})
	}
	return rows
}

// cycleTally counts cycles one at a time, so groups of any size add up without keeping the cycles.
type cycleTally struct {
	summary      dto.MachineCycleSummary
	completedSec int
	planned      *int
}

func (tally *cycleTally) add(cycle model.MachineCycle) {
	tally.summary.CycleCount++
	switch cycle.Status {
	case model.CycleCompleted:
		tally.summary.CompletedCount++
		tally.completedSec += cycle.DurationSec
	case model.CycleUnfinished:
		tally.summary.UnfinishedCount++
	default:
		tally.summary.RunningCount++
	}
	tally.summary.PartsMade += cycle.PartsMade
	tally.summary.ProductionSec += cycle.ProductionSec
}

func (tally *cycleTally) addPlanned(quantity int) {
	if tally.planned == nil {
		tally.planned = new(int)
	}
	*tally.planned += quantity
}

func (tally cycleTally) counts() dto.ReportCycleCounts {
	summary := tally.summary
	if summary.CompletedCount > 0 {
		summary.AverageCycleSec = tally.completedSec / summary.CompletedCount
	}
	return dto.NewReportCycleCounts(summary, tally.planned)
}

// partTally counts the cycles of one part process, or of one program for cycles without a part.
type partTally struct {
	partID           *int64
	partName         string
	processName      string
	programName      string
	standardCycleSec *int
	machines         map[int64]bool
	tally            cycleTally
}

func (part *partTally) row() dto.ProductionReportPart {
	return dto.ProductionReportPart{PartID: part.partID, PartName: part.partName, ProcessName: part.processName,
		ProgramName: part.programName, StandardCycleSec: part.standardCycleSec, MachineCount: len(part.machines),
		ReportCycleCounts: part.tally.counts()}
}

// addPartCycle adds cycle to its part process (or program) and returns the order the groups were
// first seen in.
func addPartCycle(parts map[string]*partTally, order []string, machineID int64, cycle model.MachineCycle) []string {
	key := "program:" + cycle.ProgramName
	if cycle.PartID != nil {
		key = fmt.Sprintf("part:%d:%s", *cycle.PartID, cycle.ProcessName)
	}
	part := parts[key]
	if part == nil {
		part = &partTally{partID: cycle.PartID, partName: cycle.PartName, processName: cycle.ProcessName,
			programName: cycle.ProgramName, standardCycleSec: cycle.StandardCycleSec, machines: map[int64]bool{}}
		parts[key] = part
		order = append(order, key)
	}
	part.machines[machineID] = true
	part.tally.add(cycle)
	return order
}

// shiftTally counts the cycles of one shift.
type shiftTally struct {
	shiftID   *int64
	shiftName string
	tally     cycleTally
}

// addShiftCycle adds cycle to the shift it was matched to and returns the order the shifts were
// first seen in.
func addShiftCycle(shifts map[string]*shiftTally, order []string, cycle model.MachineCycle) []string {
	key, name := "none", reportNoShift
	if cycle.ShiftID != nil {
		key, name = fmt.Sprintf("%d", *cycle.ShiftID), cycle.ShiftName
	}
	shift := shifts[key]
	if shift == nil {
		shift = &shiftTally{shiftID: cycle.ShiftID, shiftName: name}
		shifts[key] = shift
		order = append(order, key)
	}
	shift.tally.add(cycle)
	return order
}

// addHour adds a completed cycle's parts to the hour of the day it ended in.
func addHour(hours []dto.ProductionReportHour, cycle model.MachineCycle, location *time.Location) {
	if cycle.Status != model.CycleCompleted || cycle.EndedAt == nil {
		return
	}
	hour := cycle.EndedAt.In(location).Hour()
	hours[hour].CompletedCount++
	hours[hour].PartsMade += cycle.PartsMade
}
