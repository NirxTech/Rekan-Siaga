"""Create an explicitly synthetic TEST heartbeat/observation/case in dev.

This is an opt-in live acceptance helper. It never prints device credentials,
uses only the public Supabase key from .env.local, and does not retry requests.
Pass the printed event ID and observation time back to safely resume an ambiguous run.
"""
from __future__ import annotations

import argparse
import getpass
import json
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid
from datetime import datetime, timezone
from pathlib import Path


PROJECT_REF = "uiuiouosblyuqgnvfpeh"
FUNCTION = "sentinel-device-ingest"
DEVICE_CODE_PATTERN = re.compile(r"^[A-Z0-9][A-Z0-9_-]{2,63}$")
DEVICE_TOKEN_PATTERN = re.compile(r"^[0-9a-f]{64}$")
UUID_PATTERN = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$", re.I)


def read_local_config(path: Path) -> tuple[str, str]:
    if not path.is_file():
        raise FileNotFoundError(f"Missing local config file: {path}")
    values: dict[str, str] = {}
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        values[key.strip()] = value
    url = values.get("VITE_SUPABASE_URL", "").rstrip("/")
    public_key = values.get("VITE_SUPABASE_PUBLISHABLE_KEY", "")
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme != "https" or parsed.hostname != f"{PROJECT_REF}.supabase.co":
        raise ValueError(".env.local must target the approved rekansiaga-dev project URL")
    if not public_key or "service_role" in public_key.lower() or public_key.startswith("sb_secret_"):
        raise ValueError("A public Supabase publishable/anon key is required in .env.local")
    return url, public_key


