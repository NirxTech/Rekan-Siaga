import { useEffect, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { ExternalLink, RefreshCw, TriangleAlert } from 'lucide-react'
import { Card } from '../../components/ui/Card'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { SourceAttribution } from '../../components/shared/SourceAttribution'
import { formatDate } from '../../lib/publicFormatting'
import { getOfficialData, type OfficialCapAlert } from './officialDataService'
import { RegionSelector } from '../regions/RegionSelector'
import type { MonitoringRegion } from '../regions/RegionalMonitoringSelector'
import { capRelevance, westSumatraEarthquakes } from './regionalRelevance'
import { MotionReveal } from '../../components/motion/MotionComponents'

function Freshness({ value }: { value: 'fresh' | 'stale' }) { return <Badge tone={value === 'fresh' ? 'success' : 'warning'}>{value === 'fresh' ? 'Sumber berhasil diperbarui' : 'Data tersimpan; sumber belum berhasil diperbarui'}</Badge> }
const forecastPreferenceKey = 'rekansiaga.forecast-region.v1'
type ForecastPreference = { regionId: string; regionCode: string; adm4: string }
const sumbarRegionCode = /^(?:13|13\.\d{2}|13\.\d{2}\.\d{2}|13\.\d{2}\.\d{2}\.\d{4})$/
function readForecastPreference(): ForecastPreference | null {
  try {
    if (typeof localStorage === 'undefined') return null
    const value = JSON.parse(localStorage.getItem(forecastPreferenceKey) ?? 'null') as Partial<ForecastPreference> | null
    const regionCode = typeof value?.regionCode === 'string' ? value.regionCode : value?.adm4
    if (!value || typeof value.regionId !== 'string' || typeof regionCode !== 'string' || !sumbarRegionCode.test(regionCode)) return null
    const adm4 = typeof value.adm4 === 'string' && value.adm4 === regionCode && /^13\.\d{2}\.\d{2}\.\d{4}$/.test(value.adm4) ? value.adm4 : ''
    return { regionId: value.regionId, regionCode, adm4 }
  } catch { return null }
}
function CapDetails({ alert }: { alert: OfficialCapAlert }) {
  const state = alert.lifecycle
  return <div className="official-data__cap">
    <Badge tone={state === 'active' ? 'danger' : 'neutral'}>{state === 'active' ? 'Peringatan aktif menurut CAP' : state === 'scheduled' ? 'Terjadwal menurut CAP' : 'Tidak aktif menurut CAP'}</Badge>
    <p><strong>Severity BMKG:</strong> {alert.severity || 'tidak tersedia'} · <strong>Urgency:</strong> {alert.urgency || 'tidak tersedia'} · <strong>Certainty:</strong> {alert.certainty || 'tidak tersedia'}</p>
    {alert.description && <p>{alert.description}</p>}
    <p>Berlaku: {alert.effective ? formatDate(alert.effective) : 'waktu mulai tidak tersedia'} sampai {formatDate(alert.expires)}. Area: {alert.areas.map(area => area.description).filter(Boolean).join('; ') || 'tidak tersedia'}.</p>
    <SourceAttribution source={{ name: 'BMKG', url: alert.sourceUrl }} date={alert.sent}/>
  </div>
}

export function OfficialDataPanel({ region }: { region: MonitoringRegion }) {
  const [forecastPreference, setForecastPreference] = useState(readForecastPreference)
  const [currentTime, setCurrentTime] = useState(() => Date.now())
  useEffect(() => { const timer = window.setInterval(() => setCurrentTime(Date.now()), 15_000); return () => window.clearInterval(timer) }, [])
  const adm4 = forecastPreference?.adm4 ?? ''
  const quakeQuery = useQuery({ queryKey: ['official-data', 'earthquakes'], queryFn: ({ signal }) => getOfficialData('earthquakes', signal), staleTime: 60_000, refetchOnWindowFocus: true, refetchOnReconnect: true })
  const alertQuery = useQuery({ queryKey: ['official-data', 'weather-alerts'], queryFn: ({ signal }) => getOfficialData('weather_alerts', signal), staleTime: 60_000, refetchOnWindowFocus: true, refetchOnReconnect: true })
  const forecastQuery = useQuery({ queryKey: ['official-data', 'forecast', adm4], enabled: /^\d{2}\.\d{2}\.\d{2}\.\d{4}$/.test(adm4), queryFn: ({ signal }) => getOfficialData('forecast', signal, adm4), staleTime: 3 * 60 * 60_000 })
  const currentAlerts = alertQuery.data?.freshness === 'fresh' ? alertQuery.data.alerts.filter(item => item.cap.lifecycle === 'active' && Date.parse(item.cap.expires) > currentTime && capRelevance(item.cap, region) === 'direct') : []
  const provinceContext = alertQuery.data?.freshness === 'fresh' && region.level !== 'province' ? alertQuery.data.alerts.filter(item => Date.parse(item.cap.expires) > currentTime && capRelevance(item.cap, region) === 'province_context') : []
  const regionalQuakes = quakeQuery.data ? westSumatraEarthquakes(quakeQuery.data.earthquakes) : []
  return <MotionReveal className="official-data-motion"><section className="official-data" aria-labelledby="official-data-title">
    <div className="section-heading"><div><h2 id="official-data-title">Informasi dan Data Resmi</h2><p className="muted">BMKG · sumber, waktu, dan cakupan ditampilkan pada setiap informasi untuk {region.name}.</p></div><Button variant="secondary" onClick={() => { void quakeQuery.refetch(); void alertQuery.refetch(); if (adm4) void forecastQuery.refetch() }} loading={quakeQuery.isFetching || alertQuery.isFetching}> <RefreshCw size={16} aria-hidden="true"/> Muat ulang sumber</Button></div>
    <div className="public-card-grid official-data__grid">
      <Card as="article" id="monitoring-earthquakes"><h3>Gempa bumi · konteks Sumatera Barat</h3><p className="muted">Episenter dalam kotak konteks regional, termasuk perairan sekitar. Ini tidak membuktikan dampak di {region.name} atau potensi tsunami.</p><SourceAttribution source={{ name: 'BMKG', url: quakeQuery.data?.sourceUrl ?? 'https://data.bmkg.go.id/gempabumi/' }} date={quakeQuery.data?.fetchedAt}/>
        {quakeQuery.isPending && <p role="status">Memuat data BMKG…</p>}{quakeQuery.isError && <p role="status">Data gempa BMKG belum dapat dimuat. Kondisi tidak diketahui; ini bukan pernyataan aman.</p>}
        {quakeQuery.data?.freshness && <Freshness value={quakeQuery.data.freshness}/>}<ul>{regionalQuakes.slice(0, 5).map(item => <li key={item.id}><strong>M {item.magnitude.toFixed(1)}</strong> — {item.area || 'Wilayah belum tersedia'}<br/><span>{formatDate(item.occurredAt)} · kedalaman {item.depth ?? 'tidak tersedia'}</span>{item.officialStatement && <p>Pernyataan BMKG: {item.officialStatement}</p>}{item.felt && <p>Dirasakan: {item.felt}</p>}</li>)}</ul>
        {quakeQuery.data && regionalQuakes.length === 0 && <p>Tidak ada episenter dalam kotak konteks Sumatera Barat pada {quakeQuery.data.earthquakes.length} rekaman feed yang diperiksa. Ini bukan penilaian aman.</p>}
      </Card>
      <Card as="article" id="monitoring-alerts"><h3>Peringatan dini cuaca · {region.name}</h3><p className="muted">Daftar utama hanya memuat CAP yang menyebut wilayah pilihan pada area atau kode administratif. Pesan tingkat provinsi tanpa rincian setempat ditampilkan sebagai konteks.</p><SourceAttribution source={{ name: 'BMKG', url: alertQuery.data?.sourceUrl ?? 'https://www.bmkg.go.id/alerts/nowcast/id' }} date={alertQuery.data?.fetchedAt}/>
        {alertQuery.isPending && <p role="status">Memuat feed peringatan BMKG…</p>}{alertQuery.isError && <p role="status">Feed peringatan belum dapat dimuat. Status peringatan tidak diketahui; ini bukan pernyataan aman.</p>}
        {alertQuery.data?.freshness && <Freshness value={alertQuery.data.freshness}/>}<ul>{currentAlerts.map(item => <li key={item.id}><strong>{item.cap.headline || item.title}</strong><p>Wilayah CAP: {item.cap.areas.map(area => area.description).join('; ')}</p><span>Waktu pesan BMKG: {formatDate(item.cap.sent)}. Penerbit: {item.cap.senderName || 'tidak tersedia'}.</span><details className="official-data__detail"><summary>Lihat rincian pesan BMKG</summary><CapDetails alert={item.cap}/></details><a href={item.detailUrl} target="_blank" rel="noreferrer">Buka dokumen CAP BMKG <ExternalLink size={14} aria-hidden="true"/></a></li>)}</ul>
        {provinceContext && provinceContext.length > 0 && <p role="status">Ada {provinceContext.length} pesan CAP untuk Sumatera Barat, tetapi cakupan {region.name} tidak dapat dipastikan dari area yang tersedia. Periksa feed BMKG.</p>}
        {alertQuery.data?.freshness === 'fresh' && currentAlerts.length === 0 && alertQuery.data.alerts.length > 0 && <p>Tidak ditemukan peringatan resmi aktif yang secara tegas mencakup {region.name} dalam CAP yang berhasil diperiksa. Ini bukan jaminan aman.</p>}
        {!!alertQuery.data?.omittedCount && <p>Beberapa rincian alert tidak dimuat pada pembaruan ini. Buka feed BMKG untuk daftar lengkap.</p>}
        {alertQuery.data?.freshness === 'stale' && <p role="status">Feed sumber sudah kedaluwarsa. Peringatan lama disembunyikan; status terkini tidak diketahui. Periksa langsung ke BMKG.</p>}
        {alertQuery.data?.freshness === 'fresh' && alertQuery.data.alerts.length === 0 && alertQuery.data.listedCount === 0 && <p>Feed BMKG berhasil dimuat dan tidak mencantumkan peringatan saat diambil. Ini hanya keadaan feed pada waktu tersebut, bukan penilaian risiko atau jaminan aman.</p>}
        {alertQuery.data?.freshness === 'fresh' && alertQuery.data.alerts.length === 0 && alertQuery.data.listedCount > 0 && <p>Feed mencantumkan {alertQuery.data.listedCount} rujukan, tetapi tidak ada CAP Actual/Public yang masa berlakunya dapat diverifikasi saat ini. Status peringatan tidak diketahui.</p>}
      </Card>
    </div>
    <Card as="article" id="monitoring-forecast-card" className="official-data__forecast"><h3>Prakiraan cuaca lokasi pilihan</h3><p>Pilih desa atau nagari di Sumatera Barat. Pilihan ini terpisah dari wilayah pemantauan ({region.name}); prakiraan untuk satu desa tidak mewakili seluruh kecamatan, kabupaten, atau kota.</p><RegionSelector provinceCode="13" value={forecastPreference?.regionId} label="Lokasi prakiraan" onChange={selection => { const next = selection && sumbarRegionCode.test(selection.code) ? { regionId: selection.id, regionCode: selection.code, adm4: selection.region_type === 'village' && /^13\.\d{2}\.\d{2}\.\d{4}$/.test(selection.code) ? selection.code : '' } : null; setForecastPreference(next); try { if (next) localStorage.setItem(forecastPreferenceKey, JSON.stringify(next)); else localStorage.removeItem(forecastPreferenceKey) } catch { /* Forecast remains usable for this session when local storage is unavailable. */ } }} hint="Provinsi dibatasi ke Sumatera Barat; pilihan desa/nagari disimpan di perangkat ini."/><p className="muted">Cakupan data: {adm4 ? `satu desa/nagari (${adm4})` : forecastPreference ? `belum tersedia untuk ${forecastPreference.regionCode}; pilih desa/nagari untuk meminta prakiraan` : 'belum ada lokasi yang dipilih'}. Pilihan tersimpan lokal di browser ini.</p><Button type="button" disabled={!adm4.startsWith('13.') || !/^\d{2}\.\d{2}\.\d{2}\.\d{4}$/.test(adm4)} loading={forecastQuery.isFetching} onClick={() => void forecastQuery.refetch()}>Muat ulang prakiraan</Button>
      {forecastQuery.isPending && adm4 && <p role="status">Memuat prakiraan BMKG untuk desa atau nagari pilihan…</p>}
      {forecastQuery.data && forecastQuery.data.location.adm4 === adm4 && <><p><strong>{forecastQuery.data.location.village}, {forecastQuery.data.location.district}, {forecastQuery.data.location.regency}, {forecastQuery.data.location.province}</strong></p><SourceAttribution source={{ name: 'BMKG', url: forecastQuery.data.sourceUrl }} date={forecastQuery.data.fetchedAt}/><p className="muted">Diterbitkan BMKG: {forecastQuery.data.issuedAt ? formatDate(forecastQuery.data.issuedAt) : 'tidak tersedia'}.</p><Freshness value={forecastQuery.data.freshness}/><ol>{forecastQuery.data.forecasts.slice(0, 8).map(item => <li key={item.time}><time dateTime={item.time}>{item.localTime ?? formatDate(item.time)} ({forecastQuery.data.location.timezone})</time> · {item.description} · {item.temperatureC ?? '—'}°C · kelembapan {item.humidityPercent ?? '—'}% · angin {item.windSpeedKmh ?? '—'} km/jam</li>)}</ol></>}
      {forecastQuery.isError && <p role="status">Prakiraan belum tersedia untuk kode ini. Periksa kode ADM4; kegagalan mengambil data tidak berarti cuaca aman.</p>}
    </Card>
    <p className="muted official-data__caveat"><TriangleAlert size={16} aria-hidden="true"/> Data mengikuti penerbit resmi dan waktu pembaruannya. Panel ini tidak menghitung tingkat risiko dan tidak menggantikan instruksi BPBD atau BMKG.</p>
  </section></MotionReveal>
}
