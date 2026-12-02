import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'vite'

const server = await createServer({ server: { middlewareMode: true }, appType: 'custom' })

try {
  const { loginErrorMessage } = await server.ssrLoadModule('/src/features/auth/loginError.ts')

  await test('HTTP 429 gives an actionable wait message without claiming a duration', () => {
    const message = loginErrorMessage({ status: 429, message: 'over_request_rate_limit' })
    assert.match(message, /Terlalu banyak percobaan masuk/)
    assert.match(message, /Tunggu beberapa saat/)
    assert.doesNotMatch(message, /\d+ menit|\d+ detik/i)
    assert.doesNotMatch(message, /over_request_rate_limit/)
  })

  await test('other auth failures stay generic and do not expose account details', () => {
    assert.equal(loginErrorMessage({ status: 400, message: 'User not found' }), 'Login gagal. Periksa kredensial atau coba kembali.')
    assert.equal(loginErrorMessage(null), 'Login gagal. Periksa kredensial atau coba kembali.')
  })

  await test('login form guards duplicate submits and disables fields while pending', async () => {
    const page = await readFile(new URL('../src/pages/admin/AdminLoginPage.tsx', import.meta.url), 'utf8')
    assert.match(page, /if \(busy\) return/)
    assert.match(page, /disabled=\{busy\}/)
    assert.match(page, /loading=\{busy\}/)
  })
} finally {
  await server.close()
}
