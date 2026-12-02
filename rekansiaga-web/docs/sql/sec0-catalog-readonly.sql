-- SEC-0 / rekansiaga-dev. READ ONLY. Run with a privileged SQL reader only.
-- Never include report rows, secrets, or function bodies in shared output.
BEGIN READ ONLY;

SELECT current_database() AS database_name, current_user AS reader,
       current_setting('transaction_read_only') AS transaction_read_only;

SELECT n.nspname AS schema_name, c.relname, c.relkind,
       pg_get_userbyid(c.relowner) AS owner, c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced, c.reloptions,
       c.relacl
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relname IN
  ('regions','emergency_contacts','public_reports','app_public_config','app_settings')
ORDER BY c.relname;

SELECT table_name, ordinal_position, column_name, data_type, is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema='public' AND table_name IN
  ('regions','emergency_contacts','public_reports','app_public_config','app_settings')
ORDER BY table_name, ordinal_position;

SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual,
       with_check
FROM pg_policies
WHERE schemaname='public' AND tablename IN
  ('regions','emergency_contacts','public_reports','app_settings')
ORDER BY tablename, policyname;

SELECT c.relname, r.rolname,
       has_table_privilege(r.oid,c.oid,'SELECT') AS can_select,
       has_table_privilege(r.oid,c.oid,'INSERT') AS can_insert,
       has_table_privilege(r.oid,c.oid,'UPDATE') AS can_update,
       has_table_privilege(r.oid,c.oid,'DELETE') AS can_delete
FROM pg_class c CROSS JOIN pg_roles r
WHERE c.oid IN ('public.regions'::regclass,
                'public.emergency_contacts'::regclass,
                'public.public_reports'::regclass,
                'public.app_public_config'::regclass,
                'public.app_settings'::regclass)
  AND r.rolname IN ('anon','authenticated','service_role','postgres','supabase_admin')
ORDER BY c.relname,r.rolname;

SELECT c.relname, a.attname, r.rolname,
       has_column_privilege(r.oid,c.oid,a.attname,'SELECT') AS can_select,
       has_column_privilege(r.oid,c.oid,a.attname,'UPDATE') AS can_update
FROM pg_class c JOIN pg_attribute a ON a.attrelid=c.oid
CROSS JOIN pg_roles r
WHERE c.oid IN ('public.regions'::regclass,
                'public.emergency_contacts'::regclass,
                'public.public_reports'::regclass,
                'public.app_settings'::regclass)
  AND a.attnum>0 AND NOT a.attisdropped
  AND r.rolname IN ('anon','authenticated','service_role')
ORDER BY c.relname,a.attnum,r.rolname;

SELECT pg_get_viewdef('public.app_public_config'::regclass,true) AS view_definition;
SELECT d.refobjid::regclass::text AS referenced_relation,
       a.attname AS referenced_column
FROM pg_rewrite rw JOIN pg_depend d ON d.objid=rw.oid
LEFT JOIN pg_attribute a ON a.attrelid=d.refobjid AND a.attnum=d.refobjsubid
WHERE rw.ev_class='public.app_public_config'::regclass
  AND d.refclassid='pg_class'::regclass
ORDER BY referenced_relation,referenced_column;

SELECT member.rolname AS member, parent.rolname AS inherited_role
FROM pg_auth_members m JOIN pg_roles member ON member.oid=m.member
JOIN pg_roles parent ON parent.oid=m.roleid
WHERE member.rolname IN ('anon','authenticated','service_role','postgres','supabase_admin')
   OR parent.rolname IN ('anon','authenticated','service_role')
ORDER BY member.rolname,parent.rolname;
COMMIT;
