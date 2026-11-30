# BAS & Industrial Automation Learning Kit

A documentation-first, hands-on learning environment for **Building Automation Systems (BAS)** and **Industrial Automation**.

The kit uses one protocol-neutral equipment model and progressively exposes it through industrial and building-automation communication protocols. The same process concepts should remain recognizable as the communication technology changes.

## Learning principle

> **One equipment model → multiple protocols → different clients and applications.**

We first define what each equipment item represents, which values it measures, which commands it accepts, and how it relates to other equipment. Protocol-specific mappings are added only after the common model is reviewed.

## Initial equipment library

The first release contains seven representative equipment models:

| Model ID | Equipment | Main domain |
|---|---|---|
| `P-101` | Pump | Industrial / BAS |
| `VFD-101` | Variable Frequency Drive | Industrial / BAS |
| `VLV-101` | Modulating / on-off valve | Industrial / BAS |
| `T-101` | Tank | Industrial process |
| `AHU-101` | Air Handling Unit | BAS / HVAC |
| `VAV-101` | Variable Air Volume terminal unit | BAS / HVAC |
| `EM-101` | Energy meter | Industrial / BAS |

These are **equipment templates and example instances**, not a claim that every real installation has the same points. Optional points and equipment variants are documented explicitly.

## Seven learning phases

1. **Common Equipment/Object Model** — equipment definitions, point semantics, units, relationships, and a machine-readable model.
2. **Modbus TCP** — client/server, coils, discrete inputs, input registers, holding registers, function codes, addressing, scaling, and read/write exercises.
3. **Modbus RTU / RS-485** — serial framing, baud rate, parity, termination, biasing, bus topology, addressing, and commissioning.
4. **BACnet/IP** — BACnet devices, objects, properties, services, discovery, and IP networking.
5. **BACnet MS/TP** — BACnet over RS-485, token passing, MAC addressing, baud rate, wiring, and network commissioning.
6. **OPC UA** — address space, nodes, data types, read/write, subscriptions, security, certificates, and information modeling.
7. **MQTT / Sparkplug B** — publish/subscribe, topics, payloads, birth/death state, edge nodes, broker connectivity, and IIoT integration.

The order is intentional: Modbus TCP provides an accessible first protocol; Modbus RTU introduces serial communications; BACnet then develops BAS-specific object modeling over IP and MS/TP transports.

## Repository map

- `docs/01-common-object-model/` — Phase 1 engineering documentation.
- `models/equipment/` — canonical, machine-readable YAML equipment templates.
- `docs/02-modbus-tcp/` through `docs/07-mqtt-sparkplug/` — phase landing pages and future protocol-specific material.
- `simulations/` — future virtual equipment/process simulators.
- `physical/` — future physical-device experiments. ESP32 is an optional IoT/edge extension, not a core industrial device model.
- `scada/` — future HMI/SCADA integration.
- `exercises/` — future student labs and assessment material.

## Scope and engineering boundaries

- The canonical model is **protocol-neutral**. It does not contain Modbus addresses, BACnet object identifiers, OPC UA NodeIds, or MQTT topic names.
- A *point* is a meaningful command, state, measurement, setpoint, or alarm associated with equipment.
- A point's semantic meaning, data type, engineering unit, direction, and write behavior must be defined before mapping it to a protocol.
- Command acceptance, controller state, and physical feedback are distinct concepts. A successful network write alone does not prove that equipment operated.
- The models are educational abstractions. They are not safety-rated control designs, certified equipment specifications, or substitutes for manufacturer documentation and project engineering.
- Real installations vary. Optional points, interlocks, operating modes, ranges, and control sequences must be adapted to the actual equipment and application.

## Start here

Read [Phase 1 — Common Equipment/Object Model](docs/01-common-object-model/README.md), then review the [canonical data model](docs/01-common-object-model/canonical-data-model.md) and the seven YAML templates under `models/equipment/`.

## Project status

**Current focus: Phase 1 — Common Equipment/Object Model.**

No protocol register/object mapping or executable simulator is considered finalized until the common model and its point definitions have been reviewed.
