-- RekanSiaga v2 Sentinel: internal TEST monitoring only.
-- Additive proposal; reuse data_sources, regions, staff_profiles and has_staff_role.
-- Do not apply to Supabase until the owner approves the reviewed Cloud package.
BEGIN;

-- Fail closed if this Cloud schema differs from the reviewed shared contract.
DO $preflight$
DECLARE
  v_helper oid := to_regprocedure('public.has_staff_role(text[])');
  v_required record;
  v_sentinel_names text[] := ARRAY[
    'sentinel_station_registry','sentinel_device_registry','sentinel_device_heartbeats',
    'sentinel_source_checks','sentinel_calibrations','sentinel_observations',
    'sentinel_monitoring_cases','sentinel_case_reviews','sentinel_registry_audit'
  ];
BEGIN
  IF to_regclass('public.data_sources') IS NULL
     OR to_regclass('public.regions') IS NULL
     OR to_regclass('public.staff_profiles') IS NULL
     OR to_regclass('public.roles') IS NULL
     OR to_regclass('public.staff_role_assignments') IS NULL
     OR to_regclass('auth.users') IS NULL
     OR to_regclass('storage.buckets') IS NULL
     OR to_regclass('storage.objects') IS NULL THEN
    RAISE EXCEPTION 'Sentinel preflight failed: one or more shared prerequisite relations are missing';
  END IF;

  FOR v_required IN
    SELECT * FROM (VALUES
      ('public','data_sources','id','uuid'),
      ('public','data_sources','name','text'),
      ('public','data_sources','is_active','boolean'),
      ('public','regions','id','uuid'),
      ('public','staff_profiles','user_id','uuid'),
      ('public','staff_profiles','is_active','boolean'),
      ('public','roles','id','uuid'),
      ('public','roles','code','text'),
      ('public','staff_role_assignments','staff_id','uuid'),
      ('public','staff_role_assignments','role_id','uuid'),
      ('auth','users','id','uuid'),
      ('storage','buckets','id','text'),
      ('storage','buckets','name','text'),
      ('storage','buckets','public','boolean'),
      ('storage','buckets','file_size_limit','bigint'),
      ('storage','buckets','allowed_mime_types','text[]'),
      ('storage','objects','bucket_id','text'),
      ('storage','objects','name','text')
    ) AS expected(schema_name,table_name,column_name,column_type)
  LOOP
    IF NOT EXISTS (
      SELECT 1
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      JOIN pg_attribute a ON a.attrelid = c.oid
      WHERE n.nspname = v_required.schema_name
        AND c.relname = v_required.table_name
        AND a.attname = v_required.column_name
        AND a.attnum > 0 AND NOT a.attisdropped
        AND format_type(a.atttypid,a.atttypmod) = v_required.column_type
    ) THEN
      RAISE EXCEPTION 'Sentinel preflight failed: expected %.%.% type %',
        v_required.schema_name,v_required.table_name,v_required.column_name,v_required.column_type;
    END IF;
  END LOOP;

  IF v_helper IS NULL
     OR NOT EXISTS (
       SELECT 1 FROM pg_proc p
       WHERE p.oid = v_helper
         AND p.proargnames = ARRAY['p_codes']::text[]
         AND p.prorettype = 'boolean'::regtype
         AND p.prosecdef
         AND p.proconfig = ARRAY['search_path=""']::text[]
         AND has_function_privilege('authenticated',p.oid,'EXECUTE')
     ) THEN
    RAISE EXCEPTION 'Sentinel preflight failed: public.has_staff_role(text[]) must return boolean, be SECURITY DEFINER with an empty search_path, and be executable by authenticated';
  END IF;

  IF EXISTS (
    SELECT 1 FROM unnest(v_sentinel_names) AS n(table_name)
    WHERE to_regclass(format('public.%I',n.table_name)) IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Sentinel preflight failed: one or more Sentinel table names already exist; reconcile instead of overwriting';
  END IF;

  IF EXISTS (SELECT 1 FROM storage.buckets WHERE id = 'sentinel-evidence') THEN
    RAISE EXCEPTION 'Sentinel preflight failed: sentinel-evidence bucket already exists; inspect privacy and limits before proceeding';
  END IF;
END
$preflight$;

CREATE TABLE public.sentinel_station_registry (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_code text NOT NULL UNIQUE CHECK (station_code ~ '^[A-Z0-9][A-Z0-9_-]{2,47}$'),
  station_name text NOT NULL CHECK (length(btrim(station_name)) BETWEEN 2 AND 120),
  source_id uuid REFERENCES public.data_sources(id) ON DELETE RESTRICT,
  region_id uuid REFERENCES public.regions(id) ON DELETE RESTRICT,
  location_label text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  CHECK (location_label IS NULL OR length(btrim(location_label)) <= 240)
);

CREATE TABLE public.sentinel_device_registry (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid NOT NULL REFERENCES public.sentinel_station_registry(id) ON DELETE RESTRICT,
  device_code text NOT NULL UNIQUE CHECK (device_code ~ '^[A-Z0-9][A-Z0-9_-]{2,63}$'),
  device_name text NOT NULL CHECK (length(btrim(device_name)) BETWEEN 2 AND 120),
  token_hash text NOT NULL CHECK (token_hash ~ '^[0-9a-f]{64}$'),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX sentinel_device_station_active_idx
  ON public.sentinel_device_registry(station_id, is_active);

CREATE TABLE public.sentinel_device_heartbeats (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  device_id uuid NOT NULL REFERENCES public.sentinel_device_registry(id) ON DELETE RESTRICT,
  event_id uuid NOT NULL,
  observed_at timestamptz NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now(),
  device_state text NOT NULL CHECK (device_state IN ('ONLINE','DEGRADED','OFFLINE')),
  battery_percent smallint CHECK (battery_percent BETWEEN 0 AND 100),
  app_version text CHECK (app_version IS NULL OR length(app_version) <= 64),
  UNIQUE(device_id, event_id)
);
CREATE INDEX sentinel_heartbeat_device_time_idx
  ON public.sentinel_device_heartbeats(device_id, observed_at DESC);

CREATE TABLE public.sentinel_source_checks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id uuid NOT NULL REFERENCES public.data_sources(id) ON DELETE RESTRICT,
  requested_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  dataset text NOT NULL CHECK (dataset IN ('earthquakes','felt_earthquakes','weather_alerts','forecast')),
  event_id uuid NOT NULL,
  health_status text NOT NULL CHECK (health_status IN ('FRESH','STALE','UNAVAILABLE')),
  source_url text CHECK (source_url IS NULL OR source_url ~ '^https://(data[.]bmkg[.]go[.]id|www[.]bmkg[.]go[.]id)(/|$)'),
  record_count integer CHECK (record_count IS NULL OR record_count >= 0),
  latest_source_at timestamptz,
  fetched_at timestamptz,
  checked_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  error_code text CHECK (error_code IS NULL OR error_code ~ '^[A-Z][A-Z0-9_]{2,64}$'),
  mode text NOT NULL DEFAULT 'OFFICIAL' CHECK (mode = 'OFFICIAL'),
  UNIQUE(source_id,dataset,event_id),
  CHECK (health_status <> 'UNAVAILABLE' OR error_code IS NOT NULL)
);
CREATE INDEX sentinel_source_check_latest_idx
  ON public.sentinel_source_checks(source_id,dataset,checked_at DESC);

CREATE TABLE public.sentinel_calibrations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid NOT NULL REFERENCES public.sentinel_station_registry(id) ON DELETE RESTRICT,
  calibration_version text NOT NULL CHECK (calibration_version ~ '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$'),
  configuration jsonb NOT NULL CHECK (jsonb_typeof(configuration) = 'object'),
  mode text NOT NULL DEFAULT 'TEST' CHECK (mode = 'TEST'),
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  UNIQUE(station_id, calibration_version)
);

