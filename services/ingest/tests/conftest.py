import os

os.environ.setdefault("API_TOKEN", "devtoken")

import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.auth import get_token_dep


@pytest.fixture(autouse=True)
def _bypass_auth_for_most_tests(request):
    """
    Bypass bearer auth for all tests EXCEPT the auth suite.
    This keeps the suite fast/clean while allowing test_auth.py to exercise real auth.
    """
    if request.module.__name__.endswith("test_auth"):
        yield
        return

    app.dependency_overrides[get_token_dep] = lambda: True
    yield
    app.dependency_overrides.clear()


@pytest.fixture
def client():
    """
    Default TestClient that *does* attach a bearer token if API_TOKEN is set.
    test_auth.py can still construct its own raw TestClient inside tests when needed.
    """
    headers = {}
    token = os.environ.get("API_TOKEN")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return TestClient(app, headers=headers)
