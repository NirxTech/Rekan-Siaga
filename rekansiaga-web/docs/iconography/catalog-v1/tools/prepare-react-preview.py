"""Prepare a documentation-only local browser harness from the existing Gate 7 fixture.
No application or existing QA file is edited. Run with cwd at rekansiaga-web.
"""
from pathlib import Path

repo = Path.cwd()
out = repo / 'docs/iconography/catalog-v1'
source = (repo / 'scripts/test-gate7-browser.mjs').read_text(encoding='utf-8-sig')
prefix = source[:source.index('\ntry {')]
prefix = prefix.replace("http://127.0.0.1:5196", "http://127.0.0.1:5198").replace("port: 5196", "port: 5198")
prefix = prefix.replace("cacheDir: '.tools/gate7-vite-cache'", "cacheDir: path.join(profile, 'vite-cache')")
prefix = prefix.replace("path.resolve('docs/qa/gate7-react')", "path.resolve('docs/iconography/catalog-v1')")
prefix = prefix.replace("'browser.json'", "'preview-browser.json'")
prefix = prefix.replace("event_locations:[]", "event_locations:row.event_locations??[]")
prefix = prefix.replace("if (url.hostname.endsWith('.tile.openstreetmap.org'))", "if (url.origin === origin) { await send('Fetch.continueRequest',{requestId}); return }\n  if (url.hostname.endsWith('.tile.openstreetmap.org'))")
suffix = r'''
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
'''
(out/'tools/render-react-preview.mjs').write_text(prefix+suffix,encoding='utf-8')
print('Prepared documentation-only preview harness.')
