# P3 RekanVision local PoC — checkpoint, 30 November 2026

## Final P3 paired-photo checkpoint

See [final paired-photo check and P4 Sentinel handoff](P3-FINAL-PAIRED-CHECK-HANDOFF.md). The new empty/water pair is not geometrically transferable: reference calibration returns INVALID_CALIBRATION; same-frame water diagnosis returns UNREADABLE. No verified centimeter result or MAE/RMSE. P3 local TEST quality-gate demo is ready, calibrated-height demo is not.

## P3-R5 checkpoint

See [P3-R5 quality gate and calibration diagnosis](P3-R5-QUALITY-GATE-CALIBRATION-DIAGNOSIS.md). The owner visually confirmed the overlaid lines. The local TEST quality counts remain 0 VALID, 3 LOW_CONFIDENCE, 3 UNREADABLE after a diagnostic reason fix; centimeter accuracy remains unverified.

## P3-R4 checkpoint

See [P3-R4 owner smartphone photo evaluation](P3-R4-CONTROLLED-PHOTO-EVALUATION.md). Six real owner photos are now present, but no verified physical ground truth or independent calibration frame was supplied. The local evaluation has 0 VALID, 3 LOW_CONFIDENCE, 3 UNREADABLE; MAE/RMSE remain N/A. The P3-R3 and earlier sections below are historical checkpoints.

## P3-R3 checkpoint

See [P3-R3 research and benchmark](P3-R3-RESEARCH-BENCHMARK.md) for the current algorithm, the six-photo before/after comparison, a licensed ten-image auxiliary UTM smoke benchmark, and the controlled-validation handoff. The P3 and P3-R sections below are historical checkpoints; they do not supersede the R3 evaluation. **No controlled VALID real measurement or verified MAE/RMSE exists yet.**

## P3-R real-photo validation — 30 November 2026

This section supersedes the earlier statement below that no real frames existed. The owner supplied six original smartphone photos in `datasets/rekanvision/initial-angle-variation/`; all six decode at 1080 × 1440 pixels and remain untouched. Filenames map in order to intended outside-ruler targets 4–9 cm. This mapping is supported by filenames and the owner's description, **not** an independently witnessed ruler reading at capture. Capture timestamps and camera angle values are unavailable. The glass has a thick base: the owner's provisional table-to-inside-base offset is 1.95 cm (estimated range 1.9–2.0 cm). Thus the provisional inside-glass references are 2.05–7.05 cm, **not verified ground truth**.

### Method and calibration evidence

The existing `rekanvision-poc` pipeline was used. For each image, the 2 cm and 10 cm marks visible on the *outside ruler* were manually located in pixel coordinates, giving an 8 cm physical span; no water target was used to set the scale or waterline. A broad interior-glass ROI was selected, and the existing strongest horizontal row-edge algorithm chose its own line. Six separate `TEST-CAL-ANGLE-XX` files record these manually inspected marks, ROI, marker crop, frame size, `reference_base_cm=2`, `known_height_cm=8`, `zero_offset_cm=1.95`, `reference_plane=EXTERNAL_RULER`, and `calibration_origin=SELF_FRAME`. Formula: `candidate_inside_height = 2 + 8 × (2cm_mark_y − candidate_line_y) / (2cm_mark_y − 10cm_mark_y) − 1.95`. Pixel marks and overlay are reviewable in `derived/`; they are approximate manual annotations rather than automatic tick detection. The code fix decoupled ruler-mark coordinates from the waterline ROI, which previously forced both into one region.

The ruler and water occupy different depth planes. Changing camera angle changes apparent scale/parallax; refraction through the glass, the meniscus, reflections, and the thick base introduce further bias. Each calibration uses its *own* frame as marker template, so marker match is 1 by construction and cannot prove drift stability. The quality gate therefore caps otherwise readable results at `LOW_CONFIDENCE` and keeps `estimated_height_cm=null`. `candidate_height_cm` is a diagnostic only. The sixth ROI has Laplacian variance 16.896 below the existing threshold 25 and remains `UNREADABLE` even though the diagnostic edge is drawn. No threshold was relaxed to make it pass. Confidence is not probabilistically calibrated and is not reported as a probability.

