# Android Runtime Validation & Device QA

**Updated:** 11 November 2026  
**Overall status: PASS WITH FINDINGS for initial launch; full device QA remains incomplete.** The user reports that the POCO M5 is connected and `flutter run` succeeded. The terminal capture shows runtime logs for `MainActivity`, followed by `Lost connection to device`. In this session, the ignored local `.env` was checked without printing values: both Vite-prefixed Supabase variables are nonempty, and the URL host matches `rekansiaga-dev`. These checks support launch readiness, but do not verify visible screens, a sustained debug session, backend responses, accessibility, or launcher rendering. No screenshot of the app UI was provided.

## 1. Scope and baseline

This check is limited to Android runtime validation. No source, React, backend, database, API, Supabase, authentication, RBAC, RLS, dependency, or brand files were changed. No emulator or large dependency was installed, no license was accepted, no commit or deployment was made, and the previous APK was not distributed.

The accepted Flutter baseline remains: analyzer clean, 45/45 tests passed, locked dependency resolution passed, and a debug APK compiled. Details are in [FLUTTER-QA-REMEDIATION-REPORT.md](./FLUTTER-QA-REMEDIATION-REPORT.md). That APK was built with a temporary zero-byte `.env`; its bundled `.env` is empty, so it is not evidence of startup and must not be installed or distributed as a usable app.

## 2. Development configuration audit

Source inspection shows Flutter loads `.env` in `lib/main.dart` and requires exactly:

| Variable name | Required use | Available in this checkout |
|---|---|---|
| `SUPABASE_URL` / `VITE_SUPABASE_URL` | Supabase project URL | `VITE_SUPABASE_URL` is set; host matches `rekansiaga-dev` |
| `SUPABASE_PUBLISHABLE_KEY` / `VITE_SUPABASE_PUBLISHABLE_KEY` | Supabase publishable client key | `VITE_SUPABASE_PUBLISHABLE_KEY` is set; value not displayed |

No key values were printed or copied. The project host was checked locally and matches `rekansiaga-dev`; the app supports these existing Vite-prefixed aliases. This verifies local configuration shape and project identity only, not backend connectivity or returned data. The Flutter client must use a publishable client key; a service-role or private key must never be embedded in the APK. `.env` is ignored by Git.

Do not place staging or production values in chat or commit them. Configure the ignored local `.env` through the project's approved secure process, verify only that both required keys are present and nonempty, and confirm that the project is the approved non-production environment before running the app. Do not reuse production credentials for this QA.

## 3. Android toolchain and device status

| Check | Result |
|---|---|
| `flutter doctor -v` | Flutter 3.47.2, Dart 3.13.2; Android SDK 36.0.0 at `C:\Android\sdk`; NDK 28.2.13676358 is available. Android license status is **unknown**. Visual Studio is absent, which is unrelated to Android builds. |
| User-provided `flutter run` capture | Runtime logs include `com.example.rekansiaga.MainActivity`; ends with `Lost connection to device`. User confirms the POCO M5 was connected and the app launched. |
| Current local `adb devices -l` attempt | Could not enumerate: SDK `adb.exe` failed to create `\.android` (`Permission denied`) in this tool session. |
| `flutter emulators` | No emulators available (from the preceding validation). |
| Device authorization | No Android USB authorization was present. |
| SDK licenses | Not accepted or changed during this task. |

**Device QA: PARTIALLY VERIFIED.** User reports a successful POCO M5 launch. Screen-by-screen inspection and an app screenshot remain outstanding. Device enumeration from this tool session is blocked by the `\.android` permission error. No emulator was installed or configured.

On 11 November, `flutter --version`, `flutter devices`, `adb devices -l`, and `flutter analyze --no-pub` were retried from this tool session. Flutter commands emitted no output within the 30-second window and were stopped; ADB could not create `\.android` (`Permission denied`). This tool session therefore could not independently attach to the POCO. No SDK license state was changed. The user-provided launch evidence remains the only runtime evidence so far.

### Connect an Android phone over USB on Windows

1. On the phone, open **Settings → About phone** and tap **Build number** seven times to enable Developer options. Menu wording may vary by manufacturer.
2. In **Developer options**, enable **USB debugging**. Connect a data-capable USB cable, select file transfer if prompted, and approve the phone's RSA debugging prompt for this computer.
3. In PowerShell, from `D:\Rekan Siaga\rekansiaga-mobile-shared`, check detection:

   ```powershell
   & 'C:\Android\sdk\platform-tools\adb.exe' devices -l
   flutter devices
   ```

   If `adb` shows `unauthorized`, unlock the phone and approve the prompt. If no device appears, try another data cable/USB port and install the phone manufacturer's Windows USB driver only if Windows requires it.
4. After an approved staging `.env` is configured locally and the device appears as `device`, run `flutter run --debug`. Do not run report-submission tests against production or send fabricated reports to an operational system.

## 4. Runtime smoke-test results

The user reports that the development configuration and POCO device are now available. Startup is user-reported with limited supporting Android runtime logs; remaining UI and service behavior rows are **NOT TESTED** until observed on-device. Static source/test evidence does not count as device behavior.

