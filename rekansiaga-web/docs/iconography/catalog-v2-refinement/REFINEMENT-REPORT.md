# RekanSiaga — Iconography Prototype Refinement v2

10 November 2026 · **Final Iconography Catalog & Visual Preview · menunggu evaluasi pemilik.**

Refinement selesai pada salinan preview terisolasi. Belum ada migrasi ikon React, integrasi Flutter, instalasi dependency aplikasi, commit, deployment, atau penilaian siap produksi. Kualitas pengenalan simbol masih perlu dinilai pemilik dan pengguna; hasil otomatis tidak menggantikan penilaian tersebut.

## Membuka hasil dan enam keluaran

Buka `index.html` dengan klik dua kali di Chrome/Edge. Aset, font, logo dan runtime motion tersedia lokal; tidak perlu server, npm, akun atau internet. Cara ini telah diuji pada Chrome. Dukungan browser lain belum diuji.

| Keluaran | Berkas / lokasi | Isi |
|---|---|---|
| Revised catalog | [REVISED-CATALOG.csv](REVISED-CATALOG.csv), [catalog.json](catalog.json), [katalog visual](index.html) | 78 bentuk unik: 72 Lucide dan enam custom; makna, sumber, alasan, status dan aturan lintas platform |
| Custom SVG collection | [Spesifikasi enam SVG](CUSTOM-SVG-SPECIFICATION.csv), `assets/custom/`, [papan simbol](index.html#hazards), [monokrom](index.html#monochrome) | Sebelum generik → katalog v1 → refinement v2, ukuran 16/20/24/32, terang/gelap |
| Updated prototype | [Publik](prototype-after/public.html), [Admin](prototype-after/admin.html), [Android browser](prototype-after/android.html) | Salinan interaktif existing; kategori, peta/legenda, laporan, tabel/filter, notifikasi, form/dialog |
| Before/after | [Galeri 17 pasangan prototype](prototype-gallery.html), [delapan pasangan layout React Gate 7](index.html#react) | Screenshot browser nyata; desktop, mobile, terang/gelap; PNG dapat dibuka penuh |
| Motion | [MOTION-SPECIFICATION.md](MOTION-SPECIFICATION.md), [demo interaktif](index.html#motion) | AnimateIcons aktual, trigger, durasi, fallback statis dan reduced motion |
| Validation report | Dokumen ini, [gallery-validation.json](gallery-validation.json), [prototype-validation.json](prototype-validation.json), [svg-validation.json](svg-validation.json), [integrity.json](integrity.json) | Hasil, batas, integritas, risiko, rencana dan acceptance criteria |

Pemetaan 97 entri existing React tetap tersedia pada [react-existing-to-final.csv](react-existing-to-final.csv). Angka tersebut adalah entri inventaris referensi impor/pemetaan, bukan klaim 97 tombol. Pemetaan Flutter dari audit yang disetujui tetap menjadi acuan; tidak melakukan audit ulang atau mengedit Dart. [Lembar evaluasi pemilik](EVALUATION-WORKSHEET.md) sengaja belum diisi.

## Sumber dan keadilan perbandingan

Pemeriksaan Gate 6 menemukan `make-shells.py` untuk shell HTML dan `prepare-assets.cjs` untuk aset. Runtime perilaku dan stylesheet yang tersedia berada pada `dist/prototype.js` dan `dist/styles.css`; tidak ditemukan pasangan authored source terpisah untuk keduanya. Karena itu keduanya dibaca lalu disimpan sebagai salinan `src/gate6-runtime-baseline.js` dan `src/gate6-styles-baseline.css`. Folder dist tidak dianggap source React atau dasar untuk menimpa aplikasi.

`tools/build-refinement.py` menyusun shell, simbol dan salinan runtime sebelum/sesudah. `src/build-catalog.mjs` merupakan turunan generator katalog v1 yang terisolasi. `tools/finalize-refinement.py` menyusun katalog CSV, pemeriksaan SVG, dokumentasi motion dan galeri. Build statis berhasil; tidak menjalankan build aplikasi atau memasang package.

Ada dua jalur pembanding yang diberi label:

- `prototype-before/` → `prototype-after/`: salinan runtime Gate 6 dengan fixture, judul, jumlah contoh dan viewport yang sama. Toolbar evaluasi pada versi sesudah menambahkan tombol proses contoh; perbedaan toolbar ini bukan perubahan fitur aplikasi. Tidak diklaim seluruh piksel atau tinggi halaman identik.
- `pages/*-before.html` → `pages/*-after.html`: before berasal dari HTML hasil preview katalog v1 pada layout React Gate 7. After mengganti geometri custom pada salinan HTML itu, serta menghilangkan bayangan container terkait. Ini snapshot statis dari konteks React yang sudah ada, bukan React utama yang dijalankan ulang atau kode migrasi.

Baseline Gate 6 (52 berkas), katalog v1 (143 berkas), source aplikasi dan artefak QA Gate 7 tetap identik menurut hash. Tidak menghapus versi pembanding.

## Keputusan ikon dan bentuk

| Keputusan | Bentuk / area | Alasan |
|---|---|---|
| Pertahankan | 71 bentuk UI Lucide dalam katalog, termasuk Search, Filter, Bell, Settings dan ikon tindakan familiar | Tidak mengganti bentuk yang maknanya sudah tepat. Penempatan tertentu tetap dapat diperbaiki sesuai pemetaan audit |
| Ganti pada konteks | Sparkles pada badge editorial → teks saja | Mengurangi aksen dekoratif tanpa makna tindakan. Aset referensi tetap ditampilkan agar keputusan dapat dievaluasi |
| Perbaiki | `rs-earthquake` | Retakan di bangunan dipersempit; menghindari simbol gunung/ECG dan mengurangi kesan petir |
| Perbaiki | `rs-tsunami` | Satu gelombang menggulung dan garis pesisir; detail gelombang tambahan dihilangkan |
| Perbaiki | `rs-flood` | Atap/dinding bangunan dan dua garis air; berbeda dari gelombang tsunami |
| Perbaiki | `rs-debris-flow` | Dua tepi aliran menurun dan satu batu; menghapus panah/detail kecil yang tidak membantu |
| Perbaiki | `rs-landslide` | Lereng dan bongkahan jatuh; tidak memakai angin atau aliran banjir |
| Pertahankan geometri | `rs-volcano` | Kerucut, kawah dan penanda erupsi sudah sesuai; tidak diubah demi kebaruan |
| Pertahankan | Flame, Tornado, TriangleAlert, Building2 pada konteks masing-masing | Api, pusaran angin, fallback berlabel dan lokasi bantuan dapat diwakili Lucide |

Enam custom diberi status `custom`; kolom `refinement_action` membedakan lima refine dan satu retain. Entri Lucide yang dipertahankan adalah keputusan terhadap bentuk, bukan persetujuan setiap penempatan existing. Perubahan makna/penempatan mengikuti pemetaan audit, antara lain Mountain/Activity untuk gempa → custom gempa, Wind untuk longsor → custom longsor, dan Waves untuk banjir → custom banjir.

Prototype sesudah juga menampilkan Siren pada pintasan pusat darurat, sementara Phone untuk kontak telepon tetap dipertahankan; LayoutDashboard pada dashboard, TriangleAlert pada kejadian, Siren pada SOS, ShieldCheck pada audit, FilePenLine pada pelaporan, dan HeartHandshake pada donasi. Pemberitahuan perhatian memakai TriangleAlert; error memakai CircleAlert. Ringkasan layanan tidak menggunakan centang untuk menyimpulkan kesiapan produksi. Semua perubahan hanya terjadi pada salinan preview.

Tidak menambahkan kategori operasional, enum atau layer baru. Fixture Gate 6 tetap tiga kejadian contoh. Tsunami/galodo dan kategori yang belum muncul di fixture hanya ditinjau di papan katalog. CloudLightning tetap referensi UI umum, tidak disajikan sebagai kategori baru yang sudah didukung. Galodo tidak otomatis dipetakan menjadi lahar.

## Spesifikasi lintas platform

- Outline tunggal, viewBox `0 0 24 24`, stroke 2, round cap/join, `fill="none"`, `currentColor`. Tidak memakai gaya filled untuk active state; gunakan treatment active yang sudah disetujui, label dan fokus yang jelas.
- Ukuran: 16 untuk metadata/diagnostik batas, 20 kontrol web, 24 navigasi/marker, 32 kategori. Kontrol tetap bertarget minimal 44 px web / 48 dp Android menurut DS5; ukuran glyph tidak sama dengan ukuran target. Android saat ini berupa referensi browser, sehingga target dp belum diuji pada perangkat native.
- Warna kategori mengikuti token existing `--map-flood`, `--map-earthquake`, `--map-fire`, `--map-volcano`, `--map-landslide`, `--map-help`, `--map-other`, beserta padanan dark. Tsunami/galodo/puting beliung memakai map-other, dibedakan bentuk dan teks. Kategori bukan severity dan tidak menunjukkan status aman.
- Status operasi memakai info/warning/danger/success sesuai hasil operasi. Centang hanya untuk penyelesaian yang terkonfirmasi; tidak digunakan untuk menyimpulkan keamanan lokasi. Warna bukan satu-satunya pembeda.
- Marker dan legenda mengambil simbol kanonis yang sama; tidak membuat gambar terpisah. Ring seleksi berbeda dari kategori/risiko. Bayangan dekoratif ikon/marker dihilangkan pada salinan sesudah; ring fokus/seleksi dipertahankan.
- Ikon pendamping teks disembunyikan dari assistive technology; tombol ikon saja membutuhkan accessible name. Informasi penting selalu diberi teks, fokus terlihat, notifikasi nonkritis menggunakan status yang sesuai. Jangan menentukan `role=alert` hanya dari warna/icon.

Inter, token warna, struktur navigasi, layout, fixture dan hierarki baseline dipertahankan. Logo final disalin byte-identik; tidak menggambar ulang, memotong, mewarnai, mengubah proporsi, gradient, wordmark atau tagline.

## Ilustrasi dekoratif dan sumber aset

Aset Flutter lama `assets/images/Logo.png` berupa sirene oranye dengan volume, bayangan dan efek glossy. Ini aset branding legacy, berbeda dari logo final, dan dapat menimbulkan kesan ilustratif. Tampilan saja tidak membuktikan asal AI. Preview katalog memperlihatkan referensinya; source Flutter tidak disentuh. Foto hero rapat dan foto berita adalah dokumentasi/foto, bukan ikon UI; sumber dan hak publikasinya masih perlu dilengkapi sebelum rilis. Tidak menghapusnya dengan asumsi sebagai gambar generatif.

Lucide diambil dari dependency existing `lucide-react@1.61.0`, dengan notice ISC/MIT turunan Feather; Inter dengan OFL. Enam SVG custom disempurnakan dari geometri katalog internal v1. XML dan kesamaan struktur penuh dibandingkan dengan 72 referensi Lucide lokal; tidak ditemukan struktur identik, tetapi ini **bukan pemeriksaan orisinalitas hukum, kemiripan semua aset dunia, atau clearance merek**. MIT untuk custom tetap usulan pemilik, bukan penerbitan lisensi. Logo dan foto tidak tercakup.

AnimateIcons vanilla 0.2.0 dipin dan disimpan hanya di `vendor/animateicons/`, beserta license, notices, metadata, URL dan SHA256. Bundle preview resmi 947.889 byte mentah / 106.832 byte gzip memuat keluarga penuh meskipun hanya RefreshCw dan CircleCheck digunakan. Tidak direkomendasikan menyalin bundle penuh ke aplikasi. Pemilihan package/import serta biaya Motion untuk React harus dinilai setelah ACC implementasi. [Dokumentasi upstream](https://github.com/Avijit07x/animateicons/blob/main/vanilla/README.md) dan [notice upstream](https://github.com/Avijit07x/animateicons/blob/main/THIRD_PARTY_NOTICES.md) menjadi referensi, bukan audit ulang library.

Motion hanya pada proses contoh yang diaktifkan pengguna dan konfirmasi lokal setelah proses selesai. Chevron panel memakai CSS, bukan diklaim sebagai AnimateIcons. Tidak ada hover otomatis, kedipan darurat, atau animasi marker. OS reduced motion selalu dihormati, tombol manual hanya dapat mengurangi gerak. Fallback statis tetap menyampaikan proses dan hasil. Lihat spesifikasi terpisah untuk durasi dan state.

## Hasil validasi aktual

| Pemeriksaan | Hasil | Batas bukti |
|---|---|---|
| Build preview statis | PASS; 10 shell prototype + 16 snapshot Gate 7, katalog dan galeri | Bukan build React/Flutter |
| SVG custom | PASS, enam XML valid, viewBox/stroke/currentColor konsisten, node allowlist, tanpa script/resource eksternal | Pemeriksaan struktur dan render; bukan bukti pemahaman pengguna |
| Katalog | PASS, 72 kartu UI, 10 pasangan kategori/lokasi dengan simbol marker–legenda identik; search/theme/high contrast berfungsi | Kategori/lokasi bukan seluruhnya bencana atau fitur operasional aktif |
| Preview interaktif | PASS, 17 pasangan sebelum/sesudah; fixture/jumlah/judul setara, Inter/logo termuat | Browser prototype, bukan pengujian API/aplikasi utama |
| Responsive | PASS tanpa overflow global pada katalog dan tiga preview sesudah, lebar 320/390/768/1440 | Tidak menyatakan semua elemen semua route/perangkat telah diaudit penuh |
| Interaksi | PASS, filter tabel 3→1; dialog terbuka dengan fokus, Tab tetap di dialog, Escape menutup dan fokus kembali | Pengujian otomatis terarah; bukan studi usability atau audit screen reader penuh |
| Motion aktual | PASS, frame SVG berubah, busy aktif, sukses hanya setelah proses contoh, dua start (refresh+check), tidak dipicu hover | Timer demonstrasi, tidak mengirim/memperbarui data nyata |
| Reduced motion | PASS OS dan manual; representasi statis tetap ada, tidak ada animasi berjalan dalam skenario reduce | Perlu uji perangkat native pada tahap Flutter |
| Kontras kategori | PASS, 28 pasangan token pada surface/canvas terang/gelap; rasio minimum 6,35:1, melewati target ikon 3:1 | Bukan klaim semua teks/fokus/komponen telah tersertifikasi WCAG |
| Aset/runtime/jaringan | PASS, tidak ada missing asset, exception browser, atau request eksternal pada skenario QA | CSP connect-src none; tidak menguji backend/security production |
| Buka langsung | PASS index dan preview publik/admin/Android via file://, font/logo/AnimateIcons lokal termuat | Chrome yang tersedia, belum lintas browser |
| Bukti visual | 60 PNG nyata: 23 papan/snapshot Gate 7 + 37 screenshot prototype/motion | Gambar diam tidak menggantikan demo gerak langsung |
| Integritas | PASS, protected fingerprints dan baseline identik; logo master/web/preview identik | Detail hash, cakupan dan jumlah berkas di integrity.json |

Pemeriksaan visual meninjau papan bencana, marker/legenda, admin dan referensi Android termasuk dark. Simbol sederhana dan berbeda secara konstruksi; ukuran 16 tetap dianggap batas yang perlu evaluasi manusia, khususnya tsunami/galodo/retakan gempa. Label tetap wajib. Tidak menyatakan studi pengguna telah dilakukan atau selera visual sudah di-ACC.

Baseline Gate 7 tetap: lint PASS; build PASS dengan peringatan chunk >500 kB; regresi lokal 37/37; 100 route check; 16 interaksi; 36 pasangan kontras. Ini hasil baseline yang dipertahankan, **tidak dijalankan ulang pada refinement** karena source aplikasi tidak berubah. Tidak menganggapnya bukti keamanan backend aktif.

Berkas baru hanya berada di `docs/iconography/catalog-v2-refinement/`: sumber demo `src/`, generator/penguji `tools/`, aset `assets/`, vendor preview `vendor/`, salinan `prototype-before/`, `prototype-after/`, `pages/`, screenshot, CSV/JSON dan dokumen. Bukti integritas membandingkan working tree Gate 7 yang diterima, bukan menghapus perubahan lama agar sama dengan Git HEAD.

## Masalah terbuka dan risiko migrasi kelak

1. **P0 keselamatan Flutter belum diselesaikan:** status statis “Aman 68%”, “Risiko rendah”, dan “zona aman” tidak boleh dipakai sebagai kesimpulan keselamatan publik. Wajib diganti/dihubungkan ke data sah dengan asal, waktu dan state unknown/error yang benar sebelum aplikasi mobile digunakan publik. Tidak diperbaiki di tahap preview ini karena source Flutter dilarang diubah.
2. Pemahaman simbol khusus belum diuji ke pengguna; lakukan pencocokan kategori berlabel/monokrom dan task peta. Galodo, tsunami, banjir dan longsor harus dapat dibedakan tanpa mengandalkan warna. Evaluasi pemilik diperlukan sebelum migrasi.
3. Pemetaan string kategori berisiko menyamakan galodo/lahar atau kategori unknown. Gunakan aturan exact/normalized label dari audit, spesifik sebelum fallback, tanpa mengubah enum, query atau informasi asal.
4. SVG di React dan Flutter dapat berbeda saat skala, warna inheritance atau rasterisasi. Gunakan source SVG kanonis dan golden/screenshot comparison; validasi 16/20/24/32, dark, target dan semantics pada platform aktual kelak.
5. Leaflet/marker memerlukan escaping/allowlist SVG lokal, ukuran anchor/hit area dan legend parity. Jangan memasukkan markup dari server sebagai SVG tepercaya.
6. Motion memerlukan pengukuran bundle, notice lisensi dan pemicu hasil operasi nyata; timer contoh tidak boleh disalin menjadi bukti keberhasilan aplikasi. Prioritaskan statis jika biaya/dukungan tidak memadai.
7. Hak publikasi foto, branding legacy dan konfirmasi lisensi custom belum ditutup untuk rilis publik. Tidak perlu mengubah master logo untuk menutupnya.
8. Tidak ada usability study, audit pembaca layar penuh, uji perangkat Android native, APK, pentest, pemeriksaan layanan live atau kesiapan deployment pada tahap ini.

## Rencana React bertahap — belum dijalankan

1. Setelah katalog disetujui dan migrasi diotorisasi: simpan baseline regresi/screenshot Gate 7, terapkan adapter ikon dan asset allowlist dengan named imports existing. Verifikasi ukuran, stroke, label dan fokus pada komponen nonkritis terlebih dahulu.
2. Selaraskan navigasi, tombol, form, tabel dan notifikasi sesuai pemetaan yang telah disetujui; pertahankan route, role, handler, service dan hasil operasi existing. Ikon yang tepat tetap dipakai.
3. Terapkan kategori, marker dan legenda dari satu mapping kanonis; uji kategori dikenal/unknown, label sumber, selected/focus, escaping, warna semantik dan dark. Jangan menambah backend enum atau menebak risiko.
4. Evaluasi motion selektif secara terpisah; dependency/import baru memerlukan persetujuan, pengukuran bundle dan reduced motion. Statis tetap baseline fungsional.
5. Jalankan lint/build dan regresi Gate 7, tambah pengujian terarah pada dampak ikon/marker/semantics. Tinjau diff dan screenshot; rollback per komponen/mapping jika gagal. Tidak ada deployment otomatis.
6. Setelah hasil React disetujui dan berhasil, lanjut Flutter Android Design Integration hanya di repository utama `rekansiaga-mobile-shared`. Jangan mengedit salinan Flutter dalam web. Tutup P0 keselamatan sebelum penggunaan mobile publik.

## Acceptance criteria dan keputusan berikutnya

- Pemilik menilai katalog serta galeri dan memberi ACC atau catatan spesifik; belum ada ACC yang diasumsikan.
- Semua SVG custom disetujui dari segi makna, kecil/monokrom, lisensi dan sumber. Tidak ada kategori baru yang ditampilkan seolah aktif tanpa dukungan data.
- Marker–legenda menggunakan SVG sama; label menyampaikan kategori/status secara akurat; warna/centang tidak menyatakan aman tanpa data.
- Ukuran, stroke, target, nama aksesibel, fokus, terang/gelap dan fallback statis konsisten; motion hanya berbasis tindakan/state sah dan menghormati reduced motion.
- Saat migrasi kelak: seluruh baseline lint/build/regresi Gate 7 lulus kembali, tidak mengubah business logic/API/auth/RBAC/RLS, tidak menambah request tak diharapkan, dan kenaikan bundle diterima.
- Scope, logo dan baseline tetap utuh; integrasi Flutter serta deployment membutuhkan tahap/otorisasi terpisah. P0 mobile tetap menjadi release blocker.

**Berhenti pada evaluasi katalog dan prototype. Selesainya preview tidak berarti implementasi iconography aplikasi selesai atau migrasi boleh dimulai otomatis.**
