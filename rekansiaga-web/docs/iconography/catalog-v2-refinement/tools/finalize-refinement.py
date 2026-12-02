"""Write review documents and catalogs only; application sources are read-only."""
from pathlib import Path
import json,csv,re,hashlib,gzip,xml.etree.ElementTree as ET

root=Path(__file__).resolve().parent.parent
v1=root.parent/'catalog-v1'
catalog=json.loads((root/'catalog.json').read_text(encoding='utf-8'))
previous=json.loads((v1/'catalog.json').read_text(encoding='utf-8'))
old={x['key']:x for x in previous['icons']+previous['hazards']}
assets={x['key']:x for x in catalog['icons']+catalog['hazards']}
rows=[]
def csv_write(name,items):
 with (root/name).open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(items[0]));w.writeheader();w.writerows(items)

areas={}
with (v1/'react-existing-to-final.csv').open(encoding='utf-8-sig',newline='') as f:
 for item in csv.DictReader(f):
  for key in item['catalog_target'].split(' | '):areas.setdefault(key,[]).append(item['path'])
for key,item in assets.items():
 custom=key.startswith('rs-')
 same=old.get(key,{}).get('svg')==item['svg']
 status='custom' if custom else 'replace' if key=='Sparkles' else 'retain'
 rows.append({'name':key,'meaning':item['meaning'],'area':'Kategori, kartu, marker, legenda, referensi Android' if custom else '; '.join(sorted(set(areas.get(key,[])))) or 'Komponen demonstrasi / padanan Android kelak','library':'RekanSiaga preview SVG' if custom else 'Lucide 1.61.0','previous_name':'catalog-v1/'+key if custom else key,'new_name':'TEXT_ONLY pada badge editorial' if key=='Sparkles' else key,'status':status,'refinement_action':'retain geometry' if same else 'refine geometry','reason':('Geometri kawah/erupsi sudah sesuai; tidak diubah demi kebaruan.' if custom and same else 'Kurangi detail; perjelas ciri kejadian; label tetap wajib.' if custom else 'Makna familiar dipertahankan; pemetaan kategori dipisahkan dari ikon umum.'),'asset':item['asset'],'react_rule':'Belum migrasi; named import/allowlist SVG setelah ACC; jangan mengubah service/query/enum','android_rule':'Referensi browser saja; kelak pakai SVG sama di repo utama setelah tahap React disetujui','license':item['license']})
csv_write('REVISED-CATALOG.csv',rows)
custom_rows=[]
for item in catalog['hazards']:
 if not item['key'].startswith('rs-'):continue
 custom_rows.append({'name':item['key'],'meaning':item['meaning'],'v1_sha256':old[item['key']]['sha256'],'v2_sha256':item['sha256'],'action':'retain' if old[item['key']]['sha256']==item['sha256'] else 'refine','grid':'24 x 24','stroke':'2; round cap/join; currentColor; no fill','source':item['source'],'legal_scope':'Internal v1 refinement; no legal novelty guarantee; MIT proposal pending owner, logo/photos excluded','svg':item['asset'],'sizes':'16/20/24/32; label required; 16 diagnostic only','usage':'Same SVG in category/marker/legend/mobile reference; never infer risk or severity'})
csv_write('CUSTOM-SVG-SPECIFICATION.csv',custom_rows)
# The previous occurrence mapping remains valid; refinement changes the SVG behind the same semantic key.
shutil_source=(v1/'react-existing-to-final.csv').read_bytes()
(root/'react-existing-to-final.csv').write_bytes(shutil_source)

structural=[]
for row in custom_rows:
 p=root/row['svg'];tree=ET.parse(p).getroot()
 tags=[node.tag.split('}')[-1] for node in tree.iter()]
 assert all(tag in ['svg','path','polyline','line','circle','rect','polygon'] for tag in tags)
 assert tree.attrib['viewBox']=='0 0 24 24' and tree.attrib['stroke-width']=='2'
 assert tree.attrib['fill']=='none' and tree.attrib['stroke']=='currentColor'
 assert not any(key.lower().startswith('on') or key.lower().endswith('href') for node in tree.iter() for key in node.attrib)
 body=re.sub(r'^<svg\b[^>]*>|</svg>$','',assets[row['name']]['svg'])
 matches=[item['key'] for item in catalog['icons'] if re.sub(r'^<svg\b[^>]*>|</svg>$','',item['svg'])==body]
 structural.append({'name':row['name'],'validXml':True,'allowedNodesOnly':True,'externalReferences':False,'grid24':True,'stroke2':True,'matchingWholeGeometryAmong72LucideReferences':matches,'fileSha256':hashlib.sha256(p.read_bytes()).hexdigest()})
