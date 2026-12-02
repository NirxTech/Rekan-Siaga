# React iconography implementation

10 November 2026 · **Implemented locally from the approved catalog v2.**

## Applied changes

- Added a single typed category-to-symbol catalog and ten fixed SVG assets under `src/features/disasters/`. Six are the approved RekanSiaga custom symbols; four are the catalog's Lucide forms for fire, tornado, unknown categories, and relief locations. Only those fixed local SVG strings can be rendered into map HTML; a module check rejects unexpected SVG nodes, inline handlers, and external references. Unknown API/category strings never become SVG markup or CSS.
- Replaced text glyphs on the public map with the same SVG geometry used in the React legend. The circular 44 px marker is centered on its actual coordinate, keeps the approved semantic color token, and gets a visible selection outline. Legend and marker icons share the same symbol function and size.
- Category names are normalized for case, accents, hyphens and underscores. Specific cases such as tsunami, galodo/banjir bandang, and lahar are resolved before generic flood; lahar receives the neutral fallback. Unknown categories remain labeled. The mapping changes presentation only: it does not alter a Supabase query, database enum, API, status, or verification rule.
- Replaced the activity glyph for earthquake in preparedness category cards with the earthquake symbol; aligned flood, fire and volcano with their catalog forms. Corrected the map placeholder legend in the same way.
- Changed warning alerts to TriangleAlert, the development status heading to TriangleAlert, and removed the decorative Sparkles from the editorial badge. Navigation and the remaining familiar UI icons stay as approved in the catalog.

The final logo, Inter, palette values, routes, handlers, content labels, filtering behavior, data services, auth/RBAC, API/Supabase configuration, and business logic were left intact. No dependency was installed. The reviewed MIT license for custom symbols remains a project-review grant; this implementation does not publish it as an independent public license.

## Verification

- `npm.cmd run lint`: **PASS**.
- `npm.cmd run build`: **PASS**. Vite produced a separate `disasterIcons` chunk of 6.03 kB raw / 1.80 kB gzip, within the audit's proposed 10 KiB gzip allowance for added icon JavaScript. The main application chunk remains 617.55 kB raw and Vite reports its >500 kB warning. Gate 7 already recorded a >500 kB warning, but a same-toolchain pre-change size was not recorded, so the exact change to that main chunk is unknown.
- TypeScript build, SVG source allowlist check, protected-file hashes, final logo hashes, Gate 6/catalog v1 hashes, and Flutter repository hash: see [implementation-integrity.json](implementation-integrity.json).
- No test suite, browser acceptance, screen-reader audit, user study, live backend call, Flutter build, APK, commit, or deployment was performed for this React implementation. These remain follow-up validation items.

## React files changed

`src/features/disasters/disasterIconData.ts`, `src/features/disasters/disasterIcons.tsx`, ten SVGs and `LICENSES.md` under `src/assets/disaster-icons/`, `src/features/maps/PublicMap.tsx`, `src/features/maps/MapScaffold.tsx`, `src/pages/public/GuidePage.tsx`, `src/pages/admin/AdminDashboardPage.tsx`, `src/components/ui/Alert.tsx`, `src/features/articles/FeaturedArticle.tsx`, and `src/styles/public.css`. `package.json` and `package-lock.json` are unchanged.

## Remaining work

The browser and assistive-technology pass is still required across live React routes, map marker interaction, 320 px/reflow and high contrast. The 16 px limit and user comprehension of tsunami, galodo and earthquake symbols need human review. After successful React review, proceed to Android integration in the canonical `rekansiaga-mobile-shared` repository. Before public Android use, replace Flutter's static “Aman 68%”, “Risiko rendah”, and “zona aman” with truthful, sourced, time-aware status and an explicit unavailable state. Do not use icon/color to imply a verified safe area.
