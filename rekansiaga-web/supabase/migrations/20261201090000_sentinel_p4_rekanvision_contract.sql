-- P4 RekanVision TEST contract extension. LOCAL proposal: do not apply without owner approval.
BEGIN;

DO $preflight$
BEGIN
  IF to_regclass('public.sentinel_observations') IS NULL
     OR to_regclass('public.sentinel_device_registry') IS NULL
     OR to_regclass('public.sentinel_calibrations') IS NULL
     OR to_regclass('public.sentinel_monitoring_cases') IS NULL
     OR to_regclass('storage.objects') IS NULL THEN
    RAISE EXCEPTION 'P4 preflight failed: base Sentinel migration is missing';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM storage.buckets
    WHERE id='sentinel-evidence' AND name='sentinel-evidence' AND NOT public
      AND file_size_limit=5242880
      AND allowed_mime_types @> ARRAY['image/jpeg','image/png']::text[]
      AND allowed_mime_types <@ ARRAY['image/jpeg','image/png']::text[]
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: sentinel-evidence bucket is missing or its private 5 MiB JPEG/PNG contract differs';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='storage' AND tablename='objects'
      AND policyname='sentinel_evidence_staff_read' AND cmd='SELECT'
      AND roles = ARRAY['authenticated']::name[]
      AND qual LIKE '%sentinel-evidence%' AND qual LIKE '%has_staff_role%'
      AND qual LIKE '%super_admin%' AND qual LIKE '%report_verifier%'
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: expected staff-only sentinel evidence read policy is missing or differs';
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_class
    WHERE oid IN (
      'public.sentinel_observations'::regclass,
      'public.sentinel_device_registry'::regclass,
      'public.sentinel_device_heartbeats'::regclass,
      'public.sentinel_monitoring_cases'::regclass
    ) AND NOT relrowsecurity
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: a sensitive base Sentinel table does not have RLS enabled';
  END IF;
  IF to_regclass('public.sentinel_evidence_metadata') IS NOT NULL
     OR to_regprocedure('public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)') IS NOT NULL THEN
    RAISE EXCEPTION 'P4 preflight failed: extension already exists; reconcile instead of overwriting';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.sentinel_observations
    WHERE mode = 'TEST' AND quality_status <> 'VALID_TEST' AND measured_value IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: rejected TEST observations contain accepted measurements';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='INVALID'
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: legacy INVALID observations require separately approved historical reconciliation';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.sentinel_observations o
    LEFT JOIN public.sentinel_calibrations c
      ON c.id=o.calibration_id AND c.station_id=o.station_id AND c.mode='TEST'
    WHERE o.mode='TEST' AND o.quality_status='VALID_TEST'
      AND (o.measured_value IS NULL OR o.unit NOT IN ('cm','mm') OR c.id IS NULL
        OR c.calibration_version !~ '^TEST-[A-Za-z0-9._-]{1,58}$')
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: historical VALID_TEST observations have unverifiable calibration provenance';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='VALID_TEST'
  ) THEN
    RAISE EXCEPTION 'P4 preflight failed: verified historical VALID_TEST observations require separately approved calibration-version backfill';
  END IF;
END
$preflight$;

ALTER TABLE public.sentinel_observations
  DROP CONSTRAINT sentinel_observations_quality_status_check;
