# Peta teknis: codebase, API, dan data

## Repository dan entrypoints

| Komponen | Lokasi | Entry point / penting | Catatan |
|---|---|---|---|
| React Web + Admin | `rekansiaga-web/` | `src/main.tsx`, `src/app/App.tsx`, `src/app/router/router.tsx` | Vite, React, TS, React Router, TanStack Query, Zustand, Supabase JS, Zod, Lucide, Leaflet. |
| Flutter Android public | `rekansiaga-mobile-shared/` | `lib/main.dart`, `lib/core/routing/app_router.dart` | Flutter/Dart, Riverpod, GoRouter, Supabase Flutter, flutter_map; canonical Android source. |
| OpenCV PoC | `rekanvision-poc/` | `rekanvision_poc.py`, `evaluate_dataset.py`, `capture_camera.py` | Local-only; requirements pinned. No Git metadata in visible folder. |
| Supabase | `rekansiaga-web/supabase/` | `config.toml`, `migrations/`, `functions/`, `rollbacks/` | Migration source is not a live schema dump. |
| Requirements | `rekansiaga-web/docs/requirements/v2/` | `master-feature-traceability.csv`, `innovation-registry.csv` | 156 rows, 56 nominations; snapshot statuses may be stale. |

Web public routes are listed in [02](02_INVENTARIS_FITUR_DAN_CHECKLIST.md). Internal Web routes all nest below `ProtectedRoute` and role policy; Flutter route guard redirects reserved internal paths to public root. Flutter source still includes legacy unrouted auth/dashboard/admin-review/vision screens; they are not part of approved Android staff UX.

## React feature map

- `src/features/auth/`: Auth state, permissions, verified-staff resolver.
- `src/features/reports/`: Gateway client, submit/track model and API.
- `src/features/officialData/`: BMKG schemas, read-only Edge caller, panels.
- `src/features/regions/`: canonical region directory and selector.
- `src/features/maps/`, `articles/`, `guides/`, `disasters/`, `emergency/`, `donations/`, `notifications/`.
- `src/features/sentinel/`: Admin source observation/case/review service and DTO adaptation.
- `src/pages/admin/`: pages; `AdminSidebar`/`AdminLayout` under `src/components/layout/`.
- `src/app/router/`: lazy route definitions and centralized navigation.
- `supabase/functions/_shared/`: report contract/handler, config/CORS, token, BMKG parser, Sentinel handlers.

## Flutter feature map

- `lib/core/config/`, `core/routing/`, `core/theme/`, `core/accessibility/`.
- `features/public/`, `content/`, `official_data/`, `reports/`, `sos/` are public flows.
- `features/sentinel/` contains station/observation reader/operation source that must remain role/policy appropriate; it is not a reason to add Android Admin dashboard.
- `features/vision/` includes old `RekanVision Capture Lab` source, while router redirects `/rekanvision-lab`; the separate Station APK was not found.
- `features/auth/`, `dashboard/`, `admin_review/` contain old unregistered internal code. Do not add routes without an explicit architecture change.

## Supabase local migration inventory

Visible SQL files:

1. `001_rekansiaga_initial_schema.sql` — source declarations for 26 public core tables, helper/RPCs, indexes, triggers and policies.
2. `002_regions_integrity.sql` — region hierarchy/integrity functions/triggers.
3. `20261022190000_report_status_audit.sql` — report status audit/review changes.
4. `20261025204500_soft_delete_public_reports.sql` — soft delete and report update RPC changes.
5. `20261115090000_sentinel_internal_monitoring.sql` — 9 Sentinel tables, private bucket, RLS/read policies, role-gated/internal/service RPCs.
6. `20261115120000_sentinel_staff_case_creation.sql` — additive TEST-case open RPC, case-open audit table, idempotency/index controls.

The initial migration creates: `regions`, `data_sources`, `source_sync_logs`, `staff_profiles`, `roles`, `staff_role_assignments`, `disaster_events`, `event_updates`, `event_locations`, `public_reports`, `report_attachments`, `report_status_history`, `report_access_tokens`, `articles`, `mitigation_guides`, `mitigation_checklist_items`, `emergency_contacts`, `relief_locations`, `donation_campaigns`, `notification_rules`, `notification_subscriptions`, `notifications`, `notification_deliveries`, `audit_logs`, `app_settings`, and `api_idempotency_keys` (26 by source count; Cloud’s reported public count was 32 before Sentinel). Sentinel adds `sentinel_station_registry`, `sentinel_device_registry`, `sentinel_device_heartbeats`, `sentinel_source_checks`, `sentinel_calibrations`, `sentinel_observations`, `sentinel_monitoring_cases`, `sentinel_case_reviews`, `sentinel_registry_audit`; migration 2.1 adds `sentinel_case_open_audit`.

**Cloud state provenance:** owner reported migration 1 and postflight as successful: 9/9 Sentinel tables, RLS enabled, anonymous table access denied, no direct authenticated writes, 10 Sentinel RPCs, private `sentinel-evidence` bucket. Owner later reported applying the staff case creation migration; no fresh Cloud query/postflight evidence was supplied in this handoff. Do not rerun either migration. `supabase_migrations.schema_migrations` was absent in the owner’s SQL Editor query; do not fabricate migration history. Some user-facing project dashboard branch label showed `main / PRODUCTION`; project slug is `rekansiaga-dev`. Confirm target by project reference before any Cloud operation.

### Core canonical data concepts

