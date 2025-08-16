def fuse_readiness(features: dict):
    score = 70
    why = []
    hrv   = features.get("HRV_DELTA_7D")
    sleep = features.get("SLEEP_EFFICIENCY")
    temp  = features.get("SKIN_TEMP_DEV") or 0.0
    load  = features.get("ACTIVITY_LOAD") or 0.0

    if isinstance(hrv, float):
        if hrv >= 0.05: score += 10; why.append("HRV +5% vs baseline")
        elif hrv <= -0.05: score -= 10; why.append("HRV −5% vs baseline")

    if isinstance(sleep, float):
        if sleep >= 0.90: score += 5; why.append("Sleep efficiency ≥ 0.90")
        elif sleep <= 0.80: score -= 5; why.append("Sleep efficiency ≤ 0.80")

    score -= min(10, max(0.0, temp * 4.0))
    why.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    if load > 600:
        score -= 8; why.append("High activity load")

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
                score += 10; drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05: 
                score -= 10; drivers.append("HRV −5% vs baseline")
        
        if isinstance(sleep, float):
            if sleep >= 0.90: 
                score += 5; drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80: 
                score -= 5; drivers.append("Sleep eff ≤0.80")
        
        temp_penalty = min(10, max(0, temp * 4.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")
        
        if load > 600:
            score -= 8; drivers.append("High activity load")

    elif organ == "brain":
        if isinstance(sleep, float):
            if sleep >= 0.90: 
                score += 12; drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80: 
                score -= 12; drivers.append("Sleep eff ≤0.80")
        
        if isinstance(hrv, float):
            if hrv >= 0.05: 
                score += 5; drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05: 
                score -= 5; drivers.append("HRV −5% vs baseline")
        
        temp_penalty = min(8, max(0, temp * 3.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    elif organ == "gut":
        if isinstance(sleep, float):
            if sleep <= 0.80: 
                score -= 8; drivers.append("Sleep eff ≤0.80")
            elif sleep >= 0.90: 
                score += 4; drivers.append("Sleep eff ≥0.90")
        
        if load > 700:
            score -= 6; drivers.append("High activity load")
        
        temp_penalty = min(6, max(0, temp * 2.5))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")
        
        if isinstance(hrv, float) and hrv >= 0.05:
            score += 3; drivers.append("HRV +5% vs baseline")

    elif organ == "muscle":
        if load > 600:
            load_penalty = min(15, max(0, (load - 600) / 600 * 20))
            score -= load_penalty
            drivers.append("High activity load")
        
        if isinstance(sleep, float):
            if sleep >= 0.90: 
                score += 8; drivers.append("Sleep eff ≥0.90")
            elif sleep <= 0.80: 
                score -= 6; drivers.append("Sleep eff ≤0.80")
        
        if isinstance(hrv, float):
            if hrv >= 0.05: 
                score += 6; drivers.append("HRV +5% vs baseline")
            elif hrv <= -0.05: 
                score -= 6; drivers.append("HRV −5% vs baseline")
        
        temp_penalty = min(6, max(0, temp * 2.0))
        score -= temp_penalty
        drivers.append("Temp normal" if temp <= 0.2 else "Temp elevated")

    # Filter drivers to only include those with |points| >= 3
    significant_drivers = []
    for driver in drivers:
        if any(keyword in driver for keyword in ["+5%", "+6%", "+8%", "+10%", "+12%", "≥0.90", "≤0.80", "elevated", "High activity"]):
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