package monitor

import (
	"testing"

	"7th-sense-server/internal/cnc"
)

// TestChangedReads checks that a read round hands on only what changed since the previous round.
func TestChangedReads(t *testing.T) {
	last := map[int]plcRead{}
	read := func(pressure float64, temperatureStatus string) []plcRead {
		return changedReads([]plcRead{
			{variableID: 10, value: cnc.Value{Number: pressure}},
			{variableID: 11, value: cnc.Value{Number: 40}, status: temperatureStatus},
		}, last)
	}

	first := read(21.5, "")
	if len(first) != 2 || first[0].value.Number != 21.5 || first[1].value.Number != 40 {
		t.Fatalf("first read: got %+v, want both values", first)
	}
	if again := read(21.5, ""); len(again) != 0 {
		t.Errorf("unchanged read: got %+v, want none", again)
	}
	changed := read(22, "")
	if len(changed) != 1 || changed[0].variableID != 10 || changed[0].value.Number != 22 {
		t.Errorf("pressure changed: got %+v, want variable 10 = 22", changed)
	}
	bad := read(22, "BadNotReadable")
	if len(bad) != 1 || bad[0].variableID != 11 || bad[0].status != "BadNotReadable" {
		t.Errorf("temperature bad: got %+v, want variable 11 not read", bad)
	}
	if back := read(22, ""); len(back) != 1 || back[0].variableID != 11 || back[0].status != "" {
		t.Errorf("temperature good again: got %+v", back)
	}
}
