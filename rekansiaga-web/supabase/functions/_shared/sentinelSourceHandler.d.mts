export type SentinelSourceDataset = 'earthquakes' | 'felt_earthquakes' | 'weather_alerts'
export type SentinelSourceHealth = 'FRESH' | 'STALE' | 'UNAVAILABLE'
export type SentinelSourceCheck = {
  dataset: SentinelSourceDataset
  healthStatus: SentinelSourceHealth
  sourceUrl: string | null
  recordCount: number | null
  latestSourceAt: string | null
  fetchedAt: string | null
  checkedAt: string
  expiresAt: string | null
  errorCode: string | null
}
export function sanitizeSourceError(error: unknown): string
export function normalizeOfficialSourceCheck(dataset: SentinelSourceDataset, value: unknown, checkedAt: string): SentinelSourceCheck
export function createSentinelSourceHandler(input: {
  enabled: boolean
  allowedOrigins: readonly string[]
  authorize: (token: string) => Promise<{ id: string } | null>
  readOfficial: (dataset: SentinelSourceDataset) => Promise<unknown>
  recordCheck: (check: SentinelSourceCheck & { requestId: string; actorId: string }) => Promise<{ sourceCheckId: string }>
  openCase: (item: { dataset: SentinelSourceDataset; sourceCheckId: string; findingCode: 'SOURCE_STALE' | 'SOURCE_UNAVAILABLE'; summary: string; details: string; idempotencyKey: string }) => Promise<{ caseId: string }>
  now?: () => string
}): (request: Request) => Promise<Response>
