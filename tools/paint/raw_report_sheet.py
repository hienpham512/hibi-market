"""The cast import report sheet: each raw Tripo model from the front with its measured chin line (red) and where the
chin would be for its proportion class in docs/cast.md (green).

  python3 tools/paint/raw_report_sheet.py PICTURE_DIR OUT.jpg   (the ids with a picture in PICTURE_DIR)
Reads docs/screenshots/cast_test/data/import/<id>.json (blender tools/blender/cast_character.py -- --report ...).
"""
import glob
import json
import os
import re
import sys

from PIL import Image, ImageDraw

DATA = "docs/screenshots/cast_test/data/import"


def classes():
    out, cid = {}, None
    for line in open("docs/cast.md", encoding="utf-8"):
        m = re.match(r"### ([a-z]\d\d_[a-z_]+)", line)
        if m:
            cid = m.group(1)
        m = re.search(r"Proportion class: \*\*([a-z_]+)\*\* \(([\d.]+) heads, about ([\d.]+) m\)", line)
        if m and cid:
            out[cid] = (m.group(1), float(m.group(2)), float(m.group(3)))
            cid = None
    return out


def main():
    pics, out = sys.argv[1], sys.argv[2]
    cls = classes()
    ids = sorted(os.path.basename(p)[:-5] for p in glob.glob(DATA + "/*.json")
                 if os.path.exists(os.path.join(pics, os.path.basename(p)[:-5] + "_front.png")))
    w, h = 200, 280
    cols = 8
    rows = (len(ids) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * w, rows * (h + 34)), (250, 247, 240))
    d = ImageDraw.Draw(sheet)
    for i, cid in enumerate(ids):
        rep = json.load(open(f"{DATA}/{cid}.json"))
        x, y = (i % cols) * w, (i // cols) * (h + 34)
        im = Image.open(f"{pics}/{cid}_front.png").convert("RGB").resize((w, h))
        sheet.paste(im, (x, y + 34))
        fy = lambda f: y + 34 + h / 2 - (f - 0.5) / 1.4 * h
        neck = rep["joints"]["neck_z"]
        d.line([(x + 10, fy(neck)), (x + w - 10, fy(neck))], fill=(220, 40, 40), width=2)
        c = cls.get(cid)
        if c:
            d.line([(x + 10, fy(1 - 1 / c[1])), (x + w - 10, fy(1 - 1 / c[1]))], fill=(40, 170, 60), width=2)
        heads = rep["raw"]["heads_tall"]
        d.text((x + 4, y + 2), f"{cid}", fill=(30, 30, 30))
        d.text((x + 4, y + 17), f"{heads} heads / class {c[0]} {c[1]}" if c else f"{heads} heads", fill=(80, 60, 40))
    sheet.save(out, quality=88)


main()
