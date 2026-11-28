from __future__ import annotations

import hashlib
import json
import random
import time
from datetime import datetime, timezone
from typing import Iterator, Optional

from fastapi.responses import StreamingResponse


def _rng_for(person_id: str) -> random.Random:
    h = hashlib.sha256(person_id.encode("utf-8")).hexdigest()[:16]
    return random.Random(int(h, 16))


def _first_event(rng: random.Random) -> dict:
    hr = round(50 + rng.random() * 70, 1)  # 50..120 bpm
    rr_ms = round(60000.0 / max(hr, 1.0), 1)
    return {"hr_bpm": hr, "rr_ms": rr_ms, "ts": "1970-01-01T00:00:00Z"}


def _next_event(rng: random.Random) -> dict:
    hr = round(50 + rng.random() * 70, 1)
    rr_ms = round(60000.0 / max(hr, 1.0), 1)
    return {
        "hr_bpm": hr,
        "rr_ms": rr_ms,
        "ts": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
    }


def _sse_iter(person_id: str, limit: Optional[int], interval_ms: int) -> Iterator[bytes]:
    rng = _rng_for(person_id)
    count = 0
    while True:
        payload = _first_event(rng) if count == 0 else _next_event(rng)
        yield f"data: {json.dumps(payload)}\n\n".encode("utf-8")
        count += 1
        if limit is not None and count >= limit:
            break
        time.sleep(max(10, int(interval_ms)) / 1000.0)


def sse_vitals(
    person_id: str, limit: Optional[int] = None, interval_ms: int = 1000
) -> StreamingResponse:
    # IMPORTANT: return a StreamingResponse over a BYTES ITERATOR (no double wrapping)
    return StreamingResponse(
        _sse_iter(person_id=person_id, limit=limit, interval_ms=interval_ms),
        media_type="text/event-stream",
    )
