"""Copy one private TEST frame from the RekanSiaga Android app cache via ADB."""

import argparse
from datetime import datetime
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess

import cv2
import numpy as np

PACKAGE = "com.example.rekansiaga"
MAX_BYTES = 12 * 1024 * 1024


def validate_cache_path(value: str) -> str:
    path = PurePosixPath(value)
    if (
        path.is_absolute()
        or len(path.parts) < 2
        or path.parts[0] != "cache"
        or any(part in {".", ".."} for part in path.parts)
        or any(not re.fullmatch(r"[A-Za-z0-9_.-]+", part) for part in path.parts)
    ):
        raise ValueError("Gunakan path relatif cache/ dari aplikasi RekanSiaga.")
    return path.as_posix()


def validate_image(data: bytes) -> str:
    if len(data) < 100 or len(data) > MAX_BYTES:
        raise ValueError("Ukuran frame kosong atau melampaui batas 12 MB.")
    if data.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    raise ValueError("Frame harus berupa JPEG atau PNG.")


def sanitize_image(data: bytes) -> tuple[bytes, str]:
    """Decode/re-encode pixels so camera EXIF, including GPS, never leaves cache."""
    extension = validate_image(data)
    encoded = np.frombuffer(data, dtype=np.uint8)
    # IMREAD_COLOR applies JPEG EXIF orientation before metadata is discarded.
    image = cv2.imdecode(encoded, cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError("Frame JPEG/PNG tidak dapat didekode.")
    format_name = ".jpg" if extension == ".jpg" else ".png"
    params = (
        [cv2.IMWRITE_JPEG_QUALITY, 95, cv2.IMWRITE_JPEG_OPTIMIZE, 1]
        if format_name == ".jpg"
        else [cv2.IMWRITE_PNG_COMPRESSION, 6]
    )
    success, safe_frame = cv2.imencode(format_name, image, params)
    if not success:
        raise ValueError("Frame tidak dapat disanitasi untuk dataset lokal.")
    clean = safe_frame.tobytes()
    if len(clean) > MAX_BYTES:
        raise ValueError("Frame hasil sanitasi melampaui batas 12 MB.")
    return clean, format_name


def parse_capture_time(value: str | None) -> str | None:
    if not value:
        return None
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise ValueError("--captured-at harus berupa timestamp ISO-8601.") from error
    if parsed.tzinfo is None:
        raise ValueError("--captured-at wajib menyertakan offset zona waktu.")
    return parsed.isoformat()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache-path", required=True, help="Path yang ditampilkan pada RekanVision Capture Lab")
    parser.add_argument("--adb-device", help="Serial dari `adb devices` bila beberapa perangkat terhubung")
    parser.add_argument("--captured-at", help="Waktu capture ISO-8601 ber-offset; jangan memakai waktu transfer sebagai pengganti")
    parser.add_argument("--device-label", help="Label perangkat nonunik, tanpa serial atau identitas akun")
    parser.add_argument("--distance-cm", type=float, help="Jarak kamera ke wadah saat capture")
    parser.add_argument("--angle-deg", type=float, help="Sudut kamera relatif pada penanda")
    parser.add_argument("--lighting", help="Catatan kondisi cahaya, maksimal 120 karakter")
    parser.add_argument("--calibration", type=Path, help="Kalibrasi TEST untuk menjalankan pipeline OpenCV langsung")
    parser.add_argument("--ground-truth-cm", type=float, help="Pembacaan penggaris saat capture; memerlukan --calibration")
    args = parser.parse_args()
    captured_at = parse_capture_time(args.captured_at)
    if args.device_label is not None and len(args.device_label) > 80:
        raise SystemExit("Label perangkat maksimal 80 karakter.")
    if args.lighting is not None and len(args.lighting) > 120:
        raise SystemExit("Catatan cahaya maksimal 120 karakter.")
    if args.distance_cm is not None and args.distance_cm <= 0:
        raise SystemExit("Jarak kamera harus lebih besar dari nol.")
    if args.angle_deg is not None and not -90 <= args.angle_deg <= 90:
        raise SystemExit("Sudut kamera harus berada pada rentang -90 sampai 90 derajat.")
    if args.ground_truth_cm is not None and args.ground_truth_cm < 0:
        raise SystemExit("Ground truth penggaris tidak boleh negatif.")
    if args.ground_truth_cm is not None and args.calibration is None:
        raise SystemExit("--ground-truth-cm memerlukan --calibration.")
    remote = validate_cache_path(args.cache_path)
    command = ["adb"]
    if args.adb_device:
        command.extend(["-s", args.adb_device])
    command.extend(["exec-out", "run-as", PACKAGE, "cat", remote])
    result = subprocess.run(command, check=False, capture_output=True)
    if result.returncode != 0:
        raise SystemExit("Tidak dapat membaca cache app. Pastikan build debug terpasang dan path belum dihapus.")
    safe_bytes, extension = sanitize_image(result.stdout)
    output_dir = Path(__file__).resolve().parent / "captures"
    output_dir.mkdir(parents=True, exist_ok=True)
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    destination = output_dir / f"android-test-{stamp}{extension}"
    destination.write_bytes(safe_bytes)
    metadata = {
        "mode": "TEST",
        "source": "ANDROID_CAMERA_APP_CACHE",
        "captured_at": captured_at,
        "retrieved_at": datetime.now().astimezone().isoformat(),
        "device_label": args.device_label,
        "camera_distance_cm": args.distance_cm,
        "camera_angle_deg": args.angle_deg,
        "lighting": args.lighting,
        "ground_truth_cm": args.ground_truth_cm,
        "image_sha256": hashlib.sha256(safe_bytes).hexdigest(),
        "image_metadata": "stripped by pixel decode/re-encode",
        "public_alert_eligible": False,
    }
    sidecar = destination.with_suffix(".json")
    result_payload = {"metadata": metadata}
    if args.calibration:
        from rekanvision_poc import assess

        assessment = assess(destination, args.calibration)
        result_payload["assessment"] = assessment
        if args.ground_truth_cm is not None and assessment["quality"] == "VALID":
            result_payload["absolute_error_cm"] = round(
                abs(assessment["estimated_height_cm"] - args.ground_truth_cm), 2
            )
        else:
            result_payload["absolute_error_cm"] = None
    sidecar.write_text(json.dumps(result_payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Saved private local TEST frame: {destination}")
    print(f"Saved non-sensitive capture/assessment sidecar: {sidecar}")
    print("No network upload performed. Remove the frame when the controlled evaluation is complete.")


if __name__ == "__main__":
    main()
