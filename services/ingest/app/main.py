from fastapi import FastAPI
from pydantic import BaseModel
from typing import List
from datetime import datetime
from pathlib import Path
import csv, os, json

app = FastAPI(title="Internal Data Streaming - Ingest", version="0.0.1")

class DataPoint(BaseModel):
    person_id: str
    timestamp: datetime
    signal_type: str
    value: float
    unit: str
    source: str
    provenance: str | None = None
    notes: str | None = None

DATA_DIR = Path(__file__).resolve().parents[2] / "data" / "ingested"
DATA_DIR.mkdir(parents=True, exist_ok=True)

@app.get("/v1/health")
def health():
    return {"status": "ok", "version": app.version}

@app.post("/v1/ingest")
def ingest(points: List[DataPoint]):
    # naive CSV append per person_id for prototype
    if not points:
        return {"count": 0}
    person = points[0].person_id
    out = DATA_DIR / f"{person}.csv"
    new_file = not out.exists()
    with out.open("a", newline="") as f:
        writer = csv.writer(f)
        if new_file:
            writer.writerow(["person_id","timestamp","signal_type","value","unit","source","provenance","notes"])
        for p in points:
            writer.writerow([p.person_id, p.timestamp.isoformat(), p.signal_type, p.value, p.unit, p.source, p.provenance or "", p.notes or ""])
    return {"count": len(points), "written_to": str(out)}

class FuseRequest(BaseModel):
    # minimal daily features
    hrv_rmssd: float | None = None
    sleep_efficiency: float | None = None
    resting_hr: float | None = None
    skin_temp_c: float | None = None
    prs_stress: float | None = None
    prs_sleep: float | None = None
    rna_inflammation: float | None = None

@app.post("/v1/fuse")
def fuse(req: FuseRequest):
    # toy readiness scoring logic for demo
    score = 70.0
    if req.hrv_rmssd is not None:
        if req.hrv_rmssd < 35: score -= 10
        elif req.hrv_rmssd > 60: score += 5
    if req.sleep_efficiency is not None:
        if req.sleep_efficiency < 0.85: score -= 10
        elif req.sleep_efficiency > 0.92: score += 5
    if req.resting_hr is not None and req.resting_hr > 60:
        score -= 5
    if req.skin_temp_c is not None and req.skin_temp_c > 35.5:
        score -= 5
    if req.prs_stress is not None and req.prs_stress > 0.8:
        score -= 3
    if req.prs_sleep is not None and req.prs_sleep > 0.5:
        score += 2
    if req.rna_inflammation is not None and req.rna_inflammation > 0.7:
        score -= 7
    score = max(0.0, min(100.0, score))
    band = "green" if score >= 70 else "yellow" if score >= 40 else "red"
    return {"readiness_score": score, "band": band, "explanation": "Prototype late-fusion readiness score v0"}
