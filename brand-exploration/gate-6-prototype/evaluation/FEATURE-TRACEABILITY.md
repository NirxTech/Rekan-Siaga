# Pemetaan fitur Gate 6 ke aplikasi existing

Tanggal inspeksi: 8 November 2026. Pemetaan dilakukan melalui source, bukan klaim kelulusan integrasi. Kedua repositori tetap tidak diubah.

## Tingkat cakupan prototype

- **R**: layar representatif dan interaksi lokal dapat ditinjau.
- **S**: struktur dan cakupan fitur terlihat; bukan implementasi seluruh tindakan.
- **K**: ketentuan keamanan/kontrak dipertahankan sebagai batas migrasi; tidak diuji melalui prototype.

## Website publik

Sumber navigasi: `rekansiaga-web/src/app/router/navigation.ts`.
Sumber route: `rekansiaga-web/src/app/router/router.tsx`.

| Fitur / route existing | Prototype | Cakupan |
|---|---|---|
| Beranda `/` | `public.html#beranda` | R — hero, jalur utama, ringkasan kejadian, panduan, pelaporan |
| Informasi `/informasi` | `#informasi` | R — daftar bacaan contoh |
| Detail artikel `/informasi/:slug` | `#artikel-1`, `#artikel-2`, `#artikel-3` | R — judul, sumber, waktu, hirarki bacaan |
| Pemantauan `/pemantauan` | `#pemantauan` | R — filter kategori/wilayah/status dan pencarian fixture, sumber/waktu |
| Detail kejadian `/pemantauan/:id` | `#kejadian-K01`, K02, K03 | R — perkembangan, verifikasi, tingkat peringatan, riwayat |
| Peta `/peta` | `#peta` | R — skema marker dan daftar pendamping; geografi, basemap, serta lapisan produksi S |
| Laporan `/laporan` | `#laporan` | R — isian, error summary, periksa draf, dialog hasil contoh; wilayah bertingkat/CAPTCHA/gateway K |
| Pelacakan `/laporan/lacak` | `#lacak` | R — rancangan satu kode serta kode+token lama, status dan riwayat publik; verifikasi rahasia K |
| Donasi `/donasi` | `#donasi` | R — pilihan nominal dan ringkasan simulasi tanpa pembayaran |
| Panduan `/panduan` | `#panduan` | R — daftar dan kategori editorial contoh |
| Detail panduan `/panduan/:id` | `#panduan-1`, 2, 3 | R — isi contoh dan daftar periksa; isi keselamatan aktual tidak diciptakan |
| Darurat `/darurat` | `#darurat` | R/S — kontak, wilayah, SOS, lokasi bantuan; tidak ada panggilan/pengiriman |
| Peringatan wilayah | tombol Peringatan | R/S — dialog keadaan data dan ketentuan sumber/masa berlaku; tidak ada peringatan aktual |
| Akses ditolak `/403`, tidak ditemukan `*` | kondisi admin / hash tak dikenal | R — pola pesan; kontrak route aplikasi tetap dipertahankan |

Tidak ada penambahan atau penghapusan route aplikasi. Hash pada prototype hanya mekanisme berpindah gambar/layar review, bukan pengganti route produksi.

## Dashboard admin

Seluruh 13 menu dari `adminNavigation` tersedia pada sidebar. Navigasi itu merupakan daftar cakupan review, bukan sesi berwenang.

| Modul existing | Prototype | Cakupan |
|---|---|---|
| Dashboard `/admin` | `admin.html#dashboard` | R — jumlah fixture, artikel, aksi cepat, status sistem |
| Laporan masyarakat `/admin/laporan` | `#laporan` | R — tabel, pencarian kode, filter verifikasi, overflow area tabel |
| Detail laporan `/admin/laporan/:id` | `#laporan-CONTOH-R01`, R02, R03 | R — metadata, lampiran privat, pengaitan/publikasi, alasan, konfirmasi, riwayat |
| Kejadian `/admin/kejadian` | `#kejadian` | S — data kejadian, pembaruan, lokasi, pengaitan |
| Artikel `/admin/artikel` | `#artikel` | S — daftar, draf/terbit, sumber dan tanggal |
| SOS `/admin/sos` | `#sos` | S — antrean, penerimaan, lokasi, pemeriksaan |
| Panduan `/admin/panduan` | `#panduan` | S — panduan dan checklist |
| Kontak darurat `/admin/kontak-darurat` | `#kontak-darurat` | S — nomor, wilayah, sumber |
| Lokasi bantuan `/admin/lokasi-bantuan` | `#lokasi-bantuan` | S — lokasi, kategori, koordinat |
| Audit `/admin/audit` | `#audit` | S — waktu, jenis, objek, pemeriksa |
| Staf `/admin/staf` | `#staf` | S — profil, aktif, peran |
| Notifikasi `/admin/notifikasi` | `#notifikasi` | S — aturan, isi, status pengiriman |
| Sumber data `/admin/sumber-data` | `#sumber-data` | S — sumber dan log sinkronisasi |
| Pengaturan `/admin/pengaturan` | `#pengaturan` | S — preferensi, kesiapan fitur, konfigurasi |
| Login `/admin/login` | `#login` | S/K — contoh visual tanpa input kredensial nyata |

