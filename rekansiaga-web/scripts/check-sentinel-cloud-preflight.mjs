// Sentinel P4-C1: exact-project, GET/HEAD/OPTIONS-only Cloud probe.
import { mkdirSync, writeFileSync } from 'node:fs'
import { loadEnv } from 'vite'

const PROJECT_REF = 'uiuiouosblyuqgnvfpeh'
const env = loadEnv('development', process.cwd(), 'VITE_')
const base = env.VITE_SUPABASE_URL?.replace(/\/$/, '')
const key = env.VITE_SUPABASE_PUBLISHABLE_KEY
if (base !== `https://${PROJECT_REF}.supabase.co` || !/^sb_publishable_[A-Za-z0-9_-]+$/.test(key ?? '')) {
  throw new Error('Exact rekansiaga-dev URL and publishable key are required; values suppressed.')
}

const report = {
  kind: 'P4-C1 Sentinel Cloud read-only preflight', projectRef: PROJECT_REF,
  checkedAt: new Date().toISOString(), allowedMethods: ['GET', 'HEAD', 'OPTIONS'],
  remoteWrites: 0, identity: {}, openApi: {}, anonymousReads: [], storage: {}, edge: {},
}
const request = async (path, method = 'GET', headers = {}) => {
  if (!report.allowedMethods.includes(method)) throw new Error(`Blocked non-read method: ${method}`)
  const response = await fetch(base + path, {
    method, headers: { apikey: key, ...headers },
    redirect: 'error', cache: 'no-store', signal: AbortSignal.timeout(15_000),
  })
  const observedRef = response.headers.get('sb-project-ref') ?? response.headers.get('x-supabase-project-ref')
  if (observedRef && observedRef !== PROJECT_REF) throw new Error('Cloud project identity mismatch; stopped.')
  return { response, observedRef }
}
const safeError = async response => {
  if (response.ok) return null
  const payload = await response.clone().json().catch(() => null)
  const value = payload && typeof payload === 'object' ? payload : {}
  return { code: typeof value.code === 'string' ? value.code : null,
    message: typeof value.message === 'string' ? value.message.slice(0, 120) : null }
}

const auth = await request('/auth/v1/settings')
report.identity = {
  host: new URL(auth.response.url).hostname, authStatus: auth.response.status,
  observedProjectRef: auth.observedRef, expectedProjectRef: PROJECT_REF,
}
await auth.response.body?.cancel()

const schemaResponse = await request('/rest/v1/', 'GET', { Accept: 'application/openapi+json' })
const schemaError = await safeError(schemaResponse.response)
const schema = await schemaResponse.response.json().catch(() => null)
const paths = schema && typeof schema === 'object' && schema.paths && typeof schema.paths === 'object' ? schema.paths : {}
const definitions = schema && typeof schema === 'object' && schema.definitions && typeof schema.definitions === 'object' ? schema.definitions : {}
const wantedTables = [
  'sentinel_station_registry','sentinel_device_registry','sentinel_device_heartbeats','sentinel_calibrations',
  'sentinel_observations','sentinel_monitoring_cases','sentinel_case_reviews','sentinel_registry_audit',
  'sentinel_case_open_audit','sentinel_evidence_metadata',
]
const wantedRpcs = [
  'sentinel_station_dashboard','sentinel_ingest_heartbeat','sentinel_ingest_observation',
  'sentinel_ingest_rekanvision_heartbeat','sentinel_ingest_rekanvision_observation',
  'sentinel_open_case','sentinel_open_test_case_from_observation','sentinel_review_case',
]
report.openApi = {
  status: schemaResponse.response.status,
  error: schemaError,
  tables: Object.fromEntries(wantedTables.map(name => [name, Boolean(definitions[name] || paths[`/${name}`])])),
  rpcs: Object.fromEntries(wantedRpcs.map(name => [name, Boolean(paths[`/rpc/${name}`])])),
  p4ObservationColumns: Object.keys(definitions.sentinel_observations?.properties ?? {}).filter(name =>
    ['setup_id','calibration_version','diagnostic_candidate_value','diagnostic_candidate_unit','source_type'].includes(name)),
}

for (const table of wantedTables) {
  const item = await request(`/rest/v1/${table}?select=*&limit=1`)
  const error = await safeError(item.response)
  const body = item.response.status === 200 ? await item.response.json().catch(() => null) : null
  report.anonymousReads.push({ table, status: item.response.status, error, visibleRows: Array.isArray(body) ? body.length : null })
  if (item.response.status !== 200) await item.response.body?.cancel()
}

const bucket = await request('/storage/v1/bucket/sentinel-evidence')
report.storage.bucketMetadataGetStatus = bucket.response.status
report.storage.bucketMetadataError = await safeError(bucket.response)
await bucket.response.body?.cancel()
const fakeObject = await request('/storage/v1/object/public/sentinel-evidence/00000000-0000-4000-8000-000000000000/00000000-0000-4000-8000-000000000000.jpg')
report.storage.fakePublicObjectGetStatus = fakeObject.response.status
report.storage.fakePublicObjectError = await safeError(fakeObject.response)
await fakeObject.response.body?.cancel()

const edge = await request('/functions/v1/sentinel-device-ingest', 'OPTIONS', { Origin: 'http://localhost:5173' })
report.edge = { optionsStatus: edge.response.status, allowOrigin: edge.response.headers.get('access-control-allow-origin') }
await edge.response.body?.cancel()

mkdirSync('docs/qa/p4-c1', { recursive: true })
writeFileSync('docs/qa/p4-c1/cloud-readonly-preflight.json', JSON.stringify(report, null, 2) + '\n')
console.log(JSON.stringify(report, null, 2))
