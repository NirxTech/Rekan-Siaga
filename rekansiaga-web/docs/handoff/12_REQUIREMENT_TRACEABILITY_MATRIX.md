# Requirement traceability: BRD–TRD–TDD–Roadmap

**Snapshot rekonsiliasi:** 20 Nov 2026. Status pada matrix ini adalah status bukti saat handoff, bukan status snapshot lama di CSV. Untuk makna normatif lengkap, baca empat DOCX dan [register 156-item](../requirements/v2/master-feature-traceability.csv). Matrix ini merekonsiliasi seluruh 156 ID register: 7 OBJ + 14 BR + 28 FR + 16 NFR + 11 TEST + 15 CORE + 9 milestone + 56 nominasi R&D.

Status: **PARTIAL** = ada bukti sebagian, acceptance belum penuh; **BLOCKED** = acceptance terhalang bukti/keamanan; **NOT TESTED** = belum diuji; **BACKLOG** = kandidat/fitur belum dipilih. BRD/TRD/TDD/Roadmap IDs merujuk requirement ID corresponding; detail skenario dan dependency tetap di sumber.

## Business objectives

| ID | Outcome | Status | Evidence / gap |
|---|---|---|---|
| OBJ-01 | Informasi multi-bahaya dapat ditelusuri | PARTIAL | BMKG source/time verified; multi-platform runtime/parity incomplete. |
| OBJ-02 | Mengurangi pemeriksaan manual | NOT TESTED | Belum ada pengukuran waktu tugas operator. |
| OBJ-03 | Observasi otomatis yang dapat diuji | PARTIAL | OpenCV synthetic; ground-truth metrics absent. |
| OBJ-04 | Data invalid tidak disalahartikan aman | PARTIAL | Safety rules documented; negative end-to-end tests not proven. |
| OBJ-05 | Temuan memperoleh tindak lanjut dan audit | PARTIAL | Sentinel source/audit objects exist; workflow not verified. |
| OBJ-06 | Memisahkan peringatan resmi dan prototipe | BLOCKED | No complete TEST-to-public negative E2E proof. |
| OBJ-07 | Ekspansi tanpa membangun ulang | PARTIAL | Shared contracts and region mapping exist; second source acceptance absent. |

## BRD requirements

| ID | Area ringkas | Status | Evidence / gap |
|---|---|---|---|
| BR-201 | Sistem informasi kebencanaan terpadu | PARTIAL | Source Web/Flutter/BMKG ada; parity dan runtime belum end-to-end. |
| BR-202 | Monitoring kamera/tinggi air | PARTIAL | OpenCV synthetic 10/10; pengukuran kamera-ground-truth belum ada. |
| BR-203 | Sentinel internal dan tindak lanjut | PARTIAL | Source/schema dan observasi Cloud dilaporkan; case-review-audit lintas platform belum dibuktikan. |
| BR-204 | Pengelolaan laporan masyarakat | PARTIAL | Gateway, tracking, review source; alur Web+Android+Admin belum live teruji penuh. |
| BR-205 | Informasi resmi dan lokasi | PARTIAL | API BMKG dan region live terbukti; pemetaan relevansi CAP/UI lintas platform belum lengkap. |
| BR-206 | Informasi/panduan publik | PARTIAL | Modul source ditemukan; freshness, content UAT, dan full runtime belum diverifikasi. |
| BR-207 | Keamanan dan kontrol akses | BLOCKED | Phase 4A lintas role/API/RLS belum ditutup. |
| BR-208 | Peta dan kejadian | PARTIAL | Source modul ada; live/runtime/parity belum lengkap. |
| BR-209 | Pengalaman masyarakat lintas platform | PARTIAL | Route dan source tersedia; UAT/parity end-to-end belum. |
| BR-210 | Dashboard operasional | PARTIAL | Admin module exists; workflow Sentinel, role proof, UAT incomplete. |
| BR-211 | Sumber data/provenance | PARTIAL | BMKG attribution verified at API; comprehensive field/consistency tests absent. |
| BR-212 | Integrasi backend bersama | PARTIAL | Shared Supabase/code exists; complete API behavior and role matrix unproven. |
| BR-213 | Kandidat inovasi di luar scope terpilih | BACKLOG | Nominasi registry tidak otomatis dipromosikan. |
| BR-214 | R&D lanjutan | BACKLOG | Ditunda sampai dependency dan pemilihan eksplisit. |

## Functional requirements

