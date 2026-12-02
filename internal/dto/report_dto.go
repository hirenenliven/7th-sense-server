package dto

import (
	"fmt"
	"net/http"
	"time"

	"7th-sense-server/internal/model"
	"7th-sense-server/internal/response"
)

// ReportMaxDays is the longest date range a report covers at once (the same as the charts).
const ReportMaxDays = MachineCycleMaxDays

// ReportMaxMachines is the most machines a report request may name.
const ReportMaxMachines = 500

// ReportTopStops is how many of the longest downtime periods GET /reports/downtime lists.
const ReportTopStops = 10

// ReportRequest is the query of the Reports pages (GET /reports/oee | downtime | production):
// the customer (superadmin; nil = every machine the user may read), the machines (none = every
// active machine of that scope), the days From … To (YYYY-MM-DD, both included; empty To = today,
// empty From = To), the shifts (none = the whole day), the program (empty = every program) and,
// for OEE, whether planned time is the customer's scheduled shift time only.
type ReportRequest struct {
	CustomerID   *int64
	MachineIDs   []int64
	From         string
	To           string
	ShiftIDs     []int64
	Program      string
	WithSchedule bool
}

// Validate checks the dates (From not after To, at most ReportMaxDays days) and the number of
// machines.
func (reportRequest *ReportRequest) Validate() error {
	if len(reportRequest.MachineIDs) > ReportMaxMachines {
		return response.NewError(http.StatusBadRequest, fmt.Sprintf("Please select at most %d machines", ReportMaxMachines))
	}
	if reportRequest.To != "" && !validDate(reportRequest.To) {
		return response.NewError(http.StatusBadRequest, "Please enter valid to date")
	}
	if reportRequest.From != "" && !validDate(reportRequest.From) {
		return response.NewError(http.StatusBadRequest, "Please enter valid from date")
	}
	from, to := reportRequest.Range(time.Now())
	if !from.Before(to) {
		return response.NewError(http.StatusBadRequest, "From date must not be after to date")
	}
	if to.Sub(from) > ReportMaxDays*24*time.Hour {
		return response.NewError(http.StatusBadRequest, fmt.Sprintf("Please select at most %d days", ReportMaxDays))
	}
	return nil
}

// Range returns the start of the From day and the start of the day after To (server time zone).
func (reportRequest *ReportRequest) Range(now time.Time) (from, to time.Time) {
	listRequest := MachineCycleListRequest{From: reportRequest.From, To: reportRequest.To}
	return listRequest.Range(now)
}

// ReportMachine names the machine a report row is about.
type ReportMachine struct {
	MachineID    int64  `json:"machineId"`
	MachineName  string `json:"machineName"`
	CustomerName string `json:"customerName"`
}

// NewReportMachine returns the names of machine.
func NewReportMachine(machine model.Machine) ReportMachine {
	return ReportMachine{MachineID: machine.ID, MachineName: machine.Name, CustomerName: machine.CustomerName}
}

// ReportOEE is an OEE figure over some machines and days, with the seconds and cycles it is
// worked out from (percent; Performance, Quality and OEE are nil when no cycle closed).
type ReportOEE struct {
	Availability   float64  `json:"availability"`
	Performance    *float64 `json:"performance"`
	Quality        *float64 `json:"quality"`
	OEE            *float64 `json:"oee"`
	PlannedSec     int64    `json:"plannedSec"`
	RunSec         int64    `json:"runSec"`
	CompletedCount int      `json:"completedCount"`
	ClosedCount    int      `json:"closedCount"`
}

// NewReportOEE returns the OEE figure of row with its planned / run seconds and cycle counts.
func NewReportOEE(row OEERow, plannedSec, runSec float64, completed, closed int) ReportOEE {
	return ReportOEE{
		Availability: row.Availability, Performance: row.Performance, Quality: row.Quality, OEE: row.OEE,
		PlannedSec: int64(plannedSec), RunSec: int64(runSec), CompletedCount: completed, ClosedCount: closed,
	}
}

// ReportOEEDay is one day of the OEE report.
type ReportOEEDay struct {
	Date string `json:"date"`
	ReportOEE
}

// ReportOEEMachine is one machine's OEE over the report's days.
type ReportOEEMachine struct {
	ReportMachine
	ReportOEE
}

