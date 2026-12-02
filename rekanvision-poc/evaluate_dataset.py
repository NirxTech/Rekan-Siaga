"""Evaluate local PoC frames against hand-measured ground truth (TEST only)."""

import argparse
import csv
from datetime import datetime
import hashlib
import json
import math
from pathlib import Path

from rekanvision_poc import ALGORITHM_VERSION, assess


def summarize(errors: list[float]) -> tuple[float | None, float | None]:
    mae = sum(abs(error) for error in errors) / len(errors) if errors else None
    rmse = math.sqrt(sum(error * error for error in errors) / len(errors)) if errors else None
    return (round(mae, 3) if mae is not None else None,
            round(rmse, 3) if rmse is not None else None)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, required=True, help="CSV: image,ground_truth_cm")
    parser.add_argument("--calibration", type=Path, help="Default calibration; rows may override with calibration path")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--experiment-id", default="TEST-LOCAL-EVALUATION")
    parser.add_argument("--dataset-id")
    parser.add_argument("--evaluated-at", help="ISO-8601 with timezone; supplied by operator")
    args = parser.parse_args()
    if args.evaluated_at:
        try:
            parsed_time = datetime.fromisoformat(args.evaluated_at.replace("Z", "+00:00"))
        except ValueError:
            parser.error("evaluated-at harus ISO-8601 dengan zona waktu.")
        if parsed_time.tzinfo is None:
            parser.error("evaluated-at harus memiliki zona waktu.")
    rows = []
    errors = []
    with args.manifest.open(newline="", encoding="utf-8") as manifest:
        for item in csv.DictReader(manifest):
            image_path = args.manifest.parent / item["image"]
            if item.get("image_sha256") and hashlib.sha256(image_path.read_bytes()).hexdigest().lower() != item["image_sha256"].lower():
                raise ValueError(f"SHA-256 mismatch: {item.get('sample_id')}")
            if item.get("unit") and item["unit"] != "cm":
                raise ValueError("Manifest hanya menerima ground truth dalam cm.")
            truth_text = item.get("ground_truth_cm", "").strip()
            ground_truth = float(truth_text) if truth_text else None
            if ground_truth is not None and (not math.isfinite(ground_truth) or ground_truth < 0):
                raise ValueError("Ground truth harus angka cm nonnegatif dan terbatas.")
            calibration_path = (args.manifest.parent / item["calibration"] if item.get("calibration")
                                else args.calibration)
            if calibration_path is None:
                raise ValueError("Setiap row memerlukan calibration atau --calibration.")
            result = assess(image_path, calibration_path)
            if item.get("calibration_version") and item["calibration_version"] != result["calibration_version"]:
                raise ValueError("Versi kalibrasi manifest tidak cocok.")
            calibration = json.loads(calibration_path.read_text(encoding="utf-8"))
            if (calibration.get("setup_id") and item.get("camera_setup_id") and
                    calibration["setup_id"] != item["camera_setup_id"]):
                raise ValueError("Setup ID manifest tidak cocok dengan kalibrasi.")
            truth_verified = item.get("ground_truth_status") == "VERIFIED"
            row = {**item, **result, "ground_truth_cm": ground_truth,
                   "ground_truth_eligible": truth_verified and ground_truth is not None}
            if result["quality"] == "VALID" and row["ground_truth_eligible"]:
                error = result["estimated_height_cm"] - ground_truth
                row["absolute_error_cm"] = round(abs(error), 2)
                errors.append(error)
            else:
                row["absolute_error_cm"] = None
            rows.append(row)
    mae, rmse = summarize(errors)
    report = {
        "mode": "TEST",
        "experiment_id": args.experiment_id,
        "dataset_id": args.dataset_id,
        "algorithm_version": ALGORITHM_VERSION,
        "evaluated_at": args.evaluated_at,
        "frames_total": len(rows),
        "valid_frames": sum(row["quality"] == "VALID" for row in rows),
        "invalid_frames": sum(row["quality"] != "VALID" for row in rows),
        "ground_truth_frames": sum(row["ground_truth_eligible"] for row in rows),
        "unverified_reference_frames": sum(row["ground_truth_cm"] is not None and not row["ground_truth_eligible"] for row in rows),
        "quality_counts": {status: sum(row["quality"] == status for row in rows)
                           for status in ("VALID", "LOW_CONFIDENCE", "INVALID_CALIBRATION", "UNREADABLE")},
        "accuracy_sample_count": len(errors),
        "valid_read_rate": sum(row["quality"] == "VALID" for row in rows) / len(rows) if rows else None,
        "mae_cm": mae,
        "rmse_cm": rmse,
        "frames": rows,
        "public_alert_eligible": False,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({key: report[key] for key in report if key != "frames"}, indent=2))


if __name__ == "__main__":
    main()
