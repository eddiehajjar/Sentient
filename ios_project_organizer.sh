#!/usr/bin/env bash
# ---- SENTIENT IOS PROJECT ORGANIZER (safe & idempotent) ----
set -euo pipefail

ROOT="${PWD}"
echo "Repo root: $ROOT"
echo

# 1) Ensure we are at repo root (should contain 'Sentient' folder that has .xcodeproj)
if [ ! -d "Sentient" ]; then
  echo "❌ This script must be run from the repo root (where the 'Sentient' folder lives)."
  exit 1
fi

# 2) Canonical iOS layout under app bundle folder:
APP_DIR="Sentient/Sentient"
mkdir -p "$APP_DIR"
for d in App Core Features Networking Services; do
  mkdir -p "$APP_DIR/$d"
done

echo "✅ Ensured $APP_DIR/{App,Core,Features,Networking,Services} exist."

# 3) Move any code from legacy locations into the canonical place (no overwrite)
move_if_exists() {
  src="$1"
  dest_dir="$2"
  if [ -e "$src" ]; then
    echo "→ Moving from: $src → $dest_dir"
    # move contents, not the folder itself (so we can merge safely)
    shopt -s dotglob nullglob
    for f in "$src"/*; do
      base="$(basename "$f")"
      if [ -e "$dest_dir/$base" ]; then
        echo "   ⚠️ Already exists, keeping existing: $dest_dir/$base"
      else
        mv "$f" "$dest_dir/"
        echo "   ✅ Moved: $base"
      fi
    done
    shopt -u dotglob nullglob
    rmdir "$src" 2>/dev/null || true
  fi
}

# Known legacy spots we've seen:
move_if_exists "ios/Sentient/App"        "$APP_DIR/App"
move_if_exists "ios/Sentient/Core"       "$APP_DIR/Core"
move_if_exists "ios/Sentient/Features"   "$APP_DIR/Features"
move_if_exists "ios/Sentient/Networking" "$APP_DIR/Networking"
move_if_exists "ios/Sentient/Services"   "$APP_DIR/Services"

# Also move if someone accidentally put these at repo root under Sentient/
move_if_exists "Sentient/App"        "$APP_DIR/App"
move_if_exists "Sentient/Core"       "$APP_DIR/Core"
move_if_exists "Sentient/Features"   "$APP_DIR/Features"
move_if_exists "Sentient/Networking" "$APP_DIR/Networking"
move_if_exists "Sentient/Services"   "$APP_DIR/Services"

# 4) Remove known-bad nested duplicate folder if it exists
if [ -d "Sentient/Sentient/Sentient" ]; then
  echo "🧹 Removing nested duplicate: Sentient/Sentient/Sentient"
  rm -rf "Sentient/Sentient/Sentient"
fi

# 5) Remove template ContentView.swift if we have our own views (optional but common)
if [ -f "$APP_DIR/ContentView.swift" ]; then
  # Only delete the template if we have real views under Features or UI already
  if ls "$APP_DIR/Features"/*.swift >/dev/null 2>&1 || ls "$APP_DIR/App"/*.swift >/dev/null 2>&1; then
    echo "🧹 Removing template ContentView.swift"
    rm -f "$APP_DIR/ContentView.swift"
  fi
fi

# 6) Quick integrity checks (no edits, just reporting)
echo
echo "🔎 Integrity checks"

echo "- Searching for stray 'override init(' …"
grep -R --line-number --include='*.swift' 'override init(' . || echo "  ✅ none found"

echo "- Searching for stray 'public final class EventSource' …"
grep -R --line-number --include='*.swift' 'public final class EventSource' . || echo "  ✅ none found"

echo "- Searching for duplicate AppState declarations …"
grep -R --line-number --include='*.swift' 'class AppState' . || true

# 7) Show final tree for the app folder
echo
echo "📁 Final app tree:"
( cd "$APP_DIR" && find . -maxdepth 2 -type f -name '*.swift' | sort )

# 8) Create a lightweight verifier script you can run anytime
cat > verify_ios_layout.sh <<'SH'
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
SH
chmod +x verify_ios_layout.sh
echo
echo "✅ Created verifier: ./verify_ios_layout.sh"

# 9) Git status hint
echo
echo "🧭 Next:"
echo "   1) Run: ./verify_ios_layout.sh"
echo "   2) In Xcode, REMOVE any old references that point outside Sentient/Sentient/, then"
echo "      File → Add Files to "Sentient"… and add: App, Core, Features, Networking, Services (from Sentient/Sentient/)"
echo "      Options: Copy items OFF, Create groups, Add to target ✅ Sentient"
echo "   3) Commit and push:"
cat <<'GIT'
git add -A
git commit -m "iOS: normalize layout; move code into Sentient/Sentient; add verifier"
git push -u origin ios-app-bootstrap
GIT

echo "Done."
