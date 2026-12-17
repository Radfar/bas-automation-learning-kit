# AHU-101 Browser SCADA / HMI

A read-only browser SCADA for the virtual AHU/DDC system. The Node.js backend is the Modbus TCP client; the browser receives normalized telemetry through Server-Sent Events (SSE).

## Current implementation

- Equipment-centred AHU-101 HMI with a schematic cutaway showing the mixing section, dampers, filter, cooling coil and supply fan.
- Live measurements and actuator feedback are positioned beside the relevant process sections; Feedback, Control and Alarms are grouped in dedicated operator panels.
- Point-level quality is reflected in the live graphic readouts and retained in the complete 24-point Modbus monitor.
- Node.js Modbus TCP client implemented with Node.js built-in networking modules; no external npm packages are required.
- Polls the virtual DDC Modbus TCP server using FC04 (Read Input Registers), Unit ID 1, offset 0, quantity 48.
- Decodes 24 AHU process/controller values and their 24 companion quality registers.
- Applies the documented UINT16, INT16, boolean and enum encodings and engineering-unit scaling.
- Displays point value, raw register, engineering unit, point quality and data-register offset.
- Displays resolved operating mode, fan commands/proof, alarm states and both control-loop states.
- Keeps transport communication state separate from point-level quality. A failed acquisition marks retained values STALE; before the first successful read, points report COMMUNICATION_LOST.
- Points disabled or reserved by the source are not converted into fabricated values.
- Read-only operator display. No supervisory writes, alarm acknowledgement/reset or simulator fault injection are exposed.

## Run locally

Requirements:
- Python 3.10 or later.
- Node.js 18 or later.
- The Python environment used by the virtual AHU lab, with pyModbusTCP 0.3.0 installed.

Use two separate VS Code PowerShell terminals from the repository root.

### Terminal 1 — virtual AHU/DDC and Modbus TCP server

```powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
```

The server listens on 127.0.0.1:5020 by default. Keep this terminal running.

### Terminal 2 — Node.js SCADA backend

```powershell
node scada/server.js
```

Open the HMI:

```text
http://127.0.0.1:3000
```

The Node.js backend polls FC04 offsets 0-47 every second and streams the acquired values to the browser. The backend logs the aggregate point-quality state and reports connection/acquisition failures in the terminal.

Press Ctrl+C in each terminal to stop the corresponding process.

### Configuration

| Variable | Default | Description |
|---|---:|---|
| SCADA_HOST | 127.0.0.1 | Node.js HTTP bind address |
| SCADA_PORT | 3000 | Browser SCADA HTTP port |
| MODBUS_HOST | 127.0.0.1 | Modbus TCP server address |
| MODBUS_PORT | 5020 | Modbus TCP server port |
| MODBUS_UNIT_ID | 1 | Modbus Unit ID |
| MODBUS_POLL_INTERVAL_MS | 1000 | Polling interval |
| MODBUS_TIMEOUT_MS | 3000 | TCP connect / Modbus response timeout |

Example PowerShell override:

```powershell
$env:MODBUS_HOST = "127.0.0.1"
$env:MODBUS_PORT = "5020"
$env:MODBUS_POLL_INTERVAL_MS = "1000"
node scada/server.js
```

## Read-only telemetry API

The backend also exposes the latest successful decoded snapshot for the separate Node-RED historian flow:

- `GET http://127.0.0.1:3000/api/telemetry`
- HTTP 200: latest 24-point snapshot, including `snapshot_id`.
- HTTP 503: no successful Modbus acquisition has completed yet.
- HTTP 405: method other than GET.

The `snapshot_id` changes only after a successful 48-register read. Node-RED can poll this endpoint and de-duplicate by ID without issuing its own Modbus requests. The endpoint is read-only and uses the same HTTP bind address as the HMI. The default loopback binding is intentional; do not expose this unauthenticated endpoint to an untrusted network.

The complete point-to-historian mapping, value encodings, quality behavior, batch-write design and acceptance criteria are documented in [the AHU 24-point historian contract](../exercises/ahu-24-point-historian-design.md). The existing SAT-only Node-RED flow remains unchanged until the expanded flow has passed separate testing.

## Data path

```text
Virtual AHU process + DDC runtime
              |
              v
       Modbus TCP server
        127.0.0.1:5020
              |
       FC04 / 48 registers
              |
              v
     Node.js Modbus TCP client
              |
    Decode 24 values + 24 qualities
              |
       Normalized telemetry
              |
              v
      Server-Sent Events
              |
              v
        Browser AHU HMI
```

The browser never connects directly to the Modbus server or Python runtime.

## Implemented FC04 data block

