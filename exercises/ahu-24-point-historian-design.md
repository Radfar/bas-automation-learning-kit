# AHU-101 — 24-point historian contract

## Purpose and boundaries

This document defines the data contract between the Node.js SCADA acquisition service, Node-RED and the existing PostgreSQL historian.

```text
Virtual AHU/DDC
    | Modbus TCP, FC04 offsets 0-47
    v
Node.js SCADA
    | GET /api/telemetry (read-only JSON snapshot)
    v
Node-RED
    | validate, map, de-duplicate, batch INSERT
    v
automation_platform.public.point_history
```

Node.js remains the only Modbus client for the expanded AHU block. Node-RED must not create a second Modbus polling path for these 24 points. Node.js does not connect to PostgreSQL. The browser continues to use the existing Server-Sent Events stream.

All equipment and values are simulated. The API is read-only and binds to the SCADA HTTP listener, which defaults to `127.0.0.1:3000`. Keep it on loopback for this lab; do not expose this unauthenticated endpoint to an untrusted network.

## Snapshot API

- Method: `GET`
- URL: `http://127.0.0.1:3000/api/telemetry`
- Success: HTTP 200 with the latest successfully acquired 24-point snapshot.
- Before the first successful Modbus read: HTTP 503 with an explanatory JSON error.
- Other HTTP methods: HTTP 405; only GET is supported.
- The response includes `equipment_id`, `timestamp`, `snapshot_id`, `source_protocol`, `communication`, aggregate `quality`, `mode`, `alarms`, `loops` and the 24 named `points`.
- `snapshot_id` changes only after a successful 48-register acquisition. A repeated GET between acquisition cycles returns the same ID. A Modbus communication failure does not create a new historian sample.

The `timestamp` and `snapshot_id` identify the successful acquisition. Node-RED should poll more frequently than the SCADA acquisition interval (for example, every 250 ms), and process a snapshot only when its ID differs from the last processed ID. This avoids duplicate rows caused by polling faster than the one-second Modbus cycle.

## Point-to-historian mapping

The existing table contract is:

`public.point_history(id, recorded_at, equipment_id, point_name, value, unit, quality, source_protocol)`

The database generates `id`; `recorded_at` is supplied from the snapshot timestamp so all rows from one acquisition share the same timestamp. The other fields are populated as shown below.

| FC04 offset | Point key | Historian value | Unit | Notes |
|---:|---|---|---|---|
| 0 | `supply_air_temperature` | Decoded engineering value | `degF` | Legacy SAT scaling remains °F × 10 on the wire |
| 1 | `mixed_air_temperature` | Decoded signed engineering value | `degC` | INT16, °C × 10 |
| 2 | `fan_speed_feedback` | Decoded engineering value | `%` | % × 10 |
| 3 | `supply_airflow` | Decoded engineering value | `m3/s` | m³/s × 1000 |
| 4 | `outdoor_airflow` | Decoded engineering value | `m3/s` | m³/s × 1000 |
| 5 | `duct_static_pressure` | Decoded engineering value | `Pa` | Integer Pa |
| 6 | `filter_differential_pressure` | Decoded engineering value | `Pa` | Integer Pa |
| 7 | `cooling_valve_position` | Decoded engineering value | `%` | % × 10 |
| 8 | `outdoor_air_damper_position` | Decoded engineering value | `%` | % × 10 |
| 9 | `return_air_damper_position` | Decoded engineering value | `%` | % × 10 |
| 10 | `fan_run_command` | `0` or `1` | `bool` | false → 0; true → 1 |
| 11 | `fan_speed_command` | Decoded engineering value | `%` | % × 10 |
| 12 | `outdoor_air_damper_command` | Decoded engineering value | `%` | % × 10 |
| 13 | `return_air_damper_command` | Decoded engineering value | `%` | % × 10 |
| 14 | `cooling_valve_command` | Decoded engineering value | `%` | % × 10 |
| 15 | `fan_proven` | `0` or `1` | `bool` | false → 0; true → 1 |
| 16 | `fan_fail_to_start_alarm` | `0` or `1` | `bool` | false → 0; true → 1 |
| 17 | `fan_failure_latched` | `0` or `1` | `bool` | false → 0; true → 1 |
| 18 | `alarm_reset_accepted` | `0` or `1` | `bool` | false → 0; true → 1 |
| 19 | `alarm_reset_rejected` | `0` or `1` | `bool` | false → 0; true → 1 |
| 20 | `duct_pressure_loop_active` | `0` or `1` | `bool` | false → 0; true → 1 |
| 21 | `supply_temperature_loop_active` | `0` or `1` | `bool` | false → 0; true → 1 |
| 22 | `critical_sensor_fault` | `0` or `1` | `bool` | false → 0; true → 1 |
| 23 | `operating_mode` | Raw enum code `0..3` | `enum` | 0 UNKNOWN, 1 UNOCCUPIED, 2 OCCUPIED, 3 STANDBY |

