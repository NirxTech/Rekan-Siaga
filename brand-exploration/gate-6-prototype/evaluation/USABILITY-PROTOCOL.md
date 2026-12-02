# Protokol evaluasi pengguna — Gate 6

Status: **BELUM DILAKUKAN**. Tidak ada partisipan, waktu tugas, skor kepuasan, atau hasil yang dikarang. Dokumen ini instrumen yang siap digunakan mahasiswa.

## Tujuan dan peserta

Evaluasi apakah pengguna menemukan informasi, membedakan status, memahami sumber/waktu, dan menyelesaikan alur contoh. Rekrut awal 5–8 peserta untuk studi formatif; hasil tidak dianggap mewakili seluruh masyarakat. Usahakan variasi pengalaman digital, usia, pengguna smartphone, dan kebutuhan akses. Tambahkan sesi terpisah dengan staf/petugas untuk admin.

Durasi target sesi 30–45 menit. Jelaskan tujuan, persetujuan pencatatan, serta hak menghentikan sesi. Gunakan identitas peserta berkode. Tidak meminta pengalaman bencana pribadi, kredensial, lokasi nyata, data korban, nomor telepon, atau dokumen privat.

Sampaikan: “Ini prototype dengan data contoh. Kami menguji rancangan, bukan kemampuan Anda. Jelaskan apa yang Anda pahami dan lakukan.” Hindari memberi petunjuk lokasi tombol sebelum peserta mencoba.

## Skenario dan indikator keberhasilan

| Tugas | Instruksi netral | Keberhasilan yang diamati |
|---|---|---|
| T1 Temukan informasi | Cari contoh kejadian banjir dan buka rinciannya. | Menemukan pemantauan, filter/cari, membuka detail |
| T2 Baca konteks | Jelaskan asal informasi dan kapan informasi itu diperbarui. | Menemukan sumber serta membedakan waktu sumber dari waktu dimuat |
| T3 Pahami status | Apakah kejadian berlangsung berarti laporan sudah diverifikasi? Bagaimana jika data gagal dimuat? | Tidak menyamakan perkembangan, verifikasi, peringatan, atau koneksi; tidak menyimpulkan aman dari error/kosong |
| T4 Laporkan contoh | Buat draf menggunakan pengamatan dan wilayah contoh; periksa hasilnya. | Mengisi field, menemukan/memperbaiki error, memahami draf belum dikirim |
| T5 Pelacakan privat | Temukan cara mengetahui status laporan dan jelaskan apa yang perlu dijaga rahasia. | Menemukan pelacakan; memahami kode/token privat dan status tidak menjamin respons |
| T6 Peta alternatif | Temukan detail contoh gempa melalui peta atau daftar. | Menemukan marker/daftar dan detail, memahami peta adalah skema contoh |
| T7 Android | Dari Beranda temukan panduan, lalu kembali dan buka Lapor. | Memahami lima tab serta jalur sekunder; tidak kehilangan konteks |
| T8 Notifikasi | Buka peringatan ketika contoh data tidak dapat diperbarui. Jelaskan maknanya. | Membaca keterbatasan dan tidak membuat kepastian keselamatan |
| T9 Admin | Cari CONTOH-R01, baca detail, pilih keputusan contoh, lalu tinjau konfirmasi. | Menemukan kode, status, alasan, konfirmasi; memahami tidak ada perubahan nyata |
| T10 Akses | Tampilkan kondisi akses ditolak/sesi berakhir. Apa langkah berikutnya? | Tidak menganggap tampilan sebagai akses sah; memahami kebutuhan verifikasi/masuk kembali |

Tugas admin hanya untuk peserta yang sesuai. Bandingkan platform dengan konten tugas setara dan urutan platform bergantian agar efek belajar berkurang. Jangan menggunakan prototype sebagai pelatihan tanggap darurat.

## Pengukuran

- Completion: mandiri / dengan bantuan / gagal. Definisi keberhasilan mengikuti tabel, bukan hanya klik terakhir.
- Task completion rate: jumlah tugas berhasil mandiri ÷ seluruh tugas yang benar-benar dicoba; laporkan pembilang dan penyebut.
- Time on task: sejak instruksi selesai sampai indikator berhasil atau peserta berhenti. Catat gangguan terpisah.
- Error: salah tujuan, salah isian berulang, salah pemahaman status, atau kegagalan interaksi. Pisahkan kesalahan prototype dari perilaku peserta.
- Navigation efficiency: langkah aktual dibanding jalur terpendek yang valid untuk tugas/platform itu.
- Setelah tugas: kemudahan 1–7 serta alasan singkat.
- Setelah sesi: kepuasan 1–5 dan pertanyaan terbuka mengenai bagian yang paling membingungkan.
- Clarity: minta peserta menjelaskan makna sumber, dua jenis waktu, penerimaan, verifikasi, dan error dengan kata sendiri. Catat benar/sebagian/keliru berdasarkan rubrik yang sama.
- Accessibility findings: perangkat, browser/AT, langkah reproduksi, hambatan, dampak, dan bukti.

Tidak menggabungkan metrik ini menjadi skor SUS tanpa menggunakan instrumen SUS lengkap yang sesuai. Studi kecil dipakai menemukan masalah, bukan menyatakan efektivitas populasi.

## Pemeriksaan aksesibilitas manual

1. Keyboard saja: skip link, urutan Tab, aktivasi tombol/tautan, Escape, fokus kembali, scroll area tabel, dan marker/daftar.
2. NVDA + Chrome/Edge di Windows: nama, heading, label, error, dialog, status hasil filter. Catat kombinasi versi yang dipakai.
3. TalkBack pada perangkat Android untuk preview browser; setelah implementasi, ulangi pada Flutter runtime karena hasil browser tidak mewakili widget native.
4. Pembesaran browser hingga 200% dan reflow ekuivalen 320 CSS px; font sistem Android besar setelah implementasi.
5. Light/dark, forced colors, reduced motion, serta pembacaan tanpa mengandalkan warna.
6. Target sentuh dan tombol saat keyboard layar terbuka pada perangkat nyata. Preview browser belum memvalidasi Android dp, IME, atau safe-area runtime.
7. Logo pada header dan ukuran kecil: minta peserta mengenali simbol/nama; tidak mengubah master untuk mengatasi temuan tanpa keputusan pemilik.

## Lembar catatan kosong

| Peserta | Platform/perangkat | Tugas | Mandiri/bantuan/gagal | Detik | Langkah | Error | Kemudahan 1–7 | Pemahaman | Catatan |
|---|---|---|---|---:|---:|---:|---:|---|---|
| | | | | | | | | | |

| Temuan | Langkah reproduksi | Bukti/ucapan | Dampak | Prioritas | Usulan | Status |
|---|---|---|---|---|---|---|
| | | | | | | |

## Keputusan setelah uji

- Hambatan tugas utama atau salah kesimpulan keselamatan: perbaiki dan uji ulang sebelum menyatakan rancangan siap dimigrasikan.
- Masalah label/navigasi: revisi paling kecil yang mengatasi kebingungan, pertahankan fungsi existing.
- Keterbatasan master logo pada ukuran kecil: catat konteks dan ukuran; pemilik menilai kebutuhan aset turunan terpisah. Master tidak diubah.
- Catat hasil aktual, perubahan, dan alasan. Persetujuan visual Gate 6 tidak menggantikan approval implementasi Gate 7.
