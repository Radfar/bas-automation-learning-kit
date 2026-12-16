# Canonical Model Reconciliation and Database Design

## Purpose

This document records the reconciliation work required before the seven equipment templates become the source for database seed data and protocol mappings. It is a design review, not an executable database migration.

The canonical equipment templates remain the semantic source of truth. The database must preserve their meaning rather than introduce a second, slightly different vocabulary.

## 1. Canonical model contract

Each equipment point must retain these attributes:

| Attribute | Purpose |
|---|---|
| `name` | Stable point identifier within an equipment instance |
| `category` | Engineering role: command, mode, setpoint, controller_output, status, measurement or alarm |
| `data_type` | Protocol-neutral semantic type: boolean, real, enum, string, timestamp, or an explicitly required integer type |
| `unit` | Engineering unit, or null for unitless points |
| `direction` | External supervisory-client direction: read, write or read_write |
| `access_scope` | Ownership: supervisory, controller_internal or local_input |
| `command_behavior` | maintained, momentary or not_applicable; modulating numeric outputs are represented as real values and are not pulses |
| `required` | Required in the base model or selected variant, or optional |
| `range` / `values` | Engineering limits or allowed enumeration values, where defined |
| `description` | Precise engineering meaning |
| `variant` | Equipment-variant context when a point is not part of the base model |

The database must not collapse point category, ownership, access direction and command behavior into one field. They answer different engineering questions.

The YAML variant convention is additive plus exclusion-based: `variant_points` adds points for a selected variant, while `variant_excludes` removes base points that do not apply. Variant-specific points carry the same metadata as base points, including `required`.

## 2. Database schema requirements

The revised Milestone 2 schema separates reusable YAML model definitions from equipment instances. The DDL is staged only; a separate generator creates reviewable SQL seed data from the YAML source files. Neither file is executed against PostgreSQL at this stage.

### Equipment registry

