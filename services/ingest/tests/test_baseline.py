from datetime import date as _date, timedelta
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def _post(points):
    r = client.post("/v1/ingest", json=points)
    assert r.status_code == 200


def test_baseline_and_zscores_flow():
    # Seed 7 prior days + target day
    start = _date(2025, 8, 8)
    for i in range(7):
        day = start + timedelta(days=i)
        iso = str(day)
        pts = [
            {
                "person_id": "UZ",
                "timestamp": f"{iso}T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 60 + i,
                "unit": "ms",
                "source": "sim",
                "provenance": "t",
            },
            {
                "person_id": "UZ",
                "timestamp": f"{iso}T23:00:00Z",
                "signal_type": "SLEEP_EFFICIENCY",
                "value": 0.90,
                "unit": "ratio",
                "source": "sim",
                "provenance": "t",
            },
            {
                "person_id": "UZ",
                "timestamp": f"{iso}T12:00:00Z",
                "signal_type": "SKIN_TEMP",
                "value": 36.9,
                "unit": "C",
                "source": "sim",
                "provenance": "t",
            },
            {
                "person_id": "UZ",
                "timestamp": f"{iso}T20:00:00Z",
                "signal_type": "ACTIVITY_LOAD",
                "value": 500,
                "unit": "au",
                "source": "sim",
                "provenance": "t",
            },
        ]
        _post(pts)
    target = _date(2025, 8, 16)
    # Target day slightly below HRV mean to get a negative z
    _post(
        [
            {
                "person_id": "UZ",
                "timestamp": "2025-08-16T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 55,
                "unit": "ms",
                "source": "sim",
                "provenance": "t",
            },
            {
                "person_id": "UZ",
                "timestamp": "2025-08-16T23:00:00Z",
                "signal_type": "SLEEP_EFFICIENCY",
                "value": 0.92,
                "unit": "ratio",
                "source": "sim",
                "provenance": "t",
            },
        ]
    )

    r = client.get(
        "/v1/baseline", params={"person_id": "UZ", "date": str(target), "lookback_days": 7}
    )
    assert r.status_code == 200
    b = r.json()["baselines"]
    assert "HRV_RMSSD" in b and b["HRV_RMSSD"]["n"] >= 5.0

    r = client.get("/v1/features/daily", params={"person_id": "UZ", "date": str(target)})
    assert r.status_code == 200
    j = r.json()
    assert "features" in j and "features_z" in j and "baselines" in j
    # Ensure z-score key exists for seeded signals
    z = j["features_z"]
    assert "HRV_RMSSD_z" in z

    # Insights still work and include model_version
    r = client.get("/v1/insights/heart", params={"person_id": "UZ", "date": str(target)})
    assert r.status_code == 200
    assert "model_version" in r.json()
