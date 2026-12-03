//go:build windows && 386

package cnc

import (
	"fmt"
	"runtime"
	"sync"
	"syscall"
	"unsafe"

	"7th-sense-server/internal/model"
)

// bitNode is one subscribed PLC variable: the subscription its values go to, and its label / node id.
type bitNode struct {
	subscription *VariableSubscription
	label        string
	nodeID       string
}

// bitSubscriptions subscribes PLC variables one by one through the DLL's ReadAnyBitData (Fanuc)
// and SiemensReadAnyBit (signatures in variable_subscription.go). Every subscription calls back
// through one shared pair of callbacks with its subscription id, so the number of subscriptions is
// not bound by Go's ~2,000-callback limit; nodes maps the id to the variable.
type bitSubscriptions struct {
	fanucProc      *syscall.LazyProc
	siemensProc    *syscall.LazyProc
	disconnectProc *syscall.LazyProc
	valueCallback  uintptr
	errorCallback  uintptr

	mu      sync.Mutex
	nodes   map[int32]bitNode
	pending map[int32]VariableValue // values that arrived before their subscribe call returned
}

// newBitSubscriptions resolves the exports lazily (a DLL without them still collects snapshots) and
// creates the shared callbacks once for the process.
func newBitSubscriptions(dll *syscall.LazyDLL, disconnectProc *syscall.LazyProc) *bitSubscriptions {
	subscriptions := &bitSubscriptions{fanucProc: dll.NewProc(fanucSubscribeName), siemensProc: dll.NewProc(siemensSubscribeName),
		disconnectProc: disconnectProc, nodes: map[int32]bitNode{}, pending: map[int32]VariableValue{}}
	subscriptions.valueCallback = syscall.NewCallback(func(id, value, status uintptr) uintptr {
		subscriptions.onValue(int32(id), value, status)
		return 0
	})
	subscriptions.errorCallback = syscall.NewCallback(func(id, code, message uintptr) uintptr {
		subscriptions.onError(int32(id), code, message)
		return 0
	})
	return subscriptions
}

// subscribe calls the engine's export once per node. A node that cannot be subscribed gets its
// reason as a value (a malformed address only for that node; a DLL refusal as "not reachable");
// only when the DLL refused every node is it an error. Close stops every node with CNCdisconnect(id).
func (subscriptions *bitSubscriptions) subscribe(target Target, nodes []VariableNode) (*VariableSubscription, error) {
	var ids []int32
	subscription := NewVariableSubscription(nil)
	subscription.stop = func() { subscriptions.stop(ids) }

	refused := 0
	var lastErr error
	for _, node := range nodes {
		id, nodeProblem, err := subscriptions.subscribeNode(target, node)
		switch {
		case err != nil:
			lastErr = err
			refused++
			subscription.PublishValue(VariableValue{Label: node.Label, NodeID: node.NodeID, Status: err.Error(), Unreachable: true})
		case nodeProblem != "":
			subscription.PublishValue(VariableValue{Label: node.Label, NodeID: node.NodeID, Status: nodeProblem})
		default:
			ids = append(ids, id)
			subscriptions.register(id, bitNode{subscription: subscription, label: node.Label, nodeID: node.NodeID})
		}
	}
	if len(nodes) > 0 && refused == len(nodes) {
		subscription.Close()
		return nil, lastErr
	}
	return subscription, nil
}

// subscribeNode calls ReadAnyBitData (Fanuc) or SiemensReadAnyBit for node and returns the
// subscription id. nodeProblem says why the node itself cannot be subscribed (its address does not
// fit the engine); err is the DLL refusing the call (missing export or a negative result).
func (subscriptions *bitSubscriptions) subscribeNode(target Target, node VariableNode) (id int32, nodeProblem string, err error) {
	var result uintptr
	switch target.Engine {
	case model.EngineFanuc:
		address, ok := ParsePMCBitAddress(node.NodeID)
		if !ok {
			return 0, "not a Fanuc PMC bit address (e.g. F0.7)", nil
		}
		if err := subscriptions.fanucProc.Find(); err != nil {
			return 0, "", fmt.Errorf("cnc: %w", err)
		}
		texts, err := cStrings(target.IP)
		if err != nil {
			return 0, "", err
		}
		result, _, _ = subscriptions.fanucProc.Call(uintptr(unsafe.Pointer(texts[0])), uintptr(target.Port),
			uintptr(address.Type), uintptr(address.Address), uintptr(address.Bit),
			subscriptions.valueCallback, subscriptions.errorCallback)
		runtime.KeepAlive(texts)
	case model.EngineSiemens:
		if err := subscriptions.siemensProc.Find(); err != nil {
			return 0, "", fmt.Errorf("cnc: %w", err)
		}
		texts, err := cStrings(target.IP, target.Username, target.Password, node.NodeID)
		if err != nil {
			return 0, "", err
		}
		result, _, _ = subscriptions.siemensProc.Call(uintptr(unsafe.Pointer(texts[0])), uintptr(target.Port),
			uintptr(unsafe.Pointer(texts[1])), uintptr(unsafe.Pointer(texts[2])), uintptr(unsafe.Pointer(texts[3])),
			subscriptions.valueCallback, subscriptions.errorCallback)
		runtime.KeepAlive(texts)
	default:
		return 0, "PLC variables are read from Fanuc and Siemens controllers only", nil
	}
	id = int32(result)
	if id < 0 {
		return 0, "", fmt.Errorf("cnc: subscribe %s returned %d", node.NodeID, id)
	}
	return id, "", nil
}

// register binds id to node and hands on a value that arrived before the subscribe call returned.
func (subscriptions *bitSubscriptions) register(id int32, node bitNode) {
	subscriptions.mu.Lock()
	subscriptions.nodes[id] = node
	early, found := subscriptions.pending[id]
	delete(subscriptions.pending, id)
	subscriptions.mu.Unlock()
	if found {
		early.Label, early.NodeID = node.label, node.nodeID
		node.subscription.PublishValue(early)
	}
}

// stop forgets ids (late callbacks are dropped) and ends each subscription in the DLL.
func (subscriptions *bitSubscriptions) stop(ids []int32) {
	subscriptions.mu.Lock()
	for _, id := range ids {
		delete(subscriptions.nodes, id)
	}
	subscriptions.mu.Unlock()
	for _, id := range ids {
		subscriptions.disconnectProc.Call(uintptr(id))
	}
}

// onValue runs on the DLL thread for a variable's first value and every change:
// void OnBit(int32_t id, const char* value, int32_t status). It must not block; a panic is
// swallowed (it would unwind through the DLL).
func (subscriptions *bitSubscriptions) onValue(id int32, value, status uintptr) {
	defer func() { _ = recover() }()
	read := variableValueOf("", "", cstrAt(value), int(int32(status)))
	subscriptions.mu.Lock()
	node, found := subscriptions.nodes[id]
	if !found {
		subscriptions.pending[id] = read
	}
	subscriptions.mu.Unlock()
	if found {
		read.Label, read.NodeID = node.label, node.nodeID
		node.subscription.PublishValue(read)
	}
}

// onError runs on the DLL thread for a subscription error:
// void OnBitErr(int32_t id, int32_t code, const char* message).
func (subscriptions *bitSubscriptions) onError(id int32, code, message uintptr) {
	defer func() { _ = recover() }()
	subscriptions.mu.Lock()
	node, found := subscriptions.nodes[id]
	subscriptions.mu.Unlock()
	if found {
		node.subscription.PublishError(int(int32(code)), cstrAt(message))
	}
}
