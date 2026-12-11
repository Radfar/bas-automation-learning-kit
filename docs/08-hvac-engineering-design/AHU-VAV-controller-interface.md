# AHU/VAV Controller-to-Controller Interface

## Status

**Status:** Detailed software-interface specification for the virtual HVAC application.  
**Initial deployment:** One AHU DDC and one VAV DDC instance (VAV-101).  
**Expansion:** Instantiate the same VAV controller contract for VAV-102 through VAV-104.

The interface is an in-process software contract for the first implementation. It is not Modbus polling and does not imply a physical network connection between controllers.

## 1. Design principles

- Each controller owns its local control loops and sequence.
- AHU/VAV coordination must not depend on Node.js, Node-RED, PostgreSQL, Grafana or a cloud service.
- A VAV controller continues its local airflow/zone logic if the supervisory Modbus client disconnects.
- The AHU DDC owns central AHU operation; a VAV DDC owns its individual terminal.
- Data exchanged between controllers is read-only status/demand, not direct actuator manipulation.
- Use explicit SI units internally and attach quality/timestamp metadata to exchanged values.
- The software interface should be replaceable later by a BACnet/IP object mapping or another approved BAS integration layer without changing the controller algorithms.

## 2. Runtime topology

The first runtime may be a single Python process with separate classes/modules:

```text
AHUProcessModel <-> AHUVirtualIO <-> AHU_DDC
                                      |
                                AHU-VAV Bus
                                      |
                        +-------------+-------------+
                        |                           |
                     VAV_DDC-101                 VAV_DDC-102...
                        |                           |
                  VAVProcess-101               VAVProcess-102
                        |                           |
                    Zone 101                    Zone 102
```

The actual implementation should use a deterministic cyclic update order:

1. Read the current process measurements and simulated external inputs.
2. Update AHU DDC state and outputs using the previous/current cycle's VAV demand snapshot.
3. Update each VAV DDC using the current AHU supply conditions and its local zone/airflow measurements.
4. Apply controller outputs to the process model.
5. Advance the process model by the measured bounded time step.
6. Publish an immutable snapshot for Modbus, Node.js and Node-RED clients.

The exact order may be adjusted to avoid one-cycle algebraic loops, but it must be deterministic and documented. Never let a controller directly mutate another controller's internal state.

## 3. AHU-to-VAV data contract

The AHU publishes a read-only snapshot:

| Field | Type | Internal unit / representation | Meaning |
|---|---|---|---|
| `ahu_available` | bool | — | AHU is enabled, fan proven and supply air is available to terminals |
| `supply_air_temperature` | float | °C | Measured supply-air temperature |
| `duct_static_pressure` | float | Pa | Measured supply-duct static pressure |
| `fan_running` | bool | — | VFD running feedback state |
| `airflow_available` | bool | — | AHU airflow is available for terminal operation |
| `operating_mode` | enum | — | Effective AHU mode |
| `quality` | enum | — | GOOD, STALE, SENSOR_FAULT, OUT_OF_RANGE, COMMUNICATION_LOST |
| `sampled_at_monotonic` | float | seconds | Monotonic sample time for in-process freshness checks |

A VAV controller may use `ahu_available` to qualify its own terminal operating strategy. It must not infer airflow solely from a fan run bit.

## 4. VAV-to-AHU data contract

Each VAV publishes:

| Field | Type | Internal unit / representation | Meaning |
|---|---|---|---|
| `equipment_id` | string | — | Stable ID, e.g. VAV-101 |
| `zone_temperature` | float | °C | Zone temperature |
| `airflow_setpoint` | float | m³/s | Active local airflow setpoint |
| `airflow` | float | m³/s | Measured terminal airflow |
| `damper_position` | float | % | Modeled actuator position feedback |
| `heating_demand` | float | % | Normalized zone heating demand |
| `cooling_demand` | float | % | Normalized zone cooling demand |
| `pressure_request` | bool | — | Terminal requests more duct static pressure when configured demand criterion is met |
| `occupied` | bool | — | Effective local zone occupancy |
| `alarm_summary` | bool | — | At least one active VAV alarm |
| `quality` | enum | — | Data quality for the snapshot |
| `sampled_at_monotonic` | float | seconds | Monotonic sample time |

The AHU may aggregate terminal demand for a later duct static-pressure trim-and-respond reset. That strategy is not enabled in the first fixed-setpoint pressure-control increment. A VAV demand request is advisory; the AHU DDC retains control of the central fan and pressure loop.

## 5. Internal interface rules

- Use immutable dataclasses or equivalent typed records for published snapshots.
- Include equipment identity and timestamp/quality.
- Do not expose mutable process objects to other controllers.
- Validate finite numeric values and expected units before consuming them.
- Treat stale or invalid AHU supply conditions explicitly in VAV logic.
- Treat stale VAV demand as unavailable; do not interpret missing data as zero demand.
- Use a configured timeout/fallback policy. The local VAV airflow loop continues using its own local measurements even if AHU coordination data is stale.
- Avoid shared mutable global variables.
- No controller-to-controller blocking network calls.

## 6. Loss-of-communication behavior

The first version uses an in-process bus, so controller communication loss is simulated through fault injection or stale snapshots.

If AHU data becomes stale:
- VAV local airflow control continues from its local airflow sensor and configured minimum/maximum limits.
- VAV reports AHU data unavailable.
- The terminal does not invent an AHU supply temperature or treat fan status as proof of airflow.
- Reheat response follows its locally configured safe teaching behavior.

If one VAV snapshot becomes stale:
- The AHU excludes that terminal from any aggregate demand calculation.
- The AHU pressure loop continues on its local duct static-pressure sensor and configured fixed setpoint.
- The HMI marks the affected terminal data stale.

## 7. Later protocol mapping

When BACnet is introduced:
- Map AHU and VAV canonical points to BACnet objects with explicit object identifiers, units, writable properties, priorities and relinquish defaults.
- Preserve local DDC autonomy; supervisory BACnet writes remain requests/setpoints.
- Document network and device identity separately from equipment IDs.

Modbus TCP remains the initial common learning interface. It exposes the supervisory points selected in the register map; it is not used as the real-time AHU/VAV controller bus.

## 8. Related specifications

- [Architecture Decision Record](architecture-decision-record.md)
- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)
- [AHU-101 Virtual System Design](AHU-101-virtual-system-design.md)
- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)
- [AHU/VAV Alarm and Fault Matrix](AHU-VAV-alarm-and-fault-matrix.md)
