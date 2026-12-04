//go:build windows

package main

import (
	"strings"
	"testing"
	"unsafe"

	"7th-sense-server/internal/model"
)

func TestBitValueLayout(t *testing.T) {
	if size := unsafe.Sizeof(cncBitValue{}); size != cncBitValueSize {
		t.Fatalf("CncBitValue is %d bytes, want %d", size, cncBitValueSize)
	}
	if offset := unsafe.Offsetof(cncBitValue{}.NodePath); offset != 14 {
		t.Fatalf("NodePath at byte %d, want 14", offset)
	}
}

// The guide's Fanuc list (bitListFor(1)) plus one address of every other PMC area.
func TestFanucBitItem(t *testing.T) {
	valid := []struct {
		address       string
		dataType, num int
		bit           int
	}{
		{"F0.7", 1, 0, 7},     // OP, auto running
		{"F0.6", 1, 0, 6},     // DEN
		{"F102", 1, 102, -1},  // moving axes byte
		{"F102.0", 1, 102, 0}, // X axis moving
		{"F102.1", 1, 102, 1}, // Y axis moving
		{"G12", 0, 12, -1},    // feed override (inverted)
		{"G30", 0, 30, -1},    // spindle override
		{"X4.0", 3, 4, 0},     // sensor input
		{"Y1.2", 2, 1, 2},
		{"A0.0", 4, 0, 0},
		{"R100.1", 5, 100, 1},
		{"T10", 6, 10, -1},
		{"K5.3", 7, 5, 3},
		{"C2", 8, 2, -1},
		{"D200", 9, 200, -1},
	}
	for _, test := range valid {
		item, err := bitItem(model.EngineFanuc, test.address)
		if err != nil {
			t.Fatalf("%s: %v", test.address, err)
		}
		if int(item.DataType) != test.dataType || int(item.Num) != test.num || int(item.Bit) != test.bit ||
			cString(item.NodePath[:]) != "" {
			t.Errorf("%s: got DataType=%d Num=%d Bit=%d", test.address, item.DataType, item.Num, item.Bit)
		}
		if name := itemName(model.EngineFanuc, item); name != test.address {
			t.Errorf("%s reads back as %s", test.address, name)
		}
	}
	// M/N/E/Z are PMC areas the server's parser knows but the DLL does not read.
	for _, address := range []string{"M0.0", "Z1", "F0.8", "F70000", "abc", "/Plc/I4.0"} {
		if _, err := bitItem(model.EngineFanuc, address); err == nil {
			t.Errorf("%s: want an error", address)
		}
	}
}

func TestFanucReading(t *testing.T) {
	g12, _ := bitItem(model.EngineFanuc, "G12")
	g12.Value = 140
	if reading := serverReading(model.EngineFanuc, g12); !strings.Contains(reading, "store 140") ||
		!strings.Contains(reading, "feed override 115%") {
		t.Errorf("G12 = 140: %s", reading)
	}
	x40, _ := bitItem(model.EngineFanuc, "X4.0")
	x40.Value = 1
	if reading := serverReading(model.EngineFanuc, x40); !strings.Contains(reading, "store 1 ") ||
		strings.Contains(reading, "feed override") {
		t.Errorf("X4.0 = 1: %s", reading)
	}
	x40.Status = 3
	if reading := serverReading(model.EngineFanuc, x40); !strings.Contains(reading, "not readable (status 3)") {
		t.Errorf("X4.0 status 3: %s", reading)
	}
	for code, word := range map[int16]string{-15: "EW_NODLL", -16: "EW_SOCKET", -17: "EW_PROTOCOL"} {
		if text := connectionText(model.EngineFanuc, 0, code); !strings.Contains(text, word) {
			t.Errorf("ResultStatus %d: %s", code, text)
		}
	}
	if text := connectionText(model.EngineFanuc, 1, 0); text != "IsConnected=1 ResultStatus=0" {
		t.Errorf("connected: %s", text)
	}
}

// The guide's Siemens table: bool nodes, a bit of an input byte and a numeric node.
func TestSiemensBitItem(t *testing.T) {
	valid := []struct {
		address, nodePath string
		bit               int
	}{
		{"/Plc/I4.0", "/Plc/I4.0", -1},
		{"/Plc/IB4@0", "/Plc/IB4", 0},
		{"/Plc/Q1.0", "/Plc/Q1.0", -1},
		{"/Plc/M10.2", "/Plc/M10.2", -1},
		{"/Plc/DB10.DBX0.1", "/Plc/DB10.DBX0.1", -1},
		{"/Channel/MachineAxis/aaLoad[u1,1]", "/Channel/MachineAxis/aaLoad[u1,1]", -1},
		{"/Channel/MachineAxis/aaLoad[u1,1]@0", "/Channel/MachineAxis/aaLoad[u1,1]", 0},
		{"ns=2;s=/Plc/I4.0", "ns=2;s=/Plc/I4.0", -1},
	}
	for _, test := range valid {
		item, err := bitItem(model.EngineSiemens, test.address)
		if err != nil {
			t.Fatalf("%s: %v", test.address, err)
		}
		if cString(item.NodePath[:]) != test.nodePath || int(item.Bit) != test.bit || item.DataType != 0 || item.Num != 0 {
			t.Errorf("%s: got NodePath=%q Bit=%d", test.address, cString(item.NodePath[:]), item.Bit)
		}
		if name := itemName(model.EngineSiemens, item); name != test.address {
			t.Errorf("%s reads back as %s", test.address, name)
		}
	}
	for _, address := range []string{"", "@0", strings.Repeat("a", 128)} {
		if _, err := bitItem(model.EngineSiemens, address); err == nil {
			t.Errorf("%q: want an error", address)
		}
	}
}

