# RekanVision P3-R3 — research, auxiliary benchmark, and controlled-validation handoff

Date: 30 November 2026. Experiment IDs: `TEST-P3-R3-INITIAL` and `TEST-UTM-SMOKE-R3`. Algorithm version: `P3-R3.1`. All outputs are local `TEST`; no Cloud, public ingestion, warning, deployment, migration, or commit was performed. Canonical BRD, TRD, TDD and ROADMAP files were found in `../Alur RekanSiaga/`; the P3 requirements and existing architecture were retained. This document extends the [P3 completion record](P3-REKANVISION-POC-COMPLETION.md) without changing P4 scope.

## Executive result and baseline diagnosis

The original six owner photos were unchanged; original `derived/evaluation.json` and overlays remain the P3-R **before** snapshot. The initial five `LOW_CONFIDENCE` statuses came from `EXTERNAL_RULER` and `SELF_FRAME` calibration qualifiers, not weak waterline contrast. The outside ruler and water surface occupy different depth planes; camera angle varies. The same-frame marker always matches itself, so it provides no drift evidence. The temporary 1.95 cm inside-base offset was subtracted once after mapping pixels to the outside-ruler reading. All six candidate lines were visually close to a visible meniscus/surface band in the overlays, but the band thickness, refraction and front/back glass edges make the exact physical interface uncertain.

Photo six had ROI Laplacian variance **16.896** below the existing 25 threshold, yet its selected row had edge contrast **18.64**, second-peak ratio **1.21**, and horizontal support in **3/3** ROI bands. This is evidence of a line in a smooth ROI, not proof of a calibrated reading. The previous gate called it `UNREADABLE`; the revised gate retains it as `LOW_CONFIDENCE` diagnostic only. No `VALID` measurement was added. The five other candidate rows and centimeter candidates did not change.

## Stage A — verified research and method choice

Sources were read on 30 November 2026; claims below come from the linked project or publisher pages, not from running external code.

