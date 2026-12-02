# Persiapan handoff Gate 7 — belum persetujuan implementasi

Gate 2–5 telah disetujui. Gate 6 menyediakan prototype untuk ditinjau. Dokumen ini tidak mengizinkan perubahan aplikasi, backend, atau deployment.

## Keputusan yang tetap

- Nama RekanSiaga, strategi merek Gate 2, palet dan Inter Gate 3, master logo final pilihan pemilik, aturan komponen Gate 5.
- Master logo tidak diubah bentuk, warna, komposisi, proporsi, efek, maupun identitasnya. Sampel ukuran pada prototype merupakan penempatan, bukan turunan logo final baru.
- Seluruh fitur existing tetap berada dalam cakupan produk. Prototype bukan dasar menghapus fungsi atau memindahkan area staf menjadi publik.
- Business logic, kontrak API, auth, keamanan, feature flags, kesiapan integrasi dan backend tetap menjadi acuan. Tidak mengaktifkan fitur yang belum disetujui hanya untuk menyelesaikan desain.

## Urutan migrasi yang akan diajukan

1. **Baseline:** catat route, role/izin, flag kesiapan, screenshot, kontrak dan hasil pemeriksaan existing. Tentukan sumber Flutter yang resmi karena terdapat duplikasi source lintas repo.
2. **Fondasi dan shared components web:** pemetaan token, Inter lokal, penggunaan master, input/button/card/dialog/feedback. Periksa perubahan tidak bocor ke perilaku operasi.
3. **Website publik bertahap:** navigasi, informasi, pemantauan/detail, peta/daftar, laporan/pelacakan, panduan/darurat/donasi simulasi. Periksa setiap route dan state sebelum tahap berikutnya.
4. **Admin:** shell, tabel/filter, form/detail, dialog dan riwayat. Pertahankan identitas privat, lampiran terbatas, approval operator, transisi sah dan atomic audit.
5. **Flutter:** setelah sumber resmi dan ruang lingkup diotorisasi, petakan ColorScheme/TextTheme/ThemeExtension. Uji TextScaler, safe area, IME, back, izin, TalkBack dan ukuran dp pada runtime.
6. **Regresi dan review:** lint/build yang diwajibkan repo, uji fitur terarah, keyboard/AT, responsif, light/dark, performa, dan pemeriksaan keamanan sesuai scope. Catat hasil aktual, tanpa mengklaim yang belum diuji.

Tidak menambahkan dependency, memperbarui schema/RLS, mengubah Supabase target, menjalankan DML/migration, atau deploy sebagai efek samping migrasi UI. Kebutuhan di luar scope harus dibuktikan dan ditinjau tersendiri.

## Acceptance criteria minimum

- Semua tujuan navigasi existing dapat dicapai; alur utama dan akses role tidak berkurang.
- Tidak ada perubahan kontrak input/output, transisi, kontrol keamanan, batas privasi atau kesiapan fitur tanpa scope yang disetujui.
- Tidak ada fallback mock/localStorage menjadi sumber bisnis utama. Data contoh hanya milik artefak Gate 6.
- Respons sukses mengikuti konfirmasi layanan; hasil tidak pasti tidak ditampilkan sukses.
- Sumber/waktu/status tetap benar, tidak ada angka risiko otomatis atau status aman hasil kegagalan data.
- Bukti pelacakan, lampiran, profil staf dan catatan privat tidak bocor ke URL, log, atau tampilan publik.
- Semua penggunaan master logo mempertahankan identitas final. Masalah ukuran kecil diselesaikan lewat penempatan/review aset, bukan modifikasi otomatis.
- Tidak ada horizontal overflow halaman pada cakupan viewport yang disepakati; tabel/peta dapat memiliki area scroll terkontrol.
- Label, keyboard, fokus, error, status, kontras, pembesaran teks dan reduced motion diperiksa pada implementasi.
- Flutter diuji sebagai Flutter; hasil browser prototype tidak dipakai sebagai bukti runtime Android.

## Risiko dan penanganan

| Risiko | Dampak | Penanganan |
|---|---|---|
| Master PNG sekitar 22 MiB | Transfer/memori tinggi | Ukur delivery, cache, dan kebutuhan ekspor secara terpisah; jangan mengubah master tanpa keputusan |
| Hardcoded warna/typography existing | Tema tidak konsisten | Migrasi melalui primitive dan token, lalu audit pengecualian |
| Duplikasi Flutter | Perbaikan menyimpang | Tetapkan sumber resmi sebelum perubahan |
| Aturan admin tertutup oleh UI baru | Kebocoran atau tindakan tidak sah | Pertahankan guard dan pemeriksaan server, fail closed; regresi per role |
| State prototype dianggap kesiapan layanan | Kepastian palsu | Gunakan status aktual; hapus fixture dari jalur produksi |
| Offline dianggap cache sudah tersedia | Data sensitif tersimpan/label salah | Inventaris cache yang sah; tampilkan keterbatasan aktual |
| Modul shell dianggap CRUD lengkap | Migrasi kehilangan kontrol | Gunakan traceability dan rinci layar sebelum mengubah modul |

Gate 7 perlu menyatakan scope implementasi yang disetujui. Tidak ada commit, source aplikasi, backend, atau deployment yang diubah pada Gate 6.
