import { useQuery } from '@tanstack/react-query'
import { Select } from '../../components/ui/Select'
import { listRegions, type RegionOption } from './regionService'

export const WEST_SUMATRA_CODE = '13'
export const PADANG_CODE = '13.71'

export type MonitoringRegion = { code: string; name: string; level: 'province' | 'regency_city' | 'district'; parentName?: string }

type Props = { value: MonitoringRegion; onChange: (region: MonitoringRegion) => void }

export function RegionalMonitoringSelector({ value, onChange }: Props) {
  const provinces = useQuery({ queryKey: ['regions', 'province', null], queryFn: ({ signal }) => listRegions(null, 'province', signal) })
  const westSumatra = provinces.data?.find(item => item.code === WEST_SUMATRA_CODE)
  const regencies = useQuery({ queryKey: ['regions', 'regency_city', westSumatra?.id], queryFn: ({ signal }) => listRegions(westSumatra!.id, 'regency_city', signal), enabled: !!westSumatra })
  const selectedRegency = regencies.data?.find(item => value.code === item.code || value.code.startsWith(`${item.code}.`))
  const districts = useQuery({ queryKey: ['regions', 'district', selectedRegency?.id], queryFn: ({ signal }) => listRegions(selectedRegency!.id, 'district', signal), enabled: !!selectedRegency })
  const missingPilot = regencies.data && !regencies.data.some(item => item.code === PADANG_CODE)

  function choose(item: RegionOption | undefined) {
    if (!item) return
    onChange({ code: item.code, name: item.name, level: item.region_type === 'district' ? 'district' : 'regency_city', ...(item.region_type === 'district' && selectedRegency ? { parentName: selectedRegency.name } : {}) })
  }

  return <div className="regional-selector">
    <Select label="Wilayah pemantauan" value={value.level === 'province' ? WEST_SUMATRA_CODE : selectedRegency?.code ?? PADANG_CODE} disabled={regencies.isPending || regencies.isError || !!missingPilot} onChange={event => {
      if (event.target.value === WEST_SUMATRA_CODE) onChange({ code: WEST_SUMATRA_CODE, name: 'Seluruh Sumatera Barat', level: 'province' })
      else choose(regencies.data?.find(item => item.code === event.target.value))
    }}>
      <option value={WEST_SUMATRA_CODE}>Seluruh Sumatera Barat</option>
      {regencies.data?.map(item => <option key={item.id} value={item.code}>{item.code === PADANG_CODE ? 'Seluruh Kota Padang' : item.name}</option>)}
    </Select>
    {selectedRegency && <Select label="Kecamatan" value={value.level === 'district' ? value.code : ''} disabled={districts.isPending || districts.isError} onChange={event => {
      if (!event.target.value) choose(selectedRegency)
      else choose(districts.data?.find(item => item.code === event.target.value))
    }}>
      <option value="">Seluruh {selectedRegency.name}</option>
      {districts.data?.map(item => <option key={item.id} value={item.code}>{item.name}</option>)}
    </Select>}
    {(provinces.isError || regencies.isError || districts.isError || missingPilot) && <p role="alert">Direktori wilayah belum tersedia lengkap. Coba muat ulang halaman sebelum memakai filter wilayah.</p>}
    {regencies.data && <p className="muted">Direktori wilayah: {regencies.data.length} kabupaten/kota Sumatera Barat{selectedRegency && districts.data ? ` · ${districts.data.length} kecamatan ${selectedRegency.name}` : ''}. Jumlah ini adalah cakupan administratif, bukan jumlah data cuaca yang berhasil dimuat.</p>}
  </div>
}
