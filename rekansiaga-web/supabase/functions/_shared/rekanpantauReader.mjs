const LEVEL_DEPTH = { province: 1, regency_city: 2, district: 3, village: 4 }
const CODE_SHAPES = [/^\d{2}$/, /^\d{2}\.\d{2}$/, /^\d{2}\.\d{2}\.\d{2}$/, /^\d{2}\.\d{2}\.\d{2}\.\d{4}$/]
const FRESHNESS = new Set(['fresh', 'stale'])
const MAX_AREAS = 5
const REGIONAL_BOUNDS = { minLatitude: -3.8, maxLatitude: 1.4, minLongitude: 97.5, maxLongitude: 102.6 }

export function validateWatchedAreas(value) {
  if (!value || typeof value !== 'object' || !Array.isArray(value.areas) || value.areas.length < 1 || value.areas.length > MAX_AREAS) throw new Error('INVALID_AREAS')
  const ids = new Set(), codes = new Set()
  return value.areas.map(area => {
    if (!area || typeof area !== 'object') throw new Error('INVALID_AREA')
    const { id, region_id: regionId, region_code: regionCode, admin_level: adminLevel } = area
    if (typeof id !== 'string' || !/^[0-9a-f-]{36}$/i.test(id) || ids.has(id)) throw new Error('INVALID_AREA_ID')
    if (typeof regionId !== 'string' || !/^[0-9a-f-]{36}$/i.test(regionId)) throw new Error('INVALID_REGION_ID')
    const depth = LEVEL_DEPTH[adminLevel]
    if (!depth || typeof regionCode !== 'string' || !CODE_SHAPES[depth - 1].test(regionCode) || !regionCode.startsWith('13') || codes.has(regionCode)) throw new Error('INVALID_REGION_CODE')
    ids.add(id); codes.add(regionCode)
    return { id, regionId, regionCode, adminLevel }
  })
}

export function capRelevance(cap, path) {
  if (!cap || cap.test || cap.status !== 'Actual' || cap.scope !== 'Public' || cap.messageType === 'Cancel') return 'none'
  const regionCode = path.at(-1)?.code
  if (!regionCode) return 'none'
  const adminCodes = (cap.areas ?? []).flatMap(area => (area.geocode ?? []).map(item => item.value).filter(code => /^\d{2}(?:\.\d{2}){0,2}(?:\.\d{4})?$/.test(code)))
  if (adminCodes.length) {
    let strongest = 'none'
    for (const code of adminCodes) {
      if (code === regionCode) return 'direct'
      if (regionCode.startsWith(`${code}.`)) {
        if (code === '13') strongest = strongest === 'direct' ? strongest : 'regional_context'
        else strongest = 'direct'
      } else if (code.startsWith(`${regionCode}.`)) strongest = 'partial_intersection'
    }
    return strongest
  }

  const areaNames = (cap.areas ?? []).flatMap(area => area.description.split(/[,;/|]+/).map(normalizeName))
  const province = path[0]?.name
  for (let i = path.length - 1; i > 0; i--) {
    const item = path[i]
    const prefix = item.region_type === 'city' ? 'kota' : item.region_type === 'regency' ? 'kabupaten' : ''
    const aliases = new Set([normalizeName(item.name), prefix ? `${prefix} ${normalizeName(item.name)}` : ''])
    if (areaNames.some(name => aliases.has(name))) return i === path.length - 1 ? 'direct' : 'partial_intersection'
  }
  if (areaNames.some(name => name === normalizeName(province))) {
    const includesSpecificArea = areaNames.some(name => name !== normalizeName(province))
    if (regionCode !== '13') return includesSpecificArea ? 'none' : 'regional_context'
    return includesSpecificArea ? 'partial_intersection' : 'direct'
  }
  return 'none'
}

export function isRegionalEarthquake(item) {
  return Number.isFinite(item?.latitude) && Number.isFinite(item?.longitude)
    && item.latitude >= REGIONAL_BOUNDS.minLatitude && item.latitude <= REGIONAL_BOUNDS.maxLatitude
    && item.longitude >= REGIONAL_BOUNDS.minLongitude && item.longitude <= REGIONAL_BOUNDS.maxLongitude
}