CREATE TABLE public.sentinel_observations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid NOT NULL REFERENCES public.sentinel_station_registry(id) ON DELETE RESTRICT,
  device_id uuid NOT NULL REFERENCES public.sentinel_device_registry(id) ON DELETE RESTRICT,
  event_id uuid NOT NULL,
  observed_at timestamptz NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now(),
  observation_type text NOT NULL CHECK (observation_type IN ('WATER_LEVEL','CAMERA_FRAME','SOURCE_STATUS','DEVICE_STATUS')),
  measured_value numeric(12,3),
  unit text CHECK (unit IS NULL OR unit IN ('cm','mm','boolean','status')),
  quality_status text NOT NULL CHECK (quality_status IN ('VALID_TEST','INVALID','UNKNOWN')),
  quality_score numeric(5,4) CHECK (quality_score BETWEEN 0 AND 1),
  quality_reason text CHECK (quality_reason IS NULL OR length(quality_reason) <= 1000),
  calibration_id uuid REFERENCES public.sentinel_calibrations(id) ON DELETE RESTRICT,
  source_record_id text CHECK (source_record_id IS NULL OR length(source_record_id) <= 200),
  source_url text CHECK (source_url IS NULL OR length(source_url) <= 2048),
  source_authority text CHECK (source_authority IS NULL OR length(source_authority) <= 120),
  source_fetched_at timestamptz,
  evidence_path text CHECK (evidence_path IS NULL OR evidence_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](jpg|png)$'),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(metadata) = 'object'),
  mode text NOT NULL DEFAULT 'TEST' CHECK (mode = 'TEST'),
  UNIQUE(device_id, event_id),
  CHECK ((measured_value IS NULL AND unit IS NULL) OR (measured_value IS NOT NULL AND unit IS NOT NULL))
);
CREATE INDEX sentinel_observation_station_time_idx
  ON public.sentinel_observations(station_id, observed_at DESC);
CREATE INDEX sentinel_observation_quality_time_idx
  ON public.sentinel_observations(quality_status, observed_at DESC);

