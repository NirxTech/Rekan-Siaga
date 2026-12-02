import { z } from 'zod'

const common = { source: z.literal('BMKG'), fetchedAt: z.string().datetime({ offset: true }), freshness: z.enum(['fresh', 'stale']) }
const forecastSchema = z.object({ ...common, dataset: z.literal('forecast'), sourceUrl: z.string().url(), issuedAt: z.string().datetime({ offset: true }).nullable(), location: z.object({ village: z.string(), district: z.string(), regency: z.string(), province: z.string(), adm4: z.string(), timezone: z.string() }), forecasts: z.array(z.object({ time: z.string().datetime({ offset: true }), localTime: z.string().nullable(), temperatureC: z.number().nullable(), humidityPercent: z.number().nullable(), description: z.string(), windSpeedKmh: z.number().nullable(), windDirection: z.string().nullable(), cloudPercent: z.number().nullable(), visibility: z.string().nullable() })) })
const quakeSchema = z.object({ ...common, dataset: z.enum(['earthquakes', 'felt_earthquakes']), sourceUrl: z.string().url(), earthquakes: z.array(z.object({ id: z.string(), occurredAt: z.string().datetime({ offset: true }), magnitude: z.number(), depth: z.string().nullable(), latitude: z.number().min(-90).max(90), longitude: z.number().min(-180).max(180), area: z.string(), officialStatement: z.string().nullable(), felt: z.string().nullable(), shakemapUrl: z.string().url().nullable() })) })
const capSchema = z.object({ ...common, dataset: z.literal('weather_alert_detail'), sourceUrl: z.string(), id: z.string(), references: z.string().nullable(), sent: z.string().datetime({ offset: true }), status: z.string(), messageType: z.string(), scope: z.string(), test: z.boolean(), lifecycle: z.enum(['test', 'expired', 'scheduled', 'active', 'cancelled']), senderName: z.string(), event: z.string(), headline: z.string(), description: z.string(), severity: z.string(), urgency: z.string(), certainty: z.string(), effective: z.string().datetime({ offset: true }).nullable(), expires: z.string().datetime({ offset: true }), areas: z.array(z.object({ description: z.string(), polygon: z.array(z.string()), geocode: z.array(z.object({ name: z.string(), value: z.string() })) })) })
const alertSchema = z.object({ ...common, dataset: z.literal('weather_alerts'), sourceUrl: z.string().url(), listedCount: z.number().int().nonnegative(), omittedCount: z.number().int().nonnegative(), alerts: z.array(z.object({ id: z.string(), title: z.string(), description: z.string(), sourceUpdatedAt: z.string().datetime({ offset: true }), detailUrl: z.string().url(), cap: capSchema })) })
export type OfficialForecast = z.infer<typeof forecastSchema>
export type OfficialEarthquakes = z.infer<typeof quakeSchema>
export type OfficialWeatherAlerts = z.infer<typeof alertSchema>
export type OfficialCapAlert = z.infer<typeof capSchema>
export type OfficialDataset = 'forecast' | 'earthquakes' | 'felt_earthquakes' | 'weather_alerts' | 'cap_alert'

export function parseOfficialData(dataset: OfficialDataset, data: unknown) {
  if (dataset === 'forecast') return forecastSchema.parse(data)
  if (dataset === 'earthquakes' || dataset === 'felt_earthquakes') return quakeSchema.parse(data)
  if (dataset === 'weather_alerts') return alertSchema.parse(data)
  return capSchema.parse(data)
}

export async function getOfficialData(dataset: 'forecast', signal: AbortSignal, adm4: string): Promise<OfficialForecast>
export async function getOfficialData(dataset: 'earthquakes' | 'felt_earthquakes', signal: AbortSignal): Promise<OfficialEarthquakes>
export async function getOfficialData(dataset: 'weather_alerts', signal: AbortSignal): Promise<OfficialWeatherAlerts>
export async function getOfficialData(dataset: 'cap_alert', signal: AbortSignal, detailUrl: string): Promise<OfficialCapAlert>
export async function getOfficialData(dataset: OfficialDataset, signal: AbortSignal, value?: string) {
  const query = new URLSearchParams({ dataset })
  if (dataset === 'forecast' && value) query.set('adm4', value)
  if (dataset === 'cap_alert' && value) query.set('detailUrl', value)
  const url = `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/bmkg-official-data?${query}`
  const response = await fetch(url, { method: 'GET', headers: { apikey: import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY }, signal: AbortSignal.any([signal, AbortSignal.timeout(12_000)]) })
  if (!response.ok) {
    const body = await response.json().catch(() => null) as { error?: string } | null
    throw new Error(body?.error ?? 'BMKG_SOURCE_UNAVAILABLE')
  }
  const data: unknown = await response.json()
  return parseOfficialData(dataset, data)
}
