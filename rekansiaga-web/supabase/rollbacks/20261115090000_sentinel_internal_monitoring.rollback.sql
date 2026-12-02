-- Guarded rollback for the additive Sentinel proposal.
-- Refuses to remove any collected records or evidence. Never targets shared tables.
-- Before rollback, disable/un-deploy Sentinel Edge Functions and their feature flags separately.
BEGIN;

DO $guard$
DECLARE v_rows bigint;
BEGIN
  SELECT (SELECT count(*) FROM public.sentinel_station_registry)
       + (SELECT count(*) FROM public.sentinel_device_registry)
       + (SELECT count(*) FROM public.sentinel_device_heartbeats)
       + (SELECT count(*) FROM public.sentinel_source_checks)
       + (SELECT count(*) FROM public.sentinel_calibrations)
       + (SELECT count(*) FROM public.sentinel_observations)
       + (SELECT count(*) FROM public.sentinel_monitoring_cases)
       + (SELECT count(*) FROM public.sentinel_case_reviews)
       + (SELECT count(*) FROM public.sentinel_registry_audit)
    INTO v_rows;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'Sentinel rollback refused: % Sentinel records exist; export/archive and review them first', v_rows;
  END IF;
  IF EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id = 'sentinel-evidence') THEN
    RAISE EXCEPTION 'Sentinel rollback refused: evidence files exist; archive and review them first';
  END IF;
END
$guard$;

DROP FUNCTION IF EXISTS public.sentinel_review_case(uuid,integer,text,text,uuid);
DROP FUNCTION IF EXISTS public.sentinel_open_case(text,text,uuid,text,text,text,text);
DROP FUNCTION IF EXISTS public.sentinel_ingest_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,text,timestamptz,text,jsonb);
DROP FUNCTION IF EXISTS public.sentinel_ingest_heartbeat(text,text,uuid,timestamptz,text,smallint,text);
DROP FUNCTION IF EXISTS public.sentinel_issue_device_token(uuid);
DROP FUNCTION IF EXISTS public.sentinel_open_source_case(uuid,uuid,text,text,text,text);
DROP FUNCTION IF EXISTS public.sentinel_record_source_check(uuid,uuid,text,uuid,text,text,integer,timestamptz,timestamptz,timestamptz,timestamptz,text);
DROP FUNCTION IF EXISTS public.sentinel_register_device(uuid,text,text,uuid);
DROP FUNCTION IF EXISTS public.sentinel_create_station(text,text,uuid,uuid,text,uuid);
DROP FUNCTION IF EXISTS public.sentinel_station_dashboard();

DROP POLICY IF EXISTS sentinel_evidence_staff_read ON storage.objects;
DELETE FROM storage.buckets WHERE id = 'sentinel-evidence';

DROP TABLE public.sentinel_case_reviews;
DROP TABLE public.sentinel_monitoring_cases;
DROP TABLE public.sentinel_observations;
DROP TABLE public.sentinel_calibrations;
DROP TABLE public.sentinel_source_checks;
DROP TABLE public.sentinel_device_heartbeats;
DROP TABLE public.sentinel_device_registry;
DROP TABLE public.sentinel_registry_audit;
DROP TABLE public.sentinel_station_registry;

COMMIT;
