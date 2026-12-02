export function classifySentinelRpcFailure(error: unknown):
  | 'device_credential_rejected'
  | 'service_role_rejected'
  | 'rpc_payload_rejected'
  | 'rpc_not_found_or_schema_cache'
  | 'supabase_upstream_5xx'
  | 'supabase_upstream_4xx'
  | 'rpc_transport_timeout'
  | 'rpc_transport_failure'
  | 'rpc_failure'

export function createSentinelDeviceHandler(input: {
  enabled: boolean
  ingestHeartbeat: (payload: Record<string, unknown>) => Promise<Record<string, unknown>>
  ingestObservation: (payload: Record<string, unknown>) => Promise<Record<string, unknown>>
  openCase: (payload: Record<string, unknown>) => Promise<Record<string, unknown>>
}): (request: Request) => Promise<Response>
