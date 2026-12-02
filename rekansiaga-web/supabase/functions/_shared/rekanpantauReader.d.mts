export type WatchedAreaRequest = { id: string; region_id: string; region_code: string; admin_level: 'province' | 'regency_city' | 'district' | 'village' }
export type CanonicalRegion = { id: string; parent_id: string | null; code: string; name: string; region_type: string }
export function validateWatchedAreas(value: unknown): WatchedAreaRequest[]
export function capRelevance(cap: unknown, path: CanonicalRegion[]): 'direct' | 'partial_intersection' | 'regional_context' | 'none'
export function isRegionalEarthquake(item: unknown): boolean
export function buildRekanPantauSnapshot(input: unknown, dependencies: { getRegionPath: (id: string) => Promise<CanonicalRegion[]>; getBmkg: (dataset: 'earthquakes' | 'weather_alerts' | 'forecast', value?: string) => Promise<Record<string, unknown>>; getPublicEvents: (code: string) => Promise<Record<string, unknown>>; now?: () => string }): Promise<Record<string, unknown>>
