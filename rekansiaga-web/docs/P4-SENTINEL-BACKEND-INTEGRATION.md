# P4 Sentinel backend integration — local implementation checkpoint

Date: 2 December 2026. Status: **P4 CLOUD MIGRATION APPLIED, DATABASE POSTFLIGHT PASS, EDGE v5 DISABLED, P4-C7 HEARTBEAT/OBSERVATION/PUBLIC-ISOLATION PASS, CASE BLOCKED ON DEPLOYED RPC PARAMETER MISMATCH, LOCAL FIX PASS, REDEPLOY ACC REQUIRED, DEMO NOT YET READY**. This checkpoint extends the existing shared Sentinel schema and Edge Function; it does not create another backend. The owner rotated a scoped token through the authorized Admin flow and ran the bounded C7 helper. One TEST heartbeat and one LOW_CONFIDENCE SIMULATED_TEST observation exist with no public artifact. The case retry exposed an Edge/RPC mapping defect; the flag is restored to false and only a local fix has been made. No Edge redeployment, schema/RLS/Storage change, commit, push, or P5 work was performed after the failure.

## Outcome

P4 now has a local, additive RekanVision TEST contract that preserves the P3 quality boundary. `LOW_CONFIDENCE`, `UNREADABLE`, `INVALID_CALIBRATION`, and `UNKNOWN` can store a separate diagnostic candidate, but the accepted `measured_value` and `unit` must remain null. `VALID_TEST` requires a numeric measurement, centimeter/millimeter unit, registered calibration ID, and matching TEST calibration version. Device identity remains a scoped token whose hash is stored in PostgreSQL; the service-role key remains only in the Edge runtime.

```mermaid
flowchart LR
  S[RekanVision Station / SIMULATED_TEST] -->|device code + scoped token| E[sentinel-device-ingest]
  E --> H[Heartbeat RPC]
  E --> O[Observation RPC]
  H --> D[(Device heartbeat + freshness)]
  O --> Q{Quality gate}
  Q -->|VALID_TEST + matching calibration| M[Accepted TEST measurement]
  Q -->|LOW / unreadable / invalid calibration| C[Diagnostic candidate only]
  O --> V[(Private evidence metadata/storage)]
  O --> K[(Internal TEST cases)]
  K --> R[Authorized operator review + audit]
  M --> I[Internal staff readers]
  C --> I
  V --> I
  I -. no route .-> P[Public alerts / notifications]
```

## Contracts and endpoints

| Surface | Authorization | Contract and behavior |
| --- | --- | --- |
| `POST sentinel-device-ingest`, `kind=heartbeat` | Active device code/token, validated by service-only RPC | Event UUID, observed timestamp, device state, battery/app version, connectivity, bounded error code and diagnostics. Duplicate events are idempotent; conflicting reuse fails. |
| `POST sentinel-device-ingest`, `kind=observation` | Active device code/token, validated by service-only RPC | TEST observation, setup/calibration provenance, accepted measurement or separate diagnostic candidate, bounded processing metadata, optional existing private evidence path. Max JSON body 16 KiB. |
| `POST sentinel-device-ingest`, `kind=case` | Active device code/token, validated by service-only RPC | Internal TEST findings only; stable idempotency key; never public-alert eligible. |
| `sentinel_station_dashboard()` | Authenticated `super_admin` or `report_verifier` | Stations, devices, last heartbeat, last observation, and ONLINE/STALE/OFFLINE/UNKNOWN using per-device thresholds. |
| Sentinel table readers | Same staff roles through RLS | Recent observations, history, calibrations, cases, evidence metadata, reviews, and audit. Anonymous/public reads fail closed. |
| `sentinel_open_test_case_from_observation()` | Same staff roles | One internal TEST case per observation, with actor audit and deterministic duplicate behavior. |
| `sentinel_review_case()` | Same staff roles | Version-checked OPEN → IN_REVIEW → RESOLVED/DISMISSED transitions and immutable review history. |
| `createSentinelEvidenceDownloadUrl()` | Authenticated staff plus private storage-object RLS | Validates the canonical path and requests a 60-second signed URL. No public bucket URL is stored or returned. |

The Edge response always declares `mode: TEST`, `visibility: INTERNAL`, and `public_alert_eligible: false`. Invalid credentials, disabled feature flag, unsupported method/content type, malformed body, oversized body, and RPC failures return bounded errors without echoing tokens or raw upstream messages.

## Database extension

The local migration [20261201090000_sentinel_p4_rekanvision_contract.sql](../supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract.sql) is additive over the two existing Sentinel migrations. It adds:

- explicit P3 quality states and a database measurement gate;
- `setup_id`, `calibration_version`, diagnostic candidate, and source type;
- configurable stale/offline thresholds, heartbeat connectivity/error/diagnostics, and last-observation freshness;
- `sentinel_evidence_metadata` with observation FK, private canonical path, MIME allow-list, 5 MiB bound inherited from the private bucket, byte size and SHA-256;
- service-only RekanVision heartbeat/observation RPCs with device authentication, timestamp bounds, calibration ownership/version checks, evidence existence check, idempotency and conflicting-duplicate rejection.

The migration preflight refuses incompatible base schemas, an already installed extension, rejected historical rows containing measurements, and incomplete historical `VALID_TEST` rows. This intentionally forces reconciliation instead of silently weakening constraints. A separate read-only [preflight report](../supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_preflight_readonly.sql) exposes the same blockers before application. The read-only [postflight](../supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_postflight_readonly.sql) checks RLS/grants, private storage, service-only RPC access, and rejected-measurement count. The [guarded rollback](../supabase/rollbacks/20261201090000_sentinel_p4_rekanvision_contract.rollback.sql) refuses when P4 data exists and otherwise restores the previous dashboard and quality constraint.

## Heartbeat and evidence

Heartbeat freshness is separate from observation quality. Defaults are ONLINE under 5 minutes, STALE at 5 minutes, and OFFLINE at 15 minutes; every device can receive reviewed thresholds within bounded ranges. Missing/future-skewed heartbeat is UNKNOWN. A prior observation alone cannot make a device ONLINE.

The `sentinel-evidence` bucket remains private, JPEG/PNG only, maximum 5 MiB. Evidence metadata is staff-readable through RLS; public and anonymous access have no table grant or storage policy. Ingest only accepts a canonical evidence path that already exists in the private bucket. Upload orchestration is intentionally not exposed to anonymous clients, and continuous video is outside this storage contract.

## Internal cases and TEST isolation

