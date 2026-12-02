# RekanVision controlled local PoC

This isolated Python/OpenCV prototype measures an apparent horizontal waterline against a manually calibrated ruler inside a **controlled container**. Every result is `TEST`, with `public_alert_eligible=false`. It has no Cloud connection. Full procedure and completion evidence: `../rekansiaga-web/docs/P3-REKANVISION-POC-COMPLETION.md`.

Current research/benchmark checkpoint: `../rekansiaga-web/docs/P3-R3-RESEARCH-BENCHMARK.md`. `benchmark_localization.py` reuses the row-profile detector for a pixel-only auxiliary U-tube benchmark; it does not issue centimeter measurements or bypass physical calibration.

For a ruler whose lower calibration mark is above table zero, `calibrate.py` also accepts `--reference-base-cm`, `--zero-offset-cm`, `--reference-plane`, and `--calibration-origin`. External-ruler or self-frame calibration produces only a `LOW_CONFIDENCE` diagnostic candidate, never a `VALID` measurement. The evaluator accepts a per-row `calibration` path in the manifest and leaves MAE/RMSE null when no verified ground truth and VALID reading exist. The six-photo owner dataset and overlays are documented in the P3-R section of the report.

It has no camera upload, Supabase client, network request, notification, hazard classification, or public status. A failed quality gate yields `INVALID_CALIBRATION` or `UNREADABLE` and no measurement. This is a measurement experiment, not flood detection or a validated sensor.

## Local setup

Windows PowerShell, from this directory:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m unittest -v
```

Dependencies are pinned inside this prototype only. They are not installed into the Flutter or React projects.

## Calibration and run

Use `calibrate.py` with a real reference frame. Place a ruler in the same measurement plane as the waterline and record two known marks. Select a waterline ROI and a visually distinct fixed marker. The script validates geometry, saves the marker crop, and records the frame dimensions. `calibration.example.json` is a schema example only; its numbers are not measurements.

```powershell
.\.venv\Scripts\python.exe .\calibrate.py --image .\captures\reference.jpg --roi 40 30 280 300 --anchor 50 40 24 24 --zero-y 290 --known-y 90 --known-cm 20 --version TEST-CAL-001 --output .\captures\calibration.json
```

The numbers above illustrate syntax. Replace **all** coordinates and `known-cm` with readings from the actual setup. The marker should ideally be outside the waterline ROI. Keep camera position, angle, resolution and lighting stable. The pipeline rejects changed dimensions and marker motion beyond the local threshold.

```powershell
.\.venv\Scripts\python.exe .\rekanvision_poc.py --image .\captures\frame-001.jpg --calibration .\calibration.json --output .\outputs\frame-001.json
.\.venv\Scripts\python.exe .\demo.py --image .\captures\frame-001.jpg --calibration .\calibration.json --output .\outputs\frame-001-overlay.png
```

For each frame, enter a ruler reading taken at capture time in a CSV copied from `dataset-manifest.example.csv`, then run:

```powershell
.\.venv\Scripts\python.exe .\evaluate_dataset.py --manifest .\captures\ground-truth.csv --calibration .\calibration.json --output .\outputs\evaluation.json
```

An optional local webcam capture helper saves only to `captures/` (ignored by Git), with no network/upload or GUI dependency. Its camera index does not establish Android provenance:

```powershell
.\.venv\Scripts\python.exe .\capture_camera.py --camera-index 0
```

The evaluator reports errors only for valid reads with ground truth, plus counts and valid-read rate over all frames. Record device, distance, angle, light, container, ruler, calibration version and whether the camera moved. A controlled test should include low/mid/high waterline, blur, glare, partial occlusion, low contrast and shifted camera. Do not place electronics near water; a person supervises the setup.

The synthetic unit tests prove the code path against generated images only. They are **not** camera, calibration, dataset, field, accuracy, or safety acceptance. Do not connect this PoC to Sentinel, the disaster map, a warning, or public copy. A local observation DTO requires `--observed-at` with an explicit timezone; the tool never substitutes transfer or processing time for capture time.

## Android camera capture (local TEST only)

Run a Flutter debug build on the POCO and open **RekanVision Capture Lab · TEST** from the home screen. Capture a supervised frame of the controlled container; the image stays in the app cache and is not uploaded. Copy the displayed `cache/...jpg` path, then from this folder run:

```powershell
python .\pull_android_capture.py --cache-path "cache/image_picker/<filename>.jpg"
```

The helper reads only a bounded JPEG/PNG path inside this app's cache via `adb run-as`, then writes it to ignored `captures/`. Use that frame with the existing Python ROI/anchor calibration and a ruler reading taken at capture time. Disable camera location metadata before capture. Captures and measurements remain TEST and never become public alerts.
