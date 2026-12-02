export type StationHealth = 'online' | 'stale' | 'offline' | 'unavailable'
export type SentinelCaseStatus = 'Baru' | 'Ditinjau' | 'Perlu tindak lanjut'
export type SentinelAuditEvent = { id: string; caseId: string; from: SentinelCaseStatus; to: SentinelCaseStatus; actor: string; at: string }
export function deriveStationHealth(lastHeartbeatAt: string | null, now?: number, staleAfterMs?: number, offlineAfterMs?: number): StationHealth
export function transitionReview(current: SentinelCaseStatus, next: SentinelCaseStatus): SentinelCaseStatus
export function createReviewAuditEvent(input: { caseId: string; from: SentinelCaseStatus; to: SentinelCaseStatus; actor: string; at?: string }): SentinelAuditEvent
export function createSourceReviewCase(observation: { id: string; source: string; status: string }): ({ id: string; observationId: string; sourceId: string; finding: string; status: SentinelCaseStatus; audit: SentinelAuditEvent[]; scope: 'internal-monitoring-only' }) | null
