-- Read-only postflight verification after an explicitly approved application.
WITH expected_tables(table_name) AS (
  VALUES ('sentinel_station_registry'),('sentinel_device_registry'),('sentinel_device_heartbeats'),
    ('sentinel_source_checks'),('sentinel_calibrations'),('sentinel_observations'),
    ('sentinel_monitoring_cases'),('sentinel_case_reviews'),('sentinel_registry_audit')
), table_state AS (
  SELECT e.table_name, c.oid IS NOT NULL AS exists,
    COALESCE(c.relrowsecurity,false) AS rls_enabled,
    COALESCE(has_table_privilege('anon',c.oid,'SELECT'),false) AS anon_can_select,
    COALESCE(has_table_privilege('anon',c.oid,'INSERT'),false) AS anon_can_insert,
    COALESCE(has_table_privilege('anon',c.oid,'UPDATE'),false) AS anon_can_update,
    COALESCE(has_table_privilege('anon',c.oid,'DELETE'),false) AS anon_can_delete,
    COALESCE(has_table_privilege('authenticated',c.oid,'SELECT'),false) AS authenticated_has_select,
    COALESCE(has_table_privilege('authenticated',c.oid,'INSERT'),false) AS authenticated_has_insert,
    COALESCE(has_table_privilege('authenticated',c.oid,'UPDATE'),false) AS authenticated_has_update,
    COALESCE(has_table_privilege('authenticated',c.oid,'DELETE'),false) AS authenticated_has_delete
  FROM expected_tables e
  LEFT JOIN pg_class c ON c.oid=to_regclass('public.'||e.table_name)
), function_state AS (
  SELECT p.proname, p.prosecdef, p.proconfig,
    has_function_privilege('anon',p.oid,'EXECUTE') AS anon_can_execute,
    has_function_privilege('authenticated',p.oid,'EXECUTE') AS authenticated_can_execute,
    has_function_privilege('service_role',p.oid,'EXECUTE') AS service_role_can_execute
  FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public' AND p.proname LIKE 'sentinel_%'
)
SELECT jsonb_build_object(
  'tables',COALESCE((SELECT jsonb_agg(to_jsonb(t) ORDER BY t.table_name) FROM table_state t),'[]'::jsonb),
  'all_nine_tables_exist_and_rls_enabled',(SELECT count(*)=9 AND bool_and(exists AND rls_enabled) FROM table_state),
  'authenticated_has_no_direct_write',(SELECT bool_and(NOT authenticated_has_insert AND NOT authenticated_has_update AND NOT authenticated_has_delete) FROM table_state),
  'anonymous_has_no_table_access',(SELECT bool_and(NOT anon_can_select AND NOT anon_can_insert AND NOT anon_can_update AND NOT anon_can_delete) FROM table_state),
  'read_policies',COALESCE((
    SELECT jsonb_agg(jsonb_build_object('table',tablename,'policy',policyname,'roles',roles,'command',cmd) ORDER BY tablename,policyname)
    FROM pg_policies WHERE (schemaname='public' AND tablename LIKE 'sentinel_%')
      OR (schemaname='storage' AND tablename='objects' AND policyname='sentinel_evidence_staff_read')
  ),'[]'::jsonb),
  'evidence_bucket',(
    SELECT jsonb_build_object('exists',count(*)=1,'private',bool_and(NOT public),'max_bytes',max(file_size_limit),'allowed_mime_types',(array_agg(allowed_mime_types::text))[1])
    FROM storage.buckets WHERE id='sentinel-evidence'
  ),
  'functions',COALESCE((SELECT jsonb_agg(to_jsonb(f) ORDER BY f.proname) FROM function_state f),'[]'::jsonb),
  'migration_history_table_exists',to_regclass('supabase_migrations.schema_migrations') IS NOT NULL
) AS sentinel_migration_postflight;
