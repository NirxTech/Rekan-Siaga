-- Guarded rollback. Refuses while P4 observation/evidence data exists.
BEGIN;
DO $guard$
BEGIN
  IF EXISTS (SELECT 1 FROM public.sentinel_observations WHERE setup_id IS NOT NULL OR diagnostic_candidate_value IS NOT NULL
      OR calibration_version IS NOT NULL OR source_type='SIMULATED_TEST'
      OR quality_status IN ('LOW_CONFIDENCE','UNREADABLE','INVALID_CALIBRATION'))
     OR EXISTS (SELECT 1 FROM public.sentinel_device_registry
       WHERE stale_after_seconds<>300 OR offline_after_seconds<>900)
     OR EXISTS (SELECT 1 FROM public.sentinel_device_heartbeats
       WHERE connectivity IS NOT NULL OR error_code IS NOT NULL OR diagnostics<>'{}'::jsonb)
     OR EXISTS (SELECT 1 FROM public.sentinel_evidence_metadata) THEN
    RAISE EXCEPTION 'P4 rollback refused: extension data exists; archive and reconcile first';
  END IF;
END
$guard$;
DROP FUNCTION public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb);
DROP FUNCTION public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb);
DROP FUNCTION public.sentinel_station_dashboard();
DROP TABLE public.sentinel_evidence_metadata;
ALTER TABLE public.sentinel_device_heartbeats DROP COLUMN diagnostics,DROP COLUMN error_code,DROP COLUMN connectivity;
ALTER TABLE public.sentinel_device_registry DROP CONSTRAINT sentinel_device_freshness_order,DROP COLUMN offline_after_seconds,DROP COLUMN stale_after_seconds;
ALTER TABLE public.sentinel_observations DROP CONSTRAINT sentinel_observation_candidate_pair,DROP CONSTRAINT sentinel_observation_measurement_gate,
  DROP COLUMN source_type,DROP COLUMN diagnostic_candidate_unit,DROP COLUMN diagnostic_candidate_value,DROP COLUMN calibration_version,DROP COLUMN setup_id;
ALTER TABLE public.sentinel_observations DROP CONSTRAINT sentinel_observations_quality_status_check;
ALTER TABLE public.sentinel_observations ADD CONSTRAINT sentinel_observations_quality_status_check
  CHECK (quality_status IN ('VALID_TEST','INVALID','UNKNOWN'));
CREATE FUNCTION public.sentinel_station_dashboard()
RETURNS TABLE (
  station_id uuid, station_code text, station_name text, region_id uuid,
  device_id uuid, device_code text, device_state text, battery_percent smallint,
  last_heartbeat_at timestamptz, health_status text
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public, auth AS $dashboard$
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_staff_role(ARRAY['super_admin','report_verifier']) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE='42501';
  END IF;
  RETURN QUERY SELECT s.id,s.station_code,s.station_name,s.region_id,d.id,d.device_code,
    h.device_state,h.battery_percent,h.observed_at,
    CASE WHEN h.observed_at IS NULL OR h.observed_at>now()+interval '5 minutes' THEN 'UNKNOWN'
      WHEN h.device_state='OFFLINE' OR h.observed_at<=now()-interval '15 minutes' THEN 'OFFLINE'
      WHEN h.device_state='DEGRADED' OR h.observed_at<=now()-interval '5 minutes' THEN 'STALE'
      ELSE 'ONLINE' END
  FROM public.sentinel_station_registry AS s
  LEFT JOIN public.sentinel_device_registry AS d ON d.station_id=s.id AND d.is_active
  LEFT JOIN LATERAL (SELECT hb.device_state,hb.battery_percent,hb.observed_at
    FROM public.sentinel_device_heartbeats AS hb WHERE hb.device_id=d.id
    ORDER BY hb.observed_at DESC,hb.received_at DESC LIMIT 1) AS h ON true
  WHERE s.is_active ORDER BY s.station_code,d.device_code;
END
$dashboard$;
REVOKE ALL ON FUNCTION public.sentinel_station_dashboard() FROM PUBLIC,anon;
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
    WHEN 'INVALID' THEN
      v_finding:='OBSERVATION_INVALID'; v_summary:='TEST only: observation quality invalid';
      v_details:='Operator inspection requested from a stored TEST observation. This case does not represent a verified event or public warning.';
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
COMMIT;
