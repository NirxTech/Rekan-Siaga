# Flutter QA Remediation & Revalidation

**Date:** 10 November 2026

**Decision: BLOCKED (with source/build checks passing).** Flutter analysis is clean, all 45 tests pass, dependency resolution succeeds with the committed lockfile unchanged, and a debug APK compiles. Android runtime, accessibility, and startup with approved backend configuration remain unverified: no Android device/emulator is available, the Android license status is unknown, this checkout has no real `.env`, and P0 safety-data limitations remain open. The generated APK used a temporary empty `.env` and must not be treated as a runnable or distributable app. This is not approval for user testing, production, or deployment.

## 1. Scope and preserved baseline

Work was performed in the canonical repository `rekansiaga-mobile-shared`. The existing React implementation, approved brand decisions, API operations, database, Supabase configuration, authentication, RBAC, and RLS were not changed. No dependencies were added or upgraded, no commit was made, and nothing was deployed.

The prior accepted public UI and safety-copy baseline remains. Ten approved SVGs remain byte-identical to React. No static risk score or replacement risk algorithm was introduced. This remediation only addresses identified QA failures, accessibility behavior, test isolation, and logo asset size.

## 2. Environment and Android build blocker

`flutter doctor -v` reports Flutter 3.47.2 stable, Dart 3.13.2, Android SDK 36.0.0 at `C:\Android\sdk`, Java 25.0.2, Gradle 9.3.1, platform `android-37.0`, and build tools 36.0. The required NDK `28.2.13676358` was already present in this no-space SDK copy. With the user's approval, the local, git-ignored `android/local.properties` now points to `C:\Android\sdk`; the original SDK at `C:\Users\HP ProBook\AppData\Local\Android\sdk` was left intact. No NDK install or SDK migration was needed. Flutter doctor no longer reports the path-with-spaces warning. It does report **Android license status unknown**; no licenses were accepted during this work. Visual Studio is absent, which only affects Windows desktop builds.

The earlier failed APK attempt used the other SDK path, where the required NDK was absent. Its error named `Package ndk not found` and `Package 28.2.13676358 not found`; the space-containing path was also warned about, but the evidence did not show that spaces alone caused the failure. The deprecated SDK Manager wrapper attempted to bootstrap a replacement Android CLI; Windows Application Control blocked the extracted `zip.dll`, so I did not use that route or modify SDK packages.

With the existing NDK and no-space SDK configured, `flutter build apk --debug --no-pub` **passed** in 641.2 seconds. It produced `build/app/outputs/flutter-apk/app-debug.apk` (185,028,873 bytes). This is a debug APK containing `arm64-v8a`, `armeabi-v7a`, and `x86_64` native libraries; those three ABI groups account for about 121.7 MB compressed, with bundled assets about 45.8 MB compressed. Java reported obsolete source/target 8 options and the geolocator Android plugin uses a deprecated API. The build also ran with a temporary zero-byte `.env`, which was removed afterward. The APK therefore contains no approved Supabase configuration and was not installed or launched; do not distribute or treat it as a runtime-validated build.

`flutter emulators` reports no available emulators. `flutter devices` lists Windows, Chrome, and Edge only. No Android screenshot or on-device smoke test was possible. Flutter doctor also marks Android license status unknown; resolving that requires reviewing and accepting the applicable SDK terms on the development machine.

## 3. Dependency and `.env` review

`flutter pub get` completed successfully. It reported 34 newer package versions outside the existing constraints; no upgrade was applied. `pubspec.lock` has no diff. `pubspec.yaml` changed only to enumerate image assets explicitly, excluding the 22.96 MB logo master from the Flutter runtime asset bundle.