| ID | Area ringkas | Status | Evidence / gap |
|---|---|---|---|
| FR-201 | Forecast resmi | PARTIAL | API Development live PASS 19 Nov, ADM4 tepat; UI parity/runtime not tested. |
| FR-202 | CAP peringatan cuaca | PARTIAL | Live CAP payload/expiry verified; cakupan Kuranji dan UI cross-platform belum dibuktikan menyeluruh. |
| FR-203 | Gempa terbaru | PARTIAL | Live endpoint resmi 200; gempa nasional tidak berarti Padang-specific. |
| FR-204 | Gempa dirasakan | PARTIAL | Live endpoint resmi 200; UI parity not tested. |
| FR-205 | Atribusi dan waktu sumber | PARTIAL | DTO/API evidence ada; exact shared golden comparison belum. |
| FR-206 | Pemetaan ADM4 dan wilayah | PARTIAL | Kuranji chain Cloud verified; unknown-region behavior test incomplete. |
| FR-207 | Peta informasi publik | PARTIAL | Source exists; runtime and data parity not tested. |
| FR-208 | Artikel/panduan publik | PARTIAL | Source and routes exist; content/readiness UAT absent. |
| FR-209 | Form laporan publik | PARTIAL | React/Flutter source/tests exist; full gateway-to-store acceptance absent. |
| FR-210 | Tracking laporan | PARTIAL | Service/contract exists; browser/device workflow not proven. |
| FR-211 | Review laporan staff | BLOCKED | Cloud role/RPC behavior and authorized transition proof incomplete. |
| FR-212 | Status/audit laporan | PARTIAL | RPC/migration source; integration and concurrency acceptance incomplete. |
| FR-213 | Capture kamera | PARTIAL | Local Vision source exists; physical separate Station app/runtime not established. |
| FR-214 | Calibration | PARTIAL | PoC code/source; physical calibration evidence absent. |
| FR-215 | Water level estimate | PARTIAL | Synthetic algorithm tests only; ground truth accuracy absent. |
| FR-216 | Quality gate | PARTIAL | Source/synthetic cases; device/environment acceptance incomplete. |
| FR-217 | Sentinel station/device registry | PARTIAL | Migration and owner-reported Cloud registration; fresh whole-flow proof absent. |
| FR-218 | Heartbeat/source monitoring | PARTIAL | Source/RPC available; sustained runtime acceptance absent. |
| FR-219 | Observation ingest | PARTIAL | Two Cloud TEST observations owner-reported; security root cause/full flow not closed. |
| FR-220 | Monitoring case from observation | PARTIAL | Local additive RPC source; Cloud case workflow acceptance not evidenced. |
| FR-221 | Role-gated operator action | BLOCKED | Cross-role/API negative and positive Cloud tests absent. |
| FR-222 | Shared contract | PARTIAL | DTO/API source exists; parity tests incomplete. |
| FR-223 | Location Alerts | BLOCKED | Feature parity/permission and publish guard not verified. |
| FR-224 | TEST cannot publish | BLOCKED | No negative end-to-end proof that TEST is excluded from every public surface. |
| FR-225 | Web–Android common results | PARTIAL | Shared backend intent, but fixture-byte parity/runtime not demonstrated. |
| FR-226 | Report cross-platform flow | PARTIAL | Local tests and code; E2E not tested. |
| FR-227 | Loading/error/offline/stale | PARTIAL | Some handlers/states exist; state matrix lacks runtime evidence. |
| FR-228 | CAP update/cancel/expiry behavior | PARTIAL | Adapter tests/live feed; cross-platform state transition test incomplete. |

## Non-functional requirements

| ID | Area ringkas | Status | Evidence / gap |
|---|---|---|---|
| NFR-201 | Authorization | BLOCKED | Phase 4A remains open. |
| NFR-202 | Secret management | PARTIAL | Source design separates server secrets; no current full secret-scanning attestation. |
| NFR-203 | Privacy | PARTIAL | Private paths/bucket reported; end-to-end data exposure checks incomplete. |
| NFR-204 | RLS/least privilege | BLOCKED | Historical policy findings conflict; fresh full role tests unavailable. |
| NFR-205 | Auditability | PARTIAL | Audit source/tables exist; operator workflow persistence not verified. |
| NFR-206 | Data integrity/idempotency | PARTIAL | Source constraints/RPC controls exist; concurrency Cloud test absent. |
| NFR-207 | Observability | PARTIAL | Safe diagnostics exist; correlated runtime diagnosis incomplete. |
| NFR-208 | Availability | NOT TESTED | No availability/SLO evidence. |
| NFR-209 | Performance | NOT TESTED | No current representative performance test. |
| NFR-210 | Retention/evidence storage | PARTIAL | Private Sentinel bucket reported; retention/deletion not verified. |
| NFR-211 | Accessibility | PARTIAL | Design/source checks exist; TalkBack/browser UAT absent. |
| NFR-212 | Cross-platform compatibility | PARTIAL | Flutter tests pass, but current POCO runtime unavailable in audit. |
| NFR-213 | Extensibility | PARTIAL | Modular source exists; second-source acceptance absent. |
| NFR-214 | Maintainability | PARTIAL | Docs/tests exist; Git dirty state and no CI validation snapshot. |
| NFR-215 | Source/legal attribution | PARTIAL | BMKG source attribution shown; legal/source terms acceptance not complete. |
| NFR-216 | Safety/public isolation | BLOCKED | Public leakage negative E2E test not demonstrated. |

## Test requirements

