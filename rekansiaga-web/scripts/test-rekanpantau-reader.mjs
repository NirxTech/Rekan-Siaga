import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { buildRekanPantauSnapshot, capRelevance, validateWatchedAreas } from '../supabase/functions/_shared/rekanpantauReader.mjs'

const golden = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/rekanpantau-snapshot-v1.json', import.meta.url), 'utf8'))

const ids = {
  padang: ['10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001'],
  agam: ['10000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002'],
}
const province = { id: '30000000-0000-4000-8000-000000000001', parent_id: null, code: '13', name: 'Sumatera Barat', region_type: 'province' }
const padangCity = { id: '30000000-0000-4000-8000-000000000071', parent_id: province.id, code: '13.71', name: 'Kota Padang', region_type: 'city' }
const padangDistrict = { id: '30000000-0000-4000-8000-000000000709', parent_id: padangCity.id, code: '13.71.09', name: 'Kuranji', region_type: 'district' }
const padangVillage = { id: ids.padang[1], parent_id: padangDistrict.id, code: '13.71.09.1007', name: 'Kuranji', region_type: 'village' }
const agam = { id: ids.agam[1], parent_id: province.id, code: '13.06', name: 'Agam', region_type: 'regency' }
const paths = new Map([
  [ids.padang[1], [province, padangCity, padangDistrict, padangVillage]],
  [ids.agam[1], [province, agam]],
])
const requested = [
  { id: ids.padang[0], region_id: ids.padang[1], region_code: padangVillage.code, admin_level: 'village' },
  { id: ids.agam[0], region_id: ids.agam[1], region_code: agam.code, admin_level: 'regency_city' },
]
const now = '2030-02-01T00:30:00.000Z'
const cap = (id, area, code) => ({
  id, title: `${id} headline`, description: `${id} description`, sourceUpdatedAt: now,
  detailUrl: `https://www.bmkg.go.id/alerts/nowcast/id/${id}_alert.xml`,
  cap: { id, freshness: 'fresh', test: false, status: 'Actual', scope: 'Public', messageType: 'Alert', lifecycle: 'active', headline: `${id} headline`, description: `${id} description`, senderName: 'BMKG', sourceUrl: `https://www.bmkg.go.id/alerts/nowcast/id/${id}_alert.xml`, sent: now, effective: now, expires: '2030-02-01T02:00:00.000Z', severity: 'Severe', urgency: 'Expected', certainty: 'Likely', areas: [{ description: area, geocode: code ? [{ name: 'ADM2', value: code }] : [] }] },
})
const makeDependencies = ({ failEventsFor, failAlerts = false, alertRows = [cap('agam-cap', 'Kabupaten Agam', agam.code)], eventRows = [] } = {}) => ({
  now: () => now,
  getRegionPath: async id => paths.get(id) ?? [],
  getBmkg: async (dataset, code) => {
    if (dataset === 'weather_alerts') {
      if (failAlerts) throw new Error('upstream error')
      return { source: 'BMKG', sourceUrl: 'https://www.bmkg.go.id/alerts/nowcast/id', fetchedAt: now, freshness: 'fresh', alerts: alertRows, listedCount: alertRows.length, omittedCount: 0 }
    }
    if (dataset === 'earthquakes') return { source: 'BMKG', sourceUrl: 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json', fetchedAt: now, freshness: 'fresh', earthquakes: [{ id: 'sumbar-quake', occurredAt: now, magnitude: 5.1, depth: '10 km', latitude: -0.9, longitude: 100.3, area: 'Sumatera Barat', officialStatement: null, felt: null, shakemapUrl: null }, { id: 'outside', occurredAt: now, magnitude: 6, depth: '10 km', latitude: -7, longitude: 110, area: 'Jawa', officialStatement: null, felt: null, shakemapUrl: null }] }
    return { source: 'BMKG', sourceUrl: 'https://data.bmkg.go.id/prakiraan-cuaca/', fetchedAt: now, issuedAt: now, freshness: 'fresh', location: { village: 'Kuranji', district: 'Kuranji', regency: 'Kota Padang', province: 'Sumatera Barat', adm4: code, timezone: 'WIB' }, forecasts: [{ time: now, localTime: '07:30', temperatureC: 27, humidityPercent: 80, description: 'Hujan ringan', windSpeedKmh: 8, windDirection: null, cloudPercent: null, visibility: null }] }
  },
  getPublicEvents: async code => {
    if (code === failEventsFor) throw new Error('RPC unavailable')
    return { updated_at: now, items: eventRows.filter(row => row.regions?.code === code || row.regions?.code?.startsWith(`${code}.`)) }
  },
})

test('only exact Agam scoped CAP warning is attached to Agam, not Padang', async () => {
  const snapshot = await buildRekanPantauSnapshot({ areas: requested }, makeDependencies())
  assert.deepEqual(snapshot.areas.map(area => area.region.code), ['13.71.09.1007', '13.06'])
  assert.equal(snapshot.areas[0].warnings.status, 'empty')
  assert.equal(snapshot.areas[1].warnings.items[0].id, 'agam-cap')
  assert.equal(snapshot.areas[1].warnings.items[0].relevance, 'DIRECT_MATCH')
})

test('province CAP is regional context and is never presented as a Padang district match', () => {
  const districtPath = [province, padangCity, padangDistrict, padangVillage]
  assert.equal(capRelevance({ status: 'Actual', scope: 'Public', messageType: 'Alert', test: false, areas: [{ description: 'Sumatera Barat', geocode: [{ value: '13' }] }] }, districtPath), 'regional_context')
  assert.equal(capRelevance({ status: 'Actual', scope: 'Public', messageType: 'Alert', test: false, areas: [{ description: 'Kabupaten Agam', geocode: [{ value: '13.06' }] }] }, districtPath), 'none')
  const namesOnly = { status: 'Actual', scope: 'Public', messageType: 'Alert', test: false, areas: [{ description: 'Sumatera Barat, Kabupaten Agam', geocode: [] }] }
  assert.equal(capRelevance(namesOnly, [province]), 'partial_intersection')
  assert.equal(capRelevance(namesOnly, [province, padangCity]), 'none')
  assert.equal(capRelevance(namesOnly, [province, agam]), 'direct')
})

test('only village ADM4 gets a forecast and a broader Agam card is explicitly not covered', async () => {
  let forecastCalls = 0
  const deps = makeDependencies()
  const getBmkg = deps.getBmkg
  deps.getBmkg = async (...args) => { if (args[0] === 'forecast') forecastCalls++; return getBmkg(...args) }
  const snapshot = await buildRekanPantauSnapshot({ areas: requested }, deps)
  assert.equal(forecastCalls, 1)
  assert.equal(snapshot.areas[0].forecast.location.adm4, '13.71.09.1007')
  assert.equal(snapshot.areas[0].forecast.coverage, 'ONE_ADM4')
  assert.equal(snapshot.areas[1].forecast.status, 'not_covered')
  assert.equal(snapshot.areas[1].forecast.coverage, 'ADM4_REQUIRED')
})

test('one failed source and one failed region do not erase other readouts; TEST events are excluded', async () => {
  const liveEvent = { id: '40000000-0000-4000-8000-000000000001', title: 'Agam event', description: '', disaster_type: 'Banjir', event_status: 'ongoing', verification_status: 'staff_verified', regions: { name: 'Agam', code: '13.06' }, updated_at: now, event_locations: [] }
  const testEvent = { ...liveEvent, id: '40000000-0000-4000-8000-000000000002', verification_status: 'test' }
  const snapshot = await buildRekanPantauSnapshot({ areas: requested }, makeDependencies({ failEventsFor: '13.71.09.1007', failAlerts: true, eventRows: [liveEvent, testEvent] }))
  assert.equal(snapshot.areas[0].warnings.status, 'unavailable')
  assert.equal(snapshot.areas[0].events.status, 'unavailable')
  assert.equal(snapshot.areas[1].events.items.length, 1)
  assert.equal(snapshot.areas[1].events.items[0].title, 'Agam event')
  assert.equal(snapshot.areas[0].earthquakes.items.length, 1)
  assert.equal(snapshot.areas[0].earthquakes.items[0].id, 'sumbar-quake')
})

test('invalid or duplicate watched codes fail before source reads', () => {
  assert.throws(() => validateWatchedAreas({ areas: [...requested, requested[0]] }), /INVALID_AREA_ID/)
  assert.throws(() => validateWatchedAreas({ areas: [{ ...requested[0], region_code: '12.01' }] }), /INVALID_REGION_CODE/)
})

test('canonical reader output reproduces the shared Web/Flutter golden snapshot exactly', async () => {
  const area = golden.snapshot.areas[0]
  const path = area.region.path.map((item, index, rows) => ({
    id: item.id,
    code: item.code,
    name: item.name,
    parent_id: index ? rows[index - 1].id : null,
    region_type: item.adminLevel === 'regency_city' ? 'regency' : item.adminLevel,
  }))
  const warning = area.warnings.items[0]
  const quake = area.earthquakes.items[0]
  const event = area.events.items[0]
  const rebuilt = await buildRekanPantauSnapshot(golden.input, {
    now: () => golden.snapshot.snapshotAt,
    getRegionPath: async () => path,
    getBmkg: async dataset => dataset === 'earthquakes'
      ? { ...area.earthquakes, earthquakes: [{ ...quake, relevance: undefined }] }
      : { ...area.warnings, alerts: [{ id: warning.id, title: warning.title, description: warning.description, sourceUpdatedAt: warning.sourceUpdatedAt, detailUrl: warning.sourceUrl, cap: { ...warning, sent: warning.sentAt, effective: warning.effectiveAt, expires: warning.expiresAt, freshness: 'fresh', status: 'Actual', scope: 'Public', test: false, messageType: 'Alert', areas: [{ description: warning.areaDescriptions[0], geocode: [{ value: area.region.code }] }] } }] },
    getPublicEvents: async () => ({ updated_at: area.events.latestUpdatedAt, items: [{
      id: event.id, title: event.title, description: event.description, disaster_type: event.disasterType,
      event_status: event.eventStatus, verification_status: event.verificationStatus,
      regions: { name: event.regionName, code: event.regionCode },
      data_sources: { name: event.publisher, source_type: event.sourceType, official_url: event.sourceUrl },
      occurred_at: event.occurredAt, source_updated_at: event.sourceUpdatedAt, updated_at: event.updatedAt,
      event_locations: event.locations.map(location => ({ id: location.id, label: location.label, is_primary: location.isPrimary, coordinates: null })),
    }] }),
  })
  assert.deepEqual(rebuilt, golden.snapshot)
})
