---
name: RekanSiaga
description: Sistem visual Web dan Android yang sudah diterapkan untuk informasi kebencanaan yang jelas dan dapat dipercaya.
colors:
  primary: "#0f6674"
  primary-hover: "#0c5360"
  primary-pressed: "#083f49"
  secondary: "#243b53"
  accent: "#f4b860"
  background: "#f7f9fa"
  background-cool: "#eff4f5"
  surface: "#ffffff"
  text: "#172b35"
  muted: "#475b65"
  border: "#d9e2e5"
  border-control: "#71838c"
  tint: "#e0f2f3"
  on-selected: "#084b57"
  focus-ring: "#1d4ed8"
  success: "#166534"
  warning: "#854d0e"
  danger: "#b42318"
  dark-background: "#101d24"
  dark-surface: "#172a33"
  dark-primary: "#7dd8df"
typography:
  display:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "3rem"
    fontWeight: 700
    lineHeight: 1.17
    letterSpacing: "-0.02em"
  headline:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "1.75rem"
    fontWeight: 700
    lineHeight: 1.25
  title:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.625
  label:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
    lineHeight: 1.4
rounded:
  sm: "0.5rem"
  control: "0.75rem"
  card: "1rem"
  dialog: "1rem"
  pill: "999px"
spacing:
  "1": "0.25rem"
  "2": "0.5rem"
  "3": "0.75rem"
  "4": "1rem"
  "5": "1.25rem"
  "6": "1.5rem"
  "8": "2rem"
  "10": "2.5rem"
  "12": "3rem"
  "16": "4rem"
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.surface}"
    rounded: "{rounded.control}"
    padding: "0.625rem 1rem"
    height: "2.75rem"
  button-primary-hover:
    backgroundColor: "{colors.primary-hover}"
    textColor: "{colors.surface}"
    rounded: "{rounded.control}"
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text}"
    rounded: "{rounded.control}"
    padding: "0.625rem 1rem"
    height: "2.75rem"
  button-danger:
    backgroundColor: "{colors.danger}"
    textColor: "{colors.surface}"
    rounded: "{rounded.control}"
    padding: "0.625rem 1rem"
    height: "2.75rem"
  card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text}"
    rounded: "{rounded.card}"
    padding: "1.5rem"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text}"
    rounded: "{rounded.control}"
    padding: "0.625rem 0.75rem"
    height: "2.75rem"
  badge-primary:
    backgroundColor: "{colors.tint}"
    textColor: "{colors.on-selected}"
    rounded: "{rounded.pill}"
    padding: "0.25rem 0.625rem"
---

# Design System: RekanSiaga

## Overview

**Creative North Star: "Kejelasan Siaga"**

Sistem yang sudah disetujui terasa tenang, jelas, dan tepercaya. Hirarki teks, permukaan yang terang, dan aksen Teal RekanSiaga membantu orang menemukan informasi, asal data, status, serta tindakan berikutnya. Komponen dibuat jelas dan mudah dipindai; ornamen tidak boleh mengganggu informasi keselamatan.

Dokumen ini merekam implementasi React dan Flutter pada 24 November 2026, bukan usulan redesign. Frontmatter mencatat token visual bersama yang terlihat di source; nilai Web bersumber dari `../rekansiaga-web/src/styles/tokens.css`, sedangkan padanan Android berasal dari `lib/core/theme/app_theme.dart`. Perbedaan perilaku platform dijelaskan di bawah dan tidak dianggap sudah setara hanya karena tokennya sama.

**Key Characteristics:**

- Latar abu dingin, permukaan putih, teks gelap, dan aksen teal yang terarah.
- Kartu berbingkai halus; bayangan hanya membantu pemisahan.
- Informasi sumber, waktu, cakupan, dan status disajikan sebagai teks yang dapat dipindai.
- Web memakai pola responsif browser; Android memakai komponen dan navigasi Material 3.

## Colors

**Teal RekanSiaga** adalah warna aksi dan penanda terpilih. Biru gelap menopang identitas, sedangkan emas dipakai terbatas sebagai aksen. Netral dingin memberi ruang baca bagi konten dan status.

### Primary

- **Teal RekanSiaga** (`primary`): tombol utama, tautan, ikon penting, dan penekanan judul. `primary-hover` dan `primary-pressed` adalah respons interaksi Web.
- **Teal pilihan** (`tint`, `on-selected`): latar dan teks navigasi aktif, badge primer, serta permukaan penekanan ringan.

### Secondary

- **Biru identitas** (`secondary`): warna brand sekunder dalam token Web dan skema Flutter.

### Tertiary

- **Emas aksen** (`accent`): aksen identitas, bukan pengganti warna status peringatan.

### Neutral