| Original photo | Ruler target cm* | Offset cm* | Provisional inside reference cm* | OpenCV candidate cm** | Diagnostic difference cm** | Quality | Reason |
|---|---:|---:|---:|---:|---:|---|---|
| `air_01_4cm.jpeg` | 4 | 1.95 | 2.05 | 1.68 | −0.37 | LOW_CONFIDENCE | External ruler plane; self-frame calibration |
| `air_02_5cm.jpeg` | 5 | 1.95 | 3.05 | 2.56 | −0.49 | LOW_CONFIDENCE | Same |
| `air_03_6cm.jpeg` | 6 | 1.95 | 4.05 | 3.60 | −0.45 | LOW_CONFIDENCE | Same |
| `air_04_7cm.jpeg` | 7 | 1.95 | 5.05 | 4.48 | −0.57 | LOW_CONFIDENCE | Same |
| `air_05_8cm.jpeg` | 8 | 1.95 | 6.05 | 5.70 | −0.35 | LOW_CONFIDENCE | Same |
| `air_06_9cm.jpeg` | 9 | 1.95 | 7.05 | — | — | UNREADABLE | Blur/low texture gate; line at pixel 468 is diagnostic only |

\* Target and offset are owner-supplied/provisional and have not been independently measured in the analysis. \** Candidate and difference are **not valid measurements or accuracy errors**. All six `estimated_height_cm` values are null. The selected row positions are 874, 833, 722, 682, 597 and diagnostic-only 468 pixels respectively. The overlays show ROI in yellow, ruler marks in magenta, marker crop in cyan, accepted diagnostic candidate in amber, and rejected edge in red.

**Evaluation:** 6/6 files processed; 0/6 `VALID`; 5/6 `LOW_CONFIDENCE`; 1/6 `UNREADABLE`; valid-read rate under the strict gate 0/6. `ground_truth_frames=0` and `accuracy_sample_count=0`; **MAE and RMSE = N/A** because the reference and calibration geometry are provisional and no sample is VALID. Do not average the diagnostic differences into an accuracy claim. The dataset manifest is [manifest.csv](../datasets/rekanvision/initial-angle-variation/manifest.csv); machine output is [evaluation.json](../datasets/rekanvision/initial-angle-variation/derived/evaluation.json); per-photo overlays are under [derived](../datasets/rekanvision/initial-angle-variation/derived/). These files and all observations are `TEST` and have no public-alert path.

**Focused changes:** `rekanvision_poc.py` now supports a ruler base mark and temporary physical zero offset, retains diagnostic edge position, and distinguishes `LOW_CONFIDENCE` for external-plane/self-frame calibration. `calibrate.py` records these qualifiers and accepts marks outside the water ROI. `evaluate_dataset.py` supports per-row calibration and keeps unverified targets outside `ground_truth_cm`; `demo.py` draws the selected edge and both ruler marks. Existing valid same-plane fixture behavior remains. **19/19 Python tests PASS**, including offset/quality and per-row unverified-reference regressions. No Web/Flutter UI, Cloud, migration, commit, or public data path changed. This validates offline photo processing only, not Android live camera operation.

To reproduce from the dataset directory, run:

Final local verification also passed `npm.cmd run lint` and `npm.cmd run build` in `rekansiaga-web`; the existing main-chunk size warning remains. All six manifest SHA-256 values matched the original photos after evaluation, and all six overlay files were present.

```powershell
& 'D:\Rekan Siaga\rekanvision-poc\.venv\Scripts\python.exe' 'D:\Rekan Siaga\rekanvision-poc\evaluate_dataset.py' --manifest .\manifest.csv --output .\derived\evaluation.json
```

