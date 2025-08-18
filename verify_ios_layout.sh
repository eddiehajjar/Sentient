#!/usr/bin/env bash
set -euo pipefail
APP_DIR="Sentient/Sentient"
echo "Verifying iOS layout at: $APP_DIR"
need=(App Core Features Networking Services)
for d in "${need[@]}"; do
  if [ ! -d "$APP_DIR/$d" ]; then
    echo "❌ Missing: $APP_DIR/$d"
    exit 1
  fi
done
echo "✅ Folders present."

echo "- Checking duplicate AppState …"
cnt=$(grep -R --line-number --include='*.swift' 'class AppState' "$APP_DIR" | wc -l | tr -d ' ')
if [ "$cnt" -gt 1 ]; then
  echo "❌ Multiple AppState declarations found:"
  grep -R --line-number --include='*.swift' 'class AppState' "$APP_DIR"
  exit 1
fi
echo "✅ Single AppState."

echo "- Checking EventSource visibility …"
if grep -R --line-number --include='*.swift' '^public .*EventSource' "$APP_DIR" ; then
  echo "⚠️ EventSource is public. Ensure any returned types are also public or make it internal."
else
  echo "✅ EventSource not public (internal)."
fi

echo "- Searching for 'override init(' …"
grep -R --line-number --include='*.swift' 'override init(' "$APP_DIR" || echo "✅ none found"

echo "🎉 Verification passed."
