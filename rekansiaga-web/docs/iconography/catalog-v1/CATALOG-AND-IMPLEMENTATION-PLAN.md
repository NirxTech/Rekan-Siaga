# RekanSiaga — Final Iconography Catalog & Visual Preview v1

9 November 2026. **Katalog final usulan untuk evaluasi pemilik; belum ada persetujuan migrasi React.** Audit sebelumnya diterima oleh pemilik. Dokumen audit lama dipertahankan sebagai catatan historis, bukan ditimpa atau diulang.

## Buka visual terlebih dahulu

- [Galeri interaktif offline](index.html): klik dua kali berkas ini di Windows. Tema terang/gelap, kontras tinggi, pencarian ikon, ukuran 16/20/24/32 dan pasangan marker/legenda.
- [Papan bencana sebelum–sesudah](screenshots/09-disaster-board.png).
- [Papan marker–legenda](screenshots/10-marker-legend.png).
- [Papan bencana dark](screenshots/11-disaster-dark.png) dan [high contrast](screenshots/12-disaster-high-contrast.png).
- [Panduan React sebelum](screenshots/02-guides-before.png) / [sesudah](screenshots/02-guides-after.png).
- [Peta React sebelum](screenshots/03-map-before.png) / [sesudah](screenshots/03-map-after.png).
- Delapan pasang halaman React tersedia di bagian Preview React dalam galeri: beranda, panduan, peta, admin, peta dark, panduan mobile, peta mobile, admin mobile. Klik gambar untuk HTML statis atau PNG penuh.

## Ringkasan keputusan

**Lucide tetap menjadi satu library utama.** Katalog memuat 72 bentuk Lucide: 50 nama dari audit React existing dan 22 padanan pelengkap untuk role komponen/Android kelak. Ini bukan instruksi mengimpor semua 72 ikon ke bundle atau memasang library baru. Perubahan tetap berdasarkan occurrence dan konteks.

Enam custom SVG diperlukan untuk membedakan kategori yang sebelumnya ambigu. Banjir kini memakai simbol bangunan tergenang, karena katalog secara eksplisit juga memuat tsunami dan galodo. Waves tidak lagi dipakai untuk ketiga konsep tersebut. Pemilihan bentuk ini adalah usulan desain, belum bukti pemahaman pengguna.

Terdapat 11 entri kategori/lokasi; tidak semuanya adalah kategori backend aktif. Galodo/cuaca ekstrem dan padanan lain yang belum ada di layar tertentu tetap **katalog saja**. Tidak menambah pilihan form, enum database, filter data, atau layer peta di aplikasi.

## Pemetaan kategori existing → final

| Konsep | Existing | Key katalog | Makna bentuk | Token |
|---|---|---|---|---|
| Gempa bumi | Mountain / Activity / ECG Flutter | rs-earthquake | Retakan pada bangunan; membedakan gempa dari gunung dan ECG. | --map-earthquake |
| Tsunami | Waves pada Flutter; belum ada kategori khusus di legenda React | rs-tsunami | Gelombang menggulung menuju pesisir; berbeda dari genangan. | --map-other |
| Banjir | Waves / glyph ≋ / flood_outlined Flutter | rs-flood | Bangunan tergenang dengan dua garis air. | --map-flood |
| Galodo / banjir bandang | Belum ada simbol khusus; dapat jatuh ke fallback kategori existing | rs-debris-flow | Arus berarah membawa material batu; bukan otomatis lahar. | --map-other |
| Tanah longsor | Wind / glyph ✦ | rs-landslide | Lereng dengan bongkahan material jatuh; tanpa aliran air. | --map-landslide |
| Gunung api / erupsi | Mountain / glyph ⌂ / landscape Flutter | rs-volcano | Kerucut berkawah dengan penanda erupsi. | --map-volcano |
| Kebakaran / karhutla | Flame / glyph ♨ / Material api | Flame | Api; gunakan label untuk membedakan bangunan dan hutan. | --map-fire |
| Angin puting beliung | Kategori Flutter; belum ada simbol khusus React | Tornado | Pusaran angin; bukan simbol longsor. | --map-other |
| Cuaca ekstrem | Belum ada pemetaan khusus | CloudLightning | Cuaca ekstrem sesuai label sumber; tidak menambah fitur backend. | --map-other |
| Lainnya / belum diklasifikasi | TriangleAlert / glyph ! | TriangleAlert | Fallback netral berlabel, bukan prediksi bahaya. | --map-other |
| Lokasi bantuan | Building2 / glyph ＋ | Building2 | Lokasi bantuan sesuai data; tidak menjamin layanan tersedia. | --map-help |

