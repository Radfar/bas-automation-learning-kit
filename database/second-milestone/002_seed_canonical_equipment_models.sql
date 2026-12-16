-- Generated from models/equipment/*.yaml by scripts/generate_equipment_model_seed.py
-- Review this file before any execution. It contains model templates and example instances only.
-- Model versions are treated as immutable; create a new model_version for semantic changes.
-- It does not configure protocol addresses or modify the historian.

BEGIN;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('ahu', '1.1.0', 'Air Handling Unit', '["building_automation"]'::jsonb, 'Single-duct VAV air handler with a local DDC controller and VFD-driven supply fan.', 'models/equipment/ahu.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'ahu_enable_request', 'command', 'boolean', NULL, 'read_write', 'supervisory', 'maintained', TRUE, NULL, NULL, NULL, NULL, 'Maintained BAS request to enable AHU operation; local controller evaluates mode, HOA and safeties.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'reset_request', 'command', 'boolean', NULL, 'write', 'supervisory', 'momentary', FALSE, NULL, NULL, NULL, NULL, 'Momentary request to reset resettable faults after cause is cleared.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'operating_mode', 'status', 'enum', NULL, 'read', 'controller_internal', 'not_applicable', TRUE, NULL, NULL, '["unoccupied","occupied","warmup","cooldown","setup","setback"]'::jsonb, NULL, 'Current AHU sequence mode determined by schedule and control logic.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'occupied_status', 'status', 'boolean', NULL, 'read', 'controller_internal', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Effective occupied state after schedule and permitted overrides.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'hoa_status', 'status', 'enum', NULL, 'read', 'local_input', 'not_applicable', FALSE, NULL, NULL, '["hand","off","auto"]'::jsonb, NULL, 'Local hardwired hand-off-auto selector state, if provided.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_fan_run_output', 'controller_output', 'boolean', NULL, 'read', 'controller_internal', 'maintained', TRUE, NULL, NULL, NULL, NULL, 'Maintained controller output to VFD run input or starter circuit.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'fan_running_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'VFD running status and/or independent fan proof.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'fan_fault_status', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Fan or associated drive fault summary.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_air_temperature_setpoint', 'setpoint', 'real', 'degF', 'read_write', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Target supply-air temperature.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_air_pressure_setpoint', 'setpoint', 'real', 'inH2O', 'read_write', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Target supply duct static pressure.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'fan_speed_command', 'controller_output', 'real', 'percent', 'read', 'controller_internal', 'not_applicable', FALSE, 0, 100, NULL, NULL, 'VFD speed reference generated by local duct static-pressure control.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'fan_speed_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', FALSE, 0, 100, NULL, NULL, 'Actual or drive-reported normalized fan speed.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_air_temperature', 'measurement', 'real', 'degF', 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Supply-air temperature.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'return_air_temperature', 'measurement', 'real', 'degF', 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Return-air temperature.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_air_pressure', 'measurement', 'real', 'inH2O', 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Supply duct static pressure.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'supply_airflow', 'measurement', 'real', 'cfm', 'read', 'supervisory', 'not_applicable', FALSE, 0, NULL, NULL, NULL, 'Supply airflow if measured or calculated.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('ahu', '1.1.0', 'filter_dirty_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Filter service/differential-pressure alarm.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('AHU-101', 'AHU', 'ahu', '1.1.0', NULL, 'Air Handling Unit', 'Single-duct VAV air handler with a local DDC controller and VFD-driven supply fan.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'ahu_enable_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'reset_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'operating_mode'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'occupied_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'hoa_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_fan_run_output'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'fan_running_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'fan_fault_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_air_temperature_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_air_pressure_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'fan_speed_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'fan_speed_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_air_temperature'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'return_air_temperature'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_air_pressure'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'supply_airflow'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'AHU-101', 'ahu', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'ahu' AND pd.model_version = '1.1.0' AND pd.point_name = 'filter_dirty_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('ahu', '1.1.0', 'supplies_air_to', 'VAV-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('ahu', '1.1.0', 'fan_driven_by', 'VFD-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('energy_meter', '1.1.0', 'Electrical Energy Meter', '["industrial_automation","building_automation"]'::jsonb, 'Electrical meter monitoring a configured feeder or distribution point.', 'models/equipment/energy-meter.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'voltage', 'measurement', 'real', 'V', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'RMS voltage; phase/line basis must be defined by implementation.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'current', 'measurement', 'real', 'A', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'RMS current; phase or aggregate basis must be defined.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'frequency', 'measurement', 'real', 'Hz', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Electrical supply frequency.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'active_power', 'measurement', 'real', 'kW', 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Active power; sign convention must be defined for import/export.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'power_factor', 'measurement', 'real', 'dimensionless', 'read', 'supervisory', 'not_applicable', TRUE, -1, 1, NULL, NULL, 'Power factor; dimensionless, not a percentage.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'active_energy_import', 'measurement', 'real', 'kWh', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Accumulated imported active energy.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'demand', 'measurement', 'real', 'kW', 'read', 'supervisory', 'not_applicable', FALSE, 0, NULL, NULL, NULL, 'Demand; integration window and method are meter-specific.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'communication_status', 'status', 'enum', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, '["online","stale","unavailable"]'::jsonb, NULL, 'Communication/data freshness state.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('energy_meter', '1.1.0', 'meter_fault', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Meter/device fault summary if available.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('EM-101', 'ENERGY_METER', 'energy_meter', '1.1.0', NULL, 'Electrical Energy Meter', 'Electrical meter monitoring a configured feeder or distribution point.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'voltage'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'current'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'frequency'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'active_power'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'power_factor'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'active_energy_import'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'demand'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'communication_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'EM-101', 'energy_meter', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'energy_meter' AND pd.model_version = '1.1.0' AND pd.point_name = 'meter_fault'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('energy_meter', '1.1.0', 'monitors', 'configured_electrical_feeder', TRUE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('pump', '1.1.0', 'Process Pump', '["industrial_automation","building_automation"]'::jsonb, 'Generic motor-driven pump for fluid transfer.', 'models/equipment/pump.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'run_enable_request', 'command', 'boolean', NULL, 'read_write', 'supervisory', 'maintained', TRUE, NULL, NULL, NULL, NULL, 'Maintained request for pump operation while permitted.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'reset_request', 'command', 'boolean', NULL, 'write', 'supervisory', 'momentary', TRUE, NULL, NULL, NULL, NULL, 'Momentary request to reset resettable faults after the fault cause is cleared.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'mode', 'mode', 'enum', NULL, 'read_write', 'supervisory', 'not_applicable', TRUE, NULL, NULL, '["manual","auto"]'::jsonb, NULL, 'Pump operating mode selection.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'speed_setpoint', 'setpoint', 'real', 'percent', 'read_write', 'supervisory', 'not_applicable', FALSE, 0, 100, NULL, NULL, 'Requested normalized speed reference for variable-speed pump variants.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'controller_run_output', 'controller_output', 'boolean', NULL, 'read', 'controller_internal', 'maintained', TRUE, NULL, NULL, NULL, NULL, 'Maintained controller output to VFD run input or starter circuit.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'running_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Controller/equipment running state.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'ready_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Pump availability according to the configured model.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'run_feedback', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Run indication from the configured feedback source.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'fault_status', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Active pump fault summary.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'flow_rate', 'measurement', 'real', 'gpm', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Measured or simulated process flow.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'speed_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', FALSE, 0, 100, NULL, NULL, 'Measured or simulated normalized speed.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('pump', '1.1.0', 'low_flow_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Low flow under configured running conditions.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('P-101', 'PUMP', 'pump', '1.1.0', NULL, 'Process Pump', 'Generic motor-driven pump for fluid transfer.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'run_enable_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'reset_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'mode'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'speed_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'controller_run_output'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'running_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'ready_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'run_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'fault_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'flow_rate'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'speed_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'P-101', 'pump', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'pump' AND pd.model_version = '1.1.0' AND pd.point_name = 'low_flow_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('pump', '1.1.0', 'driven_by', 'VFD-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('pump', '1.1.0', 'takes_suction_from', 'T-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('pump', '1.1.0', 'discharges_through', 'VLV-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('tank', '1.1.0', 'Storage Tank', '["industrial_automation"]'::jsonb, 'Generic vessel for level monitoring and threshold-based process exercises.', 'models/equipment/tank.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'level', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Level as percentage of configured usable measurement span.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'low_level_setpoint', 'setpoint', 'real', 'percent', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Low-level threshold; must be less than high-level threshold.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'high_level_setpoint', 'setpoint', 'real', 'percent', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'High-level threshold; must be greater than low-level threshold.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'low_level_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Level is at or below configured low threshold.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'high_level_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Level is at or above configured high threshold.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'low_level_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Configured low-level alarm condition.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'high_level_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Configured high-level alarm condition.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('tank', '1.1.0', 'temperature', 'measurement', 'real', 'degF', 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Liquid temperature if sensor/model includes it.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('T-101', 'TANK', 'tank', '1.1.0', NULL, 'Storage Tank', 'Generic vessel for level monitoring and threshold-based process exercises.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'level'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'low_level_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'high_level_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'low_level_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'high_level_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'low_level_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'high_level_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'T-101', 'tank', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'tank' AND pd.model_version = '1.1.0' AND pd.point_name = 'temperature'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('tank', '1.1.0', 'supplies_suction_to', 'P-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('valve', '1.2.0', 'Control Valve', '["industrial_automation","building_automation"]'::jsonb, 'Control valve with selectable modulating or two-position actuator/control variant.', 'models/equipment/valve.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.equipment_model_variant
    (model_id, model_version, variant_key, description, is_default)
VALUES
    ('valve', '1.2.0', 'modulating', NULL, TRUE)
ON CONFLICT (model_id, model_version, variant_key) DO NOTHING;

INSERT INTO public.equipment_model_variant
    (model_id, model_version, variant_key, description, is_default)
VALUES
    ('valve', '1.2.0', 'two_position', NULL, FALSE)
ON CONFLICT (model_id, model_version, variant_key) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'position_setpoint', 'setpoint', 'real', 'percent', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Requested modulating valve position.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'position_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Actual or simulated valve position.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'open_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Derived open state based on configured position feedback or open limit input.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'closed_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Derived closed state based on configured position feedback or closed limit input.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'in_position_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Modulating feedback is within configured tolerance of position setpoint.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'actuator_fault', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Actuator fault summary.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'open_command', 'command', 'boolean', NULL, 'read_write', 'supervisory', 'maintained', TRUE, NULL, NULL, NULL, 'two_position', 'Maintained request for valve open.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'close_command', 'command', 'boolean', NULL, 'read_write', 'supervisory', 'maintained', TRUE, NULL, NULL, NULL, 'two_position', 'Maintained request for valve close; contradictory simultaneous requests are invalid.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'open_limit_status', 'status', 'boolean', NULL, 'read', 'local_input', 'not_applicable', TRUE, NULL, NULL, NULL, 'two_position', 'Open end-position limit-switch input.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('valve', '1.2.0', 'closed_limit_status', 'status', 'boolean', NULL, 'read', 'local_input', 'not_applicable', TRUE, NULL, NULL, NULL, 'two_position', 'Closed end-position limit-switch input.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment_model_variant_exclusion
    (model_id, model_version, variant_key, point_name)
VALUES
    ('valve', '1.2.0', 'two_position', 'position_setpoint')
ON CONFLICT DO NOTHING;

INSERT INTO public.equipment_model_variant_exclusion
    (model_id, model_version, variant_key, point_name)
VALUES
    ('valve', '1.2.0', 'two_position', 'position_feedback')
ON CONFLICT DO NOTHING;

INSERT INTO public.equipment_model_variant_exclusion
    (model_id, model_version, variant_key, point_name)
VALUES
    ('valve', '1.2.0', 'two_position', 'in_position_status')
ON CONFLICT DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('VLV-101', 'VALVE', 'valve', '1.2.0', 'modulating', 'Control Valve', 'Control valve with selectable modulating or two-position actuator/control variant.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'position_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'position_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'open_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'closed_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'in_position_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'actuator_fault'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'open_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'close_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'open_limit_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VLV-101', 'valve', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'valve' AND pd.model_version = '1.2.0' AND pd.point_name = 'closed_limit_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('valve', '1.2.0', 'installed_in', 'process_or_hvac_line', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('vav', '1.2.0', 'Pressure-Independent VAV Terminal', '["building_automation"]'::jsonb, 'Single-duct pressure-independent VAV terminal with local DDC control and optional hot-water reheat.', 'models/equipment/vav.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.equipment_model_variant
    (model_id, model_version, variant_key, description, is_default)
VALUES
    ('vav', '1.2.0', 'hot_water_reheat', NULL, FALSE)
ON CONFLICT (model_id, model_version, variant_key) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'occupied_status', 'status', 'boolean', NULL, 'read', 'controller_internal', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Effective zone occupancy state after schedule and timed override.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'occupancy_override_request', 'command', 'boolean', NULL, 'read', 'local_input', 'momentary', FALSE, NULL, NULL, NULL, NULL, 'Momentary local pushbutton event observed by the supervisory client; the DDC starts a temporary-occupancy timer.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'occupancy_override_active', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Temporary-occupancy override timer is currently active.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'zone_temperature_setpoint', 'setpoint', 'real', 'degF', 'read_write', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Active zone temperature target.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'minimum_airflow_setpoint', 'setpoint', 'real', 'cfm', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Minimum primary airflow limit.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'maximum_airflow_setpoint', 'setpoint', 'real', 'cfm', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Maximum primary airflow limit; must be greater than or equal to minimum.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'airflow_setpoint', 'setpoint', 'real', 'cfm', 'read', 'controller_internal', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Active airflow target calculated by local zone control sequence.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'zone_temperature', 'measurement', 'real', 'degF', 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Zone temperature.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'airflow', 'measurement', 'real', 'cfm', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Measured primary airflow.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'damper_output_command', 'controller_output', 'real', 'percent', 'read', 'controller_internal', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Local controller''s modulating output to the damper actuator.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'damper_position_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Actual or modeled damper position feedback.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'heating_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Reheat/heating active if fitted.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'cooling_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Cooling demand/state if implemented.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'low_airflow_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Airflow below configured criterion.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'temperature_deviation_alarm', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, NULL, 'Zone temperature outside configured alarm band.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'reheat_valve_output_command', 'controller_output', 'real', 'percent', 'read', 'controller_internal', 'not_applicable', TRUE, 0, 100, NULL, 'hot_water_reheat', 'Local controller''s modulating output to the reheat valve actuator.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'reheat_valve_position_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', FALSE, 0, 100, NULL, 'hot_water_reheat', 'Reheat valve actual/modelled position, if feedback is available.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vav', '1.2.0', 'discharge_air_temperature', 'measurement', 'real', 'degF', 'read', 'supervisory', 'not_applicable', FALSE, NULL, NULL, NULL, 'hot_water_reheat', 'VAV discharge-air temperature, if measured.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('VAV-101', 'VAV', 'vav', '1.2.0', NULL, 'Pressure-Independent VAV Terminal', 'Single-duct pressure-independent VAV terminal with local DDC control and optional hot-water reheat.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'occupied_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'occupancy_override_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'occupancy_override_active'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'zone_temperature_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'minimum_airflow_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'maximum_airflow_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'airflow_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'zone_temperature'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'airflow'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'damper_output_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'damper_position_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'heating_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'cooling_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'low_airflow_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'temperature_deviation_alarm'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'reheat_valve_output_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'reheat_valve_position_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VAV-101', 'vav', '1.2.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vav' AND pd.model_version = '1.2.0' AND pd.point_name = 'discharge_air_temperature'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('vav', '1.2.0', 'receives_supply_air_from', 'AHU-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('vav', '1.2.0', 'serves', 'ZONE-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

INSERT INTO public.equipment_model
    (model_id, model_version, display_name, domain, description, source_path)
VALUES
    ('vfd', '1.1.0', 'Variable Frequency Drive', '["industrial_automation","building_automation"]'::jsonb, 'Generic AC drive controlling a motor.', 'models/equipment/vfd.yaml')
ON CONFLICT (model_id, model_version) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'run_enable_command', 'command', 'boolean', NULL, 'read_write', 'supervisory', 'maintained', TRUE, NULL, NULL, NULL, NULL, 'Maintained drive run request for the direct fieldbus-control exercise.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'fault_reset_request', 'command', 'boolean', NULL, 'write', 'supervisory', 'momentary', TRUE, NULL, NULL, NULL, NULL, 'Momentary reset request after the fault cause has cleared.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'frequency_setpoint', 'setpoint', 'real', 'Hz', 'read_write', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Requested output frequency; maximum is drive-configuration dependent.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'ready_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Drive ready indication.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'running_status', 'status', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Drive reports running.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'fault_status', 'alarm', 'boolean', NULL, 'read', 'supervisory', 'not_applicable', TRUE, NULL, NULL, NULL, NULL, 'Drive fault summary.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'frequency_feedback', 'measurement', 'real', 'Hz', 'read', 'supervisory', 'not_applicable', TRUE, 0, NULL, NULL, NULL, 'Actual output frequency.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'speed_feedback', 'measurement', 'real', 'percent', 'read', 'supervisory', 'not_applicable', TRUE, 0, 100, NULL, NULL, 'Normalized motor speed feedback.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'motor_current', 'measurement', 'real', 'A', 'read', 'supervisory', 'not_applicable', FALSE, 0, NULL, NULL, NULL, 'Motor/output current as defined by the drive.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.point_definition
    (model_id, model_version, point_name, category, semantic_data_type, unit,
     direction, access_scope, command_behavior, is_required, range_min, range_max,
     enum_values, variant_key, description)
VALUES
    ('vfd', '1.1.0', 'active_power', 'measurement', 'real', 'kW', 'read', 'supervisory', 'not_applicable', FALSE, 0, NULL, NULL, NULL, 'Active power when exposed by the selected drive.')
ON CONFLICT (model_id, model_version, point_name) DO NOTHING;

INSERT INTO public.equipment
    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)
VALUES
    ('VFD-101', 'VFD', 'vfd', '1.1.0', NULL, 'Variable Frequency Drive', 'Generic AC drive controlling a motor.')
ON CONFLICT (equipment_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'run_enable_command'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'fault_reset_request'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'frequency_setpoint'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'ready_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'running_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'fault_status'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'frequency_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'speed_feedback'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'motor_current'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)
SELECT 'VFD-101', 'vfd', '1.1.0', pd.point_id
FROM public.point_definition AS pd
WHERE pd.model_id = 'vfd' AND pd.model_version = '1.1.0' AND pd.point_name = 'active_power'
ON CONFLICT (equipment_id, point_id) DO NOTHING;

INSERT INTO public.equipment_model_relationship
    (model_id, model_version, relationship_type, target_reference, is_required)
VALUES
    ('vfd', '1.1.0', 'drives', 'P-101', FALSE)
ON CONFLICT (model_id, model_version, relationship_type, target_reference)
DO NOTHING;

COMMIT;
