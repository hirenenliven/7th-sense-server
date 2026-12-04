package cnc

import (
	"fmt"
	"strconv"
	"strings"
	"sync"

	"7th-sense-server/internal/model"
)

// Bit watch exports (ADR 0035); they run on the connection CNCConnect opened for the machine:
//
//	int  CNCSetBitWatch(const char* ip, int port, CncBitValue* items, int count, OnBits cb)  // 0 = set; again = replace the list
//	void CNCClearBitWatch(const char* ip, int port)
//	void OnBits(int16_t connected, CncBitValue* items, int count)  // every 50 ms: the list passed, same order, Value + Status filled
//
// The callback names no machine, so each connection has its own slot; item i is the variable passed
// at i and still carries its address, so a late callback of an older list is recognised and dropped.
const (
	setBitWatchExport   = "CNCSetBitWatch"
	clearBitWatchExport = "CNCClearBitWatch"
)

// siemensNodeNotFound is the bit watch Status of a Siemens node the controller does not have.
const siemensNodeNotFound = -1

// maxNodePathLength is the longest Siemens node id CncBitValue.NodePath holds (128 bytes with the NUL).
const maxNodePathLength = 127

// siemensNodeIDPrefix is the OPC UA namespace and string id kind of a Sinumerik node id. The DLL
// takes only the path after it ("/Plc/I4.0") and adds namespace 2 itself, as for its own snapshot
// nodes, so a stored "ns=2;s=/Plc/I4.0" sent whole is not found (status -1).
const siemensNodeIDPrefix = "ns=2;s="

// siemensRealSuffix is the data type suffix some stored Siemens node ids end with
// ("/Plc/DB9004.DBD8:REAL[1]"); the DLL does not find a node sent with it.
const siemensRealSuffix = ":REAL[1]"

// removeSiemensRealSuffix turns cutting siemensRealSuffix off a node id before it goes to the DLL
// on (true) or off (false); the stored node id keeps it either way.
const removeSiemensRealSuffix = true

// Target is the controller variables are read from: the machine's live IP and port (the CNC
// connection's key in the DLL) and CNC engine. The Siemens login is the one CNCConnect used; the
// bit watch takes none of its own.
type Target struct {
	IP       string
	Port     int
	Engine   int
	Username string
	Password string
}

// VariableNode is one variable to subscribe to: its label (the variable code) and node id.
type VariableNode struct {
	Label  string
	NodeID string
}

// VariableValue is one value the DLL sent for a variable. Status is "" when Value holds the value
// (IsText says which of its fields), else why not; Unreachable is true when the controller itself
// could not be reached, not just this node.
type VariableValue struct {
	Label       string
	NodeID      string
	Value       Value
	IsText      bool
	Status      string
	Unreachable bool
}

// VariableSubscriber subscribes to a machine's PLC variables. *Driver adds them to the machine's
// bit watch; tests use a fake.
type VariableSubscriber interface {
	SubscribeVariables(target Target, nodes []VariableNode) (*VariableSubscription, error)
}

// SubscribeVariables adds every node to the bit watch of target's CNC connection; the values then
// arrive on the returned subscription (every 50 ms) until it is closed. The watch follows the
// connection: set again on every CNCConnect of the CNC collector, "not reachable" values while
// there is none. It returns an error only when the DLL has no bit watch.
func (driver *Driver) SubscribeVariables(target Target, nodes []VariableNode) (*VariableSubscription, error) {
	return driver.dll.subscribeVariables(target, nodes)
}

// VariableSubscription is one machine's variables subscribed in the DLL. The DLL thread
// publishes into it; the machine's worker waits on Signal and takes what arrived with TakeValues.
type VariableSubscription struct {
	mu     sync.Mutex
	values map[string]VariableValue // newest value per label since the last TakeValues
	stats  Stats
	signal chan struct{}
	stop   func()
	once   sync.Once
}

// NewVariableSubscription creates an empty subscription that stop ends (the DLL driver takes its
// nodes off the bit watch; a fake in tests).
func NewVariableSubscription(stop func()) *VariableSubscription {
	return &VariableSubscription{values: map[string]VariableValue{}, signal: make(chan struct{}, 1), stop: stop}
}

// Signal receives a value when values or an error arrived. Several arrivals before the worker
// wakes collapse into one.
func (subscription *VariableSubscription) Signal() <-chan struct{} {
	return subscription.signal
}

