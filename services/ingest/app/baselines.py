from __future__ import annotations
from datetime import date as _date, timedelta
from typing import Dict
from .storage import load_points_for_day

# Raw feature keys we baseline
BASELINE_KEYS = ("HRV_RMSSD", "SLEEP_EFFICIENCY", "SKIN_TEMP", "ACTIVITY_LOAD")


def _collect(person_id: str, day: _date) -> Dict[str, float]:
    """Collect the latest value per signal for a given day."""
    vals: Dict[str, float] = {}
    for p in load_points_for_day(person_id, day):
        st = p.get("signal_type")
        if st in BASELINE_KEYS:
            try:
                vals[st] = float(p.get("value"))  # last wins
            except (TypeError, ValueError):
                pass
    return vals


def compute_baselines(
    person_id: str, ref_day: _date, lookback_days: int = 21
) -> Dict[str, Dict[str, float]]:
    """
    Rolling mean/std over the prior `lookback_days`, ending the day before `ref_day`.
    Returns: { feature: {mean, std, n} }
    """
    end = ref_day - timedelta(days=1)
    start = end - timedelta(days=max(1, lookback_days) - 1)
    sums: Dict[str, float] = {}
    sums2: Dict[str, float] = {}
    counts: Dict[str, int] = {}
    cur = start
    while cur <= end:
        vals = _collect(person_id, cur)
        for k, v in vals.items():
            if k not in BASELINE_KEYS:
                continue
            sums[k] = sums.get(k, 0.0) + v
            sums2[k] = sums2.get(k, 0.0) + v * v
            counts[k] = counts.get(k, 0) + 1
        cur += timedelta(days=1)
    out: Dict[str, Dict[str, float]] = {}
    for k in BASELINE_KEYS:
        n = counts.get(k, 0)
        if n == 0:
            out[k] = {"mean": 0.0, "std": 0.0, "n": 0.0}
        else:
            mean = sums[k] / n
            var = max(0.0, (sums2[k] / n) - mean * mean)
            std = var**0.5
            out[k] = {"mean": round(mean, 6), "std": round(std, 6), "n": float(n)}
    return out


def apply_zscores(
    feats: Dict[str, float], baselines: Dict[str, Dict[str, float]]
) -> Dict[str, float]:
    """
    Compute z-scores for features present in `feats` using provided baselines.
    Adds keys like 'HRV_RMSSD_z' into a new dict; original feats unchanged.
    """
    z: Dict[str, float] = {}
    for k, v in feats.items():
        base = baselines.get(k)
        if not base:
            continue
        std = float(base.get("std") or 0.0)
        mean = float(base.get("mean") or 0.0)
        if std > 1e-9:
            z[f"{k}_z"] = (float(v) - mean) / std
    return z


__all__ = ["compute_baselines", "apply_zscores", "BASELINE_KEYS"]
