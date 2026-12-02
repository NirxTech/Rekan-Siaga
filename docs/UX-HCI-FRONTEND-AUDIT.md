# Audit UX/HCI frontend RekanSiaga v2 — checkpoint 24 November 2026

## A. Executive summary

Status: **PARTIAL / NOT VERIFIED untuk penerimaan akhir**. Pemeriksaan source memetakan seluruh route yang terdaftar, tetapi pemeriksaan perilaku mendalam dan runtime belum menjangkau setiap halaman, peran, viewport, maupun Android fisik. Tujuh masalah interaksi/kejelasan yang terbukti ditangani secara lokal. Tidak ada perubahan backend atau Cloud.

Dasar penilaian: `Prompt/MASTER TERA PROMPT.docx`, BRD/TRD/TDD/Roadmap v2 (`Alur RekanSiaga/` dan ekstraksi di `tmp/handoff-source-docs/`), `AGENTS.md`, `rekansiaga-mobile-shared/PRODUCT.md`, `DESIGN.md`, `docs/MOTION-SYSTEM.md`, `rekansiaga-web/docs/source-registry.md`, kontrak Web–Flutter dan checkpoint `rekansiaga-web/docs/development-status.md`. BRD/TRD/TDD/Roadmap berisi rencana dan persyaratan; tidak dipakai sebagai bukti bahwa fitur telah berjalan.

## B. Audit coverage dan inventaris route

| Kelompok | Route/source yang terdaftar | Pemeriksaan dalam checkpoint ini |
| --- | --- | --- |
| Web publik | `/`, `/informasi`, `/informasi/:slug`, `/pemantauan`, `/pemantauan/:id`, `/peta`, `/laporan`, `/laporan/lacak`, `/donasi`, `/panduan`, `/panduan/:id`, `/darurat`, `/403`, `*` | Semua route diinventaris dari `src/app/router/router.tsx`; source Pemantauan dan data resmi diperiksa rinci; header publik diperiksa singkat. Pemantauan dirender pada 1440×900 dan 390×844. Route lain **NOT VERIFIED** secara task/runtime. |
| Web Admin/Operator | `/admin/login`, `/admin`, `/admin/laporan`, `/admin/laporan/:id`, `/admin/sos`, `/admin/kejadian`, `/admin/artikel`, `/admin/panduan`, `/admin/kontak-darurat`, `/admin/lokasi-bantuan`, `/admin/audit`, `/admin/staf`, `/admin/notifikasi`, `/admin/sumber-data`, `/admin/sentinel`, `/admin/pengaturan`, `*` | Semua route diinventaris; login, daftar/detail laporan, dan sidebar diperiksa dari source. Login dirender pada 1440×900 dan 390×844; autentikasi, CRUD, dan keputusan operator **NOT VERIFIED** dalam runtime. |
| Flutter GoRouter | `/`, `/sos`, `/article/:slug`, `/pemantauan`, `/panduan`, `/submit-report`, `/my-reports` | Semua route diinventaris; `PublicMainPage` dan Pemantauan diperiksa rinci. Tab Beranda, Informasi, Peta, Lapor, Donasi ada di `PublicMainPage`; halaman panduan/detail dan fungsi lain juga dapat dibuka dari widget. Android fisik **NOT VERIFIED**. |

Komponen dan state utama yang teridentifikasi: `src/components/ui`, `src/components/layout`, `src/features/officialData`, `watchedAreas`, `notifications`, `reports`, `maps`, `content`, `auth`; Flutter `lib/features/public`, `official_data`, `reports`, `content`, `core/routing`, `core/motion`. Token: `src/styles/tokens.css` dan `lib/core/theme/app_theme.dart`. Inventaris ini menunjukkan keberadaan source, bukan keberhasilan semua alur.

## C. Findings dan D. Applied fixes

Jumlah temuan terverifikasi pada checkpoint ini: **P0 0, P1 3, P2 4, P3 0**. Jumlah ini tidak mewakili audit penuh seluruh produk.

