#!/bin/sh
# D1260 (polish-05 §12): the balance bot, headless, on the game's real rules.
#   tools/playtest/run_bot.sh [style farm|market|decorator] [hours] [out.json]
set -eu
trap 'pkill -f "AutoFill (Godot)" 2>/dev/null || true' EXIT
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
STYLE=${1:-farm}
HOURS=${2:-40}
OUT=${3:-$ROOT/docs/progress/playtest/bot_$STYLE.json}
mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --path "$ROOT" -s tools/playtest/run_bot.gd -- --no-save --style="$STYLE" --hours="$HOURS" --out="$OUT" 2>&1 \
	| grep -E "^BOT|SCRIPT ERROR|ERROR: .*\.gd" | head -200
