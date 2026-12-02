import { z } from 'zod'
import type { WatchedArea, WatchedAreaStorage } from '../watchedAreas/watchedAreaStore'
import type { WatchedAreaSnapshot } from '../watchedAreas/rekanpantauReader'

export const rekanPantauNotificationStorageKey = 'rekansiaga.rekanpantau-notifications.v1'
export const maxRekanPantauNotifications = 100
const maxRevisionHistory = 5

const targetSchema = z.object({ areaId: z.string().uuid(), label: z.string(), regionCode: z.string(), regionName: z.string(), relevance: z.enum(['DIRECT_MATCH', 'PARTIAL_INTERSECTION', 'REGIONAL_CONTEXT']) })
const revisionSchema = z.object({ version: z.string(), title: z.string(), description: z.string(), severity: z.string(), sentAt: z.string(), sourceUpdatedAt: z.string(), expiresAt: z.string() })
export const rekanPantauNotificationSchema = z.object({
  id: z.string().min(1), sourceId: z.literal('BMKG_CAP'), messageId: z.string().min(1), version: z.string().min(1),
  title: z.string(), description: z.string(), publisher: z.string(), sourceUrl: z.string().url(),
  severity: z.string(), urgency: z.string(), certainty: z.string(), relevance: z.enum(['DIRECT_MATCH', 'PARTIAL_INTERSECTION', 'REGIONAL_CONTEXT']),
  category: z.enum(['DIRECT', 'CONTEXT']), targets: z.array(targetSchema),
  sentAt: z.string().datetime({ offset: true }), sourceUpdatedAt: z.string().datetime({ offset: true }),
  effectiveAt: z.string().datetime({ offset: true }).nullable(), expiresAt: z.string().datetime({ offset: true }),
  status: z.enum(['ACTIVE', 'ENDED']), endReason: z.enum(['EXPIRED', 'NO_LONGER_LISTED']).nullable(),
  sourceState: z.enum(['available', 'partial', 'stale', 'unavailable', 'unknown']),
  createdAt: z.string().datetime({ offset: true }), observedAt: z.string().datetime({ offset: true }),
  readVersion: z.string().nullable(), dismissedVersion: z.string().nullable(), history: z.array(revisionSchema).max(maxRevisionHistory),
})
export type RekanPantauNotification = z.infer<typeof rekanPantauNotificationSchema>
export type NotificationSnapshotInput = Pick<WatchedAreaSnapshot, 'snapshotAt' | 'areas'>
export type NotificationReadout = Pick<WatchedAreaSnapshot['areas'][number], 'areaId' | 'region' | 'warnings'>

const relevanceRank: Record<RekanPantauNotification['relevance'], number> = { DIRECT_MATCH: 3, PARTIAL_INTERSECTION: 2, REGIONAL_CONTEXT: 1 }
const severityRank = (value: string) => ({ Extreme: 0, Severe: 1, Moderate: 2, Minor: 3, Unknown: 4 }[value] ?? 5)
function contentVersion(item: NotificationReadout['warnings']['items'][number]) {
  return JSON.stringify([item.sentAt, item.sourceUpdatedAt, item.title, item.description, item.severity, item.urgency, item.certainty, item.effectiveAt, item.expiresAt, item.sourceUrl])
}

