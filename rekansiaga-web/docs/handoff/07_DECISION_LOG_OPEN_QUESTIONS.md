# Decision log dan pertanyaan terbuka

## Keputusan pemilik yang berlaku

| Keputusan | Implikasi kerja |
|---|---|
| Demonstrasi akademik melalui localhost; Supabase `rekansiaga-dev` untuk backend demo | Tidak deploy production/hosting/Play Store; jangan menyebut service operasional. |
| Dashboard Admin internal hanya Web; Android app untuk masyarakat | Jangan menambah dashboard/role/admin route Android. Route lama Flutter redirect ke public root. |
| Canonical backend roles: `super_admin`, `information_manager`, `report_verifier`, `mitigation_editor` | Jangan menerjemahkan product label secara improvisasi; jangan rename role/schema tanpa keputusan. |
| Laporan MVP anonim tanpa akun; tracking dengan secret credential; review berizin di Web | Jangan menambah akun publik wajib; jangan mengekspos tracking token atau direct table read. |
| Satu Supabase/backend dan kontrak; reuse Gateway, Location Alerts, BMKG Edge, Sentinel | Tidak membuat backend/publisher/adapter tandingan per platform. |
| OFFICIAL/OBSERVATION/ANALYSIS/USER_REPORT/OPERATOR_DECISION/TEST terpisah | Data TEST tidak ke public alert; sumber BMKG tidak ditafsir ulang jadi severity lain. |
| `UNKNOWN/STALE/OFFLINE` bukan `SAFE` | Tidak mengarang angka risiko atau status aman. |
| Padang pilot teknis, Kuranji calon lokasi; geografi nasional dipertahankan | Dataset nasional bukan klaim operasi nasional. ADM4 pass-through; scope CAP harus dihormati. |
| RekanVision Station adalah aplikasi Android terpisah; RekanSiaga Mobile publik | Gunakan komponen Camera Lab yang ada bila cocok; tidak membuat aplikasi/data store kedua. |
| Telemetri/read model didahulukan dari video live; local stream gratis; no Supabase Storage streaming | Evidence selektif/private. Kamera tidak kirim terus-menerus ke DB. |
| PoC wadah air + penggaris; Python/OpenCV lokal | Ukur cm; bukan debit/banjir nyata. Laporkan MAE/RMSE/valid-read-rate sebelum klaim kalibrasi. |
| Free tools/services saja; no Docker Desktop, hardware purchases, paid cloud | Gunakan Windows, Android phone, Python, Wi-Fi, free Dev quota. |
| Migration/deploy/secret change/commit perlu scoped approval | Local read-only/source tests dapat dilakukan; no Cloud writes without new approval. |
| Global UX policy: Simple UX, Powerful Backend, Secure by Design, Demo-Ready | UX dipermudah; auth/RLS/audit tidak dilemahkan; truthful error/stale/offline; parity. |

## Konflik atau perbedaan dokumen dan source

1. **Pilot operator vs akses role:** BRD menyebut operator/relawan sebagai persona tetapi saat ini role backend/permissions mengatur Admin Web; tidak ada bukti role operasional/mitra di BPBD. Pakai persona simulasi, jangan klaim kemitraan.
2. **Role label:** prompt historis memakai admin/staff/super_admin secara umum; implementasi canonical terdiri dari empat kode di atas. Permission UI table tidak membuktikan RLS match.
3. **Android legacy source:** direktori `auth`, `dashboard`, `admin_review`, `sentinel`, `vision` masih berisi source; router saat ini tidak mendaftarkan staff/admin/capture routes. Source presence bukan produk terpapar.
4. **Android vision docs:** README PoC menyuruh membuka RekanVision Capture Lab di aplikasi Flutter lama; keputusan permanen mengharuskan Station terpisah. Instruksi tersebut historis/stale sampai Station ada.
5. **Cloud migration history:** owner melaporkan Sentinel migrations diterapkan SQL Editor, tetapi `supabase_migrations.schema_migrations` tidak ada. Jangan insert version secara manual atau jalankan ulang migration.
6. **Role resolution:** local frontend expects SELECT `staff_profiles`, assignments, roles; audit metadata historical flags a mismatch for limited roles. Current Development needs read-only verification; don't assume either state.
7. **Location Alerts:** existing writer/readers exist; checkpoint flagged Web feature OFF and Flutter parity absent. Do not activate or duplicate publisher.
8. **Historical feature-ready claims:** earlier summaries sometimes call a gate complete after source/test. Mandatory global policy now defines complete only after real use, security/error behavior, usability and parity.
9. **Environment path:** user earlier referenced `D:\Alur RekanSiaga`; actual folder in workspace is `D:\Rekan Siaga\Alur RekanSiaga`.

## Pertanyaan yang belum terjawab

- Siapa calon operator/relawan yang akan memberi feedback akademik dan apakah ada persetujuan tertulis?
- Apa daftar permission formal untuk empat kode role dan apakah matriks `permissions.ts` telah disetujui sebagai product policy?
- Apakah META-01/02/03 saat ini masih berlaku di Development? Belum ada fresh full snapshot.
- Apakah migration `20261115120000_sentinel_staff_case_creation.sql` postflight berhasil, RPC accessible only to intended authenticated roles, dan case-open audit RLS tepat? Riwayat user mengatakan migration berhasil; bukti postflight terbaru tidak ada di handoff.
- Apakah two Edge Functions Sentinel deployment versions currently active after diagnostic? Owner reported deployment; current version/log not independently checked here.
- Apakah HTTP 503 root cause `sentinel_ingest_observation` sudah benar-benar teridentifikasi dan ditutup? Last evidence in workspace includes original HTTP 503 and later two stored observations reported; diagnostic causal resolution not confirmed.
- Apakah Web location alerts and Flutter public location alerts remain disabled/current state? Don't change before read-only check.
- Golden fixture normalized yang disepakati untuk Web/Flutter belum ada/ditemukan.
- Apakah `.env` lokal Flutter berisi public Development config yang tidak expired? Handoff tidak menyimpan atau memeriksa nilainya.
- Station APK, capture method, local transport and retention remain to be implemented/evaluated.
- Data retensi foto/evidence, geoprivacy, rate/cost limits and source license/terms require owner decisions before field use.
- P0 Phase 4A/P1 acceptance and timing/capacity for one-month deadline remain unresolved.

## Backlog: bukan komitmen

N01–N26/R01–R30 tetap nominated R&D. Optional public accounts, family check-in, advanced SOS dispatch, PVMBG/hydrology adapters, safe-point/shelter data, LoRa/solar/satellite, national rollout, iOS/PWA production, online payments, SemVer/release-notice system are deferred/backlog. The innovation registry is the authoritative list; this handoff does not promote any nomination.
