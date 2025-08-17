from fastapi import APIRouter
from fastapi.responses import StreamingResponse
import json
import random

router = APIRouter()


def _seed_for_person(person_id: str) -> int:
    return abs(hash(person_id)) % (2**32)


def _first_event(person_id: str) -> dict:
    """Deterministic first event per person_id (no wall-clock)."""
    rng = random.Random(_seed_for_person(person_id))
    bpm = 55 + (rng.random() * 50)  # 55-105
    rr_ms = 60000.0 / max(30.0, bpm)
    return {"hr_bpm": round(bpm, 1), "rr_ms": round(rr_ms, 1)}


def _next_event(person_id: str, tick: int) -> dict:
    """Subsequent events can drift slightly but stay bounded."""
    rng = random.Random(_seed_for_person(person_id) + tick)
    bpm = 55 + (rng.random() * 50)
    rr_ms = 60000.0 / max(30.0, bpm)
    return {"hr_bpm": round(bpm, 1), "rr_ms": round(rr_ms, 1)}


@router.get("/v1/vitals/stream")
def sse_vitals(person_id: str, limit: int | None = None, interval_ms: int = 1000):
    """Server-Sent Events stream for vitals. First event is immediate; subsequent at interval."""

    def gen():
        sent = 0
        # first event (deterministic)
        yield "event: vitals\ndata: " + json.dumps(_first_event(person_id)) + "\n\n"
        sent += 1
        if limit is not None and sent >= limit:
            return
        # then periodic (bounded by limit)
        tick = 1
        while True:
            yield "event: vitals\ndata: " + json.dumps(_next_event(person_id, tick)) + "\n\n"
            sent += 1
            if limit is not None and sent >= limit:
                return
            import time as _t

            _t.sleep(max(0, interval_ms) / 1000.0)
            tick += 1

    return StreamingResponse(gen(), media_type="text/event-stream")
