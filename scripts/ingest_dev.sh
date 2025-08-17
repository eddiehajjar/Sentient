#!/usr/bin/env bash
# ingest_dev.sh — one-touch tester + sanity checks + Cursor helper
# Usage:
#   bash ingest_dev.sh                # run full suite + sanity checks
#   bash ingest_dev.sh --cursor       # print the Cursor Super-Prompt only
#   bash ingest_dev.sh --no-sanity    # run tests only (skip uvicorn + curl sanity)
#   API_TOKEN=devtoken bash ingest_dev.sh   # override token

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INGEST_DIR="$ROOT_DIR/services/ingest"
VENV_DIR="$INGEST_DIR/.venv"
API_TOKEN_DEFAULT="devtoken"
LOG_DIR="$INGEST_DIR/.dev_logs"
PYTEST_ALL_OUT="$LOG_DIR/pytest_all.out"
PYTEST_LAST_OUT="$LOG_DIR/pytest_last.out"

mkdir -p "$LOG_DIR"

cursor_prompt() {
cat <<'EOF'
**CURSOR SUPER-PROMPT — FASTAPI INGEST TEST FIXER**

You are an expert Python/FastAPI engineer inside this repository: