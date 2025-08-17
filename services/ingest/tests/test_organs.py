from fastapi.testclient import TestClient
from app.main import app
from datetime import datetime, timedelta

client = TestClient(app)


def test_organ_insights():
    """Test organ insights endpoints with seeded data"""
    # Clear any existing data
    from app.storage import INGEST_SINK

    if INGEST_SINK.exists():
        INGEST_SINK.unlink()

    # Test date and person
    test_date = "2025-08-06"
    person_id = "UORG"

    # Create baseline data for the 7 days prior (for HRV baseline calculation)
    baseline_data = []
    for i in range(1, 8):  # 7 days prior
        baseline_date = datetime.strptime(test_date, "%Y-%m-%d") - timedelta(days=i)
        baseline_date_str = baseline_date.strftime("%Y-%m-%d")

        # Add baseline HRV data (40ms average)
        baseline_data.append(
            {
                "person_id": person_id,
                "timestamp": f"{baseline_date_str}T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 40.0,
                "unit": "ms",
                "source": "test",
                "provenance": "test",
            }
        )

        # Add baseline skin temp data (36.5C average)
        baseline_data.append(
            {
                "person_id": person_id,
                "timestamp": f"{baseline_date_str}T09:00:00Z",
                "signal_type": "SKIN_TEMP",
                "value": 36.5,
                "unit": "C",
                "source": "test",
                "provenance": "test",
            }
        )

    # Add today's data
    today_data = [
        # Today's HRV (42ms - +5% vs baseline)
        {
            "person_id": person_id,
            "timestamp": f"{test_date}T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 42.0,  # +5% vs baseline of 40
            "unit": "ms",
            "source": "test",
            "provenance": "test",
        },
        # Today's sleep efficiency (0.92 - excellent)
        {
            "person_id": person_id,
            "timestamp": f"{test_date}T10:00:00Z",
            "signal_type": "SLEEP_EFFICIENCY",
            "value": 0.92,
            "unit": "ratio",
            "source": "test",
            "provenance": "test",
        },
        # Today's skin temp (36.7C - slightly elevated)
        {
            "person_id": person_id,
            "timestamp": f"{test_date}T11:00:00Z",
            "signal_type": "SKIN_TEMP",
            "value": 36.7,  # +0.2C vs baseline
            "unit": "C",
            "source": "test",
            "provenance": "test",
        },
        # Today's activity load (650 - high)
        {
            "person_id": person_id,
            "timestamp": f"{test_date}T12:00:00Z",
            "signal_type": "ACTIVITY_LOAD",
            "value": 650.0,
            "unit": "au",
            "source": "test",
            "provenance": "test",
        },
    ]

    # Ingest all data
    all_data = baseline_data + today_data
    r = client.post("/v1/ingest", json=all_data)
    assert r.status_code == 200
    assert r.json()["accepted"] == len(all_data)

    # Test each organ
    organs = ["heart", "brain", "gut", "muscle"]
    for organ in organs:
        r = client.get(f"/v1/insights/{organ}?person_id={person_id}&date={test_date}")
        assert r.status_code == 200

        result = r.json()
        assert "organ" in result
        assert "score" in result
        assert "band" in result
        assert "drivers" in result
        assert "action" in result
        assert "why" in result

        assert result["organ"] == organ
        assert result["band"] in ["green", "amber", "red"]
        assert isinstance(result["drivers"], list)
        assert isinstance(result["score"], int)
        assert isinstance(result["action"], str)
        assert isinstance(result["why"], str)

    # Test invalid organ
    r = client.get(f"/v1/insights/liver?person_id={person_id}&date={test_date}")
    assert r.status_code == 422  # Validation error for invalid enum value
