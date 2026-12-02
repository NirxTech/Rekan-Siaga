"""Strict BMKG payload parsers for local contract tests.

This module performs no network requests, persistence, classification, or alert
publication. It preserves source statements and timestamps for a later,
server-side adapter integration.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timezone
from hashlib import sha256
import json
import re
from typing import Any
from urllib.parse import urlparse
import xml.etree.ElementTree as ET


BMKG_FORECAST_ENDPOINT = "https://api.bmkg.go.id/publik/prakiraan-cuaca"
BMKG_EARTHQUAKE_ENDPOINT = "https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json"
BMKG_CAP_HOSTS = frozenset({"bmkg.go.id", "www.bmkg.go.id"})
MAX_CAP_BYTES = 2 * 1024 * 1024
ADM4_PATTERN = re.compile(r"^\d{2}\.\d{2}\.\d{2}\.\d{4}$")


class PayloadError(ValueError):
    """Input does not match the documented source contract."""


def forecast_endpoint(adm4: str) -> str:
    """Build the fixed BMKG URL from a validated Kemendagri ADM4 code."""
    if not ADM4_PATTERN.fullmatch(adm4):
        raise PayloadError("ADM4 must use the documented NN.NN.NN.NNNN format")
    return f"{BMKG_FORECAST_ENDPOINT}?adm4={adm4}"


def _mapping(value: Any, field: str) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise PayloadError(f"{field} must be an object")
    return value


def _text(value: Any, field: str, *, required: bool = True) -> str | None:
    if (value is None or isinstance(value, str) and not value.strip()) and not required:
        return None
    if not isinstance(value, str) or not value.strip():
        raise PayloadError(f"{field} must be a non-empty string")
    return value.strip()


def _number(value: Any, field: str, *, required: bool = False) -> float | None:
    if value is None and not required:
        return None
    if isinstance(value, bool):
        raise PayloadError(f"{field} must be numeric")
    try:
        result = float(value)
    except (TypeError, ValueError) as exc:
        raise PayloadError(f"{field} must be numeric") from exc
    if result != result or result in (float("inf"), float("-inf")):
        raise PayloadError(f"{field} must be finite")
    return result


def _timestamp(
    value: Any,
    field: str,
    *,
    required: bool = True,
    assume_utc: bool = False,
) -> datetime | None:
    text = _text(value, field, required=required)
    if text is None:
        return None
    normalized = text[:-1] + "+00:00" if text.endswith("Z") else text
    try:
        parsed = datetime.fromisoformat(normalized)
    except ValueError as exc:
        raise PayloadError(f"{field} must be ISO-8601") from exc
    if parsed.tzinfo is None and assume_utc:
        parsed = parsed.replace(tzinfo=timezone.utc)
    if parsed.tzinfo is None or parsed.utcoffset() is None:
        raise PayloadError(f"{field} must include a timezone")
    return parsed.astimezone(timezone.utc)


@dataclass(frozen=True)
class ForecastPoint:
    valid_at: datetime
    local_datetime: str | None
    description: str
    temperature_c: float | None
    humidity_percent: float | None
    wind_kmh: float | None
    wind_direction: str | None
    visibility_text: str | None


@dataclass(frozen=True)
class ForecastDocument:
    publisher: str
    source_url: str
    adm4: str
    location_name: str
    timezone_name: str | None
    analysis_at: datetime
    points: tuple[ForecastPoint, ...]
    data_class: str = "OFFICIAL"


def parse_forecast(payload: str | bytes | dict[str, Any], adm4: str) -> ForecastDocument:
    """Parse the documented BMKG 3-day, 3-hourly forecast JSON contract."""
    forecast_endpoint(adm4)
    try:
        root = json.loads(payload) if isinstance(payload, (str, bytes)) else payload
    except (json.JSONDecodeError, UnicodeDecodeError) as exc:
        raise PayloadError("forecast response is not valid JSON") from exc
    root = _mapping(root, "root")
    location = _mapping(root.get("lokasi"), "lokasi")
    actual_adm4 = _text(location.get("adm4"), "lokasi.adm4")
    if actual_adm4 != adm4:
        raise PayloadError("response ADM4 does not match the requested region")
    blocks = root.get("data")
    if not isinstance(blocks, list) or not blocks:
        raise PayloadError("data must contain at least one forecast block")

    flattened: list[dict[str, Any]] = []
    for block in blocks:
        block = _mapping(block, "data[]")
        days = block.get("cuaca")
        if not isinstance(days, list):
            raise PayloadError("data[].cuaca must be a list")
        for day in days:
            if not isinstance(day, list):
                raise PayloadError("each cuaca day must be a list")
            for item in day:
                flattened.append(_mapping(item, "cuaca[][]"))
    if not flattened:
        raise PayloadError("forecast has no time points")

    points: list[ForecastPoint] = []
    analysis_times: list[datetime] = []
    for index, item in enumerate(flattened):
        # BMKG documents these two fields as UTC, while their example payload
        # omits a trailing Z/offset. Treat those documented fields as UTC only.
        valid_at = _timestamp(item.get("utc_datetime"), f"forecast[{index}].utc_datetime", assume_utc=True)
        analysis_at = _timestamp(item.get("analysis_date"), f"forecast[{index}].analysis_date", assume_utc=True)
        description = _text(item.get("weather_desc"), f"forecast[{index}].weather_desc")
        points.append(ForecastPoint(
            valid_at=valid_at,  # type: ignore[arg-type]
            local_datetime=_text(item.get("local_datetime"), f"forecast[{index}].local_datetime", required=False),
            description=description,  # type: ignore[arg-type]
            temperature_c=_number(item.get("t"), f"forecast[{index}].t"),
            humidity_percent=_number(item.get("hu"), f"forecast[{index}].hu"),
            wind_kmh=_number(item.get("ws"), f"forecast[{index}].ws"),
            wind_direction=_text(item.get("wd"), f"forecast[{index}].wd", required=False),
            visibility_text=_text(item.get("vs_text"), f"forecast[{index}].vs_text", required=False),
        ))
        analysis_times.append(analysis_at)  # type: ignore[arg-type]

    return ForecastDocument(
        publisher="Badan Meteorologi, Klimatologi, dan Geofisika (BMKG)",
        source_url=forecast_endpoint(adm4),
        adm4=adm4,
        location_name=" / ".join(filter(None, (
            _text(location.get("desa"), "lokasi.desa", required=False),
            _text(location.get("kecamatan"), "lokasi.kecamatan", required=False),
            _text(location.get("kotkab"), "lokasi.kotkab", required=False),
            _text(location.get("provinsi"), "lokasi.provinsi", required=False),
        ))) or adm4,
        timezone_name=_text(location.get("timezone"), "lokasi.timezone", required=False),
        analysis_at=max(analysis_times),
        points=tuple(points),
    )


@dataclass(frozen=True)
class EarthquakeDocument:
    publisher: str
    source_url: str
    event_time: datetime
    latitude: float
    longitude: float
    magnitude: float
    depth_text: str
    region_description: str
    official_tsunami_statement: str | None
    felt_description: str | None
    upstream_event_id: str | None
    content_fingerprint: str
    data_class: str = "OFFICIAL"


def parse_latest_earthquake(payload: str | bytes | dict[str, Any]) -> EarthquakeDocument:
    """Normalize BMKG's latest-earthquake JSON without inferring tsunami state."""
    try:
        root = json.loads(payload) if isinstance(payload, (str, bytes)) else payload
    except (json.JSONDecodeError, UnicodeDecodeError) as exc:
        raise PayloadError("earthquake response is not valid JSON") from exc
    root = _mapping(root, "root")
    info = _mapping(root.get("Infogempa"), "Infogempa")
    event = _mapping(info.get("gempa"), "Infogempa.gempa")
    event_time = _timestamp(event.get("DateTime"), "gempa.DateTime")
    coords = _text(event.get("Coordinates"), "gempa.Coordinates")
    parts = [part.strip() for part in coords.split(",")]  # BMKG JSON order is latitude,longitude.
    if len(parts) != 2:
        raise PayloadError("gempa.Coordinates must contain latitude,longitude")
    latitude = _number(parts[0], "gempa.Coordinates.latitude", required=True)
    longitude = _number(parts[1], "gempa.Coordinates.longitude", required=True)
    if not -90 <= latitude <= 90 or not -180 <= longitude <= 180:
        raise PayloadError("earthquake coordinates are outside valid bounds")
    magnitude = _number(event.get("Magnitude"), "gempa.Magnitude", required=True)
    if magnitude < 0 or magnitude > 10:
        raise PayloadError("magnitude is outside the supported physical range")

    normalized_identity = "|".join((
        event_time.isoformat(), f"{latitude:.5f}", f"{longitude:.5f}", f"{magnitude:.1f}"
    ))
    digest = sha256(normalized_identity.encode("utf-8")).hexdigest()
    return EarthquakeDocument(
        publisher="Badan Meteorologi, Klimatologi, dan Geofisika (BMKG)",
        source_url=BMKG_EARTHQUAKE_ENDPOINT,
        event_time=event_time,  # type: ignore[arg-type]
        latitude=latitude,  # type: ignore[arg-type]
        longitude=longitude,  # type: ignore[arg-type]
        magnitude=magnitude,  # type: ignore[arg-type]
        depth_text=_text(event.get("Kedalaman"), "gempa.Kedalaman"),  # type: ignore[arg-type]
        region_description=_text(event.get("Wilayah"), "gempa.Wilayah"),  # type: ignore[arg-type]
        official_tsunami_statement=_text(event.get("Potensi"), "gempa.Potensi", required=False),
        felt_description=_text(event.get("Dirasakan"), "gempa.Dirasakan", required=False),
        upstream_event_id=_text(event.get("event_id"), "gempa.event_id", required=False),
        content_fingerprint=digest,
    )


