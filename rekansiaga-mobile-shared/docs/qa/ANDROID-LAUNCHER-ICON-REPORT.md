# Android Launcher Icon Verification

**Status: PASS for source and Android launcher resources.** Reinstall/build and visual confirmation on a POCO launcher remain pending; no device screenshot was captured during this asset review.

## Master identity

- Approved master: `D:\Rekan Siaga\Logo-RekanSiaga\Logo RekanSiaga.png` (7680×5120).
- SHA-256: `9E91C8F01318FC1A03AB30804EB745F3E6D1CF0A896644D3E6E49B307B9B6A5A`.
- `assets/images/Logo.png` matches the master byte-for-byte. It remains unchanged.
- The master contains only the teal-and-gold swirl with the mountain symbol; it has no RekanSiaga wordmark or tagline. Launcher derivatives were made from this master by cropping transparent margins and uniformly scaling the original pixels. No symbol redraw or color/style alteration was made.

## Android launcher wiring

- `AndroidManifest.xml` points to `@mipmap/ic_launcher`.
- Android 8+ adaptive icon `mipmap-anydpi-v26/ic_launcher.xml` points to `@drawable/ic_launcher_foreground` over `@color/ic_launcher_background`.
- `pubspec.yaml` now directs Android legacy icons to `assets/images/android_launcher_icon.png` and adaptive foreground to `assets/images/android_launcher_foreground.png`, with zero additional XML inset. Its Web icon source remains `assets/images/Logo.png`; website assets were not regenerated or changed for this task.
- The legacy icon tile and adaptive background use the approved light surface `#F7FAFA`, which keeps the teal mark distinct.

## Derived and density assets

Square 1024×1024 source assets:

- `assets/images/android_launcher_icon.png` — legacy icon tile with the centered master symbol and light background.
- `assets/images/android_launcher_foreground.png` — transparent adaptive foreground with the symbol scaled uniformly inside the Android safe area.

Generated Android resources:

- `mipmap-mdpi/ic_launcher.png` — 48×48.
- `mipmap-hdpi/ic_launcher.png` — 72×72.
- `mipmap-xhdpi/ic_launcher.png` — 96×96.
- `mipmap-xxhdpi/ic_launcher.png` — 144×144.
- `mipmap-xxxhdpi/ic_launcher.png` — 192×192.
- `drawable-mdpi/ic_launcher_foreground.png` — 108×108.
- `drawable-hdpi/ic_launcher_foreground.png` — 162×162.
- `drawable-xhdpi/ic_launcher_foreground.png` — 216×216.
- `drawable-xxhdpi/ic_launcher_foreground.png` — 324×324.
- `drawable-xxxhdpi/ic_launcher_foreground.png` — 432×432.

All five adaptive foregrounds were checked against the 66% safe-circle boundary: zero pixels with alpha above 32 fall outside it. Mipmap tiles are square, have opaque `#F7FAFA` corners, and preserve the original mark proportions. The high-resolution launcher preview shows the teal/gold symbol without text. No old orange siren or Flutter default launcher is referenced by the manifest or adaptive resource.

## Files changed

- `pubspec.yaml` — Android launcher source paths, light adaptive background, and zero extra inset; Web source path is unchanged.
- `android/app/src/main/res/values/colors.xml` and `mipmap-anydpi-v26/ic_launcher.xml` — adaptive background color and foreground resource reference.
- `assets/images/android_launcher_icon.png` and `assets/images/android_launcher_foreground.png` — master-derived padded sources.
- All five `mipmap-*/ic_launcher.png` and five `drawable-*/ic_launcher_foreground.png` resources listed above.

No application screens, website/dashboard logo assets, API, Supabase configuration, database, authentication, dependency, or business logic was changed. `git diff --check` passed. A fresh Android build and POCO home-screen inspection are still needed to verify the installed launcher cache and device-specific rendering.
