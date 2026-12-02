import test from 'node:test'
import assert from 'node:assert/strict'
import { createReviewAuditEvent, createSourceReviewCase, deriveStationHealth, transitionReview } from '../src/features/sentinel/sentinelModel.mjs'
import { mapOfficialSourceObservation } from '../src/features/sentinel/officialSourceObservation.mjs'

test('station health distinguishes online, stale, offline, missing and clock-skewed heartbeats', () => {
  const now = Date.parse('2026-11-14T00:00:00.000Z')
  assert.equal(deriveStationHealth('2026-11-13T23:58:00.000Z', now), 'online')
  assert.equal(deriveStationHealth('2026-11-13T23:50:00.000Z', now), 'stale')
  assert.equal(deriveStationHealth('2026-11-13T23:40:00.000Z', now), 'offline')
  assert.equal(deriveStationHealth(null, now), 'unavailable')
  assert.equal(deriveStationHealth('invalid', now), 'unavailable')
  assert.equal(deriveStationHealth('2026-11-14T00:01:00.000Z', now), 'unavailable')
})

test('review decisions follow the one-way demo workflow and produce an attributable audit event', () => {
  assert.equal(transitionReview('Baru', 'Ditinjau'), 'Ditinjau')
  assert.equal(transitionReview('Baru', 'Perlu tindak lanjut'), 'Perlu tindak lanjut')
  assert.throws(() => transitionReview('Ditinjau', 'Baru'), /INVALID_REVIEW_TRANSITION/)
  assert.deepEqual(createReviewAuditEvent({ caseId: 'CASE-TEST-1', from: 'Baru', to: 'Ditinjau', actor: 'Operator TEST lokal', at: '2026-11-14T00:00:00.000Z' }), {
    id: 'CASE-TEST-1:2026-11-14T00:00:00.000Z', caseId: 'CASE-TEST-1', from: 'Baru', to: 'Ditinjau', actor: 'Operator TEST lokal', at: '2026-11-14T00:00:00.000Z',
  })
  assert.throws(() => createReviewAuditEvent({ caseId: '', from: 'Baru', to: 'Ditinjau', actor: 'Operator' }), /INVALID_AUDIT_EVENT/)
})

test('official BMKG observations preserve provenance and only stale/unavailable inputs open internal cases', () => {
  const fresh = mapOfficialSourceObservation({ dataset: 'earthquakes', checkedAt: '2026-11-14T16:00:00Z', data: {
    source: 'BMKG', dataset: 'earthquakes', sourceUrl: 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json', fetchedAt: '2026-11-14T15:59:59Z', freshness: 'fresh',
    earthquakes: [{ occurredAt: '2026-11-14T15:00:00Z' }],
  } })
  assert.equal(fresh.status, 'fresh')
  assert.equal(fresh.scope, 'official-source-only')
  assert.equal(fresh.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json')
  assert.equal(fresh.recordCount, 1)
  assert.equal(createSourceReviewCase(fresh), null)

  const unavailable = mapOfficialSourceObservation({ dataset: 'weather_alerts', checkedAt: '2026-11-14T16:00:00Z', error: new Error('SOURCE_HTTP_502') })
  assert.equal(unavailable.errorCode, 'SOURCE_HTTP_502')
  assert.equal(createSourceReviewCase(unavailable).finding, 'SOURCE_UNAVAILABLE')
  assert.equal(createSourceReviewCase({ ...fresh, status: 'stale' }).scope, 'internal-monitoring-only')
})
