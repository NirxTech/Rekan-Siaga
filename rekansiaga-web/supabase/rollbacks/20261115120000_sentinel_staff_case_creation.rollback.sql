BEGIN;

DO $guard$
BEGIN
  IF EXISTS (SELECT 1 FROM public.sentinel_case_open_audit) THEN
    RAISE EXCEPTION 'Sentinel staff case-creation rollback refused: audit rows exist; preserve the records and use a reviewed forward migration';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.sentinel_monitoring_cases
    WHERE idempotency_key LIKE 'staff-test-observation:%'
  ) THEN
    RAISE EXCEPTION 'Sentinel staff case-creation rollback refused: staff-created cases exist; preserve the records and use a reviewed forward migration';
  END IF;
END
$guard$;

DROP FUNCTION public.sentinel_open_test_case_from_observation(uuid);
DROP POLICY sentinel_case_open_audit_staff_read ON public.sentinel_case_open_audit;
DROP TABLE public.sentinel_case_open_audit;
DROP INDEX public.sentinel_one_test_case_per_observation_idx;

COMMIT;
