# Phase 2 — Modbus TCP

**Status: planned.**

This phase maps the approved canonical points to Modbus TCP data areas:
- coils;
- discrete inputs;
- input registers;
- holding registers.

It covers client/server roles, TCP port, Unit Identifier, function codes, zero-based offsets versus reference notation, 16-bit register representation, signedness, byte/word order where applicable, scaling, read/write permissions, polling and command/feedback behavior.

## Practical HVAC lab

The original single-point FC04 exercise (Python Modbus TCP server → Node-RED → PostgreSQL) is preserved in the [legacy AHU Modbus archive](../../archive/legacy-ahutemp-modbus/README.md). It is a useful first exercise before moving to the expanded AHU/VAV register map.


Start with the [AHU/VAV Modbus TCP register map](hvac-ahuvav-register-map.md). It demonstrates:
- maintained AHU enable request;
- momentary reset and occupancy-override requests;
- read-only controller output and equipment feedback;
- °F, CFM and in. w.c. scaling;
- the distinction between a supervisory point and a physical controller output.

The register map is a teaching allocation, not a vendor register map. It must be validated against the selected Modbus server implementation before use.

No protocol addresses are assigned in Phase 1. Protocol maps are separate artifacts derived from the canonical point model.
