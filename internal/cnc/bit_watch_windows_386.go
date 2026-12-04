//go:build windows && 386

package cnc

import (
	"fmt"
	"net"
	"runtime"
	"strconv"
	"sync"
	"syscall"
	"unsafe"
)

// cncBitValue matches the DLL's CncBitValue 1:1 (#pragma pack(8), x86, 144 bytes); the DLL fills Value and Status.
type cncBitValue struct {
	DataType int16
	Num      uint16
	Bit      int16
	_        [2]byte
	Value    int32
	Status   int16
	NodePath [maxNodePathLength + 1]byte
	_        [2]byte
}

const bitValueSize = 144

func newBitValue(item watchItem) cncBitValue {
	value := cncBitValue{DataType: item.DataType, Num: item.Num, Bit: item.Bit}
	copy(value.NodePath[:], item.NodePath)
	return value
}

// sameAddress reports whether value reads the same address as want (Value and Status aside).
func (value *cncBitValue) sameAddress(want *cncBitValue) bool {
	return value.DataType == want.DataType && value.Num == want.Num && value.Bit == want.Bit && value.NodePath == want.NodePath
}

// watchEntry is one item of a connection's watch list and the subscription its value goes to.
type watchEntry struct {
	subscription *VariableSubscription
	node         VariableNode
	engine       int
}

// bitWatch is the list last given to CNCSetBitWatch (entries[i] is items[i]); it keeps items alive while the DLL reads them.
type bitWatch struct {
	entries []watchEntry
	items   []cncBitValue
}

// watchSubscription is one subscriber's nodes on a controller (the PLC worker, a node test).
type watchSubscription struct {
	subscription *VariableSubscription
	engine       int
	nodes        []VariableNode
	items        []watchItem // items[i] reads nodes[i]; nodes the DLL cannot read are not here
}

// watchedController is everything subscribed on one ip:port; slot is nil while the CNC collector has no connection.
type watchedController struct {
	ip            string
	port          int
	applyMu       sync.Mutex // one CNCSetBitWatch at a time per controller, in order
	slot          *slot
	subscriptions []*watchSubscription
}

// bitWatches hands each controller's union of subscriptions to its CNC connection, because the DLL keeps one list per connection.
type bitWatches struct {
	setProc   *syscall.LazyProc
	clearProc *syscall.LazyProc

	mu          sync.Mutex
	controllers map[string]*watchedController // by ip:port
}

func newBitWatches(dll *syscall.LazyDLL) *bitWatches {
	return &bitWatches{setProc: dll.NewProc(setBitWatchExport), clearProc: dll.NewProc(clearBitWatchExport),
		controllers: map[string]*watchedController{}}
}

// findOrAddController returns the controller at ip:port, created when missing; the caller holds mu.
func (watches *bitWatches) findOrAddController(ip string, port int) *watchedController {
	key := net.JoinHostPort(ip, strconv.Itoa(port))
	controller := watches.controllers[key]
	if controller == nil {
		controller = &watchedController{ip: ip, port: port}
		watches.controllers[key] = controller
	}
	return controller
}

// subscribe adds nodes to target's bit watch; unreadable nodes get their reason at once, the rest "not connected" until there is a connection.
func (watches *bitWatches) subscribe(target Target, nodes []VariableNode) (*VariableSubscription, error) {
	if err := watches.setProc.Find(); err != nil {
		return nil, fmt.Errorf("cnc: the DLL has no bit watch: %w", err)
	}
	if err := watches.clearProc.Find(); err != nil {
		return nil, fmt.Errorf("cnc: the DLL has no bit watch: %w", err)
	}
	subscription := NewVariableSubscription(nil)
	watched := &watchSubscription{subscription: subscription, engine: target.Engine}
	for _, node := range nodes {
		item, problem := watchItemOf(target.Engine, node.NodeID)
		if problem != "" {
			subscription.PublishValue(VariableValue{Label: node.Label, NodeID: node.NodeID, Status: problem})
			continue
		}
		watched.nodes = append(watched.nodes, node)
		watched.items = append(watched.items, item)
	}

	watches.mu.Lock()
	controller := watches.findOrAddController(target.IP, target.Port)
	controller.subscriptions = append(controller.subscriptions, watched)
	connected := controller.slot != nil
	watches.mu.Unlock()
	subscription.stop = func() { watches.unsubscribe(controller, watched) }

	if !connected {
		for _, node := range watched.nodes {
			subscription.PublishValue(unreachableValue(node, "the CNC collector has not connected this machine (yet)"))
		}
	}
	watches.sendWatchList(controller)
	return subscription, nil
}

