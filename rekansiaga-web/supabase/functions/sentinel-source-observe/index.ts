import { createClient } from 'npm:@supabase/supabase-js@2.118.0'
import { createSentinelSourceHandler } from '../_shared/sentinelSourceHandler.mjs'

const runtime = (globalThis as unknown as { Deno: { env: { get: (key: string) => string | undefined }; serve: (handler: (request: Request) => Promise<Response>) => void } }).Deno
const env = (key: string) => runtime.env.get(key) ?? ''
const url = env('SUPABASE_URL')
const publicKey = env('SUPABASE_ANON_KEY') || env('REPORT_PUBLIC_KEY')
const serviceKey = env('SUPABASE_SERVICE_ROLE_KEY')
const projectReady = url === 'https://uiuiouosblyuqgnvfpeh.supabase.co' && !!publicKey && !!serviceKey
const timeoutFetch: typeof fetch = (input, init) => fetch(input, {
  ...init,
  signal: init?.signal ? AbortSignal.any([init.signal, AbortSignal.timeout(12_000)]) : AbortSignal.timeout(12_000),
})
const admin = createClient(url || 'https://invalid.local', serviceKey || 'not-configured', {
  auth: { persistSession: false, autoRefreshToken: false },
  global: { fetch: timeoutFetch },
})

async function readOfficial(dataset: string) {
  const endpoint = new URL(`${url}/functions/v1/bmkg-official-data`)
  endpoint.searchParams.set('dataset', dataset)
  const response = await timeoutFetch(endpoint, { headers: { apikey: publicKey } })
  const payload: unknown = await response.json().catch(() => null)
  if (!response.ok) {
    const code = payload && typeof payload === 'object' && 'error' in payload ? String(payload.error) : ''
    throw new Error(/^SOURCE_[A-Z0-9_]{2,64}$/.test(code) ? code : `SOURCE_HTTP_${response.status}`)
  }
  return payload
}

const allowedOrigins = (env('SENTINEL_ALLOWED_ORIGINS') || 'http://localhost:5173,http://127.0.0.1:5173')
  .split(',').map(value => value.trim()).filter(Boolean)

const handler = createSentinelSourceHandler({
  enabled: projectReady && env('SENTINEL_SOURCE_OBSERVE_ENABLED') === 'true',
  allowedOrigins,
  async authorize(token: string) {
    if (!projectReady) return null
    const user = createClient(url, publicKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: `Bearer ${token}` }, fetch: timeoutFetch },
    })
    const { data: identity, error: authError } = await user.auth.getUser()
    if (authError || !identity.user) return null
    const { data: permitted, error } = await user.rpc('has_staff_role', { p_codes: ['super_admin', 'report_verifier'] })
    return error || permitted !== true ? null : { id: identity.user.id }
  },
  readOfficial,
  async recordCheck(check) {
    const { data: source, error: sourceError } = await admin.from('data_sources').select('id').eq('name', 'BMKG').eq('is_active', true).maybeSingle()
    if (sourceError || !source?.id) throw new Error('SENTINEL_SOURCE_REGISTRY_UNAVAILABLE')
    const { data, error } = await admin.rpc('sentinel_record_source_check', {
      p_source_id: source.id,
      p_requested_by: check.actorId,
      p_dataset: check.dataset,
      p_event_id: check.requestId,
      p_health_status: check.healthStatus,
      p_source_url: check.sourceUrl,
      p_record_count: check.recordCount,
      p_latest_source_at: check.latestSourceAt,
      p_fetched_at: check.fetchedAt,
      p_checked_at: check.checkedAt,
      p_expires_at: check.expiresAt,
      p_error_code: check.errorCode,
    })
    if (error) throw new Error('SENTINEL_SOURCE_PERSIST_FAILED')
    const row = Array.isArray(data) ? data[0] : null
    if (typeof row?.source_check_id !== 'string') throw new Error('SENTINEL_SOURCE_PERSIST_FAILED')
    return { sourceCheckId: row.source_check_id }
  },
  async openCase(item) {
    const { data: source, error: sourceError } = await admin.from('data_sources').select('id').eq('name', 'BMKG').eq('is_active', true).maybeSingle()
    if (sourceError || !source?.id) throw new Error('SENTINEL_SOURCE_REGISTRY_UNAVAILABLE')
    const { data, error } = await admin.rpc('sentinel_open_source_case', {
      p_source_id: source.id,
      p_source_check_id: item.sourceCheckId,
      p_finding_code: item.findingCode,
      p_summary: item.summary,
      p_details: item.details,
      p_idempotency_key: item.idempotencyKey,
    })
    if (error) throw new Error('SENTINEL_CASE_OPEN_FAILED')
    const row = Array.isArray(data) ? data[0] : null
    if (typeof row?.case_id !== 'string') throw new Error('SENTINEL_CASE_OPEN_FAILED')
    return { caseId: row.case_id }
  },
})

runtime.serve(handler)
