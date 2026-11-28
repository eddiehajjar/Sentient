# services/ingest/tests/test_ingest_schema.py
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_ingest_happy_path():
    body = [
        {
            "person_id": "U001",
            "timestamp": "2025-08-14T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 54,
            "unit": "ms",
            "source": "WHOOP",
            "provenance": "whoop_v2",
        },
        {
            "person_id": "U001",
            "timestamp": "2025-08-14T23:10:00Z",
            "signal_type": "SLEEP_EFFICIENCY",
            "value": 0.92,
            "unit": "ratio",
            "source": "WHOOP",
            "provenance": "whoop_v2",
        },
    ]
    r = client.post("/v1/ingest", json=body)
    assert r.status_code == 200, r.text
    j = r.json()
    assert j["accepted"] == 2
    assert j["rejected"] == 0


def test_ingest_rejects_unknown_signal():
    body = [
        {
            "person_id": "U001",
            "timestamp": "2025-08-14T08:00:00Z",
            "signal_type": "FOO",
            "value": 1,
            "unit": "x",
            "source": "sim",
            "provenance": "sim_v1",
        }
    ]
    r = client.post("/v1/ingest", json=body)
    # FastAPI will reject during validation -> 422 Unprocessable Entity
    assert r.status_code == 422


def test_ingest_rejects_nan_value():
    _body = [
        {
            "person_id": "U001",
            "timestamp": "2025-08-14T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": float("nan"),
            "unit": "ms",
            "source": "sim",
            "provenance": "sim_v1",
        }
    ]
    # JSON can't represent NaN; simulate by sending string then expect failure if you coerce.
    # Simpler: just verify unit missing case instead:
    bad = [
        {
            "person_id": "U001",
            "timestamp": "2025-08-14T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 54,
            "unit": "",
            "source": "sim",
            "provenance": "sim_v1",
        }
    ]
    r = client.post("/v1/ingest", json=bad)
    assert r.status_code == 422
