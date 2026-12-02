import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const fixture = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/rekanpantau-daily-summary-v1.json', import.meta.url), 'utf8'))
const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })
try {
  const { buildRekanPantauDailySummary } = await server.ssrLoadModule('/src/features/watchedAreas/dailySummary.ts')
  const result = buildRekanPantauDailySummary(fixture.snapshot, fixture.watchedAreas)
  const projection = {
    snapshotAt: result.snapshotAt,
    areas: result.areas.map(area => ({ areaId: area.areaId, regionId: area.regionId, label: area.label, regionCode: area.regionCode, regionName: area.regionName, locationOrigin: area.locationOrigin, checkedAt: area.checkedAt, sections: area.sections.map(section => ({ category: section.category, text: section.text, source: section.source, sourceStatus: section.sourceStatus, freshness: section.freshness, checkedAt: section.checkedAt, sourceUrl: section.sourceUrl, messageIds: section.messageIds })) })),
    regional: { checkedAt: result.regional.checkedAt, sections: result.regional.sections.map(section => ({ category: section.category, text: section.text, source: section.source, sourceStatus: section.sourceStatus, freshness: section.freshness, checkedAt: section.checkedAt, sourceUrl: section.sourceUrl, messageIds: section.messageIds })), limitations: result.regional.limitations },
  }
  await test('TEST_ONLY fixture keeps Padang, Agam, and Sumbar CAP scopes distinct', () => {
    const padang = result.areas.find(area => area.regionCode === '13.71.03.1003')
    const agam = result.areas.find(area => area.regionCode === '13.06')
    assert.ok(padang)
    assert.ok(agam)
    assert.match(padang.sections.find(section => section.category === 'official_alert').text, /tidak ada peringatan aktif yang cocok langsung/)
    assert.match(agam.sections.find(section => section.category === 'official_alert').text, /Peringatan Kabupaten Agam/)
    assert.ok(!padang.sections.find(section => section.category === 'official_alert').messageIds.includes('BMKG_CAP:agam-cap-1'))
    assert.ok(padang.sections.find(section => section.category === 'regional_cap').messageIds.includes('BMKG_CAP:sumbar-cap-1'))
  })
  await test('ADM4, earthquake, and empty published-event language preserve source limits', () => {
    const agam = result.areas.find(area => area.regionCode === '13.06')
    const padang = result.areas.find(area => area.regionCode === '13.71.03.1003')
    assert.match(agam.sections[0].text, /Pilih desa\/nagari.*ADM4/)
    assert.match(padang.sections.find(section => section.category === 'earthquake').text, /bukan bukti dampak lokal/)
    assert.match(padang.sections.find(section => section.category === 'published_event').text, /bukan bukti bahwa bencana tidak terjadi/)
  })
  await test('snapshot mutation changes deterministic summary facts without side effects', () => {
    const changed = structuredClone(fixture.snapshot)
    changed.areas[0].forecast.items[0].description = 'Hujan Sedang'
    changed.areas[0].forecast.items[0].temperatureC = 26
    const next = buildRekanPantauDailySummary(changed, fixture.watchedAreas)
    assert.notEqual(next.areas[0].sections[0].text, result.areas[0].sections[0].text)
    assert.match(next.areas[0].sections[0].text, /Hujan Sedang, suhu 26°C/)
    assert.deepEqual(buildRekanPantauDailySummary(fixture.snapshot, fixture.watchedAreas), result)
  })
  await test('no active CAP and stale/unavailable sources are described without safety claims', () => {
    const empty = structuredClone(fixture.snapshot)
    for (const area of empty.areas) area.warnings.items = []
    const emptySummary = buildRekanPantauDailySummary(empty, fixture.watchedAreas)
    assert.match(emptySummary.areas[0].sections[1].text, /bukan pernyataan wilayah aman/)
    const stale = structuredClone(fixture.snapshot)
    stale.areas[0].warnings.status = 'stale'
    stale.areas[0].warnings.freshness = 'stale'
    stale.areas[0].warnings.items = []
    const staleSummary = buildRekanPantauDailySummary(stale, fixture.watchedAreas)
    assert.match(staleSummary.areas[0].sections[1].text, /belum terkonfirmasi/)
    assert.equal(staleSummary.areas[0].sections[1].messageIds.length, 0)
    const unavailable = structuredClone(fixture.snapshot)
    unavailable.areas[0].events.status = 'unavailable'
    unavailable.areas[0].events.freshness = 'unknown'
    const unavailableSummary = buildRekanPantauDailySummary(unavailable, fixture.watchedAreas)
    assert.match(unavailableSummary.areas[0].sections[4].text, /belum dapat dipastikan/)
  })
  await test('expired, TEST, and non-public event rows are not presented as current public facts', () => {
    const changed = structuredClone(fixture.snapshot)
    changed.snapshotAt = '2030-02-01T03:00:00.000Z'
    for (const area of changed.areas) {
      area.warnings.items.push({ ...area.warnings.items[0], id: 'test-only-cap', title: 'TEST hazard', lifecycle: 'test', test: true })
      area.events.items.push({ ...area.events.items[0], id: '40000000-0000-4000-8000-000000000099', title: 'Private report', verificationStatus: 'test', reporter_phone: 'private' })
    }
    const output = JSON.stringify(buildRekanPantauDailySummary(changed, fixture.watchedAreas))
    assert.ok(!output.includes('TEST hazard'))
    assert.ok(!output.includes('Private report'))
    assert.ok(!output.includes('private'))
    assert.ok(!output.includes('agam-cap-1'))
  })
  await test('Web summary exactly matches the shared golden facts, status, IDs, timestamps and ordering', async () => {
    const expected = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/rekanpantau-daily-summary-v1.expected.json', import.meta.url), 'utf8'))
    assert.deepEqual(projection, expected)
  })
} finally { await server.close() }
