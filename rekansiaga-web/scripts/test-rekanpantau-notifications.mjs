import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const fixture = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/rekanpantau-notifications-v1.json', import.meta.url), 'utf8'))
const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })
try {
  const { deriveRekanPantauNotifications, reconcileRekanPantauNotifications, unreadRekanPantauNotifications, LocalRekanPantauNotificationStore } = await server.ssrLoadModule('/src/features/notifications/rekanpantauNotifications.ts')
  const areas = fixture.watchedAreas.map(area => ({ ...area, region_id: `30000000-0000-4000-8000-${area.id.slice(-12)}`, created_at: '2030-01-01T00:00:00Z', updated_at: '2030-01-01T00:00:00Z', location_origin: 'SAVED_AREA' }))
  const fixtureSnapshot = fixture.snapshot
  const storage = { value: null, getItem() { return this.value }, setItem(_key, value) { this.value = value } }
  const clone = value => structuredClone(value)

  await test('shared fixture separates direct local CAP from deduplicated regional context', () => {
    const rows = deriveRekanPantauNotifications(fixtureSnapshot, areas)
    assert.deepEqual(rows.map(row => ({ id: row.id, category: row.category, relevance: row.relevance, targetAreaIds: row.targets.map(target => target.areaId) })), fixture.expected)
    const agam = rows.find(row => row.messageId === 'agam-cap-1')
    const sumbar = rows.find(row => row.messageId === 'sumbar-cap-1')
    assert.equal(rows.length, 2)
    assert.equal(agam.category, 'DIRECT')
    assert.deepEqual(agam.targets.map(target => target.regionCode), ['13.06'])
    assert.equal(sumbar.category, 'CONTEXT')
    assert.equal(sumbar.targets.length, 2)
    assert.ok(!rows.some(row => row.messageId === 'agam-test-cap'))
  })

  await test('a fresh complete snapshot adds records, unread count, read and dismiss/reopen persist locally', () => {
    const store = new LocalRekanPantauNotificationStore(storage)
    const rows = store.sync(fixtureSnapshot, areas)
    assert.equal(unreadRekanPantauNotifications(rows).length, 2)
    store.markRead('BMKG_CAP:agam-cap-1')
    assert.equal(unreadRekanPantauNotifications(store.list()).length, 1)
    store.dismiss('BMKG_CAP:sumbar-cap-1')
    assert.equal(store.list().find(row => row.messageId === 'sumbar-cap-1').dismissedVersion, store.list().find(row => row.messageId === 'sumbar-cap-1').version)
    store.reopen('BMKG_CAP:sumbar-cap-1')
    assert.equal(unreadRekanPantauNotifications(store.list()).length, 1)
  })

  await test('a new CAP revision becomes unread and retains the prior revision', () => {
    let rows = reconcileRekanPantauNotifications([], fixtureSnapshot, areas)
    rows = rows.map(row => ({ ...row, readVersion: row.version }))
    const revised = clone(fixtureSnapshot)
    const target = revised.areas[1].warnings.items.find(row => row.id === 'agam-cap-1')
    target.title = 'Peringatan Agam revisi'
    target.sourceUpdatedAt = '2030-02-01T00:28:00.000Z'
    const next = reconcileRekanPantauNotifications(rows, revised, areas)
    const agam = next.find(row => row.messageId === 'agam-cap-1')
    assert.equal(agam.title, 'Peringatan Agam revisi')
    assert.equal(agam.history.length, 1)
    assert.equal(unreadRekanPantauNotifications(next).some(row => row.id === agam.id), true)
  })

  await test('stale/partial inputs never end an active alert; complete omission and expiry do', () => {
    const initial = reconcileRekanPantauNotifications([], fixtureSnapshot, areas)
    const stale = clone(fixtureSnapshot)
    stale.areas.forEach(area => { area.warnings.status = 'stale'; area.warnings.freshness = 'stale'; area.warnings.items = [] })
    assert.equal(reconcileRekanPantauNotifications(initial, stale, areas).find(row => row.id === 'BMKG_CAP:agam-cap-1').status, 'ACTIVE')
    const empty = clone(fixtureSnapshot)
    empty.areas.forEach(area => { area.warnings.status = 'empty'; area.warnings.items = [] })
    assert.equal(reconcileRekanPantauNotifications(initial, empty, areas).find(row => row.id === 'BMKG_CAP:agam-cap-1').endReason, 'NO_LONGER_LISTED')
    const expired = clone(fixtureSnapshot)
    expired.snapshotAt = '2030-02-01T03:00:00.000Z'
    expired.areas.forEach(area => { area.warnings.items = [] })
    assert.equal(reconcileRekanPantauNotifications(initial, expired, areas).find(row => row.id === 'BMKG_CAP:agam-cap-1').endReason, 'EXPIRED')
  })
} finally { await server.close() }