def _local_name(element: ET.Element) -> str:
    return element.tag.rsplit("}", 1)[-1]


def _children(element: ET.Element, name: str) -> list[ET.Element]:
    return [child for child in element if _local_name(child) == name]


def _child_text(element: ET.Element, name: str, *, required: bool = True) -> str | None:
    candidates = _children(element, name)
    if not candidates:
        if required:
            raise PayloadError(f"CAP field {name} is required")
        return None
    return _text(candidates[0].text, f"CAP.{name}", required=required)


def _bmkg_https_url(value: str, field: str) -> str:
    parsed = urlparse(value)
    if parsed.scheme != "https" or parsed.hostname not in BMKG_CAP_HOSTS or parsed.username or parsed.password:
        raise PayloadError(f"{field} must be an HTTPS BMKG URL")
    return value


@dataclass(frozen=True)
class CapArea:
    description: str | None
    polygons: tuple[str, ...]


@dataclass(frozen=True)
class CapInfo:
    language: str | None
    category: tuple[str, ...]
    event: str | None
    urgency: str | None
    severity: str | None
    certainty: str | None
    headline: str | None
    description: str | None
    effective: datetime | None
    expires: datetime | None
    areas: tuple[CapArea, ...]


@dataclass(frozen=True)
class CapAlert:
    publisher: str
    source_url: str
    identifier: str
    sender: str
    sent: datetime
    status: str
    message_type: str
    scope: str
    references: tuple[str, ...]
    infos: tuple[CapInfo, ...]
    data_class: str


