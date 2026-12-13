#!/bin/sh
# Renders the character viewer's turnaround (front, three-quarter, side, back, face; day and golden hour) for every
# character, from the synced copy (never the main folder while the editor is open; CLAUDE.md workflow 6), then makes
# one sheet per character in docs/screenshots/characters/. tools/capture_character.sh female = only that one;
# tools/capture_character.sh female --walk = a strip of its walk.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
OUT="$ROOT/docs/screenshots/characters"
mkdir -p "$OUT" "$COPY"
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg "$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
"$GODOT" --path "$COPY" --resolution 900x1100 --always-on-top res://src/features/lookdev/character_viewer.tscn -- "--capture=$OUT" ${1:+--only=$1} ${2:-} ${3:-} 2>&1 | grep -E "ERROR|SCRIPT" || true
python3 - "$OUT" <<'PY'
import glob, os, sys
from PIL import Image
out = sys.argv[1]
views = ["front", "three_quarter", "side", "back", "face"]
for char in sorted({os.path.basename(p).split("_walk_")[0] for p in glob.glob(os.path.join(out, "*_walk_side_0.png"))}):
    strip = Image.new("RGB", (8 * 300, 3 * 366), "white")
    for r, view in enumerate(("side", "three_quarter", "front")):
        for k in range(8):
            p = os.path.join(out, f"{char}_walk_{view}_{k}.png")
            if os.path.exists(p):
                strip.paste(Image.open(p).convert("RGB").resize((300, 366)), (k * 300, r * 366))
    strip.save(os.path.join(out, f"{char}_walk.jpg"), quality=88)
    print("walk:", char)
for char in sorted({os.path.basename(p).split("_action_")[0] for p in glob.glob(os.path.join(out, "*_action_*_0.png"))}):
    names = sorted({os.path.basename(p).split("_action_")[1].rsplit("_", 1)[0] for p in glob.glob(os.path.join(out, f"{char}_action_*_0.png"))})
    sheet = Image.new("RGB", (4 * 240, len(names) * 293), "white")
    for r, name in enumerate(names):
        for k in range(4):
            p = os.path.join(out, f"{char}_action_{name}_{k}.png")
            if os.path.exists(p):
                sheet.paste(Image.open(p).convert("RGB").resize((240, 293)), (k * 240, r * 293))
    sheet.save(os.path.join(out, f"{char}_actions.jpg"), quality=88)
    print("actions:", char)
looks = sorted({os.path.basename(p)[7:].rsplit("_front", 1)[0] for p in glob.glob(os.path.join(out, "outfit_*_front.png"))})
if looks:
    views = ("front", "three_quarter", "side", "back")
    tile = Image.open(os.path.join(out, f"outfit_{looks[0]}_front.png")).size
    w, h = tile[0] // 2, tile[1] // 2
    sheet = Image.new("RGB", (w * len(views), h * len(looks)), "white")
    for i, look in enumerate(looks):
        for j, view in enumerate(views):
            p = os.path.join(out, f"outfit_{look}_{view}.png")
            if os.path.exists(p):
                sheet.paste(Image.open(p).convert("RGB").resize((w, h)), (j * w, i * h))
    sheet.save(os.path.join(out, "outfits.jpg"), quality=90)
    print("outfits:", len(looks))
styles = sorted({os.path.basename(p)[5:].rsplit("_", 1)[0] for p in glob.glob(os.path.join(out, "hair_*_front.png"))})
if styles:
    cols = 7
    rows = (len(styles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 3 * 160, rows * 196), "white")
    for i, st in enumerate(styles):
        for k_, view in enumerate(("front", "three", "back")):
            p = os.path.join(out, f"hair_{st}_{view if view != 'three' else 'three_quarter'}.png")
            if os.path.exists(p):
                sheet.paste(Image.open(p).convert("RGB").resize((160, 196)), (((i % cols) * 3 + k_) * 160, (i // cols) * 196))
    if len(styles) == 1:  # one style: a large three-view picture of it
        views = [Image.open(os.path.join(out, f"hair_{styles[0]}_{v}.png")).convert("RGB") for v in ("front", "three_quarter", "back")]
        big = Image.new("RGB", (sum(i.width for i in views), views[0].height), "white")
        for n, i in enumerate(views):
            big.paste(i, (n * views[0].width, 0))
        big.save(os.path.join(out, f"hair_{styles[0]}.jpg"), quality=90)
    else:
        sheet.save(os.path.join(out, "hairstyles.jpg"), quality=88)
    print("hairstyles:", len(styles))
chars = sorted({os.path.basename(p).split("_front_")[0] for p in glob.glob(os.path.join(out, "*_front_10.png"))})
for char in chars:
    sheet = Image.new("RGB", (5 * 450, 2 * 550), "white")
    for r, hour in enumerate(("10", "17")):
        for c, v in enumerate(views):
            p = os.path.join(out, f"{char}_{v}_{hour}.png")
            if os.path.exists(p):
                sheet.paste(Image.open(p).convert("RGB").resize((450, 550)), (c * 450, r * 550))
    sheet.save(os.path.join(out, f"{char}_sheet.jpg"), quality=88)
    print("sheet:", char)
for p in glob.glob(os.path.join(out, "*.png")):
    os.remove(p)
PY