- `regions(id,parent_id,code,name,region_type,...)`: canonical region type field is `region_type`; hierarchy by `parent_id`; code is preserved. Kuranji chain was verified read-only in Development 19 Nov.
- `roles`, `staff_profiles`, `staff_role_assignments`: staff authorization catalog. `has_staff_role(text[])` checks codes in DB; its Cloud metadata signature was user-provided/read-only evidence.
- `public_reports`, `report_attachments`, `report_status_history`, `report_access_tokens`, audit tables: anonymous report and private tracking/review flow; direct SQL policy acceptance remains incomplete.
- `articles`, `mitigation_guides`, checklist, emergency contacts, relief locations: published public content/reference datasets.
- `data_sources`, disaster events/updates/locations and notification tables: shared core; don’t create duplicate source/event/notification systems.
- Sentinel: station/device/heartbeat/source checks/calibration/observations/cases/reviews/audit. `mode`/TEST semantics must be server-enforced; bucket private.

## API and RPC map

| API/RPC | Purpose | Principal | Status/evidence |
|---|---|---|---|
| `bmkg-official-data?dataset=forecast&adm4=...` | Forecast, exact ADM4 | Public read via Edge | Live GET pass 19 Nov; 17 forecast rows Kuranji. |
| `bmkg-official-data?dataset=earthquakes` | Latest national quake | Public read | Live GET pass; source `/DataMKG/TEWS/autogempa.json`; national scope. |
| `...dataset=felt_earthquakes` | Felt quake list | Public read | Live GET pass; source `/DataMKG/TEWS/gempadirasakan.json`. |
| `...dataset=weather_alerts` / `cap_alert` | CAP feed/detail | Public read | Live GET pass; preserves source scope/expiry; do not infer Padang applicability. |
| `report-gateway` | Verify anti-bot/public submission and server-mediated report flow | Anonymous public request under configured verification | Source exists; no current full Web+Flutter end-to-end proof. Never disable CAPTCHA/gateway or expose service role. |
| `submit_public_report(...)` | Persist report from trusted Gateway | `service_role` only (source grant) | Source contract; Cloud functional acceptance needs current trace. |
| `track_public_report(p_tracking_code,p_access_token)` | Private tracking DTO | Gateway/service-mediated | Keep credential private. Do not use public table reads. |
| `review_public_report(...)`, `update_public_report_status(...)`, `soft_delete_public_report(...)` | Staff review/transition/audit | Staff/RPC specific grants | Source exists; Cloud/RLS/API full role tests remain blocked. |
| `sentinel-device-ingest` | Scoped device heartbeat/observation/case ingest | device credential validated by backend | Owner reported function deployed; HTTP 503 diagnostic was previously observed, later observations reportedly visible; full E2E not proven. |
| `sentinel-source-observe` | Staff source check and optional internal case | Authenticated staff + server role | Owner reported deployed. |
| `sentinel_station_dashboard()` | Staff station/read summary | authenticated role-gated RPC | Cloud table/RPC presence user-reported; current API/runtime not independently tested. |
| `sentinel_create_station`, `sentinel_register_device`, `sentinel_issue_device_token` | Register internal test station/device | super_admin | Tokens must remain private. |
| `sentinel_ingest_heartbeat`, `sentinel_ingest_observation`, `sentinel_open_case`, `sentinel_review_case` | Device ingest and case workflow | service-role RPC behind Edge; review authenticated role | Source signatures/grants in local migration. Never call DB write in this handoff. |
| `sentinel_open_test_case_from_observation(uuid)` | Open internal TEST case from observation | authenticated allowed staff role via RPC | Added locally and owner applied per report; no current postflight proof in this handoff. |

### Edge Function directories

`article-media`, `public-article-cover`, `event-media`, `report-gateway`, `report-publication`, `sos-relay`, `bmkg-official-data`, `sentinel-source-observe`, `sentinel-device-ingest`. Directory existence does not prove deployment/active version. Owner-reported deployments exist for BMKG and two Sentinel functions; no redeploy is authorized by handoff.

## Migration, RLS, Storage caveats

Local initial schema declares RLS/policies and explicit grants. Sentinel migration uses staff read policies and private storage object policy; writes go through RPC/Edge, not client table INSERT. Migration source is not evidence of current remote policy. Existing Phase 4A docs report a staging metadata baseline with findings and conflicting historical status. There is no current comprehensive Cloud ACL/RLS/API read-only snapshot here. Do not modify `schema_migrations`, grant defaults, RLS, RPC, bucket or data without explicit approval.

## Environment variable names only

Web `.env.example` names include `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`, write/feature toggles (article, report, public config, location/verified map, SOS, Sentinel), `VITE_TURNSTILE_SITE_KEY`, and related approval flags. Flutter config template uses `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`; it can also read supported Vite-prefixed variables depending on `main.dart`. `report-gateway/.env.example` includes only server-side environment variable names. **No values belong in this handoff.**

## Business status and enums

TRD defines separate axes; don’t combine them: observation quality `VALID/LOW_CONFIDENCE/INVALID_CALIBRATION/UNREADABLE`; device `ONLINE/STALE/OFFLINE/UNKNOWN`; case `OPEN/IN_REVIEW/RESOLVED/DISMISSED`; authority/data class `OFFICIAL/OBSERVATION/ANALYSIS/USER_REPORT/OPERATOR_DECISION/TEST`; official lifecycle `SCHEDULED/ACTIVE/EXPIRED/CANCELLED/UNKNOWN`. Verify exact deployed constraints before relying on these as current database enums.

