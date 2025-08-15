# services/ingest/app/main.py
from fastapi import FastAPI, Body
from fastapi.testclient import TestClient
from typing import List
from pathlib import Path
from datetime import datetime, timezone
import json

from .models import DataPoint, IngestResponse   # <-- use the models

app = FastAPI(title="Sentient Ingest")

DATA_DIR = Path(__file__).resolve().parents[1] / "data" / "ingest"
DATA_DIR.mkdir(parents=True, exist_ok=True)
SINK = DATA_DIR / "ingest.jsonl"

@app.post("/v1/ingest", response_model=IngestResponse)
def ingest(points: List[DataPoint] = Body(...)) -> IngestResponse:
    """
    Accepts validated datapoints. If body validation fails (enum/empty unit/etc),
    FastAPI returns 422 automatically before entering this function.
    """
    accepted, rejected = 0, 0
    reasons: list[str] = []

    for p in points:
        try:
            with SINK.open("a", encoding="utf-8") as f:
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