ALTER TABLE public.sentinel_observations
  ADD CONSTRAINT sentinel_observations_quality_status_check
    CHECK (quality_status IN ('VALID_TEST','LOW_CONFIDENCE','UNREADABLE','INVALID_CALIBRATION','UNKNOWN')),
  ADD COLUMN setup_id text CHECK (setup_id IS NULL OR setup_id ~ '^TEST-[A-Za-z0-9._-]{1,58}$'),
  ADD COLUMN calibration_version text CHECK (calibration_version IS NULL OR calibration_version ~ '^TEST-[A-Za-z0-9._-]{1,58}$'),
  ADD COLUMN diagnostic_candidate_value numeric(12,3),
  ADD COLUMN diagnostic_candidate_unit text CHECK (diagnostic_candidate_unit IS NULL OR diagnostic_candidate_unit IN ('cm','mm')),
  ADD COLUMN source_type text NOT NULL DEFAULT 'REKANVISION_STATION'
    CHECK (source_type IN ('REKANVISION_STATION','SIMULATED_TEST')),
  ADD CONSTRAINT sentinel_observation_measurement_gate CHECK (
    (quality_status = 'VALID_TEST' AND measured_value IS NOT NULL AND unit IN ('cm','mm')
      AND calibration_id IS NOT NULL AND calibration_version IS NOT NULL)
    OR (quality_status <> 'VALID_TEST' AND measured_value IS NULL AND unit IS NULL)
  ),
  ADD CONSTRAINT sentinel_observation_candidate_pair CHECK (
    (diagnostic_candidate_value IS NULL) = (diagnostic_candidate_unit IS NULL)
  );

ALTER TABLE public.sentinel_device_registry
  ADD COLUMN stale_after_seconds integer NOT NULL DEFAULT 300 CHECK (stale_after_seconds BETWEEN 30 AND 86400),
  ADD COLUMN offline_after_seconds integer NOT NULL DEFAULT 900 CHECK (offline_after_seconds BETWEEN 60 AND 604800),
  ADD CONSTRAINT sentinel_device_freshness_order CHECK (offline_after_seconds > stale_after_seconds);

ALTER TABLE public.sentinel_device_heartbeats
  ADD COLUMN connectivity text CHECK (connectivity IS NULL OR connectivity IN ('WIFI','CELLULAR','ETHERNET','OFFLINE','UNKNOWN')),
  ADD COLUMN error_code text CHECK (error_code IS NULL OR error_code ~ '^[A-Z][A-Z0-9_]{2,64}$'),
  ADD COLUMN diagnostics jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(diagnostics) = 'object');

CREATE TABLE public.sentinel_evidence_metadata (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  observation_id uuid NOT NULL UNIQUE REFERENCES public.sentinel_observations(id) ON DELETE RESTRICT,
  storage_path text NOT NULL UNIQUE CHECK (storage_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](jpg|png)$'),
  mime_type text NOT NULL CHECK (mime_type IN ('image/jpeg','image/png')),
  byte_size integer NOT NULL CHECK (byte_size BETWEEN 1 AND 5242880),
  sha256 text NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  captured_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  mode text NOT NULL DEFAULT 'TEST' CHECK (mode = 'TEST')
);
ALTER TABLE public.sentinel_evidence_metadata ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.sentinel_evidence_metadata FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.sentinel_evidence_metadata TO authenticated;
CREATE POLICY sentinel_evidence_metadata_staff_read ON public.sentinel_evidence_metadata
  FOR SELECT TO authenticated
  USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));

