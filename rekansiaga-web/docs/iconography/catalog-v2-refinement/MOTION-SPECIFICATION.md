# Icon Motion Specification — RekanSiaga prototype v2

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

Bundle preview resmi memuat seluruh keluarga Lucide: **947,889 byte mentah, 106,832 byte gzip** berdasarkan pengukuran berkas lokal. Hanya dua ikon yang digunakan, tetapi bundle tidak di-tree-shake. Ini kompromi eksplisit untuk preview vanilla offline, **bukan paket yang direkomendasikan disalin penuh ke aplikasi**.

Apabila kelak disetujui untuk React, evaluasi import spesifik `@animateicons/react/lucide`, dependency Motion yang sesuai, notice lisensi, ukuran bundle rilis, cleanup, state hasil operasi, dan reduced motion. Jangan memasang package saat ini atau menganggap penggunaan bundle preview sebagai persetujuan dependency aplikasi. Android baru mengikuti perilaku yang disetujui pada tahap integrasi, tanpa memaksakan runtime web ke Flutter.

Sumber primer: [AnimateIcons Vanilla README](https://github.com/Avijit07x/animateicons/blob/main/vanilla/README.md), [MIT upstream](https://github.com/Avijit07x/animateicons/blob/main/LICENSE), [third-party notices](https://github.com/Avijit07x/animateicons/blob/main/THIRD_PARTY_NOTICES.md), [W3C Animation from Interactions](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html). SC 2.3.3 tersebut Level AAA; preview ini tidak diklaim tersertifikasi WCAG hanya dari pengujian otomatis.

Rekaman sumber/versi/hash: `vendor/animateicons/provenance.json`. Tiga screenshot state nyata ada pada galeri prototype; interaksi hidup tersedia di index.html#motion dan tombol Perbarui contoh pada prototype-after.
