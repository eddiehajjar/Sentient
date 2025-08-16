#!/usr/bin/env bash
set -euo pipefail

echo "🌐 Starting Sentient Web app..."

# Change to the web app directory
cd "$(dirname "$0")/../apps/web"

echo "📁 Working directory: $(pwd)"

# Find the best available Node.js binary
echo "🔍 Looking for Node.js..."
NODE_BIN=""
NPM_BIN=""

# Try to find the newest Node.js under nvm
if [ -d "$HOME/.nvm/versions/node" ]; then
    NODE_DIR=$(ls -dt "$HOME/.nvm/versions/node"/*/bin 2>/dev/null | head -1)
    if [ -n "$NODE_DIR" ]; then
        NODE_BIN="$NODE_DIR/node"
        NPM_BIN="$NODE_DIR/npm"
        echo "✅ Found Node.js via nvm: $NODE_BIN"
        echo "✅ Found npm via nvm: $NPM_BIN"
    fi
fi

# Fallback to system node if nvm not available
if [ -z "$NODE_BIN" ]; then
    if command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
        NODE_BIN=$(command -v node)
        NPM_BIN=$(command -v npm)
        echo "✅ Found system Node.js: $NODE_BIN"
        echo "✅ Found system npm: $NPM_BIN"
    else
        echo "❌ Node.js or npm not found. Please install Node.js or nvm."
        echo "   Visit: https://nodejs.org/ or https://github.com/nvm-sh/nvm"
        exit 1
    fi
fi

# Check if node_modules exists
if [ ! -d "node_modules" ]; then
    echo "📦 Installing dependencies..."
    "$NPM_BIN" install
fi

echo "🚀 Starting Vite dev server on http://localhost:5173"
echo "🛑 Press Ctrl+C to stop"

exec "$NODE_BIN" node_modules/vite/bin/vite.js