// unsubscribe takes watched off its controller and sets the rest again.
func (watches *bitWatches) unsubscribe(controller *watchedController, watched *watchSubscription) {
	watches.mu.Lock()
	for index, candidate := range controller.subscriptions {
		if candidate == watched {
			controller.subscriptions = append(controller.subscriptions[:index], controller.subscriptions[index+1:]...)
			break
		}
	}
	watches.mu.Unlock()
	watches.sendWatchList(controller)
}

// attachConnection binds a just-connected slot and sets its list; the DLL calls back only once the controller answers, so subscribers hear they wait.
func (watches *bitWatches) attachConnection(ip string, port int, callbackSlot *slot) {
	watches.mu.Lock()
	controller := watches.findOrAddController(ip, port)
	controller.slot = callbackSlot
	subscriptions := append([]*watchSubscription(nil), controller.subscriptions...)
	watches.mu.Unlock()
	for _, watched := range subscriptions {
		for _, node := range watched.nodes {
			watched.subscription.PublishValue(unreachableValue(node, "the CNC connection is open; waiting for the controller's first PLC values"))
		}
	}
	watches.sendWatchList(controller)
}

// detachConnection clears the slot's bit watch before CNCdisconnect, so late callbacks are dropped, and tells subscribers their nodes are not read.
func (watches *bitWatches) detachConnection(ip string, port int, callbackSlot *slot) {
	watches.mu.Lock()
	controller := watches.findOrAddController(ip, port)
	watches.mu.Unlock()

	controller.applyMu.Lock()
	defer controller.applyMu.Unlock()
	watches.mu.Lock()
	if controller.slot != callbackSlot {
		watches.mu.Unlock()
		return
	}
	controller.slot = nil
	subscriptions := append([]*watchSubscription(nil), controller.subscriptions...)
	watches.mu.Unlock()

	callbackSlot.watch.Store(nil)
	watches.callCNCClearBitWatch(controller)
	for _, watched := range subscriptions {
		for _, node := range watched.nodes {
			watched.subscription.PublishValue(unreachableValue(node, "the CNC connection closed; the collector reconnects"))
		}
	}
}

// sendWatchList hands the controller's current list to the DLL (cleared when empty); it does nothing while there is no CNC connection.
func (watches *bitWatches) sendWatchList(controller *watchedController) {
	controller.applyMu.Lock()
	defer controller.applyMu.Unlock()
	watches.mu.Lock()
	callbackSlot := controller.slot
	watch := &bitWatch{}
	for _, watched := range controller.subscriptions {
		for index, node := range watched.nodes {
			watch.entries = append(watch.entries, watchEntry{subscription: watched.subscription, node: node, engine: watched.engine})
			watch.items = append(watch.items, newBitValue(watched.items[index]))
		}
	}
	watches.mu.Unlock()
	if callbackSlot == nil {
		return
	}

	// Stored first: callbacks of the old list no longer match an entry's address and are dropped.
	callbackSlot.watch.Store(watch)
	if len(watch.items) == 0 {
		watches.callCNCClearBitWatch(controller)
		return
	}
	ip, err := cStrings(controller.ip)
	if err != nil {
		return
	}
	result, _, _ := watches.setProc.Call(uintptr(unsafe.Pointer(ip[0])), uintptr(controller.port),
		uintptr(unsafe.Pointer(&watch.items[0])), uintptr(len(watch.items)), callbackSlot.bitCallback)
	runtime.KeepAlive(ip)
	if code := int32(result); code != 0 {
		reason := fmt.Sprintf("the DLL refused the PLC variable list (%s returned %d)", setBitWatchExport, code)
		for _, entry := range watch.entries {
			entry.subscription.PublishValue(unreachableValue(entry.node, reason))
		}
	}
}

func (watches *bitWatches) callCNCClearBitWatch(controller *watchedController) {
	if ip, err := cStrings(controller.ip); err == nil {
		watches.clearProc.Call(uintptr(unsafe.Pointer(ip[0])), uintptr(controller.port))
		runtime.KeepAlive(ip)
	}
}

// onBits runs on the DLL thread every 50 ms; it must not block, and a panic is swallowed because it would unwind through the DLL.
func (callbackSlot *slot) onBits(connected uintptr, items *cncBitValue, count uintptr) {
	defer func() { _ = recover() }()
	watch := callbackSlot.watch.Load()
	if watch == nil || items == nil {
		return
	}
	received := unsafe.Slice(items, int(count))
	reachable := int16(connected) == 1
	for index := range min(len(received), len(watch.entries)) {
		item := &received[index]
		if !item.sameAddress(&watch.items[index]) {
			continue
		}
		entry := watch.entries[index]
		entry.subscription.PublishValue(bitValueOf(entry.node, entry.engine, item.Value, item.Status, reachable))
	}
}
