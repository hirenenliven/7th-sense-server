package handler

import (
	"net/http"
	"strings"

	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/response"
	"7th-sense-server/internal/service"
)

// ReportHandler serves the Reports pages (/reports/oee, /reports/downtime, /reports/production).
// Every logged-in user reads the machines they may access; the superadmin may narrow to a customer.
type ReportHandler struct {
	service *service.ReportService
}

// NewReportHandler creates a ReportHandler that uses reportService.
func NewReportHandler(reportService *service.ReportService) *ReportHandler {
	return &ReportHandler{service: reportService}
}

// GetOEEReport handles GET /api/v1/reports/oee?userId=&machineIds=1,2&from=&to=&shiftIds=&program=&schedule=with:
// availability, performance, quality and OEE of the machines together, per day, per machine and per shift.
//
// @Summary      Get OEE report
// @Description  GetOEEReport handles GET /api/v1/reports/oee?userId=&machineIds=1,2&from=&to=&shiftIds=&program=&schedule=with: availability, performance, quality and OEE of the machines together (weighted by their planned / run time and closed cycles, the /productivity/oee rules), per day, per machine and per shift (the shifts picked, else every active shift of the machines' customers). No machineIds = every active machine the user may read (of userId's customer for the superadmin).
// @Description
// @Description  Used by pages: OEE Report
// @Tags         Reports
// @ID           getOeeReport
// @Produce      json
// @Security     cookieAuth
// @Param        userId query int false "Customer id (superadmin; others only their own company)"
// @Param        machineIds query string false "Machine ids, comma separated (none = every active machine)"
// @Param        from query string false "First day YYYY-MM-DD (default to)"
// @Param        to query string false "Last day YYYY-MM-DD (default today); at most 31 days"
// @Param        shiftIds query string false "Shift ids, comma separated (none = whole day)"
// @Param        program query string false "Program name (empty = all)"
// @Param        schedule query string false "with = only the scheduled shift time"
// @Success      200 {object} response.Envelope{data=dto.OEEReportResponse}
// @Failure      400 {object} response.Envelope "Validation error"
// @Failure      401 {object} response.Envelope "Not logged in"
// @Failure      403 {object} response.Envelope "Another company"
// @Failure      404 {object} response.Envelope "Machine not found"
// @Failure      500 {object} response.Envelope "Server error"
// @Router       /v1/reports/oee [get]
func (reportHandler *ReportHandler) GetOEEReport(writer http.ResponseWriter, request *http.Request) {
	actor, reportRequest, err := readReportRequest(request)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}

	report, err := reportHandler.service.GetOEEReport(request.Context(), actor, reportRequest)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}
	response.SendResponse(writer, request, response.Success, report)
}

// GetDowntimeReport handles GET /api/v1/reports/downtime?userId=&machineIds=1,2&from=&to=&shiftIds=:
// time per mode group and mode, downtime periods, downtime / idle reasons and the longest stops.
//
// @Summary      Get downtime report
// @Description  GetDowntimeReport handles GET /api/v1/reports/downtime?userId=&machineIds=1,2&from=&to=&shiftIds=: the time of the machines per mode group (production, hold, idle, downtime, offline = also unrecorded time) per day and per machine, per mode, the downtime periods (count, average, longest), the downtime and idle reasons users gave (with the Downtime / Idle mode time left without a reason) and the 10 longest downtime periods, over the days (or the shifts picked) up to now. No machineIds = every active machine the user may read (of userId's customer for the superadmin).
// @Description
// @Description  Used by pages: Downtime Report
// @Tags         Reports
// @ID           getDowntimeReport
// @Produce      json
// @Security     cookieAuth
// @Param        userId query int false "Customer id (superadmin; others only their own company)"
// @Param        machineIds query string false "Machine ids, comma separated (none = every active machine)"
// @Param        from query string false "First day YYYY-MM-DD (default to)"
// @Param        to query string false "Last day YYYY-MM-DD (default today); at most 31 days"
// @Param        shiftIds query string false "Shift ids, comma separated (none = whole day)"
// @Success      200 {object} response.Envelope{data=dto.DowntimeReportResponse}
// @Failure      400 {object} response.Envelope "Validation error"
// @Failure      401 {object} response.Envelope "Not logged in"
// @Failure      403 {object} response.Envelope "Another company"
// @Failure      404 {object} response.Envelope "Machine not found"
// @Failure      500 {object} response.Envelope "Server error"
// @Router       /v1/reports/downtime [get]
func (reportHandler *ReportHandler) GetDowntimeReport(writer http.ResponseWriter, request *http.Request) {
	actor, reportRequest, err := readReportRequest(request)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}

	report, err := reportHandler.service.GetDowntimeReport(request.Context(), actor, reportRequest)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}
	response.SendResponse(writer, request, response.Success, report)
}

