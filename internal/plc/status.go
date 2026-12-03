// Package plc keeps what each machine's PLC reader (internal/monitor/plc_worker.go) is doing, for
// the diagnostics and the PLC node IDs page. The reading itself goes through the CNC DLL's
// ReadAnyBitData / SiemensReadAnyBit (internal/cnc, ADR 0034); no database or protocol code here.
package plc

import (
	"maps"
	"net"
	"strconv"
	"sync"
	"time"

	"7th-sense-server/internal/model"
)

// Connection states of a machine's PLC reader (MachineStatus.State).
const (
	StateConnecting  = "connecting"   // before the first read round, or waiting to retry
	StateConnected   = "connected"    // the last read round reached the controller
	StateFailed      = "failed"       // the last read round could not reach the controller; retrying
	StateNoVariables = "no_variables" // nothing to read: no active PLC variable with a node id
)

// Endpoint is the address the DLL reads a machine's PLC variables from: the OPC UA address for a
// Siemens controller, else host:port (Fanuc FOCAS).
func Endpoint(engine *int, host string, port int) string {
	address := net.JoinHostPort(host, strconv.Itoa(port))
	if engine != nil && *engine == model.EngineSiemens {
		return "opc.tcp://" + address
	}
	return address
}

// NodeStatus is what the controller said about one node at its last read: Status "" while it is
// read, else why not (e.g. the node does not exist).
type NodeStatus struct {
	NodeID string    `json:"nodeId"`
	Status string    `json:"status"`
	At     time.Time `json:"at"`
}

// MachineStatus is what a machine's PLC reader is doing now, for the diagnostics.
type MachineStatus struct {
	State          string             `json:"state"`
	Endpoint       string             `json:"endpoint"`
	SecurityMode   string             `json:"securityMode"`
	SecurityPolicy string             `json:"securityPolicy"` // empty: the DLL does not report it
	ConnectedSince *time.Time         `json:"connectedSince"`
	LastError      string             `json:"lastError"`
	LastErrorAt    *time.Time         `json:"lastErrorAt"`
	LastChangeAt   *time.Time         `json:"lastChangeAt"`
	ChangeCount    int64              `json:"changeCount"`
	Nodes          map[int]NodeStatus `json:"-"` // by variable id
	UpdatedAt      time.Time          `json:"updatedAt"`
}

// StatusBoard keeps every machine's PLC reader status in memory: the PLC workers write it, the
// diagnostics read it. Safe for concurrent use; a nil board ignores writes and reads nothing.
type StatusBoard struct {
	mu       sync.Mutex
	machines map[int64]*MachineStatus
}

// NewStatusBoard creates an empty StatusBoard.
func NewStatusBoard() *StatusBoard {
	return &StatusBoard{machines: map[int64]*MachineStatus{}}
}

// Get returns a copy of the machine's status; false when no PLC worker reported it.
func (board *StatusBoard) Get(machineID int64) (MachineStatus, bool) {
	if board == nil {
		return MachineStatus{}, false
	}
	board.mu.Lock()
	defer board.mu.Unlock()
	status, found := board.machines[machineID]
	if !found {
		return MachineStatus{}, false
	}
	copied := *status
	copied.Nodes = maps.Clone(status.Nodes)
	return copied, true
}

// Update changes the machine's status under the lock (creating it first).
func (board *StatusBoard) Update(machineID int64, change func(status *MachineStatus)) {
	if board == nil {
		return
	}
	board.mu.Lock()
	defer board.mu.Unlock()
	status, found := board.machines[machineID]
	if !found {
		status = &MachineStatus{State: StateConnecting, Nodes: map[int]NodeStatus{}}
		board.machines[machineID] = status
	}
	change(status)
	status.UpdatedAt = time.Now()
}

// Remove forgets the machine (its worker stopped).
func (board *StatusBoard) Remove(machineID int64) {
	if board == nil {
		return
	}
	board.mu.Lock()
	defer board.mu.Unlock()
	delete(board.machines, machineID)
}
