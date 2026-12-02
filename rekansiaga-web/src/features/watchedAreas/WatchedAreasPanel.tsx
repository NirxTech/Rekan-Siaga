import { useCallback, useEffect, useMemo, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { MapPin, Pencil, Plus, Trash2 } from 'lucide-react'
import { Button } from '../../components/ui/Button'
import { Card } from '../../components/ui/Card'
import { Input } from '../../components/ui/Input'
import { useDeviceLocation } from '../../hooks/useDeviceLocation'
import { RekanPantauNotificationCenter } from '../notifications/RekanPantauNotificationCenter'
import { RekanPantauDailySummary } from './RekanPantauDailySummary'
import { MotionList, MotionListItem, MotionReveal } from '../../components/motion/MotionComponents'
import { WestSumatraRegionPicker, type CanonicalWatchedRegion } from './WestSumatraRegionPicker'
import { LocalWatchedAreaStore, watchedAreaChangedEvent, watchedAreaStorageKey, type WatchedArea, type WatchedAreaInput } from './watchedAreaStore'
import { fetchWatchedAreaSnapshot, type WatchedAreaReadout } from './rekanpantauReader'

function localStore() { return new LocalWatchedAreaStore(window.localStorage) }

function readInitialAreas(): { areas: WatchedArea[]; error: string } {
  try { return { areas: localStore().list(), error: '' } }
  catch { return { areas: [], error: 'Daftar wilayah lokal tidak dapat dibaca. Data yang tersimpan tidak diubah.' } }
}

function readoutStatus(status: string) {
  return ({ available: 'Tersedia', empty: 'Tidak ada data cocok pada feed yang dibaca', stale: 'Sumber kedaluwarsa', unavailable: 'Sumber tidak tersedia', not_covered: 'Tidak tercakup pada tingkat wilayah ini' } as Record<string, string>)[status] ?? 'Status tidak diketahui'
}
function formatWib(value: string | null | undefined) {
  return value ? `${new Intl.DateTimeFormat('id-ID', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Asia/Jakarta' }).format(new Date(value))} WIB` : 'Tidak tersedia'
}
function SourceState({ title, status, source, fetchedAt, freshness }: { title: string; status: string; source: string; fetchedAt: string; freshness: string }) {
  return <p><strong>{title}:</strong> {readoutStatus(status)} · {source} · diambil {formatWib(fetchedAt)}{freshness === 'stale' ? ' · stale' : ''}</p>
}
function ReadoutDetails({ readout }: { readout: WatchedAreaReadout }) {
  return <div className="watched-area-details">
    <SourceState title="Prakiraan BMKG" {...readout.forecast}/>
    {readout.forecast.status === 'available' && <><p>Prakiraan satu ADM4 {readout.forecast.adm4}: {readout.forecast.location?.village}, {readout.forecast.location?.district}, {readout.forecast.location?.regency}. Terbit {formatWib(readout.forecast.issuedAt)}. <a href={readout.forecast.sourceUrl} target="_blank" rel="noreferrer">Sumber BMKG</a></p><ul>{readout.forecast.items.map(item => <li key={item.time}>{formatWib(item.time)} · {item.description} · {item.temperatureC ?? '—'}°C · kelembapan {item.humidityPercent ?? '—'}%</li>)}</ul></>}
    {readout.forecast.status === 'not_covered' && <p>BMKG menyediakan prakiraan pada ADM4. Kartu ini tidak memakai satu kelurahan sebagai wakil wilayah yang lebih luas.</p>}
    <SourceState title="Peringatan BMKG" {...readout.warnings}/>
    {readout.warnings.items.map(item => <article key={item.id}><h4>{item.title}</h4><p>{item.description}</p><p>Cakupan: {item.areaDescriptions.join('; ')} · {item.relevance === 'REGIONAL_CONTEXT' ? 'konteks provinsi/regional' : item.relevance === 'PARTIAL_INTERSECTION' ? 'irisan sebagian' : 'cocok langsung'}</p><p>Status CAP {item.lifecycle} · severity {item.severity} · urgency {item.urgency} · certainty {item.certainty}.</p><p>{item.publisher} · dikirim {formatWib(item.sentAt)} · berlaku {formatWib(item.effectiveAt)} sampai {formatWib(item.expiresAt)}</p><a href={item.sourceUrl} target="_blank" rel="noreferrer">Buka sumber BMKG</a></article>)}
    <SourceState title="Gempa konteks Sumatera Barat" {...readout.earthquakes}/><p>{readout.earthquakes.coverageNote}</p>
    {readout.earthquakes.items.map(item => <p key={item.id}>M {item.magnitude.toFixed(1)} · {item.area} · terjadi {formatWib(item.occurredAt)} · {item.depth ?? 'kedalaman tidak tersedia'} · konteks regional, bukan dampak lokal.</p>)}
    <SourceState title="Kejadian terbit" {...readout.events}/>
    {readout.events.items.map(item => <article key={item.id}><h4>{item.title}</h4><p>{item.disasterType} · {item.regionName} · {item.eventStatus} · {item.verificationStatus === 'staff_verified' ? 'ditinjau staf' : 'dikonfirmasi sumber'}</p><p>{item.description}</p><p>Terjadi {formatWib(item.occurredAt)} · diperbarui {formatWib(item.updatedAt)} · {item.publisher}</p>{item.sourceUrl && <a href={item.sourceUrl} target="_blank" rel="noreferrer">Buka sumber kejadian</a>}</article>)}
  </div>
}

export function WatchedAreasPanel() {
  const [initial] = useState(readInitialAreas)
  const [areas, setAreas] = useState<WatchedArea[]>(initial.areas)
  const [storageError, setStorageError] = useState(initial.error)
  const [editorId, setEditorId] = useState<string | null>(null)
  const [label, setLabel] = useState('')
  const [region, setRegion] = useState<CanonicalWatchedRegion | null>(null)
  const [origin, setOrigin] = useState<WatchedAreaInput['location_origin']>('SAVED_AREA')
  const [notice, setNotice] = useState('')
  const [detailId, setDetailId] = useState<string | null>(null)
  const location = useDeviceLocation()
  const editing = useMemo(() => areas.find(item => item.id === editorId), [areas, editorId])
  const readerQuery = useQuery({
    queryKey: ['rekanpantau-reader', areas.map(({ id, region_id, region_code, admin_level }) => ({ id, region_id, region_code, admin_level }))],
    queryFn: ({ signal }) => fetchWatchedAreaSnapshot(areas, signal),
    enabled: areas.length > 0,
    staleTime: 2 * 60_000,
    refetchInterval: 5 * 60_000,
    refetchOnWindowFocus: true,
    refetchOnReconnect: true,
  })

  const refresh = useCallback(() => {
    try { setAreas(localStore().list()); setStorageError('') }
    catch { setStorageError('Daftar wilayah lokal tidak dapat dibaca. Data yang tersimpan tidak diubah.'); }
  }, [])

  useEffect(() => {
    const sync = (event: Event) => {
      if (event.type !== 'storage' || (event as StorageEvent).key === watchedAreaStorageKey) refresh()
    }
    window.addEventListener('storage', sync)
    window.addEventListener(watchedAreaChangedEvent, sync)
    return () => { window.removeEventListener('storage', sync); window.removeEventListener(watchedAreaChangedEvent, sync) }
  }, [refresh])

  const begin = (area?: WatchedArea) => {
    setEditorId(area?.id ?? '')
    setLabel(area?.label ?? '')
    setRegion(area ? { region_id: area.region_id, region_code: area.region_code, region_name: area.region_name, admin_level: area.admin_level } : null)
    setOrigin(area?.location_origin ?? 'SAVED_AREA')
    setNotice('')
  }
  const save = () => {
    if (!region) { setNotice('Pilih wilayah canonical di Sumatera Barat.'); return }
    const input: WatchedAreaInput = { ...region, label, location_origin: origin }
    try {
      const store = localStore()
      setAreas(editorId ? store.update(editorId, input) : store.add(input))
      setEditorId(null); setNotice('Wilayah pantauan tersimpan di perangkat ini. Tidak disinkronkan ke perangkat lain.')
      window.dispatchEvent(new Event(watchedAreaChangedEvent))
    } catch (error) { setNotice(error instanceof Error ? error.message : 'Wilayah tidak dapat disimpan.') }
  }
  const remove = (area: WatchedArea) => {
    if (!window.confirm(`Hapus “${area.label}” dari daftar wilayah pantauan pada perangkat ini?`)) return
    try { setAreas(localStore().remove(area.id)); setNotice('Wilayah pantauan dihapus dari perangkat ini.'); window.dispatchEvent(new Event(watchedAreaChangedEvent)) }
    catch { setNotice('Wilayah pantauan tidak dapat dihapus dari penyimpanan lokal.') }
  }

  return <MotionReveal className="watched-areas-motion"><section className="watched-areas" aria-labelledby="watched-areas-title">
    <div className="section-heading"><div><h2 id="watched-areas-title">Wilayah Pantauan Saya</h2><p className="muted">Simpan tempat yang ingin Anda pantau, termasuk wilayah keluarga. Pilihan tersimpan hanya pada perangkat dan browser ini.</p></div>
      {editorId === null && <Button onClick={() => begin()} disabled={!!storageError || areas.length >= 5}><Plus size={18}/> Tambah wilayah</Button>}
    </div>
    {storageError && <p role="alert">{storageError}</p>}
    {editorId !== null && <Card as="section" className="watched-area-editor"><h3>{editorId ? 'Ubah wilayah pantauan' : 'Tambah wilayah pantauan'}</h3>
      <div className="action-row"><Button variant={origin === 'SAVED_AREA' ? 'primary' : 'secondary'} onClick={() => { setOrigin('SAVED_AREA'); setNotice('') }}>Pilih wilayah manual</Button><Button variant={origin === 'DEVICE' ? 'primary' : 'secondary'} loading={location.busy} onClick={() => { location.request(() => { setOrigin('DEVICE'); setNotice('Izin lokasi diberikan. Pilih wilayah administrasi yang sesuai di bawah; koordinat GPS tidak disimpan.') }) }}>Gunakan lokasi perangkat</Button></div>
      <p className="muted">{origin === 'DEVICE' ? 'Lokasi terdeteksi melalui browser. Tidak ada API geocoding terverifikasi untuk mengubah koordinat menjadi wilayah, jadi konfirmasi wilayah di bawah secara manual.' : location.message}</p>
      <Input label="Nama/label pribadi" value={label} maxLength={60} onChange={event => setLabel(event.target.value)} placeholder="Contoh: Rumah Orang Tua"/>
      <WestSumatraRegionPicker key={editing?.id ?? 'new'} value={editing?.region_id} onChange={setRegion}/>
      {region && <p className="muted">Kode wilayah resmi: <code>{region.region_code}</code> · {region.region_name}</p>}
      {notice && <p role="status">{notice}</p>}
      <div className="action-row"><Button onClick={save} disabled={!region || !label.trim()}>Simpan wilayah</Button><Button variant="secondary" onClick={() => { setEditorId(null); setNotice('') }}>Batal</Button></div>
    </Card>}
    {!areas.length && !editorId && <Card className="watched-area-empty"><MapPin aria-hidden="true"/><h3>Belum ada wilayah pantauan</h3><p>Tambahkan wilayah rumah, tempat kerja, atau kampung keluarga. Pilihan manual tetap tersedia jika izin lokasi tidak diberikan.</p></Card>}
    {!!areas.length && <MotionList className="watched-area-grid">{areas.map(area => {
      const readout = readerQuery.data?.areas.find(item => item.areaId === area.id)
      return <MotionListItem key={area.id} itemKey={area.id} className="watched-area-motion-item"><Card as="article" className="watched-area-card">
        <div className="watched-area-card__icon"><MapPin aria-hidden="true"/></div><div className="watched-area-card__body"><span className="watched-area-card__eyebrow">{area.location_origin === 'DEVICE' ? 'DIPILIH DENGAN IZIN LOKASI' : 'WILAYAH TERSIMPAN'}</span><h3>{area.label}</h3><p>{area.region_name}</p><small>Kode {area.region_code} · {area.admin_level === 'regency_city' ? 'Kabupaten/kota' : area.admin_level === 'province' ? 'Provinsi' : area.admin_level === 'district' ? 'Kecamatan' : 'Desa/kelurahan'}</small></div>
        <div className="watched-area-card__reader">
          {readerQuery.isPending && <p role="status">Memuat snapshot backend bersama…</p>}
          {readerQuery.isError && <p role="status">Koneksi atau reader backend tidak tersedia. Data live tidak ditampilkan.</p>}
          {readout && <><strong>Status wilayah:</strong> Prakiraan {readoutStatus(readout.forecast.status)} · {readout.warnings.items.length} peringatan yang relevan · {readout.events.items.length} kejadian terbit.</>}
          {detailId === area.id && readout && <ReadoutDetails readout={readout}/>}
        </div>
        <div className="watched-area-card__actions"><Button size="sm" variant="secondary" onClick={() => setDetailId(current => current === area.id ? null : area.id)}>{detailId === area.id ? 'Tutup detail' : 'Lihat Detail'}</Button><Button size="sm" variant="secondary" aria-label={`Ubah ${area.label}`} onClick={() => begin(area)}><Pencil size={16}/> Ubah</Button><Button size="sm" variant="ghost" aria-label={`Hapus ${area.label}`} onClick={() => remove(area)}><Trash2 size={16}/> Hapus</Button></div>
      </Card></MotionListItem>
    })}</MotionList>}
    <RekanPantauDailySummary areas={areas} snapshot={readerQuery.data} loading={readerQuery.isPending} unavailable={readerQuery.isError} onRetry={() => void readerQuery.refetch()} />
    {!!areas.length && <RekanPantauNotificationCenter areas={areas} snapshot={readerQuery.data} unavailable={readerQuery.isError} loading={readerQuery.isPending} />}
    {notice && !editorId && <p role="status">{notice}</p>}
    {!!areas.length && readerQuery.data && <p className="muted watched-area-footnote">Snapshot backend bersama dibuat {formatWib(readerQuery.data.snapshotAt)}. Ketiadaan data tidak menyatakan wilayah aman.</p>}
    {!!areas.length && readerQuery.isError && <p className="muted watched-area-footnote" role="status">Reader multiwilayah belum tersedia pada backend Development. Wilayah tetap tersimpan dan tidak ada data live yang direkayasa. Periksa koneksi lalu <Button size="sm" variant="secondary" onClick={() => void readerQuery.refetch()}>Coba lagi</Button>.</p>}
  </section></MotionReveal>
}
