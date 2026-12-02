# Inventaris fitur dan checklist berbasis bukti

Inventaris ini disusun dari route dan direktori source pada 20 Nov 2026, bukti test yang tercatat, dan keterbatasan runtime. **Source ada bukan berarti feature complete.** Route Web di bawah diambil dari `src/app/router/router.tsx`; route Flutter dari `lib/core/routing/app_router.dart`.

Kolom `Kode` = source ditemukan; `Tes` = relevant local test; `Cloud` = live/Cloud evidence; `Runtime` = browser/Android run dalam skenario; `Security` = role/negative test memadai. `[x]` hanya untuk bukti dimensi tersebut.

## Web publik

| Area/route | File utama | Kode | Tes | Cloud | Runtime | Security | Status / gap |
|---|---|---:|---:|---:|---:|---:|---|
| Home `/` | `src/pages/public/HomePage.tsx` | [x] | [x] historical Gate 7 | [ ] | [ ] saat handoff | N/A | Existing; visual source ada, current browser runtime belum dibuktikan. |
| Informasi `/informasi`, artikel `/informasi/:slug` | `InformationPage`, `ArticleDetailPage`, `features/articles` | [x] | [x] beberapa test/fixture historis | [ ] acceptance live terbaru | [ ] | public-read | Existing; isi/database mutakhir perlu verifikasi. |
| Pemantauan `/pemantauan`, detail `/:id` | `MonitoringPage`, `DisasterDetailPage`, `features/officialData` | [x] | [x] BMKG 18/18 local | [x] BMKG GET API 19 Nov; bukan browser | [ ] E2E permission tak terkait reader | BMKG data endpoint live; UI render belum verified. |
| Peta `/peta` | `MapPage`, `features/maps/PublicMap.tsx` | [x] | [x] local checks historical | [ ] | [ ] | privacy projection needs review | Existing map. Report verification-to-map flow not fully accepted. |
| Laporan `/laporan` | `ReportPage`, `features/reports/reportApi.ts` | [x] | [x] 26 MVP/gateway historical; 19 Flutter relevant | [ ] latest submit E2E Cloud | [ ] | Gateway/captcha/API security incomplete | Anonymous flow code exists; submit→receipt→review→track runtime parity NOT VERIFIED. |
| Tracking `/laporan/lacak` | `ReportTrackingPage` | [x] | [x] historical | [ ] | [ ] | token/RK2 Cloud scope pending | Existing tracking UI/service; no current end-to-end proof. |
| Donasi `/donasi` | `DonationPage` | [x] | [ ] | [ ] | [ ] | simulation | Simulation only; no payment processing. |
| Panduan `/panduan`, detail `/:id` | `GuidePage`, `GuideDetailPage` | [x] | [x] historical | [ ] live content | [ ] | public-read | Existing. Offline claim and runtime need separate verification. |
| Darurat `/darurat` | `EmergencyPage` | [x] | [ ] | [ ] | [ ] | public | Existing code; numbers/content must remain verified/attributed. |
| 403, wildcard | `UnauthorizedPage`, `NotFoundPage` | [x] | [x] auth fixture historical | [ ] | [ ] | N/A | Existing route UX; not security proof. |

## Dashboard Admin Web

| Route | Fitur | Kode | Tes | Cloud | Runtime | Security | Status / gap |
|---|---|---:|---:|---:|---:|---:|---|
| `/admin/login` | Auth login | [x] | [x] 23 auth tests historical/mock | [ ] all role acceptance | [ ] user-reported tests only | PARTIAL; session/role API Cloud matrix open. |
| `/admin` | Dashboard | [x] | [x] | [ ] | [ ] | PARTIAL | Widgets/summary tidak membuktikan sumber operasional. |
| `/admin/laporan`, `/:id` | Review laporan | [x] | [x] 12 scope, 26 MVP (historical) | [ ] current role/API E2E | [ ] | BLOCKED by Phase 4A | RPC/source ada; authorized live review→tracking belum diverifikasi. |
| `/admin/sos` | SOS | [x] | [x] SOS relay local suite historical | [ ] | [ ] | PARTIAL | Ada; dispatch resmi tidak diasumsikan. |
| `/admin/kejadian` | Event admin | [x] | [x] fixture/local historical | [ ] | [ ] | BLOCKED | CRUD Cloud/role acceptance is not complete. |
| `/admin/artikel`, `/admin/panduan` | CMS | [x] | [x] historical | USER-REPORTED prior workflow only | [ ] | BLOCKED | CMS code exists; no current independent end-to-end proof. |
| `/admin/kontak-darurat`, `/admin/lokasi-bantuan` | Reference data | [x] | [x] historical | USER-REPORTED past live edits | [ ] | BLOCKED | Recent Cloud state not revalidated; past writes are historical/user-reported. |
| `/admin/audit`, `/admin/staf`, `/admin/notifikasi`, `/admin/sumber-data`, `/admin/pengaturan` | Internal administration | [x] | partial | [ ] | [ ] | BLOCKED | Menu/page existence does not mean grants or service CRUD exists; several read/write paths are limited or placeholders. |
| `/admin/sentinel` | Source/stations/observations/cases/reviews | [x] | [x] model/handler local suites historically | user reports DB/deploy; observations shown previously | [ ] current runtime | BLOCKED/partial | UI/SQL/RPC exists; full observation→case→review→audit→Flutter proof absent. |

