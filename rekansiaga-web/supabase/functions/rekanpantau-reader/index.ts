import { buildRekanPantauSnapshot, validateWatchedAreas, type CanonicalRegion } from '../_shared/rekanpantauReader.mjs'

const runtime = (globalThis as unknown as { Deno: { env: { get: (key: string) => string | undefined }; serve: (handler: (request: Request) => Promise<Response>) => void } }).Deno
const headers = {
  'content-type': 'application/json; charset=utf-8',
  'cache-control': 'no-store',
  'x-content-type-options': 'nosniff',
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'POST, OPTIONS',
  'access-control-allow-headers': 'authorization, apikey, x-client-info, content-type',
}
const respond = (status: number, body: unknown, extraHeaders: Record<string, string> = {}) => new Response(JSON.stringify(body), { status, headers: { ...headers, ...extraHeaders } })
const MAX_BODY_BYTES = 16_384
const MAX_IN_FLIGHT_SNAPSHOTS = 12
const columns = 'id,parent_id,code,name,region_type'
const responseCache = new Map<string, { expiresAt: number; value: Record<string, unknown> }>()
const inFlight = new Map<string, Promise<Record<string, unknown>>>()
let activeSnapshots = 0

async function readLimitedBody(request: Request) {
  const reader = request.body?.getReader()
  if (!reader) return ''
  const chunks: Uint8Array[] = []
  let size = 0
  while (true) {
    const { done, value } = await reader.read()
    if (done) break
    size += value.byteLength
    if (size > MAX_BODY_BYTES) { await reader.cancel(); throw new Error('BODY_TOO_LARGE') }
    chunks.push(value)
  }
  const bytes = new Uint8Array(size)
  let offset = 0
  for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.byteLength }
  try { return new TextDecoder('utf-8', { fatal: true }).decode(bytes) }
  catch { throw new Error('INVALID_UTF8') }
}

async function publicJson(url: URL, anonKey: string, body?: unknown): Promise<unknown> {
  const response = await fetch(url, {
    method: body ? 'POST' : 'GET',
    headers: { apikey: anonKey, ...(body ? { 'content-type': 'application/json' } : {}) },
    ...(body ? { body: JSON.stringify(body) } : {}),
    signal: AbortSignal.timeout(8_000),
  })
  if (!response.ok) throw new Error(`PUBLIC_READ_${response.status}`)
  return response.json()
}

function createDependencies(projectUrl: string, anonKey: string) {
  const root = projectUrl.replace(/\/$/, '')
  return {
    async getRegionPath(regionId: string): Promise<CanonicalRegion[]> {
      const byId = new URL(`${root}/rest/v1/regions`)
      byId.searchParams.set('select', columns)
      byId.searchParams.set('id', `eq.${regionId}`)
      byId.searchParams.set('limit', '1')
      const leafRows = await publicJson(byId, anonKey) as CanonicalRegion[]
      if (!Array.isArray(leafRows) || leafRows.length !== 1) throw new Error('REGION_NOT_FOUND')
      const leaf = leafRows[0]
      const codes = leaf.code.split('.').map((_part, index, parts) => parts.slice(0, index + 1).join('.'))
      if (codes[0] !== '13' || codes.length > 4) throw new Error('REGION_OUTSIDE_PILOT')
      const byCode = new URL(`${root}/rest/v1/regions`)
      byCode.searchParams.set('select', columns)
      byCode.searchParams.set('code', `in.(${codes.join(',')})`)
      const rows = await publicJson(byCode, anonKey) as CanonicalRegion[]
      if (!Array.isArray(rows)) throw new Error('REGION_PATH_INVALID')
      const path = codes.map(code => rows.find(row => row.code === code))
      if (path.some(row => !row)) throw new Error('REGION_PATH_INVALID')
      const canonical = path as CanonicalRegion[]
      if (canonical.at(-1)?.id !== regionId) throw new Error('REGION_ID_MISMATCH')
      return canonical
    },
    async getBmkg(dataset: 'earthquakes' | 'weather_alerts' | 'forecast', value?: string): Promise<Record<string, unknown>> {
      const url = new URL(`${root}/functions/v1/bmkg-official-data`)
      url.searchParams.set('dataset', dataset)
      if (dataset === 'forecast' && value) url.searchParams.set('adm4', value)
      const response = await fetch(url, { headers: { apikey: anonKey }, signal: AbortSignal.timeout(12_000) })
      if (!response.ok) throw new Error(`BMKG_READER_${response.status}`)
      return await response.json() as Record<string, unknown>
    },
    async getPublicEvents(regionCode: string): Promise<Record<string, unknown>> {
      return await publicJson(new URL(`${root}/rest/v1/rpc/public_event_feed_v1`), anonKey, {
        p_region_code: regionCode,
        p_kind: '', p_status: '', p_search: '', p_sort: 'updated', p_page: 1, p_page_size: 5,
      }) as Record<string, unknown>
    },
  }
}

async function handler(request: Request): Promise<Response> {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers })
  if (request.method !== 'POST') return respond(405, { error: 'METHOD_NOT_ALLOWED' })
  const length = Number(request.headers.get('content-length') ?? 0)
  if (length > MAX_BODY_BYTES) return respond(413, { error: 'BODY_TOO_LARGE' })
  let cacheKey: string | null = null
  try {
    const raw = await readLimitedBody(request)
    let input: unknown
    try { input = JSON.parse(raw) as unknown }
    catch { return respond(400, { error: 'INVALID_JSON' }) }
    validateWatchedAreas(input)
    const projectUrl = runtime.env.get('SUPABASE_URL')
    const anonKey = runtime.env.get('SUPABASE_ANON_KEY')
    if (!projectUrl || !anonKey) return respond(503, { error: 'READER_CONFIGURATION_UNAVAILABLE' })
    const areas = (input as { areas: { id: string; region_id: string; region_code: string }[] }).areas
    cacheKey = JSON.stringify(areas.map(area => [area.id, area.region_id, area.region_code]))
    const cached = responseCache.get(cacheKey)
    if (cached && cached.expiresAt > Date.now()) return respond(200, cached.value)
    const pending = inFlight.get(cacheKey)
    if (pending) return respond(200, await pending)
    if (activeSnapshots >= MAX_IN_FLIGHT_SNAPSHOTS) {
      return respond(503, { error: 'READER_BUSY' }, { 'retry-after': '5' })
    }
    activeSnapshots++
    const snapshotPromise = buildRekanPantauSnapshot(input, createDependencies(projectUrl, anonKey))
    inFlight.set(cacheKey, snapshotPromise)
    let snapshot: Record<string, unknown>
    try { snapshot = await snapshotPromise }
    finally { activeSnapshots--; inFlight.delete(cacheKey) }
    if (responseCache.size >= 100) responseCache.delete(responseCache.keys().next().value!)
    responseCache.set(cacheKey, { value: snapshot, expiresAt: Date.now() + 30_000 })
    return respond(200, snapshot)
  } catch (error) {
    // Do not cache failed snapshots or expose upstream exception text.
    if (cacheKey) inFlight.delete(cacheKey)
    const code = error instanceof Error ? error.message : 'READER_UNAVAILABLE'
    if (code.startsWith('INVALID_')) return respond(400, { error: code })
    if (code === 'BODY_TOO_LARGE') return respond(413, { error: code })
    return respond(503, { error: 'READER_SOURCE_UNAVAILABLE' })
  }
}

runtime.serve(handler)