- **Latar dingin** (`background`, `background-cool`) dan **permukaan putih** (`surface`): pemisahan halaman dan konten.
- **Teks utama** (`text`), **teks pendukung** (`muted`), **garis halus** (`border`), dan **batas kontrol** (`border-control`): hirarki baca serta batas input/kartu.
- **Fokus biru** (`focus-ring`): outline fokus Web yang terlihat jelas dan tidak bergantung pada warna primer.
- **Status** (`success`, `warning`, `danger`): dipakai bersama label dan penjelasan, bukan sebagai satu-satunya pembeda.
- **Tema gelap** (`dark-background`, `dark-surface`, `dark-primary`): varian yang ada pada token Web dan `AppTheme.dark`. Web dapat memilih tema gelap; Android saat ini menetapkan `ThemeMode.light`, sehingga tema gelap Android belum menjadi perilaku runtime publik.

**The Source Before Color Rule.** Warna status tidak membuktikan otoritas atau keamanan. Pertahankan label sumber, waktu, cakupan, dan keadaan data ketika memakai warna status.

## Typography

**Display Font:** Inter, dengan fallback `system-ui, sans-serif` di Web. Flutter memakai `GoogleFonts.inter()` melalui `AppTheme`.

**Character:** Geometris dan bersih, dengan judul tebal untuk orientasi cepat dan teks isi yang cukup lapang untuk membaca informasi kebencanaan.

### Hierarchy

- **Display** (`display`): judul hero publik Web; ukuran ini bukan ukuran default semua layar.
- **Headline** (`headline`): judul halaman dan bagian utama; Web juga memakai `clamp()` agar judul mengikuti lebar layar. Android memakai `headlineMedium` 28sp dan `headlineSmall` 24sp.
- **Title** (`title`): judul kartu atau kelompok konten; Android memakai `titleLarge` 20sp dan `titleMedium` 17sp.
- **Body** (`body`): teks baca utama. Android memakai `bodyLarge` 16sp, `bodyMedium` 14sp, dan `bodySmall` 13sp dengan tinggi baris tersendiri.
- **Label** (`label`): tombol, navigasi, metadata, dan field. Navigasi bawah Android memakai label 12sp; Web memakai skala 0.875rem untuk banyak kontrol.

**The Readable Status Rule.** Gunakan hierarki teks untuk membedakan judul, isi, dan metadata; jangan membuat label asal data atau waktu pembaruan kalah oleh dekorasi.

## Layout

Web memakai kontainer maksimum 75rem dengan margin otomatis, grid dua/tiga kolom, dan ritme spasi 0.25–4rem yang tercatat di frontmatter. Header publik berubah menjadi menu pada lebar di bawah 75rem; grid dan kontainer merapat di bawah 50rem; susunan sempit satu kolom dipakai di bawah 30rem. Dashboard Admin memakai sidebar 16.5rem pada layar lebar dan menu yang dapat dibuka pada lebar di bawah 50rem. Tabel Admin boleh bergulir horizontal.

Android memakai `SafeArea`, `Scaffold`, `ListView`, padding halaman 20dp, sela bagian 24dp, dan padding kartu dasar 16dp dalam `AppTheme`. Beberapa layar memakai `LayoutBuilder` atau ukuran setempat untuk mengatur susunan; ini belum merupakan satu grid tablet global. Navigasi publik memakai `NavigationBar` Material 3 dengan lima tujuan dan tinggi 76dp. Pemantauan, panduan, SOS, serta detail dibuka sebagai rute terpisah.

Kesetaraan Web–Android berarti fungsi dan representasi data yang diizinkan memiliki makna yang sama, bukan menyalin komposisi piksel. Web menampilkan tujuh tujuan publik di header dan rute Admin; Android menampilkan lima tujuan utama di bilah bawah serta pintasan/rute tambahan. Router Flutter saat ini mengalihkan rute staf dan Admin ke beranda, sehingga alur review staf Android tidak boleh ditulis sebagai fitur yang sudah aktif.

## Elevation & Depth

**Berlapis lembut; bayangan hanya membantu pemisahan.** Web memakai kartu berbatas sebagai keadaan dasar, bayangan kartu ringan (`0 6px 14px rgb(17 24 39 / .07)`) pada komposisi tertentu, dan bayangan dialog (`0 24px 64px rgb(17 24 39 / .18)`) untuk lapisan modal. Android memakai `CardTheme` dengan elevasi nol dan garis `outlineVariant`; `AppBar`, `NavigationBar`, dan permukaan dialog juga bertumpu pada perbedaan warna/tonal.

**The Quiet Layer Rule.** Pertahankan batas dan tonal sebagai pemisah utama; pakai bayangan hanya bila lapisan perlu terbaca lebih jelas.

## Shapes

