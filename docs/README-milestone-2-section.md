## Architecture

This project develops a protocol-independent equipment and point model, then connects
that model to industrial and building-automation protocols. The same canonical point
can be exposed through more than one protocol without changing its equipment meaning.

### Initial equipment library

| Equipment ID | Equipment | Domain / purpose |
|---|---|---|
| `P-101` | Pump | Process and hydronic pumping |
| `VFD-101` | Variable-frequency drive | Motor speed and drive status |
| `VLV-101` | Valve | On/off and modulating flow control |
| `T-101` | Tank | Level measurement and alarms |
| `AHU-101` | Air handling unit | Central HVAC air handling |
| `VAV-101` | Variable air volume terminal | Zone airflow, damper and reheat control |
| `EM-101` | Energy meter | Electrical measurements and energy |

### Protocol roadmap

- Modbus TCP
- Modbus RTU over RS-485
- BACnet/IP
- BACnet MS/TP
- EtherNet/IP (CIP)
- OPC UA
- MQTT / Sparkplug B

EtherNet/IP is treated as an industrial CIP-based application protocol, not as a
generic synonym for Ethernet networking.

### Canonical data model

The PostgreSQL schema separates four concerns:

1. `equipment` — stable identity, type and description of each modeled device.
2. `point_definition` — protocol-neutral meaning, class, data type, engineering unit,
   access mode and command behavior of each point.
3. `protocol_mapping` — protocol-specific address and encoding details for a canonical
   point. The `properties` JSONB field holds protocol-specific attributes such as
   Modbus function code, Unit ID, register representation and scaling; BACnet object
   identifiers; CIP path/type details; OPC UA NodeIds; or MQTT topic metadata.
4. `point_history` — timestamped values acquired from points. Its `point_id` foreign
   key links history to the canonical model while the original equipment and point
   text columns are retained for compatibility with the first milestone.

`point_class` describes what a point means (`MEASUREMENT`, `SETPOINT`, `COMMAND`,
`STATUS`, or `ALARM`). `access_mode` describes whether a client may read or write it.
`command_behavior` distinguishes maintained commands from momentary or pulse requests.
These are separate concepts and must not be conflated.

For HVAC, the starter model uses `degF`, `CFM`, and `in_wg`. Engineering units are
declared on canonical points; raw register scaling and wire representation remain in
the protocol mapping.

### HVAC control boundary

The local DDC/controller owns fast equipment and zone control loops. The BAS is
supervisory. A VAV airflow setpoint is distinct from measured airflow, and damper
position setpoint/feedback are separate points. Run commands are also distinct from
run feedback. A supervisory write must not be interpreted as replacing the local
controller's safety logic or control loop.

### Milestones

- **Milestone 1 — Read-only Modbus TCP to historian pipeline:** Python virtual AHU
  temperature server → Node-RED acquisition → PostgreSQL `point_history` → Grafana.
- **Milestone 2 — Canonical equipment and point model:** create the equipment,
  point-definition and protocol-mapping tables; seed the seven starter equipment
  models; link existing historian rows to canonical points without deleting history.
- **Next:** extend the same canonical model with additional protocol mappings and
  protocol-specific exercises.

### Milestone 2 database migration

Run `database/milestone-2/001_create_canonical_equipment_model.sql` while connected
to the `automation_platform` database. Do not run it against the separate
`building_irrigation` database.

The migration is transactional and designed to preserve existing `point_history`
records. It adds `point_history.point_id` as a nullable foreign key and backfills
matching records. Review the verification queries at the end of the SQL file before
moving on to Node-RED flow changes.
