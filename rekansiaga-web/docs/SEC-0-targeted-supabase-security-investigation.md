# SEC-0 — targeted Supabase security investigation

Date: 2026-11-29 (Asia/Jakarta). Target: `rekansiaga-dev` (`uiuiouosblyuqgnvfpeh`). Scope: seven Security Advisor errors only. This is a local, read-only investigation and repair design. No SQL was run against Development, and no cloud state was changed.

## Evidence and confidence

- **VERIFIED from the supplied current Advisor screenshot:** RLS is disabled on `regions`, `emergency_contacts`, and `public_reports`; policies exist on each; `app_public_config` is flagged as a security-definer view. This proves the Advisor state at screenshot time, not current grants, owner, policy expressions, or data exposure.
- **VERIFIED in repository source:** Initial migration `supabase/migrations/001_rekansiaga_initial_schema.sql` creates the three tables, enables RLS, revokes initial client DML, grants public reference/contact SELECT, and creates named policies. `supabase/releases/dev-live-admin.sql` creates the view with `security_barrier=true`, selects two public setting keys, and grants view SELECT to anon/authenticated. `supabase/releases/dev-e-report-privacy.PROPOSED.sql` is an unexecuted, narrower report proposal. These files are design/history, not proof of deployed catalog state.
- **VERIFIED historical evidence, not current:** `docs/development-status.md` records a prior operator check that `public_reports` RLS was disabled and that `track_report_v1` existed. The local Phase 4A audit JSON concerns another checkpoint and cannot establish today's Development state.
- **NOT VERIFIED:** actual table columns after all live migrations, relation/view owners, effective grants (including PUBLIC/role inheritance/column grants), complete live policy definitions, view dependencies and options, row visibility, number of affected report rows, and whether later releases were deployed. Run `docs/sql/sec0-catalog-readonly.sql` with a privileged read-only SQL session, then compare its output to this plan before ACC. Do not export report rows.

### SEC-0B partial catalog evidence

Owner supplied the role-membership result from the read-only catalog query. It lists membership edges from `authenticator` to `anon`, `authenticated`, and `service_role`; from `postgres` to those roles, `authenticator`, and several privileged PostgreSQL roles; and from `supabase_realtime_admin` to `anon`, `authenticated`, and `service_role`. This is **VERIFIED only as the supplied membership query result**. It does not establish effective privilege inheritance, active request role, table privileges, row visibility, or report exposure. The remaining RLS status, grants, policies, view definition/owner, and dependencies have not yet been supplied; SEC-0B access and migration conclusions remain **NOT VERIFIED**.

## Risk by object

| Object | Risk | Basis |
| --- | --- | --- |
| `public.public_reports` | **Critical if any untrusted role has effective SELECT.** Titles, descriptions, location, exact coordinates, tracking codes, review metadata and status are sensitive. Disabled RLS makes existing staff policies inert. | Schema and client queries verified locally; actual effective live grants and exposure **NOT VERIFIED**. Prior read-only API probe reported anon 401, but it is older evidence and does not settle current authenticated access. |
| `public.emergency_contacts` | **Moderate integrity and safety risk.** Unverified/inactive numbers could appear in API responses; illicit writes could alter safety-critical contacts. | Initial public policy filters `is_verified AND is_active`, but is inert while RLS is disabled. Public UI also filters, which does not secure the table. Live grants **NOT VERIFIED**. |
| `public.regions` | **Low confidentiality, meaningful integrity/availability risk.** Public reads are required; illicit writes could corrupt hierarchy and selectors. | Initial policy intentionally allows anon/authenticated SELECT all rows. Disabled RLS primarily removes the safety boundary around any unintended grants. Live grants **NOT VERIFIED**. |
| `public.app_public_config` | **Potential privilege-boundary bypass.** The view runs with owner privileges by default; `security_barrier=true` does not make it invoker-safe. | Source projects only `key,value` for `site_name` and `public_notice`, with string values. Actual view definition, owner, ACL and dependencies **NOT VERIFIED**. |

## Access matrix

`?` means effective live permission is unknown; RLS disabled means policy predicates do not constrain a granted operation. `S/I/U/D` means SELECT/INSERT/UPDATE/DELETE. Backend `service_role` bypasses RLS by design and must remain server-only.

