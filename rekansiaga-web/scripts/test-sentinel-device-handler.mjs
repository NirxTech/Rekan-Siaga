import assert from 'node:assert/strict'
import test from 'node:test'
import { classifySentinelRpcFailure, createSentinelDeviceHandler } from '../supabase/functions/_shared/sentinelDeviceHandler.mjs'

const base = { device_code: 'DV-TEST-01', device_token: 'a'.repeat(64), event_id: 'd472403c-1001-4000-8000-81b1d615d628', observed_at: '2026-11-15T10:00:00.000Z' }
function setup(overrides = {}) {
  const calls = []
  const handler = createSentinelDeviceHandler({
    enabled: true,
    ingestHeartbeat: async value => { calls.push(['heartbeat', value]); return { heartbeat_id: 'hb-1', duplicate: false } },
    ingestObservation: async value => { calls.push(['observation', value]); return { observation_id: 'obs-1', duplicate: false } },
    openCase: async value => { calls.push(['case', value]); return { case_id: 'case-1', duplicate: false } },
    ...overrides,
  })
  return { handler, calls }
}
const post = payload => new Request('https://dev.invalid/sentinel-device-ingest', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: typeof payload === 'string' ? payload : JSON.stringify(payload) })

test('RPC diagnostic categories are allow-listed and never include raw errors', () => {
  assert.equal(classifySentinelRpcFailure({ code: '28000', message: 'secret token text' }), 'device_credential_rejected')
  assert.equal(classifySentinelRpcFailure({ code: '42501', details: 'private details' }), 'service_role_rejected')
  assert.equal(classifySentinelRpcFailure({ code: '22023' }), 'rpc_payload_rejected')
  assert.equal(classifySentinelRpcFailure({ code: 'PGRST202' }), 'rpc_not_found_or_schema_cache')
  assert.equal(classifySentinelRpcFailure({ status: 503 }), 'supabase_upstream_5xx')
  assert.equal(classifySentinelRpcFailure(new Error('must not leak')), 'rpc_transport_failure')
  assert.equal(classifySentinelRpcFailure(new DOMException('timeout', 'TimeoutError')), 'rpc_transport_timeout')
})

test('heartbeat payload goes only through service RPC with TEST/internal response', async () => {
  const { handler, calls } = setup()
  const response = await handler(post({ ...base, kind: 'heartbeat', device_state: 'ONLINE', battery_percent: 85, app_version: 'poc-test', connectivity: 'WIFI', diagnostics: { buffered_events: 0 } }))
  const body = await response.json()
  assert.equal(response.status, 200)
  assert.equal(body.mode, 'TEST'); assert.equal(body.visibility, 'INTERNAL')
  assert.deepEqual(calls[0], ['heartbeat', { p_device_code: base.device_code, p_device_token: base.device_token, p_event_id: base.event_id, p_observed_at: base.observed_at, p_device_state: 'ONLINE', p_battery_percent: 85, p_app_version: 'poc-test', p_connectivity: 'WIFI', p_error_code: null, p_diagnostics: { buffered_events: 0 } }])
})

test('VALID_TEST observation requires calibration and cannot become public eligible', async () => {
  const { handler, calls } = setup()
  const response = await handler(post({ ...base, kind: 'observation', observation_type: 'WATER_LEVEL', measured_value: 42.5, unit: 'cm', quality_status: 'VALID_TEST', quality_score: 0.9, calibration_id: 'e9c6da60-244e-4c6e-a2ef-9747781d153a', calibration_version: 'TEST-CAL-1', setup_id: 'TEST-SETUP-1', metadata: { algorithm_version: 'P3-R5.0' } }))
  const body = await response.json()
  assert.equal(response.status, 200); assert.equal(body.mode, 'TEST'); assert.equal(body.public_alert_eligible, false)
  assert.equal(calls[0][1].p_quality_status, 'VALID_TEST')
  assert.equal(calls[0][1].p_calibration_version, 'TEST-CAL-1')
})

test('P3 rejected qualities can retain only a separate diagnostic candidate', async () => {
  for (const quality_status of ['LOW_CONFIDENCE', 'UNREADABLE', 'INVALID_CALIBRATION']) {
    const { handler, calls } = setup()
    const response = await handler(post({ ...base, kind: 'observation', observation_type: 'WATER_LEVEL',
      quality_status, measured_value: null, unit: null, diagnostic_candidate_value: 4.25,
      diagnostic_candidate_unit: 'cm', calibration_version: 'TEST-CAL-1', setup_id: 'TEST-SETUP-1',
      quality_reason: quality_status, metadata: { fixture: 'SIMULATED_TEST' } }))
    assert.equal(response.status, 200)
    assert.equal(calls[0][1].p_measured_value, null)
    assert.equal(calls[0][1].p_diagnostic_candidate_value, 4.25)
  }
})

