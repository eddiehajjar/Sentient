from fastapi.testclient import TestClient
from app.main import app
import json

client = TestClient(app)


def test_metrics_endpoint():
    r = client.get("/v1/metrics")
    assert r.status_code == 200
    assert b"requests_total" in r.content


def test_export_day_ndjson():
    # seed one point
    client.post(
        "/v1/ingest",
        json=[
            {
                "person_id": "UEXP",
                "timestamp": "2025-08-16T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 60,
                "unit": "ms",
                "source": "t",
                "provenance": "t",
            }
        ],
    )
    r = client.get("/v1/export/day", params={"person_id": "UEXP", "date": "2025-08-16"})
    assert r.status_code == 200
    assert r.headers["content-type"].startswith("application/x-ndjson")
    line = r.content.splitlines()[0]
    obj = json.loads(line)
    assert obj["person_id"] == "UEXP"
