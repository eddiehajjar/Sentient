set -e
ROOT="$(pwd)"
APP_DIR="$ROOT/Sentient"
REQ=("App" "Core" "Features" "Networking" "Services")
echo "Checking $APP_DIR"
[ -d "$APP_DIR" ] || { echo "❌ Missing Sentient/ folder"; exit 1; }
for d in "${REQ[@]}"; do
  [ -d "$APP_DIR/$d" ] || { echo "❌ Missing $d/ in Sentient/"; exit 1; }
done
if [ -d "$APP_DIR/Sentient.xcodeproj" ]; then
  echo "✅ Found Sentient.xcodeproj"
else
  echo "⚠️ No Sentient.xcodeproj yet — create the Xcode project inside Sentient/"
fi
echo "✅ Layout OK"
