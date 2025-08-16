# services/ingest/app/main.py
from fastapi import FastAPI, Body, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime, timezone, date as _date, timedelta
from typing import List
import json

from pydantic import BaseModel

from .models import DataPoint, IngestResponse, Organ
from .storage import INGEST_SINK, load_points_for_day
from .features import compute_daily_features
from .scoring import fuse_readiness, score_organ

app = FastAPI(title="Sentient Ingest")

# CORS for local web app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- Helpers -----------------------------------------------------------------

def _fallback_insight(organ: str):
    return {
        "organ": organ,
        "score": 50,
        "band": "amber",
        "drivers": ["insufficient baseline"],
        "action": "Check connection",
        "why": "Not enough data for a confident score today.",
    }

# --- Models ------------------------------------------------------------------

class FuseRequest(BaseModel):
    person_id: str
    date: _date

# --- Routes ------------------------------------------------------------------

@app.post("/v1/ingest", response_model=IngestResponse)
def ingest(points: List[DataPoint] = Body(...)) -> IngestResponse:
    accepted, rejected = 0, 0
    reasons: list[str] = []
    for p in points:
        try:
            with INGEST_SINK.open("a", encoding="utf-8") as f:
                f.write(json.dumps(p.model_dump(mode="json")) + "\n")
            accepted += 1
        except Exception as e:
            rejected += 1
            reasons.append(f"{p.person_id}@{p.timestamp}: {e}")
    return IngestResponse(accepted=accepted, rejected=rejected, reasons=reasons)

@app.get("/v1/health")
def health():
    return {"status": "ok", "ts": datetime.now(timezone.utc).isoformat()}

@app.get("/v1/features/daily")
def features_daily(person_id: str = Query(...), date: _date = Query(...)):
    result = compute_daily_features(person_id, date)
    if result.get("not_found"):
        raise HTTPException(status_code=404, detail="No data for given date")
    return result

@app.get("/v1/debug/day")
def debug_day(person_id: str = Query(...), date: _date = Query(...)):
    pts = load_points_for_day(person_id, date)
    counts: dict[str, int] = {}
    for p in pts:
        counts[p["signal_type"]] = counts.get(p["signal_type"], 0) + 1
    return {"person_id": person_id, "date": str(date), "counts": counts, "sample": pts[:3]}

@app.get("/v1/insights/batch")
def insights_batch(
    person_id: str = Query(...),
    start: _date = Query(...),
    end: _date = Query(...)
):
    if start > end:
        raise HTTPException(status_code=400, detail="start must be <= end")

    days = []
    any_data = False
    cur = start
    while cur <= end:
        res = compute_daily_features(person_id, cur)
        has = not res.get("not_found")
        any_data = any_data or has

        entry: dict = {"date": str(cur)}
        if has:
            feats = res["features"]
            for o in ("heart", "brain", "gut", "muscle"):
                s, b, _action, _drivers, _why = score_organ(o, feats)
                entry[o] = {"score": s, "band": b}
        else:
            for o in ("heart", "brain", "gut", "muscle"):
                entry[o] = {"score": None, "band": None}
        days.append(entry)
        cur += timedelta(days=1)

    if not any_data:
        days = []

    return {"person_id": person_id, "start": str(start), "end": str(end), "days": days}



@app.get("/v1/insights/all")
def insights_all(
    person_id: str = Query(...),
    date: _date = Query(...),
    fallback: bool = Query(False),
):
    res = compute_daily_features(person_id, date)
    out: dict[str, dict] = {}

    if res.get("not_found"):
        if not fallback:
            raise HTTPException(status_code=404, detail="No data for given date")
        for o in ("heart", "brain", "gut", "muscle"):
            out[o] = _fallback_insight(o)
        return {"person_id": person_id, "date": str(date), "organs": out}

    feats = res["features"]
    for o in ("heart", "brain", "gut", "muscle"):
        try:
            s, b, action, drivers, why = score_organ(o, feats)
            out[o] = {
                "organ": o,
                "score": s,
                "band": b,
                "drivers": drivers,
                "action": action,
                "why": why,
            }
        except Exception:
            out[o] = _fallback_insight(o)

    return {"person_id": person_id, "date": str(date), "organs": out}

@app.get("/v1/insights/{organ}")
def organ_insights(
    organ: Organ,
    person_id: str = Query(...),
    date: _date = Query(...),
    fallback: bool = Query(False),
):
    try:
        res = compute_daily_features(person_id, date)
        if res.get("not_found"):
            if fallback:
                return _fallback_insight(organ.value)
            raise HTTPException(status_code=404, detail="No data for given date")
        score, band, action, drivers, why = score_organ(organ.value, res["features"])
        return {
            "organ": organ.value,
            "score": score,
            "band": band,
            "drivers": drivers,
            "action": action,
            "why": why,
        }
    except HTTPException:
        raise
    except Exception:
        if fallback:
            return _fallback_insight(organ.value)
        raise