The active executable map is documented in [the virtual AHU lab README](../simulations/hvac-virtual-ddc/README.md). Offsets are zero-based. The first 24 registers contain process/controller values; offsets 24-47 contain the quality code for the corresponding data offset.

| Offset | Point | Wire representation |
|---:|---|---|
| 0 | Supply-air temperature | UINT16, °F × 10 (legacy) |
| 1 | Mixed-air temperature | INT16, °C × 10 |
| 2 | Fan speed feedback | UINT16, % × 10 |
| 3 | Supply airflow | UINT16, m³/s × 1000 |
| 4 | Outdoor airflow | UINT16, m³/s × 1000 |
| 5 | Duct static pressure | UINT16, Pa |
| 6 | Filter differential pressure | UINT16, Pa |
| 7 | Cooling-valve position feedback | UINT16, % × 10 |
| 8 | Outdoor-air damper position feedback | UINT16, % × 10 |
| 9 | Return-air damper position feedback | UINT16, % × 10 |
| 10 | Fan run command | UINT16, 0/1 |
| 11 | Fan speed command | UINT16, % × 10 |
| 12 | Outdoor-air damper command | UINT16, % × 10 |
| 13 | Return-air damper command | UINT16, % × 10 |
| 14 | Cooling-valve command | UINT16, % × 10 |
| 15 | Fan proven | UINT16, 0/1 |
| 16 | Fan fail-to-start alarm | UINT16, 0/1 |
| 17 | Fan failure latched | UINT16, 0/1 |
| 18 | Alarm reset accepted | UINT16, 0/1 |
| 19 | Alarm reset rejected | UINT16, 0/1 |
| 20 | Duct-pressure loop active | UINT16, 0/1 |
| 21 | Supply-temperature loop active | UINT16, 0/1 |
| 22 | Critical sensor fault | UINT16, 0/1 |
| 23 | Resolved operating mode | UINT16 enum |

Quality code at offset N + 24:
- 0 GOOD
- 1 STALE
- 2 COMMUNICATION_LOST
- 3 SENSOR_FAULT
- 4 OUT_OF_RANGE
- 5 DISABLED
- 255 NOT_MAPPED (reserved)

Resolved operating mode: 0 UNKNOWN, 1 UNOCCUPIED, 2 OCCUPIED, 3 STANDBY.

The legacy SAT point remains UINT16 °F × 10 at FC04 offset 0. Node-RED continues to read FC04 offset 0, quantity 1; its historian flow and PostgreSQL database are not modified by this SCADA expansion.

## Point quality and communication behavior

The quality registers describe the DDC/source point at the time of the successful Modbus read. The Node.js acquisition layer separately tracks connection state and last successful read time.

- A successful 48-register response is decoded as one coherent snapshot.
- Point quality is retained individually; non-GOOD values are not silently promoted to GOOD.
- A communication failure after a successful poll marks retained values STALE while preserving their last source quality as diagnostic metadata.
- Before any successful poll, mapped points report COMMUNICATION_LOST.
- DISABLED and NOT_MAPPED values remain unavailable; the backend does not substitute zero.
- An invalid boolean encoding is treated as OUT_OF_RANGE even if the source quality register says GOOD.

## Verification

Run the Node.js tests from the repository root:

```powershell
node --test scada/test_modbus_tcp_client.js scada/test_ahu_register_map.js scada/test_telemetry_api.js
```

The tests cover:
- Modbus TCP FC04 request/response parsing for the complete 48-register block.
- Existing single-register FC04 behavior and Modbus exception handling.
- UINT16 and signed INT16 decoding, engineering-unit scaling, boolean and mode decoding.
- Quality-block mapping, disabled/not-mapped values, invalid boolean encoding and malformed block rejection.

The Python end-to-end Modbus server regression test remains a separate, permanent test:

```powershell
cd simulations/hvac-virtual-ddc
python test_modbus_tcp.py
```

## Engineering boundaries

- Node.js SCADA acquisition is read-only. No Modbus write functions are issued.
- Node-RED remains the designated historian writer for the existing SAT stream.
- The Node.js SCADA backend does not write to PostgreSQL.
- Commands and controller outputs are monitored only; they are not supervisory write targets.
- All equipment and process behavior is simulated. Do not connect this environment to live building equipment or safety systems.

## Next engineering increments

1. Completed: expand the Python virtual AHU/DDC FC04 map to 48 registers.
2. Completed in this milestone: decode all 24 AHU values and quality registers in the Node.js backend and publish them through SSE.
3. Future: add verified trend and alarm/event views.
4. Future: implement and validate VAV-101 process/DDC integration.
5. Evaluate supervisory controls separately, only after command semantics, validation, DDC acknowledgement and security boundaries are designed and reviewed.
