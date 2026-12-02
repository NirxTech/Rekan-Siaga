"""Create a TEST calibration from two ruler marks and a stable marker in a real frame."""

import argparse
from datetime import datetime
import json
from pathlib import Path

import cv2
import numpy as np


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", type=Path, required=True)
    parser.add_argument("--roi", type=int, nargs=4, required=True, metavar=("X", "Y", "W", "H"))
    parser.add_argument("--anchor", type=int, nargs=4, required=True, metavar=("X", "Y", "W", "H"))
    parser.add_argument("--zero-y", type=int, required=True)
    parser.add_argument("--known-y", type=int, required=True)
    parser.add_argument("--known-cm", type=float, required=True)
    parser.add_argument("--reference-base-cm", type=float, default=0,
                        help="Nilai cm pada tanda bawah; default 0")
    parser.add_argument("--zero-offset-cm", type=float, default=0,
                        help="Tinggi dasar dalam gelas di atas nol meteran")
    parser.add_argument("--reference-plane", choices=["SAME_PLANE", "EXTERNAL_RULER"], default="SAME_PLANE")
    parser.add_argument("--calibration-origin", choices=["REFERENCE_FRAME", "SELF_FRAME"], default="REFERENCE_FRAME")
    parser.add_argument("--version", required=True)
    parser.add_argument("--setup-id", help="Stable supervised setup identifier")
    parser.add_argument("--calibrated-at", help="Capture time of reference frame, ISO-8601 with timezone")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    image = cv2.imread(str(args.image), cv2.IMREAD_COLOR)
    if image is None:
        parser.error("Frame referensi tidak dapat dibaca.")
    height, width = image.shape[:2]
    x, y, w, h = args.roi
    ax, ay, aw, ah = args.anchor
    if (min(x, y, ax, ay) < 0 or min(w, h, aw, ah) < 10 or
            x + w > width or y + h > height or ax + aw > width or ay + ah > height or
            not 0 <= args.known_y < args.zero_y < height or args.known_cm <= 0 or
            args.reference_base_cm < 0 or args.zero_offset_cm < 0):
        parser.error("Geometri ROI, anchor, atau dua tanda penggaris tidak valid.")
    if not args.version.startswith("TEST-"):
        parser.error("Versi kalibrasi harus dimulai TEST-.")
    if args.setup_id and not args.setup_id.startswith("TEST-"):
        parser.error("setup-id harus dimulai TEST-.")
    if args.calibrated_at:
        try:
            calibrated_at = datetime.fromisoformat(args.calibrated_at.replace("Z", "+00:00"))
        except ValueError:
            parser.error("calibrated-at harus ISO-8601 dengan zona waktu.")
        if calibrated_at.tzinfo is None:
            parser.error("calibrated-at harus memiliki zona waktu.")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    template_path = args.output.with_name(args.output.stem + "-anchor.png")
    marker = cv2.cvtColor(image[ay:ay+ah, ax:ax+aw], cv2.COLOR_BGR2GRAY)
    if float(np.std(marker)) < 12:
        parser.error("Marker terlalu polos; pilih pola yang kontras.")
    if not cv2.imwrite(str(template_path), marker):
        parser.error("Template marker gagal disimpan.")
    config = {
        "calibration_version": args.version, "mode": "TEST", "frame_size": [width, height],
        "setup_id": args.setup_id, "calibrated_at": args.calibrated_at,
        "roi": args.roi, "anchor_box": args.anchor, "anchor_template": template_path.name,
        "zero_level_y_px": args.zero_y, "known_level_y_px": args.known_y,
        "known_height_cm": args.known_cm, "anchor_search_radius_px": 32,
        "reference_base_cm": args.reference_base_cm, "zero_offset_cm": args.zero_offset_cm,
        "reference_plane": args.reference_plane, "calibration_origin": args.calibration_origin,
        "maximum_anchor_shift_px": 5, "minimum_anchor_match": 0.82,
        "minimum_laplacian_variance": 25.0, "minimum_edge_contrast": 8.0,
        "minimum_peak_ratio": 2.5, "minimum_median_intensity": 15,
        "minimum_second_peak_ratio": 1.2,
        "maximum_median_intensity": 240, "maximum_clipped_fraction": 0.65,
    }
    args.output.write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    print(f"TEST calibration saved: {args.output} (scale {args.known_cm / (args.zero_y - args.known_y):.5f} cm/px)")


if __name__ == "__main__":
    main()