TEST cases are internal operational review objects. Their rule is deliberately non-hazardous: invalid/unknown observations, stale/offline heartbeat, or an explicit simulated operator-review fixture may create a case. No water-height threshold maps to flood danger. One case per TEST observation, versioned review transitions, actor ID, reason, correlation ID, and audit history make operator decisions traceable.

Local proof covers:

1. TEST observation persistence remains internal and `public_alert_eligible=false`.
2. No Sentinel migration/function writes official alert, public notification, disaster-event, or citizen-feed tables.
3. Anonymous table/evidence access is denied; unassigned authenticated users receive no RLS rows.
4. All three rejected P3 qualities fail if an accepted measurement is supplied.
5. Diagnostic candidate and accepted measurement are separate columns.
6. Device token, calibration station/version, timestamps, payload size, and evidence path are validated server-side.
7. Identical duplicate ingest returns the existing row; conflicting duplicates fail.
8. Unauthorized case opening/review fails; authorized operator review is audited.

These are local contract proofs. They do not prove the current Supabase Development runtime matches this package.

## Tests executed

- `npm.cmd run test:sentinel` after P4-C4 remediation: **16/16 Node handler/model tests PASS**, then **23/23 disposable PostgreSQL/PGlite checks PASS**; no Cloud request from the tests.
- `npm.cmd run typecheck:edge`: PASS.
- `npm.cmd run lint`: PASS.
- `npm.cmd run build`: PASS, with the existing main chunk warning above 500 kB.

The deterministic fixtures are explicitly `SIMULATED_TEST`; no rejected P3 candidate is treated as a valid camera measurement.

## Files changed for P4

- `supabase/functions/_shared/sentinelDeviceHandler.mjs`
- `supabase/functions/sentinel-device-ingest/index.ts`
- `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract.sql`
- `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_preflight_readonly.sql`
- `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_postflight_readonly.sql`
- `supabase/rollbacks/20261201090000_sentinel_p4_rekanvision_contract.rollback.sql`
- `scripts/test-sentinel-device-handler.mjs`
- `scripts/test-sentinel-migration.mjs`
- `src/features/sentinel/sentinelService.ts`
- this report and `docs/development-status.md`

## Cloud change plan — approval required

No Cloud action is authorized yet. After owner approval, apply only to project reference `uiuiouosblyuqgnvfpeh` (`rekansiaga-dev`) in this order:

1. Run read-only inspection to confirm the two existing Sentinel migrations, policies, private bucket, functions, current rows, and absence/presence of the P4 extension. Do not assume dashboard labels or owner-reported history prove schema state.
2. Run the P4 migration preflight in a transaction and review any historical-row conflict. Export/reconcile conflicts; do not delete or coerce them.
3. Apply the single P4 migration locally reviewed above.
4. Run the P4 read-only postflight and retain its output.
5. Deploy only `sentinel-device-ingest` from the reviewed source. Keep `SENTINEL_DEVICE_INGEST_ENABLED=false` until schema verification, device credential setup, and a bounded acceptance fixture are ready.
6. Enable the flag, submit one synthetic UNKNOWN/invalid TEST observation and heartbeat, verify database row, freshness, private visibility, case, operator review/audit, and absence from public alerts/notifications/Web public/Flutter public readers.
7. Test authorized evidence signed retrieval with one bounded synthetic JPEG/PNG, then remove or retain it according to the approved TEST evidence policy.

Risks are historical data conflicting with stronger constraints, Edge/schema version mismatch, stale PostgREST schema cache, incorrect project target, credential exposure, and accidental public routing. Mitigations are the fail-closed preflight, explicit project reference, disabled feature flag, hashed scoped device token, postflight, bounded fixture, and public isolation checks. Rollback requires disabling the Edge flag/function first and can run only when no P4 rows/evidence exist; otherwise archive and perform a reviewed forward repair.

## P4-C1 Cloud preflight and change review

### A. EXECUTIVE SUMMARY

P4 is **NO-GO for deployment now**. A zero-write HTTP inspection reached the exact Development project at 09:07 WIB on 1 December 2026 and verified anonymous denial on nine existing Sentinel tables. It also returned `NoSuchBucket` for `sentinel-evidence`, while the P4 evidence metadata table was absent as expected before P4. The missing bucket is a direct dependency and privacy blocker. An authorized SQL/catalog session was unavailable, so migration history, columns, constraints, indexes, RLS flags, policies, function definitions/ACLs, triggers, row conflicts, and authenticated/operator access remain unverified.

### B. PREFLIGHT STATUS

**BLOCKED.** The HTTP probe made only `GET`/`OPTIONS` requests and reports `remoteWrites: 0`. The prepared SQL preflight was source-reviewed as one read-only `SELECT`, but was not executed because no authorized SQL connection was available. Evidence: [cloud-readonly-preflight.json](qa/p4-c1/cloud-readonly-preflight.json).

### C. VERIFIED CLOUD STATE

- Exact host/project: `uiuiouosblyuqgnvfpeh.supabase.co` / `uiuiouosblyuqgnvfpeh`; Auth settings returned HTTP 200.
- REST resolved and denied anonymous access with SQLSTATE `42501` for station, device, heartbeat, calibration, observation, case, case-review, registry-audit, and case-open-audit tables. This proves effective anonymous denial for those requests, not complete RLS/policy correctness.
- `sentinel_evidence_metadata` returned `PGRST205` (not in schema cache), consistent with P4 not being installed.
- Storage bucket metadata and a fake public-object path both returned `NoSuchBucket` for `sentinel-evidence`.
- Root OpenAPI returned HTTP 401 (`Secret API key required`); therefore its false object map is inconclusive. Edge `OPTIONS` returned 405 with no CORS allow-origin; this does not establish function version, source, enabled flag, or runtime health.
- No current Cloud fact was obtained for migration history, row counts, authenticated/operator policies, force-RLS, function owners/ACLs, triggers, or the previously reported RLS findings on `public_reports`, `regions`, `emergency_contacts`, and `app_public_config`.

### D. PROPOSED CLOUD CHANGES