test('nonvalid quality with accepted measurement and uncalibrated VALID_TEST fail closed', async () => {
  const { handler, calls } = setup()
  const rejected = await handler(post({ ...base, kind: 'observation', observation_type: 'WATER_LEVEL',
    quality_status: 'LOW_CONFIDENCE', measured_value: 4.25, unit: 'cm' }))
  assert.equal(rejected.status, 400)
  const uncalibrated = await handler(post({ ...base, kind: 'observation', observation_type: 'WATER_LEVEL',
    quality_status: 'VALID_TEST', measured_value: 4.25, unit: 'cm' }))
  assert.equal(uncalibrated.status, 400)
  assert.equal(calls.length, 0)
})

test('private evidence requires bounded integrity metadata and canonical path', async () => {
  const { handler, calls } = setup()
  const evidence_path = 'e9c6da60-244e-4c6e-a2ef-9747781d153a/aa7204de-5cc8-4b48-9ae5-96ca594b2478.jpg'
  const response = await handler(post({ ...base, kind: 'observation', observation_type: 'CAMERA_FRAME',
    quality_status: 'UNKNOWN', evidence_path, metadata: { evidence: {
      mime_type: 'image/jpeg', byte_size: 1024, sha256: 'b'.repeat(64), captured_at: base.observed_at,
    } } }))
  assert.equal(response.status, 200)
  assert.equal(calls[0][1].p_evidence_path, evidence_path)
  const missingMetadata = await handler(post({ ...base, kind: 'observation', observation_type: 'CAMERA_FRAME',
    quality_status: 'UNKNOWN', evidence_path }))
  assert.equal(missingMetadata.status, 400)
  const oversized = await handler(post({ ...base, kind: 'observation', observation_type: 'CAMERA_FRAME',
    quality_status: 'UNKNOWN', evidence_path, metadata: { evidence: {
      mime_type: 'image/jpeg', byte_size: 5_242_881, sha256: 'b'.repeat(64),
    } } }))
  assert.equal(oversized.status, 400)
})

test('device cases accept only TEST findings and stable idempotency key', async () => {
  const { handler, calls } = setup()
  const response = await handler(post({ ...base, kind: 'case', observation_id: 'e9c6da60-244e-4c6e-a2ef-9747781d153a', finding_code: 'OBSERVATION_INVALID', summary: 'Frame buram', details: 'Uji kamera' }))
  assert.equal(response.status, 200)
  assert.deepEqual(calls[0][1], {
    p_device_code: base.device_code,
    p_device_token: base.device_token,
    p_observation_id: 'e9c6da60-244e-4c6e-a2ef-9747781d153a',
    p_finding_code: 'OBSERVATION_INVALID',
    p_summary: 'Frame buram',
    p_details: 'Uji kamera',
    p_idempotency_key: `device:${base.device_code}:${base.event_id}:OBSERVATION_INVALID`,
  })
  assert.equal('p_event_id' in calls[0][1], false)
  assert.equal('p_observed_at' in calls[0][1], false)
  const denied = await handler(post({ ...base, kind: 'case', observation_id: 'e9c6da60-244e-4c6e-a2ef-9747781d153a', finding_code: 'SOURCE_STALE', summary: 'Tidak boleh membuka alert sumber dari perangkat' }))
  assert.equal(denied.status, 400)
  const offline = await handler(post({ ...base, event_id: 'd472403c-1001-4000-8000-81b1d615d629', kind: 'case', finding_code: 'DEVICE_OFFLINE', summary: 'Perangkat melaporkan offline' }))
  assert.equal(offline.status, 200)
  assert.equal(calls[1][1].p_observation_id, null)
})

test('oversized, invalid credentials, malformed payloads and disabled feature fail closed', async () => {
  const { handler, calls } = setup()
  assert.equal((await handler(post('x'.repeat(16_385)))).status, 413)
  assert.equal((await handler(post({ ...base, device_token: 'wrong', kind: 'heartbeat', device_state: 'ONLINE' }))).status, 400)
  assert.equal((await handler(post('{'))).status, 400)
  assert.equal((await handler(new Request('https://dev.invalid/', { method: 'GET' }))).status, 405)
  assert.equal(calls.length, 0)
  assert.equal((await setup({ enabled: false }).handler(post({ ...base, kind: 'heartbeat', device_state: 'ONLINE' }))).status, 503)
})
