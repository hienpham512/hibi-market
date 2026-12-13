#!/bin/bash
# Renders the full art (level 2, D76 → assets/ui/art/items, 256 px) in the synced test copy, then copies the pictures
# back. D302: the goods' models are built there first by tools/blender/item_icons_real.py (into
# assets/models/items_src of the copy only: they are big and only make the pictures), then the town buildings and shop
# entries are drawn from their own world models.
#   tools/capture_icons.sh                    # everything
#   tools/capture_icons.sh udon,houtou        # only those (their models rebuilt too)
#   SKIP_BUILD=1 tools/capture_icons.sh ...   # the models as they are
set -e
trap 'pkill -f "AutoFill (Godot)" 2>/dev/null || true' EXIT
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
mkdir -p "$COPY" "$ROOT/assets/ui/art/items"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg --exclude 'assets/models/items_src' \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	"$ROOT/" "$COPY/"
if [ -z "${SKIP_BUILD:-}" ]; then
	ICON_OUT="$COPY/assets/models/items_src" blender -b --factory-startup --python "$ROOT/tools/blender/item_icons_real.py" -- \
		$(echo "${1:-}" | tr ',' ' ') 2>&1 | grep -E "^FAILED" || true
fi
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || true
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || true
"$GODOT" --path "$COPY" --resolution 600x600 res://src/ui/icons/icon_capture.tscn -- --icon-out="$ROOT/assets/ui/art/items" ${1:+--only=$1} 2>&1 \
	| grep -E "ICON|SCRIPT ERROR|ERROR:" | grep -v "ObjectDB\|resources still in use" | tail -5
ls "$ROOT/assets/ui/art/items"/*.png | wc -l
