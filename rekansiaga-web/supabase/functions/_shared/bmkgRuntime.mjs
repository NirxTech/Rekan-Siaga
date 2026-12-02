const DAY = 86_400_000
const text = value => String(value ?? '').trim()
const decodeXml = value => text(value).replace(/&(#x[\da-f]+|#\d+|amp|lt|gt|quot|apos);/gi, (_, entity) => {
  if (entity[0] === '#') { const code = entity[1].toLowerCase() === 'x' ? Number.parseInt(entity.slice(2), 16) : Number.parseInt(entity.slice(1), 10); return Number.isInteger(code) && code > 0 && code <= 0x10ffff ? String.fromCodePoint(code) : '' }
  return ({ amp: '&', lt: '<', gt: '>', quot: '"', apos: "'" })[entity.toLowerCase()]
})
const numeric = value => { if (value === null || value === undefined || String(value).trim() === '') return null; const n = Number(value); return Number.isFinite(n) ? n : null }
const iso = value => { const d = new Date(value); return Number.isFinite(+d) ? d.toISOString() : null }
const isoUtc = value => { const source = text(value); return iso(source && !/(?:Z|[+-]\d{2}:?\d{2})$/i.test(source) ? `${source.replace(' ', 'T')}Z` : source) }
const child = (object, key) => object && typeof object === 'object' ? object[key] : undefined
const earthquakeSourceUrls = {
  earthquakes: 'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json',
  felt_earthquakes: 'https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json',
}

export function parseForecastPayload(payload, fetchedAt = new Date().toISOString()) {
  const root = child(payload, 'lokasi')
  const data = child(payload, 'data')
  if (!root || !Array.isArray(data) || !data.length) throw new Error('INVALID_FORECAST')
  const location = { village: text(root.desa), district: text(root.kecamatan), regency: text(root.kotkab), province: text(root.provinsi), adm4: text(root.adm4), timezone: text(root.timezone) }
  if (!/^\d{2}\.\d{2}\.\d{2}\.\d{4}$/.test(location.adm4) || !location.village) throw new Error('INVALID_FORECAST_REGION')
  const rows = data.flatMap(item => Array.isArray(child(item, 'cuaca')) ? item.cuaca.flatMap(day => Array.isArray(day) ? day : []) : [])
  const forecasts = rows.map(row => ({ time: isoUtc(row.utc_datetime), localTime: text(row.local_datetime) || null, temperatureC: numeric(row.t), humidityPercent: numeric(row.hu), description: text(row.weather_desc), windSpeedKmh: numeric(row.ws), windDirection: text(row.wd) || null, cloudPercent: numeric(row.tcc), visibility: text(row.vs_text) || null }))
  if (forecasts.some(row => !row.time || !row.description)) throw new Error('INVALID_FORECAST')
  if (!forecasts.length) throw new Error('INVALID_FORECAST')
  const analysisDate = rows.map(row => isoUtc(row.analysis_date)).filter(Boolean).sort().at(-1)
  return { dataset: 'forecast', source: 'BMKG', sourceUrl: 'https://data.bmkg.go.id/prakiraan-cuaca/', fetchedAt, issuedAt: isoUtc(root.analysis_date) ?? isoUtc(data[0]?.lokasi?.analysis_date) ?? analysisDate ?? null, location, forecasts }
}