CREATE TABLE public.sentinel_monitoring_cases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid REFERENCES public.sentinel_station_registry(id) ON DELETE RESTRICT,
  source_id uuid REFERENCES public.data_sources(id) ON DELETE RESTRICT,
  source_check_id uuid REFERENCES public.sentinel_source_checks(id) ON DELETE RESTRICT,
  observation_id uuid REFERENCES public.sentinel_observations(id) ON DELETE RESTRICT,
  case_origin text NOT NULL CHECK (case_origin IN ('DEVICE_TEST','OFFICIAL_SOURCE')),
  finding_code text NOT NULL CHECK (finding_code IN ('DEVICE_OFFLINE','HEARTBEAT_STALE','OBSERVATION_INVALID','OBSERVATION_UNKNOWN','SOURCE_UNAVAILABLE','SOURCE_STALE','OTHER_TEST')),
  summary text NOT NULL CHECK (length(btrim(summary)) BETWEEN 3 AND 300),
  details text CHECK (details IS NULL OR length(details) <= 2000),
  case_status text NOT NULL DEFAULT 'OPEN' CHECK (case_status IN ('OPEN','IN_REVIEW','RESOLVED','DISMISSED')),
  case_version integer NOT NULL DEFAULT 1 CHECK (case_version > 0),
  visibility text NOT NULL DEFAULT 'INTERNAL' CHECK (visibility = 'INTERNAL'),
  mode text NOT NULL CHECK (mode IN ('TEST','OFFICIAL')),
  opened_at timestamptz NOT NULL DEFAULT now(),
  opened_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  idempotency_key text NOT NULL UNIQUE CHECK (idempotency_key ~ '^[A-Za-z0-9._:-]{8,160}$'),
  CHECK (
    (case_origin = 'DEVICE_TEST' AND mode = 'TEST' AND station_id IS NOT NULL AND source_id IS NULL AND source_check_id IS NULL)
    OR (case_origin = 'OFFICIAL_SOURCE' AND mode = 'OFFICIAL' AND station_id IS NULL AND observation_id IS NULL AND source_id IS NOT NULL AND source_check_id IS NOT NULL)
  )
);
CREATE INDEX sentinel_case_queue_idx
  ON public.sentinel_monitoring_cases(case_status, opened_at DESC);
CREATE INDEX sentinel_case_station_idx
  ON public.sentinel_monitoring_cases(station_id, opened_at DESC);
CREATE INDEX sentinel_case_source_idx
  ON public.sentinel_monitoring_cases(source_id, opened_at DESC);

CREATE TABLE public.sentinel_case_reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id uuid NOT NULL REFERENCES public.sentinel_monitoring_cases(id) ON DELETE RESTRICT,
  case_version integer NOT NULL CHECK (case_version > 0),
  from_status text NOT NULL CHECK (from_status IN ('OPEN','IN_REVIEW')),
  to_status text NOT NULL CHECK (to_status IN ('IN_REVIEW','RESOLVED','DISMISSED')),
  reason text NOT NULL CHECK (length(btrim(reason)) BETWEEN 1 AND 4000),
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  correlation_id uuid NOT NULL,
  reviewed_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(case_id, case_version),
  CHECK ((from_status = 'OPEN' AND to_status = 'IN_REVIEW') OR (from_status = 'IN_REVIEW' AND to_status IN ('RESOLVED','DISMISSED')))
);
CREATE INDEX sentinel_case_review_history_idx
  ON public.sentinel_case_reviews(case_id, reviewed_at DESC);

DO $bucket$
BEGIN
  IF EXISTS (SELECT 1 FROM storage.buckets WHERE id = 'sentinel-evidence') THEN
    RAISE EXCEPTION 'sentinel-evidence bucket already exists; reconcile its privacy and limits before applying this migration';
  END IF;
  INSERT INTO storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
  VALUES ('sentinel-evidence', 'sentinel-evidence', false, 5242880, ARRAY['image/jpeg','image/png']);
END
$bucket$;

ALTER TABLE public.sentinel_station_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_device_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_device_heartbeats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_source_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_calibrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_observations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_monitoring_cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sentinel_case_reviews ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.sentinel_station_registry, public.sentinel_device_registry,
  public.sentinel_device_heartbeats, public.sentinel_calibrations,
  public.sentinel_source_checks, public.sentinel_observations, public.sentinel_monitoring_cases,
  public.sentinel_case_reviews FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.sentinel_station_registry, public.sentinel_device_registry,
  public.sentinel_device_heartbeats, public.sentinel_calibrations,
  public.sentinel_source_checks, public.sentinel_observations, public.sentinel_monitoring_cases,
  public.sentinel_case_reviews TO authenticated;

CREATE POLICY sentinel_stations_internal_read ON public.sentinel_station_registry
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_devices_internal_read ON public.sentinel_device_registry
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_heartbeats_internal_read ON public.sentinel_device_heartbeats
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_source_checks_internal_read ON public.sentinel_source_checks
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_calibrations_internal_read ON public.sentinel_calibrations
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_observations_internal_read ON public.sentinel_observations
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_cases_internal_read ON public.sentinel_monitoring_cases
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));
CREATE POLICY sentinel_reviews_internal_read ON public.sentinel_case_reviews
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));

CREATE POLICY sentinel_evidence_staff_read ON storage.objects
  FOR SELECT TO authenticated USING (
    bucket_id = 'sentinel-evidence'
    AND public.has_staff_role(ARRAY['super_admin','report_verifier'])
  );

