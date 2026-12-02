package routes

import (
	"net/http"

	"7th-sense-server/internal/handler"
)

// Reports pages: /reports/oee, /reports/downtime and /reports/production. Everyone logged in reads
// the machines they may access (the superadmin may name a customer with ?userId=); read only.
func registerReportRoutes(router *http.ServeMux, prefix string, reportHandler *handler.ReportHandler) {
	router.HandleFunc("GET "+prefix+"/reports/oee", reportHandler.GetOEEReport)
	router.HandleFunc("GET "+prefix+"/reports/downtime", reportHandler.GetDowntimeReport)
	router.HandleFunc("GET "+prefix+"/reports/production", reportHandler.GetProductionReport)
}
