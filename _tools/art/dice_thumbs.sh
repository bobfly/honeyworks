#!/bin/bash
# Dice meadow pictures: opens each made level (game/levels/data/deck.json, or the names
# given) in the real game window, grabs the frame at 0.9 s and saves a small JPEG to
# game/art/ui/dice-thumbs/<name>.jpg. Four at a time.
# Usage: _tools/art/dice_thumbs.sh [names...]
set -euo pipefail
cd "$(dirname "$0")/../.."
NAMES=("$@")
[[ ${#NAMES[@]} -eq 0 ]] && NAMES=($(python3 -I -c 'import json;print(" ".join(json.load(open("game/levels/data/deck.json"))))'))
mkdir -p game/art/ui/dice-thumbs
TMP=$(mktemp -d)
printf '[display]\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1200\n' > game/override.cfg
trap 'rm -f game/override.cfg; rm -rf "$TMP"' EXIT
shot() {
  local n=$1 d="$2/$1"
  mkdir -p "$d"
  godot --path game --write-movie "$d/f.png" --fixed-fps 10 --quit-after 10 -- "--autotest=data:$n:shot" >/dev/null 2>&1 || true
  magick "$(ls "$d"/f0*.png | tail -1)" -resize 336x210 -quality 85 "game/art/ui/dice-thumbs/$n.jpg"
  rm -rf "$d"
  echo "$n"
}
export -f shot
printf '%s\n' "${NAMES[@]}" | xargs -P 4 -I{} bash -c 'shot {} '"$TMP"
