package tests

import (
	"context"
	"fmt"
	"net/http"
	"sync"
	"testing"
	"time"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/config"
	"7th-sense-server/internal/dto"
	"7th-sense-server/internal/handler"
	"7th-sense-server/internal/live"
	"7th-sense-server/internal/model"
	"7th-sense-server/internal/monitor"
	"7th-sense-server/internal/plc"
	"7th-sense-server/internal/repository"
	"7th-sense-server/internal/response"
	"7th-sense-server/internal/routes"
	"7th-sense-server/internal/service"
)

// plcTestVariableID is hydPressure: an active number variable with only a plc address (Siemens),
// so the PLC worker reads it.
const plcTestVariableID = 39

// plcTestNodeID is the node id the fake DLL knows.
const plcTestNodeID = "ns=2;s=HydPressure"

// fakeVariableSubscriber stands in for the CNC DLL's bit watch: a subscribe gets the current
// value of every node it knows at once (BadNodeIdUnknown for the others), then each setValue of a
// subscribed node, like the DLL pushes changes. subscribes counts the subscribe calls.
type fakeVariableSubscriber struct {
	mu            sync.Mutex
	values        map[string]float64
	subscriptions map[*cnc.VariableSubscription][]cnc.VariableNode
	subscribes    int
}

func newFakeVariableSubscriber(values map[string]float64) *fakeVariableSubscriber {
	return &fakeVariableSubscriber{values: values, subscriptions: map[*cnc.VariableSubscription][]cnc.VariableNode{}}
}

func (subscriber *fakeVariableSubscriber) SubscribeVariables(_ cnc.Target, nodes []cnc.VariableNode) (*cnc.VariableSubscription, error) {
	subscriber.mu.Lock()
	defer subscriber.mu.Unlock()
	subscriber.subscribes++
	var subscription *cnc.VariableSubscription
	subscription = cnc.NewVariableSubscription(func() {
		subscriber.mu.Lock()
		defer subscriber.mu.Unlock()
		delete(subscriber.subscriptions, subscription)
	})
	subscriber.subscriptions[subscription] = nodes
	for _, node := range nodes {
		subscription.PublishValue(subscriber.valueOf(node))
	}
	return subscription, nil
}

// valueOf is what the DLL sends for node now; the caller holds mu.
func (subscriber *fakeVariableSubscriber) valueOf(node cnc.VariableNode) cnc.VariableValue {
	value, found := subscriber.values[node.NodeID]
	if !found {
		return cnc.VariableValue{Label: node.Label, NodeID: node.NodeID, Status: "BadNodeIdUnknown"}
	}
	return cnc.VariableValue{Label: node.Label, NodeID: node.NodeID, Value: cnc.Value{Number: value}}
}

// setValue changes nodeID and pushes it to every subscription of it.
func (subscriber *fakeVariableSubscriber) setValue(nodeID string, value float64) {
	subscriber.mu.Lock()
	defer subscriber.mu.Unlock()
	subscriber.values[nodeID] = value
	for subscription, nodes := range subscriber.subscriptions {
		for _, node := range nodes {
			if node.NodeID == nodeID {
				subscription.PublishValue(subscriber.valueOf(node))
			}
		}
	}
}

func (subscriber *fakeVariableSubscriber) subscribeCount() int {
	subscriber.mu.Lock()
	defer subscriber.mu.Unlock()
	return subscriber.subscribes
}

