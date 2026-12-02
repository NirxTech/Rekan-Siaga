# RekanVision smartphone photos — P3-R4 diagnostic evaluation


P3-R5 quality-gate diagnosis: [report](../../../docs/P3-R5-QUALITY-GATE-CALIBRATION-DIAGNOSIS.md), [component JSON](derived/r5/diagnostics.json), [component CSV](derived/r5/diagnostics.csv), and [evaluation](derived/r5/evaluation.json). Status counts are unchanged; calibration remains provisional.
Six owner-supplied originals (`cv_01.jpeg`–`cv_06.jpeg`) are in this directory. Keep these bytes unchanged. `manifest.csv` records their SHA-256 values. The photos are real smartphone captures, but this is **exploratory TEST data**, not a verified controlled-validation series: capture times, contemporaneous ruler readings, a separately measured inside-bottom datum, and an independent reference frame were not supplied. File modification times and image appearance are not ground truth.

`derived/r4/` contains per-frame self-reference calibration JSON and marker crops, ruler inspection crops, labeled overlays, and `evaluation.json`. The ruler is outside the glass; its visible 2 cm and 10 cm marks give a provisional image scale. The owner-agreed 1.95 cm inside-bottom offset is **provisional** (estimated range 1.9–2.0 cm), recorded in `manifest.csv`, not an independently measured datum. These calibrations are intentionally `EXTERNAL_RULER` and `SELF_FRAME`, so no result can become `VALID`. See [P3-R4 evaluation](../../../docs/P3-R4-CONTROLLED-PHOTO-EVALUATION.md).

Reproduce from `D:\Rekan Siaga` after installing the existing `rekanvision-poc/.venv` dependencies:

```powershell
& rekanvision-poc/.venv/Scripts/python.exe rekanvision-poc/evaluate_dataset.py --manifest rekansiaga-web/datasets/rekanvision/controlled-validation/manifest.csv --output rekansiaga-web/datasets/rekanvision/controlled-validation/derived/r4/evaluation.json --experiment-id TEST-P3-R4-SMARTPHONE --dataset-id TEST-CONTROLLED-VALIDATION-PENDING-GROUND-TRUTH
```

To complete actual controlled validation, fix camera, zoom, focus, light, glass, ruler plane, and inside-bottom datum; independently measure the offset or place the reference in the water plane. Capture a separate reference frame with two known marks and a fixed distinctive marker. Record actual capture time with timezone, setup ID, ruler reading at each exposure, and uncertainty. Include repeated levels and a moved-camera or blurred negative case. Only set `ground_truth_status=VERIFIED` after checking the physical reading and datum. `evaluate_dataset.py` computes MAE/RMSE only for `VALID` results paired with verified ground truth. Keep rejected photos in the manifest. All outputs remain local TEST and cannot create public alerts.

## Final paired-photo check

The latest empty/water files are reference_01.jpeg and measurement_01.jpeg. Their original bytes are preserved. See [pair manifest](derived/final-pair/pair-manifest.json), [paired overlay](derived/final-pair/paired-overlay.png), [self-frame overlay](derived/final-pair/self-overlay.png), and [P3 final handoff](../../../docs/P3-FINAL-PAIRED-CHECK-HANDOFF.md). Reference transfer is INVALID_CALIBRATION; same-frame water diagnosis is UNREADABLE. Ground truth and MAE/RMSE remain unavailable.
