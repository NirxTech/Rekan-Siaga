"""Capture a local controlled-test frame; nothing is uploaded or analyzed here."""

import argparse
from datetime import datetime
from pathlib import Path
import time

import cv2


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--camera-index", type=int, default=0)
    parser.add_argument("--output-dir", type=Path, default=Path("captures"))
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument("--interval-seconds", type=float, default=1.0)
    args = parser.parse_args()
    if args.count < 1 or args.count > 100 or args.interval_seconds < 0:
        parser.error("count 1–100 dan interval nonnegatif diperlukan.")
    camera = cv2.VideoCapture(args.camera_index, cv2.CAP_DSHOW)
    if not camera.isOpened():
        raise SystemExit("Kamera lokal tidak tersedia; tidak ada frame yang dibuat.")
    print("TEST ONLY. Capture lokal dari device kamera yang dipilih; sumber Android belum terbukti.")
    try:
        args.output_dir.mkdir(parents=True, exist_ok=True)
        for index in range(args.count):
            ok, frame = camera.read()
            if not ok:
                raise SystemExit("Frame kamera gagal dibaca.")
            name = datetime.now().strftime("test-frame-%Y%m%d-%H%M%S") + f"-{index:03d}.jpg"
            path = args.output_dir / name
            if not cv2.imwrite(str(path), frame):
                raise SystemExit("Frame gagal disimpan.")
            print(f"Saved local TEST frame: {path}")
            if index + 1 < args.count:
                time.sleep(args.interval_seconds)
    finally:
        camera.release()


if __name__ == "__main__":
    main()
