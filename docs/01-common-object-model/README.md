# Phase 1 — Common Equipment/Object Model

## Objective

Define a shared, protocol-independent description of the seven equipment types used throughout this learning kit. The model is the engineering contract between simulated equipment, physical interfaces, protocol adapters, and SCADA/HMI clients.

## Included equipment

1. [Pump](pump.md)
2. [Variable Frequency Drive](vfd.md)
3. [Valve](valve.md)
4. [Tank](tank.md)
5. [Air Handling Unit](ahu.md)
6. [Variable Air Volume terminal](vav.md)
7. [Energy meter](energy-meter.md)

## Phase 1 deliverables

- [Equipment overview and scope](equipment-overview.md)
- [Canonical data model and point conventions](canonical-data-model.md)
- Seven machine-readable templates in `models/equipment/`

## Model layers

```text
Equipment instance
  ├── Identity and classification
  ├── Commands
  ├── Modes
  ├── Setpoints
  ├── Status
  ├── Measurements
  ├── Alarms
  └── Relationships
           |
           v
     Canonical point model
           |
           +---- Modbus TCP mapping (Phase 2)
           +---- Modbus RTU mapping (Phase 3)
           +---- BACnet/IP mapping (Phase 4)
           +---- BACnet MS/TP mapping (Phase 5)
           +---- OPC UA mapping (Phase 6)
           +---- MQTT/Sparkplug mapping (Phase 7)
```

## Important distinction

The canonical categories above describe engineering meaning, not protocol data types. For example, a Boolean command may become a Modbus coil, a BACnet Binary Value or Binary Output object (depending on its role and command authority), an OPC UA Boolean variable, or an MQTT metric. Those mappings belong to later phases.

## Naming and identifiers

The IDs in this release are example instances: `P-101`, `VFD-101`, `VLV-101`, `T-101`, `AHU-101`, `VAV-101`, and `EM-101`. Templates use reusable model identifiers such as `pump` and `ahu`.

## Completion criteria

Phase 1 is ready for protocol mapping when:
- all seven equipment templates have been reviewed;
- each point has a stable name, semantic definition, data type, unit (where applicable), direction, and write behavior;
- relationships and control ownership are clear;
- optional/variant points are not confused with mandatory points;
- command, status, feedback, and alarm semantics are distinct.
