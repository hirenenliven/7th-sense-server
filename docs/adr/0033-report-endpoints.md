# 33. Report endpoints computed in Go with the dashboard rules

Date: 2026-12-02

## Status

Proposed.

## Context

The client's Operations › Reports menu (OEE Report, Downtime Report, Production Report) showed Coming Soon. The old PHP system had one report page per subject with machine, shift, date and program filters. The new reports cover several machines and up to 31 days, for the superadmin (every customer, or one) and for a customer's own users.

The same figures already exist on the dashboards. `DashboardService` works out planned time from days or shifts (`dayWindows`), OEE weighted by time and cycles (`machineDayOEE` + `oeeSum`), mode groups (`modeGroup`) and which window a cycle belongs to (`cyclesIn`). A report that counts differently would contradict Home or Productivity for the same machines and days.

## Decision

- Add three read-only endpoints, `GET /reports/oee`, `/reports/downtime` and `/reports/production`. They share one query (`dto.ReportRequest`: customer, machines, dates ≤ 31 days, shifts, program, schedule) and each returns everything its page draws in one response: summary, per day, per machine, per shift / part / reason.
- `service.ReportService` sits on top of `DashboardService` and reuses its rules and helpers. It loads each machine's mode periods and cycles once, then walks the days in Go. Grouped counts use running tallies (`cycleTally`, `downtimeTally`), so no list of cycles is kept.
- Only two new queries: reason spans for many machines (`MachineModeReasonRepository.FindSpansBetween`) and planned quantity per machine and day (`ProductionScheduleRepository.SumMachineDayQuantities`). No migration.
- Access works as on the Home dashboard. Without named machines, the report covers every active machine the user may read (`MachineService.GetAll`, with `userId` for the superadmin). Named machines are each checked with `MachineService.GetByID`.

## Alternatives considered

- **SQL aggregates (GROUP BY day / machine in PostgreSQL).** This would be faster for large fleets. But it would repeat the OEE, shift-window and planned-stop rules in SQL, where they could drift from the dashboards. It may be revisited if reports over hundreds of machines become slow.
- **Building the reports in the client from the existing chart endpoints** (`/productivity/oee`, `/machine-health/machine-time-by-day`, …). This needs many requests per page; Plant Intelligence already does this. It also has no reason or part breakdown.
- **One endpoint with a `type` parameter.** Three response shapes behind one route would document badly in OpenAPI.

## Consequences

- A report agrees with Home / Productivity for the same machines, days and shifts.
- Cost grows with machines × days. Each machine is two queries plus Go work. 31 days over hundreds of machines may take seconds, so it is capped at 31 days and 500 named machines.
- Plan attainment on the page uses completed cycles against the planned quantity, as the Operations Center does, because part counts are not reliable yet. The API returns both.
- Test: `tests/report_test.go`.
