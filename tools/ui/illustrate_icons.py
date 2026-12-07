#!/usr/bin/env python3
"""Turns the icon renders (assets/textures/icons_raw, from tools/capture_icons.sh) into flat illustrations for the
hand-drawn interface (D73, "like Spiritfarer"): fewer, flatter tones, colours muted toward the world's palette, a
thin dark ink outline round the shape. Writes assets/textures/icons/<same name>.png.

  python3 tools/ui/illustrate_icons.py
"""
import colorsys
import glob
import os

from PIL import Image, ImageFilter

RAW = "assets/textures/icons_raw"
OUT = "assets/textures/icons"
INK = (74, 56, 46)


def flatten(img):
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            v = 0.5 + (v - 0.5) * 0.55          # less shading
            v = round(v * 5) / 5 * 0.85 + v * 0.15  # a few flat tones
            s *= 0.82                            # muted, like the painted world
            v = min(1.0, v + 0.06)
            r2, g2, b2 = colorsys.hsv_to_rgb(hh, s, v)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return img


def outline(img, width=3):
    alpha = img.split()[3].point(lambda a: 255 if a > 40 else 0)
    grown = alpha.filter(ImageFilter.MaxFilter(width * 2 + 1)).filter(ImageFilter.GaussianBlur(0.6))
    ink = Image.new("RGBA", img.size, INK + (0,))
    ink.putalpha(grown)
    return Image.alpha_composite(ink, img)


def main():
    os.makedirs(OUT, exist_ok=True)
    files = sorted(glob.glob(os.path.join(RAW, "*.png")))
    for f in files:
        img = Image.open(f).convert("RGBA")
        pad = Image.new("RGBA", (img.width + 8, img.height + 8), (0, 0, 0, 0))
        pad.paste(img, (4, 4))
        out = outline(flatten(pad)).resize(img.size, Image.LANCZOS)
        out.save(os.path.join(OUT, os.path.basename(f)))
    print(len(files), "icons illustrated")


main()