| Object / persona | Before: current effective access | Proposed after ACC |
| --- | --- | --- |
| `regions` anon, authenticated public/mobile | `S/I/U/D ?`; RLS off | `S` all region rows; `I/U/D` denied. |
| `regions` authorized internal maintainer | `?` | Controlled server/migration path only, subject to existing integrity validation. |
| `emergency_contacts` anon, ordinary authenticated | `S/I/U/D ?`; RLS off | `S` verified **and** active rows; `I/U/D` denied. |
| `emergency_contacts` active `super_admin` or `information_manager` | `?` | `S/I/U/D` through existing RBAC policy, with audit and validation; confirm exact role contract. Other staff have public-read scope only. |
| `public_reports` anon, ordinary authenticated | `S/I/U/D ?`; RLS off | No direct `S/I/U/D`. Submission and tracking remain Gateway/RPC with scoped credentials; no public row projection. |
| `public_reports` active `super_admin` or `report_verifier` | `?` | Direct `S` for review; no direct `I/U/D`. Review changes through authorized RPC only. Confirm `report_verifier` and super-admin scope against live helper. |
| `app_public_config` anon, authenticated | View `S ?`; definer execution flagged | `S` only two approved text settings through invoker view; no view writes. Base table grants/policy limited to those keys and `key,value` columns. |
| All four / `service_role`, owner, privileged operator | `?` | Existing internal service/owner operation as required; never place credentials in client. Verify inherited/default grants and BYPASSRLS. |

## Affected behavior and source paths

- React public region selector and monitoring filters: `src/features/regions/regionService.ts`; public emergency list: `src/features/content/contentService.ts`; public config: `src/features/content/usePublicConfig.ts`. Published event joins also depend on `regions` visibility.
- React Admin contacts CRUD: `src/features/admin/dataResources.ts` and `adminDataService.ts`; report list/detail/review: `src/features/reports/adminReportService.ts`. Admin route checks are useful UX gates but database RLS/RBAC must be decisive.
- Flutter canonical source in `../rekansiaga-mobile-shared`: `lib/features/reports/data/region_repository.dart`, `lib/features/public/presentation/pages/sos_page.dart`, `lib/features/reports/data/repositories/active_report_repository_impl.dart`, `lib/features/admin_review/data/repositories/report_admin_repository_impl.dart`. Submission and the routed `MyReportsPage` use `report-gateway` with local secure-storage credentials. The separate dashboard `activeReportsProvider` still reads `public_reports` directly through `ActiveReportRepositoryImpl`, but `lib/core/routing/app_router.dart` does not register its staff dashboard route and redirects `/staff-*` to the public root; this is dormant source under the current router, not a current public route. The duplicate `rekansiaga-web/lib/features/reports/presentation/pages/my_reports_page.dart` contains a direct stream but is not canonical Flutter source.
- Edge Functions: `supabase/functions/report-gateway/index.ts` uses server-side service role for submission/tracking RPC and a user-scoped client for evidence authorization. `supabase/functions/rekanpantau-reader/index.ts` reads `regions` via REST. Review/report publication functions and proposed report-map RPC use private reports internally; verify deployed status and function owner/EXECUTE grants before release.

## Repair design (proposal; do not execute)

1. Capture the live catalog with `docs/sql/sec0-catalog-readonly.sql`. Reconcile **all** policies, table/column grants, PUBLIC privileges, role membership, `FORCE RLS`, owners, view SQL/options, and relevant RPC/Edge deployment state. Abort if source and catalog differ. Test API operations with anon, ordinary authenticated, each staff role, and service role without reading private report bodies into logs.
2. In a single guarded transaction with short lock and statement timeouts, enable RLS on the three tables. Preserve `regions_public_read USING (true)` and `emergency_public_read USING (is_verified AND is_active)` only after checking their live definitions and any additional permissive policies. Keep staff `emergency_staff_all` only if its helper requires active assigned staff. Revoke unintended table/column DML and inherited PUBLIC grants. No public write policy.
3. For `public_reports`, remove direct UPDATE grant and policy if live catalog confirms the existing RPC is the sole approved review path. Keep staff SELECT limited to active `super_admin`/`report_verifier`. Add restrictive SELECT guards for anon (`false`) and authenticated (same staff predicate) **only after** reviewing all permissive policies; a restrictive policy cannot grant staff access. Do not grant public SELECT even for `verified` rows. Use a separate sanitized projection/RPC for any approved public map.
4. Change `app_public_config` to `security_invoker=true` while preserving `security_barrier=true`, its two-key filter, string check and read-only view ACL. This requires minimal base `app_settings` column SELECT (`key,value`) for anon/authenticated and an RLS SELECT policy allowing only those two keys with string JSON values. Inspect other `app_settings` policies and grants first: permissive policies combine with OR. If that direct base-table exposure is unacceptable, replace the view with a tightly scoped read-only RPC and update React, then remove the view after parity tests. Decide this explicitly with owner.
5. Write the final migration against a **catalog fingerprint captured in step 1**. Use conditional `CREATE POLICY` only when absent and compare exact `polcmd`, permissive/restrictive type, roles, USING and WITH CHECK before treating an existing name as idempotent. Do not use blind `DROP POLICY IF EXISTS` or blindly `ENABLE RLS`. Preserve a catalog/ACL snapshot and migration checksum for rollback.

