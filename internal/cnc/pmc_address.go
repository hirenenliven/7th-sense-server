package cnc

import (
	"regexp"
	"strconv"
)

// pmcAreaTypes maps a Fanuc PMC area letter to its FOCAS address type (ReadAnyBitData's adrType).
var pmcAreaTypes = map[byte]int{
	'G': 0, 'F': 1, 'Y': 2, 'X': 3, 'A': 4, 'R': 5, 'T': 6, 'K': 7,
	'C': 8, 'D': 9, 'M': 10, 'N': 11, 'E': 12, 'Z': 13,
}

// pmcBitAddressPattern is a Fanuc PMC bit address: area letter, byte address, bit 0-7, e.g. F0.7.
var pmcBitAddressPattern = regexp.MustCompile(`^([GFYXARTKCDMNEZ])(\d{1,5})\.([0-7])$`)

// PMCBitAddress is a parsed Fanuc PMC bit address: ReadAnyBitData's adrType, address and bit.
type PMCBitAddress struct {
	Type    int
	Address int
	Bit     int
}

// ParsePMCBitAddress parses a Fanuc PMC bit address such as "F0.7" (type 1, address 0, bit 7);
// ok is false when text is not one.
func ParsePMCBitAddress(text string) (address PMCBitAddress, ok bool) {
	parts := pmcBitAddressPattern.FindStringSubmatch(text)
	if parts == nil {
		return PMCBitAddress{}, false
	}
	byteAddress, err := strconv.Atoi(parts[2])
	if err != nil {
		return PMCBitAddress{}, false
	}
	bit, _ := strconv.Atoi(parts[3])
	return PMCBitAddress{Type: pmcAreaTypes[parts[1][0]], Address: byteAddress, Bit: bit}, true
}
