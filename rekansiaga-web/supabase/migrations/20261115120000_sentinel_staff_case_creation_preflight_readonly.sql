-- Read-only preflight for 20261115120000_sentinel_staff_case_creation.sql.
-- First manually confirm the Dashboard is connected to rekansiaga-dev.
WITH target_tables AS (
  SELECT unnest(ARRAY[
    'sentinel_observations', 'sentinel_monitoring_cases',
    'sentinel_device_registry', 'sentinel_station_registry'
  ]) AS table_name
), table_state AS (
  SELECT t.table_name, c.oid IS NOT NULL AS exists,
         coalesce(c.relrowsecurity, false) AS rls_enabled
  FROM target_tables t
  LEFT JOIN pg_class c ON c.oid = to_regclass('public.' || t.table_name)
), duplicate_state AS (
  SELECT count(*)::integer AS duplicate_observation_groups
  FROM (
    SELECT observation_id
    FROM public.sentinel_monitoring_cases
    WHERE observation_id IS NOT NULL AND mode = 'TEST'
    GROUP BY observation_id HAVING count(*) > 1
  ) duplicates
), function_state AS (
  SELECT p.oid, p.prosecdef, p.proconfig, p.proacl, p.proowner
  FROM pg_proc p
  WHERE p.oid = to_regprocedure('public.has_staff_role(text[])')
), current_privileges AS (
  SELECT
    has_table_privilege('anon','public.sentinel_monitoring_cases','SELECT') AS anon_case_read,
    has_table_privilege('anon','public.sentinel_monitoring_cases','INSERT') AS anon_case_insert,
    has_table_privilege('authenticated','public.sentinel_monitoring_cases','INSERT') AS staff_case_insert,
    has_table_privilege('authenticated','public.sentinel_monitoring_cases','UPDATE') AS staff_case_update,
    has_table_privilege('authenticated','public.sentinel_monitoring_cases','DELETE') AS staff_case_delete
), objects AS (
  SELECT
    to_regprocedure('public.sentinel_open_test_case_from_observation(uuid)') IS NOT NULL AS rpc_exists,
    to_regclass('public.sentinel_case_open_audit') IS NOT NULL AS audit_table_exists,
    EXISTS (SELECT 1 FROM pg_class WHERE relname='sentinel_one_test_case_per_observation_idx' AND relkind='i') AS index_name_exists,
    EXISTS (SELECT 1 FROM pg_policy WHERE polname='sentinel_case_open_audit_staff_read') AS policy_name_exists,
    EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='sentinel_observations' AND policyname='sentinel_observations_internal_read') AS observation_staff_policy_exists,
    EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='sentinel_monitoring_cases' AND policyname='sentinel_cases_internal_read') AS case_staff_policy_exists
)
SELECT jsonb_build_object(
  'target_note','Confirm the Supabase Dashboard project selector says rekansiaga-dev before any write.',
  'preflight_pass',
    (SELECT bool_and(exists AND rls_enabled) FROM table_state)
    AND (SELECT duplicate_observation_groups = 0 FROM duplicate_state)
    AND NOT (SELECT rpc_exists OR audit_table_exists OR index_name_exists OR policy_name_exists FROM objects)
    AND (SELECT oid IS NOT NULL FROM function_state)
    AND (SELECT prosecdef FROM function_state)
    AND (SELECT 'search_path=""' = ANY(coalesce(proconfig, ARRAY[]::text[])) FROM function_state)
    AND has_function_privilege('authenticated','public.has_staff_role(text[])','EXECUTE')
    AND (SELECT observation_staff_policy_exists AND case_staff_policy_exists FROM objects)
    AND NOT (SELECT anon_case_read OR anon_case_insert OR staff_case_insert OR staff_case_update OR staff_case_delete FROM current_privileges),
  'required_existing_tables',(SELECT jsonb_agg(to_jsonb(table_state) ORDER BY table_name) FROM table_state),
  'duplicate_test_observation_groups',(SELECT duplicate_observation_groups FROM duplicate_state),
  'existing_staff_role_helper',(
    SELECT jsonb_build_object(
      'signature', CASE WHEN oid IS NULL THEN NULL ELSE 'public.has_staff_role(text[])' END,
      'security_definer', prosecdef,
      'empty_search_path', 'search_path=""' = ANY(coalesce(proconfig, ARRAY[]::text[]))
    ) FROM function_state
  ),
  'current_case_permissions',(SELECT to_jsonb(current_privileges) FROM current_privileges),
  'conflicts',(SELECT to_jsonb(objects) FROM objects),
  'existing_staff_read_policies', jsonb_build_object(
    'observation_policy',(SELECT observation_staff_policy_exists FROM objects),
    'case_policy',(SELECT case_staff_policy_exists FROM objects)
  ),
  'existing_observations',jsonb_build_object(
    'count',(SELECT count(*)::integer FROM public.sentinel_observations),
    'id_digest',(SELECT md5(coalesce(string_agg(id::text,',' ORDER BY id),'')) FROM public.sentinel_observations)
  ),
  'migration_history_note','This is read-only. Do not create or modify Supabase CLI migration history from SQL Editor.'
) AS sentinel_staff_case_creation_preflight;
