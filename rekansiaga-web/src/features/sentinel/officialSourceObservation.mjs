export function mapOfficialSourceObservation({ dataset, data, error, checkedAt = new Date().toISOString() }) {
  const name = dataset === 'earthquakes' ? 'Gempa terbaru' : dataset === 'felt_earthquakes' ? 'Gempa dirasakan' : 'Peringatan cuaca CAP'
  if (error || !data) {
    const candidate = error instanceof Error ? error.message : ''
    const errorCode = /^[A-Z][A-Z0-9_]{2,64}$/.test(candidate) ? candidate : 'SOURCE_UNAVAILABLE'
    return { id: `BMKG:${dataset}`, source: 'BMKG', dataset, name, status: 'unavailable', checkedAt, fetchedAt: null, sourceUrl: null, recordCount: null, latestSourceAt: null, errorCode, scope: 'official-source-only' }
  }
  const records = dataset === 'weather_alerts' ? data.alerts : data.earthquakes
  const latestSourceAt = dataset === 'weather_alerts'
    ? records.map(item => item.sourceUpdatedAt).sort().at(-1) ?? null
    : records.map(item => item.occurredAt).sort().at(-1) ?? null
  return {
    id: `BMKG:${dataset}`, source: data.source, dataset, name,
    status: data.freshness === 'fresh' ? 'fresh' : 'stale', checkedAt,
    fetchedAt: data.fetchedAt, sourceUrl: data.sourceUrl,
    recordCount: records.length, latestSourceAt, errorCode: null,
    scope: 'official-source-only',
  }
}
