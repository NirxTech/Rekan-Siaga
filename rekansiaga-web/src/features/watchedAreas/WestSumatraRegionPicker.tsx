import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { Select } from '../../components/ui/Select'
import { getRegionPath, listRegions, type RegionOption } from '../regions/regionService'
import type { WatchedAreaInput, WatchedAreaLevel } from './watchedAreaStore'

export type CanonicalWatchedRegion = Pick<WatchedAreaInput, 'region_id' | 'region_code' | 'region_name' | 'admin_level'>
type Props = { value?: string; onChange: (region: CanonicalWatchedRegion | null) => void }
const level = (type: RegionOption['region_type']): WatchedAreaLevel => type === 'province' ? 'province' : type === 'district' ? 'district' : type === 'village' ? 'village' : 'regency_city'

export function WestSumatraRegionPicker({ value, onChange }: Props) {
  const [overridePath, setOverridePath] = useState<RegionOption[] | null>(null)
  const provinces = useQuery({ queryKey: ['regions', 'province', null], queryFn: ({ signal }) => listRegions(null, 'province', signal) })
  const path = useQuery({ queryKey: ['regions', 'path', value], queryFn: ({ signal }) => value ? getRegionPath(value, signal) : Promise.resolve([]), enabled: !!value })
  const selectedRows = overridePath ?? (path.data?.[0]?.code === '13' ? path.data : [])
  const selected = {
    province: selectedRows[0],
    regency: selectedRows[1],
    district: selectedRows[2],
    village: selectedRows[3],
  }
  const province = provinces.data?.find(row => row.code === '13')
  const municipalities = useQuery({ queryKey: ['regions', 'regency_city', province?.id], queryFn: ({ signal }) => listRegions(province!.id, 'regency_city', signal), enabled: !!province })
  const regency = selected.regency
  const districts = useQuery({ queryKey: ['regions', 'district', regency?.id], queryFn: ({ signal }) => listRegions(regency!.id, 'district', signal), enabled: !!regency })
  const district = selected.district
  const villages = useQuery({ queryKey: ['regions', 'village', district?.id], queryFn: ({ signal }) => listRegions(district!.id, 'village', signal), enabled: !!district })
  const emitWithPath = (item: RegionOption | null, pathItems: RegionOption[]) => {
    if (!item) { onChange(null); return }
    const itemPath = pathItems.some(row => row.id === item.id) ? pathItems.slice(0, pathItems.findIndex(row => row.id === item.id) + 1) : [...pathItems, item]
    const displayName = itemPath.map(row => row.code === '13.71' ? 'Kota Padang' : row.name).join(', ')
    onChange({ region_id: item.id, region_code: item.code, region_name: displayName, admin_level: level(item.region_type) })
  }
  const error = provinces.error || municipalities.error || districts.error || villages.error || path.error
  return <div className="watched-region-picker">
    <Select label="Kabupaten / kota" value={selected.regency?.id ?? (selected.province?.id === province?.id ? province?.id : '') ?? ''} disabled={provinces.isLoading || municipalities.isLoading || !province || !!error} onChange={event => {
      if (event.target.value === province?.id) {
        const chosenProvince = province
        setOverridePath([chosenProvince])
        emitWithPath(chosenProvince, [chosenProvince])
        return
      }
      if (!event.target.value) { setOverridePath([]); onChange(null); return }
      const item = municipalities.data?.find(row => row.id === event.target.value) ?? null
      const next = item && province ? [province, item] : province ? [province] : []
      setOverridePath(next)
      emitWithPath(item, next)
    }}>
      <option value="">Pilih kabupaten / kota</option>
      {province && <option value={province.id}>Seluruh Sumatera Barat</option>}
      {municipalities.data?.map(item => <option key={item.id} value={item.id}>{item.code === '13.71' ? 'Kota Padang' : item.name}</option>)}
    </Select>
    {selected.regency && <Select label="Kecamatan (opsional)" value={selected.district?.id ?? ''} disabled={districts.isLoading || !!error} onChange={event => {
      const item = districts.data?.find(row => row.id === event.target.value) ?? null
      const next = item ? [province!, regency!, item] : [province!, regency!]
      setOverridePath(next)
      emitWithPath(item ?? regency ?? null, next)
    }}>
      <option value="">Seluruh {regency!.name}</option>
      {districts.data?.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}
    </Select>}
    {selected.district && <Select label="Desa / kelurahan / nagari (opsional)" value={selected.village?.id ?? ''} disabled={villages.isLoading || !!error} onChange={event => {
      const item = villages.data?.find(row => row.id === event.target.value) ?? null
      const next = item ? [province!, regency!, district!, item] : [province!, regency!, district!]
      setOverridePath(next)
      emitWithPath(item ?? district ?? null, next)
    }}>
      <option value="">Seluruh {district!.name}</option>
      {villages.data?.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}
    </Select>}
    {(error || (!provinces.isLoading && !province) || (!municipalities.isLoading && province && !municipalities.data?.length)) && <p role="alert">Direktori canonical Sumatera Barat belum tersedia. Wilayah tidak dapat disimpan sampai direktori berhasil dimuat.</p>}
  </div>
}
