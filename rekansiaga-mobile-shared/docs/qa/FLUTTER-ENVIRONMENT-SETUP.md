# Flutter Local Environment Setup

The Android build error `No file or variants found for asset: .env` occurs because `pubspec.yaml` declares the root `.env` file as a Flutter asset, so that file must exist before Flutter builds. This declaration is intentional: `lib/main.dart` loads `.env` with `flutter_dotenv` before initializing Supabase.

## Required values

Flutter's canonical variable names are these two:

| Name | Purpose |
|---|---|
| `SUPABASE_URL` | Approved non-production Supabase project URL. |
| `SUPABASE_PUBLISHABLE_KEY` | Approved non-production publishable client key. |

`article_repository.dart` also reads `SUPABASE_URL`. The app must not contain a service-role key, secret key, production credentials, or an FCM registration token.

For compatibility with the shared repository's React development file, Flutter also accepts `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` as fallbacks. The unprefixed names take precedence when non-empty. Both forms must refer to the same approved non-production project.

The existing root `.env.example` is for React: it uses `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`, and documents the development project. Do not copy it to Flutter or treat it as configuration for another environment. The Flutter-only template at [`config/flutter.env.example`](../../config/flutter.env.example) contains the canonical variable names and intentionally blank values.

## Configure this checkout on Windows

From PowerShell in `D:\Rekan Siaga\rekansiaga-mobile-shared`:

```powershell
if (-not (Test-Path .\.env)) { Copy-Item .\config\flutter.env.example .\.env }
notepad .\.env
```

The command preserves an existing `.env`; review that file before editing it. Fill both values using the approved non-production configuration delivered through the secure operator process (the current local setup is `rekansiaga-dev`). Do not paste credentials into chat, terminal commands, screenshots, or source control. Do not use production values or guessed values. Save `.env` in the repository root, beside `pubspec.yaml`.

The repository `.gitignore` ignores `.env` and `.env.*`; `.env` is not tracked. You can check the ignore rule without displaying its contents:

```powershell
git check-ignore .env
```

Once the approved staging configuration is present and a POCO device is visible to Flutter, build and start the app with:

```powershell
flutter pub get --enforce-lockfile
flutter devices
flutter run --debug -d <device-id>
```

Replace `<device-id>` with the identifier printed by `flutter devices`. Do not share the `.env` contents or a screenshot/log that includes tokens. Flutter bundles `.env` into the app asset bundle, so these values are recoverable from the APK; only the publishable client key is permitted. Never place a Supabase secret or service-role key in this file.

## Validation status for this fix

A root `.env` is present locally and Git ignores it. It contains the React-prefixed Supabase variables; a local validation checked the endpoint against `rekansiaga-dev` and verified the client key as publishable/anon without printing either value. Flutter now supports those aliases as a fallback. Full Dart analysis passed with no issues. Flutter test/build commands returned no output within 30 seconds while Flutter/Dart/Android processes were active, so they were stopped; no post-change APK build is claimed. The user reports that `flutter run` launched on a POCO, but that session was not independently observed here. ADB device enumeration remains blocked in this shell because it cannot create its `.android` directory. No dependency, backend, design, icon, or logo change was made.
