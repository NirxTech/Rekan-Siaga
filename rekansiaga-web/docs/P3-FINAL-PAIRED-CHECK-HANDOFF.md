# P3 final paired-photo check and P4 Sentinel handoff

Date: 1 December 2026. Scope: one local TEST pair, existing P3-R5.0 Python/OpenCV pipeline. No Cloud, migration, deployment, UI change, commit, new dataset, or P4 implementation.

## Pair and integrity

The two newest owner files in `controlled-validation/` are `reference_01.jpeg` (empty glass, 194,382 bytes) and `measurement_01.jpeg` (water, 255,160 bytes). Their names and file modification order support this intended pairing, but neither modification time is a verified capture timestamp. Both decode at 1080×1440 pixels. SHA-256, file roles, approximate ruler marks, and blank capture/ground-truth fields are in [pair manifest](../datasets/rekanvision/controlled-validation/derived/final-pair/pair-manifest.json). Originals were not changed. There is no competing newly supplied pair in this directory.

## Calibration transfer

The reference image visibly contains 2 cm and 10 cm tape marks at approximately y=1380 and y=775, giving **75.625 px/cm**. The water image has corresponding marks near y=1045 and y=600, giving **55.625 px/cm**. This is a roughly **26.4%** reduction in apparent ruler scale. The tape and glass also occupy different image positions and widths. Lighting changes can affect contrast and feature matching, but cannot by themselves account for this measured ruler-scale difference. The evidence establishes changed **image geometry**, not whether the handset physically moved, zoomed, or both.

The reference calibration uses a crop around the 10 cm tape mark as its fixed marker and a centered glass ROI. Applied unchanged to the water image, it returns marker match **0.3873** versus minimum **0.82**, marker shift **32.76 px**, `MARKER_MISSING_OR_OCCLUDED`, and **INVALID_CALIBRATION**. Its annotated 10/2 cm positions land visibly away from the water image's actual marks. Thus the empty-photo calibration is **not transferable** to this water photo. This test preserves the existing marker gate; no threshold was changed.

The table-zero tape stays **outside** the glass and water plane. The owner-agreed **1.95 cm** inside-bottom offset is provisional. The existing formula computes ruler level from the two marks with upward height opposite image-y, then subtracts that offset exactly once. A two-point tape scale and a successful marker match would still not remove parallax, refraction through glass, or uncertainty of the inside-bottom datum.

## Water-image diagnosis

| Run | Diagnostic waterline y | Scale | Confidence components | Quality / reasons | Accepted height |
| --- | ---: | ---: | --- | --- | --- |
| Empty-reference calibration applied to water image | 1161 px | 75.625 px/cm (reference) | blur variance 359.977; contrast 10.581; second peak 1.286; support 2/3; anchor 0.3873 | **INVALID_CALIBRATION** — marker missing/occluded; outside ruler | **None** |
| Self-frame diagnostic calibration on water image | 807 px | 55.625 px/cm (water frame) | blur variance 283.808; contrast 8.228; second peak **1.167 < 1.2**; support 2/3; self-anchor 1.0 | **UNREADABLE** — multiple waterlines; outside ruler; self-reference cannot check drift | **None** |

The second run's y=807 row lies near the visible upper surface arc. The detector also sees a competing strong glass/water edge, so it correctly withholds a candidate centimeter value under its existing gate. The self-anchor score of 1.0 is tautological, not evidence that the two photos align. The first run's y=1161 edge is a rejected diagnostic line near the lower glass/base region, not a water measurement. The owner's prior visual review of the six P3-R4 overlays does not independently validate these new images.

Both [paired overlay](../datasets/rekanvision/controlled-validation/derived/final-pair/paired-overlay.png) and [self-frame overlay](../datasets/rekanvision/controlled-validation/derived/final-pair/self-overlay.png) are labeled TEST and show the ROI, tape marks, marker box and rejected edge. Full machine results: [paired assessment](../datasets/rekanvision/controlled-validation/derived/final-pair/paired-assessment.json) and [self assessment](../datasets/rekanvision/controlled-validation/derived/final-pair/self-assessment.json). The reference photo is an empty calibration frame, so it is not assessed as a water reading.

**VALID results: 0. Verified physical reference pairs: 0. MAE/RMSE: N/A. Accuracy verification: NOT VERIFIED.** One image pair could at most provide an initial calibration/accuracy check; it cannot establish accuracy across levels or conditions.

## P3 closure and P4 handoff

**Implemented:** local frame calibration, waterline candidate detection, quality gates, TEST overlays, dataset evaluation, diagnostic export, and local observation DTO generation. This task added the two local pair calibrations, assessments, overlays, ruler inspection crops, pair manifest and this report; no Python algorithm source changed. Earlier six-photo P3-R4/R5 outputs and originals were preserved.

**Tested:** the cross-photo transfer and self-frame diagnostic above; Python unit tests **24/24 PASS** (`.venv/Scripts/python.exe -m unittest -q`) including negative blur, dark/blank, missing/shifted marker and misleading competing edges; the initial six-photo regression **6 LOW_CONFIDENCE, 0 VALID**, unchanged. Web `npm.cmd run lint` and `npm.cmd run build` PASS as the repository documentation gate, with the existing >500 kB chunk warning. **Verified:** file hashes, local rejection behavior and TEST isolation. **Not verified:** stable capture geometry, transfer calibration, water-plane scale, physical offset precision, or centimeter accuracy. **Demo ready:** a supervised local TEST demonstration of detection and truthful rejection. A calibrated height demonstration is **not ready**.

The local `observation()` contract requires a real timezone-aware `observed_at`, TEST-prefixed station/device IDs, `calibration_version`, quality and reasons, centimeter measurement value (null for these rejected results), deterministic idempotency key, and `public_alert_eligible=false`. These new photos have no verified capture timestamp; do not manufacture an observation timestamp or ingest them as a valid measurement. P4 should start from this gated TEST DTO and the existing authenticated Sentinel ingest contract, then check Web/Admin/Mobile parity for permitted TEST telemetry. Keep raw frames private and TEST observations out of public hazard alerts. No Sentinel write was made in this task.

**Most useful next owner action:** capture one new empty/water pair with the phone, zoom, ruler and glass fixed, and record the actual water height from the inside bottom when taking the water photo. This directly tests marker transfer and provides one independent physical comparison. Do not claim that the current pair proves calibration, numeric accuracy, Android live-camera operation, realtime telemetry, Sentinel ingest, or public monitoring during a demo.
