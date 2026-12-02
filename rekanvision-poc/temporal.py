"""Local TEST trend and freshness helpers; never a hazard state."""

from datetime import datetime, timedelta
from statistics import median


def trend(observations: list[dict], tolerance_cm: float = 0.5) -> str:
    valid = []
    for item in observations:
        if item.get("quality") != "VALID" or item.get("measurement", {}).get("value") is None:
            continue
        moment = datetime.fromisoformat(item["observed_at"].replace("Z", "+00:00"))
        if moment.tzinfo is None:
            continue
        valid.append((moment, float(item["measurement"]["value"])))
    valid.sort(key=lambda pair: pair[0])
    if len(valid) < 4:
        return "INSUFFICIENT_DATA"
    earlier = median(value for _, value in valid[-4:-2])
    later = median(value for _, value in valid[-2:])
    change = later - earlier
    return "RISING" if change > tolerance_cm else "FALLING" if change < -tolerance_cm else "STABLE"


def device_health(last_frame_at: str | None, now: datetime,
                  stale_after_seconds: int = 30, offline_after_seconds: int = 120) -> str:
    if last_frame_at is None:
        return "UNKNOWN"
    then = datetime.fromisoformat(last_frame_at.replace("Z", "+00:00"))
    if then.tzinfo is None or now.tzinfo is None:
        raise ValueError("Timestamp memerlukan zona waktu.")
    age = now - then
    if age < timedelta(0):
        return "UNKNOWN"
    if age > timedelta(seconds=offline_after_seconds):
        return "OFFLINE"
    if age > timedelta(seconds=stale_after_seconds):
        return "STALE"
    return "ONLINE"
