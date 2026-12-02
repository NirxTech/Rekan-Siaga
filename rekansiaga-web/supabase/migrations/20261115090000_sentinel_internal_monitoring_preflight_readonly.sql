-- Read-only compatibility check for the reviewed Sentinel migration.
-- Run in Supabase SQL Editor before the migration; it performs no writes.
WITH required_columns(schema_name, table_name, column_name, udt_name) AS (
  VALUES
    ('public','data_sources','id','uuid'),
    ('public','data_sources','name','text'),
    ('public','data_sources','is_active','bool'),
    ('public','regions','id','uuid'),
    ('public','staff_profiles','user_id','uuid'),
    ('public','staff_profiles','is_active','bool'),
    ('public','roles','id','uuid'),
    ('public','roles','code','text'),
    ('public','staff_role_assignments','staff_id','uuid'),
    ('public','staff_role_assignments','role_id','uuid'),
    ('auth','users','id','uuid'),
    ('storage','buckets','id','text'),
    ('storage','buckets','name','text'),
    ('storage','buckets','public','bool'),
    ('storage','buckets','file_size_limit','int8'),
    ('storage','buckets','allowed_mime_types','_text'),
    ('storage','objects','bucket_id','text'),
    ('storage','objects','name','text')
),
missing_columns AS (
  SELECT r.schema_name || '.' || r.table_name || '.' || r.column_name || ' expected ' || r.udt_name AS issue
  FROM required_columns r
  LEFT JOIN information_schema.columns c
    ON c.table_schema=r.schema_name AND c.table_name=r.table_name
   AND c.column_name=r.column_name AND c.udt_name=r.udt_name
  WHERE c.column_name IS NULL
),
helper AS (
  SELECT p.oid, p.proargnames, p.prorettype, p.prosecdef, p.proconfig,
         has_function_privilege('authenticated',p.oid,'EXECUTE') AS authenticated_can_execute
  FROM pg_proc p
  WHERE p.oid=to_regprocedure('public.has_staff_role(text[])')
),
key_targets AS (
  SELECT x.schema_name,x.table_name,x.column_name,
    EXISTS (
      SELECT 1
      FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
      JOIN pg_attribute a ON a.attrelid=c.oid AND a.attname=x.column_name AND a.attnum>0
      JOIN pg_index i ON i.indrelid=c.oid AND i.indisunique AND i.indisvalid
        AND i.indpred IS NULL AND i.indnkeyatts=1 AND i.indkey[0]=a.attnum
      WHERE n.nspname=x.schema_name AND c.relname=x.table_name
    ) AS is_single_column_unique_key
  FROM (VALUES ('public','data_sources','id'),('public','regions','id'),('auth','users','id'),
    ('public','staff_profiles','user_id'),('public','roles','id'),('public','roles','code')) x(schema_name,table_name,column_name)
), expected_foreign_keys(child_schema,child_table,child_column,parent_schema,parent_table,parent_column) AS (
  VALUES
    ('public','staff_profiles','user_id','auth','users','id'),
    ('public','staff_role_assignments','staff_id','public','staff_profiles','user_id'),
    ('public','staff_role_assignments','role_id','public','roles','id')
), foreign_key_checks AS (
  SELECT f.*,
    EXISTS (
      SELECT 1 FROM pg_constraint k
      JOIN pg_class cc ON cc.oid=k.conrelid JOIN pg_namespace cn ON cn.oid=cc.relnamespace
      JOIN pg_class pc ON pc.oid=k.confrelid JOIN pg_namespace pn ON pn.oid=pc.relnamespace
      JOIN pg_attribute ca ON ca.attrelid=cc.oid AND ca.attnum=k.conkey[1]
      JOIN pg_attribute pa ON pa.attrelid=pc.oid AND pa.attnum=k.confkey[1]
      WHERE k.contype='f' AND array_length(k.conkey,1)=1 AND array_length(k.confkey,1)=1
        AND cn.nspname=f.child_schema AND cc.relname=f.child_table AND ca.attname=f.child_column
        AND pn.nspname=f.parent_schema AND pc.relname=f.parent_table AND pa.attname=f.parent_column
    ) AS exists
  FROM expected_foreign_keys f
)
SELECT jsonb_build_object(
  'target_note','Confirm this is rekansiaga-dev before any write',
  'migration_history_table_exists',to_regclass('supabase_migrations.schema_migrations') IS NOT NULL,
  'existing_public_sentinel_tables',COALESCE((
    SELECT jsonb_agg(c.relname ORDER BY c.relname)
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='public' AND c.relkind IN ('r','p') AND c.relname LIKE 'sentinel_%'
  ),'[]'::jsonb),
  'missing_or_wrong_columns',COALESCE((SELECT jsonb_agg(issue ORDER BY issue) FROM missing_columns),'[]'::jsonb),
  'referenced_id_keys',COALESCE((SELECT jsonb_agg(jsonb_build_object('table',schema_name||'.'||table_name,'column',column_name,'single_column_unique',is_single_column_unique_key) ORDER BY schema_name,table_name) FROM key_targets),'[]'::jsonb),
  'required_staff_role_foreign_keys',COALESCE((SELECT jsonb_agg(jsonb_build_object('from',child_schema||'.'||child_table||'.'||child_column,'to',parent_schema||'.'||parent_table||'.'||parent_column,'exists',exists) ORDER BY child_table,child_column) FROM foreign_key_checks),'[]'::jsonb),
  'has_staff_role',COALESCE((
    SELECT jsonb_build_object(
      'signature','public.has_staff_role(text[])',
      'argument_names',proargnames,
      'returns_boolean',prorettype='boolean'::regtype,
      'security_definer',prosecdef,
      'empty_search_path',proconfig=ARRAY['search_path=""']::text[],
      'search_path_config',proconfig,
      'authenticated_can_execute',authenticated_can_execute
    ) FROM helper
  ),jsonb_build_object('signature_found',false)),
  'sentinel_evidence_bucket_already_exists',EXISTS(SELECT 1 FROM storage.buckets WHERE id='sentinel-evidence'),
  'active_bmkg_source_count',(SELECT count(*) FROM public.data_sources WHERE name='BMKG' AND is_active)
) AS sentinel_migration_preflight;
