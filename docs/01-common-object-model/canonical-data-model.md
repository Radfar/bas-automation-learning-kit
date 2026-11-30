# Canonical Data Model

## 1. Purpose

The canonical data model defines equipment and points independently of any communication protocol. It is the stable semantic layer reused by every later phase.

It deliberately contains no Modbus register addresses, BACnet object identifiers, OPC UA NodeIds, or MQTT topic strings.

## 2. Equipment structure

Each equipment instance has:

| Section | Meaning |
|---|---|
| Identity | Stable instance ID, model/type, display name, description and location |
| Commands | Requests sent to the equipment/controller |
| Modes | Operating mode or operating-state selection |
| Setpoints | Target values used by a control function |
| Status | Discrete operating state and readiness/availability |
| Measurements | Values acquired from sensors, drive electronics or calculated process models |
| Alarms | Abnormal conditions requiring annunciation or operator attention |
| Relationships | Links to connected equipment, zones, feeders or process objects |

Not every equipment type uses every section.

## 3. Point definition

Every point must have, at minimum:

- **Name:** stable machine-readable identifier, e.g. `run_feedback`.
- **Description:** precise engineering meaning.
- **Category:** command, mode, setpoint, status, measurement or alarm.
- **Data type:** Boolean, real, unsigned integer, enumeration, string or timestamp.
- **Unit:** engineering unit where applicable; use no unit for dimensionless/Boolean values.
- **Direction:** `read`, `write`, or `read_write` from the perspective of an external supervisory client.
- **Access intent:** whether an external client is allowed to command/write the point.
- **Required status:** required for the base teaching model or optional/variant-dependent.
- **Range/enum:** valid engineering range or allowed enumerated values where known.

The YAML files are the machine-readable templates. Markdown equipment pages explain intent and behavior.

## 4. Data types and units

| Canonical type | Meaning | Examples |
|---|---|---|
| `boolean` | True/false state | running, fault, occupied |
| `real` | Engineering value with fractional precision | temperature, flow, speed, power |
| `uint16` | Non-negative integer/count | pulse count, device-specific counter |
| `enum` | One value from a defined set | mode, operating state |
| `string` | Text | description, diagnostic message |
| `timestamp` | Time associated with a value/event | last update time |

Use SI units where practical and state the unit explicitly: °C, %, Hz, A, kW, kWh, Pa, m³/h, L/min, V, and dimensionless power factor.

A point without a physical unit is not automatically a percentage. For example, an enumeration must not be treated as an analog value.

## 5. Direction and write semantics

Direction is defined from the external supervisory client's perspective:

- `read`: the client observes the point; it must not write it.
- `write`: the client may submit a value/request; it should not assume the resulting state without reading feedback.
- `read_write`: the point is both observable and writable, usually for a setpoint or selected mode.

A command is a request, not proof of action. For example:
1. SCADA writes `start_command = true`.
2. The controller validates mode, permissives, interlocks and faults.
3. The controller may accept or reject the request.
4. The equipment changes state only if the control conditions allow it.
5. SCADA reads `running_feedback` and relevant status/alarm points.

The protocol adapter should preserve this distinction. A successful protocol write only confirms that the write operation was processed at the communication layer; it does not prove the command was accepted by the control logic or that the equipment physically operated.

## 6. Command conventions

- Commands should be momentary requests or explicitly defined maintained requests; the behavior must be documented per point.
- A command pulse should have a defined reset/consumption behavior in the simulator or controller.
- Start, stop and reset must not be collapsed into a single ambiguous command.
- For modulating actuators, use a numeric position setpoint. Open/close requests are relevant to on/off devices or explicitly defined override functions.
- Safety functions and hardwired emergency stops remain outside the scope of supervisory protocol commands.

## 7. Status, feedback and alarms

These are not interchangeable:

- **Command:** what a client/operator requests.
- **Status:** what the controller currently considers to be the operating state.
- **Feedback:** what a sensor, auxiliary contact, drive status word or modeled process reports.
- **Alarm:** an abnormal condition derived from one or more states/measurements and alarm criteria.

Where a simulation derives feedback from a model, the documentation must say so. A simulated feedback value must not be described as independent physical proof.

## 8. Quality and freshness

A runtime implementation should attach quality and timestamp metadata to values, even when the selected protocol cannot carry those attributes in the same form. At minimum, clients should be able to distinguish:
- valid/current value;
- stale value;
- unavailable/communication failure;
- sensor or device fault;
- out-of-service or substituted value, if implemented.

The YAML templates describe point semantics. Runtime quality metadata will be specified with the simulator implementation.

## 9. Relationships

Relationships describe physical or functional topology, not communication links. Examples:
- pump `driven_by` VFD;
- pump `takes_suction_from` tank;
- AHU `supplies_air_to` VAV;
- VAV `serves` zone;
- energy meter `monitors` electrical feeder.

Relationship direction and target IDs must be explicit. A relationship does not imply that one device directly controls another.

## 10. Protocol mapping rule

Protocol mappings are separate artifacts. The same canonical point may map differently depending on protocol and device capability:
- Modbus: coil, discrete input, input register or holding register;
- BACnet: appropriate object type and properties, selected according to commandability and semantics;
- OPC UA: variable/method/object nodes and references;
- MQTT/Sparkplug: metrics and payload structures.

Do not choose a protocol representation solely from the canonical data type. Consider whether the point is a command, state, setpoint, measurement or alarm.

## 11. Model status

This is the initial teaching model. Numeric operating limits and control sequences must be configured for each exercise and equipment variant. Do not infer manufacturer-specific limits from these generic templates.
