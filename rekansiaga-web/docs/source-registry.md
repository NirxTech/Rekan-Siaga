# RekanSiaga source registry and API-only gate

Registry checkpoint: **2026-11-30**. This records accepted integration evidence, not a claim that every listed institution was fully surveyed. Per the owner decision, a source without a verified, authorized machine-readable API is not used for automated ingestion.

## Verified integrations

| Source / dataset | Status | Verified endpoint / contract | Format and scope | Evidence / limits |
|---|---|---|---|---|
| BMKG weather forecast | `LIVE_INTEGRATED` | `https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=...` | JSON; ADM4 kelurahan/desa; 3 days at 3-hour intervals | Official docs and live Web/Flutter parity snapshot 2026-11-22. BMKG updates twice daily; 60 requests/min/IP. Always show source and issue/fetch time. |
| BMKG CAP nowcast | `LIVE_INTEGRATED` | `https://www.bmkg.go.id/alerts/nowcast/id` and linked `*_alert.xml` | RSS/XML and CAP XML; province feed, detail areas down to kecamatan | Official API/CAP docs and live Web/Flutter parity snapshot 2026-11-22. 60 requests/min/IP. Display only validated Actual/Public, non-test, non-cancelled and unexpired messages; province scope is context, not a district match. |
| BMKG earthquakes | `LIVE_INTEGRATED` | `https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json` | JSON; latest nationwide earthquake | Official open-data docs and live Web/Flutter parity snapshot 2026-11-22. A quake record is not an independent tsunami warning. |
| BMKG felt earthquakes | `STRUCTURED_VERIFIED` | `https://data.bmkg.go.id/DataMKG/TEWS/gempadirasakan.json` | JSON; felt earthquake list | Official open-data docs and adapter contract test; live runtime and Web/Flutter display parity for this particular dataset are not verified. |
| RekanSiaga published event feed | `LIVE_INTEGRATED` | Existing Supabase `public_event_feed_v1` RPC | Curated public events | Live read-only Web/Flutter comparison 2026-11-22. This does not provide a list of individual citizen reports. |

