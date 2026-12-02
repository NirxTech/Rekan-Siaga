# Test evidence dan perangkat

Times are Asia/Jakarta except explicit UTC. Current observed evidence in this handoff: 19–20 Nov 2026. Historical reports remain labeled as such.

## Bukti yang dijalankan pada P1.1

| Waktu/scope | Perintah/aksi | Hasil | Arti dan batas |
|---|---|---|---|
| 19 Nov, local | `flutter --version` (Flutter SDK `C:\src\flutter`) | Flutter 3.47.2 stable, Dart 3.13.2 | SDK terdeteksi. CLI pertama kali tampak diam karena sandbox tidak dapat membuka SDK cache lockfile; saat SDK filesystem access diizinkan, perintah berjalan. Ini bukan perubahan project. |
| 19 Nov, local | `flutter doctor -v` | Flutter/Windows/Chrome/network PASS; Android toolchain warning license status unknown; Visual Studio missing; connected devices Windows, Chrome, Edge | POCO tidak tersedia di sesi Codex; Visual Studio tidak diperlukan untuk Android. Jangan menerima lisensi/mengubah SDK tanpa kebutuhan. |
| 19 Nov, local | `flutter analyze --no-pub` | PASS: `No issues found` | Static analysis project pada dependency graph yang sudah ada. `pub get` tidak dijalankan. |
| 19 Nov, local | `flutter test --no-pub test/features/reports test/features/official_data test/core/environment_values_test.dart` | PASS: 19 tests | Region mapping, report submit UI, receipt, tracking, BMKG DTO/validation/freshness, environment handling. Tidak memakai Cloud, tidak membuktikan runtime. |
| 19 Nov, local | `node --test scripts/test-bmkg-runtime.mjs scripts/test-bmkg-edge.mjs` (Web) | PASS 18/18 | Synthetic fixtures/mocked fetch untuk Edge parser, CORS behavior, cache, CAP lifecycle, coordinate/scope/errors. Not live proof. |
| 19 Nov, Development, read-only | `node scripts/check-bmkg-live.mjs --adm4=13.71.09.1007` | `LIVE_ACCEPTANCE_PASS_FOR_REQUESTED_DATASETS`; OPTIONS 204; latest/felt quakes 200 fresh; CAP 200 fresh 10 verified active; forecast 200 fresh 17 rows; requested/returned ADM4 equal | Live API/Edge responses. Tidak membuka React/Flutter UI dan tidak menguji role API. Freshness pada waktu pengambilan; CAP area bukan otomatis Padang. Waktu fetch awal 19 Nov 23:00 WIB. |
| 19 Nov, Development, read-only | PostgREST region rows | Kuranji ADM4 `13.71.09.1007` `village`; parent Kuranji district `13.71.09`; Kota Padang `13.71`; Sumatera Barat `13` | VERIFIED CLOUD untuk row/hierarchy yang dipilih; bukan validasi penuh seluruh 91k wilayah. |
| 19 Nov, local `.venv` | `.\.venv\Scripts\python.exe -m unittest discover -v` | PASS 10/10 | Synthetic images/tests; cv2 5.0.0, NumPy 2.2.6, Python 3.10.11. Bukan kamera nyata/kalibrasi/akurasi lapangan. |

## Checkpoint historis yang berguna, bukan bukti terkini

- Web `npm run lint`, `npm run build`: pernah PASS LOCAL di laporan checkpoint Gate 7/Phase 4A; output build memberi warning chunk utama sekitar 586–619 kB, melebihi target warning 500 kB. Tidak diulang pada audit handoff ini.
- Web suites: `test:mvp` 26/26, `test:report-review` 12/12, `test:location-alerts` 8/8, `test:bmkg` 18/18 tercatat dalam beberapa checkpoint. Location Alerts suite memakai mock/PGlite, bukan bukti Cloud publisher/Flutter parity.
- Phase 4A local mock: 34/34 package, 23/23 auth, beberapa SQL static/private parity PASS tercatat 23 Okt. Bukan real DB/API/JWT cross-role acceptance.
- Flutter earlier broader suite/APK debug build PASS disebut di traceability snapshot; runtime POCO dan current behavior tidak dibuktikan oleh catatan itu. Build success tidak sama dengan install/run.
- Pengguna pernah melaporkan `flutter run` pada POCO menghasilkan install canceled lalu kemudian log `Lost connection to device`; tidak ada screenshot yang membuktikan layar aktif dalam audit terakhir.
- Pengguna sebelumnya melaporkan dua observasi Sentinel TEST ada di Dev dan dashboard menampilkan dua observasi; ini USER-REPORTED dan terbatas pada observasi read.

## Perangkat dan lingkungan

| Sistem | Tersedia | Belum dibuktikan |
|---|---|---|
| Windows 11 25H2 | Host SDK | local dev root path contains spaces; use quoted paths. |
| Flutter/Dart | 3.47.2 / 3.13.2 | Android license acceptance unconfirmed. |
| Android SDK | `C:\Android\sdk`, platform 37, build tools 36 | connected POCO was absent from Codex `flutter doctor`; physical test needs user-run session. |
| Java | Doctor selected Android Studio JBR, OpenJDK 25 | Android project build compatibility in current full environment not retested in this P1.1 audit. |
| Browser | Chrome 157 and Edge 157 available to doctor | No browser route runtime capture was performed here. |
| Python/OpenCV | Existing `rekanvision-poc/.venv` | Physical Android camera, local transfer, controlled calibration, ground truth metrics NOT TESTED. |
| Supabase Development | Read-only BMKG/regions requests succeeded | No current complete RLS/RPC/Auth review or Sentinel case/review E2E. |

## Manual reproducibility (Windows PowerShell)

Terminal 1: `cd "D:\Rekan Siaga\rekansiaga-web"`; `npm.cmd run dev` (default Vite localhost port 5173). Terminal 2: `cd "D:\Rekan Siaga\rekansiaga-mobile-shared"`; check the local `.env` remains ignored, then `flutter devices`, `flutter test --no-pub test/features/reports test/features/official_data test/core/environment_values_test.dart`, `flutter analyze --no-pub`, and only when device appears: `flutter run -d <device-id>`. Never copy/print `.env` values into logs/chat.

To reproduce OpenCV synthetic suite: `cd "D:\Rekan Siaga\rekanvision-poc"`; `\.venv\Scripts\python.exe -m unittest discover -v`. Do not call the live ingest helper unless a separately authorized test requires it.

## Test evidence still required

1. Identical normalized BMKG JSON fixture consumed by both Web schema and Flutter DTO tests.
2. Browser localhost visual/API state for BMKG and reporting; Android POCO for same data/status/error cases.
3. Complete report submit → tracking → authorized Web review → Flutter tracking update, in Development TEST data, with secrets hidden.
4. Auth/JWT/API/RLS positive and negative matrix, own/foreign resources, logout and media/evidence access.
5. Sentinel observation → TEST case → reviewer action → persistent audit → Web and public/mobile permitted read; server-side TEST-to-public denial.
6. Physical camera, calibration protocol, ruler ground truth, MAE/RMSE/valid-read rate; station separate APK and telemetry.
7. UAT/accessibility on real target sizes/text scaling/TalkBack and behavior offline/stale.
