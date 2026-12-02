-- Read-only P4 compatibility report. Safe to run before requesting migration approval.
SELECT jsonb_build_object(
  'base_objects',jsonb_build_object(
    'observations',to_regclass('public.sentinel_observations') IS NOT NULL,
    'devices',to_regclass('public.sentinel_device_registry') IS NOT NULL,
    'calibrations',to_regclass('public.sentinel_calibrations') IS NOT NULL,
    'cases',to_regclass('public.sentinel_monitoring_cases') IS NOT NULL,
    'private_bucket',coalesce((SELECT NOT public FROM storage.buckets WHERE id='sentinel-evidence'),false),
    'evidence_bucket_contract',coalesce((SELECT name='sentinel-evidence' AND NOT public
      AND file_size_limit=5242880
      AND allowed_mime_types @> ARRAY['image/jpeg','image/png']::text[]
      AND allowed_mime_types <@ ARRAY['image/jpeg','image/png']::text[]
      FROM storage.buckets WHERE id='sentinel-evidence'),false),
    'evidence_staff_read_policy',EXISTS(SELECT 1 FROM pg_policies
      WHERE schemaname='storage' AND tablename='objects'
        AND policyname='sentinel_evidence_staff_read' AND cmd='SELECT'
        AND roles = ARRAY['authenticated']::name[]
        AND qual LIKE '%sentinel-evidence%' AND qual LIKE '%has_staff_role%'
        AND qual LIKE '%super_admin%' AND qual LIKE '%report_verifier%'),
    'sensitive_base_rls',coalesce((SELECT bool_and(relrowsecurity) FROM pg_class WHERE oid IN (
      to_regclass('public.sentinel_observations'),to_regclass('public.sentinel_device_registry'),
      to_regclass('public.sentinel_device_heartbeats'),to_regclass('public.sentinel_monitoring_cases')
    )),false)
  ),
  'extension_conflicts',jsonb_build_object(
    'evidence_metadata_exists',to_regclass('public.sentinel_evidence_metadata') IS NOT NULL,
    'ingest_rpc_exists',to_regprocedure('public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)') IS NOT NULL
  ),
  'historical_conflicts',jsonb_build_object(
    'quality_distribution',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT coalesce(jsonb_object_agg(quality_status,row_count ORDER BY quality_status),'{}'::jsonb)
       FROM (SELECT quality_status,count(*) AS row_count FROM public.sentinel_observations
         WHERE mode='TEST' GROUP BY quality_status) AS quality_counts) END,
    'legacy_invalid_rows',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='INVALID') END,
    'historical_valid_test_rows',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='VALID_TEST') END,
    'historical_valid_test_verifiable_calibration',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT count(*) FROM public.sentinel_observations o
       JOIN public.sentinel_calibrations c ON c.id=o.calibration_id AND c.station_id=o.station_id
       WHERE o.mode='TEST' AND o.quality_status='VALID_TEST'
         AND o.measured_value IS NOT NULL AND o.unit IN ('cm','mm')
         AND c.mode='TEST' AND c.calibration_version ~ '^TEST-[A-Za-z0-9._-]{1,58}$') END,
    'historical_valid_test_unverifiable_calibration',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      ((SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='VALID_TEST')
       - (SELECT count(*) FROM public.sentinel_observations o
          JOIN public.sentinel_calibrations c ON c.id=o.calibration_id AND c.station_id=o.station_id
          WHERE o.mode='TEST' AND o.quality_status='VALID_TEST'
            AND o.measured_value IS NOT NULL AND o.unit IN ('cm','mm')
            AND c.mode='TEST' AND c.calibration_version ~ '^TEST-[A-Za-z0-9._-]{1,58}$')) END,
    'rejected_rows_with_measurement',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status<>'VALID_TEST' AND measured_value IS NOT NULL) END,
    'valid_rows_without_calibration',CASE WHEN to_regclass('public.sentinel_observations') IS NULL THEN NULL ELSE
      (SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='VALID_TEST'
        AND (measured_value IS NULL OR unit NOT IN ('cm','mm') OR calibration_id IS NULL)) END
  )
) AS p4_preflight;
