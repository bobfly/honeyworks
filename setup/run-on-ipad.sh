#!/bin/zsh
# Exports the game for iOS, builds it with Xcode, installs it on the iPad and opens it.
# Needs: Godot 4.8 + export templates, Xcode signed in to team QY76X6Z282, the iPad
# plugged in and unlocked. Usage: setup/run-on-ipad.sh [device-udid]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_PATH:-/Applications/Godot.app/Contents/MacOS/Godot}"
DEVICE="${1:-00008030-0016711C14BA202E}"   # Bob's iPad (iPad 9th gen)
TEAM=QY76X6Z282
BUNDLE=org.mossandpip.honeyworks

mkdir -p build/ios
"$GODOT" --headless --path game --import >/dev/null 2>&1 || true
"$GODOT" --headless --path game --export-debug iOS ../build/ios/honeyworks.ipa >/dev/null
xcodebuild -project build/ios/honeyworks.xcodeproj -scheme honeyworks -configuration Debug \
  -destination "id=$DEVICE" -derivedDataPath build/ios/dd -allowProvisioningUpdates \
  DEVELOPMENT_TEAM=$TEAM build | grep -E "error:|\*\* BUILD" || true
APP=build/ios/dd/Build/Products/Debug-iphoneos/honeyworks.app
[[ -x "$APP/honeyworks" ]] || { echo "Build failed (see above)."; exit 1; }
xcrun devicectl device install app --device "$DEVICE" "$APP"
xcrun devicectl device process launch --device "$DEVICE" $BUNDLE
