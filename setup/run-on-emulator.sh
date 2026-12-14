#!/usr/bin/env bash
# Start the TabA9Plus emulator on Hyprland workspace 5 (if not running),
# wait for boot, install the debug APK if it changed, and launch the game.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APK="$ROOT/build/honeyworks-debug.apk"
PKG="org.mossandpip.honeyworks"
WORKSPACE="${WORKSPACE:-5}"
# Draw with the PC's graphics card (smooth). EMU_GPU=swiftshader_indirect is the slow software fallback.
EMU_GPU="${EMU_GPU:-host}"
EMU="$HOME/Android/Sdk/emulator/emulator"
export ANDROID_AVD_HOME="$HOME/.config/.android/avd"
STAMP="$ROOT/build/.installed-apk-stamp"

emulator_windows() {
	hyprctl clients -j | python3 -I -c 'import json,sys; [print(c["address"], c["workspace"]["id"]) for c in json.load(sys.stdin) if c["class"]=="Emulator"]'
}

if ! pgrep -f -- "-avd TabA9Plus" >/dev/null; then
	echo "Starting TabA9Plus on workspace $WORKSPACE..."
	LOG="${TMPDIR:-/tmp}/taba9plus-emulator.log"
	if command -v hyprctl >/dev/null; then
		# Hyprland 0.57+ takes Lua in hyprctl dispatch.
		hyprctl dispatch "hl.dsp.exec_cmd('sh -c \"ANDROID_AVD_HOME=$ANDROID_AVD_HOME $EMU -avd TabA9Plus -gpu $EMU_GPU -no-snapshot-save > $LOG 2>&1\"', { workspace = '$WORKSPACE silent' })" >/dev/null
		# The exec rule only catches the emulator's first window; move any others to the workspace too.
		for i in $(seq 1 30); do [ "$(emulator_windows | wc -l)" -ge 2 ] && break; sleep 1; done
	else
		nohup "$EMU" -avd TabA9Plus -gpu "$EMU_GPU" -no-snapshot-save >/dev/null 2>&1 &
	fi
fi
if command -v hyprctl >/dev/null; then
	emulator_windows | while read -r addr ws; do
		[ "$ws" = "$WORKSPACE" ] || hyprctl dispatch "hl.dsp.window.move({ workspace = '$WORKSPACE', follow = false, window = 'address:$addr' })" >/dev/null
	done
fi
adb wait-for-device

echo -n "Waiting for boot"
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do echo -n .; sleep 2; done
echo " booted."

if [ ! -f "$STAMP" ] || [ "$APK" -nt "$STAMP" ] || ! adb shell pm path "$PKG" >/dev/null 2>&1; then
	echo "Installing $APK"
	adb install -r "$APK"
	touch "$STAMP"
fi

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
echo "Launched $PKG."