| ID | Severity / evidence | Persona, route, source | Masalah, reproduksi, harapan, akar sebab | Perbaikan dan hasil |
| --- | --- | --- | --- | --- |
| UX-01 | P1 / VERIFIED_SOURCE, REPRODUCED_TEST | Warga Android, `/pemantauan`, `pemantauan_page.dart`, `app_router.dart`, `public_main_page.dart` | Buka Pemantauan melalui URL langsung lalu pilih “Buka Peta”: callback `extra` kosong sehingga tombol mati; tombol Kembali juga memanggil `pop` tanpa fallback. Kontrol yang terlihat harus tetap bekerja dan Back memberi jalan keluar. Akar: navigasi bergantung pada callback yang hanya dikirim beranda. Prinsip: kontrol pengguna, recoverability, konsistensi Android. | Tombol Peta memakai rute `/?tab=2` bila callback tidak ada; route beranda membuka tab Peta, Back jatuh ke beranda bila tidak dapat `pop`. Uji widget awal mengungkap state tab tetap 0 ketika query berubah; route diberi key berdasarkan query. Uji ulang: lihat bagian J. |
| UX-02 | P2 / VERIFIED_SOURCE | Warga Web, `/pemantauan`, `MonitoringPage.tsx` | Saat jumlah hasil turun dan halaman aktif melampaui halaman terakhir, source memanggil `setPage` saat render. Ini menambah render dan membuat pemulihan tidak terlihat. Prinsip: status sistem dan kontrol pengguna. | Tampilkan pesan serta tombol “Buka halaman terakhir” ketika halaman lama tidak tersedia; tidak mengubah state saat render. |
| UX-03 | P2 / VERIFIED_SOURCE | Warga Web, `/pemantauan`, `MonitoringPage.tsx` | Filter dianggap aktif setiap saat karena kode wilayah default Padang selalu ada; empty state selalu mengatakan “tidak cocok dengan filter”. Timestamp kejadian juga masih bisa tampak saat query error. Prinsip: kesesuaian status dengan keadaan sebenarnya. | Empty state hanya menyebut filter bila jenis/status/pencarian dipakai; waktu pembaruan tidak ditampilkan sebagai data tersedia pada error. |
| UX-04 | P2 / VERIFIED_SOURCE | Staf Web, `/admin/laporan`, `AdminReportsPage.tsx` | Dropdown dan tabel menampilkan nilai mesin `unverified`, `under_review`, `verified`, `rejected`. Staf harus menerjemahkan kode sebelum memutuskan. Prinsip: recognition, bahasa pengguna. | Label Indonesia ditampilkan; nilai API untuk filter tetap sama. Alur review/detail belum diverifikasi ulang di runtime. |
| UX-05 | P1 / VERIFIED_SOURCE, REPRODUCED_TEST | Warga Android, `/my-reports`, `my_reports_page.dart` | Satu entri penyimpanan lokal dengan JSON rusak atau tipe tidak sesuai membuat kartu melempar exception saat daftar dibangun. Pengguna kehilangan akses ke daftar laporan lain. Prinsip: recoverability dan pencegahan kesalahan. | Parser memvalidasi struktur dan kredensial; kartu rusak menampilkan status tidak dapat dibaca sambil mempertahankan data lokal. Uji parser **3/3 PASS** termasuk data rusak dan token lama; UI runtime penyimpanan rusak **NOT VERIFIED**. |
| UX-06 | P2 / VERIFIED_SOURCE | Warga Web, `/pemantauan`, `OfficialDataPanel.tsx` | Prakiraan dimuat otomatis setelah desa dipilih, tetapi tombol berkata “Tampilkan prakiraan”, memberi kesan data baru tersedia setelah ditekan. Teks juga memakai istilah teknis “canonical” untuk warga. Prinsip: signifier, feedback, bahasa pengguna. | Tombol dinamai “Muat ulang prakiraan”; status memuat diumumkan, penjelasan wilayah memakai bahasa desa/nagari. Cakupan ADM4 dan data BMKG tidak diubah. Runtime visual belum diverifikasi. |
| UX-07 | P1 / VERIFIED_RUNTIME | Warga Web tema gelap, `/pemantauan` pada 390×844, `src/styles/public.css` | Enam tautan navigasi bagian memakai latar putih fallback dan warna teks tema gelap karena variabel `--rs-surface` tidak ada; teks hampir tak terbaca. Strip horizontal juga menyembunyikan sebagian tautan tanpa petunjuk. Prinsip: perceivability, recognition, Fitts. | Pakai token `--surface`, `--text`, `--border`, `--focus-ring` yang sudah disetujui; tautan minimum 44 px dan membungkus pada layar sempit. Screenshot ulang 390×844 menunjukkan semua enam tautan terbaca dan terlihat. |

Risiko regresi: perubahan route Flutter perlu uji Android Back dan tautan langsung pada perangkat; label Admin hanya memengaruhi presentasi. Kontrak sumber/otoritas, filter CAP, dan backend tidak diubah.

## E–H. Journey dan paritas

