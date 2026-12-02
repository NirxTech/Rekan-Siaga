# Roadmap v2 yang direkonsiliasi dan tindakan berikutnya

Roadmap ini mencerminkan status pada 20 Nov 2026; bukan roadmap baru atau persetujuan cloud. Gate berbasis bukti tetap berlaku.

## Status fase

| Fase | Objective dan requirement | Existing evidence | Status | Blocker/acceptance gate | Task berikutnya yang dapat dieksekusi |
|---|---|---|---|---|---|
| **P0 — baseline & blockers** | Source/schema/role/security + parity foundation; BR-208; NFR-201/202/205; TEST-206/207/208/209 | Ada baseline docs dan local suites; metadata Cloud historical; anonymous read probe terbatas; current Flutter targeted tests pass; Dev read-only region/BMKG 19 Nov | **PARTIAL / BLOCKED** | Fresh role/API/RLS cross-role matrix, auth/session, report ownership, media/private evidence, Phase 4A residuals; browser/device runtime | Tutup observability/security evidence yang read-only dan siapkan akun uji yang sudah ada; jangan migration/grant/redeploy. |
| **P1 — product/source feasibility** | Persona operator Padang; BR-201/204/209/210; FR-201–208/225; TEST-201/208/210 | Four DOCX read; Kuranji verified; BMKG Dev live pass; source contract present; Flutter tests/analyze pass | **PARTIAL** | Identical Web–Flutter DTO fixture, paired UI runtime, user/mitra validation; CAP geo relevance test in both clients | Shared normalized golden fixture + Flutter/Web contract comparison; then browser and POCO runtime. |
| **P2 — official source adapters** | FR-201–208/228, NFR-205/206/215, TEST-201/202/208 | Existing shared Edge `bmkg-official-data`; local Web test 18/18; Flutter tests 9 BMKG-related; Dev live datasets pass at 19 Nov | **PARTIAL; API acceptance VERIFIED for requested datasets** | Runtime UI/read parity, byte-identical fixture, failure/timeout/stale across both platforms; global cache/rate controls not measured | Build identical normalized fixture test and perform side-by-side Web/POCO checks, no deployment needed. |
| **P3 — Vision PoC** | BR-202/203; FR-209–216; NFR-203/204/206/210; TEST-203/204/211 | Local OpenCV code and 10/10 synthetic tests; environment exists | **PARTIAL** | Separate Station APK not found; no real capture, calibration, labeled images, MAE/RMSE, valid-read rate | Reconcile camera capture source with separate Station decision; use supervised container/ruler and record labeled dataset when device ready. No Sentinel/public connection first. |
| **P4 — Sentinel backend** | BR-201/203/206/207; FR-214–219/224; NFR-201/203–208/216; TEST-205–207 | Local SQL/RPC/Edge code; owner-reported migration + function deployments; owner-reported two observations | **PARTIAL / NOT E2E VERIFIED** | Phase 4A, unresolved HTTP 503 history, lack of fresh postflight for additive case RPC, role auth, idempotency/concurrency and no-public TEST denial | Read-only postflight/state confirmation, then one authenticated E2E with user-run role session; no redeployment unless new diagnosis/approval. |
| **P5 — operator workflow** | FR-217–222/227; NFR-207/211; TEST-205/206/210 | Web Sentinel page/service and Flutter Sentinel page/source exist; case-open RPC locally implemented | **PARTIAL** | Admin runtime unblock previously addressed in source, but current browser rendering/review audit and Flutter approved read parity not verified; maintain Web-only admin actions | Verify Admin observation detail→open TEST case→review/audit and Flutter read-only permitted status with same case ID. |
| **P6 — safety integration/parity** | BR-207–209; FR-222–225/228; TEST-207/208 | Shared contracts in source; Flutter router public-only; Location Alerts existing | **BLOCKED / PARTIAL** | Location Alerts feature flag OFF per latest prior checkpoint; Flutter parity absent; no server-side full `TEST -> PUBLIC` denial evidence | Keep publisher unchanged; verify current read-only feature config and contracts; run one negative safety test when authorized. |
| **P7 — controlled demo/UAT** | BRD acceptance; NFR-208/209/211/212; TEST-210/211 | Gate 7 screenshots/prototypes and local suites historical | **NOT STARTED as accepted UAT** | operator task completion, device runtime, usability, accessibility, restrictions and safety residuals | Only after P0–P6 exit evidence; script a supervised localhost demo and capture evidence. |
| **P8 — expansion** | BR-212–214; NFR-213/215; nominations | Concepts/register only | **BACKLOG / NOT NOW** | partner, legal/source access, cost, field validation; BR-213/214 LATER | No implementation until owner chooses a specific R&D nomination and requirements. |

## Dua sumbu kemajuan

| Sumbu | Kondisi |
|---|---|
| Engineering progress | Significant source exists for core Web/Flutter, BMKG, Gateway/report, Sentinel and CV; relevant local tests now pass for selected modules. Some code remains unrouted/placeholder. |
| Safety and acceptance evidence | Phase 4A blocked; full report/Sentinel E2E and public denial not verified; Android runtime absent; real CV ground truth absent; UAT not accepted. |

## Prioritas tindakan (dependency-aware)

1. **P0 security gate:** owner/operator gathers fresh Development-only read-only RLS/RPC/grant evidence and runs already-approved account-role API checks without changing policy. This is a prerequisite for sensitive Cloud workflow acceptance.
2. **P1/P2 golden parity:** create/identify one normalized BMKG fixture shared by Web schema and Flutter parser tests. Compare source attribution, fetched/issued/effective/expires, ADM4, CAP status and unavailable/stale state.
3. **Runtime parity:** user opens localhost Web and Android POCO with same Dev data; record evidence for public BMKG and anonymous report/tracking. Separate API JSON from displayed UI evidence.
4. **P4/P5 Sentinel:** after read-only confirmation of current migration/RPC state and successful auth acceptance, complete one TEST observation → case → authorized review → audit → reread. Case creation must be idempotent. Public/mobile receives only approved safe read DTO; no staff dashboard on Android.
5. **P3 camera:** independently collect controlled camera/ruler dataset and calculate metrics. Keep all capture results local TEST until security/data-class enforcement is tested.

P2.1 is present as an earlier prompt/decision context but **there is no confirmed execution result** in this handoff. Do not repeat work blindly; check source/test evidence above first.
