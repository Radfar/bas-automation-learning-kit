# AHU-101 Browser SCADA / HMI

A read-only browser SCADA for the virtual AHU/DDC system. The Node.js backend is the Modbus TCP client; the browser receives normalized telemetry through Server-Sent Events (SSE).

## Current implementation

- AHU-101 overview with a simplified air-path graphic.
- Node.js Modbus TCP client implemented with Node.js built-in networking modules; no external npm packages are required.
- Polls the virtual DDC Modbus TCP server using FC04 (Read Input Registers), Unit ID 1, offset 0, quantity 1.
- Converts the mapped UINT16 Fahrenheit × 10 register value to °F for display.
- Displays the raw register value, engineering value, point quality, Modbus connection state and last successful read.
- Points not exposed by the current register map are explicitly labelled NOT MAPPED; the SCADA does not invent process values.
- Marks the last known supply-air temperature STALE after a communication failure and retries on the next polling cycle.
- Read-only operator display. No supervisory writes, alarm acknowledgement/reset or simulator fault injection are exposed.

## Run locally

Requirements:
- Python 3.10 or later.
- Node.js 18 or later.
- The Python environment used by the virtual AHU lab, with pyModbusTCP 0.3.0 installed.

Use two separate VS Code PowerShell terminals from the repository root.

### Terminal 1 — virtual AHU/DDC and Modbus TCP server

\`\`\`powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
\`\`\`

The server listens on 127.0.0.1:5020 by default. Keep this terminal running.

### Terminal 2 — Node.js SCADA backend

\`\`\`powershell
node scada/server.js
\`\`\`

Open the HMI:

\`\`\`text
http://127.0.0.1:3000
\`\`\`

The Node.js backend polls FC04 input register offset 0 every second and streams the acquired value to the browser. The backend logs each successful read and reports connection failures in the terminal.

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

\`\`\`powershell
$env:MODBUS_HOST = "127.0.0.1"
$env:MODBUS_PORT = "5020"
$env:MODBUS_POLL_INTERVAL_MS = "1000"
node scada/server.js
\`\`\`

## Data path

\`\`\`text
Virtual AHU process + DDC runtime
              |
              v
       Modbus TCP server
        127.0.0.1:5020
              |
          FC04 / 1 reg
              |
              v
     Node.js Modbus TCP client
              |
       Normalized telemetry
              |
              v
      Server-Sent Events
              |
              v
        Browser AHU HMI
\`\`\`

The browser never connects directly to the Modbus server or Python runtime.

## Implemented Modbus point

| Equipment | Point | Function | Offset | Quantity | Representation | HMI unit |
|---|---|---:|---:|---:|---|---|
| AHU-101 | Supply-air temperature | FC04 | 0 | 1 | UINT16, °F × 10 | °F |

For example, register value 570 represents 57.0 °F.

The Python Modbus server makes this point unavailable when the source measurement is faulted, stale, missing or has an unexpected unit. The current simulator reports Modbus exception 2 for an unavailable point. The Node.js client treats that response as an unsuccessful acquisition and marks the last value STALE (or BAD if no valid value has ever been received).

## Point availability and limitations

- Supply-air temperature is the only point currently mapped to the Modbus TCP interface.
- Other AHU points remain visible in the point monitor as NOT MAPPED. Their values are not synthesized by the Node.js backend.
- Fan command, fan proof, pressure-control status, valve/damper positions and alarm states are not yet available through this Modbus register map.
- The current HMI is read-only. No control writes are issued by the Node.js client.
- This is a virtual BAS integration environment. Do not connect it to live building equipment or safety systems.

## Verification

Run the Node.js Modbus client tests from the repository root:

\`\`\`powershell
node --test scada/test_modbus_tcp_client.js
\`\`\`

The test uses a local mock Modbus TCP server to verify a valid FC04 register response, a Modbus exception response and client-side request validation.

The Python end-to-end Modbus server regression test remains a separate, permanent test:

\`\`\`powershell
cd simulations/hvac-virtual-ddc
python test_modbus_tcp.py
\`\`\`

The Python test verifies the server-side register mapping, sensor-fault rejection, sensor recovery, stale-measurement rejection and stale-data recovery.

## Next engineering increments

1. Expand and review the AHU Modbus register map before exposing additional AHU points.
2. Add communication-quality and point-quality handling for each mapped point.
3. Add trend and alarm/event views based on verified acquired points.
4. Evaluate approved supervisory controls separately, including command validation and DDC acknowledgement.
5. Add VAV terminal integration after the AHU point map and data-acquisition boundary are stable.
