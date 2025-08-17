import os
import json
from typing import Any, Dict

_CONFIG: Dict[str, Any] = {}
_PATH = os.environ.get(
    "CONFIG_PATH", os.path.join(os.path.dirname(__file__), "config.defaults.json")
)


def load_config() -> Dict[str, Any]:
    global _CONFIG
    try:
        with open(_PATH, "r", encoding="utf-8") as f:
            _CONFIG = json.load(f)
    except Exception:
        _CONFIG = {}
    return _CONFIG


def get_config() -> Dict[str, Any]:
    if not _CONFIG:
        load_config()
    return _CONFIG


def get_thresholds() -> Dict[str, Any]:
    cfg = get_config()
    return cfg.get("thresholds", {})