function quakeRows(payload) {
  const root = child(payload, 'Infogempa')
  const value = child(root, 'gempa')
  return Array.isArray(value) ? value : value ? [value] : []
}
export function parseEarthquakePayload(payload, fetchedAt = new Date().toISOString(), dataset = 'earthquakes') {
  const rows = quakeRows(payload)
  if (!rows.length) throw new Error('INVALID_EARTHQUAKE')
  const earthquakes = rows.map(row => {
    const coordinateMatch = text(row.Coordinates).match(/^\s*([+-]?[\d.]+)\s*,\s*([+-]?[\d.]+)\s*$/)
    const coordinates = coordinateMatch ? [Number(coordinateMatch[1]), Number(coordinateMatch[2])] : []
    const directionLat = text(row.Lintang).match(/([\d.]+)\s*(LS|LU)?/i)
    const directionLon = text(row.Bujur).match(/([\d.]+)\s*(BB|BT)?/i)
    const latitude = numeric(coordinates[0]) ?? (directionLat ? numeric(directionLat[1]) * (directionLat[2]?.toUpperCase() === 'LS' ? -1 : 1) : null)
    const longitude = numeric(coordinates[1]) ?? (directionLon ? numeric(directionLon[1]) * (directionLon[2]?.toUpperCase() === 'BB' ? -1 : 1) : null)
    const magnitude = numeric(row.Magnitude)
    const dateTime = iso(row.DateTime)
    if (latitude === null || latitude < -90 || latitude > 90 || longitude === null || longitude < -180 || longitude > 180 || magnitude === null || !dateTime) throw new Error('INVALID_EARTHQUAKE')
    return { id: `${dateTime}/${latitude.toFixed(4)}/${longitude.toFixed(4)}`, occurredAt: dateTime, magnitude, depth: text(row.Kedalaman) || null, latitude, longitude, area: text(row.Wilayah), officialStatement: text(row.Potensi) || null, felt: text(row.Dirasakan) || null, shakemapUrl: /^[-\w]+\.jpg$/.test(text(row.Shakemap)) ? `https://static.bmkg.go.id/${text(row.Shakemap)}` : null }
  })
  return { dataset, source: 'BMKG', sourceUrl: earthquakeSourceUrls[dataset], fetchedAt, earthquakes: [...new Map(earthquakes.map(item => [item.id, item])).values()] }
}

function xmlDocument(raw, maxBytes = 2 * 1024 * 1024) {
  if (typeof raw !== 'string' || new TextEncoder().encode(raw).length > maxBytes || /<!\s*(?:DOCTYPE|ENTITY)\b/i.test(raw)) throw new Error('INVALID_XML')
  const tokens = raw.match(/<!--[\s\S]*?-->|<\?[\s\S]*?\?>|<!\[CDATA\[[\s\S]*?\]\]>|<[^>]*>|[^<]+/g)
  if (!tokens) throw new Error('INVALID_XML')
  const root = { name: '#document', children: [], value: '' }, stack = [root]
  for (const token of tokens) {
    if (token.startsWith('<!--') || token.startsWith('<?')) continue
    if (token.startsWith('<![CDATA[')) { stack.at(-1).value += token.slice(9, -3); continue }
    if (token.startsWith('</')) {
      const name = token.slice(2, -1).trim().split(':').at(-1)
      if (stack.length === 1 || stack.at(-1).name !== name) throw new Error('INVALID_XML')
      stack.pop(); continue
    }
    if (token.startsWith('<')) {
      if (token.startsWith('<!')) throw new Error('INVALID_XML')
      const match = /^<\s*([\w:.-]+)(?:\s[^<>]*?)?\s*(\/?)>$/.exec(token)
      if (!match) throw new Error('INVALID_XML')
      const node = { name: match[1].split(':').at(-1), children: [], value: '' }
      stack.at(-1).children.push(node)
      if (!match[2]) stack.push(node)
      continue
    }
    stack.at(-1).value += decodeXml(token)
  }
  if (stack.length !== 1 || root.children.length !== 1) throw new Error('INVALID_XML')
  return root.children[0]
}
const nodes = (node, name) => node.children.flatMap(item => item.name === name ? [item] : nodes(item, name))
const first = (node, name) => nodes(node, name)[0]
const value = (node, name) => text(first(node, name)?.value)
const direct = (node, name) => node.children.filter(item => item.name === name)
const directValue = (node, name) => text(direct(node, name)[0]?.value)

