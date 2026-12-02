import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const fixture = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/shared-edge-contract.json', import.meta.url), 'utf8'))
const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })

try {
  const { parseOfficialData } = await server.ssrLoadModule('/src/features/officialData/officialDataService.ts')
  const { capRelevance, westSumatraEarthquakes } = await server.ssrLoadModule('/src/features/officialData/regionalRelevance.ts')

  await test('Web reads the shared synthetic BMKG Edge contract', () => {
    const forecast = parseOfficialData('forecast', fixture.forecast)
    assert.equal(forecast.sourceUrl, 'https://data.bmkg.go.id/prakiraan-cuaca/')
    assert.equal(forecast.location.adm4, '13.71.09.1007')
    assert.equal(forecast.issuedAt, '2099-01-01T00:00:00Z')
    assert.equal(forecast.fetchedAt, '2099-01-01T00:10:00Z')
    assert.equal(forecast.forecasts[0].time, '2099-01-01T03:00:00Z')

    const quakes = parseOfficialData('earthquakes', fixture.earthquakes)
    assert.equal(quakes.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json')
    assert.equal(quakes.earthquakes[0].area, 'Contoh nasional sintetis')

    const alerts = parseOfficialData('weather_alerts', fixture.weatherAlerts)
    assert.equal(alerts.sourceUrl, 'https://www.bmkg.go.id/alerts/nowcast/id')
    assert.equal(alerts.alerts[0].cap.lifecycle, 'active')
    assert.equal(alerts.alerts[0].cap.effective, '2099-01-01T00:00:00Z')
    assert.equal(alerts.alerts[0].cap.expires, '2099-01-03T00:00:00Z')
    assert.deepEqual(alerts.alerts[0].cap.areas.map(area => area.description), ['Kota Padang'])
  })

  await test('Web rejects malformed shared response status', () => {
    assert.throws(() => parseOfficialData('forecast', { ...fixture.forecast, freshness: 'unavailable' }))
    assert.throws(() => parseOfficialData('forecast', { ...fixture.forecast, location: { ...fixture.forecast.location, adm4: null } }))
  })

  await test('A province CAP is context, not an active Padang district warning', () => {
    const cap = parseOfficialData('weather_alerts', fixture.weatherAlerts).alerts[0].cap
    const padang = { code: '13.71', name: 'Seluruh Kota Padang', level: 'regency_city' }
    const district = { code: '13.71.09', name: 'Kuranji', level: 'district' }
    assert.equal(capRelevance(cap, padang), 'direct')
    assert.equal(capRelevance(cap, district), 'none')
    const provinceCap = { ...cap, areas: [{ description: 'Sumatera Barat', polygon: [], geocode: [] }] }
    assert.equal(capRelevance(provinceCap, padang), 'province_context')
    assert.equal(capRelevance(provinceCap, district), 'province_context')
    assert.equal(capRelevance(provinceCap, { code: '13', name: 'Seluruh Sumatera Barat', level: 'province' }), 'direct')
    const agam = { ...cap, areas: [{ description: 'Kabupaten Agam', polygon: [], geocode: [] }] }
    assert.equal(capRelevance(agam, padang), 'none')
  })

  await test('Regional earthquake context retains offshore epicentres without national dominance', () => {
    const base = parseOfficialData('earthquakes', fixture.earthquakes).earthquakes[0]
    const regional = westSumatraEarthquakes([base, { ...base, id: 'offshore', latitude: -2.3, longitude: 98.2 }])
    assert.deepEqual(regional.map(item => item.id), ['synthetic-quake-1', 'offshore'])
    assert.deepEqual(westSumatraEarthquakes([{ ...base, latitude: -7.5, longitude: 110.4 }]), [])
  })
} finally {
  await server.close()
}
