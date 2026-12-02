import { z } from 'zod'
import type { WatchedArea } from './watchedAreaStore'

const levels = ['province', 'regency_city', 'district', 'village'] as const
const sourceStatus = z.enum(['available', 'empty', 'stale', 'unavailable', 'not_covered'])
const freshness = z.enum(['fresh', 'stale', 'unknown'])
const sourceBase = { status: sourceStatus, freshness, source: z.string(), sourceUrl: z.string(), fetchedAt: z.string().datetime({ offset: true }), errorCode: z.string().nullable() }
const regionPathSchema = z.object({ id: z.string().uuid(), code: z.string(), name: z.string(), adminLevel: z.enum(levels) })
const regionSchema = z.object({ id: z.string().uuid(), code: z.string(), name: z.string(), adminLevel: z.enum(levels), path: z.array(regionPathSchema) })
const forecastItemSchema = z.object({ time: z.string().datetime({ offset: true }), localTime: z.string().nullable(), description: z.string(), temperatureC: z.number().nullable(), humidityPercent: z.number().nullable(), windSpeedKmh: z.number().nullable(), windDirection: z.string().nullable(), cloudPercent: z.number().nullable(), visibility: z.string().nullable() })
const forecastSchema = z.object({ ...sourceBase, issuedAt: z.string().datetime({ offset: true }).nullable(), adm4: z.string().nullable(), coverage: z.enum(['ONE_ADM4', 'ADM4_REQUIRED']), location: z.object({ village: z.string(), district: z.string(), regency: z.string(), province: z.string(), adm4: z.string(), timezone: z.string() }).nullable(), items: z.array(forecastItemSchema) })
const relevance = z.enum(['DIRECT_MATCH', 'PARTIAL_INTERSECTION', 'UPSTREAM_RELEVANCE', 'REGIONAL_CONTEXT', 'NEARBY_CONTEXT', 'NOT_RELEVANT', 'UNKNOWN_COVERAGE'])
const warningSchema = z.object({ id: z.string(), title: z.string(), description: z.string(), publisher: z.string(), sourceUrl: z.string().url(), sourceUpdatedAt: z.string().datetime({ offset: true }), sentAt: z.string().datetime({ offset: true }), effectiveAt: z.string().datetime({ offset: true }).nullable(), expiresAt: z.string().datetime({ offset: true }), severity: z.string(), urgency: z.string(), certainty: z.string(), lifecycle: z.string(), areaDescriptions: z.array(z.string()), relevance })
const warningsSchema = z.object({ ...sourceBase, omittedCount: z.number().int().nonnegative(), items: z.array(warningSchema) })
const earthquakeSchema = z.object({ id: z.string(), occurredAt: z.string().datetime({ offset: true }), magnitude: z.number(), depth: z.string().nullable(), latitude: z.number(), longitude: z.number(), area: z.string(), officialStatement: z.string().nullable(), felt: z.string().nullable(), shakemapUrl: z.string().url().nullable(), relevance })
const earthquakesSchema = z.object({ ...sourceBase, coverage: z.literal('SUMBAR_CONTEXT_BOUNDING_BOX'), coverageNote: z.string(), items: z.array(earthquakeSchema) })
const eventSchema = z.object({ id: z.string().uuid(), title: z.string(), description: z.string(), disasterType: z.string(), eventStatus: z.string(), verificationStatus: z.enum(['source_confirmed', 'staff_verified']), regionName: z.string(), regionCode: z.string().nullable(), publishedAt: z.null(), occurredAt: z.string().datetime({ offset: true }).nullable(), sourceUpdatedAt: z.string().datetime({ offset: true }).nullable(), updatedAt: z.string().datetime({ offset: true }), publisher: z.string(), sourceType: z.string(), sourceUrl: z.string().url().nullable(), locations: z.array(z.object({ id: z.string(), label: z.string(), isPrimary: z.boolean() })), relevance })
const eventsSchema = z.object({ ...sourceBase, latestUpdatedAt: z.string().datetime({ offset: true }).nullable(), items: z.array(eventSchema) })
const areaSchema = z.object({ areaId: z.string().uuid(), region: regionSchema, forecast: forecastSchema, warnings: warningsSchema, earthquakes: earthquakesSchema, events: eventsSchema })
const snapshotSchema = z.object({ schemaVersion: z.literal(1), snapshotAt: z.string().datetime({ offset: true }), areas: z.array(areaSchema).max(5) })

export type WatchedAreaSnapshot = z.infer<typeof snapshotSchema>
export type WatchedAreaReadout = WatchedAreaSnapshot['areas'][number]

export function parseWatchedAreaSnapshot(value: unknown): WatchedAreaSnapshot {
  return snapshotSchema.parse(value)
}

export async function fetchWatchedAreaSnapshot(areas: WatchedArea[], signal: AbortSignal): Promise<WatchedAreaSnapshot> {
  const body = { areas: areas.map(area => ({ id: area.id, region_id: area.region_id, region_code: area.region_code, admin_level: area.admin_level })) }
  const response = await fetch(`${import.meta.env.VITE_SUPABASE_URL}/functions/v1/rekanpantau-reader`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', apikey: import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY },
    body: JSON.stringify(body),
    signal: AbortSignal.any([signal, AbortSignal.timeout(20_000)]),
  })
  if (!response.ok) throw new Error(response.status === 503 ? 'Reader wilayah belum tersedia di backend Development.' : 'Data RekanPantau tidak dapat dimuat.')
  return parseWatchedAreaSnapshot(await response.json())
}
