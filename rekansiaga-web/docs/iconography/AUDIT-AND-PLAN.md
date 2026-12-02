# RekanSiaga — Audit, Research & Iconography Standardization Plan

Tanggal audit: 9 November 2026. Status: **DRAF UNTUK EVALUASI PEMILIK — BELUM DISETUJUI UNTUK IMPLEMENTASI**.

Rekomendasi: **pertahankan Lucide sebagai satu library utama**, rapikan pemakaian ikon existing, dan siapkan subset kecil simbol bencana khusus yang mengikuti bahasa visual Lucide. Gunakan geometri SVG yang sama untuk React, marker/legenda, dan Flutter. Tidak perlu mengganti seluruh ikon.

Persetujuan Gate 7 adalah baseline pengembangan React lokal. Dokumen ini bukan persetujuan deployment atau pernyataan kesiapan produksi. Tidak ada instalasi dependency, penggantian aset aplikasi, perubahan source, database/API/autentikasi/keamanan, commit, atau deployment dalam audit ini. Berkas baru hanya laporan dan inventaris di direktori dokumentasi ini.

## 1. Cakupan dan metode

- Pemeriksaan seluruh source TS/TSX React, CSS ikon, aset SVG publik, dependency yang sudah ada, navigasi, shared UI, halaman publik/admin, peta, notifikasi, dan formulir.
- Pemeriksaan 66 berkas Dart serta 18 aset `assets/icons/*.svg` pada source utama **`rekansiaga-mobile-shared`**. Salinan 66 berkas di `rekansiaga-web/lib` masih byte-identik; salinan itu bukan target perubahan.
- Penelusuran import dari entry point, termasuk lazy import React, membedakan komponen yang terjangkau dari source yang tidak terjangkau melalui import saat audit. Ini analisis statis, bukan bukti semua cabang telah dijalankan.
- Peninjauan visual screenshot Gate 7: `desktop-peta.png`, `03-admin-dashboard.png`, dan `mobile-home.png`. Screenshot peta tidak memperlihatkan marker kejadian berkoordinat; masalah glyph marker dikonfirmasi melalui source, bukan diklaim sudah diuji secara visual.
- Peninjauan visual aset logo Flutter lama. Tidak menjalankan build Android, emulator, TalkBack, benchmark library baru, atau studi usability pada tahap ini.
- Riset dokumentasi resmi library, lisensi upstream, dokumentasi paket Flutter oleh penerbitnya, W3C, dan panduan Android. Penilaian kecocokan desain adalah pertimbangan audit, bukan hasil pengujian pengguna atau benchmark.

Inventaris rinci: [React](inventory-react.csv), [Flutter](inventory-flutter.csv), [Aset SVG](inventory-assets.csv). Baris dan nama adalah keadaan source pada tanggal audit. Inventaris React menghitung deklarasi import, bukan jumlah elemen yang muncul saat runtime; inventaris Flutter menghitung setiap referensi eksplisit `Icons.*`. Ikon yang dipilih melalui variabel dicakup melalui deklarasi dan pemetaan pemanggilnya. Elemen bawaan widget/Leaflet dibahas sebagai pengecualian platform.

Jumlah baris data CSV: React **97** (90 nama pada deklarasi import + 7 pemetaan marker); Flutter **147** (146 referensi Material + 1 referensi SVG); aset **30** (18 SVG Flutter + 9 simbol/berkas SVG legacy React + 3 referensi logo). Semua path source pada ketiga inventaris diverifikasi ada.

| Lingkup | Inventaris terverifikasi | Makna angka |
|---|---|---|
| Website Publik + Dashboard Admin React | 35 berkas mengimpor Lucide; 50 nama import unik | Termasuk shared UI dan `MapScaffold` yang tidak terjangkau dari entry point saat audit |
| Marker React | 7 kategori; 6 glyph teks berbeda | Gempa dan gunung api berbagi glyph; legenda memakai komponen SVG berbeda |
| Flutter utama | 66 Dart; 146 referensi `Icons.*` pada 21 berkas; 101 nama unik | Termasuk variasi outlined/rounded/filled dan source yang belum terjangkau |
| Aset SVG Flutter | 18 berkas; 1 nama aset dirujuk langsung source | Folder seluruhnya dideklarasikan sebagai aset; tidak terpakai di source tidak otomatis berarti tidak masuk bundle |
| Aset SVG React tambahan | Sprite `public/icons.svg` berisi 6 simbol; favicon SVG lama; template React/Vite | Tidak ditemukan pemakaian sprite/template pada source aplikasi aktif; favicon aktif merujuk PNG final |
| Logo | Master dan PNG React byte-identik | SHA-256 `9e91c8f01318fc1a03ab30804eb745f3e6d1cf0a896644d3e6e49b307b9b6a5a` |

## 2. Temuan dan keputusan per area

P0 = penghalang penggunaan publik karena keselamatan informasi. P1 = prioritas makna/aksesibilitas/konsistensi. P2 = perapian dan pemeliharaan. Prioritas ini usulan audit, bukan status pekerjaan selesai.

