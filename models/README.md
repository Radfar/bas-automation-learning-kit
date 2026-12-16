# Machine-Readable Models

The `equipment/` directory contains YAML templates for the seven initial equipment types. These YAML files are the source of truth for the teaching equipment model; simulation and database seed data should be derived from them rather than maintained as independent point lists.

Each file defines:
- model identifier and version;
- example instance ID and display name;
- domain and description;
- canonical points with category, data type, unit, direction, access scope, command behavior, required/optional status and engineering meaning;
- optional variant points and base-point exclusions;
- relationships to other equipment or contextual entities.

## Why YAML?

YAML is used as a human-readable configuration/data format. It makes equipment definitions easy for engineers to review in pull requests, while keeping the data separate from Python, Node.js, SQL and protocol-specific implementations. The files are structured data, not executable control logic.

A JSON Schema defines the allowed structure and field values. A Python validation tool checks both the schema and important engineering rules before the models are used by later project stages.

## Validate the equipment models

From the repository root, install the development dependencies and run the validator and its unit tests:

```powershell
python -m pip install -r requirements-dev.txt
python scripts/validate_equipment_models.py
python -m unittest discover -s tests -p "test_equipment_model_validation.py" -v
```

The validator checks every `.yaml` / `.yml` file in `models/equipment/`. It reports schema errors, duplicate YAML keys, duplicate point names, invalid command behavior, incorrect supervisory direction for controller/local inputs, and inconsistent variant exclusions. A non-zero exit code indicates failure.

The formal contract is in `schemas/equipment-model.schema.json`; the executable checks are in `scripts/validate_equipment_models.py`.

## Generate PostgreSQL model seed SQL

The PostgreSQL schema stores reusable model point definitions separately from equipment instances. Generate a reviewable seed script from the YAML source files:

```powershell
python scripts/generate_equipment_model_seed.py
```

This writes `database/second-milestone/002_seed_canonical_equipment_models.sql`. The generator includes model metadata, declared variants, base and variant points, variant exclusions, model relationship declarations, example equipment instances and their point bindings. It does not invent protocol addresses, connect to PostgreSQL, or execute SQL. Review the generated file as a build artifact whenever the YAML models change.

## Conventions

- Point names use lowercase `snake_case`.
- Example equipment instance IDs use uppercase prefixes and numbers (for example, `P-101`).
- Direction is from the external supervisory client's perspective: `read`, `write`, or `read_write`.
- `access_scope` identifies point ownership: `supervisory`, `controller_internal`, or `local_input`.
- Command points declare `command_behavior`: `maintained` or `momentary`. Non-command points use `not_applicable`, except a Boolean controller output may be maintained.
- Numeric controller outputs such as VAV damper position are modulating values; they are not momentary commands.
- `required: true` means part of this learning kit's base model or selected variant, not mandatory for every real manufacturer's product.
- `required: false` means optional or variant-dependent.
- Ranges are generic model constraints, not equipment ratings or safety limits.
- Unit strings are canonical labels for this project. HVAC/process teaching examples use North American customary units where applicable (degF, cfm, inH2O, gpm). Other quantities retain appropriate units such as V, A, Hz, kW and kWh.
- A protocol adapter may need to translate canonical units to the target protocol's unit enumeration or representation.

## Variant conventions

- `points` defines the base point set.
- `variant_points` adds points for the named variant.
- `variant_excludes` removes base points that do not apply to that variant.
- Variant-specific points use the same metadata contract as base points.
- Exclusions must reference existing base points and a declared variant.

These templates are educational abstractions, not manufacturer specifications or safety-rated control designs.
