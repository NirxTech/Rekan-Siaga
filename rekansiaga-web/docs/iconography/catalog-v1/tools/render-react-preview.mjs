import { spawn } from 'node:child_process'
import { mkdtempSync, readFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import path from 'node:path'
import assert from 'node:assert/strict'

const origin = 'http://127.0.0.1:5198'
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
const server = await createServer({ cacheDir: path.join(profile, 'vite-cache'), define: { 'import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY': JSON.stringify('sb_publishable_gate7_fixture'), 'import.meta.env.VITE_SUPABASE_URL': JSON.stringify('https://uiuiouosblyuqgnvfpeh.supabase.co'), 'import.meta.env.VITE_INTEGRATED_CONTENT_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_FEATURED_ARTICLE_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_SINGLE_TRACKING_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_PUBLIC_CONFIG_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_LOCATION_ALERTS_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_SOS_RELAY_ENABLED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_REMOTE_WRITES_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_CONTENT_WRITES_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_DEV_ARTICLE_WRITES_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_DEV_REPORT_REVIEW_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_DEV_REPORT_REVIEW_APPROVED': JSON.stringify('false'), 'import.meta.env.VITE_REPORT_GATEWAY_ENABLED': JSON.stringify('true'), 'import.meta.env.VITE_TURNSTILE_SITE_KEY': JSON.stringify('local-fixture-site-key') }, server: { hmr: false, host: '127.0.0.1', port: 5198, strictPort: true } })
await server.listen()
const output = path.resolve('docs/iconography/catalog-v1'); mkdirSync(output, { recursive: true })
report.status='RUNNING_LOCAL';report.interactions.push=function(...items){Array.prototype.push.apply(this,items);writeFileSync(path.join(output,'preview-browser.json'),JSON.stringify(report,null,2));for(const item of items)console.log('PASS local browser: '+item.test);return this.length};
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
  if (url.origin === origin) { await send('Fetch.continueRequest',{requestId}); return }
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
    if (table === 'public_event_feed_v1') data = {kinds:['Banjir'],total:db.disaster_events.length,regions_count:1,updated_at:now,items:db.disaster_events.map(row=>({...row,regions:{name:'TEST LOCAL wilayah'},data_sources:db.data_sources[0],event_updates:[],event_locations:row.event_locations??[]}))}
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
const catalog = JSON.parse(readFileSync(path.join(output,'catalog.json'),'utf8'))
const finalSvg = Object.fromEntries([...catalog.icons,...catalog.hazards].map(x=>[x.key,x.svg]))
const cases = [
  ['01-home','/',1440,false], ['02-guides','/panduan',1440,false],
  ['03-map','/peta',1440,false], ['04-admin','/admin',1440,false],
  ['05-map-dark','/peta',1440,true], ['06-guides-mobile','/panduan',390,false],
  ['07-map-mobile','/peta',390,false], ['08-admin-mobile','/admin',390,false]
]
const sampleKinds=['Banjir','Gempa bumi','Kebakaran','Gunung api','Tanah longsor','Tsunami','Galodo']
db.disaster_events.length=0
for(let index=0;index<sampleKinds.length;index++){
  const eventId='00000000-0000-4000-8000-'+String(index+101).padStart(12,'0')
  const latitude=[-1,-3.5,-1,-4.2,-1.5,-4,-2.8][index]
  const longitude=[110,113,116,118,120,123,126][index]
  db.disaster_events.push({id:eventId,title:'CONTOH VISUAL '+sampleKinds[index]+' - bukan kejadian aktual',description:'Data sintetis khusus preview katalog. Tidak dikirim ke Supabase.',disaster_type:sampleKinds[index],occurred_at:now,source_updated_at:now,updated_at:now,event_status:'ongoing',verification_status:'staff_verified',published_at:now,event_locations:[{id:eventId,label:'Koordinat sintetis untuk pemeriksaan ikon',coordinates:`POINT(${longitude} ${latitude})`,is_primary:true}]})
}
report.kind='DOCUMENTATION ONLY: unchanged React Gate 7 rendered locally; after images modify browser DOM only; all network intercepted; synthetic fixture, no live disaster or backend claim'
report.previews=[];report.catalogChecks=[]
async function decorate(dark){
  await evaluate(`(() => {
    document.documentElement.dataset.theme=${JSON.stringify(dark?'dark':'light')};
    const bar=document.createElement('div');bar.id='catalog-preview-notice';bar.textContent='PREVIEW KATALOG - DATA SINTETIS, BUKAN KEJADIAN AKTUAL - BELUM DIMIGRASIKAN';bar.style.cssText='padding:10px 20px;background:var(--surface);border-bottom:2px solid var(--primary);color:var(--text);font:600 12px/1.5 Inter;text-align:center';document.body.prepend(bar);
    const map=document.querySelector('.rs-leaflet-map');if(map){map.style.backgroundColor='var(--surface-subtle)';map.style.backgroundImage='linear-gradient(var(--border) 1px,transparent 1px),linear-gradient(90deg,var(--border) 1px,transparent 1px)';map.style.backgroundSize='40px 40px';const note=document.createElement('div');note.textContent='Skema peta - bukan basemap aktual';note.style.cssText='position:absolute;bottom:22px;left:12px;z-index:500;font-size:11px;padding:4px 8px;background:var(--surface);color:var(--muted)';map.append(note)}
    return true
  })()`)
}
async function recommended(){
  return await evaluate(`(() => {
    const svgs=${JSON.stringify(finalSvg)};
    const hazards=${JSON.stringify(catalog.hazards.map(({key,label,token,sha256})=>({key,label,token,sha256})))};
    const parse=(key,size)=>{const box=document.createElement('div');box.innerHTML=svgs[key];const svg=box.firstElementChild;svg.setAttribute('width',size);svg.setAttribute('height',size);svg.setAttribute('aria-hidden','true');svg.setAttribute('focusable','false');svg.dataset.catalogKey=key;return svg};
    for(const svg of document.querySelectorAll('svg.lucide')){svg.setAttribute('width','20');svg.setAttribute('height','20');svg.setAttribute('stroke-width','2')}
    for(const svg of document.querySelectorAll('.rs-state__icon svg')){svg.setAttribute('width','32');svg.setAttribute('height','32')}
    const spark=document.querySelector('.home-featured-copy .rs-badge .lucide-sparkles,.home-featured-copy .lucide-sparkles');if(spark)spark.remove();
    for(const alert of document.querySelectorAll('.rs-alert')){const key=alert.classList.contains('rs-tone--warning')?'TriangleAlert':alert.classList.contains('rs-tone--success')?'CheckCircle2':null;const target=alert.querySelector('.rs-alert__icon');if(key&&target)target.replaceChildren(parse(key,20))}
    const byLabel={'Gempa bumi':'rs-earthquake','Banjir':'rs-flood','Kebakaran':'Flame','Gunung api':'rs-volcano','Tanah longsor':'rs-landslide','Tsunami':'rs-tsunami','Galodo':'rs-debris-flow','Lokasi bantuan':'Building2','Lainnya':'TriangleAlert'};
    for(const button of document.querySelectorAll('.guide-category')){const label=button.querySelector('strong')?.textContent;const key=byLabel[label];const hazard=hazards.find(x=>x.key===key);const holder=button.querySelector('span');if(holder&&key)holder.replaceChildren(parse(key,32));button.className='guide-category';button.style.background='var(--surface)';button.style.borderColor='var(--border-control)';if(holder){holder.style.background='var(--surface-subtle)';holder.style.color='var('+(hazard?.token??'--map-other')+')'}}
    const shown=new Set();let markerCount=0;
    for(const marker of document.querySelectorAll('.rs-map-marker-wrap')){const kind=(marker.getAttribute('title')??'').split(':')[0];const key=byLabel[kind]??'TriangleAlert';const holder=marker.querySelector('.rs-map-marker__icon');const hazard=hazards.find(x=>x.key===key);if(holder){holder.replaceChildren(parse(key,24));holder.style.cssText='display:flex;align-items:center;justify-content:center;width:24px;height:24px';marker.dataset.catalogKey=key;marker.dataset.svgSha=hazard?.sha256??'';marker.setAttribute('aria-label',marker.getAttribute('title')??kind);marker.style.width='44px';marker.style.height='44px';const body=marker.querySelector('.rs-map-marker');body.style.setProperty('--marker-color','var('+(hazard?.token??'--map-other')+')');shown.add(key);markerCount++}}
    const legend=document.querySelector('.map-legend .chip-row');if(legend){legend.replaceChildren();const list=hazards.filter(x=>shown.has(x.key)||['Building2','TriangleAlert'].includes(x.key));for(const row of list){const item=document.createElement('span');item.dataset.catalogKey=row.key;item.dataset.svgSha=row.sha256;item.style.color='var('+row.token+')';item.style.display='inline-flex';item.style.alignItems='center';item.style.gap='8px';item.append(parse(row.key,20),document.createTextNode(row.label));legend.append(item)}}
    const differences=[];for(const marker of document.querySelectorAll('.rs-map-marker-wrap[data-catalog-key]')){const legendIcon=document.querySelector('.map-legend [data-catalog-key="'+marker.dataset.catalogKey+'"] svg');const icon=marker.querySelector('svg');if(!legendIcon||legendIcon.innerHTML!==icon.innerHTML)differences.push(marker.dataset.catalogKey)}
    return {markers:markerCount,markerLegendDifferences:differences,guideCategories:document.querySelectorAll('.guide-category').length,logoSources:[...document.querySelectorAll('.brand__logo')].map(x=>x.getAttribute('src'))}
  })()`)
}
async function snapshot(name){
  await shot('screenshots/'+name+'.png')
  const html=await evaluate(`(() => {
    const css=[...document.styleSheets].map(sheet=>{try{return [...sheet.cssRules].map(rule=>rule.cssText).join(String.fromCharCode(10))}catch{return ''}}).join(String.fromCharCode(10)).replaceAll('/fonts/InterVariable.woff2','../assets/InterVariable.woff2');
    const doc=document.documentElement.cloneNode(true);doc.querySelectorAll('script,style,link[rel="stylesheet"],link[rel="modulepreload"],link[rel="icon"]').forEach(x=>x.remove());
    doc.querySelectorAll('link[rel="preload"]').forEach(x=>x.remove());doc.querySelectorAll('img.brand__logo').forEach(x=>{x.setAttribute('src','../assets/logo-final.png');x.removeAttribute('srcset')});
    doc.querySelectorAll('img.leaflet-tile').forEach(x=>x.src='data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a6H8AAAAASUVORK5CYII=');doc.querySelectorAll('a').forEach(x=>{x.setAttribute('href','#static-preview');x.removeAttribute('target')});
    const style=document.createElement('style');style.textContent=css;doc.querySelector('head').append(style);const favicon=document.createElement('link');favicon.rel='icon';favicon.href='../assets/logo-final.png';doc.querySelector('head').append(favicon);doc.querySelectorAll('button').forEach(x=>x.type='button');const note=doc.querySelector('#catalog-preview-notice');if(note)note.textContent+=' | HALAMAN STATIS - TOMBOL TIDAK OPERASIONAL';
    return '<!doctype html>'+doc.outerHTML
  })()`)
  writeFileSync(path.join(output,'pages',name+'.html'),html)
}
try {
  await waitFor(()=>existsSync(path.join(profile,'DevToolsActivePort')),'Chrome startup')
  const port=readFileSync(path.join(profile,'DevToolsActivePort'),'utf8').split('\n')[0]
  let targets
  await waitFor(async()=>{try{targets=await(await fetch(`http://127.0.0.1:${port}/json/list`)).json();return targets.some(x=>x.type==='page')}catch{return false}},'Chrome DevTools HTTP ready')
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
  await send('Emulation.setEmulatedMedia',{features:[{name:'prefers-color-scheme',value:'light'}]})
  await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false})
  // Sign in only to synthetic, intercepted local fixtures, never a real account.
  await navigate('/admin/login');await setInput('Email','fixture@example.invalid');await setInput('Kata sandi','fixture-password');await clickText('Masuk')
  await waitFor(()=>evaluate('location.pathname==="/admin"&&document.querySelectorAll(".admin-sidebar nav a").length===12'),'synthetic admin rendering')
  for(const [id,route,width,dark] of cases){
    await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false})
    await navigate(route);await delay(550);await evaluate('document.fonts.ready')
    if(route==='/peta')await waitFor(()=>evaluate('document.querySelectorAll(".rs-map-marker-wrap").length===7'),'synthetic map markers')
    await decorate(dark);await snapshot(id+'-before')
    const changes=await recommended();await snapshot(id+'-after')
    assert.equal(changes.markerLegendDifferences.length,0,'Marker/legend geometry must match')
    assert.ok(changes.logoSources.every(x=>x==='/brand/logo-RekanSiaga.png'),'Logo final retained')
    const overflow=await evaluate('document.documentElement.scrollWidth>innerWidth+1')
    assert.equal(overflow,false,'Page must not overflow '+id)
    report.previews.push({id,route,width,dark,...changes,overflow:false});console.log('Preview '+id+' saved')
  }
  assert.equal(errors.length,0,'No browser runtime errors');assert.equal(badAssets.length,0,'No missing local assets');assert.equal(interceptErrors.length,0,'All network interceptions fulfilled')
  report.consoleErrors=errors;report.missingAssets=badAssets;report.externalRequestsAllIntercepted=true;report.cloudWrites=0;report.status='PASS_REACT_DOCUMENTATION_PREVIEW'
}catch(error){report.status='FAIL';report.failure=error.message||String(error);console.error(error.stack||String(error));if(error.cause)console.error(String(error.cause));process.exitCode=1}
finally{writeFileSync(path.join(output,'preview-browser.json'),JSON.stringify(report,null,2));if(socket?.readyState===1){socket.send(JSON.stringify({id:++id,method:'Browser.close'}));await delay(100);socket.close()}processHandle.kill();await server.close();console.log(JSON.stringify({status:report.status,previews:report.previews.length,screenshots:report.screenshots.length,failure:report.failure}))}
