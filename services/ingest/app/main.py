# services/ingest/app/main.py
from fastapi import FastAPI, Body, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime, timezone, date as _date
from typing import List
import json

from .models import DataPoint, IngestResponse, Organ
from .storage import INGEST_SINK              # <-- use centralized path
from .features import compute_daily_features  # already used by /v1/features and /v1/fuse
from .scoring import fuse_readiness, score_organ  # used by /v1/fuse and /v1/insights

app = FastAPI(title="Sentient Ingest")

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.post("/v1/ingest", response_model=IngestResponse)
def ingest(points: List[DataPoint] = Body(...)) -> IngestResponse:
    accepted, rejected = 0, 0
    reasons: list[str] = []
    for p in points:
        try:
            with INGEST_SINK.open("a", encoding="utf-8") as f:   # <-- write to shared sink
                f.write(json.dumps(p.model_dump(mode="json")) + "\n")
            accepted += 1
        except Exception as e:
            rejected += 1
            reasons.append(f"{p.person_id}@{p.timestamp}: {e}")
    return IngestResponse(accepted=accepted, rejected=rejected, reasons=reasons)

@app.get("/v1/health")
def health():
    # Use timezone-aware UTC to avoid the deprecation warning
    return {"status": "ok", "ts": datetime.now(timezone.utc).isoformat()}

@app.get("/v1/features/daily")
def features_daily(person_id: str = Query(...), date: _date = Query(...)):
    result = compute_daily_features(person_id, date)
    if result.get("not_found"):
        raise HTTPException(status_code=404, detail="No data for given date")
    return result

from pydantic import BaseModel

class FuseRequest(BaseModel):
    person_id: str
    date: _date

@app.post("/v1/fuse")
def fuse(req: FuseRequest):
    res = compute_daily_features(req.person_id, req.date)
    if res.get("not_found"):
        raise HTTPException(status_code=404, detail="No features for date")
    score, band, action, why = fuse_readiness(res["features"])
    return {"score": score, "band": band, "action": action, "why": why}

@app.get("/v1/insights/{organ}")
def organ_insights(organ: Organ, person_id: str = Query(...), date: _date = Query(...)):
    res = compute_daily_features(person_id, date)
    if res.get("not_found"):
        raise HTTPException(status_code=404, detail="No data for given date")
    score, band, action, drivers, why = score_organ(organ.value, res["features"])
    return {"organ": organ.value, "score": score, "band": band, "drivers": drivers, "action": action, "why": why}