// ReportOEEShift is one shift's OEE over the report's days and machines.
type ReportOEEShift struct {
	ShiftID      int64  `json:"shiftId"`
	ShiftName    string `json:"shiftName"`
	CustomerName string `json:"customerName"`
	ReportOEE
}

// OEEReportResponse is the response of GET /reports/oee: the machines together (Summary, nil when
// no planned time), per day, per machine, per shift of the machines' customers (only shifts with
// planned time) and the programs run (for the program filter).
type OEEReportResponse struct {
	From         string             `json:"from"`
	To           string             `json:"to"`
	ServerTime   time.Time          `json:"serverTime"`
	MachineCount int                `json:"machineCount"`
	Summary      *ReportOEE         `json:"summary"`
	Days         []ReportOEEDay     `json:"days"`
	Machines     []ReportOEEMachine `json:"machines"`
	Shifts       []ReportOEEShift   `json:"shifts"`
	Programs     []string           `json:"programs"`
}

// ReportModeTime is the time spent in one machine mode (seconds).
type ReportModeTime struct {
	ModeID      int    `json:"modeId"`
	ModeName    string `json:"modeName"`
	DurationSec int64  `json:"durationSec"`
}

// ReportTimeDay is one day of the downtime report: seconds per mode group; Offline includes
// time without a recorded mode.
type ReportTimeDay struct {
	Date          string `json:"date"`
	ProductionSec int64  `json:"productionSec"`
	HoldSec       int64  `json:"holdSec"`
	IdleSec       int64  `json:"idleSec"`
	DowntimeSec   int64  `json:"downtimeSec"`
	OfflineSec    int64  `json:"offlineSec"`
	DowntimeCount int    `json:"downtimeCount"`
}

// DowntimeReportSummary adds up the downtime report: seconds per mode group over SpanSec (the
// time counted: days or shifts, up to now, for every machine), the downtime periods (count,
// average, longest) and how much Downtime / Idle mode time has a reason.
type DowntimeReportSummary struct {
	SpanSec            int64 `json:"spanSec"`
	ProductionSec      int64 `json:"productionSec"`
	HoldSec            int64 `json:"holdSec"`
	IdleSec            int64 `json:"idleSec"`
	DowntimeSec        int64 `json:"downtimeSec"`
	OfflineSec         int64 `json:"offlineSec"`
	DowntimeCount      int   `json:"downtimeCount"`
	AverageDowntimeSec int64 `json:"averageDowntimeSec"`
	LongestDowntimeSec int64 `json:"longestDowntimeSec"`
	DowntimeModeSec    int64 `json:"downtimeModeSec"`
	DowntimeReasonSec  int64 `json:"downtimeReasonSec"`
	IdleModeSec        int64 `json:"idleModeSec"`
	IdleReasonSec      int64 `json:"idleReasonSec"`
}

// DowntimeReportMachine is one machine's time per mode group and downtime periods.
type DowntimeReportMachine struct {
	ReportMachine
	ProductionSec     int64 `json:"productionSec"`
	HoldSec           int64 `json:"holdSec"`
	IdleSec           int64 `json:"idleSec"`
	DowntimeSec       int64 `json:"downtimeSec"`
	OfflineSec        int64 `json:"offlineSec"`
	DowntimeCount     int   `json:"downtimeCount"`
	DowntimeReasonSec int64 `json:"downtimeReasonSec"`
}

// ReportReason is the time one downtime / idle reason covers in the report. ReasonID nil is the
// Downtime / Idle mode time nobody gave a reason for.
type ReportReason struct {
	ReasonID     *int64 `json:"reasonId"`
	ReasonCode   string `json:"reasonCode"`
	Reason       string `json:"reason"`
	DurationSec  int64  `json:"durationSec"`
	Count        int    `json:"count"`
	MachineCount int    `json:"machineCount"`
}

// ReportStop is one of the longest downtime periods (clipped to the report's windows) with the
// reasons given for it.
type ReportStop struct {
	ReportMachine
	PeriodID    int64      `json:"periodId"`
	ModeID      int        `json:"modeId"`
	ModeName    string     `json:"modeName"`
	StartedAt   time.Time  `json:"startedAt"`
	EndedAt     *time.Time `json:"endedAt"`
	DurationSec int64      `json:"durationSec"`
	Reasons     []string   `json:"reasons"`
}

