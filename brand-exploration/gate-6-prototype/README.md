# RekanSiaga — Gate 6 Prototype & Evaluation

Artefak review lokal, 8 November 2026. Gate 2–5 menjadi acuan. Bukan aplikasi operasional atau implementasi Gate 7.

## Membuka preview

Buka **dist/index.html** dengan Chrome/Edge. Seluruh aset lokal, termasuk font Inter dan logo. Tidak memerlukan server, akun, instalasi, atau koneksi layanan.

- `dist/public.html`: Website Publik.
- `dist/admin.html`: Dashboard Admin.
- `dist/android.html`: rancangan Android dalam browser, bukan APK atau Flutter runtime.
- `dist/components.html`: komponen, warna, tipografi, dan sampel ukuran logo.
- `screenshots/`: visual statis dari browser untuk diperiksa langsung.
- `screenshots/index.html`: galeri 24 screenshot; klik gambar untuk ukuran penuh.
- `evaluation/index.html`: ringkasan evaluasi yang dapat dibaca langsung di browser.
- `evaluation/EVALUATION.md`: hasil evaluasi dan batas verifikasi.
- `evaluation/FEATURE-TRACEABILITY.md`: pemetaan fitur ke source existing.
- `evaluation/USABILITY-PROTOCOL.md`: protokol uji mahasiswa dan lembar pencatatan.
- `evaluation/browser-report.json`: hasil pemeriksaan browser aktual setelah QA.
- `evaluation/logo-integrity.json`: bukti hash master dan salinan logo.

## Cara meninjau

1. Mulai dari galeri dan pilih platform.
2. Jelajahi navigasi, detail, formulir draf, filter, marker peta, dan dialog pemeriksaan.
3. Gunakan **Tema** untuk light/dark. Gunakan **Kondisi** untuk loading, empty, error, offline, data lama, hasil pengiriman contoh, pengiriman belum pasti, akses ditolak, dan sesi berakhir. Kondisi akses hanya relevan pada admin; hasil pengiriman pada laporan. Kondisi pengambilan data berlaku pada area data representatif.
4. Gunakan keyboard Tab/Shift+Tab, Enter/Space, serta Escape pada dialog. Coba pembesaran dan lebar jendela kecil.
5. Catat umpan balik per platform, halaman, kondisi, serta tindakan yang tidak dipahami.

Seluruh kejadian, waktu, jumlah, artikel, wilayah, dan hasil proses berlabel contoh. Skema peta bukan geografi aktual. Tidak ada nomor darurat rekaan atau rute evakuasi otomatis.

## Batas yang disengaja

- Tidak ada API, Supabase, login, otorisasi, pembayaran, pengiriman laporan, push, lokasi perangkat, clipboard, data aktual, atau operasi tulis.
- CSP menetapkan `connect-src 'none'` dan `form-action 'none'`; tidak ada fetch/XHR/WebSocket pada prototype.
- Tidak menggunakan localStorage, sessionStorage, IndexedDB, service worker, atau cookie. Draf contoh ada di memori dan hilang saat halaman dimuat ulang.
- Layar admin dapat dijelajahi sebagai rancangan berlabel contoh, bukan sesi staf. Tidak menyimpulkan keamanan aplikasi dari navigasi prototype.
- Menu seluruh fitur existing tetap dipetakan. Modul admin di luar alur representatif mempunyai shell cakupan; CRUD lengkap tidak dipalsukan.
- Tidak ada file pada kedua repositori aplikasi yang diubah. Aplikasi dan backend tidak dijalankan untuk preview ini.

## Identitas

`dist/assets/logo-final.png` adalah salinan byte-identik `D:/Rekan Siaga/Logo-RekanSiaga/Logo RekanSiaga.png`. Tidak di-crop, diwarnai ulang, difilter, atau diubah bentuknya. Render memakai `object-fit: contain`. Sampel kecil merupakan bahan evaluasi; bukan persetujuan favicon/adaptive icon.

Font Inter v4.1 diunduh dari repositori resmi rsms/inter, disertai SIL OFL: https://github.com/rsms/inter/tree/v4.1. Ikon diekspor dari Lucide yang telah terpasang di repositori, disertai lisensi. Tidak memasang dependency.

## Persetujuan berikutnya

Gate 6 menilai rancangan dan hasil evaluasi. Kelulusan WCAG menyeluruh, hasil uji pengguna, APK, serta kelulusan keamanan backend tidak diklaim. Implementasi aplikasi memerlukan persetujuan Gate 7 yang terpisah dan mencantumkan ruang lingkup migrasinya.
