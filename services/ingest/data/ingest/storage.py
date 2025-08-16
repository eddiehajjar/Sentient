from pathlib import Path
import json

DATA_DIR = Path(__file__).resolve().parents[1] / "data" / "ingest"
INGEST_SINK = DATA_DIR / "ingest.jsonl"
DATA_DIR.mkdir(parents=True, exist_ok=True)

def iter_ingest_rows():
    if not INGEST_SINK.exists():
        return
    with INGEST_SINK.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line:
                yield json.loads(line)