| Object | Operation and permissions | Conflict/risk and rollback |
| --- | --- | --- |
| `sentinel_observations` | Replace quality constraint; add setup/calibration version, diagnostic candidate pair, source type, and measurement gate | Scans historical rows and takes table locks; fails on incompatible data. Empty-data rollback drops the columns and restores the prior quality enum. |
| `sentinel_device_registry` | Add stale/offline thresholds and ordering constraint | Defaults 300/900 seconds; rollback refuses customized values before dropping columns. |
| `sentinel_device_heartbeats` | Add connectivity, error code, and bounded JSON diagnostics | Rollback refuses non-default extension data before dropping columns. |
| `sentinel_evidence_metadata` | Create TEST-only metadata table with observation/path uniqueness, MIME, 5 MiB, SHA-256 and staff-read RLS | Requires private bucket contract; rollback only when empty. Unique constraints create backing indexes. |
| `sentinel_ingest_rekanvision_heartbeat` and `sentinel_ingest_rekanvision_observation` | Create `SECURITY DEFINER`, empty-search-path, service-role-only RPCs | Device token, timestamps, calibration, quality, evidence existence and duplicates validated. Rollback drops both RPCs. |
| `sentinel_station_dashboard` | Replace reader to add last-observation time and configurable freshness; authenticated execute only with backend role check | Brief function replacement/schema-cache risk. Rollback restores prior signature and grants. |
| `sentinel-device-ingest` | Future deployment of reviewed Edge source; uses `SUPABASE_URL`, runtime `SUPABASE_SERVICE_ROLE_KEY`, and `SENTINEL_DEVICE_INGEST_ENABLED` | Must follow schema/postflight and remain disabled until scoped device credentials and smoke-test approval are ready. |
| `sentinel-evidence` | Reused dependency, not created by P4 | Cloud probe says missing. Creation/reconciliation and its staff-only `storage.objects` SELECT policy require separate explicit approval after catalog review. |

P4 creates no trigger and no explicit standalone index. It reuses the two prior Sentinel migrations, `has_staff_role(text[])`, registry/calibration/case/review tables, device/event unique keys, staff case-opening RPC/audit, private Storage policy, Auth, and service-role Edge runtime. Required database role for migration is an owner/migration role able to alter public tables/functions and inspect Storage; ordinary `authenticated`, `anon`, operator, and device roles are insufficient.

### E. SECURITY FINDINGS

- TEST isolation is enforced locally by table checks (`mode='TEST'`, internal case visibility), service-only ingest, staff-only case/review paths, and no SQL/handler references that write disaster alerts, public warnings, notifications, or public feeds. Cloud enforcement is not yet catalog-verified.
- Device credentials are scoped random tokens stored only as SHA-256 hashes; ingest RPCs independently require active device code/token. Staff case opening/review uses `auth.uid()` plus `super_admin`/`report_verifier`; sensitive table reads use the same backend role helper.
- Evidence source requires a canonical path, JPEG/PNG metadata, 1–5 MiB size and SHA-256 metadata; the Web requests a 60-second signed URL. The hash is stored provenance, not a server-computed proof of object bytes. Cloud privacy cannot pass while the bucket is absent.
- The earlier RLS findings are not broadened here. `regions` is a station FK dependency, but the P4 migration grants no region rights; the other three findings are not P4 dependencies. None replaces the direct missing-bucket blocker, and their current Cloud state remains unverified.

### F. MIGRATION REVIEW

Three proven local defects were corrected: the migration now fails closed unless the exact private 5 MiB JPEG/PNG bucket contract and base-table RLS exist; the replaced dashboard now explicitly revokes PUBLIC/anon/service-role execute and grants authenticated execute; conflicting duplicate observations now compare all source provenance fields. Postflight now checks both ingest RPC ACLs, dashboard ACLs, exact bucket contract, and Storage policy presence. Rollback now refuses customized freshness, heartbeat extension data, calibration-version/source-type data, and evidence metadata. The focused suite passes 16/16 Node and 20/20 database checks.

Remaining compatibility is **NOT VERIFIED** until SQL preflight confirms exact columns/constraints, migration history, policy definitions, function signatures/owners, grants and historical counts. Applying constraints uses transactional table locks/scans; schedule a short maintenance window and do not coerce conflicting rows merely to pass.

### G. DEPLOYMENT ORDER

Mandatory, after separate approval: (1) obtain a read-only SQL/catalog snapshot; (2) reconcile the missing `sentinel-evidence` bucket and existing Storage policy under a specifically approved change; (3) rerun read-only preflight; (4) confirm runtime secrets by name, keep ingest disabled, and provision/rotate only scoped device credentials through the existing admin RPC; (5) apply only `20261201090000_sentinel_p4_rekanvision_contract.sql`; (6) run and retain read-only postflight; (7) deploy only `sentinel-device-ingest`; (8) verify deployed source/version and schema cache; (9) enable the flag; (10) run the separately approved bounded TEST smoke workflow and operator review; (11) verify TEST absence from public Web/Mobile feeds, alerts, warnings, and notifications. Optional enhancements such as longer retention, upload orchestration, live video, or P5 are outside this deployment.

### H. POST-DEPLOYMENT TEST PLAN

- Ingestion: authorized heartbeat/observation succeeds; wrong/disabled device fails without rows; identical event returns `duplicate=true`; changed payload/provenance conflicts; malformed/oversized payload fails.
- Quality: only calibrated `VALID_TEST` accepts cm/mm measurement; LOW_CONFIDENCE, UNREADABLE, INVALID_CALIBRATION, and UNKNOWN keep accepted value/unit null and may retain a separate diagnostic candidate.
- Monitoring: fresh heartbeat is ONLINE, threshold-aged heartbeat is STALE/OFFLINE, missing/future-skewed is UNKNOWN; observation quality never substitutes for device health.
- Evidence: approved JPEG/PNG path and staff signed read succeed; unassigned/anonymous/public reads fail; URL stops working after 60 seconds; actual object metadata matches recorded size/MIME/hash procedure.
- Cases: TEST case remains INTERNAL, duplicate observation creates at most one case, unauthorized open/review fails, valid transitions increment version and create immutable actor/reason/correlation audit.
- Public isolation: compare public alert, warning, notification, public feed, Website Publik, and RekanSiaga Mobile state before/after the fixture; no TEST-derived addition is allowed.

### I. ROLLBACK

Disable ingest first and take a fresh backup/snapshot. The guarded rollback drops the two P4 ingest RPCs and evidence table, removes extension columns/constraints, and restores the prior dashboard and quality constraint only when extension data/customization is absent. It does not remove the reused bucket, Storage policy, base Sentinel tables, device credentials, cases, or prior migrations. If P4 evidence, quality, calibration/source, heartbeat diagnostics, or custom thresholds exist, rollback intentionally stops; archive/reconcile under explicit approval and prefer a reviewed forward repair. Dropping columns is otherwise irreversible for their values and can invalidate a deployed Edge schema, so function rollback/deactivation must be coordinated.

### J. BLOCKERS AND RISKS