`.env` is required local runtime configuration, not a stale declaration: `main.dart` calls `dotenv.load('.env')`, requires `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, and the article repository also reads `SUPABASE_URL`. The file is ignored by Git and absent in this checkout. No fake values, credentials, or replacement keys were created. For analyzer, tests, and the debug build, a zero-byte `.env` was created temporarily so Flutter's declared-asset check could run, then removed in `finally`; tests do not call `main()` or validate Supabase startup. The generated APK therefore has an empty `.env` asset. App startup and real backend access are **NOT TESTED**. Provide approved development configuration locally before runtime validation. Do not place a service-role key in the asset or APK.

## 4. Analyzer, tests, and build

| Check | Result | Evidence |
|---|---|---|
| `flutter pub get` | PASS | `Got dependencies!`; no package upgrade; lockfile unchanged. |
| `flutter analyze --no-pub` | PASS | `No issues found!` on final remediation source. |
| `flutter test --no-pub` | PASS | Full suite: **45/45 passed**, including the seven baseline failures and two new accessibility regression checks. |
| `flutter build apk --debug --no-pub` | PASS (compile only) | Built in 641.2 seconds using existing NDK `28.2.13676358`; APK is 185,028,873 bytes. Built with temporary empty `.env`; not installed or launched. |
| `git diff --check` | PASS | No whitespace errors. Git emitted only line-ending notices for generated launcher XML/color files. |

### Seven baseline test failures

| Test | Original failure / cause | Remediation | Revalidation |
|---|---|---|---|
| `shows report details and updates status through use case` (`report_detail_page_test.dart`) | Expected `Dikirim`; current UI intentionally maps submitted reports to `Belum Terverifikasi`. | Updated the assertion to the truthful unverified label. | PASS |
| `validates required fields and submits report` (`submit_report_page_test.dart`) | Test page reached `Supabase.instance.client` during region loading, and test typed into a dropdown as if it were a text field. | Added `AdministrativeRegionSource` provider injection; test supplies region fixtures and selects dropdown items. Form validation assertions follow current field validation. | PASS |
| `shows loading and error for failed submissions` (`submit_report_page_test.dart`) | Same uninitialized Supabase singleton; fixture used text entry for a dropdown and too-short description. | Uses injected region fixtures, selects the disaster type, and supplies a valid-length description before exercising the pending/error state. | PASS |
| `SOS header opens the emergency page and back returns home` (`widget_test.dart`) | Test expected shortened labels `Ambulans` and `Polisi`; UI labels are `Ambulans / Medis` and `Kepolisian`. | Updated expected visible labels and used the existing `Kembali` tooltip. | PASS |
| `public navigation shows all five tabs` (`widget_test.dart`) | Expected fabricated `5 daerah`/`3 daerah` monitoring counts and a hard-coded Padang hazard zone/marker removed by the safety baseline. It also expected donation interactions that no longer matched the current form. | Assertions now require unavailable-data copy and absence of static hazard overlays; donation test follows the current payment picker and `Lanjutkan` action. | PASS |
| `monitoring map action opens the map tab` (`widget_test.dart`) | The map button lacked the expected key, and its callback selected the covered tab without popping the monitoring route. | Added a stable key and 52 dp button; callback now closes monitoring and selects the map tab. | PASS |
| `public submit-report route can be opened without staff login` (`widget_test.dart`) | Form's region load depended directly on an initialized Supabase singleton. | Test overrides the region source with an empty public fixture; production repository/query behavior is unchanged. | PASS |

Flutter's test binding emits an advisory for the OpenStreetMap public tile endpoint; tests make no real HTTP request. The map control panel now uses a Material surface so list-tile switch ink/splash diagnostics are not raised.

## 5. UI and accessibility status

- The false **Kontras Tinggi** control was removed. It previously switched to an ordinary dark theme, which is not high contrast. System light/dark theme selection remains. No dedicated high-contrast palette is currently supported or claimed.
- The text-size preference now composes with the platform `TextScaler` instead of replacing Android's system text magnification. A regression test checks the combined scale, and a widget test verifies that the unsupported high-contrast option is absent.
- The accessibility icon control now has a descriptive tooltip and a 48×48 dp target. The monitoring back and map actions have 48/52 dp minimum targets.
- Analyzer and widget tests pass, but actual font magnification, light/dark rendering, contrast, focus order, TalkBack labels/navigation, and touch targets across all screens are **NOT TESTED on Android**. Smaller page-level controls and legacy hard-coded colors remain P2 review items.
- No Android screenshot was produced. No emulator or device runtime was available.

## 6. Logo and icon consistency

The master logo at `assets/images/Logo.png` remains 7680×5120 RGBA, 22,960,624 bytes, with SHA-256 `9E91C8F01318FC1A03AB30804EB745F3E6D1CF0A896644D3E6E49B307B9B6A5A`. Its hash matches the separate RekanSiaga master asset. It was not altered during this remediation.

The UI now uses a derived `assets/images/logo-mobile.png`, resized with Lanczos sampling to 1024×683 RGBA. It is 188,431 bytes, a 99.18% file-size reduction. The artwork and aspect ratio were visually checked; no logo redesign or redraw was made. The master SHA-256 remains `9E91C8F01318FC1A03AB30804EB745F3E6D1CF0A896644D3E6E49B307B9B6A5A`. The built APK contains `logo-mobile.png` and does not contain the 22.96 MB master. Generated Android launcher mipmaps total 75,624 bytes. The universal debug APK is 185,028,873 bytes; its size is dominated by three ABI sets of native libraries and the bundled assets, so it is not a production-size measurement.

All ten approved React/Flutter icon assets were rechecked by SHA-256 and match byte-for-byte: six `rs-*` hazard symbols and Lucide `Building2`, `Flame`, `Tornado`, and `TriangleAlert`. Their approved license/source notices remain under `assets/icons/licenses/`. No dependency or icon-library change was made.

## 7. Safety-information P0 review

Source search found no `Aman 68%`, `Risiko rendah`, `zona aman`, or replacement static score in Flutter `lib/`. The accepted safety copy still explains that verified location-risk analysis and official public incident data are unavailable; missing data is not described as safe. A received report remains explicitly unverified and does not indicate that help was dispatched. No risk algorithm or new risk number was introduced.

**P0 remains open:** there is no verified live risk assessment or official event feed, so the app cannot determine whether a location is safe. A real `.env` is also absent, so configured backend startup has not been verified. These findings block public use even after an APK can be built.

## 8. Changed files in this remediation

- `lib/features/reports/data/region_repository.dart`, `lib/features/reports/presentation/providers/submit_report_provider.dart`, and `lib/features/reports/presentation/pages/submit_report_page.dart`: injectable region source with the same `regions` table semantics; deterministic test fixture support.
- `lib/features/public/presentation/pages/public_main_page.dart`, `pemantauan_page.dart`, and `peta_bencana_page.dart`: map navigation fix, accessible action targets, and Material surface for map-layer controls.
- `lib/features/public/presentation/pages/public_home_page.dart`, `lib/main.dart`, and `lib/core/accessibility/accessibility_settings.dart`: remove unsupported high-contrast option, label the accessibility control, and preserve platform text scaling.
- `lib/features/auth/presentation/pages/login_page.dart`, `public_home_page.dart`, `public_information_page.dart`, and `public_map_page.dart`: use the mobile logo derivative.
- `pubspec.yaml` and `assets/images/logo-mobile.png`: explicitly bundle the optimized UI asset while retaining the original master.
- `test/features/admin_review/report_detail_page_test.dart`, `test/features/reports/submit_report_page_test.dart`, `test/widget_test.dart`, and `test/core/accessibility_settings_test.dart`: current behavior fixtures and accessibility regression checks.
- `docs/qa/FLUTTER-QA-REMEDIATION-REPORT.md`: this report.

Previously accepted icon and safety-baseline files remain in the working tree. No React files, API/backend files, database/schema, authentication, RBAC, or RLS were edited in this remediation.

## 9. Remaining findings

- **P0 — OPEN:** No verified location-risk result or official live event feed; no location may be inferred safe from missing data. Public release and safety-related user testing remain blocked.
- **P0 — OPEN:** No approved local `.env`; Supabase startup and the real data path remain untested. The APK was built with an empty temporary config and must not be installed or distributed.
- **P1 — OPEN:** No Android device or emulator is available, so runtime smoke testing, screenshots, TalkBack, actual text scaling, and device contrast checks are **NOT TESTED**.
- **P1 — OPEN:** `flutter doctor` reports Android license status unknown. No license was accepted; SDK terms need review before relying on this machine for Android development.
- **P1 — OPEN:** Dedicated high-contrast mode is unsupported and its misleading toggle is removed. A real high-contrast palette requires separate design and contrast validation before it is offered.
- **P2 — OPEN:** Some page controls remain below 48 dp and legacy colors are not fully aligned with React tokens.
- **P2 — OPEN:** Inter is loaded through `GoogleFonts`; local/offline font availability has not been verified.
- **P2 — OPEN:** Public OpenStreetMap tile-service suitability for intended release traffic has not been evaluated; tests emitted the provider's advisory.
- **P2 — OPEN:** There is no hazard marker or legend to compare while verified incident data is unavailable; the Flutter map correctly displays no fabricated event markers.
- **P2 — OPEN:** The universal debug APK is large (185,028,873 bytes) because it packages three Android ABIs and large app assets; production packaging/asset optimization has not been evaluated.

## 10. Recommendation and reproduction

**Do not advance to User Testing or claim Flutter QA complete.** The NDK/path blocker is resolved and the debug APK compiles, but first obtain approved local development configuration, connect an Android device/emulator, run a real device smoke test, and resolve or formally scope the P0 safety-data limitations. These validation steps remain outstanding; no next phase was started.

With approved development configuration and an Android device/emulator available, reproduce from PowerShell in `D:\Rekan Siaga\rekansiaga-mobile-shared`:

```powershell
flutter doctor -v
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
flutter devices
```

The current local SDK path is `C:\Android\sdk` and contains NDK `28.2.13676358`; `android/local.properties` points there on this machine. Review/accept the Android SDK licenses as required by the operator. Create `.env` locally from approved development configuration; never commit it or put a service-role key in it. Then install/run on Android and inspect light/dark modes, platform and app text scaling, contrast, focus/TalkBack, location permissions, empty/error/offline states, map actions, and report-status wording. Capture screenshots only from that real device run.

**Final status: BLOCKED.** `flutter pub get --enforce-lockfile` passed with no lockfile diff; `flutter analyze --no-pub` passed with no issues; all 45 tests passed; `flutter build apk --debug --no-pub` passed and produced a local debug APK. Runtime/backend startup and Android accessibility remain **NOT TESTED** because there is no device/emulator or real `.env`; P0 safety-data limitations and Android license status remain open. No next project phase was started.