// DowntimeReportResponse is the response of GET /reports/downtime.
type DowntimeReportResponse struct {
	From            string                  `json:"from"`
	To              string                  `json:"to"`
	ServerTime      time.Time               `json:"serverTime"`
	MachineCount    int                     `json:"machineCount"`
	Summary         DowntimeReportSummary   `json:"summary"`
	Days            []ReportTimeDay         `json:"days"`
	Modes           []ReportModeTime        `json:"modes"`
	Machines        []DowntimeReportMachine `json:"machines"`
	DowntimeReasons []ReportReason          `json:"downtimeReasons"`
	IdleReasons     []ReportReason          `json:"idleReasons"`
	LongestStops    []ReportStop            `json:"longestStops"`
}

// ReportCycleCounts counts cycles and parts. AverageCycleSec is the mean length of the completed
// cycles; PlannedQuantity is nil when no job is scheduled for them.
type ReportCycleCounts struct {
	CycleCount      int  `json:"cycleCount"`
	CompletedCount  int  `json:"completedCount"`
	UnfinishedCount int  `json:"unfinishedCount"`
	RunningCount    int  `json:"runningCount"`
	PartsMade       int  `json:"partsMade"`
	ProductionSec   int  `json:"productionSec"`
	AverageCycleSec int  `json:"averageCycleSec"`
	PlannedQuantity *int `json:"plannedQuantity"`
}

// NewReportCycleCounts returns the counts of summary with plannedQuantity.
func NewReportCycleCounts(summary MachineCycleSummary, plannedQuantity *int) ReportCycleCounts {
	return ReportCycleCounts{
		CycleCount: summary.CycleCount, CompletedCount: summary.CompletedCount,
		UnfinishedCount: summary.UnfinishedCount, RunningCount: summary.RunningCount,
		PartsMade: summary.PartsMade, ProductionSec: summary.ProductionSec,
		AverageCycleSec: summary.AverageCycleSec, PlannedQuantity: plannedQuantity,
	}
}

// ProductionReportDay is one day of the production report.
type ProductionReportDay struct {
	Date string `json:"date"`
	ReportCycleCounts
}

// ProductionReportHour is the parts and completed cycles that ended in one hour of the day
// (0-23), over every day of the report.
type ProductionReportHour struct {
	Hour           int `json:"hour"`
	PartsMade      int `json:"partsMade"`
	CompletedCount int `json:"completedCount"`
}

// ProductionReportMachine is one machine's cycles and parts over the report's days.
type ProductionReportMachine struct {
	ReportMachine
	ReportCycleCounts
}

// ProductionReportPart is the cycles of one part process (or, for cycles not matched to a part,
// one program): StandardCycleSec is the process's standard cycle time (nil without one).
type ProductionReportPart struct {
	PartID           *int64 `json:"partId"`
	PartName         string `json:"partName"`
	ProcessName      string `json:"processName"`
	ProgramName      string `json:"programName"`
	StandardCycleSec *int   `json:"standardCycleSec"`
	MachineCount     int    `json:"machineCount"`
	ReportCycleCounts
}

// ProductionReportShift is the cycles of one shift (the shift the cycle was matched to when it
// started; ShiftID nil = no shift).
type ProductionReportShift struct {
	ShiftID   *int64 `json:"shiftId"`
	ShiftName string `json:"shiftName"`
	ReportCycleCounts
}

// ProductionReportResponse is the response of GET /reports/production.
type ProductionReportResponse struct {
	From         string                    `json:"from"`
	To           string                    `json:"to"`
	ServerTime   time.Time                 `json:"serverTime"`
	MachineCount int                       `json:"machineCount"`
	Summary      ReportCycleCounts         `json:"summary"`
	Days         []ProductionReportDay     `json:"days"`
	Hours        []ProductionReportHour    `json:"hours"`
	Machines     []ProductionReportMachine `json:"machines"`
	Parts        []ProductionReportPart    `json:"parts"`
	Shifts       []ProductionReportShift   `json:"shifts"`
	Programs     []string                  `json:"programs"`
}