1. Verified blocker: `sentinel-evidence` does not exist in Development.
2. Evidence gap: no authorized SQL/catalog execution, so dependency compatibility, migration history, effective authenticated/operator grants, and historical-row conflicts are unknown.
3. Runtime gap: deployed Edge version/config/flag and its schema compatibility were not established by the 405 `OPTIONS` response.
4. Operational risks: table-lock/scan duration, PostgREST schema-cache delay, Edge/schema version skew, and evidence hash not being server-computed from bytes.

### K. OWNER APPROVAL REQUEST

No mutation should be approved as one bundle yet. First authorize/provide only a read-only SQL/catalog session for the prepared preflight and targeted catalog queries. After review, separate scoped approvals are required for: (a) create/reconcile private bucket `sentinel-evidence` at 5 MiB with JPEG/PNG allow-list and staff-only object read policy; (b) apply the single P4 migration; (c) deploy only `sentinel-device-ingest`; (d) confirm/set `SENTINEL_DEVICE_INGEST_ENABLED` and required runtime secrets without exposing values; (e) provision/rotate the named TEST device credential; and (f) execute one bounded remote TEST smoke/evidence workflow and its cleanup/retention decision. No approval here includes P5, public data, other functions, other migrations, or commit/push.

### L. RECOMMENDATION

**NO-GO.** Anonymous Sentinel denial and local tests are positive evidence, but the required private bucket is verifiably absent and catalog-level Cloud compatibility is incomplete. The GO criteria are therefore not met.

### M. NEXT ACTION

Run the already reviewed read-only SQL preflight plus targeted catalog queries through an authorized Development SQL session and retain the output. The first decision from that evidence is whether the bucket was deleted from an otherwise applied base migration or the Cloud migration history is inconsistent; only then prepare the smallest approved bucket/policy reconciliation.

## P4-C2 SQL preflight reconciliation

This section supersedes the C1 inference that `sentinel-evidence` was missing. The owner ran the current read-only SQL preflight against `rekansiaga-dev` and separately selected the bucket row. Catalog evidence is stronger than the anonymous Storage API response: the prior `NoSuchBucket` response represented inaccessible/concealed private metadata, not absence. Owner evidence is retained in [owner-sql-preflight.json](qa/p4-c2/owner-sql-preflight.json).

### Verified preflight results

- Required base tables reported present: observations, devices, calibrations, and cases.
- RLS is enabled on the four sensitive relations checked by the query: observations, device registry, heartbeats, and monitoring cases. This does not prove every policy expression or effective role grant.
- `sentinel-evidence` exists with `id=name='sentinel-evidence'`, `public=false`, `file_size_limit=5242880`, and exactly `image/jpeg` plus `image/png`.
- The named authenticated staff-read Storage policy matched the owner-run predicate: SELECT on `storage.objects`, restricted to this bucket and `has_staff_role(...)`. That version did not prove the exact role array.
- P4 is not already installed: the new evidence metadata table and RekanVision observation RPC signature are absent.
- Historical blockers are zero: no rejected TEST observation has an accepted measurement, and no `VALID_TEST` row lacks its accepted cm/mm value or calibration ID.

The supplied result does **not** enumerate migration history, exact base columns/constraints/indexes, function definitions/owners/ACLs, trigger definitions, all Storage policies, the exact Storage policy role array, effective authenticated/service grants, force-RLS, or the deployed Edge version/flag. Those remain unresolved; a true value from this aggregate query must not be broadened beyond the predicate it evaluated.

### Storage contract and migration compatibility

No bucket creation or Storage mutation is indicated by the evidence supplied. The verified bucket settings are private, 5 MiB maximum, and JPEG/PNG only. The required policy contract is exactly one authenticated SELECT policy for this path using the bucket ID plus `has_staff_role(ARRAY['super_admin','report_verifier'])`; there must be no anonymous/public read path or permanent public URL. The local preflight/migration/postflight predicates were tightened to require both role names and the exact `authenticated` policy role. Because the owner result used the prior weaker predicate, one read-only rerun is required to verify this final condition. The Web requests a 60-second signed URL after canonical-path validation; upload remains a separately authorized service/operator workflow, not an anonymous policy.

The owner result satisfies the bucket, checked-RLS, extension-conflict, and historical-row predicates it executed. The strengthened exact-role policy predicate is not yet rerun. This is also not proof that later DDL will succeed: the exact existing quality constraint name, absence of partial P4 columns, dashboard signature/owner/grants, dependent objects, migration ledger, and locks were not shown. The migration remains transactional, so a later incompatibility should roll back, but that is not a substitute for the missing read-only catalog evidence.

### Minimum deployment sequence

1. Read-only: rerun the strengthened preflight and capture the targeted migration ledger, exact affected columns/constraints/indexes, relevant policies/grants, dashboard and staff/service RPC definitions/ACLs, and user triggers/dependencies.
2. If that catalog snapshot matches the reviewed base contract, request approval to apply only `20261201090000_sentinel_p4_rekanvision_contract.sql`; do not create or modify the bucket.
3. Run the prepared read-only postflight and require: evidence metadata RLS, no anon reads, no authenticated direct observation writes, both ingest RPCs service-role-only, dashboard authenticated-only, exact bucket contract/policy, and zero invalid measurements.
4. Only after postflight, deploy only the reviewed `sentinel-device-ingest`, verify runtime secret names and deployed version, and keep `SENTINEL_DEVICE_INGEST_ENABLED=false` until the bounded TEST fixture and scoped device credential are approved.
5. Separately approve and execute the TEST-only heartbeat/observation, duplicate/conflict, quality/calibration, evidence, internal-case/review/audit, and public-isolation smoke checks. Then verify Website Publik and RekanSiaga Mobile gained no TEST alert, warning, notification, or public-feed item.

### Rollback and recommendation

Rollback limitations are unchanged: disable ingest first; take a fresh backup; rollback refuses P4 evidence/quality/calibration/source data, custom freshness thresholds, or heartbeat extension data; it never removes the reused bucket/policy or prior Sentinel objects. If guard conditions fail, use a reviewed forward repair rather than deleting evidence to force rollback.

**Recommendation: NO-GO for deployment execution; INCOMPLETE for final approval.** The earlier bucket-absence blocker is cleared and no bucket mutation is indicated. The smallest remaining blocker is the strengthened read-only preflight plus targeted catalog snapshot listed above. If it matches, the package can move to a narrowly scoped owner approval for the single migration, followed by postflight; Edge deployment, flag enablement, credentials, and remote TEST writes remain separate approvals.

