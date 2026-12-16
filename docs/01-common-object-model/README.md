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

## Practical HVAC reference

The kit includes a North American-style single-duct VAV AHU reference sequence:
- [AHU/VAV reference sequence](north-american-hvac-reference-sequence.md)
- [Laptop-only HVAC lab architecture](../../exercises/hvac-laptop-lab.md)
- [Canadian commercial HVAC engineering design package](../08-hvac-engineering-design/README.md)

The engineering package expands the AHU example to four pressure-independent VAV terminals and defines a preliminary instrument index, functional P&ID, sequence of operation and drawing register. It is a learning design, not a construction specification.

## Phase 1 deliverables

- [Equipment overview and scope](equipment-overview.md)
- [Canonical data model and point conventions](canonical-data-model.md)
- [Canonical model reconciliation and database design](model-reconciliation-and-database-design.md)
- Seven machine-readable templates in `models/equipment/`

## Model layers

```text
Equipment instance
  ├── Identity and classification
  ├── Supervisory requests
  ├── Modes and setpoints
  ├── Controller outputs
  ├── Status and feedback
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

Canonical categories describe engineering meaning, not protocol data types. A Boolean supervisory request, a controller's physical binary output, and a run-status feedback point may all be Boolean, but they have different ownership and must map to different protocol points.

## Naming and identifiers

The IDs in this release are example instances: `P-101`, `VFD-101`, `VLV-101`, `T-101`, `AHU-101`, `VAV-101`, and `EM-101`. Templates use reusable model identifiers such as `pump` and `ahu`.

## Completion criteria

Phase 1 is ready for protocol mapping when:
- all seven equipment templates have been reviewed;
- each point has a stable name, semantic definition, data type, unit (where applicable), direction and ownership;
- command behavior (maintained, momentary or modulating) is explicit;
- relationships and control ownership are clear;
- optional/variant points are not confused with mandatory points;
- command, controller output, status, feedback and alarm semantics are distinct.
