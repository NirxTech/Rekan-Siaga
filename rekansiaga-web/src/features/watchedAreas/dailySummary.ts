import type { WatchedArea } from './watchedAreaStore'
import type { WatchedAreaSnapshot } from './rekanpantauReader'

export type SummaryCategory = 'forecast' | 'official_alert' | 'regional_cap' | 'earthquake' | 'published_event'
export type DailySummarySection = {
  category: SummaryCategory
  title: string
  text: string
  source: string
  sourceStatus: string
  freshness: string
  checkedAt: string | null
  sourceUrl: string | null
  messageIds: string[]
}
export type WatchedAreaSummary = {
  areaId: string
  regionId: string
  label: string
  regionCode: string
  regionName: string
  locationOrigin: WatchedArea['location_origin']
  checkedAt: string
  sections: DailySummarySection[]
}
export type RegionalDailySummary = { checkedAt: string; sections: DailySummarySection[]; limitations: string[] }
export type RekanPantauDailySummary = { snapshotAt: string; areas: WatchedAreaSummary[]; regional: RegionalDailySummary }

const statusIsFresh = (source: { status: string; freshness: string }) => source.status === 'available' && source.freshness === 'fresh'
const sourceMessage = (source: { status: string; freshness: string }) => {
  if (statusIsFresh(source)) return 'Sumber berhasil dibaca pada snapshot ini.'
  if (source.status === 'stale' || source.freshness === 'stale') return 'Sumber stale; informasi terkini belum terkonfirmasi.'
  if (source.status === 'empty') return 'Feed berhasil dibaca tetapi tidak mengembalikan item yang cocok; ini bukan bukti bahwa kejadian tidak ada.'
  if (source.status === 'not_covered') return 'Sumber tidak mencakup tingkat wilayah yang dipilih.'
  if (source.status === 'partial') return 'Sebagian feed wilayah berhasil dibaca; ringkasan regional mungkin tidak lengkap.'
  return 'Sumber tidak tersedia atau statusnya tidak diketahui; informasi terkini belum terkonfirmasi.'
}
const formatWib = (value: string | null) => {
  if (!value) return 'tidak tersedia'
  const parts = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Jakarta', day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).formatToParts(new Date(value))
  const part = (type: string) => parts.find(item => item.type === type)?.value ?? ''
  return `${part('day')}/${part('month')}/${part('year')} ${part('hour')}:${part('minute')} WIB`
}
function section(category: SummaryCategory, title: string, text: string, source: { status: string; freshness: string; fetchedAt: string; sourceUrl: string }, messageIds: string[] = []): DailySummarySection {
  return { category, title, text, source: (source as { source?: string }).source ?? 'unknown', sourceStatus: source.status, freshness: source.freshness, checkedAt: source.fetchedAt, sourceUrl: source.sourceUrl || null, messageIds: [...new Set(messageIds)].sort() }
}
function areaSummary(area: WatchedArea, readout: WatchedAreaSnapshot['areas'][number] | undefined, snapshotAt: string): WatchedAreaSummary {
  const missing = { status: 'unavailable', freshness: 'unknown', fetchedAt: snapshotAt, sourceUrl: '', source: 'unknown' }
  if (!readout) {
    const text = 'Snapshot tidak memuat wilayah pantauan ini; ringkasan belum dapat dibuat.'
    return { areaId: area.id, regionId: area.region_id, label: area.label, regionCode: area.region_code, regionName: area.region_name, locationOrigin: area.location_origin, checkedAt: snapshotAt, sections: [
      section('forecast', 'Prakiraan BMKG', text, missing), section('official_alert', 'Peringatan resmi aktif', text, missing), section('regional_cap', 'Konteks CAP regional', text, missing), section('earthquake', 'Gempa regional', text, missing), section('published_event', 'Kejadian terbit', text, missing),
    ] }
  }
  const { forecast, warnings, earthquakes, events } = readout
  const forecastText = forecast.status === 'not_covered' || forecast.coverage === 'ADM4_REQUIRED'
    ? `Prakiraan spesifik untuk ${area.region_name} belum tersedia pada tingkat wilayah yang dipilih. Pilih desa/nagari yang memiliki pemetaan ADM4 untuk melihat prakiraan yang sesuai.`
    : !statusIsFresh(forecast) ? `Prakiraan BMKG belum dapat dipastikan. ${sourceMessage(forecast)}`
      : forecast.items.length === 0 ? 'Feed prakiraan BMKG berhasil dibaca tetapi tidak mengembalikan waktu prakiraan untuk ADM4 ini.'
        : `Prakiraan BMKG tersedia untuk ${forecast.location?.village ?? area.region_name}, ${forecast.location?.district ?? area.region_name}, ${forecast.location?.regency ?? area.region_name}: ${forecast.items.length} waktu prakiraan; ${forecast.items[0].description}, suhu ${forecast.items[0].temperatureC ?? 'tidak tersedia'}°C.`
  const activeWarnings = statusIsFresh(warnings) ? warnings.items.filter(item => {
    const defensive = item as typeof item & { test?: boolean; messageType?: string }
    return item.lifecycle === 'active' && defensive.test !== true && defensive.messageType !== 'Cancel' && Date.parse(item.expiresAt) > Date.parse(snapshotAt) && (!item.effectiveAt || Date.parse(item.effectiveAt) <= Date.parse(snapshotAt))
  }) : []
  const direct = activeWarnings.filter(item => item.relevance === 'DIRECT_MATCH')
  const contextual = activeWarnings.filter(item => ['PARTIAL_INTERSECTION', 'REGIONAL_CONTEXT', 'UPSTREAM_RELEVANCE'].includes(item.relevance))
  const directText = !statusIsFresh(warnings) ? `Status peringatan lokal belum terkonfirmasi. ${sourceMessage(warnings)}`
    : direct.length ? direct.map(item => `${item.title} (severity ${item.severity}; urgency ${item.urgency}; certainty ${item.certainty}; ${item.relevance === 'DIRECT_MATCH' ? 'cocok langsung' : 'irisan sebagian'}).`).join(' ')
      : 'Feed CAP berhasil dibaca; tidak ada peringatan aktif yang cocok langsung pada snapshot ini. Ketiadaan peringatan bukan pernyataan wilayah aman.'
  const regionalText = !statusIsFresh(warnings) ? `Konteks CAP regional belum terkonfirmasi. ${sourceMessage(warnings)}`
    : contextual.length ? contextual.map(item => `${item.title} (${item.relevance === 'REGIONAL_CONTEXT' ? 'konteks regional' : 'relevansi hulu'}; message ${item.id}).`).join(' ')
      : 'Feed CAP berhasil dibaca; tidak ada peringatan tingkat regional yang dikembalikan untuk wilayah ini.'
  const quakeItems = statusIsFresh(earthquakes) ? earthquakes.items : []
  const quakeText = !statusIsFresh(earthquakes) ? `Konteks gempa regional belum terkonfirmasi. ${sourceMessage(earthquakes)}`
    : quakeItems.length ? `Feed gempa regional mengembalikan ${quakeItems.length} item dalam cakupan Sumatera Barat. ${quakeItems.slice(0, 3).map(item => `M ${item.magnitude.toFixed(1)} ${item.area} pada ${formatWib(item.occurredAt)}.`).join(' ')} Ini konteks episentrum, bukan bukti dampak lokal.`
      : 'Feed gempa regional berhasil dibaca; tidak ada item dalam cakupan feed pada snapshot ini. Ini bukan penilaian aman.'
  const eventItems = statusIsFresh(events) ? events.items.filter(item => item.verificationStatus === 'source_confirmed' || item.verificationStatus === 'staff_verified') : []
  const eventText = events.status === 'empty' && events.freshness === 'fresh' ? 'Feed kejadian terbit tidak mengembalikan item untuk wilayah ini; daftar kosong bukan bukti bahwa bencana tidak terjadi.'
    : !statusIsFresh(events) ? `Kejadian terbit belum dapat dipastikan. ${sourceMessage(events)}`
    : eventItems.length ? `Feed kejadian terbit mengembalikan ${eventItems.length} item untuk wilayah ini: ${eventItems.slice(0, 3).map(item => `${item.title} (${item.regionName}; ${item.verificationStatus}).`).join(' ')}`
      : 'Feed kejadian terbit tidak mengembalikan item untuk wilayah ini; daftar kosong bukan bukti bahwa bencana tidak terjadi.'
  return {
    areaId: area.id, regionId: area.region_id, label: area.label, regionCode: area.region_code, regionName: area.region_name,
    locationOrigin: area.location_origin, checkedAt: snapshotAt,
    sections: [
      section('forecast', 'Prakiraan BMKG', forecastText, forecast),
      section('official_alert', 'Peringatan resmi aktif', directText, warnings, direct.map(item => `BMKG_CAP:${item.id}`)),
      section('regional_cap', 'Konteks CAP regional', regionalText, warnings, contextual.map(item => `BMKG_CAP:${item.id}`)),
      section('earthquake', 'Gempa regional', quakeText, earthquakes),
      section('published_event', 'Kejadian terbit', eventText, events),
    ],
  }
}

