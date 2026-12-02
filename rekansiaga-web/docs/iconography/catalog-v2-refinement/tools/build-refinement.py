"""Build an isolated v2 review from verified Gate 6 and catalog v1 sources.
No application, Flutter, Gate 6 baseline or catalog v1 file is written.
"""
from pathlib import Path
import json,re,shutil,subprocess,hashlib,csv

root=Path(__file__).resolve().parent.parent
repo=root.parents[2]
workspace=repo.parent
v1=root.parent/'catalog-v1'
gate6=workspace/'brand-exploration/gate-6-prototype'
for name in ['assets/custom','assets/lucide','assets/reference','licenses','screenshots','pages','prototype-before','prototype-after','src']:(root/name).mkdir(parents=True,exist_ok=True)
previous=json.loads((v1/'catalog.json').read_text(encoding='utf-8'))
custom={
 'earthquake':'<path d="m3 10 9-7 9 7"/><path d="M5 10v10h5m4 0h5V10"/><path d="m12 9-1 4 2 2-2 3 1 3"/>',
 'tsunami':'<path d="M3 19h18"/><path d="M3 15c4 0 5-2 7-6 1-2 3-3 5-2 2 1 4 0 4-2 0-2-2-3-4-3-6 0-10 5-10 10"/>',
 'flood':'<path d="m4 9 8-6 8 6"/><path d="M6 8v6m12-6v6"/><path d="M3 16q3-2 6 0t6 0 6 0"/><path d="M3 21q3-2 6 0t6 0 6 0"/>',
 'debris-flow':'<path d="M3 4c4 0 4 4 8 4s4 4 10 4"/><path d="m11 10 3 1-1 4-4-1Z"/><path d="M3 12c4 0 4 4 8 4s4 4 10 4"/>',
 'landslide':'<path d="M3 4h6l4 7-3 10H3Z"/><path d="m16 6 4 1-1 4-4-1Z"/><path d="m17 16 4 1-1 4-4-1Z"/>',
 'volcano':'<path d="m2 21 7-12 3 3 3-3 7 12Z"/><path d="M12 6V2"/><path d="m7 5-2-2m12 2 2-2"/>'
}
svg=lambda body:f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">{body}</svg>'
generator=(v1/'tools/build-catalog.mjs').read_text(encoding='utf-8')
a=generator.index('const custom = {');b=generator.index('\nconst customSvg',a)
generator=generator[:a]+'const custom = '+json.dumps(custom,ensure_ascii=False,indent=2)+'\n'+generator[b:]
generator=generator.replace("const root = path.resolve", "const previousCatalog = JSON.parse(fs.readFileSync(new URL('../../catalog-v1/catalog.json', import.meta.url), 'utf8'))\nconst root = path.resolve",1)
# src is the isolated generator source; the original generator remains untouched.
generator=generator.replace("date:'2026-11-09'","date:'2026-11-10'").replace("version:'1.0-review'","version:'2.0-refinement-review'")
generator=generator.replace('FINAL CATALOG PROPOSAL - PENDING OWNER APPROVAL; NOT APP MIGRATION','REFINEMENT PROTOTYPE ONLY - PENDING OWNER APPROVAL')
generator=generator.replace('Original vector geometry for RekanSiaga catalog v1; composed programmatically for this review, no third-party path copied','Internal catalog v1 geometry refined for v2; independently assembled primitives; legal novelty not asserted')
generator=generator.replace('Arus berarah membawa material batu; bukan otomatis lahar.','Aliran menurun membawa material batu; bukan otomatis lahar.')
generator=generator.replace('Panah arus + material batu + aliran; tidak memasukkan simbol gunung.','Dua tepi aliran menurun dan satu batu; tidak memasukkan simbol gunung atau panah dekoratif.')
generator=generator.replace('Katalog Iconography v1','Iconography Refinement v2').replace('Iconography Catalog · v1.0 review','Iconography Refinement · v2 review').replace('Katalog v1.0 untuk evaluasi','Refinement v2 untuk evaluasi')
generator=generator.replace('CATALOG-AND-IMPLEMENTATION-PLAN.md','REFINEMENT-REPORT.md')
generator=generator.replace('script-src \'unsafe-inline\'','script-src \'self\' \'unsafe-inline\'')
# Three columns show the generic baseline, the actual v1 shape, and the v2 shape at equal size.
start=generator.index('const hazardCard=');end=generator.index('\nconst navs=',start)
generator=generator[:start]+'''const hazardCard=x=>{const prior=previousCatalog.hazards.find(y=>y.key===x.key);const generic=x.key==='rs-earthquake'||x.key==='rs-volcano'?'Mountain':x.key==='rs-landslide'?'Wind':x.key==='rs-flood'||x.key==='rs-tsunami'?'Waves':x.key==='rs-debris-flow'?'TriangleAlert':x.key;return `<article class="hazard-card"><div class="eyebrow">${x.key==='rs-volcano'?'RETAIN CUSTOM':x.key.startsWith('rs-')?'REFINE CUSTOM':'RETAIN / CONTEXT'}</div><h3>${esc(x.label)}</h3><div class="compare three"><div><small>GENERIK AWAL</small><div class="old-icon">${['Tornado','CloudLightning'].includes(x.key)?'&mdash;':svg(lucideSvg(generic),40)}</div><p>${esc(x.existing)}</p></div><div><small>KATALOG V1</small>${svg(prior.svg,40)}<p>Bentuk sebelumnya</p></div><div class="recommended" style="color:var(${x.token})"><small>REFINEMENT V2</small>${svg(x.svg,40)}<p>${esc(x.key)}</p></div></div><p>${esc(x.meaning)}</p><div class="sizes">${[16,20,24,32].map(n=>`<span>${svg(x.svg,n)}<small>${n}</small></span>`).join('')}</div><footer>${esc(x.source)}<br><a href="${x.asset}">SVG</a> · <code>${esc(x.token)}</code></footer></article>`};
'''+generator[end:]
# Do not present unsupported catalog extensions as new operational categories.
generator=generator.replace("{key:'CloudLightning',label:'Cuaca ekstrem',existing:'Belum ada pemetaan khusus',status:'Ekstensi katalog',token:'--map-other',meaning:'Cuaca ekstrem sesuai label sumber; tidak menambah fitur backend.'},",'')
generator=generator.replace('11 kategori & lokasi','10 kategori & lokasi').replace('11 pasangan','10 pasangan')
generator=generator.replace('Seluruh aset dan preview','Seluruh aset dan preview')
generator=generator.replace('Enam SVG khusus untuk membedakan','Refinement enam SVG khusus untuk membedakan')
generator=generator.replace('Geometri SVG yang sama','Geometri SVG yang sama')
generator=generator.replace('tanpa menyalin path OCHA/Material.','ditinjau terhadap bentuk umum Lucide/Material/OCHA; tidak diklaim unik secara hukum.')
generator=generator.replace('Geometri original','Geometri proyek').replace('Original RekanSiaga catalog v1 geometry','RekanSiaga catalog v2 geometry derived from internal v1; no legal novelty claim')
generator=generator.replace('geometri original untuk katalog','geometri proyek untuk katalog').replace('six original assets','six project SVG assets')
generator=generator.replace('Geometry composed programmatically for RekanSiaga catalog v1; no third-party SVG path copied.','Geometry refined from internal catalog v1 after structural comparison with installed Lucide; legal novelty is not asserted. No external SVG artwork was imported.')
generator=generator.replace('</head><body><header>','<link rel="stylesheet" href="src/iconography-refinement.css"></head><body><header>')
generator=generator.replace('<a href="#hazards">Bencana</a>','<a href="#prototypes">Prototype</a><a href="#hazards">Bencana</a><a href="#motion">Motion</a>')
generator=generator.replace('</script></body></html>','</script><script src="vendor/animateicons/lucide.js"></script><script src="src/motion-preview.js"></script></body></html>')
(root/'src/build-catalog.mjs').write_text(generator,encoding='utf-8')
subprocess.run(['node',str(root/'src/build-catalog.mjs')],cwd=repo,check=True)
catalog=json.loads((root/'catalog.json').read_text(encoding='utf-8'))
current={x['key']:x for x in catalog['hazards']}
prior={x['key']:x for x in previous['hazards']}
for item in catalog['hazards']:
 if item['key'].startswith('rs-'):
  item['noveltyClaim']='No legal originality/uniqueness guarantee; geometry derived from internal v1 and structural review against common icon conventions.'
  item['previousSvg']=prior[item['key']]['svg']
