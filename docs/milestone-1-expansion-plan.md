# Milestone 1 — Expanded BAS and Industrial Automation Lab

## Decision record

**Status:** Detailed AHU/VAV design baseline completed; initial AHU process/DDC implementation is in progress.  
**Repository:** `bas-automation-learning-kit`  
**Database:** `automation_platform`

## Agreed architecture baseline

The AHU/VAV architecture and unit policy are recorded in the [Architecture Decision Record](08-hvac-engineering-design/architecture-decision-record.md). Key decisions are separate AHU and per-terminal VAV controllers, SI internal engineering values, customary initial HMI display units, explicit Modbus wire scaling, a Node.js supervisory backend, and an independent Node-RED historian path. The browser does not communicate directly with Modbus.

## Why Milestone 1 is being expanded

The first implementation proved that a basic read-only data-acquisition pipeline works. However, it currently demonstrates only one simulated AHU measurement. That is a useful starting point, but it is not yet a sufficiently representative BAS or industrial automation learning environment.

The decision is to return to Milestone 1, expand the simulated equipment and points, and mature the acquisition, historian, and visualization layers before resuming Milestone 2.

Milestone 2 (the canonical equipment/object model database migration) is **postponed**. Its current SQL migration must not be executed until the expanded Milestone 1 is stable and its requirements have been reviewed against the canonical YAML equipment templates.

## Implementation progress — current repository state

**Stage 1B is in progress.** The first executable AHU software slice has been added under [simulations/hvac-virtual-ddc](../simulations/hvac-virtual-ddc/README.md):

- Simplified SI-unit AHU air-side process model with bounded fan, damper and valve response.
- Reusable PID component with output limits and conditional-integral anti-windup.
- Initial AHU DDC mode resolution, master enable, protective start permissives, fan proof timeout, duct-pressure PID and SAT cooling PID.
- Cyclic runtime connecting DDC outputs to the process model.
- Virtual I/O sample layer with engineering units, monotonic timestamps, quality states, stale detection and local fault injection.
- 23 unit/integration tests passing in GitHub Actions (Python 3.12); the first test run exposed an incorrect immediate-response expectation, which was corrected and rerun successfully.

This is a partial implementation. The complete AHU sequence, fault/alarm lifecycle, Modbus mapping, legacy-register regression test and VAV implementation remain outstanding. The new simulation profile parameters are illustrative training assumptions, not real equipment selections.

## 1. Existing verified baseline — preserve it

The original working pipeline is preserved as an archived, reproducible learning exercise in [archive/legacy-ahutemp-modbus](../archive/legacy-ahutemp-modbus/README.md). Its original simulator and Node-RED flow are retained for student practice and future compatibility regression. The active expanded simulator is developed separately under `simulations/hvac-virtual-ddc/`.

The original pipeline architecture was:

```text
Python AHU Modbus TCP simulator
        |
        v
Node-RED (Modbus acquisition and conversion)
        |
        v
PostgreSQL — automation_platform
        |
        v
Grafana (historical visualization)
```

The verified first point is:

| Attribute | Current value |
|---|---|
| Equipment | `AHU-101` |
| Point | `supply_air_temperature` |
| Modbus function | FC04 — Read Input Registers |
| Register reference | 30001 |
| Zero-based offset | 0 |
| Raw representation | UINT16 |
| Scaling | Raw value / 10 |
| Engineering unit | °F (`degF`) |
| Simulator endpoint | `127.0.0.1:5020` |
| Unit ID | 1 |
| Polling interval | 1 second |

The existing PostgreSQL historian table is `public.point_history`. It contains the original Milestone 1 records and must be preserved. Do not drop, truncate, recreate, or rewrite this table as part of the expansion.

The separate database `building_irrigation` is outside this project scope and must never be modified by these exercises.

## 2. Expansion objectives

The expanded milestone should demonstrate more than simple telemetry. It should gradually cover:

- Multiple equipment types and multiple points per equipment.
- Measurements, status, alarms, setpoints, and supervisory commands.
- Clear separation between command/request, controller output, and physical or simulated feedback.
- Realistic process relationships and operating behavior in the simulator.
- Explicit engineering units, data types, register addresses, encoding, and scaling.
- Read-only acquisition first, followed by carefully controlled write exercises in the simulator.
- Historian queries and Grafana dashboards organized around equipment and process behavior.
- Communication quality, invalid data handling, and basic fault scenarios.

Modbus TCP remains the initial common protocol for this expansion. Other protocols remain part of the wider learning-kit roadmap, not a reason to complicate this milestone.

## 3. Agreed implementation sequence

### Stage 1A — Preserve and verify the existing AHU temperature pipeline

**Status:** Implemented and tested.

Keep the original single-point pipeline preserved as a reproducible legacy exercise. Its simulator and Node-RED flow are archived, not deleted. Use it as a reference and compatibility baseline while the expanded simulator is developed separately. Do not alter its historic database records or the separate `building_irrigation` database.

### Stage 1B — Expand the AHU

**Status: in progress — initial process/DDC/runtime foundation committed.**