export async function buildRekanPantauSnapshot(input, dependencies) {
  const areas = validateWatchedAreas(input)
  const snapshotAt = dependencies.now?.() ?? new Date().toISOString()
  const pathResults = await mapLimit(areas, 3, async area => {
    try {
      const path = await dependencies.getRegionPath(area.regionId)
      validateRegionPath(area, path)
      return { area, path }
    } catch {
      return { area, path: null }
    }
  })

  const [quakeResult, capResult] = await Promise.allSettled([
    dependencies.getBmkg('earthquakes'),
    dependencies.getBmkg('weather_alerts'),
  ])
  const forecastCodes = [...new Set(pathResults.filter(row => row.path && row.area.adminLevel === 'village').map(row => row.area.regionCode))]
  const forecastResults = new Map(await Promise.all(forecastCodes.map(async code => {
    try { return [code, { value: await dependencies.getBmkg('forecast', code) }] }
    catch { return [code, { error: true }] }
  })))

  const eventResults = await mapLimit(pathResults, 3, async row => {
    if (!row.path) return { error: true }
    try { return { value: await dependencies.getPublicEvents(row.area.regionCode) } }
    catch { return { error: true } }
  })

  const earthquakeFeed = quakeResult.status === 'fulfilled' ? quakeResult.value : null
  const alertFeed = capResult.status === 'fulfilled' ? capResult.value : null
  const earthquakes = sourceResult(earthquakeFeed, quakeResult.status === 'rejected' ? 'SOURCE_UNAVAILABLE' : null, snapshotAt)
  const regionalEarthquakes = earthquakes.status === 'available' || earthquakes.status === 'empty'
    ? earthquakes.items.filter(isRegionalEarthquake).map(item => ({ ...item, relevance: 'REGIONAL_CONTEXT' }))
    : []

  const output = pathResults.map((row, index) => {
    const { area, path } = row
    const forecast = !path ? unavailableSource('BMKG', snapshotAt, 'REGION_UNAVAILABLE')
      : area.adminLevel !== 'village' ? notCoveredForecast(snapshotAt)
        : forecastResults.get(area.regionCode)?.error ? unavailableSource('BMKG', snapshotAt, 'SOURCE_UNAVAILABLE')
          : normalizeForecast(forecastResults.get(area.regionCode).value, area.regionCode, snapshotAt)
    const warnings = normalizeAlerts(alertFeed, capResult.status === 'rejected' ? 'SOURCE_UNAVAILABLE' : null, path, snapshotAt)
    const events = normalizeEvents(eventResults[index], snapshotAt)
    return {
      areaId: area.id,
      region: path ? {
        id: area.regionId,
        code: area.regionCode,
        name: path.map(item => item.name).join(', '),
        adminLevel: area.adminLevel,
        path: path.map(item => ({ id: item.id, code: item.code, name: item.name, adminLevel: normalizeLevel(item.region_type) })),
      } : { id: area.regionId, code: area.regionCode, name: '', adminLevel: area.adminLevel, path: [] },
      forecast,
      warnings,
      earthquakes: {
        ...earthquakes,
        items: regionalEarthquakes,
        coverage: 'SUMBAR_CONTEXT_BOUNDING_BOX',
        coverageNote: 'Konteks regional geografis; bukan batas administrasi atau penilaian dampak lokal.',
      },
      events,
    }
  })
  return { schemaVersion: 1, snapshotAt, areas: output }
}

function validateRegionPath(area, path) {
  if (!Array.isArray(path) || path.length !== LEVEL_DEPTH[area.adminLevel] || path[0]?.code !== '13' || path.at(-1)?.id !== area.regionId || path.at(-1)?.code !== area.regionCode) throw new Error('REGION_PATH_INVALID')
  for (let index = 1; index < path.length; index++) {
    if (path[index].parent_id !== path[index - 1].id || !path[index].code.startsWith(`${path[index - 1].code}.`)) throw new Error('REGION_PATH_INVALID')
  }
}

function sourceResult(feed, error, snapshotAt) {
  if (error || !feed) return { status: 'unavailable', freshness: 'unknown', source: 'BMKG', sourceUrl: '', fetchedAt: snapshotAt, errorCode: error ?? 'SOURCE_UNAVAILABLE', items: [] }
  const freshness = FRESHNESS.has(feed.freshness) ? feed.freshness : 'unknown'
  const rows = Array.isArray(feed.earthquakes) ? feed.earthquakes : []
  return { status: freshness === 'stale' ? 'stale' : freshness !== 'fresh' ? 'unavailable' : rows.length ? 'available' : 'empty', freshness, source: 'BMKG', sourceUrl: feed.sourceUrl ?? '', fetchedAt: feed.fetchedAt ?? snapshotAt, errorCode: freshness === 'fresh' || freshness === 'stale' ? null : 'INVALID_FRESHNESS', items: freshness === 'fresh' ? rows : [] }
}

