from pathlib import Path
import json, hashlib, subprocess
root=Path(__file__).resolve().parent
report=json.loads((root/'evaluation/browser-report.json').read_text(encoding='utf-8'))
assert report['result']=='PASS', 'Do not publish passing conclusions before browser checks pass'
workspace=root.parent.parent
repos=[]
for name in ['rekansiaga-web','rekansiaga-mobile-shared']:
    repo=workspace/name
    command=['git','-c',f'safe.directory={repo.as_posix()}','-C',str(repo)]
    status=subprocess.check_output(command+['status','--porcelain'],text=True)
    head=subprocess.check_output(command+['rev-parse','HEAD'],text=True).strip()
    assert status=='',f'Unexpected application changes: {name}'
    repos.append({'repository':name,'head':head,'statusPorcelain':status,'clean':True})
(root/'evaluation/source-integrity.json').write_text(json.dumps({'repositories':repos,'prototypeOutsideRepositories':True,'backendRequestsPerformed':False},indent=2),encoding='utf-8')
master=workspace/'Logo-RekanSiaga/Logo RekanSiaga.png'
copy=root/'dist/assets/logo-final.png'
digest=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert digest(master)==digest(copy)
text_ratios=[p['ratio'] for p in report['contrast'] if p['minimum']==4.5]
control_ratios=[p['ratio'] for p in report['contrast'] if p['minimum']==3]
checks=len(report['checks'])
screens=len(report['screenshots'])
content=f'''# Gate 6 — Prototype & Evaluation

Tanggal: 8 November 2026. Status: **artefak selesai dibuat dan siap ditinjau pemilik**. Gate 6 belum dianggap ACC. Gate 7 belum diberikan.

## Hasil yang tersedia

- Lima entry HTML: galeri, Website Publik, Dashboard Admin, Android, komponen.
- {screens} screenshot browser aktual, termasuk desktop, mobile, dark, peta, detail, error form, dialog, akses ditolak, offline, dan pembesaran teks.
- Inter lokal, ikon Lucide existing, serta salinan master logo yang byte-identik.
- Seluruh tujuh menu publik, tiga belas menu admin, dan lima tab utama Android dipertahankan dalam pemetaan navigasi.
- Detail fitur dan tingkat cakupan terdapat pada [FEATURE-TRACEABILITY.md](FEATURE-TRACEABILITY.md).

Preview Android memakai HTML sebagai media review visual. Tidak ada APK, Flutter runtime, atau implementasi aplikasi yang dibuat. Prototype memuat alur representatif; shell modul bukan klaim seluruh CRUD telah selesai dirancang.

## Bukti pemeriksaan aktual

Sumber hasil: [browser-report.json](browser-report.json). Pemeriksaan dilakukan dengan Chrome headless di Windows, menggunakan server loopback sementara dan pembukaan file HTML langsung. Server dan browser QA ditutup setelah pengujian.

| Pemeriksaan | Hasil aktual | Batas makna |
|---|---|---|
| Pemeriksaan browser terprogram | {checks}/{checks} lulus | Hitungan mencakup assertion per layar/viewport, aset, target dan pasangan warna; bukan jumlah skenario pengguna |
| Responsif | 12 kombinasi layar/rute × lebar 320, 390, 768, 1440 CSS px, tanpa overflow halaman | Tabel tetap memiliki scroll lokal; tidak membuktikan seluruh perangkat/isi dinamis |
| Font dan gambar | Inter lokal termuat; gambar pada matriks layar berhasil didekode | Tidak menggantikan pengukuran performa jaringan produksi |
| Pembukaan lokal | File HTML langsung berhasil memuat layout, Inter dan logo | Berlaku pada browser yang diuji |
| Filter publik | Kategori, hasil kosong karena pencarian, dan reset berfungsi | Fixture lokal; bukan validasi query API |
| Peta | Marker dan daftar pendamping membuka pilihan terkait | Skema bukan basemap/geografi aktual |
| Form | Enam error awal terdeteksi; summary mendapat fokus; draf valid membuka dialog tanpa pengiriman | Pemeriksaan representatif, bukan pengganti Zod/gateway/CAPTCHA produksi |
| Dialog | Fokus awal pada judul; Tab tetap di modal; Escape menutup dan fokus kembali | Diperiksa pada dialog draf representatif; pembaca layar belum diuji |
| Admin | Pencarian kode, konfirmasi contoh tanpa mutasi, akses ditolak dan sesi berakhir | Tidak ada sesi atau pemeriksaan RBAC/RLS nyata |
| State data | Loading, error, empty dan offline dapat diperagakan | Tidak membuktikan cache/offline API existing |
| Aksesibilitas browser | Main landmark dan textbox berlabel muncul pada accessibility tree | Bukan hasil uji NVDA/TalkBack |
| Target Android contoh | Tombol, label checkbox dan tab yang diperiksa minimum 48 × 48 CSS px dalam model browser | CSS px tidak membuktikan ukuran dp pada Flutter runtime |
| Reduced motion | Transisi tombol dihilangkan ketika preferensi reduce disimulasikan | Cakupan motion prototype sederhana |
| Pembesaran teks | Root font 200% pada form publik 390 px tidak menyebabkan overflow halaman | Uji tambahan, bukan pengganti semua browser zoom/Android TextScaler |
| Jaringan | 0 HTTP request eksternal dari preview; 0 aset lokal gagal | Unduhan font saat persiapan terpisah, bukan koneksi runtime |
| Runtime | 0 exception/console error yang direkam alat QA | Tidak membuktikan bebas semua masalah |

## Warna dan kontras

Sebanyak {len(report['contrast'])} pasangan warna utama dihitung ulang dari token yang benar-benar dirender, untuk light dan dark mode. Rasio teks terendah pada pasangan yang diperiksa **{min(text_ratios):.2f}:1**; kontrol/fokus terendah **{min(control_ratios):.2f}:1**. Nilai lengkap ada pada laporan JSON. Target pemeriksaan masing-masing 4.5:1 dan 3:1.

Pemeriksaan pasangan token tidak mencakup semua kemungkinan overlay, basemap, foto, warna pada master logo, atau state produksi. Logo tidak diubah untuk menyesuaikan kontras UI. Tidak ada klaim kelulusan WCAG 2.2 AA seluruh aplikasi.

## Evaluasi visual terhadap identitas

1. **Website publik:** headline, navigasi, dan tindakan utama memakai teal Gate 3; informasi kejadian mempertahankan sumber, waktu, dan label yang dapat dibaca tanpa warna.
2. **Admin:** warna dan font sama; susunan memakai sidebar, tabel, filter, serta panel detail yang mengikuti konteks kerja. Tidak menambahkan grafik atau statistik operasional yang tidak ada.
3. **Android:** lima tab existing tetap terlihat; konten dapat digulir di dalam bingkai dengan navigasi di bagian bawah. Akses ke pemantauan, panduan, darurat, laporan saya, dan staf tetap tersedia dari Beranda.
4. **Logo:** bentuk, warna, efek, komposisi, dan proporsi master dipertahankan. Hash SHA-256 master dan salinan sama: `{digest(master)}`.
5. **Ukuran logo:** header desktop memakai area 84×56 CSS px; Android umumnya 72×48; header web sempit 60×40. Ini ukuran penempatan prototype, belum batas minimum identitas yang disahkan. Sampel 48×32, 84×56, 144×96 dan 240×160 ada di halaman komponen.
6. **Keterbatasan ukuran kecil:** detail serta glow master berpotensi berkurang pada ukuran kecil; penilaian pengenalan simbol oleh pengguna belum dilakukan. Tidak menyederhanakan atau mengganti logo secara otomatis.

Penilaian visual di atas merupakan inspeksi rancangan, bukan hasil penelitian preferensi pengguna.

## Ketepatan status dan konten

- Perkembangan kejadian, verifikasi informasi, tingkat peringatan, dan kondisi pembaruan dipisahkan pada detail.
- Penerimaan sistem tidak menyatakan verifikasi, pengerahan bantuan, atau keberhasilan penanganan.
- Error/empty/offline tidak menghasilkan status “Aman”, angka risiko, atau nol kejadian tanpa bukti.
- Waktu sumber dipisahkan dari waktu terakhir dimuat.
- Seluruh kejadian/wilayah/waktu/jumlah ditandai contoh. Tidak ada sumber resmi yang dipalsukan.
- Tidak ada nomor darurat, rute terverifikasi rekaan, pembayaran, push, atau klaim backend berhasil.
- Pelacakan hanya memakai nilai demo yang sengaja tidak valid. Tidak meminta kode/token/kredensial nyata.

## Hal yang masih memerlukan evaluasi

| Area | Status | Tindak lanjut |
|---|---|---|
| Kesesuaian visual dan logo | Menunggu review pemilik | Tinjau tiga platform, light/dark, dan sampel logo |
| Usability masyarakat/staf | Belum dilakukan | Gunakan [USABILITY-PROTOCOL.md](USABILITY-PROTOCOL.md); jangan mengisi hasil sebelum sesi |
| NVDA/TalkBack | Belum dilakukan | Uji urutan baca, dialog, error, filter, serta pengumuman dinamis |
| Android nyata | Belum dilakukan | Uji Flutter runtime, ukuran dp, TextScaler, IME, safe area, back, dan izin |
| Kontrak/integrasi/security | Tidak diuji oleh prototype | Pertahankan dan verifikasi auth, RBAC/RLS, API, approval flag, RPC, CAPTCHA saat migrasi |
| Kinerja logo master | Belum diukur pada jaringan | Master sekitar 22 MiB; strategi delivery/aset produksi perlu ditinjau tanpa mengubah master |
| Seluruh modul CRUD | Shell cakupan tersedia | Rinci layar per modul saat persiapan migrasi; tidak menganggapnya sudah lengkap |
| Favicon/adaptive icon | Belum dibuat/disetujui | Jangan menurunkan atau mengganti identitas otomatis |

## Kesiapan handoff

Artefak dapat ditinjau sekarang. Hasil di atas mendukung review visual dan perilaku dasar prototype. Persetujuan Gate 6 tetap keputusan pemilik setelah melihat rancangan. Implementasi baru boleh dimulai setelah Gate 7 disetujui secara terpisah; [GATE-7-HANDOFF.md](GATE-7-HANDOFF.md) mencatat batas dan urutan migrasinya.

## Referensi primer

Diakses 8 November 2026. Referensi membimbing rancangan; tidak menjadi bukti bahwa aplikasi telah patuh.

- Dialog: fokus di modal, Escape, serta fokus kembali mengikuti [WAI-ARIA APG](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/).
- Reflow web mempertimbangkan lebar ekuivalen 320 CSS px dan pengecualian konten dua dimensi seperti tabel/peta: [WCAG 1.4.10](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html).
- Pesan status perlu tersedia bagi teknologi bantu tanpa mengambil fokus: [WCAG 4.1.3](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html).
- Target Android minimum 48 dp menjadi sasaran rancangan, untuk diverifikasi pada runtime: [Android accessibility](https://developer.android.com/guide/topics/ui/accessibility/apps).
- Font Inter v4.1 beserta OFL berasal dari [repositori resmi Inter](https://github.com/rsms/inter/tree/v4.1). Lisensi disertakan dalam assets.
'''
(root/'evaluation/EVALUATION.md').write_text(content,encoding='utf-8')
labels={'00-gallery.png':'Galeri prototype','01-public-desktop.png':'Website Publik — desktop','02-admin-desktop.png':'Dashboard Admin — desktop','03-android-home.png':'Android — Beranda','04-public-dark.png':'Website Publik — dark','05-android-dark.png':'Android — dark','06-public-monitoring.png':'Pemantauan & filter','07-public-event-detail.png':'Detail kejadian','08-public-map.png':'Skema peta & daftar','09-public-form-errors.png':'Form laporan — error','10-public-draft-dialog.png':'Dialog pemeriksaan draf','11-admin-reports.png':'Admin — tabel laporan','12-admin-detail.png':'Admin — detail laporan','13-admin-confirmation.png':'Admin — konfirmasi contoh','14-admin-access-denied.png':'Admin — akses ditolak','15-public-mobile-error.png':'Web mobile — error data','16-public-mobile-offline.png':'Web mobile — offline','17-android-report.png':'Android — form laporan','18-android-map.png':'Android — peta','19-components-and-logo.png':'Komponen & ukuran logo','20-public-mobile.png':'Website Publik — mobile','21-admin-mobile.png':'Admin — mobile','22-admin-dark.png':'Admin — dark','23-text-scale-200.png':'Pembesaran teks 200%'}
cards=''.join(f'<a class="card hub-card" href="{name}"><div class="thumb"><img src="{name}" alt="{labels[name]}" loading="lazy" style="object-fit:contain"></div><div class="body"><h2 style="font-size:1.125rem">{labels[name]}</h2><p class="small muted">{name}</p><span class="text-link">Buka gambar penuh →</span></div></a>' for name in sorted(report['screenshots']))
(root/'screenshots/index.html').write_text(f'''<!doctype html><html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="icon" href="data:,"><link rel="stylesheet" href="../dist/styles.css"><title>24 Visual — RekanSiaga Gate 6</title></head><body><main class="container page"><a class="text-link" href="../dist/index.html">← Galeri prototype interaktif</a><div class="page-heading"><h1>24 visual untuk ditinjau</h1><p class="muted">Screenshot browser aktual dari prototype lokal. Klik gambar untuk ukuran penuh. Seluruh data berlabel contoh.</p></div><section class="hub-grid">{cards}</section></main></body></html>''',encoding='utf-8')
summary=f'''<!doctype html><html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="icon" href="data:,"><link rel="stylesheet" href="../dist/styles.css"><title>Evaluasi — RekanSiaga Gate 6</title></head><body><main class="container page"><a class="text-link" href="../dist/index.html">← Galeri prototype</a><div class="page-heading"><p class="eyebrow">Gate 6 · Prototype & Evaluation</p><h1>Siap ditinjau, belum implementasi.</h1><p class="muted">8 November 2026 · Data contoh · Rancangan Android dalam browser, bukan APK.</p></div><section class="stat-grid"><div class="card"><h2>Pemeriksaan browser</h2><p class="metric">{checks}/{checks}</p><p class="muted">Lulus pada cakupan yang dicatat.</p></div><div class="card"><h2>Screenshot aktual</h2><p class="metric">{screens}</p><a class="text-link" href="../screenshots/index.html">Buka seluruh visual →</a></div><div class="card"><h2>Logo master</h2><p style="font-size:1.5rem;font-weight:600">Identik</p><p class="muted">Hash master dan salinan sama.</p></div></section><section class="card stack"><h2>Hasil yang telah diperiksa</h2><ul><li>12 kombinasi layar/rute pada 320, 390, 768, 1440 CSS px tanpa overflow halaman.</li><li>Filter, pemilihan marker, error formulir, dialog draf, konfirmasi admin, dan state akses.</li><li>Fokus dialog, Tab, Escape, fokus kembali, skip link, reduced motion, dan sampel teks 200%.</li><li>{len(report['contrast'])} pasangan kontras: minimum teks {min(text_ratios):.2f}:1; kontrol/fokus {min(control_ratios):.2f}:1.</li><li>0 request HTTP eksternal dari preview, 0 aset lokal gagal, 0 runtime error yang direkam.</li><li>Kedua repositori aplikasi tetap bersih; tidak ada operasi backend.</li></ul></section><section class="card stack"><h2>Batas verifikasi</h2><p>Uji pengguna, NVDA/TalkBack, Flutter runtime, API, otorisasi dan keamanan backend belum diuji oleh prototype. Hasil browser bukan sertifikasi WCAG seluruh aplikasi. Modul admin tambahan menampilkan cakupan existing; seluruh CRUD tidak dipalsukan.</p><p>Penempatan logo kecil dan delivery master sekitar 22 MiB memerlukan review. Master tetap utuh; favicon dan adaptive icon belum dibuat.</p></section><section class="card stack"><h2>Dokumen pendamping</h2><div class="row"><a class="btn secondary" href="EVALUATION.md">Evaluasi lengkap</a><a class="btn secondary" href="FEATURE-TRACEABILITY.md">Pemetaan fitur</a><a class="btn secondary" href="USABILITY-PROTOCOL.md">Protokol uji pengguna</a><a class="btn secondary" href="GATE-7-HANDOFF.md">Batas handoff Gate 7</a><a class="btn secondary" href="browser-report.json">Bukti QA browser</a><a class="btn secondary" href="logo-integrity.json">Bukti integritas logo</a></div></section><p class="muted">Gate 6 menunggu review pemilik. Implementasi hanya dimulai setelah persetujuan Gate 7 terpisah.</p></main></body></html>'''
(root/'evaluation/index.html').write_text(summary,encoding='utf-8')
print(json.dumps({'browserChecks':checks,'screenshots':screens,'logoUnchanged':True,'applicationRepositoriesClean':True}))
