-- Milestone 2: canonical equipment model, equipment instances and protocol mappings
-- Target: PostgreSQL learning database (database name to be confirmed at implementation stage)
-- PostgreSQL 15+
--
-- DESIGN / STAGING DDL ONLY. Do not execute against any database.
-- This migration is committed for a later implementation stage.
--
-- YAML equipment templates are stored independently from installed equipment.
-- point_definition describes reusable model points; equipment_point binds those
-- definitions to an equipment instance. Protocol mappings are instance-specific.
--
-- Historian integration is deliberately excluded. Do not alter, backfill, index,
-- or add a foreign key to public.point_history in this migration.

BEGIN;

CREATE TABLE IF NOT EXISTS public.equipment_model (
    model_id          VARCHAR(60) NOT NULL,
    model_version     VARCHAR(20) NOT NULL,
    display_name      VARCHAR(120) NOT NULL,
    domain            JSONB NOT NULL,
    description       TEXT NOT NULL,
    source_path       VARCHAR(255) NOT NULL,
    is_active         BOOLEAN NOT NULL DEFAULT TRUE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_equipment_model PRIMARY KEY (model_id, model_version),
    CONSTRAINT ck_equipment_model_domain_array
        CHECK (jsonb_typeof(domain) = 'array')
);

CREATE TABLE IF NOT EXISTS public.equipment_model_variant (
    model_id          VARCHAR(60) NOT NULL,
    model_version     VARCHAR(20) NOT NULL,
    variant_key       VARCHAR(60) NOT NULL,
    description       TEXT,
    is_default        BOOLEAN NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_equipment_model_variant
        PRIMARY KEY (model_id, model_version, variant_key),
    CONSTRAINT fk_equipment_model_variant_model
        FOREIGN KEY (model_id, model_version)
        REFERENCES public.equipment_model(model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_equipment_model_one_default_variant
    ON public.equipment_model_variant (model_id, model_version)
    WHERE is_default = TRUE;

-- Canonical point definitions belong to a reusable model, not to an instance.
-- variant_key IS NULL identifies a base point; otherwise it is variant-specific.
CREATE TABLE IF NOT EXISTS public.point_definition (
    point_id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id             VARCHAR(60) NOT NULL,
    model_version        VARCHAR(20) NOT NULL,
    point_name           VARCHAR(100) NOT NULL,
    category             VARCHAR(30) NOT NULL,
    semantic_data_type   VARCHAR(20) NOT NULL,
    unit                 VARCHAR(40),
    direction            VARCHAR(12) NOT NULL,
    access_scope         VARCHAR(24) NOT NULL,
    command_behavior     VARCHAR(20) NOT NULL DEFAULT 'not_applicable',
    is_required          BOOLEAN NOT NULL,
    range_min            NUMERIC,
    range_max            NUMERIC,
    enum_values          JSONB,
    variant_key          VARCHAR(60),
    description          TEXT NOT NULL,
    is_active            BOOLEAN NOT NULL DEFAULT TRUE,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_point_definition_model_name
        UNIQUE (model_id, model_version, point_name),
    CONSTRAINT uq_point_definition_composite_id
        UNIQUE (point_id, model_id, model_version),
    CONSTRAINT fk_point_definition_model
        FOREIGN KEY (model_id, model_version)
        REFERENCES public.equipment_model(model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_point_definition_variant
        FOREIGN KEY (model_id, model_version, variant_key)
        REFERENCES public.equipment_model_variant(model_id, model_version, variant_key)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT ck_point_category CHECK (
        category IN (
            'command', 'mode', 'setpoint', 'controller_output',
            'status', 'measurement', 'alarm'
        )
    ),
    CONSTRAINT ck_point_semantic_data_type CHECK (
        semantic_data_type IN (
            'boolean', 'real', 'enum', 'string', 'timestamp', 'integer'
        )
    ),
    CONSTRAINT ck_point_direction CHECK (
        direction IN ('read', 'write', 'read_write')
    ),
    CONSTRAINT ck_point_access_scope CHECK (
        access_scope IN ('supervisory', 'controller_internal', 'local_input')
    ),
    CONSTRAINT ck_point_command_behavior CHECK (
        command_behavior IN ('maintained', 'momentary', 'not_applicable')
    ),
    CONSTRAINT ck_point_command_semantics CHECK (
        (category = 'command'
            AND command_behavior IN ('maintained', 'momentary'))
        OR
        (category = 'controller_output'
            AND (
                (semantic_data_type = 'boolean'
                    AND command_behavior IN ('maintained', 'not_applicable'))
                OR
                (semantic_data_type <> 'boolean'
                    AND command_behavior = 'not_applicable')
            ))
        OR
        (category NOT IN ('command', 'controller_output')
            AND command_behavior = 'not_applicable')
    ),
    CONSTRAINT ck_point_supervisory_direction CHECK (
        access_scope = 'supervisory' OR direction = 'read'
    ),
    CONSTRAINT ck_point_range_type CHECK (
        (range_min IS NULL AND range_max IS NULL)
        OR semantic_data_type IN ('real', 'integer')
    ),
    CONSTRAINT ck_point_range_order CHECK (
        range_min IS NULL OR range_max IS NULL OR range_min <= range_max
    ),
    CONSTRAINT ck_point_enum_values CHECK (
        enum_values IS NULL OR
        (semantic_data_type = 'enum'
            AND jsonb_typeof(enum_values) = 'array'
            AND jsonb_array_length(enum_values) > 0)
    ),
    CONSTRAINT ck_point_enum_values_required CHECK (
        semantic_data_type <> 'enum' OR enum_values IS NOT NULL
    )
);

CREATE INDEX IF NOT EXISTS idx_point_definition_model_variant
    ON public.point_definition (model_id, model_version, variant_key);

CREATE TABLE IF NOT EXISTS public.equipment_model_variant_exclusion (
    model_id          VARCHAR(60) NOT NULL,
    model_version     VARCHAR(20) NOT NULL,
    variant_key       VARCHAR(60) NOT NULL,
    point_name        VARCHAR(100) NOT NULL,

    CONSTRAINT pk_equipment_model_variant_exclusion
        PRIMARY KEY (model_id, model_version, variant_key, point_name),
    CONSTRAINT fk_model_variant_exclusion_variant
        FOREIGN KEY (model_id, model_version, variant_key)
        REFERENCES public.equipment_model_variant(model_id, model_version, variant_key)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_model_variant_exclusion_point
        FOREIGN KEY (model_id, model_version, point_name)
        REFERENCES public.point_definition(model_id, model_version, point_name)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.equipment (
    equipment_id      VARCHAR(50) PRIMARY KEY,
    equipment_type    VARCHAR(40) NOT NULL,
    model_id          VARCHAR(60) NOT NULL,
    model_version     VARCHAR(20) NOT NULL,
    selected_variant  VARCHAR(60),
    display_name      VARCHAR(120) NOT NULL,
    description       TEXT,
    location          VARCHAR(160),
    is_active         BOOLEAN NOT NULL DEFAULT TRUE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Required as the referenced key for equipment_point's composite foreign key.
    CONSTRAINT uq_equipment_model_binding
        UNIQUE (equipment_id, model_id, model_version),
    CONSTRAINT ck_equipment_type_matches_model CHECK (
        (model_id = 'pump' AND equipment_type = 'PUMP')
        OR (model_id = 'vfd' AND equipment_type = 'VFD')
        OR (model_id = 'valve' AND equipment_type = 'VALVE')
        OR (model_id = 'tank' AND equipment_type = 'TANK')
        OR (model_id = 'ahu' AND equipment_type = 'AHU')
        OR (model_id = 'vav' AND equipment_type = 'VAV')
        OR (model_id = 'energy_meter' AND equipment_type = 'ENERGY_METER')
    ),
    CONSTRAINT fk_equipment_model
        FOREIGN KEY (model_id, model_version)
        REFERENCES public.equipment_model(model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_equipment_selected_variant
        FOREIGN KEY (model_id, model_version, selected_variant)
        REFERENCES public.equipment_model_variant(model_id, model_version, variant_key)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Binds a reusable model point to one installed/simulated equipment instance.
-- Instance-specific settings can be added here without mutating the model.
CREATE TABLE IF NOT EXISTS public.equipment_point (
    equipment_point_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id       VARCHAR(50) NOT NULL,
    model_id           VARCHAR(60) NOT NULL,
    model_version      VARCHAR(20) NOT NULL,
    point_id           BIGINT NOT NULL,
    is_enabled         BOOLEAN NOT NULL DEFAULT TRUE,
    instance_metadata  JSONB NOT NULL DEFAULT '{}'::JSONB,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_equipment_point UNIQUE (equipment_id, point_id),
    CONSTRAINT fk_equipment_point_equipment
        FOREIGN KEY (equipment_id, model_id, model_version)
        REFERENCES public.equipment(equipment_id, model_id, model_version)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_equipment_point_definition
        FOREIGN KEY (point_id, model_id, model_version)
        REFERENCES public.point_definition(point_id, model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_equipment_point_equipment
    ON public.equipment_point (equipment_id);

-- Relationship definitions are model-level declarations copied from YAML.
-- target_reference remains text because targets may be external objects/zones.
CREATE TABLE IF NOT EXISTS public.equipment_model_relationship (
    relationship_definition_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id          VARCHAR(60) NOT NULL,
    model_version     VARCHAR(20) NOT NULL,
    relationship_type VARCHAR(80) NOT NULL,
    target_reference  VARCHAR(120) NOT NULL,
    is_required       BOOLEAN NOT NULL,
    description       TEXT,
    CONSTRAINT fk_model_relationship_model
        FOREIGN KEY (model_id, model_version)
        REFERENCES public.equipment_model(model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_model_relationship
        UNIQUE (model_id, model_version, relationship_type, target_reference)
);

-- Actual instance-to-instance or instance-to-external-object relationships.
CREATE TABLE IF NOT EXISTS public.equipment_relationship (
    equipment_relationship_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_equipment_id VARCHAR(50) NOT NULL
        REFERENCES public.equipment(equipment_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    relationship_type VARCHAR(80) NOT NULL,
    target_equipment_id VARCHAR(50)
        REFERENCES public.equipment(equipment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    external_target_reference VARCHAR(160),
    description       TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT ck_equipment_relationship_one_target CHECK (
        (target_equipment_id IS NOT NULL AND external_target_reference IS NULL)
        OR
        (target_equipment_id IS NULL AND external_target_reference IS NOT NULL)
    )
);

CREATE TABLE IF NOT EXISTS public.protocol_mapping (
    mapping_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_point_id  BIGINT NOT NULL
        REFERENCES public.equipment_point(equipment_point_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    protocol            VARCHAR(30) NOT NULL,
    endpoint_id         VARCHAR(100),
    address_type        VARCHAR(40) NOT NULL,
    address             VARCHAR(255) NOT NULL,
    properties          JSONB NOT NULL DEFAULT '{}'::JSONB,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    description         TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT ck_protocol_name CHECK (
        protocol IN (
            'MODBUS_TCP', 'MODBUS_RTU',
            'BACNET_IP', 'BACNET_MSTP', 'BACNET_SC',
            'KNX_IP', 'KNX_TP',
            'ETHERNET_IP', 'OPC_UA', 'MQTT_SPARKPLUG_B'
        )
    ),
    CONSTRAINT uq_protocol_mapping
        UNIQUE NULLS NOT DISTINCT
        (equipment_point_id, protocol, endpoint_id, address_type, address)
);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_equipment_point
    ON public.protocol_mapping (equipment_point_id);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_protocol_endpoint
    ON public.protocol_mapping (protocol, endpoint_id);

-- Resolves the model's base and selected-variant point set for each instance.
CREATE OR REPLACE VIEW public.effective_point_definition AS
SELECT
    e.equipment_id,
    e.model_id,
    e.model_version,
    e.selected_variant,
    ep.equipment_point_id,
    pd.point_id,
    pd.point_name,
    pd.category,
    pd.semantic_data_type,
    pd.unit,
    pd.direction,
    pd.access_scope,
    pd.command_behavior,
    pd.is_required,
    pd.range_min,
    pd.range_max,
    pd.enum_values,
    pd.variant_key,
    pd.description,
    ep.is_enabled,
    ep.instance_metadata
FROM public.equipment AS e
JOIN public.equipment_point AS ep
  ON ep.equipment_id = e.equipment_id
JOIN public.point_definition AS pd
  ON pd.point_id = ep.point_id
WHERE
    ep.is_enabled = TRUE
    AND (pd.variant_key IS NULL OR pd.variant_key = e.selected_variant)
    AND NOT EXISTS (
        SELECT 1
        FROM public.equipment_model_variant_exclusion AS x
        WHERE x.model_id = e.model_id
          AND x.model_version = e.model_version
          AND x.variant_key = e.selected_variant
          AND x.point_name = pd.point_name
    );

COMMIT;

-- YAML-derived model, variant, point, exclusion, relationship and example-instance
-- seed data is generated separately from models/equipment/*.yaml.
-- Protocol mappings are instance-specific and must be configured only after the
-- target controller/device address plan is known.
--
-- Historian integration is a later, separately reviewed migration. Do not add
-- point identifiers to public.point_history until its actual schema, keys,
-- timestamp and value representation have been inspected and agreed.