function aggregateSource(sources: Array<{ status: string; freshness: string; fetchedAt: string; sourceUrl: string }>, snapshotAt: string) {
  if (!sources.length) return { status: 'unavailable', freshness: 'unknown', fetchedAt: snapshotAt, sourceUrl: '' }
  if (sources.some(source => source.status === 'stale' || source.freshness === 'stale')) return { ...sources[0], status: 'stale', freshness: 'stale' }
  const invalid = sources.filter(source => source.freshness !== 'fresh' || !['available', 'empty', 'not_covered'].includes(source.status))
  if (invalid.length) return { ...sources[0], status: invalid.length < sources.length ? 'partial' : 'unavailable', freshness: 'unknown' }
  if (sources.every(source => source.status === 'not_covered')) return { ...sources[0], status: 'not_covered', freshness: 'fresh' }
  if (sources.some(source => source.status === 'not_covered')) return { ...sources[0], status: 'partial', freshness: 'fresh' }
  if (sources.some(source => source.status === 'available')) return { ...sources[0], status: 'available', freshness: 'fresh' }
  return { ...sources[0], status: 'empty', freshness: 'fresh' }
}

export function buildRekanPantauDailySummary(snapshot: WatchedAreaSnapshot, areas: WatchedArea[]): RekanPantauDailySummary {
  const readouts = new Map(snapshot.areas.map(row => [row.areaId, row]))
  const perArea = areas.map(area => areaSummary(area, readouts.get(area.id), snapshot.snapshotAt))
  const warnings = snapshot.areas.flatMap(readout => statusIsFresh(readout.warnings) ? readout.warnings.items.filter(item => {
    const defensive = item as typeof item & { test?: boolean; messageType?: string }
    return item.lifecycle === 'active' && defensive.test !== true && defensive.messageType !== 'Cancel' && Date.parse(item.expiresAt) > Date.parse(snapshot.snapshotAt) && (!item.effectiveAt || Date.parse(item.effectiveAt) <= Date.parse(snapshot.snapshotAt))
  }).map(item => ({ ...item, areaId: readout.areaId })) : [])
  const warningGroups = new Map<string, typeof warnings>()
  for (const item of warnings) warningGroups.set(item.id, [...(warningGroups.get(item.id) ?? []), item])
  const capGroups = [...warningGroups.entries()].sort(([a], [b]) => a.localeCompare(b))
  const capSource = aggregateSource(snapshot.areas.map(row => row.warnings), snapshot.snapshotAt)
  const knownCapText = capGroups.map(([id, items]) => `${items[0].title} (message BMKG_CAP:${id}; ${[...new Set(items.map(item => item.relevance))].sort().join(', ')}; terpantau pada ${[...new Set(items.map(item => areas.find(area => area.id === item.areaId)?.region_name ?? item.areaId))].sort().join(', ')}).`).join(' ')
  const capText = !statusIsFresh(capSource) ? `Daftar peringatan regional belum lengkap atau terkini belum terkonfirmasi. ${sourceMessage(capSource)}${knownCapText ? ` Peringatan yang terkonfirmasi dalam snapshot: ${knownCapText}` : ''}`
    : capGroups.length ? knownCapText
      : 'Feed CAP berhasil dibaca untuk wilayah pantauan; tidak ada peringatan aktif yang dikembalikan. Ini bukan pernyataan bahwa Sumatera Barat aman.'
  const quakeRows = snapshot.areas.flatMap(row => statusIsFresh(row.earthquakes) ? row.earthquakes.items : [])
  const uniqueQuakes = [...new Map(quakeRows.map(item => [item.id, item])).values()].sort((a, b) => Date.parse(b.occurredAt) - Date.parse(a.occurredAt) || a.id.localeCompare(b.id))
  const quakeSource = aggregateSource(snapshot.areas.map(row => row.earthquakes), snapshot.snapshotAt)
  const eventRows = snapshot.areas.flatMap(row => statusIsFresh(row.events) ? row.events.items.filter(item => item.verificationStatus === 'source_confirmed' || item.verificationStatus === 'staff_verified').map(item => ({ ...item, areaId: row.areaId })) : [])
  const uniqueEvents = [...new Map(eventRows.map(item => [item.id, item])).values()].sort((a, b) => Date.parse(b.updatedAt) - Date.parse(a.updatedAt) || a.id.localeCompare(b.id))
  const eventSource = aggregateSource(snapshot.areas.map(row => row.events), snapshot.snapshotAt)
  const forecastRows = snapshot.areas.filter(row => statusIsFresh(row.forecast) && row.forecast.coverage === 'ONE_ADM4' && row.forecast.adm4 === row.region.code)
  const forecastSource = aggregateSource(snapshot.areas.map(row => row.forecast), snapshot.snapshotAt)
  const limitations = ['Ringkasan ini hanya mencakup wilayah pantauan yang ada pada snapshot, bukan sensus seluruh Sumatera Barat.', 'Prakiraan BMKG hanya dipakai untuk kode ADM4 yang cocok persis; satu desa/nagari tidak mewakili seluruh kabupaten/kota.', 'Gempa disajikan sebagai konteks episentrum regional, bukan dampak lokal.']
  const regional: DailySummarySection[] = [
    section('forecast', 'Cakupan prakiraan', forecastSource.freshness !== 'fresh' ? `Cakupan prakiraan belum terkini terkonfirmasi. ${sourceMessage(forecastSource)}` : `Prakiraan BMKG dengan cakupan ADM4 persis tersedia untuk ${forecastRows.length} dari ${snapshot.areas.length} wilayah pada snapshot. Ini bukan cakupan seluruh provinsi.`, forecastSource),
    section('official_alert', 'Peringatan resmi aktif pada wilayah pantauan', capText, capSource, capGroups.map(([id]) => `BMKG_CAP:${id}`)),
    section('earthquake', 'Gempa regional Sumatera Barat', !statusIsFresh(quakeSource) ? `Konteks gempa belum terkini terkonfirmasi. ${sourceMessage(quakeSource)}` : uniqueQuakes.length ? `Feed mengembalikan ${uniqueQuakes.length} gempa dalam cakupan regional: ${uniqueQuakes.slice(0, 3).map(item => `M ${item.magnitude.toFixed(1)} ${item.area} pada ${formatWib(item.occurredAt)}.`).join(' ')} Konteks episentrum, bukan bukti dampak lokal.` : 'Feed gempa regional berhasil dibaca; tidak ada item dalam cakupan feed pada snapshot. Ini bukan penilaian aman.', quakeSource),
    section('published_event', 'Kejadian terbit di wilayah pantauan', eventSource.status === 'empty' && eventSource.freshness === 'fresh' ? 'Feed kejadian terbit tidak mengembalikan item pada wilayah pantauan; daftar kosong bukan bukti tidak ada bencana.' : !statusIsFresh(eventSource) ? `Daftar kejadian belum terkini terkonfirmasi. ${sourceMessage(eventSource)}` : uniqueEvents.length ? `Feed kejadian terbit mengembalikan ${uniqueEvents.length} item pada wilayah pantauan: ${uniqueEvents.slice(0, 3).map(item => `${item.title} (${item.regionName}; ${item.verificationStatus}).`).join(' ')}` : 'Feed kejadian terbit tidak mengembalikan item pada wilayah pantauan; daftar kosong bukan bukti tidak ada bencana.', eventSource),
  ]
  return { snapshotAt: snapshot.snapshotAt, areas: perArea, regional: { checkedAt: snapshot.snapshotAt, sections: regional, limitations } }
}

export { formatWib as formatSummaryWib }