For analog points, persist the decoded `point.value`. For booleans, convert the decoded JavaScript boolean to numeric 0/1 because the historian's `value` column is `double precision`. For `operating_mode`, persist `raw_register`, not the decoded label string; the raw code is numeric and lossless. The mode-code mapping above must be retained in the learning documentation and Grafana panel labels.

For every row:
- `equipment_id`: snapshot `equipment_id` (currently `AHU-101`).
- `point_name`: the point key from the mapping table.
- `quality`: the point's own quality string; do not replace it with aggregate snapshot quality.
- `source_protocol`: snapshot `source_protocol` (currently `Modbus TCP`).
- `recorded_at`: snapshot `timestamp`, shared by all rows in that snapshot.

## Quality, missing values and transport failures

The table's `value` column is `NOT NULL`. Therefore Node-RED must not invent a numeric value for a point whose decoded `value` is null. Skip that point for this sample. This applies to unavailable `DISABLED`, `NOT_MAPPED`, `COMMUNICATION_LOST` and invalid-value cases. A point with a valid retained numeric value and source quality `STALE`, `SENSOR_FAULT` or `OUT_OF_RANGE` may be stored with that exact point-level quality; do not relabel it GOOD.

If the Modbus transport fails, Node.js retains the previous snapshot and does not issue a new `snapshot_id`. Node-RED must not insert the retained stale snapshot again. This leaves a gap in the historian rather than creating false new measurements. A successful subsequent acquisition gets a new ID and resumes inserts.

A fully available, valid snapshot produces 24 rows. A snapshot with unavailable points produces fewer rows. Record the expected/actual row count in Node-RED debug output during commissioning.

## Node-RED flow design

Build a separate flow tab for the expanded historian. Leave the existing SAT Modbus-read flow deployed and unchanged until this path has passed acceptance.

1. **Inject** — repeat every 250 ms.
2. **HTTP request** — GET `http://127.0.0.1:3000/api/telemetry`, return a parsed JSON object. Treat HTTP 503 as “not ready yet”; do not write to PostgreSQL.
3. **Function: validate and expand snapshot** — require a non-empty `snapshot_id`, `communication.state === "CONNECTED"`, and a snapshot ID not already processed. Map the 24 points using the table above. Ignore null/non-finite values. Set all row timestamps from the same snapshot timestamp. Save the ID only after the PostgreSQL batch succeeds; do not mark it processed before the write.
4. **PostgreSQL batch insert** — insert all rows for one snapshot in one parameterized statement/transaction. Do not concatenate point values into SQL text. Use the parameter-binding interface supported by the installed PostgreSQL Node-RED node version; verify that interface with a disposable test database before targeting the existing historian.
5. **Debug/metrics** — report snapshot ID, inserted row count, skipped point count and database errors.

The PostgreSQL node's exact parameter message shape depends on the installed palette-node version. Confirm it before building the production flow; this design deliberately does not assume a particular version or modify database configuration.

## Sampling and storage estimate

At one successful sample per second, one fully populated AHU produces 24 rows/second, 1,440 rows/minute and 86,400 rows/day. This is appropriate for a short local learning lab. Before long-running use, define a retention policy, sampling interval and aggregation strategy. Do not change the existing table or retention settings as part of this implementation.

## Acceptance criteria

- [ ] `GET /api/telemetry` returns the latest decoded snapshot after a successful Modbus acquisition.
- [ ] The snapshot ID remains unchanged between successful acquisition cycles and during communication loss.
- [ ] Repeated HTTP reads of one snapshot produce no duplicate historian batch.
- [ ] All 24 point keys map to the documented historian names, numeric values and units.
- [ ] Boolean values are stored as 0/1; operating mode is stored as numeric enum code 0-3.
- [ ] Each point retains its own quality.
- [ ] Null/unavailable values are skipped rather than replaced with zero.
- [ ] One acquisition batch uses one timestamp and one parameterized database write.
- [ ] Simulator stop/restart produces a historian gap during loss and resumes after recovery.
- [ ] Existing SAT-only Node-RED flow remains operational and unchanged.

## Database safety

This design targets the already existing `automation_platform.public.point_history` table only after a disposable-database test and explicit review. No SQL migration is required by this contract. Do not execute the canonical equipment-model DDL, alter `public.point_history`, or access the separate `building_irrigation` database for this milestone.
