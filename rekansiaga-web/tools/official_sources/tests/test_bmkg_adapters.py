from datetime import datetime, timezone
import json
from pathlib import Path
import unittest

from tools.official_sources.bmkg_adapters import (
    PayloadError,
    cap_state,
    forecast_endpoint,
    parse_cap_alert,
    parse_forecast,
    parse_latest_earthquake,
)


FIXTURES = Path(__file__).parent / "fixtures"


class ForecastAdapterTests(unittest.TestCase):
    def setUp(self) -> None:
        self.payload = json.loads((FIXTURES / "forecast-synthetic.json").read_text(encoding="utf-8"))

    def test_flattens_forecast_and_normalizes_documented_naive_utc(self) -> None:
        forecast = parse_forecast(self.payload, "13.71.01.1001")
        self.assertEqual(forecast.publisher, "Badan Meteorologi, Klimatologi, dan Geofisika (BMKG)")
        self.assertEqual(forecast.data_class, "OFFICIAL")
        self.assertEqual(forecast.adm4, "13.71.01.1001")
        self.assertEqual(len(forecast.points), 2)
        self.assertEqual(forecast.points[0].valid_at, datetime(2030, 2, 1, tzinfo=timezone.utc))
        self.assertEqual(forecast.analysis_at, datetime(2030, 1, 31, 18, tzinfo=timezone.utc))
        self.assertEqual(forecast.points[0].description, "Berawan")

    def test_rejects_region_mismatch_and_url_injection(self) -> None:
        with self.assertRaises(PayloadError):
            parse_forecast(self.payload, "13.71.01.1002")
        with self.assertRaises(PayloadError):
            forecast_endpoint("13.71.01.1001&url=https://evil.invalid")

    def test_rejects_missing_required_forecast_fields_and_naive_capable_non_utc(self) -> None:
        self.payload["data"][0]["cuaca"][0][0].pop("utc_datetime")
        with self.assertRaises(PayloadError):
            parse_forecast(self.payload, "13.71.01.1001")


class EarthquakeAdapterTests(unittest.TestCase):
    def setUp(self) -> None:
        self.payload = json.loads((FIXTURES / "earthquake-synthetic.json").read_text(encoding="utf-8"))

    def test_preserves_official_tsunami_statement_without_interpreting_it(self) -> None:
        event = parse_latest_earthquake(self.payload)
        self.assertEqual(event.data_class, "OFFICIAL")
        self.assertEqual(event.latitude, -0.95)
        self.assertEqual(event.longitude, 100.36)
        self.assertEqual(event.official_tsunami_statement, self.payload["Infogempa"]["gempa"]["Potensi"])
        self.assertFalse(hasattr(event, "tsunami_warning"))
        self.assertEqual(event.content_fingerprint, parse_latest_earthquake(self.payload).content_fingerprint)

    def test_rejects_invalid_coordinate_bounds(self) -> None:
        self.payload["Infogempa"]["gempa"]["Coordinates"] = "91,100"
        with self.assertRaises(PayloadError):
            parse_latest_earthquake(self.payload)


class CapAdapterTests(unittest.TestCase):
    def setUp(self) -> None:
        self.xml = (FIXTURES / "cap-alert-synthetic.xml").read_bytes()
        self.source_url = "https://www.bmkg.go.id/alerts/nowcast/id/TEST_alert.xml"

    def test_retains_cap_values_and_lifecycle(self) -> None:
        alert = parse_cap_alert(self.xml, self.source_url)
        self.assertEqual(alert.data_class, "OFFICIAL")
        self.assertEqual(alert.identifier, "TEST-CAP-2030-0001")
        self.assertEqual(alert.infos[0].severity, "Moderate")
        self.assertEqual(alert.infos[0].areas[0].description, "Area Uji")
        self.assertEqual(cap_state(alert, datetime(2030, 2, 1, 1, tzinfo=timezone.utc)), "ACTIVE")
        self.assertEqual(cap_state(alert, datetime(2030, 2, 1, 3, tzinfo=timezone.utc)), "EXPIRED")

    def test_restricts_test_messages_dtd_size_and_non_bmkg_urls(self) -> None:
        test_xml = self.xml.replace(b"<status>Actual</status>", b"<status>Test</status>")
        test_alert = parse_cap_alert(test_xml, self.source_url)
        self.assertEqual(test_alert.data_class, "TEST")
        self.assertEqual(cap_state(test_alert, datetime(2030, 2, 1, 1, tzinfo=timezone.utc)), "TEST")
        with self.assertRaises(PayloadError):
            parse_cap_alert(b'<!DOCTYPE x [<!ENTITY a "b">]><alert/>', self.source_url)
        with self.assertRaises(PayloadError):
            parse_cap_alert(self.xml + b" " * (2 * 1024 * 1024), self.source_url)
        with self.assertRaises(PayloadError):
            parse_cap_alert(self.xml, "https://attacker.example/alert.xml")

    def test_rejects_invalid_expiry_and_malformed_xml(self) -> None:
        bad_expiry = self.xml.replace(b"2030-02-01T03:00:00Z", b"2030-01-31T23:00:00Z")
        with self.assertRaises(PayloadError):
            parse_cap_alert(bad_expiry, self.source_url)
        with self.assertRaises(PayloadError):
            parse_cap_alert(b"<alert>", self.source_url)


if __name__ == "__main__":
    unittest.main()
