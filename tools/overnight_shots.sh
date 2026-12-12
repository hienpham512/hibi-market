#!/bin/sh
# D247: pictures of the overnight list's items (docs/screenshots/overnight/, local only). Run tools/run_tests.sh first
# (it syncs and imports the copy).   tools/overnight_shots.sh [hud_market,hud_farm,...]
set -eu
# polish-01: close the "AutoFill (Godot)" helpers each run leaves behind (the Mac ran out of memory on 11 Dec)
trap 'pkill -f "AutoFill (Godot)" 2>/dev/null || true' EXIT
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
OUT=${SHOT_OUT:-$ROOT/docs/screenshots/overnight}
mkdir -p "$OUT"
rsync -a "$ROOT/tools/smoke/" "$COPY/tools/smoke/"
ONLY=${1:-}
"$GODOT" --path "$COPY" --resolution 1600x900 -s tools/smoke/overnight_shots.gd -- --out="$OUT" ${ONLY:+--only=$ONLY} 2>&1 \
	| grep -E "SHOT|SCRIPT ERROR|^ERROR" | grep -vE "fence|AudioOutputUnitStart|leaked|still in use" | head -40