| Source and owner | Access, version, license | Relevant method and decision |
|---|---|---|
| [Non-Contact Liquid Level Measurement](https://github.com/Mayank-Dandane/Non-Contact-Liquid-Level-Measurement-Using-Computer-Vision), Mayank-Dandane | Public GitHub `main`, README and source visible; MIT license | Python/OpenCV transparent-container webcam system uses Canny, row-wise edge sum, smoothing and strongest row, with clicked physical calibration. Useful comparison, but strongest-row selection alone can choose reflections; no code copied. Its reported calibration R² is its own project evidence, not RekanVision accuracy. |
| [Pegel-Latte](https://github.com/mrcmgrdev/pegel-latte), mrcmgrdev | Public GitHub `main`, README visible; **no explicit license found in repository listing** | Python/EasyOCR for numbered outdoor staff gauges uses multiple preprocessing and waterline strategies. Its OCR and gauge semantics differ from a transparent glass. No code or data reused. |
| [OpenCV image gradients documentation](https://docs.opencv.org/4.13.0/d5/d0f/tutorial_py_gradients.html), OpenCV | Official 4.13.0 documentation, accessible; documentation license not assessed for code reuse | Describes Sobel and Laplacian derivatives. Supports treating Laplacian as one image-detail cue, while the observed edge and spatial support must be checked separately. |
| [UTM Dataset](https://huggingface.co/datasets/claytonsds/UTM_Dataset), ClaytonSdS / C. S. Santos and M. N. Arima | Public dataset card and individual test files; repository revision `99460491c573bdaaedf4bec328ea4c7bc45eca95`; **CC BY-SA 4.0** | U-tube manometer images with centimeter folder labels. Used only as an auxiliary pixel-localization smoke sample; the card does not supply per-image pixel waterline masks or a compatible RekanVision physical datum. |
| [Zenodo staff-gauge dataset](https://zenodo.org/records/10812125), Fang and Duan / Sun Yat-sen University | Open v1, 13 March 2024; **CC BY 4.0**; 2.6 GB single ZIP | 2,691 urban-lake staff-gauge images with manually read stage labels. Relevant to future staff-gauge domain, but a bounded 10–20 sample fetch was unavailable from the single large archive; not downloaded or benchmarked. |

Method comparison: Canny/Sobel and Hough can detect many strong horizontal glass/ruler edges, and a straight Hough line can miss curved meniscus bands. HSV/color segmentation would depend on fluid and lighting. Temporal smoothing requires a fixed camera and timestamped frames, absent from the six variable-angle photos. Perspective correction cannot remove parallax from a ruler in a different physical plane without geometry/depth evidence. The existing grayscale row profile remained the simplest useful candidate detector. The targeted improvement divides the ROI into three horizontal bands: at least two must show a sufficiently strong edge near the selected row. This rejects a line confined to one reflection or object. Laplacian variance below threshold now yields `LOW_TEXTURE_ROI` and **only** a `LOW_CONFIDENCE` candidate when independent edge strength, second-peak and spatial-support checks all pass; otherwise blur remains a rejection. No threshold was lowered and no confidence score is called a probability.

## Stage A — before and after on the same six photos

The same originals, manifest and per-photo calibration files were used. The old output is [P3-R evaluation](../datasets/rekanvision/initial-angle-variation/derived/evaluation.json); the new output and six overlays are under [derived/r3](../datasets/rekanvision/initial-angle-variation/derived/r3/). The ROI and manually read 2/10 cm ruler marks are unchanged. Neither run uses provisional target heights to find a line.

| Photo | Before status / candidate cm | After status / candidate cm | After row px / band support | Change |
|---|---|---|---|---|
| `air_01_4cm.jpeg` | LOW_CONFIDENCE / 1.68 | LOW_CONFIDENCE / 1.68 | 874 / 3 | None |
| `air_02_5cm.jpeg` | LOW_CONFIDENCE / 2.56 | LOW_CONFIDENCE / 2.56 | 833 / 3 | None |
| `air_03_6cm.jpeg` | LOW_CONFIDENCE / 3.60 | LOW_CONFIDENCE / 3.60 | 722 / 3 | None |
| `air_04_7cm.jpeg` | LOW_CONFIDENCE / 4.48 | LOW_CONFIDENCE / 4.48 | 682 / 3 | None |
| `air_05_8cm.jpeg` | LOW_CONFIDENCE / 5.70 | LOW_CONFIDENCE / 5.70 | 597 / 3 | None |
| `air_06_9cm.jpeg` | UNREADABLE / — | LOW_CONFIDENCE / 6.96 | 468 / 3 | Smooth ROI with visible edge retained as **diagnostic**, not VALID |

Before: 5/6 diagnostic candidates, 1/6 unreadable, 0/6 valid heights. After: 6/6 diagnostic candidates, 0/6 unreadable, **0/6 valid heights**. This is improved diagnostic coverage, not an accuracy improvement. For both runs, verified ground truth count = 0, valid pair count = 0, MAE/RMSE = **N/A**. The supplied 4–9 cm targets and 1.95 cm offset remain provisional; differences to them are not accuracy errors. The revised report retains `algorithm_version`, experiment/dataset IDs and an explicit evaluation timestamp. Original image SHA-256 values are checked by the evaluator.

## Stage B — external auxiliary benchmark

[Source manifest](../datasets/rekanvision/external-benchmark/source-manifest.csv), [source/rights note](../datasets/rekanvision/external-benchmark/README.md), [machine result](../datasets/rekanvision/external-benchmark/derived/benchmark.json), and [overlays](../datasets/rekanvision/external-benchmark/derived/overlays/) provide provenance and inspectable output. Ten JPEGs (each about 24–28 KB) were fetched individually from the UTM **test** split; source revision, exact original path/URL, label, license and SHA-256 are recorded per sample. No third-party script or model was run. The sample is a convenience smoke selection of ten label folders, not a representative random split; several images are visually similar. The official dataset card describes 48,218 augmented images derived from 20,036 originals and a 625-image test split; these numbers describe the publisher's dataset, not the downloaded subset.

| UTM label cm | Pixel row candidate | Status | Reason if rejected |
|---:|---:|---|---|
| 10.4 | 240 | LOW_CONFIDENCE | — |
| 10.7 | 204 | UNREADABLE | Contrast 2.91 < 8; support 0/3 |
| 10.9 | 174 | LOW_CONFIDENCE | — |
| 11.1 | 174 | LOW_CONFIDENCE | — |
| 11.2 | 174 | LOW_CONFIDENCE | — |
| 11.3 | 173 | LOW_CONFIDENCE | — |
| 12.1 | 178 | UNREADABLE | Spatial support 1/3 |
| 12.2 | 179 | LOW_CONFIDENCE | — |
| 12.3 | 179 | LOW_CONFIDENCE | — |
| 12.4 | 179 | LOW_CONFIDENCE | — |

**8/10** pixel candidates passed the local contrast/spatial consistency smoke gate; **2/10** were rejected. All ten overlays show the candidate relative to the narrow tube for visual review. The dataset supplies centimeter column labels, but its page does not give pixel waterline annotation or a documented datum/transform compatible with the RekanVision glass calibration. The benchmark therefore outputs `estimated_height_cm=null` for all ten; cm coverage **0/10**, cm MAE/RMSE **N/A**. A U-tube manometer is a different domain from the owner's transparent glass, an outdoor staff gauge, and an open-water surface. This benchmark does not validate the owner setup. ROI was manually selected from visible tube interior without using centimeter labels; the very small, similar subset creates selection bias and cannot establish generalization.

## Stage C — controlled smartphone validation

The six variable-angle owner photos remain exploratory. No additional controlled-validation photos or independently verified ruler readings were present when this report was written. `datasets/rekanvision/controlled-validation/` now contains an empty source/derived structure, manifest template, and [capture/calibration protocol](../datasets/rekanvision/controlled-validation/README.md). `CONTROLLED_VALIDATION = WAITING_FOR_OWNER_DATA`. The evaluator requires `ground_truth_status=VERIFIED` before a numeric ruler reading contributes to MAE/RMSE, and checks optional image SHA-256, calibration version and setup ID. A same-plane, separate-reference calibration can still yield `VALID` when all visual gates pass; TEST classification and null measurement for low-confidence/unreadable results remain intact. The 1.95 cm offset is **not** a global default.

## Verification, files, limitations, and status

Focused Python tests: `rekanvision-poc/.venv/Scripts/python.exe -m unittest -q` **23/23 PASS**. Tests cover two-point conversion, offset once, external-plane cap, spatially localized false edge, low-texture candidate cap, blur/marker failures, deterministic external pixel-only output, image hash failure, setup mismatch and unverified ground-truth exclusion. The initial six-photo evaluation and ten-photo external benchmark were run locally; both report zero VALID height measurements. Hashes matched for all six owner photos and ten downloaded UTM photos. Web `npm.cmd run lint` and `npm.cmd run build` **PASS**; build retains the pre-existing >500 kB main-chunk warning. No Flutter/Web UI was changed; Android capture/runtime was not exercised. The new code is in `rekanvision_poc.py`, `evaluate_dataset.py`, `benchmark_localization.py`, `calibrate.py`, and focused tests. Data additions are the auxiliary source manifest/images/overlays and the empty controlled-validation template. The existing P3 DTO remains TEST and retains observation ID, timestamp, quality and calibration version.

| Gate | Status |
|---|---|
| Algorithm and quality handling | **IMPLEMENTED; TESTED locally** on fixtures and six real photos |
| External auxiliary pixel localization | **TESTED** on 10 legal test JPEGs; cm measurement **NOT VERIFIED** |
| Controlled same-plane smartphone measurement | **WAITING_FOR_OWNER_DATA / NOT VERIFIED** |
| Academic demo readiness | **PARTIAL / NO** — no VALID controlled real height, no verified MAE/RMSE, no Android runtime demo |

Minimum owner action: use the [controlled capture protocol](../datasets/rekanvision/controlled-validation/README.md), fix camera/marker/lighting, put reference in the water-surface plane, record an independently checked datum and actual ruler readings for repeated levels, and supply the original phone photos plus timestamp/setup metadata. Then rerun the same calibration and evaluator, inspect every overlay, report valid coverage and errors including rejected frames, and test the actual demo phone. Do not proceed to P4 as part of this work.