def parse_cap_alert(xml_payload: str | bytes, source_url: str) -> CapAlert:
    """Parse one CAP 1.2 alert with bounded size and DTD/entity rejection."""
    source_url = _bmkg_https_url(source_url, "source_url")
    raw = xml_payload.encode("utf-8") if isinstance(xml_payload, str) else xml_payload
    if len(raw) > MAX_CAP_BYTES:
        raise PayloadError("CAP document exceeds the 2 MiB limit")
    upper = raw.upper()
    if b"<!DOCTYPE" in upper or b"<!ENTITY" in upper:
        raise PayloadError("DTD and entity declarations are not accepted")
    try:
        root = ET.fromstring(raw)
    except ET.ParseError as exc:
        raise PayloadError("CAP document is malformed XML") from exc
    if _local_name(root) != "alert":
        raise PayloadError("CAP root element must be alert")

    identifier = _child_text(root, "identifier")
    sender = _child_text(root, "sender")
    sent = _timestamp(_child_text(root, "sent"), "CAP.sent")
    status = _child_text(root, "status")
    message_type = _child_text(root, "msgType")
    scope = _child_text(root, "scope")
    references_text = _child_text(root, "references", required=False)
    infos: list[CapInfo] = []
    for info in _children(root, "info"):
        categories = tuple((node.text or "").strip() for node in _children(info, "category"))
        areas: list[CapArea] = []
        for area in _children(info, "area"):
            areas.append(CapArea(
                description=_child_text(area, "areaDesc", required=False),
                polygons=tuple((node.text or "").strip() for node in _children(area, "polygon")),
            ))
        effective = _timestamp(_child_text(info, "effective", required=False), "CAP.effective", required=False)
        expires = _timestamp(_child_text(info, "expires", required=False), "CAP.expires", required=False)
        if effective and expires and expires <= effective:
            raise PayloadError("CAP expires must be later than effective")
        infos.append(CapInfo(
            language=_child_text(info, "language", required=False),
            category=categories,
            event=_child_text(info, "event", required=False),
            urgency=_child_text(info, "urgency", required=False),
            severity=_child_text(info, "severity", required=False),
            certainty=_child_text(info, "certainty", required=False),
            headline=_child_text(info, "headline", required=False),
            description=_child_text(info, "description", required=False),
            effective=effective,
            expires=expires,
            areas=tuple(areas),
        ))

    if not infos:
        raise PayloadError("CAP alert must include at least one info block")
    references = tuple(references_text.split()) if references_text else ()
    return CapAlert(
        publisher="Badan Meteorologi, Klimatologi, dan Geofisika (BMKG)",
        source_url=source_url,
        identifier=identifier,  # type: ignore[arg-type]
        sender=sender,  # type: ignore[arg-type]
        sent=sent,  # type: ignore[arg-type]
        status=status,  # type: ignore[arg-type]
        message_type=message_type,  # type: ignore[arg-type]
        scope=scope,  # type: ignore[arg-type]
        references=references,
        infos=tuple(infos),
        data_class="TEST" if status != "Actual" or message_type in {"Test", "Exercise", "Ack", "Error"} else "OFFICIAL",
    )


def cap_state(alert: CapAlert, now: datetime) -> str:
    """Compute presentation lifecycle while retaining the source's own CAP fields."""
    if now.tzinfo is None or now.utcoffset() is None:
        raise PayloadError("now must include a timezone")
    if alert.data_class == "TEST":
        return "TEST"
    if alert.message_type == "Cancel" or alert.status == "Cancelled":
        return "CANCELLED"
    effective = [item.effective for item in alert.infos if item.effective]
    expires = [item.expires for item in alert.infos if item.expires]
    current = now.astimezone(timezone.utc)
    if effective and current < min(effective):
        return "SCHEDULED"
    if expires and current >= max(expires):
        return "EXPIRED"
    if effective and expires:
        return "ACTIVE"
    return "UNKNOWN"
