package cnc

import (
	"regexp"
	"strconv"
	"strings"
)

// pmcAreaLetters are the Fanuc PMC areas the bit watch reads; a letter's index is its CncBitValue DataType.
const pmcAreaLetters = "GFYXARTKCD"

// pmcMaxByteAddress is the largest PMC byte number CncBitValue.Num (uint16) holds.
const pmcMaxByteAddress = 65535

// pmcAddressPattern matches F0.7 (bit) or G12 (whole byte).
var pmcAddressPattern = regexp.MustCompile(`^([` + pmcAreaLetters + `])(\d{1,5})(?:\.([0-7]))?$`)

// PMCAddress is a parsed Fanuc PMC address as the bit watch takes it: the area's DataType, the
// byte number and the bit (-1 = the whole byte, 0..255).
type PMCAddress struct {
	Type    int
	Address int
	Bit     int
}

// ParsePMCAddress parses a Fanuc PMC address such as "F0.7" (type 1, byte 0, bit 7) or "G12"
// (type 0, byte 12, bit -1); ok is false when text is not one.
func ParsePMCAddress(text string) (address PMCAddress, ok bool) {
	parts := pmcAddressPattern.FindStringSubmatch(text)
	if parts == nil {
		return PMCAddress{}, false
	}
	byteAddress, err := strconv.Atoi(parts[2])
	if err != nil || byteAddress > pmcMaxByteAddress {
		return PMCAddress{}, false
	}
	bit := -1
	if parts[3] != "" {
		bit, _ = strconv.Atoi(parts[3])
	}
	return PMCAddress{Type: strings.IndexByte(pmcAreaLetters, parts[1][0]), Address: byteAddress, Bit: bit}, true
}