| ID | Test focus | Status | Evidence / gap |
|---|---|---|---|
| TEST-201 | Public core flows | PARTIAL | Source/tests exist; full browser+Android user flow absent. |
| TEST-202 | Official source contracts | PARTIAL | Web 18/18 BMKG tests, Flutter relevant tests, live API PASS; no exact golden parity/UI runtime. |
| TEST-203 | CV ground truth accuracy | BLOCKED | Physical camera and ruler/container ground truth not collected. |
| TEST-204 | CV quality/failure conditions | PARTIAL | Synthetic blur/shift coverage; physical network/camera failure not tested. |
| TEST-205 | Sentinel idempotency/concurrency | BLOCKED | No authenticated concurrent Cloud acceptance. |
| TEST-206 | Role authorization | BLOCKED | No full authorized/unauthorized cross-role API proof. |
| TEST-207 | TEST/public isolation | BLOCKED | No negative end-to-end publication proof. |
| TEST-208 | Web–Flutter parity | PARTIAL | DTO/tests exist, but identical normalized fixture and runtime comparison missing. |
| TEST-209 | Report submission/tracking | PARTIAL | Local unit tests/source; live integrated scenario absent. |
| TEST-210 | Usability acceptance | NOT TESTED | No recorded operator/community UAT. |
| TEST-211 | Retention/attribution | NOT TESTED | No evidence lifecycle or terms acceptance run. |

## Requirement-objective and milestone coverage

### Existing core features

| ID | Feature | Status | Evidence / gap |
|---|---|---|---|
| CORE-REPORT | Anonymous public reporting | PARTIAL | Gateway/source exists; integrated Web and Android acceptance absent. |
| CORE-TRACK | RK2 tracking | PARTIAL | Contract/source exists; full user runtime not proven. |
| CORE-ADMIN-REPORTS | Admin/staff report workflow | BLOCKED | Role/API and authorized review acceptance open. |
| CORE-CMS | Article CMS/public content | PARTIAL | Source and routes exist; current role/runtime UAT absent. |
| CORE-MAP | Disaster event map | PARTIAL | Source exists; live/runtime parity not tested. |
| CORE-GUIDES | Preparedness guides | PARTIAL | Source exists; complete content/UAT not tested. |
| CORE-AUTH | Supabase Auth and staff RBAC/RLS | BLOCKED | Phase 4A cross-role proof incomplete. |
| CORE-ALERTS | Location Alerts | BLOCKED | Flutter parity and no-public-TEST proof incomplete. |
| CORE-FLUTTER | Shared Web–Flutter backend/content contract | PARTIAL | Contracts/source tests exist; paired runtime not demonstrated. |
| CORE-NOTIFY | Notifications and delivery | PARTIAL | Source exists; end-to-end delivery acceptance absent. |
| CORE-DONATION | Donations | NOT TESTED | No current end-to-end evidence in this snapshot. |
| CORE-SOS | SOS/emergency channels | PARTIAL | Source exists; channel delivery/safety acceptance not demonstrated. |
| CORE-WEATHER | BMKG forecast/CAP/earthquake | PARTIAL | API live accepted for requested datasets; UI parity/runtime open. |
| CORE-CV | RekanVision/OpenCV PoC | PARTIAL | Synthetic regression only; ground truth absent. |
| CORE-SENTINEL | Evidence-to-Action Sentinel | PARTIAL | Cloud observations reported; case/review/audit E2E unverified. |

### Roadmap IDs

| ID | Milestone | Status | Exit gap |
|---|---|---|---|
| P0 | Baseline and blockers | PARTIAL / BLOCKED | Phase 4A and runtime/parity evidence. |
| P1 | Product and source feasibility | PARTIAL | Persona/source feasibility present; acceptance and parity incomplete. |
| P2 | Official source adapters | PARTIAL | API live PASS; UI/runtime and shared golden parity. |
| P3 | Vision PoC | PARTIAL | Physical camera, calibration and ground truth. |
| P4 | Sentinel backend | PARTIAL | Authorized case/review/audit and isolation E2E. |
| P5 | Operator workflow | PARTIAL | Web review and Flutter permitted read parity. |
| P6 | Safety integration/parity | BLOCKED | TEST public denial and Location Alerts parity. |
| P7 | Controlled demo/UAT | NOT STARTED | Supervised task/UAT evidence. |
| P8 | Expansion | BACKLOG | Selection, partners, source/legal/cost criteria. |

### Innovation nominations

All **N01–N26** (26 nominations) and **R01–R30** (30 nominations) are **BACKLOG / NOT SELECTED**. Their names, source rationales, priority, and descriptions remain in `innovation-registry.csv`; this handoff does not elevate any nomination into implementation scope. The complete IDs are represented by these two inclusive ranges (56 total).

Requirement-objective and milestone mapping is in the source register and [06](06_ROADMAP_RECONCILED_DAN_NEXT_ACTIONS.md). The register snapshot can contain stale statuses, so do not infer completion from it. Priority dependency: close P0 security/runtime blockers before accepting P1; P1.1 local Flutter and live API slices are partial evidence only. P2/P3 must not promote TEST observations to public output.
