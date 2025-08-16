SHELL := /bin/bash

PORT ?= 8000
PERSON ?= U001
DATE ?= 2025-08-16

.PHONY: test serve api web up kill routes seed
test:
	cd services/ingest && . .venv/bin/activate && python -m pytest -q
serve:
	cd services/ingest && . .venv/bin/activate && uvicorn app.main:app --reload --port 8000

kill:
	@lsof -tiTCP:$(PORT) | xargs -r kill -9

api:
	@echo "Starting API on :$(PORT)"
	cd services/ingest && . .venv/bin/activate && uvicorn app.main:app --reload --port $(PORT)

routes:
	@cd services/ingest && . .venv/bin/activate && python -c "from app.main import app; print(sorted([r.path for r in app.routes]))"

seed:
	@. services/ingest/.venv/bin/activate && python services/ingest/scripts/seed_one.py --person $(PERSON) --date $(DATE) --port $(PORT)

web:
	@bash scripts/dev_web.sh

up:
	@tmux new-session -d -s sentient 'make api PORT=$(PORT)'; tmux split-window -h 'make web'; tmux attach -t sentient
