"""Auxiliary pixel localization smoke test; never infer centimeters without calibration."""

import argparse
import csv
import hashlib
import json
from pathlib import Path

import cv2

from rekanvision_poc import ALGORITHM_VERSION, waterline_profile


def run(manifest: Path, output: Path, overlay_dir: Path,
        evaluated_at: str | None = None) -> dict:
    rows = []
    with manifest.open(newline="", encoding="utf-8-sig") as handle:
        for item in csv.DictReader(handle):
            image_path = manifest.parent / item["image"]
            raw = image_path.read_bytes()
            if hashlib.sha256(raw).hexdigest().lower() != item["image_sha256"].lower():
                raise ValueError(f"SHA-256 mismatch: {item['sample_id']}")
            image = cv2.imread(str(image_path), cv2.IMREAD_COLOR)
            if image is None:
                raise ValueError(f"Image unreadable: {item['sample_id']}")
            x, y, w, h = (int(item[key]) for key in ("roi_x", "roi_y", "roi_w", "roi_h"))
            if min(x, y) < 0 or min(w, h) < 10 or x + w > image.shape[1] or y + h > image.shape[0]:
                raise ValueError(f"Invalid ROI: {item['sample_id']}")
            gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
            edge = waterline_profile(gray[y:y+h, x:x+w])
            reasons = ["NO_VERIFIED_PIXEL_TO_CM_CALIBRATION", "AUXILIARY_U_TUBE_DOMAIN"]
            if edge["contrast"] < 8:
                reasons.append("LOW_WATERLINE_CONTRAST")
            if edge["second_peak_ratio"] < 1.2:
                reasons.append("MULTIPLE_WATERLINES")
            if edge["spatial_support"] < 2:
                reasons.append("WATERLINE_NOT_SPATIALLY_CONSISTENT")
            quality = "LOW_CONFIDENCE" if len(reasons) == 2 else "UNREADABLE"
            line_y = y + int(edge["row"])
            overlay_dir.mkdir(parents=True, exist_ok=True)
            overlay_path = overlay_dir / f"{item['sample_id']}-overlay.png"
            annotated = image.copy()
            cv2.rectangle(annotated, (x, y), (x+w, y+h), (0, 220, 220), 2)
            cv2.line(annotated, (x, line_y), (x+w, line_y),
                     (0, 180, 255) if quality == "LOW_CONFIDENCE" else (0, 0, 255), 2)
            cv2.putText(annotated, f"TEST | {quality} | pixel only", (8, 22),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 0, 0), 2, cv2.LINE_AA)
            if not cv2.imwrite(str(overlay_path), annotated):
                raise ValueError(f"Overlay write failed: {item['sample_id']}")
            rows.append({**item, "quality": quality, "quality_reasons": reasons,
                         "candidate_waterline_y_px": line_y, "edge_metrics": edge,
                         "estimated_height_cm": None, "overlay": str(overlay_path.relative_to(manifest.parent))})
    report = {
        "mode": "TEST", "benchmark_scope": "AUXILIARY_PIXEL_LOCALIZATION_ONLY",
        "experiment_id": "TEST-UTM-SMOKE-R3", "dataset_id": "UTM_Dataset",
        "dataset_source": "https://huggingface.co/datasets/claytonsds/UTM_Dataset",
        "evaluated_at": evaluated_at,
        "algorithm_version": ALGORITHM_VERSION, "frames_total": len(rows),
        "localization_candidates": sum(row["quality"] == "LOW_CONFIDENCE" for row in rows),
        "unreadable": sum(row["quality"] == "UNREADABLE" for row in rows),
        "valid_height_measurements": 0, "mae_cm": None, "rmse_cm": None,
        "frames": rows, "public_alert_eligible": False,
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--overlay-dir", type=Path, required=True)
    parser.add_argument("--evaluated-at", help="ISO-8601 evaluation timestamp supplied by operator")
    args = parser.parse_args()
    report = run(args.manifest, args.output, args.overlay_dir, args.evaluated_at)
    print(json.dumps({key: value for key, value in report.items() if key != "frames"}, indent=2))


if __name__ == "__main__":
    main()
