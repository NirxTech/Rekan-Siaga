import { useEffect, useMemo, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Activity, Camera, Check, ChevronRight, CircleAlert, Clock3, Database, Eye, FileCheck2, Gauge, RadioTower, RefreshCw, ShieldCheck, WifiOff } from 'lucide-react'
import { MotionListItem, MotionState } from '../../components/motion/MotionComponents'
import { Panel } from '../../components/shared/PageElements'
import { Alert } from '../../components/ui/Alert'
import { Badge, type BadgeTone } from '../../components/ui/Badge'
import { Button } from '../../components/ui/Button'
import { Dialog } from '../../components/ui/Dialog'
import { EmptyState } from '../../components/ui/EmptyState'
import { ErrorState } from '../../components/ui/ErrorState'
import { createSentinelEvidenceDownloadUrl, loadSentinelDashboard, openSentinelTestCase, reviewSentinelCase, sentinelBackendEnabled, type SentinelCaseRow, type SentinelObservationRow, type SentinelStationRow } from '../../features/sentinel/sentinelService'

type CommandData = Awaited<ReturnType<typeof loadSentinelDashboard>>
type CommandView = 'overview' | 'monitoring' | 'cases'
type ReviewTarget = { caseId: string; expectedVersion: number; status: 'IN_REVIEW' | 'RESOLVED' | 'DISMISSED'; summary: string }

