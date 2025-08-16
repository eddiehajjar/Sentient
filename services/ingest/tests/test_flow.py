from fastapi.testclient import TestClient
from app.main import app
from datetime import datetime, timezone

client = TestClient(app)

def test_flow_integration():
    """Test complete flow: ingest -> features -> fuse"""
    # Clear any existing data by truncating the file
    from app.storage import INGEST_SINK
    if INGEST_SINK.exists():
        INGEST_SINK.unlink()
    
    # Test data for person UTEST on 2025-01-15
    test_date = "2025-01-15"
    test_data = [
        {
            "person_id": "UTEST",
            "timestamp": f"{test_date}T08:00:00Z",
            "signal_type": "HRV_RMSSD",
            "value": 45.2,
            "unit": "ms",
            "source": "test",
            "provenance": "test"
        },
        {
            "person_id": "UTEST", 
            "timestamp": f"{test_date}T09:00:00Z",
            "signal_type": "SKIN_TEMP",
            "value": 36.8,
            "unit": "C",
            "source": "test",
            "provenance": "test"
        },
        {
            "person_id": "UTEST",
            "timestamp": f"{test_date}T10:00:00Z", 
            "signal_type": "SLEEP_EFFICIENCY",
            "value": 0.85,
            "unit": "ratio",
            "source": "test",
            "provenance": "test"
        },
        {
            "person_id": "UTEST",
            "timestamp": f"{test_date}T11:00:00Z",
            "signal_type": "ACTIVITY_LOAD",
            "value": 300.0,
            "unit": "au",
            "source": "test", 
            "provenance": "test"
        }
    ]
    
    # Step 1: Ingest data
    r = client.post("/v1/ingest", json=test_data)
    assert r.status_code == 200
    assert r.json()["accepted"] == 4
    assert r.json()["rejected"] == 0
    
    # Step 2: Get daily features
    r = client.get(f"/v1/features/daily?person_id=UTEST&date={test_date}")
    assert r.status_code == 200
    features = r.json()
    assert features["person_id"] == "UTEST"
    assert features["date"] == test_date
    assert "features" in features
    
    # Step 3: Fuse readiness score
    r = client.post("/v1/fuse", json={"person_id": "UTEST", "date": test_date})
    assert r.status_code == 200
    fuse_result = r.json()
    assert "score" in fuse_result
    assert "band" in fuse_result
    assert "action" in fuse_result
    assert "why" in fuse_result
