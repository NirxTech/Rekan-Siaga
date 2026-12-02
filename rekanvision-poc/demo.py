"""Render an inspectable local TEST overlay; no network or public output."""

import argparse
import json
from pathlib import Path

import cv2

from rekanvision_poc import assess


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", type=Path, required=True)
    parser.add_argument("--calibration", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    result = assess(args.image, args.calibration)
    config = json.loads(args.calibration.read_text(encoding="utf-8"))
    frame = cv2.imread(str(args.image))
    x, y, w, h = config["roi"]
    ax, ay, aw, ah = config["anchor_box"]
    cv2.rectangle(frame, (x, y), (x+w, y+h), (0, 220, 220), 2)
    cv2.rectangle(frame, (ax, ay), (ax+aw, ay+ah), (220, 180, 0), 2)
    if "reference_base_cm" in config:
        base_y = int(config["zero_level_y_px"])
        known_y = int(config["known_level_y_px"])
        for mark_y, mark_cm in ((base_y, config["reference_base_cm"]),
                                (known_y, config["reference_base_cm"] + config["known_height_cm"])):
            cv2.line(frame, (ax, mark_y), (ax+aw, mark_y), (200, 0, 200), 2)
            cv2.putText(frame, f'{mark_cm:g} cm', (ax+aw+4, mark_y-4),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.45, (200, 0, 200), 1, cv2.LINE_AA)
    diagnostic_y = result.get("diagnostic_surface_y_px")
    if diagnostic_y is not None:
        color = ((0, 220, 0) if result["quality"] == "VALID" else
                 (0, 180, 255) if result["quality"] == "LOW_CONFIDENCE" else (0, 0, 255))
        cv2.line(frame, (x, diagnostic_y), (x+w, diagnostic_y), color, 2)
    value = result["estimated_height_cm"] if result["quality"] == "VALID" else "N/A"
    label = f'TEST | {result["quality"]} | VALID height {value} cm | {result["calibration_version"]}'
    if result["quality"] == "LOW_CONFIDENCE":
        label = f'TEST | LOW_CONFIDENCE | candidate {result["candidate_height_cm"]} cm (NOT VALID)'
    strip = max(42, min(70, frame.shape[0] // 7))
    canvas = cv2.copyMakeBorder(frame, strip, 0, 0, 0, cv2.BORDER_CONSTANT, value=(20, 20, 20))
    cv2.putText(canvas, label, (8, strip//2), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1, cv2.LINE_AA)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    if not cv2.imwrite(str(args.output), canvas):
        parser.error("Overlay gagal disimpan.")
    print(json.dumps(result, ensure_ascii=False, indent=2))
    print(f"Overlay lokal: {args.output}")


if __name__ == "__main__":
    main()
