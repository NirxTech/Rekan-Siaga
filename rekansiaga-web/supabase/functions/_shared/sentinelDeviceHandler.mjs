const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
const DEVICE_CODE = /^[A-Z0-9][A-Z0-9_-]{2,63}$/
const TOKEN = /^[0-9a-f]{64}$/
const OBSERVATIONS = new Set(['WATER_LEVEL', 'CAMERA_FRAME', 'SOURCE_STATUS', 'DEVICE_STATUS'])
const QUALITY = new Set(['VALID_TEST', 'LOW_CONFIDENCE', 'UNREADABLE', 'INVALID_CALIBRATION', 'UNKNOWN'])
const FINDINGS = new Set(['DEVICE_OFFLINE', 'HEARTBEAT_STALE', 'OBSERVATION_INVALID', 'OBSERVATION_UNKNOWN', 'OTHER_TEST'])

export function classifySentinelRpcFailure(error) {
  if (!error || typeof error !== 'object') return 'rpc_failure'
  const candidate = /** @type {{ code?: unknown; status?: unknown; name?: unknown }} */ (error)
  if (candidate.code === '28000') return 'device_credential_rejected'
  if (candidate.code === '42501') return 'service_role_rejected'
  if (candidate.code === '22023') return 'rpc_payload_rejected'
  if (candidate.code === 'PGRST202') return 'rpc_not_found_or_schema_cache'
  if (typeof candidate.status === 'number' && candidate.status >= 500) return 'supabase_upstream_5xx'
  if (typeof candidate.status === 'number' && candidate.status >= 400) return 'supabase_upstream_4xx'
  if (candidate.name === 'AbortError' || candidate.name === 'TimeoutError') return 'rpc_transport_timeout'
  if (error instanceof Error) return 'rpc_transport_failure'
  return 'rpc_failure'
}

async function readBounded(request, limit) {
  if (!request.body) return ''
  const reader = request.body.getReader()
  const chunks = []
  let size = 0
  try {
    while (true) {
      const { done, value } = await reader.read()
      if (done) break
      size += value.byteLength
      if (size > limit) {
        await reader.cancel()
        throw new Error('SENTINEL_BODY_TOO_LARGE')
      }
      chunks.push(value)
    }
  } finally {
    reader.releaseLock()
  }
  const bytes = new Uint8Array(size)
  let offset = 0
  for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.byteLength }
  try { return new TextDecoder('utf-8', { fatal: true }).decode(bytes) }
  catch { throw new Error('SENTINEL_BODY_ENCODING_INVALID') }
}

function reply(status, errorCode) {
  return new Response(JSON.stringify({ error: { code: errorCode } }), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' },
  })
}

