import pytest
import json
from fastapi.testclient import TestClient
from app.main import app


@pytest.fixture
def client():
    return TestClient(app)


def _read_n_events(response, n):
    """Read SSE bytes until at least n 'data:' events are present; return list of parsed payloads."""
    buf = b""
    events = []
    for chunk in response.iter_bytes():
        buf += chunk
        # split safely
        lines = [ln for ln in buf.decode("utf-8", errors="ignore").split("\n") if ln.strip()]
        data_lines = [ln for ln in lines if ln.startswith("data: ")]
        # parse any new events
        while len(events) < len(data_lines):
            payload = data_lines[len(events)][6:]  # strip "data: "
            try:
                events.append(json.loads(payload))
            except json.JSONDecodeError:
                # not a full JSON yet, wait for more bytes
                break
        if len(events) >= n:
            break
    return events


def test_vitals_stream_response_format(client):
    """Test that /v1/vitals/stream returns proper SSE format."""
    response = client.get("/v1/vitals/stream?person_id=U001&limit=3&interval_ms=100")
    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/event-stream")
    events = _read_n_events(response, 1)
    assert len(events) >= 1
    obj = events[0]
    assert "hr_bpm" in obj and "rr_ms" in obj
    assert isinstance(obj["hr_bpm"], (int, float))
    assert isinstance(obj["rr_ms"], (int, float))


def test_vitals_stream_deterministic(client):
    """Same person_id yields deterministic first event."""
    r1 = client.get("/v1/vitals/stream?person_id=U001&limit=2&interval_ms=50")
    r2 = client.get("/v1/vitals/stream?person_id=U001&limit=2&interval_ms=50")
    assert r1.status_code == 200 and r2.status_code == 200
    e1 = _read_n_events(r1, 1)[0]
    e2 = _read_n_events(r2, 1)[0]
    assert e1 == e2


def test_vitals_stream_different_person_ids(client):
    """Different person_ids yield different first events."""
    r1 = client.get("/v1/vitals/stream?person_id=U001&limit=2&interval_ms=50")
    r2 = client.get("/v1/vitals/stream?person_id=U002&limit=2&interval_ms=50")
    assert r1.status_code == 200 and r2.status_code == 200
    e1 = _read_n_events(r1, 1)[0]
    e2 = _read_n_events(r2, 1)[0]
    assert e1 != e2


def test_vitals_stream_bounds(client):
    """Vitals fall within reasonable physiological bounds."""
    r = client.get("/v1/vitals/stream?person_id=U001&limit=1&interval_ms=50")
    assert r.status_code == 200
    obj = _read_n_events(r, 1)[0]
    assert 30 <= obj["hr_bpm"] <= 220
    assert 250 <= obj["rr_ms"] <= 2000