function normalizeAlerts(feed, error, path, snapshotAt) {
  if (error || !feed) return { status: 'unavailable', freshness: 'unknown', source: 'BMKG', sourceUrl: '', fetchedAt: snapshotAt, errorCode: error ?? 'SOURCE_UNAVAILABLE', items: [] }
  const freshness = FRESHNESS.has(feed.freshness) ? feed.freshness : 'unknown'
  if (freshness !== 'fresh' || !path) return { status: freshness === 'stale' ? 'stale' : 'unavailable', freshness, source: 'BMKG', sourceUrl: feed.sourceUrl ?? '', fetchedAt: feed.fetchedAt ?? snapshotAt, errorCode: path ? freshness === 'fresh' || freshness === 'stale' ? null : 'INVALID_FRESHNESS' : 'REGION_UNAVAILABLE', omittedCount: feed.omittedCount ?? 0, items: [] }
  const items = (Array.isArray(feed.alerts) ? feed.alerts : []).flatMap(row => {
    const cap = row.cap
    if (!cap || cap.freshness !== 'fresh' || cap.test || cap.status !== 'Actual' || cap.scope !== 'Public' || cap.messageType === 'Cancel' || cap.lifecycle !== 'active' || Date.parse(cap.expires) <= Date.parse(snapshotAt)) return []
    const relevance = capRelevance(cap, path)
    if (relevance === 'none') return []
    return [{
      id: cap.id, title: cap.headline || row.title, description: cap.description || row.description,
      publisher: cap.senderName || 'BMKG', sourceUrl: cap.sourceUrl || row.detailUrl,
      sourceUpdatedAt: row.sourceUpdatedAt, sentAt: cap.sent, effectiveAt: cap.effective,
      expiresAt: cap.expires, severity: cap.severity, urgency: cap.urgency,
      certainty: cap.certainty, lifecycle: cap.lifecycle,
      areaDescriptions: (cap.areas ?? []).map(area => area.description),
      relevance: ({ direct: 'DIRECT_MATCH', partial_intersection: 'PARTIAL_INTERSECTION', regional_context: 'REGIONAL_CONTEXT' })[relevance],
    }]
  })
  return { status: items.length ? 'available' : 'empty', freshness, source: 'BMKG', sourceUrl: feed.sourceUrl ?? '', fetchedAt: feed.fetchedAt ?? snapshotAt, errorCode: null, omittedCount: feed.omittedCount ?? 0, items }
}

function normalizeForecast(value, code, snapshotAt) {
  if (!value || value.location?.adm4 !== code || !Array.isArray(value.forecasts)) return unavailableSource('BMKG', snapshotAt, 'ADM4_MISMATCH')
  const freshness = FRESHNESS.has(value.freshness) ? value.freshness : 'unknown'
  if (freshness === 'unknown') return unavailableSource('BMKG', snapshotAt, 'INVALID_FRESHNESS')
  return {
    status: freshness === 'stale' ? 'stale' : value.forecasts.length ? 'available' : 'empty',
    freshness, source: 'BMKG', sourceUrl: value.sourceUrl ?? '', fetchedAt: value.fetchedAt ?? snapshotAt,
    issuedAt: value.issuedAt ?? null, adm4: code,
    coverage: 'ONE_ADM4', location: value.location,
    items: freshness === 'fresh' ? value.forecasts : [], errorCode: null,
  }
}

function normalizeEvents(result, snapshotAt) {
  if (result?.error || !result?.value || !Array.isArray(result.value.items)) return { status: 'unavailable', freshness: 'unknown', source: 'RekanSiaga', sourceUrl: '', fetchedAt: snapshotAt, errorCode: 'SOURCE_UNAVAILABLE', items: [] }
  const items = result.value.items.filter(item => ['source_confirmed', 'staff_verified'].includes(item.verification_status)).map(item => ({
    id: item.id, title: item.title, description: item.description ?? '', disasterType: item.disaster_type,
    eventStatus: item.event_status, verificationStatus: item.verification_status,
    regionName: item.regions?.name ?? 'Wilayah belum tersedia', regionCode: item.regions?.code ?? null,
    publishedAt: null,
    occurredAt: item.occurred_at ?? null, sourceUpdatedAt: item.source_updated_at ?? null,
    updatedAt: item.updated_at, publisher: item.data_sources?.name ?? 'Sumber belum tersedia',
    sourceType: item.data_sources?.source_type ?? '', sourceUrl: item.data_sources?.official_url ?? null,
    locations: (Array.isArray(item.event_locations) ? item.event_locations : []).map(location => ({ id: location.id, label: location.label, isPrimary: location.is_primary })),
    relevance: 'DIRECT_MATCH',
  }))
  return { status: items.length ? 'available' : 'empty', freshness: 'fresh', source: 'RekanSiaga', sourceUrl: '', fetchedAt: snapshotAt, errorCode: null, latestUpdatedAt: result.value.updated_at ?? null, items }
}

function unavailableSource(source, snapshotAt, errorCode) {
  return { status: 'unavailable', freshness: 'unknown', source, sourceUrl: '', fetchedAt: snapshotAt, errorCode, items: [] }
}

function notCoveredForecast(snapshotAt) {
  return { status: 'not_covered', freshness: 'unknown', source: 'BMKG', sourceUrl: 'https://data.bmkg.go.id/prakiraan-cuaca/', fetchedAt: snapshotAt, issuedAt: null, adm4: null, coverage: 'ADM4_REQUIRED', location: null, errorCode: null, items: [] }
}

function normalizeLevel(value) {
  return value === 'province' ? 'province' : value === 'regency' || value === 'city' ? 'regency_city' : value
}

function normalizeName(value) { return String(value ?? '').toLocaleLowerCase('id-ID').replace(/\bkabupaten administrasi\b/g, 'kabupaten').replace(/\bkab\.?\s+/g, 'kabupaten ').replace(/\s+/g, ' ').trim() }

async function mapLimit(items, limit, work) {
  const output = Array(items.length)
  let cursor = 0
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (cursor < items.length) { const index = cursor++; output[index] = await work(items[index], index) }
  }))
  return output
}
