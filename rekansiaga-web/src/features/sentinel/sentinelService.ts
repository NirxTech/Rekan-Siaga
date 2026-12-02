import { supabase } from '../../lib/supabase'

export type SentinelStationRow = {
  station_id: string; station_code: string; station_name: string; region_id: string | null
  device_id: string | null; device_code: string | null; device_state: string | null
  battery_percent: number | null; last_heartbeat_at: string | null; last_observation_at: string | null; health_status: 'ONLINE' | 'STALE' | 'OFFLINE' | 'UNKNOWN'
}
export type SentinelCaseRow = {
  id: string; case_origin: 'DEVICE_TEST' | 'OFFICIAL_SOURCE'; finding_code: string
  summary: string; details: string | null; case_status: 'OPEN' | 'IN_REVIEW' | 'RESOLVED' | 'DISMISSED'
  case_version: number; mode: 'TEST' | 'OFFICIAL'; opened_at: string; updated_at: string
  station_id: string | null; source_id: string | null; observation_id: string | null
}
export type SentinelCaseOpenAuditRow = {
  id: string; case_id: string; observation_id: string; actor_id: string
  event_type: 'OPENED_FROM_OBSERVATION'; occurred_at: string; details: string
}
export type SentinelObservationRow = {
  id: string; station_id: string; device_id: string; event_id: string
  observed_at: string; received_at: string; observation_type: 'WATER_LEVEL' | 'CAMERA_FRAME' | 'SOURCE_STATUS' | 'DEVICE_STATUS'
  measured_value: number | null; unit: 'cm' | 'mm' | 'boolean' | 'status' | null
  quality_status: 'VALID_TEST' | 'LOW_CONFIDENCE' | 'UNREADABLE' | 'INVALID_CALIBRATION' | 'UNKNOWN'
  quality_score: number | null; quality_reason: string | null; calibration_id: string | null
  setup_id: string | null; calibration_version: string | null
  diagnostic_candidate_value: number | null; diagnostic_candidate_unit: 'cm' | 'mm' | null
  source_type: string | null; source_record_id: string | null; source_url: string | null
  source_authority: string | null; source_fetched_at: string | null; evidence_path: string | null; mode: 'TEST'
}
export type SentinelCalibrationRow = {
  id: string; station_id: string; calibration_version: string; configuration: Record<string, unknown>
  mode: 'TEST'; created_at: string; created_by: string | null
}
export type SentinelEvidenceRow = {
  id: string; observation_id: string; storage_path: string; mime_type: 'image/jpeg' | 'image/png'
  byte_size: number; sha256: string; captured_at: string | null; created_at: string; mode: 'TEST'
}

export const sentinelBackendEnabled = import.meta.env.VITE_SENTINEL_BACKEND_ENABLED === 'true'

export async function loadSentinelDashboard() {
  const [stations, observations, calibrations, evidence, cases, checks, reviews, openingAudit] = await Promise.all([
    supabase.rpc('sentinel_station_dashboard'),
    supabase.from('sentinel_observations').select('id,station_id,device_id,event_id,observed_at,received_at,observation_type,measured_value,unit,quality_status,quality_score,quality_reason,calibration_id,setup_id,calibration_version,diagnostic_candidate_value,diagnostic_candidate_unit,source_type,source_record_id,source_url,source_authority,source_fetched_at,evidence_path,mode').order('observed_at', { ascending: false }).limit(50),
    supabase.from('sentinel_calibrations').select('id,station_id,calibration_version,configuration,mode,created_at,created_by').order('created_at', { ascending: false }).limit(100),
    supabase.from('sentinel_evidence_metadata').select('id,observation_id,storage_path,mime_type,byte_size,sha256,captured_at,created_at,mode').order('created_at', { ascending: false }).limit(100),
    supabase.from('sentinel_monitoring_cases').select('id,case_origin,finding_code,summary,details,case_status,case_version,mode,opened_at,updated_at,station_id,source_id,observation_id').order('opened_at', { ascending: false }).limit(100),
    supabase.from('sentinel_source_checks').select('id,source_id,requested_by,dataset,event_id,health_status,source_url,record_count,latest_source_at,fetched_at,checked_at,expires_at,error_code,mode').order('checked_at', { ascending: false }).limit(50),
    supabase.from('sentinel_case_reviews').select('id,case_id,case_version,from_status,to_status,reason,actor_id,correlation_id,reviewed_at').order('reviewed_at', { ascending: false }).limit(200),
    supabase.from('sentinel_case_open_audit').select('id,case_id,observation_id,actor_id,event_type,occurred_at,details').order('occurred_at', { ascending: false }).limit(200),
  ])
  for (const result of [stations, observations, calibrations, evidence, cases, checks, reviews]) if (result.error) throw result.error
  const openingAuditUnavailable = Boolean(openingAudit.error && ['42P01', 'PGRST205'].includes(openingAudit.error.code ?? ''))
  if (openingAudit.error && !openingAuditUnavailable) throw openingAudit.error
  return {
    stations: (stations.data ?? []) as SentinelStationRow[],
    observations: (observations.data ?? []) as SentinelObservationRow[],
    calibrations: (calibrations.data ?? []) as SentinelCalibrationRow[],
    evidence: (evidence.data ?? []) as SentinelEvidenceRow[],
    cases: (cases.data ?? []) as SentinelCaseRow[],
    sourceChecks: checks.data ?? [],
    reviews: reviews.data ?? [],
    openingAudit: (openingAudit.data ?? []) as SentinelCaseOpenAuditRow[],
    openingAuditAvailable: !openingAuditUnavailable,
  }
}