Kontrol Web membulat lembut (`control`), kartu dan dialog lebih lapang (`card`, `dialog`), dan badge/filter dapat berbentuk pil (`pill`). Android memadankan field dan tombol pada 12dp, kartu pada 16dp, dialog pada 20dp, dan lembar bawah pada sudut atas 24dp. Perbedaan ini adalah adaptasi komponen Material, bukan token Web yang wajib disalin 1:1. Border tipis menjaga bentuk permukaan tanpa ornamen tambahan.

## Components

### Buttons

Tombol utama Web memakai teal, teks putih, tinggi minimum 2.75rem, radius kontrol, dan padding mendatar 1rem. Variannya meliputi secondary, ghost, dan danger; hover/pressed punya warna tersendiri, tekan memberi skala 0.98, serta disabled memakai warna netral yang jelas. Android memakai `FilledButton`, `OutlinedButton`, dan varian tonal Material dengan tinggi minimum 48–52dp dari tema; beberapa layar memberi gaya lokal.

### Badges and Chips

Badge Web berbentuk pil dengan nada neutral, primary, success, warning, dan danger. Filter Web juga memakai tombol pil. Android memakai `ChoiceChip` untuk beberapa filter dan chip/status setempat. Teks badge harus tetap menyebut statusnya; warna hanya mempercepat pemindaian.

### Cards and Containers

`Card` React mempunyai padding kecil/sedang/besar 1/1.5/2rem dengan permukaan putih, garis halus, dan radius kartu. Android memakai `CardTheme` 16dp, elevasi nol, serta padding konten yang dipilih per layar. Kartu ringkasan, pemantauan, sumber resmi, dan keadaan kosong mengikuti pola judul–isi–metadata–aksi sesuai kebutuhan datanya.

### Inputs and Fields

Field Web menggunakan label, hint/error terkait secara semantik, tinggi minimum 2.75rem, batas kontrol, dan outline fokus global 3px. Android memakai `InputDecorationTheme` terisi dengan padding 16dp, radius 12dp, fokus primer 2dp, dan error merah. Keduanya memberi kondisi disabled dan error yang dapat dibaca.

### Navigation

Web memakai header publik, penanda aktif bertint, menu responsif, breadcrumb pada halaman dalam, serta sidebar Admin. Android memakai bilah navigasi bawah Material dengan indikator primer dan label yang selalu tampil; perpindahan ke halaman dalam memakai router serta Back sistem. Penanda tujuan aktif harus tetap terlihat melalui bentuk/latar dan teks.

### Dialogs and Notices

Dialog Web berlebar maksimum 34rem, latar permukaan, overlay gelap, bayangan terarah, dan bagian header–body–footer. Android memakai dialog Material dan bottom sheet dengan drag handle. Notice dan state loading/kosong/error memberi judul serta penjelasan tindakan yang benar; tidak boleh menyamakan data belum tersedia dengan kondisi aman.

### Motion System

Web dan Flutter berbagi skala micro 160ms, panel 240ms, page 320ms, serta easing `(0.2, 0.7, 0.2, 1)`. Web menyediakan transisi rute, reveal, state, collapse, list, dan modal melalui `MotionComponents.tsx`; Flutter menyediakan `MotionReveal`, `MotionSwitcher`, dan `MotionExpansion`. Gerak masuk singkat memakai opacity/pergeseran kecil; pergantian state memakai fade; disclosure mengikuti tindakan pengguna. Web mematikan animasi saat preferensi reduced motion aktif; Flutter memakai `MediaQuery.disableAnimationsOf(context)` pada pembungkus motion tersebut. Jangan menganggap setiap animasi lokal di seluruh aplikasi sudah diaudit oleh sistem ini.

## Do's and Don'ts

### Do:

- **Do** ambil warna, tipografi, radius, dan spasi berulang dari token Web atau `AppTheme` Flutter sesuai platformnya.
- **Do** bedakan OFFICIAL, OBSERVATION, ANALYSIS, TEST, dan OPERATOR_DECISION melalui label sumber/status yang terlihat, beserta waktu dan kualitas bila relevan.
- **Do** pertahankan fokus, skala teks, keadaan loading/error/offline/stale, serta preferensi reduced motion sesuai kemampuan platform yang ada.
- **Do** periksa Web dan Android terhadap kontrak serta makna data yang sama saat mengembangkan fitur lintas platform.

### Don't:

- **Don't** menambah ornamen yang mengganggu informasi keselamatan.
- **Don't** memakai warna, kesegaran data, atau animasi sebagai klaim akurasi maupun kewenangan resmi.
- **Don't** menganggap tema gelap Android, alur staf Android, atau integrasi Cloud sudah aktif hanya karena token, layar, atau kode lokalnya tersedia.
- **Don't** mengganti komponen native Android dengan tiruan pola navigasi Web demi kesamaan visual literal.
