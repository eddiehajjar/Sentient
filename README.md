# Sentient

[![Ingest Service CI](https://github.com/eddiehajjar/Sentient/actions/workflows/ingest-ci.yml/badge.svg)](https://github.com/eddiehajjar/Sentient/actions/workflows/ingest-ci.yml)

Sentient takes wearable data (heart rate, HRV, sleep, skin temperature) plus DNA and RNA summaries and turns them into a daily read on four body systems: heart, brain, gut and muscle. Each read is a 0–100 score, a green / amber / red band, one suggested action, and the features that drove it.

I built it solo as a full stack: a Python API that ingests and scores the data, a React dashboard, and a SwiftUI iOS client.

> **Status:** prototype. Scoring is rule-based (`v0.1-rules`), the DNA and RNA inputs are simulated, and nothing here is medical advice.

## How it works

```
WHOOP / Apple Health / Garmin ─┐
DNA summaries (simulated) ─────┼─►  /v1/ingest  ─►  daily features  ─►  7-day personal baseline
RNA summaries (simulated) ─────┘   (one schema)    (HRV, sleep,         (z-scores vs. your own normal)
                                                    skin temp, load)              │
                                                                                  ▼
                                    web dashboard / iOS app  ◄──  per-organ scores + explanations
```

- **One schema for every source.** Every data point is a row of `person_id, timestamp, signal_type, value, unit, source, provenance`, validated on the way in ([docs/SCHEMA.md](docs/SCHEMA.md)).
- **Scored against your own baseline.** Daily features are compared to the person's last 7 days, not to population cutoffs, so a "low" HRV means low *for you*.
- **Explainable.** Every score comes back with the features behind it and how much each one pushed the score up or down.

## What's in the repo

| Folder | What it is |
|---|---|
| `services/ingest/` | FastAPI backend: ingest, daily features, baselines, organ scoring, fused readiness score, live vitals stream (server-sent events), PDF report, metrics. 59 pytest tests. |
| `apps/web/` | React + TypeScript dashboard: clickable body map, insight cards, timeline, person and date controls. |
| `Sentient/` | iOS app. `Sentient.xcodeproj` is the current app (dashboard, live stream, organ detail, export, settings). `App/` and `Core/` hold earlier modules (HealthKit reader, Bluetooth heart-rate strap client, animated body view) that aren't wired into the Xcode target yet. |
| `packages/common/` | Shared Python schemas. |
| `data/sample/` | Small simulated wearable, DNA and RNA files. |
| `docs/` | Schema, dev guide, roadmap, consent and privacy drafts. |

## Main API endpoints

| Endpoint | Returns |
|---|---|
| `POST /v1/ingest` | Validates and stores data points (bearer token required) |
| `GET /v1/features/daily` | One person's daily feature rollup |
| `GET /v1/baseline` | Their 7-day baseline |
| `GET /v1/insights/{organ}` | Score, band, action and drivers for one organ |
| `GET /v1/insights/explain/{organ}` | Per-feature contributions to that score |
| `GET /v1/insights/range` | Scores over a time range, for playback |
| `POST /v1/fuse` | One overall readiness score |
| `GET /v1/vitals/stream` | Live heart-rate stream (server-sent events) |
| `GET /v1/report/pdf` | A one-page PDF report |

Full interactive docs are at `http://127.0.0.1:8000/docs` once the API is running.

## Run it locally

Requires Python 3.11+ and Node 20+.

```bash
# API
cd services/ingest
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export API_TOKEN=devtoken
uvicorn app.main:app --reload --port 8000

# Load a sample day (second terminal, from the repo root)
make seed

# Web dashboard (third terminal)
cd apps/web && npm install && npm run dev    # http://localhost:5173

# Tests (from the repo root)
pytest -q
```

For the iOS app, open `Sentient/Sentient.xcodeproj` in Xcode and point it at the API in Settings. HealthKit and Bluetooth need a physical device; see [ios/README_iOS_SETUP.md](ios/README_iOS_SETUP.md).

## Next steps

- Replace the rule-based scores with a model trained on real paired wearable + omics data, and measure whether the DNA/RNA inputs actually improve on wearables alone.
- Connect real WHOOP, Apple Health and Garmin data instead of CSV mocks.
- Wire the HealthKit and Bluetooth modules into the Xcode app.

## License

MIT. See [LICENSE](LICENSE).