export function createSentinelDeviceHandler({ enabled, ingestHeartbeat, ingestObservation, openCase }) {
  return async request => {
    if (request.method !== 'POST') return reply(405, 'METHOD_NOT_ALLOWED')
    if (!enabled) return reply(503, 'SERVICE_NOT_READY')
    if (!request.headers.get('Content-Type')?.toLowerCase().startsWith('application/json')) return reply(415, 'JSON_REQUIRED')
    try {
      const raw = await readBounded(request, 16_384)
      let payload
      try { payload = JSON.parse(raw) } catch { return reply(400, 'INVALID_INPUT') }
      if (!payload || typeof payload !== 'object' || Array.isArray(payload)
          || !DEVICE_CODE.test(payload.device_code ?? '') || !TOKEN.test(payload.device_token ?? '')
          || !UUID.test(payload.event_id ?? '') || !Number.isFinite(Date.parse(payload.observed_at ?? ''))) {
        return reply(400, 'INVALID_INPUT')
      }
      const base = { p_device_code: payload.device_code, p_device_token: payload.device_token, p_event_id: payload.event_id, p_observed_at: payload.observed_at }
      if (payload.kind === 'heartbeat') {
        if (!['ONLINE', 'DEGRADED', 'OFFLINE'].includes(payload.device_state)
            || (payload.battery_percent != null && (!Number.isInteger(payload.battery_percent) || payload.battery_percent < 0 || payload.battery_percent > 100))
            || (payload.app_version != null && (typeof payload.app_version !== 'string' || payload.app_version.length > 64))
            || (payload.connectivity != null && !['WIFI', 'CELLULAR', 'ETHERNET', 'OFFLINE', 'UNKNOWN'].includes(payload.connectivity))
            || (payload.error_code != null && (typeof payload.error_code !== 'string' || !/^[A-Z][A-Z0-9_]{2,64}$/.test(payload.error_code)))
            || (payload.diagnostics != null && (typeof payload.diagnostics !== 'object' || Array.isArray(payload.diagnostics) || JSON.stringify(payload.diagnostics).length > 2000))) return reply(400, 'INVALID_INPUT')
        const result = await ingestHeartbeat({ ...base, p_device_state: payload.device_state, p_battery_percent: payload.battery_percent ?? null,
          p_app_version: payload.app_version ?? null, p_connectivity: payload.connectivity ?? null,
          p_error_code: payload.error_code ?? null, p_diagnostics: payload.diagnostics ?? {} })
        return new Response(JSON.stringify({ kind: 'heartbeat', mode: 'TEST', visibility: 'INTERNAL', ...result }), { status: 200, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } })
      }
      if (payload.kind === 'observation') {
        const metadata = payload.metadata ?? {}
        const evidence = metadata?.evidence
        if (!OBSERVATIONS.has(payload.observation_type) || !QUALITY.has(payload.quality_status)
            || (payload.measured_value != null && !Number.isFinite(payload.measured_value))
            || (payload.diagnostic_candidate_value != null && !Number.isFinite(payload.diagnostic_candidate_value))
            || (payload.quality_score != null && (!Number.isFinite(payload.quality_score) || payload.quality_score < 0 || payload.quality_score > 1))
            || (payload.quality_reason != null && (typeof payload.quality_reason !== 'string' || payload.quality_reason.length > 1000))
            || (payload.setup_id != null && (typeof payload.setup_id !== 'string' || !/^TEST-[A-Za-z0-9._-]{1,58}$/.test(payload.setup_id)))
            || (payload.calibration_version != null && (typeof payload.calibration_version !== 'string' || !/^TEST-[A-Za-z0-9._-]{1,58}$/.test(payload.calibration_version)))
            || !metadata || typeof metadata !== 'object' || Array.isArray(metadata) || JSON.stringify(metadata).length > 4000
            || (payload.quality_status !== 'VALID_TEST' && (payload.measured_value != null || payload.unit != null))
            || (payload.quality_status === 'VALID_TEST' && (payload.measured_value == null || payload.unit == null || payload.calibration_id == null || payload.calibration_version == null))
            || (payload.diagnostic_candidate_value == null) !== (payload.diagnostic_candidate_unit == null)
            || (payload.unit != null && !['cm', 'mm'].includes(payload.unit))
            || (payload.diagnostic_candidate_unit != null && !['cm', 'mm'].includes(payload.diagnostic_candidate_unit))
            || (payload.evidence_path == null) !== (evidence == null)
            || (evidence != null && (typeof evidence !== 'object' || Array.isArray(evidence)
              || !['image/jpeg', 'image/png'].includes(evidence.mime_type)
              || !Number.isInteger(evidence.byte_size) || evidence.byte_size < 1 || evidence.byte_size > 5_242_880
              || typeof evidence.sha256 !== 'string' || !/^[0-9a-f]{64}$/.test(evidence.sha256)
              || (evidence.captured_at != null && !Number.isFinite(Date.parse(evidence.captured_at)))))) return reply(400, 'INVALID_INPUT')
        const result = await ingestObservation({
          ...base,
          p_observation_type: payload.observation_type,
          p_measured_value: payload.measured_value ?? null,
          p_unit: payload.unit ?? null,
          p_quality_status: payload.quality_status,
          p_quality_score: payload.quality_score ?? null,
          p_quality_reason: payload.quality_reason ?? null,
          p_calibration_id: payload.calibration_id ?? null,
          p_setup_id: payload.setup_id ?? null,
          p_calibration_version: payload.calibration_version ?? null,
          p_diagnostic_candidate_value: payload.diagnostic_candidate_value ?? null,
          p_diagnostic_candidate_unit: payload.diagnostic_candidate_unit ?? null,
          p_source_record_id: payload.source_record_id ?? null,
          p_source_url: payload.source_url ?? null,
          p_source_authority: payload.source_authority ?? null,
          p_source_fetched_at: payload.source_fetched_at ?? null,
          p_evidence_path: payload.evidence_path ?? null,
          p_processing_metadata: metadata,
        })
        return new Response(JSON.stringify({ kind: 'observation', mode: 'TEST', visibility: 'INTERNAL', public_alert_eligible: false, ...result }), { status: 200, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } })
      }
      if (payload.kind === 'case') {
        const observationRequired = ['OBSERVATION_INVALID', 'OBSERVATION_UNKNOWN'].includes(payload.finding_code)
        const validObservation = payload.observation_id == null ? !observationRequired : UUID.test(payload.observation_id)
        if (!validObservation || !FINDINGS.has(payload.finding_code)
            || typeof payload.summary !== 'string' || payload.summary.trim().length < 3 || payload.summary.length > 300
            || (payload.details != null && (typeof payload.details !== 'string' || payload.details.length > 2000))) return reply(400, 'INVALID_INPUT')
        const result = await openCase({
          p_device_code: payload.device_code,
          p_device_token: payload.device_token,
          p_observation_id: payload.observation_id ?? null,
          p_finding_code: payload.finding_code,
          p_summary: payload.summary,
          p_details: payload.details ?? null,
          p_idempotency_key: `device:${payload.device_code}:${payload.event_id}:${payload.finding_code}`,
        })
        return new Response(JSON.stringify({ kind: 'case', mode: 'TEST', visibility: 'INTERNAL', public_alert_eligible: false, ...result }), { status: 200, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } })
      }
      return reply(400, 'INVALID_INPUT')
    } catch (error) {
      if (error instanceof Error && error.message === 'SENTINEL_BODY_TOO_LARGE') return reply(413, 'BODY_TOO_LARGE')
      if (error instanceof Error && error.message === 'SENTINEL_BODY_ENCODING_INVALID') return reply(400, 'INVALID_INPUT')
      return reply(503, 'SERVICE_UNAVAILABLE')
    }
  }
}
