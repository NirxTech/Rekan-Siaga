import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const fixture = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/watched-area-contract.json', import.meta.url), 'utf8'))
const flutterStoreSource = await readFile(new URL('../../rekansiaga-mobile-shared/lib/features/public/data/watched_area_store.dart', import.meta.url), 'utf8')
const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })

try {
  const { LocalWatchedAreaStore, isWatchedAreaInput, maxWatchedAreas } = await server.ssrLoadModule('/src/features/watchedAreas/watchedAreaStore.ts')
  const { requestBrowserLocation } = await server.ssrLoadModule('/src/hooks/useDeviceLocation.ts')
  const ids = ['30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002']
  const storage = {
    value: null,
    getItem() { return this.value },
    setItem(_key, value) { this.value = value },
  }
  const inputFor = area => ({ region_id: area.region_id, region_code: area.region_code, region_name: area.region_name, admin_level: area.admin_level, label: area.label, location_origin: area.location_origin })

  await test('shared watched-area fixture has one Web/Flutter contract and valid ADM hierarchy', () => {
    assert.equal(fixture.version, 1)
    assert.equal(fixture.max_areas, maxWatchedAreas)
    assert.equal(isWatchedAreaInput(fixture.area), true)
    assert.equal(fixture.sumbar_municipality_codes.length, 19)
    assert.equal(new Set(fixture.sumbar_municipality_codes).size, 19)
    assert.equal(fixture.padang_district_codes.length, 11)
    assert.ok(fixture.padang_district_codes.every(code => code.startsWith('13.71.')))
    for (const code of fixture.sumbar_municipality_codes) assert.match(code, /^13\.\d{2}$/)
    for (const field of Object.keys(fixture.area)) assert.ok(flutterStoreSource.includes(`'${field}'`), `Flutter JSON contract contains ${field}`)
    assert.ok(flutterStoreSource.includes("'rekansiaga.watched-areas.v1'"))
  })

  await test('CRUD persists the contract on local storage and retains creation time on edit', () => {
    const store = new LocalWatchedAreaStore(storage, () => ids.shift())
    assert.deepEqual(store.list(), [])
    const added = store.add(inputFor(fixture.area), fixture.area.created_at)
    assert.equal(added[0].region_code, '13.71.03.1003')
    assert.equal(added[0].label, 'Rumah Orang Tua')
    assert.deepEqual(new LocalWatchedAreaStore(storage).list(), added)
    const edited = store.update(added[0].id, { ...inputFor(fixture.area), label: 'Kampung Keluarga' }, '2026-11-24T00:00:00.000Z')
    assert.equal(edited[0].created_at, fixture.area.created_at)
    assert.equal(edited[0].updated_at, '2026-11-24T00:00:00.000Z')
    assert.equal(edited[0].label, 'Kampung Keluarga')
    assert.equal(store.remove(added[0].id).length, 0)
  })

  await test('duplicate canonical areas and unverified region codes are rejected', () => {
    const store = new LocalWatchedAreaStore(storage, () => '30000000-0000-4000-8000-000000000003')
    store.add(inputFor(fixture.area))
    assert.throws(() => store.add({ ...inputFor(fixture.area), label: 'Nama lain' }), /sudah ada/)
    assert.throws(() => store.update(store.list()[0].id, { ...inputFor(fixture.area), region_code: '12.34' }), /kanonis/)
    assert.equal(store.list().length, 1)
  })

  await test('browser permission denial is distinct and never fabricates coordinates', async () => {
    const denied = await requestBrowserLocation({ getCurrentPosition(_success, failure) { failure({ code: 1, PERMISSION_DENIED: 1 }) } })
    assert.deepEqual(denied, { status: 'denied' })
    assert.deepEqual(await requestBrowserLocation(null), { status: 'unavailable' })
  })
} finally {
  await server.close()
}
