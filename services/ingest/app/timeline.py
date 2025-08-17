from __future__ import annotations

from datetime import datetime, timezone, timedelta
from typing import List, Dict, Any, Tuple


def parse_rfc3339_any(ts: str) -> datetime:
    """
    Accepts RFC3339 timestamps with 'Z' or numeric offsets.
    Returns timezone-aware UTC datetime.
    Raises ValueError on invalid format.
    """
    if not isinstance(ts, str):
        raise ValueError("Invalid timestamp; must be RFC3339 with timezone")
    # Normalize trailing Z to +00:00 for fromisoformat
    if ts.endswith("Z"):
        ts = ts[:-1] + "+00:00"
    try:
        dt = datetime.fromisoformat(ts)
    except Exception:
        raise ValueError("Invalid timestamp; must be RFC3339 with timezone")
    if dt.tzinfo is None:
        raise ValueError("Invalid timestamp; must be RFC3339 with timezone")
    return dt.astimezone(timezone.utc)


def validate_timeline_request(
    start: datetime, end: datetime, step: str
) -> Tuple[datetime, datetime, str]:
    """
    Tests expect:
      - exact message "step must be 'hour'" when step != 'hour'
      - exact message "start must be <= end" when start > end
      - no clamping of end; keep seconds as provided
      - return UTC-aware datetimes
    """
    if step != "hour":
        raise ValueError("step must be 'hour'")
    if start > end:
        raise ValueError("start must be <= end")

    # Make timezone-aware (default UTC) if naive, then normalize to UTC.
    if start.tzinfo is None:
        start = start.replace(tzinfo=timezone.utc)
    else:
        start = start.astimezone(timezone.utc)

    if end.tzinfo is None:
        end = end.replace(tzinfo=timezone.utc)
    else:
        end = end.astimezone(timezone.utc)

    return start, end, step


def _hour_floor(dt: datetime) -> datetime:
    return dt.replace(minute=0, second=0, microsecond=0, tzinfo=timezone.utc)


def compute_hourly_bands(person_id: str, start: datetime, end: datetime) -> List[Dict[str, Any]]:
    """
    Return a list of hourly entries from start-hour through end-hour (inclusive).
    Each entry has the shape:
      {"ts": <ISO8601>, "organs": {"heart": ..., "brain": ..., "gut": ..., "muscle": ...}}
    """
    # Import here to avoid circular imports
    from .features import compute_daily_features
    from .scoring import score_organ

    # Ensure UTC-aware
    if start.tzinfo is None:
        start = start.replace(tzinfo=timezone.utc)
    else:
        start = start.astimezone(timezone.utc)

    if end.tzinfo is None:
        end = end.replace(tzinfo=timezone.utc)
    else:
        end = end.astimezone(timezone.utc)

    cur = _hour_floor(start)
    last = _hour_floor(end)

    entries: List[Dict[str, Any]] = []
    while cur <= last:
        # Compute features for this hour's date
        day = cur.date()
        res = compute_daily_features(person_id, day)

        organs = {"heart": None, "brain": None, "gut": None, "muscle": None}
        if not res.get("not_found"):
            feats = res["features"]
            for o in ("heart", "brain", "gut", "muscle"):
                try:
                    _s, b, *_ = score_organ(o, feats)
                    organs[o] = b
                except Exception:
                    # Keep as None if scoring fails
                    pass

        entries.append({"ts": cur.isoformat(), "organs": organs})
        cur += timedelta(hours=1)

    return entries
