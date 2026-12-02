import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { Activity, MapPinned, Clock } from 'lucide-react'
import { PageHeader } from '../../components/shared/PageElements'
import { Card } from '../../components/ui/Card'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { LinkButton } from '../../components/ui/LinkButton'
import { Input } from '../../components/ui/Input'
import { Select } from '../../components/ui/Select'
import { Pagination } from '../../components/shared/Pagination'
import { ContentSection } from '../../components/shared/ContentSection'
import { MonitoringFilters, type MonitoringFilterValues } from '../../features/disasters/MonitoringFilters'
import { DisasterCard } from '../../features/disasters/DisasterCard'
import { contentFeedback } from '../../features/content/usePublicContent'
import { getPublicEventPage } from '../../features/content/eventFeed'
import { useDebouncedValue } from '../../hooks/useDebouncedValue'
import { formatDate } from '../../lib/publicFormatting'
import { LocationAlertFeed } from '../../features/notifications/LocationAlertFeed'
import { OfficialDataPanel } from '../../features/officialData/OfficialDataPanel'
import { RegionalMonitoringSelector, PADANG_CODE, type MonitoringRegion } from '../../features/regions/RegionalMonitoringSelector'
import { WatchedAreasPanel } from '../../features/watchedAreas/WatchedAreasPanel'
import { MotionReveal } from '../../components/motion/MotionComponents'
export function MonitoringPage() {
  const [region, setRegion] = useState<MonitoringRegion>({ code: PADANG_CODE, name: 'Seluruh Kota Padang', level: 'regency_city' })
  const [filters, setFilters] = useState<MonitoringFilterValues>({ region: 'Seluruh Kota Padang', regionCode: PADANG_CODE, kind: '', status: '' })
  const [search,setSearch] = useState(''), [sort,setSort] = useState<'updated'|'occurred'>('updated'), [page,setPage] = useState(1)
  const debounced = useDebouncedValue(search)
  const query = useQuery({ queryKey:['public-content','event-feed',filters,debounced,sort,page], queryFn:({signal})=>getPublicEventPage({regionCode:filters.regionCode??'',kind:filters.kind,status:filters.status,search:debounced,sort},page,12,signal) })
  const lastPage = Math.max(1, Math.ceil((query.data?.total ?? 0) / 12))
  const pageOutOfRange = !!query.data && page > lastPage
  const available = !!query.data && !query.isError
  const filtered = !!(filters.kind || filters.status || debounced)
  return <>
    <PageHeader title="Pemantauan Kebencanaan" description="Informasi resmi dan laporan masyarakat untuk Kota Padang dan Sumatera Barat."/>
    <nav className="monitoring-section-nav" aria-label="Bagian pemantauan">
      <a href="#monitoring-summary">Ringkasan</a><a href="#monitoring-forecast-card">Prakiraan</a><a href="#monitoring-alerts">Peringatan resmi</a><a href="#monitoring-earthquakes">Gempa</a><a href="#monitoring-events">Kejadian</a><a href="#monitoring-favorites">RekanPantau</a>
    </nav>
    <MotionReveal><Card id="monitoring-summary"><div className="section-heading"><div><h2>{region.name}</h2><p className="muted">Ringkasan wilayah aktif. Informasi mengikuti cakupan sumber yang dapat diverifikasi.</p></div></div><RegionalMonitoringSelector value={region} onChange={value => { setRegion(value); setFilters(current => ({ ...current, region: value.name, regionCode: value.code })); setPage(1) }}/></Card></MotionReveal>
    <div className="public-card-grid summary-grid">{[
      {title:'Kejadian sesuai filter',value:available?String(query.data!.total):'Belum tersedia',text:'Jumlah seluruh hasil, bukan hanya halaman ini. Daftar kosong bukan berarti aman.',Icon:Activity},
      {title:'Wilayah kejadian',value:available?String(query.data!.regions_count):'Belum tersedia',text:'Wilayah berbeda pada kejadian/lokasi publik yang sesuai filter; bukan jumlah master wilayah.',Icon:MapPinned},
      {title:'Pembaruan informasi',value:available&&query.data?.updated_at?formatDate(query.data.updated_at):'Belum tersedia',text:'Waktu perubahan data kejadian/sumber. Diperbarui di latar belakang saat halaman aktif.',Icon:Clock},
    ].map(({title,value,text,Icon})=><Card key={title}><span className="summary-icon"><Icon aria-hidden="true"/></span><h2>{title}</h2><p>{value}</p><p className="muted">{text}</p></Card>)}</div>
    <div id="monitoring-favorites"><WatchedAreasPanel/></div>
    <div id="monitoring-alerts-feed"><LocationAlertFeed/></div>
    <div id="monitoring-forecast"><OfficialDataPanel region={region}/></div>
    <section className="monitoring-community" aria-labelledby="community-title"><div className="section-heading"><div><h2 id="community-title">Laporan Masyarakat</h2><p className="muted">Informasi warga dikelola melalui verifikasi operator RekanSiaga. Laporan terverifikasi tetap bersumber dari masyarakat, bukan peringatan resmi BMKG.</p></div></div><Card><h3>Daftar laporan untuk {region.name}</h3><p>Daftar publik per wilayah belum tersedia melalui kontrak backend saat ini. Status dan rincian laporan hanya dapat dilihat pemiliknya dengan kode serta token pelacakan. Kejadian terbit di bawah ini dapat berasal dari peninjauan staf, tetapi bukan daftar laporan individual.</p><div className="action-row"><LinkButton to="/laporan" variant="secondary">Kirim laporan</LinkButton><LinkButton to="/laporan/lacak" variant="ghost">Lacak laporan sendiri</LinkButton></div></Card></section>
    <Card id="monitoring-events"><div className="section-heading"><h2>Filter kejadian</h2><Badge>Kejadian terbit</Badge><Button variant="secondary" loading={query.isFetching} onClick={()=>{void query.refetch()}}>Muat ulang</Button></div>
      <MonitoringFilters value={filters} onChange={value=>{setFilters(value);setPage(1)}} kinds={query.data?.kinds??[]} hideRegion/>
      <div className="admin-toolbar"><Input label="Cari judul kejadian" type="search" maxLength={120} value={search} onChange={e=>{setSearch(e.target.value);setPage(1)}}/><Select label="Urutkan" value={sort} onChange={e=>{setSort(e.target.value as 'updated'|'occurred');setPage(1)}}><option value="updated">Pembaruan terbaru</option><option value="occurred">Waktu kejadian terbaru</option></Select></div>
      <p className="muted">Verifikasi laporan, status kejadian, dan publikasi adalah keputusan berbeda. Wilayah dicocokkan melalui kode resmi beserta turunannya.</p>
    </Card>
    <section><h2>Daftar kejadian</h2>{pageOutOfRange && <p role="status">Halaman ini sudah tidak tersedia setelah daftar diperbarui. <Button variant="secondary" onClick={() => setPage(lastPage)}>Buka halaman terakhir</Button></p>}<ContentSection {...contentFeedback(query)} hasData={!!query.data?.events.length} empty={filtered?'Tidak ada kejadian yang cocok dengan filter di wilayah ini':'Belum ada kejadian yang diterbitkan untuk wilayah ini'}><div className="public-card-grid">{query.data?.events.map(event=><DisasterCard key={event.id} event={event}/>)}</div></ContentSection><Pagination page={page} totalPages={Math.ceil((query.data?.total??0)/12)} onChange={setPage}/></section>
  </>
}
