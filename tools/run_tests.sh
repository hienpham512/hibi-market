#!/bin/sh
# Runs the HIBI Market tests. Since 20 Dec 2026 (the owner: "allow running the game's tests directly from Godot, no
# need for the copy any more") they run in the project itself; the synced copy is kept as an option.
#
#   tools/run_tests.sh                          # all unit tests, in the project
#   HIBI_TEST_ONLY=test_audio tools/run_tests.sh
#   HIBI_USE_COPY=1 tools/run_tests.sh          # the old way: in a synced copy (its own "HIBI Market Test" data)
#
# GODOT: path to the Godot 4.7 binary (default: the macOS app).
# HIBI_TEST_COPY: where the copy lives when HIBI_USE_COPY=1 (default: ~/.cache/hibi-market-test-copy).
set -eu
# polish-01: close the "AutoFill (Godot)" helpers each run leaves behind (the Mac ran out of memory on 11 Dec)
trap 'pkill -f "AutoFill (Godot)" 2>/dev/null || true' EXIT
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}

echo "== translations up to date"
(cd "$ROOT" && python3 tools/localization/update_po.py --check)

if [ "${HIBI_USE_COPY:-0}" != "1" ]; then
	echo "== importing (in the project)"
	"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
	echo "== running tests"
	exec "$GODOT" --headless --path "$ROOT" -s tests/run_tests.gd
fi

echo "== syncing to $COPY"
mkdir -p "$COPY"
# Keep the copy's own .godot cache between runs (faster imports).
# (the textures Godot pulls out of the models on import, char_<kind>_<id>_<image>.png, are the copy's own: deleting
# them made models whose file had not changed load without their face or colour texture)
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	"$ROOT/" "$COPY/"

echo "== importing"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || {
	echo "import failed:"; tail -40 "$COPY/.import.log"; exit 1; }
# a second pass: textures a model's import has just extracted are imported now (else their IDs mismatch at first load)
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || true

echo "== running tests"
"$GODOT" --headless --path "$COPY" -s tests/run_tests.gd