CREATE FUNCTION public.sentinel_ingest_rekanvision_heartbeat(
  p_device_code text, p_device_token text, p_event_id uuid, p_observed_at timestamptz,
  p_device_state text, p_battery_percent smallint DEFAULT NULL, p_app_version text DEFAULT NULL,
  p_connectivity text DEFAULT NULL, p_error_code text DEFAULT NULL, p_diagnostics jsonb DEFAULT '{}'::jsonb
)
RETURNS TABLE(heartbeat_id uuid, station_id uuid, received_at timestamptz, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $heartbeat$
DECLARE
  v_device public.sentinel_device_registry%ROWTYPE;
  v_existing public.sentinel_device_heartbeats%ROWTYPE;
  v_id uuid; v_received timestamptz; v_duplicate boolean;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE='42501'; END IF;
  IF p_device_token IS NULL OR p_device_token !~ '^[0-9a-f]{64}$'
     OR p_event_id IS NULL OR p_observed_at IS NULL
     OR p_observed_at < now()-interval '7 days' OR p_observed_at > now()+interval '5 minutes'
     OR p_device_state NOT IN ('ONLINE','DEGRADED','OFFLINE')
     OR (p_battery_percent IS NOT NULL AND p_battery_percent NOT BETWEEN 0 AND 100)
     OR (p_app_version IS NOT NULL AND length(p_app_version)>64)
     OR (p_connectivity IS NOT NULL AND p_connectivity NOT IN ('WIFI','CELLULAR','ETHERNET','OFFLINE','UNKNOWN'))
     OR (p_error_code IS NOT NULL AND p_error_code !~ '^[A-Z][A-Z0-9_]{2,64}$')
     OR jsonb_typeof(coalesce(p_diagnostics,'{}'::jsonb)) IS DISTINCT FROM 'object'
     OR octet_length(coalesce(p_diagnostics,'{}'::jsonb)::text)>2000 THEN
    RAISE EXCEPTION 'Invalid RekanVision heartbeat' USING ERRCODE='22023';
  END IF;
  SELECT d.* INTO v_device FROM public.sentinel_device_registry AS d
  WHERE d.device_code=p_device_code AND d.is_active
    AND d.token_hash=encode(sha256(convert_to(p_device_token,'UTF8')),'hex');
  IF NOT FOUND THEN RAISE EXCEPTION 'Invalid device credential' USING ERRCODE='28000'; END IF;
  INSERT INTO public.sentinel_device_heartbeats(device_id,event_id,observed_at,device_state,battery_percent,app_version,connectivity,error_code,diagnostics)
  VALUES(v_device.id,p_event_id,p_observed_at,p_device_state,p_battery_percent,p_app_version,p_connectivity,p_error_code,coalesce(p_diagnostics,'{}'::jsonb))
  ON CONFLICT(device_id,event_id) DO NOTHING
  RETURNING id,sentinel_device_heartbeats.received_at INTO v_id,v_received;
  v_duplicate:=NOT FOUND;
  IF v_duplicate THEN
    SELECT hb.* INTO v_existing FROM public.sentinel_device_heartbeats AS hb WHERE hb.device_id=v_device.id AND hb.event_id=p_event_id;
    IF v_existing.observed_at IS DISTINCT FROM p_observed_at OR v_existing.device_state IS DISTINCT FROM p_device_state
       OR v_existing.battery_percent IS DISTINCT FROM p_battery_percent OR v_existing.app_version IS DISTINCT FROM p_app_version
       OR v_existing.connectivity IS DISTINCT FROM p_connectivity OR v_existing.error_code IS DISTINCT FROM p_error_code
       OR v_existing.diagnostics IS DISTINCT FROM coalesce(p_diagnostics,'{}'::jsonb) THEN
      RAISE EXCEPTION 'Idempotency key reused with different heartbeat data' USING ERRCODE='23505';
    END IF;
    v_id:=v_existing.id; v_received:=v_existing.received_at;
  END IF;
  RETURN QUERY SELECT v_id,v_device.station_id,v_received,v_duplicate;
END
$heartbeat$;
REVOKE ALL ON FUNCTION public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb) TO service_role;

