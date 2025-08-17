from starlette.testclient import TestClient
from app.main import app

client = TestClient(app)


def seed(person):
    rows = [
        {
            "person_id": person,
            "timestamp": "2025-08-01T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 50,
            "unit": "ms",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-02T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 50,
            "unit": "ms",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-03T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 50,
            "unit": "ms",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-04T23:10:00Z",
            "signal_type": "SLEEP_EFFICIENCY",
            "value": 0.93,
            "unit": "ratio",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-05T12:00:00Z",
            "signal_type": "SKIN_TEMP",
            "value": 36.5,
            "unit": "C",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-06T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 55,
            "unit": "ms",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-06T23:10:00Z",
            "signal_type": "SLEEP_EFFICIENCY",
            "value": 0.92,
            "unit": "ratio",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-06T12:00:00Z",
            "signal_type": "SKIN_TEMP",
            "value": 36.6,
            "unit": "C",
            "source": "sim",
            "provenance": "sim_v1",
        },
        {
            "person_id": person,
            "timestamp": "2025-08-06T20:00:00Z",
            "signal_type": "ACTIVITY_LOAD",
            "value": 500,
            "unit": "au",
            "source": "sim",
            "provenance": "sim_v1",
        },
    ]
    client.post("/v1/ingest", json=rows)


def test_fuse_happy_path():
    seed("U010")
    r = client.post("/v1/fuse", json={"person_id": "U010", "date": "2025-08-06"})
    assert r.status_code == 200
    j = r.json()
    assert 0 <= j["score"] <= 100
    assert j["band"] in ["green", "amber", "red"]
    assert isinstance(j["why"], list)
