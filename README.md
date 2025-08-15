# Internal Data Streaming (MVP skeleton)

A monorepo to fuse **wearables (WHOOP/Apple/Garmin)** with **static DNA** and **dynamic RNA** (simulated at first)
into daily **Train / Recover / Fuel** insights.

## Quick start

```bash
# 1) Create and activate virtual env
cd services/ingest
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

# 2) Run API locally
uvicorn app.main:app --reload --port 8000

# 3) Open docs
# http://127.0.0.1:8000/docs
```

## Repo layout

```text
apps/web/                  # (placeholder) front-end app
services/ingest/           # FastAPI service for ingestion & fusion
  app/
  tests/
packages/common/python/    # Shared Python utilities & schemas
data/sample/               # Mock data (wearables, DNA, RNA)
docs/                      # Schema, consent, privacy, contribution, etc.
scripts/                   # Local utilities (e.g., simulate_fusion.py)
.github/                   # CI, issue/PR templates
```

## Branching & collaboration
- **Main**: protected, release-ready.
- **Dev**: integration branch.
- **Feature branches**: `feat/<area>`, PR into `dev` with code review.
- Require PR checks (CI) to merge; CODEOWNERS review for critical files.

## Contribution
- See `docs/CONTRIBUTING.md` and PR template.
- Run `pre-commit install` after creating your venv (formatting & lint on commit).
- Solo setup
