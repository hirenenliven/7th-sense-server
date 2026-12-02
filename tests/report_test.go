package tests

import (
	"context"
	"fmt"
	"net/http"
	"testing"
	"time"

	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/handler"
	"7th-sense-server/internal/repository"
	"7th-sense-server/internal/routes"
	"7th-sense-server/internal/service"
)

// newReportRouter builds the real router with the /reports handlers, acting as the superadmin
// test user.
func newReportRouter() http.Handler {
	machineService := newMachineService()
	telemetryService := service.NewMachineTelemetryService(testDBPool, repository.NewMachineTelemetryRepository(testDBPool))
	cycleService := service.NewMachineCycleService(repository.NewMachineCycleRepository(testDBPool), machineService)
	dashboardService := service.NewDashboardService(machineService, telemetryService, cycleService,
		repository.NewShiftRepository(testDBPool), repository.NewProductionScheduleRepository(testDBPool),
		repository.NewMachineHealthRepository(testDBPool))
	return routes.New(routes.Handlers{Report: handler.NewReportHandler(
		service.NewReportService(dashboardService, repository.NewMachineModeReasonRepository(testDBPool)))}, asTestUser)
}

// TestReports reads the OEE, Downtime and Production reports of the machine with the most recent
// mode periods over the last 7 days (read only), checks that their parts add up, and that bad
// queries answer 400.
func TestReports(t *testing.T) {
	var machineID int64
	err := testDBPool.QueryRow(context.Background(), `SELECT l.machine_id FROM machine_mode_log l
		JOIN machines m ON m.id = l.machine_id AND m.is_deleted = false
		ORDER BY l.started_at DESC LIMIT 1`).Scan(&machineID)
	if err != nil {
		t.Skipf("no machine with mode periods: %v", err)
	}
	router := newReportRouter()
	today := time.Now().Format("2006-01-02")
	weekAgo := time.Now().AddDate(0, 0, -6).Format("2006-01-02")
	query := fmt.Sprintf("?machineIds=%d&from=%s&to=%s", machineID, weekAgo, today)

	oeeResult := sendRequest(t, router, http.MethodGet, apiV1+"/reports/oee"+query, nil)
	if !oeeResult.Success {
		t.Fatalf("oee report: %s", oeeResult.Message)
	}
	var oee dto.OEEReportResponse
	mustDecode(t, oeeResult.Data, &oee)
	if oee.MachineCount != 1 || oee.From != weekAgo || oee.To != today {
		t.Errorf("oee report: %d machines, %s … %s", oee.MachineCount, oee.From, oee.To)
	}
	if oee.Summary != nil && (oee.Summary.Availability < 0 || oee.Summary.Availability > 100) {
		t.Errorf("oee report: availability %v out of range", oee.Summary.Availability)
	}

	downtimeResult := sendRequest(t, router, http.MethodGet, apiV1+"/reports/downtime"+query, nil)
	if !downtimeResult.Success {
		t.Fatalf("downtime report: %s", downtimeResult.Message)
	}
	var downtime dto.DowntimeReportResponse
	mustDecode(t, downtimeResult.Data, &downtime)
	if len(downtime.Days) != 7 {
		t.Errorf("downtime report: %d days, want 7", len(downtime.Days))
	}
	summary := downtime.Summary
	grouped := summary.ProductionSec + summary.HoldSec + summary.IdleSec + summary.DowntimeSec + summary.OfflineSec
	// Each period's seconds are cut to whole seconds per window, so the groups may fall short a little
	if grouped > summary.SpanSec || summary.SpanSec-grouped > int64(len(downtime.Days)*100) {
		t.Errorf("downtime report: groups add up to %d s, span %d s", grouped, summary.SpanSec)
	}
	if len(downtime.LongestStops) > dto.ReportTopStops {
		t.Errorf("downtime report: %d longest stops", len(downtime.LongestStops))
	}

	productionResult := sendRequest(t, router, http.MethodGet, apiV1+"/reports/production"+query, nil)
	if !productionResult.Success {
		t.Fatalf("production report: %s", productionResult.Message)
	}
	var production dto.ProductionReportResponse
	mustDecode(t, productionResult.Data, &production)
	counts := production.Summary
	if counts.CompletedCount+counts.UnfinishedCount+counts.RunningCount != counts.CycleCount {
		t.Errorf("production report: %+v do not add up", counts)
	}
	byDay := 0
	for _, day := range production.Days {
		byDay += day.CycleCount
	}
	if byDay != counts.CycleCount || len(production.Hours) != 24 {
		t.Errorf("production report: %d cycles by day, %d in total, %d hours", byDay, counts.CycleCount, len(production.Hours))
	}
	t.Logf("machine %d: oee %+v, downtime %+v, production %+v", machineID, oee.Summary, summary, counts)

	if result := sendRequest(t, router, http.MethodGet, apiV1+"/reports/production", nil); !result.Success {
		t.Errorf("production report of every machine today: %s", result.Message)
	}
	monthAgo := time.Now().AddDate(0, 0, -40).Format("2006-01-02")
	for _, bad := range []string{"?from=bad", "?from=" + today + "&to=" + weekAgo, "?from=" + monthAgo, "?machineIds=x", "?userId=x"} {
		if result := sendRequest(t, router, http.MethodGet, apiV1+"/reports/oee"+bad, nil); result.StatusCode != http.StatusBadRequest {
			t.Errorf("oee report %s: status %d, want 400", bad, result.StatusCode)
		}
	}
}
