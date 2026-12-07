#!/bin/bash
# Pictures of the game base (the farm, the market and the switch, Phase C) from the synced test copy:
#   tools/capture_places.sh [out_dir]     (default docs/screenshots/places/)
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
OUT=${1:-$ROOT/docs/screenshots/places}
mkdir -p "$OUT" "$COPY"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	--exclude 'assets/models/world/*_*.png' --exclude 'assets/models/world/*_*.png.import' \
	"$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
"$GODOT" --path "$COPY" --resolution 1600x900 res://src/features/places/places.tscn -- --places-capture="$OUT" 2>&1 \
	| grep -E "SCRIPT ERROR|ERROR|WARNING" | grep -v "ObjectDB" | head -20 || true
ls "$OUT" | wc -l
