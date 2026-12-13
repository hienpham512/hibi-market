#!/bin/bash
# A scripted play of the first playable (farm → workshop → market → sales → upgrade → build mode) with screenshots,
# from the synced test copy:  tools/playtest.sh [out_dir]   (default docs/screenshots/playtest/)
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
OUT=${1:-$ROOT/docs/screenshots/playtest}
mkdir -p "$OUT" "$COPY"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	"$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || true
"$GODOT" --path "$COPY" --resolution 1600x900 res://src/features/places/places.tscn -- --playtest="$OUT" --new-game 2>&1 \
	| grep -E "PLAYTEST|SCRIPT ERROR|ERROR:" | grep -v "ObjectDB\|resources still in use\|PLAYTEST plant \|PLAYTEST harvest [0-9]" | head -60
