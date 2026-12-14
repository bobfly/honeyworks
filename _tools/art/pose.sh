#!/usr/bin/env bash
# Tile of poses: _tools/art/pose.sh <moss|pip> <anim> <t1,t2,...> <out.png>
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
cmd="cd $root/game && godot --path . --resolution 1280x800 --write-movie $tmp/f.png --fixed-fps 10 -s $root/_tools/art/pose.gd -- $1 $2 $3 > $tmp/log.txt 2>&1; touch $tmp/done"
hyprctl dispatch "hl.dsp.exec_cmd('sh -c \"$cmd\"', { workspace = '5 silent' })" >/dev/null
for i in $(seq 1 120); do [ -f "$tmp/done" ] && break; sleep 0.5; done
n=$(echo "$3" | tr ',' '\n' | wc -l)
files=""
for k in $(seq 3 $((n + 2))); do files="$files $(printf "$tmp/f%08d.png" $k)"; done
magick identify $tmp/f00000003.png >&2
for f in $files; do magick $f -bordercolor "#f3ead8" -border 2 -fuzz 3% -trim +repage -background "#f3ead8" -gravity south -extent 700x680 $f; done
magick $files +append -resize 50% "$4"
