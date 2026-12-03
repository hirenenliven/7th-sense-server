package cnc

import "testing"

// TestVariableValueOf checks how one onValue callback (status + text) becomes a value.
func TestVariableValueOf(t *testing.T) {
	cases := []struct {
		name   string
		status int
		text   string
		want   VariableValue
	}{
		{"number", variableStatusOK, "41.5", VariableValue{Value: Value{Number: 41.5}}},
		{"boolean", variableStatusOK, "TRUE", VariableValue{Value: Value{Number: 1}}},
		{"text", variableStatusOK, "MAIN.MPF", VariableValue{Value: Value{Text: "MAIN.MPF"}, IsText: true}},
		{"empty", variableStatusOK, "", VariableValue{Status: "no value"}},
		{"bad node", variableStatusBadNode, "BadNodeIdUnknown", VariableValue{Status: "BadNodeIdUnknown"}},
		{"unreachable", variableStatusUnreachable, "", VariableValue{Status: "DLL status -1", Unreachable: true}},
	}
	for _, testCase := range cases {
		if got := variableValueOf("", "", testCase.text, testCase.status); got != testCase.want {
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
