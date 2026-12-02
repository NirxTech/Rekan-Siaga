"""Controlled, local-only RekanVision water-level measurement PoC.

Outputs measurements and quality gates only. It never assigns hazard levels,
publishes alerts, sends frames, or writes to a remote service.
"""

from __future__ import annotations

import argparse
from datetime import datetime
import hashlib
import json
from pathlib import Path
from typing import Any

import cv2
import numpy as np

ALGORITHM_VERSION = "P3-R5.0"


def waterline_profile(roi: np.ndarray, minimum_edge_contrast: float = 8.0) -> dict[str, float | int]:
    """Shared horizontal-edge localization; rows are relative to the supplied ROI."""
    profile = roi.astype(np.float32).mean(axis=1)
    row_delta = np.abs(np.diff(profile))
    if row_delta.size >= 3:
        row_delta = np.convolve(row_delta, np.ones(3, dtype=np.float32) / 3, mode="same")
    peak_index = int(np.argmax(row_delta))
    contrast = float(row_delta[peak_index])
    background = float(np.median(row_delta))
    competing = row_delta.copy()
    competing[max(0, peak_index - 4):min(len(competing), peak_index + 5)] = 0
    support = 0
    for band in np.array_split(roi, 3, axis=1):
        band_delta = np.abs(np.diff(band.astype(np.float32).mean(axis=1)))
        if band_delta.size >= 3:
            band_delta = np.convolve(band_delta, np.ones(3, dtype=np.float32) / 3, mode="same")
        near = float(band_delta[max(0, peak_index - 10):min(len(band_delta), peak_index + 11)].max())
        if near >= minimum_edge_contrast and near >= 0.5 * float(band_delta.max()):
            support += 1
    return {
        "row": peak_index + 1,
        "contrast": contrast,
        "peak_ratio": contrast / max(background, 1.0),
        "second_peak_ratio": contrast / max(float(competing.max()), 1.0),
        "spatial_support": support,
    }


