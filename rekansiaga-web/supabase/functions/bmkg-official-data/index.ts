import { parseCapAlert, parseCapReferences, parseNowcastRss, parseOfficialPayload, type AlertFeedResult, type CapResult, type EarthquakeResult, type ForecastResult } from '../_shared/bmkgRuntime.mjs'

type Dataset = 'forecast' | 'earthquakes' | 'felt_earthquakes' | 'weather_alerts' | 'cap_alert'
type Cached<T> = { value: T; fetchedAt: number; expiresAt: number }
const runtime = (globalThis as unknown as { Deno: { env: { get: (key: string) => string | undefined }; serve: (handler: (request: Request) => Promise<Response>) => void } }).Deno
const cors = { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'public, max-age=30, s-maxage=60, stale-while-revalidate=30', 'x-content-type-options': 'nosniff', 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET, OPTIONS', 'access-control-allow-headers': 'authorization, apikey, x-client-info' }
const respond = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { ...cors, 'cache-control': 'no-store' } })
const caches = new Map<string, Cached<unknown>>()
const inflight = new Map<string, Promise<unknown>>()
const requests = new Map<string, number[]>()
const upstreamRequests = new Map<string, number[]>()
const now = () => Date.now()
const sourceUrl = {
  forecast: 'https://api.bmkg.go.id/publik/prakiraan-cuaca',
  earthquakes: 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json',
  felt_earthquakes: 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json',
  weather_alerts: 'https://www.bmkg.go.id/alerts/nowcast/id',
} as const
const ttl = { forecast: 3 * 60 * 60_000, earthquakes: 60_000, felt_earthquakes: 60_000, weather_alerts: 60_000, cap_alert: 60_000 } satisfies Record<Dataset, number>
const staleFor = { forecast: 24 * 60 * 60_000, earthquakes: 15 * 60_000, felt_earthquakes: 15 * 60_000, weather_alerts: 15 * 60_000, cap_alert: 15 * 60_000 } satisfies Record<Dataset, number>
const maxCapDetails = 25

