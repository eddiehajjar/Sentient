import os
from fastapi.testclient import TestClient
from app.main import app
from app.auth import get_token_dep


# Use the client fixture from conftest.py instead


# API token is now handled by conftest.py _ensure_api_token fixture


def test_ingest_without_auth_header():
    """Test that /v1/ingest returns 401 without Authorization header"""
    # Create client without auth headers
    c = TestClient(app)
    response = c.post("/v1/ingest", json=[])
    assert response.status_code == 401
    assert "Missing Authorization header" in response.json()["detail"]


def test_ingest_with_correct_token(client):
    """Test that /v1/ingest works with correct Authorization header"""
    # Send minimal valid ingest data
    data = [
        {
            "person_id": "U001",
            "timestamp": "2025-08-16T12:00:00Z",
            "signal_type": "RESTING_HR",
            "value": 70,
            "unit": "bpm",
            "source": "test",
            "provenance": "test",
        }
    ]

    response = client.post("/v1/ingest", json=data)
    assert response.status_code == 200
    assert response.json()["accepted"] == 1


def test_ingest_with_invalid_token(client):
    """Test that /v1/ingest returns 401 with invalid token"""
    headers = {"Authorization": "Bearer wrong_token"}
    response = client.post("/v1/ingest", json=[], headers=headers)
    assert response.status_code == 401
    assert "Invalid token" in response.json()["detail"]


def test_ingest_with_invalid_format(client):
    """Test that /v1/ingest returns 401 with invalid Authorization format"""
    headers = {"Authorization": "InvalidFormat token"}
    response = client.post("/v1/ingest", json=[], headers=headers)
    assert response.status_code == 401
    assert "Invalid Authorization format" in response.json()["detail"]


def test_pdf_without_auth_header():
    """Test that /v1/report/pdf returns 401 without Authorization header"""
    # Create client without auth headers
    c = TestClient(app)
    response = c.get("/v1/report/pdf?person_id=U001&date=2025-08-16")
    assert response.status_code == 401
    assert "Missing Authorization header" in response.json()["detail"]


def test_pdf_with_correct_token(client):
    """Test that /v1/report/pdf works with correct Authorization header"""
    response = client.get("/v1/report/pdf?person_id=U001&date=2025-08-16")
    assert response.status_code == 200
    assert response.headers["content-type"] == "application/pdf"


def test_pdf_with_invalid_token(client):
    """Test that /v1/report/pdf returns 401 with invalid token"""
    headers = {"Authorization": "Bearer wrong_token"}
    response = client.get("/v1/report/pdf?person_id=U001&date=2025-08-16", headers=headers)
    assert response.status_code == 401
    assert "Invalid token" in response.json()["detail"]


def test_no_token_configured():
    """Test that endpoints return 500 when API_TOKEN is not configured"""
    # Remove API_TOKEN from environment
    original_token = os.environ.get("API_TOKEN")
    if "API_TOKEN" in os.environ:
        del os.environ["API_TOKEN"]

    try:
        c = TestClient(app)
        headers = {"Authorization": "Bearer any_token"}
        response = c.post("/v1/ingest", json=[], headers=headers)
        assert response.status_code == 500
        assert "API_TOKEN not configured" in response.json()["detail"]
    finally:
        # Restore original token
        if original_token:
            os.environ["API_TOKEN"] = original_token


def test_pdf_with_override_bypass_auth():
    """Example: bypass auth for this single test"""
    app.dependency_overrides[get_token_dep] = lambda: True
    c = TestClient(app)
    r = c.get("/v1/report/pdf?person_id=U1&date=2025-08-16")
    app.dependency_overrides.clear()
    assert r.status_code in (200, 404)  # PDF may 404 if no data; auth is bypassed
