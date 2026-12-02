import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const fixture = JSON.parse(await readFile(new URL('../tools/official_sources/tests/fixtures/rekanpantau-snapshot-v1.json', import.meta.url), 'utf8'))
const liveFixturePath = process.env.REKANPANTAU_LIVE_SNAPSHOT_PATH
const liveFixture = liveFixturePath ? JSON.parse(await readFile(liveFixturePath, 'utf8')) : null
const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })

try {
  const { parseWatchedAreaSnapshot } = await server.ssrLoadModule('/src/features/watchedAreas/rekanpantauReader.ts')
  test('Web parses the shared TEST_ONLY snapshot contract without changing facts', () => {
    assert.match(fixture.fixtureNotice, /^TEST_ONLY/)
    const parsed = parseWatchedAreaSnapshot(fixture.snapshot)
    assert.deepEqual(parsed, fixture.snapshot)
    assert.equal(parsed.areas[0].region.code, '13.06')
    assert.equal(parsed.areas[0].warnings.items[0].relevance, 'DIRECT_MATCH')
    assert.equal(parsed.areas[0].forecast.status, 'not_covered')
    assert.equal(parsed.areas[0].events.items[0].publishedAt, null)
  })

  test('Web rejects invalid or synthetic data cannot be mislabeled as a source status', () => {
    assert.throws(() => parseWatchedAreaSnapshot({ ...fixture.snapshot, areas: [{ ...fixture.snapshot.areas[0], forecast: { ...fixture.snapshot.areas[0].forecast, status: 'safe' } }] }))
    assert.throws(() => parseWatchedAreaSnapshot({ ...fixture.snapshot, schemaVersion: 2 }))
  })

  if (liveFixture) test('Web parses the captured live snapshot without changing facts or ordering', () => {
    const parsed = parseWatchedAreaSnapshot(liveFixture)
    assert.deepEqual(parsed, liveFixture)
    assert.deepEqual(parsed.areas.map(area => area.region.code), ['13.71.03.1003', '13.06'])
  })
} finally {
  await server.close()
}
