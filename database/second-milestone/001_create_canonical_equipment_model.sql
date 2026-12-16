-- Milestone 2: canonical equipment model, point definitions and protocol mappings
-- Target database: automation_platform
-- PostgreSQL 18+
--
-- DESIGN DRAFT ONLY. Do not execute against automation_platform.
--
-- This migration creates the canonical schema only. YAML-derived model, variant,
-- equipment and point seed data will be generated and reviewed separately.
-- Protocol wire representation/scaling belongs in protocol_mapping.properties.
--
-- Historian integration is deliberately excluded. The existing
-- public.point_history schema and its real column names must be inspected before
-- any ALTER, foreign key, index, or backfill is proposed.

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

-- Records base points excluded when a particular model variant is selected.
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
        ON UPDATE CASCADE ON DELETE CASCADE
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

    CONSTRAINT ck_equipment_type CHECK (
        equipment_type IN (
            'PUMP', 'VFD', 'VALVE', 'TANK',
            'AHU', 'VAV', 'ENERGY_METER'
        )
    ),
    CONSTRAINT uq_equipment_model_reference
        UNIQUE (equipment_id, model_id, model_version),
    CONSTRAINT fk_equipment_model
        FOREIGN KEY (model_id, model_version)
        REFERENCES public.equipment_model(model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_equipment_selected_variant
        FOREIGN KEY (model_id, model_version, selected_variant)
        REFERENCES public.equipment_model_variant(model_id, model_version, variant_key)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.point_definition (
    point_id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id         VARCHAR(50) NOT NULL,
    model_id             VARCHAR(60) NOT NULL,
    model_version        VARCHAR(20) NOT NULL,
    point_name           VARCHAR(100) NOT NULL,
    display_name         VARCHAR(120) NOT NULL,

    -- Canonical, protocol-neutral point semantics.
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

    CONSTRAINT fk_point_equipment_model
        FOREIGN KEY (equipment_id, model_id, model_version)
        REFERENCES public.equipment(equipment_id, model_id, model_version)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_point_variant
        FOREIGN KEY (model_id, model_version, variant_key)
        REFERENCES public.equipment_model_variant(model_id, model_version, variant_key)
        ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT uq_point_equipment_name_variant
        UNIQUE NULLS NOT DISTINCT (equipment_id, point_name, variant_key),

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
            AND command_behavior IN ('maintained', 'not_applicable'))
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
        (semantic_data_type = 'enum' AND jsonb_typeof(enum_values) = 'array')
    ),
    CONSTRAINT ck_point_enum_values_required CHECK (
        semantic_data_type <> 'enum' OR enum_values IS NOT NULL
    )
);

CREATE INDEX IF NOT EXISTS idx_point_definition_equipment
    ON public.point_definition (equipment_id);

CREATE INDEX IF NOT EXISTS idx_point_definition_model_variant
    ON public.point_definition (model_id, model_version, variant_key);

CREATE TABLE IF NOT EXISTS public.protocol_mapping (
    mapping_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    point_id         BIGINT NOT NULL
                     REFERENCES public.point_definition(point_id)
                     ON UPDATE CASCADE ON DELETE CASCADE,
    protocol         VARCHAR(30) NOT NULL,
    endpoint_id      VARCHAR(100),
    address_type     VARCHAR(40) NOT NULL,
    address          VARCHAR(255) NOT NULL,
    properties       JSONB NOT NULL DEFAULT '{}'::JSONB,
    is_active        BOOLEAN NOT NULL DEFAULT TRUE,
    description      TEXT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),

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
        (point_id, protocol, endpoint_id, address_type, address)
);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_point
    ON public.protocol_mapping (point_id);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_protocol_endpoint
    ON public.protocol_mapping (protocol, endpoint_id);

-- Effective point view: base points remain applicable unless excluded by the
-- equipment's selected variant; variant-specific points apply only to that
-- selected variant. This keeps both the full model definition and the selected
-- equipment configuration queryable.
CREATE OR REPLACE VIEW public.effective_point_definition AS
SELECT pd.*
FROM public.point_definition AS pd
JOIN public.equipment AS e
  ON e.equipment_id = pd.equipment_id
WHERE
    (pd.variant_key IS NULL OR pd.variant_key = e.selected_variant)
    AND NOT EXISTS (
        SELECT 1
        FROM public.equipment_model_variant_exclusion AS x
        WHERE x.model_id = e.model_id
          AND x.model_version = e.model_version
          AND x.variant_key = e.selected_variant
          AND x.point_name = pd.point_name
    );

COMMIT;

-- YAML-derived model, variant, exclusion, equipment and point seed data will be
-- supplied by a separate reviewed seed-generation step. Protocol mappings will
-- also be seeded separately so wire encodings never leak into point semantics.
--
-- Historian integration is a later, separately reviewed migration. Do not add
-- point_id to public.point_history until its actual schema, keys, timestamp and
-- value representation have been inspected and a deterministic mapping agreed.
