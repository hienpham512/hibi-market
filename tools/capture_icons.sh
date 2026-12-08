#!/bin/bash
# Renders the full art (level 2, D76: assets/models/items, town buildings, shop entries → assets/ui/art/items, 256 px) from the synced test copy, then copies
# the pictures back.  Build the models first:  blender -b --factory-startup --python tools/blender/item_icons.py
# Only some:  tools/capture_icons.sh udon,houtou
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
mkdir -p "$COPY" "$ROOT/assets/ui/art/items"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	"$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || true
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || true
"$GODOT" --path "$COPY" --resolution 600x600 res://src/ui/icons/icon_capture.tscn -- --icon-out="$ROOT/assets/ui/art/items" ${1:+--only=$1} 2>&1 \
	| grep -E "ICON|SCRIPT ERROR|ERROR:" | grep -v "ObjectDB\|resources still in use" | tail -5
ls "$ROOT/assets/ui/art/items"/*.png | wc -l
