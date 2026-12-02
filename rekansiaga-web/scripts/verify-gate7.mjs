import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import path from 'node:path'

const root=process.cwd(), output=path.join(root,'docs/qa/gate7-react')
const hash=file=>createHash('sha256').update(readFileSync(file)).digest('hex')
const master=path.resolve(root,'../Logo-RekanSiaga/Logo RekanSiaga.png')
assert.equal(hash(master),hash(path.join(root,'public/brand/logo-RekanSiaga.png')),'Master logo bytes must stay identical')
const protectedPaths=['src/features/auth','src/features/admin','src/features/content','src/features/reports','src/features/drafts','src/app/router','src/lib','src/types','supabase','lib','android','package.json','package-lock.json','vite.config.ts']
const changes=execFileSync('git',['-c',`safe.directory=${root.replaceAll('\\','/')}`,'diff','--name-only','HEAD','--',...protectedPaths],{encoding:'utf8'}).trim()
assert.equal(changes,'','Gate 7 must not change protected business/backend/mobile contracts')
const css=readFileSync('src/styles/tokens.css','utf8')
const base=css.match(/:root\{([\s\S]*?)\n\}/)[1]
const dark=css.match(/:root\[data-theme=dark\]\{([\s\S]*?)\n\}/)[1]
const values=body=>Object.fromEntries([...body.matchAll(/--([\w-]+)\s*:\s*(#[\da-f]{3,8})\s*;/gi)].map(x=>[x[1],x[2]]))
function luminance(hex){let h=hex.slice(1);if(h.length===3)h=[...h].map(x=>x+x).join('');const c=h.match(/../g).map(x=>parseInt(x,16)/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4);return c[0]*.2126+c[1]*.7152+c[2]*.0722}
const pairs=[['text','surface',4.5],['muted','surface',4.5],['on-primary','primary',4.5],['on-primary','primary-hover',4.5],['on-primary','primary-pressed',4.5],['on-selected','tint',4.5],['on-secondary','secondary',4.5],['on-accent','accent',4.5],['success','success-soft',4.5],['warning','warning-soft',4.5],['danger','danger-soft',4.5],['info','info-soft',4.5],['on-danger','danger-fill',4.5],['on-danger','danger-hover',4.5],['on-danger','danger-pressed',4.5],['border-control','surface',3],['border-control','surface-subtle',3],['focus-ring','surface',3]]
const contrast=[]
for(const mode of ['light','dark']){const colors=mode==='light'?values(base):{...values(base),...values(dark)};for(const [foreground,background,minimum]of pairs){const a=luminance(colors[foreground]),b=luminance(colors[background]),ratio=(Math.max(a,b)+.05)/(Math.min(a,b)+.05);assert.ok(ratio>=minimum,`${mode} ${foreground}/${background}: ${ratio}`);contrast.push({mode,foreground,background,minimum,ratio})}}
const report={status:'PASS_LOCAL',date:'2026-11-09',logoSha256:hash(master),masterByteIdentical:true,protectedPaths,protectedPathsUnchanged:true,contrast,limits:'Token contrast and source integrity only; not full WCAG, live backend, or Android runtime acceptance'}
mkdirSync(output,{recursive:true});writeFileSync(path.join(output,'integrity-and-contrast.json'),JSON.stringify(report,null,2))
console.log(`PASS: logo byte-identical; protected source unchanged; ${contrast.length} contrast pairs pass.`)