| Alur | Web publik | Admin | Flutter | Evidence / gap |
| --- | --- | --- | --- | --- |
| Pemantauan wilayah, peringatan, gempa, kejadian | Ada | — | Ada | Source diperiksa. Web dan Flutter memisahkan wilayah pemantauan dari desa prakiraan; UI runtime berpasangan belum diuji pada snapshot yang sama. |
| Prakiraan ADM4 Sumbar | Ada | — | Ada | Kontrak/source registry menunjukkan ADM4 BMKG; `test:regions-ui` mencakup direktori 19 kabupaten/kota. Skenario Mentawai/Pesisir Selatan pada kedua UI runtime **NOT VERIFIED**. |
| RekanPantau, notifikasi, ringkasan | Ada | — | Ada | Source dan checkpoint terdahulu tersedia; tindakan tambah/edit/hapus serta keadaan offline pada runtime checkpoint ini **NOT VERIFIED**. |
| Laporan dan pelacakan | Ada | Review berbasis peran | Ada | Route/source ada. Kirim, cari, review, dan keputusan Cloud tidak dijalankan karena akan memutasi data. |
| Peta | Ada | — | Tab Peta | Tautan langsung dari Pemantauan Flutter diperbaiki; tiles, gesture, dan viewport perangkat **NOT VERIFIED**. |
| SOS/panduan/konten | Ada | CMS dan konfigurasi | Ada | Diinventaris. Task dan responsive runtime **NOT VERIFIED**. |
| Sentinel/RekanVision | Hanya hasil yang diizinkan | Sentinel role-gated | Hanya hasil yang diizinkan | Tidak dikembangkan dalam audit ini; paritas hasil aktual **NOT VERIFIED**. |

Journey A–L pada prompt belum dapat diberi hasil task manusia. Simulasi source rinci dilakukan untuk Pemantauan dan navigasi Peta; source Admin daftar/detail dan login dibaca. Hasil wawancara, SUS, completion rate, serta klaim aksesibilitas WCAG 2.2 AA menyeluruh **tidak tersedia**.

## I. Accessibility dan ergonomi kognitif

Pemantauan Web mempunyai navigasi bagian dan atribusi BMKG; Flutter mempunyai target tombol Back 48 dp dan tombol Peta setinggi 52 dp. Informasi kosong dan gagal tidak disebut aman pada panel resmi yang diperiksa. Label status Admin sekarang dapat dipahami tanpa menghafal enum. Keyboard, TalkBack, skala teks, kontras seluruh layar, dan viewport 320–1440 px **NOT VERIFIED** pada checkpoint ini.

## J. Testing evidence

- Web `npm.cmd run test:regions-ui`: **12/12 PASS**; `test:report-review`: **12/12 PASS**; lint dan production build **PASS**. Build memberi peringatan bundle utama >500 kB.
- Flutter uji widget tautan Peta pertama **FAIL** (tab 0, seharusnya 2), lalu source diperbaiki; uji ulang **PASS**. Uji Back dari deep link juga **PASS**. Uji parser pelacakan **3/3 PASS**. Analyzer empat file source dan dua file tes yang disentuh: **No issues found** pada dua perintah bertarget. APK final setelah perbaikan pelacakan **PASS** (`build/app/outputs/flutter-apk/app-debug.apk`, 268.232.140 byte). Android runtime tetap **NOT VERIFIED**.
- Browser sandbox pertama gagal (`os error 10054`). Pengambilan ulang dengan akses proses browser normal berhasil pada Vite lokal: Pemantauan dan Admin login di **1440×900** serta **390×844**. Bukti gambar: `docs/qa/ux-audit/pemantauan-1440x900.png`, `pemantauan-390x844.png`, `admin-login-1440x900.png`, dan `admin-login-390x844.png`. Screenshot pertama desktop Pemantauan masih menampilkan loading; screenshot kedua setelah aplikasi siap dipakai untuk inspeksi. Pada screenshot akhir, enam tautan bagian terlihat dan terbaca, kontrol login tidak terpotong. Ini hanya bukti visual dua viewport, belum uji keyboard/interaksi.
- `adb devices -l` pertama gagal karena izin membuat `\.android`. Dengan akses SDK normal, ADB berhasil berjalan tetapi daftar perangkat **kosong**; tidak ada install/cold start Android. Login Admin nyata atau paired Web–Flutter DTO/runtime snapshot belum dijalankan. Riwayat runtime Motion 390×844 pada `development-status.md` adalah bukti checkpoint sebelumnya, bukan verifikasi ulang perubahan ini. Server Vite lokal dihentikan setelah pengambilan gambar.

## K–L. Remaining issues dan dampak roadmap