const dateTime = new Intl.DateTimeFormat('id-ID', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Asia/Jakarta' })
const number = new Intl.NumberFormat('id-ID', { maximumFractionDigits: 2 })

function formatDate(value: string | null | undefined) {
  if (!value) return 'Belum tersedia'
  const parsed = new Date(value)
  return Number.isNaN(parsed.getTime()) ? 'Waktu tidak valid' : `${dateTime.format(parsed)} WIB`
}

function healthTone(status: SentinelStationRow['health_status']): BadgeTone {
  return status === 'ONLINE' ? 'success' : status === 'STALE' ? 'warning' : status === 'OFFLINE' ? 'danger' : 'neutral'
}
function qualityTone(status: SentinelObservationRow['quality_status']): BadgeTone {
  return status === 'VALID_TEST' ? 'success' : status === 'UNKNOWN' ? 'neutral' : 'warning'
}
function caseTone(status: SentinelCaseRow['case_status']): BadgeTone {
  return status === 'RESOLVED' ? 'success' : status === 'DISMISSED' ? 'neutral' : status === 'IN_REVIEW' ? 'primary' : 'warning'
}
function uniqueStations(rows: SentinelStationRow[]) { return [...new Map(rows.map(row => [row.station_id, row])).values()] }

function createDemoData(now = Date.now()): CommandData {
  const stationId = 'demo-station-01'
  const observations: SentinelObservationRow[] = [
    { id: 'demo-observation-03', station_id: stationId, device_id: 'demo-device-01', event_id: 'demo-event-03', observed_at: new Date(now - 3 * 60_000).toISOString(), received_at: new Date(now - 2.8 * 60_000).toISOString(), observation_type: 'WATER_LEVEL', measured_value: 18.4, unit: 'cm', quality_status: 'VALID_TEST', quality_score: .92, quality_reason: 'Fixture ruler terbaca pada bidang yang sama.', calibration_id: 'demo-calibration-01', setup_id: 'DEMO-SETUP-A', calibration_version: 'demo-v2', diagnostic_candidate_value: null, diagnostic_candidate_unit: null, source_type: 'SIMULATED_TEST', source_record_id: 'LOCAL-DEMO-03', source_url: null, source_authority: 'Fixture lokal RekanSiaga', source_fetched_at: null, evidence_path: null, mode: 'TEST' },
    { id: 'demo-observation-02', station_id: stationId, device_id: 'demo-device-01', event_id: 'demo-event-02', observed_at: new Date(now - 9 * 60_000).toISOString(), received_at: new Date(now - 8.7 * 60_000).toISOString(), observation_type: 'WATER_LEVEL', measured_value: null, unit: null, quality_status: 'LOW_CONFIDENCE', quality_score: .43, quality_reason: 'Penanda acuan sebagian terhalang; kandidat hanya untuk diagnosis.', calibration_id: 'demo-calibration-01', setup_id: 'DEMO-SETUP-A', calibration_version: 'demo-v2', diagnostic_candidate_value: 17.9, diagnostic_candidate_unit: 'cm', source_type: 'SIMULATED_TEST', source_record_id: 'LOCAL-DEMO-02', source_url: null, source_authority: 'Fixture lokal RekanSiaga', source_fetched_at: null, evidence_path: null, mode: 'TEST' },
    { id: 'demo-observation-01', station_id: stationId, device_id: 'demo-device-01', event_id: 'demo-event-01', observed_at: new Date(now - 14 * 60_000).toISOString(), received_at: new Date(now - 13.8 * 60_000).toISOString(), observation_type: 'WATER_LEVEL', measured_value: 16.7, unit: 'cm', quality_status: 'VALID_TEST', quality_score: .89, quality_reason: 'Fixture ruler terbaca pada bidang yang sama.', calibration_id: 'demo-calibration-01', setup_id: 'DEMO-SETUP-A', calibration_version: 'demo-v2', diagnostic_candidate_value: null, diagnostic_candidate_unit: null, source_type: 'SIMULATED_TEST', source_record_id: 'LOCAL-DEMO-01', source_url: null, source_authority: 'Fixture lokal RekanSiaga', source_fetched_at: null, evidence_path: null, mode: 'TEST' },
  ]
  return {
    stations: [{ station_id: stationId, station_code: 'DEMO-ST-01', station_name: 'Stasiun Kamera Lokal', region_id: null, device_id: 'demo-device-01', device_code: 'DEMO-CAM-01', device_state: 'SIMULATED', battery_percent: 76, last_heartbeat_at: new Date(now - 2 * 60_000).toISOString(), last_observation_at: observations[0].observed_at, health_status: 'ONLINE' }],
    observations,
    calibrations: [{ id: 'demo-calibration-01', station_id: stationId, calibration_version: 'demo-v2', configuration: { fixture: true }, mode: 'TEST', created_at: new Date(now - 24 * 60 * 60_000).toISOString(), created_by: null }],
    evidence: [],
    cases: [{ id: 'demo-case-01', case_origin: 'DEVICE_TEST', finding_code: 'OBSERVATION_INVALID', summary: 'Kualitas observasi perlu diperiksa', details: 'Kasus sintetis untuk demonstrasi alur operator.', case_status: 'OPEN', case_version: 1, mode: 'TEST', opened_at: new Date(now - 8 * 60_000).toISOString(), updated_at: new Date(now - 8 * 60_000).toISOString(), station_id: stationId, source_id: null, observation_id: 'demo-observation-02' }],
    sourceChecks: [], reviews: [], openingAudit: [], openingAuditAvailable: false,
  }
}

function metricValue(observation: SentinelObservationRow) {
  return observation.measured_value != null && observation.unit ? `${number.format(observation.measured_value)} ${observation.unit}` : 'Tidak ada nilai diterima'
}
function toCentimeters(value: number, unit: string | null) { return unit === 'mm' ? value / 10 : value }

function WaterLevelChart({ observations }: { observations: SentinelObservationRow[] }) {
  const points = observations.filter(item => item.observation_type === 'WATER_LEVEL' && (item.measured_value != null || item.diagnostic_candidate_value != null)).slice().reverse().map(item => ({
    id: item.id, value: toCentimeters(item.measured_value ?? item.diagnostic_candidate_value ?? 0, item.measured_value != null ? item.unit : item.diagnostic_candidate_unit), diagnostic: item.measured_value == null, at: item.observed_at,
  }))
  if (!points.length) return <EmptyState title="Belum ada riwayat ketinggian" description="Grafik hanya memakai nilai TEST yang tersimpan. Observasi tanpa nilai tetap tersedia pada detail diagnostik." />
  const values = points.map(item => item.value); const min = Math.min(...values); const max = Math.max(...values); const range = Math.max(max - min, 1)
  const plotted = points.map((item, index) => ({ ...item, x: points.length === 1 ? 50 : 8 + (index / (points.length - 1)) * 84, y: 82 - ((item.value - min) / range) * 64 }))
  const accepted = plotted.filter(item => !item.diagnostic)
  return <div className="command-chart">
    <div className="command-chart__legend"><span><i className="command-dot command-dot--accepted"/>Nilai diterima</span><span><i className="command-dot command-dot--diagnostic"/>Kandidat diagnostik</span></div>
    <svg viewBox="0 0 100 100" role="img" aria-label={`Riwayat ketinggian air TEST, ${points.length} observasi, rentang ${number.format(min)} sampai ${number.format(max)} sentimeter`}>
      <line x1="8" y1="18" x2="8" y2="82" className="command-chart__axis"/><line x1="8" y1="82" x2="92" y2="82" className="command-chart__axis"/>
      {accepted.length > 1 && <polyline points={accepted.map(item => `${item.x},${item.y}`).join(' ')} className="command-chart__line"/>}
      {plotted.map(item => <circle key={item.id} cx={item.x} cy={item.y} r="2.6" className={item.diagnostic ? 'command-chart__point command-chart__point--diagnostic' : 'command-chart__point'}/>)}
    </svg>
    <div className="command-chart__range"><span>{formatDate(points[0].at)}</span><strong>{number.format(min)}–{number.format(max)} cm</strong><span>{formatDate(points.at(-1)?.at)}</span></div>
    <p className="muted">Kandidat diagnostik tidak dihitung sebagai pengukuran tervalidasi atau status bahaya.</p>
  </div>
}

function LoadingCommandCenter() { return <div className="command-loading" role="status" aria-label="Memuat Command Center" aria-busy="true"><span/><span/><span/><span/></div> }

export function AdminSentinelPage() {
  const queryClient = useQueryClient()
  const [view, setView] = useState<CommandView>('overview')
  const [selectedStationId, setSelectedStationId] = useState('')
  const [selectedObservationId, setSelectedObservationId] = useState('')
  const [selectedCaseId, setSelectedCaseId] = useState('')
  const [reviewTarget, setReviewTarget] = useState<ReviewTarget | null>(null)
  const [reviewReason, setReviewReason] = useState('')
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'danger'; message: string } | null>(null)
  const [evidenceLink, setEvidenceLink] = useState<{ url: string; observationId: string; expiresAt: number } | null>(null)
  const [online, setOnline] = useState(() => navigator.onLine)
  const [demoCases, setDemoCases] = useState<SentinelCaseRow[] | null>(null)
  const demoData = useMemo(() => createDemoData(), [])
  const query = useQuery({ queryKey: ['sentinel', 'operator-command-center'], queryFn: loadSentinelDashboard, enabled: sentinelBackendEnabled, refetchInterval: sentinelBackendEnabled ? 30_000 : false, retry: false, refetchOnReconnect: 'always' })
  const baseData = sentinelBackendEnabled ? query.data : demoData
  const data = baseData ? { ...baseData, cases: demoCases ?? baseData.cases } : undefined
  const stations = uniqueStations(data?.stations ?? [])
  const activeStationId = selectedStationId || stations[0]?.station_id || ''
  const station = stations.find(item => item.station_id === activeStationId)
  const stationObservations = (data?.observations ?? []).filter(item => item.station_id === activeStationId)
  const selectedObservation = (data?.observations ?? []).find(item => item.id === selectedObservationId) ?? stationObservations[0]
  const selectedCalibration = (data?.calibrations ?? []).find(item => item.id === selectedObservation?.calibration_id)
  const selectedEvidence = (data?.evidence ?? []).find(item => item.observation_id === selectedObservation?.id)
  const activeCases = (data?.cases ?? []).filter(item => item.case_status === 'OPEN' || item.case_status === 'IN_REVIEW')
  const selectedCase = (data?.cases ?? []).find(item => item.id === selectedCaseId) ?? data?.cases[0]
  const latestObservation = data?.observations[0]

  useEffect(() => {
    const update = () => setOnline(navigator.onLine)
    window.addEventListener('online', update); window.addEventListener('offline', update)
    return () => { window.removeEventListener('online', update); window.removeEventListener('offline', update) }
  }, [])
  useEffect(() => {
    if (!evidenceLink) return
    const remaining = evidenceLink.expiresAt - Date.now()
    if (remaining <= 0) { setEvidenceLink(null); return }
    const timer = window.setTimeout(() => setEvidenceLink(null), remaining)
    return () => window.clearTimeout(timer)
  }, [evidenceLink])

  const reviewMutation = useMutation({ mutationFn: reviewSentinelCase, onSuccess: async () => { setEvidenceLink(null); setFeedback({ tone: 'success', message: 'Review tersimpan bersama versi kasus dan audit operator.' }); setReviewTarget(null); setReviewReason(''); await queryClient.invalidateQueries({ queryKey: ['sentinel', 'operator-command-center'] }) }, onError: () => { setEvidenceLink(null); setFeedback({ tone: 'danger', message: 'Review tidak tersimpan. Muat ulang karena kasus mungkin sudah diubah operator lain.' }) } })
  const openCaseMutation = useMutation({ mutationFn: openSentinelTestCase, onSuccess: async result => { setEvidenceLink(null); setFeedback({ tone: 'success', message: result?.duplicate ? 'Kasus TEST sudah ada dan tidak diduplikasi.' : 'Kasus TEST internal dibuat. Tidak ada peringatan publik yang dipicu.' }); await queryClient.invalidateQueries({ queryKey: ['sentinel', 'operator-command-center'] }) }, onError: () => { setEvidenceLink(null); setFeedback({ tone: 'danger', message: 'Kasus tidak dapat dibuat. Periksa role operator dan status observasi.' }) } })
  const evidenceMutation = useMutation({ mutationFn: createSentinelEvidenceDownloadUrl, onSuccess: result => { if (!selectedObservation) return; setEvidenceLink({ url: result.signedUrl, observationId: selectedObservation.id, expiresAt: Date.now() + result.expiresInSeconds * 1000 }); setFeedback({ tone: 'success', message: `Tautan bukti privat siap dan berlaku ${result.expiresInSeconds} detik.` }) }, onError: () => { setEvidenceLink(null); setFeedback({ tone: 'danger', message: 'Bukti privat tidak dapat dibuka. Tautan tidak diterbitkan; periksa sesi dan izin operator.' }) } })

  function requestReview(item: SentinelCaseRow, status: ReviewTarget['status']) { setReviewReason(''); setReviewTarget({ caseId: item.id, expectedVersion: item.case_version, status, summary: item.summary }) }
  function applyDemoReview() {
    if (!reviewTarget || !data) return
    setDemoCases(data.cases.map(item => item.id === reviewTarget.caseId ? { ...item, case_status: reviewTarget.status, case_version: item.case_version + 1, updated_at: new Date().toISOString() } : item))
    setEvidenceLink(null); setFeedback({ tone: 'success', message: 'Review dicatat hanya pada sesi LOCAL DEMO ini; tidak menulis ke Supabase atau membuat peringatan publik.' }); setReviewTarget(null); setReviewReason('')
  }

  return <div className="operator-command-center">
    <header className="command-header"><div><h1>Operator Command Center</h1><p>Monitor RekanVision, periksa kualitas bukti, dan tindak lanjuti kasus Sentinel dari satu ruang kerja internal.</p></div><div className="command-header__status"><Badge tone={sentinelBackendEnabled ? 'success' : 'warning'}>{sentinelBackendEnabled ? 'SUPABASE DEV · INTERNAL' : 'LOCAL DEMO · SINTETIS'}</Badge><span><Clock3 size={15}/> Sinkronisasi {sentinelBackendEnabled && query.dataUpdatedAt ? formatDate(new Date(query.dataUpdatedAt).toISOString()) : 'tidak aktif'}</span></div></header>
    <Alert tone="warning">Semua observasi kamera di ruang ini berstatus <strong>TEST</strong>. Kesegaran dan kualitas data bukan bukti kondisi aman, bukan pengukuran bahaya terkalibrasi, dan tidak dapat memicu peringatan publik.</Alert>
    {!online && <Alert tone="danger"><WifiOff size={18}/> Perangkat terputus. Data yang terlihat mungkin tidak mutakhir; tindakan review dinonaktifkan sampai koneksi kembali.</Alert>}
    {feedback && <div className={`command-feedback command-feedback--${feedback.tone}`} role={feedback.tone === 'danger' ? 'alert' : 'status'}>{feedback.tone === 'danger' ? <CircleAlert size={17}/> : <Check size={17}/>}<span>{feedback.message}</span>{evidenceLink && evidenceLink.observationId === selectedObservation?.id && <a href={evidenceLink.url} target="_blank" rel="noreferrer">Buka bukti privat</a>}</div>}
    <nav className="command-tabs" aria-label="Bagian Command Center">{([['overview', 'Ringkasan', Activity], ['monitoring', 'RekanVision', Camera], ['cases', `Kasus (${activeCases.length})`, FileCheck2]] as const).map(([id, label, Icon]) => <button key={id} className={view === id ? 'active' : ''} aria-current={view === id ? 'page' : undefined} onClick={() => { setEvidenceLink(null); setView(id) }}><Icon size={17}/>{label}</button>)}<Button variant="secondary" size="sm" loading={query.isFetching} disabled={!sentinelBackendEnabled} onClick={() => void query.refetch()}><RefreshCw size={16}/> Muat ulang</Button></nav>
    {sentinelBackendEnabled && query.isPending && <LoadingCommandCenter/>}
    {sentinelBackendEnabled && query.isError && !query.data && <ErrorState message="Data Sentinel tidak dapat dibaca. Command Center gagal tertutup; periksa sesi, role operator, dan kontrak Supabase Dev." onRetry={() => void query.refetch()}/>} 
    {sentinelBackendEnabled && query.isError && query.data && <Alert tone="warning">Pembaruan gagal. Data terakhir yang berhasil disinkronkan pada {query.dataUpdatedAt ? formatDate(new Date(query.dataUpdatedAt).toISOString()) : 'waktu yang tidak tersedia'} tetap ditampilkan sebagai data lama; coba muat ulang.</Alert>}
    {data && <MotionState state={view}>
      {view === 'overview' && <>
        <div className="command-metrics">
          <Panel><span className="command-metric__icon"><RadioTower size={20}/></span><div><span>Stasiun online</span><strong>{stations.filter(item => item.health_status === 'ONLINE').length}<small> / {stations.length}</small></strong><p>{stations.some(item => item.health_status !== 'ONLINE') ? 'Perlu cek stasiun stale, offline, atau unknown.' : 'Heartbeat seluruh stasiun tersedia.'}</p></div></Panel>
          <Panel><span className="command-metric__icon"><Gauge size={20}/></span><div><span>Observasi terbaru</span><strong>{latestObservation ? metricValue(latestObservation) : '—'}</strong><p>{latestObservation ? `${latestObservation.quality_status} · ${formatDate(latestObservation.observed_at)}` : 'Belum ada observasi.'}</p></div></Panel>
          <Panel><span className="command-metric__icon"><CircleAlert size={20}/></span><div><span>Kasus aktif</span><strong>{activeCases.length}</strong><p>{activeCases.filter(item => item.case_status === 'OPEN').length} belum mulai ditinjau.</p></div></Panel>
          <Panel><span className="command-metric__icon"><ShieldCheck size={20}/></span><div><span>Kalibrasi tercatat</span><strong>{data.calibrations.length}</strong><p>Provenance TEST; akurasi tetap memerlukan MAE/RMSE.</p></div></Panel>
        </div>
        <div className="command-overview-grid">
          <Panel><div className="command-section-heading"><div><h2>Status stasiun & perangkat</h2><p>Heartbeat dan observasi terakhir dari registry Sentinel.</p></div><Button variant="ghost" size="sm" onClick={() => setView('monitoring')}>Buka monitoring <ChevronRight size={16}/></Button></div>{stations.length === 0 ? <EmptyState title="Belum ada stasiun" description="Registry internal belum memiliki stasiun yang dapat dibaca oleh akun ini."/> : <div className="command-station-list">{stations.slice(0, 5).map(item => <button key={item.station_id} onClick={() => { setSelectedStationId(item.station_id); setView('monitoring') }}><span className={`command-health command-health--${item.health_status.toLowerCase()}`}/><span><strong>{item.station_name}</strong><small>{item.device_code ?? 'Perangkat belum terdaftar'} · heartbeat {formatDate(item.last_heartbeat_at)}</small></span><Badge tone={healthTone(item.health_status)}>{item.health_status}</Badge><ChevronRight size={17}/></button>)}</div>}</Panel>
          <Panel><div className="command-section-heading"><div><h2>Antrean kasus internal</h2><p>Prioritas tindakan operator, tidak terlihat oleh publik.</p></div><Button variant="ghost" size="sm" onClick={() => setView('cases')}>Lihat semua <ChevronRight size={16}/></Button></div>{activeCases.length === 0 ? <EmptyState title="Tidak ada kasus aktif" description="Tidak ada temuan internal yang sedang menunggu review. Ini bukan pernyataan bahwa wilayah aman."/> : <div className="command-case-queue">{activeCases.slice(0, 4).map(item => <button key={item.id} onClick={() => { setSelectedCaseId(item.id); setView('cases') }}><span><strong>{item.summary}</strong><small>{item.finding_code} · {formatDate(item.updated_at)}</small></span><Badge tone={caseTone(item.case_status)}>{item.case_status}</Badge><ChevronRight size={17}/></button>)}</div>}</Panel>
        </div>
        <Panel><div className="command-section-heading"><div><h2>Observasi terbaru</h2><p>Nilai, kualitas, dan kesegaran ditampilkan bersama agar tidak menyesatkan.</p></div></div><div className="command-observation-table"><table><thead><tr><th>Waktu</th><th>Stasiun</th><th>Nilai TEST</th><th>Kualitas</th><th>Kalibrasi</th></tr></thead><tbody>{data.observations.slice(0, 8).map(item => <tr key={item.id}><td>{formatDate(item.observed_at)}</td><td>{stations.find(row => row.station_id === item.station_id)?.station_name ?? item.station_id}</td><td>{metricValue(item)}</td><td><Badge tone={qualityTone(item.quality_status)}>{item.quality_status}</Badge></td><td>{item.calibration_version ?? 'Tidak tersedia'}</td></tr>)}</tbody></table>{data.observations.length === 0 && <EmptyState title="Belum ada observasi" description="Observasi TEST akan tampil setelah diterima oleh kontrak Sentinel."/>}</div></Panel>
      </>}
      {view === 'monitoring' && <>
        <Panel><div className="command-monitor-toolbar"><label htmlFor="command-station">Stasiun RekanVision<select id="command-station" value={activeStationId} onChange={event => { setEvidenceLink(null); setSelectedStationId(event.target.value); setSelectedObservationId('') }}>{stations.map(item => <option key={item.station_id} value={item.station_id}>{item.station_code} · {item.station_name}</option>)}</select></label>{station && <div className="command-station-freshness"><Badge tone={healthTone(station.health_status)}>{station.health_status}</Badge><span>Heartbeat {formatDate(station.last_heartbeat_at)}</span><span>Observasi {formatDate(station.last_observation_at)}</span></div>}</div></Panel>
        <div className="command-monitor-grid"><Panel><div className="command-section-heading"><div><h2>Riwayat ketinggian air</h2><p>Nilai TEST aktual dan kandidat diagnostik dipisahkan secara visual.</p></div></div><WaterLevelChart observations={stationObservations}/></Panel><Panel><div className="command-section-heading"><div><h2>Preview kamera operator</h2><p>Stream mentah tetap privat dan tidak diteruskan ke aplikasi publik.</p></div><Badge tone="neutral">TIDAK TERSEDIA</Badge></div><div className="command-camera-empty"><Camera size={34}/><strong>Live stream belum diimplementasikan</strong><p>P3 memakai capture frame terbatas melalui Camera Lab dan ADB, bukan stream lokal. Preview akan aktif hanya setelah URL stream lokal yang nyata dan terotorisasi tersedia.</p></div></Panel></div>
        <div className="command-detail-grid">
          <Panel><div className="command-section-heading"><div><h2>Observasi diagnostik</h2><p>Pilih observasi untuk melihat mutu, kalibrasi, dan bukti privat.</p></div></div>{stationObservations.length === 0 ? <EmptyState title="Belum ada observasi stasiun" description="Tidak ada data TEST yang dapat ditampilkan untuk stasiun ini."/> : <div className="command-observation-list">{stationObservations.map(item => <button key={item.id} className={selectedObservation?.id === item.id ? 'active' : ''} onClick={() => { setEvidenceLink(null); setSelectedObservationId(item.id) }}><span><strong>{item.observation_type}</strong><small>{formatDate(item.observed_at)} · {metricValue(item)}</small></span><Badge tone={qualityTone(item.quality_status)}>{item.quality_status}</Badge></button>)}</div>}</Panel>
          <Panel>{!selectedObservation ? <EmptyState title="Pilih observasi" description="Detail diagnostik dan akses bukti akan tampil di sini."/> : <><div className="command-section-heading"><div><h2>Detail observasi</h2><p>{selectedObservation.id}</p></div><Badge tone={qualityTone(selectedObservation.quality_status)}>{selectedObservation.mode} · {selectedObservation.quality_status}</Badge></div><dl className="command-facts"><div><dt>Nilai diterima</dt><dd>{metricValue(selectedObservation)}</dd></div><div><dt>Kandidat diagnostik</dt><dd>{selectedObservation.diagnostic_candidate_value == null ? 'Tidak ada' : `${number.format(selectedObservation.diagnostic_candidate_value)} ${selectedObservation.diagnostic_candidate_unit}`}</dd></div><div><dt>Skor / alasan kualitas</dt><dd>{selectedObservation.quality_score == null ? 'Skor tidak tersedia' : number.format(selectedObservation.quality_score)} · {selectedObservation.quality_reason ?? 'Alasan tidak dicantumkan'}</dd></div><div><dt>Setup / kalibrasi</dt><dd>{selectedObservation.setup_id ?? 'Tidak tersedia'} / {selectedObservation.calibration_version ?? 'Tidak tersedia'}</dd></div><div><dt>Waktu observasi / diterima</dt><dd>{formatDate(selectedObservation.observed_at)} / {formatDate(selectedObservation.received_at)}</dd></div><div><dt>Provenance</dt><dd>{selectedObservation.source_type ?? 'Tidak dicantumkan'} · {selectedObservation.source_authority ?? 'Tidak dicantumkan'}</dd></div></dl><div className="command-detail-actions">{selectedEvidence ? <Button variant="secondary" loading={evidenceMutation.isPending} onClick={() => evidenceMutation.mutate(selectedEvidence.storage_path)}><Eye size={16}/> Akses bukti privat</Button> : <Button variant="secondary" disabled><Eye size={16}/> Bukti tidak tersedia</Button>}{selectedObservation.mode === 'TEST' && <Button variant="secondary" disabled={!sentinelBackendEnabled || openCaseMutation.isPending || data.cases.some(item => item.observation_id === selectedObservation.id)} onClick={() => openCaseMutation.mutate(selectedObservation.id)}>{data.cases.some(item => item.observation_id === selectedObservation.id) ? 'Kasus sudah ada' : 'Buat kasus TEST'}</Button>}</div><p className="muted">{selectedCalibration ? `Kalibrasi ${selectedCalibration.calibration_version} tercatat ${formatDate(selectedCalibration.created_at)}. Catatan ini tidak membuktikan akurasi tanpa validasi ground truth dan MAE/RMSE.` : 'Kalibrasi terkait tidak dapat dibaca; observasi tidak boleh diperlakukan sebagai pengukuran terkalibrasi.'}</p></>}</Panel>
        </div>
      </>}
      {view === 'cases' && <div className="command-cases-layout">
        <Panel><div className="command-section-heading"><div><h2>Sentinel Cases</h2><p>Temuan internal, kualitas, dan status review.</p></div><Badge tone="primary">OPERATOR ONLY</Badge></div>{data.cases.length === 0 ? <EmptyState title="Belum ada kasus" description="Kasus TEST dapat dibuat dari observasi tersimpan yang memerlukan pemeriksaan."/> : <div className="command-case-list">{data.cases.map(item => <MotionListItem key={item.id} itemKey={item.id}><button className={selectedCase?.id === item.id ? 'active' : ''} onClick={() => setSelectedCaseId(item.id)}><span><strong>{item.summary}</strong><small>{item.finding_code} · {formatDate(item.updated_at)}</small></span><Badge tone={caseTone(item.case_status)}>{item.case_status}</Badge></button></MotionListItem>)}</div>}</Panel>
        <Panel>{!selectedCase ? <EmptyState title="Pilih kasus" description="Detail, audit, dan tindakan review akan tampil di sini."/> : <><div className="command-section-heading"><div><h2>{selectedCase.summary}</h2><p>{selectedCase.id} · versi {selectedCase.case_version}</p></div><Badge tone={caseTone(selectedCase.case_status)}>{selectedCase.case_status} · {selectedCase.mode}</Badge></div><dl className="command-facts"><div><dt>Klasifikasi</dt><dd>{selectedCase.finding_code} · {selectedCase.case_origin}</dd></div><div><dt>Detail</dt><dd>{selectedCase.details ?? 'Tidak ada detail tambahan.'}</dd></div><div><dt>Observasi / stasiun</dt><dd>{selectedCase.observation_id ?? 'Tidak terkait'} / {selectedCase.station_id ?? 'Tidak terkait'}</dd></div><div><dt>Dibuka / diperbarui</dt><dd>{formatDate(selectedCase.opened_at)} / {formatDate(selectedCase.updated_at)}</dd></div></dl><div className="command-audit"><h3>Jejak audit</h3>{!data.openingAuditAvailable && <Alert tone="warning">Audit pembukaan kasus belum tersedia pada kontrak backend ini. Riwayat review yang tersedia tetap ditampilkan.</Alert>}{data.openingAudit.filter(item => item.case_id === selectedCase.id).map(item => <p key={item.id}><Database size={15}/><span>Dibuka dari observasi oleh {item.actor_id}<small>{formatDate(item.occurred_at)} · {item.details}</small></span></p>)}{data.reviews.filter(item => String(item.case_id) === selectedCase.id).map(item => <p key={String(item.id)}><FileCheck2 size={15}/><span>{String(item.from_status)} → {String(item.to_status)} oleh {String(item.actor_id)}<small>{formatDate(String(item.reviewed_at))} · {String(item.reason)}</small></span></p>)}{data.openingAuditAvailable && !data.openingAudit.some(item => item.case_id === selectedCase.id) && !data.reviews.some(item => String(item.case_id) === selectedCase.id) && <p className="muted">Belum ada riwayat review tambahan yang dapat dibaca.</p>}</div><div className="command-detail-actions">{selectedCase.case_status === 'OPEN' && <Button onClick={() => requestReview(selectedCase, 'IN_REVIEW')}>Mulai review</Button>}{selectedCase.case_status === 'IN_REVIEW' && <><Button onClick={() => requestReview(selectedCase, 'RESOLVED')}>Tandai selesai</Button><Button variant="secondary" onClick={() => requestReview(selectedCase, 'DISMISSED')}>Tutup kasus</Button></>}</div></>}</Panel>
      </div>}
    </MotionState>}
    <Dialog open={reviewTarget !== null} onClose={() => { if (!reviewMutation.isPending) setReviewTarget(null) }} title="Catat keputusan operator" description={reviewTarget ? `${reviewTarget.summary} · keputusan dicatat dengan versi kasus dan identitas staf.` : undefined} footer={<><Button variant="secondary" disabled={reviewMutation.isPending} onClick={() => setReviewTarget(null)}>Batal</Button><Button loading={reviewMutation.isPending} disabled={!reviewReason.trim() || !reviewTarget || !online} onClick={() => reviewTarget && (sentinelBackendEnabled ? reviewMutation.mutate({ caseId: reviewTarget.caseId, expectedVersion: reviewTarget.expectedVersion, status: reviewTarget.status, reason: reviewReason.trim() }) : applyDemoReview())}>Simpan keputusan</Button></>}>
      {!sentinelBackendEnabled && <Alert tone="warning">LOCAL DEMO: keputusan hanya mengubah state sesi browser dan tidak tersimpan ke backend.</Alert>}<label htmlFor="command-review-reason">Alasan keputusan <span aria-hidden="true">*</span></label><textarea id="command-review-reason" required minLength={1} maxLength={4000} rows={4} value={reviewReason} onChange={event => setReviewReason(event.target.value)}/><p className="muted">Wajib diisi, maksimal 4.000 karakter. Tindakan ini tidak menerbitkan peringatan publik.</p>
    </Dialog>
  </div>
}
