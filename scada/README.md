# AHU-101 Browser SCADA / HMI

The first browser HMI slice displays live telemetry from the virtual AHU/DDC runtime.

## Current implementation

- AHU-101 overview with a simplified air-path graphic.
- Live fan command, fan speed feedback, speed-derived fan proof, duct static pressure, supply-air temperature, cooling valve and damper positions.
- DDC mode, control-loop status, blocking reason and fan-failure alarm indication.
- Point monitor that separates DDC commands from process-model feedback.
- Read-only operator display. Supervisory writes, alarm acknowledgement/reset and simulator fault injection are not exposed in this first slice.
- No external Node.js packages are required; the backend uses Node.js built-in modules.

## Run locally

Requirements:
- Python 3.10 or later (the current project tests use Python 3.12).
- Node.js 18 or later.

From the repository root:

```powershell
node scada/server.js
```

Open:

```text
http://127.0.0.1:3000
```

The Node.js server starts `simulations/hvac-virtual-ddc/scada_stream.py` as a child process. The Python process runs the existing AHU runtime and emits one JSON telemetry snapshot per second. Node.js streams the snapshots to the browser using Server-Sent Events (SSE).

If the `python` command is not available in PATH, set the executable explicitly before starting Node.js:

```powershell
$env:PYTHON_BIN = "C:\\Users\\YOUR_USER\\AppData\\Local\\Programs\\Python\\Python312\\python.exe"
node scada/server.js
```

Use the actual path returned by `python -c "import sys; print(sys.executable)"` on your computer.

Press Ctrl+C in the terminal to stop the SCADA server and simulator.

## Integration boundary — important

The current JSON-lines process bridge is a **temporary local integration adapter** so the first HMI can be exercised before the Modbus server is implemented. It is not the final protocol architecture.

Target architecture:

```text
Python AHU process + DDC
        |
   Modbus TCP server
        |
Node.js SCADA backend
        |
   WebSocket / SSE
        |
   Browser HMI
```

The browser never accesses the Python controller directly. The next integration stage will replace the temporary process bridge with a Modbus TCP client in the Node.js backend. The Modbus register map, including the legacy FC04 offset 0 supply-air-temperature point, remains the protocol contract.

## Point interpretation and limitations

- Internal values are displayed in SI units in this first screen.
- `fan_run_command` is the DDC request to run the fan.
- `fan_speed_feedback` is the simulated process feedback.
- `fan_proven` is currently derived from the fan-speed feedback threshold in the DDC. It is **not** an independent airflow switch and must not be labelled as measured airflow proof.
- OA/RA damper and cooling-valve positions are process-model feedback, not independent physical position transmitters.
- All telemetry is currently marked GOOD because this bridge reads the in-process simulator directly. Communication quality and stale-data handling will be added at the Modbus acquisition boundary.
- The HMI is read-only. Do not connect this teaching application to live building equipment or safety systems.

## Planned next increments

1. Implement and test the Python Modbus TCP server against the approved register map.
2. Replace the temporary JSON process bridge with a Node.js Modbus TCP client.
3. Add communication quality, stale-data detection and robust reconnect behavior.
4. Add trends and an alarm/event view.
5. Add approved supervisory controls with command validation and DDC acknowledgement.
6. Add a separate local simulator diagnostics/fault-injection panel. Protective inputs must not be writable through the normal operator HMI.
