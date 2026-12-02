# Security Phase 4A dan blocker

## Keputusan status

**Phase 4A: BLOCKED. Phase 4B: NOT RUN.** Ini mengikuti laporan keamanan bertanggal 23 Oktober 2026 dan tidak ditutup oleh test mock, user-reported browser login, atau keberhasilan fitur Sentinel lainnya. Pada 20 November tidak ada fresh end-to-end audit autentikasi/API/RLS semua role yang tersedia. Metadata temuan lama tidak otomatis dianggap kondisi Cloud saat ini; perlu audit read-only baru oleh operator berwenang sebelum menyatakan temuan masih berlaku atau sudah tertutup.

## Role backend yang canonical

| Kode role database | Label fungsi pada UI | Akses route Web yang dideklarasikan | Yang tetap harus dibuktikan di backend |
|---|---|---|---|
| `super_admin` | Super Admin | Dashboard + semua route admin termasuk staf, sumber data, Sentinel, setting | API allow sesuai route/tabel, direct write tetap minimal. |
| `information_manager` | Pengelola Informasi | Dashboard, kejadian, artikel, kontak darurat, lokasi bantuan, notifikasi | Grants/RLS/CRUD role sesuai dan tidak lebih luas dari kontrak. |
| `report_verifier` | Verifikator Laporan | Dashboard, laporan, SOS | Foreign row isolation, review RPC allow, semua write/audit atomik. |
| `mitigation_editor` | Editor Mitigasi | Dashboard, panduan | Content update/publish scope hanya yang diizinkan. |

Sumber UI: `src/types/auth.ts`, `src/features/auth/permissions.ts`; query profile, assignment, roles: `src/features/auth/authService.ts`. Kata produk `admin`, `staff`, `operator` adalah label, bukan kode role yang boleh dimasukkan ke payload backend. Tidak ada auto-promotion/default role. Guard UI tidak menggantikan RLS.

## Temuan historis dan status yang benar

| ID | Temuan dalam audit 22–23 Okt | Status saat handoff | Tindakan aman berikut |
|---|---|---|---|
| META-01 | Role SELECT/catalog policy pada baseline yang diperiksa hanya cocok untuk `super_admin`; data staf terbatas berpotensi tidak dapat membaca assignment/roles yang diperlukan. | HISTORICAL finding; belum ada bukti fresh Cloud menyatakan masih/ sudah terjadi. Authenticated cross-role API belum PASS. | Query katalog read-only terbaru dan uji role akun yang sudah disediakan; jangan ubah grants/policy dulu. |
| META-02 | Baseline metadata melaporkan EXECUTE anonymous pada review RPC; laporan berikutnya menyatakan pada staging probe anon diputus/ditolak setelah remediation tertentu. | Status kontradiktif secara historis dan tidak terkonfirmasi untuk Dev saat ini. | Periksa exact RPC ACL di target Development; negative unauth request. Jangan menjalankan deployment/migration lama lagi. |
| META-03 | Broad default privileges untuk future objects pernah dilaporkan pada owner/provider scope. | HISTORICAL; tidak ada pemeriksaan Dev terbaru pada handoff. | Read-only inspect ACL/default privileges dan function grants; jangan menjalankan ALTER DEFAULT PRIVILEGES tanpa ACC khusus. |
| SEC-01–04 | API/RLS/session/role/laporan/tracking/storage boundary acceptance belum lengkap. | BLOCKED / NOT VERIFIED. | Jalankan matrix positif-negatif cross-role menggunakan akun/fixture uji dan output yang disanitasi. |

Dokumen rinci: `docs/phase4a-final-report.md`, `phase4a4-final-baseline-audit.md`, `phase4a-remediation-validation.md`, `authentication.md`, `authorization-matrix.md`, `docs/audits/phase4a4-*`. Laporan lama memuat chronology yang beberapa bagiannya sudah diganti status kemudian; baca bagian status paling atas, bukan salin satu paragraph historis terpisah.

## Bukti yang tersedia, cakupan terbatas

- **PASS LOCAL historical:** 34/34 Phase 4A package/local tests dan 23/23 auth tests tercatat pada laporan 23 Okt; memakai mock/sintetis, tidak menjalankan real JWT/API SQL untuk seluruh role.
- **USER-REPORTED LIVE:** Super Admin dapat membuka `/admin`; akun biasa dialihkan ke `/403`. Tidak diketahui waktu/akun/bukti lengkap dan tidak membuktikan endpoint/tabel lain.
- **PASS anonim terbatas:** dokumentasi menyebut tiga SELECT anonim ke `staff_profiles`, `staff_role_assignments`, `roles` ditolak HTTP 401 / SQLSTATE 42501 pada probe lama. Ini hanya tiga request tersebut.
- **BLOCKED:** limited roles read access, authenticated owner/foreign row, reviewer RPC allow/deny, active/inactive profile, logout/token revocation, API deep links, report tracking token, media/bucket access, case review concurrency/atomicity, default privilege acceptance, Phase 4B.
- **USER-REPORTED Sentinel:** migration/postflight mencatat RLS/private bucket/no direct writes dan dua Observasi TEST tersimpan/dibaca Admin; token device privat. Tidak membuktikan seluruh endpoint API role matrix, review audit, atau public deny end-to-end.

## Matrix minimum untuk penutupan

| Uji | Akun/peran | Expected | Status |
|---|---|---|---|
| Login valid/invalid, sesi expiry, refresh, logout, account switch | Masing-masing role uji + anon | Generic error / route tepat; role diverifikasi ulang; API menolak sesi tak sah | BLOCKED live |
| Read own profile/assignment dan foreign profile/assignment | authenticated role / ordinary user | Own sesuai policy; foreign/admin metadata deny/zero rows tanpa kebocoran | BLOCKED live |
| GET resource yang diizinkan dan dilarang | empat role canonical | Allow hanya menurut matrix route dan backend contract; no hidden fallback | BLOCKED live |
| Report submit/track token invalid, expired, revoked, foreign, valid | anon/Gateway | Hanya valid credential dapat melihat DTO terbatas; secret tidak log | BLOCKED live |
| Report/Sentinel review | authorized vs unauthorized | unauthorized ditolak pada RPC; authorized transition/audit atomik | BLOCKED live |
| TEST event mencoba public query/alert | anon/public reader | Tidak terlihat/dapat dipublish, meski client mengubah flag | BLOCKED end-to-end |
| Private evidence | anon/ordinary/staff | anon/role tak berhak denied; object tetap private | BLOCKED fresh proof |
| Duplicate/concurrent case/review | dua sesi sah | idempotency/lock/version mencegah duplikasi dan lost update | BLOCKED Cloud |

**P0 exit:** state Dev terinventarisasi read-only, API/RLS deny/allow proof tersedia, role mapping disepakati, sesi/ownership/privacy/TEST isolation lulus, Flutter runner/runtime evidence relevan ada. Tidak ada langkah ini yang mengizinkan broad grant/RLS changes. Semua secret dibaca lokal tanpa output; log disanitasi.
