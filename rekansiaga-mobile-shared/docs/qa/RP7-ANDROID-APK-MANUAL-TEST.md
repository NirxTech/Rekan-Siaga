# RP-7 Android APK manual test

This is an owner-operated runtime check for the locally built Development debug APK. It is not a release build and is not intended for public distribution.

## APK artifact

- File: `build/app/outputs/flutter-apk/app-debug.apk`
- Size: 268,217,758 bytes
- SHA-256: `9C3786DE22FE656CC69B5DC0E6E8B01FD2CD9D6C55C198747D0B0C65B47D8A27`
- Build validation passed; Android installation/runtime has not yet been verified.

## Install

Connect an Android phone with USB debugging enabled, then from PowerShell in `rekansiaga-mobile-shared` run:

```powershell
& 'C:\Android\sdk\platform-tools\adb.exe' devices -l
& 'C:\Android\sdk\platform-tools\adb.exe' install -r .\build\app\outputs\flutter-apk\app-debug.apk
```

Or copy `app-debug.apk` to the phone and open it with the Android package installer. If Android asks, permit installs from the file manager used for this one-time local test. Do not share this Development APK publicly.

## Test flow

1. Launch RekanSiaga and confirm the app reaches Beranda without a crash. Confirm the Development environment label.
2. Open Pemantauan and add `Kabupaten Agam` with the label `Rumah Orang Tua`.
3. Confirm Agam appears with its canonical code and remains after closing and reopening the app.
4. Open its details. If the reader says `ADM4_REQUIRED`, confirm the app explains the coverage limit and does not show an invented forecast.
5. Review the CAP source, scope, status, and timestamps. A Sumatera Barat CAP is regional context; it is not a local Agam or Padang alert unless the reader marks a direct match.
6. Open Notification Center and Daily Summary. Check source attribution, freshness, WIB time, detail actions, and read/dismiss/reopen behavior. Empty feeds must not be described as proof of safety.
7. Open another area such as Padang, then return to Agam. Confirm the facts remain associated with the right area.
8. Try location permission once if desired. Check both grant and deny/manual-selection behavior; coordinates should not be displayed or persisted as a guessed region.
9. With connectivity unavailable, confirm the app reports unavailable/stale data and offers retry. Restore connectivity and retry.
10. Use Android Back to close detail/notification overlays and return through normal app navigation. Confirm no crash or blocked screen.

Use current backend data as received. If a feed currently has no CAP, event, or earthquake, record it as empty; do not substitute a fixture as a live event. TEST_ONLY cases belong only in automated tests. Record Android model/version, install result, and pass/fail for each step. Do not send screenshots or logs containing account credentials, private reports, or personal information.