// How a response is matched to its sensor
//
// CNCSetBitWatch gets ONE array with every sensor. Every 50 ms the DLL calls OnBits(connected,
// items, count) with that SAME array back: same count, same order, and each item still holds the
// fields we filled (Fanuc DataType / Num / Bit, Siemens NodePath / Bit). The DLL writes only Value
// and Status into it. So a value belongs to a sensor in two ways:
//
//  1. by position: response[i] is the sensor we passed at items[i] (the guide's GetBit(idx));
//  2. by its own fields: itemName(response[i]) gives the address back, e.g. "X4.0" or "/Plc/IB4@0".
//
// plcwatch prints both, the index in [] and the address read from the response item:
//
//	12:30:01.120 [0] F0.7     connected=1 value=1   status=0 -> store 1 (...)
//	12:30:01.120 [5] G12      connected=1 value=140 status=0 -> store 140 (...); feed override 115%
//	12:30:01.120 [7] X4.0     connected=1 value=0   status=3 -> node not readable (status 3): ...
//
// One node watched twice (aaLoad whole value and aaLoad bit 0) has the same NodePath; the Bit
// field and the position still tell them apart.

// dllResponse does what the DLL does on a callback: it returns a copy of the items passed with
// Value and Status filled, in the same order.
func dllResponse(items []cncBitValue, values []int32, statuses []int16) []cncBitValue {
	response := append([]cncBitValue(nil), items...)
	for i := range response {
		response[i].Value, response[i].Status = values[i], statuses[i]
	}
	return response
}

// requestItems builds the array passed to CNCSetBitWatch.
func requestItems(t *testing.T, engine int, addresses []string) []cncBitValue {
	t.Helper()
	items := make([]cncBitValue, len(addresses))
	for i, address := range addresses {
		item, err := bitItem(engine, address)
		if err != nil {
			t.Fatalf("%s: %v", address, err)
		}
		items[i] = item
	}
	return items
}

func TestFanucResponse(t *testing.T) {
	addresses := []string{"F0.7", "F102", "F102.0", "G12", "X4.0"}
	// One callback: auto running, X axis moving (F102 = 1 = bit 0 on), feed override 255-140 = 115%,
	// and X4.0 not readable (status 3: nothing stored for it).
	response := dllResponse(requestItems(t, model.EngineFanuc, addresses),
		[]int32{1, 1, 1, 140, 0}, []int16{0, 0, 0, 0, 3})
	want := []string{"store 1 ", "store 1 ", "store 1 ", "feed override 115%", "not readable (status 3)"}
	for i, item := range response {
		if name := itemName(model.EngineFanuc, item); name != addresses[i] {
			t.Errorf("response[%d] is %s, passed %s", i, name, addresses[i])
		}
		if reading := serverReading(model.EngineFanuc, item); !strings.Contains(reading, want[i]) {
			t.Errorf("%s: %s", addresses[i], reading)
		}
	}
}

func TestSiemensResponse(t *testing.T) {
	addresses := []string{"/Plc/I4.0", "/Plc/IB4@0",
		"/Channel/MachineAxis/aaLoad[u1,1]", "/Channel/MachineAxis/aaLoad[u1,1]@0"}
	// One callback: I4.0 on, bit 0 of IB4 off, axis load 11 (binary 1011, so its bit 0 is 1).
	response := dllResponse(requestItems(t, model.EngineSiemens, addresses),
		[]int32{1, 0, 11, 1}, []int16{0, 0, 0, 0})
	for i, item := range response {
		if name := itemName(model.EngineSiemens, item); name != addresses[i] {
			t.Errorf("response[%d] is %s, passed %s", i, name, addresses[i])
		}
	}
	// Same NodePath, told apart by Bit: whole value 11 vs bit 0 = 1.
	if response[2].Bit != -1 || response[2].Value != 11 || response[3].Bit != 0 || response[3].Value != 1 {
		t.Errorf("aaLoad: got %+v / %+v", response[2], response[3])
	}
}

func TestSiemensReading(t *testing.T) {
	load, _ := bitItem(model.EngineSiemens, "/Channel/MachineAxis/aaLoad[u1,1]")
	load.Value = 11
	if reading := serverReading(model.EngineSiemens, load); !strings.Contains(reading, "store 11 ") {
		t.Errorf("aaLoad = 11: %s", reading)
	}
	missing, _ := bitItem(model.EngineSiemens, "/PLC/I4.0")
	missing.Status = -1
	if reading := serverReading(model.EngineSiemens, missing); !strings.Contains(reading, "does not exist") {
		t.Errorf("status -1: %s", reading)
	}
	// Fanuc connect hints are not given for a Siemens machine.
	if text := connectionText(model.EngineSiemens, 0, -16); strings.Contains(text, "EW_SOCKET") {
		t.Errorf("Siemens -16: %s", text)
	}
}