function limited(key: string, limit: number, durationMs: number, records: Map<string, number[]>) {
  const cutoff = now() - durationMs
  const fresh = (records.get(key) ?? []).filter(timestamp => timestamp > cutoff)
  if (fresh.length >= limit) return false
  fresh.push(now())
  records.set(key, fresh)
  return true
}
async function readResponse(response: Response, maxBytes = 2 * 1024 * 1024) {
  if (!response.ok) throw new Error(response.status === 429 ? 'SOURCE_RATE_LIMITED' : `SOURCE_HTTP_${response.status}`)
  const length = Number(response.headers.get('content-length') ?? 0)
  if (length > maxBytes) throw new Error('SOURCE_TOO_LARGE')
  const reader = response.body?.getReader()
  if (!reader) throw new Error('SOURCE_EMPTY')
  const chunks: Uint8Array[] = []
  let size = 0
  while (true) {
    const { done, value } = await reader.read()
    if (done) break
    size += value.length
    if (size > maxBytes) { await reader.cancel(); throw new Error('SOURCE_TOO_LARGE') }
    chunks.push(value)
  }
  const bytes = new Uint8Array(size)
  let offset = 0
  for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.length }
  return new TextDecoder('utf-8', { fatal: true }).decode(bytes)
}
async function upstream(url: string, format: 'json' | 'xml') {
  const parsed = new URL(url)
  if (parsed.protocol !== 'https:' || !['api.bmkg.go.id', 'data.bmkg.go.id', 'www.bmkg.go.id'].includes(parsed.hostname)) throw new Error('SOURCE_URL_BLOCKED')
  for (let attempt = 0; attempt < 2; attempt++) {
    if (!limited('all', 40, 60_000, upstreamRequests)) throw new Error('SOURCE_BUDGET_EXHAUSTED')
    try {
      const response = await fetch(url, { headers: { accept: format === 'json' ? 'application/json' : 'application/xml, text/xml' }, signal: AbortSignal.timeout(8_000), redirect: 'error' })
      if (attempt === 0 && (response.status === 429 || response.status >= 500 && response.status <= 599)) {
        const retryAfter = response.headers.get('retry-after')
        const seconds = retryAfter === null ? null : Number(retryAfter)
        const delay = Number.isFinite(seconds) && seconds !== null ? seconds * 1000 : 250 + Math.random() * 250
        if (delay >= 0 && delay <= 2_000) { await new Promise(resolve => setTimeout(resolve, delay)); continue }
      }
      const body = await readResponse(response)
      if (format === 'xml') return body
      try { return JSON.parse(body) as unknown } catch { throw new Error('SOURCE_INVALID_JSON') }
    } catch (error) {
      if (attempt === 0 && error instanceof Error && (error.name === 'TimeoutError' || error.name === 'AbortError' || error instanceof TypeError)) {
        await new Promise(resolve => setTimeout(resolve, 250 + Math.random() * 250))
        continue
      }
      throw error
    }
  }
  throw new Error('SOURCE_UNAVAILABLE')
}
async function cached<T>(key: string, dataset: Dataset, load: () => Promise<T>): Promise<{ value: T; freshness: 'fresh' | 'stale'; fetchedAt: string }> {
  const existing = caches.get(key) as Cached<T> | undefined
  if (existing && existing.expiresAt > now()) return { value: existing.value, freshness: 'fresh', fetchedAt: new Date(existing.fetchedAt).toISOString() }
  try {
    let pending = inflight.get(key) as Promise<T> | undefined
    if (!pending) {
      pending = load()
      inflight.set(key, pending)
    }
    const value = await pending
    const timestamp = now()
    caches.set(key, { value, fetchedAt: timestamp, expiresAt: timestamp + ttl[dataset] })
    return { value, freshness: 'fresh', fetchedAt: new Date(timestamp).toISOString() }
  } catch (error) {
    if (existing && now() - existing.fetchedAt <= staleFor[dataset]) return { value: existing.value, freshness: 'stale', fetchedAt: new Date(existing.fetchedAt).toISOString() }
    throw error
  } finally {
    inflight.delete(key)
  }
}
async function getForecast(adm4: string) {
  const query = new URLSearchParams({ adm4 })
  return cached<ForecastResult>(`forecast:${adm4}`, 'forecast', async () => {
    const payload = await upstream(`${sourceUrl.forecast}?${query}`, 'json')
    return parseOfficialPayload('forecast', payload, new Date().toISOString()) as ForecastResult
  })
}
async function getEarthquakes(dataset: 'earthquakes' | 'felt_earthquakes') {
  return cached<EarthquakeResult>(dataset, dataset, async () => {
    const payload = await upstream(sourceUrl[dataset], 'json')
    return parseOfficialPayload(dataset, payload, new Date().toISOString()) as EarthquakeResult
  })
}
async function getAlerts() {
  return cached<AlertFeedResult>('weather_alerts', 'weather_alerts', async () => {
    const feed = parseNowcastRss(await upstream(sourceUrl.weather_alerts, 'xml') as string, new Date().toISOString())
    const candidates = feed.alerts.slice(0, maxCapDetails)
    const checked = await Promise.all(candidates.map(async item => {
      try {
        const cap = await cached<CapResult>(`cap:${item.id}`, 'cap_alert', async () => ({ ...parseCapAlert(await upstream(item.detailUrl, 'xml') as string, new Date().toISOString()), sourceUrl: item.detailUrl }))
        return cap.freshness === 'fresh' ? { ...item, cap: { ...cap.value, freshness: cap.freshness, fetchedAt: cap.fetchedAt } } : null
      } catch { return null }
    }))
    const verified = checked.filter((item): item is NonNullable<typeof item> => item !== null)
    const official = verified.filter(item => !item.cap.test && item.cap.status === 'Actual' && item.cap.scope === 'Public')
    const superseded = new Set<string>()
    for (const item of official) {
      if (item.cap.messageType !== 'Update' && item.cap.messageType !== 'Cancel') continue
      for (const reference of parseCapReferences(item.cap.references)) {
        if (Date.parse(reference.sent) < Date.parse(item.cap.sent)) superseded.add(`${reference.sender}\u0000${reference.id}\u0000${reference.sent}`)
      }
    }
    const latest = new Map<string, (typeof official)[number]>()
    for (const item of official) {
      const key = `${item.cap.sender}\u0000${item.cap.id}`
      const previous = latest.get(key)
      if (!previous || Date.parse(previous.cap.sent) < Date.parse(item.cap.sent)) latest.set(key, item)
    }
    const alerts = [...latest.values()].filter(item => {
      const state = item.cap
      const activeLifecycle = state.lifecycle === 'active' || state.lifecycle === 'scheduled' && !!state.effective && Date.parse(state.effective) > now()
      return state.messageType !== 'Cancel' && activeLifecycle && Date.parse(state.expires) > now() && !superseded.has(`${state.sender}\u0000${state.id}\u0000${state.sent}`)
    }).sort((a, b) => Date.parse(b.cap.sent) - Date.parse(a.cap.sent))
    return { ...feed, alerts, listedCount: feed.alerts.length, omittedCount: feed.alerts.length - verified.length }
  })
}
async function getCapAlert(detailUrl: string) {
  const feed = await getAlerts()
  if (feed.freshness !== 'fresh') throw new Error('STALE_ALERT_FEED')
  const selected = feed.value.alerts.find(alert => alert.detailUrl === detailUrl)
  if (!selected) throw new Error('ALERT_NOT_IN_CURRENT_BMKG_FEED')
  return cached<CapResult>(`cap:${selected.id}`, 'cap_alert', async () => ({ ...parseCapAlert(await upstream(selected.detailUrl, 'xml') as string, new Date().toISOString()), sourceUrl: selected.detailUrl }))
}

