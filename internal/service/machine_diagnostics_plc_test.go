package service

import (
	"testing"
	"time"

	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/plc"
)

// TestPLCSection checks the PLC part of the diagnostics: which machines are read, the verdict
// per worker state, the hint per error and the rows of the variables.
func TestPLCSection(t *testing.T) {
	siemens, fanuc, syntec := engineOf(model.EngineSiemens), engineOf(model.EngineFanuc), engineOf(model.EngineSyntec)
	machine := model.Machine{LiveIP: "10.0.0.5", Port: 4840}
	variables := []model.DiagnosticVariable{
		{ID: 39, Code: "hydPressure", Enabled: true, Source: model.VariableSourcePLC, Address: "ns=2;s=/Random/Plc/DB9004.DBD8"},
		{ID: 40, Code: "hydTemp", Enabled: true, Source: model.VariableSourcePLC, Address: "ns=2;s=/Random/Plc/DB9004.DBD12"},
	}
	now := time.Now()

	cases := []struct {
		name     string
		enabled  bool
		engine   *int
		status   plc.MachineStatus
		reported bool
		want     string
		part     string
	}{
		{"off", false, siemens, plc.MachineStatus{}, false, dto.DiagnosticSkipped, "PLC_ENABLED"},
		{"syntec", true, syntec, plc.MachineStatus{}, false, dto.DiagnosticSkipped, "Fanuc and Siemens"},
		{"fanuc read", true, fanuc, plc.MachineStatus{}, false, dto.DiagnosticFailed, "CNC_MACHINE_IDS"},
		{"no worker", true, siemens, plc.MachineStatus{}, false, dto.DiagnosticFailed, "CNC_MACHINE_IDS"},
		{"login refused", true, siemens, plc.MachineStatus{State: plc.StateFailed, LastError: "connect: BadUserAccessDenied"}, true,
			dto.DiagnosticFailed, "Username and Password"},
		{"certificate", true, siemens, plc.MachineStatus{State: plc.StateFailed, LastError: "connect: BadSecurityChecksFailed"}, true,
			dto.DiagnosticFailed, "client_cert.der"},
		{"unreachable", true, siemens, plc.MachineStatus{State: plc.StateFailed, LastError: "get endpoints of opc.tcp://10.0.0.5:4840: i/o timeout"}, true,
			dto.DiagnosticFailed, "4840"},
		{"node refused", true, siemens, plc.MachineStatus{State: plc.StateConnected, LastChangeAt: &now,
			Nodes: map[int]plc.NodeStatus{39: {}, 40: {Status: "BadNodeIdUnknown"}}}, true, dto.DiagnosticWarning, "refused 1 of 2"},
		{"connected", true, siemens, plc.MachineStatus{State: plc.StateConnected, LastChangeAt: &now,
			Nodes: map[int]plc.NodeStatus{39: {}, 40: {}}}, true, dto.DiagnosticOK, "subscribed to 2"},
	}
	for _, testCase := range cases {
		section := plcSection(testCase.enabled, testCase.engine, machine, testCase.status, testCase.reported, variables, map[string]any{"hydPressure": 12.5})
		expectDiagnostic(t, dto.DiagnosticCheck{Key: testCase.name, Status: section.Status, Message: section.Message, Hint: section.Hint},
			testCase.want, testCase.part)
	}

	section := plcSection(true, siemens, machine, cases[7].status, true, variables, map[string]any{"hydPressure": 12.5})
	if row := section.Variables[0]; !row.Subscribed || row.Value != 12.5 || row.NodeID != variables[0].Address {
		t.Errorf("hydPressure row %+v", row)
	}
	if row := section.Variables[1]; row.Subscribed || row.NodeStatus != "BadNodeIdUnknown" {
		t.Errorf("hydTemp row %+v", row)
	}
	if off := plcSection(true, syntec, machine, plc.MachineStatus{}, false, nil, nil); off.State != "off" || off.Endpoint != "10.0.0.5:4840" {
		t.Errorf("syntec section %+v", off)
	}
	if fanucSection := plcSection(true, fanuc, machine, plc.MachineStatus{}, false, variables, nil); !fanucSection.Supported ||
		fanucSection.Endpoint != "10.0.0.5:4840" || len(fanucSection.Variables) != 2 {
		t.Errorf("fanuc section %+v", fanucSection)
	}
	if siemensSection := plcSection(true, siemens, machine, plc.MachineStatus{}, false, nil, nil); siemensSection.Endpoint != "opc.tcp://10.0.0.5:4840" {
		t.Errorf("siemens endpoint %q", siemensSection.Endpoint)
	}
}