Exact approval request after that snapshot: authorize only (1) application of `20261201090000_sentinel_p4_rekanvision_contract.sql` to project `uiuiouosblyuqgnvfpeh`, and (2) immediate read-only execution of its postflight. Do not include bucket/Storage changes, Edge deployment, secret/flag changes, device credential changes, smoke-test writes, P5, commit, or push in that first approval.

## P4-C3 final targeted read-only preflight handoff

Status: **WAITING_FOR_OWNER_SQL_RESULT**. Run [p4-c3-final-targeted-readonly-preflight.sql](sql/p4-c3-final-targeted-readonly-preflight.sql) unchanged in the Supabase SQL Editor for Development project `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`). Confirm the project selector before running. The script is one bounded `WITH ... SELECT`; copy/export the single `p4_c3_preflight` JSON value and save it exactly as `docs/qa/p4-c3/owner-sql-result.json`. Do not paste credentials or add other queries.

The result contains exact Storage SELECT policies, relevant migration ledger entries without stored SQL statements, affected columns/constraints/indexes, RLS flags, table/function ACLs, selected function source and security/search-path metadata, Sentinel policies, user triggers and trigger functions, Sentinel view dependencies, dashboard dependents, and the migration's fail-closed predicates/historical counts. It invokes no application function.

SQL cannot establish the deployed `sentinel-device-ingest` bundle/version, runtime environment/feature-flag values, Edge gateway configuration, or real signed-URL/runtime behavior. After catalog approval, those require the smallest separate read-only Management/Functions inspection; TEST ingestion, evidence access, case review, and public-isolation behavior require separately approved post-deployment write tests.

GO requires: exact private bucket contract; no public/anon Storage read path; the intended authenticated staff policy with both roles; expected dependency migrations or reconciled object-equivalent state; compatible base columns/constraint/indexes; no partial P4 conflicts; expected SECURITY DEFINER/search paths and ACLs; no unsafe triggers/dependents/public routing; checked tables under RLS with no unintended writes; both historical counts zero; and all fail-closed checks true. No GO is issued until the owner result is reviewed.

### P4-C3 migration-ledger hotfix

The owner's first P4-C3 execution stopped read-only with PostgreSQL `42P01` because the query statically referenced optional relation `supabase_migrations.schema_migrations`, which does not exist in this Development database. No result JSON and no Cloud mutation were produced. PostgreSQL resolves a static relation during planning; wrapping such a reference in `CASE` would not make it optional.

The local inspection now uses only `pg_namespace`, `pg_class`, `to_regclass`, and `has_table_privilege` for this optional ledger. It returns a structured status: `FOUND` when the catalog object exists and is selectable, `INACCESSIBLE` when it exists without SELECT privilege, `MISSING` when the catalog object is absent, or `UNKNOWN` only for an unclassifiable state. `entries` is deliberately `null`, with a separate `entries_status`; absence is never treated as proof that dependency migrations were not applied. Inspecting rows conditionally would require dynamic SQL or a second query, so it is excluded from this single safe package. Object-equivalent schema evidence remains mandatory when the ledger is missing.

All other direct relation reads were reviewed. `storage.buckets` and `public.sentinel_observations` are verified/required P4 prerequisites rather than optional metadata; their absence should fail the inspection and deployment preflight. Other optional objects are accessed through catalogs, `information_schema`, `to_regclass`, or `to_regprocedure`, so they do not reproduce the missing-static-relation failure. A disposable local PostgreSQL-compatible check with the migration schema absent returned `status=MISSING`, `entries=null`, and no relation error. Status remains **WAITING_FOR_OWNER_SQL_RESULT / CLOUD READINESS INCOMPLETE**.

## P4-C3 SQL result reconciliation

The complete owner result is valid JSON at [owner-sql-result.json](qa/p4-c3/owner-sql-result.json), SHA-256 `977B2894DB8890203CA535ED760911B784EE22DB5B93D20FEB8883FF840ECD69`, generated for expected project ref `uiuiouosblyuqgnvfpeh` at 09:50 WIB on 1 December 2026. The initially empty workspace file was restored byte-for-byte from the complete owner attachment before review.

### Confirmed compatible Cloud state

- Every reported fail-closed flag is true; both reported historical conflict counts are zero. Required base relations, the original named quality constraint, dashboard, staff-role helper, and device/event uniqueness exist. All P4 columns, both new RekanVision RPCs, and evidence metadata are absent, so there is no partial P4 install.
- All Sentinel tables are owned by `postgres`, have RLS enabled, expose authenticated SELECT only, and have role-gated SELECT policies for `super_admin`/`report_verifier`; no anon Sentinel table ACL is present. `force_rls=false` matches the existing service/owner execution model and is not a newly introduced expansion.
- `sentinel-evidence` exactly matches the private 5 MiB JPEG/PNG contract. Its sole matching permissive SELECT policy is authenticated-only and requires both the bucket ID and `has_staff_role(ARRAY['super_admin','report_verifier'])`. Other public Storage policies are constrained to different bucket IDs; restrictive policies do not grant access. No anon permissive SELECT path matches `sentinel-evidence`.
- Existing relevant functions are owned by `postgres`, are SECURITY DEFINER, have the expected fixed search paths and backend role checks, and expose no public-alert/notification write path. Service-only ingest/case RPCs have no anon/authenticated execute ACL; staff RPCs still enforce `auth.uid()` and role checks internally.
- There are zero Sentinel user triggers, zero Sentinel view dependencies, and zero dashboard dependents. The dashboard can therefore be transactionally replaced without a catalog dependency conflict.
- The migration ledger is genuinely `MISSING`, not inaccessible. This remains provenance uncertainty, but the object-equivalent base schema, constraints, indexes, functions, policies and ACLs match the two expected dependency packages closely enough that ledger absence alone is not a deployment blocker.

### Genuine package blockers

1. **Historical enum compatibility is not proven.** The migration replaces the old quality constraint and no longer allows `INVALID`, but C3 did not count existing `INVALID` rows. Such rows can have null measurements and therefore pass the reported `rejected_rows_with_measurement=0`, yet the new constraint would reject them.
2. **Historical `VALID_TEST` compatibility is not proven.** The migration adds `calibration_version` as null for all existing rows, then requires it nonnull for every `VALID_TEST`. The reported `valid_rows_without_calibration=0` only checks measurement/unit/calibration ID; it does not prove that there are zero existing `VALID_TEST` rows or supply a safe version backfill.
3. **Staff case creation is provably incompatible with the new enum.** Installed `sentinel_open_test_case_from_observation(uuid)` handles only `UNKNOWN`, legacy `INVALID`, and `VALID_TEST`. After P4 it would raise `Unsupported observation quality status` for `LOW_CONFIDENCE`, `UNREADABLE`, and `INVALID_CALIBRATION`. Current local tests ingest those states but do not exercise staff case opening for them.

