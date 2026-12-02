# RekanSiaga v2 — status satu halaman

**Snapshot 20 Nov 2026 · demonstrasi akademik localhost · bukan production readiness**

## Status

| Area | Status | Bukti ringkas |
|---|---|---|
| Source React publik/Admin | EXISTING CODE / PARTIAL | Banyak modul dan route tersedia; Admin/runtime serta akses role memerlukan verifikasi aktual. |
| Android Flutter masyarakat | PARTIAL | Analyze pass; subset test 19/19; POCO tidak terhubung pada sesi validasi ini. |
| BMKG | VERIFIED LOCAL + VERIFIED CLOUD API | Web 18/18; live Development forecast/CAP/gempa/felt pass 19 Nov; UI parity belum dibuktikan. |
| Wilayah Kuranji | VERIFIED CLOUD (read-only) | ADM4 `13.71.09.1007`, parent chain terverifikasi 19 Nov. |
| Pelaporan–tracking–review | PARTIAL / NOT VERIFIED E2E | Source dan tes lokal tersedia; flow Web–Gateway–Cloud–Admin–Android belum lengkap. |
| Sentinel | PARTIAL / NOT VERIFIED E2E | Migration dan dua observasi dilaporkan ada di Cloud; case-review-audit bersama Flutter/Admin belum terbukti. |
| RekanVision/OpenCV | VERIFIED LOCAL SYNTHETIC | 10/10; kamera fisik, ground truth, MAE/RMSE belum. |
| Phase 4A security | BLOCKED | API/RLS lintas role, ownership, review RPC, concurrency, TEST isolation masih belum diterima. |
| P0/P1 | PARTIAL / BLOCKED | Jangan ditutup sampai blocker dan runtime/parity evidence terpenuhi. |

## Tiga blocker sebelum acceptance lebih luas

1. Tutup Phase 4A dengan tes read-only/authorized API lintas role terhadap skema Development, termasuk pemilik laporan, operator, anon, dan privilege boundary. Jangan mengubah policy tanpa persetujuan.
2. Buktikan satu alur laporan dan satu alur Sentinel secara nyata: Web/Admin + backend Development + Android masyarakat yang sesuai. Catat ID/status hasil; lindungi token dan PII.
3. Buat golden parity BMKG yang dinormalisasi untuk Web dan Flutter, lalu verifikasi UI/runtime pada browser lokal dan POCO. Pisahkan test fixture dari live proof.

## Langkah teknis terdekat

Mulai dari golden parity BMKG lokal (tanpa backend mutation): gunakan satu fixture ternormalisasi, cocokkan field/sumber/waktu/wilayah/expiry serta stale/error states di dua adapter; tambahkan test yang bermakna. Setelah lulus, validasi runtime ketika perangkat tersedia. Jangan membuat adapter kedua.

Selanjutnya selesaikan role/API security dan alur laporan; setelah itu tuntaskan Sentinel case→review→audit; baru lanjutkan RekanVision Station terpisah, kamera/OpenCV, telemetry TEST, viewer, dan ground-truth accuracy sesuai dependency di [06](06_ROADMAP_RECONCILED_DAN_NEXT_ACTIONS.md).

## Kondisi workspace yang wajib dijaga

Web dan Flutter adalah repository Git terpisah pada branch `main`, masing-masing memiliki ratusan file/baris status lokal dirty pada snapshot. Jangan reset, clean, stash, atau menganggap semua perubahan berasal dari sesi yang sama. PoC Vision tidak memiliki metadata Git pada snapshot. Tidak ada commit yang dibuat. Baca [09](09_MANIFEST_REPO_DAN_SETUP.md) sebelum mengubah source.

## Keputusan tetap

Web Admin hanya untuk peran berizin; Android Flutter untuk masyarakat. RekanVision Station adalah app terpisah. Supabase Development dan DTO bersama. BMKG OFFICIAL tetap dibedakan dari OBSERVATION/ANALYSIS/TEST/OPERATOR_DECISION. TEST tidak pernah menghasilkan peringatan publik atau klaim aman. Tidak ada migration, Cloud deployment, credential, atau production release tanpa ACC spesifik.
