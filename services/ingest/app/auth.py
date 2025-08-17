import os
from fastapi import HTTPException, Header
from typing import Optional


def get_token_dep(authorization: Optional[str] = Header(None)):
    """Validate bearer token from Authorization header."""
    if not authorization:
        raise HTTPException(status_code=401, detail="Missing Authorization header")

    if not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Invalid Authorization format")

    token = authorization[7:]  # Remove "Bearer " prefix
    expected_token = os.environ.get("API_TOKEN")

    if not expected_token:
        raise HTTPException(status_code=500, detail="API_TOKEN not configured")

    if token != expected_token:
        raise HTTPException(status_code=401, detail="Invalid token")

    return token