def invoke(url: str, public_key: str, payload: dict) -> dict:
    request = urllib.request.Request(
        f"{url}/functions/v1/{FUNCTION}",
        data=json.dumps(payload, separators=(",", ":")).encode("utf-8"),
        headers={
            "apikey": public_key,
            "Authorization": f"Bearer {public_key}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=25) as response:
            result = json.loads(response.read(64_000).decode("utf-8"))
    except urllib.error.HTTPError as error:
        try:
            body = json.loads(error.read(8_000).decode("utf-8", errors="replace"))
            code = body.get("error", {}).get("code", "HTTP_ERROR")
        except (ValueError, AttributeError):
            code = "HTTP_ERROR"
        raise RuntimeError(f"{FUNCTION} rejected the request (HTTP {error.code}, {code})") from None
    except (urllib.error.URLError, TimeoutError) as error:
        raise RuntimeError(f"{FUNCTION} request failed or timed out; outcome may be ambiguous ({type(error).__name__})") from None
    if not isinstance(result, dict):
        raise RuntimeError(f"{FUNCTION} returned an invalid response")
    return result


def expect_rejected(url: str, public_key: str, payload: dict, expected_http: int, expected_code: str) -> None:
    request = urllib.request.Request(
        f"{url}/functions/v1/{FUNCTION}",
        data=json.dumps(payload, separators=(",", ":")).encode("utf-8"),
        headers={
            "apikey": public_key,
            "Authorization": f"Bearer {public_key}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=25):
            pass
    except urllib.error.HTTPError as error:
        try:
            body = json.loads(error.read(8_000).decode("utf-8", errors="replace"))
            code = body.get("error", {}).get("code")
        except (ValueError, AttributeError):
            code = None
        if error.code == expected_http and code == expected_code:
            return
        raise RuntimeError(f"Unexpected rejection (HTTP {error.code}, {code or 'UNKNOWN'})") from None
    except (urllib.error.URLError, TimeoutError) as error:
        raise RuntimeError(f"Rejection probe failed or timed out ({type(error).__name__})") from None
    raise RuntimeError("Invalid credential probe was unexpectedly accepted")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--event-id", help="Reuse a prior event ID to safely resume an ambiguous request")
    parser.add_argument("--observed-at", help="Reuse the prior ISO-8601 observation time with --event-id")
    parser.add_argument("--observation-only", action="store_true", help="Submit only one synthetic TEST observation; do not open a case")
    parser.add_argument("--p4-c7", action="store_true", help="Run the bounded heartbeat + LOW_CONFIDENCE SIMULATED_TEST + internal case workflow")
    parser.add_argument("--case-only", action="store_true", help="Resume only the P4-C7 internal case step for an existing observation")
    parser.add_argument("--observation-id", help="Existing TEST observation UUID required by --case-only")
    args = parser.parse_args()
    if sum(bool(value) for value in (args.p4_c7, args.observation_only, args.case_only)) > 1:
        parser.error("--p4-c7, --observation-only, and --case-only are mutually exclusive")
    if args.case_only and (not args.event_id or not args.observed_at or not args.observation_id):
        parser.error("--case-only requires --event-id, --observed-at, and --observation-id")

    root = Path(__file__).resolve().parents[1]
    url, public_key = read_local_config(root / ".env.local")
    code = input("TEST device code from Admin registration: ").strip().upper()
    if not DEVICE_CODE_PATTERN.fullmatch(code):
        raise ValueError("Device code format is invalid")
    token = getpass.getpass("Device token (hidden; never share it): ").strip()
    if not DEVICE_TOKEN_PATTERN.fullmatch(token):
        raise ValueError("Device token format is invalid")
    event_id = args.event_id or str(uuid.uuid4())
    if not UUID_PATTERN.fullmatch(event_id):
        raise ValueError("Event ID must be a UUID")
    observed_at = args.observed_at or datetime.now(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")
    try:
        parsed_observed_at = datetime.fromisoformat(observed_at.replace("Z", "+00:00"))
    except ValueError:
        raise ValueError("Observation time must be ISO-8601") from None
    if parsed_observed_at.tzinfo is None:
        raise ValueError("Observation time must include a timezone")

    if args.case_only:
        if not UUID_PATTERN.fullmatch(args.observation_id):
            raise ValueError("Observation ID must be a UUID")
        case = invoke(url, public_key, {
            "kind": "case",
            "device_code": code,
            "device_token": token,
            "event_id": event_id,
            "observed_at": observed_at,
            "observation_id": args.observation_id,
            "finding_code": "OBSERVATION_INVALID",
            "summary": "TEST only: P4-C7 LOW_CONFIDENCE simulated observation",
            "details": "Synthetic diagnostic candidate only; no accepted measurement, hazard, or public warning.",
        })
        case_id = case.get("case_id")
        if case.get("mode") != "TEST" or case.get("visibility") != "INTERNAL" or case.get("public_alert_eligible") is not False or not UUID_PATTERN.fullmatch(str(case_id or "")):
            raise RuntimeError("Case response failed the TEST/internal safety contract")
        print(json.dumps({
            "status": "P4_C7_CASE_INGESTED_TEST_INTERNAL",
            "event_id": event_id,
            "observation_id": args.observation_id,
            "case_id": case_id,
            "case_duplicate": case.get("duplicate"),
            "mode": "TEST",
            "visibility": "INTERNAL",
            "public_alert_eligible": False,
        }, ensure_ascii=False, indent=2))
        return 0

    if args.p4_c7:
        missing_credential = {
            "kind": "heartbeat", "device_code": code, "event_id": str(uuid.uuid4()),
            "observed_at": observed_at, "device_state": "ONLINE",
        }
        expect_rejected(url, public_key, missing_credential, 400, "INVALID_INPUT")
        invalid_credential = {**missing_credential, "event_id": str(uuid.uuid4()), "device_token": "0" * 64}
        expect_rejected(url, public_key, invalid_credential, 503, "SERVICE_UNAVAILABLE")

        heartbeat = invoke(url, public_key, {
            "kind": "heartbeat",
            "device_code": code,
            "device_token": token,
            "event_id": str(uuid.uuid4()),
            "observed_at": observed_at,
            "device_state": "ONLINE",
            "battery_percent": None,
            "app_version": "P4-C7-SIMULATED-TEST",
            "connectivity": "WIFI",
            "diagnostics": {"fixture": "SIMULATED_TEST", "bounded_smoke": True},
        })
        if heartbeat.get("mode") != "TEST" or heartbeat.get("visibility") != "INTERNAL" or not UUID_PATTERN.fullmatch(str(heartbeat.get("heartbeat_id") or "")):
            raise RuntimeError("Heartbeat response failed the TEST/internal safety contract")

        print(f"TEST event_id={event_id}; observed_at={observed_at}; LOW_CONFIDENCE has no accepted measurement")
        observation = invoke(url, public_key, {
            "kind": "observation",
            "device_code": code,
            "device_token": token,
            "event_id": event_id,
            "observed_at": observed_at,
            "observation_type": "CAMERA_FRAME",
            "measured_value": None,
            "unit": None,
            "quality_status": "LOW_CONFIDENCE",
            "quality_score": 0.25,
            "quality_reason": "P4-C7 SIMULATED_TEST diagnostic candidate only; no physical camera measurement.",
            "setup_id": "TEST-P4-C7-SMOKE",
            "diagnostic_candidate_value": 4.25,
            "diagnostic_candidate_unit": "cm",
            "metadata": {
                "fixture": "SIMULATED_TEST", "acceptance_test": "P4_C7",
                "synthetic": True, "diagnostic_only": True,
            },
        })
        observation_id = observation.get("observation_id")
        if observation.get("mode") != "TEST" or observation.get("visibility") != "INTERNAL" or observation.get("public_alert_eligible") is not False or not UUID_PATTERN.fullmatch(str(observation_id or "")):
            raise RuntimeError("Observation response failed the TEST/internal safety contract")

        case = invoke(url, public_key, {
            "kind": "case",
            "device_code": code,
            "device_token": token,
            "event_id": event_id,
            "observed_at": observed_at,
            "observation_id": observation_id,
            "finding_code": "OBSERVATION_INVALID",
            "summary": "TEST only: P4-C7 LOW_CONFIDENCE simulated observation",
            "details": "Synthetic diagnostic candidate only; no accepted measurement, hazard, or public warning.",
        })
        case_id = case.get("case_id")
        if case.get("mode") != "TEST" or case.get("visibility") != "INTERNAL" or case.get("public_alert_eligible") is not False or not UUID_PATTERN.fullmatch(str(case_id or "")):
            raise RuntimeError("Case response failed the TEST/internal safety contract")
        print(json.dumps({
            "status": "P4_C7_INGESTED_TEST_INTERNAL",
            "heartbeat_id": heartbeat.get("heartbeat_id"),
            "heartbeat_duplicate": heartbeat.get("duplicate"),
            "event_id": event_id,
            "observation_id": observation_id,
            "observation_duplicate": observation.get("duplicate"),
            "case_id": case_id,
            "case_duplicate": case.get("duplicate"),
            "mode": "TEST",
            "visibility": "INTERNAL",
            "public_alert_eligible": False,
            "accepted_measurement": None,
            "diagnostic_candidate": {"value": 4.25, "unit": "cm"},
        }, ensure_ascii=False, indent=2))
        return 0

    print(f"TEST event_id={event_id}; observed_at={observed_at}; no physical measurement will be submitted")
    observation = invoke(url, public_key, {
        "kind": "observation",
        "device_code": code,
        "device_token": token,
        "event_id": event_id,
        "observed_at": observed_at,
        "observation_type": "CAMERA_FRAME",
        "measured_value": None,
        "unit": None,
        "quality_status": "UNKNOWN",
        "quality_reason": "Synthetic acceptance record; no camera frame or ground-truth measurement was submitted.",
        "metadata": {"acceptance_test": "SENTINEL_E2E", "synthetic": True},
    })
    observation_id = observation.get("observation_id")
    if observation.get("mode") != "TEST" or observation.get("visibility") != "INTERNAL" or observation.get("public_alert_eligible") is not False or not UUID_PATTERN.fullmatch(str(observation_id or "")):
        raise RuntimeError("Observation response failed the TEST/internal safety contract")

    if args.observation_only:
        print(json.dumps({
            "status": "OBSERVATION_INGESTED_TEST_INTERNAL",
            "event_id": event_id,
            "observation_id": observation_id,
            "duplicate": observation.get("duplicate"),
            "mode": "TEST",
            "visibility": "INTERNAL",
            "public_alert_eligible": False,
        }, ensure_ascii=False, indent=2))
        return 0

    case = invoke(url, public_key, {
        "kind": "case",
        "device_code": code,
        "device_token": token,
        "event_id": event_id,
        "observed_at": observed_at,
        "observation_id": observation_id,
        "finding_code": "OBSERVATION_UNKNOWN",
        "summary": "TEST only: Sentinel ingest acceptance, quality unknown",
        "details": "Synthetic test record; no physical measurement and no public alert.",
    })
    case_id = case.get("case_id")
    if case.get("mode") != "TEST" or case.get("visibility") != "INTERNAL" or case.get("public_alert_eligible") is not False or not UUID_PATTERN.fullmatch(str(case_id or "")):
        raise RuntimeError("Case response failed the TEST/internal safety contract")

    print(json.dumps({
        "status": "INGESTED_TEST_INTERNAL",
        "event_id": event_id,
        "observation_id": observation_id,
        "observation_duplicate": observation.get("duplicate"),
        "case_id": case_id,
        "case_duplicate": case.get("duplicate"),
        "mode": "TEST",
        "visibility": "INTERNAL",
        "public_alert_eligible": False,
    }, ensure_ascii=False, indent=2))
    print("Next: review the case in Admin using a real authorized staff session, then refresh Sentinel on Web and Flutter to verify the persisted status/audit.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, ValueError) as error:
        print(str(error), file=sys.stderr)
        raise SystemExit(1)