// GetProductionReport handles GET /api/v1/reports/production?userId=&machineIds=1,2&from=&to=&shiftIds=&program=:
// cycles, parts and planned quantity per day, hour, machine, part process and shift.
//
// @Summary      Get production report
// @Description  GetProductionReport handles GET /api/v1/reports/production?userId=&machineIds=1,2&from=&to=&shiftIds=&program=: the cycles (started in the days or shifts picked; completed, unfinished, running), parts counted (ProgramPartCount) and average cycle time of the machines together, per day (with the quantity the active production schedules plan), per hour of the day (completed cycles by end hour), per machine, per part process (cycles without a part per program) and per shift the cycle was matched to. No machineIds = every active machine the user may read (of userId's customer for the superadmin).
// @Description
// @Description  Used by pages: Production Report
// @Tags         Reports
// @ID           getProductionReport
// @Produce      json
// @Security     cookieAuth
// @Param        userId query int false "Customer id (superadmin; others only their own company)"
// @Param        machineIds query string false "Machine ids, comma separated (none = every active machine)"
// @Param        from query string false "First day YYYY-MM-DD (default to)"
// @Param        to query string false "Last day YYYY-MM-DD (default today); at most 31 days"
// @Param        shiftIds query string false "Shift ids, comma separated (none = whole day)"
// @Param        program query string false "Program name (empty = all)"
// @Success      200 {object} response.Envelope{data=dto.ProductionReportResponse}
// @Failure      400 {object} response.Envelope "Validation error"
// @Failure      401 {object} response.Envelope "Not logged in"
// @Failure      403 {object} response.Envelope "Another company"
// @Failure      404 {object} response.Envelope "Machine not found"
// @Failure      500 {object} response.Envelope "Server error"
// @Router       /v1/reports/production [get]
func (reportHandler *ReportHandler) GetProductionReport(writer http.ResponseWriter, request *http.Request) {
	actor, reportRequest, err := readReportRequest(request)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}

	report, err := reportHandler.service.GetProductionReport(request.Context(), actor, reportRequest)
	if err != nil {
		response.SendResponse(writer, request, err, nil)
		return
	}
	response.SendResponse(writer, request, response.Success, report)
}

// readReportRequest returns the current user and the validated report query: userId, machineIds,
// from / to (or date for one day), shiftIds, program and schedule.
func readReportRequest(request *http.Request) (model.AuthUser, dto.ReportRequest, error) {
	actor, err := currentUser(request)
	if err != nil {
		return model.AuthUser{}, dto.ReportRequest{}, err
	}
	query := request.URL.Query()
	customerID, err := queryID(request, "userId")
	if err != nil {
		return model.AuthUser{}, dto.ReportRequest{}, err
	}
	machineIDs, err := queryIDList(query.Get("machineIds"), "machineIds")
	if err != nil {
		return model.AuthUser{}, dto.ReportRequest{}, err
	}
	shiftIDs, err := queryIDList(query.Get("shiftIds"), "shiftIds")
	if err != nil {
		return model.AuthUser{}, dto.ReportRequest{}, err
	}

	reportRequest := dto.ReportRequest{
		CustomerID: customerID, MachineIDs: machineIDs, From: query.Get("from"), To: query.Get("to"),
		ShiftIDs: shiftIDs, Program: strings.TrimSpace(query.Get("program")), WithSchedule: query.Get("schedule") == "with",
	}
	if date := query.Get("date"); date != "" {
		reportRequest.From, reportRequest.To = date, date
	}
	if err := reportRequest.Validate(); err != nil {
		return model.AuthUser{}, dto.ReportRequest{}, err
	}
	return actor, reportRequest, nil
}