export function deriveRekanPantauNotifications(snapshot: NotificationSnapshotInput, areas: WatchedArea[]): Omit<RekanPantauNotification, 'status' | 'endReason' | 'sourceState' | 'createdAt' | 'observedAt' | 'readVersion' | 'dismissedVersion' | 'history'>[] {
  const byId = new Map<string, Omit<RekanPantauNotification, 'status' | 'endReason' | 'sourceState' | 'createdAt' | 'observedAt' | 'readVersion' | 'dismissedVersion' | 'history'>>()
  const watchedById = new Map(areas.map(area => [area.id, area]))
  const now = Date.parse(snapshot.snapshotAt)
  for (const readout of snapshot.areas) {
    const area = watchedById.get(readout.areaId)
    const warnings = readout.warnings
    if (!area || warnings.status !== 'available' || warnings.freshness !== 'fresh') continue
    for (const item of warnings.items) {
      const defensiveItem = item as typeof item & { test?: boolean; messageType?: string }
      if (item.lifecycle !== 'active' || defensiveItem.test === true || defensiveItem.messageType === 'Cancel') continue
      if (!['DIRECT_MATCH', 'PARTIAL_INTERSECTION', 'REGIONAL_CONTEXT'].includes(item.relevance)) continue
      if (Date.parse(item.expiresAt) <= now || item.effectiveAt && Date.parse(item.effectiveAt) > now) continue
      const relevance = item.relevance as RekanPantauNotification['relevance']
      const id = `BMKG_CAP:${item.id}`
      const version = contentVersion(item)
      const existing = byId.get(id)
      const target = { areaId: area.id, label: area.label, regionCode: area.region_code, regionName: area.region_name, relevance }
      if (!existing) {
        byId.set(id, {
          id, sourceId: 'BMKG_CAP', messageId: item.id, version, title: item.title, description: item.description,
          publisher: item.publisher, sourceUrl: item.sourceUrl, severity: item.severity, urgency: item.urgency,
          certainty: item.certainty, relevance, category: relevance === 'DIRECT_MATCH' ? 'DIRECT' : 'CONTEXT',
          targets: [target], sentAt: item.sentAt, sourceUpdatedAt: item.sourceUpdatedAt,
          effectiveAt: item.effectiveAt, expiresAt: item.expiresAt,
        })
        continue
      }
      const targets = [...existing.targets.filter(value => value.areaId !== area.id), target]
      const candidateIsNewer = Date.parse(item.sourceUpdatedAt) > Date.parse(existing.sourceUpdatedAt)
        || Date.parse(item.sourceUpdatedAt) === Date.parse(existing.sourceUpdatedAt) && relevanceRank[relevance] > relevanceRank[existing.relevance]
      const selected = candidateIsNewer ? { ...existing, version, title: item.title, description: item.description, publisher: item.publisher, sourceUrl: item.sourceUrl, severity: item.severity, urgency: item.urgency, certainty: item.certainty, sentAt: item.sentAt, sourceUpdatedAt: item.sourceUpdatedAt, effectiveAt: item.effectiveAt, expiresAt: item.expiresAt, relevance } : existing
      const highestRelevance = targets.reduce((best, value) => relevanceRank[value.relevance] > relevanceRank[best] ? value.relevance : best, selected.relevance)
      byId.set(id, { ...selected, relevance: highestRelevance, category: highestRelevance === 'DIRECT_MATCH' ? 'DIRECT' : 'CONTEXT', targets: targets.sort((a, b) => a.regionCode.localeCompare(b.regionCode) || a.areaId.localeCompare(b.areaId)) })
    }
  }
  return [...byId.values()].sort((a, b) => (a.category === 'DIRECT' ? 0 : 1) - (b.category === 'DIRECT' ? 0 : 1) || severityRank(a.severity) - severityRank(b.severity) || Date.parse(b.sentAt) - Date.parse(a.sentAt) || a.id.localeCompare(b.id))
}

function sourceState(snapshot: NotificationSnapshotInput): RekanPantauNotification['sourceState'] {
  const states = snapshot.areas.map(area => area.warnings)
  if (!states.length) return 'unknown'
  const failed = states.filter(row => row.status === 'unavailable' || row.freshness === 'unknown').length
  const stale = states.some(row => row.status === 'stale' || row.freshness === 'stale')
  if (stale) return 'stale'
  if (failed) return states.length > failed ? 'partial' : 'unavailable'
  return states.every(row => row.freshness === 'fresh' && ['available', 'empty'].includes(row.status)) ? 'available' : 'unknown'
}

function isAuthoritative(snapshot: NotificationSnapshotInput) {
  return snapshot.areas.length > 0 && snapshot.areas.every(area => area.warnings.freshness === 'fresh' && ['available', 'empty'].includes(area.warnings.status) && area.warnings.omittedCount === 0)
}

function revisionOf(row: RekanPantauNotification) {
  return { version: row.version, title: row.title, description: row.description, severity: row.severity, sentAt: row.sentAt, sourceUpdatedAt: row.sourceUpdatedAt, expiresAt: row.expiresAt }
}

