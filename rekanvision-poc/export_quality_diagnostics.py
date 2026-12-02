"""Export auditable TEST gate components from an existing dataset evaluation."""

import argparse
import csv
import json
from pathlib import Path


def diagnostic_row(frame: dict, manifest_dir: Path) -> dict:
    calibration = json.loads((manifest_dir / frame["calibration"]).read_text(encoding="utf-8"))
    metrics = frame["metrics"]
    mark_span_px = calibration["zero_level_y_px"] - calibration["known_level_y_px"]
    known_cm = calibration["known_height_cm"]
    offset = calibration.get("zero_offset_cm", 0)
    reasons = frame["quality_reasons"]
    external = calibration.get("reference_plane") == "EXTERNAL_RULER"
    self_frame = calibration.get("calibration_origin") == "SELF_FRAME"
    return {
        "sample_id": frame["sample_id"], "image": frame["image"],
        "quality": frame["quality"], "quality_reasons": reasons,
        "calibration_version": frame["calibration_version"],
        "calibration_geometry_valid": mark_span_px > 0 and known_cm > 0,
        "calibration_valid_for_measurement": not external and not self_frame and
            not any(reason in reasons for reason in ("MARKER_MISSING_OR_OCCLUDED", "CAMERA_SHIFT",
                                                 "FRAME_GEOMETRY_CHANGED", "OUTSIDE_CALIBRATED_RANGE")),
        "reference_plane": calibration.get("reference_plane"),
        "calibration_origin": calibration.get("calibration_origin"),
        "scale_px_per_cm": round(mark_span_px / known_cm, 3),
        "scale_cm_per_px": round(known_cm / mark_span_px, 6),
        "vertical_orientation": "IMAGE_Y_DOWN_HEIGHT_UP",
        "ruler_base_cm": calibration.get("reference_base_cm", 0),
        "zero_offset_cm": offset,
        "manifest_offset_matches": str(offset) == frame.get("zero_offset_cm"),
        "offset_application": "ruler_cm - zero_offset_cm (once)",
        "blur_laplacian_variance": metrics["laplacian_variance"],
        "blur_threshold": calibration["minimum_laplacian_variance"],
        "blur_gate_pass": "BLUR" not in reasons,
        "edge_contrast": metrics["waterline_edge_contrast"],
        "edge_contrast_threshold": calibration["minimum_edge_contrast"],
        "contrast_gate_pass": metrics["waterline_edge_contrast"] >= calibration["minimum_edge_contrast"],
        "peak_ratio": metrics["waterline_peak_ratio"],
        "peak_ratio_threshold": calibration["minimum_peak_ratio"],
        "second_peak_ratio": metrics["second_peak_ratio"],
        "second_peak_threshold": calibration.get("minimum_second_peak_ratio", 1.2),
        "second_peak_gate_pass": metrics["second_peak_ratio"] >= calibration.get("minimum_second_peak_ratio", 1.2),
        "spatial_support": metrics["spatial_support"],
        "spatial_support_gate_pass": metrics["spatial_support"] >= 2,
        "anchor_match": metrics["anchor_match"],
        "anchor_shift_px": metrics["anchor_shift_px"],
        "confidence_note": "Components only; pipeline defines no aggregate confidence probability.",
        "diagnostic_surface_y_px": frame["diagnostic_surface_y_px"],
        "candidate_height_cm": frame["candidate_height_cm"],
        "estimated_height_cm": frame["estimated_height_cm"],
        "ground_truth_status": frame.get("ground_truth_status"),
        "public_alert_eligible": frame["public_alert_eligible"],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--evaluation", type=Path, required=True)
    parser.add_argument("--manifest-dir", type=Path, required=True)
    parser.add_argument("--output-json", type=Path, required=True)
    parser.add_argument("--output-csv", type=Path, required=True)
    args = parser.parse_args()
    evaluation = json.loads(args.evaluation.read_text(encoding="utf-8"))
    if evaluation.get("mode") != "TEST":
        parser.error("Diagnostic export requires TEST evaluation.")
    rows = [diagnostic_row(frame, args.manifest_dir) for frame in evaluation["frames"]]
    args.output_json.parent.mkdir(parents=True, exist_ok=True)
    args.output_csv.parent.mkdir(parents=True, exist_ok=True)
    args.output_json.write_text(json.dumps({"mode": "TEST", "algorithm_version": evaluation["algorithm_version"],
                                            "frames": rows}, indent=2) + "\n", encoding="utf-8")
    with args.output_csv.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows({**row, "quality_reasons": "|".join(row["quality_reasons"])} for row in rows)
    print(f"Exported {len(rows)} TEST diagnostic rows.")


if __name__ == "__main__":
    main()