The existing `demo.py` can regenerate a given photo's overlay with its corresponding `derived/calibration-XX.json`. Preserve the six originals. For controlled validation, the owner should confirm actual ruler readings and the 1.95 cm offset with a rigid measuring method, fix camera pose and ruler in the water-surface plane, collect a separate reference frame and multiple low/mid/high captures plus negative conditions, record capture times/setup geometry, then rerun calibration/evaluation. A new same-plane dataset is needed before MAE/RMSE or a calibrated hazard measurement can be claimed.

**P3 status:** implementation **IMPLEMENTED** locally; real-photo processing **TESTED**, calibrated measurement **NOT VERIFIED**; presentation demo **PARTIAL / not DEMO READY** because no VALID real reading or controlled ground-truth accuracy is available. P4 remains out of scope.

## Executive summary and status

**PARTIAL / NOT VERIFIED for real-world measurement.** The local Python/OpenCV path is implemented and 17 synthetic/contract tests pass. No real Android frame or ruler ground-truth dataset was available in this workspace. Therefore MAE, RMSE, actual valid-read rate, Android runtime, and presentation demo on real capture are **NOT VERIFIED**. This is a controlled container experiment, never a river flow measurement or public hazard signal. All results remain local `TEST`; no Cloud mutation, migration, deployment, commit, or public alert path was added.

## Inventory and architecture

| Component | Existing | Reusable | Missing / action |
|---|---|---|---|
| Android capture | Flutter `RekanVisionCaptureLabPage` with `image_picker` | Yes; supervised local still frame | Physical device capture and transfer runtime unverified |
| ADB transfer | `rekanvision-poc/pull_android_capture.py` | Yes; bounded app-cache path, pixel re-encode strips metadata | Device runtime unverified |
| OpenCV estimator | `rekanvision_poc.py` | Yes; ROI, known marks, marker template, row-edge waterline | Hardened status, exposure, drift and ambiguity gates |
| Calibration | Example JSON | Schema only | Added `calibrate.py` to derive config and marker from a reference frame |
| Evaluation | `evaluate_dataset.py` | Yes | Counts now distinguish valid reads and samples with truth |
| Demo/trend | None | — | Added local overlay `demo.py` and `temporal.py` |
| Real dataset | No frames under `captures/` | — | Owner collection required; manifest template added |

Flow: **Android camera still → app cache → bounded ADB pull → sanitized local image → calibration/ROI/marker → waterline/quality → local TEST JSON/overlay → evaluation against ruler.** The Android app is an existing Camera Lab capture helper for this phase; production Station remains the separate app required by the shared architecture. No live stream is implemented or claimed. There is no Sentinel/Cloud integration in P3.

## Measurement setup and calibration

Use one transparent, stable container, a ruler in the **same plane** as the observed surface, a high-contrast fixed marker, a stationary phone mount, enough diffuse light, and a background that makes the waterline visible. Keep electronics away from water. Define **zero** as the physical 0 cm mark at the container base; increasing height is upward in the image (smaller image `y`). Ground truth is a human ruler reading at capture time, at the same water surface and zero point. Record camera distance/angle, resolution, lighting, container/setup ID, and capture time. A slanted camera or mismatched planes invalidates the simple linear scale; correct the setup and recalibrate rather than claiming perspective correction.

`calibrate.py` takes manually inspected zero and known ruler mark pixel rows, the actual known height difference, ROI, and marker crop. It validates bounds/order and saves an immutable version label, frame dimensions, and marker template beside the JSON. `height_cm = known_height_cm × (zero_y - waterline_y) / (zero_y - known_y)`. It is valid only inside the measured setup. The JSON example contains **illustrative values only**. Every frame must use its own recorded calibration version. Recalibrate after any meaningful movement, zoom, focus/framing change, or marker obstruction.

## Algorithm, gates and limitations

