#!/usr/bin/env bash
# Records the real game render (Godot Movie Maker) of an autotest run, on workspace 5.
# _tools/art/capture.sh <autotest mode> <out dir> <seconds> [fps]
set -eu
mode=$1; out=$2; secs=$3; fps=${4:-10}
root=$(cd "$(dirname "$0")/../.." && pwd)
rm -rf "$out"; mkdir -p "$out"
frames=$(( secs * fps ))
cmd="cd $root/game && godot --path . --resolution 1920x1200 --write-movie $out/f.png --fixed-fps $fps --quit-after $frames -- --autotest=$mode > $out/log.txt 2>&1; touch $out/done"
if command -v hyprctl >/dev/null; then
	hyprctl dispatch "hl.dsp.exec_cmd('sh -c \"$cmd\"', { workspace = '5 silent' })" >/dev/null
else
	sh -c "$cmd" &
fi
for i in $(seq 1 $(( secs * 6 + 120 ))); do
	[ -f "$out/done" ] && break
	sleep 0.5
done
ls "$out" | grep -c "^f" || true