Canonical backend role codes and UI route matrix are in [04](04_SECURITY_PHASE_4A_DAN_BLOCKERS.md). Labels `admin`, `staff`, `operator`, `super_admin` are not interchangeable.

## Flutter Android — masyarakat

Registered routes: `/`, `/sos`, `/article/:slug`, `/pemantauan`, `/panduan`, `/submit-report`, `/my-reports`. Deprecated constants and old source folders exist for `/staff-login`, `/staff-dashboard`, `/profile`, `/staff-sentinel`, but router redirects internal routes to public root; they are **not valid Android admin features**. Admin work stays Web-only.

| Module | Main source | Kode | Tes | Cloud | Runtime | Status / gap |
|---|---|---:|---:|---:|---:|---|
| Public home/navigation | `features/public/...` | [x] | partial | [ ] | [ ] | Existing; current POCO visual audit not available. |
| Official data/pemantauan | `features/official_data`, `pemantauan_page.dart` | [x] | [x] 9 BMKG relevant / included in 19 suite | shared Edge current live Web only | [ ] | Contract is implemented; Android live UI NOT TESTED. |
| Region selector/report | `features/reports/data/region_repository.dart`, `submit_report_page.dart` | [x] | [x] | Kuranji hierarchy VERIFIED CLOUD read-only | [ ] | Canonical `region_type`; ADM4 pass-through. |
| Anonymous report/receipt/tracking | `report_submission_repository_impl.dart`, `gateway_report_receipt.dart`, `report_tracking.dart`, pages | [x] | [x] report UI, receipt, tracking | [ ] full Gateway E2E current | [ ] | Source/local tests; Cloud roundtrip and parity not verified. |
| Content/guides/maps/SOS | `features/content`, `features/public`, `features/sos` | [x] | partial | [ ] current data | [ ] | Existing modules; accessibility/offline/runtime require proof. |
| Auth/profile/dashboard/admin review old modules | `features/auth`, `dashboard`, `admin_review` | [x] legacy source | [x] some tests | [ ] | [ ] | Router excludes staff/admin; treat as stale/unrouted source until removed by approved cleanup. |
| Sentinel/rekanvision | `features/sentinel`, `features/vision` | [x] code | partial | observations user-reported; no complete parity proof | [ ] | Public Flutter app must not host staff dashboard or become permanent camera station. |

## Backend, sources, and PoC

| Area | Source/schema | Code | Local test | Cloud/runtime | Status |
|---|---|---:|---:|---:|---|
| Report Gateway and tracking | `functions/report-gateway`, `report-publication`, shared contracts/RPC | [x] | [x] historical package suites | [ ] current public workflow | PARTIAL; anonymous submit + safe tracking acceptance outstanding. |
| BMKG Edge | `functions/bmkg-official-data`, `_shared/bmkgRuntime.mjs` | [x] | [x] 18/18 | [x] read-only Dev live 19 Nov | API datasets PASS; Web/Android UI cross-runtime acceptance incomplete. |
| Location Alerts | existing functions/config and React page | [x] | [x] 8 local (historical PGlite/mock) | operator previously said Dev schema checks; feature flag OFF per checkpoint, Flutter parity absent | BLOCKED/PARTIAL; no duplicate publisher. |
| Sentinel DB/Edge | migrations `20261115...`, two functions, shared handlers | [x] | [x] local handler/migration tests historical | migration/deploy user-reported, two observations read in Admin user-reported; ingest 503 historically seen and diagnostic deployed; no full E2E | PARTIAL; case/review/audit parity incomplete. |
| RekanVision local | `rekanvision-poc/*.py` | [x] | [x] 10/10 Nov 19 | [ ] physical camera/ground truth | Synthetic-only validation. |
| RekanVision Station APK | separate app | [ ] in workspace | [ ] | [ ] | NOT IMPLEMENTED/NOT FOUND in visible workspace. Existing `pull_android_capture.py` instructions refer to legacy Flutter capture flow. |

## Backlog and deferred scope

- RekanCircle, RekanSense, RekanPlan, RekanSafePoint, RekanRelay and N01–N26/R01–R30 are **NOMINATED/R&D** unless separately approved. Full register lives in `docs/requirements/v2/innovation-registry.csv`.
- Optional public accounts, family sharing, dispatch to emergency services, iOS/PWA production, payments, paid hardware/cloud, regional expansion, release/version lifecycle, PVMBG/hydrology integrations, production deployment: **BACKLOG / NOT NOW**.
- See [07](07_DECISION_LOG_OPEN_QUESTIONS.md) for source conflicts and [06](06_ROADMAP_RECONCILED_DAN_NEXT_ACTIONS.md) for execution dependencies.
