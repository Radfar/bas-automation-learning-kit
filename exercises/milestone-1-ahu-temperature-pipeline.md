# Milestone 1 — AHU Supply-Air Temperature Historian

## Goal

Build one complete, read-only data-acquisition path:

\`\`\`text
Virtual AHU temperature
        |
        | Modbus TCP / FC04
        v
Node-RED Modbus client
        |
        | scale raw register / 10
        v
PostgreSQL point_history
        |
        | SQL query
        v
Grafana time-series panel
\`\`\`

The Python process is a simulated data source, Node-RED is the polling/data-acquisition layer, PostgreSQL is the historian, and Grafana is the visualization layer. This milestone does not require the paid CODESYS Modbus TCP Server SL.

## 1. Software requirements

- Python 3.10 or later
- Node.js LTS and Node-RED
- PostgreSQL and pgAdmin
- Grafana
- VS Code

All components can run locally on one Windows workstation. The virtual Modbus server binds to \`127.0.0.1\` and uses TCP port \`5020\`.

## 2. Modbus point definition

| Property | Value |
|---|---|
| Equipment | AHU-101 |
| Point | Supply-air temperature |
| Modbus area | Input Register |
| Function code | FC04 |
| Reference notation | 30001 |
| Zero-based offset | 0 |
| Data type | Unsigned 16-bit integer |
| Engineering unit | °F |
| Scaling | Raw value / 10 |
| Example | Raw 552 = 55.2 °F |
| Server | 127.0.0.1:5020 |
| Unit identifier | 1 |

The input register is read-only. No control output is exposed in this milestone.

## 3. Start the virtual Modbus server

Open the repository folder in VS Code, then choose **Terminal → New Terminal**. Run these commands in PowerShell:

\`\`\`powershell
cd simulations/modbus-ahutemp
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
python ahu_temperature_server.py
\`\`\`

Keep this terminal running. The server logs the simulated supply-air temperature once per second.

If PowerShell blocks virtual-environment activation, run this in the current terminal:

\`\`\`powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
\`\`\`

Open a second VS Code terminal to test Modbus:

\`\`\`powershell
cd simulations/modbus-ahutemp
.\.venv\Scripts\Activate.ps1
python test_modbus_read.py
\`\`\`

Expected output resembles:

\`\`\`text
FC04 Input Register 30001 (offset 0): raw=552, temperature=55.2 degF
\`\`\`

The exact value changes over time. If the read fails, confirm that the server terminal is still running and port 5020 is available.

## 4. Prepare PostgreSQL

1. Open pgAdmin and connect to your local PostgreSQL server.
2. Create a database named \`bas_learning\`.
3. Select that database, open **Query Tool**, and execute \`database/first-milestone/001_create_ahu_temperature_table.sql\`.
4. Confirm that \`public.point_history\` exists.

The Node-RED flow has placeholder credentials. Replace them in the PostgreSQL configuration node with a PostgreSQL login that can insert into \`point_history\`. Do not commit real passwords to GitHub. Later we will create separate least-privilege writer and reader roles.

## 5. Prepare Node-RED

Install these community nodes from **Menu → Manage palette → Install**:

- \`node-red-contrib-modbus\`
- \`node-red-contrib-postgresql\`

Then:

1. In Node-RED, choose **Menu → Import → select a file**.
2. Import \`flows/node-red/ahu-temperature-to-postgres.json\` from the repository.
3. Open **Virtual AHU Modbus TCP** and verify host \`127.0.0.1\`, port \`5020\`, Unit ID \`1\`.
4. Open **PostgreSQL - configure credentials** and set the database name, username and password. Save the configuration.
5. Deploy the flow.

The Modbus Read node polls Input Register offset 0 every second. The Function node converts the raw integer to °F and sends a parameterized SQL INSERT to PostgreSQL.

## 6. Verify data in pgAdmin

Run:

\`\`\`sql
SELECT recorded_at, equipment_id, point_name, numeric_value, engineering_unit
FROM public.point_history
ORDER BY recorded_at DESC
LIMIT 20;
\`\`\`

New AHU-101 rows should appear approximately once per second. Values should vary gently around 55 °F.

If rows are not appearing:
- check the Node-RED Debug sidebar for Modbus errors;
- verify the Python server is running;
- confirm the Modbus client uses Input Register, offset 0, quantity 1;
- verify the PostgreSQL database name and credentials;
- inspect the PostgreSQL node output and Node-RED runtime log.

## 7. Create the Grafana trend

1. Open Grafana and sign in to the local instance.
2. Add a PostgreSQL data source.
3. Configure host \`127.0.0.1:5432\`, database \`bas_learning\`, and a read-only database account.
4. Use **Save & test**.
5. Create a dashboard and add a Time series panel.
6. Use this query:

\`\`\`sql
SELECT
  recorded_at AS "time",
  numeric_value AS "Supply Air Temperature (°F)"
FROM public.point_history
WHERE equipment_id = 'AHU-101'
  AND point_name = 'supply_air_temperature'
  AND $__timeFilter(recorded_at)
ORDER BY recorded_at;
\`\`\`

Set the dashboard time range to **Last 15 minutes** and the field unit to **Fahrenheit (°F)**.

Use a separate read-only PostgreSQL account for Grafana. Grafana should query the historian; it should not write to the control system or database.

## 8. Acceptance criteria

- [ ] Python virtual AHU server starts without error.
- [ ] A Modbus FC04 read returns one unsigned register.
- [ ] The raw value is correctly scaled to °F.
- [ ] Node-RED polls the value automatically.
- [ ] PostgreSQL receives timestamped records.
- [ ] Grafana displays the temperature trend over time.
- [ ] Stopping the Python server produces a visible communication/data gap rather than fabricated new readings.

## Engineering notes

- The temperature waveform is synthetic and intended only to exercise acquisition, storage and trending.
- This is not a full AHU process model or a DDC control sequence.
- PostgreSQL is outside the controller's real-time control path. Loss of Node-RED, PostgreSQL or Grafana must not affect controller safety or control logic.
- Do not connect this teaching server to live building controls.
- The Modbus TCP server listens on localhost by default. Change the bind address only when you understand the network exposure.
- Node-RED palette nodes are third-party packages. Review package versions before using this flow in a teaching deployment.
