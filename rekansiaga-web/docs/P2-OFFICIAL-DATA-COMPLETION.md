# P2 official data adapters — checkpoint 30 November 2026

## Executive summary

P2 is **CLOUD DEPLOYED + LIVE API VERIFIED FOR REQUESTED DATASETS / FULL DEMO READY NOT VERIFIED**. Owner ACC authorized deployment of only `bmkg-official-data` to `rekansiaga-dev` on 30 November 2026. The existing read-only function, Web panel, Flutter repository, regional selector, and shared fixture were reused. No database, RLS, grants, secrets, scheduler, other Edge Function, commit or push changed. Live endpoint and same-response Web–Flutter DTO checks passed; physical Android and rendered UI parity remain open.

## Targeted requirement matrix

| Requirement | Existing implementation and evidence | Gap / action | Status |
|---|---|---|---|
| FR-201 forecast | Shared Edge JSON parser; exact ADM4 response check; Web/Flutter reader and synthetic contract tests | Live `13.71.09.1007` returned exact ADM4 and 21 rows. Malformed/optional cases pass locally; 19-area live coverage remains open. | LIVE API VERIFIED for one ADM4 |
| FR-202 nowcast CAP | RSS/CAP parser, allowlisted detail URLs, bounded fetch, Actual/Public filter | Live feed was fresh with active/unexpired Actual/Public CAP. Its six area rows contained no geocodes, so correct geocode pairing is verified by fixture, not live. | LIVE API + LOCAL GEOCODE TESTED |
| FR-203 gempa | BMKG TEWS JSON adapter, coordinates and official `Potensi` text retained | Both latest and felt feeds returned HTTP 200/fresh. Stable event identity under revision is fixture-tested; no tsunami inference added. | LIVE API + LOCAL REVISION TESTED |
| FR-204 attribution | BMKG source, URL, issued/sent/event and fetched time shown by existing readers | Live source URLs/timestamps passed Web DTO validation; Flutter parsed the same captured response. Rendered UI/device parity remains open. | LIVE DTO VERIFIED / UI PARTIAL |
| FR-205 cache/backoff | Per-worker keyed TTL cache, in-flight deduplication, request budget, bounded retry for 429/5xx/timeout | No shared cross-worker budget/cache. Existing tests cover hit, stale fallback, and transient 429; distributed quota behavior not verified. | PARTIAL |
| FR-206 expiry/stale | Edge suppresses stale CAP and checks expiry; Flutter repository filters current alerts | Live CAP was unexpired; expired/stale boundaries pass local tests. Web rechecks expiry every 15 seconds; Flutter rechecks on rebuild. | LIVE ACTIVE + LOCAL BOUNDARY TESTED |
| FR-207 region mapping | Both clients use `public.regions` hierarchy and exact ADM4; Web and Flutter fixture tests cover all 19 Sumbar regency/city paths | Fixture paths do not prove all 19 live ADM4 mappings. Read-only verification across the live directory/provider remains. | PARTIAL |
| FR-208 unavailable | Existing readers distinguish error, stale, empty, and source failure without claiming safety | Live invalid ADM4 and blocked CAP URL returned HTTP 400. Provider outage and device UI were not exercised. | LIVE INPUT ERROR + LOCAL FAILURE TESTED |
| FR-228 revisions/cancel | Edge compares CAP sender, ID, sent and references; local update/cancel/out-of-order tests | Live feed contained no Update or reference fields. No durable revision history beyond current feed and per-worker cache. | LOCAL TESTED / LIVE NOT OBSERVED |

Supporting BR-204/205/208/209/210/212 and TEST-201/202/208 depend on the same evidence. `OFFICIAL` BMKG data remains separate from TEST/observation flows. The public event feed is curated RekanSiaga data, not a BMKG alert or citizen-report reader.

## Source verification and contract

The [source registry](source-registry.md) records the verified BMKG forecast, CAP/RSS, and TEWS JSON endpoints and a 30 November 2026 documentation recheck. BMKG documentation requires attribution and lists 60 requests/minute/IP. A bounded Development smoke test at about 08:45 WIB on 30 November returned HTTP 200/fresh for forecast, CAP, latest and felt earthquake feeds. The shared DTO retains `source`, `sourceUrl`, `fetchedAt`, `freshness`, location/area, source timestamps and official content. Forecast `issuedAt` remains distinct from `fetchedAt`; quake `Potensi` remains source text, not an app tsunami prediction. CAP severity is not remapped.

## Files changed and defects fixed

- `supabase/functions/_shared/bmkgRuntime.mjs`: strict forecast rows, null optional measurements, stable quake event key on magnitude revision, CAP language selection and correct area geocodes.
- `supabase/functions/bmkg-official-data/index.ts`: count omitted CAP details once.
- `src/features/officialData/OfficialDataPanel.tsx` and canonical Flutter `lib/features/public/presentation/pages/pemantauan_page.dart`: check expiry again at render.
- `scripts/test-bmkg-runtime.mjs`: regression cases for malformed/optional forecast fields, quake revision, bilingual CAP/geocodes.
- `docs/source-registry.md` and this report: evidence checkpoint. Only the owner-approved BMKG function was deployed; no migration, credential change, commit, or push.

## Local verification

