#!/usr/bin/env python3
"""Look-dev placeholder characters (Milestone 1), made from Hibi Town's own
painted character and pet sheets (the owner's art, read from its repo, never
changed). They stand in until HIBI Market's own customers are painted, and let
the look-dev compare the two games side by side. Not for release.

  python3 tools/paint/compose_placeholders.py [path to hibi-town]
Writes assets/sprites/placeholder/*.png.
"""
import os
import sys

from PIL import Image, ImageEnhance

HIBI = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Documents/GitHub/work/kayba/hibi-town")
ART = os.path.join(HIBI, "assets/art/hd")
OUT = "assets/sprites/placeholder"
CELL = (128, 192)  # one character frame in the HD sheets (7 x 4 frames)
FOX_CELL = (144, 128)  # one pet frame (8 x 4)


def frame(path, cell, col=0, row=0):
    sheet = Image.open(path).convert("RGBA")
    return sheet.crop((col * cell[0], row * cell[1], (col + 1) * cell[0], (row + 1) * cell[1]))


def character(name, layers):
    out = Image.new("RGBA", CELL, (0, 0, 0, 0))
    for slot, layer in layers:
        out.alpha_composite(frame(os.path.join(ART, "characters", slot, layer + ".png"), CELL))
    out = out.crop(out.getbbox())
    save(out, name)


def kitsune(name):
    fox = frame(os.path.join(ART, "pets/fox_red.png"), FOX_CELL)
    # a spirit fox: the red coat turned pale cream with a cool tint (the spirit
    # shader adds the glow and transparency in the game)
    r, g, b, a = fox.split()
    grey = Image.merge("RGB", (r, g, b)).convert("L")
    pale = Image.merge("RGB", (grey.point(lambda v: min(255, int(v * 0.55 + 140))),
                               grey.point(lambda v: min(255, int(v * 0.55 + 132))),
                               grey.point(lambda v: min(255, int(v * 0.55 + 150)))))
    pale = ImageEnhance.Contrast(pale).enhance(1.35)
    out = Image.merge("RGBA", (*pale.split(), a))
    out = out.crop(out.getbbox())
    save(out, name)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".png")
    img.save(path)
    print("wrote", path, img.size)


if __name__ == "__main__":
    character("villager_monk", [("body", "body_a"), ("outfits", "outfit_monk_robe"), ("eyes", "eyes_gentle"),
                                ("nose", "nose_button"), ("mouth", "mouth_smile"), ("hair", "hair_bald")])
    character("villager_farmer", [("body", "body_a"), ("outfits", "outfit_gardener_overalls"), ("eyes", "eyes_happy"),
                                  ("nose", "nose_dot"), ("mouth", "mouth_smile"), ("hair", "hair_bun")])
    kitsune("spirit_kitsune")