Illustrative SQL shape, **not an executable release** because live policy/ACL preconditions remain unverified:

```sql
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';
-- Guard: exact project, owner approval token, catalog fingerprint, policies,
-- grants, role inheritance, view definition and RPC contracts must match.
-- Any mismatch RAISE EXCEPTION before the first ALTER/REVOKE/GRANT.
ALTER TABLE public.regions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_contacts ENABLE ROW LEVEL SECURITY;
REVOKE UPDATE ON public.public_reports FROM authenticated;
ALTER TABLE public.public_reports ENABLE ROW LEVEL SECURITY;
-- Conditionally create and verify restrictive report SELECT guards.
-- Conditionally create and verify limited app_settings public SELECT policy.
-- GRANT SELECT(key,value) ON public.app_settings TO anon,authenticated;
-- ALTER VIEW public.app_public_config SET (security_invoker=true);
-- Assert effective permissions and policy catalog here; fail transaction if wrong.
COMMIT;
```

## Negative authorization and functional tests

| Actor | Required checks |
| --- | --- |
| anon | `regions` SELECT succeeds; region I/U/D denied. Contacts SELECT returns only active verified rows; contact writes denied. Report table S/I/U/D denied, including known ID/tracking code and `verified` rows. Gateway submission/tracking works only with its challenge/token controls. View returns only approved keys and rejects writes; direct `app_settings` exposes no other key. |
| ordinary authenticated and unrelated staff | Same public region/contact scope; no direct report rows or writes; no Admin report review; no access to hidden settings. |
| active contact editor | Can list/edit contacts through Admin with audit, including unpublished records; cannot administer reports without report role. |
| active report verifier / super admin | Can read report list/detail, attachments according to separate RLS, and review through RPC; direct report UPDATE/DELETE/INSERT denied. Inactive or revoked staff must lose access. |
| service role / Edge | Gateway submit/track and evidence authorization pass; public bearer cannot invoke service-only RPCs. `rekanpantau-reader` region lookup passes. Confirm no private report fields in public response. |
| Web / Flutter | Public selectors and event joins; contacts filtering; public config; Admin contacts/reports; Flutter report submission, stored receipt tracking, reachable My Reports page, and Admin review. Check loading, error, stale/offline and zero-row states; no false success. |

Use a disposable isolated fixture in an approved test environment for negative writes, then roll back the test transaction. A pure SELECT against an empty table cannot prove row filtering; create test rows only in an explicitly approved test environment. Repeat Advisor and read-only catalog checks after deployment, and verify actual user-visible behavior before marking DONE.

## Rollback and owner decisions

- Prepare exact reverse ACL/policy/view-option statements from the preflight snapshot. If postflight fails, first disable the affected client flow or return an error state, then restore only the previous **safe** grants/policies/view option in a reviewed transaction. **Never restore RLS-disabled exposure on `public_reports` as a routine rollback.** A compatible forward fix is preferred for report access. Reverting `regions`/contacts RLS is likewise conditional on a documented exposure assessment.
- **ACC owner required:** live read-only catalog review; exact report role and direct-read contract; whether to retain the invoker view with narrow base-table access or replace it with RPC; whether Flutter's direct report list needs a client change before release; final SQL/rollback checksum; test fixture/environment; Cloud migration and any Edge/client deployment. No Cloud action follows from this document.
- **Current status:** investigation and conditional repair design complete; live catalog validation, negative authorization tests and runtime parity are **NOT VERIFIED**. The seven errors remain open until approved execution and postflight evidence.