def assess(image_path: Path, calibration_path: Path) -> dict[str, Any]:
    calibration = json.loads(calibration_path.read_text(encoding="utf-8"))
    image = cv2.imread(str(image_path), cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError("Image tidak dapat dibaca.")

    height, width = image.shape[:2]
    x, y, roi_width, roi_height = calibration["roi"]
    if min(x, y) < 0 or min(roi_width, roi_height) < 10 or x + roi_width > width or y + roi_height > height:
        raise ValueError("ROI kalibrasi berada di luar frame.")
    if calibration.get("mode") != "TEST":
        raise ValueError("PoC hanya menerima kalibrasi berlabel TEST.")

    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    roi = gray[y : y + roi_height, x : x + roi_width]
    laplacian_variance = float(cv2.Laplacian(roi, cv2.CV_64F).var())
    anchor_score, anchor_shift = _anchor_match(image, calibration, calibration_path.parent)
    edge = waterline_profile(roi, calibration["minimum_edge_contrast"])
    edge_contrast = float(edge["contrast"])
    peak_ratio = float(edge["peak_ratio"])
    second_peak_ratio = float(edge["second_peak_ratio"])
    spatial_support = int(edge["spatial_support"])
    surface_y = y + int(edge["row"])

    reasons = []
    exposure = float(np.median(roi))
    clipped_fraction = float(np.mean((roi <= 5) | (roi >= 250)))
    if exposure < calibration.get("minimum_median_intensity", 15):
        reasons.append("UNDEREXPOSED")
    if exposure > calibration.get("maximum_median_intensity", 240):
        reasons.append("OVEREXPOSED")
    if clipped_fraction > calibration.get("maximum_clipped_fraction", 0.65):
        reasons.append("CLIPPED_EXPOSURE")
    low_texture = laplacian_variance < calibration["minimum_laplacian_variance"]
    strong_line = (edge_contrast >= 2 * calibration["minimum_edge_contrast"] and
                   second_peak_ratio >= calibration.get("minimum_second_peak_ratio", 1.2) and
                   spatial_support >= 2)
    if low_texture:
        reasons.append("LOW_TEXTURE_ROI" if strong_line else "BLUR")
    marker_valid = anchor_score >= calibration["minimum_anchor_match"]
    if not marker_valid:
        reasons.append("MARKER_MISSING_OR_OCCLUDED")
    elif anchor_shift > calibration.get("maximum_anchor_shift_px", 5):
        reasons.append("CAMERA_SHIFT")
    if edge_contrast < calibration["minimum_edge_contrast"]:
        reasons.append("LOW_WATERLINE_CONTRAST")
    if peak_ratio < calibration["minimum_peak_ratio"]:
        reasons.append("AMBIGUOUS_WATERLINE")
    if second_peak_ratio < calibration.get("minimum_second_peak_ratio", 1.2):
        reasons.append("MULTIPLE_WATERLINES")
    if spatial_support < 2:
        reasons.append("WATERLINE_NOT_SPATIALLY_CONSISTENT")
    zero_y = float(calibration["zero_level_y_px"])
    known_y = float(calibration["known_level_y_px"])
    known_cm = float(calibration["known_height_cm"])
    if zero_y <= known_y or known_cm <= 0 or not (0 <= known_y < zero_y < height):
        raise ValueError("Titik kalibrasi ketinggian tidak valid.")
    if calibration.get("frame_size") and calibration["frame_size"] != [width, height]:
        reasons.append("FRAME_GEOMETRY_CHANGED")
    reference_base_cm = float(calibration.get("reference_base_cm", 0))
    zero_offset_cm = float(calibration.get("zero_offset_cm", 0))
    ruler_cm = reference_base_cm + known_cm * (zero_y - surface_y) / (zero_y - known_y)
    measured_cm = ruler_cm - zero_offset_cm
    if ruler_cm < reference_base_cm - 0.5 or ruler_cm > reference_base_cm + known_cm + 0.5 or measured_cm < 0:
        reasons.append("OUTSIDE_CALIBRATED_RANGE")
    if calibration.get("reference_plane") == "EXTERNAL_RULER":
        reasons.append("RULER_OUTSIDE_WATER_PLANE")
    if calibration.get("calibration_origin") == "SELF_FRAME":
        reasons.append("SELF_REFERENCE_NO_DRIFT_CHECK")

    if any(reason in reasons for reason in ("MARKER_MISSING_OR_OCCLUDED", "CAMERA_SHIFT", "FRAME_GEOMETRY_CHANGED")):
        quality = "INVALID_CALIBRATION"
    elif any(reason in reasons for reason in ("UNDEREXPOSED", "OVEREXPOSED", "CLIPPED_EXPOSURE", "BLUR", "LOW_WATERLINE_CONTRAST", "AMBIGUOUS_WATERLINE", "MULTIPLE_WATERLINES", "WATERLINE_NOT_SPATIALLY_CONSISTENT", "OUTSIDE_CALIBRATED_RANGE")):
        quality = "UNREADABLE"
    elif any(reason in reasons for reason in ("LOW_TEXTURE_ROI", "RULER_OUTSIDE_WATER_PLANE",
                                              "SELF_REFERENCE_NO_DRIFT_CHECK")):
        quality = "LOW_CONFIDENCE"
    else:
        quality = "VALID"
    return {
        "mode": "TEST",
        "algorithm_version": ALGORITHM_VERSION,
        "source": "LOCAL_IMAGE",
        "image_name": image_path.name,
        "calibration_version": calibration["calibration_version"],
        "quality": quality,
        "quality_reasons": reasons,
        "surface_y_px": surface_y if quality == "VALID" else None,
        "estimated_height_cm": round(measured_cm, 2) if quality == "VALID" else None,
        "candidate_surface_y_px": surface_y if quality in ("VALID", "LOW_CONFIDENCE") else None,
        "diagnostic_surface_y_px": surface_y,
        "candidate_height_cm": round(measured_cm, 2) if quality in ("VALID", "LOW_CONFIDENCE") else None,
        "candidate_ruler_level_cm": round(ruler_cm, 2) if quality in ("VALID", "LOW_CONFIDENCE") else None,
        "metrics": {
            "laplacian_variance": round(laplacian_variance, 3),
            "anchor_match": round(anchor_score, 4),
            "anchor_shift_px": round(anchor_shift, 2),
            "median_intensity": round(exposure, 2),
            "clipped_fraction": round(clipped_fraction, 4),
            "waterline_edge_contrast": round(edge_contrast, 3),
            "waterline_peak_ratio": round(peak_ratio, 3),
            "second_peak_ratio": round(second_peak_ratio, 3),
            "spatial_support": spatial_support,
        },
        "public_alert_eligible": False,
    }


def _anchor_match(image: np.ndarray, calibration: dict[str, Any], base: Path) -> tuple[float, float]:
    anchor_path = base / calibration["anchor_template"]
    template = cv2.imread(str(anchor_path), cv2.IMREAD_GRAYSCALE)
    if template is None:
        raise ValueError("Template anchor kalibrasi tidak ditemukan.")
    ax, ay, aw, ah = calibration["anchor_box"]
    if template.shape[1] != aw or template.shape[0] != ah:
        raise ValueError("Ukuran template anchor tidak sesuai dengan anchor_box.")
    radius = int(calibration["anchor_search_radius_px"])
    height, width = image.shape[:2]
    left, top = max(0, ax - radius), max(0, ay - radius)
    right, bottom = min(width, ax + aw + radius), min(height, ay + ah + radius)
    search = cv2.cvtColor(image[top:bottom, left:right], cv2.COLOR_BGR2GRAY)
    if search.shape[0] < ah or search.shape[1] < aw:
        return 0.0, float("inf")
    response = cv2.matchTemplate(search, template, cv2.TM_CCOEFF_NORMED)
    _, maximum, _, location = cv2.minMaxLoc(response)
    shift = float(np.hypot(left + location[0] - ax, top + location[1] - ay))
    return float(maximum), shift


def observation(result: dict[str, Any], image_path: Path, observed_at: str,
                station_id: str, device_id: str) -> dict[str, Any]:
    """Create a local TEST DTO only when the operator supplies capture time."""
    parsed = datetime.fromisoformat(observed_at.replace("Z", "+00:00"))
    if parsed.tzinfo is None:
        raise ValueError("observed_at memerlukan offset zona waktu.")
    if not station_id.startswith("TEST-") or not device_id.startswith("TEST-"):
        raise ValueError("ID station/device harus bernamespace TEST-.")
    digest = hashlib.sha256(image_path.read_bytes() + result["calibration_version"].encode() + parsed.isoformat().encode()).hexdigest()
    key = f"test-{digest[:32]}"
    return {
        "observation_id": f"TEST-OBS-{digest[:24]}", "data_class": "TEST",
        "station_id": station_id, "device_id": device_id,
        "observed_at": parsed.isoformat(),
        "measurement": {"kind": "water_height", "value": result["estimated_height_cm"], "unit": "cm"},
        "calibration_version": result["calibration_version"],
        "quality": result["quality"], "quality_reasons": result["quality_reasons"],
        "idempotency_key": key, "public_alert_eligible": False,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", type=Path, required=True)
    parser.add_argument("--calibration", type=Path, required=True)
    parser.add_argument("--output", type=Path, help="File JSON lokal (opsional).")
    parser.add_argument("--observed-at", help="Waktu capture ISO-8601 dengan offset; wajib untuk DTO observasi")
    parser.add_argument("--station-id", default="TEST-STATION-01")
    parser.add_argument("--device-id", default="TEST-CAM-01")
    args = parser.parse_args()
    result = assess(args.image, args.calibration)
    if args.observed_at:
        result["observation"] = observation(result, args.image, args.observed_at, args.station_id, args.device_id)
    encoded = json.dumps(result, ensure_ascii=False, indent=2)
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(encoded + "\n", encoding="utf-8")
    print(encoded)


if __name__ == "__main__":
    main()
