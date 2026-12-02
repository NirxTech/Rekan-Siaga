export function deriveStationHealth(lastHeartbeatAt, now = Date.now(), staleAfterMs = 5 * 60_000, offlineAfterMs = 15 * 60_000) {
  if (lastHeartbeatAt == null || lastHeartbeatAt === '') return 'unavailable'
  const timestamp = Date.parse(lastHeartbeatAt)
  const age = now - timestamp
  if (!Number.isFinite(timestamp) || age < 0) return 'unavailable'
  if (age >= offlineAfterMs) return 'offline'
  if (age >= staleAfterMs) return 'stale'
  return 'online'
}

export function transitionReview(current, next) {
  if (current !== 'Baru' || !['Ditinjau', 'Perlu tindak lanjut'].includes(next)) {
    throw new Error('INVALID_REVIEW_TRANSITION')
  }
  return next
}

export function createReviewAuditEvent({ caseId, from, to, actor, at = new Date().toISOString() }) {
  if (!caseId || !actor || !Number.isFinite(Date.parse(at))) throw new Error('INVALID_AUDIT_EVENT')
  return { id: `${caseId}:${at}`, caseId, from, to, actor, at }
}

export function createSourceReviewCase(observation) {
  if (!observation?.id || !['stale', 'unavailable'].includes(observation.status)) return null
  return {
    id: `CASE-${observation.id}`,
    observationId: observation.id,
    sourceId: observation.source,
    finding: observation.status === 'stale' ? 'SOURCE_STALE' : 'SOURCE_UNAVAILABLE',
    status: 'Baru',
    audit: [],
    scope: 'internal-monitoring-only',
  }
}
