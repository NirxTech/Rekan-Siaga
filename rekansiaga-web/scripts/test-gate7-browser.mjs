import { spawn } from 'node:child_process'
import { mkdtempSync, readFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import path from 'node:path'
import assert from 'node:assert/strict'

const origin = 'http://127.0.0.1:5196'
assert.ok(['127.0.0.1', 'localhost'].includes(new URL(origin).hostname), 'Use localhost only')
const chrome = process.env.REKANSIAGA_QA_BROWSER ?? 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe'
assert.ok(existsSync(chrome), 'Chrome executable unavailable')
const profile = mkdtempSync(path.join(tmpdir(), 'rekansiaga-ui-'))
const processHandle = spawn(chrome, ['--headless=new', '--disable-gpu', '--no-first-run', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--remote-debugging-address=127.0.0.1', '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank'], { stdio: 'ignore', windowsHide: true })
const delay = ms => new Promise(resolve => setTimeout(resolve, ms))
let socket
let id = 0
const pending = new Map()
const errors = []
const badAssets = []
let currentRoute = ''
const report = { widths: [320,390,768,1440], routeChecks: [], interactions: [], consoleErrors: [], missingAssets: [], screenshots: [] }
async function waitFor(check, label, timeout = 12000) {
  const deadline = Date.now() + timeout
  while (Date.now() < deadline) { if (await check()) return; await delay(80) }
  throw new Error(`Timeout: ${label}`)
}
function send(method, params = {}) {
  const next = ++id
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => { pending.delete(next); reject(new Error(`CDP timeout: ${method}`)) }, 15000)
    pending.set(next, { resolve: value => { clearTimeout(timer); resolve(value) }, reject })
    socket.send(JSON.stringify({ id: next, method, params }))
  })
}
async function evaluate(expression) {
  const result = await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true })
  if (result.exceptionDetails) throw new Error(result.exceptionDetails.exception?.description?.slice(0,300) ?? 'Browser evaluation failed')
  return result.result.value
}
async function clickText(text, tag = 'button') {
  await waitFor(() => evaluate(`(() => { const el = [...document.querySelectorAll(${JSON.stringify(tag)})].find(el => el.textContent.trim() === ${JSON.stringify(text)}); return !!el && !el.disabled })()`), 'enabled action '+text)
  assert.ok(await evaluate(`(() => { const el = [...document.querySelectorAll(${JSON.stringify(tag)})].find(el => el.textContent.trim() === ${JSON.stringify(text)}); if (!el || el.disabled) return false; el.click(); return true })()`), `Missing enabled action: ${text}`)
  await delay(100)
}
async function navigate(route) {
  currentRoute = route
  await send('Page.navigate', { url: origin + route })
  await waitFor(() => evaluate(`location.pathname === ${JSON.stringify(route)} && document.readyState === 'complete' && !!document.querySelector('h1')`), route)
}
async function setInput(label, value) {
  await waitFor(() => evaluate(`(() => {const l=[...document.querySelectorAll('label')].find(el=>el.textContent.trim()===${JSON.stringify(label)});const e=l&&document.getElementById(l.htmlFor);return !!e&&!e.disabled})()`), 'input '+label)
  const nativeText=await evaluate(`(() => {const l=[...document.querySelectorAll('label')].find(el=>el.textContent.trim()===${JSON.stringify(label)});const e=document.getElementById(l.htmlFor);if(e.tagName==='TEXTAREA'||e.tagName==='INPUT'&&['text','search','url','tel','password'].includes(e.type)){e.focus();e.select();return true}return false})()`)
  if(nativeText) await send('Input.insertText',{text:value})
  else assert.ok(await evaluate(`(() => { const label=[...document.querySelectorAll('label')].find(el=>el.textContent.trim()===${JSON.stringify(label)});const el=label&&document.getElementById(label.htmlFor);if(!el)return false;Object.getOwnPropertyDescriptor(el.tagName==='SELECT'?HTMLSelectElement.prototype:HTMLInputElement.prototype,'value').set.call(el,${JSON.stringify(value)});el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}));return true})()`))
}
const { createServer } = await import('vite')
const server = await createServer({ cacheDir: '.tools/gate7-vite-cache', define: { 'import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY': JSON.stringify('sb_publishable_gate7_fixture'), 'import.meta.env.VITE_SUPABASE_URL': JSON.stringify('https://uiuiouosblyuqgnvfpeh.supabase.co'), 'import.meta.env.VITE_INTEGRATED_CONTENT_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_FEATURED_ARTICLE_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_SINGLE_TRACKING_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_PUBLIC_CONFIG_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_LOCATION_ALERTS_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_SOS_RELAY_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_REMOTE_WRITES_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_CONTENT_WRITES_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_DEV_ARTICLE_WRITES_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_REPORT_REVIEW_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_DEV_REPORT_REVIEW_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_REPORT_GATEWAY_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_TURNSTILE_SITE_KEY': JSON.stringify('local-fixture-site-key') }, server: { hmr: false, host: '127.0.0.1', port: 5196, strictPort: true } })
await server.listen()
const output = path.resolve('docs/qa/gate7-react'); mkdirSync(output, { recursive: true })
report.status='RUNNING_LOCAL';report.interactions.push=function(...items){Array.prototype.push.apply(this,items);writeFileSync(path.join(output,'browser.json'),JSON.stringify(report,null,2));for(const item of items)console.log('PASS local browser: '+item.test);return this.length};
report.kind = 'Local UI with intercepted synthetic Auth/REST/gateway; not live Supabase, CAPTCHA, SQL, or RLS acceptance'
const fixtureId = '00000000-0000-4000-8000-000000000001', otherId = '00000000-0000-4000-8000-000000000002'
const now = '2026-10-26T08:00:00Z', code = 'RS-0123456789ABCDEF', secret = 'a'.repeat(64)
const db = {
  articles: [], mitigation_guides: [], mitigation_checklist_items: [], disaster_events: [], event_updates: [], event_locations: [], emergency_contacts: [], relief_locations: [],
  data_sources: [{ id: fixtureId, name: 'TEST LOCAL sumber manual', source_type: 'manual', is_active: true, official_url: null, created_at: now }],
  notification_rules: [], notifications: [], source_sync_logs: [], app_settings: [], audit_logs: [],
  public_reports: [{ id: fixtureId, tracking_code: code, report_type: 'Banjir', title: 'TEST LOCAL laporan', description: 'Laporan sintetis untuk browser, bukan kejadian aktual.', location_description: 'Lokasi fixture lokal', status: 'unverified', reviewed_by: null, reviewed_at: null, created_at: now, updated_at: now }], report_status_history: [], report_attachments: [], regions: [{id:'00000000-0000-4000-8000-000000000011',parent_id:null,code:'13',name:'TEST LOCAL provinsi',region_type:'province'},{id:'00000000-0000-4000-8000-000000000012',parent_id:'00000000-0000-4000-8000-000000000011',code:'13.71',name:'TEST LOCAL kota',region_type:'city'},{id:'00000000-0000-4000-8000-000000000013',parent_id:'00000000-0000-4000-8000-000000000012',code:'13.71.01',name:'TEST LOCAL kecamatan',region_type:'district'},{id:'00000000-0000-4000-8000-000000000014',parent_id:'00000000-0000-4000-8000-000000000013',code:'13.71.01.1001',name:'TEST LOCAL kelurahan',region_type:'village'}],
}
db.app_public_config=[];
db.articles.push({id:otherId,author_id:null,title:'TEST LOCAL - Membaca informasi',slug:'test-local-gate7',summary:'Konten sintetis untuk memeriksa presentasi React, bukan informasi aktual.',content:'TEST LOCAL - Materi sintetis untuk pemeriksaan antarmuka.\n\nSumber dan tanggal tetap tercantum.',source_url:'https://example.invalid/gate7',publication_status:'published',published_at:now,created_at:now,updated_at:now,cover_image_path:null});
db.disaster_events.push({id:otherId,title:'TEST LOCAL - Banjir contoh',description:'TEST LOCAL - Bukan kejadian aktual.',disaster_type:'Banjir',occurred_at:now,source_updated_at:now,updated_at:now,event_status:'ongoing',verification_status:'staff_verified',published_at:now});
db.mitigation_guides.push({id:otherId,title:'TEST LOCAL - Panduan contoh',disaster_type:'Banjir',content:'TEST LOCAL - Materi sintetis evaluasi.',source_url:'https://example.invalid/gate7',publication_status:'published',updated_at:now});
const requests = [], interceptErrors = []
let roles = ['super_admin']; let slowRoles = false
function user() { return { id: fixtureId, aud: 'authenticated', role: 'authenticated', email: 'fixture@example.invalid', created_at: now, app_metadata: {}, user_metadata: {} } }
function session() { const encode = item => Buffer.from(JSON.stringify(item)).toString('base64url'); const timestamp = Math.floor(Date.now()/1000); return { access_token: `${encode({ alg: 'HS256', typ: 'JWT' })}.${encode({ sub: fixtureId, aud: 'authenticated', role: 'authenticated', iat: timestamp, exp: timestamp + 3600 })}.synthetic-signature`, refresh_token: 'fixture-refresh', token_type: 'bearer', expires_in: 3600, user: user() } }
function fieldHeader(request, name) { return Object.entries(request.headers).find(([key]) => key.toLowerCase() === name.toLowerCase())?.[1] ?? '' }
async function intercept(message) {
  if (message.method !== 'Fetch.requestPaused') return
  const { requestId, request } = message.params, url = new URL(request.url)
  if (slowRoles && url.pathname === '/rest/v1/staff_profiles') await delay(600)
  if (url.hostname.endsWith('.tile.openstreetmap.org')) { await send('Fetch.fulfillRequest',{requestId,responseCode:200,responseHeaders:[{name:'Content-Type',value:'image/png'}],body:'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a6H8AAAAASUVORK5CYII='}); return }
  if (url.hostname === 'challenges.cloudflare.com') {
    const js = `window.turnstile={render:(el,options)=>{el.textContent='Local synthetic challenge';setTimeout(()=>options.callback('fixture-captcha'),10);return 'fixture-widget'},remove:()=>{}}`
    await send('Fetch.fulfillRequest', { requestId, responseCode: 200, responseHeaders: [{ name: 'Content-Type', value: 'application/javascript' }], body: Buffer.from(js).toString('base64') }); return
  }
  requests.push({ method: request.method, path: url.pathname, staff: fieldHeader(request,'Authorization').endsWith('.synthetic-signature') })
  const staff = requests.at(-1).staff
  let data = [], status = 200
  const table = url.pathname.split('/').at(-1), input = request.postData ? JSON.parse(request.postData) : {}
  if (request.method === 'OPTIONS') data = {}
  else if (url.pathname === '/auth/v1/token') data = session()
  else if (url.pathname === '/auth/v1/user') data = user()
  else if (url.pathname === '/auth/v1/logout') { status = 204; data = null }
  else if (url.pathname === '/functions/v1/report-gateway') {
    if (input.action === 'submit') data = { tracking_code: code, access_token: secret, expires_in_days: 90 }
    else if (input.action === 'track' && input.access_token === secret) data = { status: db.public_reports[0].status, created_at: now, updated_at: now, history: db.report_status_history.map(row => ({ status: row.to_status, changed_at: now })) }
    else { status = 404; data = { error: { code: 'NOT_FOUND' } } }
  } else if (url.pathname.startsWith('/rest/v1/rpc/')) {
    if (table === 'public_event_feed_v1') data = {kinds:['Banjir'],total:db.disaster_events.length,regions_count:1,updated_at:now,items:db.disaster_events.map(row=>({...row,regions:{name:'TEST LOCAL wilayah'},data_sources:db.data_sources[0],event_updates:[],event_locations:[]}))}
    else if (['public_event_images_v1','admin_event_images_v1','public_home_featured_article_v1','list_public_event_photos_v1','public_active_alerts_v1'].includes(table)) data=[]
    else if (!staff) { status = 403; data = { code: '42501' } }
    else if (table === 'review_public_report') { const report = db.public_reports.find(row => row.id === input.p_report_id); if (!report || !['unverified','under_review'].includes(report.status)) { status = 400; data = { code: '22023' } } else { db.report_status_history.push({ id: crypto.randomUUID(), from_status: report.status, to_status: input.p_new_status, reason: input.p_reason, changed_at: now, changed_by: fixtureId }); report.status = input.p_new_status; report.reviewed_by=fixtureId; report.reviewed_at=now; db.audit_logs.push({id:crypto.randomUUID(),actor_id:fixtureId,action:'UPDATE',entity_type:'public_reports',entity_id:report.id,created_at:now}); data = true } }
    else if (table === 'admin_manage_staff') data = true
    else if (table === 'admin_set_public_setting') { db.app_settings.push({ key: input.p_key, value: input.p_value, updated_at: now }); data = db.app_settings.at(-1) }
    else if (table === 'admin_queue_notification') { const row = { id: crypto.randomUUID(), title: input.p_title, body: input.p_body, event_id: input.p_event_id, status: 'queued', created_at: now }; db.notifications.push(row); data = row }
    else { status = 404; data = { code: 'PGRST202' } }
  } else if (url.pathname.startsWith('/rest/v1/')) {
    if (table === 'staff_profiles') data = [{ user_id: fixtureId, display_name: 'TEST LOCAL staf', is_active: true, staff_role_assignments: roles.map(role => ({ roles: { code: role } })) }]
    else if (table === 'staff_role_assignments') data = roles.map((role,index) => ({ staff_id: fixtureId, role_id: `role-${index}` }))
    else if (table === 'roles') data = roles.map((role,index) => ({ id: `role-${index}`, code: role, name: role }))
    else if (!(table in db)) { status = 404; data = { code: 'PGRST205' } }
    else {
      let rows = db[table]
      const matches = row => [...url.searchParams].every(([key,value]) => value.startsWith('eq.') ? String(row[key]) === value.slice(3) : value==='is.null' ? row[key]===null : true)
      if (request.method === 'POST') { if (!staff) { status = 403; data = { code: '42501' } } else { const row = { id: crypto.randomUUID(), author_id: null, summary: null, source_url: null, published_at: null, created_at: now, updated_at: now, ...input }; rows.push(row); data = [row] } }
      else if (request.method === 'PATCH') { data = rows.filter(matches).map(row => Object.assign(row,input,{ updated_at: now })) }
      else if (request.method === 'DELETE') { data = rows.filter(matches); db[table] = rows.filter(row => !matches(row)) }
      else {
        if (!staff) {
          if (['articles','mitigation_guides'].includes(table)) rows = rows.filter(row => row.publication_status === 'published')
          if (table === 'emergency_contacts') rows = rows.filter(row => row.is_active && row.is_verified)
          if (table === 'relief_locations') rows = rows.filter(row => row.verification_status === 'verified')
          if (table === 'disaster_events') rows = rows.filter(row => row.published_at && row.verification_status !== 'unconfirmed')
        }
        data = rows.filter(matches).map(row => ({ ...row, ...(table === 'mitigation_guides' ? { mitigation_checklist_items: db.mitigation_checklist_items.filter(item => item.guide_id === row.id && item.is_active) } : {}), ...(table === 'disaster_events' ? { regions: null, data_sources: db.data_sources[0], event_updates: db.event_updates.filter(item => item.event_id === row.id) } : {}), ...(table === 'emergency_contacts' ? { regions: null } : {}) }))
      }
    }
    if (status === 200 && staff && ['POST','PATCH','DELETE'].includes(request.method) && table !== 'audit_logs' && !url.pathname.startsWith('/auth/')) {const entity=table==='review_public_report'?'public_reports':table;db.audit_logs.push({id:crypto.randomUUID(),actor_id:fixtureId,action:request.method==='POST'?'INSERT':'UPDATE',entity_type:entity,entity_id:input.p_report_id??(Array.isArray(data)?data[0]?.id:undefined)??fixtureId,created_at:now})}
    if (status === 200 && fieldHeader(request,'Accept').includes('application/vnd.pgrst.object+json')) { if (data.length === 1) data = data[0]; else { status = 406; data = { code: 'PGRST116' } } }
  } else { status = 403; data = { error: 'Unexpected external request blocked' } }
  await send('Fetch.fulfillRequest', { requestId, responseCode: status, responseHeaders: [{ name: 'Content-Type', value: 'application/json' }, { name: 'Access-Control-Allow-Origin', value: origin }, { name: 'Access-Control-Allow-Headers', value: '*' }, { name: 'Access-Control-Allow-Methods', value: 'GET,POST,PATCH,DELETE,OPTIONS' }, { name: 'Content-Range', value: `0-${Math.max(0,(Array.isArray(data)?data.length:1)-1)}/${Array.isArray(data)?data.length:1}` }, { name: 'Access-Control-Expose-Headers', value: 'Content-Range' }], body: status === 204 ? '' : Buffer.from(JSON.stringify(data)).toString('base64') })
}
async function hasText(text, timeout) { await waitFor(() => evaluate(`document.body.textContent.includes(${JSON.stringify(text)})`),text,timeout) }
async function saveResource() { await clickText('Simpan ke dev'); await hasText('Perubahan dikonfirmasi database dev.') }
async function check(label, expression) {
  assert.ok(await evaluate(expression), label)
  report.interactions.push({test:label,passed:true})
}
async function shot(name) {
  await evaluate('window.scrollTo(0,0)')
  await evaluate('Promise.all([...document.images].map(img=>img.decode().catch(()=>{})))')
  await evaluate('new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))')
  const result=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:true})
  writeFileSync(path.join(output,name),Buffer.from(result.data,'base64'))
  report.screenshots.push(name)
}
try {
  await waitFor(()=>existsSync(path.join(profile,'DevToolsActivePort')),'Chrome startup')
  const port=readFileSync(path.join(profile,'DevToolsActivePort'),'utf8').split('\n')[0]
  const targets=await(await fetch(`http://127.0.0.1:${port}/json/list`)).json()
  socket=new WebSocket(targets.find(target=>target.type==='page').webSocketDebuggerUrl)
  await new Promise((resolve,reject)=>{socket.addEventListener('open',resolve,{once:true});socket.addEventListener('error',reject,{once:true})})
  socket.addEventListener('message',event=>{
    const message=JSON.parse(event.data)
    if(message.id){const p=pending.get(message.id);if(p){pending.delete(message.id);message.error?p.reject(new Error(message.error.message)):p.resolve(message.result)}}
    else if(message.method==='Runtime.exceptionThrown')errors.push({route:currentRoute,kind:'runtime exception',description:message.params.exceptionDetails?.exception?.description?.slice(0,180)})
    else if(message.method==='Network.responseReceived'&&message.params.response.status>=400){const u=new URL(message.params.response.url);if(u.origin===origin)badAssets.push({path:u.pathname,status:message.params.response.status})}
    void intercept(message).catch(error=>{if(!error.message.includes('Invalid InterceptionId'))interceptErrors.push(error.message)})
  })
  await send('Page.enable');await send('Runtime.enable');await send('Network.enable')
  await send('Fetch.enable',{patterns:[{urlPattern:'https://*',requestStage:'Request'},{urlPattern:'http://*',requestStage:'Request'}]})
  // Local assets must continue normally; all remote data is fulfilled synthetically.
  await send('Fetch.disable')
  await send('Fetch.enable',{patterns:[{urlPattern:'https://*',requestStage:'Request'}]})
  await send('Emulation.setEmulatedMedia',{features:[{name:'prefers-color-scheme',value:'light'}]});await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false})
  await navigate('/')
  await check('Home shows approved direction','document.querySelector("h1").textContent.includes("Informasi jelas.")')
  await hasText('TEST LOCAL - Membaca informasi')
  await evaluate('document.fonts.ready')
  await check('Inter loaded locally','document.fonts.check("16px Inter")')
  await check('Approved master logo used','[...document.querySelectorAll(".brand__logo")].every(i=>i.getAttribute("src")==="/brand/logo-RekanSiaga.png"&&i.naturalWidth===7680)')
  await shot('01-public-home.png')
  await evaluate('document.querySelectorAll(".header-actions button")[0].click()')
  await check('Dark theme applies without reload','document.documentElement.dataset.theme==="dark"')
  await shot('02-public-dark.png')
  await evaluate('document.querySelectorAll(".header-actions button")[1].focus();document.querySelectorAll(".header-actions button")[1].click()')
  await check('Dialog focuses its title','document.activeElement.tagName==="H2"&&!!document.querySelector("dialog[open]")')
  await send('Input.dispatchKeyEvent',{type:'keyDown',key:'Tab',code:'Tab',windowsVirtualKeyCode:9})
  await check('Tab remains inside modal','!!document.activeElement.closest("dialog[open]")')
  await send('Input.dispatchKeyEvent',{type:'keyDown',key:'Escape',code:'Escape',windowsVirtualKeyCode:27})
  await delay(100)
  await check('Escape closes and returns focus','!document.querySelector("dialog[open]")&&document.activeElement.getAttribute("aria-label")==="Pengaturan aksesibilitas"')
  await navigate('/laporan')
  await setInput('Judul laporan','TEST LOCAL - Draf tetap ada')
  await evaluate('document.querySelectorAll(".header-actions button")[0].click()')
  await check('Theme change preserves form draft','[...document.querySelectorAll("input")].some(i=>i.value==="TEST LOCAL - Draf tetap ada")')
  await evaluate('Object.defineProperty(navigator,"onLine",{configurable:true,get:()=>false});window.dispatchEvent(new Event("offline"))')
  await waitFor(()=>evaluate('document.querySelector("main").textContent.includes("Koneksi terputus")'),'offline notice')
  await check('Offline does not claim successful delivery','document.querySelector("main").textContent.includes("hasil pengiriman belum dapat dipastikan")')
  await evaluate('delete navigator.onLine;window.dispatchEvent(new Event("online"))')
  await send('Page.navigate',{url:origin+'/admin'})
  await waitFor(()=>evaluate('location.pathname==="/admin/login"'),'anonymous login guard')
  report.interactions.push({test:'Anonymous admin access requires login',passed:true})
  await setInput('Email','fixture@example.invalid');await setInput('Kata sandi','fixture-password');await clickText('Masuk')
  await waitFor(()=>evaluate('location.pathname==="/admin"&&document.querySelectorAll(".admin-sidebar nav a").length===12'),'authorized workspace')
  await shot('03-admin-dashboard.png')
  const routes=['/','/informasi','/informasi/test-local-gate7','/pemantauan',`/pemantauan/${otherId}`,'/peta','/laporan','/laporan/lacak','/donasi','/panduan',`/panduan/${otherId}`,'/darurat','/admin','/admin/laporan',`/admin/laporan/${fixtureId}`,'/admin/kejadian','/admin/artikel','/admin/panduan','/admin/kontak-darurat','/admin/lokasi-bantuan','/admin/audit','/admin/staf','/admin/notifikasi','/admin/sumber-data','/admin/pengaturan']
  for(const width of report.widths){
    await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false})
    for(const route of routes){
      await navigate(route);await delay(100)
      const sizes=await evaluate('({viewport:innerWidth,document:document.documentElement.scrollWidth,body:document.body.scrollWidth})')
      assert.ok(Math.max(sizes.document,sizes.body)<=width+1,`Overflow ${route} at ${width}: ${JSON.stringify(sizes)}`)
      report.routeChecks.push({route,width,noPageOverflow:true})
      if(width===1440&&['/pemantauan','/peta','/laporan','/admin/laporan','/admin/artikel'].includes(route))await shot('desktop-'+route.slice(1).replaceAll('/','-')+'.png')
      if(width===390&&['/','/laporan','/admin/laporan'].includes(route))await shot('mobile-'+(route==='/'?'home':route.slice(1).replaceAll('/','-'))+'.png')
    }
  }
  await send('Emulation.setDeviceMetricsOverride',{width:390,height:1000,deviceScaleFactor:1,mobile:false})
  await navigate('/laporan');await evaluate('document.documentElement.style.fontSize="200%"')
  await check('Form reflows at 200% text','document.documentElement.scrollWidth<=innerWidth+1')
  await evaluate('document.documentElement.style.fontSize=""')
  await navigate('/');await evaluate('document.querySelector("[aria-controls=public-nav]").click()')
  await check('Mobile menu expands','document.querySelector("#public-nav").classList.contains("is-open")')
  await navigate('/admin/laporan');await evaluate('document.querySelector("[aria-controls=admin-sidebar]").click()')
  await check('Admin mobile menu expands','document.querySelector(".admin-shell").classList.contains("nav-open")')
  await navigate('/admin/artikel');await clickText('Buat artikel')
  await setInput('Judul artikel','TEST LOCAL - Draf artikel')
  await check('Article editor remains available','!!document.querySelector("dialog[open] form")')
  await send('Input.dispatchKeyEvent',{type:'keyDown',key:'Escape',code:'Escape',windowsVirtualKeyCode:27});await delay(100)
  await check('Editor Escape follows existing close callback','!document.querySelector("dialog[open]")')
  roles=['report_verifier'];await send('Page.navigate',{url:origin+'/admin/staf'})
  await waitFor(()=>evaluate('location.pathname==="/403"'),'RBAC denial')
  report.interactions.push({test:'Insufficient role still denied',passed:true})
  assert.equal(interceptErrors.length,0,interceptErrors.join(','));assert.equal(errors.length,0,JSON.stringify(errors));assert.equal(badAssets.length,0,JSON.stringify(badAssets))
  const mutations=requests.filter(r=>['PATCH','DELETE'].includes(r.method)||r.method==='POST'&&r.path.startsWith('/rest/v1/')&&!r.path.includes('/rpc/'))
  assert.equal(mutations.length,0,'No synthetic business mutations are needed for visual QA')
  report.status='PASS_LOCAL_ONLY';report.consoleErrors=errors;report.missingAssets=badAssets;report.syntheticRequests=requests.length;report.liveDatabaseWrites=0
}catch(error){report.status='FAIL_LOCAL';report.failure=error.message;report.failureRoute=currentRoute;report.consoleErrors=errors;report.interceptErrors=interceptErrors;report.failureBody=await evaluate('document.querySelector("main")?.textContent.slice(0,1200)').catch(()=>null);await shot('failure.png').catch(()=>{});console.error(error.message);process.exitCode=1}
finally{writeFileSync(path.join(output,'browser.json'),JSON.stringify(report,null,2));if(socket?.readyState===1){socket.send(JSON.stringify({id:++id,method:'Browser.close'}));await delay(100);socket.close()}processHandle.kill();await server.close();console.log(JSON.stringify({status:report.status,routes:report.routeChecks.length,interactions:report.interactions.length,screenshots:report.screenshots.length,failure:report.failure}))}
