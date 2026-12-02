import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'

const fixtures = new URL('../tools/official_sources/tests/fixtures/', import.meta.url)
const forecast = await readFile(new URL('forecast-synthetic.json', fixtures), 'utf8')
const earthquake = await readFile(new URL('earthquake-synthetic.json', fixtures), 'utf8')
let cap = await readFile(new URL('cap-alert-synthetic.xml', fixtures), 'utf8')
const originalCap = cap
const capByUrl = new Map()
const failedCapUrls = new Set()
const alertUrl = 'https://www.bmkg.go.id/alerts/nowcast/id/123_alert.xml'
let rss = `<rss version="2.0"><channel><title>BMKG</title><item><title>Peringatan uji</title><link>${alertUrl}</link><description>Area uji</description><pubDate>Fri, 01 Feb 2030 00:00:00 GMT</pubDate></item></channel></rss>`
const calls = []
let upstreamFailure = false
let transientFeedStatus = 0
let earthquakeNotFound = false
let handler
const originalFetch = globalThis.fetch
globalThis.Deno = { env: { get: () => undefined }, serve: value => { handler = value } }
globalThis.fetch = async (input, init) => {
  const url = String(input)
  calls.push(url)
  if (init?.redirect !== 'error') throw new Error('Expected redirects to be disabled')
  if (upstreamFailure && url === 'https://www.bmkg.go.id/alerts/nowcast/id') return new Response('unavailable', { status: 503 })
  if (transientFeedStatus && url === 'https://www.bmkg.go.id/alerts/nowcast/id') {
    const status = transientFeedStatus
    transientFeedStatus = 0
    return new Response('retry', { status, headers: { 'retry-after': '0' } })
  }
  if (url.startsWith('https://api.bmkg.go.id/')) return new Response(forecast, { headers: { 'content-type': 'application/json' } })
  if (url === 'https://data.bmkg.go.id/gempabumi/autogempa.json' || url === 'https://data.bmkg.go.id/gempabumi/gempadirasakan.json') return new Response('not found', { status: 404 })
  if (url === 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json' && earthquakeNotFound) return new Response('not found', { status: 404 })
  if (url === 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json' || url === 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json') return new Response(earthquake, { headers: { 'content-type': 'application/json' } })
  if (url === 'https://www.bmkg.go.id/alerts/nowcast/id') return new Response(rss, { headers: { 'content-type': 'application/xml' } })
  if (failedCapUrls.has(url)) return new Response('unavailable', { status: 503 })
  if (url.startsWith('https://www.bmkg.go.id/alerts/nowcast/id/') && url.endsWith('_alert.xml')) return new Response(capByUrl.get(url) ?? cap, { headers: { 'content-type': 'application/xml' } })
  return new Response('not found', { status: 404 })
}

await import('../supabase/functions/bmkg-official-data/index.ts')
const invoke = async params => handler(new Request(`https://functions.test/bmkg-official-data?${new URLSearchParams(params)}`, { method: 'GET', headers: { 'cf-connecting-ip': '192.0.2.1' } }))

test('Edge uses BMKG TEWS JSON path and reports an upstream 404 without masking it', async () => {
  earthquakeNotFound = true
  const response = await invoke({ dataset: 'earthquakes' })
  const body = await response.json()
  earthquakeNotFound = false
  assert.equal(response.status, 502)
  assert.equal(body.error, 'SOURCE_HTTP_404')
  assert.equal(body.freshness, 'unavailable')
  assert.ok(calls.includes('https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json'))
  assert.equal(calls.includes('https://data.bmkg.go.id/gempabumi/autogempa.json'), false)
})

test('Edge adapter validates region, fetches BMKG, and serves a cached result without repeating upstream calls', async () => {
  const bad = await invoke({ dataset: 'forecast', adm4: '13.71.01.1001;evil' })
  assert.equal(bad.status, 400)
  const first = await invoke({ dataset: 'forecast', adm4: '13.71.01.1001' })
  const firstBody = await first.json()
  assert.equal(first.status, 200)
  assert.equal(firstBody.location.adm4, '13.71.01.1001')
  assert.equal(firstBody.freshness, 'fresh')
  const fetchCount = calls.length
  const second = await invoke({ dataset: 'forecast', adm4: '13.71.01.1001' })
  assert.equal((await second.json()).dataset, 'forecast')
  assert.equal(calls.length, fetchCount)
})

test('Edge adapter returns official earthquake statement without deriving danger state', async () => {
  const response = await invoke({ dataset: 'earthquakes' })
  const body = await response.json()
  assert.equal(response.status, 200)
  assert.equal(body.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json')
  assert.match(body.earthquakes[0].officialStatement, /Pernyataan potensi/)
  assert.equal('risk' in body, false)
  assert.equal('safe' in body, false)
})

test('Edge uses the dedicated official felt-earthquake JSON path', async () => {
  const response = await invoke({ dataset: 'felt_earthquakes' })
  const body = await response.json()
  assert.equal(response.status, 200)
  assert.equal(body.dataset, 'felt_earthquakes')
  assert.equal(body.sourceUrl, 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json')
  assert.ok(calls.includes('https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json'))
})

test('Edge CAP detail can only be fetched for an item currently listed in the BMKG feed', async () => {
  const bad = await invoke({ dataset: 'cap_alert', detailUrl: 'https://attacker.test/123_alert.xml' })
  assert.equal(bad.status, 400)
  const response = await invoke({ dataset: 'cap_alert', detailUrl: alertUrl })
  const body = await response.json()
  assert.equal(response.status, 200)
  assert.equal(body.dataset, 'weather_alert_detail')
  assert.equal(body.sourceUrl, alertUrl)
  assert.equal(body.lifecycle, 'scheduled')
  assert.equal(calls.includes('https://attacker.test/123_alert.xml'), false)
})

test('Edge public feed suppresses CAP TEST content and reports references whose state cannot be verified', async () => {
  const initial = await invoke({ dataset: 'weather_alerts' })
  const initialBody = await initial.json()
  assert.equal(initialBody.listedCount, 1)
  assert.equal(initialBody.alerts.length, 1)
  assert.equal(initialBody.alerts[0].cap.freshness, 'fresh')
  const originalNow = Date.now
  Date.now = () => originalNow() + 120_000
  cap = cap.replace('<status>Actual</status>', '<status>Test</status>')
  try {
    const response = await invoke({ dataset: 'weather_alerts' })
    const body = await response.json()
    assert.equal(body.listedCount, 1)
    assert.equal(body.alerts.length, 0)
  } finally { Date.now = originalNow }
})

test('Edge never replays stale CAP warnings when the BMKG feed is unavailable', async () => {
  const originalNow = Date.now
  Date.now = () => originalNow() + 240_000
  upstreamFailure = true
  try {
    const response = await invoke({ dataset: 'weather_alerts' })
    const body = await response.json()
    assert.equal(response.status, 200)
    assert.equal(body.freshness, 'stale')
    assert.equal(body.alerts.length, 0)
    assert.equal(body.listedCount, 1)
  } finally { Date.now = originalNow; upstreamFailure = false }
})

test('Edge function rejects unexpected methods and payloads', async () => {
  const response = await handler(new Request('https://functions.test/bmkg-official-data', { method: 'POST' }))
  assert.equal(response.status, 405)
  const invalid = await invoke({ dataset: 'unknown' })
  assert.equal(invalid.status, 400)
})

test('Edge checks all 18 listed CAP references, including West Sumatra after the first ten', async () => {
  const originalNow = Date.now
  Date.now = () => originalNow() + 300_000
  cap = originalCap
  rss = `<rss version="2.0"><channel><title>BMKG</title>${Array.from({ length: 18 }, (_, index) => {
    const number = index + 1
    const title = number === 18 ? 'Peringatan Sumatera Barat' : `Peringatan wilayah ${number}`
    capByUrl.set(`https://www.bmkg.go.id/alerts/nowcast/id/${number}_alert.xml`, originalCap.replace('<identifier>TEST-CAP-2030-0001</identifier>', `<identifier>TEST-CAP-2030-${number}</identifier>`))
    return `<item><title>${title}</title><link>https://www.bmkg.go.id/alerts/nowcast/id/${number}_alert.xml</link><description>Area uji</description><pubDate>Fri, 01 Feb 2030 00:00:00 GMT</pubDate></item>`
  }).join('')}</channel></rss>`
  try {
    const response = await invoke({ dataset: 'weather_alerts' })
    const body = await response.json()
    assert.equal(response.status, 200)
    assert.equal(body.listedCount, 18)
    assert.equal(body.omittedCount, 0)
    assert.equal(body.alerts.length, 18)
    assert.ok(body.alerts.some(item => item.title === 'Peringatan Sumatera Barat'))
  } finally { Date.now = originalNow; capByUrl.clear() }
})

test('CAP Update supersedes its referenced version and Cancel suppresses the update', async () => {
  const originalNow = Date.now
  Date.now = () => Date.parse('2030-02-01T00:30:00Z')
  const urls = ['old', 'update', 'cancel'].map(id => `https://www.bmkg.go.id/alerts/nowcast/id/${id}_alert.xml`)
  const originalRss = rss
  rss = `<rss><channel>${urls.map((url, index) => `<item><title>Revision ${index}</title><link>${url}</link><pubDate>Fri, 01 Feb 2030 00:${String(index * 10).padStart(2, '0')}:00 GMT</pubDate></item>`).join('')}</channel></rss>`
  const oldId = 'TEST-CAP-2030-0001'
  const updateId = 'TEST-CAP-2030-0002'
  const update = originalCap.replace(`<identifier>${oldId}</identifier>`, `<identifier>${updateId}</identifier>`).replace('<msgType>Alert</msgType>', `<msgType>Update</msgType><references>info@bmkg.go.id,${oldId},2030-02-01T00:00:00+00:00</references>`).replace('<sent>2030-02-01T00:00:00+00:00</sent>', '<sent>2030-02-01T00:10:00+00:00</sent>')
  const cancel = update.replace(`<identifier>${updateId}</identifier>`, '<identifier>TEST-CAP-2030-0003</identifier>').replace('<msgType>Update</msgType>', '<msgType>Cancel</msgType>').replace(`<references>info@bmkg.go.id,${oldId},2030-02-01T00:00:00+00:00</references>`, `<references>info@bmkg.go.id,${updateId},2030-02-01T00:10:00+00:00</references>`).replace('<sent>2030-02-01T00:10:00+00:00</sent>', '<sent>2030-02-01T00:20:00+00:00</sent>')
  capByUrl.set(urls[0], originalCap)
  capByUrl.set(urls[1], update)
  capByUrl.set(urls[2], cancel)
  try {
    const response = await invoke({ dataset: 'weather_alerts' })
    const body = await response.json()
    assert.equal(response.status, 200)
    assert.equal(body.listedCount, 3)
    assert.equal(body.omittedCount, 0)
    assert.equal(body.alerts.length, 0)
  } finally { Date.now = originalNow; rss = originalRss; capByUrl.clear() }
})

