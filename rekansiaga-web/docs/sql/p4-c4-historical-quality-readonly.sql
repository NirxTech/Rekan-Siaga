-- P4-C4 historical quality compatibility check.
-- READ ONLY: bounded aggregate counts only; no observation records or evidence paths are returned.
-- Target only: rekansiaga-dev (uiuiouosblyuqgnvfpeh).

WITH quality_counts AS (
  SELECT quality_status,count(*)::bigint AS row_count
  FROM public.sentinel_observations
  WHERE mode='TEST'
  GROUP BY quality_status
),
valid_test_provenance AS (
  SELECT
    count(*)::bigint AS total_valid_test,
    count(*) FILTER (WHERE
      o.measured_value IS NOT NULL AND o.unit IN ('cm','mm')
      AND c.id IS NOT NULL AND c.mode='TEST'
      AND c.station_id=o.station_id
      AND c.calibration_version ~ '^TEST-[A-Za-z0-9._-]{1,58}$'
    )::bigint AS verifiable_calibration,
    count(*) FILTER (WHERE NOT (
      o.measured_value IS NOT NULL AND o.unit IN ('cm','mm')
      AND c.id IS NOT NULL AND c.mode='TEST'
      AND c.station_id=o.station_id
      AND c.calibration_version ~ '^TEST-[A-Za-z0-9._-]{1,58}$'
    ))::bigint AS unverifiable_calibration
  FROM public.sentinel_observations o
  LEFT JOIN public.sentinel_calibrations c ON c.id=o.calibration_id
  WHERE o.mode='TEST' AND o.quality_status='VALID_TEST'
)
SELECT jsonb_build_object(
  'report','REKANSIAGA_P4_C4_HISTORICAL_QUALITY_READONLY',
  'project_ref_expected','uiuiouosblyuqgnvfpeh',
  'checked_at',statement_timestamp(),
  'quality_distribution',coalesce((SELECT jsonb_object_agg(quality_status,row_count ORDER BY quality_status)
    FROM quality_counts),'{}'::jsonb),
  'legacy_invalid_rows',coalesce((SELECT row_count FROM quality_counts WHERE quality_status='INVALID'),0),
  'historical_valid_test_rows',(SELECT total_valid_test FROM valid_test_provenance),
  'historical_valid_test_verifiable_calibration',(SELECT verifiable_calibration FROM valid_test_provenance),
  'historical_valid_test_unverifiable_calibration',(SELECT unverifiable_calibration FROM valid_test_provenance),
  'rejected_rows_with_accepted_measurement',(SELECT count(*) FROM public.sentinel_observations
    WHERE mode='TEST' AND quality_status<>'VALID_TEST' AND (measured_value IS NOT NULL OR unit IS NOT NULL)),
  'migration_zero_history_path',jsonb_build_object(
    'requires_legacy_invalid_zero',coalesce((SELECT row_count FROM quality_counts WHERE quality_status='INVALID'),0)=0,
    'requires_historical_valid_test_zero',(SELECT total_valid_test=0 FROM valid_test_provenance)
  )
) AS p4_c4_historical_quality;
