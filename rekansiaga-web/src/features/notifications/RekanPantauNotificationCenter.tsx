import { useEffect, useMemo, useState } from 'react'
import { Bell, Check, RotateCcw, X } from 'lucide-react'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Card } from '../../components/ui/Card'
import { Dialog } from '../../components/ui/Dialog'
import { MotionReveal } from '../../components/motion/MotionComponents'
import { LocalRekanPantauNotificationStore, unreadRekanPantauNotifications, type RekanPantauNotification } from './rekanpantauNotifications'
import type { WatchedArea } from '../watchedAreas/watchedAreaStore'
import type { WatchedAreaSnapshot } from '../watchedAreas/rekanpantauReader'

type Props = { areas: WatchedArea[]; snapshot?: WatchedAreaSnapshot; unavailable: boolean; loading: boolean }
type Filter = 'all' | 'direct' | 'context' | 'ended'
const store = () => new LocalRekanPantauNotificationStore(window.localStorage)
const wib = (value: string) => `${new Intl.DateTimeFormat('id-ID', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Asia/Jakarta' }).format(new Date(value))} WIB`

export function RekanPantauNotificationCenter({ areas, snapshot, unavailable, loading }: Props) {
  const [records, setRecords] = useState<RekanPantauNotification[]>([])
  const [error, setError] = useState('')
  const [open, setOpen] = useState(false)
  const [filter, setFilter] = useState<Filter>('all')
  const [showDismissed, setShowDismissed] = useState(false)
  useEffect(() => {
    let active = true
    void Promise.resolve().then(() => {
      try {
        const rows = snapshot && !unavailable ? store().sync(snapshot, areas) : store().list()
        if (active) { setRecords(rows); setError('') }
      } catch { if (active) setError('Penyimpanan lokal notifikasi tidak dapat dibaca. Data lama tidak diubah.') }
    })
    return () => { active = false }
  }, [areas, snapshot, unavailable])
  const unread = useMemo(() => unreadRekanPantauNotifications(records), [records])
  const visible = records.filter(row => {
    if (row.dismissedVersion === row.version && !showDismissed) return false
    if (filter === 'direct') return row.category === 'DIRECT' && row.status === 'ACTIVE'
    if (filter === 'context') return row.category === 'CONTEXT' && row.status === 'ACTIVE'
    if (filter === 'ended') return row.status === 'ENDED'
    return true
  })
  const directAlerts = records.filter(row => row.status === 'ACTIVE' && row.category === 'DIRECT' && row.dismissedVersion !== row.version)
  const mutate = (action: 'read' | 'dismiss' | 'reopen', id: string) => {
    try {
      const next = action === 'read' ? store().markRead(id) : action === 'dismiss' ? store().dismiss(id) : store().reopen(id)
      setRecords(next); setError('')
    } catch { setError('Perubahan notifikasi tidak dapat disimpan di perangkat ini.') }
  }
  const directDataUnconfirmed = unavailable || directAlerts.some(row => row.sourceState !== 'available')
  return <>
    {!!directAlerts.length && <Card as="section" className="rp-notice-direct-banner" role="status" aria-label="Peringatan BMKG cocok langsung"><div><Badge tone="danger">{directDataUnconfirmed ? 'Peringatan BMKG · status terkini belum terkonfirmasi' : 'Peringatan BMKG cocok langsung'}</Badge>{directAlerts.slice(0, 2).map(row => <p key={row.id}><strong>{row.title}</strong> · {row.targets.map(target => target.label).join(', ')}</p>)}</div><Button size="sm" variant="secondary" onClick={() => setOpen(true)}>Lihat detail</Button></Card>}
    <MotionReveal className="rp-notice-motion"><Card as="section" className="rp-notice-launcher" aria-label="Pusat notifikasi RekanPantau">
      <div><h3><Bell size={18} aria-hidden="true"/> Pusat Notifikasi</h3><p>{unread.length ? `${unread.length} peringatan resmi belum dibaca` : 'Riwayat peringatan resmi untuk wilayah pantauan Anda'}</p></div>
      <Button variant="secondary" onClick={() => { setOpen(true); for (const row of unread) mutate('read', row.id) }} aria-label={`Buka pusat notifikasi, ${unread.length} belum dibaca`}><Bell size={17}/> Buka{unread.length > 0 && <Badge tone="danger">{unread.length}</Badge>}</Button>
    </Card></MotionReveal>
    <Dialog open={open} onClose={() => setOpen(false)} title="Pusat Notifikasi RekanPantau" description="Peringatan BMKG aktif dan riwayat untuk wilayah pantauan. Konteks regional tidak berarti peringatan lokal.">
      <div className="rp-notice-state" role="status">
        {loading && 'Memuat snapshot backend bersama…'}
        {unavailable && 'Sumber notifikasi tidak tersedia. Riwayat lokal dipertahankan; tidak ada status aman yang disimpulkan.'}
        {!loading && !unavailable && snapshot && `Sumber BMKG: ${snapshot.areas.some(area => area.warnings.freshness === 'stale') ? 'data stale' : 'snapshot diterima'} · ${wib(snapshot.snapshotAt)}.`}
        {!areas.length && 'Tambahkan wilayah pantauan untuk menerima peringatan yang relevan.'}
      </div>
      {error && <p role="alert">{error}</p>}
      <div className="rp-notice-controls" aria-label="Filter notifikasi">
        {(['all', 'direct', 'context', 'ended'] as const).map(value => <Button key={value} size="sm" variant={filter === value ? 'primary' : 'secondary'} onClick={() => setFilter(value)}>{({ all: 'Semua', direct: 'Cocok langsung', context: 'Konteks regional', ended: 'Berakhir' })[value]}</Button>)}
        <label><input type="checkbox" checked={showDismissed} onChange={event => setShowDismissed(event.target.checked)}/> Tampilkan yang disembunyikan</label>
      </div>
      {visible.length === 0 && <p className="rp-notice-empty">{unavailable ? 'Belum ada notifikasi lokal tersimpan.' : 'Tidak ada notifikasi pada filter ini. Ketiadaan peringatan bukan pernyataan bahwa wilayah aman.'}</p>}
      <div className="rp-notice-list">{visible.map(row => <article key={row.id} className={`rp-notice-card ${row.category === 'DIRECT' && row.status === 'ACTIVE' ? 'is-direct' : 'is-context'}`}>
        <div className="rp-notice-card__heading"><div><Badge tone={row.status === 'ENDED' ? 'neutral' : row.category === 'DIRECT' ? 'danger' : 'warning'}>{row.status === 'ENDED' ? 'BERAKHIR' : row.category === 'DIRECT' ? 'COCOK LANGSUNG' : 'KONTEKS REGIONAL'}</Badge><h3>{row.title}</h3></div><strong>{row.severity}</strong></div>
        <p>{row.description}</p>
        <p><strong>Wilayah pantauan:</strong> {row.targets.map(target => `${target.label} — ${target.regionName} (${target.relevance === 'DIRECT_MATCH' ? 'cocok langsung' : target.relevance === 'PARTIAL_INTERSECTION' ? 'irisan sebagian' : 'konteks regional'})`).join('; ')}</p>
        <p><strong>BMKG:</strong> severity {row.severity} · urgency {row.urgency} · certainty {row.certainty}. Dikirim {wib(row.sentAt)}; diperbarui {wib(row.sourceUpdatedAt)}; berlaku {row.effectiveAt ? wib(row.effectiveAt) : 'waktu efektif tidak tersedia'} hingga {wib(row.expiresAt)}.</p>
        <p>{row.status === 'ENDED' ? row.endReason === 'EXPIRED' ? 'Masa berlaku berakhir.' : 'Tidak lagi tercantum pada feed resmi yang berhasil dibaca.' : row.sourceState === 'available' && !unavailable ? 'Status dari feed resmi; bukan penilaian keselamatan.' : 'Peringatan terakhir tersimpan; sumber stale/parsial/tidak tersedia sehingga status terkini belum terkonfirmasi.'} · {row.publisher} · <a href={row.sourceUrl} target="_blank" rel="noreferrer">Buka sumber BMKG</a></p>
        {row.history.length > 0 && <details><summary>Riwayat revisi ({row.history.length})</summary>{row.history.map((revision, index) => <p key={`${revision.version}-${index}`}>{revision.title} · severity {revision.severity} · {wib(revision.sourceUpdatedAt)}</p>)}</details>}
        <div className="action-row">{row.status === 'ACTIVE' && row.readVersion !== row.version && <Button size="sm" variant="secondary" onClick={() => mutate('read', row.id)}><Check size={15}/> Tandai dibaca</Button>}{row.dismissedVersion === row.version ? <Button size="sm" variant="secondary" onClick={() => mutate('reopen', row.id)}><RotateCcw size={15}/> Tampilkan lagi</Button> : <Button size="sm" variant="ghost" onClick={() => mutate('dismiss', row.id)}><X size={15}/> Sembunyikan</Button>}</div>
      </article>)}</div>
      <p className="muted">Preferensi baca dan riwayat ini tersimpan lokal pada browser/perangkat ini, tidak disinkronkan. Peringatan bersumber dari snapshot RekanPantau bersama; notifikasi OS belum digunakan.</p>
    </Dialog>
  </>
}
