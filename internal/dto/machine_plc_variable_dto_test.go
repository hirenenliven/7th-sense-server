package dto

import (
	"errors"
	"testing"

	"7th-sense-server/internal/response"
)

// TestCheckPlcNodeID checks the node id forms a PLC variable takes: Siemens node ids and paths,
// Fanuc PMC bit and byte addresses.
func TestCheckPlcNodeID(t *testing.T) {
	valid := []string{"ns=2;s=/Random/Plc/DB3300.DBX3.0", "/PLC/I4.0", "F0.7", "X12.3", "D1564.0", "G12", "F0"}
	for _, nodeID := range valid {
		if err := checkPlcNodeID(nodeID); err != nil {
			t.Errorf("%q refused: %v", nodeID, err)
		}
	}
	invalid := []string{"DB3300.DBX3.0", "F0.8", "M0.0", "PLC/I4.0", "/ PLC"}
	for _, nodeID := range invalid {
		if err := checkPlcNodeID(nodeID); !errors.Is(err, response.InvalidPlcNodeID) {
			t.Errorf("%q: got %v, want InvalidPlcNodeID", nodeID, err)
		}
	}
	if err := checkPlcNodeID(""); !errors.Is(err, response.EnterPlcNodeID) {
		t.Errorf("empty: got %v", err)
	}
}
