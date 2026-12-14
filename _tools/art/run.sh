#!/usr/bin/env bash
# Runs an art tool that needs fontTools (the title logo), making the venv on first use.
#   _tools/art/run.sh logo.py
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ ! -x "$HERE/.venv/bin/python" ]; then
	uv venv -q "$HERE/.venv"
	VIRTUAL_ENV="$HERE/.venv" uv pip install -q fonttools
fi
script="$1"; shift
exec "$HERE/.venv/bin/python" -I "$HERE/$script" "$@"