(root/'svg-validation.json').write_text(json.dumps({'status':'PASS_STRUCTURAL_SVG','icons':structural,'originalityLimit':'Exact structural comparison of this reference set is not a legal originality, novelty, or trademark clearance.'},indent=2)+'\n',encoding='utf-8')

pairs=[
('20-public-home','Website Publik · beranda'),('21-public-monitoring','Website Publik · pemantauan'),('22-public-map','Website Publik · peta'),('23-public-report','Website Publik · laporan'),('24-public-notification','Website Publik · notifikasi/dialog'),('25-admin-dashboard','Admin · dashboard/statistik/monitoring'),('26-admin-table','Admin · tabel/filter/status'),('27-admin-review','Admin · formulir review'),('28-admin-dialog','Admin · dialog konfirmasi'),('29-android-home','Android · beranda'),('30-android-map','Android · peta'),('31-android-report','Android · laporan'),('32-public-report-mobile','Web mobile · laporan'),('33-admin-table-mobile','Admin mobile · tabel'),('34-public-map-dark','Web dark · peta'),('35-admin-table-dark','Admin dark · tabel'),('36-android-map-dark','Android dark · peta')]
cards=''.join(f'<article class="page-pair"><h2>{label}</h2><div class="compare"><a href="screenshots/{name}-before.png"><span>SEBELUM · PROTOTYPE GATE 6</span><img loading="lazy" src="screenshots/{name}-before.png" alt="{label}, sebelum"></a><a href="screenshots/{name}-after.png"><span>SESUDAH · ICONOGRAPHY V2</span><img loading="lazy" src="screenshots/{name}-after.png" alt="{label}, sesudah"></a></div><p>Fixture, judul, jumlah dan viewport sama. Perbedaan toolbar evaluasi ditandai; tidak ada data layanan.</p></article>' for name,label in pairs)
index=(root/'index.html').read_text(encoding='utf-8')
styles=re.search(r'<style>(.*?)</style>',index,re.S).group(1)
html=f'''<!doctype html><html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow"><link rel="icon" href="assets/logo-final.png"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'none'; base-uri 'none'; form-action 'none'"><title>Before / After Prototype · RekanSiaga</title><style>{styles}</style></head><body><main><section><a href="index.html">Kembali ke katalog v2</a><h1>Prototype sebelumnya.<br>Refinement dalam konteks yang sama.</h1><p>17 pasangan screenshot nyata dari browser. Bukan gambar AI atau aplikasi operasional. Klik gambar untuk PNG penuh.</p>{cards}</section><section><h2>Motion: tiga keadaan aktual</h2><div class="grid">{''.join(f'<article><h3>{label}</h3><a href="screenshots/{name}.png"><img style="width:100%" loading="lazy" src="screenshots/{name}.png" alt="{label}"></a></article>' for name,label in [('37-motion-running','Proses contoh berlangsung'),('38-motion-confirmed','Konfirmasi lokal setelah selesai'),('39-motion-reduced','Reduced motion: representasi statis')])}</div><p>Untuk melihat animasi hidup, buka <a href="index.html#motion">demo AnimateIcons</a>.</p></section></main></body></html>'''
(root/'prototype-gallery.html').write_text(html,encoding='utf-8')
if '17 pasangan screenshot prototype' not in index:
 index=index.replace('<section id="motion">','<p><a href="prototype-gallery.html">Buka 17 pasangan screenshot prototype sebelum–sesudah</a> · <a href="EVALUATION-WORKSHEET.md">Lembar evaluasi pemilik</a></p><section id="motion">',1)
(root/'index.html').write_text(index,encoding='utf-8')

