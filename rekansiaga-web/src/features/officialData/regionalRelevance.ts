import type { MonitoringRegion } from '../regions/RegionalMonitoringSelector'
import type { OfficialCapAlert, OfficialEarthquakes } from './officialDataService'

const normalize = (value: string) => value.toLocaleLowerCase('id-ID').replace(/\s+/g, ' ').trim()
const westSumatra = 'sumatera barat'
const segments = (value: string) => normalize(value).split(',').map(part => part.trim())

export function capRelevance(alert: OfficialCapAlert, region: MonitoringRegion): 'direct' | 'province_context' | 'none' {
  const areas = alert.areas.map(area => segments(area.description))
  const codes = alert.areas.flatMap(area => area.geocode.map(code => code.value))
  if (region.level === 'province') {
    return areas.some(area => area.includes(westSumatra)) || codes.some(code => code === region.code || code.startsWith(`${region.code}.`)) ? 'direct' : 'none'
  }
  if (region.level === 'district') {
    if (codes.includes(region.code)) return 'direct'
    const district = normalize(region.name)
    const parent = normalize(region.parentName ?? '')
    return parent && areas.some(area => area.includes(parent) && (area.includes(district) || area.includes(`kecamatan ${district}`))) ? 'direct' : areas.some(area => area.includes(westSumatra)) ? 'province_context' : 'none'
  }
  const city = normalize(region.name.replace(/^seluruh\s+/i, ''))
  if (codes.some(code => code === region.code || code.startsWith(`${region.code}.`))) return 'direct'
  if (areas.some(area => area.includes(city))) return 'direct'
  return areas.some(area => area.includes(westSumatra)) ? 'province_context' : 'none'
}

export function westSumatraEarthquakes(items: OfficialEarthquakes['earthquakes']) {
  // Regional epicentre context only; this bounding box is not an impact or tsunami assessment.
  return items.filter(item => item.latitude >= -3.8 && item.latitude <= 1.4 && item.longitude >= 97.5 && item.longitude <= 102.6)
}
