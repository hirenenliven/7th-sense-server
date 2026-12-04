//go:build windows

// Command plcwatch tries the DLL's PLC bit watch (CNCSetBitWatch / CNCClearBitWatch, the vendor
// sample main.go) on one machine, without the server or the database. It connects the machine with
// CNCConnect, subscribes the given PLC variables in one call and prints what was passed and every
// value the DLL pushes back, as the server would read it.
//
// The DLL is 32-bit, so run it from the server folder (Lib\ is next to it) with GOARCH=386:
//
//	$env:GOARCH="386"; go run ./scripts/plcwatch -type fanuc -ip 192.168.0.254 -port 8193
//	$env:GOARCH="386"; go run ./scripts/plcwatch -type siemens -ip 192.168.8.107 -port 4840 -user JYOTI -pass 12345678
//
// -node replaces the default list (repeat it): Fanuc PMC areas G F Y X A R T K C D, "X4.0" (bit) or
// "G12" (whole byte); Siemens node id "/Plc/I4.0", "/Plc/DB10.DBX0.1" (bool node), with "@<bit>"
// for one bit of a byte node: "/Plc/IB4@0".
//
// DLL contract, from the vendor sample and Go_CNC_Bit_Reading_Guide.pdf:
//
//	int  CNCConnect(const char* ip, int port, OnData data, OnError err, int type)  // type 1 Fanuc, 2 Siemens
//	int  CNCSetBitWatch(const char* ip, int port, CncBitValue* items, int count, OnBits cb)  // 0 = ok; again = replace list
//	void CNCClearBitWatch(const char* ip, int port)
//	void CNCdisconnect(const char* ip, int port)
//	void OnBits(int16 connected, CncBitValue* items, int count)  // every 50 ms, changed or not; items = the list passed, with Value + Status
//
// The bit watch shares the CNCConnect connection (no second connection per machine). Bit 0..7 gives
// 0 / 1, Bit -1 the whole byte (0..255) or the node's own value (Siemens aaLoad = 11).
package main

import (
	"flag"
	"fmt"
	"os"
	"os/signal"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"
	"unsafe"

	"7th-sense-server/internal/cnc"
	"7th-sense-server/internal/model"
)

// cncBitValue is the DLL's CncBitValue (pack 8, 144 bytes). The caller fills DataType / Num / Bit
// (Fanuc) or NodePath / Bit (Siemens); the DLL fills Value and Status (0 = read).
type cncBitValue struct {
	DataType int16 // Fanuc PMC area: index in pmcLetters
	Num      uint16
	Bit      int16 // 0..7, -1 = whole byte (Fanuc) or bool node (Siemens)
	_        [2]byte
	Value    int32
	Status   int16
	NodePath [128]byte
	_        [2]byte
}

const cncBitValueSize = 144

// pmcLetters are the Fanuc PMC areas the DLL reads, by DataType: 0 G, 1 F, 2 Y, 3 X, 4 A, 5 R,
// 6 T, 7 K, 8 C, 9 D. They have the same numbers as the server's ParsePMCBitAddress.
const pmcLetters = "GFYXARTKCD"

// fanucFeedOverrideByte is G12, which holds the feed override inverted: percent = 255 - value.
const fanucFeedOverrideByte = "G12"

// Fanuc connect results (the snapshot's ResultStatus) that need a hint.
var fanucConnectHints = map[int16]string{
	-15: "EW_NODLL: Fwlib32.dll / fwlibe1.dll missing in Lib\\",
	-16: "EW_SOCKET: IP or port unreachable (ping, Test-NetConnection <ip> -Port 8193)",
	-17: "EW_PROTOCOL: FOCAS handles full or stuck, close other FOCAS clients or reboot the CNC",
}

// snapshotHead is the start of the DLL's CncMasterSnapshot: only the connection state is read,
// the snapshot itself is not what this tests.
type snapshotHead struct {
	IsConnected  int16
	ResultStatus int16
}

