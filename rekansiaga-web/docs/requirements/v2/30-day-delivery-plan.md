# Rencana delivery 30 hari: scope pilot RekanSiaga v2

Rencana ini menghitung empat minggu kerja efektif setelah checkpoint ini. Ia bukan janji bahwa seluruh BRD/TRD selesai dalam sebulan. Tujuannya menyelesaikan satu demonstrasi akademik terkontrol dan menjaga semua requirement lain tetap terlacak.

## Scope yang realistis dalam satu bulan

| Waktu | Hasil yang dikerjakan | Exit evidence |
|---|---|---|
| Minggu 1: P0/P1 | Pertahankan core; tutup kontrak dan status file/API yang dapat diperiksa read-only; pilih satu skenario operator Padang; lengkapi parser prakiraan/Gempa/CAP dengan contract fixtures dan penanganan expiry/version; dokumentasikan kode ADM4 tanpa menyamakan ID wilayah | 8 parser tests lulus pada checkpoint awal; source/rate/attribution dicatat; source dan Cloud read-only inventory disediakan pemilik; persona/skenario dicatat |
| Minggu 2: P2 lokal | Sediakan read-only BMKG Edge adapter, allowlist URL, timeout/ukuran payload, cache per worker, header cache HTTP, fallback stale, Admin source health, public attribution UI, dan reader Flutter memakai kode dari hierarchy wilayah existing; uji handler dengan fixture sintetis | 15 test parser/handler PASS lokal; React lint/build dan Edge typecheck PASS; Flutter analyze PASS, 8 tes kontrak reader + 48 regresi PASS (56 total), debug APK PASS. Belum ada request BMKG live/deployment. Cache global lintas worker, 429/timeout upstream acceptance, runtime POCO pada sesi ini, dan validasi kode wilayah pilot tetap terbuka |
| Minggu 3: P3 PoC terkontrol | Siapkan Python/OpenCV di environment lokal yang disetujui; gunakan wadah air, marker dan penggaris; ambil dataset uji dengan label ground truth; ROI, kalibrasi, blur/occlusion/camera-shift gate; hitung MAE/RMSE dan valid-read rate | Dataset, protokol, calibration version, negative tests dan laporan metrik; hasil hanya berlabel TEST, tidak terhubung ke public alert |
| Minggu 4: P4 persiapan aman | Berdasarkan schema dev yang diberikan/read-only dan setelah Phase 4A jelas, selesaikan desain minimal reuse vs new entity, idempotency/audit, device scope, storage privacy, TEST deny. Jika migrasi belum disetujui, siapkan proposal/contract tests dan jangan deploy; lanjutkan P2/P3 serta integrasi pembaca lokal | Migration/API proposal reviewable, RLS matrix, negative test plan dan Web DTO fixture; tidak mengklaim PASS Cloud/field |

## Dapat ditargetkan end-to-end secara lokal

- Adapter read-only prakiraan BMKG JSON, earthquake JSON, RSS dan CAP 1.2, dengan atribusi, allowlist URL, timestamp, reference, expiry, dedup lokal dan rejection malformed; source live belum diterima.
- Stale/unavailable/unknown state dan dedup contract tests pada fixture.
- Satu demonstrasi CV pengukuran air dalam wadah dengan ground truth, setelah OpenCV tersedia secara sah dan setup uji terkontrol dibuat.
- Existing report/article/map flows hanya untuk regression yang sudah mempunyai fixture dan tes lokal.

Ini belum merupakan integrasi runtime Cloud yang tervalidasi. Tidak ada status/peringatan RekanSiaga baru yang dibuat. Portal BMKG menetapkan batas 60 request/menit/IP dan atribusi wajib; cache source saat ini per Edge worker sehingga belum menjamin kuota global lintas worker. Jangan aktifkan untuk pengguna publik sebelum shared-cache/rate-control diukur dan live source acceptance lulus.

## Belum dapat dijanjikan dalam 30 hari

- Sentinel live end-to-end (station, scoped device, heartbeat, private evidence, observations, cases, atomic review, audit) sebelum schema existing, Phase 4A, dan izin migration/RPC lulus.
- Push delivery, 24/7 availability, operational sensor/site deployment, validated flood prediction, penggunaan BPBD, atau READY FOR FIELD.
- PVMBG/MAGMA/hidrologi/BNPB source tanpa hak akses/terms dan cakupan endpoint terverifikasi.
- Seluruh R&D nominations, family location/check-in, remote SOS dispatch, algoritma multi-hazard baru, dan perluasan Sumbar/nasional.

## Risiko tanggal satu bulan

Pekerjaan Cloud bergantung pada gate keamanan yang masih terbuka dan approval terpisah. RekanVision bergantung pada setup kamera/dataset/operator serta ketersediaan OpenCV. Kesalahan sumber/waktu/wilayah dapat membuat informasi resmi salah diterapkan; karena itu integrasi region mapping, expiry dan authority tidak boleh dipangkas demi tanggal. Jika dua dependency ini terlambat, target akhir bulan adalah adapter/Poc lokal + proposal dan tes kontrak, bukan sistem Sentinel live.

## Urutan lanjutan setelah milestone awal

1. Lengkapi parser fixture tests, lalu implementasi fetch/cache terisolasi server-side (tanpa menyalakan public UI).
2. Verifikasi autentikasi/RLS/role Cloud yang masih terbuka melalui jalur resmi dan review operator.
3. Bangun/ukur CV PoC lokal dengan dataset ground-truth sebelum ingest.
4. Setelah schema/approval, implementasikan Sentinel minimal menggunakan struktur existing yang sesuai; jangan membuat tabel `events`, `notifications`, atau `data_sources` duplikat.
5. Baru setelah negative `TEST -> PUBLIC`, JWT/RLS, idempotency, audit dan cross-platform contract tests lulus, integrasikan reader/operator workflow.