| ID | Area dan bukti | Keputusan / alasan | Prioritas |
|---|---|---|---|
| I-01 | `src/features/maps/PublicMap.tsx:20,34`: marker memakai `≋`, `♨`, `⌂`, `✦`, `!`, `＋`; legenda memakai Lucide | **Ganti glyph marker** dengan SVG dari registry yang juga dipakai legenda. Karakter bergantung font dan bentuk tidak sama dengan legenda | P1 |
| I-02 | `PublicMap.tsx:20`; `GuidePage.tsx:15`: gempa memakai `Mountain` di peta, `Activity` di panduan; gunung api juga `Mountain`; longsor `Wind` | **Ganti pemetaan semantik tertentu**: gempa, erupsi, longsor harus berbeda; jangan memakai simbol angin untuk pergerakan tanah | P1 |
| I-03 | `GuidePage.tsx:15`: kartu gunung api `success`, gempa `danger`; screenshot peta memperlihatkan legenda netral | **Perbaiki warna konteks**: kategori memakai token kategori Gate 3–5, bukan warna keberhasilan/bahaya. Legenda diberi warna kategori yang sama dengan marker | P1 |
| I-04 | `components/ui/Alert.tsx:8`: selain danger semua fallback memakai `Info` | **Perbaiki pemetaan ikon** success/warning/info/error. Pertahankan penentuan `role` yang eksplisit; warna/ikon tidak otomatis menentukan urgensi pengumuman | P1 |
| I-05 | `AdminSidebar.tsx:8,11`: array ikon dipasangkan ke navigasi berdasarkan indeks | **Pertahankan bentuk ikon**, rencanakan pengikatan berdasarkan kunci/path stabil. Mencegah ikon tertukar ketika menu berubah; izin dan flag SOS tetap existing | P2 |
| I-06 | Ukuran prop numerik React tersebar dari 14–56; beberapa 15/18/22/26/28; `MapScaffold` stroke 1.2 | **Perbaiki token ukuran**, bukan mengganti semua bentuk. Setiap penyesuaian dievaluasi berdasarkan fungsi dan keterbacaan | P2 |
| I-07 | Header, sidebar, login, formulir, berbagi, koneksi, loading, notifikasi React | **Pertahankan mayoritas Lucide**: sudah berupa vektor, satu keluarga, umumnya disertai teks atau accessible name. Konfirmasi kembali via pengujian aksesibilitas setelah perubahan | P2 |
| I-08 | `FeaturedArticle.tsx:19`: `Sparkles` muncul pada badge pilihan redaksi maupun informasi terbaru | **Perbaiki seperlunya**: badge teks saja sudah cukup; bila butuh ikon editorial, gunakan `Newspaper`. Alasannya ketepatan arti, bukan dugaan asal AI | P2 |
| I-09 | Flutter: Material Icons outlined, rounded, filled bercampur, SVG dengan viewBox 12×13 sampai 64×64 dan warna lama yang ditanam pada path | **Pertahankan makna yang benar**, padankan geometri ikon aplikasi secara bertahap dalam fase Flutter. Native checkbox/radio/progress bukan sasaran penggantian | P1 |
| I-10 | `peta_bencana_page.dart:111`; aset bernama `material-symbols--earthquake 2.svg` ternyata geometri gelombang mirip denyut; panduan gempa `monitor_heart_rounded` | **Ganti simbol gempa** dengan simbol geologis yang jelas. Nama berkas tidak cukup membuktikan makna atau asal lisensi | P1 |
| I-11 | Flutter tombol SOS di beranda/peta memakai `notifications_active_outlined`, notifikasi lain juga lonceng | **Bedakan SOS dan notifikasi**: gunakan `Siren` + label SOS untuk akses bantuan; `Bell/BellRing` untuk pusat notifikasi. Jangan menyiratkan bantuan sudah dikirim | P1 |
| I-12 | `public_main_page.dart:61`: bottom navigation memakai pasangan outlined/filled, donasi `paid` | Pertahankan urutan, label, dan selected state. Usulan padanan aplikasi: `House`, `Newspaper`, `Map`, `FilePenLine`, `HeartHandshake`; selected memakai container/indikator + label. Bentuk baru hanya pada integrasi Flutter yang disetujui | P2 |
| I-13 | 17 dari 18 SVG Flutter tidak dirujuk langsung; sprite sosial/template React tidak dirujuk | **Tahan sebagai aset legacy**, jangan hapus/ganti massal. Verifikasi pemakaian lain dan asal lisensi sebelum pembersihan terpisah | P2 |
| I-14 | `assets/images/Logo.png` Flutter memperlihatkan sirene oranye di atas tangan; berbeda dari master final yang dipakai React | Catat untuk **Flutter Android Design Integration**: gunakan master final yang sudah disetujui, tanpa menggambar ulang atau mengubah bentuk/warna/proporsi. Bukan alasan mengubah logo final dan bukan pekerjaan yang dilakukan sekarang | P1 |
| I-15 | `public_map_page.dart`, `public_guides_page.dart`, `MapScaffold.tsx` tidak terjangkau melalui penelusuran import saat audit | Catat source-only/legacy secara terpisah; jangan menampilkan temuannya seolah semua terlihat pada route aktif. `sos_page.dart` tetap aktif melalui wrapper `PusatDaruratPage` | P2 |

Tidak ditemukan dasar untuk menyatakan seluruh ikon existing dibuat AI. Masalah yang dapat dibuktikan adalah perbedaan geometri, gaya, makna, warna, dan cara render. Standar yang diusulkan memakai vektor library atau vektor khusus yang dirancang secara manual, tanpa raster generatif, efek 3D, glow, tekstur, atau detail ilustratif pada ikon UI. Efek pada **logo final** tetap dipertahankan persis.

## 3. Temuan keselamatan informasi yang masih terbuka