The estimator reads the frame as grayscale, computes the mean intensity of each ROI row, smooths adjacent row differences over three rows, and selects the strongest horizontal transition as a candidate waterline. It checks Laplacian variance for blur, median intensity and clipped-pixel fraction for exposure, absolute edge contrast, edge-to-background ratio, and dominance over a separated second edge. Template matching checks marker similarity **and position**. Changed frame dimensions, missing marker, or marker shift over the configured threshold become `INVALID_CALIBRATION`. Poor visibility, blur, ambiguous lines, or out-of-range height become `UNREADABLE`. `VALID` alone carries a numeric height; all invalid states carry `null`, never `0 cm`. `LOW_CONFIDENCE` is reserved in the shared enum but the current conservative implementation makes borderline cases unreadable, with no pseudo-probability score. Thresholds are initial local heuristics, not universal or empirically calibrated; tune them only against an honestly labeled real dataset, reporting changes.

Reflections, meniscus shape, transparent walls, ruler lines inside the ROI, perspective, and a stationary but altered waterline background can cause false readings. A single marker cannot prove full camera geometry is unchanged. Frame stills do not provide device heartbeat. `temporal.py` exposes local trend from at least four valid timestamped reads (two median pairs, 0.5 cm tolerance) and separate ONLINE/STALE/OFFLINE/UNKNOWN freshness from last-frame time (30/120 second defaults). Neither is a hazard state; neither is exercised by a live stream here.

## Local TEST result contract and P4 handoff

`rekanvision_poc.py --observed-at <ISO-8601 with offset>` emits a nested observation with `observation_id`, `data_class: TEST`, `station_id`, `device_id`, actual capture `observed_at`, measurement `{kind: water_height, value: number|null, unit: cm}`, `calibration_version`, `quality`, reasons, deterministic `idempotency_key`, and `public_alert_eligible: false`. ID/key derive from sanitized frame bytes, calibration version, and supplied capture time so retrying the same input is stable. An absent capture timestamp produces an assessment only, not a fabricated event timestamp. P4 must validate TEST classification and scoped device identity **server-side**, map to the existing Sentinel ingest contract, enforce idempotency and private evidence retention, and test TEST→PUBLIC rejection. This document does not authorize P4 implementation or Cloud writes.

## Dataset protocol and evaluation

Copy `rekanvision-poc/dataset-manifest.example.csv` to a private `captures/ground-truth.csv`. For every physical capture, fill `sample_id`, relative `image`, hand-read `ground_truth_cm`, `unit=cm`, capture condition, setup ID, calibration version, capture timestamp, expected quality, and annotation method (for example, “ruler read at capture”). Include low/mid/high levels and negative conditions: dark, bright/glare, blur, marker occlusion, moved camera, and ambiguous waterline. Keep frames and EXIF-stripped copies private and delete them after the study. Do not put real frames in Git. Use the same fixed calibration for a stable session; collect a new calibration version after geometry changes. The empty template is **not a dataset**.

The evaluator uses every manifest row in the valid-read-rate denominator. It computes MAE/RMSE only for `VALID` frames with numeric ground truth; failed reads and missing truth remain in the report with explicit counts. The output exposes `frames_total`, `valid_frames`, `invalid_frames`, `ground_truth_frames`, `accuracy_sample_count`, `valid_read_rate`, `mae_cm`, and `rmse_cm`. If no eligible comparison exists, error metrics are null. Do not label synthetic unit-test errors as measured accuracy. A suggested prospective target for a stable container experiment is MAE ≤ 1 cm and valid-read rate ≥ 80% over at least 20 honestly labeled frames across stated conditions; this is a **proposed criterion**, not a current PASS or production guarantee.

## Commands for Windows and Android

