# RekanSiaga Mobile — Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

- Residents across West Sumatra use the public experience to check relevant disaster information, monitor areas, and prepare or respond.
- Field staff use separate, authorized review workflows to assess reports and observations and record decisions. Both audiences are primary users.

## Product Purpose

RekanSiaga v2 is a disaster preparedness ecosystem for all of West Sumatra. The Android app gives residents public functions at parity with Website Publik; the current staff review routes are on Web Admin, while the Flutter router redirects staff routes to the public home. Its intended outcome is that people can understand relevant information and operators can review and act on evidence without obscuring its source or authority.

## Positioning

> RekanSiaga v2 adalah ekosistem kesiapsiagaan kebencanaan untuk seluruh Sumatera Barat yang menghubungkan informasi resmi multi-bencana, pemantauan berbagai wilayah melalui RekanPantau, dan pengalaman Web–Android yang konsisten. Keunggulannya adalah menggabungkan informasi relevan bagi masyarakat dengan RekanVision berbasis Computer Vision dan Evidence-to-Action Sentinel, sehingga pengamatan lingkungan dapat diverifikasi dan ditindaklanjuti operator secara transparan, tanpa menggantikan kewenangan instansi resmi.

This is the owner's intended product position, not a claim that every integration is deployed or verified.

## Operating Context

- Public use includes monitoring, preparedness guides and checklists, maps, information, and citizen report or tracking flows where their backend contract is available.
- Authorized staff review reports and evidence through role-gated workflows. Public screens do not require an account.
- Website Publik, Dashboard Admin/Staff, RekanSiaga Mobile, and the separate RekanVision Station share the Supabase Development project and Sentinel contracts.
- The public app is not a permanently installed camera station. RekanVision Station is a separate Android app for supervised developer, operator, and TEST use.

## Capabilities and Constraints

- Present permitted monitoring results consistently across Android, public web, and Admin, including source, IDs, values, timestamps, quality, freshness, history, and unavailable or stale states. Keep Admin actions role-gated.
- Distinguish OFFICIAL, OBSERVATION, ANALYSIS, TEST, and OPERATOR_DECISION. BMKG information and camera observations may appear together, but their origin and authority must remain clear. TEST observations cannot create public hazard alerts or appear as verified safety information.
- Use the existing Sentinel backend and shared contracts; protect raw streams, sensitive metadata, and private evidence. Live video follows telemetry, with bounded local streaming and selective snapshots or recordings.
- External automated data integration requires a verified, authorized API and source-registry evidence. Unverified sources must be skipped; stale data must show its age and status.
- Do not claim calibrated hazard measurements without ground-truth validation and MAE/RMSE evidence. Do not claim live Cloud or device success from local fixtures or builds alone.
- Keep normal tasks understandable without terminal commands, SQL, or API tokens. Preserve authentication, authorization, privacy, audit, and truthful loading, error, offline, and stale states.
- Cloud mutations, migrations, deployments, credential rotation, and commits require explicit approval.

## Brand Commitments

- Use the product names RekanSiaga, RekanPantau, RekanVision, and Sentinel consistently.
- Keep public safety language precise and source-labeled; never imply that the product replaces official agency authority.

## Evidence on Hand

- Shared workspace decisions: `../AGENTS.md`; Android repository rules: `AGENTS.md`.
- Existing Flutter screens and workflows: `lib/features/`; shared web and backend contracts: `../rekansiaga-web/docs/`.
- Requirements and implementation-status register: `../rekansiaga-web/docs/requirements/v2/README.md`. Its local tests and build results are not proof of live deployment or Android runtime success.

## Product Principles

1. Make public information and staff review equally usable while keeping their permissions separate.
2. Show provenance, authority, freshness, and uncertainty wherever monitoring or safety information appears.
3. Keep Web and Android behavior consistent through shared backend contracts.
4. Make routine actions simple without removing validation, security, or auditability.
5. Demonstrate capabilities truthfully and label unverified integrations clearly.

## Accessibility & Inclusion

- Public and staff workflows should remain usable with Android system text scaling, screen readers, touch access, and clear non-color status cues.
