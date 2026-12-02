# RekanSiaga motion system

Shared interaction standard for React Web and canonical Flutter on Chrome and Android. Motion explains a state or navigation change; it must not change official values, authority, or delay critical information.

## Shared timing

| Use | Duration |
| --- | ---: |
| Micro-interaction | 120–200 ms (default 160 ms) |
| Card/panel | 180–300 ms (default 240 ms) |
| Page transition | 250–400 ms (default 320 ms) |

Use the shared ease-out curve. Prefer opacity and transform. Do not animate rows in large or polling lists, replay on unchanged polling data, or delay a critical warning. Loading and failure content must remain visible and actionable.

The current shared curve is `cubic-bezier(0.2, 0.7, 0.2, 1)`: React Motion uses `[0.2, 0.7, 0.2, 1]`, and Flutter uses `Cubic(0.2, 0.7, 0.2, 1)`.

## React Web

`motion@14.14.0` is a direct dependency (`^14.14.0`) in `rekansiaga-web/package.json` and is recorded with registry URL and integrity in `package-lock.json`. `App.tsx` configures `MotionConfig` and `LazyMotion` with `domAnimation`; reusable elements import `m` from `motion/react-m` and primitives from `motion/react` to avoid loading unused drag/layout features.

`src/components/motion/MotionComponents.tsx` provides `MotionPage`, `MotionReveal`, `MotionState`, accessible inert `MotionCollapse`, bounded `MotionList`/`MotionListItem`, and modal-content primitives. Current use covers public route transitions, shared content states, Monitoring and official data panels, watched areas (at most five), Notification Center launcher, daily-summary disclosure, and dialog content. Critical alert visibility is immediate.

CSS remains for reduced-motion overrides, the native dialog open/close lifecycle, and immediate button press feedback. Do not animate the same element/property with both CSS and Motion. Reduced motion follows both OS preference and the site accessibility toggle. Keep routes/cards usable when transitions are disabled.

Do not add GSAP to simple transitions. Add `gsap` and `@gsap/react` only for a measured complex timeline or interactive visualization, with lifecycle cleanup. Use Lenis only on a suitable public page with a demonstrated need; never enable it globally or on operator surfaces, forms, tables, maps, modals, or nested scrollers.

## Flutter

Use native helpers in `rekansiaga-mobile-shared/lib/core/motion/motion_tokens.dart` and Flutter implicit/explicit animation widgets. `MotionReveal` is a one-time low-distance transition, `MotionSwitcher` fades keyed small-state changes, and `MotionExpansion` animates explicit disclosure. They honor `MediaQuery.disableAnimations`. Use the same timing tokens on Chrome and Android, retain Material navigation/back behavior, and avoid JavaScript animation libraries. Do not add `flutter_animate` unless native Flutter cannot meet a concrete need.

## Application order and future features

Apply incrementally to public landing/navigation, monitoring and region selectors, forecasts, notification center, summaries/details, and user forms. Admin/operator surfaces receive minimal functional motion only. RekanVision, Sentinel, Command Center, RekanPlan, RekanSafePoint, and other roadmap modules should reuse these tokens/helpers without changing backend contracts. Check keyboard/screen-reader access, reduced motion, scrolling, and Android back behavior for new interactions.

## Checkpoint — 24 November 2026

- Motion installation and lockfile integrity verified; targeted React Motion test passes.
- React targeted tests, lint, and build outcomes are recorded in `rekansiaga-web/docs/development-status.md`.
- Flutter uses native transitions at aligned durations. Test/analyze/build/runtime are separate gates; no Android or Chrome runtime parity is inferred from source or a Web build.
- GSAP and Lenis remain unused because this scope has no measured need for either.

## Motion Phase 3 runtime checkpoint — 24 November 2026

- Chrome DevTools runtime used the local React app at a 390×844 CSS viewport. Beranda loaded with its route motion settled (`opacity: 1`, no remaining transform). Clicking the Pemantauan link showed both outgoing/incoming route elements during the transition; after completion the route settled at `opacity: 1` with no transform. The sampled document width was 390 px, with no horizontal overflow. One layout-shift entry was `0.000079`; this is small but means the run does not prove zero layout shift.
- Pemantauan rendered the official-data/forecast and watched-area surfaces, plus a content-state wrapper, with no uncaught runtime exceptions. No direct CAP alert was active in this snapshot, so alert timing was not exercised. The region directory stayed loading/disabled with no options; no favorite could be added. Therefore the conditional RekanPantau Notification Center and Daily Summary were not mounted, and those panels/data states were **NOT VERIFIED in runtime**.
- The accessibility dialog opened and closed. Its Motion content settled at opacity 1 without transform. Turning on the site's “Kurangi gerakan” setting resulted in the next route settling immediately at opacity 1/no transform. A live OS reduced-motion emulation removed positional movement, but cold-start OS preference behavior was not conclusively measured in this run.
- A source comparison found that Flutter used `Curves.easeOutCubic` while React used `cubic-bezier(0.2, 0.7, 0.2, 1)`. Flutter now uses the exact React curve, and the test asserts shared 160/240/320 ms durations and Bezier control points.
- Flutter `MotionTokens` widget tests: **4/4 PASS**, including the new token-parity assertion. Analyzer on the motion helper/test: **No issues found**. Analyzer over the motion helper, its test, and five motion consumer files found one unrelated warning: unused `issuedAt` at `pemantauan_page.dart:1166`; command exit was nonzero for this warning. No motion diagnostic was reported.
- Flutter SDK diagnosis: the normal sandbox run failed because Flutter could not open `C:\src\flutter\bin\cache\lockfile`. The lock was not held exclusively and Windows ACL allowed the account, while the Codex write boundary did not include the SDK directory. With scoped permission to use the installed SDK cache, Flutter 3.47.2 / Dart 3.13.2 reported normally; no other process was terminated.
- Android debug APK was rebuilt after the easing correction and **PASS** in 77.1 s: `rekansiaga-mobile-shared/build/app/outputs/flutter-apk/app-debug.apk`, 268,231,592 bytes, SHA-256 `8F805E3E44449B40EADA887FBF3A34EEB4305ED551C2F372013998D64BE8CFAC`. Android runtime is **NOT VERIFIED**: SDK `adb.exe` exists, but `adb devices -l` could not initialize its `.android` directory (`Cannot mkdir '\.android': Permission denied`), so no device list was obtained.

Phase 3 conclusion: React route, small-screen overflow, dialog, and site reduced-motion smoke checks passed. Flutter motion unit/widget validation and APK build passed. Runtime for a live watched area, Notification Center/Daily Summary, active warning, cold-start OS reduced motion, and Android device remains **NOT VERIFIED**. Do not mark cross-platform motion runtime parity or final demo acceptance complete from this checkpoint.
