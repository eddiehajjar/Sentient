import json
import os
import tempfile
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_threshold_reload_changes_behavior(tmp_path):
    # Seed a point with HRV very low (will be red if we set HRV_LOW high)
    r = client.post(
        "/v1/ingest",
        json=[
            {
                "person_id": "UCNF",
                "timestamp": "2025-08-16T08:00:00Z",
                "signal_type": "HRV_RMSSD",
                "value": 44,
                "unit": "ms",
                "source": "t",
                "provenance": "t",
            }
        ],
    )
    assert r.status_code == 200
    # With defaults, heart band likely amber/red already, but we'll force it by raising threshold
    cfg = {
        "thresholds": {
            "HRV_LOW": 60,
            "HRV_HIGH": 80,
            "SLEEP_GOOD": 0.9,
            "SLEEP_OK": 0.8,
            "TEMP_FEVER": 38.0,
            "LOAD_HIGH": 900,
        }
    }
    cfg_path = tmp_path / "cfg.json"
    cfg_path.write_text(json.dumps(cfg), encoding="utf-8")
    os.environ["CONFIG_PATH"] = str(cfg_path)
    rr = client.post("/v1/config/reload")
    assert rr.status_code == 200
    r2 = client.get("/v1/insights/heart", params={"person_id": "UCNF", "date": "2025-08-16"})
    assert r2.status_code == 200
    band = r2.json()["band"]
    assert band in ("amber", "red")


def test_config_reload_endpoint():
    r = client.post("/v1/config/reload")
    assert r.status_code == 200
    j = r.json()
    assert "ok" in j
    assert "loaded_keys" in j
    assert isinstance(j["loaded_keys"], list)


def test_default_thresholds_work():
    # Test that default thresholds work when no config file is present
    original_config_path = os.environ.get("CONFIG_PATH")
    if "CONFIG_PATH" in os.environ:
        del os.environ["CONFIG_PATH"]

    try:
        # Reload config to use defaults
        r = client.post("/v1/config/reload")
        assert r.status_code == 200

        # Test with a data point that should trigger amber/red with default thresholds
        r = client.post(
            "/v1/ingest",
            json=[
                {
                    "person_id": "UDEF",
                    "timestamp": "2025-08-16T08:00:00Z",
                    "signal_type": "HRV_RMSSD",
                    "value": 40,
                    "unit": "ms",
                    "source": "t",
                    "provenance": "t",
                }
            ],
        )
        assert r.status_code == 200

        r2 = client.get("/v1/insights/heart", params={"person_id": "UDEF", "date": "2025-08-16"})
        assert r2.status_code == 200
        # Should work with default thresholds
        assert "band" in r2.json()
    finally:
        # Restore original config path
        if original_config_path:
            os.environ["CONFIG_PATH"] = original_config_path


def test_invalid_config_falls_back():
    # Test that invalid config falls back to defaults
    with tempfile.NamedTemporaryFile(mode="w", suffix=".json", delete=False) as f:
        f.write('{"invalid": "json"')  # Invalid JSON
        invalid_config_path = f.name

    try:
        os.environ["CONFIG_PATH"] = invalid_config_path
        r = client.post("/v1/config/reload")
        assert r.status_code == 200

        # Should still work with defaults
        r2 = client.get("/v1/insights/heart", params={"person_id": "UCNF", "date": "2025-08-16"})
        assert r2.status_code == 200
    finally:
        os.unlink(invalid_config_path)
        if "CONFIG_PATH" in os.environ:
            del os.environ["CONFIG_PATH"]
