package cnc

import "testing"

// TestParsePMCBitAddress checks Fanuc PMC bit addresses against ReadAnyBitData's arguments.
func TestParsePMCBitAddress(t *testing.T) {
	cases := []struct {
		text string
		want PMCBitAddress
		ok   bool
	}{
		{"F0.7", PMCBitAddress{Type: 1, Address: 0, Bit: 7}, true},
		{"X12.3", PMCBitAddress{Type: 3, Address: 12, Bit: 3}, true},
		{"G4.1", PMCBitAddress{Type: 0, Address: 4, Bit: 1}, true},
		{"D1564.0", PMCBitAddress{Type: 9, Address: 1564, Bit: 0}, true},
		{"F0.8", PMCBitAddress{}, false},
		{"F0", PMCBitAddress{}, false},
		{"Q1.0", PMCBitAddress{}, false},
		{"/PLC/I4.0", PMCBitAddress{}, false},
	}
	for _, testCase := range cases {
		got, ok := ParsePMCBitAddress(testCase.text)
		if ok != testCase.ok || got != testCase.want {
			t.Errorf("%s: got %+v %v, want %+v %v", testCase.text, got, ok, testCase.want, testCase.ok)
		}
	}
}
