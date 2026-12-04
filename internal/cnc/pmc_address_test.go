package cnc

import "testing"

// TestParsePMCAddress checks Fanuc PMC addresses against the bit watch's DataType / Num / Bit.
func TestParsePMCAddress(t *testing.T) {
	cases := []struct {
		text string
		want PMCAddress
		ok   bool
	}{
		{"F0.7", PMCAddress{Type: 1, Address: 0, Bit: 7}, true},
		{"X12.3", PMCAddress{Type: 3, Address: 12, Bit: 3}, true},
		{"G4.1", PMCAddress{Type: 0, Address: 4, Bit: 1}, true},
		{"D1564.0", PMCAddress{Type: 9, Address: 1564, Bit: 0}, true},
		{"G12", PMCAddress{Type: 0, Address: 12, Bit: -1}, true}, // whole byte: feed override
		{"F102", PMCAddress{Type: 1, Address: 102, Bit: -1}, true},
		{"R100.1", PMCAddress{Type: 5, Address: 100, Bit: 1}, true},
		{"F0.8", PMCAddress{}, false},
		{"F70000", PMCAddress{}, false},
		{"M0.0", PMCAddress{}, false}, // an area the bit watch does not read
		{"Q1.0", PMCAddress{}, false},
		{"/PLC/I4.0", PMCAddress{}, false},
	}
	for _, testCase := range cases {
		got, ok := ParsePMCAddress(testCase.text)
		if ok != testCase.ok || got != testCase.want {
			t.Errorf("%s: got %+v %v, want %+v %v", testCase.text, got, ok, testCase.want, testCase.ok)
		}
	}
}
