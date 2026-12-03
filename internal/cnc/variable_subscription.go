package cnc

import (
	"fmt"
	"strconv"
	"strings"
	"sync"
)

// The DLL subscribes PLC / sensor variables one by one (ADR 0034): the PLC reader calls the export
// of the machine's engine once per variable, and the DLL then calls back with the value first and
// on every change. Nothing is polled. Snapshot fields still come from CNCConnect.
//
//	int ReadAnyBitData(const char* ip, int port, int adrType, int address, int bit,      // Fanuc PMC bit, e.g. F0.7 = 1, 0, 7
//	                   OnBit onValue, OnBitErr onError);
//	int SiemensReadAnyBit(const char* ip, int port, const char* user, const char* pass,  // Siemens node id, e.g. /PLC/I4.0
//	                      const char* nodeId, OnBit onValue, OnBitErr onError);
//	void __stdcall OnBit(int id, const char* value, int status);
//	void __stdcall OnBitErr(int id, int code, const char* message);
//
// Each returns a subscription id (>= 0), stopped with CNCdisconnect(id), or a negative code. The
// callbacks (shared by every subscription, so they carry the id) are not in the arguments the DLL
// team gave yet: they and the return value are assumed until the DLL ships (change them only here
// and in bit_subscription_windows_386.go). OnBit's status is variableStatusOK with the value as
// text, else a negative code with the reason in value.
const (
	fanucSubscribeName   = "ReadAnyBitData"
	siemensSubscribeName = "SiemensReadAnyBit"
)

// onValue status codes.
const (
	variableStatusOK          = 0
	variableStatusUnreachable = -1 // the DLL cannot reach the controller
	variableStatusBadNode     = -2 // the controller has no such node, or it may not be read
)

// Target is the controller variables are read from: the machine's live IP, port, CNC engine and
// login (Siemens).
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

// VariableSubscriber subscribes to a machine's PLC variables. *Driver does it through
// ReadAnyBitData / SiemensReadAnyBit; tests use a fake.
type VariableSubscriber interface {
	SubscribeVariables(target Target, nodes []VariableNode) (*VariableSubscription, error)
}

// SubscribeVariables asks the DLL for every node of target once; the values then arrive on the
// returned subscription until it is closed. It may block while the DLL connects.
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

// NewVariableSubscription creates an empty subscription that stop ends (the DLL driver's
// CNCdisconnect; a fake in tests).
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

// Close stops the subscription in the DLL. Later calls do nothing.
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

// variableValueOf converts one onValue callback: status and the value (or reason) text.
func variableValueOf(label, nodeID, text string, status int) VariableValue {
	value := VariableValue{Label: label, NodeID: nodeID}
	switch {
	case status == variableStatusOK && text == "":
		value.Status = "no value"
	case status == variableStatusOK:
		value.Value, value.IsText = valueOfText(text)
	case text == "":
		value.Status = "DLL status " + strconv.Itoa(status)
		value.Unreachable = status == variableStatusUnreachable
	default:
		value.Status, value.Unreachable = text, status == variableStatusUnreachable
	}
	return value
}

// valueOfText turns the DLL's value text into what the collector stores: a number (booleans 1 / 0)
// or, when it is neither, text.
func valueOfText(text string) (value Value, isText bool) {
	if number, err := strconv.ParseFloat(text, 64); err == nil {
		return Value{Number: number}, false
	}
	switch strings.ToLower(text) {
	case "true":
		return Value{Number: 1}, false
	case "false":
		return Value{Number: 0}, false
	}
	return Value{Text: text}, true
}