Penerimaan akhir tetap **NOT VERIFIED** sampai seluruh route dan journey penting ditelusuri pada runtime, aksesibilitas keyboard/TalkBack dan responsive diperiksa, serta Flutter Chrome dan APK di perangkat diuji. Masalah sumber API/reader yang belum tersedia tetap dependency backend sesuai source registry; jangan mengganti dengan fixture live. Tidak ada perubahan BG-0–BG-8, Sentinel, RekanVision, migrasi, deployment, atau credential. Pengembangan modul tersebut kelak perlu mengikuti label sumber/waktu/status dan paritas yang sama.

## M. Final owner checklist

1. Di Web, buka Pemantauan, ubah wilayah, cari kejadian, periksa empty/error state, peringatan resmi, gempa, prakiraan ADM4, RekanPantau, dan notifikasi.
2. Di Admin dengan akun staf uji, buka daftar laporan, filter status, periksa detail dan konfirmasi tanpa mengubah data Cloud nyata untuk QA ini.
3. Pada HP Android, buka `/pemantauan` melalui navigasi biasa dan tautan langsung; periksa Back, tombol Peta, skala teks, rotasi, dan kondisi offline.
4. Bandingkan satu snapshot data dan waktu yang sama pada Web/Flutter; catat nilai, wilayah, sumber, freshness, dan hasil saat sumber gagal.

## UX-A9 — verifikasi terarah dan kesiapan ACC owner (24 November 2026)

Checkpoint ini memverifikasi hasil UX-01–07 tanpa audit ulang atau perubahan kontrak. Status **perbaikan lokal terverifikasi** berarti source dan/atau tes terarah mendukung perbaikan; status tersebut tidak menyatakan perjalanan pengguna pada Cloud dan HP telah selesai.

| Temuan | Hasil UX-A9 | Sisa verifikasi |
| --- | --- | --- |
| UX-01 (P1) | **PASS widget**: deep link Pemantauan, Back, dan tombol Peta menuju tab Peta diuji ulang; tes navigasi yang memakai teks lama diselaraskan dengan UI sekarang. | Tombol Back dan Peta pada HP fisik **NOT VERIFIED**. |
| UX-02 (P2) | **PASS source/local**: pemulihan pagination berupa tindakan pengguna; tidak ada pembaruan state saat render pada perbaikan sebelumnya. Browser membuka route Pemantauan tanpa exception. | Perubahan jumlah hasil ketika halaman aktif melewati batas pada data nyata **NOT VERIFIED**. |
| UX-03 (P2) | **PASS source/local**: pesan empty dan timestamp saat error tetap mengikuti kondisi filter/query; route Pemantauan tidak crash pada browser terisolasi. | Respons error sumber nyata dan retry **NOT VERIFIED**. |
| UX-04 (P2) | **PASS source/local**: label status Indonesia tetap ada pada daftar Admin, nilai kontrak filter tidak berubah; tes review scope lolos. | Tabel dan detail review dengan akun staf nyata **NOT VERIFIED**. |
| UX-05 (P1) | **PASS unit**: parser kartu laporan lokal rusak tetap diuji tanpa menghilangkan entri lain; suite Flutter targeted lolos. | Penyimpanan korup pada HP dan pemulihannya **NOT VERIFIED**. |
| UX-06 (P2) | **PASS source/local**: label muat ulang prakiraan dan bahasa desa/nagari tetap ada; route browser dibuka. | Prakiraan aktual untuk semua 19 kabupaten/kota dan state jaringan **NOT VERIFIED**. |
| UX-07 (P1) | **PASS runtime lokal**: enam tautan Pemantauan tampak dengan tinggi target 44 px pada browser 390 px; 70 pemeriksaan route/viewport tidak menemukan overflow. | Kontras pada HP/tema dan pembaca layar **NOT VERIFIED**. |

### Bukti runtime dan regresi