// waitFor polls check every 200 ms until it returns true or 20 s pass.
func waitFor(t *testing.T, what string, check func() bool) {
	t.Helper()
	deadline := time.Now().Add(20 * time.Second)
	for time.Now().Before(deadline) {
		if check() {
			return
		}
		time.Sleep(200 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for %s", what)
}

// TestPLCCollector runs the PLC collector against a fake DLL subscriber: an active Siemens machine
// whose hydPressure node id the DLL knows is subscribed once, its pushed value reaches the live hub,
// machine_variable_values and machine_telementry, a change is stored, and the diagnostics show
// the connection and the value. A server-side collector running beside the tests (PLC_ENABLED,
// every machine) could connect the test machine too while it is active.
func TestPLCCollector(t *testing.T) {
	subscriber := newFakeVariableSubscriber(map[string]float64{plcTestNodeID: 41.5})
	company := newTestCompany(t, "plcc"+uniqueSuffix(), 1)
	machineID := company.machineIDs[0]
	nodeID := plcTestNodeID

	execDiagnosticsSQL(t, `UPDATE controllers SET cnc_engine = $2 WHERE id = $1`, company.controllerID, model.EngineSiemens)
	execDiagnosticsSQL(t, `UPDATE machines SET status = 'active', live_ip = '127.0.0.1', port = 4840, security_mode = 'None',
		username = '', password = '' WHERE id = $1`, machineID)
	execDiagnosticsSQL(t, `INSERT INTO machine_variables (machine_id, id, source, address) VALUES ($1, $2, 'plc', $3)`,
		machineID, plcTestVariableID, nodeID)
	t.Cleanup(func() {
		ctx := context.Background()
		_, _ = testDBPool.Exec(ctx, `UPDATE machines SET status = 'inactive' WHERE id = $1`, machineID)
		_, _ = testDBPool.Exec(ctx, `DELETE FROM machine_variables WHERE machine_id = $1`, machineID)
		_, _ = testDBPool.Exec(ctx, `DELETE FROM machine_variable_values WHERE machine_id = $1`, machineID)
		_, _ = testDBPool.Exec(ctx, `DELETE FROM machine_telementry WHERE machine_id = $1`, machineID)
	})

	hub := live.NewHub(200 * time.Millisecond)
	board := plc.NewStatusBoard()
	cncConfig := config.CNCConfig{
		StopTimeout: 5 * time.Second,
		LiveRefresh: time.Second,
		Machines:    config.MachineSelection{IDs: map[int64]bool{machineID: true}},
		Logs:        config.CNCLogSettings{PLC: true},
		PLC:         config.PLCConfig{Enabled: true},
	}
	telemetryService := service.NewMachineTelemetryService(testDBPool, repository.NewMachineTelemetryRepository(testDBPool))
	collector := monitor.NewPlcCollector(cncConfig, telemetryService, hub, nil, board, subscriber)

	ctx, stop := context.WithCancel(context.Background())
	collected := make(chan struct{})
	go func() {
		defer close(collected)
		collector.RunCollection(ctx)
	}()
	t.Cleanup(func() {
		stop()
		<-collected
	})

	storedValue := func() *float64 {
		var value *float64
		_ = testDBPool.QueryRow(context.Background(), `SELECT value FROM machine_variable_values WHERE machine_id = $1 AND variable_id = $2`,
			machineID, plcTestVariableID).Scan(&value)
		return value
	}
	telemetryCount := func() int {
		var count int
		_ = testDBPool.QueryRow(context.Background(), `SELECT count(*) FROM machine_telementry WHERE machine_id = $1 AND variable_id = $2`,
			machineID, plcTestVariableID).Scan(&count)
		return count
	}

	t.Run("the first value is published and stored", func(t *testing.T) {
		waitFor(t, "machine_variable_values = 41.5", func() bool { value := storedValue(); return value != nil && *value == 41.5 })
		// the telemetry row is inserted just after the live value
		waitFor(t, "a machine_telementry row", func() bool { return telemetryCount() >= 1 })
		if count := telemetryCount(); count != 1 {
			t.Errorf("machine_telementry rows %d, want 1", count)
		}
		if value := hub.Snapshot(machineID, []string{"hydPressure"}).Values["hydPressure"]; value != 41.5 {
			t.Errorf("hub value %v", value)
		}
		status, found := board.Get(machineID)
		if !found || status.State != plc.StateConnected || status.Nodes[plcTestVariableID].Status != "" {
			t.Errorf("board status %+v", status)
		}
	})

	t.Run("a change is stored once", func(t *testing.T) {
		subscriber.setValue(plcTestNodeID, 43.25)
		waitFor(t, "machine_variable_values = 43.25", func() bool { value := storedValue(); return value != nil && *value == 43.25 })
		waitFor(t, "a second machine_telementry row", func() bool { return telemetryCount() >= 2 })
		if count := telemetryCount(); count != 2 {
			t.Errorf("machine_telementry rows %d, want 2", count)
		}
		if count := subscriber.subscribeCount(); count != 1 {
			t.Errorf("subscribed %d times, want 1: the change must come by push, not by asking again", count)
		}
	})

	t.Run("an unchanged value is refreshed like a snapshot value", func(t *testing.T) {
		updatedAt := func() time.Time {
			var at time.Time
			_ = testDBPool.QueryRow(context.Background(), `SELECT updated_at FROM machine_variable_values WHERE machine_id = $1 AND variable_id = $2`,
				machineID, plcTestVariableID).Scan(&at)
			return at
		}
		before := updatedAt()
		waitFor(t, "machine_variable_values.updated_at refreshed", func() bool { return updatedAt().After(before) })
		if value := storedValue(); value == nil || *value != 43.25 {
			t.Errorf("value %v, want 43.25 kept", value)
		}
		if count := telemetryCount(); count != 2 {
			t.Errorf("machine_telementry rows %d, want 2: a refresh adds no time-series row", count)
		}
	})

	t.Run("the diagnostics show the PLC section", func(t *testing.T) {
		router := routes.New(routes.Handlers{MachineDiagnostics: handler.NewMachineDiagnosticsHandler(service.NewMachineDiagnosticsService(
			repository.NewMachineDiagnosticsRepository(testDBPool), newMachineService(), telemetryService, hub,
			config.CNCConfig{Quiet: 5 * time.Minute, PLC: config.PLCConfig{Enabled: true}}, "386", board))}, asTestUser)
		result := sendRequest(t, router, http.MethodGet, fmt.Sprintf("%s/machines/%d/diagnostics", apiV1, machineID), nil)
		expectStatus(t, result, http.StatusOK, "success")
		var diagnostics dto.MachineDiagnosticsResponse
		decodeData(t, result, &diagnostics)

		section := diagnostics.PLC
		if !section.Supported || section.State != plc.StateConnected || section.Status == dto.DiagnosticFailed {
			t.Errorf("plc section %+v", section)
		}
		found := false
		for _, variable := range section.Variables {
			if variable.ID == plcTestVariableID {
				found = true
				if variable.NodeID != nodeID || !variable.Subscribed || variable.Value != 43.25 {
					t.Errorf("hydPressure row %+v", variable)
				}
			}
		}
		if !found {
			t.Errorf("hydPressure not in the PLC section: %+v", section.Variables)
		}
		for _, variable := range diagnostics.Variables {
			if variable.ID == plcTestVariableID {
				t.Errorf("hydPressure also listed with the snapshot variables: %+v", variable)
			}
		}
	})
	t.Run("the PLC node IDs page shows the reader and tests node ids", func(t *testing.T) {
		router := routes.New(routes.Handlers{MachinePlcVariable: handler.NewMachinePlcVariableHandler(service.NewMachinePlcVariableService(
			testDBPool, repository.NewMachinePlcVariableRepository(testDBPool), newMachineService(),
			repository.NewMachineDiagnosticsRepository(testDBPool), cncConfig.PLC, board, subscriber))}, asTestUser)
		path := fmt.Sprintf("%s/machines/%d/plc-variables", apiV1, machineID)

		result := sendRequest(t, router, http.MethodGet, path, nil)
		expectStatus(t, result, http.StatusOK, "success")
		var list dto.MachinePlcVariablesResponse
		decodeData(t, result, &list)
		if !list.Reader.Enabled || !list.Reader.Supported || list.Reader.State != plc.StateConnected {
			t.Errorf("reader %+v", list.Reader)
		}
		for _, row := range list.Variables {
			if row.VariableID == plcTestVariableID && (row.ReaderNodeID != nodeID || row.ReaderStatus != "") {
				t.Errorf("hydPressure reader node %q status %q", row.ReaderNodeID, row.ReaderStatus)
			}
		}

		missing := "ns=2;s=NoSuchNode"
		result = sendRequest(t, router, http.MethodPost, path+"/test", map[string]any{"nodeIds": []string{" " + nodeID, missing, nodeID}})
		expectStatus(t, result, http.StatusOK, "success")
		var test dto.PlcNodeTestResponse
		decodeData(t, result, &test)
		if !test.Tested || !test.Connected || len(test.Results) != 2 {
			t.Fatalf("test %+v", test)
		}
		if good := test.Results[0]; good.NodeID != nodeID || !good.OK || good.Value != 43.25 {
			t.Errorf("good node %+v", good)
		}
		if bad := test.Results[1]; bad.NodeID != missing || bad.OK || bad.Status == "" {
			t.Errorf("missing node %+v", bad)
		}

		result = sendRequest(t, router, http.MethodPost, path+"/test", map[string]any{"nodeIds": []string{"not a node id"}})
		expectStatus(t, result, http.StatusBadRequest, response.InvalidPlcNodeID.Message)
	})

	t.Run("a node the controller refuses leaves the reader connected", func(t *testing.T) {
		execDiagnosticsSQL(t, `UPDATE machine_variables SET address = 'ns=2;s=NoSuchNode' WHERE machine_id = $1 AND id = $2`,
			machineID, plcTestVariableID)
		waitFor(t, "the refused node with the reader connected", func() bool {
			status, found := board.Get(machineID)
			return found && status.State == plc.StateConnected && status.Nodes[plcTestVariableID].Status == "BadNodeIdUnknown"
		})
	})
}
