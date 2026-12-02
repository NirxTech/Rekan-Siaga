BEGIN;

-- Fail closed if historical TEST cases already violate the one-case-per-observation invariant.
DO $guard$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.sentinel_monitoring_cases
    WHERE observation_id IS NOT NULL AND mode = 'TEST'
    GROUP BY observation_id
    HAVING count(*) > 1
  ) THEN
    RAISE EXCEPTION 'Duplicate TEST cases already exist for an observation; reconcile them before applying staff case creation';
  END IF;
END
$guard$;

CREATE UNIQUE INDEX sentinel_one_test_case_per_observation_idx
  ON public.sentinel_monitoring_cases(observation_id)
  WHERE observation_id IS NOT NULL AND mode = 'TEST';

CREATE TABLE public.sentinel_case_open_audit (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id uuid NOT NULL REFERENCES public.sentinel_monitoring_cases(id) ON DELETE RESTRICT,
  observation_id uuid NOT NULL REFERENCES public.sentinel_observations(id) ON DELETE RESTRICT,
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  event_type text NOT NULL CHECK (event_type = 'OPENED_FROM_OBSERVATION'),
  occurred_at timestamptz NOT NULL DEFAULT now(),
  details text NOT NULL CHECK (length(details) <= 500),
  UNIQUE(case_id, event_type)
);
CREATE INDEX sentinel_case_open_audit_history_idx
  ON public.sentinel_case_open_audit(case_id, occurred_at DESC);

ALTER TABLE public.sentinel_case_open_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.sentinel_case_open_audit FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.sentinel_case_open_audit TO authenticated;
CREATE POLICY sentinel_case_open_audit_staff_read ON public.sentinel_case_open_audit
  FOR SELECT TO authenticated
  USING (public.has_staff_role(ARRAY['super_admin','report_verifier']));

CREATE FUNCTION public.sentinel_open_test_case_from_observation(p_observation_id uuid)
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
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  IF p_observation_id IS NULL THEN
    RAISE EXCEPTION 'Observation ID is required' USING ERRCODE = '22023';
  END IF;

  -- Lock the canonical source row so repeated operator actions serialize.
  SELECT o.* INTO v_observation
  FROM public.sentinel_observations AS o
  WHERE o.id = p_observation_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'TEST observation not found' USING ERRCODE = 'P0002';
  END IF;
  IF v_observation.mode <> 'TEST'
     OR v_observation.station_id IS NULL
     OR v_observation.device_id IS NULL
     OR NOT EXISTS (
       SELECT 1 FROM public.sentinel_device_registry AS d
       WHERE d.id = v_observation.device_id AND d.station_id = v_observation.station_id
     ) THEN
    RAISE EXCEPTION 'Observation is not from a registered TEST source' USING ERRCODE = '22023';
  END IF;

  -- A linked case always wins, including cases already opened through the device path.
  SELECT c.* INTO v_case
  FROM public.sentinel_monitoring_cases AS c
  WHERE c.observation_id = p_observation_id AND c.mode = 'TEST';
  IF FOUND THEN
    RETURN QUERY SELECT v_case.id, v_case.case_version, true, v_case.finding_code, v_case.case_status;
    RETURN;
  END IF;

  CASE v_observation.quality_status
    WHEN 'UNKNOWN' THEN
      v_finding := 'OBSERVATION_UNKNOWN';
      v_summary := 'TEST only: observation quality unknown';
      v_details := 'Operator inspection requested from a stored TEST observation. No physical measurement or hazard level is asserted.';
    WHEN 'INVALID' THEN
      v_finding := 'OBSERVATION_INVALID';
      v_summary := 'TEST only: observation quality invalid';
      v_details := 'Operator inspection requested from a stored TEST observation. This case does not represent a verified event or public warning.';
    WHEN 'VALID_TEST' THEN
      v_finding := 'OTHER_TEST';
      v_summary := 'TEST only: operator inspection requested';
      v_details := 'Stored TEST observation requires operator review of provenance and quality; no hazard level is asserted.';
    ELSE
      RAISE EXCEPTION 'Unsupported observation quality status' USING ERRCODE = '22023';
  END CASE;

  INSERT INTO public.sentinel_monitoring_cases(
    station_id, observation_id, case_origin, finding_code, summary, details,
    mode, idempotency_key, opened_by
  ) VALUES (
    v_observation.station_id, v_observation.id, 'DEVICE_TEST', v_finding, v_summary,
    v_details, 'TEST', 'staff-test-observation:' || v_observation.id::text, v_actor
  ) ON CONFLICT DO NOTHING
  RETURNING * INTO v_case;
  v_inserted := FOUND;

  IF NOT v_inserted THEN
    SELECT c.* INTO v_case
    FROM public.sentinel_monitoring_cases AS c
    WHERE c.observation_id = p_observation_id AND c.mode = 'TEST';
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Case could not be created; retry after refreshing' USING ERRCODE = '40001';
    END IF;
    RETURN QUERY SELECT v_case.id, v_case.case_version, true, v_case.finding_code, v_case.case_status;
    RETURN;
  END IF;

  INSERT INTO public.sentinel_case_open_audit(case_id, observation_id, actor_id, event_type, details)
  VALUES (v_case.id, v_observation.id, v_actor, 'OPENED_FROM_OBSERVATION', 'Internal TEST case opened by an authorized staff member.');

  RETURN QUERY SELECT v_case.id, v_case.case_version, false, v_case.finding_code, v_case.case_status;
END
$open_test_case$;

REVOKE ALL ON FUNCTION public.sentinel_open_test_case_from_observation(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sentinel_open_test_case_from_observation(uuid) TO authenticated;

COMMIT;