The equipment registry stores the instance ID, equipment type, model ID/version, selected variant, display name, description, location and active state. The model registry stores the model identity, version, domain, description and source YAML path. Model variants and their excluded base points are represented separately. The variant registry records a default variant when the YAML model declares one (for example, the valve model's `modulating` default) and permits one default per model version.

### Point definition

The model-level point-definition table includes:

- model ID and version foreign key;
- stable point name;
- category (`command`, `mode`, `setpoint`, `controller_output`, `status`, `measurement`, `alarm`);
- canonical semantic data type (`boolean`, `real`, `enum`, `string`, `timestamp`, `integer`);
- engineering unit;
- external direction and access scope as separate fields;
- command behavior, required/optional flag, optional numeric range and enum values;
- variant applicability, description and active/version metadata.

The `equipment_point` table binds a reusable model point to an equipment instance and is the instance-level anchor for protocol mappings. The `effective_point_definition` view returns base points not excluded by the selected variant plus points belonging to that selected variant. The seed generator includes variants declared by `variant_points`, `variant_excludes`, and a top-level default `variant`, when present.

Do not store Modbus register encoding in the canonical point definition. For example, a canonical `real` temperature can be represented by a UINT16 scaled register, a signed integer, a BACnet REAL property or an OPC UA Float depending on the target device and protocol mapping.

### Protocol mapping

Protocol mapping is a separate one-to-many relationship from an equipment-point instance binding (not from the reusable model template). It should carry:

- protocol and endpoint/device identity;
- address type and address;
- function code, unit ID, object type/instance/property, NodeId, topic or equivalent protocol-specific address details;
- wire data type, byte/word order, scaling, offset, bit position and other encoding details in structured properties;
- active state and mapping description.

A point may have multiple mappings for different endpoints or protocols. A mapping must not change the canonical point's meaning or unit.

### Historian link

The historian may link samples to the canonical point using `point_id`. The migration must preserve every existing history row and must not rewrite, delete or truncate history.

Before adding a foreign key or backfilling `point_id`, inspect the actual `point_history` table definition and sample rows. Confirm the real equipment and point identifier columns, timestamp column, value representation and existing indexes. A backfill based on guessed column names or non-identical point names is not acceptable.

## 3. Reconciliation findings in the current repository

The original hand-written SQL seed was not aligned with the YAML templates. The examples below record the mismatches found in that draft; the revised DDL removes that seed rather than carrying those conflicting definitions forward. YAML-derived seed generation is a separate next step. Examples:

| Equipment | Canonical YAML point | Existing SQL seed point | Required action |
|---|---|---|---|
| Pump | `run_enable_request` | `run_command` | Use canonical name; preserve maintained-command semantics |
| Pump | `mode` (category `mode`) | Not represented as a mode point | Add mode category and enum values |
| Pump | `controller_run_output` | Not represented | Preserve controller ownership and output semantics |
| VFD | `run_enable_command` | `run_command` | Align name and document direct-fieldbus-control variant |
| VFD | `frequency_feedback` | `output_frequency` | Use canonical name or explicitly version/alias it; do not silently duplicate |
| Valve | `position_setpoint`, `position_feedback` | A mixture of `position_*`, `open_command`, `closed_feedback` | Model modulating and two-position variants separately |
| Tank | `low_level_setpoint`, `high_level_setpoint` | `level_setpoint` | Align with two distinct thresholds in the YAML model |
| AHU | `ahu_enable_request` | `supply_fan_run_command` | Preserve supervisory enable separately from local fan output |
| AHU | `supply_fan_run_output` | Not represented with the same name/ownership | Preserve controller-output point |
| VAV | `airflow_setpoint` (controller_internal, read) | `airflow_setpoint` (seeded as supervisory read/write) | Correct ownership and direction; do not make the local loop target a BAS write |
| VAV | `damper_output_command` (controller_output) | `damper_position_setpoint` (supervisory setpoint) | Keep controller output distinct from supervisory setpoint and feedback |

This table is a reconciliation checklist, not a request to add every listed item to every real installation. Optional and variant-dependent points must remain optional.

## 4. Equipment-specific design rules

### Pump and VFD

The normal process-control architecture has the supervisory layer issue a maintained pump run request. Local controller logic evaluates mode, permissives and faults, then generates the maintained controller output to the VFD or starter. The VFD's own run command and frequency setpoint belong to a separate direct-fieldbus-control exercise. Do not activate competing command sources.

The VFD's frequency feedback and normalized speed feedback are distinct measurements. Keep them separate.

### Valve

The base template is a modulating valve with position setpoint and position feedback. The two-position variant excludes those modulating points and adds maintained open/close requests and local open/closed limit-switch inputs. Derived open/closed status remains available for the supervisory layer. Do not seed both variants as if every valve has all points.

### Tank

The base template has separate low- and high-level thresholds and associated status/alarm points. A single generic level setpoint is not equivalent to those two thresholds.

### AHU

The BAS enable request, local DDC fan run output, fan running feedback and fan fault are separate semantic points. The DDC owns the fan sequence and duct static-pressure loop. A supervisory enable is not the same as a direct fan start command.

### VAV

The local DDC calculates the active airflow setpoint from the zone sequence. A separate local airflow loop modulates the damper output to achieve it. The BAS may adjust zone temperature and minimum/maximum airflow setpoints and monitor active airflow, measured airflow, damper feedback and alarms. The local damper output must not be represented as an unrestricted supervisory damper-position setpoint.

The temporary-occupancy pushbutton is a local momentary input. The supervisory client observes the event; it does not write the physical input point.

### Energy meter

The base model monitors a configured feeder. Electrical phase basis, sign convention, import/export definition and demand integration window must be explicit in the implementation. Do not assume one meter measures all equipment loads.

## 5. Units and data types

Canonical engineering units remain explicit. Protocol-specific representation and scaling belong in the mapping layer.

The current model uses North American HVAC/process units where applicable (for example degF, cfm, inH2O and gpm) and electrical units such as V, A, Hz, kW and kWh. Unit normalization should not be mixed into this schema correction. Any future SI conversion must be explicit and must preserve the original measurement meaning.

The database should not equate canonical `real` with a particular wire type such as FLOAT32. It should also preserve enum value sets and distinguish dimensionless values from percentages.

## 6. Migration safety requirements

The revised SQL DDL and generated seed SQL are staging artifacts only. Do not execute them against any PostgreSQL database until the project reaches the database implementation stage and the user explicitly authorizes that stage. The design includes reusable model definitions, equipment instances, point bindings, model/instance relationships and protocol mappings.

Before implementation:

1. Inspect `public.point_history` in the target database and verify the actual columns and existing data.
2. Agree the exact canonical point names for the current AHU historian point and its 48-register SCADA representation.
3. Add all canonical metadata columns and constraints to the schema. **Completed in the revised DDL draft:** canonical categories/types, direction, access scope, command behavior, required status, ranges, enum values, variants and protocol mappings are represented separately.
4. Generate model, variant, exclusion, equipment, point-binding and model-relationship seed data from the YAML templates using `scripts/generate_equipment_model_seed.py`; do not hand-maintain a second point list.
5. Configure protocol mappings independently for each equipment-point instance after the device/controller address plan is known. The generator intentionally does not invent protocol addresses.
6. Inspect the actual historian schema before designing any historian foreign key or backfill. Backfill only deterministic matches and report unmatched rows without deleting or modifying them.
7. Test the DDL and generated seeds on a disposable PostgreSQL database restored from a safe schema/data copy.
8. Verify row counts, foreign keys, indexes, effective variant point sets, mappings and repeatability before considering any production-like database.

The migration must remain transactional where possible, additive, idempotent and non-destructive. It must not touch the separate `building_irrigation` database.

## 7. Recommended implementation sequence

1. Finalize canonical field vocabulary and allowed categories/types.
2. Reconcile and audit all seven YAML templates against the shared Markdown model documentation.
3. Define a machine-readable schema for YAML validation. **Completed:** JSON Schema, Python validator and unit tests added.
4. Run the validator and unit tests locally; resolve any model errors before deriving SQL seed data.
5. **Completed as a draft:** revise the Milestone 2 DDL to match the canonical model and separate historian integration.
6. Generate and review YAML-derived model, point, variant, example-instance and relationship seed SQL; configure protocol mappings later from verified device/controller address plans.
7. Inspect historian schema only after explicit authorization or user-provided schema details.
8. Test the DDL and seed data against a disposable PostgreSQL database.
9. Only after project maturation, explicit review and explicit authorization, plan implementation in the selected learning database. Confirm the database name at that stage.

## 8. Current status

The first equipment-reconciliation pass is complete on the feature branch. All seven YAML templates were inspected. The VAV template now treats the temporary-occupancy pushbutton as a read-only local input and gives hot-water-reheat variant points explicit required/optional metadata. The valve template now defines the two-position variant by excluding modulating-only points and adding maintained open/close requests and local limit-switch inputs. The canonical data-model and equipment-overview documents describe these conventions.

No per-equipment Markdown pages currently exist in the repository; the shared documents are the authoritative explanatory layer. A JSON Schema now defines the YAML structure and a Python validator checks schema and engineering-semantic rules, with unit tests for the seven templates and common failure cases. The validator and tests have been committed; local execution results have not yet been supplied in this session. The Milestone 2 DDL has now been revised so point definitions belong to reusable model/version records rather than being duplicated per equipment instance. Equipment-point bindings connect model points to instances; model relationship declarations and actual instance relationships have separate tables; protocol mappings attach to equipment-point bindings. The seed generator creates reviewable SQL from all seven YAML templates, including model metadata, variants, point definitions, exclusions, example instances, point bindings and relationship declarations. It deliberately does not invent protocol addresses. The DDL and generated seed SQL are staging artifacts only: neither has been executed, no PostgreSQL database has been accessed, and the historian has not been changed. Protocol mapping configuration, disposable-database testing and any eventual database implementation remain later-stage work.
