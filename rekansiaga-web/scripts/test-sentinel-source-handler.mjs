import assert from 'node:assert/strict'
import test from 'node:test'
import { createSentinelSourceHandler } from '../supabase/functions/_shared/sentinelSourceHandler.mjs'

const origin = 'http://localhost:5173'
const requestId = 'e18a8bc9-e03c-4b2f-9709-e26e617f0601'
const checkedAt = '2026-11-15T10:00:00.000Z'
const body = (dataset = 'earthquakes') => JSON.stringify({ dataset, request_id: requestId })
const officialQuakes = (freshness = 'fresh') => ({
  dataset: 'earthquakes',
  source: 'BMKG',
  sourceUrl: 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json',
  fetchedAt: '2026-11-15T09:59:00.000Z',
  freshness,
  earthquakes: [{ id: 'official-1', occurredAt: '2026-11-15T09:58:00.000Z' }],
})
function buildHandler(overrides = {}) {
  const saved = { checks: [], cases: [] }
  const handler = createSentinelSourceHandler({
    enabled: true,
    allowedOrigins: [origin],
    authorize: async token => token === 'staff-jwt' ? { id: 'staff-1' } : null,
    readOfficial: async () => officialQuakes(),
    recordCheck: async input => { saved.checks.push(input); return { sourceCheckId: 'source-check-1' } },
    openCase: async input => { saved.cases.push(input); return { caseId: 'case-1' } },
    now: () => checkedAt,
    ...overrides,
  })
  return { handler, saved }
}
function post(payload = body(), { authorization = 'Bearer staff-jwt', requestOrigin = origin, contentType = 'application/json' } = {}) {
  return new Request('https://dev.invalid/sentinel-source-observe', {
    method: 'POST',
    headers: { ...(authorization ? { Authorization: authorization } : {}), ...(requestOrigin ? { Origin: requestOrigin } : {}), 'Content-Type': contentType },
    body: payload,
  })
}

test('fresh official feed is persisted as provenance and does not open a case', async () => {
  const { handler, saved } = buildHandler()
  const response = await handler(post())
  const value = await response.json()
  assert.equal(response.status, 200)
  assert.equal(value.health_status, 'FRESH')
  assert.equal(value.mode, 'OFFICIAL')
  assert.equal(value.visibility, 'INTERNAL')
  assert.equal(value.public_alert_eligible, false)
  assert.equal(value.record_count, 1)
  assert.equal(saved.checks[0].sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json')
  assert.equal(saved.checks[0].actorId, 'staff-1')
  assert.deepEqual(saved.cases, [])
})

test('stale source opens only an internal follow-up case and retains source timestamps', async () => {
  const { handler, saved } = buildHandler({ readOfficial: async () => officialQuakes('stale') })
  const value = await (await handler(post())).json()
  assert.equal(value.health_status, 'STALE')
  assert.equal(saved.checks[0].latestSourceAt, '2026-11-15T09:58:00.000Z')
  assert.equal(saved.cases[0].findingCode, 'SOURCE_STALE')
  assert.equal(saved.cases[0].idempotencyKey, `src:earthquakes:${requestId}:SOURCE_STALE`)
})

test('unavailable official feed records a sanitized code and opens internal case only', async () => {
  const { handler, saved } = buildHandler({ readOfficial: async () => { throw new Error('SOURCE_HTTP_502') } })
  const value = await (await handler(post())).json()
  assert.equal(value.health_status, 'UNAVAILABLE')
  assert.equal(value.error_code, 'SOURCE_HTTP_502')
  assert.equal(value.source_url, null)
  assert.equal(saved.cases[0].findingCode, 'SOURCE_UNAVAILABLE')
  assert.equal(saved.cases[0].details, 'SOURCE_HTTP_502')
  assert.equal(value.public_alert_eligible, false)
})

test('malformed or untrusted official source response fails to UNKNOWN-equivalent unavailable state', async () => {
  const { handler, saved } = buildHandler({ readOfficial: async () => ({ ...officialQuakes(), sourceUrl: 'https://attacker.invalid/feed' }) })
  const value = await (await handler(post())).json()
  assert.equal(value.health_status, 'UNAVAILABLE')
  assert.equal(value.error_code, 'SOURCE_CONTRACT_INVALID')
  assert.equal(saved.cases[0].findingCode, 'SOURCE_UNAVAILABLE')
})

test('authorization, origin, method, body, and feature flag fail closed', async () => {
  const { handler } = buildHandler()
  assert.equal((await handler(post(body(), { authorization: null }))).status, 401)
  assert.equal((await handler(post(body(), { authorization: 'Bearer invalid' }))).status, 403)
  assert.equal((await handler(post(body(), { requestOrigin: 'https://not-allowed.example' }))).status, 403)
  assert.equal((await handler(new Request('https://dev.invalid/', { method: 'GET' }))).status, 405)
  assert.equal((await handler(post(JSON.stringify({ dataset: 'forecast', request_id: requestId })))).status, 400)
  assert.equal((await handler(post('x'.repeat(4097)))).status, 413)
  const disabled = buildHandler({ enabled: false }).handler
  assert.equal((await disabled(post())).status, 503)
})