| Check | Result |
|---|---|
| Node BMKG runtime, Edge and Web shared contract | **31/31 PASS** after changes |
| Web region selector, RekanPantau reader/contract, report gateway | **33/33 PASS**; includes 19 fixture paths and report negative cases |
| Flutter official-data repository and shared fixture | **10/10 PASS** |
| Flutter region and watched-area regression | **10 PASS, 1 live snapshot SKIPPED** because no captured Development response path was supplied |
| Flutter analyze | **PASS**, no issues |
| Flutter debug APK build | **PASS**, `build/app/outputs/flutter-apk/app-debug.apk` |
| Web production build | **PASS**; existing main chunk >500 kB warning |
| Web ESLint | **PASS** |
| Development Edge version | **v4 → v5**, ACTIVE, `verify_jwt=false` before and after; v5 bundle SHA256 `1d4062c4a2f684ac795f1957c2015f4ae92bba225ad03a979cb1e9852b81fc55` |
| Bounded live smoke | **PASS**: OPTIONS 204; forecast exact ADM4 `13.71.09.1007`/21 rows; CAP 200/fresh, 6 listed, 5 active on first check, all unexpired; latest quake 1 and felt quakes 15, both 200/fresh; source URLs verified. A subsequent cached/live capture had 6 active CAP. Counts are time-dependent. |
| Live negative inputs | **PASS**: malformed ADM4 and untrusted CAP URL each HTTP 400, without calling an arbitrary upstream |
| Same captured Development response | **PASS**: Web Zod parsed forecast/CAP/latest/felt DTO; Flutter `withGetter` parsed those exact captured JSON objects in one temporary test, no extra Cloud request |
| Live CAP geocode and revision/cancel | **NOT OBSERVED**: 6 live CAP area rows had zero geocode pairs; zero Update messages and zero references. Local fixture tests passed. |
| Browser UI and physical Android | **NOT VERIFIED**; `adb devices` returned no connected device |

The shared fixture is explicitly synthetic and is not presented as live BMKG evidence. Tests cover TEST filtering, stale/expired CAP, update/cancel, 429 retry, HTTP error, source URLs, geographic context and local report-gateway regression. Full 19-regency **live provider** coverage, cross-worker throttling, live source outage, end-to-end report submission and physical-device parity were not run here.

## Cloud deployment and rollback

The owner gave explicit scoped ACC. Preflight confirmed ref `uiuiouosblyuqgnvfpeh` maps to `rekansiaga-dev` (`ACTIVE_HEALTHY`). The active function before deployment was **v4**, `ACTIVE`, `verify_jwt=false`, bundle SHA256 `68b08805290cfab52c1a2a468cd46b8a831f87a846ab5eb2193a7b9521b65445`. Its source was downloaded read-only to `tmp/p2-cloud-preflight/supabase/functions/` before deployment. Backup source SHA256: `index.ts` `648be110e6a356f3f2b16a55cd013664f73aaaaef0eaeb66f42b914f72cfb654`; `_shared/bmkgRuntime.mjs` `28e777959a77040a797315b37ce5ca4d432f6a0a79f3195b33a0c4f919c6e91f`. The CLI command was:

```powershell
npx.cmd --yes supabase@2.120.0 functions deploy bmkg-official-data --project-ref uiuiouosblyuqgnvfpeh --use-api --no-verify-jwt --yes
```

CLI reported uploads of only `supabase/functions/bmkg-official-data/index.ts` and `supabase/functions/_shared/bmkgRuntime.mjs`. Post-deploy listing showed **v5 ACTIVE**, `verify_jwt=false`. No `--prune`, migration, database/RLS/grant/RPC/secret/scheduler change, other function deployment, commit or push was performed. **Rollback was not needed** because no critical regression appeared. The v4 source backup is retained under `tmp/p2-cloud-preflight/`; if a later critical regression is confirmed, verify the backup hashes above, then run only:

```powershell
npx.cmd --yes supabase@2.120.0 functions deploy bmkg-official-data --project-ref uiuiouosblyuqgnvfpeh --use-api --no-verify-jwt --yes --workdir 'D:\Rekan Siaga\rekansiaga-web\tmp\p2-cloud-preflight'
```

Re-run the bounded smoke check afterward. Existing SEC-0B findings remain open; this function has no table or view dependency. The separate `rekanpantau-reader` has its existing `regions` read dependency, which this deployment did not change.

Operational limits remain: CAP can inspect up to 25 details per feed; rate control/cache are per Edge worker and not global across workers. Provider 429 or outage is handled truthfully, but distributed quota behavior is not verified.

## Academic demo checklist and next handoff

1. On a permitted live environment, select a Sumbar desa/nagari and confirm the returned ADM4 equals the selected code. Repeat across the 19 regency/city paths; record missing regions honestly.
2. Open forecast, nowcast CAP and earthquake panels in Web and Android. Compare publisher, source link, source time, retrieval time, location, expiry and freshness from the **same** backend response.
3. Show an actual provider response only if available and valid. For outage, show unavailable/stale wording and the source link. Use synthetic fixtures only for a separately labeled technical demonstration.
4. Verify real browser rendering and Android device rendering against the deployed function, plus end-to-end report submission/tracking regression. Capture a genuine live CAP with geocode or revision/cancellation when the provider publishes one; until then use explicitly labeled fixtures for those technical cases. Retain **NOT VERIFIED** for full demo readiness.

**Final P2 status:** Cloud deployment and bounded live API acceptance PASS; full 19-area provider coverage, browser/physical Android runtime, and live revision/cancellation remain **NOT VERIFIED**. No P3 work is authorized by this checkpoint.