bundle=(root/'vendor/animateicons/lucide.js').read_bytes()
(root/'MOTION-SPECIFICATION.md').write_text(f'''# Icon Motion Specification — RekanSiaga prototype v2

10 November 2026. **Preview terisolasi; bukan migrasi aplikasi.**

## Library dan kebutuhan

Implementasi preview benar-benar memakai **@animateicons/vanilla 0.2.0**, keluarga Lucide, dari bundle resmi yang disimpan lokal di `vendor/animateicons`. Tidak memakai CDN saat dijalankan. Paket AnimateIcons dan Motion sebelumnya tidak tersedia di node_modules aplikasi. Tidak menjalankan npm install atau mengubah manifest/lockfile aplikasi.

Hanya **RefreshCw** dan **CircleCheck** di-mount, dengan `isAnimated: false`: tidak ada animasi otomatis saat hover. Tombol memanggil API `startAnimation()`/`stopAnimation()` secara eksplisit. Chevron menggunakan transisi CSS pada ikon Lucide statis karena yang perlu dijelaskan adalah state expanded.

| Ikon | Trigger | Durasi preview | Reduced motion | Versi statis | Alasan |
|---|---|---|---|---|---|
| RefreshCw | Klik Perbarui contoh; busy=true sampai proses contoh selesai | Base 900 ms × multiplier 0.65 = 585 ms, satu putaran; dihentikan saat selesai. Proses demonstrasi total 800 ms | Tidak memainkan animasi; teks proses dan aria-busy tetap berubah | RefreshCw diam + teks status | Menjelaskan proses berlangsung, bukan menjanjikan data baru |
| CircleCheck | Hanya setelah timer proses demonstrasi mengonfirmasi selesai | Terpanjang sekitar 416 ms termasuk delay (0.19+0.45)×0.65; ring 390 ms | Centang statis dan teks konfirmasi tetap muncul | CircleCheck diam + konfirmasi lokal | Membedakan proses berjalan dari penyelesaian; bukan status wilayah aman |
| ChevronDown | Buka/tutup rincian nonkritis | 160 ms ease-out, rotasi 0↔180° | Transisi dihilangkan; state langsung berubah | Arah chevron sesuai expanded | Menjelaskan panel terbuka/tertutup |
| Siren, Bell peringatan, seluruh ikon bencana dan marker | Tidak dianimasikan | 0 ms | Tetap statis | Ikon + label | Menghindari darurat palsu dan gangguan perhatian |

## State dan aksesibilitas

Preferensi OS `prefers-reduced-motion: reduce` selalu dihormati. Tombol Kurangi gerak hanya menambah pengurangan; tidak bisa memaksa animasi ketika OS meminta reduce. Ketika preferensi berubah atau tab tersembunyi, animasi dihentikan. Tombol refresh mencegah aktivasi ganda selama busy; pesan memakai role=status. SVG pendamping teks aria-hidden dan tidak fokus sendiri.

Keberhasilan adalah **konfirmasi proses demonstrasi lokal**, bukan laporan terkirim, data cloud diperbarui, bantuan dikerahkan, atau wilayah aman. Tidak ada request API di fungsi motion. State retry/error tidak diberi centang sukses tanpa penyelesaian. Untuk aplikasi nanti, ganti pemicu konfirmasi timer dengan hasil operasi existing yang sungguh terkonfirmasi; ini bukan pekerjaan yang dilakukan sekarang.

## Biaya dan migrasi kelak

Bundle preview resmi memuat seluruh keluarga Lucide: **{len(bundle):,} byte mentah, {len(gzip.compress(bundle,mtime=0)):,} byte gzip** berdasarkan pengukuran berkas lokal. Hanya dua ikon yang digunakan, tetapi bundle tidak di-tree-shake. Ini kompromi eksplisit untuk preview vanilla offline, **bukan paket yang direkomendasikan disalin penuh ke aplikasi**.

Apabila kelak disetujui untuk React, evaluasi import spesifik `@animateicons/react/lucide`, dependency Motion yang sesuai, notice lisensi, ukuran bundle rilis, cleanup, state hasil operasi, dan reduced motion. Jangan memasang package saat ini atau menganggap penggunaan bundle preview sebagai persetujuan dependency aplikasi. Android baru mengikuti perilaku yang disetujui pada tahap integrasi, tanpa memaksakan runtime web ke Flutter.

Sumber primer: [AnimateIcons Vanilla README](https://github.com/Avijit07x/animateicons/blob/main/vanilla/README.md), [MIT upstream](https://github.com/Avijit07x/animateicons/blob/main/LICENSE), [third-party notices](https://github.com/Avijit07x/animateicons/blob/main/THIRD_PARTY_NOTICES.md), [W3C Animation from Interactions](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html). SC 2.3.3 tersebut Level AAA; preview ini tidak diklaim tersertifikasi WCAG hanya dari pengujian otomatis.

Rekaman sumber/versi/hash: `vendor/animateicons/provenance.json`. Tiga screenshot state nyata ada pada galeri prototype; interaksi hidup tersedia di index.html#motion dan tombol Perbarui contoh pada prototype-after.
''',encoding='utf-8')

