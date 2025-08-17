from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_insights_includes_model_version():
    r = client.get("/v1/insights/heart", params={"person_id": "U001", "date": "2025-08-16"})
    # Either we have real data or 404; accept fallback path to assert the field exists
    if r.status_code == 404:
        r = client.get(
            "/v1/insights/explain/heart",
            params={"person_id": "U001", "date": "2025-08-16", "fallback": "true"},
        )
        assert r.status_code == 200
        j = r.json()
        assert "model_version" in j and j["organ"] == "heart"
        return
    assert r.status_code == 200
    j = r.json()
    assert "model_version" in j
    assert j["organ"] == "heart"


def test_explain_endpoint_basic():
    r = client.get(
        "/v1/insights/explain/brain",
        params={"person_id": "U001", "date": "2025-08-16", "fallback": "true"},
    )
    assert r.status_code == 200
    j = r.json()
    for k in ("organ", "model_version", "score", "band", "contribs"):
        assert k in j
    assert isinstance(j["contribs"], list) and len(j["contribs"]) >= 1


def test_explain_endpoint_fallback():
    r = client.get(
        "/v1/insights/explain/gut",
        params={"person_id": "U999", "date": "2025-08-16", "fallback": "true"},
    )
    assert r.status_code == 200
    j = r.json()
    assert j["organ"] == "gut"
    assert j["model_version"] == "v0.1-rules"
    assert j["score"] == 50
    assert j["band"] == "amber"
    assert j["contribs"][0]["feature"] == "insufficient_data"


def test_explain_endpoint_no_fallback():
    r = client.get(
        "/v1/insights/explain/muscle", params={"person_id": "U999", "date": "2025-08-16"}
    )
    assert r.status_code == 404


def test_explain_contribs_structure():
    r = client.get(
        "/v1/insights/explain/heart",
        params={"person_id": "U001", "date": "2025-08-16", "fallback": "true"},
    )
    assert r.status_code == 200
    j = r.json()
    contribs = j["contribs"]
    assert isinstance(contribs, list)

    if len(contribs) > 0:
        contrib = contribs[0]
        assert "feature" in contrib
        assert "weight" in contrib
        assert "evidence" in contrib
        assert isinstance(contrib["weight"], (int, float))
        assert isinstance(contrib["evidence"], str)