These are package compatibility defects, not evidence of current Cloud exposure. The migration is transactional and would roll back on incompatible historical data, but a predictable transaction failure and broken operator workflow are not acceptable grounds for owner approval.

### Recommendation and smallest next action

**NO-GO for the current migration-only ACC request.** Do not apply `20261201090000_sentinel_p4_rekanvision_contract.sql` yet.

The smallest next action is local-only reconciliation: extend the read-only/preflight checks to report the full historical quality distribution; choose a fail-closed treatment for legacy `INVALID` and any existing `VALID_TEST` rows before adding the new measurement gate; update the P4 migration and guarded rollback so the staff case-opening RPC supports all four rejected P4 qualities plus `VALID_TEST`; add targeted database regressions for those transitions; then rerun the focused local suite and one minimal read-only Cloud delta query for the two historical counts. No Storage, RLS, grant, Edge, credential, public-feed, or P5 change is needed.

No migration ACC request is issued from this checkpoint. After that local package passes and the two new Cloud counts are compatible, the approval scope can return to the single P4 migration followed immediately by the existing read-only postflight, with Edge deployment and remote TEST smoke tests still separately approved.

## P4-C4 historical compatibility and staff-case quality remediation

Status: **GO FOR OWNER APPROVAL (MIGRATION ONLY)**. The three C3 package blockers are resolved without changing historical Cloud data or inventing provenance. The owner result at [owner-historical-quality-result.json](qa/p4-c4/owner-historical-quality-result.json) is valid, complete single-row JSON (SHA-256 `5B41D7ABCE7E8C8A3E9C397A1E5A036BED0C28871E300AEF94A09CF974056AAB`), checked at 16:08 WIB on 1 December 2026, and carries the expected Development project ref `uiuiouosblyuqgnvfpeh`. The project-ref field is an inspection label rather than an independent server identity lookup; correspondence to Development therefore also relies on the owner's authorized SQL Editor target selection recorded for this run.

Verified historical state: the full quality distribution is `UNKNOWN=2`; `legacy_invalid_rows=0`; `historical_valid_test_rows=0`; verifiable and unverifiable historical VALID_TEST calibration counts are both `0`; and `rejected_rows_with_accepted_measurement=0`. Both zero-history compatibility flags are explicitly `true`. No required field is missing or null.

### Local fixes

1. The preflight now returns the complete TEST quality distribution plus explicit `INVALID`, total `VALID_TEST`, verifiable-calibration, and unverifiable-calibration counts. The migration fails before DDL if any legacy `INVALID` exists; it does not relabel or delete those rows.
2. Historical `VALID_TEST` provenance is verifiable only when the stored measurement is cm/mm and its calibration FK belongs to the same station, is TEST mode, and has a valid `TEST-...` version. Both verifiable and unverifiable historical `VALID_TEST` currently block this migration. A verifiable row may later receive a separately approved, count-bounded metadata backfill; an unverifiable row requires explicit historical reconciliation. No version is fabricated and no automatic promotion occurs. With zero historical `VALID_TEST`, the migration performs no historical data transformation.
3. The migration transactionally replaces `sentinel_open_test_case_from_observation(uuid)` so LOW_CONFIDENCE, UNREADABLE, and INVALID_CALIBRATION create only INTERNAL TEST `OBSERVATION_INVALID` cases. UNKNOWN and VALID_TEST retain their existing mappings; legacy INVALID handling remains explicit in the function but is unreachable after a clean P4 migration. Authorization, row locking, one-case-per-observation idempotency, audit insertion, and staff-only execute grants are preserved. The function contains no alert, notification, disaster-event, or public-feed write path.
4. The guarded rollback restores the legacy staff-case function definition. It remains refusal-based once P4 observations/evidence, nondefault freshness, or extended heartbeat data exist; it does not attempt destructive historical repair.

Postflight now verifies the staff quality contract, zero legacy INVALID rows, zero VALID_TEST calibration mismatches, service-only ingest ACLs, exact Storage privacy, and zero rejected observations with accepted measurements.

### Focused verification

`npm.cmd run test:sentinel` passes **16/16 Node tests and 23/23 database contract checks**. New database coverage proves: legacy INVALID is reported and blocked without rewrite; verifiable and unverifiable historical VALID_TEST are distinguished and blocked pending approval; new VALID_TEST requires matching TEST calibration/version; rejected qualities cannot store accepted measurements; all three new rejected qualities open idempotent internal cases with one audit row; unauthorized staff is denied; and no public-alert/notification/disaster table write exists in the migration. No Web/Flutter build was rerun because no client dependency changed.

### Final read-only owner check — completed

The owner ran [p4-c4-historical-quality-readonly.sql](sql/p4-c4-historical-quality-readonly.sql) unchanged in the Development SQL Editor for project `uiuiouosblyuqgnvfpeh` and saved the complete result. It is one bounded `WITH ... SELECT`, returns aggregate counts only, and has SHA-256 `3A3130B78A37755CF1A92131A3488BA525988AAC36AC00356A9AC668B1BAC005`.

Conditional compatibility:

- `legacy_invalid_rows=0`, `historical_valid_test_rows=0`, and `rejected_rows_with_accepted_measurement=0`: zero-history path is compatible; the package may proceed to final migration-only approval review.
- Any legacy INVALID: remain blocked; owner must approve an explicit meaning-preserving historical treatment before migration.
- Any verifiable historical VALID_TEST: remain blocked until its exact count and a reversible calibration-version backfill are separately approved.
- Any unverifiable historical VALID_TEST or rejected row with accepted measurement: NO-GO pending data-specific reconciliation; do not fabricate calibration or disable constraints.

All zero-history conditions are satisfied, so the current transaction can add the new constraint and columns without rewriting existing rows or fabricating calibration provenance. C3 still proves the required base objects, exact private Storage contract and authenticated staff-only SELECT policy, RLS, grants, absence of conflicting P4 objects, absence of relevant triggers/dependents, and compatible function ownership/security properties. The missing migration ledger remains a recorded provenance limitation, but the object-level dependency evidence and migration's own fail-closed checks make it non-blocking for this narrowly scoped approval.

