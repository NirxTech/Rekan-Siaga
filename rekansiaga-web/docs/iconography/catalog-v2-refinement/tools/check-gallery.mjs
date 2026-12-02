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
try{
 await wait(()=>fs.existsSync(path.join(profile,'DevToolsActivePort')),'Chrome startup')
 const port=fs.readFileSync(path.join(profile,'DevToolsActivePort'),'utf8').split('\n')[0];let targets
 await wait(async()=>{try{targets=await(await fetch('http://127.0.0.1:'+port+'/json/list')).json();return targets.some(x=>x.type==='page')}catch{return false}},'DevTools ready')
 socket=new WebSocket(targets.find(x=>x.type==='page').webSocketDebuggerUrl)
 await new Promise((resolve,reject)=>{socket.addEventListener('open',resolve,{once:true});socket.addEventListener('error',reject,{once:true})})
 socket.addEventListener('message',event=>{const m=JSON.parse(event.data);if(m.id){const p=pending.get(m.id);if(p){pending.delete(m.id);m.error?p.reject(Error(m.error.message)):p.resolve(m.result)}}else if(m.method==='Fetch.requestPaused'){const url=new URL(m.params.request.url);void send(url.origin===origin?'Fetch.continueRequest':'Fetch.failRequest',url.origin===origin?{requestId:m.params.requestId}:{requestId:m.params.requestId,errorReason:'BlockedByClient'}).catch(()=>{});if(url.origin!==origin)result.externalRequestsBlocked++}else if(m.method==='Network.responseReceived'&&m.params.response.status>=400)result.missingAssets.push(m.params.response.url.replace(origin,''));else if(m.method==='Runtime.exceptionThrown')result.browserErrors.push(m.params.exceptionDetails?.text)})
 await send('Page.enable');await send('Runtime.enable');await send('Network.enable');await send('Fetch.enable',{patterns:[{urlPattern:'http://*'},{urlPattern:'https://*'}]})
 await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1100,deviceScaleFactor:1,mobile:false})
 await navigate(origin+'/index.html')
 await wait(()=>evaluate('document.querySelectorAll(".hazard-card").length===10'),'catalog cards')
 const initial=await evaluate(`(()=>{const pairs=[...document.querySelectorAll('.marker-pair')];return{icons:document.querySelectorAll('.icon-card').length,pairs:pairs.length,identical:pairs.every(p=>p.querySelector('.marker svg').innerHTML===p.querySelector('.legend-item svg').innerHTML),font:document.fonts.check('16px Inter'),logo:[...document.querySelectorAll('.brand img')].every(x=>x.naturalWidth===7680),svgBounds:[...document.querySelectorAll('.hazard-card .recommended svg')].map(x=>{const b=x.getBBox();return{x:b.x,y:b.y,width:b.width,height:b.height}})}})()`)
 assert.equal(initial.icons,72);assert.equal(initial.pairs,10);assert.equal(initial.identical,true);assert.equal(initial.font,true);assert.equal(initial.logo,true)
 assert.ok(initial.svgBounds.every(b=>Number.isFinite(b.width)&&b.width>0&&b.x>=0&&b.y>=0&&b.x+b.width<=24&&b.y+b.height<=24))
 result.checks.push({catalog:initial})
 await capture('00-gallery')
 for(const [name,selector,dark,contrast] of [['09-disaster-board','#hazards',false,false],['10-marker-legend','#markers',false,false],['11-disaster-dark','#hazards',true,false],['12-disaster-high-contrast','#hazards',true,true],['13-monochrome','#monochrome',false,false],['14-motion','#motion',false,false]]){
  await evaluate(`document.documentElement.dataset.theme=${JSON.stringify(dark?'dark':'light')};document.documentElement.dataset.contrast=${JSON.stringify(String(contrast))}`);await capture(name,selector)
 }
 await evaluate('document.getElementById("search").value="Siren";document.getElementById("search").dispatchEvent(new Event("input"))')
 assert.equal(await evaluate('document.querySelectorAll(".icon-card:not([hidden])").length'),1)
 await evaluate('document.getElementById("search").value="";document.getElementById("search").dispatchEvent(new Event("input"));document.documentElement.dataset.theme="light";document.documentElement.dataset.contrast="false"')
 await evaluate('document.getElementById("theme").click();document.getElementById("contrast").click()')
 assert.equal(await evaluate('document.documentElement.dataset.theme==="dark"&&document.documentElement.dataset.contrast==="true"'),true)
 for(const width of [320,390,768,1440]){await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false});assert.equal(await evaluate('document.documentElement.scrollWidth>innerWidth+1'),false,'Catalog overflow '+width)}
 result.checks.push({search:true,theme:true,highContrast:true,responsiveWidths:[320,390,768,1440],noOverflow:true})
 // Verify every offline HTML preview without running React, Vite or a backend.
 const previewFiles=fs.readdirSync(path.join(root,'pages')).filter(x=>x.endsWith('.html'))
 for(const name of previewFiles){
  const width=name.includes('mobile')?390:1440;await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false});await navigate(origin+'/pages/'+name)
  const check=await evaluate(`(()=>{const logo=document.querySelector('.brand__logo');return{overflow:document.documentElement.scrollWidth>innerWidth+1,font:document.fonts.check('16px Inter'),logo:!!logo&&logo.naturalWidth===7680,styled:logo&&getComputedStyle(logo).objectFit==='contain',scripts:document.scripts.length,markerSvg:document.querySelectorAll('.rs-map-marker__icon svg').length}})()`)
  const snap=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:true});fs.writeFileSync(path.join(root,'screenshots',name.replace('.html','.png')),Buffer.from(snap.data,'base64'));result.screenshots.push(name.replace('.html','.png'));
  result.checks.push({page:name,width,...check})
  assert.equal(check.scripts,0,'No runtime scripts '+name);assert.equal(check.font,true,'Inter font '+name);assert.equal(check.logo,true,'Master logo loaded '+name);assert.equal(check.styled,true,'Logo contain '+name);assert.equal(check.overflow,false,'Static preview overflow '+name)
 }
 for(const file of ['public.html','admin.html','android.html']){
  for(const width of [320,390,768,1440]){
   await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false});await navigate(origin+'/prototype-after/'+file)
   await wait(()=>evaluate('!!document.querySelector("main h1")'),'responsive prototype rendered')
   assert.equal(await evaluate('document.documentElement.scrollWidth>innerWidth+1'),false,'Prototype reflow '+file+' '+width)
  }
 }
 result.checks.push({prototypeReflow:['public','admin','android'],widths:[320,390,768,1440],noOverflow:true})
 await navigate(origin+'/prototype-gallery.html')
 const galleryImages=await evaluate('Promise.all([...document.images].map(x=>{x.loading="eager";return x.decode().then(()=>true,()=>false)}))')
 assert.equal(galleryImages.length,37);assert.ok(galleryImages.every(Boolean),'All real prototype screenshots load')
 result.checks.push({prototypeScreenshotGallery:true,images:galleryImages.length})
 for(const file of ['prototype-after/public.html','prototype-after/admin.html','prototype-after/android.html']){
  await navigate(pathToFileURL(path.join(root,file)).href)
  await wait(()=>evaluate('!!document.querySelector("main h1")'),'direct file prototype rendered')
  assert.equal(await evaluate('[...document.querySelectorAll(".brand img")].every(x=>x.naturalWidth===7680)'),true,'Direct file logo '+file)
  assert.equal(await evaluate('!!window.AnimateIcons'),true,'Direct file AnimateIcons '+file)
 }
 result.checks.push({directFilePrototypes:true})
 await navigate(pathToFileURL(path.join(root,'index.html')).href)
 const directFile=await evaluate('({cards:document.querySelectorAll(".icon-card").length,font:document.fonts.check("16px Inter"),logo:document.querySelector(".brand img").naturalWidth})')
 assert.equal(directFile.cards,72);assert.equal(directFile.font,true);assert.equal(directFile.logo,7680);result.checks.push({directFileOpen:directFile})
 assert.equal(result.missingAssets.length,0,'No missing generated local assets');assert.equal(result.browserErrors.length,0,'No JS errors');assert.equal(result.externalRequestsBlocked,0,'Offline catalog must not request third-party resources')
 result.status='PASS_REFINEMENT_GALLERY';result.staticPages=previewFiles.length;result.applicationChanged=false;result.cloudWrites=0
}catch(error){result.status='FAIL';result.failure=error.message||String(error);console.error(error.stack||String(error));process.exitCode=1}
finally{fs.writeFileSync(path.join(root,'gallery-validation.json'),JSON.stringify(result,null,2));if(socket?.readyState===1){socket.send(JSON.stringify({id:++next,method:'Browser.close'}));await delay(100);socket.close()}chrome.kill();await new Promise(resolve=>server.close(resolve));console.log(JSON.stringify({status:result.status,checks:result.checks.length,screenshots:result.screenshots.length,failure:result.failure}))}
