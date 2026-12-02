-- Read-only verification after an explicitly approved application.
SELECT jsonb_build_object(
  'evidence_metadata_rls', coalesce((SELECT relrowsecurity FROM pg_class WHERE oid=to_regclass('public.sentinel_evidence_metadata')),false),
  'evidence_metadata_force_rls', coalesce((SELECT relforcerowsecurity FROM pg_class WHERE oid=to_regclass('public.sentinel_evidence_metadata')),false),
  'anon_observation_read', has_table_privilege('anon','public.sentinel_observations','SELECT'),
  'anon_evidence_metadata_read', has_table_privilege('anon','public.sentinel_evidence_metadata','SELECT'),
  'authenticated_direct_observation_write', has_table_privilege('authenticated','public.sentinel_observations','INSERT,UPDATE,DELETE'),
  'ingest_rpc_service_only', jsonb_build_object(
    'anon',has_function_privilege('anon','public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)','EXECUTE'),
    'authenticated',has_function_privilege('authenticated','public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)','EXECUTE'),
    'service_role',has_function_privilege('service_role','public.sentinel_ingest_rekanvision_observation(text,text,uuid,timestamptz,text,numeric,text,text,numeric,text,uuid,text,text,numeric,text,text,text,text,timestamptz,text,jsonb)','EXECUTE')
  ),
  'heartbeat_rpc_service_only', jsonb_build_object(
    'anon',has_function_privilege('anon','public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb)','EXECUTE'),
    'authenticated',has_function_privilege('authenticated','public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb)','EXECUTE'),
    'service_role',has_function_privilege('service_role','public.sentinel_ingest_rekanvision_heartbeat(text,text,uuid,timestamptz,text,smallint,text,text,text,jsonb)','EXECUTE')
  ),
  'dashboard_authenticated_only',jsonb_build_object(
    'anon',has_function_privilege('anon','public.sentinel_station_dashboard()','EXECUTE'),
    'authenticated',has_function_privilege('authenticated','public.sentinel_station_dashboard()','EXECUTE'),
    'service_role',has_function_privilege('service_role','public.sentinel_station_dashboard()','EXECUTE')
  ),
  'evidence_bucket_contract',coalesce((SELECT name='sentinel-evidence' AND NOT public
    AND file_size_limit=5242880
    AND allowed_mime_types @> ARRAY['image/jpeg','image/png']::text[]
    AND allowed_mime_types <@ ARRAY['image/jpeg','image/png']::text[]
    FROM storage.buckets WHERE id='sentinel-evidence'),false),
  'evidence_storage_read_policy',EXISTS(SELECT 1 FROM pg_policies
    WHERE schemaname='storage' AND tablename='objects'
      AND policyname='sentinel_evidence_staff_read' AND cmd='SELECT'
      AND roles = ARRAY['authenticated']::name[]
      AND qual LIKE '%sentinel-evidence%' AND qual LIKE '%has_staff_role%'
      AND qual LIKE '%super_admin%' AND qual LIKE '%report_verifier%'),
  'staff_case_quality_contract',coalesce((SELECT
      prosrc LIKE '%LOW_CONFIDENCE%' AND prosrc LIKE '%UNREADABLE%'
      AND prosrc LIKE '%INVALID_CALIBRATION%' AND prosrc NOT ILIKE '%public_alert%'
    FROM pg_proc WHERE oid=to_regprocedure('public.sentinel_open_test_case_from_observation(uuid)')),false),
  'legacy_invalid_rows',(SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status='INVALID'),
  'valid_test_calibration_mismatch',(SELECT count(*) FROM public.sentinel_observations o
    LEFT JOIN public.sentinel_calibrations c ON c.id=o.calibration_id AND c.station_id=o.station_id AND c.mode='TEST'
    WHERE o.mode='TEST' AND o.quality_status='VALID_TEST'
      AND (o.calibration_version IS NULL OR c.id IS NULL OR c.calibration_version<>o.calibration_version)),
  'invalid_measurements',(SELECT count(*) FROM public.sentinel_observations WHERE mode='TEST' AND quality_status<>'VALID_TEST' AND measured_value IS NOT NULL)
) AS p4_postflight;
