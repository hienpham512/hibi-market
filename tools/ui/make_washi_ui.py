#!/usr/bin/env python3
"""Draws the interface's washi-and-lacquer pieces (D72, the owner chose "Washi & lacquer", 7 Dec):
assets/ui/washi/*.png. Every window, plaque, seal button, cloth tab and bar is made from these, so the whole
interface keeps one hand-made Japanese look. Drawn at 2x and saved; run again after changing the colours.

  python3 tools/ui/make_washi_ui.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/ui/washi"
R = random.Random(5)

WASHI = (247, 239, 222)
WASHI_DARK = (232, 219, 194)
LACQUER = (52, 30, 24)
LACQUER_LIGHT = (92, 56, 40)
LACQUER_DEEP = (30, 17, 14)
GOLD = (214, 172, 92)
GOLD_LIGHT = (246, 216, 140)
GOLD_DARK = (150, 110, 52)
VERMILION = (196, 58, 40)
VERMILION_DARK = (128, 32, 24)
INDIGO = (44, 62, 104)
INDIGO_DARK = (28, 40, 70)


def washi(w, h, seed=1, base=WASHI):
    """A tileable sheet of washi: warm paper, soft cloudy fibres, a few darker flecks and long fibres."""
    rnd = random.Random(seed)
    img = Image.new("RGB", (w, h), base)
    px = img.load()
    noise = Image.effect_noise((w, h), 18).convert("L").filter(ImageFilter.GaussianBlur(3))
    n = noise.load()
    for y in range(h):
        for x in range(w):
            v = (n[x, y] - 128) / 128.0
            px[x, y] = tuple(max(0, min(255, int(c + v * 6))) for c in base)
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(int(w * h / 900)):  # long fibres, wrapped round the edges so the sheet tiles
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        a = rnd.uniform(0, math.pi)
        length = rnd.uniform(8, 30)
        col = (200, 184, 150, rnd.randint(40, 90))
        for ox in (-w, 0, w):
            for oy in (-h, 0, h):
                d.line([(x + ox, y + oy), (x + ox + math.cos(a) * length, y + oy + math.sin(a) * length)], fill=col, width=1)
    for _ in range(int(w * h / 2500)):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        r = rnd.uniform(0.6, 1.6)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(170, 150, 118, 110))
    return img


def rounded_mask(w, h, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w - 1, h - 1], r, fill=255)
    return m


def lacquer(w, h, top=LACQUER_LIGHT, bottom=LACQUER_DEEP):
    """Lacquered wood: a deep red-brown with a soft vertical sheen and faint grain."""
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        sheen = math.exp(-((t - 0.18) ** 2) / 0.01) * 0.35
        c = tuple(int(top[i] * (1 - t) + bottom[i] * t + 60 * sheen) for i in range(3))
        d.line([(0, y), (w, y)], fill=tuple(min(255, v) for v in c))
    grain = Image.effect_noise((w, h), 10).convert("L").resize((w, max(1, h // 8))).resize((w, h))
    return Image.blend(img, Image.merge("RGB", (grain, grain, grain)), 0.05)


def corner_fitting(d, x, y, sx, sy, s):
    """A gold L-shaped corner plate with a rivet, at (x, y), pointing into the frame (sx, sy = ±1)."""
    arm, thick = 15 * s, 6 * s
    pts = [(x, y), (x + sx * arm, y), (x + sx * arm, y + sy * thick), (x + sx * thick, y + sy * thick),
           (x + sx * thick, y + sy * arm), (x, y + sy * arm)]
    d.polygon(pts, fill=GOLD, outline=GOLD_DARK)
    d.line([(x + sx * 2 * s, y + sy * 2 * s), (x + sx * (arm - 2 * s), y + sy * 2 * s)], fill=GOLD_LIGHT, width=max(1, s))
    rx, ry = x + sx * 4.5 * s, y + sy * 4.5 * s
    d.ellipse([rx - 2.2 * s, ry - 2.2 * s, rx + 2.2 * s, ry + 2.2 * s], fill=GOLD_DARK)
    d.ellipse([rx - 1.2 * s, ry - 1.6 * s, rx + 0.6 * s, ry], fill=GOLD_LIGHT)


def window(size=192, border=26, radius=18, s=2):
    """A window: washi inside a lacquer frame with a gold inner line and gold corner fittings (9-patch)."""
    W = size * s
    b = border * s
    frame = lacquer(W, W)
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    img.paste(frame, (0, 0), rounded_mask(W, W, radius * s))
    paper = washi(W - 2 * b, W - 2 * b, seed=3)
    img.paste(paper, (b, b), rounded_mask(W - 2 * b, W - 2 * b, 6 * s))
    d = ImageDraw.Draw(img)
    g = b - 4 * s
    d.rounded_rectangle([g, g, W - g - 1, W - g - 1], 9 * s, outline=GOLD, width=2 * s)
    d.rounded_rectangle([b - 1, b - 1, W - b, W - b], 6 * s, outline=(120, 90, 60), width=s)
    d.rounded_rectangle([1, 1, W - 2, W - 2], radius * s, outline=LACQUER_DEEP, width=2 * s)
    for sx, sy, x, y in ((1, 1, 3 * s, 3 * s), (-1, 1, W - 3 * s, 3 * s), (1, -1, 3 * s, W - 3 * s), (-1, -1, W - 3 * s, W - 3 * s)):
        corner_fitting(d, x, y, sx, sy, s)
    return img


def plaque(w=120, h=56, radius=16, s=2):
    """A small dark lacquer plaque with a gold rim (counters, clock, dock, messages) (9-patch)."""
    W, H = w * s, h * s
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    img.paste(lacquer(W, H), (0, 0), rounded_mask(W, H, radius * s))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([3 * s, 3 * s, W - 3 * s - 1, H - 3 * s - 1], (radius - 3) * s, outline=GOLD, width=max(1, int(1.5 * s)))
    d.rounded_rectangle([0, 0, W - 1, H - 1], radius * s, outline=LACQUER_DEEP, width=s)
    return img


def seal(kind, state, size=128, s=1):
    """A round seal button (hanko): a lacquer ring round a washi centre where the icon sits."""
    ring = {"default": (LACQUER_LIGHT, LACQUER_DEEP), "primary": (VERMILION, VERMILION_DARK),
            "buy": (GOLD_LIGHT, GOLD_DARK), "disabled": ((150, 136, 120), (110, 98, 86))}[kind if state != "disabled" else "disabled"]
    W = size * s
    img = Image.new("RGBA", (W, W + 8 * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    drop = 2 * s if state == "pressed" else 6 * s
    top = 0 if state != "pressed" else 4 * s
    d.ellipse([4 * s, top + drop + 2 * s, W - 4 * s, top + W - 4 * s + drop], fill=(20, 10, 6, 110))  # its shadow / thickness
    light, dark = ring
    if state == "hover":
        light = tuple(min(255, int(c * 1.15) + 12) for c in light)
    disc = Image.new("RGB", (W, W))
    dd = ImageDraw.Draw(disc)
    for y in range(W):
        t = y / W
        dd.line([(0, y), (W, y)], fill=tuple(int(light[i] * (1 - t) + dark[i] * t) for i in range(3)))
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).ellipse([4 * s, 4 * s, W - 4 * s, W - 4 * s], fill=255)
    img.paste(disc, (0, top), mask)
    inner = int(W * 0.17)
    paper = washi(W - 2 * inner, W - 2 * inner, seed=9, base=(250, 243, 228) if state != "disabled" else (226, 220, 208))
    pm = Image.new("L", paper.size, 0)
    ImageDraw.Draw(pm).ellipse([0, 0, paper.size[0] - 1, paper.size[1] - 1], fill=255)
    img.paste(paper, (inner, inner + top), pm)
    d = ImageDraw.Draw(img)
    gold = GOLD if kind != "buy" else LACQUER
    d.ellipse([inner - 3 * s, inner + top - 3 * s, W - inner + 3 * s, W - inner + top + 3 * s], outline=gold, width=2 * s)
    d.arc([8 * s, top + 8 * s, W - 8 * s, top + W - 8 * s], 200, 330, fill=(255, 255, 255, 90), width=3 * s)  # lacquer shine
    return img


def noren(w=160, h=44, s=2):
    """An indigo noren cloth for section titles: white trim at the top, two slits in the hem (9-patch)."""
    W, H = w * s, h * s
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, H - 6 * s], fill=INDIGO)
    for i in range(3):  # three panels with slits between, longer at the hem
        x0 = i * W / 3 + (2 * s if i else 0)
        x1 = (i + 1) * W / 3 - (2 * s if i < 2 else 0)
        d.rectangle([x0, H - 6 * s, x1, H], fill=INDIGO)
    d.rectangle([0, 0, W, 5 * s], fill=(236, 230, 214))
    d.line([(0, 5 * s), (W, 5 * s)], fill=INDIGO_DARK, width=s)
    tex = Image.effect_noise((W, H), 14).convert("L")
    shade = Image.merge("RGBA", (tex, tex, tex, Image.new("L", (W, H), 18)))
    img = Image.alpha_composite(img, Image.composite(shade, Image.new("RGBA", (W, H)), img.split()[3]))
    return img


def bar(w=96, h=16, fill=False, s=2):
    W, H = w * s, h * s
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if fill:
        for y in range(H):
            t = y / H
            c = tuple(int(GOLD_LIGHT[i] * (1 - t) + GOLD_DARK[i] * t) for i in range(3))
            d.line([(0, y), (W, y)], fill=c)
        m = rounded_mask(W, H, H // 2)
        out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        out.paste(img, (0, 0), m)
        return out
    d.rounded_rectangle([0, 0, W - 1, H - 1], H // 2, fill=LACQUER_DEEP, outline=GOLD_DARK, width=s)
    return img


def close_seal(size=64, s=1):
    img = seal("primary", "normal", size, s)
    d = ImageDraw.Draw(img)
    c, r = size / 2, size * 0.16
    for a, b in (((c - r, c - r), (c + r, c + r)), ((c + r, c - r), (c - r, c + r))):
        d.line([a, b], fill=VERMILION_DARK, width=max(3, size // 12))
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    window(size=128, border=17, radius=14, s=1).save(f"{OUT}/window.png")
    window(size=96, border=12, radius=10, s=1).save(f"{OUT}/window_small.png")
    plaque(w=96, h=44, radius=14, s=1).save(f"{OUT}/plaque.png")
    washi(256, 256, seed=3).save(f"{OUT}/washi_tile.png")
    for kind in ("default", "primary", "buy"):
        for state in ("normal", "hover", "pressed", "disabled"):
            seal(kind, state).save(f"{OUT}/seal_{kind}_{state}.png")
    noren(w=120, h=30, s=1).save(f"{OUT}/noren.png")
    bar(w=64, h=12, s=1).save(f"{OUT}/bar_back.png")
    bar(w=64, h=12, fill=True, s=1).save(f"{OUT}/bar_fill.png")
    close_seal().save(f"{OUT}/close.png")
    print("washi UI pieces in", OUT)


main()
