import json
import hashlib
import subprocess
import sys
from datetime import datetime, timezone
import tempfile
import unittest
from pathlib import Path

import cv2
import numpy as np

from rekanvision_poc import assess, observation
from evaluate_dataset import summarize
from pull_android_capture import parse_capture_time, sanitize_image, validate_cache_path, validate_image
from temporal import trend, device_health
from benchmark_localization import run as run_benchmark


class ControlledPocTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.image_path = self.root / "controlled-frame.png"
        self.calibration_path = self.root / "calibration.json"
        self.calibration = {
            "calibration_version": "TEST-CAL-001", "mode": "TEST",
            "roi": [40, 30, 280, 300], "zero_level_y_px": 290,
            "known_level_y_px": 90, "known_height_cm": 100.0,
            "minimum_laplacian_variance": 25.0, "minimum_edge_contrast": 8.0,
            "minimum_peak_ratio": 2.5, "anchor_template": "anchor.png",
            "anchor_box": [50, 40, 24, 24], "anchor_search_radius_px": 32,
            "minimum_anchor_match": 0.82,
        }
        self._write_frame(water_y=190)
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")

    def tearDown(self):
        self.temp.cleanup()

    def _write_frame(self, water_y, blur=False, shift=0):
        frame = np.full((360, 360, 3), 35, dtype=np.uint8)
        frame[water_y:, :, :] = 190
        anchor = np.zeros((24, 24), dtype=np.uint8)
        cv2.rectangle(anchor, (2, 2), (21, 21), 255, 2)
        cv2.line(anchor, (4, 4), (19, 19), 180, 2)
        self.calibration["anchor_box"] = [50, 40, 24, 24]
        self.calibration["anchor_template"] = "anchor.png"
        ax, ay = 50 + shift, 40
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        gray[ay : ay + 24, ax : ax + 24] = anchor
        frame = cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)
        if blur:
            frame = cv2.GaussianBlur(frame, (31, 31), 0)
        cv2.imwrite(str(self.image_path), frame)
        cv2.imwrite(str(self.root / "anchor.png"), anchor)

    def test_controlled_waterline_matches_ground_truth(self):
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "VALID")
        self.assertAlmostEqual(result["estimated_height_cm"], 50.0, delta=1.5)
        self.assertFalse(result["public_alert_eligible"])

    def test_blurred_frame_is_invalid_without_measurement(self):
        self._write_frame(water_y=190, blur=True)
        result = assess(self.image_path, self.calibration_path)
        self.assertNotEqual(result["quality"], "VALID")
        self.assertIn("BLUR", result["quality_reasons"])
        self.assertIsNone(result["estimated_height_cm"])

    def test_shifted_camera_anchor_is_rejected(self):
        self._write_frame(water_y=190, shift=50)
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "INVALID_CALIBRATION")
        self.assertIn("MARKER_MISSING_OR_OCCLUDED", result["quality_reasons"])

    def test_small_camera_shift_is_rejected_even_when_marker_matches(self):
        self._write_frame(water_y=190, shift=12)
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "INVALID_CALIBRATION")
        self.assertIn("CAMERA_SHIFT", result["quality_reasons"])
        self.assertIsNone(result["estimated_height_cm"])

    def test_blank_frame_never_produces_height(self):
        cv2.imwrite(str(self.image_path), np.full((360, 360, 3), 255, np.uint8))
        result = assess(self.image_path, self.calibration_path)
        self.assertNotEqual(result["quality"], "VALID")
        self.assertIsNone(result["estimated_height_cm"])

    def test_dark_frame_never_produces_height(self):
        cv2.imwrite(str(self.image_path), np.zeros((360, 360, 3), np.uint8))
        result = assess(self.image_path, self.calibration_path)
        self.assertNotEqual(result["quality"], "VALID")
        self.assertIn("UNDEREXPOSED", result["quality_reasons"])

    def test_observation_is_test_only_and_idempotent(self):
        result = assess(self.image_path, self.calibration_path)
        first = observation(result, self.image_path, "2026-11-30T10:00:00+07:00", "TEST-S", "TEST-D")
        second = observation(result, self.image_path, "2026-11-30T10:00:00+07:00", "TEST-S", "TEST-D")
        self.assertEqual(first, second)
        self.assertEqual(first["data_class"], "TEST")
        with self.assertRaises(ValueError):
            observation(result, self.image_path, "2026-11-30T10:00:00", "TEST-S", "TEST-D")

    def test_external_ruler_and_temporary_offset_yield_candidate_not_valid_measurement(self):
        self.calibration.update({"roi": [40, 120, 280, 100], "reference_base_cm": 2.0,
                                 "known_height_cm": 8.0, "zero_offset_cm": 1.95,
                                 "reference_plane": "EXTERNAL_RULER", "calibration_origin": "SELF_FRAME"})
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "LOW_CONFIDENCE")
        self.assertIsNone(result["estimated_height_cm"])
        self.assertAlmostEqual(result["candidate_height_cm"], 4.05, delta=0.1)
        self.assertIn("RULER_OUTSIDE_WATER_PLANE", result["quality_reasons"])

    def test_unreadable_frame_keeps_calibration_limit_reasons(self):
        self.calibration.update({"reference_plane": "EXTERNAL_RULER",
                                 "calibration_origin": "SELF_FRAME"})
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        frame = cv2.imread(str(self.image_path))
        frame[250:, :, :] = 35  # A second full-width edge competes with the waterline.
        cv2.imwrite(str(self.image_path), frame)
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "UNREADABLE")
        self.assertIn("MULTIPLE_WATERLINES", result["quality_reasons"])
        self.assertIn("RULER_OUTSIDE_WATER_PLANE", result["quality_reasons"])
        self.assertIn("SELF_REFERENCE_NO_DRIFT_CHECK", result["quality_reasons"])
        self.assertIsNone(result["estimated_height_cm"])

    def test_localized_horizontal_reflection_is_rejected(self):
        frame = cv2.imread(str(self.image_path))
        frame[190:, 135:, :] = 35
        cv2.imwrite(str(self.image_path), frame)
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "UNREADABLE")
        self.assertIn("WATERLINE_NOT_SPATIALLY_CONSISTENT", result["quality_reasons"])

    def test_low_texture_with_strong_spatial_line_is_diagnostic_only(self):
        self.calibration["minimum_laplacian_variance"] = 1000.0
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        result = assess(self.image_path, self.calibration_path)
        self.assertEqual(result["quality"], "LOW_CONFIDENCE")
        self.assertIn("LOW_TEXTURE_ROI", result["quality_reasons"])
        self.assertIsNone(result["estimated_height_cm"])
        self.assertIsNotNone(result["candidate_height_cm"])

    def test_non_test_calibration_is_rejected(self):
        self.calibration["mode"] = "LIVE"
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "TEST"):
            assess(self.image_path, self.calibration_path)

    def test_ground_truth_error_metrics(self):
        mae, rmse = summarize([3.0, -4.0])
        self.assertEqual(mae, 3.5)
        self.assertEqual(rmse, 3.536)

    def test_android_capture_transfer_rejects_paths_outside_app_cache(self):
        self.assertEqual(validate_cache_path("cache/image_picker/frame-01.jpg"), "cache/image_picker/frame-01.jpg")
        for path in ("/data/user/0/frame.jpg", "files/private.jpg", "cache/../files/key", "cache/a/../../x.jpg"):
            with self.subTest(path=path), self.assertRaises(ValueError):
                validate_cache_path(path)

    def test_android_capture_transfer_accepts_only_bounded_jpeg_or_png(self):
        self.assertEqual(validate_image(b"\xff\xd8\xff" + b"0" * 120), ".jpg")
        self.assertEqual(validate_image(b"\x89PNG\r\n\x1a\n" + b"0" * 120), ".png")
        with self.assertRaises(ValueError):
            validate_image(b"not-an-image" + b"0" * 120)

    def test_android_transfer_reencodes_pixels_and_strips_exif_metadata(self):
        frame = cv2.imread(str(self.image_path), cv2.IMREAD_COLOR)
        ok, encoded = cv2.imencode(".jpg", frame)
        self.assertTrue(ok)
        exif_payload = b"Exif\x00\x00GPSLatitude=TEST-GPS"
        exif_segment = b"\xff\xe1" + (len(exif_payload) + 2).to_bytes(2, "big") + exif_payload
        with_exif = encoded.tobytes()[:2] + exif_segment + encoded.tobytes()[2:]
        sanitized, extension = sanitize_image(with_exif)
        self.assertEqual(extension, ".jpg")
        self.assertNotIn(b"Exif", sanitized)
        self.assertNotIn(b"GPSLatitude", sanitized)
        self.assertIsNotNone(cv2.imdecode(np.frombuffer(sanitized, dtype=np.uint8), cv2.IMREAD_COLOR))

    def test_capture_timestamp_requires_timezone_and_is_validated(self):
        self.assertEqual(parse_capture_time(None), None)
        self.assertEqual(parse_capture_time("2026-11-15T10:00:00+07:00"), "2026-11-15T10:00:00+07:00")
        for value in ("not-a-time", "2026-11-15T10:00:00"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                parse_capture_time(value)

    def test_no_quality_gated_reads_has_no_accuracy_claim(self):
        self.assertEqual(summarize([]), (None, None))

    def test_trend_ignores_invalid_reads(self):
        readings = [
            {"quality": "VALID", "observed_at": f"2026-11-30T10:00:0{i}+00:00",
             "measurement": {"value": value}} for i, value in enumerate((1, 1, 3, 3))
        ]
        self.assertEqual(trend(readings), "RISING")
        self.assertEqual(trend(readings[:3]), "INSUFFICIENT_DATA")
        readings.append({"quality": "UNREADABLE", "observed_at": "2026-11-30T10:00:05+00:00", "measurement": {"value": 999}})
        self.assertEqual(trend(readings), "RISING")

    def test_freshness_states_are_separate_from_quality(self):
        now = datetime(2026, 11, 30, 10, 0, 0, tzinfo=timezone.utc)
        self.assertEqual(device_health(None, now), "UNKNOWN")
        self.assertEqual(device_health("2026-11-30T09:59:50Z", now), "ONLINE")
        self.assertEqual(device_health("2026-11-30T09:59:00Z", now), "STALE")
        self.assertEqual(device_health("2026-11-30T09:55:00Z", now), "OFFLINE")

    def test_calibrate_overlay_and_evaluate_cli_integration(self):
        base = Path(__file__).resolve().parent
        calibration = self.root / "created-calibration.json"
        overlay = self.root / "overlay.png"
        manifest = self.root / "manifest.csv"
        report = self.root / "report.json"
        subprocess.run([sys.executable, str(base / "calibrate.py"), "--image", str(self.image_path),
                        "--roi", "40", "30", "280", "300", "--anchor", "50", "40", "24", "24",
                        "--zero-y", "290", "--known-y", "90", "--known-cm", "100",
                        "--version", "TEST-CAL-INTEGRATION", "--output", str(calibration)],
                       check=True, capture_output=True)
        result = assess(self.image_path, calibration)
        self.assertEqual(result["quality"], "VALID")
        subprocess.run([sys.executable, str(base / "demo.py"), "--image", str(self.image_path),
                        "--calibration", str(calibration), "--output", str(overlay)],
                       check=True, capture_output=True)
        self.assertTrue(overlay.is_file())
        manifest.write_text("sample_id,image,ground_truth_cm,ground_truth_status,unit,calibration_version\n"
                            f"S1,{self.image_path.name},50,VERIFIED,cm,TEST-CAL-INTEGRATION\n", encoding="utf-8")
        subprocess.run([sys.executable, str(base / "evaluate_dataset.py"), "--manifest", str(manifest),
                        "--calibration", str(calibration), "--output", str(report)],
                       check=True, capture_output=True)
        evaluation = json.loads(report.read_text(encoding="utf-8"))
        self.assertEqual(evaluation["accuracy_sample_count"], 1)
        self.assertLessEqual(evaluation["mae_cm"], 1.5)

    def test_per_row_calibration_and_unverified_reference_exclude_accuracy(self):
        base = Path(__file__).resolve().parent
        self.calibration.update({"roi": [40, 120, 280, 100], "reference_base_cm": 2.0,
                                 "known_height_cm": 8.0, "zero_offset_cm": 1.95,
                                 "reference_plane": "EXTERNAL_RULER", "calibration_origin": "SELF_FRAME"})
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        manifest = self.root / "unverified.csv"
        report = self.root / "unverified-report.json"
        manifest.write_text("sample_id,image,calibration,ground_truth_cm,ground_truth_status,unit,water_height_reference_cm\n"
                            f"S1,{self.image_path.name},{self.calibration_path.name},4.05,PROVISIONAL,cm,4.05\n", encoding="utf-8")
        subprocess.run([sys.executable, str(base / "evaluate_dataset.py"), "--manifest", str(manifest),
                        "--output", str(report)], check=True, capture_output=True)
        evaluation = json.loads(report.read_text(encoding="utf-8"))
        self.assertEqual(evaluation["frames_total"], 1)
        self.assertEqual(evaluation["valid_frames"], 0)
        self.assertEqual(evaluation["accuracy_sample_count"], 0)
        self.assertEqual(evaluation["ground_truth_frames"], 0)
        self.assertEqual(evaluation["unverified_reference_frames"], 1)
        self.assertIsNone(evaluation["mae_cm"])
        self.assertEqual(evaluation["frames"][0]["quality"], "LOW_CONFIDENCE")

    def test_external_pixel_benchmark_is_deterministic_and_never_returns_cm(self):
        manifest = self.root / "external.csv"
        digest = hashlib.sha256(self.image_path.read_bytes()).hexdigest()
        manifest.write_text("sample_id,image,image_sha256,roi_x,roi_y,roi_w,roi_h,label_cm\n"
                            f"EXT-1,{self.image_path.name},{digest},40,30,280,300,50\n", encoding="utf-8")
        first = run_benchmark(manifest, self.root / "first.json", self.root / "overlay")
        second = run_benchmark(manifest, self.root / "second.json", self.root / "overlay")
        self.assertEqual(first, second)
        self.assertEqual(first["valid_height_measurements"], 0)
        self.assertIsNone(first["frames"][0]["estimated_height_cm"])
        manifest.write_text(manifest.read_text().replace(digest, "0" * 64), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "SHA-256"):
            run_benchmark(manifest, self.root / "bad.json", self.root / "overlay")

    def test_evaluator_rejects_wrong_setup_and_corrupt_image(self):
        base = Path(__file__).resolve().parent
        self.calibration["setup_id"] = "TEST-SETUP-A"
        self.calibration_path.write_text(json.dumps(self.calibration), encoding="utf-8")
        digest = hashlib.sha256(self.image_path.read_bytes()).hexdigest()
        manifest = self.root / "checked.csv"
        output = self.root / "checked.json"
        def evaluate() -> subprocess.CompletedProcess:
            return subprocess.run([sys.executable, str(base / "evaluate_dataset.py"),
                                   "--manifest", str(manifest), "--calibration", str(self.calibration_path),
                                   "--output", str(output)], capture_output=True, text=True)
        manifest.write_text("sample_id,image,image_sha256,camera_setup_id,ground_truth_cm,ground_truth_status\n"
                            f"S1,{self.image_path.name},{digest},TEST-SETUP-B,50,VERIFIED\n", encoding="utf-8")
        wrong_setup = evaluate()
        self.assertNotEqual(wrong_setup.returncode, 0)
        self.assertIn("Setup ID", wrong_setup.stderr)
        manifest.write_text(manifest.read_text().replace("TEST-SETUP-B", "TEST-SETUP-A")
                            .replace(digest, "0" * 64), encoding="utf-8")
        corrupt_hash = evaluate()
        self.assertNotEqual(corrupt_hash.returncode, 0)
        self.assertIn("SHA-256", corrupt_hash.stderr)


if __name__ == "__main__":
    unittest.main()
