package service

import (
	"context"
	"fmt"
	"time"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/plc"
)

// plcNodeTestWait is how long a node test waits for the DLL's first value of every node id.
const plcNodeTestWait = 10 * time.Second

// TestNodeIDs subscribes the node ids through the CNC DLL's ReadAnyBitData / SiemensReadAnyBit like the PLC reader
// (live IP and port, login; ADR 0034), takes the first value the DLL sends for each and closes the
// subscription again. Nothing is stored or published. A
// machine the PLC reader does not read (neither Fanuc nor Siemens) or without an address, or a server that
// cannot read (PLC_ENABLED off, DLL not loaded), is not tried (tested = false); a connect or read
// failure is part of the answer (connected = false, message, hint), not an error.
func (plcVariableService *MachinePlcVariableService) TestNodeIDs(ctx context.Context, actor model.AuthUser, machineID int64, request dto.TestPlcNodeIDsRequest) (dto.PlcNodeTestResponse, error) {
	machine, err := plcVariableService.machineService.GetByID(ctx, actor, nil, machineID)
	if err != nil {
		return dto.PlcNodeTestResponse{}, err
	}
	engine, err := plcVariableService.diagnosticsRepository.FindEngine(ctx, machineID)
	if err != nil {
		return dto.PlcNodeTestResponse{}, err
	}

	test := dto.PlcNodeTestResponse{
		Endpoint:     plc.Endpoint(engine, machine.LiveIP, machine.Port),
		SecurityMode: machine.SecurityMode,
		TestedAt:     time.Now(),
		Results:      []dto.PlcNodeTestResult{},
	}
	switch {
	case !model.ReadsPLCVariables(engine):
		test.Message = "PLC node IDs are tested on Fanuc and Siemens controllers only."
		test.Hint = "This controller is neither Fanuc nor Siemens, so its PLC node IDs cannot be tested."
		return test, nil
	case !plcVariableService.plcConfig.Enabled || plcVariableService.subscriber == nil:
		test.Message = "PLC node IDs are read through the CNC DLL, which this server does not use for PLC variables now."
		test.Hint = "Set PLC_ENABLED=true (with a DLL whose ReadAnyBitData / SiemensReadAnyBit subscribe) and run the 32-bit build."
		return test, nil
	case machine.LiveIP == "" || machine.Port <= 0:
		test.Message = "The machine has no Live IP or Port."
		test.Hint = "Set Live IP and Port on the machine form (Fanuc FOCAS is usually 8193, Siemens OPC UA 4840)."
		return test, nil
	}

	test.Tested = true
	plcVariableService.readNodeIDs(ctx, machine, *engine, request.NodeIDs, &test)
	test.DurationMs = time.Since(test.TestedAt).Milliseconds()
	return test, nil
}

// readNodeIDs subscribes nodeIDs (each its own label) on the machine's controller of engine and fills test with the first value of each
// that arrives within plcNodeTestWait; a node id without one is reported as such.
func (plcVariableService *MachinePlcVariableService) readNodeIDs(ctx context.Context, machine model.Machine, engine int, nodeIDs []string, test *dto.PlcNodeTestResponse) {
	target := cnc.Target{IP: machine.LiveIP, Port: machine.Port, Engine: engine,
		Username: machine.Username, Password: machine.Password}
	nodes := make([]cnc.VariableNode, len(nodeIDs))
	for index, nodeID := range nodeIDs {
		nodes[index] = cnc.VariableNode{Label: nodeID, NodeID: nodeID}
	}
	subscription, err := plcVariableService.subscriber.SubscribeVariables(target, nodes)
	if err != nil {
		test.Message = "Cannot connect: " + err.Error()
		test.Hint = plcErrorHint(err.Error(), machine.SecurityMode)
		return
	}
	defer subscription.Close()

	values, unreachable := waitForFirstValues(ctx, subscription, len(nodeIDs))
	if len(values) == 0 {
		reason := unreachable
		if reason == "" {
			reason = subscription.Stats().LastError
		}
		if reason == "" {
			reason = fmt.Sprintf("no value within %s", plcNodeTestWait)
		}
		test.Message = "Cannot connect: " + reason
		test.Hint = plcErrorHint(reason, machine.SecurityMode)
		return
	}

	test.Connected = true
	working := 0
	for _, nodeID := range nodeIDs {
		row := dto.PlcNodeTestResult{NodeID: nodeID, Status: fmt.Sprintf("no value within %s", plcNodeTestWait)}
		if value, found := values[nodeID]; found {
			row.Status = value.Status
			if value.Status == "" {
				row.OK, row.Value = true, plcValueOf(value)
				working++
			}
		}
		test.Results = append(test.Results, row)
	}
	test.Message = fmt.Sprintf("Connected; %d of %d node IDs read a value.", working, len(nodeIDs))
	if working < len(nodeIDs) {
		test.Hint = "The node does not exist on this controller, or this login may not read it."
	}
}

// waitForFirstValues collects the first value the DLL sends for each label until count have
// arrived, plcNodeTestWait passes or ctx ends. unreachable is the DLL's reason when it said it
// cannot reach the controller.
func waitForFirstValues(ctx context.Context, subscription *cnc.VariableSubscription, count int) (values map[string]cnc.VariableValue, unreachable string) {
	values = make(map[string]cnc.VariableValue, count)
	timeout := time.NewTimer(plcNodeTestWait)
	defer timeout.Stop()
	for len(values) < count {
		select {
		case <-ctx.Done():
			return values, unreachable
		case <-timeout.C:
			return values, unreachable
		case <-subscription.Signal():
			for _, value := range subscription.TakeValues() {
				if value.Unreachable {
					unreachable = value.Status
					continue
				}
				if _, found := values[value.Label]; !found {
					values[value.Label] = value
				}
			}
		}
	}
	return values, unreachable
}

// plcValueOf is a value as the API sends it: text, or a number (booleans 1 / 0).
func plcValueOf(value cnc.VariableValue) any {
	if value.IsText {
		return value.Value.Text
	}
	return value.Value.Number
}