// siemensCertificates must be in the working folder for the OPC UA login (the server's own pair).
var siemensCertificates = []string{"client_cert.der", "client_key.der"}

// siemensBitSuffix is "@<bit>" at the end of a Siemens node id: one bit of a byte / int node.
var siemensBitSuffix = regexp.MustCompile(`@([0-7])$`)

// Default PLC variables, the same as the vendor sample.
var defaultNodes = map[int][]string{
	model.EngineFanuc: {"F0.7", "F0.6", "F102", "F102.0", "F102.1", "G12", "G30", "X4.0"},
	model.EngineSiemens: {"/Plc/I4.0", "/Plc/IB4@0",
		"/Channel/MachineAxis/aaLoad[u1,1]", "/Channel/MachineAxis/aaLoad[u1,1]@0"},
}

// nodeList is a repeatable -node flag.
type nodeList []string

func (nodes *nodeList) String() string        { return strings.Join(*nodes, " ") }
func (nodes *nodeList) Set(text string) error { *nodes = append(*nodes, text); return nil }

// bitItem turns one PLC variable, written the way the server stores it (machine_variables.address),
// into the item CNCSetBitWatch takes.
func bitItem(engine int, address string) (cncBitValue, error) {
	var item cncBitValue
	switch engine {
	case model.EngineFanuc:
		bit := int16(-1)
		parsed, ok := cnc.ParsePMCBitAddress(address)
		if ok {
			bit = int16(parsed.Bit)
		} else if parsed, ok = cnc.ParsePMCBitAddress(address + ".0"); !ok { // whole byte, e.g. G12
			return item, fmt.Errorf("%q: not a Fanuc PMC address (F0.7 or G12)", address)
		}
		if parsed.Type >= len(pmcLetters) || parsed.Address > 65535 {
			return item, fmt.Errorf("%q: the DLL reads PMC areas %s with addresses up to 65535", address, pmcLetters)
		}
		item.DataType, item.Num, item.Bit = int16(parsed.Type), uint16(parsed.Address), bit
	case model.EngineSiemens:
		item.Bit = -1
		node := address
		if match := siemensBitSuffix.FindStringSubmatch(address); match != nil {
			bit, _ := strconv.Atoi(match[1])
			item.Bit, node = int16(bit), strings.TrimSuffix(address, match[0])
		}
		if node == "" || len(node) >= len(item.NodePath) {
			return item, fmt.Errorf("%q: a node id is 1-%d characters", address, len(item.NodePath)-1)
		}
		copy(item.NodePath[:], node)
	default:
		return item, fmt.Errorf("unknown engine %d", engine)
	}
	return item, nil
}

// itemName is how the item reads back: the address as stored, plus the bit.
func itemName(engine int, item cncBitValue) string {
	if engine == model.EngineFanuc {
		letter := "?"
		if item.DataType >= 0 && int(item.DataType) < len(pmcLetters) {
			letter = pmcLetters[item.DataType : item.DataType+1]
		}
		name := letter + strconv.Itoa(int(item.Num))
		if item.Bit >= 0 {
			name += "." + strconv.Itoa(int(item.Bit))
		}
		return name
	}
	name := cString(item.NodePath[:])
	if item.Bit >= 0 {
		name += "@" + strconv.Itoa(int(item.Bit))
	}
	return name
}

// serverReading says what one value means and what the server's PLC reader would do with it.
func serverReading(engine int, item cncBitValue) string {
	if item.Status != 0 {
		reading := fmt.Sprintf("node not readable (status %d): nothing stored, shown in diagnostics", item.Status)
		if engine == model.EngineSiemens && item.Status == -1 {
			reading += "; the node path does not exist on this NCU (/PLC/ vs /Plc/, DB number)"
		}
		return reading
	}
	reading := fmt.Sprintf("store %d (machine_variable_values; machine_telementry when changed)", item.Value)
	if engine == model.EngineFanuc && itemName(engine, item) == fanucFeedOverrideByte {
		reading += fmt.Sprintf("; feed override %d%%", 255-item.Value)
	}
	return reading
}