Exact owner approval request: **ACC: Approve applying only `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract.sql` to Supabase Development `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`), as one transaction with its fail-closed preflight intact, followed immediately by the read-only `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_postflight_readonly.sql`. This ACC excludes Edge Function deployment, Storage/RLS/policy changes outside the migration, secrets, remote TEST writes, smoke tests, commit, push, and P5 work.**

After a separately granted ACC and successful migration, run the postflight once and retain its single `p4_postflight` JSON result. All boolean contract fields must be true; anon reads and authenticated direct observation writes must be false; service RPC execute must be service-only; and all three historical/measurement counts must remain zero. A failed migration or postflight stops the sequence. Edge deployment and remote TEST smoke tests remain independent later approval gates.

Rollback is guarded, not generally reversible after use: it refuses when P4 observation/evidence data, extended heartbeat data, or nondefault freshness values exist. Before such data exists it removes P4 objects/columns and restores the legacy staff-case function, but it does not repair historical data, preserve P4-only values, or roll back any separately deployed Edge code. Any rollback requires its own explicit approval and a fresh guard review.

## P4 migration execution and Cloud postflight

Owner ACC was executed against the authenticated Supabase project list target `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`), reported `ACTIVE_HEALTHY`. The approved migration file SHA-256 was `103931650D51AD403BF5685FEE4802C8759E005D90807B4A07AD3B468B11BEDE`. A fresh read-only preflight passed before mutation: all base/RLS/Storage/policy predicates were true, both P4 extension conflicts were absent, quality distribution remained `UNKNOWN=2`, and every historical conflict count was zero.

Only `supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract.sql` was submitted through the Management API SQL query path. It completed its explicit transaction without error. No migration discovery/push command was used, so no unrelated local migration was selected. The immediate read-only postflight passed and its complete result is retained at [cloud-migration-postflight-result.json](qa/p4-c4/cloud-migration-postflight-result.json).

Postflight confirms evidence metadata RLS, exact private bucket/read-policy contract, the complete staff-case quality contract, authenticated-only dashboard access, service-role-only heartbeat/observation ingest RPC execution, no anon Sentinel reads, and no authenticated direct observation writes. `legacy_invalid_rows`, `valid_test_calibration_mismatch`, and `invalid_measurements` are all zero. The migration changed only the approved database contract: observation quality/provenance/diagnostic fields and gates; device freshness and heartbeat diagnostics; private evidence metadata with RLS; the two service ingest RPCs; and the staff dashboard/case functions and their scoped ACLs. It did not mutate the existing Storage bucket/policy or historical rows.

There is no critical database-migration blocker. Edge runtime compatibility and an end-to-end TEST flow remain unverified by design. The next action requires a separate owner ACC to perform a read-only remote inspection of `sentinel-device-ingest`, confirm the reviewed local bundle/config and required runtime secret names without exposing values, then deploy only that function while keeping `SENTINEL_DEVICE_INGEST_ENABLED=false`. Flag enablement, scoped device credential work, and bounded remote TEST smoke/public-isolation checks remain later independent gates.

## P4 Edge runtime deployment preflight

Read-only Functions metadata confirms an existing `sentinel-device-ingest` v3 is `ACTIVE` with `verify_jwt=false` on `uiuiouosblyuqgnvfpeh`. Its downloaded bundle is the legacy contract: it calls `sentinel_ingest_heartbeat` and `sentinel_ingest_observation` and accepts legacy `INVALID`; the reviewed local P4 bundle instead calls `sentinel_ingest_rekanvision_heartbeat` and `sentinel_ingest_rekanvision_observation`, implements the new rejected-quality/diagnostic boundary, and retains internal TEST-only responses. Replacing v3 is required for P4 but can disrupt any client still sending the legacy payload, so deployment must be treated as a controlled contract cutover.

