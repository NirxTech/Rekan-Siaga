# Gate 7 — Perombakan React RekanSiaga

Tanggal: **9 November 2026**. Scope: implementasi lokal Website Publik dan Dashboard Admin berdasarkan Gate 2–6. Audit/standarisasi ikon menyeluruh dan penyelarasan Flutter merupakan tahap berikutnya sesuai urutan pemilik.

## Perubahan

- Token Gate 3–5 menggantikan palet lama: teal untuk identitas/interaksi, warna status terpisah, kontrol dengan border yang memadai, serta light/dark mode.
- Inter variable disertakan secara lokal beserta OFL. Tidak memasang dependency atau mengubah lockfile.
- Master PNG final digunakan pada brand publik/admin/login/footer dan referensi ikon browser. Berkas disalin byte-identik; bentuk, warna, komposisi, efek, dan proporsi tidak diedit. CSS memakai `object-fit: contain`.
- Beranda mengikuti arah headline Gate 6, konteks sumber/waktu/status, tindakan utama dan hierarki yang lebih jelas. Seluruh artikel unggulan, informasi risiko yang belum tersedia, akses cepat, notifikasi, dan daftar artikel existing tetap dipertahankan.
- Panel hero produksi menjelaskan sumber/waktu/status, tanpa membawa skema peta atau data contoh Gate 6 ke aplikasi.
- Navigasi, kartu, formulir, feedback, modal, tabel dan halaman admin menggunakan fondasi bersama. Header/admin mempertahankan kontrol role dan kesiapan fitur; menu SOS tetap mengikuti flag existing.
- Tema dapat mengikuti perangkat, dipilih di dialog aksesibilitas, atau diganti lewat tombol header. Hanya preferensi tampilan yang dipersist; draf, sesi, dan kontrol privasi existing tidak diganti.
- Dialog fokus pada judul saat dibuka, menjaga navigasi Tab, memanggil callback penutupan existing saat Escape, dan mengembalikan fokus ke pemicu. Callback yang menolak penutupan ketika operasi berlangsung tetap berlaku.
- Error memakai pengumuman eksplisit; warna alert tidak otomatis menentukan urgensi. Loading mengekspos status busy. Indikator offline tidak mengklaim keberhasilan pengiriman atau kondisi aman.
- Peta memakai warna kategori sesuai token, solid backing, dan warna lokasi perangkat yang mengikuti tema. Label verifikasi tak dikenal tidak disamakan dengan verifikasi staf. Glyph/ikon kategori existing belum distandarkan pada tahap ini.

## Batas yang dipertahankan

Tidak ada perubahan pada service autentikasi, role/izin, service laporan, kontrak publikasi/privasi, API client, routing, schema/RLS/RPC, backend Supabase, dependency, atau Flutter. Tidak mengubah environment/approval flag. Tidak melakukan commit atau deployment.

`scripts/verify-gate7.mjs` membandingkan source yang dilindungi dengan HEAD serta hash logo master. Penyesuaian `PublicMap.tsx` terbatas pada presentasi warna dan label fallback; pengambilan data, geolocation opt-in, serta hubungan marker tetap existing.

## Validasi

- `npm.cmd run lint`: PASS.
- `npm.cmd run build`: PASS. Peringatan chunk JavaScript di atas 500 kB masih ada; juga sudah muncul pada baseline sebelum perubahan.
- `npm.cmd run test:stage-e`: **37/37 PASS**. Mencakup scope izin, role, validasi laporan/review, environment guard, query publik, auth lifecycle, dan enkripsi/pemulihan draf dengan mock lokal.
- `node scripts/verify-gate7.mjs`: master logo identik, source yang dilindungi tidak berubah, **36 pasangan kontras** light/dark lulus ambang yang diuji.
- `node scripts/test-gate7-browser.mjs`: pemeriksaan Chrome lokal pada 25 route × 4 lebar (320/390/768/1440 CSS px). Laporan akhir berada di `docs/qa/gate7-react/browser.json`.
- Screenshot pada [galeri hasil React](qa/gate7-react/index.html) berasal dari React aktual dengan data sintetis berlabel TEST LOCAL. Data tersebut hanya di harness QA, bukan sumber bisnis aplikasi.

Suite lama diperbarui pada sisi pengujian: mock resolver media untuk isolasi unit; fixture masa berlaku/rute peringatan agar valid; dependensi presentasi yang baru dipakai halaman review; serta pengujian status invalid yang diselaraskan dengan statemachine existing. Implementasi layanan dan aturan otorisasi tidak diubah untuk meluluskan tes. Pengujian reopen/return-to-unverified yang sudah ada tetap dipertahankan.

Browser QA mengintersep seluruh layanan HTTPS sebelum membuka aplikasi. Login, role dan data dalam tes adalah sintetis. Hasil ini bukan pembuktian CAPTCHA, RBAC/RLS/database live atau keberhasilan operasi Cloud.

## Membuka hasil

Galeri screenshot dapat dibuka langsung melalui `docs/qa/gate7-react/index.html`. Untuk aplikasi interaktif, dari folder `rekansiaga-web` jalankan `npm.cmd run dev`; gunakan URL lokal yang ditampilkan Vite. Aplikasi tetap memakai konfigurasi dan kesiapan layanan existing. Tidak membuka koneksi admin atau mengisi kredensial atas nama pengguna selama pekerjaan ini.

## Batas evaluasi

- NVDA/TalkBack, pengujian pengguna, kondisi jaringan/perangkat nyata, dan Flutter runtime belum diuji.
- Kontras yang dihitung merupakan pasangan token; tidak menyatakan seluruh aplikasi telah tersertifikasi WCAG AA.
- Master logo sekitar 22 MiB dipertahankan sesuai permintaan. Ini mempunyai biaya transfer/decode yang perlu diukur untuk delivery produksi; tidak mengubah master atau membuat varian baru secara otomatis.
- Seluruh modul CRUD tetap memakai komponen/kontrak existing. Verifikasi Cloud dan kesiapan fitur tetap mengikuti catatan operasional sebelumnya.

## Tahap selanjutnya

Audit dan standarisasi ikon: inventaris penggunaan Lucide/glyph, konsistensi makna kategori, ukuran, stroke, label, marker–legenda, dan kebutuhan aset browser. Setelah itu, penyelarasan Flutter Android dengan token/komponen yang telah diterapkan pada React. Tidak ada perubahan Flutter pada Gate 7 ini.
