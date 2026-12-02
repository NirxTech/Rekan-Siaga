import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { parseCapAlert, parseCapReferences, parseEarthquakePayload, parseForecastPayload, parseNowcastRss } from '../supabase/functions/_shared/bmkgRuntime.mjs'

const forecast = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/forecast-synthetic.json', import.meta.url), 'utf8'))
const earthquake = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/earthquake-synthetic.json', import.meta.url), 'utf8'))
const cap = await readFile(new URL('../tools/official_sources/tests/fixtures/cap-alert-synthetic.xml', import.meta.url), 'utf8')
const fetchedAt = '2030-02-01T00:30:00.000Z'

test('BMKG forecast uses the exact ADM4 and preserves source/local time separately', () => {
  const result = parseForecastPayload(forecast, fetchedAt)
  assert.equal(result.location.adm4, '13.71.01.1001')
  assert.equal(result.forecasts[0].time, '2030-02-01T00:00:00.000Z')
  assert.equal(result.forecasts[0].localTime, '2030-02-01 07:00:00')
  assert.equal(result.issuedAt, '2030-01-31T18:00:00.000Z')
  assert.equal(result.forecasts[0].description, 'Berawan')
})

test('BMKG forecast rejects a malformed time point rather than silently shortening the forecast', () => {
  const invalid = structuredClone(forecast)
  invalid.data[0].cuaca[0][0].utc_datetime = 'not-a-time'
  assert.throws(() => parseForecastPayload(invalid, fetchedAt), /INVALID_FORECAST/)
})

test('BMKG forecast leaves absent optional measurements unavailable', () => {
  const partial = structuredClone(forecast)
  delete partial.data[0].cuaca[0][0].t
  assert.equal(parseForecastPayload(partial, fetchedAt).forecasts[0].temperatureC, null)
})

test('BMKG earthquake parser preserves official text and latitude/longitude order', () => {
  const result = parseEarthquakePayload(earthquake, fetchedAt)
  assert.equal(result.earthquakes[0].latitude, -0.95)
  assert.equal(result.earthquakes[0].longitude, 100.36)
  assert.match(result.earthquakes[0].officialStatement, /Pernyataan potensi/)
  assert.equal(result.earthquakes[0].shakemapUrl, null)
  assert.equal(result.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json')
})

test('BMKG felt-earthquake DTO attributes the dedicated official JSON feed', () => {
  const result = parseEarthquakePayload(earthquake, fetchedAt, 'felt_earthquakes')
  assert.equal(result.dataset, 'felt_earthquakes')
  assert.equal(result.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json')
})

test('BMKG earthquake parser rejects invalid coordinates rather than inventing a location', () => {
  const invalid = structuredClone(earthquake)
  invalid.Infogempa.gempa.Coordinates = '1000,2000'
  invalid.Infogempa.gempa.Lintang = ''
  invalid.Infogempa.gempa.Bujur = ''
  assert.throws(() => parseEarthquakePayload(invalid, fetchedAt), /INVALID_EARTHQUAKE/)
})

test('BMKG earthquake revision keeps event identity when its magnitude changes', () => {
  const revised = structuredClone(earthquake)
  revised.Infogempa.gempa.Magnitude = '5.9'
  assert.equal(parseEarthquakePayload(earthquake, fetchedAt).earthquakes[0].id, parseEarthquakePayload(revised, fetchedAt).earthquakes[0].id)
})

test('BMKG CAP parser retains official severity, areas, validity and distinguishes an active alert', () => {
  const result = parseCapAlert(cap, fetchedAt)
  assert.equal(result.lifecycle, 'active')
  assert.equal(result.severity, 'Moderate')
  assert.equal(result.areas[0].description, 'Area Uji')
  assert.equal(result.expires, '2030-02-01T03:00:00.000Z')
})

test('CAP keeps geocodes paired within each area and selects the Indonesian info block', () => {
  const english = '<info><language>en-US</language><headline>English</headline><expires>2030-02-01T03:00:00+00:00</expires></info>'
  const geocodes = '<geocode><valueName>Kemendagri</valueName><value>13.71</value></geocode><geocode><valueName>Kemendagri</valueName><value>13.06</value></geocode>'
  const xml = cap.replace('<info>', `${english}<info>`).replace('</area>', `${geocodes}</area>`)
  const result = parseCapAlert(xml, fetchedAt)
  assert.notEqual(result.headline, 'English')
  assert.deepEqual(result.areas.at(-1).geocode, [{ name: 'Kemendagri', value: '13.71' }, { name: 'Kemendagri', value: '13.06' }])
})

test('CAP test messages never become active public alerts', () => {
  const testMessage = cap.replace('<status>Actual</status>', '<status>Test</status>')
  const result = parseCapAlert(testMessage, fetchedAt)
  assert.equal(result.test, true)
  assert.equal(result.lifecycle, 'test')
})

test('CAP expiry and cancellation are explicit lifecycle states', () => {
  assert.equal(parseCapAlert(cap, '2030-02-01T04:00:00.000Z').lifecycle, 'expired')
  assert.equal(parseCapAlert(cap.replace('<msgType>Alert</msgType>', '<msgType>Cancel</msgType>'), fetchedAt).lifecycle, 'cancelled')
})

test('CAP requires source identity and parses version references', () => {
  assert.throws(() => parseCapAlert(cap.replace('<sender>info@bmkg.go.id</sender>', ''), fetchedAt), /INVALID_CAP/)
  assert.deepEqual(parseCapReferences('info@bmkg.go.id,old,2030-02-01T00:00:00+00:00 invalid'), [{ sender: 'info@bmkg.go.id', id: 'old', sent: '2030-02-01T00:00:00.000Z' }])
})

test('CAP XML rejects DTD, entities and malformed nesting', () => {
  assert.throws(() => parseCapAlert(`<!DOCTYPE alert [<!ENTITY x SYSTEM "https://invalid.test/x">]>${cap}`, fetchedAt), /INVALID_XML/)
  assert.throws(() => parseCapAlert(cap.replace('</alert>', '</wrong>'), fetchedAt), /INVALID_XML/)
})

test('BMKG alert feed accepts only official CAP URLs and deduplicates repeated entries', () => {
  const item = '<item><title>Peringatan BMKG</title><link>https://www.bmkg.go.id/alerts/nowcast/id/123_alert.xml</link><description>Area Padang</description><pubDate>Fri, 01 Feb 2030 00:00:00 GMT</pubDate></item>'
  const xml = `<rss version="2.0"><channel><title>BMKG</title>${item}${item}<item><title>unsafe</title><link>https://example.org/a_alert.xml</link><pubDate>Fri, 01 Feb 2030 00:00:00 GMT</pubDate></item></channel></rss>`
  const result = parseNowcastRss(xml, fetchedAt)
  assert.equal(result.alerts.length, 1)
  assert.equal(result.alerts[0].detailUrl, 'https://www.bmkg.go.id/alerts/nowcast/id/123_alert.xml')
})

test('BMKG alert feed rejects external entities', () => {
  assert.throws(() => parseNowcastRss('<!DOCTYPE rss [<!ENTITY x SYSTEM "https://invalid.test/x">]><rss/>', fetchedAt), /INVALID_XML/)
})
