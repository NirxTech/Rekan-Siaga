import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import test from 'node:test'

const [packageJson, lock, tokens, base, components, app, primitives, dialog, summary, watchedAreas, notifications] = await Promise.all([
  readFile(new URL('../package.json', import.meta.url), 'utf8').then(JSON.parse),
  readFile(new URL('../package-lock.json', import.meta.url), 'utf8').then(JSON.parse),
  readFile(new URL('../src/styles/tokens.css', import.meta.url), 'utf8'),
  readFile(new URL('../src/styles/base.css', import.meta.url), 'utf8'),
  readFile(new URL('../src/styles/components.css', import.meta.url), 'utf8'),
  readFile(new URL('../src/App.tsx', import.meta.url), 'utf8'),
  readFile(new URL('../src/components/motion/MotionComponents.tsx', import.meta.url), 'utf8'),
  readFile(new URL('../src/components/ui/Dialog.tsx', import.meta.url), 'utf8'),
  readFile(new URL('../src/features/watchedAreas/RekanPantauDailySummary.tsx', import.meta.url), 'utf8'),
  readFile(new URL('../src/features/watchedAreas/WatchedAreasPanel.tsx', import.meta.url), 'utf8'),
  readFile(new URL('../src/features/notifications/RekanPantauNotificationCenter.tsx', import.meta.url), 'utf8'),
])

test('Motion is installed and pinned by the Web manifest and lockfile', () => {
  assert.equal(packageJson.dependencies.motion, '^14.14.0')
  const entry = lock.packages['node_modules/motion']
  assert.equal(entry.version, '14.14.0')
  assert.match(entry.resolved, /^https:\/\/registry\.npmjs\.org\/motion\//)
  assert.match(entry.integrity, /^sha512-/)
})

test('shared Motion timings stay within the agreed ranges', () => {
  assert.match(tokens, /--motion-micro:160ms/)
  assert.match(tokens, /--motion-panel:240ms/)
  assert.match(tokens, /--motion-page:320ms/)
})

test('reusable Motion components use motion/react without CSS property conflicts', () => {
  assert.match(primitives, /from 'motion\/react'/)
  assert.match(primitives, /<AnimatePresence/)
  assert.match(primitives, /import \* as m from 'motion\/react-m'/)
  assert.match(primitives, /<m\.div/)
  assert.match(primitives, /MotionCollapse[\s\S]*inert=\{!open\}/)
  assert.doesNotMatch(base, /\.rs-motion-page\{animation:/)
  assert.doesNotMatch(base, /\.rs-motion-reveal\{animation:/)
  assert.match(base, /data-reduced-motion=true[^\n]*animation:none!important/)
  assert.match(base, /prefers-reduced-motion:reduce/)
  assert.match(app, /LazyMotion features=\{domAnimation\}/)
  assert.match(app, /MotionConfig reducedMotion=\{reducedMotion \? 'always' : 'user'\}/)
  assert.match(components, /\.rs-button:active:not\(:disabled\).*transform:scale\(\.98\)/)
  assert.match(dialog, /MotionModalContent open=\{open\}/)
  assert.match(summary, /<MotionCollapse open=\{isExpanded\}/)
  assert.match(watchedAreas, /<MotionList className="watched-area-grid"/)
  assert.match(notifications, /rp-notice-direct-banner" role="status"/)
})