export async function createSentinelEvidenceDownloadUrl(storagePath: string) {
  if (!/^[0-9a-f-]{36}\/[0-9a-f-]{36}\.(jpg|png)$/.test(storagePath)) throw new Error('Evidence path tidak valid.')
  const { data, error } = await supabase.storage.from('sentinel-evidence').createSignedUrl(storagePath, 60)
  if (error) throw error
  return { signedUrl: data.signedUrl, expiresInSeconds: 60 }
}

export async function openSentinelTestCase(observationId: string) {
  const { data, error } = await supabase.rpc('sentinel_open_test_case_from_observation', {
    p_observation_id: observationId,
  })
  if (error) throw error
  return (Array.isArray(data) ? data[0] : null) as {
    case_id: string; case_version: number; duplicate: boolean; finding_code: string; case_status: string
  } | null
}

export async function observeSentinelSource(dataset: 'earthquakes' | 'felt_earthquakes' | 'weather_alerts') {
  const { data: sessionData, error: sessionError } = await supabase.auth.getSession()
  if (sessionError) throw sessionError
  const token = sessionData.session?.access_token
  if (!token) throw new Error('Sesi staf sudah berakhir. Silakan masuk kembali.')
  const { data, error } = await supabase.functions.invoke('sentinel-source-observe', {
    body: { dataset, request_id: crypto.randomUUID() },
    headers: { Authorization: `Bearer ${token}` },
  })
  if (error) throw error
  return data as { source_check_id: string; health_status: string; case_id: string | null; public_alert_eligible: false }
}

export async function reviewSentinelCase(input: { caseId: string; expectedVersion: number; status: 'IN_REVIEW' | 'RESOLVED' | 'DISMISSED'; reason: string }) {
  const { data, error } = await supabase.rpc('sentinel_review_case', {
    p_case_id: input.caseId,
    p_expected_version: input.expectedVersion,
    p_new_status: input.status,
    p_reason: input.reason,
    p_correlation_id: crypto.randomUUID(),
  })
  if (error) throw error
  return data
}

export async function createSentinelStation(input: { code: string; name: string; locationLabel: string }) {
  const { data, error } = await supabase.rpc('sentinel_create_station', {
    p_station_code: input.code,
    p_station_name: input.name,
    p_location_label: input.locationLabel || null,
    p_correlation_id: crypto.randomUUID(),
  })
  if (error) throw error
  return (Array.isArray(data) ? data[0] : null) as { station_id: string; station_code: string } | null
}

export async function registerSentinelDevice(input: { stationId: string; code: string; name: string }) {
  const { data, error } = await supabase.rpc('sentinel_register_device', {
    p_station_id: input.stationId,
    p_device_code: input.code,
    p_device_name: input.name,
    p_correlation_id: crypto.randomUUID(),
  })
  if (error) throw error
  return (Array.isArray(data) ? data[0] : null) as { device_id: string; device_code: string; device_token: string } | null
}

export async function rotateSentinelDeviceToken(deviceId: string) {
  const { data, error } = await supabase.rpc('sentinel_issue_device_token', { p_device_id: deviceId })
  if (error) throw error
  return (Array.isArray(data) ? data[0] : null) as { device_code: string; device_token: string } | null
}