DROP FUNCTION public.sentinel_station_dashboard();
CREATE FUNCTION public.sentinel_station_dashboard()
RETURNS TABLE (
  station_id uuid, station_code text, station_name text, region_id uuid,
  device_id uuid, device_code text, device_state text, battery_percent smallint,
  last_heartbeat_at timestamptz, last_observation_at timestamptz, health_status text
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $dashboard$
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin','report_verifier']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  RETURN QUERY
  SELECT s.id, s.station_code, s.station_name, s.region_id,
    d.id, d.device_code, h.device_state, h.battery_percent, h.observed_at, o.observed_at,
    CASE
      WHEN h.observed_at IS NULL OR h.observed_at > now() + interval '5 minutes' THEN 'UNKNOWN'
      WHEN h.device_state = 'OFFLINE' OR h.observed_at <= now() - make_interval(secs => d.offline_after_seconds) THEN 'OFFLINE'
      WHEN h.device_state = 'DEGRADED' OR h.observed_at <= now() - make_interval(secs => d.stale_after_seconds) THEN 'STALE'
      ELSE 'ONLINE'
    END
  FROM public.sentinel_station_registry AS s
  LEFT JOIN public.sentinel_device_registry AS d ON d.station_id = s.id AND d.is_active
  LEFT JOIN LATERAL (
    SELECT hb.device_state, hb.battery_percent, hb.observed_at
    FROM public.sentinel_device_heartbeats AS hb WHERE hb.device_id = d.id
    ORDER BY hb.observed_at DESC, hb.received_at DESC LIMIT 1
  ) AS h ON true
  LEFT JOIN LATERAL (
    SELECT ob.observed_at FROM public.sentinel_observations AS ob WHERE ob.device_id = d.id
    ORDER BY ob.observed_at DESC, ob.received_at DESC LIMIT 1
  ) AS o ON true
  WHERE s.is_active ORDER BY s.station_code, d.device_code;
END
$dashboard$;
REVOKE ALL ON FUNCTION public.sentinel_station_dashboard() FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.sentinel_station_dashboard() TO authenticated;

CREATE OR REPLACE FUNCTION public.sentinel_open_test_case_from_observation(p_observation_id uuid)
RETURNS TABLE(case_id uuid, case_version integer, duplicate boolean, finding_code text, case_status text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $open_test_case$
DECLARE
  v_observation public.sentinel_observations%ROWTYPE;
  v_case public.sentinel_monitoring_cases%ROWTYPE;
  v_finding text;
  v_summary text;
  v_details text;
  v_inserted boolean := false;
  v_actor uuid := auth.uid();
BEGIN
  IF v_actor IS NULL OR NOT public.has_staff_role(ARRAY['super_admin','report_verifier']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE='42501';
  END IF;
  IF p_observation_id IS NULL THEN RAISE EXCEPTION 'Observation ID is required' USING ERRCODE='22023'; END IF;
  SELECT o.* INTO v_observation FROM public.sentinel_observations AS o
  WHERE o.id=p_observation_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'TEST observation not found' USING ERRCODE='P0002'; END IF;
  IF v_observation.mode<>'TEST' OR v_observation.station_id IS NULL OR v_observation.device_id IS NULL
     OR NOT EXISTS (SELECT 1 FROM public.sentinel_device_registry AS d
       WHERE d.id=v_observation.device_id AND d.station_id=v_observation.station_id) THEN
    RAISE EXCEPTION 'Observation is not from a registered TEST source' USING ERRCODE='22023';
  END IF;
  SELECT c.* INTO v_case FROM public.sentinel_monitoring_cases AS c
  WHERE c.observation_id=p_observation_id AND c.mode='TEST';
  IF FOUND THEN
    RETURN QUERY SELECT v_case.id,v_case.case_version,true,v_case.finding_code,v_case.case_status;
    RETURN;
  END IF;
  CASE v_observation.quality_status
    WHEN 'UNKNOWN' THEN
      v_finding:='OBSERVATION_UNKNOWN'; v_summary:='TEST only: observation quality unknown';
      v_details:='Operator inspection requested from a stored TEST observation. No physical measurement or hazard level is asserted.';
    WHEN 'LOW_CONFIDENCE' THEN
      v_finding:='OBSERVATION_INVALID'; v_summary:='TEST only: observation confidence is low';
      v_details:='Diagnostic candidate only. No accepted measurement, verified event, hazard level, or public warning is asserted.';
    WHEN 'UNREADABLE' THEN
      v_finding:='OBSERVATION_INVALID'; v_summary:='TEST only: observation is unreadable';
      v_details:='The TEST frame could not produce an accepted measurement. Operator inspection remains internal.';
    WHEN 'INVALID_CALIBRATION' THEN
      v_finding:='OBSERVATION_INVALID'; v_summary:='TEST only: calibration is invalid';
      v_details:='Calibration provenance failed the TEST contract. No accepted measurement or hazard level is asserted.';
    WHEN 'INVALID' THEN
      v_finding:='OBSERVATION_INVALID'; v_summary:='TEST only: observation quality invalid';
      v_details:='Legacy-compatible internal handling only. This case does not represent a verified event or public warning.';
    WHEN 'VALID_TEST' THEN
      v_finding:='OTHER_TEST'; v_summary:='TEST only: operator inspection requested';
      v_details:='Stored TEST observation requires operator review of provenance and quality; no hazard level is asserted.';
    ELSE RAISE EXCEPTION 'Unsupported observation quality status' USING ERRCODE='22023';
  END CASE;
  INSERT INTO public.sentinel_monitoring_cases(
    station_id,observation_id,case_origin,finding_code,summary,details,mode,idempotency_key,opened_by
  ) VALUES (
    v_observation.station_id,v_observation.id,'DEVICE_TEST',v_finding,v_summary,v_details,
    'TEST','staff-test-observation:'||v_observation.id::text,v_actor
  ) ON CONFLICT DO NOTHING RETURNING * INTO v_case;
  v_inserted:=FOUND;
  IF NOT v_inserted THEN
    SELECT c.* INTO v_case FROM public.sentinel_monitoring_cases AS c
    WHERE c.observation_id=p_observation_id AND c.mode='TEST';
    IF NOT FOUND THEN RAISE EXCEPTION 'Case could not be created; retry after refreshing' USING ERRCODE='40001'; END IF;
    RETURN QUERY SELECT v_case.id,v_case.case_version,true,v_case.finding_code,v_case.case_status;
    RETURN;
  END IF;
  INSERT INTO public.sentinel_case_open_audit(case_id,observation_id,actor_id,event_type,details)
  VALUES(v_case.id,v_observation.id,v_actor,'OPENED_FROM_OBSERVATION','Internal TEST case opened by an authorized staff member.');
  RETURN QUERY SELECT v_case.id,v_case.case_version,false,v_case.finding_code,v_case.case_status;
END
$open_test_case$;
REVOKE ALL ON FUNCTION public.sentinel_open_test_case_from_observation(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.sentinel_open_test_case_from_observation(uuid) TO authenticated;

CREATE FUNCTION public.sentinel_ingest_rekanvision_observation(
  p_device_code text, p_device_token text, p_event_id uuid, p_observed_at timestamptz,
  p_observation_type text, p_measured_value numeric, p_unit text,
  p_quality_status text, p_quality_score numeric DEFAULT NULL, p_quality_reason text DEFAULT NULL,
  p_calibration_id uuid DEFAULT NULL, p_setup_id text DEFAULT NULL, p_calibration_version text DEFAULT NULL,
  p_diagnostic_candidate_value numeric DEFAULT NULL, p_diagnostic_candidate_unit text DEFAULT NULL,
  p_source_record_id text DEFAULT NULL, p_source_url text DEFAULT NULL,
  p_source_authority text DEFAULT NULL, p_source_fetched_at timestamptz DEFAULT NULL,
  p_evidence_path text DEFAULT NULL, p_processing_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS TABLE(observation_id uuid, station_id uuid, received_at timestamptz, duplicate boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $observation$
DECLARE
  v_device public.sentinel_device_registry%ROWTYPE;
  v_existing public.sentinel_observations%ROWTYPE;
  v_evidence public.sentinel_evidence_metadata%ROWTYPE;
  v_id uuid; v_received timestamptz; v_duplicate boolean;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role' THEN RAISE EXCEPTION 'Forbidden' USING ERRCODE='42501'; END IF;
  IF p_device_token IS NULL OR p_device_token !~ '^[0-9a-f]{64}$'
     OR p_event_id IS NULL OR p_observed_at IS NULL
     OR p_observed_at < now() - interval '7 days' OR p_observed_at > now() + interval '5 minutes'
     OR p_observation_type NOT IN ('WATER_LEVEL','CAMERA_FRAME','SOURCE_STATUS','DEVICE_STATUS')
     OR p_quality_status NOT IN ('VALID_TEST','LOW_CONFIDENCE','UNREADABLE','INVALID_CALIBRATION','UNKNOWN')
     OR (p_quality_score IS NOT NULL AND p_quality_score NOT BETWEEN 0 AND 1)
     OR (p_quality_reason IS NOT NULL AND length(p_quality_reason) > 1000)
     OR (p_setup_id IS NOT NULL AND p_setup_id !~ '^TEST-[A-Za-z0-9._-]{1,58}$')
     OR (p_calibration_version IS NOT NULL AND p_calibration_version !~ '^TEST-[A-Za-z0-9._-]{1,58}$')
     OR jsonb_typeof(coalesce(p_processing_metadata,'{}'::jsonb)) IS DISTINCT FROM 'object'
     OR octet_length(coalesce(p_processing_metadata,'{}'::jsonb)::text) > 4000
     OR ((p_diagnostic_candidate_value IS NULL) <> (p_diagnostic_candidate_unit IS NULL))
     OR (p_diagnostic_candidate_unit IS NOT NULL AND p_diagnostic_candidate_unit NOT IN ('cm','mm'))
     OR ((p_evidence_path IS NULL) <> NOT (coalesce(p_processing_metadata,'{}'::jsonb) ? 'evidence'))
     OR (p_evidence_path IS NOT NULL AND (
          jsonb_typeof(p_processing_metadata->'evidence') IS DISTINCT FROM 'object'
          OR p_processing_metadata->'evidence'->>'mime_type' NOT IN ('image/jpeg','image/png')
          OR coalesce(p_processing_metadata->'evidence'->>'byte_size','') !~ '^[0-9]{1,7}$'
          OR (p_processing_metadata->'evidence'->>'byte_size')::integer NOT BETWEEN 1 AND 5242880
          OR coalesce(p_processing_metadata->'evidence'->>'sha256','') !~ '^[0-9a-f]{64}$'
        ))
     OR (p_quality_status = 'VALID_TEST' AND (p_measured_value IS NULL OR p_unit NOT IN ('cm','mm')
          OR p_calibration_id IS NULL OR p_calibration_version IS NULL))
     OR (p_quality_status <> 'VALID_TEST' AND (p_measured_value IS NOT NULL OR p_unit IS NOT NULL)) THEN
    RAISE EXCEPTION 'Invalid RekanVision TEST observation' USING ERRCODE='22023';
  END IF;
  SELECT d.* INTO v_device FROM public.sentinel_device_registry AS d
  WHERE d.device_code=p_device_code AND d.is_active
    AND d.token_hash=encode(sha256(convert_to(p_device_token,'UTF8')),'hex');
  IF NOT FOUND THEN RAISE EXCEPTION 'Invalid device credential' USING ERRCODE='28000'; END IF;
  IF p_calibration_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.sentinel_calibrations AS c
    WHERE c.id=p_calibration_id AND c.station_id=v_device.station_id
      AND c.calibration_version=p_calibration_version AND c.mode='TEST'
  ) THEN RAISE EXCEPTION 'Calibration does not belong to station or version differs' USING ERRCODE='22023'; END IF;
  IF p_evidence_path IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM storage.objects AS so WHERE so.bucket_id='sentinel-evidence' AND so.name=p_evidence_path
  ) THEN RAISE EXCEPTION 'Evidence object is not registered in private storage' USING ERRCODE='22023'; END IF;

  INSERT INTO public.sentinel_observations(
    station_id,device_id,event_id,observed_at,observation_type,measured_value,unit,
    quality_status,quality_score,quality_reason,calibration_id,setup_id,calibration_version,
    diagnostic_candidate_value,diagnostic_candidate_unit,source_record_id,source_url,
    source_authority,source_fetched_at,evidence_path,metadata,source_type,mode
  ) VALUES (
    v_device.station_id,v_device.id,p_event_id,p_observed_at,p_observation_type,p_measured_value,p_unit,
    p_quality_status,p_quality_score,p_quality_reason,p_calibration_id,p_setup_id,p_calibration_version,
    p_diagnostic_candidate_value,p_diagnostic_candidate_unit,p_source_record_id,p_source_url,
    p_source_authority,p_source_fetched_at,p_evidence_path,coalesce(p_processing_metadata,'{}'::jsonb),
    CASE WHEN coalesce(p_processing_metadata->>'fixture','')='SIMULATED_TEST' THEN 'SIMULATED_TEST' ELSE 'REKANVISION_STATION' END,'TEST'
  ) ON CONFLICT(device_id,event_id) DO NOTHING
  RETURNING id,sentinel_observations.received_at INTO v_id,v_received;
  v_duplicate := NOT FOUND;
  IF v_duplicate THEN
    SELECT o.* INTO v_existing FROM public.sentinel_observations AS o
    WHERE o.device_id=v_device.id AND o.event_id=p_event_id;
    IF v_existing.observed_at IS DISTINCT FROM p_observed_at
       OR v_existing.observation_type IS DISTINCT FROM p_observation_type
       OR v_existing.measured_value IS DISTINCT FROM p_measured_value
       OR v_existing.unit IS DISTINCT FROM p_unit
       OR v_existing.quality_status IS DISTINCT FROM p_quality_status
       OR v_existing.quality_score IS DISTINCT FROM p_quality_score
       OR v_existing.quality_reason IS DISTINCT FROM p_quality_reason
       OR v_existing.calibration_id IS DISTINCT FROM p_calibration_id
       OR v_existing.setup_id IS DISTINCT FROM p_setup_id
       OR v_existing.calibration_version IS DISTINCT FROM p_calibration_version
       OR v_existing.diagnostic_candidate_value IS DISTINCT FROM p_diagnostic_candidate_value
       OR v_existing.diagnostic_candidate_unit IS DISTINCT FROM p_diagnostic_candidate_unit
       OR v_existing.source_record_id IS DISTINCT FROM p_source_record_id
       OR v_existing.source_url IS DISTINCT FROM p_source_url
       OR v_existing.source_authority IS DISTINCT FROM p_source_authority
       OR v_existing.source_fetched_at IS DISTINCT FROM p_source_fetched_at
       OR v_existing.evidence_path IS DISTINCT FROM p_evidence_path
       OR v_existing.metadata IS DISTINCT FROM coalesce(p_processing_metadata,'{}'::jsonb) THEN
      RAISE EXCEPTION 'Idempotency key reused with different observation data' USING ERRCODE='23505';
    END IF;
    v_id:=v_existing.id; v_received:=v_existing.received_at;
  END IF;
  IF p_evidence_path IS NOT NULL THEN
    INSERT INTO public.sentinel_evidence_metadata(
      observation_id,storage_path,mime_type,byte_size,sha256,captured_at
    ) VALUES (
      v_id,p_evidence_path,p_processing_metadata->'evidence'->>'mime_type',
      (p_processing_metadata->'evidence'->>'byte_size')::integer,
      p_processing_metadata->'evidence'->>'sha256',
      nullif(p_processing_metadata->'evidence'->>'captured_at','')::timestamptz
    ) ON CONFLICT(observation_id) DO NOTHING;
    SELECT em.* INTO v_evidence FROM public.sentinel_evidence_metadata AS em WHERE em.observation_id=v_id;
    IF v_evidence.storage_path IS DISTINCT FROM p_evidence_path
       OR v_evidence.mime_type IS DISTINCT FROM p_processing_metadata->'evidence'->>'mime_type'
       OR v_evidence.byte_size IS DISTINCT FROM (p_processing_metadata->'evidence'->>'byte_size')::integer
       OR v_evidence.sha256 IS DISTINCT FROM p_processing_metadata->'evidence'->>'sha256'
       OR v_evidence.captured_at IS DISTINCT FROM nullif(p_processing_metadata->'evidence'->>'captured_at','')::timestamptz THEN
      RAISE EXCEPTION 'Idempotency key reused with different evidence metadata' USING ERRCODE='23505';
    END IF;
  END IF;
  RETURN QUERY SELECT v_id,v_device.station_id,v_received,v_duplicate;
END
$observation$;
REVOKE ALL ON FUNCTION public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb) TO service_role;

COMMIT;
