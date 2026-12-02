import { eventStatusLabels } from '../content/contentService'
import { Link } from 'react-router-dom'
import { Pagination } from '../../components/shared/Pagination'
import { getPublicEventPage } from '../content/eventFeed'
import { useEffect, useMemo, useRef, useState } from 'react'
import { LocateFixed, MapPinned } from 'lucide-react'
import { useQuery } from '@tanstack/react-query'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { Card } from '../../components/ui/Card'
import { Button } from '../../components/ui/Button'
import { Input } from '../../components/ui/Input'
import { Dialog } from '../../components/ui/Dialog'
import { ContentSection } from '../../components/shared/ContentSection'
import { listPublicRelief, type PublicMapLocation } from './mapService'
import { parsePoint, type Point } from '../../lib/geography'
import { LocationAlertFeed } from '../notifications/LocationAlertFeed'
import { DisasterSymbol } from '../disasters/disasterIcons'
import { disasterCategoryFor, disasterLegend, disasterIconMarkup } from '../disasters/disasterIconData'

function markerIcon(kind: string, selected: boolean) {
  const category = disasterCategoryFor(kind)
  const selectedClass = selected ? ' is-selected' : ''
  const html = `<span class="rs-map-marker${selectedClass}" style="--marker-color:var(${category.colorToken})"><span class="rs-map-marker__icon">${disasterIconMarkup(category.icon, 20)}</span></span>`
  return L.divIcon({ className: 'rs-map-marker-wrap', html, iconSize: [44, 44], iconAnchor: [22, 22], popupAnchor: [0, -22] })
}

function MapCanvas({ points, selectedId, onSelect, devicePoint, onDevicePoint }: { points: PublicMapLocation[]; selectedId: string; onSelect: (id: string) => void; devicePoint: Point | null; onDevicePoint: (point: Point) => void }) {
  const element = useRef<HTMLDivElement>(null)
  const map = useRef<L.Map | undefined>(undefined)
  const markers = useRef<L.LayerGroup | undefined>(undefined)
  useEffect(() => {
    if (!element.current || map.current) return
    map.current = L.map(element.current, { center: [-2.5, 118], zoom: 5, scrollWheelZoom: false })
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', { attribution: '&copy; OpenStreetMap contributors', maxZoom: 18 }).addTo(map.current)
    markers.current = L.layerGroup().addTo(map.current)
    return () => { map.current?.remove(); map.current = undefined }
  }, [])
  useEffect(() => {
    if (!map.current || !markers.current) return
    markers.current.clearLayers()
    points.forEach(point => {
      const category = disasterCategoryFor(point.kind)
      const marker = L.marker([point.latitude, point.longitude], { icon: markerIcon(point.kind, point.id === selectedId), title: `${category.label}: ${point.title}` })
      const tooltip = document.createElement('span'); tooltip.textContent = point.kind
      marker.on('click', () => onSelect(point.id)).bindTooltip(tooltip, { direction: 'top', offset: [0, -28] }).addTo(markers.current!)
    })
    if (devicePoint) L.circleMarker([devicePoint.latitude, devicePoint.longitude], { radius: 8, color: 'var(--primary)', fillColor: 'var(--accent)', fillOpacity: 1, weight: 3 }).bindTooltip('Lokasi perangkat Anda', { direction: 'top' }).addTo(markers.current)
  }, [devicePoint, onSelect, points, selectedId])
  function locate() {
    if (!navigator.geolocation) return
    navigator.geolocation.getCurrentPosition(position => {
      const point = { latitude: position.coords.latitude, longitude: position.coords.longitude }
      onDevicePoint(point); map.current?.setView([point.latitude, point.longitude], 13)
    })
  }
  return <div className="rs-map-shell"><div ref={element} className="rs-leaflet-map" role="application" aria-label="Peta publik RekanSiaga"/><Button className="rs-map-locate" variant="secondary" onClick={locate}><LocateFixed size={16} aria-hidden="true"/>Gunakan lokasi saya</Button></div>
}

