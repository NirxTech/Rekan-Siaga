# Gate 6 — Prototype & Evaluation

Tanggal: 8 November 2026. Status: **artefak selesai dibuat dan siap ditinjau pemilik**. Gate 6 belum dianggap ACC. Gate 7 belum diberikan.

## Hasil yang tersedia

- Lima entry HTML: galeri, Website Publik, Dashboard Admin, Android, komponen.
- 24 screenshot browser aktual, termasuk desktop, mobile, dark, peta, detail, error form, dialog, akses ditolak, offline, dan pembesaran teks.
- Inter lokal, ikon Lucide existing, serta salinan master logo yang byte-identik.
- Seluruh tujuh menu publik, tiga belas menu admin, dan lima tab utama Android dipertahankan dalam pemetaan navigasi.
- Detail fitur dan tingkat cakupan terdapat pada [FEATURE-TRACEABILITY.md](FEATURE-TRACEABILITY.md).

Preview Android memakai HTML sebagai media review visual. Tidak ada APK, Flutter runtime, atau implementasi aplikasi yang dibuat. Prototype memuat alur representatif; shell modul bukan klaim seluruh CRUD telah selesai dirancang.

## Bukti pemeriksaan aktual

Sumber hasil: [browser-report.json](browser-report.json). Pemeriksaan dilakukan dengan Chrome headless di Windows, menggunakan server loopback sementara dan pembukaan file HTML langsung. Server dan browser QA ditutup setelah pengujian.

| Pemeriksaan | Hasil aktual | Batas makna |
|---|---|---|
| Pemeriksaan browser terprogram | 176/176 lulus | Hitungan mencakup assertion per layar/viewport, aset, target dan pasangan warna; bukan jumlah skenario pengguna |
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

Sebanyak 28 pasangan warna utama dihitung ulang dari token yang benar-benar dirender, untuk light dan dark mode. Rasio teks terendah pada pasangan yang diperiksa **5.45:1**; kontrol/fokus terendah **3.55:1**. Nilai lengkap ada pada laporan JSON. Target pemeriksaan masing-masing 4.5:1 dan 3:1.

Pemeriksaan pasangan token tidak mencakup semua kemungkinan overlay, basemap, foto, warna pada master logo, atau state produksi. Logo tidak diubah untuk menyesuaikan kontras UI. Tidak ada klaim kelulusan WCAG 2.2 AA seluruh aplikasi.

## Evaluasi visual terhadap identitas

1. **Website publik:** headline, navigasi, dan tindakan utama memakai teal Gate 3; informasi kejadian mempertahankan sumber, waktu, dan label yang dapat dibaca tanpa warna.
2. **Admin:** warna dan font sama; susunan memakai sidebar, tabel, filter, serta panel detail yang mengikuti konteks kerja. Tidak menambahkan grafik atau statistik operasional yang tidak ada.
3. **Android:** lima tab existing tetap terlihat; konten dapat digulir di dalam bingkai dengan navigasi di bagian bawah. Akses ke pemantauan, panduan, darurat, laporan saya, dan staf tetap tersedia dari Beranda.
4. **Logo:** bentuk, warna, efek, komposisi, dan proporsi master dipertahankan. Hash SHA-256 master dan salinan sama: `9e91c8f01318fc1a03ab30804eb745f3e6d1cf0a896644d3e6e49b307b9b6a5a`.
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
