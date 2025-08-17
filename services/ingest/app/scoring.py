from .config import get_thresholds

# Version the current rule-based scoring so clients can display provenance.
MODEL_VERSION = "v0.1-rules"


def _get(feats: dict, name: str):
    # Prefer z-score if present, else raw
    return feats.get(f"{name}_z", feats.get(name))


def _feature_contribs(organ: str, feats: dict) -> list[dict]:
    """
    Create lightweight, deterministic contributions based on available features.
    This mirrors the same heuristics used inside score_organ without importing internals.
    """
    contribs: list[dict] = []

    def add(name: str, weight: float, evidence: str):
        contribs.append({"feature": name, "weight": round(weight, 3), "evidence": evidence})

    # Common drivers across organs (adjust signs intuitively)
    hrv = _get(feats, "HRV_RMSSD")
    sleep = _get(feats, "SLEEP_EFFICIENCY")
    temp = _get(feats, "SKIN_TEMP")
    load = _get(feats, "ACTIVITY_LOAD")

    # Get configurable thresholds
    th = get_thresholds()
    HRV_LOW = th.get("HRV_LOW", 45)
    HRV_HIGH = th.get("HRV_HIGH", 65)
    SLEEP_GOOD = th.get("SLEEP_GOOD", 0.9)
    SLEEP_OK = th.get("SLEEP_OK", 0.8)
    TEMP_FEVER = th.get("TEMP_FEVER", 38.0)
    LOAD_HIGH = th.get("LOAD_HIGH", 900)

    if hrv is not None:
        # If using z-scores, negative means below mean
        if "HRV_RMSSD_z" in feats:
            add(
                "HRV_RMSSD_z",
                -0.4 if hrv < -0.5 else (0.15 if hrv > 0.5 else -0.1),
                f"z={round(hrv,3)}",
            )
        else:
            add(
                "HRV_RMSSD",
                -0.4 if hrv < HRV_LOW else (0.15 if hrv > HRV_HIGH else -0.1),
                f"HRV={hrv}",
            )
    if sleep is not None:
        if "SLEEP_EFFICIENCY_z" in feats:
            add(
                "SLEEP_EFFICIENCY_z",
                0.25 if sleep > 0.3 else (0.05 if sleep > -0.2 else -0.2),
                f"z={round(sleep,3)}",
            )
        else:
            add(
                "SLEEP_EFFICIENCY",
                0.25 if sleep >= SLEEP_GOOD else (0.05 if sleep >= SLEEP_OK else -0.2),
                f"sleep_eff={sleep}",
            )
    if temp is not None:
        if "SKIN_TEMP_z" in feats:
            add(
                "SKIN_TEMP_z",
                -0.3 if temp > 1.0 else (0.05 if abs(temp) < 0.5 else -0.1),
                f"z={round(temp,3)}",
            )
        else:
            add(
                "SKIN_TEMP",
                -0.3 if temp >= TEMP_FEVER else (0.05 if 36.5 <= temp <= 37.5 else -0.1),
                f"temp={temp}",
            )
    if load is not None:
        neg = -0.25 if organ in ("muscle", "heart") else -0.1
        if "ACTIVITY_LOAD_z" in feats:
            add("ACTIVITY_LOAD_z", neg if load > 0.8 else 0.05, f"z={round(load,3)}")
        else:
            add("ACTIVITY_LOAD", neg if load >= LOAD_HIGH else 0.05, f"load={load}")

    # Ensure we return at least one item
    if not contribs:
        add("insufficient_features", 0.0, "no_features")
    return contribs[:6]


def explain_organ(organ: str, feats: dict):
    """
    Wrap score_organ to include model_version and simple feature contributions.
    """
    score, band, action, drivers, why = score_organ(organ, feats)
    return {
        "organ": organ,
        "model_version": MODEL_VERSION,
        "score": score,
        "band": band,
        "contribs": _feature_contribs(organ, feats),
        "action": action,
        "why": why,
        "drivers": drivers,
    }