(root/'EVALUATION-WORKSHEET.md').write_text('''# Lembar evaluasi pemilik — belum ada hasil pengguna

Tanggal / penguji: ____________________

Katalog v2 adalah bahan penilaian. Hasil QA otomatis tidak menggantikan penilaian Anda atau studi pengguna. Isi catatan di salinan dokumen atau gunakan Print dari browser; prototype tidak menyimpan jawaban atau mengirim data.

| Tugas | Jelas / perlu perbaikan / tidak jelas | Catatan |
|---|---|---|
| Bandingkan simbol generik, v1, dan v2 untuk gempa. Apakah retakan lebih mudah dibaca daripada bentuk petir sebelumnya? | | |
| Bedakan tsunami, banjir, dan galodo pada papan monokrom ukuran 20/24. | | |
| Bedakan material lereng longsor dari aliran galodo. | | |
| Periksa batas keterbacaan 16; jangan menilai dari ukuran besar saja. | | |
| Cocokkan marker dengan legenda pada peta publik dan referensi Android. | | |
| Periksa tabel/filter serta dialog verifikasi admin; apakah ikon membantu tanpa menambah keramaian? | | |
| Jalankan refresh contoh. Apakah busy dan konfirmasi terpisah dengan jelas? | | |
| Aktifkan reduced motion; apakah makna proses tetap jelas tanpa gerak? | | |
| Bandingkan terang/gelap dan mobile; adakah ikon terlalu kecil, padat, atau terasa dekoratif? | | |
| Pastikan logo final dan struktur halaman tetap sesuai baseline. | | |

Keputusan pemilik: ACC / revisi sebagian / revisi ulang: ____________________

Ikon dan halaman yang perlu direvisi: ____________________

Persetujuan desain tidak berarti migrasi React, integrasi Flutter, deployment, atau kesiapan produksi sudah selesai.
''',encoding='utf-8')

(root/'README.md').write_text('''# RekanSiaga — Iconography Prototype Refinement v2

Buka **index.html** dengan klik dua kali di Chrome/Edge. Tidak perlu npm, server, akun, atau internet. Galeri memiliki pencarian, tema, kontras, papan monokrom, motion selektif, dan tautan prototype sebelum/sesudah.

- **prototype-after/public.html**: publik, pemantauan, peta/legenda, laporan, notifikasi.
- **prototype-after/admin.html**: sidebar, ringkasan, tabel/filter, status, review/dialog.
- **prototype-after/android.html**: referensi mobile dalam browser, bukan Flutter/APK.
- **prototype-before/**: salinan pembanding dari Gate 6; baseline asli tetap utuh.
- **prototype-gallery.html**: 17 pasang screenshot nyata + tiga state motion.
- **pages/**: delapan pasang salinan preview layout React Gate 7, v1 → v2.
- **assets/custom/**: enam SVG reusable; lima disempurnakan, geometri gunung api dipertahankan.
- **REVISED-CATALOG.csv**, **CUSTOM-SVG-SPECIFICATION.csv**: pemetaan, makna, status, asal dan aturan lintas platform.
- **MOTION-SPECIFICATION.md**, **REFINEMENT-REPORT.md**, **EVALUATION-WORKSHEET.md**: motion, validasi, dan evaluasi pemilik.

Data selalu demonstrasi. Tidak ada API, Supabase, autentikasi, RBAC/RLS, database, pengiriman, geolokasi, pembayaran atau backend yang dijalankan oleh prototype. Logo final byte-identik. Tidak ada dependency aplikasi dipasang, source aplikasi/Flutter diubah, commit atau deployment.

Sumber terisolasi ada di **src/**; **tools/build-refinement.py** membangun artefak dari sumber Gate 6 dan katalog v1 yang telah diperiksa. **tools/finalize-refinement.py** menyusun dokumen/galeri. Tidak menganggap dist sebagai source aplikasi: pemilihan runtime Gate 6 yang tersedia dijelaskan di laporan.

Tahap tetap Final Iconography Catalog & Visual Preview. Menunggu ACC pemilik sebelum tahap berikutnya. P0 Flutter status Aman 68%/Risiko rendah/zona aman masih terbuka dan menghalangi penggunaan mobile publik.
''',encoding='utf-8')
print(json.dumps({'catalogRows':len(rows),'customRows':len(custom_rows),'svgStructuralChecks':'PASS','prototypePairs':len(pairs),'motionBundleBytes':len(bundle),'mainApplicationChanged':False}))
