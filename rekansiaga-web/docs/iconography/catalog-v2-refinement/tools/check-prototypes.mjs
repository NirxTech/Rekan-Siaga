// Checks only generated documentation and static previews. No app source writes.
import http from 'node:http'
import fs from 'node:fs'
import path from 'node:path'
import {spawn} from 'node:child_process'
import {tmpdir} from 'node:os'
import {fileURLToPath,pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..')
const mime={'.css':'text/css; charset=utf-8','.js':'application/javascript; charset=utf-8','.html':'text/html; charset=utf-8','.svg':'image/svg+xml','.png':'image/png','.woff2':'font/woff2','.json':'application/json','.md':'text/plain; charset=utf-8','.txt':'text/plain; charset=utf-8','.csv':'text/csv; charset=utf-8'}
const server=http.createServer((req,res)=>{try{const name=decodeURIComponent(new URL(req.url,'http://localhost').pathname);const target=path.resolve(root,'.'+(name==='/'?'/index.html':name));if(!target.startsWith(root+path.sep)||!fs.existsSync(target)||!fs.statSync(target).isFile()){res.writeHead(404);res.end('Not found');return}res.setHeader('Content-Type',mime[path.extname(target)]??'application/octet-stream');fs.createReadStream(target).pipe(res)}catch{res.writeHead(400);res.end()}})
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
const origin='http://127.0.0.1:'+server.address().port
const profile=fs.mkdtempSync(path.join(tmpdir(),'rekansiaga-catalog-'))
const chrome=spawn('C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-component-update','--disable-sync','--remote-debugging-address=127.0.0.1','--remote-debugging-port=0','--user-data-dir='+profile,'about:blank'],{stdio:'ignore',windowsHide:true})
const pending=new Map();let socket;let next=0
const result={kind:'Documentation-only catalog and static HTML previews',status:'RUNNING',checks:[],screenshots:[],externalRequestsBlocked:0,missingAssets:[],browserErrors:[]}
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms))
async function wait(check,label){const end=Date.now()+20000;while(Date.now()<end){if(await check())return;await delay(80)}throw Error('Timeout: '+label)}
function send(method,params={}){const id=++next;return new Promise((resolve,reject)=>{const timer=setTimeout(()=>{pending.delete(id);reject(Error('CDP timeout '+method))},20000);pending.set(id,{resolve:r=>{clearTimeout(timer);resolve(r)},reject:e=>{clearTimeout(timer);reject(e)}});socket.send(JSON.stringify({id,method,params}))})}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description??'Browser exception');return r.result.value}
async function navigate(url){await send('Page.navigate',{url});await wait(()=>evaluate('document.readyState==="complete"'),'page complete');await evaluate('document.fonts.ready');await delay(120)}
async function capture(name,selector){
  let clip
  if(selector)clip=await evaluate(`(()=>{const r=document.querySelector(${JSON.stringify(selector)}).getBoundingClientRect();return{x:r.x,y:r.y+scrollY,width:r.width,height:r.height,scale:1}})()`)
  else clip={x:0,y:0,width:1440,height:1100,scale:1}
  const r=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:true,clip});fs.writeFileSync(path.join(root,'screenshots',name+'.png'),Buffer.from(r.data,'base64'));result.screenshots.push(name+'.png')
}
const catalog=JSON.parse(fs.readFileSync(path.join(root,'catalog.json'),'utf8'))
async function fullShot(name,selector){
 await evaluate('window.scrollTo(0,0)');let clip
 if(selector)clip=await evaluate(`(()=>{const r=document.querySelector(${JSON.stringify(selector)}).getBoundingClientRect();return{x:r.x,y:r.y+scrollY,width:r.width,height:r.height,scale:1}})()`)
 const shot=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:true,...(clip?{clip}:{})});fs.writeFileSync(path.join(root,'screenshots',name+'.png'),Buffer.from(shot.data,'base64'));result.screenshots.push(name+'.png')
}
try{
 await wait(()=>fs.existsSync(path.join(profile,'DevToolsActivePort')),'Chrome startup')
 const port=fs.readFileSync(path.join(profile,'DevToolsActivePort'),'utf8').split('\n')[0];let targets
 await wait(async()=>{try{targets=await(await fetch('http://127.0.0.1:'+port+'/json/list')).json();return targets.some(x=>x.type==='page')}catch{return false}},'DevTools ready')
 socket=new WebSocket(targets.find(x=>x.type==='page').webSocketDebuggerUrl)
 await new Promise((resolve,reject)=>{socket.addEventListener('open',resolve,{once:true});socket.addEventListener('error',reject,{once:true})})
 socket.addEventListener('message',event=>{const m=JSON.parse(event.data);if(m.id){const p=pending.get(m.id);if(p){pending.delete(m.id);m.error?p.reject(Error(m.error.message)):p.resolve(m.result)}}else if(m.method==='Fetch.requestPaused'){const url=new URL(m.params.request.url);void send(url.origin===origin?'Fetch.continueRequest':'Fetch.failRequest',url.origin===origin?{requestId:m.params.requestId}:{requestId:m.params.requestId,errorReason:'BlockedByClient'}).catch(()=>{});if(url.origin!==origin)result.externalRequestsBlocked++}else if(m.method==='Network.responseReceived'&&m.params.response.status>=400)result.missingAssets.push(m.params.response.url.replace(origin,''));else if(m.method==='Runtime.exceptionThrown')result.browserErrors.push(m.params.exceptionDetails?.exception?.description??m.params.exceptionDetails?.text)})
 await send('Page.enable');await send('Runtime.enable');await send('Network.enable');await send('Fetch.enable',{patterns:[{urlPattern:'http://*'},{urlPattern:'https://*'}]})
 const cases=[
 ['20-public-home','public.html','beranda',1440],['21-public-monitoring','public.html','pemantauan',1440],['22-public-map','public.html','peta',1440],['23-public-report','public.html','laporan',1440],['24-public-notification','public.html','beranda',1440,false,'notifications'],
 ['25-admin-dashboard','admin.html','dashboard',1440],['26-admin-table','admin.html','laporan',1440],['27-admin-review','admin.html','laporan-CONTOH-R01',1440],['28-admin-dialog','admin.html','laporan-CONTOH-R01',1440,false,'review'],
 ['29-android-home','android.html','beranda',768],['30-android-map','android.html','peta',768],['31-android-report','android.html','laporan',768],['32-public-report-mobile','public.html','laporan',390],['33-admin-table-mobile','admin.html','laporan',390],['34-public-map-dark','public.html','peta',1440,true],['35-admin-table-dark','admin.html','laporan',1440,true],['36-android-map-dark','android.html','peta',768,true]
 ]
 result.pairs=[]
 for(const [id,file,route,width,dark=false,action=''] of cases){
  const pair={id,file,route,width,dark,versions:[]}
  for(const version of ['before','after']){
   await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false})
   await navigate(origin+'/prototype-'+version+'/'+file+'#'+route)
   await wait(()=>evaluate('!!document.querySelector("main h1")'),'prototype rendered')
   if(dark)await evaluate('document.querySelector("#theme-toggle").click()')
   if(action==='notifications')await evaluate('document.querySelector("[data-action=notifications]").focus();document.querySelector("[data-action=notifications]").click()')
   if(action==='review')await evaluate('document.getElementById("review-status").value="under_review";document.querySelector("[data-action=review]").focus();document.querySelector("[data-action=review]").click()')
   if(action)await wait(()=>evaluate('document.querySelector("dialog").open'),'dialog open')
   await fullShot(id+'-'+version,file==='android.html'?'.phone':undefined)
   const check=await evaluate(`(()=>{const refs=[...document.querySelectorAll('.map-board:not(.small) .map-marker use')].map(x=>x.getAttribute('href'));const legends=[...document.querySelectorAll('.legend use')].map(x=>x.getAttribute('href'));return{heading:document.querySelector('main h1').textContent,overflow:document.documentElement.scrollWidth>innerWidth+1,logo:[...document.querySelectorAll('.brand img')].every(x=>x.naturalWidth===7680&&getComputedStyle(x).objectFit==='contain'),markerLegendMatch:!refs.length||refs.every(x=>legends.includes(x)),markerKeys:refs,iconOnlyNames:[...document.querySelectorAll('button.icon-only')].every(x=>!!x.getAttribute('aria-label')),font:document.fonts.check('16px Inter'),demoData:document.body.textContent.toLowerCase().includes('contoh'),dialogFocus:!document.querySelector('dialog').open||!!document.activeElement.closest('dialog'),metrics:[...document.querySelectorAll('.metric')].map(x=>x.textContent),rows:document.querySelectorAll('tbody tr').length,fixtureTitles:[...document.querySelectorAll('.event-card h3')].map(x=>x.textContent)}})()`)
   assert.equal(check.overflow,false,'Overflow '+id+' '+version);assert.equal(check.logo,true,'Logo '+id);assert.equal(check.font,true,'Inter '+id);assert.equal(check.demoData,true,'Demo label '+id);assert.equal(check.iconOnlyNames,true,'Accessible names '+id);assert.equal(check.dialogFocus,true,'Dialog initial focus '+id)
   if(route==='peta')assert.equal(check.markerLegendMatch,true,'Marker and legend '+version)
   if(action){
    await send('Input.dispatchKeyEvent',{type:'keyDown',key:'Tab',code:'Tab',windowsVirtualKeyCode:9});assert.equal(await evaluate('!!document.activeElement.closest("dialog")'),true)
    await send('Input.dispatchKeyEvent',{type:'keyDown',key:'Escape',code:'Escape',windowsVirtualKeyCode:27});await delay(80);assert.equal(await evaluate('!document.querySelector("dialog").open'),true)
    assert.equal(await evaluate(`document.activeElement.getAttribute('data-action')===${JSON.stringify(action)}`),true,'Focus returned to trigger')
   }
   pair.versions.push({version,...check})
  }
  assert.deepEqual(pair.versions[0].metrics,pair.versions[1].metrics,'Same demo counts');assert.deepEqual(pair.versions[0].fixtureTitles,pair.versions[1].fixtureTitles,'Same demo events');assert.equal(pair.versions[0].rows,pair.versions[1].rows,'Same demo table rows');result.pairs.push(pair);console.log('PASS prototype pair '+id)
 }
 // Interactive table filtering in the copied prototype, with no data writes.
 await navigate(origin+'/prototype-after/admin.html#laporan')
 const count=await evaluate('document.querySelectorAll("tbody tr").length')
 await evaluate('document.getElementById("report-search").value="CONTOH-R01";document.getElementById("report-search").dispatchEvent(new Event("input",{bubbles:true}))')
 const filtered=await evaluate('document.querySelectorAll("tbody tr").length');assert.equal(filtered,1);assert.ok(count>filtered);result.checks.push({tableFilter:true,initialRows:count,filteredRows:filtered})
 // Actual AnimateIcons API, selected triggers only.
 await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1100,deviceScaleFactor:1,mobile:false});await navigate(origin+'/index.html')
 await wait(()=>evaluate('!!document.querySelector("#demo-refresh svg")'),'AnimateIcons mounted')
 const motionExists=await evaluate('({vendor:!!window.AnimateIcons,refresh:!!AnimateIcons.icons.RefreshCw,check:!!AnimateIcons.icons.CircleCheck,metrics:{...REKAN_MOTION_METRICS}})');assert.equal(motionExists.vendor,true);assert.equal(motionExists.refresh,true);assert.equal(motionExists.check,true)
 const idle=await evaluate('document.querySelector("#demo-refresh svg").outerHTML')
 await evaluate('document.getElementById("demo-refresh").dispatchEvent(new MouseEvent("mouseenter",{bubbles:true}))');await delay(120);assert.equal(await evaluate('REKAN_MOTION_METRICS.starts'),0,'No hover animation')
 await evaluate('document.getElementById("demo-refresh").click()');await delay(140)
 assert.equal(await evaluate('document.getElementById("demo-refresh").getAttribute("aria-busy")'), 'true')
 const moving=await evaluate('document.querySelector("#demo-refresh svg").outerHTML');assert.notEqual(idle,moving,'Actual motion frame changes')
 await fullShot('37-motion-running','#motion');await delay(750)
 assert.equal(await evaluate('document.getElementById("demo-refresh").getAttribute("aria-busy")'),'false')
 assert.equal(await evaluate('REKAN_MOTION_METRICS.confirmations'),1);await fullShot('38-motion-confirmed','#motion')
 await evaluate('document.getElementById("demo-panel-toggle").click()');assert.equal(await evaluate('!document.getElementById("demo-panel").hidden'),true)
 const normalMetrics=await evaluate('({...REKAN_MOTION_METRICS})');assert.equal(normalMetrics.starts,2)
 await send('Emulation.setEmulatedMedia',{features:[{name:'prefers-reduced-motion',value:'reduce'}]})
 await delay(100);await evaluate('document.getElementById("demo-refresh").click()');await delay(950)
 const reduce=await evaluate('({metrics:{...REKAN_MOTION_METRICS},animations:document.getAnimations().filter(x=>x.playState==="running").length,busy:document.getElementById("demo-refresh").getAttribute("aria-busy"),staticRefresh:!!document.querySelector("#demo-refresh svg"),staticCheck:!!document.querySelector("#demo-success svg")})')
 assert.equal(reduce.metrics.starts,normalMetrics.starts);assert.ok(reduce.metrics.suppressed>=2);assert.equal(reduce.animations,0);assert.equal(reduce.staticRefresh,true);assert.equal(reduce.staticCheck,true);assert.equal(reduce.busy,'false');await fullShot('39-motion-reduced','#motion')
 result.checks.push({actualAnimateIcons:true,noHover:true,movingFrameChanged:true,confirmedOnlyAfterProcess:true,normalMetrics,reducedMotion:reduce,panel:true})
 await send('Emulation.setEmulatedMedia',{features:[{name:'prefers-reduced-motion',value:'no-preference'}]})
 await evaluate('document.getElementById("reduce-motion").click();document.getElementById("demo-refresh").click()');await delay(950);assert.equal(await evaluate('REKAN_MOTION_METRICS.starts'),normalMetrics.starts);result.checks.push({manualReducedMotion:true})
 // All category colors measured against actual light/dark backgrounds.
 function lum(hex){let h=hex.trim().replace(/^#/,'');if(h.length===3)h=[...h].map(x=>x+x).join('');assert.equal(h.length,6,'Expected hex color '+hex);const rgb=[0,2,4].map(i=>parseInt(h.slice(i,i+2),16)/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4);return .2126*rgb[0]+.7152*rgb[1]+.0722*rgb[2]}
 const colors=[]
 for(const theme of ['light','dark']){
  await evaluate(`document.documentElement.dataset.theme=${JSON.stringify(theme)}`)
  const palette=await evaluate(`(()=>{const s=getComputedStyle(document.documentElement);return{surface:s.getPropertyValue('--surface').trim(),canvas:s.getPropertyValue('--canvas').trim(),ink:s.getPropertyValue('--ink').trim(),muted:s.getPropertyValue('--muted').trim(),tokens:Object.fromEntries(${JSON.stringify([...new Set(catalog.hazards.map(x=>x.token))])}.map(k=>[k,s.getPropertyValue(k).trim()]))}})()`)
  for(const [token,color] of Object.entries(palette.tokens))for(const background of ['surface','canvas']){const a=lum(color),b=lum(palette[background]);const ratio=(Math.max(a,b)+.05)/(Math.min(a,b)+.05);assert.ok(ratio>=3,theme+token+background+color+palette[background]+ratio);colors.push({theme,token,background,ratio})}
 }
 result.checks.push({categoryContrast:colors})
 assert.equal(result.missingAssets.length,0,'No missing assets');assert.equal(result.browserErrors.length,0,'No browser errors');assert.equal(result.externalRequestsBlocked,0,'No remote requests')
 result.status='PASS_REFINEMENT_PROTOTYPES_AND_MOTION';result.cloudWrites=0;result.flutterChanged=false;result.applicationChanged=false
}catch(error){result.status='FAIL';result.failure=error.message||String(error);console.error(error.stack||String(error));process.exitCode=1}
finally{fs.writeFileSync(path.join(root,'prototype-validation.json'),JSON.stringify(result,null,2));if(socket?.readyState===1){socket.send(JSON.stringify({id:++next,method:'Browser.close'}));await delay(100);socket.close()}chrome.kill();await new Promise(resolve=>server.close(resolve));console.log(JSON.stringify({status:result.status,pairs:result.pairs?.length,checks:result.checks.length,screenshots:result.screenshots.length,failure:result.failure}))}
