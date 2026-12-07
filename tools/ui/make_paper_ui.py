#!/usr/bin/env python3
"""Draws the interface's hand-drawn pieces (D73, the owner, 7 Dec: "like Spiritfarer"; the colours must fit the
world, lighter, not heavy or dark): assets/ui/paper/*.png. Light watercolour paper shapes with thin, slightly wobbly
ink outlines, muted colours from the game's painted world (sand, sage, teal, peach), no frames or plaques.
Drawn at 3x and scaled down for soft edges.

  python3 tools/ui/make_paper_ui.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/ui/paper"
SS = 3  # supersampling

PAPER = (250, 244, 232)
PAPER_SHADE = (238, 228, 210)
INK = (74, 56, 46)
SAGE = (168, 190, 150)
TEAL = (112, 168, 168)
PEACH = (238, 168, 132)
SAND = (232, 200, 140)
MIST = (212, 222, 214)


def wobble_round_rect(w, h, r, seed, amp=1.1, step=6):
    """Points round a rounded rectangle, each nudged a little in and out: a hand-drawn edge."""
    rnd = random.Random(seed)
    pts = []
    corners = [(w - r, r, -90), (w - r, h - r, 0), (r, h - r, 90), (r, r, 180)]
    sides = [((r, 0), (w - r, 0)), ((w, r), (w, h - r)), ((w - r, h), (r, h)), ((0, h - r), (0, r))]
    phase = rnd.uniform(0, 6.28)
    k = 0
    for i in range(4):
        (x0, y0), (x1, y1) = sides[i]
        n = max(2, int(math.dist((x0, y0), (x1, y1)) / step))
        for j in range(n):
            t = j / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            off = amp * math.sin(k * 0.07 + phase) + amp * 0.35 * math.sin(k * 0.19 + phase * 2)
            nx, ny = [(0, -1), (1, 0), (0, 1), (-1, 0)][i]
            pts.append((x + nx * off, y + ny * off))
            k += 1
        cx, cy, a0 = corners[i]
        for j in range(8):
            a = math.radians(a0 + j * 90 / 8)
            off = amp * math.sin(k * 0.07 + phase)
            pts.append((cx + math.cos(a) * (r + off), cy + math.sin(a) * (r + off)))
            k += 1
    return pts


def wash(w, h, colour, seed, strength=10):
    """A soft watercolour wash: the colour with gentle blotches and a slightly darker pooled edge."""
    rnd = random.Random(seed)
    img = Image.new("RGB", (w, h), colour)
    noise = Image.effect_noise((max(1, w // 6), max(1, h // 6)), 40).convert("L").resize((w, h), Image.BICUBIC)
    noise = noise.filter(ImageFilter.GaussianBlur(w / 60 + 2))
    px, n = img.load(), noise.load()
    for y in range(h):
        for x in range(w):
            v = (n[x, y] - 128) / 128.0
            px[x, y] = tuple(max(0, min(255, int(c + v * strength))) for c in colour)
    return img


def sheet(w, h, r, fill, seed, ink=INK, line=2.2, shadow=True):
    """A hand-drawn paper sheet: a wobbly rounded shape, a watercolour fill, a thin ink outline, a soft shadow."""
    W, H = w * SS, h * SS
    m = 6 * SS
    img = Image.new("RGBA", (W + 2 * m, H + 2 * m), (0, 0, 0, 0))
    pts = [(x + m, y + m) for x, y in wobble_round_rect(W, H, r * SS, seed, amp=1.4 * SS, step=3 * SS)]
    if shadow:
        sh = Image.new("L", img.size, 0)
        ImageDraw.Draw(sh).polygon([(x + 1.5 * SS, y + 3 * SS) for x, y in pts], fill=60)
        sh = sh.filter(ImageFilter.GaussianBlur(4 * SS))
        img.putalpha(sh)
        img = Image.merge("RGBA", (Image.new("L", img.size, 40), Image.new("L", img.size, 26), Image.new("L", img.size, 16), sh))
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    paper = wash(img.size[0], img.size[1], fill, seed)
    img.paste(paper, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.line(pts + [pts[0]], fill=ink, width=int(line * SS), joint="curve")
    return img.resize((w + 2 * 6, h + 2 * 6), Image.LANCZOS)


def circle_button(fill, ring, seed, size=96, hover=False):
    """A small hand-drawn circle: a wash of colour, a wobbly ink ring."""
    S = size * SS
    m = 5 * SS
    img = Image.new("RGBA", (S + 2 * m, S + 2 * m), (0, 0, 0, 0))
    rnd = random.Random(seed)
    phase = rnd.uniform(0, 6)
    pts = []
    for i in range(72):
        a = i / 72 * math.tau
        rr = S / 2 - 3 * SS + 1.0 * SS * math.sin(a * 2 + phase) + 0.4 * SS * math.sin(a * 3 + phase * 1.7)
        pts.append((m + S / 2 + math.cos(a) * rr, m + S / 2 + math.sin(a) * rr))
    sh = Image.new("L", img.size, 0)
    ImageDraw.Draw(sh).polygon([(x + 1 * SS, y + 3 * SS) for x, y in pts], fill=55)
    sh = sh.filter(ImageFilter.GaussianBlur(3 * SS))
    img = Image.merge("RGBA", (Image.new("L", img.size, 40), Image.new("L", img.size, 26), Image.new("L", img.size, 16), sh))
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    img.paste(wash(img.size[0], img.size[1], fill, seed, 8), (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.line(pts + [pts[0]], fill=ring, width=int((2.6 if hover else 2.0) * SS), joint="curve")
    return img.resize((size + 10, size + 10), Image.LANCZOS)


def underline(w=120, h=14, colour=PEACH, seed=4):
    """A brush stroke to underline the place shown (and titles)."""
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for k in range(3):
        pts = []
        for i in range(30):
            t = i / 29
            x = 4 * SS + t * (W - 8 * SS)
            y = H / 2 + math.sin(t * 3 + k) * 1.2 * SS + rnd.uniform(-0.6, 0.6) * SS
            pts.append((x, y))
        width = int((H * 0.5) * (1 - 0.25 * k))
        d.line(pts, fill=colour + (200 - 50 * k,), width=width, joint="curve")
    return img.filter(ImageFilter.GaussianBlur(0.8 * SS)).resize((w, h), Image.LANCZOS)


def bar(w=80, h=12, filled=False):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if filled:
        d.rounded_rectangle([1 * SS, 1 * SS, W - 1 * SS, H - 1 * SS], H // 2, fill=TEAL)
        d.line([(H / 2, H * 0.36), (W - H / 2, H * 0.36)], fill=(170, 210, 206), width=int(1.4 * SS))
    else:
        d.rounded_rectangle([1 * SS, 1 * SS, W - 1 * SS, H - 1 * SS], H // 2, fill=PAPER_SHADE, outline=INK, width=int(1.6 * SS))
    return img.resize((w, h), Image.LANCZOS)


def close_mark(size=40):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    a, b = S * 0.28, S * 0.72
    d.line([(a, a), (b, b)], fill=INK, width=int(2.6 * SS))
    d.line([(b, a + SS), (a + SS, b)], fill=INK, width=int(2.6 * SS))
    return img.resize((size, size), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet(140, 120, 22, PAPER, 1).save(f"{OUT}/sheet.png")
    sheet(110, 80, 18, PAPER, 2, line=2.0).save(f"{OUT}/sheet_small.png")
    sheet(90, 40, 16, (252, 248, 238), 3, line=1.6).save(f"{OUT}/tag.png")
    sheet(120, 36, 14, (120, 150, 140), 5, ink=(70, 92, 86), line=1.4, shadow=False).save(f"{OUT}/title_tag.png")
    for name, fill, ring in (("default", PAPER, INK), ("primary", (246, 214, 190), INK), ("buy", (246, 228, 182), INK)):
        circle_button(fill, ring, 7).save(f"{OUT}/btn_{name}_normal.png")
        circle_button(tuple(min(255, c + 4) for c in MIST) if name == "default" else tuple(min(255, int(c * 1.03)) for c in fill), ring, 7, hover=True).save(f"{OUT}/btn_{name}_hover.png")
        circle_button(tuple(int(c * 0.92) for c in fill), ring, 7).save(f"{OUT}/btn_{name}_pressed.png")
        circle_button((228, 224, 216), (160, 150, 140), 7).save(f"{OUT}/btn_{name}_disabled.png")
    underline().save(f"{OUT}/underline.png")
    bar().save(f"{OUT}/bar_back.png")
    bar(filled=True).save(f"{OUT}/bar_fill.png")
    close_mark().save(f"{OUT}/close.png")
    print("paper UI pieces in", OUT)


main()