CREATE TABLE public.sentinel_registry_audit (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  entity_type text NOT NULL CHECK (entity_type IN ('STATION','DEVICE')),
  entity_id uuid NOT NULL,
  operation text NOT NULL CHECK (operation IN ('CREATED','TOKEN_ISSUED','TOKEN_ROTATED')),
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  correlation_id uuid NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT now(),
  details text NOT NULL CHECK (length(details) <= 300)
);
CREATE INDEX sentinel_registry_audit_entity_idx ON public.sentinel_registry_audit(entity_type,entity_id,occurred_at DESC);
ALTER TABLE public.sentinel_registry_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.sentinel_registry_audit FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.sentinel_registry_audit TO authenticated;
CREATE POLICY sentinel_registry_audit_internal_read ON public.sentinel_registry_audit
  FOR SELECT TO authenticated USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));

CREATE FUNCTION public.sentinel_station_dashboard()
RETURNS TABLE (
  station_id uuid,
  station_code text,
  station_name text,
  region_id uuid,
  device_id uuid,
  device_code text,
  device_state text,
  battery_percent smallint,
  last_heartbeat_at timestamptz,
  health_status text
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $dashboard$
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin','report_verifier']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  RETURN QUERY
  SELECT s.id, s.station_code, s.station_name, s.region_id,
    d.id, d.device_code, h.device_state, h.battery_percent, h.observed_at,
    CASE
      WHEN h.observed_at IS NULL OR h.observed_at > now() + interval '5 minutes' THEN 'UNKNOWN'
      WHEN h.device_state = 'OFFLINE' OR h.observed_at <= now() - interval '15 minutes' THEN 'OFFLINE'
      WHEN h.device_state = 'DEGRADED' OR h.observed_at <= now() - interval '5 minutes' THEN 'STALE'
      ELSE 'ONLINE'
    END
  FROM public.sentinel_station_registry s
  LEFT JOIN public.sentinel_device_registry d ON d.station_id = s.id AND d.is_active
  LEFT JOIN LATERAL (
    SELECT hb.device_state, hb.battery_percent, hb.observed_at
    FROM public.sentinel_device_heartbeats hb
    WHERE hb.device_id = d.id
    ORDER BY hb.observed_at DESC, hb.received_at DESC
    LIMIT 1
  ) h ON true
  WHERE s.is_active
  ORDER BY s.station_code, d.device_code;
END
$dashboard$;
REVOKE ALL ON FUNCTION public.sentinel_station_dashboard() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_station_dashboard() TO authenticated;

CREATE FUNCTION public.sentinel_create_station(
  p_station_code text, p_station_name text, p_source_id uuid DEFAULT NULL,
  p_region_id uuid DEFAULT NULL, p_location_label text DEFAULT NULL, p_correlation_id uuid DEFAULT NULL
)
RETURNS TABLE(station_id uuid, station_code text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $create_station$
DECLARE v_id uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  INSERT INTO public.sentinel_station_registry(station_code,station_name,source_id,region_id,location_label,created_by)
  VALUES(upper(btrim(p_station_code)),btrim(p_station_name),p_source_id,p_region_id,nullif(btrim(p_location_label),''),auth.uid())
  RETURNING id INTO v_id;
  INSERT INTO public.sentinel_registry_audit(entity_type,entity_id,operation,actor_id,correlation_id,details)
  VALUES('STATION',v_id,'CREATED',auth.uid(),coalesce(p_correlation_id,gen_random_uuid()),'Station registry entry created');
  RETURN QUERY SELECT v_id,upper(btrim(p_station_code));
END
$create_station$;
REVOKE ALL ON FUNCTION public.sentinel_create_station(text,text,uuid,uuid,text,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_create_station(text,text,uuid,uuid,text,uuid) TO authenticated;

CREATE FUNCTION public.sentinel_register_device(
  p_station_id uuid, p_device_code text, p_device_name text, p_correlation_id uuid DEFAULT NULL
)
RETURNS TABLE(device_id uuid, device_code text, device_token text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $register_device$
DECLARE v_id uuid; v_token text; v_code text := upper(btrim(p_device_code));
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  v_token := replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '');
  INSERT INTO public.sentinel_device_registry(station_id,device_code,device_name,token_hash,created_by)
  VALUES(p_station_id,v_code,btrim(p_device_name),encode(sha256(convert_to(v_token,'UTF8')),'hex'),auth.uid())
  RETURNING id INTO v_id;
  INSERT INTO public.sentinel_registry_audit(entity_type,entity_id,operation,actor_id,correlation_id,details)
  VALUES('DEVICE',v_id,'CREATED',auth.uid(),coalesce(p_correlation_id,gen_random_uuid()),'Device registered; token returned once');
  RETURN QUERY SELECT v_id,v_code,v_token;
END
$register_device$;
REVOKE ALL ON FUNCTION public.sentinel_register_device(uuid,text,text,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_register_device(uuid,text,text,uuid) TO authenticated;

CREATE FUNCTION public.sentinel_record_source_check(
  p_source_id uuid, p_requested_by uuid, p_dataset text, p_event_id uuid, p_health_status text,
  p_source_url text, p_record_count integer, p_latest_source_at timestamptz,
  p_fetched_at timestamptz, p_checked_at timestamptz, p_expires_at timestamptz,
  p_error_code text DEFAULT NULL
)
RETURNS TABLE(source_check_id uuid, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $source_check$
DECLARE v_id uuid; v_duplicate boolean; v_existing public.sentinel_source_checks%ROWTYPE;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501'; END IF;
  IF p_dataset NOT IN ('earthquakes','felt_earthquakes','weather_alerts','forecast')
     OR p_health_status NOT IN ('FRESH','STALE','UNAVAILABLE') OR p_event_id IS NULL
     OR p_checked_at IS NULL OR (p_record_count IS NOT NULL AND p_record_count < 0)
     OR (p_source_url IS NOT NULL AND p_source_url !~ '^https://(data[.]bmkg[.]go[.]id|www[.]bmkg[.]go[.]id)(/|$)')
     OR (p_error_code IS NOT NULL AND p_error_code !~ '^[A-Z][A-Z0-9_]{2,64}$')
     OR (p_health_status = 'UNAVAILABLE' AND p_error_code IS NULL) THEN
    RAISE EXCEPTION 'Invalid official source check' USING ERRCODE = '22023';
  END IF;
  IF NOT EXISTS(SELECT 1 FROM public.data_sources s WHERE s.id = p_source_id AND s.name = 'BMKG' AND s.is_active) THEN
    RAISE EXCEPTION 'Unknown or inactive official source' USING ERRCODE = '22023';
  END IF;
  INSERT INTO public.sentinel_source_checks(source_id,requested_by,dataset,event_id,health_status,source_url,record_count,latest_source_at,fetched_at,checked_at,expires_at,error_code)
  VALUES(p_source_id,p_requested_by,p_dataset,p_event_id,p_health_status,p_source_url,p_record_count,p_latest_source_at,p_fetched_at,p_checked_at,p_expires_at,p_error_code)
  ON CONFLICT(source_id,dataset,event_id) DO NOTHING RETURNING id INTO v_id;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT c.* INTO v_existing FROM public.sentinel_source_checks c
     WHERE c.source_id=p_source_id AND c.dataset=p_dataset AND c.event_id=p_event_id;
    IF v_existing.health_status IS DISTINCT FROM p_health_status
       OR v_existing.requested_by IS DISTINCT FROM p_requested_by
       OR v_existing.source_url IS DISTINCT FROM p_source_url
       OR v_existing.record_count IS DISTINCT FROM p_record_count
       OR v_existing.latest_source_at IS DISTINCT FROM p_latest_source_at
       OR v_existing.fetched_at IS DISTINCT FROM p_fetched_at
       OR v_existing.checked_at IS DISTINCT FROM p_checked_at
       OR v_existing.expires_at IS DISTINCT FROM p_expires_at
       OR v_existing.error_code IS DISTINCT FROM p_error_code THEN
      RAISE EXCEPTION 'Idempotency key reused with different source check data' USING ERRCODE = '23505';
    END IF;
    v_id := v_existing.id;
  END IF;
  RETURN QUERY SELECT v_id,v_duplicate;
END
$source_check$;
REVOKE ALL ON FUNCTION public.sentinel_record_source_check(uuid,uuid,text,uuid,text,text,integer,timestamptz,timestamptz,timestamptz,timestamptz,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_record_source_check(uuid,uuid,text,uuid,text,text,integer,timestamptz,timestamptz,timestamptz,timestamptz,text) TO service_role;

CREATE FUNCTION public.sentinel_open_source_case(
  p_source_id uuid, p_source_check_id uuid, p_finding_code text,
  p_summary text, p_details text, p_idempotency_key text
)
RETURNS TABLE(case_id uuid, case_version integer, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $open_source_case$
DECLARE v_id uuid; v_version integer; v_duplicate boolean;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501'; END IF;
  IF p_finding_code NOT IN ('SOURCE_UNAVAILABLE','SOURCE_STALE')
     OR p_summary IS NULL OR length(btrim(p_summary)) NOT BETWEEN 3 AND 300
     OR (p_details IS NOT NULL AND length(p_details) > 2000)
     OR p_idempotency_key IS NULL OR p_idempotency_key !~ '^[A-Za-z0-9._:-]{8,160}$'
     OR NOT EXISTS(SELECT 1 FROM public.sentinel_source_checks c WHERE c.id=p_source_check_id AND c.source_id=p_source_id AND c.health_status IN ('STALE','UNAVAILABLE')) THEN
    RAISE EXCEPTION 'Invalid official source case' USING ERRCODE = '22023';
  END IF;
  INSERT INTO public.sentinel_monitoring_cases(source_id,source_check_id,case_origin,finding_code,summary,details,mode,idempotency_key)
  VALUES(p_source_id,p_source_check_id,'OFFICIAL_SOURCE',p_finding_code,btrim(p_summary),p_details,'OFFICIAL',p_idempotency_key)
  ON CONFLICT(idempotency_key) DO NOTHING RETURNING sentinel_monitoring_cases.id,sentinel_monitoring_cases.case_version INTO v_id,v_version;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT c.id,c.case_version INTO v_id,v_version FROM public.sentinel_monitoring_cases c
     WHERE c.idempotency_key=p_idempotency_key AND c.source_id=p_source_id
       AND c.source_check_id=p_source_check_id AND c.finding_code=p_finding_code
       AND c.summary=btrim(p_summary) AND c.details IS NOT DISTINCT FROM p_details;
    IF NOT FOUND THEN RAISE EXCEPTION 'Idempotency key reused with different source case data' USING ERRCODE = '23505'; END IF;
  END IF;
  RETURN QUERY SELECT v_id,v_version,v_duplicate;
END
$open_source_case$;
REVOKE ALL ON FUNCTION public.sentinel_open_source_case(uuid,uuid,text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_open_source_case(uuid,uuid,text,text,text,text) TO service_role;

CREATE FUNCTION public.sentinel_issue_device_token(p_device_id uuid)
RETURNS TABLE(device_code text, device_token text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $issue$
DECLARE v_token text; v_code text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  v_token := replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '');
  SELECT d.device_code INTO v_code FROM public.sentinel_device_registry d WHERE d.id = p_device_id AND d.is_active FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Device not found' USING ERRCODE = 'P0002'; END IF;
  UPDATE public.sentinel_device_registry d
     SET token_hash = encode(sha256(convert_to(v_token, 'UTF8')), 'hex'), updated_at = now()
   WHERE d.id = p_device_id;
  INSERT INTO public.sentinel_registry_audit(entity_type,entity_id,operation,actor_id,correlation_id,details)
  VALUES('DEVICE',p_device_id,'TOKEN_ROTATED',auth.uid(),gen_random_uuid(),'Device token rotated; previous token revoked');
  RETURN QUERY SELECT v_code,v_token;
END
$issue$;
REVOKE ALL ON FUNCTION public.sentinel_issue_device_token(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_issue_device_token(uuid) TO authenticated;

CREATE FUNCTION public.sentinel_ingest_heartbeat(
  p_device_code text, p_device_token text, p_event_id uuid, p_observed_at timestamptz,
  p_device_state text, p_battery_percent smallint DEFAULT NULL, p_app_version text DEFAULT NULL
)
RETURNS TABLE(heartbeat_id uuid, station_id uuid, received_at timestamptz, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $heartbeat$
DECLARE v_device public.sentinel_device_registry%ROWTYPE; v_id uuid; v_received timestamptz;
  v_duplicate boolean; v_existing public.sentinel_device_heartbeats%ROWTYPE;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501'; END IF;
  IF p_device_token IS NULL OR p_device_token !~ '^[0-9a-f]{64}$'
     OR p_event_id IS NULL OR p_observed_at IS NULL
     OR p_observed_at < now() - interval '7 days' OR p_observed_at > now() + interval '5 minutes'
     OR p_device_state NOT IN ('ONLINE','DEGRADED','OFFLINE')
     OR (p_battery_percent IS NOT NULL AND p_battery_percent NOT BETWEEN 0 AND 100)
     OR (p_app_version IS NOT NULL AND length(p_app_version) > 64) THEN
    RAISE EXCEPTION 'Invalid heartbeat' USING ERRCODE = '22023';
  END IF;
  SELECT d.* INTO v_device FROM public.sentinel_device_registry d
   WHERE d.device_code = p_device_code AND d.is_active
     AND d.token_hash = encode(sha256(convert_to(p_device_token, 'UTF8')), 'hex');
  IF NOT FOUND THEN RAISE EXCEPTION 'Invalid device credential' USING ERRCODE = '28000'; END IF;
  INSERT INTO public.sentinel_device_heartbeats(device_id,event_id,observed_at,device_state,battery_percent,app_version)
  VALUES(v_device.id,p_event_id,p_observed_at,p_device_state,p_battery_percent,p_app_version)
  ON CONFLICT(device_id,event_id) DO NOTHING
  RETURNING id, sentinel_device_heartbeats.received_at INTO v_id,v_received;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT hb.* INTO v_existing FROM public.sentinel_device_heartbeats hb
     WHERE hb.device_id = v_device.id AND hb.event_id = p_event_id;
    IF v_existing.observed_at IS DISTINCT FROM p_observed_at
       OR v_existing.device_state IS DISTINCT FROM p_device_state
       OR v_existing.battery_percent IS DISTINCT FROM p_battery_percent
       OR v_existing.app_version IS DISTINCT FROM p_app_version THEN
      RAISE EXCEPTION 'Idempotency key reused with different heartbeat data' USING ERRCODE = '23505';
    END IF;
    v_id := v_existing.id; v_received := v_existing.received_at;
  END IF;
  RETURN QUERY SELECT v_id, v_device.station_id, v_received, v_duplicate;
END
$heartbeat$;
REVOKE ALL ON FUNCTION public.sentinel_ingest_heartbeat(text,text,uuid,timestamptz,text,smallint,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_ingest_heartbeat(text,text,uuid,timestamptz,text,smallint,text) TO service_role;

CREATE FUNCTION public.sentinel_ingest_observation(
  p_device_code text, p_device_token text, p_event_id uuid, p_observed_at timestamptz,
  p_observation_type text, p_measured_value numeric, p_unit text,
  p_quality_status text, p_quality_score numeric DEFAULT NULL, p_quality_reason text DEFAULT NULL,
  p_calibration_id uuid DEFAULT NULL, p_source_record_id text DEFAULT NULL,
  p_source_url text DEFAULT NULL, p_source_authority text DEFAULT NULL, p_source_fetched_at timestamptz DEFAULT NULL,
  p_evidence_path text DEFAULT NULL, p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS TABLE(observation_id uuid, station_id uuid, received_at timestamptz, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $observation$
DECLARE v_device public.sentinel_device_registry%ROWTYPE; v_id uuid; v_received timestamptz;
  v_duplicate boolean; v_existing public.sentinel_observations%ROWTYPE;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501'; END IF;
  IF p_device_token IS NULL OR p_device_token !~ '^[0-9a-f]{64}$'
     OR p_event_id IS NULL OR p_observed_at IS NULL
     OR p_observed_at < now() - interval '7 days' OR p_observed_at > now() + interval '5 minutes'
     OR p_observation_type NOT IN ('WATER_LEVEL','CAMERA_FRAME','SOURCE_STATUS','DEVICE_STATUS')
     OR p_quality_status NOT IN ('VALID_TEST','INVALID','UNKNOWN')
     OR (p_quality_score IS NOT NULL AND p_quality_score NOT BETWEEN 0 AND 1)
     OR (p_quality_reason IS NOT NULL AND length(p_quality_reason) > 1000)
     OR (p_source_record_id IS NOT NULL AND length(p_source_record_id) > 200)
     OR (p_source_url IS NOT NULL AND length(p_source_url) > 2048)
     OR (p_source_authority IS NOT NULL AND length(p_source_authority) > 120)
     OR (p_evidence_path IS NOT NULL AND p_evidence_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](jpg|png)$')
     OR jsonb_typeof(coalesce(p_metadata,'{}'::jsonb)) IS DISTINCT FROM 'object'
     OR ((p_measured_value IS NULL) <> (p_unit IS NULL))
     OR (p_unit IS NOT NULL AND p_unit NOT IN ('cm','mm','boolean','status')) THEN
    RAISE EXCEPTION 'Invalid TEST observation' USING ERRCODE = '22023';
  END IF;
  SELECT d.* INTO v_device FROM public.sentinel_device_registry d
   WHERE d.device_code = p_device_code AND d.is_active
     AND d.token_hash = encode(sha256(convert_to(p_device_token, 'UTF8')), 'hex');
  IF NOT FOUND THEN RAISE EXCEPTION 'Invalid device credential' USING ERRCODE = '28000'; END IF;
  IF p_calibration_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.sentinel_calibrations c
     WHERE c.id = p_calibration_id AND c.station_id = v_device.station_id AND c.mode = 'TEST'
  ) THEN RAISE EXCEPTION 'Calibration does not belong to station' USING ERRCODE = '22023'; END IF;
  INSERT INTO public.sentinel_observations(
    station_id,device_id,event_id,observed_at,observation_type,measured_value,unit,
    quality_status,quality_score,quality_reason,calibration_id,source_record_id,source_url,
    source_authority,source_fetched_at,evidence_path,metadata
  ) VALUES (
    v_device.station_id,v_device.id,p_event_id,p_observed_at,p_observation_type,p_measured_value,p_unit,
    p_quality_status,p_quality_score,p_quality_reason,p_calibration_id,p_source_record_id,p_source_url,
    p_source_authority,p_source_fetched_at,p_evidence_path,coalesce(p_metadata,'{}'::jsonb)
  ) ON CONFLICT(device_id,event_id) DO NOTHING
  RETURNING id, sentinel_observations.received_at INTO v_id,v_received;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT o.* INTO v_existing FROM public.sentinel_observations o
     WHERE o.device_id = v_device.id AND o.event_id = p_event_id;
    IF v_existing.observed_at IS DISTINCT FROM p_observed_at
       OR v_existing.observation_type IS DISTINCT FROM p_observation_type
       OR v_existing.measured_value IS DISTINCT FROM p_measured_value
       OR v_existing.unit IS DISTINCT FROM p_unit
       OR v_existing.quality_status IS DISTINCT FROM p_quality_status
       OR v_existing.quality_score IS DISTINCT FROM p_quality_score
       OR v_existing.quality_reason IS DISTINCT FROM p_quality_reason
       OR v_existing.calibration_id IS DISTINCT FROM p_calibration_id
       OR v_existing.evidence_path IS DISTINCT FROM p_evidence_path THEN
      RAISE EXCEPTION 'Idempotency key reused with different observation data' USING ERRCODE = '23505';
    END IF;
    v_id := v_existing.id; v_received := v_existing.received_at;
  END IF;
  RETURN QUERY SELECT v_id, v_device.station_id, v_received, v_duplicate;
END
$observation$;
REVOKE ALL ON FUNCTION public.sentinel_ingest_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,text,timestamptz,text,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_ingest_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,text,timestamptz,text,jsonb) TO service_role;

CREATE FUNCTION public.sentinel_open_case(
  p_device_code text, p_device_token text, p_observation_id uuid,
  p_finding_code text, p_summary text, p_details text, p_idempotency_key text
)
RETURNS TABLE(case_id uuid, case_version integer, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $open_case$
DECLARE v_device public.sentinel_device_registry%ROWTYPE; v_observation public.sentinel_observations%ROWTYPE;
  v_id uuid; v_version integer; v_duplicate boolean;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501'; END IF;
  IF p_device_token IS NULL OR p_device_token !~ '^[0-9a-f]{64}$'
     OR p_finding_code NOT IN ('DEVICE_OFFLINE','HEARTBEAT_STALE','OBSERVATION_INVALID','OBSERVATION_UNKNOWN','SOURCE_UNAVAILABLE','SOURCE_STALE','OTHER_TEST')
     OR p_summary IS NULL OR length(btrim(p_summary)) NOT BETWEEN 3 AND 300
     OR (p_details IS NOT NULL AND length(p_details) > 2000)
     OR p_idempotency_key IS NULL OR p_idempotency_key !~ '^[A-Za-z0-9._:-]{8,160}$' THEN
    RAISE EXCEPTION 'Invalid TEST case' USING ERRCODE = '22023';
  END IF;
  SELECT d.* INTO v_device FROM public.sentinel_device_registry d
   WHERE d.device_code = p_device_code AND d.is_active
     AND d.token_hash = encode(sha256(convert_to(p_device_token, 'UTF8')), 'hex');
  IF NOT FOUND THEN RAISE EXCEPTION 'Invalid device credential' USING ERRCODE = '28000'; END IF;
  IF p_observation_id IS NOT NULL THEN
    SELECT o.* INTO v_observation FROM public.sentinel_observations o
     WHERE o.id = p_observation_id AND o.device_id = v_device.id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Observation not found for device' USING ERRCODE = '22023'; END IF;
  END IF;
  INSERT INTO public.sentinel_monitoring_cases(station_id,observation_id,case_origin,finding_code,summary,details,mode,idempotency_key)
  VALUES(v_device.station_id,p_observation_id,'DEVICE_TEST',p_finding_code,btrim(p_summary),p_details,'TEST',p_idempotency_key)
  ON CONFLICT(idempotency_key) DO NOTHING
  RETURNING sentinel_monitoring_cases.id, sentinel_monitoring_cases.case_version INTO v_id,v_version;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT c.id,c.case_version INTO v_id,v_version FROM public.sentinel_monitoring_cases c
     WHERE c.idempotency_key = p_idempotency_key AND c.station_id = v_device.station_id
       AND c.observation_id IS NOT DISTINCT FROM p_observation_id
       AND c.finding_code = p_finding_code AND c.summary = btrim(p_summary)
       AND c.details IS NOT DISTINCT FROM p_details;
    IF NOT FOUND THEN RAISE EXCEPTION 'Idempotency key reused with different case data' USING ERRCODE = '23505'; END IF;
  END IF;
  RETURN QUERY SELECT v_id,v_version,v_duplicate;
END
$open_case$;
REVOKE ALL ON FUNCTION public.sentinel_open_case(text,text,uuid,text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_open_case(text,text,uuid,text,text,text,text) TO service_role;

CREATE FUNCTION public.sentinel_review_case(
  p_case_id uuid, p_expected_version integer, p_new_status text,
  p_reason text, p_correlation_id uuid DEFAULT NULL
)
RETURNS TABLE(case_id uuid, case_status text, case_version integer, reviewed_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $review$
DECLARE v_case public.sentinel_monitoring_cases%ROWTYPE; v_now timestamptz := now();
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin','report_verifier']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  IF p_expected_version IS NULL OR p_expected_version < 1
     OR p_reason IS NULL OR length(btrim(p_reason)) NOT BETWEEN 1 AND 4000
     OR p_new_status NOT IN ('IN_REVIEW','RESOLVED','DISMISSED') THEN
    RAISE EXCEPTION 'Invalid review input' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_case FROM public.sentinel_monitoring_cases c WHERE c.id = p_case_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Case not found' USING ERRCODE = 'P0002'; END IF;
  IF v_case.case_version <> p_expected_version THEN RAISE EXCEPTION 'Case version conflict' USING ERRCODE = '40001'; END IF;
  IF NOT ((v_case.case_status = 'OPEN' AND p_new_status = 'IN_REVIEW')
      OR (v_case.case_status = 'IN_REVIEW' AND p_new_status IN ('RESOLVED','DISMISSED'))) THEN
    RAISE EXCEPTION 'Invalid case transition' USING ERRCODE = '22023';
  END IF;
  UPDATE public.sentinel_monitoring_cases c
     SET case_status = p_new_status, case_version = c.case_version + 1, updated_at = v_now
   WHERE c.id = p_case_id;
  INSERT INTO public.sentinel_case_reviews(case_id,case_version,from_status,to_status,reason,actor_id,correlation_id,reviewed_at)
  VALUES(p_case_id,v_case.case_version,v_case.case_status,p_new_status,btrim(p_reason),auth.uid(),coalesce(p_correlation_id,gen_random_uuid()),v_now);
  RETURN QUERY SELECT p_case_id,p_new_status,v_case.case_version + 1,v_now;
END
$review$;
REVOKE ALL ON FUNCTION public.sentinel_review_case(uuid,integer,text,text,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_review_case(uuid,integer,text,text,uuid) TO authenticated;

COMMIT;