From `D:\Rekan Siaga\rekanvision-poc` in PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m unittest -v
.\.venv\Scripts\python.exe .\calibrate.py --image .\captures\reference.jpg --roi X Y W H --anchor AX AY AW AH --zero-y ZERO_PIXEL --known-y KNOWN_PIXEL --known-cm KNOWN_CM --version TEST-CAL-001 --output .\captures\calibration.json
.\.venv\Scripts\python.exe .\rekanvision_poc.py --image .\captures\frame-001.jpg --calibration .\captures\calibration.json --observed-at 2026-11-30T10:00:00+07:00 --output .\outputs\frame-001.json
.\.venv\Scripts\python.exe .\demo.py --image .\captures\frame-001.jpg --calibration .\captures\calibration.json --output .\outputs\frame-001-overlay.png
.\.venv\Scripts\python.exe .\evaluate_dataset.py --manifest .\captures\ground-truth.csv --calibration .\captures\calibration.json --output .\outputs\evaluation.json
```

Replace placeholders and the illustrative timestamp with **measured** coordinates, ruler value, and actual capture time. On a connected Android device, run the canonical Flutter debug app, open **RekanVision Capture Lab · TEST**, grant camera permission, photograph the supervised setup, copy its displayed `cache/...` path, then run:

```powershell
.\.venv\Scripts\python.exe .\pull_android_capture.py --cache-path 'cache/image_picker/ACTUAL_NAME.jpg' --captured-at 2026-11-30T10:00:00+07:00 --device-label TEST-PHONE --calibration .\captures\calibration.json --ground-truth-cm ACTUAL_RULER_READING
```

The debug app package must support `adb run-as`; select a device with `--adb-device` if needed. The helper bounds input to 12 MB, rejects paths outside app cache, decodes/rotates according to JPEG EXIF where OpenCV supports it, and re-encodes pixels to remove metadata. The captured-at value is supplied by the operator; transfer time is separately recorded. Check permission denial, cancellation, orientation, dimensions, cache expiry, disconnected ADB, and marker movement on the actual phone. If ADB transfer fails, use a manually copied phone recording or frame, preserve capture provenance, and do not call it live streaming.

## Test evidence and requirement matrix

On 30 November 2026, `rekanvision-poc/.venv/Scripts/python.exe -m unittest -q` passed **17/17** targeted tests: synthetic known waterline, blur, blank/dark frame, shifted/missing marker, non-TEST calibration rejection, ground-truth arithmetic, TEST/idempotency/timestamp contract, bounded ADB path and image metadata stripping, trend and freshness. These are local synthetic/contract tests. Web `npm.cmd run lint` and `npm.cmd run build` also passed; build retains an existing >500 kB chunk warning. There is no real-image accuracy result. ADB executable exists in the local Android SDK, but `adb devices -l` failed before enumeration because ADB could not create `\.android` in this sandbox; no connected device or Android runtime success can be claimed.

| Requirement/gate | Status | Evidence or remaining action |
|---|---|---|
| BR-202, FR-209, TEST-203 Android physical frame | NOT VERIFIED | Existing Flutter capture and helper source; run on phone and collect sample |
| FR-210 ROI, marker, waterline | TESTED synthetic | Estimator and overlay; verify on real setup |
| FR-211 cm, calibration, MAE/RMSE | PARTIAL | Formula/evaluator implemented; real ruler dataset missing |
| BR-203, FR-212, TEST-204 quality/drift | TESTED synthetic | Negative tests pass; glare/occlusion real test pending |
| FR-213 trend | TESTED synthetic | Four timestamped valid reads; live temporal series pending |
| FR-214 ID/timestamp/idempotency | TESTED local | Stable TEST DTO; backend duplicate ingest is P4 |
| FR-215 heartbeat/freshness | PARTIAL | Pure local freshness helper; no live heartbeat/runtime |
| FR-216 private evidence | PARTIAL | Local bounded ADB copy and ignore rules; retention runtime/P4 Storage pending |
| BR-205/207 TEST/public safety separation | IMPLEMENTED local | No network/publisher in PoC; P4 server-side rejection pending |
| Local presentation demo | PARTIAL | Overlay CLI runnable; real Android-frame demonstration pending |

## Next actions

1. Resolve ADB environment/device access on the owner machine, or use a manually copied Android frame with documented provenance.
2. Capture reference and at least 20 labeled real frames with ruler ground truth in one stable setup, including negative conditions.
3. Calibrate using measured pixel marks; inspect overlay; run evaluation and report real MAE/RMSE, valid-read rate, false-valid cases, exclusions, and threshold version.
4. Recheck capture permission, orientation, transfer interruption, and usability on the device. Only then decide whether this P3 demonstration meets the presentation gate. Stop at P3; P4 awaits a separate instruction.
