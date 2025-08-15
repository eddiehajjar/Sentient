import csv, pathlib, json
from datetime import datetime

# Very small script to read sample CSVs and emit a toy fused readiness score
root = pathlib.Path(__file__).resolve().parents[1]
wear = list(csv.DictReader((root / "data/sample/wearables.csv").open()))
dna = list(csv.DictReader((root / "data/sample/dna.csv").open()))
rna = list(csv.DictReader((root / "data/sample/rna.csv").open()))

# Pick last known values
def pick(rows, key):
    for r in reversed(rows):
        if r["signal_type"] == key:
            return float(r["value"])
    return None

hrv = pick(wear, "HRV_RMSSD")
sleep_eff = pick(wear, "SLEEP_EFFICIENCY")
rhr = pick(wear, "RESTING_HR")
temp = pick(wear, "SKIN_TEMP")
prs_stress = pick(dna, "PRS_STRESS_REACTIVITY")
prs_sleep = pick(dna, "PRS_SLEEP_NEED")
rna_inf = pick(rna, "RNA_INFLAMMATION_SCORE")

# Toy scoring
score = 70.0
if hrv is not None:
    score += 5 if hrv > 60 else -10 if hrv < 35 else 0
if sleep_eff is not None:
    score += 5 if sleep_eff > 0.92 else -10 if sleep_eff < 0.85 else 0
if rhr is not None and rhr > 60:
    score -= 5
if temp is not None and temp > 35.5:
    score -= 5
if prs_stress is not None and prs_stress > 0.8:
    score -= 3
if prs_sleep is not None and prs_sleep > 0.5:
    score += 2
if rna_inf is not None and rna_inf > 0.7:
    score -= 7
score = max(0.0, min(100.0, score))
band = "green" if score >= 70 else "yellow" if score >= 40 else "red"

print(json.dumps({
    "inputs": {
        "HRV_RMSSD": hrv,
        "SLEEP_EFFICIENCY": sleep_eff,
        "RESTING_HR": rhr,
        "SKIN_TEMP": temp,
        "PRS_STRESS_REACTIVITY": prs_stress,
        "PRS_SLEEP_NEED": prs_sleep,
        "RNA_INFLAMMATION_SCORE": rna_inf,
    },
    "readiness_score": score,
    "band": band
}, indent=2))
