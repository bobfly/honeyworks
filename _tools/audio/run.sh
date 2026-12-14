#!/usr/bin/env bash
# Runs an audio tool with the audio venv (numpy + scipy), making the venv on first use.
#   _tools/audio/run.sh build.py [all|music|fx [names...]]
#   _tools/audio/run.sh preview.py
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ ! -x "$HERE/.venv/bin/python" ]; then
	uv venv -q "$HERE/.venv"
	VIRTUAL_ENV="$HERE/.venv" uv pip install -q numpy scipy
fi
script="$1"; shift
exec "$HERE/.venv/bin/python" -I "$HERE/$script" "$@"
