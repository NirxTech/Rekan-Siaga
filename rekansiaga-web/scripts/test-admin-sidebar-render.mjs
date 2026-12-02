import assert from 'node:assert/strict'
import test from 'node:test'
import React from 'react'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { renderToStaticMarkup } from 'react-dom/server'
import { MemoryRouter } from 'react-router-dom'
import { createServer } from 'vite'

const server = await createServer({
  configFile: './vite.config.ts',
  define: { 'import.meta.env.VITE_SOS_ADMIN_ENABLED': JSON.stringify('true') },
  server: { middlewareMode: true },
  appType: 'custom',
})

try {
  const [{ AdminSidebar }, { StaffAccessContext }] = await Promise.all([
    server.ssrLoadModule('/src/components/layout/AdminSidebar.tsx'),
    server.ssrLoadModule('/src/features/auth/StaffAccessContext.ts'),
  ])

  function renderFor(role) {
    const queryClient = new QueryClient()
    const access = { userId: 'test-user', displayName: 'TEST local', roles: [role] }
    return renderToStaticMarkup(
      React.createElement(
        QueryClientProvider,
        { client: queryClient },
        React.createElement(
          MemoryRouter,
          null,
          React.createElement(
            StaffAccessContext.Provider,
            { value: access },
            React.createElement(AdminSidebar, { onNavigate() {} }),
          ),
        ),
      ),
    )
  }

  test('AdminSidebar renders all authorized Super Admin menu icons and routes', () => {
    const markup = renderFor('super_admin')
    const expectedRoutes = [
      '/admin', '/admin/laporan', '/admin/kejadian', '/admin/artikel',
      '/admin/sos', '/admin/panduan', '/admin/kontak-darurat', '/admin/lokasi-bantuan',
      '/admin/audit', '/admin/staf', '/admin/notifikasi', '/admin/sumber-data',
      '/admin/sentinel', '/admin/pengaturan',
    ]
    for (const route of expectedRoutes) assert.match(markup, new RegExp(`href="${route}"`))
    assert.equal((markup.match(/<svg\b/g) ?? []).length, expectedRoutes.length + 1)
  })

  test('AdminSidebar keeps role-filtered navigation and omits unauthorized routes', () => {
    const markup = renderFor('mitigation_editor')
    assert.match(markup, /href="\/admin\/panduan"/)
    assert.doesNotMatch(markup, /href="\/admin\/laporan"/)
    assert.doesNotMatch(markup, /href="\/admin\/sentinel"/)
    assert.doesNotMatch(markup, /href="\/admin\/pengaturan"/)
  })
} finally {
  await server.close()
}
