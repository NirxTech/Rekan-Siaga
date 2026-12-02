# UI, branding, dan demo localhost

## Identitas yang disetujui

- Nama produk/sistem dipertahankan sebagai **RekanSiaga**.
- Logo final master tersedia di `D:\Rekan Siaga\Logo-RekanSiaga\Logo RekanSiaga.png`; Web source asset berada di `rekansiaga-web/public/brand/logo-RekanSiaga.png`; Flutter uses `assets/images/Logo.png` plus mobile/app-icon derivatives. Handoff tidak mengubah logo atau membuktikan file turunan identik pixel-per-pixel. Bandingkan master sebelum regenerasi assets.
- Gate 3–5 semantic token source di `rekansiaga-web/src/styles/tokens.css`: primary teal `#0f6674`, secondary `#243b53`, accent gold `#f4b860`; light/dark semantic colors, statuses and map category tokens. Inter Variable is loaded from `public/fonts/InterVariable.woff2`; license in same folder.
- Lucide/Lucide React is the approved primary icon library; custom disaster SVGs live under `src/assets/disaster-icons/` and Flutter `assets/icons/` for categories not represented faithfully. See `docs/iconography/catalog-v2-refinement/` and `docs/iconography/catalog-v1/`. Do not replace branding or icon system as part of this handoff.

## Visual evidence available

`rekansiaga-web/docs/qa/gate7-react/` contains historical screenshots for public home, dark mode, public map, report, monitoring, articles/admin views at desktop/mobile, with `browser.json`, summary and contrast/integrity report. `docs/iconography/catalog-v1/screenshots/` and `catalog-v2-refinement/screenshots/` contain visual comparisons/prototypes. These artifacts show prior visual states; they are **not** a fresh runtime capture on 20 Nov. Flutter QA screenshots may exist in `rekansiaga-mobile-shared/docs/qa/`; their date and route coverage must be read before treating them as latest.

## Current interaction boundaries

- Public routes do not expose staff/admin links in public navigation. Admin login is a separate `/admin/login` route; hiding links is not security.
- Admin routes are protected by verified auth + role-based route policy; backend RLS/RPC remains authoritative.
- Android is public-only. Its router sends admin/staff paths to `/`.
- Features need actionable loading, error, empty, stale and offline states. Unknown data must not look safe. Donations remain explicitly simulated. SOS does not imply official dispatch.

## Suggested safe local demonstration

1. Start Web from `rekansiaga-web` with `npm.cmd run dev`; open `http://localhost:5173/`.
2. Show public article/guide and source/time information. If the BMKG Edge Development request is available, display forecast at Kuranji using ADM4 `13.71.09.1007`; state when it is stale/unavailable. Do not present a national quake as a Padang quake or a nationwide CAP as local without area match.
3. Demonstrate anonymous report form with a clearly labeled test report only if Gateway/anti-bot configuration is enabled. Treat receipt as acceptance of report submission, not help dispatched. Do not include real personal details or private tokens in projection/screenshots.
4. Admin uses an already authorized test account on Web only. Demonstrate only actions whose permission and Cloud functionality have been validated in that session. Current Phase 4A is BLOCKED, so do not claim a complete secure review workflow.
5. Android run is a separate user/device session: `flutter devices`, then `flutter run -d <POCO-device-id>`. Confirm it uses same Dev backend/data and public flow. No runtime proof exists in this handoff.
6. Sentinel/CV is an internal, controlled TEST demonstration only. Do not publish a warning, claim water-height accuracy, or show test observations as a live hazard.

## Fallback if network or phone is unavailable

Use local synthetic fixtures only with an on-screen/documented `SIMULASI/TEST` label. Explain that official data is unavailable; do not substitute fixtures as “live.” If Android is absent, show source/code or historical screenshot as a prototype artifact and explicitly say runtime was not tested.
