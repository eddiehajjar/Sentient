from __future__ import annotations
from datetime import datetime, date, time, timezone, timedelta
from datetime import date as _date  # alias: compute_daily_features takes a param named "date"
from statistics import mean
from typing import Dict, Any, List
from .storage import iter_ingest_rows
from .baselines import compute_baselines, apply_zscores


def _utc_bounds(d: date):
    start = datetime.combine(d, time.min, tzinfo=timezone.utc)
    end = datetime.combine(d, time.max, tzinfo=timezone.utc)
    return start, end


def _parse(ts: str) -> datetime:
    # handle trailing Z
    return (
        datetime.fromisoformat(ts.replace("Z", "+00:00"))
        if ts.endswith("Z")
        else datetime.fromisoformat(ts)
    )


def _compute_daily_features_impl(person_id: str, d: date) -> Dict[str, Any]:
    start, end = _utc_bounds(d)
    rows: List[dict] = [r for r in (iter_ingest_rows() or []) if r.get("person_id") == person_id]

    hrv_today, temp_today, sleep_today, load_today = [], [], [], []
    for r in rows:
        ts = r.get("timestamp")
        st = r.get("signal_type")
        if not ts:
            continue
        dt = _parse(ts)
        if start <= dt <= end:
            if st == "HRV_RMSSD":
                hrv_today.append(float(r["value"]))
            elif st == "SKIN_TEMP":
                temp_today.append(float(r["value"]))
            elif st == "SLEEP_EFFICIENCY":
                sleep_today.append(float(r["value"]))
            elif st == "ACTIVITY_LOAD":
                load_today.append(float(r["value"]))

    if not any([hrv_today, temp_today, sleep_today, load_today]):
        return {"not_found": True}

    # Baseline = previous 7 days (exclude today)
    b_start, _ = _utc_bounds(d - timedelta(days=7))
    hrv_base, temp_base = [], []
    for r in rows:
        ts = r.get("timestamp")
        st = r.get("signal_type")
        if not ts:
            continue
        dt = _parse(ts)
        if dt < start and dt >= b_start:
            if st == "HRV_RMSSD":
                hrv_base.append(float(r["value"]))
            elif st == "SKIN_TEMP":
                temp_base.append(float(r["value"]))

    features = {}
    features["HRV_DELTA_7D"] = (
        (mean(hrv_today) - mean(hrv_base)) / abs(mean(hrv_base))
        if hrv_today and len(hrv_base) >= 3 and mean(hrv_base) != 0
        else None
    )
    features["SLEEP_EFFICIENCY"] = mean(sleep_today) if sleep_today else None
    features["SKIN_TEMP_DEV"] = (
        (mean(temp_today) - mean(temp_base)) if temp_today and len(temp_base) >= 3 else None
    )
    features["SKIN_TEMP"] = mean(temp_today) if temp_today else None
    features["HRV_RMSSD"] = mean(hrv_today) if hrv_today else None
    features["ACTIVITY_LOAD"] = float(sum(load_today)) if load_today else 0.0

    present = sum(
        v is not None
        for v in [
            features["HRV_DELTA_7D"],
            features["SLEEP_EFFICIENCY"],
            features["SKIN_TEMP_DEV"],
            features["ACTIVITY_LOAD"],
        ]
    )
    return {
        "person_id": person_id,
        "date": d.isoformat(),
        "features": features,
        "baseline_days": 7,
        "coverage_pct": present / 4.0,
    }


def compute_daily_features(person_id: str, date: _date):
    """
    Return structure:
      {"features": {...}, "features_z": {...}, "baselines": {...}} OR {"not_found": True}
    Backwards compatibility: existing callers using ["features"] continue to work.
    """
    result = _compute_daily_features_impl(person_id, date)
    if result.get("not_found"):
        return result
    feats = result.get("features", {})
    bases = compute_baselines(person_id, date)
    z = apply_zscores(feats, bases)
    result["baselines"] = bases
    result["features_z"] = z
    return result
