# P3-R5 — quality gate and calibration diagnosis

Date: 1 December 2026. Local TEST analysis of the six P3-R4 owner smartphone photos using the existing OpenCV detector. The owner has confirmed that the overlaid waterline positions look correct visually. That confirmation is recorded as a visual review, not pixel ground truth or physical height validation. The R4 evaluation is the untouched BEFORE artifact; R5 outputs are separate.

## Cause and calibration check

All six images decode, and the manually chosen 2 cm and 10 cm tape marks give positive upward physical height as image `y` decreases. Scales range **69.375–73.375 px/cm** (5.8% end-to-end spread); the frame-by-frame scale absorbs some framing change but does not correct parallax or glass refraction. Each calibration JSON and manifest row uses the owner-agreed **provisional 1.95 cm** inside-bottom offset. The code first computes the outside-ruler level and then subtracts 1.95 exactly once. All six structural two-mark calibrations pass; **none is valid for a calibrated water-plane measurement** because the ruler is outside the glass and the marker comes from the evaluation frame itself. The self-match score of 1.0 and shift of 0 px cannot establish camera stability. Capture-time ruler readings and a verified inside-bottom datum remain absent.

The former quality logic omitted `RULER_OUTSIDE_WATER_PLANE` and `SELF_REFERENCE_NO_DRIFT_CHECK` from the reasons whenever another gate made a frame `UNREADABLE`. This was a **diagnostic reporting bug**, not proof that the second-peak gate was too sensitive. P3-R5.0 adds both reasons before status selection, preserving the same precedence and all existing rejections. The detector and thresholds are unchanged. The six [component diagnostics (JSON)](../datasets/rekanvision/controlled-validation/derived/r5/diagnostics.json) and [CSV](../datasets/rekanvision/controlled-validation/derived/r5/diagnostics.csv) export structural and measurement calibration flags, scale, coordinate orientation, offset consistency, blur variance/threshold, contrast/threshold, peak ratios, three-band support, anchor match/shift, line position, candidate, status and all reasons. The pipeline has **no calibrated aggregate confidence probability**; these are the actual confidence components.

## BEFORE → AFTER, each photo

| Photo | R4 status / reasons | R5 status / reasons | Diagnostic y; second-peak ratio | Diagnosis |
| --- | --- | --- | --- | --- |
| cv_01.jpeg | LOW_CONFIDENCE; outside ruler, self-frame | Same | 1066; 1.988 | Plausible lower meniscus edge; thick base and front/back curvature make physical level uncertain. |
| cv_02.jpeg | UNREADABLE; multiple waterlines | UNREADABLE; multiple waterlines, outside ruler, self-frame | 1043; 1.002 | Competing edge is essentially tied. On the overlay the red row crosses a lower glass/base edge while the visible surface arc is above it; the owner's general visual confirmation does not resolve this specific ambiguity. |
| cv_03.jpeg | UNREADABLE; multiple waterlines | UNREADABLE; multiple waterlines, outside ruler, self-frame | 865; 1.194 | Diagnostic row is near a plausible surface edge, but a competing row fails the unchanged 1.2 separation gate. |
| cv_04.jpeg | LOW_CONFIDENCE; outside ruler, self-frame | Same | 828; 1.474 | Plausible surface line, with calibration geometry still unverified. |
| cv_05.jpeg | UNREADABLE; multiple waterlines | UNREADABLE; multiple waterlines, outside ruler, self-frame | 618; 1.123 | Plausible surface row but competing base/reflection edge; no basis to waive rejection. |
| cv_06.jpeg | LOW_CONFIDENCE; outside ruler, self-frame | Same | 528; 1.300 | Plausible surface line, with calibration geometry still unverified. |

All rows have three-band support 3, contrast 8.494–17.217 against minimum 8, and Laplacian variance 88.985–225.692 against blur threshold 25. Thus blur, missing line support, and low contrast did **not** cause these rejections. The active image gate is the competing-line ratio in photos 02/03/05. Flashlight reflections, curved meniscus, thick glass base, and ROI choice can create those competing edges. In photo 03 the ratio 1.194 is close to 1.2, but lowering a threshold to pass that photo would also admit photo 02's clearly ambiguous edge. No detector tuning was made. The other three are LOW_CONFIDENCE because of calibration provenance, not image sharpness. All six also lack verified ground truth.

## Results and regression

R4 and R5 both process **6/6**: **0 VALID, 3 LOW_CONFIDENCE, 0 INVALID_CALIBRATION, 3 UNREADABLE**. Candidate heights remain diagnostic only; accepted candidate coverage is 3/6, VALID coverage is 0/6. `estimated_height_cm` is null for every row. Verified accuracy pairs: **0**; MAE and RMSE: **N/A**. The [R5 evaluation](../datasets/rekanvision/controlled-validation/derived/r5/evaluation.json) is local TEST with `public_alert_eligible=false`.

The original six-photo angle dataset remains **6 LOW_CONFIDENCE, 0 VALID**, matching R4; its R5 regression artifact is in `initial-angle-variation/derived/r5-regression/evaluation.json`. Python tests: **24/24 PASS** (`.venv/Scripts/python.exe -m unittest -q`), including existing negative blur, missing/shifted marker, dark/blank, localized reflection and the new unreadable-plus-calibration-reasons regression. The new test confirms status remains UNREADABLE and no valid height leaks out. Web `npm.cmd run lint` and `npm.cmd run build` also PASS; the build retains its existing >500 kB chunk warning. No Cloud, Supabase, Web/Flutter UI, deployment, commit, or public warning was involved.

## Readiness and one owner action

**IMPLEMENTED/TESTED:** component export and diagnostic reason fix. **VERIFIED:** source hashes, local gate behavior, formula and regression; **physical height accuracy NOT VERIFIED**. **DEMO READY:** supervised local TEST quality-gate demonstration; **calibrated-height demo NOT READY**. Visual line agreement alone cannot certify centimeter accuracy.

**Single most useful owner action:** create **one** supervised calibration-and-measurement pair in a fixed camera setup: a separate reference frame with the ruler in the water plane (or a measured geometric correction) and a water frame whose actual height from the *inside bottom* is physically read and recorded. This one pair tests calibration provenance and accuracy without repeating the full six-photo dataset. Keep the present six photos and their evidence unchanged.
