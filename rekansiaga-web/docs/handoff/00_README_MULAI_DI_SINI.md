# RekanSiaga v2 — mulai di sini

**Snapshot serah-terima: 20 November 2026 (Asia/Jakarta).** Ini adalah handoff berbasis source dan bukti yang tersedia di workspace `D:\Rekan Siaga`. Handoff tidak menyatakan produk selesai, aman untuk operasional, atau siap diluncurkan ke publik.

## Ringkasan eksekutif

RekanSiaga adalah demonstrasi akademik localhost dengan Web React/Vite, Dashboard Admin Web, aplikasi Android Flutter untuk masyarakat, Supabase Development bersama, dan PoC OpenCV lokal. Empat dokumen v2 adalah rancangan/requirements per 6 November 2026; keberadaan requirement bukan bukti implementasi. Role backend kanonis adalah `super_admin`, `information_manager`, `report_verifier`, dan `mitigation_editor`.

Status terkini: core publik dan Admin memiliki banyak source yang dapat dipakai ulang; adapter BMKG lolos tes lokal Web/Flutter dan live check Web ke `rekansiaga-dev` terakhir lulus pada 19 November 2026; `region_type` dan hierarchy Kuranji telah diverifikasi read-only di Cloud pada sesi yang sama; OpenCV synthetic regression 10/10 lulus. Namun Phase 4A tetap **BLOCKED**, P0/P1 tetap **PARTIAL/BLOCKED**, Sentinel end-to-end Cloud/admin/mobile belum dibuktikan, runtime POCO tidak tersedia untuk sesi audit terakhir, dan parity BMKG dengan fixture byte-identik belum diuji. P2.1 tidak memiliki hasil terkonfirmasi dalam bukti handoff ini.

Kedua repository Git memiliki perubahan lokal yang sangat banyak dan belum di-commit. Jangan reset, checkout, stash, clean, atau menganggap perubahan itu hasil satu task. RekanVision PoC bukan Git repository pada snapshot ini. Lihat manifest lengkap di [09](09_MANIFEST_REPO_DAN_SETUP.md).

## Cara membaca status

- **EXISTING CODE**: source ditemukan; tidak berarti berjalan.
- **PASS LOCAL / VERIFIED LOCAL**: command/test lokal dijalankan dan hasil tercatat.
- **VERIFIED CLOUD**: read-only/live check Development dengan waktu/scope tercatat; tidak otomatis membuktikan hak akses semua role.
- **VERIFIED RUNTIME**: browser/perangkat benar-benar menjalankan skenario; harus ada bukti khusus.
- **PARTIAL**: bagian tertentu terbukti; acceptance utuh belum terpenuhi.
- **BLOCKED**: prasyarat akses/keamanan/lingkungan belum terpenuhi.
- **NOT TESTED / NOT IMPLEMENTED / BACKLOG**: belum dibuktikan / source target tidak ditemukan / sengaja ditunda.
- **HISTORICAL ONLY / USER-REPORTED**: laporan lama atau laporan pemilik, bukan pengukuran Codex saat ini.

Tanda `[x]` hanya berlaku untuk kolom/dimensi yang disebut, bukan untuk keseluruhan fitur.

## Urutan membaca

1. [01 — Ekosistem dan arsitektur](01_EKOSISTEM_DAN_ARSITEKTUR.md)
2. [02 — Inventaris fitur dan checklist](02_INVENTARIS_FITUR_DAN_CHECKLIST.md)
3. [03 — Codebase, API, dan data](03_TEKNIS_CODEBASE_API_DATA.md)
4. [04 — Security Phase 4A dan blocker](04_SECURITY_PHASE_4A_DAN_BLOCKERS.md)
5. [05 — Test evidence dan perangkat](05_TEST_EVIDENCE_DAN_PERANGKAT.md)
6. [06 — Roadmap P0–P8 dan next actions](06_ROADMAP_RECONCILED_DAN_NEXT_ACTIONS.md)
7. [07 — Decision log dan pertanyaan](07_DECISION_LOG_OPEN_QUESTIONS.md)
8. [08 — UI, branding, dan demo](08_UI_UX_BRANDING_DAN_DEMO.md)
9. [09 — Manifest repo dan setup](09_MANIFEST_REPO_DAN_SETUP.md)
10. [10 — Prompt tunggal Codex penerus](10_PROMPT_TUNGGAL_UNTUK_CODEX_AKUN_BARU.md)
11. [11 — Konteks ChatGPT akun baru](11_KONTEKS_CHATGPT_AKUN_BARU.md)
12. [12 — Requirement traceability](12_REQUIREMENT_TRACEABILITY_MATRIX.md)
13. [13 — Ringkasan satu halaman](13_RINGKASAN_STATUS_1_HALAMAN.md)

## Source of truth

- Empat dokumen: [`01_BRD_RekanSiaga_v2.docx`](../../../Alur%20RekanSiaga/01_BRD_RekanSiaga_v2.docx), [`02_TRD_RekanSiaga_v2.docx`](../../../Alur%20RekanSiaga/02_TRD_RekanSiaga_v2.docx), [`03_TDD_RekanSiaga_v2.docx`](../../../Alur%20RekanSiaga/03_TDD_RekanSiaga_v2.docx), dan [`04_ROADMAP_RekanSiaga_v2.docx`](../../../Alur%20RekanSiaga/04_ROADMAP_RekanSiaga_v2.docx). Dokumen dibaca penuh pada 20 November. Salinan path `D:\Alur RekanSiaga` tidak ada; path sebenarnya berada di bawah workspace.
- Register 156 item: [`docs/requirements/v2/master-feature-traceability.csv`](../requirements/v2/master-feature-traceability.csv). Snapshot register perlu dibaca bersama status/source terbaru pada handoff ini.
- Aturan permanen proyek: [`AGENTS.md`](../../../AGENTS.md).
- Checkpoint implementation/security: [`docs/development-status.md`](../development-status.md), [`docs/phase4a-final-report.md`](../phase4a-final-report.md), [`docs/phase4a-remediation-validation.md`](../phase4a-remediation-validation.md), [`docs/mvp-shared-contract.md`](../mvp-shared-contract.md), [`docs/official-data-contract.md`](../official-data-contract.md).
- Source canonical: `rekansiaga-web/`, `rekansiaga-mobile-shared/`, `rekanvision-poc/`.

## Hal yang tidak boleh diasumsikan

- Migration, tabel, function berstatus ACTIVE, hasil test mock, build APK, atau UI yang tampil sendiri tidak membuktikan alur end-to-end.
- Laporan pemilik mengenai migrasi Sentinel dan live BMKG adalah **USER-REPORTED** kecuali terdapat output/query Codex bertanggal di dokumen ini.
- Jangan mengklaim Phase 4A, Sentinel M3/M4, runtime Flutter/POCO, CV akurasi, UAT, atau public alerts selesai.
- Tidak ada credential, token, JWT, service key, device token, PII, atau nilai `.env` dalam handoff.