Official BMKG documentation describes the forecast JSON endpoint, forecast cadence, ADM4 scope and attribution requirement ([forecast](https://data.bmkg.go.id/prakiraan-cuaca/)); documents the RSS/CAP XML endpoints, update cadence and access limit ([nowcast](https://data.bmkg.go.id/peringatan-dini-cuaca/)); and lists earthquake JSON/XML products with timestamps, coordinates and access limit ([earthquakes](https://data.bmkg.go.id/gempabumi/)). Documentation was rechecked on 2026-11-23.

P2 documentation recheck **2026-11-30**: the three official pages still list these endpoints, formats, ADM4/CAP/time semantics, 60 requests/minute/IP limit, and BMKG attribution.

P2 post-deployment bounded live check **2026-11-30 ~08:45 WIB** on `rekansiaga-dev`: forecast exact ADM4 `13.71.09.1007` HTTP 200/fresh with 21 rows; CAP HTTP 200/fresh with 6 listed and 5 active/unexpired on first check; latest/felt earthquake feeds HTTP 200/fresh with 1/15 rows. A subsequent captured response passed Web and Flutter DTO parsing. This verifies those requested datasets at that time, not all 19 regency/city ADM4 paths or future source availability. The live CAP sample had no geocodes or update/cancel references; those semantics are tested only with labeled fixtures.

## Not accepted for automated integration yet

`NO_VERIFIED_API` here means no endpoint has been accepted for RekanSiaga integration at this checkpoint; it does **not** assert that the institution has no API at all. Do not fetch these automatically until each endpoint, authorization, schema, timestamps, geographic resolution, and terms are verified and added to this registry.

| Source category | Current status | What remains to verify |
|---|---|---|
| Separate InaTEWS tsunami bulletin stream | `NO_VERIFIED_API` | A dedicated machine-readable bulletin/update/cancellation contract. Do not infer a tsunami warning from an earthquake record. |
| BMKG maritime / coastal products | `NO_VERIFIED_API` | Authorized structured API, product coverage and update semantics for West Sumatra waters. |
| BMKG climate / CEWS products | `NO_VERIFIED_API` | Machine-readable product endpoints, period, geography and climatology semantics. |
| BPBD Sumbar and BPBD Padang | `NO_VERIFIED_API` | Structured permitted feed. Public articles may be linked as `OFFICIAL_PUBLICATION`, not treated as live sensors. |
| Other West Sumatra BPBD agencies | `NO_VERIFIED_API` | Agency-by-agency endpoint and data contract; do not infer domains/endpoints. |
| BNPB Satu Data and DIBI | `NO_VERIFIED_API` | Dataset API/metadata, period and administrative coverage; historical data must not appear as current incidents. |
| InaRISK / BNPB GIS layers | `NO_VERIFIED_API` | Specific permitted GIS service, layer metadata, date, resolution, legend and license. A web map alone is insufficient. |
| PVMBG / MAGMA Indonesia | `NO_VERIFIED_API` | Authorized public API and bulletin/revision semantics. Do not use undocumented endpoints. |
| PU / BWS Sumatera V hydrology | `NO_VERIFIED_API` | Official machine-readable station observations with units, coordinates and observation time. |
| BIG / Ina-Geoportal | `NO_VERIFIED_API` | Specific licensed WFS/ArcGIS/API layer and administrative boundary version. |
| Satu Data Sumatera Barat and BPS | `NO_VERIFIED_API` | Dataset-specific machine-readable API, period, geographic grain and license. |
| SiPongi+ / hotspot services | `NO_VERIFIED_API` | Official structured endpoint, satellite/source, confidence and observation time. Hotspot is not a confirmed fire. |
| Air quality / environment agencies | `NO_VERIFIED_API` | Official station API, pollutant units, observation time and quality semantics. |
| PUPR / transport road-access status | `NO_VERIFIED_API` | Structured, time-stamped, geographically scoped closure/access feed. |
| Basarnas, PMI, social services, shelters and emergency facilities | `NO_VERIFIED_API` | Authorized API plus current operational status. A listed facility is not necessarily open. |
| Health ministry / local health emergency alerts | `NO_VERIFIED_API` | Authorized public alert API and privacy-safe DTO. No patient data. |

Internal RekanSiaga articles are CMS content, not an external hazard observation API. `public_reports` has no safe public list reader in the current contract. Do not query its private table directly or treat `public_event_feed_v1` as a report list.

## Enforcement points

- Web and Flutter read BMKG datasets through the existing `bmkg-official-data` Edge Function; clients do not select arbitrary upstream URLs.
- The Edge Function has fixed BMKG endpoints, HTTPS host allowlisting, an exact CAP reference pattern, response-size limits, timeouts, bounded retry/rate behavior and schema parsing.
- Contract fixtures under `tools/official_sources/tests/fixtures/` are synthetic test data only and cannot establish live availability or source accuracy.
- Adding a source requires updating this registry, a narrow adapter, contract/error tests and Web/Flutter DTO parity where displayed. Unverified sources remain out of automated paths.

## Checkpoint traceability

| Requirement | Current evidence | Status / next action |
|---|---|---|
| TRD FR-201, FR-202, FR-203, FR-204, FR-207, FR-208 | Existing BMKG adapter, fixed endpoints, source/time DTOs, region checks, shared fixture tests and live parity snapshot | `IMPLEMENTED` / prior `VERIFIED_RUNTIME_WEB` and `VERIFIED_RUNTIME_FLUTTER`; retain targeted regression tests |
| TRD FR-205 | Existing per-worker cache, request coalescing and bounded fetches | `IMPLEMENTED`; global distributed quota behavior remains unverified |
| TRD FR-206, FR-228 | CAP lifecycle filtering and update/reference checks | `PASS_LOCAL`; live cancellation/revision chain still needs evidence |
| NFR-205, NFR-215 | Official and TEST separation, attribution, documented source limits | `PARTIAL`; keep source authority and expiry tests |
| API-only integration policy | This registry plus fixed upstream allowlist | `IMPLEMENTED` locally; does not validate unlisted providers |

