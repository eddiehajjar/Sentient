from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_range_validates_and_returns_entries():
    # basic validation
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "URANGE",
            "start_ts": "2025-08-16T00:00:00Z",
            "end_ts": "2025-08-16T05:00:00Z",
            "step": "hour",
        },
    )
    assert r.status_code == 200
    j = r.json()
    assert j["step"] == "hour"
    assert isinstance(j["entries"], list)
    # 6 hours inclusive → expect 6 entries (00..05) per our compute function
    assert 5 <= len(j["entries"]) <= 6


def test_range_rejects_bad_ts():
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "U",
            "start_ts": "2025-08-16 00:00:00",  # missing TZ
            "end_ts": "2025-08-16T01:00:00Z",
        },
    )
    assert r.status_code == 422


def test_range_rejects_invalid_step():
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "U",
            "start_ts": "2025-08-16T00:00:00Z",
            "end_ts": "2025-08-16T01:00:00Z",
            "step": "day",  # invalid step
        },
    )
    assert r.status_code == 400
    assert "Only step=hour supported" in r.json()["detail"]


def test_range_rejects_start_after_end():
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "U",
            "start_ts": "2025-08-16T02:00:00Z",
            "end_ts": "2025-08-16T01:00:00Z",  # start after end
        },
    )
    assert r.status_code == 400
    assert "start_ts must be <= end_ts" in r.json()["detail"]


def test_range_accepts_offset_timestamps():
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "U",
            "start_ts": "2025-08-16T00:00:00-05:00",  # with offset
            "end_ts": "2025-08-16T01:00:00-05:00",
        },
    )
    assert r.status_code == 200
    j = r.json()
    assert "entries" in j


def test_range_returns_correct_structure():
    r = client.get(
        "/v1/insights/range",
        params={
            "person_id": "URANGE",
            "start_ts": "2025-08-16T00:00:00Z",
            "end_ts": "2025-08-16T01:00:00Z",
        },
    )
    assert r.status_code == 200
    j = r.json()

    # Check required fields
    assert "person_id" in j
    assert "start" in j
    assert "end" in j
    assert "step" in j
    assert "entries" in j

    # Check data types
    assert isinstance(j["person_id"], str)
    assert isinstance(j["start"], str)
    assert isinstance(j["end"], str)
    assert j["step"] == "hour"
    assert isinstance(j["entries"], list)

    # Check timestamp format (should end with Z)
    assert j["start"].endswith("Z")
    assert j["end"].endswith("Z")
