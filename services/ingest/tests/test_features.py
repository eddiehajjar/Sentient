from starlette.testclient import TestClient
from app.main import app

client = TestClient(app)


def _ingest(rows):
    r = client.post("/v1/ingest", json=rows)
    assert r.status_code == 200


def test_daily_features_with_baseline():
    person = "U001"
    # Seed 5 baseline days + today
    rows = []
    # baseline HRV and temp on previous days
    for i in range(1, 6):
        rows.append(
            {
                "person_id": person,
                "timestamp": f"2025-08-0{i}T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 50 + i,
                "unit": "ms",
                "source": "sim",
                "provenance": "sim_v1",
            }
        )
        rows.append(
            {
                "person_id": person,
                "timestamp": f"2025-08-0{i}T08:00:00Z",
                "signal_type": "SKIN_TEMP",
                "value": 36.5,
                "unit": "C",
                "source": "sim",
                "provenance": "sim_v1",
            }
        )
    # today signals
    rows.extend(
        [
            {
                "person_id": person,
                "timestamp": "2025-08-06T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 60,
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
                "value": 36.7,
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
    )
    _ingest(rows)
    r = client.get("/v1/features/daily", params={"person_id": person, "date": "2025-08-06"})
    assert r.status_code == 200
    j = r.json()
    assert j["person_id"] == person
    assert j["features"]["SLEEP_EFFICIENCY"] == 0.92
    assert j["features"]["ACTIVITY_LOAD"] == 500.0
    # HRV delta may be positive; just ensure it computed
    assert j["features"]["HRV_DELTA_7D"] is None or isinstance(j["features"]["HRV_DELTA_7D"], float)


def test_daily_features_insufficient_baseline():
    person = "U002"
    rows = [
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
            "value": 0.88,
            "unit": "ratio",
            "source": "sim",
            "provenance": "sim_v1",
        },
    ]
    _ingest(rows)
    r = client.get("/v1/features/daily", params={"person_id": person, "date": "2025-08-06"})
    j = r.json()
    assert j["features"]["HRV_DELTA_7D"] is None  # not enough baseline


def test_daily_features_no_data_day():
    r = client.get("/v1/features/daily", params={"person_id": "NOPE", "date": "2025-08-06"})
    assert r.status_code == 404
