import { useQuery } from '@tanstack/react-query'
import { Activity, RefreshCw } from 'lucide-react'
import { Badge } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Card } from '../../components/ui/Card'
import { formatDate } from '../../lib/publicFormatting'
import { getOfficialData } from './officialDataService'

export function OfficialSourceHealth() {
  const quake = useQuery({ queryKey: ['official-data', 'earthquakes'], queryFn: ({ signal }) => getOfficialData('earthquakes', signal), staleTime: 60_000 })
  const warnings = useQuery({ queryKey: ['official-data', 'weather-alerts'], queryFn: ({ signal }) => getOfficialData('weather_alerts', signal), staleTime: 60_000 })
  return <Card as="section" className="official-source-health" aria-labelledby="official-source-health-title">
    <div className="section-heading"><div><h1 id="official-source-health-title"><Activity size={20} aria-hidden="true"/> Sumber resmi BMKG</h1><p className="muted">Monitor baca-saja; tidak membuat atau menerbitkan peringatan RekanSiaga.</p></div><Button variant="secondary" loading={quake.isFetching || warnings.isFetching} onClick={() => { void quake.refetch(); void warnings.refetch() }}><RefreshCw size={16} aria-hidden="true"/> Periksa ulang</Button></div>
    <div className="public-card-grid">{[
      { label: 'Data gempa terbaru', query: quake, count: quake.data?.earthquakes.length },
      { label: 'Feed peringatan dini cuaca', query: warnings, count: warnings.data?.alerts.length },
    ].map(({ label, query, count }) => <div key={label} className="official-source-health__item"><h2>{label}</h2>{query.isPending ? <span role="status">Memeriksa sumber…</span> : query.isError ? <Badge tone="warning">Tidak tersedia</Badge> : <><Badge tone={query.data?.freshness === 'fresh' ? 'success' : 'warning'}>{query.data?.freshness === 'fresh' ? 'Respons sumber diterima' : 'Menggunakan cache lama'}</Badge><p>{count} rekaman. Pengambilan terakhir: {query.data?.fetchedAt ? formatDate(query.data.fetchedAt) : 'belum tersedia'}.</p></>}</div>)}
    </div>
  </Card>
}