// connectionText is the snapshot's connection state, with a hint for a known Fanuc failure.
func connectionText(engine int, connected, resultStatus int16) string {
	text := fmt.Sprintf("IsConnected=%d ResultStatus=%d", connected, resultStatus)
	if hint, found := fanucConnectHints[resultStatus]; found && engine == model.EngineFanuc && connected == 0 {
		text += " (" + hint + ")"
	}
	return text
}

func cString(bytes []byte) string {
	if end := strings.IndexByte(string(bytes), 0); end >= 0 {
		return string(bytes[:end])
	}
	return string(bytes)
}

func goString(pointer *byte) string {
	if pointer == nil {
		return ""
	}
	var text []byte
	for offset := range 512 {
		character := *(*byte)(unsafe.Add(unsafe.Pointer(pointer), offset))
		if character == 0 {
			break
		}
		text = append(text, character)
	}
	return string(text)
}

func main() {
	machineType := flag.String("type", "fanuc", "fanuc or siemens")
	ip := flag.String("ip", "", "machine live IP")
	port := flag.Int("port", 0, "machine live port (Fanuc 8193, Siemens OPC UA 4840)")
	user := flag.String("user", "", "Siemens login")
	pass := flag.String("pass", "", "Siemens password")
	seconds := flag.Int("seconds", 60, "how long to watch (0 = until Ctrl+C)")
	var nodes nodeList
	flag.Var(&nodes, "node", "PLC variable to watch (repeat; default: the sample's list)")
	flag.Parse()

	engine := map[string]int{"fanuc": model.EngineFanuc, "siemens": model.EngineSiemens}[strings.ToLower(*machineType)]
	if engine == 0 || *ip == "" || *port <= 0 {
		fmt.Println("give -type fanuc|siemens, -ip and -port")
		os.Exit(2)
	}
	if engine == model.EngineSiemens && (*user == "" || *pass == "") {
		fmt.Println("a Siemens machine needs -user and -pass")
		os.Exit(2)
	}
	if runtime.GOARCH != "386" {
		fmt.Println("the DLL is 32-bit: run with GOARCH=386")
		os.Exit(2)
	}
	if size := unsafe.Sizeof(cncBitValue{}); size != cncBitValueSize {
		fmt.Printf("CncBitValue is %d bytes, the DLL expects %d\n", size, cncBitValueSize)
		os.Exit(1)
	}
	if len(nodes) == 0 {
		nodes = defaultNodes[engine]
	}
	if engine == model.EngineSiemens {
		for _, file := range siemensCertificates {
			if _, err := os.Stat(file); err != nil {
				fmt.Printf("warning: %s not in the working folder, the NCU will refuse the login\n", file)
			}
		}
	}

	items := make([]cncBitValue, 0, len(nodes))
	fmt.Println("== passed to CNCSetBitWatch ==")
	for i, address := range nodes {
		item, err := bitItem(engine, address)
		if err != nil {
			fmt.Println(err)
			os.Exit(2)
		}
		items = append(items, item)
		fmt.Printf("  [%d] %-40s DataType=%d Num=%d Bit=%d NodePath=%q\n",
			i, address, item.DataType, item.Num, item.Bit, cString(item.NodePath[:]))
	}

	libDir, _ := filepath.Abs("Lib")
	libDirPointer, _ := syscall.UTF16PtrFromString(libDir)
	syscall.NewLazyDLL("kernel32.dll").NewProc("SetDllDirectoryW").Call(uintptr(unsafe.Pointer(libDirPointer)))
	dll := syscall.NewLazyDLL(filepath.Join(libDir, "CncCommunication.dll"))
	connectProc, disconnectProc := dll.NewProc("CNCConnect"), dll.NewProc("CNCdisconnect")
	setBitWatchProc, clearBitWatchProc := dll.NewProc("CNCSetBitWatch"), dll.NewProc("CNCClearBitWatch")
	for _, proc := range []*syscall.LazyProc{connectProc, disconnectProc, setBitWatchProc, clearBitWatchProc} {
		if err := proc.Find(); err != nil {
			fmt.Println("DLL:", err)
			os.Exit(1)
		}
	}

	var mu sync.Mutex
	var snapshotState snapshotHead
	snapshotState.IsConnected = -1
	snapshotCallbacks, bitCallbacks := 0, 0
	dataCallback := syscall.NewCallback(func(snapshot *snapshotHead) uintptr {
		if snapshot != nil {
			mu.Lock()
			snapshotState = *snapshot
			snapshotCallbacks++
			mu.Unlock()
		}
		return 0
	})
	errorCallback := syscall.NewCallback(func(code uintptr, message *byte) uintptr {
		fmt.Printf("%s DLL error %d: %s\n", time.Now().Format("15:04:05.000"), int32(code), goString(message))
		return 0
	})

	// The DLL overwrites the items every cycle and calls back with all of them, so only changes are printed.
	previous := map[int]string{}
	bitCallback := syscall.NewCallback(func(connected uintptr, pointer *cncBitValue, count uintptr) uintptr {
		if pointer == nil || count == 0 {
			return 0
		}
		received := append([]cncBitValue(nil), unsafe.Slice(pointer, int(count))...)
		mu.Lock()
		defer mu.Unlock()
		bitCallbacks++
		for i, item := range received {
			line := fmt.Sprintf("connected=%d value=%d status=%d", int16(connected), item.Value, item.Status)
			if previous[i] == line {
				continue
			}
			previous[i] = line
			fmt.Printf("%s [%d] %-40s %s -> %s\n", time.Now().Format("15:04:05.000"), i,
				itemName(engine, item), line, serverReading(engine, item))
		}
		return 0
	})

	if engine == model.EngineSiemens {
		os.Setenv("SIEMENS_USER", *user)
		os.Setenv("SIEMENS_PASS", *pass)
	}
	ipText, _ := syscall.BytePtrFromString(*ip)
	result, _, _ := connectProc.Call(uintptr(unsafe.Pointer(ipText)), uintptr(*port), dataCallback, errorCallback, uintptr(engine))
	if int32(result) < 0 {
		fmt.Printf("CNCConnect returned %d\n", int32(result))
		os.Exit(1)
	}
	defer disconnectProc.Call(uintptr(unsafe.Pointer(ipText)), uintptr(*port))

	// The bit watch rides on the CNCConnect connection, so it is set after it.
	result, _, _ = setBitWatchProc.Call(uintptr(unsafe.Pointer(ipText)), uintptr(*port),
		uintptr(unsafe.Pointer(&items[0])), uintptr(len(items)), bitCallback)
	runtime.KeepAlive(items)
	if int32(result) != 0 {
		fmt.Printf("CNCSetBitWatch returned %d\n", int32(result))
		os.Exit(1)
	}
	defer clearBitWatchProc.Call(uintptr(unsafe.Pointer(ipText)), uintptr(*port))
	fmt.Printf("== watching %s:%d (%s), Ctrl+C to stop ==\n", *ip, *port, model.EngineNames[engine])

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, os.Interrupt)
	var timeout <-chan time.Time
	if *seconds > 0 {
		timeout = time.After(time.Duration(*seconds) * time.Second)
	}
	status := time.NewTicker(10 * time.Second)
	defer status.Stop()
	for {
		select {
		case <-status.C:
			mu.Lock()
			fmt.Printf("%s snapshot %s, snapshot callbacks=%d, bit callbacks=%d (about 20/s expected while connected)\n",
				time.Now().Format("15:04:05.000"), connectionText(engine, snapshotState.IsConnected, snapshotState.ResultStatus),
				snapshotCallbacks, bitCallbacks)
			mu.Unlock()
		case <-stop:
			fmt.Println("stopped")
			return
		case <-timeout:
			fmt.Println("done")
			return
		}
	}
}
