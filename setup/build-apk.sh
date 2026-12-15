#!/bin/zsh
# Builds the Android APK of the game: build/honeyworks.apk, ready to copy to a tablet
# or phone and install (allow "install unknown apps" there), and installs it straight
# away if an Android device is plugged in with USB debugging on.
# Needs: Godot 4.8 + its export templates, Java 17 (brew openjdk@17) and the Android SDK
# in ~/Library/Android/sdk (with platform-tools, build-tools and cmdline-tools/latest).
# Signed with Godot's debug key.
# Usage: setup/build-apk.sh [--no-install]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_PATH:-/Applications/Godot.app/Contents/MacOS/Godot}"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
JAVA="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}"
PKG=org.mossandpip.honeyworks
OUT=build/honeyworks.apk
SETTINGS=$(ls -t "$HOME/Library/Application Support/Godot"/editor_settings-4*.tres 2>/dev/null | head -1)

[[ -x "$GODOT" ]] || { echo "Godot not found at $GODOT (set GODOT_PATH)."; exit 1; }
[[ -d "$SDK/platform-tools" ]] || { echo "Android SDK not found at $SDK (set ANDROID_HOME)."; exit 1; }
[[ -d "$SDK/cmdline-tools/latest" ]] || { echo "Godot needs the Android command-line tools in $SDK/cmdline-tools/latest (Google's 'Android SDK Command-line Tools')."; exit 1; }
[[ -x "$JAVA/bin/java" ]] || { echo "Java 17 not found at $JAVA (brew install openjdk@17, or set JAVA_HOME)."; exit 1; }
[[ -n "$SETTINGS" ]] || { echo "Open the Godot editor once so it writes its settings, then run this again."; exit 1; }

# Point Godot's editor settings at this SDK and Java (it reads them when exporting).
set_setting() {
	if grep -q "^$1 = " "$SETTINGS"; then
		sed -i '' "s|^$1 = .*|$1 = \"$2\"|" "$SETTINGS"
	else
		echo "$1 = \"$2\"" >> "$SETTINGS"
	fi
}
set_setting export/android/android_sdk_path "$SDK"
set_setting export/android/java_sdk_path "$JAVA"

mkdir -p build
rm -f "$OUT"
echo "Exporting the APK..."
"$GODOT" --headless --path game --import >/dev/null 2>&1 || true
"$GODOT" --headless --path game --export-debug Android "../$OUT" 2>&1 | grep -E "ERROR|error" || true
[[ -s "$OUT" ]] || { echo "Export failed: no $OUT."; exit 1; }
"$SDK/build-tools/$(ls "$SDK/build-tools" | sort -V | tail -1)/apksigner" verify "$OUT" >/dev/null 2>&1 \
	&& echo "Built and signed: $OUT ($(du -h "$OUT" | cut -f1))" \
	|| { echo "Built $OUT, but its signature didn't verify."; exit 1; }

[[ "${1:-}" == "--no-install" ]] && exit 0
ADB="$SDK/platform-tools/adb"
if "$ADB" devices | awk 'NR>1 && $2=="device"' | grep -q .; then
	echo "Installing on the connected device..."
	"$ADB" install -r "$OUT"
	"$ADB" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
	echo "Installed and opened."
else
	echo "No Android device plugged in: copy $OUT to the tablet and open it there to install."
fi