Tindakan review hanya membuka dialog. Catatan dan keputusan tidak dikirim atau disimpan. Transisi aktual tetap mengikuti service/RPC beserta izin server. Source memiliki aturan transisi dan feature approval; prototype tidak menetapkan statemachine baru atau mengubah perilaku tersebut.

## Android

Sumber: `rekansiaga-mobile-shared/lib/features/public/presentation/pages/public_main_page.dart` dan `lib/core/routing/app_router.dart`.

| Tujuan existing | Prototype Android | Cakupan |
|---|---|---|
| Tab Beranda | `android.html#beranda` | R |
| Tab Informasi | `#informasi` | R |
| Tab Peta | `#peta` | R — skema dan daftar; bukan flutter_map runtime |
| Tab Lapor | `#laporan` | R — alur draf lokal |
| Tab Donasi | `#donasi` | R — simulasi terlihat sebelum tindakan |
| Pemantauan `/pemantauan` | akses Beranda → `#pemantauan` | R |
| Panduan `/panduan` | akses Beranda → `#panduan` | R |
| SOS `/sos` | akses Beranda → `#darurat` → rancangan SOS | R/S |
| Laporan saya `/my-reports` | akses Beranda → `#lacak` | R/S — pola privat representatif; model penyimpanan existing tidak diganti |
| Submit report `/submit-report` | tab Lapor | R |
| Article detail `/article/:slug` | `#artikel-1` | R |
| Staff login `/staff-login` | akses Beranda → `#staff-login` | S/K |
| Staff dashboard, profile, report detail | tercatat sebagai area staf; tautan rancangan dashboard terpisah | S/K — tidak dipindahkan menjadi fitur publik |

Layar detail kejadian Android memperagakan konsistensi presentasi informasi, bukan persetujuan penambahan route Flutter. Route yang belum tersedia di aplikasi harus dievaluasi secara terpisah sebelum implementasi.

## Batas yang wajib dibawa ke Gate 7

1. Public tanpa akun; admin/staf harus memiliki sesi dan otorisasi server yang terverifikasi, fail closed.
2. Route guard tidak menggantikan RLS/grants/API authorization.
3. Feature approval, CAPTCHA, rate limit, status layanan, aturan RPC, transisi, penguncian, dan atomic audit existing tidak diubah.
4. Alasan review nullable; jika diisi tidak kosong sesudah normalisasi yang disepakati dan maksimal 4.000 karakter PostgreSQL.
5. Bukti pelacakan rahasia tidak masuk URL/log/penyimpanan umum. Mode satu kode dan legacy mengikuti flag yang berlaku; bukan dipaksakan prototype.
6. Lampiran asli privat; publikasi foto dan pencabutan tetap operasi tersendiri melalui kontrak existing.
7. Penerimaan laporan/SOS tidak menyatakan verifikasi atau pengerahan bantuan.
8. Tidak membuat angka risiko, status aman otomatis, nomor darurat, data kejadian, sumber resmi, rute, atau keberhasilan operasi tanpa bukti.
9. Offline dan data lama hanya dapat diterapkan sesuai kemampuan cache yang benar-benar tersedia; tidak menambah penyimpanan data sensitif.
10. Donasi tetap simulasi. Push/sinkronisasi tidak ditandai berhasil hanya karena tampilan selesai.

## Batas pekerjaan berikutnya

Gate 6 menghasilkan rancangan representatif serta jejak cakupan. Rincian CRUD seluruh modul bukan hasil yang dianggap selesai. Migrasi Gate 7 perlu dipecah berdasarkan shared components, halaman publik, admin, dan kontrak integrasi Flutter; setiap bagian memerlukan pemeriksaan regresi fitur dan keamanan yang relevan.
