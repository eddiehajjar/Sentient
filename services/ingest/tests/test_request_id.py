from fastapi.testclient import TestClient
from app.main import app


def test_request_id_header_propagates():
    c = TestClient(app)
    r = c.get("/v1/health", headers={"X-Request-ID": "abc-123"})
    assert r.status_code == 200
    assert r.headers.get("X-Request-ID") == "abc-123"


def test_request_id_is_generated():
    c = TestClient(app)
    r = c.get("/v1/health")
    assert r.status_code == 200
    assert r.headers.get("X-Request-ID")
