#!/bin/sh
# D240: plays the game for ~45 s in a window (a new game: the market with the camera panning, then the farm) in the
# synced test copy, and fails if the game logs any error on the way. Catches errors that only show while playing,
# which unit tests miss (D239: the night lights logged one every frame). Run tools/run_tests.sh first (it syncs and
# imports the copy). Prints the frame times too.
#
#   tools/smoke_play.sh
set -eu
# polish-01: close the "AutoFill (Godot)" helpers each run leaves behind (the Mac ran out of memory on 11 Dec)
trap 'pkill -f "AutoFill (Godot)" 2>/dev/null || true' EXIT
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
LOG="$COPY/.smoke.log"

rsync -a "$ROOT/tools/smoke/" "$COPY/tools/smoke/"
"$GODOT" --path "$COPY" --resolution 1280x720 -s tools/smoke/smoke_play.gd -- --new-game --keep-speed >"$LOG" 2>&1 || true
grep '^SMOKE frames' "$LOG" || true
# Engine noise that is not the game's: Metal waiting on the first frames' work, the audio device in a test run, and
# what is still held at exit.
ERRORS=$(grep -E '^(SCRIPT )?ERROR' "$LOG" | grep -vE 'timeout waiting for fence|AudioOutputUnitStart|leaked|still in use' || true)
if ! grep -q '^SMOKE done' "$LOG"; then
	echo "smoke play did not finish:"; tail -30 "$LOG"; exit 1
fi
if [ -n "$ERRORS" ]; then
	echo "errors while playing:"; echo "$ERRORS" | sort | uniq -c
	grep -E -A4 '^(SCRIPT )?ERROR' "$LOG" | grep -vE 'fence|AudioOutputUnitStart|leaked|still in use' | head -30
	exit 1
fi
echo "smoke play: no errors"