test('CAP detail failure is disclosed as incomplete coverage', async () => {
  const originalNow = Date.now
  Date.now = () => Date.parse('2030-02-01T00:32:00Z')
  const url = 'https://www.bmkg.go.id/alerts/nowcast/id/unavailable_alert.xml'
  const originalRss = rss
  rss = `<rss><channel><item><title>Detail tidak tersedia</title><link>${url}</link><pubDate>Fri, 01 Feb 2030 00:30:00 GMT</pubDate></item></channel></rss>`
  failedCapUrls.add(url)
  try {
    const response = await invoke({ dataset: 'weather_alerts' })
    const body = await response.json()
    assert.equal(response.status, 200)
    assert.equal(body.listedCount, 1)
    assert.equal(body.omittedCount, 1)
    assert.equal(body.alerts.length, 0)
  } finally { Date.now = originalNow; rss = originalRss; failedCapUrls.delete(url) }
})

test('Edge retries a transient 429 once within its upstream budget', async () => {
  const originalNow = Date.now
  Date.now = () => Date.parse('2030-02-01T00:34:00Z')
  const originalRss = rss
  rss = '<rss><channel></channel></rss>'
  transientFeedStatus = 429
  try {
    const before = calls.filter(url => url === 'https://www.bmkg.go.id/alerts/nowcast/id').length
    const response = await invoke({ dataset: 'weather_alerts' })
    assert.equal(response.status, 200)
    assert.equal((await response.json()).alerts.length, 0)
    assert.equal(calls.filter(url => url === 'https://www.bmkg.go.id/alerts/nowcast/id').length - before, 2)
  } finally { Date.now = originalNow; rss = originalRss; transientFeedStatus = 0 }
})

test.after(() => {
  globalThis.fetch = originalFetch
  delete globalThis.Deno
})
