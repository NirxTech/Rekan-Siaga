import { useMemo, useState } from 'react'
import { Activity, Clock3, MapPin, RefreshCw } from 'lucide-react'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Card } from '../../components/ui/Card'
import { MotionCollapse } from '../../components/motion/MotionComponents'
import { buildRekanPantauDailySummary, formatSummaryWib, type DailySummarySection } from './dailySummary'
import type { WatchedArea } from './watchedAreaStore'
import type { WatchedAreaSnapshot } from './rekanpantauReader'

type Props = { areas: WatchedArea[]; snapshot?: WatchedAreaSnapshot; loading: boolean; unavailable: boolean; onRetry: () => void }
const categoryLabels: Record<DailySummarySection['category'], string> = { forecast: 'Prakiraan BMKG', official_alert: 'Peringatan resmi', regional_cap: 'Konteks CAP regional', earthquake: 'Gempa regional', published_event: 'Kejadian terbit' }
function SummaryDetails({ section }: { section: DailySummarySection }) {
  const sourceNeedsAttention = section.freshness !== 'fresh' || !['available', 'empty', 'not_covered'].includes(section.sourceStatus)
  return <article className="rs-daily-summary__detail">
    <div className="rs-daily-summary__detail-heading"><h4>{categoryLabels[section.category]}</h4><Badge tone={sourceNeedsAttention ? 'warning' : section.sourceStatus === 'empty' || section.sourceStatus === 'not_covered' ? 'neutral' : 'success'}>{section.sourceStatus} · {section.freshness}</Badge></div>
    <p>{section.text}</p>
    <small>Sumber: {section.source}</small>
    <small><Clock3 size={14} aria-hidden="true"/> Diperiksa {formatSummaryWib(section.checkedAt)}</small>
    {section.messageIds.length > 0 && <small className="rs-daily-summary__message-id">ID CAP selaras dengan Notification Center: {section.messageIds.join(', ')}</small>}
    {section.sourceUrl && <a href={section.sourceUrl} target="_blank" rel="noreferrer">Sumber {categoryLabels[section.category]}</a>}
  </article>
}

export function RekanPantauDailySummary({ areas, snapshot, loading, unavailable, onRetry }: Props) {
  const [expanded, setExpanded] = useState<string[]>([])
  const summary = useMemo(() => snapshot ? buildRekanPantauDailySummary(snapshot, areas) : null, [snapshot, areas])
  const toggle = (id: string) => setExpanded(current => current.includes(id) ? current.filter(value => value !== id) : [...current, id])
  return <section className="rs-daily-summary" aria-labelledby="rs-daily-summary-title">
    <header className="rs-daily-summary__header"><div><span className="rs-daily-summary__eyebrow"><Activity size={16}/> REKANPANTAU</span><h2 id="rs-daily-summary-title">Kabar Wilayah Pantauanmu</h2><p>Ringkasan berbasis snapshot yang sama dengan Wilayah Pantauan dan Notification Center.</p></div>{snapshot && <Badge tone={unavailable ? 'warning' : 'primary'}>Snapshot {formatSummaryWib(snapshot.snapshotAt)}</Badge>}</header>
    {loading && areas.length > 0 && !snapshot && <Card className="rs-daily-summary__state" role="status">Memuat ringkasan dari snapshot backend bersama…</Card>}
    {unavailable && <Card className="rs-daily-summary__state" role="status"><p>{snapshot ? 'Pembaruan gagal. Ringkasan di bawah berasal dari snapshot terakhir yang berhasil dimuat; status sumber terbaru belum terkonfirmasi.' : 'Reader tidak tersedia. Ringkasan live belum dapat dibuat; tidak ada data cuaca atau kejadian yang direkayasa.'}</p><Button size="sm" variant="secondary" onClick={onRetry}><RefreshCw size={15}/> Coba lagi</Button></Card>}
    {!areas.length && !loading && <Card className="rs-daily-summary__state"><MapPin aria-hidden="true"/><p>Tambahkan wilayah pantauan untuk melihat kabar wilayah pilihanmu. Lokasi perangkat hanya digunakan setelah izin dan konfirmasi wilayah administrasi.</p></Card>}
    {summary && <>
      <div className="rs-daily-summary__areas">{summary.areas.map(area => {
        const isExpanded = expanded.includes(area.areaId)
        return <Card as="article" className="rs-daily-summary__area" key={area.areaId}>
          <div className="rs-daily-summary__area-title"><div><span className="rs-daily-summary__eyebrow">{area.locationOrigin === 'DEVICE' ? 'LOKASI PERANGKAT · WILAYAH DIKONFIRMASI MANUAL' : 'WILAYAH FAVORIT'}</span><h3>{area.label}</h3><p>{area.regionName} · {area.regionCode}</p></div><Badge tone="primary">{area.regionCode.split('.').length === 4 ? 'ADM4' : 'Cakupan wilayah terbatas'}</Badge></div>
          <p className="rs-daily-summary__lead">{area.sections[0]?.text}</p>
          <small><Clock3 size={14} aria-hidden="true"/> Diperiksa {formatSummaryWib(area.checkedAt)}</small>
          <Button size="sm" variant="secondary" onClick={() => toggle(area.areaId)}>{isExpanded ? 'Tutup detail' : 'Lihat Detail'}</Button>
          <MotionCollapse open={isExpanded} className="rs-daily-summary__collapse"><div className="rs-daily-summary__details">{area.sections.map((section, index) => <SummaryDetails key={`${section.category}-${index}`} section={section}/>)}</div></MotionCollapse>
        </Card>
      })}</div>
      <Card as="article" className="rs-daily-summary__regional">
        <div className="rs-daily-summary__area-title"><div><span className="rs-daily-summary__eyebrow">RINGKASAN REGIONAL</span><h3>Ringkasan Kebencanaan Hari Ini</h3><p>Sumatera Barat · data dan kejadian hanya untuk wilayah yang tercakup pada snapshot</p></div><Badge tone="warning">Bukan cakupan penuh provinsi</Badge></div>
        <p className="rs-daily-summary__lead">{summary.regional.sections[1]?.text}</p>
        <small><Clock3 size={14} aria-hidden="true"/> Diperiksa {formatSummaryWib(summary.regional.checkedAt)}</small>
        <Button size="sm" variant="secondary" onClick={() => toggle('regional')}>{expanded.includes('regional') ? 'Tutup detail' : 'Lihat Detail'}</Button>
        <MotionCollapse open={expanded.includes('regional')} className="rs-daily-summary__collapse"><div className="rs-daily-summary__details">{summary.regional.sections.map((section, index) => <SummaryDetails key={`${section.category}-${index}`} section={section}/>)}<aside><strong>Keterbatasan cakupan</strong><ul>{summary.regional.limitations.map(item => <li key={item}>{item}</li>)}</ul></aside></div></MotionCollapse>
      </Card>
    </>}
  </section>
}
