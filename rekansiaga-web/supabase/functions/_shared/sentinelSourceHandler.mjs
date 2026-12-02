const DATASETS = new Set(['earthquakes', 'felt_earthquakes', 'weather_alerts'])
const SOURCE_HOSTS = new Set(['data.bmkg.go.id', 'www.bmkg.go.id', 'api.bmkg.go.id'])
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i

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

export function sanitizeSourceError(error) {
  const value = error instanceof Error ? error.message : ''
  return /^SOURCE_[A-Z0-9_]{2,64}$/.test(value) ? value : 'SOURCE_UNAVAILABLE'
}

export function normalizeOfficialSourceCheck(dataset, value, checkedAt) {
  if (!DATASETS.has(dataset) || !value || value.dataset !== dataset) throw new Error('SOURCE_CONTRACT_INVALID')
  const sourceUrl = new URL(value.sourceUrl)
  if (sourceUrl.protocol !== 'https:' || !SOURCE_HOSTS.has(sourceUrl.hostname)) throw new Error('SOURCE_CONTRACT_INVALID')
  if (!['fresh', 'stale'].includes(value.freshness) || !Number.isFinite(Date.parse(value.fetchedAt))) throw new Error('SOURCE_CONTRACT_INVALID')
  const records = dataset === 'weather_alerts' ? value.alerts : value.earthquakes
  if (!Array.isArray(records)) throw new Error('SOURCE_CONTRACT_INVALID')
  const timestamps = records.map(item => dataset === 'weather_alerts' ? item?.sourceUpdatedAt : item?.occurredAt)
    .filter(item => typeof item === 'string' && Number.isFinite(Date.parse(item)))
  const latestSourceAt = timestamps.sort().at(-1) ?? null
  const expiries = dataset === 'weather_alerts'
    ? records.map(item => item?.cap?.expires).filter(item => typeof item === 'string' && Number.isFinite(Date.parse(item)))
    : []
  const expiresAt = expiries.sort()[0] ?? null
  return {
    dataset,
    healthStatus: value.freshness === 'fresh' ? 'FRESH' : 'STALE',
    sourceUrl: sourceUrl.href,
    recordCount: records.length,
    latestSourceAt,
    fetchedAt: value.fetchedAt,
    checkedAt,
    expiresAt,
    errorCode: null,
  }
}

function requestError(status, code) {
  return { status, body: { error: { code } } }
}

export function createSentinelSourceHandler({ enabled, allowedOrigins, authorize, readOfficial, recordCheck, openCase, now = () => new Date().toISOString() }) {
  return async request => {
    const origin = request.headers.get('Origin')
    const allowedOrigin = !origin || allowedOrigins.includes(origin)
    const headers = {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-store',
      'x-content-type-options': 'nosniff',
      'referrer-policy': 'no-referrer',
      vary: 'Origin',
      'access-control-allow-methods': 'POST, OPTIONS',
      'access-control-allow-headers': 'authorization, apikey, content-type, x-client-info',
      ...(origin && allowedOrigin ? { 'access-control-allow-origin': origin } : {}),
    }
    const respond = (status, body = null) => new Response(body == null ? null : JSON.stringify(body), { status, headers })
    if (!allowedOrigin) return respond(403, requestError(403, 'ORIGIN_DENIED').body)
    if (request.method === 'OPTIONS') return respond(204)
    if (request.method !== 'POST') return respond(405, requestError(405, 'METHOD_NOT_ALLOWED').body)
    if (!enabled) return respond(503, requestError(503, 'SERVICE_NOT_READY').body)
    if (!request.headers.get('Content-Type')?.toLowerCase().startsWith('application/json')) return respond(415, requestError(415, 'JSON_REQUIRED').body)
    const authorization = request.headers.get('Authorization') ?? ''
    const token = /^Bearer\s+(\S+)$/i.exec(authorization)?.[1]
    if (!token) return respond(401, requestError(401, 'UNAUTHORIZED').body)

    try {
      const raw = await readBounded(request, 4096)
      let payload
      try { payload = JSON.parse(raw) } catch { return respond(400, requestError(400, 'INVALID_INPUT').body) }
      if (!payload || typeof payload !== 'object' || Array.isArray(payload)
          || !DATASETS.has(payload.dataset) || !UUID.test(payload.request_id)) {
        return respond(400, requestError(400, 'INVALID_INPUT').body)
      }
      const actor = await authorize(token)
      if (!actor) return respond(403, requestError(403, 'FORBIDDEN').body)

      const checkedAt = now()
      let sourceCheck
      try {
        const official = await readOfficial(payload.dataset)
        sourceCheck = normalizeOfficialSourceCheck(payload.dataset, official, checkedAt)
      } catch (error) {
        sourceCheck = {
          dataset: payload.dataset,
          healthStatus: 'UNAVAILABLE',
          sourceUrl: null,
          recordCount: null,
          latestSourceAt: null,
          fetchedAt: null,
          checkedAt,
          expiresAt: null,
          errorCode: sanitizeSourceError(error),
        }
      }
      const stored = await recordCheck({ ...sourceCheck, requestId: payload.request_id, actorId: actor.id })
      let openedCase = null
      if (sourceCheck.healthStatus === 'STALE' || sourceCheck.healthStatus === 'UNAVAILABLE') {
        const findingCode = sourceCheck.healthStatus === 'STALE' ? 'SOURCE_STALE' : 'SOURCE_UNAVAILABLE'
        openedCase = await openCase({
          dataset: payload.dataset,
          sourceCheckId: stored.sourceCheckId,
          findingCode,
          summary: `${payload.dataset}: ${findingCode}`,
          details: sourceCheck.errorCode ?? 'Feed resmi melewati freshness saat pemeriksaan.',
          idempotencyKey: `src:${payload.dataset}:${payload.request_id}:${findingCode}`,
        })
      }
      return respond(200, {
        source_check_id: stored.sourceCheckId,
        dataset: sourceCheck.dataset,
        health_status: sourceCheck.healthStatus,
        source_url: sourceCheck.sourceUrl,
        record_count: sourceCheck.recordCount,
        latest_source_at: sourceCheck.latestSourceAt,
        fetched_at: sourceCheck.fetchedAt,
        checked_at: sourceCheck.checkedAt,
        expires_at: sourceCheck.expiresAt,
        error_code: sourceCheck.errorCode,
        mode: 'OFFICIAL',
        visibility: 'INTERNAL',
        case_id: openedCase?.caseId ?? null,
        public_alert_eligible: false,
      })
    } catch (error) {
      if (error instanceof Error && error.message === 'SENTINEL_BODY_TOO_LARGE') return respond(413, requestError(413, 'BODY_TOO_LARGE').body)
      if (error instanceof Error && error.message === 'SENTINEL_BODY_ENCODING_INVALID') return respond(400, requestError(400, 'INVALID_INPUT').body)
      return respond(503, requestError(503, 'SERVICE_UNAVAILABLE').body)
    }
  }
}
