# AHU-101 24-point Node-RED historian

This importable flow sends the 24-point AHU telemetry snapshot from the Node.js SCADA API to the existing PostgreSQL historian table. It does not replace or modify the original SAT-only Modbus flow.

## Safety and target

- The flow tab is **disabled by default**.
- The PostgreSQL target is `127.0.0.1:5432/automation_platform`.
- The destination is the existing `public.point_history` table.
- No DDL, migration, table alteration, truncation or deletion is performed.
- The separate `building_irrigation` database is not accessed.
- The original SAT-only Node-RED flow remains unchanged.
- The flow reads telemetry from Node.js SCADA; it does not create a second Modbus polling path.

Before enabling, verify that `automation_platform.public.point_history` has the eight expected columns (`id`, `recorded_at`, `equipment_id`, `point_name`, `value`, `unit`, `quality`, `source_protocol`) and that the Node-RED PostgreSQL role has INSERT permission.

## Required Node-RED palette

The flow uses `node-red-contrib-postgresql` 0.16.2, with a `postgresql` node and `postgreSQLConfig` configuration node. It passes a parameterized query in `msg.query` and numeric parameters in `msg.params`.

If the palette is missing, install `node-red-contrib-postgresql` from **Manage Palette → Install**, then restart Node-RED. Credentials are not stored in the exported flow JSON; configure them in Node-RED.

## Import and configure

1. Open the Node-RED editor.
2. Use **Menu → Import → select a file**.
3. Import `flows/node-red/ahu-24-point-historian.json` from this repository.
4. Open **Local PostgreSQL — automation_platform**.
5. Set host `127.0.0.1`, port `5432`, database `automation_platform`, username `postgres` (or another role with INSERT permission), and that role's PostgreSQL password.
6. Deploy with the AHU historian tab still disabled.
7. Confirm that the PostgreSQL configuration shows the correct database and that the credentials authenticate before enabling the tab.

If updating an already-imported version, disable the old AHU historian tab first. Replace that tab with the latest version from this JSON rather than running two copies concurrently. Preserve the existing SAT-only flow. Re-enter PostgreSQL credentials if Node-RED asks for them after import.

## Start the simulated data path

**Terminal 1 — virtual AHU/DDC**
```powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
```

**Terminal 2 — Node.js SCADA**
```powershell
node scada/server.js
```

Verify the HMI at `http://127.0.0.1:3000` and confirm that this read-only endpoint returns HTTP 200:

```powershell
Invoke-RestMethod http://127.0.0.1:3000/api/telemetry
```

Only after the PostgreSQL connection is verified should you enable the **AHU-101 24-Point Historian** tab and deploy.

## Flow behavior

- Polls `GET /api/telemetry` every 250 ms.
- Processes only a new `snapshot_id` while communication state is `CONNECTED`.
- A full valid snapshot creates one parameterized INSERT statement containing 24 rows (168 bound parameters).
- Boolean points are stored as numeric 0/1; `operating_mode` is stored as raw enum code 0–3.
- Analog values use decoded engineering values and declared units.
- Each row preserves the source point's quality.
- Null, disabled, not-mapped and communication-lost values are skipped, never replaced with zero.
- STALE, SENSOR_FAULT and OUT_OF_RANGE values are retained when their decoded values are valid.
- The SQL statement uses `NOT EXISTS` on equipment ID, acquisition timestamp and point name to prevent replay duplicates after a Node-RED restart.
- A successful database response acknowledges the snapshot and releases the in-flight lock.
- A PostgreSQL error is caught by a Catch node scoped only to the historian PostgreSQL node. The error handler clears the in-flight lock unconditionally, because PostgreSQL error paths may not preserve custom message properties such as `msg._ahu24`. This allows the same snapshot to be retried after credentials or connectivity are corrected.
- Polls received while a batch is in flight are silently suppressed to avoid repeated debug messages every 250 ms.
- During Modbus loss, the retained snapshot is not inserted again. A new successful acquisition after recovery has a new snapshot ID.

Do not run multiple copies of this flow against the same table concurrently.

## Verify inserts

Run in pgAdmin Query Tool connected to `automation_platform`:

```sql
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT point_name) AS distinct_points,
    MIN(recorded_at) AS first_sample,
    MAX(recorded_at) AS latest_sample
FROM public.point_history
WHERE equipment_id = 'AHU-101';
```

Inspect the latest records:

```sql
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
```

Count points in each acquisition:

```sql
SELECT recorded_at, COUNT(*) AS points_in_batch
FROM public.point_history
WHERE equipment_id = 'AHU-101'
GROUP BY recorded_at
ORDER BY recorded_at DESC
LIMIT 10;
```

A fully available snapshot should produce 24 rows sharing one timestamp. Partial snapshots produce fewer rows. Repeated polls of the same snapshot ID must not create another batch.

## Fault and recovery test

1. Confirm that new AHU batches are inserted.
2. Stop the Python simulator with Ctrl+C.
3. Confirm that SCADA reports Modbus disconnection and the historian stops adding rows for the retained snapshot.
4. Restart the simulator and confirm that a new snapshot ID is acquired and inserts resume.
5. Restart Node-RED while the simulator is running; confirm that previously inserted timestamp/point rows are not duplicated.

## Automated mapper tests

From the repository root:

```powershell
node --test scada/test_ahu_historian_flow.js
```

These tests exercise the actual function code embedded in the importable Node-RED flow. They do not connect to PostgreSQL.

## Acceptance boundary

The flow is ready for local integration testing only after the user verifies PostgreSQL credentials, enables the flow, and confirms row counts, values, units, quality, replay protection and simulator stop/recovery behavior. No production-like schema change is part of this step.