| ID | Bukti pada source Flutter utama | Risiko dan syarat penyelesaian sebelum publik |
|---|---|---|
| S-01 / P0 | `public_home_page.dart:131` memanggil kartu risiko; `:643` “Aman”; `:661` nilai 0.68; `:671` “Risiko rendah”; `:678` “68%”; `:688` klaim zona aman | Klaim statis dapat menimbulkan rasa aman palsu. Sampai ada sumber/metodologi risiko yang sah, tampilkan status ketersediaan data yang jujur tanpa skor atau kesimpulan aman. Bila diintegrasikan kelak, wajib sumber, wilayah, waktu berlaku/pembaruan, definisi indikator, serta perilaku unavailable/stale/error. Kosong/offline bukan aman |
| S-02 / P1 | `peta_bencana_page.dart:331–333`: label “Cek Risiko Lokasi Saya”, handler `_moveToCurrentLocation` hanya mengambil posisi dan menggeser peta | Label menjanjikan analisis yang belum dilakukan. Rencanakan label yang sesuai fungsi lokasi, atau analisis sungguhan dalam scope backend terpisah; perubahan ikon saja tidak menyelesaikan masalah |
| S-03 / P1 | `peta_bencana_page.dart:245,287,304`: pilihan kategori/relawan/posko hanya menyimpan state; layer saat ini hanya basemap dan lokasi perangkat | Jangan menyiratkan data kejadian/relawan/posko sudah ditampilkan. Pertahankan informasi “Menunggu data kejadian publik resmi”; nyatakan status fitur sampai integrasi tersedia. Jangan menambahkan marker contoh agar peta terlihat lengkap |
| S-04 / P1 | `main.dart:58` mengganti text scaler dengan faktor preferensi internal; `:53–55` high contrast dihubungkan ke tema dark; `public_information_page.dart:729–731` tombol 27 tinggi dengan shrinkWrap | Risiko terhadap skala teks sistem, pemisahan high contrast dari dark mode, dan target sentuh. Verifikasi pada fase Flutter/aksesibilitas. Temuan source bukan klaim sudah diuji TalkBack atau dinyatakan gagal seluruh WCAG |

Semua temuan tetap terbuka. Audit tidak mengubah behavior atau data demi memperbaikinya. S-01 menjadi syarat penghentian rilis publik sampai ditangani dan diverifikasi dalam pekerjaan yang disetujui. Hasil Gate 7 lokal tidak membuktikan keamanan backend live, pengiriman SOS/push, atau kesiapan produksi.

## 4. Perbandingan library

Riset dilakukan 9 November 2026. “Kualitas” dan “kecocokan” di bawah adalah penilaian desain untuk RekanSiaga. Tidak ada klaim ukuran KB atau kecepatan terukur antar-library karena tidak memasang atau membangun kandidat.

| Library | Visual dan konsistensi | Cakupan kebencanaan | React | Padanan Flutter | Lisensi | Bundle / performa dan aksesibilitas |
|---|---|---|---|---|---|---|
| **Lucide** | Outline bersih, default stroke 2, mudah cocok dengan Inter dan DS existing. Sudah digunakan React | UI umum, api, air, lokasi, bantuan memadai. Versi terpasang tidak menyediakan file ikon bernama earthquake/volcano/landslide/flood; diperlukan subset khusus untuk simbol yang ambigu | `lucide-react` sudah ada; named import, inline SVG, TypeScript, tree-shaking | `lucide_icons_flutter` tersedia sebagai port komunitas dan ditautkan situs Lucide. Opsi utama yang diusulkan: subset SVG upstream yang sama melalui `flutter_svg` existing agar geometri tidak bergantung versi port | ISC; pemberitahuan MIT untuk ikon turunan Feather tetap disertakan | Tidak menambah library React. Tambahan subset tetap harus diukur. SVG dekoratif disembunyikan dari AT, nama diberikan pada kontrol |
| **Material Symbols** | Sistem rapi dengan Outlined/Rounded/Sharp dan axis fill/weight/grade/optical size; harus mengunci satu resep gaya | Kandidat kuat untuk simbol bencana dan fasilitas; jangan menyamakan katalog Symbols dengan Material Icons lama | Bisa SVG lokal atau font subset; tidak perlu mengandalkan paket React pihak ketiga | `Icons.*` Flutter adalah **Material Icons**, bukan otomatis Material Symbols. Port `material_symbols_icons` tersedia dari penerbit komunitas; SVG yang sama juga dapat dipakai | Apache-2.0 | Font penuh berisiko memuat banyak glyph; subset/SVG lebih terkendali. Icon font memerlukan pengaturan semantics/ligature agar nama glyph tidak terbaca sebagai konten |
| **Phosphor** | Konsisten, enam weight termasuk regular/fill/duotone; ramah dan fleksibel, tetapi terlalu banyak variasi bila tidak dikunci | UI/alam cukup luas; kelengkapan setiap bencana lokal tetap harus diverifikasi, jangan mengasumsikan semua kategori tersedia | `@phosphor-icons/react`, SVG dan tree-shaking. Dokumentasi mengingatkan beberapa bundler dapat memproses banyak modul ketika development | `phosphor_flutter` diterbitkan publisher phosphoricons.com; port komunitas alternatif juga ada. Paket yang dibaca menandai incomplete analysis; kompatibilitas SDK harus dibuktikan, bukan disimpulkan dari popularitas | MIT | Berat bundle bergantung ikon/weight yang masuk. Kontrol tetap perlu label; `alt`/SVG props bukan pengganti semantics tombol |
| **Font Awesome Free** | Solid sangat jelas; Regular/Solid tidak selalu memiliki padanan bentuk lengkap. Mengganti UI outline existing memerlukan migrasi besar | Memiliki keluarga kemanusiaan/bencana yang relevan; ketersediaan nama, gaya, dan Free/Pro harus dikunci per ikon saat memilih aset | Wrapper React resmi + SVG core + paket ikon; import spesifik, hindari seluruh style pack | `font_awesome_flutter` oleh Flutter Community; bukan wrapper resmi FortAwesome. Versi/glyph bisa tertinggal atau berbeda dari web | Free SVG/JS ikon CC BY 4.0; font SIL OFL 1.1; kode MIT. Pro mengikuti lisensi berbayar terpisah | Bukan otomatis berat bila disubset; whole pack/Kits menambah variabel. SVG lebih terkendali daripada remote kit untuk kebutuhan offline dan privasi |
| **Tabler Icons** | Outline 24×24 stroke 2; sangat dekat dengan kebutuhan UI | Set luas untuk lingkungan/UI; ketepatan masing-masing simbol bencana masih perlu pemilihan, bukan bukti klasifikasi resmi | `@tabler/icons-react`, ES modules/tree-shaking, props size/stroke | Port komunitas tersedia, misalnya `tabler_icons`; kondisi paket/versi perlu pemeriksaan. Subset SVG lintas platform memungkinkan | MIT | Set besar tidak berarti semua masuk bundle bila named import; mengganti Lucide tidak memberi keuntungan yang telah diukur. Aksesibilitas mengikuti markup/kontrol |
| **OCHA Humanitarian Icons** — referensi domain | Simbol kemanusiaan tegas, umumnya siluet/filled; kurang serasi sebagai seluruh UI outline | Referensi paling relevan untuk membedakan earthquake, flood, landslide/mudslide, volcano, evacuation, fasilitas | SVG lokal; bukan library React komponen utama | SVG dapat dirender oleh `flutter_svg` existing | Public Domain menurut situs OCHA; kredit dihargai | Subset kecil mudah dikendalikan. OCHA menegaskan simbol bukan makna resmi universal atau endorsement PBB; tetap butuh label dan uji pemahaman |

