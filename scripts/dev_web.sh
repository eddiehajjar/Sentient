#!/usr/bin/env bash
set -euo pipefail

echo "🌐 Starting Sentient Web app..."

# Change to the web app directory
cd "$(dirname "$0")/../apps/web"

echo "📁 Working directory: $(pwd)"

# Find the best available Node.js binary
echo "🔍 Looking for Node.js..."
NODE_BIN=""

# Try to find the newest Node.js under nvm
if [ -d "$HOME/.nvm/versions/node" ]; then
    NODE_BIN=$(ls -dt "$HOME/.nvm/versions/node"/*/bin/node 2>/dev/null | head -1)
    if [ -n "$NODE_BIN" ]; then
        echo "✅ Found Node.js via nvm: $NODE_BIN"
    fi
fi

# Fallback to system node if nvm not available
if [ -z "$NODE_BIN" ]; then
    if command -v node >/dev/null 2>&1; then
        NODE_BIN=$(command -v node)
        echo "✅ Found system Node.js: $NODE_BIN"
    else
        echo "❌ Node.js not found. Please install Node.js or nvm."
        echo "   Visit: https://nodejs.org/ or https://github.com/nvm-sh/nvm"
        exit 1
    fi
fi

# Check if node_modules exists
if [ ! -d "node_modules" ]; then
    echo "📦 Installing dependencies..."
    
    # Try to enable corepack and install
    if command -v npm >/dev/null 2>&1; then
        echo "🔧 Enabling corepack..."
        "$NODE_BIN" ./node_modules/.bin/corepack enable 2>/dev/null || true
        
        echo "📥 Running npm install..."
        npm install
    else
        echo "❌ npm not found. Please install npm or run 'npm install' manually."
        exit 1
    fi
fi

echo "🚀 Starting Vite dev server on http://localhost:5173"
echo "🛑 Press Ctrl+C to stop"

exec "$NODE_BIN" node_modules/vite/bin/vite.js
