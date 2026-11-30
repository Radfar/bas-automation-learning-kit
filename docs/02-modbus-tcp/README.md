# Phase 2 — Modbus TCP

**Status: planned.**

This phase will map the approved canonical points to Modbus TCP data areas:
- coils;
- discrete inputs;
- input registers;
- holding registers.

It will cover client/server roles, TCP port, Unit Identifier, function codes, zero-based offsets versus reference notation, 16-bit register representation, signedness, byte/word order where applicable, scaling, read/write permissions, polling and command/feedback behavior.

No register addresses are assigned in Phase 1. The register map will be a separate artifact derived from the canonical point model.
