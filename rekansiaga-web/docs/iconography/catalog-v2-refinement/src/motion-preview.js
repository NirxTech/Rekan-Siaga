/* Isolated preview only: actual AnimateIcons vanilla 0.2.0, local bundle, no service calls. */
(() => {
 'use strict';
 const media=window.matchMedia('(prefers-reduced-motion: reduce)');
 const records=new Set();
 let manualReduce=false;
 const reduced=()=>media.matches||manualReduce;
 const metrics=window.REKAN_MOTION_METRICS={starts:0,suppressed:0,confirmations:0,networkRequests:0};
 function mount(host,name,size=20){
  if(!host||!window.AnimateIcons?.icons?.[name])return null;
  const icon=AnimateIcons.createIcon(AnimateIcons.icons[name],{size,color:'currentColor',duration:.65,isAnimated:false});
  icon.setAttribute('aria-hidden','true');icon.setAttribute('focusable','false');
  host.replaceChildren(icon);const record={host,icon,name};records.add(record);return record;
 }
 function play(record){
  if(!record)return;
  record.icon.stopAnimation();
  if(reduced()){metrics.suppressed++;return;}
  record.icon.startAnimation();metrics.starts++;
 }
 function stopAll(){for(const r of records){r.icon.stopAnimation();for(const animation of r.icon.getAnimations({subtree:true}))animation.cancel();}}
 function refresh(button,status,successHost){
  if(button.disabled)return;
  const record=button._motionIcon??=mount(button.querySelector('[data-motion-host]'),'RefreshCw');
  button.disabled=true;button.setAttribute('aria-busy','true');
  status.textContent='Proses demonstrasi lokal berlangsung. Tidak ada permintaan data.';
  if(successHost)successHost.replaceChildren();
  play(record);
  window.setTimeout(()=>{
   record?.icon.stopAnimation();button.disabled=false;button.setAttribute('aria-busy','false');
   status.textContent='Proses contoh dikonfirmasi selesai secara lokal; bukan hasil layanan atau status wilayah.';
   const confirmation=successHost?mount(successHost,'CircleCheck'):null;play(confirmation);metrics.confirmations++;
  },800);
 }
 function decoratePrototype(){
  const bar=document.querySelector('.review-controls');
  if(!bar||bar.dataset.motionMounted)return;bar.dataset.motionMounted='true';
  const button=document.createElement('button');button.type='button';button.id='prototype-refresh';button.setAttribute('aria-busy','false');
  button.innerHTML='<span data-motion-host></span><span>Perbarui contoh</span>';
  const status=document.createElement('span');status.id='prototype-motion-status';status.className='motion-status';status.setAttribute('role','status');status.textContent='Demo lokal, tanpa layanan.';
  const success=document.createElement('span');success.className='motion-confirmation';success.setAttribute('aria-hidden','true');
  button._motionIcon=mount(button.querySelector('[data-motion-host]'),'RefreshCw');
  button.addEventListener('click',()=>refresh(button,status,success));bar.append(button,success,status);
 }
 function setupGallery(){
  const refreshButton=document.getElementById('demo-refresh');
  if(refreshButton){refreshButton._motionIcon=mount(refreshButton.querySelector('[data-motion-host]'),'RefreshCw');refreshButton.onclick=()=>refresh(refreshButton,document.getElementById('demo-motion-status'),document.getElementById('demo-success'));}
  const toggle=document.getElementById('demo-panel-toggle');
  if(toggle)toggle.onclick=()=>{const open=toggle.getAttribute('aria-expanded')!=='true';toggle.setAttribute('aria-expanded',String(open));document.getElementById('demo-panel').hidden=!open;toggle.querySelector('svg').style.transform=open?'rotate(180deg)':'rotate(0deg)';};
  const reduceButton=document.getElementById('reduce-motion');
  if(reduceButton)reduceButton.onclick=()=>{manualReduce=!manualReduce;document.documentElement.dataset.reducedMotion=String(manualReduce);reduceButton.setAttribute('aria-pressed',String(manualReduce));if(reduced())stopAll();document.getElementById('motion-preference-status').textContent=media.matches?'Gerak dikurangi oleh preferensi sistem.':manualReduce?'Gerak dikurangi pada preview ini.':'Gerak selektif diaktifkan setelah tindakan pengguna.';};
 }
 media.addEventListener('change',()=>{if(reduced())stopAll();});
 document.addEventListener('visibilitychange',()=>{if(document.hidden)stopAll();});
 setupGallery();decoratePrototype();
 if(document.getElementById('app'))new MutationObserver(()=>{
  for(const r of records)if(!r.host.isConnected){r.icon.destroy();records.delete(r);}
  decoratePrototype();
 }).observe(document.getElementById('app'),{childList:true,subtree:true});
})();
