# Documentation Guide

The documentation is organized by seven communication-learning phases, with a separate engineering design package for the practical HVAC case study.

| Phase | Topic | Status |
|---|---|---|
| 1 | [Common Equipment/Object Model](01-common-object-model/README.md) | Revised draft v1.1; AHU/VAV reference sequence |
| 2 | [Modbus TCP](02-modbus-tcp/README.md) | Initial AHU/VAV register-map draft added |
| 3 | [Modbus RTU / RS-485](03-modbus-rtu/README.md) | Planned |
| 4 | [BACnet/IP](04-bacnet-ip/README.md) | Planned |
| 5 | [BACnet MS/TP](05-bacnet-ms-tp/README.md) | Planned |
| 6 | [OPC UA](06-opc-ua/README.md) | Planned |
| 7 | [MQTT / Sparkplug B](07-mqtt-sparkplug/README.md) | Planned |

## Engineering design package

[Canadian Commercial HVAC Engineering Design](08-hvac-engineering-design/README.md) is the practical design case study. It contains:
- AHU-101 preliminary instrument index;
- functional P&ID concept;
- AHU sequence of operation;
- VAV terminal instrumentation;
- drawing and document register;
- Canadian code, ASHRAE and manufacturer references.

The repository also includes a [North American HVAC reference sequence](01-common-object-model/north-american-hvac-reference-sequence.md) and a [laptop-only HVAC lab plan](../exercises/hvac-laptop-lab.md).

Phase 1 defines protocol-neutral equipment semantics. The engineering package develops the physical design context. Later protocol phases map the same equipment meaning to protocol-specific objects and registers without silently changing the canonical model.