runtime.serve(async request => {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors })
  if (request.method !== 'GET') return respond(405, { error: 'METHOD_NOT_ALLOWED' })
  const ip = request.headers.get('cf-connecting-ip') ?? 'anonymous'
  if (!limited(ip, 30, 60_000, requests)) return respond(429, { error: 'CLIENT_RATE_LIMITED', retryAfterSeconds: 60 })
  try {
    const query = new URL(request.url).searchParams
    const value = { dataset: query.get('dataset'), adm4: query.get('adm4'), detailUrl: query.get('detailUrl') }
    if (!['forecast', 'earthquakes', 'felt_earthquakes', 'weather_alerts', 'cap_alert'].includes(String(value.dataset))) return respond(400, { error: 'INVALID_REQUEST' })
    const dataset = value.dataset as Dataset
    let result: Awaited<ReturnType<typeof getForecast>> | Awaited<ReturnType<typeof getEarthquakes>> | Awaited<ReturnType<typeof getAlerts>> | Awaited<ReturnType<typeof getCapAlert>>
    if (dataset === 'forecast') {
      if (typeof value.adm4 !== 'string' || !/^\d{2}\.\d{2}\.\d{2}\.\d{4}$/.test(value.adm4)) return respond(400, { error: 'INVALID_ADM4' })
      result = await getForecast(value.adm4)
      if (result.value.location.adm4 !== value.adm4) return respond(502, { error: 'SOURCE_REGION_MISMATCH' })
    } else if (dataset === 'earthquakes' || dataset === 'felt_earthquakes') result = await getEarthquakes(dataset)
    else if (dataset === 'weather_alerts') result = await getAlerts()
    else {
      if (typeof value.detailUrl !== 'string' || value.detailUrl.length > 500 || !/^https:\/\/www\.bmkg\.go\.id\/alerts\/nowcast\/id\/[A-Za-z0-9_-]+_alert\.xml$/.test(value.detailUrl)) return respond(400, { error: 'INVALID_ALERT_REFERENCE' })
      result = await getCapAlert(value.detailUrl)
    }
    const responseData = dataset === 'weather_alerts'
      ? result.freshness === 'stale'
        ? { ...(result.value as AlertFeedResult), alerts: [] }
        : { ...(result.value as AlertFeedResult), alerts: (result.value as AlertFeedResult).alerts.filter(item => Date.parse(item.cap.expires) > now()).map(item => ({ ...item, cap: { ...item.cap, lifecycle: item.cap.effective && Date.parse(item.cap.effective) > now() ? 'scheduled' as const : 'active' as const } })) }
      : result.value
    return new Response(JSON.stringify({ ...responseData, freshness: result.freshness, fetchedAt: result.fetchedAt }), { status: 200, headers: { ...cors, 'cache-control': result.freshness === 'fresh' ? cors['cache-control'] : 'no-store' } })
  } catch (error) {
    const code = error instanceof Error ? error.message : 'SOURCE_UNAVAILABLE'
    const status = code === 'SOURCE_RATE_LIMITED' || code === 'SOURCE_BUDGET_EXHAUSTED' ? 503 : code === 'ALERT_NOT_IN_CURRENT_BMKG_FEED' ? 404 : 502
    return respond(status, { error: code, freshness: 'unavailable', source: 'BMKG' })
  }
})