Sumber utama perbandingan: [Lucide React](https://lucide.dev/guide/react), [stroke Lucide](https://lucide.dev/guide/react/basics/stroke-width), [lisensi Lucide](https://lucide.dev/license), [daftar paket Lucide](https://lucide.dev/packages), [Material Symbols](https://developers.google.com/fonts/docs/material_symbols), [perbedaan Material Symbols/Icons](https://github.com/google/material-design-icons), [Flutter Icons](https://api.flutter.dev/flutter/material/Icons-class.html), [Phosphor React](https://github.com/phosphor-icons/react), [lisensi Phosphor](https://github.com/phosphor-icons/core/blob/main/LICENSE), [Font Awesome React](https://docs.fontawesome.com/web/use-with/react/add-icons/), [lisensi Font Awesome Free](https://github.com/FortAwesome/Font-Awesome/blob/7.x/LICENSE.txt), [Tabler](https://tabler.io/icons), [Tabler React](https://docs.tabler.io/icons/libraries/react), [OCHA](https://un-ocha.github.io/humanitarian-icons/).

Sumber penerbit paket Flutter: [Lucide](https://pub.dev/packages/lucide_icons_flutter), [Material Symbols](https://pub.dev/packages/material_symbols_icons), [Phosphor](https://pub.dev/packages/phosphor_flutter), [Font Awesome](https://pub.dev/packages/font_awesome_flutter), [Tabler](https://pub.dev/packages/tabler_icons). Ketersediaan paket tidak dianggap bukti kompatibilitas dengan SDK proyek atau kesamaan seluruh glyph. Tidak ada paket dipasang.

## 5. Rekomendasi dan aturan simbol khusus

**Satu library utama: Lucide.** Alasannya kesinambungan dengan baseline React yang sudah disetujui, kualitas outline konsisten, named import yang dapat di-tree-shake, dan kesempatan memakai SVG yang sama di Android dengan dependency SVG existing. Kekurangan simbol bencana ditangani secara eksplisit; jangan memaksa ikon gunung/angin generik menggantikan konsep yang berbeda.

Material Symbols menjadi alternatif terdekat bila proyek baru dimulai dan prioritas utama adalah keluarga Android. Untuk kondisi RekanSiaga sekarang, migrasi seluruh React tidak sebanding dengan manfaat yang telah dibuktikan. Phosphor, Font Awesome, dan Tabler tetap layak secara umum, tetapi belum ada dasar teknis untuk mengganti mayoritas ikon yang sudah benar.

Aturan pengecualian yang diusulkan:

1. Gunakan Lucide jika bentuk dan maknanya tepat. Jangan membuat ikon baru untuk search, close, phone, menu, atau fungsi umum yang sudah tercakup.
2. Untuk gempa, gunung api, longsor, dan tsunami bila tetap diperlukan oleh fitur existing, siapkan subset vektor khusus bernama semantik. Banjir dapat mempertahankan `Waves` dengan label; jika uji membuktikan tertukar dengan tsunami, ubah ke simbol rumah/permukaan terendam pada subset yang sama.
3. Simbol khusus dirancang manual pada grid 24, mengikuti stroke/round cap/round join Lucide. OCHA/Material boleh menjadi referensi makna. Bila mengadaptasi geometri pihak lain, catat asal, versi, lisensi, perubahan dan atribusi; jangan menganggap hasil adaptasi otomatis berlisensi ISC.
4. Jangan mencampur glyph Material/Font Awesome secara ad hoc di satu komponen. Jangan sekadar menambahkan stroke pada path filled untuk mengklaim sudah seragam. Jika custom belum disetujui, gunakan fallback netral + label lengkap; jangan memakai simbol yang bermakna salah.
5. Registry presentasi berisi key semantik, label Indonesia, sumber aset/versi/lisensi, ukuran, token warna, dan fallback. Registry **tidak mengubah enum API, kategori database, filter bisnis, validasi, query, role atau status verifikasi**.
6. React memakai named import yang sudah ada dan subset SVG khusus. Marker memperoleh SVG dari allowlist lokal yang sama; jangan memasukkan HTML/SVG dari judul, kategori mentah, atau payload API ke `divIcon`.
7. Flutter nantinya mengonsumsi subset SVG yang sama melalui `flutter_svg` existing. Port komunitas Lucide hanya alternatif bila kompatibilitas, geometri, lisensi dan ukuran rilis dibuktikan. Tidak perlu memasang dependency baru semata-mata untuk mencapai kesamaan bentuk.

## 6. Spesifikasi iconography system lintas platform

Semua nilai berikut **usulan untuk disetujui**, belum diterapkan.

| Elemen | Standar |
|---|---|
| Grid dan bentuk | viewBox 0 0 24 24; outline; round cap/join; proporsi asli library. Jangan stretch/crop. Hindari rincian yang hilang di ukuran 20 |
| Stroke | 2 unit pada grid 24; skala proporsional normal (20 → sekitar 1.67; 24 → 2; 32 → sekitar 2.67). Jangan mencampur stroke optik 1.2/2/3 pada deretan sama. Optical adjustment hanya sebagai varian terdokumentasi dan diuji; SVG Flutter mengikuti skala yang sama |
| Ukuran inline | 16 hanya metadata sekunder/dekoratif berlabel, bukan kontrol kecil mandiri; 20 untuk tombol/form/toolbar/sidebar; 24 untuk nav Android dan marker; 32 untuk kategori/empty-state; ukuran lain hanya pengecualian beralasan |
| Area interaksi | Web minimal internal 44×44 CSS px untuk kontrol mandiri; Android 48×48 logical px/dp. Gambar ikon dapat tetap 20/24. Marker/touch target tidak boleh membesar dengan saling menutupi tanpa penanganan overlap |
| Spasi dan label | Jarak ikon-teks 8; 4 untuk metadata padat. Label memakai Inter sesuai role tipografi Gate 5, bukan font ikon; teks tetap dapat diperbesar. Hindari ikon wajib diberi label yang hanya muncul saat hover |
| Outlined/filled | Ikon aplikasi outline sebagai default pada seluruh platform. Selected memakai container, indikator dan label semibold; jangan mengisi path Lucide menggunakan fill secara paksa. Indikator native checkbox/radio/switch/progress dan kontrol bawaan map menjadi pengecualian terdokumentasi |
| Warna | `currentColor` di React; tint berdasarkan token yang sama di Flutter. Ikon fungsional minimal 3:1 terhadap latar bersebelahan; teks normal minimal 4.5:1. Uji light/dark/high contrast pada latar aktual, bukan pada hex terpisah |
| Dekoratif | SVG pendamping teks/label kontrol dikeluarkan dari accessibility tree (`aria-hidden` / `ExcludeSemantics`). Jangan membacakan nama ikon Inggris dan label Indonesia dua kali |
| Ikon sebagai kontrol | Nama menjelaskan tindakan: “Tutup dialog”, “Cari”, “Gunakan tema gelap”, “Tampilkan kata sandi”, “Lokasi saya”. Pakai elemen Button/IconButton yang benar; state expanded/pressed/selected mengikuti fungsi existing |
| Status dan notifikasi | Bedakan kategori, kondisi kejadian, status verifikasi, status pengiriman, dan tingkat peringatan. `ShieldCheck`/`CircleCheck` tidak boleh menyatakan wilayah aman. Lonceng bukan bukti notifikasi telah dikirim; sirene bukan bukti SOS diterima |
| Gerak | Tidak ada berkedip/pulse untuk menarik perhatian. Spinner hanya ketika proses benar berlangsung; hormati reduced motion dan sertakan teks status. Tidak ada animasi yang mengarang status real time |
| Logo | Gunakan master final secara terpisah; jangan mengambil potongan logo menjadi ikon bencana, mewarnai ulang, menambah stroke, memotong, atau mengganti identitasnya |

Patokan aksesibilitas: [W3C non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html), [use of color](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html), [non-text content](https://www.w3.org/WAI/WCAG22/Understanding/non-text-content.html), [target size minimum](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html), dan [Android touch target](https://support.google.com/accessibility/android/answer/7101858?hl=en). Standar internal 44 web tidak disalahartikan sebagai angka minimum WCAG 2.2 AA: SC 2.5.8 menetapkan 24 CSS px dengan pengecualian yang dijelaskan W3C.

### Warna yang dipertahankan

Sumber nilai: `src/styles/tokens.css`. Warna brand tetap `#0F6674`, `#243B53`, `#F4B860`; pemakaian ikon mengikuti role semantik light/dark, bukan seluruh ikon dipaksa teal atau amber. Inter dan keputusan Gate 3–5 tetap berlaku.

| Role | Light | Dark | Penggunaan |
|---|---|---|---|
| Teks/ikon utama | #172B35 | #EDF5F7 | Kontrol dan ikon netral |
| Sekunder | #475B65 | #B4C7CF | Metadata tanpa mengurangi kontras yang dibutuhkan |
| Aksi primary | #0F6674 | #7DD8DF | Interaksi; ikon di tombol filled memakai token on-primary |
| Success | #166534 | #86EFAC | Operasi sukses yang benar-benar terkonfirmasi |
| Warning | #854D0E | #FDE68A | Perhatian sesuai label/status |
| Danger | #B42318 | #FDA29B | Error/aksi destruktif/peringatan sesuai konteks |
| Info/focus | #1D4ED8 | #93C5FD | Informasi dan fokus sesuai role; gunakan token fokus existing |
| Disabled | #52636B | #B0BEC5 | Hanya kontrol yang benar-benar disabled |
| Banjir | #1D4ED8 | #93C5FD | Kategori, bukan tingkat bahaya |
| Gempa | #6D28D9 | #C4B5FD | Kategori |
| Kebakaran | #9A3412 | #FDBA74 | Kategori |
| Gunung api | #9D174D | #F9A8D4 | Kategori |
| Longsor | #713F12 | #EAC59A | Kategori |
| Bantuan/lainnya | #334155 | #CBD5E1 | Makna dibedakan melalui simbol dan teks |

Tsunami sudah muncul pada Flutter; belum ada token kategori khusus yang disetujui pada React. Jangan menciptakan warna atau kategori backend baru pada tahap ikon. Usulkan fallback `map-other` + simbol tsunami berbeda dan label lengkap sampai token ditetapkan melalui review. Hijau success tidak dipakai untuk kategori gunung api, dan amber accent tidak digunakan sebagai tinta kecil di atas putih tanpa pengujian kontras.

### Kontrak marker dan legenda

| Konsep | Simbol usulan | Penerapan |
|---|---|---|
| Banjir | Lucide `Waves` + label; custom banjir bila hasil uji menuntut | Marker, legenda, filter, panduan memakai registry sama |
| Gempa bumi | Custom retakan tanah/struktur dengan penanda getaran yang sederhana | Bukan `Mountain`, ECG/heartbeat, atau ikon kesehatan |
| Kebakaran | Lucide `Flame` | Pertahankan makna dan bentuk utama |
| Gunung api | Custom kerucut gunung dengan erupsi yang terbaca kecil | Dibedakan jelas dari gunung umum/gempa |
| Tanah longsor | Custom lereng dengan massa/batuan bergerak | Bukan `Wind` |
| Tsunami, bila fitur existing memerlukannya | Custom gelombang menggulung/pesisir | Tidak menggunakan bentuk yang sama dengan banjir |
| Lokasi bantuan/posko | Lucide `Building2` + label fungsi dari data | Tidak diasumsikan rumah sakit, tersedia/aman, atau jalur evakuasi |
| Kategori tak dikenal | `TriangleAlert` + “Jenis belum diklasifikasikan” / label data yang aman | Bukan fallback erupsi atau status aman |
| Lokasi perangkat | Titik/crosshair terpisah | Selalu label “Lokasi perangkat Anda”; tidak menyatakan aman |

Marker: simbol 24 di backing solid bertema; badan visual sekitar 40; target web sekurangnya 44 dan Android 48 tanpa overlap target tak terkendali. Pertahankan anchor/tip geometris yang tepat terhadap koordinat; jangan memindahkan titik kejadian saat memperbesar target. Legenda menggunakan **path, warna, dan label kategori yang identik**, ukuran simbol dapat 20 untuk baris berlabel. Warna kategori tidak berubah menjadi merah/hijau berdasarkan seleksi atau tebakan risiko.

Selected: ring/indikator di luar badan marker dan state programatik, bukan sekadar ganti warna atau menutupi simbol. Hover/focus/selected diuji pada basemap terang/gelap dan tile gagal dimuat. Nama kontrol mengandung jenis dan judul lokasi; status verifikasi/waktu hanya ditambahkan dari data yang ada. Uji accessible name aktual Leaflet; jangan mengandalkan atribut `title` semata. Daftar lokasi tetap menjadi jalur alternatif lewat keyboard dan pembaca layar. Jangan menambahkan role button/tabindex tanpa memastikan event keyboard juga bekerja.

Kategori bencana, status kejadian, dan tingkat peringatan tetap terpisah. Label Waspada/Siaga/Awas untuk sumber tertentu tidak boleh disimpulkan dari warna atau ditranslasikan dari kategori secara otomatis. Ikon tidak menghitung risiko atau mengubah status backend.

## 7. Daftar dipertahankan, diperbaiki, dan diganti

| Kelompok | Keputusan |
|---|---|
| Logo final React/master | **Pertahankan persis**, termasuk proporsi dan warna; byte identity menjadi pemeriksaan regresi |
| Navigasi admin | **Pertahankan** `LayoutDashboard`, `ClipboardList`, `TriangleAlert`, `Newspaper`, `Siren`, `BookOpen`, `Phone`, `MapPinned`, `ShieldCheck`, `Users`, `Bell`, `Database`, `Settings`, `ArrowUpRight`; perbaiki ukuran/pemetaan key bila disetujui |
| Header, aksi, autentikasi | **Pertahankan** `Accessibility`, `Menu`, `X`, `Sun`, `Moon`, `ArrowRight`, `Search`, `Share2`, `Eye`, `EyeOff`, `LockKeyhole`, `LogOut`, `ImagePlus`, `FilePenLine`; fungsi, label dan callback tetap |
| Informasi, koneksi, lokasi, notifikasi | **Pertahankan** `WifiOff`, `Info`, `CircleAlert`, `Bell`, `BellRing`, `Clock`, `Clock3`, `MapPin`, `MapPinned`, `LocateFixed`, `Route`, `Radio`, `ShieldAlert`, `ShieldCheck` dalam konteks yang benar |
| Bantuan, donasi, loading, empty | **Pertahankan** `Building2`, `HeartHandshake`, `CheckCircle2`, `LoaderCircle`, `Inbox`, `Newspaper`; perbaiki skala atau state jika perlu; simbol sukses bukan jaminan keselamatan |
| Banjir dan api | **Pertahankan** `Waves` dan `Flame` sebagai default berlabel; evaluasi perbedaan banjir/tsunami sebelum bentuk final |
| Gempa/gunung api/longsor | **Ganti hanya pemakaian yang salah** `Mountain`, `Activity`, `Wind`, ECG Flutter, landscape untuk erupsi. Ikon yang sama tidak perlu dilarang bila dipakai untuk arti aslinya |
| Marker teks | **Ganti keenam glyph** dengan SVG yang sama dengan legenda |
| Alert multi-tone | **Perbaiki** fallback: `Info` untuk info/netral, `TriangleAlert` warning, `CircleCheck`/alias existing sukses, `CircleAlert` error. Tidak mengubah aturan pengumuman tanpa review |
| Badge editorial | **Perbaiki/kurangi** `Sparkles` bila tidak menambah arti; teks atau `Newspaper` sudah cukup |
| Flutter app icons yang maknanya benar | **Pertahankan makna dan perilaku**; padankan geometri ke Lucide saat fase Android. Penggantian bentuk diberi alasan kesetaraan lintas platform per occurrence, bukan replace-all |
| Kontrol native, basemap, atribusi pihak ketiga | **Pertahankan** kecuali terbukti tidak aksesibel; jangan menghapus atribusi OSM/Leaflet atau membuat fork widget hanya demi tampilan |
| Aset tak terpakai dan logo Flutter lama | **Catat/tunda**; tidak dihapus, tidak dimodifikasi pada audit. Logo lama akan diselaraskan ke master final dalam scope Flutter |

Inventaris CSV memberi keputusan per import/referensi/aset. Daftar ini adalah rencana, bukan laporan penggantian yang sudah dikerjakan.

## 8. Risiko perubahan dan migrasi bertahap

| Risiko | Mitigasi / bukti yang dibutuhkan |
|---|---|
| Makna kategori berubah atau pengguna salah mengenali simbol | Registry presentasi yang terpisah dari enum bisnis; label Indonesia; review gempa/erupsi/longsor/banjir/tsunami dalam konteks; uji pemahaman sebelum publik |
| Ikon berbeda antara web, marker, legenda, Android | Satu katalog SVG yang diberi versi; perbandingan path/asset dan review screenshot lintas platform; tidak memilih padanan berdasarkan nama saja |
| Marker bergeser/overlap setelah target diperbesar | Pertahankan koordinat dan hit-test; uji anchor, selected/focus, marker berdekatan, zoom dan list alternatif; tidak mengubah query/deduplikasi event |
| XSS melalui HTML marker / SVG asing | Hanya SVG allowlist lokal; label memakai textContent/escaping existing; tanpa external href/script/event handler; jangan menambah renderer payload arbitrary |
| Bundle membesar atau ikon gagal saat offline | Named imports; SVG lokal subset; tanpa CDN atau seluruh icon font. Bandingkan build rilis dengan toolchain dan baseline sama. Usulan budget tambahan ikon: maksimal 10 KiB gzip JS dan 50 KiB aset SVG mentah; bila melebihi, jelaskan sebelum menerima. Ini target usulan, bukan hasil ukur |
| Pengumuman pembaca layar ganda / tombol kehilangan nama | Label di kontrol induk, ikon dekoratif tersembunyi; uji keyboard, NVDA/VoiceOver web dan TalkBack Android; jangan mengubah role/live region karena sekadar berganti warna |
| Duplikasi perubahan Flutter | Semua pekerjaan Android hanya pada `rekansiaga-mobile-shared`; salinan web tidak diedit. Tetapkan proses distribusi bersama tim mobile tanpa menyalin patch dua kali |
| Lisensi/asal aset tidak jelas | Manifest sumber, versi, copyright, lisensi dan adaptasi; simpan pemberitahuan ISC/MIT/Apache/OFL/CC BY sesuai aset. Nama `material-symbols--*.svg` existing belum menjadi bukti provenance |
| Regresi auth/data | Diff hanya presentasi/ikon; role/route guard/session/approval flags/API/RLS/service/database tidak berubah. Jalankan kembali regresi Gate 7 dan pemeriksaan sumber terlindungi |

Urutan setelah rekomendasi disetujui:

1. Bekukan baseline working tree Gate 7 yang diterima, bukan menganggap HEAD Git sudah berisi seluruh hasilnya. Catat hash dan hasil pemeriksaan, tanpa reset perubahan existing.
2. Finalkan katalog dan contact sheet ikon pada 16/20/24/32 di light/dark/high contrast, terutama simbol khusus. Konfirmasi lisensi/provenance dan semantic mapping; belum ada contact sheet baru dibuat dalam audit ini.
3. Kerjakan presentasi React secara bertahap: registry/token → marker/legenda dan kategori → alert → ukuran shared UI → pengikatan ikon navigasi. Pertahankan fungsi, data, query dan route yang ada. Perubahan safety content yang mengubah behavior ditangani melalui scope yang disepakati, bukan disisipkan sebagai refactor ikon.
4. Validasi React terhadap baseline Gate 7, simpan before/after; perubahan visual yang memang disetujui dijelaskan, bukan dipaksakan pixel-identik dengan baseline.
5. Lanjut **Flutter Android Design Integration** di repository utama: geometri sama, token Gate 3–5 dan Inter, pemakaian master logo final, target sentuh/semantics, serta penyelesaian temuan keselamatan yang disetujui. Jangan membuat aplikasi/salinan Flutter baru.
6. Lakukan pengujian aksesibilitas/usability, pengujian perangkat dan offline, serta konsolidasi dokumentasi akhir. Deployment tetap memerlukan keputusan tersendiri.

Rollback direncanakan per kelompok perubahan presentasi, dengan diff/patch terhadap snapshot kerja yang disepakati. Jangan menggunakan `git reset --hard` atau membuang pekerjaan Gate 7 yang belum dikomit. Tidak membuat commit/branch/deployment selama audit.

## 9. Acceptance criteria

### Sebelum implementasi dimulai

- [ ] Pemilik menyetujui hasil audit dan **Lucide sebagai library utama** beserta pengecualian subset SVG bencana.
- [ ] Pemilik menerima matriks keep/improve/replace, ukuran/stroke/style/warna, dan prinsip marker = legenda = kategori lintas platform.
- [ ] Scope membatasi pekerjaan pada presentasi; tidak ada persetujuan implisit terhadap perubahan API/database/auth/security, dependency baru, commit atau deployment. Bila dependency baru akhirnya diperlukan, ajukan kebutuhan konkretnya sesuai persetujuan pemilik.
- [ ] Baseline regresi Gate 7 dan source Flutter utama dicatat; working tree existing aman. S-01 dan temuan keselamatan lainnya tetap masuk daftar terbuka dan menjadi syarat penggunaan publik.
- [ ] Rencana validasi, provenance/lisensi, katalog visual, dan budget ukuran disepakati. Simbol custom belum dianggap final hanya dari deskripsi teks dalam dokumen ini.

### Syarat penerimaan implementasi kelak

- [ ] Semua occurrence aktif memiliki key, makna, label dan asal aset yang tercatat; pengecualian native/legacy jelas. Tidak ada replace-all tanpa alasan.
- [ ] Seluruh kategori memakai path yang sama pada filter/kartu/marker/legenda dan Flutter; gempa, erupsi, longsor serta tsunami/banjir dapat dibedakan. Tidak ada karakter teks sebagai glyph kategori marker aktif.
- [ ] Ukuran/stroke/style konsisten; light/dark/high contrast lulus kontras yang relevan; label tetap terbaca pada zoom web 200%, reflow 320 CSS px, dan skala teks Android sampai 200% tanpa hilangnya aksi penting.
- [ ] Kontrol icon-only punya accessible name Indonesia; keyboard, focus-visible, selected/pressed/expanded state, dan urutan fokus benar. Tidak ada nama ganda SVG+label. Target internal web 44 dan Android 48 terpenuhi atau pengecualian ditinjau secara eksplisit.
- [ ] Marker tetap pada koordinat sama, anchor benar, hit target tidak ambigu; focus dan Enter/Space bekerja sesuai role; daftar alternatif tetap tersedia. Basemap gagal tidak menghilangkan label/status data atau menyiratkan aman.
- [ ] Status kejadian, verifikasi, peringatan dan pengiriman tetap mengikuti data existing; kosong/error/stale tidak berubah menjadi sukses/aman. SOS tidak diklaim terkirim hanya karena ikon berubah.
- [ ] Temuan S-01 diperbaiki dan diverifikasi sebelum publik; tidak ada skor “Aman 68%” statis atau janji analisis risiko tanpa implementasi/sumber yang sah.
- [ ] Tidak ada perubahan source business/API/database/auth/security atau flag akses tanpa persetujuan khusus; perlindungan source Gate 7 tetap lulus.
- [ ] Lint/build dan seluruh 37 pemeriksaan regresi lokal baseline tetap lulus; 100 pemeriksaan route (25×4 viewport) dan 16 interaksi dipertahankan, screenshot visual yang relevan diperbarui secara sengaja; pengujian ikon menambah cakupan marker bermakna, semantics dan kategori tanpa menulis data cloud.
- [ ] Pengujian Android analyze/test/build rilis, TalkBack, target sentuh, pembesaran teks, light/dark/high contrast dan offline diselesaikan pada fase Android. Hasil itu belum ada pada audit ini.
- [ ] Uji pemahaman simbol dilakukan pada pengguna representatif, termasuk pembaca awam dan kebutuhan aksesibilitas; catat salah tafsir per kategori. Jangan menerima simbol custom hanya karena terlihat rapi.
- [ ] Ukuran tambahan diukur terhadap baseline dengan toolchain sama; tidak ada library/font penuh atau permintaan jaringan ikon baru tanpa alasan. Semua lisensi dan notice disertakan.
- [ ] Master/logo React tetap berhash identik; Android memakai master yang disetujui tanpa perubahan identitas. Tidak ada redesign logo, favicon, atau adaptive icon terselubung.

## 10. Baseline yang dipertahankan

Sumber: [summary Gate 7](../qa/gate7-react/summary.json) dan [laporan Gate 7](../GATE-7-REACT.md).

| Validasi existing | Hasil yang dicatat sebelumnya |
|---|---|
| Lint / build React | PASS / PASS dengan peringatan chunk >500 kB existing |
| Regresi lokal | 37/37 |
| Route browser | 100 pemeriksaan, 25 route × 320/390/768/1440 |
| Interaksi browser | 16 |
| Screenshot | 11 |
| Pasangan kontras | 36 |
| Logo byte-identik | true |
| Protected source unchanged | true |
| Cloud writes / deployment | 0 / false |
| Flutter diubah oleh Gate 7 | false |

Itu hasil baseline existing yang dibaca ulang, **bukan seluruh tes dijalankan ulang dalam audit**. Browser Gate 7 memakai intersepsi lokal, sehingga bukan bukti integrasi/backend produksi. Audit tidak mengubah artefak validasi tersebut.

Fingerprint read-only sebelum penulisan laporan, mencakup source/aset/script/backend dan konfigurasi yang dipilih (bukan seluruh Git tree): React 398 berkas, SHA-256 agregat `f9baae3721943f528e8947f9b2bf48dfa68bd738b07155734d09dadb1348a63d`; Flutter 100 berkas, SHA-256 agregat `93908fe325aa0dde0ad69274ad0274bff87bbac658148d7c2e8922b45b73ebe4`. Verifikasi akhir audit membandingkan ulang fingerprint ini. Dokumen baru dikecualikan dari fingerprint kode tersebut.

Hasil verifikasi akhir: **kedua fingerprint tetap sama**. Perbandingan status Git sebelum/sesudah hanya menambahkan empat dokumen dalam direktori `docs/iconography`; tidak ada status existing yang hilang atau berubah. Repository Flutter tetap bersih. Tidak menjalankan ulang lint/build karena tidak ada perubahan source; hasil Gate 7 dibaca sebagai baseline, bukan dilaporkan sebagai pengujian baru.

**Keputusan yang diminta sekarang:** evaluasi audit, pilihan Lucide, aturan simbol khusus, spesifikasi dan urutan migrasi. Implementasi tetap belum dimulai.
