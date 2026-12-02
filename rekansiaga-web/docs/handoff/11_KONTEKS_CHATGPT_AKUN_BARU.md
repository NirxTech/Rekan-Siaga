# Konteks ChatGPT untuk akun baru

**Snapshot:** 20 November 2026, Asia/Jakarta. Dokumen ini memberi konteks percakapan; source code, empat pedoman, `AGENTS.md`, dan dokumen handoff tetap menjadi sumber kebenaran.

## Tujuan dan batas proyek

RekanSiaga adalah demonstrasi akademik lokal, bukan layanan produksi. Website publik dan Dashboard Admin/Staff berada pada React; Android Flutter adalah aplikasi masyarakat. RekanVision Station adalah aplikasi Android terpisah untuk kamera TEST. Semua platform memakai Supabase Development bersama dan kontrak Sentinel yang sama. Jangan menambah dashboard petugas ke aplikasi masyarakat.

Seluruh pekerjaan tunduk pada `AGENTS.md`: UX sederhana, backend kuat, secure by design, demo-ready, lintas platform, tanpa biaya tambahan. TEST/internal tidak boleh menjadi peringatan publik atau klaim keselamatan. Jangan deploy, menjalankan migration Cloud, mengubah secrets/RLS, atau commit tanpa persetujuan terbatas yang eksplisit.

## Status berbukti

- Source Web dan Flutter kaya fitur, tetapi kedua repository `main` sangat dirty. Tidak ada reset/stash/checkout/clean; semua perubahan existing harus dipertahankan.
- Empat dokumen v2 tanggal 6 Nov dibaca penuh. BRD merupakan rancangan kebutuhan, TRD draft/testable, TDD design-only, Roadmap read-only plan. Berkas berada di `D:\Rekan Siaga\Alur RekanSiaga\`; dokumen pendukung yang dirujuk tetapi tidak ditemukan dicatat di [09](09_MANIFEST_REPO_DAN_SETUP.md).
- Flutter 3.47.2 / Dart 3.13.2. `flutter analyze --no-pub` lulus; target report/official data/environment test lulus 19/19. Flutter runtime pada POCO tidak diuji dalam snapshot ini.
- Region Kuranji dan parent chain diverifikasi read-only di Development: ADM4 `13.71.09.1007`, Kuranji/Kuranji/Kota Padang, 19 Nov.
- BMKG: 18/18 test Web, subset Flutter terkait lulus, dan live API Development untuk forecast, CAP, gempa serta gempa dirasakan lulus pada 19 Nov. Ini tidak membuktikan UI/runtime lintas platform atau kecocokan fixture golden.
- OpenCV synthetic suite 10/10 lulus di `.venv` lokal. Tidak ada ground truth kamera fisik, MAE/RMSE, atau valid-read rate lapangan.
- Phase 4A tetap BLOCKED. Sentinel migration/function/observations sebagian dilaporkan berhasil pemilik, tetapi case→review→audit→Admin+Flutter end-to-end belum dibuktikan.
- P0/P1 bukan COMPLETED; P2.1 belum memiliki hasil terkonfirmasi. Detail dan evidence ada pada dokumen [04](04_SECURITY_PHASE_4A_DAN_BLOCKERS.md), [05](05_TEST_EVIDENCE_DAN_PERANGKAT.md), [06](06_ROADMAP_RECONCILED_DAN_NEXT_ACTIONS.md).

## Arahan untuk percakapan baru

1. Baca `AGENTS.md`, [00](00_README_MULAI_DI_SINI.md), [10](10_PROMPT_TUNGGAL_UNTUK_CODEX_AKUN_BARU.md), dan empat pedoman sebelum bertindak.
2. Periksa `git status` read-only di Web dan Flutter. Cocokkan dengan snapshot status di [09](09_MANIFEST_REPO_DAN_SETUP.md); jangan hilangkan perubahan sebelumnya.
3. Mulai dari satu perubahan lokal terarah yang menyelesaikan kebutuhan nyata. Golden parity BMKG Web–Flutter pada fixture ternormalisasi adalah kandidat berikutnya; jangan buat adapter kedua atau mutasi Cloud.
4. Tunjukkan bukti yang benar-benar berjalan. Pisahkan source found, test local, live Cloud, dan runtime device. Tandai yang tidak diuji sebagai NOT TESTED.
5. Catat perbedaan kontrak/status Web–Android dan dampak pada traceability. Jangan klaim fitur DONE sebelum alur inti dan parity target diuji.

Hindari audit ulang besar, roadmap baru, redesign, dokumentasi duplikat, test Cloud write, serta klaim readiness produksi.