export function reconcileRekanPantauNotifications(existing: RekanPantauNotification[], snapshot: NotificationSnapshotInput, areas: WatchedArea[]): RekanPantauNotification[] {
  const observedAt = snapshot.snapshotAt
  const now = Date.parse(observedAt)
  const state = sourceState(snapshot)
  const incoming = deriveRekanPantauNotifications(snapshot, areas)
  const next = new Map(existing.map(row => [row.id, row]))
  for (const current of incoming) {
    const previous = next.get(current.id)
    if (!previous) {
      next.set(current.id, { ...current, status: 'ACTIVE', endReason: null, sourceState: state, createdAt: observedAt, observedAt, readVersion: null, dismissedVersion: null, history: [] })
      continue
    }
    const updated = previous.version !== current.version
    const history = updated ? [...previous.history, revisionOf(previous)].slice(-maxRevisionHistory) : previous.history
    next.set(current.id, { ...previous, ...current, status: 'ACTIVE', endReason: null, sourceState: state, observedAt, history })
  }
  for (const [id, previous] of next) {
    if (incoming.some(row => row.id === id)) continue
    if (previous.status === 'ACTIVE' && Date.parse(previous.expiresAt) <= now) next.set(id, { ...previous, status: 'ENDED', endReason: 'EXPIRED', sourceState: state, observedAt })
    else if (previous.status === 'ACTIVE' && isAuthoritative(snapshot)) next.set(id, { ...previous, status: 'ENDED', endReason: 'NO_LONGER_LISTED', sourceState: state, observedAt })
    else next.set(id, { ...previous, sourceState: state })
  }
  return [...next.values()].sort((a, b) => (a.status === 'ACTIVE' ? 0 : 1) - (b.status === 'ACTIVE' ? 0 : 1) || (a.category === 'DIRECT' ? 0 : 1) - (b.category === 'DIRECT' ? 0 : 1) || severityRank(a.severity) - severityRank(b.severity) || Date.parse(b.sentAt) - Date.parse(a.sentAt) || a.id.localeCompare(b.id)).slice(0, maxRekanPantauNotifications)
}

export function unreadRekanPantauNotifications(records: RekanPantauNotification[]) {
  return records.filter(row => row.status === 'ACTIVE' && row.readVersion !== row.version)
}

export class LocalRekanPantauNotificationStore {
  private readonly storage: WatchedAreaStorage
  constructor(storage: WatchedAreaStorage) { this.storage = storage }

  list(): RekanPantauNotification[] {
    const raw = this.storage.getItem(rekanPantauNotificationStorageKey)
    if (raw === null) return []
    const parsed: unknown = JSON.parse(raw)
    if (!parsed || typeof parsed !== 'object' || !Array.isArray((parsed as { records?: unknown }).records) || (parsed as { version?: unknown }).version !== 1) throw new Error('Riwayat notifikasi lokal tidak valid; data lama tidak diubah.')
    const rows = z.array(rekanPantauNotificationSchema).max(maxRekanPantauNotifications).parse((parsed as { records: unknown[] }).records)
    if (new Set(rows.map(row => row.id)).size !== rows.length) throw new Error('Riwayat notifikasi lokal berisi duplikasi.')
    return rows
  }

  sync(snapshot: NotificationSnapshotInput, areas: WatchedArea[]) {
    return this.write(reconcileRekanPantauNotifications(this.list(), snapshot, areas))
  }

  markRead(id: string, version?: string) { return this.update(id, row => ({ ...row, readVersion: version ?? row.version })) }
  dismiss(id: string) { return this.update(id, row => ({ ...row, readVersion: row.version, dismissedVersion: row.version })) }
  reopen(id: string) { return this.update(id, row => ({ ...row, readVersion: null, dismissedVersion: null })) }

  private update(id: string, change: (row: RekanPantauNotification) => RekanPantauNotification) {
    const rows = this.list()
    return this.write(rows.map(row => row.id === id ? change(row) : row))
  }

  private write(rows: RekanPantauNotification[]) {
    this.storage.setItem(rekanPantauNotificationStorageKey, JSON.stringify({ version: 1, records: rows }))
    return rows
  }
}