(root/'catalog.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

# Verified source selection: shell generator, asset generator, and the only available authored runtime/styles.
legacy=(gate6/'dist/prototype.js').read_text(encoding='utf-8-sig')
style=(gate6/'dist/styles.css').read_text(encoding='utf-8-sig')
(root/'src/gate6-runtime-baseline.js').write_text(legacy,encoding='utf-8')
(root/'src/gate6-styles-baseline.css').write_text(style,encoding='utf-8')
for folder in ['prototype-before','prototype-after']:
 (root/folder/'styles.css').write_text(style.replace("url('assets/", "url('../assets/"),encoding='utf-8')
 runtime=legacy.replace('assets/logo-final.png','../assets/logo-final.png')
 if folder.endswith('after'):
  runtime=runtime.replace("category:'Banjir',icon:'Waves'","category:'Banjir',icon:'rs-flood'").replace("category:'Gempa bumi',icon:'Mountain'","category:'Gempa bumi',icon:'rs-earthquake'").replace("category:'Tanah longsor',icon:'Wind'","category:'Tanah longsor',icon:'rs-landslide'")
  # Only the category legend, not every Mountain/Wind/Waves UI occurrence.
  a=runtime.index('function mapPage()');b=runtime.index('\nfunction ',a+1)
  chunk=runtime[a:b].replace("icon('Waves')","icon('rs-flood')").replace("icon('Mountain')","icon('rs-earthquake')").replace("icon('Wind')","icon('rs-landslide')")
  runtime=runtime[:a]+chunk+runtime[b:]
  runtime=runtime.replace('GATE 6 · PROTOTYPE','ICONOGRAPHY v2 · PROTOTYPE')
  a=runtime.index('function publicHeader()');b=runtime.index('\nfunction ',a+1)
  runtime=runtime[:a]+runtime[a:b].replace("icon('Phone')","icon('Siren')")+runtime[b:]
  runtime=runtime.replace("link('darurat','Pusat darurat','secondary','Phone')", "link('darurat','Pusat darurat','secondary','Siren')")
  runtime=runtime.replace("${icon(i)}<div>${title?", "${icon(i==='Info'&&tone==='warning'?'TriangleAlert':i==='Info'&&tone==='danger'?'CircleAlert':i)}<div>${title?")
  a=runtime.index('function adminDashboard()');b=runtime.index('\nfunction ',a+1)
  chunk=runtime[a:b].replace("${icon('FileText')}","${icon(t==='Artikel terbit'?'Newspaper':t==='Panduan terbit'?'BookOpen':'TriangleAlert')}")
  chunk=chunk.replace("'Status layanan produksi tidak disimpulkan dari preview','ShieldCheck'", "'Status layanan produksi tidak disimpulkan dari preview','TriangleAlert'")
  runtime=runtime[:a]+chunk+runtime[b:]
  runtime=runtime.replace("['dashboard','Dashboard','Activity']","['dashboard','Dashboard','LayoutDashboard']").replace("['kejadian','Kejadian bencana','Waves']","['kejadian','Kejadian bencana','TriangleAlert']").replace("['sos','Pusat SOS','ShieldAlert']","['sos','Pusat SOS','Siren']").replace("['audit','Audit tindakan','History']","['audit','Audit tindakan','ShieldCheck']")
  runtime=runtime.replace("['laporan','Lapor','FileText']","['laporan','Lapor','FilePenLine']").replace("['donasi','Donasi','HandHeart']","['donasi','Donasi','HeartHandshake']")
 (root/folder/'prototype.js').write_text(runtime,encoding='utf-8')
 symbols=(gate6/'dist/icons.js').read_text(encoding='utf-8-sig')
 if folder.endswith('after'):
  symbol_text=json.loads(symbols.removeprefix('window.REKAN_ICON_SYMBOLS=').strip().removesuffix(';'))
  for item in [*catalog['icons'],*catalog['hazards']]:
   body=re.sub(r'^<svg\b[^>]*>|</svg>$','',item['svg'])
   new=f'<symbol id="{item["key"]}" viewBox="0 0 24 24">{body}</symbol>'
   pattern=r'<symbol\s+id="'+re.escape(item['key'])+r'"[^>]*>.*?</symbol>'
   symbol_text=re.sub(pattern,lambda m:new,symbol_text,flags=re.S) if re.search(pattern,symbol_text) else symbol_text+new
  symbols='window.REKAN_ICON_SYMBOLS='+json.dumps(symbol_text)+';\n'
 (root/folder/'icons.js').write_text(symbols,encoding='utf-8')
 for filename,page,label in [('index.html','hub','Galeri prototype'),('public.html','public','Website Publik'),('admin.html','admin','Dashboard Admin'),('android.html','android','Referensi Android'),('components.html','components','Komponen')]:
  extra='<link rel="stylesheet" href="../src/iconography-refinement.css"><script src="../vendor/animateicons/lucide.js" defer></script><script src="../src/motion-preview.js" defer></script>' if folder.endswith('after') else ''
  html=f'''<!doctype html><html lang="id" data-theme="light"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow"><link rel="icon" href="../assets/logo-final.png"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'"><title>{label} · Iconography review</title><link rel="stylesheet" href="styles.css"><script src="icons.js" defer></script><script src="prototype.js" defer></script>{extra}</head><body data-page="{page}"><a class="skip" href="#main">Lewati ke konten utama</a><div id="app"></div><noscript>Aktifkan JavaScript untuk prototype lokal. Tidak terhubung layanan.</noscript></body></html>'''
  (root/folder/filename).write_text(html,encoding='utf-8')

# Fair Gate 7 comparisons: use the actual rendered v1 AFTER page as the common context.
for source in (v1/'pages').glob('*-after.html'):
 before=source.read_text(encoding='utf-8')
 name=source.name.removesuffix('-after.html')
 (root/'pages'/f'{name}-before.html').write_text(before,encoding='utf-8')
 after=before
 for key,item in current.items():
  if not key.startswith('rs-'):continue
  body=re.sub(r'^<svg\b[^>]*>|</svg>$','',item['svg'])
  pattern=r'(<svg\b(?=[^>]*data-catalog-key="'+re.escape(key)+r'")[^>]*>).*?</svg>'
  after=re.sub(pattern,lambda m:m.group(1)+body+'</svg>',after,flags=re.S)
  after=after.replace(prior[key]['sha256'],item['sha256'])
 after=after.replace('</head>','<style>.guide-category>span,.rs-map-marker{box-shadow:none!important}</style></head>')
 (root/'pages'/f'{name}-after.html').write_text(after,encoding='utf-8')

index=(root/'index.html').read_text(encoding='utf-8')
links=''.join(f'<article><h3>{label}</h3><p>{description}</p><a href="prototype-before/{file}#{route}">Sebelum</a><a href="prototype-after/{file}#{route}">Refinement v2</a></article>' for label,description,file,route in [
 ('Website Publik','Header, ringkasan, kartu kejadian, marker/legenda, laporan dan notifikasi.','public.html','beranda'),
 ('Dashboard Admin','Sidebar, statistik contoh, tabel/filter, status, review dan dialog.','admin.html','dashboard'),
 ('Referensi Android','Bentuk sama pada komponen mobile; prototype browser, bukan Flutter/APK.','android.html','peta')])
prototypes=f'<section id="prototypes"><div class="eyebrow">PROTOTYPE INTERAKTIF TERISOLASI</div><h2>Layout tetap. Ikon dan feedback lebih terarah.</h2><p>Salinan Gate 6 dari sumber yang diperiksa, dengan konteks data dan navigasi sama. Halaman React Gate 7 tersedia pada bagian Preview React. Tidak ada layanan nyata.</p><div class="prototype-links">{links}</div></section>'
motion='''<section id="motion"><div class="eyebrow">ANIMATEICONS · SELECTIVE MOTION</div><h2>Gerak hanya ketika proses membutuhkan penjelasan.</h2><p>Bundle lokal AnimateIcons vanilla 0.2.0 dipakai untuk RefreshCw dan CircleCheck. Tidak ada animasi hover otomatis, kedipan darurat, atau marker yang terus bergerak. Ini proses demonstrasi lokal, bukan respons API.</p><div class="motion-panel"><button id="demo-refresh" type="button" aria-busy="false"><span data-motion-host></span>Perbarui contoh</button><span id="demo-success" style="color:var(--success)" aria-hidden="true"></span><button id="demo-panel-toggle" type="button" aria-controls="demo-panel" aria-expanded="false"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>Buka rincian contoh</button><button id="reduce-motion" type="button" aria-pressed="false">Kurangi gerak</button></div><p id="demo-motion-status" role="status">Belum ada proses demonstrasi.</p><p id="motion-preference-status">Preferensi reduced motion sistem tetap dihormati.</p><div id="demo-panel" hidden>Panel contoh dengan transisi chevron 160 ms. Informasi tetap tersedia ketika animasi dinonaktifkan.</div><p><a href="MOTION-SPECIFICATION.md">Spesifikasi trigger, durasi dan fallback statis</a></p></section>'''
mono='<section id="monochrome"><div class="eyebrow">MONOKROM · 16 / 20 / 24 / 32</div><h2>Makna dibedakan melalui bentuk.</h2><p>Semua simbol memakai tinta yang sama. Label tetap wajib; ukuran 16 adalah pemeriksaan batas, bukan ukuran minimum kontrol.</p><div class="monochrome">'+''.join('<article><h3>'+item['label']+'</h3><div class="sizes">'+''.join('<span>'+item['svg'].replace('width="24"',f'width="{size}"').replace('height="24"',f'height="{size}"')+f'<small>{size}</small></span>' for size in [16,20,24,32])+'</div></article>' for item in catalog['hazards'] if item['key'].startswith('rs-'))+'</div></section>'
index=index.replace('<section id="hazards">',prototypes+motion+mono+'<section id="hazards">',1)
index=index.replace('SEBELUM · SOURCE EXISTING','SEBELUM · KATALOG V1').replace('SESUDAH · PREVIEW DOM SAJA','SESUDAH · REFINEMENT V2')
index=index.replace('Versi sesudah hanya mengubah DOM ikon untuk dokumentasi.','Versi sebelum adalah halaman preview katalog v1; sesudah menyempurnakan SVG pada salinan HTML terisolasi.')
index=index.replace('Layout dirender dari source React existing.','Layout ini berasal dari render React Gate 7 yang disimpan pada katalog v1.')
index=index.replace('dirancang secara manual','disusun dengan geometri terukur')
index=index.replace('Tsunami, galodo, puting beliung, dan cuaca ekstrem memakai map-other;', 'Tsunami, galodo, dan puting beliung memakai map-other; CloudLightning hanya referensi UI umum, bukan kategori operasional baru;')
index=index.replace('<div class="monochrome">','<div class="monochrome" aria-label="Pemeriksaan bentuk tanpa warna">')
index=re.sub(r'(<div class="monochrome".*?)(</section>)',lambda match:match.group(1).replace('<svg ','<svg aria-hidden="true" focusable="false" ')+match.group(2),index,flags=re.S)
(root/'index.html').write_text(index,encoding='utf-8')
print(json.dumps({'build':'PASS_STATIC_PREVIEW','custom':6,'retainedCustom':1,'refinedCustom':5,'interactivePrototypePages':10,'gate7SnapshotPages':16,'appChanged':False,'dependencyInstall':False}))
