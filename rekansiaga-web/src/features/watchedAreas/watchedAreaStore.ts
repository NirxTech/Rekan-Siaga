export const watchedAreaStorageKey = 'rekansiaga.watched-areas.v1'
export const watchedAreaChangedEvent = 'rekansiaga:watched-areas-changed'
export const maxWatchedAreas = 5

export type WatchedAreaLevel = 'province' | 'regency_city' | 'district' | 'village'
export type WatchedAreaOrigin = 'MANUAL' | 'DEVICE' | 'SAVED_AREA'

export type WatchedArea = {
  id: string
  region_id: string
  region_code: string
  region_name: string
  admin_level: WatchedAreaLevel
  label: string
  location_origin: WatchedAreaOrigin
  created_at: string
  updated_at: string
}

export type WatchedAreaInput = Pick<WatchedArea, 'region_id' | 'region_code' | 'region_name' | 'admin_level' | 'label' | 'location_origin'>
export type WatchedAreaStorage = Pick<Storage, 'getItem' | 'setItem'>

const codePatterns: Record<WatchedAreaLevel, RegExp> = {
  province: /^\d{2}$/,
  regency_city: /^\d{2}\.\d{2}$/,
  district: /^\d{2}\.\d{2}\.\d{2}$/,
  village: /^\d{2}\.\d{2}\.\d{2}\.\d{4}$/,
}

export function isWatchedAreaInput(value: unknown): value is WatchedAreaInput {
  if (!value || typeof value !== 'object') return false
  const row = value as Record<string, unknown>
  const level = row.admin_level
  return typeof row.region_id === 'string' && /^[0-9a-f-]{36}$/i.test(row.region_id)
    && typeof row.region_code === 'string' && typeof level === 'string' && level in codePatterns
    && codePatterns[level as WatchedAreaLevel].test(row.region_code) && row.region_code.startsWith('13')
    && typeof row.region_name === 'string' && row.region_name.trim().length > 0
    && typeof row.label === 'string' && row.label.trim().length > 0 && row.label.trim().length <= 60
    && (row.location_origin === 'MANUAL' || row.location_origin === 'DEVICE' || row.location_origin === 'SAVED_AREA')
}

function parseRows(raw: string | null): WatchedArea[] {
  if (raw === null) return []
  const decoded: unknown = JSON.parse(raw)
  if (!Array.isArray(decoded) || decoded.length > maxWatchedAreas || !decoded.every((row: unknown) => {
    if (!isWatchedAreaInput(row)) return false
    const stored = row as Partial<WatchedArea>
    return typeof stored.id === 'string' && typeof stored.created_at === 'string' && typeof stored.updated_at === 'string'
  })) {
    throw new Error('Penyimpanan wilayah pantauan tidak valid. Data lama tidak ditimpa.')
  }
  const codes = decoded.map(row => (row as WatchedArea).region_code)
  if (new Set(codes).size !== codes.length) throw new Error('Penyimpanan wilayah pantauan berisi wilayah duplikat.')
  return decoded as WatchedArea[]
}

export class LocalWatchedAreaStore {
  private readonly storage: WatchedAreaStorage
  private readonly createId: () => string

  constructor(storage: WatchedAreaStorage, createId: () => string = () => globalThis.crypto.randomUUID()) {
    this.storage = storage
    this.createId = createId
  }

  list(): WatchedArea[] { return parseRows(this.storage.getItem(watchedAreaStorageKey)) }

  add(input: WatchedAreaInput, now = new Date().toISOString()): WatchedArea[] {
    const rows = this.list()
    this.validate(input)
    if (rows.some(row => row.region_code === input.region_code)) throw new Error('Wilayah ini sudah ada di daftar pantauan.')
    if (rows.length >= maxWatchedAreas) throw new Error(`Maksimal ${maxWatchedAreas} wilayah pantauan pada perangkat ini.`)
    return this.write([{ ...input, label: input.label.trim(), id: this.createId(), created_at: now, updated_at: now }, ...rows])
  }

  update(id: string, input: WatchedAreaInput, now = new Date().toISOString()): WatchedArea[] {
    const rows = this.list()
    this.validate(input)
    if (!rows.some(row => row.id === id)) throw new Error('Wilayah pantauan tidak ditemukan.')
    if (rows.some(row => row.id !== id && row.region_code === input.region_code)) throw new Error('Wilayah ini sudah ada di daftar pantauan.')
    return this.write(rows.map(row => row.id === id ? { ...input, label: input.label.trim(), id, created_at: row.created_at, updated_at: now } : row))
  }

  remove(id: string): WatchedArea[] {
    const rows = this.list()
    if (!rows.some(row => row.id === id)) return rows
    return this.write(rows.filter(row => row.id !== id))
  }

  private validate(input: WatchedAreaInput) {
    if (!isWatchedAreaInput(input)) throw new Error('Pilih wilayah kanonis Sumatera Barat dan isi label maksimal 60 karakter.')
  }

  private write(rows: WatchedArea[]): WatchedArea[] {
    this.storage.setItem(watchedAreaStorageKey, JSON.stringify(rows))
    return rows
  }
}
