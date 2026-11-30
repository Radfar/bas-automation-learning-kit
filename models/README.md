# Machine-Readable Models

The `equipment/` directory contains YAML templates for the seven initial equipment types.

Each file defines:
- model identifier and version;
- example instance ID and display name;
- domain and description;
- canonical points with category, data type, unit, direction, required/optional status and engineering meaning;
- optional variant points where applicable;
- relationships to other equipment or contextual entities.

## Conventions

- Point names use lowercase `snake_case`.
- Example equipment instance IDs use uppercase prefixes and numbers (for example, `P-101`).
- Direction is from the external supervisory client's perspective: `read`, `write`, or `read_write`.
- `required: true` means part of this learning kit's base model, not mandatory for every real manufacturer's product.
- `required: false` means optional or variant-dependent.
- Ranges are generic model constraints, not equipment ratings or safety limits.
- Unit strings are canonical labels for this project. A protocol adapter may need to translate them to the target protocol's unit enumeration or representation.

These YAML files are the initial source of truth for the teaching model. A formal schema and automated validation will be added before simulation code depends on them.