export function parseNowcastRss(raw, fetchedAt = new Date().toISOString()) {
  const root = xmlDocument(raw, 1024 * 1024)
  if (!['rss', 'RDF'].includes(root.name)) throw new Error('INVALID_RSS')
  const items = nodes(root, 'item').map(item => {
    const url = value(item, 'link')
    if (!/^https:\/\/www\.bmkg\.go\.id\/alerts\/nowcast\/id\/[A-Za-z0-9_-]+_alert\.xml$/.test(url)) return null
    return { id: url.slice(url.lastIndexOf('/') + 1), title: value(item, 'title'), description: value(item, 'description'), sourceUpdatedAt: iso(value(item, 'pubDate')), detailUrl: url }
  }).filter(item => item?.title && item.sourceUpdatedAt)
  const unique = [...new Map(items.sort((a, b) => Date.parse(a.sourceUpdatedAt) - Date.parse(b.sourceUpdatedAt)).map(item => [item.id, item])).values()]
    .sort((a, b) => Date.parse(b.sourceUpdatedAt) - Date.parse(a.sourceUpdatedAt))
  return { dataset: 'weather_alerts', source: 'BMKG', sourceUrl: 'https://www.bmkg.go.id/alerts/nowcast/id', fetchedAt, alerts: unique }
}

export function parseCapAlert(raw, fetchedAt = new Date().toISOString()) {
  const root = xmlDocument(raw)
  if (root.name !== 'alert') throw new Error('INVALID_CAP')
  const status = value(root, 'status'), messageType = value(root, 'msgType'), scope = value(root, 'scope')
  const info = direct(root, 'info').find(item => /^id(?:-|$)/i.test(directValue(item, 'language'))) ?? direct(root, 'info')[0]
  if (!info) throw new Error('INVALID_CAP')
  const effective = iso(value(info, 'effective') || value(info, 'onset'))
  const expires = iso(value(info, 'expires'))
  const sent = iso(value(root, 'sent'))
  const id = value(root, 'identifier'), sender = value(root, 'sender')
  if (!id || !sender || !sent || !expires) throw new Error('INVALID_CAP')
  const test = status !== 'Actual' || ['Test', 'Exercise', 'Ack', 'Error'].includes(messageType) || scope !== 'Public'
  const areas = direct(info, 'area').map(area => ({ description: directValue(area, 'areaDesc'), polygon: direct(area, 'polygon').map(item => text(item.value)).filter(Boolean), geocode: direct(area, 'geocode').map(item => ({ name: directValue(item, 'valueName'), value: directValue(item, 'value') })).filter(item => item.name && item.value) }))
  const lifecycle = test ? 'test' : messageType === 'Cancel' ? 'cancelled' : new Date(expires).getTime() <= Date.parse(fetchedAt) ? 'expired' : effective && Date.parse(effective) > Date.parse(fetchedAt) ? 'scheduled' : 'active'
  return { dataset: 'weather_alert_detail', source: 'BMKG', sourceUrl: value(info, 'web') || '', fetchedAt, id, sender, references: value(root, 'references') || null, sent, status, messageType, scope, test, lifecycle, senderName: value(info, 'senderName'), event: value(info, 'event'), headline: value(info, 'headline'), description: value(info, 'description'), severity: value(info, 'severity'), urgency: value(info, 'urgency'), certainty: value(info, 'certainty'), effective, expires, areas }
}

export function parseCapReferences(references) {
  return text(references).split(/\s+/).filter(Boolean).flatMap(reference => {
    const fields = reference.split(',')
    const sent = fields.length === 3 ? iso(fields[2]) : null
    return fields[0] && fields[1] && sent ? [{ sender: fields[0], id: fields[1], sent }] : []
  })
}

export function parseOfficialPayload(dataset, payload, fetchedAt) {
  if (dataset === 'forecast') return parseForecastPayload(payload, fetchedAt)
  if (dataset === 'earthquakes' || dataset === 'felt_earthquakes') return parseEarthquakePayload(payload, fetchedAt, dataset)
  throw new Error('UNKNOWN_DATASET')
}