export function PublicMap() {
  const [eventPage, setEventPage] = useState(1)
  const locations = useQuery({ queryKey: ['public-content','event-feed-map',eventPage], queryFn: ({signal})=>getPublicEventPage(undefined,eventPage,100,signal) })
  if(locations.data&&eventPage>Math.max(1,Math.ceil(locations.data.total/100)))setEventPage(Math.max(1,Math.ceil(locations.data.total/100)))
  const relief = useQuery({ queryKey: ['public-content', 'relief'], queryFn: ({ signal }) => listPublicRelief(signal) })
  const [selectedId, setSelectedId] = useState(''), [search, setSearch] = useState(''), [devicePoint, setDevicePoint] = useState<Point | null>(null)
  const points = useMemo<PublicMapLocation[]>(() => [...(locations.data?.points ?? []), ...(relief.data ?? []).flatMap(row => { const point = parsePoint(row.coordinates); return point ? [{ ...point, id: row.id, title: row.name, label: row.address ?? row.location_type, kind: 'Lokasi bantuan' }] : [] })], [locations.data, relief.data])
  const visible = points.filter(row => `${row.title} ${row.label} ${row.kind}`.toLocaleLowerCase('id').includes(search.toLocaleLowerCase('id')))
  const selected = points.find(row => row.id === selectedId)
  const listState = locations.isLoading ? 'loading' : locations.isError ? 'error' : 'ready'
  const selectedUpdatedAt = selected && 'updatedAt' in selected && typeof selected.updatedAt === 'string' ? selected.updatedAt : null
  return <><LocationAlertFeed/><div className="map-layout"><Card className="map-stage"><div className="map-stage__label"><span><MapPinned size={16} aria-hidden="true"/>Data publik terverifikasi</span><span>Memperbarui otomatis</span></div><MapCanvas points={visible} selectedId={selectedId} onSelect={setSelectedId} devicePoint={devicePoint} onDevicePoint={setDevicePoint}/><div className="map-legend"><h3>Legenda peta</h3><div className="chip-row">{disasterLegend.map(category => <span key={category.label} style={{ color: `var(${category.colorToken})` }}><DisasterSymbol icon={category.icon} size={20} className="rs-map-legend__icon"/>{category.label}</span>)}</div><small>Marker hanya dari lokasi kejadian yang diterbitkan. Laporan pendukung tidak digandakan sebagai marker. Kejadian tanpa koordinat tetap tersedia di pemantauan.</small><Pagination page={eventPage} totalPages={Math.ceil((locations.data?.total ?? 0)/100)} onChange={setEventPage}/></div></Card><aside className="map-side"><Card><h2>Cari kejadian atau lokasi</h2><p className="muted">Pencarian mencakup halaman kejadian yang ditampilkan; gunakan pagination untuk halaman lainnya.</p>{relief.isError&&<p role="alert">Lapisan lokasi bantuan belum dapat dimuat. Data kejadian diproses terpisah.</p>}<Input label="Cari di peta" value={search} onChange={event => setSearch(event.target.value)} /><ContentSection state={listState} error="Data peta belum dapat dimuat." hasData={visible.length > 0} empty="Belum ada lokasi publik dengan koordinat valid"><ul className="map-result-list">{visible.map(point => <li key={point.id}><Button variant={point.id === selectedId ? 'primary' : 'secondary'} onClick={() => setSelectedId(point.id)}><span>{point.kind}</span><strong>{point.title}</strong><small>{point.label}</small></Button></li>)}</ul></ContentSection></Card><Card><h2>Ringkasan lokasi</h2>{selected ? <Button variant="primary" onClick={() => setSelectedId(selected.id)}>Buka ringkasan {selected.title}</Button> : <p className="muted">Klik marker atau pilih lokasi untuk melihat ringkasan publik.</p>}<p className="muted">Lokasi perangkat hanya digunakan setelah Anda menekan tombol, dan tidak dikirim ke server.</p></Card></aside></div><Dialog open={!!selected} onClose={() => setSelectedId('')} title={selected?.title ?? 'Ringkasan lokasi'} description="Informasi publik yang aman untuk dibagikan">{selected && <div className="map-summary"><p className="map-summary__kind">{selected.kind}</p>{selected.imageUrl&&<img className="article-cover" src={selected.imageUrl} alt={`Foto kejadian: ${selected.title}`} referrerPolicy="no-referrer"/>}{selected.eventId && <Link to={`/pemantauan/${selected.eventId}`}>Detail kejadian</Link>}<dl>{selected.eventStatus&&<div><dt>Status kejadian</dt><dd>{eventStatusLabels[selected.eventStatus as keyof typeof eventStatusLabels]??selected.eventStatus}</dd></div>}{selected.verificationStatus&&<div><dt>Verifikasi informasi</dt><dd>{selected.verificationStatus==='source_confirmed'?'Dikonfirmasi sumber':selected.verificationStatus==='staff_verified'?'Diverifikasi staf':'Belum dikonfirmasi'}</dd></div>}<div><dt>Lokasi publik kejadian</dt><dd>{selected.label}</dd></div><div><dt>Koordinat</dt><dd>{selected.latitude.toFixed(5)}, {selected.longitude.toFixed(5)}</dd></div><div><dt>Waktu pembaruan</dt><dd>{selectedUpdatedAt ? new Date(selectedUpdatedAt).toLocaleString('id-ID') : 'Belum tersedia'}</dd></div></dl><p className="muted">Identitas, token pelacakan, reviewer, dan catatan internal Admin tidak ditampilkan pada peta publik.</p></div>}  </Dialog></>
}
