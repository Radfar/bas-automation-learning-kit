# AHU-101 24-point Node-RED historian

This is an isolated Node-RED flow for testing the 24-point SCADA telemetry endpoint. It does not replace or modify the archived SAT-only Modbus flow.

## Safety boundary

- The flow tab is **disabled by default**.
- Its PostgreSQL connection is hard-coded to the disposable database name \`bas_learning_test\`.
- Do not change the connection to \`automation_platform\` during this test.
- The flow does not execute DDL or alter table structure.
- The flow polls the read-only Node.js SCADA API. It does not poll Modbus directly.
- No SQL migration is required for the existing historian.

## Required Node-RED palette

The archived SAT-only flow records \`node-red-contrib-postgresql\` version \`0.16.2\` and uses the \`postgresql\` node plus \`postgreSQLConfig\` configuration node. The new flow uses the same node types and numeric parameter-array interface (\`msg.params\`).

If the palette is missing, install \`node-red-contrib-postgresql\` from **Manage Palette → Install**, then restart Node-RED. The package supports numeric PostgreSQL parameters through \`msg.params\` and \`$1\`, \`$2\`, … placeholders; see the [package documentation](https://www.npmjs.com/package/node-red-contrib-postgresql).

## 1. Create a disposable database

In pgAdmin:
1. Connect to your local PostgreSQL server.
2. Right-click **Databases → Create → Database**.
3. Name it exactly \`bas_learning_test\`.
4. Create it. Do not select \`automation_platform\` or \`building_irrigation\`.

Open Query Tool on \`bas_learning_test\` and execute:

\`\`\`text
database/third-milestone/001_create_test_historian.sql
\`\`\`

The SQL script checks \`current_database()\` and stops unless the active database is exactly \`bas_learning_test\`. It creates a test-only \`public.point_history\` table matching the historian column contract.

## 2. Import and configure the flow

1. Open the Node-RED editor.
2. Use **Menu → Import → select a file**.
3. Import \`flows/node-red/ahu-24-point-historian.json\`.
4. Open the PostgreSQL configuration node named **Local PostgreSQL — bas_learning_test ONLY**.
5. Confirm host \`127.0.0.1\`, port \`5432\`, and database \`bas_learning_test\`.
6. Enter a PostgreSQL username and password with permission to insert into the historian table.
7. Deploy, but keep the flow tab disabled until the simulator, SCADA and target database are ready.

Credentials are not stored in the exported flow JSON. Node-RED stores configured credentials separately.

## 3. Start the simulated data path

Use three terminals:

**Terminal 1 — virtual AHU/DDC**
\`\`\`powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
\`\`\`

**Terminal 2 — Node.js SCADA**
\`\`\`powershell
node scada/server.js
\`\`\`

**Terminal 3 — Node-RED**
Start Node-RED using your normal local procedure and open its editor.

Verify that the HMI works at \`http://127.0.0.1:3000\` and that the read-only endpoint returns HTTP 200:

\`\`\`powershell
Invoke-RestMethod http://127.0.0.1:3000/api/telemetry
\`\`\`

Only then enable the **AHU-101 24-Point Historian (TEST)** flow tab and deploy.

## 4. Expected flow behavior

- Polls \`GET /api/telemetry\` every 250 ms.
- Processes only a new \`snapshot_id\` while communication state is \`CONNECTED\`.
- A full valid snapshot creates one parameterized insert statement containing 24 rows (168 bound parameters).
- Boolean points are stored as numeric 0/1.
- \`operating_mode\` is stored as its raw numeric register code 0–3.
- Analog values use the decoded engineering value and the point's declared unit.
- Each row keeps the source point's own quality string.
- Null, disabled, not-mapped and communication-lost values are skipped; they are never replaced with zero.
- STALE, SENSOR_FAULT and OUT_OF_RANGE values are retained if their decoded value is valid.
- A database failure releases the in-flight snapshot unconditionally in the Catch handler. The Catch node is scoped only to this PostgreSQL batch node, so it does not depend on custom message metadata surviving the PostgreSQL node's error path.
- Polls received while a batch is in flight are silently suppressed rather than generating a debug message every 250 ms.
- The SQL statement checks for an existing row with the same equipment, acquisition timestamp and point name. This protects against replay after a Node-RED restart without adding a production schema constraint.
- During Modbus loss, the endpoint retains the old snapshot ID but reports a disconnected communication state; the flow skips it. A new successful acquisition after recovery has a new ID.

The function-node guard prevents concurrent duplicate processing in one Node-RED runtime. The SQL \`NOT EXISTS\` check provides replay protection for previously inserted rows. Do not run multiple copies of this flow against the same table concurrently.

## 5. Verify the historian

Run this in pgAdmin Query Tool connected to \`bas_learning_test\`:

\`\`\`sql
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT point_name) AS distinct_points,
    MIN(recorded_at) AS first_sample,
    MAX(recorded_at) AS latest_sample
FROM public.point_history
WHERE equipment_id = 'AHU-101';
\`\`\`

Inspect the latest acquisition batch:

\`\`\`sql
SELECT
    recorded_at,
    point_name,
    value,
    unit,
    quality,
    source_protocol
FROM public.point_history
WHERE equipment_id = 'AHU-101'
ORDER BY recorded_at DESC, point_name
LIMIT 30;
\`\`\`

Count points in each acquisition:

\`\`\`sql
SELECT recorded_at, COUNT(*) AS points_in_batch
FROM public.point_history
WHERE equipment_id = 'AHU-101'
GROUP BY recorded_at
ORDER BY recorded_at DESC
LIMIT 10;
\`\`\`

A fully available snapshot should produce 24 rows sharing one timestamp. A partial snapshot produces fewer rows. Repeated polls of the same snapshot ID must not create another batch.

## 6. Fault and recovery test

1. With the flow running, confirm that new batches are inserted.
2. Stop the Python simulator with Ctrl+C.
3. Confirm that the SCADA reports Modbus disconnection and that the historian stops adding rows for the retained snapshot.
4. Restart the simulator.
5. Confirm that a new snapshot ID is acquired and inserts resume.
6. Restart Node-RED while the simulator is running; confirm the latest already-inserted timestamp/point rows are not duplicated.

## 7. Automated mapper tests

From the repository root:

\`\`\`powershell
node --test scada/test_ahu_historian_flow.js
\`\`\`

These tests exercise the actual function code embedded in the importable Node-RED flow. They do not connect to PostgreSQL.

## Acceptance boundary

This milestone is not accepted until the user runs the flow against \`bas_learning_test\` and verifies the row counts, quality values, replay behavior and simulator stop/recovery behavior. The existing \`automation_platform.public.point_history\` SAT-only flow remains unchanged and is not a test target.
