#!/bin/sh
# Renders the cast test (src/features/lookdev/cast_test.tscn) from the synced copy (never the main folder while the
# editor is open; CLAUDE.md workflow 6): line-up and market shots, face close-ups, the stress test; then
# makes the sheets in docs/screenshots/cast_test/. Opens a game window for a minute or two (rendering needs the GPU).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
COPY=${HIBI_TEST_COPY:-$HOME/.cache/hibi-market-test-copy}
OUT="$ROOT/${CAST_OUT:-docs/screenshots/cast_test}"  # (CAST_OUT: another folder, e.g. one per phase)
RAW="$OUT/_raw"
mkdir -p "$OUT" "$RAW" "$COPY"
# (the textures Godot pulls out of the models on import, char_<kind>_<id>_<image>.png, are the copy's own: deleting
# them made models whose file had not changed load without their face or colour texture)
rsync -a --delete --exclude .git --exclude .godot --exclude graphify-out --exclude override.cfg \
	--exclude 'assets/models/characters/*/char_*_*.png' --exclude 'assets/models/characters/*/char_*_*.png.import' \
	"$ROOT/" "$COPY/"
"$GODOT" --headless --path "$COPY" --import >"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
# a second pass: textures a model's import has just extracted are imported now (else they are missing at first load)
"$GODOT" --headless --path "$COPY" --import >>"$COPY/.import.log" 2>&1 || { tail -30 "$COPY/.import.log"; exit 1; }
"$GODOT" --path "$COPY" --resolution 1600x900 --always-on-top res://src/features/lookdev/cast_test.tscn -- "--cast-capture=$RAW" ${CAST_CAPTURE_ARGS:-} 2>&1 | grep -E "captured|stress|ERROR|SCRIPT" | grep -v "^captured face_" || true
python3 - "$RAW" "$OUT" <<'PY'
import glob, os, shutil, sys
from PIL import Image
raw, out = sys.argv[1], sys.argv[2]
def sheet(names, cols, w, h, path):
    names = [n for n in names if os.path.exists(os.path.join(raw, n + ".png"))]
    if not names:
        return
    rows = (len(names) + cols - 1) // cols
    s = Image.new("RGB", (cols * w, rows * h), "white")
    for i, n in enumerate(names):
        s.paste(Image.open(os.path.join(raw, n + ".png")).convert("RGB").resize((w, h)), ((i % cols) * w, (i // cols) * h))
    s.save(path, quality=88)
    print("sheet", os.path.basename(path))
for kind in ("lineup", "market"):
    shots = sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(raw, kind + "_*.png")))
    for n in shots:  # every shot as a JPEG too
        Image.open(os.path.join(raw, n + ".png")).convert("RGB").save(os.path.join(out, n + ".jpg"), quality=90)
    sheet(shots, 3, 640, 360, os.path.join(out, f"{kind}_sheet.jpg"))
# the face sheet: every character in a row of four (morning neutral, morning happy, night neutral, night happy),
# two columns of characters, each picture cropped to the head
cols = ("day_neutral", "day_happy", "night_neutral", "night_happy")
faces = sorted({os.path.basename(p)[5:].rsplit("_", 2)[0] for p in glob.glob(os.path.join(raw, "face_*_neutral.png"))})
if faces:
    from PIL import ImageDraw
    one = Image.open(os.path.join(raw, f"face_{faces[0]}_day_neutral.png"))
    cw, ch = one.width * 2 // 5, one.height * 3 // 5
    w, h = 200, int(200 * ch / cw)
    half = (len(faces) + 1) // 2
    s = Image.new("RGB", (w * 4 * 2 + 20, (h + 18) * half), (250, 247, 240))
    d = ImageDraw.Draw(s)
    for r, cid in enumerate(faces):
        x0, y0 = (r // half) * (w * 4 + 20), (r % half) * (h + 18)
        d.text((x0 + 4, y0 + 3), cid + "   morning: neutral, happy   night: neutral, happy", fill=(60, 40, 30))
        for c, kind in enumerate(cols):
            p = os.path.join(raw, f"face_{cid}_{kind}.png")
            if os.path.exists(p):
                im = Image.open(p).convert("RGB")
                box = ((im.width - cw) // 2, (im.height - ch) // 2, (im.width + cw) // 2, (im.height + ch) // 2)
                s.paste(im.crop(box).resize((w, h)), (x0 + c * w, y0 + 18))
    s.save(os.path.join(out, "faces_sheet.jpg"), quality=90)
    print("sheet faces_sheet.jpg")
# the faces as the game camera sees them (from above and to the side), 6 to a row
angles = sorted(glob.glob(os.path.join(raw, "angle_*.png")))
if angles:
    from PIL import ImageDraw
    tw, th = 300, 300
    s = Image.new("RGB", (6 * tw, ((len(angles) + 5) // 6) * (th + 16)), (250, 247, 240))
    d = ImageDraw.Draw(s)
    for i, p in enumerate(angles):
        im = Image.open(p).convert("RGB")
        w, h = im.size
        im = im.crop(((w - h) // 2, 0, (w + h) // 2, h)).resize((tw, th))  # (the whole frame height: the face is not always centred)
        x, y = (i % 6) * tw, (i // 6) * (th + 16)
        s.paste(im, (x, y + 16))
        d.text((x + 4, y + 2), os.path.basename(p)[6:-4], fill=(60, 50, 40))
    s.save(os.path.join(out, "faces_angle_sheet.jpg"), quality=90)
    print("sheet faces_angle_sheet.jpg")
# each character's special act: a GIF per character (specials/<id>.gif) and a sheet of three frames each
specials = sorted({os.path.basename(p)[8:-7] for p in glob.glob(os.path.join(raw, "special_*_00.png"))})
if specials:
    os.makedirs(os.path.join(out, "specials"), exist_ok=True)
    from PIL import ImageDraw
    tw, th = 200, 260
    sheet = Image.new("RGB", (6 * tw * 3 // 2, ((len(specials) + 3) // 4) * (th + 16)), (250, 247, 240))
    sheet = Image.new("RGB", (4 * 3 * tw, ((len(specials) + 3) // 4) * (th + 16)), (250, 247, 240))
    d = ImageDraw.Draw(sheet)
    for i, cid in enumerate(specials):
        frames = []
        for p in sorted(glob.glob(os.path.join(raw, f"special_{cid}_*.png"))):
            im = Image.open(p).convert("RGB")
            w, h = im.size
            frames.append(im.crop(((w - h * 3 // 4) // 2, 0, (w + h * 3 // 4) // 2, h)).resize((tw * 3 // 2, th * 3 // 2)))
        frames[0].save(os.path.join(out, "specials", cid + ".gif"), save_all=True, append_images=frames[1:],
                       duration=120, loop=0)
        x, y = (i % 4) * 3 * tw, (i // 4) * (th + 16)
        for k, n in enumerate((0, len(frames) // 3, 2 * len(frames) // 3)):
            sheet.paste(frames[n].resize((tw, th)), (x + k * tw, y + 16))
        d.text((x + 4, y + 2), cid, fill=(60, 50, 40))
    sheet.save(os.path.join(out, "specials_sheet.jpg"), quality=88)
    print("sheet specials_sheet.jpg")
for p in glob.glob(os.path.join(raw, "stress_*.png")):
    Image.open(p).convert("RGB").save(os.path.join(out, os.path.basename(p)[:-4] + ".jpg"), quality=88)
if os.path.exists(os.path.join(raw, "stress.json")):
    shutil.copy(os.path.join(raw, "stress.json"), os.path.join(out, "stress.json"))
if not os.environ.get("CAST_KEEP_RAW"):  # (kept to look at the close-ups at full size)
    shutil.rmtree(raw)
PY
