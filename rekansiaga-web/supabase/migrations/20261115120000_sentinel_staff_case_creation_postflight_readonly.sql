-- Read-only verification after the owner applies 20261115120000_sentinel_staff_case_creation.sql.
WITH fn AS (
  SELECT p.oid, p.prosecdef, p.proconfig, p.proacl, p.proowner, p.prosrc
  FROM pg_proc p
  WHERE p.oid = to_regprocedure('public.sentinel_open_test_case_from_observation(uuid)')
), audit_table AS (
  SELECT c.oid, c.relrowsecurity
  FROM pg_class c
  WHERE c.oid = to_regclass('public.sentinel_case_open_audit')
), index_state AS (
  SELECT i.indisunique, i.indisvalid, pg_get_indexdef(i.indexrelid) AS definition
  FROM pg_index i
  WHERE i.indexrelid = to_regclass('public.sentinel_one_test_case_per_observation_idx')
), audit_counts AS (
  SELECT count(*)::integer AS audit_rows FROM public.sentinel_case_open_audit
)
SELECT jsonb_build_object(
  'postflight_pass',
    EXISTS (SELECT 1 FROM fn)
    AND (SELECT prosecdef FROM fn)
    AND (SELECT 'search_path=""' = ANY(coalesce(proconfig, ARRAY[]::text[])) FROM fn)
    AND NOT has_function_privilege('anon','public.sentinel_open_test_case_from_observation(uuid)','EXECUTE')
    AND has_function_privilege('authenticated','public.sentinel_open_test_case_from_observation(uuid)','EXECUTE')
    AND NOT EXISTS (
      SELECT 1 FROM aclexplode(coalesce((SELECT proacl FROM fn), acldefault('f',(SELECT proowner FROM fn)))) acl
      WHERE acl.grantee = 0 AND acl.privilege_type = 'EXECUTE'
    )
    AND EXISTS (SELECT 1 FROM audit_table WHERE relrowsecurity)
    AND NOT has_table_privilege('anon','public.sentinel_case_open_audit','SELECT')
    AND NOT has_table_privilege('anon','public.sentinel_case_open_audit','INSERT')
    AND NOT has_table_privilege('authenticated','public.sentinel_case_open_audit','INSERT')
    AND has_table_privilege('authenticated','public.sentinel_case_open_audit','SELECT')
    AND EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname='public' AND tablename='sentinel_case_open_audit'
        AND policyname='sentinel_case_open_audit_staff_read'
        AND qual ILIKE '%has_staff_role%'
    )
    AND (SELECT indisunique AND indisvalid FROM index_state)
    AND (SELECT definition ILIKE '%observation_id%' AND definition ILIKE '%mode%' FROM index_state)
    AND (SELECT prosrc ILIKE '%auth.uid()%' AND prosrc ILIKE '%has_staff_role%'
      AND prosrc ILIKE '%super_admin%' AND prosrc ILIKE '%report_verifier%'
      AND prosrc ILIKE '%quality_status%' AND prosrc ILIKE '%sentinel_device_registry%'
      AND prosrc NOT ILIKE '%public_alert%' FROM fn)
    AND (SELECT count(*) = 0 FROM (
      SELECT observation_id FROM public.sentinel_monitoring_cases
      WHERE observation_id IS NOT NULL AND mode='TEST'
      GROUP BY observation_id HAVING count(*) > 1
    ) duplicates),
  'rpc',(
    SELECT jsonb_build_object(
      'exists', oid IS NOT NULL,
      'security_definer', prosecdef,
      'empty_search_path', 'search_path=""' = ANY(coalesce(proconfig, ARRAY[]::text[])),
      'checks_session_and_staff_role', prosrc ILIKE '%auth.uid()%' AND prosrc ILIKE '%has_staff_role%' AND prosrc ILIKE '%super_admin%' AND prosrc ILIKE '%report_verifier%',
      'checks_test_observation_source', prosrc ILIKE '%quality_status%' AND prosrc ILIKE '%sentinel_device_registry%',
      'contains_public_alert_path', prosrc ILIKE '%public_alert%',
      'anon_execute', has_function_privilege('anon',oid,'EXECUTE'),
      'authenticated_execute', has_function_privilege('authenticated',oid,'EXECUTE'),
      'public_execute', EXISTS (
        SELECT 1 FROM aclexplode(coalesce(proacl, acldefault('f',proowner))) acl
        WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
      )
    ) FROM fn
  ),
  'unique_index',(SELECT to_jsonb(index_state) FROM index_state),
  'audit_table_rls_enabled',(SELECT relrowsecurity FROM audit_table),
  'audit_staff_policy_exists',EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname='public'
      AND tablename='sentinel_case_open_audit' AND policyname='sentinel_case_open_audit_staff_read'
  ),
  'audit_rows',(SELECT audit_rows FROM audit_counts),
  'case_observation_duplicates',(SELECT count(*)::integer FROM (
    SELECT observation_id FROM public.sentinel_monitoring_cases
    WHERE observation_id IS NOT NULL AND mode='TEST'
    GROUP BY observation_id HAVING count(*) > 1
  ) duplicates),
  'existing_observations',jsonb_build_object(
    'count',(SELECT count(*)::integer FROM public.sentinel_observations),
    'id_digest',(SELECT md5(coalesce(string_agg(id::text,',' ORDER BY id),'')) FROM public.sentinel_observations)
  ),
  'migration_history_note','Read-only verification only. CLI migration history remains untouched.'
) AS sentinel_staff_case_creation_postflight;