// TakeValues returns the newest value of each variable that arrived since the last call.
func (subscription *VariableSubscription) TakeValues() []VariableValue {
	subscription.mu.Lock()
	defer subscription.mu.Unlock()
	values := make([]VariableValue, 0, len(subscription.values))
	for _, value := range subscription.values {
		values = append(values, value)
	}
	clear(subscription.values)
	return values
}

// Stats returns the subscription's counters and last DLL error.
func (subscription *VariableSubscription) Stats() Stats {
	subscription.mu.Lock()
	defer subscription.mu.Unlock()
	return subscription.stats
}

// Close takes the subscription's nodes off the DLL's bit watch. Later calls do nothing.
func (subscription *VariableSubscription) Close() {
	subscription.once.Do(func() {
		if subscription.stop != nil {
			subscription.stop()
		}
	})
}

// PublishValue stores one value from the DLL (or a test) and wakes the worker. It never blocks:
// the DLL calls it on its own thread.
func (subscription *VariableSubscription) PublishValue(value VariableValue) {
	subscription.mu.Lock()
	subscription.values[value.Label] = value
	subscription.stats.Callbacks++
	subscription.mu.Unlock()
	subscription.wake()
}

// PublishError stores a DLL error and wakes the worker. It never blocks.
func (subscription *VariableSubscription) PublishError(code int, message string) {
	subscription.mu.Lock()
	subscription.stats.Errors++
	subscription.stats.LastError = fmt.Sprintf("%d: %s", code, message)
	subscription.mu.Unlock()
	subscription.wake()
}

func (subscription *VariableSubscription) wake() {
	select {
	case subscription.signal <- struct{}{}:
	default:
	}
}

// watchItem is one CncBitValue's address: what the bit watch reads for a variable.
type watchItem struct {
	DataType int16
	Num      uint16
	Bit      int16
	NodePath string
}

// watchItemOf turns a stored node id into the bit watch address for engine; problem says why it cannot be read ("" = it can).
func watchItemOf(engine int, nodeID string) (item watchItem, problem string) {
	switch engine {
	case model.EngineFanuc:
		address, ok := ParsePMCAddress(nodeID)
		if !ok {
			return watchItem{}, "not a Fanuc PMC address the DLL reads (areas " + pmcAreaLetters + ", e.g. F0.7 or G12)"
		}
		return watchItem{DataType: int16(address.Type), Num: uint16(address.Address), Bit: int16(address.Bit)}, ""
	case model.EngineSiemens:
		path := strings.TrimPrefix(nodeID, siemensNodeIDPrefix)
		if removeSiemensRealSuffix && len(path) >= len(siemensRealSuffix) &&
			strings.EqualFold(path[len(path)-len(siemensRealSuffix):], siemensRealSuffix) {
			path = path[:len(path)-len(siemensRealSuffix)]
		}
		if !strings.HasPrefix(path, "/") {
			return watchItem{}, "the DLL reads Siemens node paths only: /Plc/I4.0 or ns=2;s=/Plc/I4.0"
		}
		if len(path) > maxNodePathLength {
			return watchItem{}, fmt.Sprintf("a Siemens node id the DLL reads is 1-%d characters", maxNodePathLength)
		}
		return watchItem{Bit: -1, NodePath: path}, ""
	default:
		return watchItem{}, "PLC variables are read from Fanuc and Siemens controllers only"
	}
}

// bitValueOf converts one OnBits item for node into its value or the reason it has none.
func bitValueOf(node VariableNode, engine int, value int32, status int16, connected bool) VariableValue {
	read := VariableValue{Label: node.Label, NodeID: node.NodeID}
	switch {
	case !connected:
		read.Status, read.Unreachable = "the DLL does not reach the controller", true
	case status == siemensNodeNotFound && engine == model.EngineSiemens:
		read.Status = "node not found on the controller (DLL status -1)"
	case status != 0:
		read.Status = "DLL status " + strconv.Itoa(int(status))
	default:
		read.Value = Value{Number: float64(value)}
	}
	return read
}

// unreachableValue is node's value while its bit watch is not running.
func unreachableValue(node VariableNode, reason string) VariableValue {
	return VariableValue{Label: node.Label, NodeID: node.NodeID, Status: reason, Unreachable: true}
}
