# Accessibility & Usability Preflight

**Updated:** 11 November 2026  
**Preflight result: PASS WITH FINDINGS.** Source-level accessibility protections and regression tests pass, and three controls that explicitly shrank their tap regions have been corrected. The ignored local `.env` has nonempty `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` entries; the URL host matches `rekansiaga-dev`. The user reports a successful POCO M5 launch. Their terminal capture shows `MainActivity` runtime logs but ends with `Lost connection to device`; no app-screen screenshot or TalkBack session was supplied. Real-device accessibility/usability checks remain **INCOMPLETE**. No formal User Testing or participant testing was conducted.

## Scope

This preflight reviewed the current Flutter implementation and widget tests. It changed only three Flutter tap-target settings and added two widget assertions; it did not change dependencies, backend, React, API, database, authentication, RBAC/RLS, design assets, or Android SDK. No user-facing app session was launched and no screenshot was available.

## Latest device-phase recheck

On 11 November 2026, local inspection confirmed the ignored `.env` contains nonempty Vite-prefixed Supabase URL and publishable-key entries; only the URL host was displayed, and it matches `rekansiaga-dev`. No key value was exposed. The user reports the POCO M5 app launch; their terminal capture then reports `Lost connection to device`. This session still cannot enumerate the phone: ADB cannot create `\.android` (`Permission denied`), and Flutter CLI commands produced no output within 30 seconds and were stopped. Visual inspection, screenshots, TalkBack, and runtime usability behavior remain unverified here.
## Checks completed

| Area | Result | Evidence and limits |
|---|---|---|
| App and platform text scaling | PASS at source/test level | `AppTextScaler` composes the app preference with the platform `TextScaler`. `test/core/accessibility_settings_test.dart` verifies 1.5× platform scale multiplied by 1.2× app scale. Android font-size behavior and clipping remain untested. |
| Light/dark theme selection | PASS at source level | `ThemeMode.system` selects separate light and dark themes. Their actual Android colors and rendering were not inspected. |
| High-contrast setting | PASS at source/test level | No unsupported “Kontras Tinggi” claim is shown; `test/widget_test.dart` asserts the option is absent. No high-contrast theme is provided. |
| Existing regression tests | PASS | After the hit-target changes, `flutter analyze --no-pub` passed and the full `flutter test --no-pub` suite passed **45/45 tests**. The test checks also assert the “Lihat semua” controls have at least 48 dp effective height. A temporary zero-byte `.env` was present only to satisfy Flutter's declared asset during tests and was removed automatically; the app was not started with it. |
| Static contrast spot-check | PASS WITH LIMITS | Calculated source color pairs: `#64748B` on `#FFFFFF` = 4.76:1 and on `#F7FAFA` = 4.53:1; `#B84E00` on white = 5.09:1; `#C05621` on white = 4.57:1. These individual combinations clear a 4.5:1 text contrast threshold, but this is not a full palette, opacity, component-state, or dark-theme contrast audit. |
| Icon semantics | PARTIAL | `DisasterCategoryIcon` sets `excludeFromSemantics: true`. Decorative category icons should have adjacent readable category names; verify each interactive/contextual use with TalkBack and semantics inspection on device. |
| Icon-only control labels | PARTIAL | Several controls have tooltips (for example accessibility, location, close, and coordinate refresh). A source inventory found more controls than those examples; complete TalkBack coverage was not run. |
| Touch-target sizing | FIXED AT SOURCE LEVEL; DEVICE CHECK PENDING | Three controls explicitly used `MaterialTapTargetSize.shrinkWrap`: “Lihat semua” on home (32 dp visual minimum), the preparedness-guide section action (30 dp), and “Lihat di Peta” in monitoring cards (27 dp). They now use `MaterialTapTargetSize.padded`, which preserves their visual minimum while expanding the interactive target. Widget tests measure the home and guide actions at ≥48 dp. Other controls with 34–44 dp visual minimums use padded targets; visual minimum size alone does not imply a smaller hit region. Confirm all effective bounds on Android. |
| Focus order, TalkBack, orientation, screen-size changes | NOT TESTED | Requires Android runtime/device. |
| Offline and connection-failure behavior | NOT TESTED | No device/network interruption was simulated. Existing copy states when live risk/incident data is unavailable; runtime fallbacks remain unverified. |
| Logo, colors, and SVG visual rendering | NOT TESTED on Android | Approved logo/icon baseline and React/Flutter asset parity are documented in earlier QA. This preflight did not inspect actual Android pixels. |

## Open findings

- **P1 — OPEN for device testing:** User reports the dev configuration and POCO M5 are available; this session cannot currently enumerate the device and has no app screenshot. Keep the runtime checks open until device evidence is reviewed.
- **P2 — OPEN:** Verify effective target bounds on device for all compact buttons, icon controls, checkboxes, and cards; three known shrink-wrapped actions have been fixed and two are asserted in widget tests.
- **P2 — OPEN:** Review category icon semantics so icons are decorative only when an adjacent label conveys the same meaning; inspect icon-only controls with TalkBack.
- **P2 — OPEN:** Run contrast checks across both themes, disabled/focused/error states, and actual surfaces; the ratios above cover only a few exact source color pairs.
- **P2 — OPEN:** Test system/app text scaling together at large settings, plus landscape, small-window, offline, loading, empty, and error states on Android.
- **P0 — SAFETY:** No verified risk service or official live event feed has been validated. Missing data must remain explicitly unavailable and must never indicate that a location is safe.

## Regression and changed files

After the three tap-target changes, `flutter analyze --no-pub` passed with no issues and the full suite passed **45/45 tests**. The temporary empty test asset was removed. The user-provided ignored local `.env` now exists and was checked for required variable presence without printing values. This session could not repeat Flutter analysis or attach to the device; Android visual/accessibility validation remains incomplete.

Changed files:

- `lib/features/public/presentation/pages/panduan_siaga_page.dart`, `public_home_page.dart`, and `public_information_page.dart` — replace `shrinkWrap` hit targets with padded targets.
- `test/widget_test.dart` and `test/features/public/semua_panduan_page_test.dart` — assert at least 48 dp effective target height for home and preparedness-guide actions.
- `docs/qa/ACCESSIBILITY-USABILITY-PREFLIGHT.md` — this report.

## Decision

**PASS WITH FINDINGS for source-level preflight; Android Accessibility & Usability Testing is INCOMPLETE.** Continue on the connected POCO by keeping `flutter run` attached, capturing genuine screenshots, and checking TalkBack, focus, contrast, large text, orientation, effective hit areas, and offline/error states. Preserve the P0 safety-data limitations; formal User Testing remains blocked until those safety-data issues are resolved.
