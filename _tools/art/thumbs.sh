#!/bin/bash
# Level picker thumbnails: opens each level in the real game window (1920x1200), grabs
# the frame at 0.9 s (pieces still in the tray) and saves a small PNG to
# game/art/ui/thumbs/level-NN.png. Usage: _tools/art/thumbs.sh [level numbers...]
set -euo pipefail
cd "$(dirname "$0")/../.."
LEVELS=("${@:-}")
[[ -z "${LEVELS[0]}" ]] && LEVELS=($(seq 1 $(grep -c '"res://levels/' game/scripts/game.gd)))
TMP=$(mktemp -d)
printf '[display]\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1200\n' > game/override.cfg
trap 'rm -f game/override.cfg; rm -rf "$TMP"' EXIT
for n in "${LEVELS[@]}"; do
  mode="shot$n"
  rm -f "$TMP"/*.png
  godot --path game --write-movie "$TMP/f.png" --fixed-fps 10 --quit-after 10 -- --autotest=$mode >/dev/null 2>&1 || true
  frame=$(ls "$TMP"/f0*.png | tail -1)
  magick "$frame" -resize 336x210 "game/art/ui/thumbs/level-$(printf %02d $n).png"
  echo "level $n <- $(basename "$frame")"
done