| Smoke-test area | Status | Evidence or blocker |
|---|---|---|
| Startup, splash, and Supabase initialization | PARTIALLY VERIFIED | User reports successful launch; MainActivity runtime logs are visible. Supabase initialization and backend responses were not confirmed. |
| RekanSiaga logo and visual identity | NOT TESTED on device | Source asset baseline/hash is recorded in the remediation report; no runtime rendering inspected. |
| Public home and screen navigation | NOT TESTED | No Android target. |
| Disaster categories and custom SVG rendering | NOT TESTED | React/Flutter SVG byte parity was verified in the previous QA baseline; Android rendering was not observed. |
| Map, markers, and legend | NOT TESTED | No runtime map session. Source communicates that verified risk/incident data is unavailable; no live official source was available to validate. |
| Preparedness guides | NOT TESTED | No Android target. |
| Report form and submission to staging | NOT TESTED | No report was submitted; user reports the app is configured for development, but backend/project identity and write permissions were not independently verified. |
| Notifications and information status | NOT TESTED | No Android target or live official source to inspect. |
| Light and dark mode | NOT TESTED | No device rendering. |
| App/platform text scaling | NOT TESTED on device | Regression coverage exists in the preceding 45-test baseline; actual Android scaling was not inspected. |
| Loading, empty, error, and offline states | NOT TESTED on device | Source/widgets have existing state coverage, but no device/network walkthrough was run. |
| Connectivity failure behavior | NOT TESTED | No runtime network-failure simulation. |
| Orientation and window-size changes | NOT TESTED | No Android target. |
| Screenshot capture | NOT AVAILABLE | No app was running on an Android device or emulator. |

Backend staging verification is **BLOCKED**. No endpoint was contacted, no authentication/session was created, no live article/incident/risk data was examined, and no write operation was made.

## 5. Safety-information validation

Static source scan found no `Aman 68%`, `Risiko rendah`, or `zona aman` text in Flutter `lib/`. Existing UI copy says verified risk assessment and monitoring data are unavailable. Report-submission copy explicitly says a saved report remains unverified and does not mean the incident was confirmed or help was sent. Existing widget tests assert unavailable-risk/monitoring copy and distinguish SOS relay limitations. No new risk score or algorithm was created.

**Static safety copy: PASS WITH FINDINGS. Runtime safety behavior: NOT TESTED.** No official live incident feed or verified location-risk service was available to compare sources, timestamps, or failure modes. This result does not establish current safety at any location. The missing data and open P0 limitations continue to block public use and safety-related User Testing.

## 6. Accessibility and visual QA

| Check | Status | Notes |
|---|---|---|
| Text legibility, layout, and touch targets | NOT TESTED on device | No screenshot or physical display inspection. Prior source fixes and widget tests remain the regression baseline. |
| Contrast and light/dark rendering | NOT TESTED on device | No Android rendering inspected. |
| High contrast mode | Not offered | The misleading high-contrast toggle was removed; dark mode is not represented as high contrast. |
| Text magnification | NOT TESTED on device | Source composes app text scaling with platform `TextScaler`; runtime behavior remains unverified. |
| TalkBack labels, focus order, and navigation | NOT TESTED | No Android device. |
| Orientation/window resizing | NOT TESTED | No Android device. |
| Original device screenshots | None | No screenshots were fabricated or generated. |

## 7. Regression checks and changed files

No source change was required or made during this runtime validation, so the previously passing analyzer and 45-test suite were not rerun. No source regression was introduced by this task. `flutter doctor -v`, `flutter devices`, and `adb devices -l` were run; configuration and safety checks above were read-only.

Changed file:

- `docs/qa/ANDROID-RUNTIME-DEVICE-QA.md` — this report.

No `.env` file was created. No source file, dependency lockfile, SDK package, or license state was changed in this task.

## 8. Open findings and decision

- **P0 — OPEN:** User reports `rekansiaga-dev` configuration, but Supabase endpoint identity, backend response, freshness, and authorized live incident/risk data remain unverified.
- **P0 — OPEN:** No official live event feed or verified risk assessment was available for runtime/source/timestamp validation. Missing data must not be described as safe.
- **P1 — OPEN:** This tool session cannot enumerate the connected POCO M5; UI smoke tests, offline behavior, screenshots, and runtime accessibility are not tested.
- **P1 — OPEN:** Android SDK license status is unknown. No license acceptance was performed.
- **P2 — OPEN:** TalkBack, actual font scaling, contrast, orientation, and touch behavior await a device run.
- **P2 — OPEN:** Public map tile service and live marker/legend behavior await approved data and network validation.

**Overall decision: PASS WITH FINDINGS for initial launch evidence; formal User Testing remains BLOCKED.** Continue Android device QA by keeping the app session connected, inspecting the POCO screens, capturing genuine screenshots, and executing the smoke/accessibility checks above with approved development data. Backend behavior and safety-data source/timestamp semantics need separate verification. The P0 absence of a verified live incident/risk source still blocks safety-related User Testing and public use. No deployment was performed.
