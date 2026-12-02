import { readFileSync } from 'node:fs'

const envText = readFileSync('.env.local', 'utf8')
function env(name) {
  const match = envText.match(new RegExp(`^${name}=(.*)$`, 'm'))
  return match?.[1]?.trim().replace(/^['"]|['"]$/g, '') ?? ''
}

const base = env('VITE_SUPABASE_URL').replace(/\/$/, '')
const key = env('VITE_SUPABASE_PUBLISHABLE_KEY')
const expectedBase = 'https://uiuiouosblyuqgnvfpeh.supabase.co'
const adm4Arg = process.argv.find(value => value.startsWith('--adm4='))?.slice('--adm4='.length)
const report = { target: base === expectedBase ? 'rekansiaga-dev' : 'REJECTED', cors: null, earthquakes: null, feltEarthquakes: null, weatherAlerts: null, forecast: { status: 'NOT_RUN', reason: 'Pass --adm4=<kode ADM4 terpilih dari direktori aplikasi untuk menguji prakiraan.' } }

if (!base || !key) {
  console.log(JSON.stringify({ ...report, status: 'CONFIG_MISSING', urlPresent: !!base, publishableKeyPresent: !!key }))
  process.exit(1)
}
if (base !== expectedBase) {
  console.log(JSON.stringify({ ...report, status: 'WRONG_PROJECT', expectedProject: 'rekansiaga-dev' }))
  process.exit(1)
}

const endpoint = `${base}/functions/v1/bmkg-official-data`
const headers = { apikey: key, accept: 'application/json' }
async function request(url, method = 'GET') {
  try {
    const response = await fetch(url, {
      method,
      headers: method === 'OPTIONS' ? { ...headers, origin: 'http://localhost:5173', 'access-control-request-method': 'GET', 'access-control-request-headers': 'apikey' } : headers,
      signal: AbortSignal.timeout(15_000),
    })
    const body = method === 'GET' ? await response.json().catch(() => null) : null
    return { response, body }
  } catch (error) {
    return { error: error instanceof Error ? `${error.name}: ${error.message}` : 'NETWORK_ERROR' }
  }
}
function validBase(body, dataset) {
  if (body?.dataset !== dataset || body?.source !== 'BMKG' || !Number.isFinite(Date.parse(body?.fetchedAt)) || !['fresh', 'stale'].includes(body?.freshness) || typeof body?.sourceUrl !== 'string') return false
  try {
    const hostname = new URL(body.sourceUrl).hostname
    return hostname === 'bmkg.go.id' || hostname.endsWith('.bmkg.go.id')
  } catch { return false }
}
function errorResult(result) {
  if (result.error) return { status: 'NETWORK_ERROR', detail: result.error }
  return { httpStatus: result.response.status, error: result.body?.error ?? 'INVALID_RESPONSE', freshness: result.body?.freshness }
}

const preflight = await request(endpoint, 'OPTIONS')
report.cors = preflight.error
  ? { status: 'NETWORK_ERROR', detail: preflight.error }
  : { httpStatus: preflight.response.status, allowOrigin: preflight.response.headers.get('access-control-allow-origin'), allowMethods: preflight.response.headers.get('access-control-allow-methods'), allowsApikey: (preflight.response.headers.get('access-control-allow-headers') ?? '').toLowerCase().includes('apikey') }

const quakes = await request(`${endpoint}?dataset=earthquakes`)
if (!quakes.error && quakes.response.ok && validBase(quakes.body, 'earthquakes') && Array.isArray(quakes.body.earthquakes)) {
  const first = quakes.body.earthquakes[0]
  const coordinatesValid = !first || Number.isFinite(first.latitude) && Math.abs(first.latitude) <= 90 && Number.isFinite(first.longitude) && Math.abs(first.longitude) <= 180
  const sourceMatches = quakes.body.sourceUrl === 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json'
  report.earthquakes = { httpStatus: quakes.response.status, status: !sourceMatches ? 'INVALID_SOURCE_URL' : !coordinatesValid ? 'INVALID_COORDINATES' : quakes.body.freshness === 'fresh' ? 'PASS' : 'STALE_DATA', sourceUrl: quakes.body.sourceUrl, fetchedAt: quakes.body.fetchedAt, freshness: quakes.body.freshness, count: quakes.body.earthquakes.length, latestOccurredAt: first?.occurredAt ?? null, coordinatesValid }
} else report.earthquakes = errorResult(quakes)

const felt = await request(`${endpoint}?dataset=felt_earthquakes`)
if (!felt.error && felt.response.ok && validBase(felt.body, 'felt_earthquakes') && Array.isArray(felt.body.earthquakes)) {
  const sourceMatches = felt.body.sourceUrl === 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json'
  report.feltEarthquakes = { httpStatus: felt.response.status, status: !sourceMatches ? 'INVALID_SOURCE_URL' : felt.body.freshness === 'fresh' ? 'PASS' : 'STALE_DATA', sourceUrl: felt.body.sourceUrl, fetchedAt: felt.body.fetchedAt, freshness: felt.body.freshness, count: felt.body.earthquakes.length }
} else report.feltEarthquakes = errorResult(felt)

const alerts = await request(`${endpoint}?dataset=weather_alerts`)
if (!alerts.error && alerts.response.ok && validBase(alerts.body, 'weather_alerts') && Array.isArray(alerts.body.alerts)) {
  const now = Date.now()
  const validAlerts = alerts.body.alerts.every(item => validBase(item.cap, 'weather_alert_detail') && item.cap.status === 'Actual' && item.cap.scope === 'Public' && item.cap.test === false && ['active', 'scheduled'].includes(item.cap.lifecycle) && Number.isFinite(Date.parse(item.cap.expires)) && Date.parse(item.cap.expires) > now && new URL(item.detailUrl).hostname === 'www.bmkg.go.id')
  report.weatherAlerts = { httpStatus: alerts.response.status, status: !validAlerts ? 'INVALID_OR_EXPIRED_CAP' : alerts.body.freshness === 'fresh' ? 'PASS' : 'STALE_DATA', sourceUrl: alerts.body.sourceUrl, fetchedAt: alerts.body.fetchedAt, freshness: alerts.body.freshness, listedCount: alerts.body.listedCount, omittedCount: alerts.body.omittedCount, verifiedActiveCount: alerts.body.alerts.length, allCAPValidAndUnexpired: validAlerts, latestEffective: alerts.body.alerts[0]?.cap?.effective ?? null, earliestExpiry: alerts.body.alerts.length ? alerts.body.alerts.map(item => item.cap.expires).sort()[0] : null }
} else report.weatherAlerts = errorResult(alerts)

if (adm4Arg) {
  if (!/^\d{2}\.\d{2}\.\d{2}\.\d{4}$/.test(adm4Arg)) report.forecast = { status: 'INVALID_ADM4_FORMAT' }
  else {
    const forecast = await request(`${endpoint}?dataset=forecast&adm4=${encodeURIComponent(adm4Arg)}`)
    if (!forecast.error && forecast.response.ok && validBase(forecast.body, 'forecast')) {
      const location = forecast.body.location
      const matches = location?.adm4 === adm4Arg && Array.isArray(forecast.body.forecasts)
      report.forecast = { httpStatus: forecast.response.status, status: !matches ? 'REGION_MISMATCH' : forecast.body.freshness === 'fresh' ? 'PASS' : 'STALE_DATA', sourceUrl: forecast.body.sourceUrl, fetchedAt: forecast.body.fetchedAt, freshness: forecast.body.freshness, requestedAdm4: adm4Arg, returnedAdm4: location?.adm4 ?? null, location: [location?.village, location?.district, location?.regency].filter(Boolean).join(', '), issuedAt: forecast.body.issuedAt, forecastRows: forecast.body.forecasts?.length ?? null }
    } else report.forecast = errorResult(forecast)
  }
}

const allowedMethods = (report.cors?.allowMethods ?? '').toUpperCase().split(',').map(value => value.trim())
const checks = [report.cors?.httpStatus === 204 && report.cors.allowOrigin === '*' && report.cors.allowsApikey && allowedMethods.includes('GET') && allowedMethods.includes('OPTIONS'), report.earthquakes?.status === 'PASS', report.feltEarthquakes?.status === 'PASS', report.weatherAlerts?.status === 'PASS', report.forecast.status === 'PASS' || report.forecast.status === 'NOT_RUN']
report.status = checks.every(Boolean) ? report.forecast.status === 'PASS' ? 'LIVE_ACCEPTANCE_PASS_FOR_REQUESTED_DATASETS' : 'PARTIAL_LIVE_ACCEPTANCE_FORECAST_NOT_RUN' : 'LIVE_ACCEPTANCE_FAILED_OR_UNAVAILABLE'
console.log(JSON.stringify(report, null, 2))
if (report.status === 'LIVE_ACCEPTANCE_FAILED_OR_UNAVAILABLE') process.exitCode = 1
