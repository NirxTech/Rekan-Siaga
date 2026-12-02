-- RekanSiaga P4-C3 final targeted Cloud preflight.
-- READ ONLY: one bounded SELECT over catalogs plus two aggregate conflict counts.
-- Target only: rekansiaga-dev (uiuiouosblyuqgnvfpeh).
-- Do not modify this file in the SQL Editor before execution.

WITH
target_relations(schema_name, relation_name) AS (
  VALUES
    ('public','sentinel_station_registry'),
    ('public','sentinel_device_registry'),
    ('public','sentinel_device_heartbeats'),
    ('public','sentinel_calibrations'),
    ('public','sentinel_observations'),
    ('public','sentinel_monitoring_cases'),
    ('public','sentinel_case_reviews'),
    ('public','sentinel_registry_audit'),
    ('public','sentinel_case_open_audit'),
    ('public','sentinel_evidence_metadata'),
    ('storage','objects')
),
affected_columns(table_name, column_name) AS (
  VALUES
    ('sentinel_observations','station_id'),('sentinel_observations','device_id'),
    ('sentinel_observations','event_id'),('sentinel_observations','observed_at'),
    ('sentinel_observations','received_at'),('sentinel_observations','observation_type'),
    ('sentinel_observations','measured_value'),('sentinel_observations','unit'),
    ('sentinel_observations','quality_status'),('sentinel_observations','quality_score'),
    ('sentinel_observations','quality_reason'),('sentinel_observations','calibration_id'),
    ('sentinel_observations','setup_id'),('sentinel_observations','calibration_version'),
    ('sentinel_observations','diagnostic_candidate_value'),('sentinel_observations','diagnostic_candidate_unit'),
    ('sentinel_observations','source_record_id'),('sentinel_observations','source_url'),
    ('sentinel_observations','source_authority'),('sentinel_observations','source_fetched_at'),
    ('sentinel_observations','evidence_path'),('sentinel_observations','metadata'),
    ('sentinel_observations','source_type'),('sentinel_observations','mode'),
    ('sentinel_device_registry','id'),('sentinel_device_registry','station_id'),
    ('sentinel_device_registry','device_code'),('sentinel_device_registry','token_hash'),
    ('sentinel_device_registry','is_active'),('sentinel_device_registry','stale_after_seconds'),
    ('sentinel_device_registry','offline_after_seconds'),
    ('sentinel_device_heartbeats','id'),('sentinel_device_heartbeats','device_id'),
    ('sentinel_device_heartbeats','event_id'),('sentinel_device_heartbeats','observed_at'),
    ('sentinel_device_heartbeats','received_at'),('sentinel_device_heartbeats','device_state'),
    ('sentinel_device_heartbeats','battery_percent'),('sentinel_device_heartbeats','app_version'),
    ('sentinel_device_heartbeats','connectivity'),('sentinel_device_heartbeats','error_code'),
    ('sentinel_device_heartbeats','diagnostics')
),
target_functions(function_name) AS (
  VALUES
    ('has_staff_role'),
    ('sentinel_station_dashboard'),
    ('sentinel_create_station'),
    ('sentinel_register_device'),
    ('sentinel_issue_device_token'),
    ('sentinel_ingest_heartbeat'),
    ('sentinel_ingest_observation'),
    ('sentinel_open_case'),
    ('sentinel_open_test_case_from_observation'),
    ('sentinel_review_case'),
    ('sentinel_ingest_rekanvision_heartbeat'),
    ('sentinel_ingest_rekanvision_observation')
),
relation_catalog AS (
  SELECT tr.schema_name,tr.relation_name,c.oid IS NOT NULL AS object_exists,c.relkind,
    pg_get_userbyid(c.relowner) AS owner, c.relrowsecurity AS rls_enabled,
    c.relforcerowsecurity AS force_rls
  FROM target_relations tr
  LEFT JOIN pg_namespace n ON n.nspname=tr.schema_name
  LEFT JOIN pg_class c ON c.relnamespace=n.oid AND c.relname=tr.relation_name
),
column_catalog AS (
  SELECT c.table_name,c.column_name,c.ordinal_position,c.data_type,c.udt_schema,c.udt_name,
    c.is_nullable,c.column_default,c.character_maximum_length,c.numeric_precision,c.numeric_scale
  FROM information_schema.columns c
  JOIN affected_columns a ON a.table_name=c.table_name AND a.column_name=c.column_name
  WHERE c.table_schema='public'
),
constraint_catalog AS (
  SELECT cls.relname AS table_name, con.conname AS constraint_name, con.contype,
    con.convalidated AS validated, con.condeferrable AS deferrable,
    con.condeferred AS initially_deferred, pg_get_constraintdef(con.oid,true) AS definition
  FROM pg_constraint con
  JOIN pg_class cls ON cls.oid=con.conrelid
  JOIN pg_namespace n ON n.oid=cls.relnamespace
  WHERE n.nspname='public' AND cls.relname IN (
    'sentinel_observations','sentinel_device_registry','sentinel_device_heartbeats',
    'sentinel_calibrations','sentinel_monitoring_cases','sentinel_evidence_metadata'
  )
),
index_catalog AS (
  SELECT tablename AS table_name,indexname AS index_name,indexdef AS definition
  FROM pg_indexes
  WHERE schemaname='public' AND tablename IN (
    'sentinel_observations','sentinel_device_registry','sentinel_device_heartbeats',
    'sentinel_calibrations','sentinel_monitoring_cases','sentinel_evidence_metadata'
  )
),
policy_catalog AS (
  SELECT schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check
  FROM pg_policies
  WHERE (schemaname='storage' AND tablename='objects' AND cmd IN ('SELECT','ALL'))
     OR (schemaname='public' AND tablename LIKE 'sentinel\_%' ESCAPE '\')
),
function_catalog AS (
  SELECT p.oid,n.nspname AS schema_name,p.proname AS function_name,
    p.oid::regprocedure::text AS signature,pg_get_userbyid(p.proowner) AS owner,
    p.prosecdef AS security_definer,p.proleakproof AS leakproof,p.provolatile AS volatility,
    p.proparallel AS parallel_safety,p.proconfig AS configuration,
    pg_get_function_result(p.oid) AS result_type,p.prosrc AS source
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid=p.pronamespace
  JOIN target_functions tf ON tf.function_name=p.proname
  WHERE n.nspname='public'
),
table_acl AS (
  SELECT n.nspname AS schema_name,c.relname AS relation_name,
    CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE pg_get_userbyid(x.grantee) END AS grantee,
    x.privilege_type,x.is_grantable
  FROM pg_class c
  JOIN pg_namespace n ON n.oid=c.relnamespace
  JOIN target_relations tr ON tr.schema_name=n.nspname AND tr.relation_name=c.relname
  CROSS JOIN LATERAL aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) x
  WHERE CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE pg_get_userbyid(x.grantee) END
    IN ('PUBLIC','anon','authenticated','service_role','postgres')
),
function_acl AS (
  SELECT f.signature,
    CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE pg_get_userbyid(x.grantee) END AS grantee,
    x.privilege_type,x.is_grantable
  FROM function_catalog f
  JOIN pg_proc p ON p.oid=f.oid
  CROSS JOIN LATERAL aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) x
  WHERE CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE pg_get_userbyid(x.grantee) END
    IN ('PUBLIC','anon','authenticated','service_role','postgres')
),
trigger_catalog AS (
  SELECT n.nspname AS schema_name,c.relname AS table_name,t.tgname AS trigger_name,
    pg_get_triggerdef(t.oid,true) AS definition,
    pn.nspname||'.'||p.proname AS trigger_function,
    p.prosecdef AS function_security_definer,p.proconfig AS function_configuration,
    p.prosrc AS function_source
  FROM pg_trigger t
  JOIN pg_class c ON c.oid=t.tgrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace
  JOIN pg_proc p ON p.oid=t.tgfoid
  JOIN pg_namespace pn ON pn.oid=p.pronamespace
  WHERE NOT t.tgisinternal AND n.nspname='public' AND c.relname LIKE 'sentinel\_%' ESCAPE '\'
),
view_dependencies AS (
  SELECT DISTINCT vtu.view_schema,vtu.view_name,vtu.table_schema,vtu.table_name
  FROM information_schema.view_table_usage vtu
  WHERE vtu.table_schema='public' AND vtu.table_name LIKE 'sentinel\_%' ESCAPE '\'
),
dashboard_dependents AS (
  SELECT d.deptype,
    pg_describe_object(d.classid,d.objid,d.objsubid) AS dependent_object,
    pg_describe_object(d.refclassid,d.refobjid,d.refobjsubid) AS referenced_object
  FROM pg_depend d
  WHERE d.refobjid=to_regprocedure('public.sentinel_station_dashboard()')
    AND d.deptype<>'i'
  ORDER BY dependent_object
  LIMIT 100
),
migration_ledger_catalog AS (
  SELECT jsonb_build_object(
    'status',CASE
      WHEN c.oid IS NOT NULL AND has_table_privilege(c.oid,'SELECT') THEN 'FOUND'
      WHEN c.oid IS NOT NULL THEN 'INACCESSIBLE'
      WHEN n.oid IS NOT NULL THEN 'MISSING'
      WHEN to_regclass('supabase_migrations.schema_migrations') IS NULL THEN 'MISSING'
      ELSE 'UNKNOWN'
    END,
    'schema_exists',n.oid IS NOT NULL,
    'relation_exists',c.oid IS NOT NULL,
    'resolved_relation',to_regclass('supabase_migrations.schema_migrations')::text,
    'relation_kind',c.relkind,
    'select_privilege',CASE WHEN c.oid IS NULL THEN NULL ELSE has_table_privilege(c.oid,'SELECT') END,
    'entries',NULL,
    'entries_status',CASE
      WHEN c.oid IS NULL THEN 'NOT_AVAILABLE_RELATION_MISSING'
      WHEN NOT has_table_privilege(c.oid,'SELECT') THEN 'NOT_AVAILABLE_INACCESSIBLE'
      ELSE 'NOT_QUERIED_OPTIONAL_STATIC_SAFETY'
    END,
    'note','No static FROM reference is made to the optional ledger. Missing ledger metadata is not proof that dependency migrations were not applied.'
  ) AS inspection
  FROM (SELECT 1) seed
  LEFT JOIN pg_namespace n ON n.nspname='supabase_migrations'
  LEFT JOIN pg_class c ON c.relnamespace=n.oid AND c.relname='schema_migrations'
),
storage_contract AS (
  SELECT id,name,public,file_size_limit,allowed_mime_types,
    id='sentinel-evidence' AND name='sentinel-evidence' AND NOT public
      AND file_size_limit=5242880
      AND allowed_mime_types @> ARRAY['image/jpeg','image/png']::text[]
      AND allowed_mime_types <@ ARRAY['image/jpeg','image/png']::text[] AS exact_bucket_contract
  FROM storage.buckets WHERE id='sentinel-evidence'
),
fail_closed AS (
  SELECT jsonb_build_object(
    'base_relations_present',NOT EXISTS (
      SELECT 1 FROM (VALUES
        ('public.sentinel_observations'),('public.sentinel_device_registry'),
        ('public.sentinel_device_heartbeats'),('public.sentinel_calibrations'),
        ('public.sentinel_monitoring_cases'),('storage.objects')
      ) required(name) WHERE to_regclass(required.name) IS NULL
    ),
    'sensitive_base_rls',coalesce((SELECT bool_and(relrowsecurity) FROM pg_class WHERE oid IN (
      to_regclass('public.sentinel_observations'),to_regclass('public.sentinel_device_registry'),
      to_regclass('public.sentinel_device_heartbeats'),to_regclass('public.sentinel_monitoring_cases')
    )),false),
    'exact_bucket_contract',coalesce((SELECT exact_bucket_contract FROM storage_contract),false),
    'exact_staff_read_policy',EXISTS(SELECT 1 FROM pg_policies
      WHERE schemaname='storage' AND tablename='objects'
        AND policyname='sentinel_evidence_staff_read' AND cmd='SELECT'
        AND roles=ARRAY['authenticated']::name[]
        AND qual LIKE '%sentinel-evidence%' AND qual LIKE '%has_staff_role%'
        AND qual LIKE '%super_admin%' AND qual LIKE '%report_verifier%'),
    'base_quality_constraint_present',EXISTS(SELECT 1 FROM pg_constraint
      WHERE conrelid=to_regclass('public.sentinel_observations')
        AND conname='sentinel_observations_quality_status_check'),
    'p4_columns_absent',NOT EXISTS(SELECT 1 FROM information_schema.columns
      WHERE table_schema='public' AND (
        (table_name='sentinel_observations' AND column_name IN (
          'setup_id','calibration_version','diagnostic_candidate_value','diagnostic_candidate_unit','source_type'))
        OR (table_name='sentinel_device_registry' AND column_name IN ('stale_after_seconds','offline_after_seconds'))
        OR (table_name='sentinel_device_heartbeats' AND column_name IN ('connectivity','error_code','diagnostics'))
      )),
    'evidence_metadata_absent',to_regclass('public.sentinel_evidence_metadata') IS NULL,
    'rekanvision_heartbeat_rpc_absent',to_regprocedure('public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb)') IS NULL,
    'rekanvision_observation_rpc_absent',to_regprocedure('public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)') IS NULL,
    'dashboard_exists',to_regprocedure('public.sentinel_station_dashboard()') IS NOT NULL,
    'dashboard_has_no_dependents',NOT EXISTS(SELECT 1 FROM dashboard_dependents),
    'staff_role_helper_exists',to_regprocedure('public.has_staff_role(text[])') IS NOT NULL,
    'rejected_rows_with_measurement',(SELECT count(*) FROM public.sentinel_observations
      WHERE mode='TEST' AND quality_status<>'VALID_TEST' AND measured_value IS NOT NULL),
    'valid_rows_without_calibration',(SELECT count(*) FROM public.sentinel_observations
      WHERE mode='TEST' AND quality_status='VALID_TEST'
        AND (measured_value IS NULL OR unit NOT IN ('cm','mm') OR calibration_id IS NULL))
  ) AS checks
)
SELECT jsonb_build_object(
  'report','REKANSIAGA_P4_C3_FINAL_TARGETED_READONLY_PREFLIGHT',
  'project_ref_expected','uiuiouosblyuqgnvfpeh',
  'generated_at',statement_timestamp(),
  'storage_bucket',(SELECT to_jsonb(s) FROM storage_contract s),
  'storage_select_policies',coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.policyname)
    FROM policy_catalog p WHERE p.schemaname='storage'),'[]'::jsonb),
  'migration_ledger',(SELECT inspection FROM migration_ledger_catalog),
  'relations',coalesce((SELECT jsonb_agg(to_jsonb(r) ORDER BY r.schema_name,r.relation_name)
    FROM relation_catalog r),'[]'::jsonb),
  'affected_columns',coalesce((SELECT jsonb_agg(to_jsonb(c) ORDER BY c.table_name,c.ordinal_position)
    FROM column_catalog c),'[]'::jsonb),
  'constraints',coalesce((SELECT jsonb_agg(to_jsonb(c) ORDER BY c.table_name,c.constraint_name)
    FROM constraint_catalog c),'[]'::jsonb),
  'indexes',coalesce((SELECT jsonb_agg(to_jsonb(i) ORDER BY i.table_name,i.index_name)
    FROM index_catalog i),'[]'::jsonb),
  'sentinel_policies',coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.tablename,p.policyname)
    FROM policy_catalog p WHERE p.schemaname='public'),'[]'::jsonb),
  'table_acl',coalesce((SELECT jsonb_agg(to_jsonb(a) ORDER BY a.schema_name,a.relation_name,a.grantee,a.privilege_type)
    FROM table_acl a),'[]'::jsonb),
  'functions',coalesce((SELECT jsonb_agg((to_jsonb(f)-'oid') ORDER BY f.signature)
    FROM function_catalog f),'[]'::jsonb),
  'function_acl',coalesce((SELECT jsonb_agg(to_jsonb(a) ORDER BY a.signature,a.grantee,a.privilege_type)
    FROM function_acl a),'[]'::jsonb),
  'user_triggers',coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY t.table_name,t.trigger_name)
    FROM trigger_catalog t),'[]'::jsonb),
  'sentinel_view_dependencies',coalesce((SELECT jsonb_agg(to_jsonb(v) ORDER BY v.view_schema,v.view_name)
    FROM view_dependencies v),'[]'::jsonb),
  'dashboard_dependents',coalesce((SELECT jsonb_agg(to_jsonb(d) ORDER BY d.dependent_object)
    FROM dashboard_dependents d),'[]'::jsonb),
  'fail_closed_checks',(SELECT checks FROM fail_closed)
) AS p4_c3_preflight;