- **Website Publik:** Vite lokal + Chrome/CDP dengan HTTPS luar diblokir. Hasil [public-interactions](../rekansiaga-web/docs/qa/ux-a9/public-interactions/results.json): 14 route pada 390 px, tujuh interaksi baca saja (Beranda, menu mobile, Pemantauan, Peta/filter, formulir laporan, pelacakan, Informasi); nol exception konsol dan aset lokal hilang. [public-layout-70](../rekansiaga-web/docs/qa/ux-a9/public-layout-70-results.json) mencatat 14 route × 360/390/768/1024/1440 px tanpa overflow. Harness lama lalu berhenti pada teks tombol laporan yang sudah berubah sesuai konfigurasi gateway; kegagalan harness tersebut bukan hasil submit produk. Tidak ada laporan dikirim. RekanPantau dengan wilayah favorit, Notification Center, Ringkasan Harian, detail data resmi, loading/error/empty/retry/offline jaringan nyata, dan pilihan 19 wilayah aktual tetap **NOT VERIFIED** pada browser ini.
- **Admin:** [auth fixture](../rekansiaga-web/docs/qa/ux-a9/admin-auth-fixture/results.json) **11 skenario PASS**, 248 respons Auth/REST sintetis: redirect anonim, kata sandi salah, sesi/role/akses, reload, logout, dan kegagalan RLS baca yang menutup akses. Ini tidak memakai akun nyata. Fixture presentasi Admin setelah diberi `QueryClientProvider` dapat melewati dashboard/daftar awal, tetapi berhenti pada `/admin/laporan/id-uji`: ID lama bukan UUID yang diterima halaman sekarang dan harness menunggu `h1`. [Hasil fixture](../rekansiaga-web/docs/qa/ux-a9/admin-ui-fixture/results.json) **FAIL (harness usang)**; jangan artikan sebagai bukti bug produksi. Tabel, pencarian, filter, pagination, detail, review, validasi dan konfirmasi mutatif, feedback backend, serta responsivitas Admin pada akun nyata **NOT VERIFIED**. Tidak ada tindakan mutatif Cloud.
- **Flutter:** `flutter test --no-pub` pada motion, kontrak edge, RekanPantau, notifikasi, wilayah favorit, wilayah laporan, pelacakan, dan widget navigasi **44 PASS, 1 SKIP**. Skip adalah tes snapshot live yang memerlukan `REKANPANTAU_LIVE_SNAPSHOT_PATH`; snapshot Development yang sama tidak tersedia pada checkpoint ini. `flutter analyze --no-pub test/widget_test.dart`: **No issues found**. Dua kegagalan awal `widget_test.dart` berasal dari teks UI lama dan satu gerakan scroll tes yang tidak mencapai tombol Peta; tes diperbarui dan kedua kasus serta suite penuh lulus. Tidak ada perubahan source aplikasi Flutter pada UX-A9. APK debug sebelumnya tetap bukti build UX-A8, bukan build baru. Satu pemeriksaan `adb devices -l` berhasil menjalankan ADB tetapi daftar perangkat kosong; runtime Android **NOT VERIFIED**.
- **React–Flutter parity:** tes kontrak/fixture Web terarah **49/49 PASS**; fixture Flutter di atas memeriksa fakta terpilih, urutan notifikasi/ringkasan, sumber, wilayah, dan token motion. Source kedua UI mempertahankan Pemantauan, Peta, pelaporan, pelacakan, RekanPantau, notifikasi, ringkasan, dan pemilihan wilayah. Ini belum membuktikan hasil aksi, status sumber, WIB, warning, detail, dan loading/error/empty pada dua runtime dengan *snapshot live identik*. Tes snapshot live Flutter sengaja skip, bukan mengganti data live dengan fixture. Paritas runtime **NOT VERIFIED**. Preferensi lokal boleh berbeda; Admin tidak masuk cakupan Flutter publik.

### Gate penerimaan owner

1. Pada Web dengan jaringan dan data Development yang sah, pilih contoh wilayah dari 19 kabupaten/kota, buka prakiraan/desa, peringatan resmi, detail, Peta, favorit, Notification Center, Ringkasan Harian; uji empty, error/retry, dan offline tanpa membuat alert TEST publik.
2. Dengan akun staf uji yang diotorisasi, jalankan login dan baca dashboard/daftar/filter/detail; gunakan fixture atau persetujuan mutasi Cloud terpisah sebelum menerapkan keputusan review. Catat feedback sukses/gagal dari backend hanya jika tindakan tersebut benar-benar dilakukan.
3. Hubungkan HP via ADB, pasang APK canonical, lalu uji Pemantauan deep link, Back/Peta, wilayah, RekanPantau, notifikasi, ringkasan, laporan, persistensi setelah restart, overflow, motion/reduced motion, dan pemulihan offline.
4. Tangkap satu respons Development baca saja dengan waktu sama, jalankan kedua UI pada snapshot itu, dan bandingkan ID, nilai, wilayah, asal/status, WIB, freshness, warning, detail, serta state gagal. Jangan melabeli fixture sebagai data live.

**Keputusan UX-A9: PARTIAL / belum ACC owner.** Tujuh perbaikan lokal tidak menunjukkan regresi dalam cek terarah, tetapi gate Android fisik, Admin nyata, dan parity runtime berpasangan masih **NOT VERIFIED**. Tidak ada backend/Cloud/migration/RLS/Edge Function, sumber resmi, BG, RekanVision, commit, atau push yang diubah.
