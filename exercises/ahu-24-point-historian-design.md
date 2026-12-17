# AHU-101 — 24-point historian contract

## Purpose and boundaries

This document defines the data contract between the Node.js SCADA acquisition service, Node-RED and the PostgreSQL historian.

\`\`\`text
Virtual AHU/DDC
    | Modbus TCP, FC04 offsets 0-47
    v
Node.js SCADA
    | GET /api/telemetry (read-only JSON snapshot)
    v
Node-RED
    | validate, map, de-duplicate, batch INSERT
    v
PostgreSQL point_history
\`\`\`

Node.js remains the only Modbus client for the expanded AHU block. Node-RED must not create a second Modbus polling path for these 24 points. Node.js does not connect to PostgreSQL. The browser continues to use the existing Server-Sent Events stream.

All equipment and values are simulated. The API is read-only and binds to the SCADA HTTP listener, which defaults to \`127.0.0.1:3000\`. Keep it on loopback for this lab; do not expose this unauthenticated endpoint to an untrusted network.

## Snapshot API

- Method: \`GET\`
- URL: \`http://127.0.0.1:3000/api/telemetry\`
- Success: HTTP 200 with the latest successfully acquired 24-point snapshot.
- Before the first successful Modbus read: HTTP 503 with an explanatory JSON error.
- Other HTTP methods: HTTP 405; only GET is supported.
- The response includes \`equipment_id\`, \`timestamp\`, \`snapshot_id\`, \`source_protocol\`, \`communication\`, aggregate \`quality\`, \`mode\`, \`alarms\`, \`loops\` and the 24 named \`points\`.
- \`snapshot_id\` changes only after a successful 48-register acquisition. A repeated GET between acquisition cycles returns the same ID. A Modbus communication failure does not create a new historian sample.

The \`timestamp\` and \`snapshot_id\` identify the successful acquisition. Node-RED polls more frequently than the SCADA acquisition interval (250 ms versus the default 1000 ms Modbus cycle) and processes a snapshot only once.

## Point-to-historian mapping

The historian table contract is:

\`public.point_history(id, recorded_at, equipment_id, point_name, value, unit, quality, source_protocol)\`

The database generates \`id\`; \`recorded_at\` is supplied from the snapshot timestamp so all rows from one acquisition share the same timestamp.

| FC04 offset | Point key | Historian value | Unit | Notes |
|---:|---|---|---|---|
| 0 | \`supply_air_temperature\` | Decoded engineering value | \`degF\` | Legacy SAT scaling remains °F × 10 on the wire |
| 1 | \`mixed_air_temperature\` | Decoded signed engineering value | \`degC\` | INT16, °C × 10 |
| 2 | \`fan_speed_feedback\` | Decoded engineering value | \`%\` | % × 10 |
| 3 | \`supply_airflow\` | Decoded engineering value | \`m3/s\` | m³/s × 1000 |
| 4 | \`outdoor_airflow\` | Decoded engineering value | \`m3/s\` | m³/s × 1000 |
| 5 | \`duct_static_pressure\` | Decoded engineering value | \`Pa\` | Integer Pa |
| 6 | \`filter_differential_pressure\` | Decoded engineering value | \`Pa\` | Integer Pa |
| 7 | \`cooling_valve_position\` | Decoded engineering value | \`%\` | % × 10 |
| 8 | \`outdoor_air_damper_position\` | Decoded engineering value | \`%\` | % × 10 |
| 9 | \`return_air_damper_position\` | Decoded engineering value | \`%\` | % × 10 |
| 10 | \`fan_run_command\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 11 | \`fan_speed_command\` | Decoded engineering value | \`%\` | % × 10 |
| 12 | \`outdoor_air_damper_command\` | Decoded engineering value | \`%\` | % × 10 |
| 13 | \`return_air_damper_command\` | Decoded engineering value | \`%\` | % × 10 |
| 14 | \`cooling_valve_command\` | Decoded engineering value | \`%\` | % × 10 |
| 15 | \`fan_proven\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 16 | \`fan_fail_to_start_alarm\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 17 | \`fan_failure_latched\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 18 | \`alarm_reset_accepted\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 19 | \`alarm_reset_rejected\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 20 | \`duct_pressure_loop_active\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 21 | \`supply_temperature_loop_active\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 22 | \`critical_sensor_fault\` | \`0\` or \`1\` | \`bool\` | false → 0; true → 1 |
| 23 | \`operating_mode\` | Raw enum code \`0..3\` | \`enum\` | 0 UNKNOWN, 1 UNOCCUPIED, 2 OCCUPIED, 3 STANDBY |

For analog points, persist the decoded \`point.value\`. For booleans, convert the decoded JavaScript boolean to numeric 0/1 because the historian's \`value\` column is \`double precision\`. For \`operating_mode\`, persist \`raw_register\`, not the decoded label string; the raw code is numeric and lossless.

For every row:
- \`equipment_id\`: snapshot \`equipment_id\` (currently \`AHU-101\`).
- \`point_name\`: the point key from the mapping table.
- \`quality\`: the point's own quality string; do not replace it with aggregate snapshot quality.
- \`source_protocol\`: snapshot \`source_protocol\` (currently \`Modbus TCP\`).
- \`recorded_at\`: snapshot \`timestamp\`, shared by all rows in that snapshot.

## Quality, missing values and transport failures

The table's \`value\` column is \`NOT NULL\`. Node-RED must not invent a numeric value for a point whose decoded \`value\` is null. Skip that point for this sample. Disabled, not-mapped and communication-lost values are skipped. A point with a valid retained numeric value and source quality \`STALE\`, \`SENSOR_FAULT\` or \`OUT_OF_RANGE\` may be stored with that exact point-level quality; do not relabel it GOOD.

If the Modbus transport fails, Node.js retains the previous snapshot and does not issue a new \`snapshot_id\`. Node-RED also checks \`communication.state === "CONNECTED"\`, so it will not insert the retained stale snapshot again. A successful subsequent acquisition gets a new ID and resumes inserts.

## Implemented Node-RED flow

The importable flow is \`flows/node-red/ahu-24-point-historian.json\`. Its tab is disabled by default and its PostgreSQL connection is deliberately pinned to the disposable database \`bas_learning_test\`.

The flow uses the PostgreSQL node interface recorded in the existing archived SAT-only flow (\`node-red-contrib-postgresql\` 0.16.2): \`msg.query\` plus numeric \`msg.params\` with PostgreSQL \`$1\` placeholders. It performs one parameterized \`INSERT ... SELECT FROM (VALUES ...)\` statement per successful snapshot.

Replay protection has two layers:
1. Node-RED flow context blocks a snapshot already committed or currently in flight.
2. The SQL statement uses \`WHERE NOT EXISTS\` on equipment ID, acquisition timestamp and point name. This protects against replay after a Node-RED restart without adding a unique constraint or changing the existing table schema.

The flow acknowledges a snapshot only after the PostgreSQL node succeeds. On a database error, a Catch node scoped to the PostgreSQL batch node clears the in-flight lock unconditionally; this avoids depending on custom message metadata being preserved by the PostgreSQL node's error path. The next poll can then retry the same snapshot. Polls arriving while a batch is pending are silently suppressed to avoid repetitive debug output. If all points are unavailable, it acknowledges the empty snapshot without issuing a database statement. A full valid snapshot produces 24 rows; partial snapshots produce fewer rows.

See [the Node-RED test procedure](../../flows/node-red/README.md) for database setup, import, commissioning and fault/recovery checks. The disposable test-table DDL is [001_create_test_historian.sql](../../database/third-milestone/001_create_test_historian.sql). Do not point this flow at \`automation_platform\` during this milestone.

## Sampling and storage estimate

At one successful sample per second, one fully populated AHU produces 24 rows/second, 1,440 rows/minute and 86,400 rows/day. This is appropriate for a short local learning lab. Before long-running use, define a retention policy, sampling interval and aggregation strategy.

## Verification

Run the SCADA regression tests:

\`\`\`powershell
node --test scada/test_modbus_tcp_client.js scada/test_ahu_register_map.js scada/test_telemetry_api.js
\`\`\`

Run the Node-RED batch-builder tests:

\`\`\`powershell
node --test scada/test_ahu_historian_flow.js
\`\`\`

The automated batch-builder tests do not connect to PostgreSQL. The end-to-end historian acceptance still requires the user to run the imported flow against \`bas_learning_test\` and verify row counts, point values, units, quality, replay protection and simulator stop/recovery behavior.

## Database safety

The flow targets the disposable \`bas_learning_test\` database only. No SQL migration is applied to \`automation_platform.public.point_history\`; no change is made to the existing SAT-only Node-RED flow; and the separate \`building_irrigation\` database is not accessed.
