import { createClient } from 'npm:@supabase/supabase-js@2.118.0'
import { classifySentinelRpcFailure, createSentinelDeviceHandler } from '../_shared/sentinelDeviceHandler.mjs'

const runtime = (globalThis as unknown as { Deno: { env: { get: (key: string) => string | undefined }; serve: (handler: (request: Request) => Promise<Response>) => void } }).Deno
const env = (key: string) => runtime.env.get(key) ?? ''
const url = env('SUPABASE_URL')
const serviceKey = env('SUPABASE_SERVICE_ROLE_KEY')
const enabled = url === 'https://uiuiouosblyuqgnvfpeh.supabase.co' && !!serviceKey && env('SENTINEL_DEVICE_INGEST_ENABLED') === 'true'
const timeoutFetch: typeof fetch = (input, init) => fetch(input, {
  ...init,
  signal: init?.signal ? AbortSignal.any([init.signal, AbortSignal.timeout(8_000)]) : AbortSignal.timeout(8_000),
})
const admin = createClient(url || 'https://invalid.local', serviceKey || 'not-configured', {
  auth: { persistSession: false, autoRefreshToken: false },
  global: { fetch: timeoutFetch },
})

async function callRpc(name: string, params: Record<string, unknown>) {
  let rpcResult: Awaited<ReturnType<typeof admin.rpc>>
  try {
    rpcResult = await admin.rpc(name, params)
  } catch (error) {
    // Transport exceptions can also reject the RPC promise. Log only an allow-listed class.
    console.error('[sentinel-device-ingest] RPC transport failed', { rpc: name, category: classifySentinelRpcFailure(error) })
    throw new Error('SENTINEL_INGEST_FAILED', { cause: error })
  }
  const { data, error } = rpcResult
  if (error) {
    // Log only an allow-listed category and RPC name. Never log the request, token, or raw PostgREST error.
    console.error('[sentinel-device-ingest] RPC rejected', { rpc: name, category: classifySentinelRpcFailure(error) })
    throw new Error('SENTINEL_INGEST_FAILED')
  }
  const row = Array.isArray(data) ? data[0] : null
  if (!row) {
    console.error('[sentinel-device-ingest] RPC returned no row', { rpc: name, category: 'rpc_empty_result' })
    throw new Error('SENTINEL_INGEST_FAILED')
  }
  return row as Record<string, unknown>
}

runtime.serve(createSentinelDeviceHandler({
  enabled,
  ingestHeartbeat: payload => callRpc('sentinel_ingest_rekanvision_heartbeat', payload),
  ingestObservation: payload => callRpc('sentinel_ingest_rekanvision_observation', payload),
  openCase: payload => callRpc('sentinel_open_case', payload),
}))
