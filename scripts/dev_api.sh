#!/usr/bin/env bash
set -euo pipefail

echo "🚀 Starting Sentient API server..."

# Change to the ingest service directory
cd "$(dirname "$0")/../services/ingest"

echo "📁 Working directory: $(pwd)"

# Activate the virtual environment
if [ ! -f ".venv/bin/activate" ]; then
    echo "❌ Virtual environment not found. Please run: cd services/ingest && python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt"
    exit 1
fi

echo "🔧 Activating virtual environment..."
source .venv/bin/activate

echo "🌐 Starting uvicorn server on http://localhost:8000"
echo "📖 API docs: http://localhost:8000/docs"
echo "🛑 Press Ctrl+C to stop"

exec uvicorn app.main:app --reload --port 8000
