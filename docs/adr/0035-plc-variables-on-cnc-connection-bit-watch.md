# 0035. Read PLC variables through the DLL's bit watch on the machine's CNC connection (CNCSetBitWatch)

- **Date:** 2026-12-04
- **Status:** Proposed (supersedes [0034](0034-plc-variables-through-dll-readanybitdata.md))

## Context

ADR 0034 assumed two DLL exports that subscribe one PLC bit each (`ReadAnyBitData`, `SiemensReadAnyBit`), each calling back with a subscription id. The DLL that shipped does not work that way (vendor sample `main.go`, `Go_CNC_Bit_Reading_Guide.pdf`, `scripts/plcwatch`):

```c
int  CNCSetBitWatch(const char* ip, int port, CncBitValue* items, int count, OnBits cb);  // 0 = set; again = replace the list
void CNCClearBitWatch(const char* ip, int port);
void OnBits(int16_t connected, CncBitValue* items, int count);   // every 50 ms, changed or not
// CncBitValue (144 bytes): DataType, Num, Bit (Fanuc PMC area / byte / bit, -1 = whole byte),
//                          Value, Status (0 = read), NodePath[128] (Siemens node id)
```

- The bit watch runs **on the connection `CNCConnect` opened** for the machine (keyed by ip:port, no second connection, no login of its own) and must be set after it.
- One list per connection: a second `CNCSetBitWatch` replaces the first. The callback gets the whole list back in the order passed, Value and Status filled, and carries no machine id.
- `SiemensReadAnyBit` does not exist; `ReadAnyBitData` is a read-once function with other arguments. Calling them as 0034 assumed would fail (Siemens) or misread (Fanuc).

Tested against this DLL while doing it: `CNCConnect` returns 0 on success (not an id), connecting the same ip:port again replaces the callbacks, and `CNCdisconnect` takes `(ip, port)`. The server called `CNCdisconnect(id)` = `CNCdisconnect(0)`, which disconnects nothing: the DLL kept calling back into a freed callback slot, which the next machine to connect then received.

## Decision

- **The PLC reader stays as it is** (`internal/monitor/plc_worker.go`, `plc_collector.go`, `PLC_ENABLED`, `plc.StatusBoard`, diagnostics, PLC node IDs page, node test): it still calls `cnc.VariableSubscriber.SubscribeVariables(target, nodes)` once per machine. Only the driver behind it changes.
- **`internal/cnc/bit_watch_windows_386.go`** keeps every subscription per controller (ip:port) and hands their **union** to `CNCSetBitWatch` of the CNC collector's connection: when a subscription starts or ends (the PLC worker, a node test, a reload), and on every `CNCConnect` (`attachConnection`). Before `CNCdisconnect` it calls `CNCClearBitWatch` (`detachConnection`). So the PLC worker and a node test of the same machine share one list, and the list survives the CNC worker's reconnects without the PLC worker noticing.
- **One more callback per slot** (snapshot, error, bit watch): the bit callback carries no machine id, like the snapshot one. Go allows 2,000 callbacks per process, so `CNC_SLOTS` max goes from 990 to **660** machines per server.
- **Matching a value to its variable:** item `i` of a callback is entry `i` of the list last set, and only when the item still reads that address (DataType / Num / Bit / NodePath); a late callback of an older list is dropped.
- **Values:** `connected = 0` → every node "not reachable" (the PLC worker marks the reader failed); Status ≠ 0 → the node's status (Siemens -1 = node not found); else the number (0 / 1 for a bit, 0..255 for a Fanuc byte, the node's value for Siemens). While the machine has no CNC connection, or it is open but the controller has not answered yet, every node reports that as "not reachable".
- **Stored like snapshot variables:** values arrive every 50 ms; the PLC worker keeps only changes (machine_variable_values + machine_telementry), and now also upserts every number each `LiveRefresh` (30 s) as the CNC worker does, so `updated_at` stays fresh.
- **Addresses:** Fanuc `F0.7` (bit) or `G12` (whole byte) of the areas the DLL reads, G F Y X A R T K C D (`cnc.ParsePMCAddress`, also the PUT check: whole bytes are now accepted, M / N / E / Z no longer); Siemens node ids as stored (≤ 127 characters, Bit -1).
- **Disconnect fixed:** `CNCdisconnect(ip, port)`.
- The node test (POST `/machines/{id}/plc-variables/test`) answers at once "not connected" when the CNC collector has no connection to the machine, instead of waiting 10 s.

## Alternatives considered

- **Read PLC variables in the CNC worker itself** (one worker, the values merged into the snapshot reading): the most direct use of "same connection", but it removes the PLC worker, its status board, diagnostics, node test and the fake-DLL integration test, and ties PLC errors to the snapshot loop. The driver-level union gives the same single connection with no change above the driver.
- **Let the PLC worker call `CNCSetBitWatch` itself:** it would replace the list of a node test (and the other way round), and lose it on every CNC reconnect.
- **One shared bit callback, machine found by the items pointer:** the pointer is the DLL's buffer, not documented; a slot of its own is what the snapshot already does.

## Consequences

- PLC values come only while the CNC collector holds the machine's connection (`CNC_ENABLED`, active, in `CNC_MACHINE_IDS`).
- A server holds at most 660 machines (was 990).
- Fanuc G12 is stored as read (inverted: feed override % = 255 − value); a variable that wants the percentage computes it on the screen.
- The callback signature and the 50 ms rate come from the vendor sample and guide; they are not in a header file.
- Siemens bits of a byte node (`/Plc/IB4` bit 0) are not addressable: a Siemens variable reads the node's own value (bit -1).
