// Local-only visual verification server for the protected P5 Admin fixture.
// It never authenticates, connects to Cloud, or changes the production router.
const { createServer } = await import('vite')

const server = await createServer({
  define: { 'import.meta.env.VITE_SENTINEL_BACKEND_ENABLED': JSON.stringify('false') },
  server: { host: '127.0.0.1', port: 5176, strictPort: true },
  plugins: [{
    name: 'p5-command-center-fixture',
    configureServer(vite) {
      vite.middlewares.use(async (request, response, next) => {
        if (!request.url?.startsWith('/__qa-admin')) return next()
        const html = await vite.transformIndexHtml('/__qa-admin', '<!doctype html><html lang="id"><head><link rel="icon" href="data:,"><meta name="viewport" content="width=device-width, initial-scale=1.0"></head><body><div id="root"></div><script type="module" src="/scripts/admin-browser-fixture.tsx"></script></body></html>')
        response.setHeader('Content-Type', 'text/html')
        response.end(html)
      })
    },
  }],
})

await server.listen()
console.log('P5 fixture ready at http://127.0.0.1:5176/__qa-admin?route=/admin/sentinel')
await new Promise(resolve => {
  const close = async () => { await server.close(); resolve() }
  process.once('SIGINT', close)
  process.once('SIGTERM', close)
})
