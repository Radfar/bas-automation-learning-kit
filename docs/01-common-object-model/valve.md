# Valve — VLV-101

## Purpose

VLV-101 represents a generic process or HVAC valve. The template supports a modulating valve and identifies the differences required for a two-position valve.

## Base points (modulating variant)

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `position_setpoint` | Setpoint | real | % | read_write | Requested valve position, 0–100% |
| `position_feedback` | Measurement | real | % | read | Actual or simulated valve position |
| `open_status` | Status | boolean | — | read | Valve is considered open according to configured threshold |
| `closed_status` | Status | boolean | — | read | Valve is considered closed according to configured threshold |
| `in_position_status` | Status | boolean | — | read | Feedback is within configured position tolerance |
| `actuator_fault` | Status/alarm | boolean | — | read | Actuator fault summary |
| `command_source` | Status | enum | — | read | Local, supervisory or controller source, if modeled |

## Two-position variant

A two-position actuator may instead expose `open_command` and `close_command` Boolean requests. Do not expose simultaneous contradictory requests. The exact command arbitration and fail position must be documented for the selected actuator.

## Behavior notes

- A 0–100% setpoint is meaningful for a modulating actuator.
- Open/closed status should be derived from feedback or limit switches, not merely copied from the command.
- Fail-open, fail-closed and fail-in-place behavior are equipment-specific and are not assumed by this generic template.

## Relationships

- `installed_in` → process/HVAC line or subsystem (defined by plant configuration)
- Example process topology: P-101 `discharges_through` VLV-101
