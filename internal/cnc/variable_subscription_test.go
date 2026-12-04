package cnc

import (
	"strings"
	"testing"

	"7th-sense-server/internal/model"
)

// TestWatchItemOfFanuc checks how a Fanuc node id becomes the bit watch's DataType / Num / Bit.
func TestWatchItemOfFanuc(t *testing.T) {
	cases := []struct {
		nodeID  string
		want    watchItem
		problem bool
	}{
		{"F0.7", watchItem{DataType: 1, Num: 0, Bit: 7}, false},
		{"X4.0", watchItem{DataType: 3, Num: 4, Bit: 0}, false},
		{"G12", watchItem{DataType: 0, Num: 12, Bit: -1}, false},
		{"D200", watchItem{DataType: 9, Num: 200, Bit: -1}, false},
		{"M0.0", watchItem{}, true},
		{"/PLC/I4.0", watchItem{}, true}, // a Siemens default on a Fanuc machine
	}
	for _, testCase := range cases {
		item, problem := watchItemOf(model.EngineFanuc, testCase.nodeID)
		if item != testCase.want || (problem != "") != testCase.problem {
			t.Errorf("%s: got %+v %q", testCase.nodeID, item, problem)
		}
	}
}

// TestWatchItemOfSiemens checks that a Siemens node id goes to NodePath as the bare path the DLL
// takes (without "ns=2;s="), Bit -1.
func TestWatchItemOfSiemens(t *testing.T) {
	cases := []struct{ nodeID, path string }{
		{"/Plc/I4.0", "/Plc/I4.0"},
		{"/Plc/DB10.DBX0.1", "/Plc/DB10.DBX0.1"},
		{"/Channel/MachineAxis/aaLoad[u1,1]", "/Channel/MachineAxis/aaLoad[u1,1]"},
		{"ns=2;s=/Plc/I4.0", "/Plc/I4.0"},
		{"ns=2;s=/Random/Plc/DB9004.DBD8:REAL[1]", "/Random/Plc/DB9004.DBD8"},
		{"/Plc/DB9004.DBD8:real[1]", "/Plc/DB9004.DBD8"},
	}
	if !removeSiemensRealSuffix {
		t.Skip("removeSiemensRealSuffix is off")
	}
	for _, testCase := range cases {
		if item, problem := watchItemOf(model.EngineSiemens, testCase.nodeID); problem != "" || item != (watchItem{Bit: -1, NodePath: testCase.path}) {
			t.Errorf("%s: got %+v %q", testCase.nodeID, item, problem)
		}
	}
	for _, nodeID := range []string{"ns=3;s=/Plc/I4.0", "ns=2;i=2258", "i=2258", "/" + strings.Repeat("a", maxNodePathLength)} {
		if _, problem := watchItemOf(model.EngineSiemens, nodeID); problem == "" {
			t.Errorf("%s: accepted, the DLL cannot read it", nodeID)
		}
	}
	if _, problem := watchItemOf(model.EngineSyntec, "F0.7"); problem == "" {
		t.Error("a Syntec machine was given a PLC item")
	}
}

// TestBitValueOf checks how one item of an OnBits callback becomes a value.
func TestBitValueOf(t *testing.T) {
	node := VariableNode{Label: "doorClosed", NodeID: "X4.0"}
	cases := []struct {
		name      string
		engine    int
		value     int32
		status    int16
		connected bool
		want      VariableValue
	}{
		{"Fanuc bit", model.EngineFanuc, 1, 0, true, VariableValue{Value: Value{Number: 1}}},
		{"Fanuc byte", model.EngineFanuc, 140, 0, true, VariableValue{Value: Value{Number: 140}}},
		{"Fanuc read error", model.EngineFanuc, 0, 3, true, VariableValue{Status: "DLL status 3"}},
		{"Siemens load", model.EngineSiemens, 11, 0, true, VariableValue{Value: Value{Number: 11}}},
		{"Siemens node not found", model.EngineSiemens, 0, -1, true, VariableValue{Status: "node not found on the controller (DLL status -1)"}},
		{"not connected", model.EngineSiemens, 0, 0, false, VariableValue{Status: "the DLL does not reach the controller", Unreachable: true}},
	}
	for _, testCase := range cases {
		testCase.want.Label, testCase.want.NodeID = node.Label, node.NodeID
		if got := bitValueOf(node, testCase.engine, testCase.value, testCase.status, testCase.connected); got != testCase.want {
			t.Errorf("%s: got %+v, want %+v", testCase.name, got, testCase.want)
		}
	}
}

// TestVariableSubscription checks that values arriving before the worker wakes collapse to the
// newest per variable and are taken once.
func TestVariableSubscription(t *testing.T) {
	stopped := 0
	subscription := NewVariableSubscription(func() { stopped++ })
	subscription.PublishValue(VariableValue{Label: "hydPressure", Value: Value{Number: 1}})
	subscription.PublishValue(VariableValue{Label: "hydPressure", Value: Value{Number: 2}})
	subscription.PublishValue(VariableValue{Label: "oilTemp", Value: Value{Number: 40}})
	<-subscription.Signal()

	values := subscription.TakeValues()
	if len(values) != 2 {
		t.Fatalf("took %+v, want 2 values", values)
	}
	for _, value := range values {
		if value.Label == "hydPressure" && value.Value.Number != 2 {
			t.Errorf("hydPressure %v, want the newest 2", value.Value.Number)
		}
	}
	if again := subscription.TakeValues(); len(again) != 0 {
		t.Errorf("second take %+v, want none", again)
	}
	subscription.PublishError(5, "connection lost")
	if stats := subscription.Stats(); stats.Callbacks != 3 || stats.LastError != "5: connection lost" {
		t.Errorf("stats %+v", stats)
	}
	subscription.Close()
	subscription.Close()
	if stopped != 1 {
		t.Errorf("stop called %d times, want 1", stopped)
	}
}