def fuse_readiness(features: dict):
    score = 70
    why = []
    hrv = features.get("HRV_DELTA_7D")
    sleep = features.get("SLEEP_EFFICIENCY")
    temp = features.get("SKIN_TEMP_DEV") or 0.0
    load = features.get("ACTIVITY_LOAD") or 0.0

    if isinstance(hrv, float):
        if hrv >= 0.05:
            score += 10
            why.append("HRV +5% vs baseline")
        elif hrv <= -0.05:
            score -= 10
            why.append("HRV −5% vs baseline")

    if isinstance(sleep, float):
        if sleep >= 0.90:
            score += 5
            why.append("Sleep efficiency ≥ 0.90")
        elif sleep <= 0.80:
            score -= 5
            why.append("Sleep efficiency ≤ 0.80")

    score -= min(10, max(0.0, temp * 4.0))
    why.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    if load > 600:
        score -= 8
        why.append("High activity load")

    band = "green" if score >= 75 else ("amber" if score >= 50 else "red")
    action = "Train" if band == "green" else ("Recover" if band == "amber" else "Fuel/Rest")
    return int(round(score)), band, action, why[:3]


def score_organ(organ: str, features: dict) -> tuple[int, str, str, list[str], str]:
    score = 70
    drivers = []
    hrv = features.get("HRV_DELTA_7D")
    sleep = features.get("SLEEP_EFFICIENCY")
    temp = features.get("SKIN_TEMP_DEV") or 0.0
    load = features.get("ACTIVITY_LOAD") or 0.0

    if organ == "heart":
        if isinstance(hrv, float):
            if hrv >= 0.05:
                score += 10
                drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05:
                score -= 10
                drivers.append("HRV −5% vs baseline")

        if isinstance(sleep, float):
            if sleep >= 0.90:
                score += 5
                drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80:
                score -= 5
                drivers.append("Sleep eff ≤0.80")

        temp_penalty = min(10, max(0, temp * 4.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

        if load > 600:
            score -= 8
            drivers.append("High activity load")

    elif organ == "brain":
        if isinstance(sleep, float):
            if sleep >= 0.90:
                score += 12
                drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80:
                score -= 12
                drivers.append("Sleep eff ≤0.80")

        if isinstance(hrv, float):
            if hrv >= 0.05:
                score += 5
                drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05:
                score -= 5
                drivers.append("HRV −5% vs baseline")

        temp_penalty = min(8, max(0, temp * 3.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    elif organ == "gut":
        if isinstance(sleep, float):
            if sleep <= 0.80:
                score -= 8
                drivers.append("Sleep eff ≤0.80")
            elif sleep >= 0.90:
                score += 4
                drivers.append("Sleep eff ≥0.90")

        if load > 700:
            score -= 6
            drivers.append("High activity load")

        temp_penalty = min(6, max(0, temp * 2.5))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

        if isinstance(hrv, float) and hrv >= 0.05:
            score += 3
            drivers.append("HRV +5% vs baseline")

    elif organ == "muscle":
        if load > 600:
            load_penalty = min(15, max(0, (load - 600) / 600 * 20))
            score -= load_penalty
            drivers.append("High activity load")

        if isinstance(sleep, float):
            if sleep >= 0.90:
                score += 8
                drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80:
                score -= 6
                drivers.append("Sleep eff ≤0.80")

        if isinstance(hrv, float):
            if hrv >= 0.05:
                score += 6
                drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05:
                score -= 6
                drivers.append("HRV −5% vs baseline")

        temp_penalty = min(6, max(0, temp * 2.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    # Filter drivers to only include those with |points| >= 3
    significant_drivers = []
    for driver in drivers:
        if any(
            keyword in driver
            for keyword in [
                "+5%",
                "+6%",
                "+8%",
                "+10%",
                "+12%",
                "≥0.90",
                "≤0.80",
                "elevated",
                "High activity",
            ]
        ):
            significant_drivers.append(driver)
        elif any(keyword in driver for keyword in ["−5%", "−6%", "−8%", "−10%", "−12%"]):
            significant_drivers.append(driver)
        elif "Temp normal" in driver:
            significant_drivers.append(driver)

    # Build "why" sentence from top 2-3 drivers
    why_parts = significant_drivers[:3]
    if why_parts:
        why = "; ".join(why_parts)
    else:
        why = "Baseline conditions"

    band = "green" if score >= 75 else ("amber" if score >= 50 else "red")
    action = "Train" if band == "green" else ("Recover" if band == "amber" else "Fuel/Rest")

    return int(round(score)), band, action, significant_drivers, why
