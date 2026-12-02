# Kontrak pembaca data resmi BMKG

Kontrak baca-saja lintas Web/Admin/Android. Endpoint lokal yang disiapkan: `GET /functions/v1/bmkg-official-data?dataset=...`; akses memakai publishable/anon key, tanpa service-role key. Function hanya mengambil endpoint BMKG tetap, tidak menulis ke Supabase, dan tidak mengubah tabel `data_sources`, `disaster_events`, atau `disaster_alerts`.

## Dataset dan semantik

| `dataset` | Identitas permintaan | Respons utama |
|---|---|---|
| `forecast` | `adm4` harus sama persis dengan kode desa/kelurahan sumber | Lokasi BMKG, `issuedAt`, prakiraan tiga hari, deskripsi dan nilai sumber |
| `earthquakes` | Tidak ada | `occurredAt`, magnitudo, kedalaman, koordinat latitude lalu longitude, `officialStatement`, felt dan shakemap |
| `felt_earthquakes` | Tidak ada | Daftar gempa dirasakan BMKG dengan DTO yang sama |
| `weather_alerts` | Tidak ada | Hingga 10 pesan CAP terbaru dari RSS BMKG yang sudah divalidasi Actual/Public dan belum expired/cancelled; summary feed saja tidak cukup |
| `cap_alert` | `detailUrl` harus cocok dengan URL yang sedang terdaftar pada feed BMKG | CAP severity/urgency/certainty asli, status, msgType, references, area, effective/expiry dan lifecycle |

Semua DTO menyertakan `source: "BMKG"`, URL sumber, `fetchedAt` UTC dan `freshness` (`fresh` atau `stale`). Waktu lokal prakiraan tetap terpisah dari UTC. Waktu `analysis_date` tanpa offset diperlakukan UTC sesuai metadata BMKG. Koordinat tidak boleh dibalik. `officialStatement` dipertahankan sebagai teks sumber; tidak diterjemahkan menjadi status risiko atau keselamatan.

Untuk `forecast`, UI memakai kode `regions.code` pada level desa/kelurahan tanpa transformasi. Function memeriksa format ADM4 dan menolak respons bila kode yang dikembalikan BMKG berbeda. Kelengkapan direktori serta nilai aktual wilayah pilot tetap perlu validasi live.

CAP lifecycle ialah `test`, `scheduled`, `active`, `expired`, atau `cancelled`. `TEST`, non-Actual, dan non-Public difilter sebelum dikirim ke public reader. Pesan alert tidak ditampilkan tanpa detail CAP yang tervalidasi; jika feed stale, semua alert lama disembunyikan. Pembaruan/pembatalan mempertahankan identifier/reference CAP; sampai rantai reference dapat direkonsiliasi, klien tidak boleh menggabungkan dua pesan sebagai satu status yang diverifikasi.

Data kosong, timeout, rate limit, kode wilayah mismatch, respons malformed, dan cache stale harus terlihat sebagai unavailable/stale. Tidak ada nilai fallback “aman”. Klien hanya membaca informasi; staf tetap memakai workflow existing untuk keputusan/publikasi dan server yang ada untuk otorisasi.

## Batas implementasi checkpoint

Edge Function, cache per worker, header cache HTTP, batas fetch, source adapter, UI publik dan status baca-saja Admin sudah disiapkan dalam source lokal. Cache proses bukan cache terdistribusi dan batas per worker bukan jaminan kuota global; source freshness live, deployment dev dan acceptance runtime belum dibuktikan. Jangan aktifkan pada pengguna publik sebelum shared cache/rate-control yang memadai, egress/runtime dan kontrak penerimaan operator divalidasi.

Flutter kini memiliki repository dan pembaca read-only pada `rekansiaga-mobile-shared`; memakai fungsi Supabase GET, hierarki wilayah existing, DTO yang sama, dan tidak menambah dependency. Source endpoint belum deployed sehingga hasil Android live, error nyata, dan paritas runtime belum diterima. Klien tidak menambah model status risiko sendiri. Detail BMKG tetap mengikuti [prakiraan](https://data.bmkg.go.id/prakiraan-cuaca/), [peringatan dini](https://data.bmkg.go.id/peringatan-dini-cuaca/) dan [data gempa](https://data.bmkg.go.id/gempabumi/).

## Deployment satu fungsi ke Development

Pemilik proyek menyetujui deployment terbatas `bmkg-official-data` ke `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`). CLI belum tersedia di sesi pengembangan. Di PowerShell, gunakan Node.js 20+ dan jalankan dari direktori Web:

```powershell
Set-Location 'D:\Rekan Siaga\rekansiaga-web'
npx --yes supabase@v2.stable login
npx --yes supabase@v2.stable functions deploy bmkg-official-data --project-ref uiuiouosblyuqgnvfpeh
```

Cara ini memakai paket CLI terpin ke jalur v2 melalui `npx`; tidak menambahkan dependency ke `package.json` atau lockfile proyek. Pastikan akun yang login memiliki akses ke project ref tersebut. Perintah deploy spesifik fungsi ini saja; jangan jalankan `db push`, migration, atau deploy semua function. Setelah berhasil, uji request nyata di website localhost dan Flutter development yang sudah dikonfigurasi ke project tersebut, lalu catat status unavailable/stale bila sumber gagal. Panduan instalasi, autentikasi, deploy fungsi individual, dan status v2 CLI ada di [dokumen CLI Supabase](https://supabase.com/docs/guides/local-development/cli/getting-started), [deploy Edge Functions](https://supabase.com/docs/guides/functions/deploy), dan [panduan transisi v3](https://supabase.com/docs/guides/local-development/cli/migrating-to-v3).