Extend `AHU-101` into a more representative air-handling unit. The planned equipment functions and points include:

- Supply fan run request and running feedback.
- VFD speed/frequency command and feedback where modeled.
- Supply-air temperature (existing point).
- Duct static pressure.
- Filter differential pressure.
- Cooling valve command/position and feedback where appropriate.

The detailed point list, process behavior, Modbus register map, scaling and controller responsibilities are now documented. Implementation remains staged and must preserve the existing temperature register and history.

### Stage 1C — Add a VAV terminal

Add a pressure-independent, single-duct VAV terminal associated with the AHU. Include:

- Zone temperature and setpoint.
- Airflow measurement and active airflow setpoint.
- Minimum and maximum airflow limits.
- Damper output and position feedback.
- Occupancy state and, if implemented, temporary occupancy override.
- Optional hot-water reheat points.

The detailed local VAV DDC responsibilities, zone-demand logic, airflow-loop behavior, command semantics and point allocation are documented. The local controller owns the fast airflow/damper loop; the BAS supervises and exchanges approved setpoints and status.

### Stage 1D — Add process equipment

Add a small process application with:

- Tank level and high/low level conditions.
- Pump run request, running feedback, fault status, and relevant process measurements.
- Control valve position or two-position command/feedback, according to the selected valve variant.

Use this stage to teach process relationships, permissives/interlocks, and alarm behavior.

### Stage 1E — Add an electrical energy meter

Add representative electrical measurements such as voltage, current, frequency, active power, power factor, and accumulated energy. Keep units and sign conventions explicit.

### Stage 1F — Mature historian and visualization

Improve the historian and Grafana layer as the equipment set grows. The target is equipment-oriented trends and dashboards, meaningful time ranges, clear units, useful status/alarm presentation, and visibility of data quality or stale data.

## 4. Engineering and implementation rules

1. **Preserve the baseline.** Make small, testable changes. Do not replace a working stage wholesale.
2. **Simulator first.** Commands and write tests must target the virtual equipment only, never real field equipment.
3. **Separate simulation from acquisition.** The Python simulator models equipment/process behavior; Node-RED performs protocol acquisition, conversion, and database insertion.
4. **Start read-only.** Verify telemetry and historian behavior before adding write operations.
5. **Use explicit point metadata.** Document point name, description, category, canonical data type, engineering unit, Modbus register area/address, function code, raw type, scaling, access direction, and polling expectations.
6. **Keep command and feedback distinct.** A run request is not proof of operation. A command write is not proof that equipment accepted or executed it.
7. **Respect control ownership.** Fast equipment loops and safety interlocks belong in the local controller model. BAS/SCADA functions are supervisory unless an exercise explicitly states otherwise.
8. **Validate each increment.** Test simulator values, Modbus reads, Node-RED conversion, PostgreSQL records, and Grafana display before moving on.
9. **Protect existing data.** Do not delete historical records or alter the separate `building_irrigation` database.
10. **Document before implementation.** Agree the point list and register map before coding each new equipment group.

## 5. Completion criteria for the expanded Milestone 1

Milestone 1 will be considered mature enough to resume Milestone 2 when:

- The AHU expansion operates reliably and the original temperature history remains intact.
- The VAV and process-equipment exercises have defined, tested simulator behavior and documented point/register maps.
- The energy-meter exercise has consistent units and plausible values.
- Node-RED acquisition is organized and understandable, with appropriate validation and error handling.
- PostgreSQL stores the expanded points without destructive changes to existing history.
- Grafana provides useful equipment/process views and trends.
- Each stage has reproducible setup, test, and troubleshooting instructions.
- The implementation and documentation agree on point names, units, data types, and protocol mappings.

These are target acceptance criteria, not claims that the stages are already implemented.

## 6. Relationship to Milestone 2

Milestone 2 remains the canonical equipment/object model and database layer. It is deferred until the expanded Milestone 1 provides a more complete and tested set of equipment points and acquisition requirements.

Before Milestone 2 resumes:

- Reconcile the SQL schema and seed data with the canonical YAML templates.
- Include all canonical point categories, data types, direction, access scope, required/optional status, ranges, enum values, command semantics, variants, and equipment relationships as appropriate.
- Preserve the existing `point_history` rows and link them to canonical point IDs without losing history.
- Review and test the migration against a backup of `automation_platform`.
- Never run the Milestone 2 migration against `building_irrigation`.

## 7. Immediate next task

The Stage 1B design baseline is now documented:

- [AHU virtual system design](08-hvac-engineering-design/AHU-101-virtual-system-design.md)
- [AHU DDC control sequence](08-hvac-engineering-design/AHU-101-DDC-control-sequence.md)
- [AHU/VAV Modbus TCP register map](02-modbus-tcp/hvac-ahuvav-register-map.md)

The original Node-RED flow has been preserved in the legacy archive; do not import it over a working local runtime without first backing up and comparing flows. Continue implementing and validating the AHU expansion incrementally: preserve FC04 offset 0, add virtual I/O and process behavior, add fan sequencing, add the two PID loops, and test Modbus reads/writes before extending the historian acquisition flow.