The secret-name inspection confirms `SENTINEL_DEVICE_INGEST_ENABLED` exists; platform `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are available without their values being read. A zero-payload POST returned `415 JSON_REQUIRED`. Because both downloaded and local handlers check `enabled` before content type, this proves the deployed runtime currently evaluates enabled=true; if disabled it must return `503 SERVICE_NOT_READY`. No RPC or database write was reached. This violates the required disabled deployment state and is the only immediate deployment blocker.

No source correction is required. `node --test scripts/test-sentinel-device-handler.mjs` passes 8/8 and `npm.cmd run typecheck:edge` passes. The candidate source hashes are `6FDBFED37A2D0E4CE46C4C18411CE241B18502A86D809A04F8F503FC34A6011B` for the entrypoint and `6930935277513427677B13FF82F785B19FFE3BAB9E5078556E0AA7BA37044D24` for the shared handler.

After explicit ACC, first set only the disabled flag, then deploy only the function:

```powershell
npx.cmd --yes supabase@2.120.0 secrets set SENTINEL_DEVICE_INGEST_ENABLED=false --project-ref uiuiouosblyuqgnvfpeh --yes
npx.cmd --yes supabase@2.120.0 functions deploy sentinel-device-ingest --project-ref uiuiouosblyuqgnvfpeh --use-api --no-verify-jwt --yes
```

Exact ACC request: **ACC: Approve changing only `SENTINEL_DEVICE_INGEST_ENABLED` to `false` and replacing only Edge Function `sentinel-device-ingest` on Supabase Development `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`) with the reviewed local P4 bundle using the command above. Keep `verify_jwt=false` because scoped device-token authorization is enforced by the service-only database RPC; keep ingest disabled after deployment. This ACC excludes enabling the flag, device credential changes, remote TEST writes, other functions, database/Storage/RLS changes, secrets other than this false flag value, commit, push, and P5.**

Minimal post-deployment verification is read-only: list the function and require a new `ACTIVE` version with `verify_jwt=false`, then issue one empty unauthenticated POST and require HTTP `503` with `SERVICE_NOT_READY`. A `400`, `415`, or success response fails the disabled-state gate. The next independent approval is to provision/confirm one scoped TEST device credential, change the flag to `true`, and run the bounded authenticated heartbeat/observation plus public-isolation smoke workflow; none of those actions are authorized by the deployment ACC.

### Edge deployment execution result

Owner ACC was executed in fail-closed order. The two approved source hashes still matched. Setting only `SENTINEL_DEVICE_INGEST_ENABLED=false` succeeded with one secret updated, then only `sentinel-device-ingest` was deployed from the reviewed P4 entrypoint and shared handler. Remote metadata reports the function `ACTIVE` at version 5 with `verify_jwt=false`, updated at 16:25 WIB on 1 December 2026.

The single approved empty unauthenticated POST returned HTTP `503` and `{"error":{"code":"SERVICE_NOT_READY"}}`. The disabled-state gate therefore passes; no device payload was supplied, no database RPC was reached, and no TEST record was written. Complete evidence is retained at [edge-deployment-result.json](qa/p4-c4/edge-deployment-result.json). The legacy v3 bundle downloaded during preflight remains locally available for a separately approved rollback if later required.

The remaining blocker is intentional: ingest is disabled and authenticated TEST ingestion has not been exercised. The exact next independent gate is owner approval to confirm/provision one scoped TEST device credential, set only `SENTINEL_DEVICE_INGEST_ENABLED=true`, execute one bounded authenticated heartbeat plus observation workflow, and verify private/internal persistence and absolute absence from public alerts, notifications, warnings, Website Publik, and RekanSiaga Mobile feeds.

## P4-C7 controlled TEST activation attempt

The owner entered the rotated token only through the helper's hidden prompt; its value was never returned to Codex or stored. The helper's ordered missing/well-formed-invalid credential probes passed before it could submit the successful heartbeat, proving rejected credentials did not reach an accepted write. Edge v5 then persisted exactly one ONLINE/WIFI TEST heartbeat and one CAMERA_FRAME observation for `RV-ANDROID-001` / `RV-LAB-PDG-001`.

The observation is explicitly `LOW_CONFIDENCE`, `SIMULATED_TEST`, `mode=TEST`, with `measured_value` and `unit` null. Its separate diagnostic candidate is `4.25 cm`, `setup_id=TEST-P4-C7-SMOKE`, calibration ID/version are correctly null, evidence path is null, and metadata remains synthetic/diagnostic-only. This proves the rejected-quality measurement gate and provenance contract in Cloud.

The public baseline at 00:33 WIB and after-check at 00:56 WIB are identical: two published events with the same two public-feed IDs, zero notification queue/deliveries, zero disaster alerts, and zero P4-C7/SIMULATED_TEST markers. The shared Web/Flutter public feed therefore gained no TEST artifact. Evidence is retained at [p4-c7-activation-result.json](qa/p4-c4/p4-c7-activation-result.json).

The internal case step did not complete. The owner ran the case-only helper and received HTTP `503 SERVICE_UNAVAILABLE`. Cloud read-only diagnosis proves the observation belongs to the active device/station and the service role can execute `sentinel_open_case(text,text,uuid,text,text,text,text)`. The deployed handler incorrectly supplies two extra named arguments (`p_event_id`, `p_observed_at`), so PostgREST cannot match the RPC overload. This is not a token, RLS, observation provenance, or feature-flag failure.

The local handler now sends exactly the seven Cloud RPC arguments; regression coverage explicitly forbids the two extras. Device-handler tests pass 8/8 and Edge type-check passes. Candidate entrypoint hash remains `6FDBFED37A2D0E4CE46C4C18411CE241B18502A86D809A04F8F503FC34A6011B`; corrected handler hash is `AC818C391612801BBE392265589D51358F3C036DECE3953B828442DDC480808F`. Deployment is not authorized. The flag is false and a final empty POST returns `503 SERVICE_NOT_READY`.

## P4-C7 device credential recovery handoff

The existing recovery path is present and correctly gated; no Admin UI fix is required. Local `VITE_SENTINEL_BACKEND_ENABLED=true` exposes the shared Sentinel panel. `/admin/sentinel` is route-gated to `super_admin`, the device card for an active device renders **Rotasi token perangkat**, and the client calls only `sentinel_issue_device_token(p_device_id)`. The Cloud catalog evidence shows that exact function is owned by `postgres`, is `SECURITY DEFINER` with `search_path=pg_catalog, public, auth`, grants EXECUTE to `authenticated`, and performs its own `auth.uid()` plus `has_staff_role(['super_admin'])` check before rotating. Success revokes the previous token, records registry audit, and displays the replacement once in a warning panel.

Owner steps:

1. Start/open the existing RekanSiaga Web Admin configured by `.env.local`, sign in with a real `super_admin` account, and open **Sentinel (prototipe)** or `/admin/sentinel`.
2. Under **Sentinel bersama · Supabase Dev**, find `RekanVision Lab Padang 01 · RV-LAB-PDG-001`; confirm its device is `RV-ANDROID-001`.
3. Click **Rotasi token perangkat** exactly once. Acknowledge that the old token is immediately revoked.
4. Keep the one-time replacement visible only long enough to enter it into the local hidden prompt. Do not paste it into chat, source, `.env`, command arguments, logs, APK assets, screenshots, or documentation; then click **Tutup token**.

The acceptance helper has a bounded `--p4-c7` mode. It obtains the token with Python `getpass` (hidden, memory-only), verifies missing and well-formed invalid credentials are rejected, sends exactly one TEST heartbeat, one LOW_CONFIDENCE `SIMULATED_TEST` observation with accepted measurement/unit null and a separate diagnostic candidate, then attempts one internal TEST case. Syntax/help and the offline mocked workflow pass. The live heartbeat/observation portion passed; the case portion did not complete.

The prepared case-only resume command is:

```powershell
python scripts/check-sentinel-device-ingest.py --case-only `
  --event-id f3b03e0f-1aab-4554-a8bf-e4a641969f45 `
  --observed-at 2026-12-01T17:53:19Z `
  --observation-id b80084a6-bcaa-4823-a5d9-a9e42a3e00b5
```

Do not run it while Edge returns `SERVICE_NOT_READY`. Coordinate a fresh short window first and never provide the token value. The command sends only the case request for the existing observation; it cannot create another heartbeat or observation. Return only its non-secret JSON/error so Codex can immediately disable the flag and verify case/public state.

## Readiness and P5 handoff

- **P4 IMPLEMENTED:** yes, locally.
- **P4 TESTED:** local suites pass; Cloud heartbeat/LOW_CONFIDENCE observation and public isolation pass, while internal case runtime remains pending.
- **P4 CLOUD VERIFIED:** migration/database postflight passed; Edge v5 authenticated one scoped device, persisted the bounded heartbeat and LOW_CONFIDENCE observation correctly, preserved public isolation, and is disabled again. Internal case runtime is blocked until the corrected handler is separately approved and deployed.
- **P4 DEMO READY:** no. Local components are demoable, but the required station → observation → case → operator review flow has not been exercised against the intended Development runtime after this extension.

The minimum next step is a separate Edge-only ACC to replace only `sentinel-device-ingest` with the corrected handler while keeping the flag false. After disabled-state verification, coordinate one case-only run using the existing observation/event IDs and owner-held token, then disable immediately and verify case visibility plus unchanged public state. P5 remains out of scope until that internal case step passes.
