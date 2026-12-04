# 0034. Subscribe PLC variables through the CNC DLL (ReadAnyBitData / SiemensReadAnyBit), not an OPC UA library in Go

- **Date:** 2026-12-02
- **Status:** Superseded by [0035](0035-plc-variables-on-cnc-connection-bit-watch.md) (was Proposed; supersedes [0021](0021-opcua-plc-reader-gopcua.md), [0022](0022-plc-node-test-own-session.md), [0023](0023-plc-session-timeout-and-read-when-no-room.md))

## Context

PLC / sensor variables (source `plc`) were read by a second OPC UA client inside the server: `github.com/gopcua/opcua` wrapped in `internal/opcua` (ADR 0021), with its own sessions for the node test (ADR 0022) and its own subscription limits (ADR 0023). `CncCommunication.dll` already contains an OPC UA stack (open62541) and the Fanuc FOCAS library, and it is the component built to talk to the controllers. A second library meant a second session per Siemens machine, a second certificate path and a second set of connection rules.

The DLL has two exports that **subscribe** one PLC bit each: called once, the DLL then sends the value and every change, like `CNCConnect` sends the snapshot. The server never asks again for a value.

- Fanuc: `ReadAnyBitData(ip, port, type, address, bit)`, e.g. `(ip, port, 1, 0, 7)` = PMC bit **F0.7**.
- Siemens: `SiemensReadAnyBit(ip, port, user, password, nodeId)`, e.g. `("192.168.8.107", 4840, "JYOTI", "…", "/PLC/I4.0")`.

Snapshot fields keep coming from `CNCConnect`'s callback; only variables of source `plc` change reader.

## Decision

- **Remove gopcua and `internal/opcua`.** Every PLC value comes from the DLL.
- **Fanuc and Siemens.** PLC variables are read from both (`model.ReadsPLCVariables`, which replaced the Siemens-only `ReadsPLCOverOPCUA`): the collector, `VariableSources` (a Fanuc machine's plc variables move from the snapshot list to the PLC section of the diagnostics), the diagnostics and the PLC node IDs page / test follow it. The endpoint shown is `opc.tcp://ip:port` for Siemens, `ip:port` for Fanuc (`plc.Endpoint`).
- **One address field, two forms.** The PLC node IDs page stores in the same field a Siemens node id (`/PLC/I4.0`, or OPC UA `ns=2;s=…`, passed to the DLL as stored) or a Fanuc PMC bit address (`F0.7` = area letter, byte, bit 0–7; area letters → FOCAS type G0 F1 Y2 X3 A4 R5 T6 K7 C8 D9 M10 N11 E12 Z13, `cnc.ParsePMCBitAddress`). `dto.checkPlcNodeID` and the client's `nodeIdError` accept any of these; which one fits the machine is the DLL's answer (a Fanuc machine with a Siemens id gets "not a Fanuc PMC bit address" as the node's status).
- **Subscribe once per variable, no polling.** When a machine's PLC worker starts (or its variables / connection change) it loads every active PLC variable (`FindVariableConfig`, source `plc`) and subscribes each through the engine's export (`cnc.Driver.SubscribeVariables` → `bit_subscription_windows_386.go`). The DLL then calls back; Go only receives.
- **Assumed callbacks and return value** (the arguments the DLL team gave have no callback yet; written only in `variable_subscription.go` + `bit_subscription_windows_386.go`): both exports take `OnBit onValue, OnBitErr onError` after their arguments and return a subscription id (≥ 0), stopped with `CNCdisconnect(id)`, or a negative code. `void __stdcall OnBit(int id, const char* value, int status)` (`0` = value as text, `-1` controller not reachable, `-2` node not readable); `void __stdcall OnBitErr(int id, int code, const char* message)`. Because the callback carries the id, **one** callback pair serves every subscription (a map id → variable), so the number of PLC variables is not bound by Go's ~2,000-callback limit; a value that arrives before the subscribe call returns is kept and handed on once the id is known.
- **Worker**: only values / statuses that differ from the last one go on: live hub first, then `machine_variable_values` (and `machine_telementry` for a changed number), as before. A "not reachable" value or `OnBitErr` marks the reader failed in the status board; the subscriptions stay (the DLL reconnects). When the DLL refuses every variable the subscribe is retried with backoff (1 s doubling to 5 min). A variable / machine edit closes the subscriptions and subscribes the new list.
- **Node test** (`POST …/plc-variables/test`) subscribes the typed addresses the same way, takes the first value of each within 10 s (`plcNodeTestWait`) and closes them; the response shape is unchanged (`valueType`, `sourceTime`, `securityPolicy` stay empty).
- **`PLC_ENABLED` defaults to false.** The DLL in `Lib\` today has a `ReadAnyBitData` that reads once and returns the bit (no callback) and no `SiemensReadAnyBit`; with it the reader would get no values. Set `PLC_ENABLED=true` once the subscribing DLL is in `Lib\`. The PLC reader and the node test need the 32-bit build with the DLL loaded (`collector.LoadCNCDriver`, loaded once for both collectors and the service).
- **Unchanged**: the status board (moved to `internal/plc`, same fields and states), the diagnostics and PLC node IDs response shapes.
- Removed settings: `PLC_PUBLISH_INTERVAL_MS`, `PLC_SAMPLING_INTERVAL_MS`, `PLC_CONNECT_TIMEOUT_SEC`, `PLC_HEALTH_SEC`, `PLC_SESSION_TIMEOUT_SEC`, `PLC_POLL_INTERVAL_MS`.

## Alternatives considered

- **Keep gopcua for PLC variables:** two OPC UA clients per machine and duplicated connection logic; rejected, the DLL is the place for controller communication.
- **Poll the bit exports every second:** asks the controller for every value all the time and delays changes; rejected, the DLL pushes changes.
- **A callback slot per subscription (like `CNCConnect`'s):** needs no id in the callback, but one machine has tens of PLC variables, so the ~2,000-callback limit would be reached at a few dozen machines; rejected.
- **Separate address fields for Fanuc and Siemens:** clearer per engine, but needs a schema change; the existing `machine_variables.address` holds either form.

## Consequences

- One component talks to the controllers; values arrive when they change, nothing is polled.
- Each Fanuc / Siemens machine holds a DLL connection for the snapshot and one DLL subscription per PLC variable.
- Only bits are read: a variable whose value is a number (e.g. a REAL pressure) needs a read the DLL does not offer yet.
- Fanuc machines read the Siemens default node ids (ADR 0020) until their Fanuc bit addresses are entered on the PLC node IDs page; until then those variables show "not a Fanuc PMC bit address".
- No PLC reading on a 64-bit build (it used to work there).
- Tests use a fake `cnc.VariableSubscriber`, which also checks that the server subscribes once and never asks again.
