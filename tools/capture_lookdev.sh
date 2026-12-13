#!/bin/sh
# Renders the look-dev comparison shots (Milestone 1) from a synced copy of the
# project (never the main folder while the editor is open; CLAUDE.md, workflow 6).
#   tools/capture_lookdev.sh [out folder] [--only=16,17]   (default: docs/screenshots/lookdev, all shots)
# Opens a game window for a moment (rendering needs the GPU).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
FOLDER=docs/screenshots/lookdev
ONLY=""
for arg in "$@"; do
  case "$arg" in
    --only=*) ONLY="$arg" ;;
    *) FOLDER="$arg" ;;
  esac
done
OUT=$(cd "$ROOT" && mkdir -p "$FOLDER" && cd "$FOLDER" && pwd)
mkdir -p "$COPY"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg "$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
# always on top: macOS stops drawing a covered window, which would repeat old frames
"$GODOT" --path "$COPY" --resolution 1600x900 --always-on-top res://src/features/lookdev/lookdev.tscn -- "--capture=$OUT" $ONLY 2>&1 | grep -E "captured|LookDevCapture|ERROR" || true
# Shots as JPEG (smaller in Git LFS) plus a contact sheet.
python3 - "$OUT" <<'PY'
import glob, os, sys
from PIL import Image
out = sys.argv[1]
shots = sorted(glob.glob(os.path.join(out, "[0-9][0-9]_*.png")))
for path in shots:
    Image.open(path).convert("RGB").save(path[:-4] + ".jpg", quality=88)
    os.remove(path)
jpgs = sorted(glob.glob(os.path.join(out, "[0-9][0-9]_*.jpg")))
cols, w, h = 3, 640, 360
sheet = Image.new("RGB", (cols * w, ((len(jpgs) + cols - 1) // cols) * h))
for i, path in enumerate(jpgs):
    sheet.paste(Image.open(path).resize((w, h)), ((i % cols) * w, (i // cols) * h))
sheet.save(os.path.join(out, "contact_sheet.jpg"), quality=85)
print("contact sheet:", len(jpgs), "shots")
import hashlib, collections
seen = collections.defaultdict(list)
for path in jpgs:
    seen[hashlib.md5(open(path, "rb").read()).hexdigest()].append(os.path.basename(path))
for names in seen.values():
    if len(names) > 1:
        print("WARNING: identical shots (stale frames):", ", ".join(names))
PY