Makna galodo: banjir bandang bercampur debris/material dari hulu, bukan otomatis lahar gunung api. Rujukan semantik: [BIG](https://www.big.go.id/en/news/2026/10/01/mengungkap-jejak-galodo-arosuka) dan [BNPB](https://bnpb.go.id/berita/penanganan-galodo-solok-kepala-bnpb-pencarian-korban-dan-pendataan-jadi-prioritas). Tidak ada path SVG dari situs tersebut disalin. Untuk klasifikasi lahar atau peringatan gunung api, ikuti label/sumber data yang sah; jangan menentukannya dari gambar ikon.

## Pemetaan lengkap dan navigasi

- [react-existing-to-final.csv](react-existing-to-final.csv): 97 baris, mencakup semua 90 nama pada deklarasi import audit dan 7 pemetaan glyph marker. Perubahan per occurrence tetap dibedakan dari perubahan kategori.
- [category-existing-to-final.csv](category-existing-to-final.csv) dan [category-mapping.json](category-mapping.json): label, alias presentasi, key, warna dan batas aktivasi.
- [navigation.json](navigation.json): 13 menu admin tetap, tujuh menu publik tetap berupa teks, dan lima padanan bottom navigation Android untuk fase berikutnya.
- [asset-provenance.csv](asset-provenance.csv): 78 aset unik, asal, lisensi, hash berkas dan hash markup SVG. Kedua hash berbeda karena berkas custom memuat komentar provenance dan newline.
- [catalog.json](catalog.json): SVG kanonis, nama, makna dan sumber untuk tooling dokumentasi. Bukan konfigurasi runtime aplikasi.

Ringkasan keputusan pada 97 baris React: `{"PERTAHANKAN": 77, "PERBAIKI_PEMETAAN": 1, "TUNDA_LEGACY": 5, "KURANGI": 1, "GANTI_PEMAKAIAN": 6, "GANTI": 7}`. Baris import tidak sama dengan jumlah ikon ter-render. Dua target pada satu import Mountain mencerminkan dua pemakaian kategori; baris marker menjelaskan pemetaan satu per satu.

### Dipertahankan

Mayoritas ikon navigasi admin, search/menu/close, autentikasi, foto, telepon, berbagi, waktu/lokasi, notifikasi, koneksi, loading dan empty state. Flame tetap untuk api; Building2 tetap untuk bantuan. Activity, Mountain, Wind dan Waves tetap tersedia untuk arti aslinya, bukan dipakai untuk kategori yang keliru. Kontrol native, atribut role, izin dan callback tetap existing.

### Diperbaiki

Ukuran/stroke/warna menurut peran, fallback Alert per tone, serta pengikatan ikon menu berdasarkan path stabil. Success berarti operasi terkonfirmasi; ShieldCheck bukan klaim wilayah aman. Sparkles pada badge editorial dikurangi menjadi teks, karena bukan informasi yang perlu simbol tambahan. Header publik tetap navigasi teks.

### Diganti

Glyph marker teks diganti SVG dari registry yang sama dengan legenda. Pemakaian Mountain/Activity untuk gempa, Mountain untuk erupsi, Wind untuk longsor, serta Waves untuk kategori air yang berbeda dipetakan ke enam custom SVG. Pada fase Android kelak, ECG gempa diganti dan lonceng untuk akses SOS dipadankan ke Siren; notifikasi tetap Bell/BellRing.

Source-only/legacy yang telah dicatat audit tidak dibersihkan otomatis. Logo final tidak termasuk sasaran perubahan iconography.

## Spesifikasi custom SVG dan sumber

| Key | Konstruksi | Alasan custom |
|---|---|---|
| rs-earthquake | Struktur rumah/bangunan dengan retakan zigzag | Menghindari simbol gunung atau ECG; tetap wajib label gempa |
| rs-tsunami | Gelombang menggulung dan garis pesisir/air | Dibedakan dari genangan dan aliran debris |
| rs-flood | Bangunan setengah terendam, dua garis air | Waves generik ambigu setelah tsunami ikut ditampilkan |
| rs-debris-flow | Arah arus, material batu, dan garis aliran | Galodo membutuhkan aliran bermaterial, bukan lereng atau erupsi |
| rs-landslide | Lereng dan bongkahan terpisah, tanpa gelombang | Memisahkan longsor dari angin dan galodo |
| rs-volcano | Kerucut berkawah dan penanda erupsi | Gunung umum tidak cukup menjelaskan erupsi |

Semua geometri disusun secara programatik untuk katalog RekanSiaga ini, berupa koordinat vektor original, tanpa image generation raster atau penyalinan path Material/OCHA. Referensi riset sebelumnya dipakai untuk pemahaman domain, bukan dianggap bukti lisensi aset baru. Berkas sumber berada di `assets/custom/`, definisi geometri di `tools/build-catalog.mjs`.

viewBox `0 0 24 24`; width/height default 24; `fill="none"`; `stroke="currentColor"`; `stroke-width="2"`; round cap dan round join. Tidak ada script, event handler, image raster, font ikon, filter, foreignObject, resource eksternal atau gradient. Pertahankan proporsi, jangan menambah isi path atau efek 3D. Detail 16 px ditampilkan sebagai pemeriksaan batas, tetapi ukuran kontrol utama 20/24; keputusan akhir simbol khusus perlu review pemahaman pada ukuran pemakaian.

**Lisensi custom adalah usulan MIT untuk persetujuan pemilik bersama katalog, belum penerbitan lisensi publik.** Baca [proposal lisensi](licenses/CUSTOM-SVG-LICENSE-PROPOSAL.txt). Proposal ini hanya mencakup enam SVG baru; logo final, foto dan aset legacy dikecualikan. Tidak mengklaim lisensi foto sudah terverifikasi.

Lucide diambil dari dependency existing `lucide-react@1.61.0`, diekspor ke SVG untuk dokumen. [Notice ISC/MIT](licenses/Lucide-LICENSE.txt) dipertahankan; [sumber lisensi resmi](https://lucide.dev/license). Inter tetap memakai [OFL existing](licenses/Inter-LICENSE.txt). Tidak ada dependency dipasang atau diperbarui.

## Aturan visual lintas platform

| Role | Ukuran glyph | Penggunaan |
|---|---|---|
| Metadata sekunder | 16 | Selalu berlabel; bukan target kecil mandiri |
| Tombol, field, toolbar, sidebar | 20 | Gap ikon–teks 8, target web 44 |
| Marker / navigasi Android | 24 | Android target 48; simbol marker tidak ikut berotasi bersama badan pin |
| Kategori / empty state | 32 | Stroke mengikuti skala grid, bukan diganti tipis/tebal per layar |

Satu gaya outline, stroke 2 unit pada grid 24, skala proporsional. Selected memakai container/ring/indikator serta state programatik; tidak mengisi path outline secara paksa. Native checkbox/radio/switch/progress tetap menjadi pengecualian platform.

Warna tetap dari token Gate 3–5 dan Inter existing. Gempa menggunakan map-earthquake, banjir map-flood, api map-fire, erupsi map-volcano, longsor map-landslide, bantuan map-help. Tsunami/galodo/puting beliung/cuaca ekstrem sementara memakai map-other dengan simbol dan label berbeda. Tidak menciptakan palet baru atau memakai success untuk kategori gunung api.

Ikon bermakna minimal 3:1 terhadap latar aktual; teks normal 4.5:1. Label dan bentuk tetap menjelaskan informasi tanpa warna. Icon-only control memiliki accessible name tindakan berbahasa Indonesia; dekorasi pendamping teks diabaikan pembaca layar. High contrast terpisah dari dark mode. Logo final ditampilkan dari salinan byte-identik, tanpa tint/crop/stretch/perubahan efek.

## Marker = legenda

Sebelas pasangan dalam galeri mengambil markup kanonis yang sama. Perbedaan width/height 24 dan 20 tidak mengubah path. Hash `sha256` pada katalog adalah hash markup kanonis, sedangkan `file_sha256` ada pada provenance CSV. Dalam preview React, tujuh marker sintetis dibandingkan langsung terhadap isi SVG legendanya; semua harus identik.

Preview React mempertahankan bentuk pin/anchor existing; hanya simbol di dalam dan ukuran target yang diperlihatkan berubah. Galeri pasangan memakai container lingkaran untuk memperlihatkan simbol secara terpisah, bukan persetujuan perubahan bentuk pin aplikasi. Implementasi kelak wajib menguji anchor dan hit target, karena preview DOM belum membuktikan perilaku Leaflet setelah opsi iconSize/anchor diubah. Lokasi perangkat tetap simbol tersendiri, tidak menyatakan aman. Daftar lokasi alternatif harus tetap tersedia.

## Apa yang diperlihatkan preview React

Halaman dirender dari source React Gate 7 existing melalui Vite yang sudah terpasang. Fixture lokal dan mekanisme intersepsi memakai dasar harness Gate 7 tanpa menjalankan ulang keseluruhan suite. Semua HTTP/HTTPS browser diintersepsi untuk aset localhost atau respons sintetis; tidak ada akses backend live. Login admin hanya fixture sintetis lokal, bukan akun nyata.

Sebelum/sesudah memakai fixture dan viewport yang sama. Penanda preview, data contoh, dan skema latar peta berlaku pada keduanya. Sesudah hanya mengganti SVG, ukuran ikon, warna presentasi kategori, ikon Alert, dan legenda di DOM browser. Tambahan representasi tsunami/galodo adalah contoh katalog, bukan aktivasi feature/data pipeline. Halaman HTML ekspor menghapus runtime React/Vite dan request tile eksternal; tombol diberi keterangan tidak operasional.

Output: 16 PNG halaman React (8 pasang), 16 HTML statis, dan 5 PNG galeri/papan ikon. Papan kategori menampilkan before dan after pada ukuran 48 yang setara; baris 16/20/24/32 memperlihatkan pemakaian realistis. Perubahan yang memang berstatus pertahankan terlihat kecil; itu disengaja, bukan alasan mengarang redesign besar.

## Ikon dan ilustrasi dekoratif dibedakan

1. `rekansiaga-mobile-shared/assets/images/Logo.png` adalah aset branding legacy berupa sirene oranye 3D di atas tangan, dengan volume, bayangan dan gloss. Gaya ini berpotensi menjadi sumber kesan ilustratif; asal AI tidak dapat dibuktikan. Jangan membawanya ke sistem ikon baru. Penyelarasan ke master logo final adalah pekerjaan fase Flutter, bukan menggambar ulang logo.
2. `hero-image.png` memperlihatkan foto rapat; `news-image-1.png`, `news-image-2.png`, `news-card-3.png` memperlihatkan foto kegiatan. Itu konten/foto, bukan ikon. Provenance dan izin publikasinya belum dibuktikan dalam katalog; jangan menghapusnya atau menyatakannya generatif berdasarkan tampilan.
3. Hero React Gate 7 yang diperiksa memakai informasi sumber/waktu/status dan Lucide; placeholder sampul memakai Newspaper. Tidak ada alasan teknis menggantinya dengan ilustrasi generatif.
4. Efek pada logo final dikecualikan dari larangan efek pada ikon UI. Logo final tetap bentuk/warna/proporsi/komposisi yang sama. Galeri memuat aset legacy hanya sebagai referensi internal, bukan aset baru yang disarankan dipublikasikan.

## Rencana implementasi React bertahap — setelah ACC katalog

1. Catat snapshot working tree Gate 7 yang disetujui, hasil regresi dan hash logo. Jangan menganggap semua perubahan sudah berada di HEAD dan jangan reset pekerjaan existing.
2. Tambahkan registry presentasi allowlist dan token ukuran, dengan named imports dari Lucide existing. Salin hanya custom yang benar-benar dipakai; jangan mengimpor seluruh katalog 72 ikon.
3. Migrasikan kategori dan marker/legenda bersama. Alias presentasi spesifik mendahului umum: galodo/banjir bandang tidak jatuh ke banjir biasa; tsunami tidak dipetakan ke banjir. Matching tidak mengubah payload, enum, query, filter bisnis atau isi database. Unknown tetap fallback berlabel. Jangan menebak lahar dari kata galodo.
4. Selaraskan panduan/kategori dan fallback Alert, lalu ukuran shared UI. Pertahankan callback, role/live-region yang eksplisit, serta pesan sumber/status dan keamanan existing.
5. Kaitkan ikon admin ke path stabil tanpa mengubah urutan menu, routing, RBAC, flag SOS, atau otorisasi. Kurangi ornamen badge hanya di konteks yang disetujui.
6. Jalankan lint/build, pemeriksaan sumber terlindungi, regresi Gate 7 dan pengujian tambahan ikon. Bandingkan bundle dengan toolchain sama; usulan budget tambahan ikon 10 KiB gzip JS / 50 KiB SVG mentah mengikuti audit. Ukuran katalog dokumentasi, foto dan logo bukan ukuran bundle ikon aplikasi.
7. Setelah implementasi React diterima dan berhasil, lanjut Flutter Android Design Integration hanya di `rekansiaga-mobile-shared`: konsumsi SVG yang sama via flutter_svg existing, token/Inter, logo final, semantics dan target sentuh. Jangan membuat aplikasi/salinan Flutter baru.

Tidak ada commit atau deployment otomatis pada salah satu langkah. Deployment bukan bagian persetujuan katalog atau baseline React lokal.

## Acceptance criteria

### Sebelum migrasi React

- [ ] Pemilik menyetujui katalog, enam custom SVG, pemetaan occurrence, aturan warna, dan preview.
- [ ] Makna gempa/tsunami/banjir/galodo/longsor/erupsi dapat diterima saat ditinjau berdampingan pada 20/24/32; batas 16 dicatat. Bentuk khusus belum dianggap lolos studi pengguna hanya dari review visual ini.
- [ ] Sumber/notice Lucide dan usulan lisensi custom dikonfirmasi; logo/foto tidak ikut diberi lisensi MIT.
- [ ] Batas scope dan baseline kerja jelas; belum ada persetujuan instalasi dependency baru, perubahan backend/auth/RBAC/RLS, commit atau deployment.

### Penerimaan implementasi React kelak

- [ ] Semua occurrence yang dimigrasikan memiliki key, label, asal dan alasan; source-only legacy tidak diganti massal.
- [ ] Path simbol kategori sama pada marker, legenda, kartu, filter dan panduan; tidak ada glyph font kategori pada marker aktif.
- [ ] Alias presentasi spesifik dan unknown diuji; tidak mengubah enum/payload/API/data filtering. Satu kejadian tetap mengikuti deduplikasi/primary-location existing.
- [ ] Tidak ada input API mentah dimasukkan sebagai HTML/SVG; marker memakai allowlist lokal dan label aman.
- [ ] Anchor, koordinat, selected/focus, target web 44, marker berdekatan, zoom dan list alternatif lulus. Uji Enter/Space sesuai role serta accessible name aktual Leaflet.
- [ ] Ukuran/stroke konsisten; light/dark/high contrast memenuhi kontras; zoom 200% dan reflow 320 tidak menghilangkan label/aksi. Tidak hanya membedakan kategori dengan warna.
- [ ] Icon-only control punya nama Indonesia yang tepat; ikon dekoratif tidak dibaca ganda. Status peringatan/verifikasi/pengiriman tidak disimpulkan dari gambar.
- [ ] Lint/build dan baseline 37 regresi, 100 pemeriksaan route, 16 interaksi tetap lulus; bandingkan 11 screenshot baseline secara sengaja dan tambah skenario kategori/marker. Hasil suite lama bukan bukti lulus suite baru.
- [ ] Bundle tambahan diukur; tidak ada CDN, font penuh, atau seluruh katalog masuk bundle tanpa alasan. Semua notice lisensi tetap disertakan.
- [ ] Source business/API/database/auth/RBAC/RLS/approval flags tidak berubah; master/logo React tetap byte-identik.

### Sebelum mobile digunakan publik

- [ ] P0 “Aman 68%”, “Risiko rendah”, dan “zona aman” statis diselesaikan dan diverifikasi. Hingga tersedia sumber/metodologi risiko sah, tampilkan status ketersediaan data yang jujur tanpa skor atau kesimpulan aman. Data kosong/offline bukan aman.
- [ ] Label cek risiko yang hanya mencari lokasi dan layer yang belum terintegrasi tidak menyesatkan pengguna.
- [ ] Flutter utama lulus analyze/test/build dan pengujian TalkBack, skala teks sistem, target 48, dark/high contrast, offline dan pemahaman simbol. Ini pekerjaan fase berikutnya; belum dilakukan sekarang.
- [ ] Pengujian aksesibilitas/usability dan konsolidasi dokumentasi akhir diselesaikan sebelum keputusan rilis tersendiri.

## Bukti validasi tahap katalog

- [preview-browser.json](preview-browser.json): delapan pasang preview React, tidak ada perbedaan geometri marker–legenda pada contoh, dan logo final tetap.
- [gallery-validation.json](gallery-validation.json): galeri, 11 pasangan SVG, pencarian, tema/kontras, responsivitas 320/390/768/1440, serta HTML offline.
- [integrity.json](integrity.json): perbandingan source/aset/dependency dan artefak baseline Gate 7 sebelum/sesudah tahap ini.
- [catalog-summary.json](catalog-summary.json): jumlah, keputusan dan batas implementasi.

Baseline Gate 7 dipertahankan, bukan dijalankan ulang atau ditimpa. Lint/build aplikasi tidak dijalankan karena tidak ada perubahan aplikasi. Pengujian katalog bukan pengujian produksi, aksesibilitas assistive technology penuh, atau bukti integrasi live.

## Daftar bentuk Lucide dan maknanya

| Export / key | Label | Makna dan batas | Keputusan katalog |
|---|---|---|---|
| Accessibility | Aksesibilitas | Preferensi aksesibilitas | Pertahankan |
| Activity | Aktivitas pemantauan | Ringkasan aktivitas; bukan simbol gempa | Pertahankan |
| ArrowRight | Lanjut | Navigasi berikutnya | Pertahankan |
| ArrowUpRight | Buka tautan | Navigasi keluar konteks | Pertahankan |
| Bell | Notifikasi | Pusat notifikasi | Pertahankan |
| BellRing | Peringatan wilayah | Notifikasi aktif sesuai data | Pertahankan |
| BookOpen | Panduan | Materi kesiapsiagaan | Pertahankan |
| Building2 | Lokasi bantuan | Posko/lokasi bantuan sesuai data | Pertahankan |
| CheckCircle2 | Konfirmasi | Operasi berhasil sesuai respons | Pertahankan |
| CircleAlert | Error | Kegagalan/masalah sesuai pesan | Pertahankan |
| ClipboardList | Laporan masuk | Daftar laporan masyarakat | Pertahankan |
| Clock | Waktu | Metadata waktu | Pertahankan |
| Clock3 | Waktu peringatan | Metadata waktu; bentuk jam dipertahankan | Pertahankan |
| Database | Sumber data | Pengelolaan sumber data | Pertahankan |
| Eye | Lihat | Visibilitas atau konteks status | Pertahankan |
| EyeOff | Sembunyikan | Kata sandi tersembunyi | Pertahankan |
| FilePenLine | Buat laporan | Tindakan membuat laporan | Pertahankan |
| Flame | Kebakaran | Api/kebakaran hutan atau lahan | Pertahankan |
| HeartHandshake | Donasi / bantuan | Dukungan; bukan pembayaran sukses | Pertahankan |
| ImagePlus | Tambah foto | Unggah lampiran | Pertahankan |
| Inbox | Data kosong | Belum ada data; bukan aman | Pertahankan |
| Info | Informasi | Pesan informasional | Pertahankan |
| LayoutDashboard | Dashboard | Ringkasan administrasi | Pertahankan |
| LoaderCircle | Memuat | Proses sedang berlangsung | Pertahankan |
| LocateFixed | Lokasi perangkat | Geolokasi opt-in; bukan analisis risiko | Pertahankan |
| LockKeyhole | Autentikasi | Akses terlindungi | Pertahankan |
| LogOut | Keluar | Akhiri sesi | Pertahankan |
| MapPin | Lokasi | Metadata lokasi | Pertahankan |
| MapPinned | Peta / lokasi | Akses atau konteks peta | Pertahankan |
| Menu | Buka menu | Navigasi ringkas | Pertahankan |
| Moon | Tema gelap | Tindakan mengganti tema | Pertahankan |
| Mountain | Gunung umum | Bukan kategori gempa atau erupsi | Pertahankan |
| Newspaper | Informasi / artikel | Konten editorial | Pertahankan |
| Phone | Telepon | Kontak layanan | Pertahankan |
| Radio | Pemantauan / sumber | Akses data pemantauan | Pertahankan |
| Route | Rute | Rute hanya jika terverifikasi | Pertahankan |
| Search | Cari | Pencarian | Pertahankan |
| Settings | Pengaturan | Konfigurasi aplikasi | Pertahankan |
| Share2 | Bagikan | Berbagi tautan publik | Pertahankan |
| ShieldAlert | Perhatian / akses | Konteks peringatan atau akses sesuai teks | Pertahankan |
| ShieldCheck | Verifikasi / otorisasi | Bukan jaminan wilayah aman | Pertahankan |
| Siren | Pusat darurat / SOS | Akses bantuan; bukan bukti terkirim | Pertahankan |
| Sparkles | Badge lama | Tidak digunakan sebagai dekorasi editorial baru | Kurangi |
| Sun | Tema terang | Tindakan mengganti tema | Pertahankan |
| TriangleAlert | Perhatian / jenis lain | Kategori belum diklasifikasikan atau peringatan berlabel | Pertahankan |
| Users | Staf / relawan | Orang sesuai konteks data | Pertahankan |
| Waves | Air / gelombang umum | Tidak lagi digunakan untuk dua kategori berbeda | Pertahankan |
| WifiOff | Koneksi terputus | Status jaringan; tidak menyimpulkan hasil kirim | Pertahankan |
| Wind | Angin umum | Tidak untuk tanah longsor | Pertahankan |
| X | Tutup | Tutup menu/dialog | Pertahankan |
| House | Beranda | Navigasi Android kelak | Padanan katalog |
| Map | Peta | Navigasi Android kelak | Padanan katalog |
| Plus | Tambah | Tambah entri | Padanan katalog |
| ChevronRight | Buka detail | Navigasi detail | Padanan katalog |
| ChevronLeft | Kembali | Navigasi sebelumnya | Padanan katalog |
| ChevronDown | Buka pilihan | Kontrol pilihan | Padanan katalog |
| Check | Terpilih | Indikator pilihan | Padanan katalog |
| Copy | Salin | Salin informasi | Padanan katalog |
| Trash2 | Hapus | Aksi destruktif berkonfirmasi | Padanan katalog |
| Camera | Kamera | Ambil foto | Padanan katalog |
| RefreshCw | Muat ulang | Coba kembali | Padanan katalog |
| Send | Kirim | Tindakan kirim; bukan status terkirim | Padanan katalog |
| Mail | Email | Field atau kontak email | Padanan katalog |
| UserRound | Profil | Identitas pengguna | Padanan katalog |
| Wallet | Metode donasi | Konteks metode; simulasi tetap jelas | Padanan katalog |
| Play | Putar | Kontrol media | Padanan katalog |
| SlidersHorizontal | Filter | Penyaring tampilan | Padanan katalog |
| Backpack | Tas siaga | Checklist persiapan | Padanan katalog |
| LifeBuoy | Bantuan | Akses bantuan umum | Padanan katalog |
| Tornado | Angin puting beliung | Kategori pusaran angin | Padanan katalog |
| CloudLightning | Cuaca ekstrem | Ekstensi katalog; bukan fitur aktif baru | Padanan katalog |
| CloudOff | Data tidak tersedia | Kegagalan sumber/koneksi; bukan aman | Padanan katalog |

**Menunggu evaluasi pemilik. Migrasi React belum dimulai.**
