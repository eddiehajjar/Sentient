.PHONY: test serve api web up
test:
	cd services/ingest && . .venv/bin/activate && python -m pytest -q
serve:
	cd services/ingest && . .venv/bin/activate && uvicorn app.main:app --reload --port 8000
api:
	bash scripts/dev_api.sh
web:
	bash scripts/dev_web.sh
up:
	( command -v tmux >/dev/null && tmux new-session -d -s sentient 'bash scripts/dev_api.sh' \; split-window -h 'bash scripts/dev_web.sh' \; attach ) || ( echo 'Install tmux for split sessions, or run `make api` and `make web` in two terminals.' )
