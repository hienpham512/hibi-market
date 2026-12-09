#!/usr/bin/env python3
"""HIBI Market's crops (D138, the owner: "use the same art as Hibi Town; what is missing, generate in the same style;
more shade and shadow, more realistic"). Copied from Hibi Town's tools/art_pass_3/paint_crops.py (with paint_lib.py
and paint_pets_vector.py; Hibi Town itself is never changed), its wheat and strawberry kept, our Japanese crops added
in the same hand (daikon, cabbage, soybeans, tea, azuki, sweet potato, sesame, kabocha), and a light pass over every
picture: a deeper shade on each piece, the light from above (tops lighter, the foot darker) and the plant's own shade
pooling at its base.
  python3 tools/paint/crops/crops.py assets/textures/crops [crops]

Hibi Town's notes follow.
Art pass 3: the crops in the approved chibi Ghibli style (the vector pets' way:
soft flowing curved shapes, flat warm colours with one soft shade, a thin outline
in a darker tone of each colour, never black), every growth stage, in the game's
own crop frame: 32 x 48 with the plant's base at (16, 44), the crop's soil line;
corn and sunflower 32 x 64 with the base at (16, 60). Leaves are chubby and
rounded, fruit is round with a soft highlight; natural, no faces.
  python3 tools/art_pass_3/paint_crops.py <out dir> [crops]
Stages: 0 sprout, 1 young, 2 growing, 3 ripe. Needs numpy and Pillow.
"""
import math
import os
import random
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import paint_lib as pl  # noqa: E402
from paint_lib import K  # noqa: E402
from paint_pets_vector import ellipse_mask, flat, merge, outline  # noqa: E402

FRAME = (32, 48)
BASE = (16, 44)
# Polish 5: the tall crops have a 32 x 64 frame (the soil line 4 px from the bottom).
TALL = {"corn", "sunflower"}

# warm Ghibli greens: back, middle, front
G_BACK = (92, 150, 78)
G_MID = (122, 182, 86)
G_FRONT = (156, 204, 98)
GREENS = (G_BACK, G_MID, G_FRONT)
STEM = (112, 168, 80)
EARTH = (150, 104, 70)
WHITE = (255, 253, 246)


# --- the pieces --------------------------------------------------------------------

def piece(c, mask, colour, shade=0.72, d=1.3, line=0.3):  # (D138: a deeper shade, the "more shade" pass)
    """A flat shape with one soft shade and a thin darker outline of its colour."""
    if mask.sum() == 0:
        return mask
    flat(c, mask, colour, shade, d)
    outline(c, mask, colour, line)
    return mask


def highlight(c, centre, rx, ry, strength=0.75, clip=None):
    m = pl._blur(ellipse_mask(c, centre, rx, ry), K * 0.18)
    if clip is not None:
        m = m * clip
    c.put(m * strength, (255, 255, 255))


def vein(c, mask, path, colour, width=0.28, strength=0.6):
    """A soft line inside a shape (a leaf's midrib, a rib), darker than its colour."""
    pts = [c.p(*q) for q in pl.spline(path, closed=False, steps=6)]
    m = c._mask(lambda d: d.line(pts, fill=255, width=max(2, int(K * width)), joint="curve"))
    c.put(pl._blur(m, K * 0.06) * mask * strength, tuple(int(v * 0.72) for v in colour))


def contour(c, sub, within, colour, strength=0.8):
    """An inner contour line where `sub` overlaps the rest of a merged shape."""
    from PIL import Image, ImageFilter
    solid = Image.fromarray((np.clip(sub, 0, 1) * 255).astype(np.uint8))
    grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * 0.28) * 2 + 1))).astype(np.float64) / 255.0
    ring = pl._blur(np.clip(grown - sub, 0, 1), K * 0.05) * within
    c.put(ring * strength, tuple(int(v * 0.64) for v in colour))


def _axis(base, angle, length, bend, t):
    """A point and the direction along a gently bending leaf axis."""
    sg = 1 if angle >= 0 else -1
    x, y, n = base[0], base[1], 16
    for i in range(int(t * n)):
        a = angle + bend * (i / n) * sg
        x += math.sin(a) * length / n
        y += math.cos(a) * length / n
    a = angle + bend * t * sg
    return x, y, a


def leaf_mask(c, base, angle, length, width, bend=0.3, round_tip=0.22):
    """A chubby rounded leaf (wide middle, a soft round tip) from `base` at `angle`
    (radians from upright, + to the right)."""
    prof = ((0.0, 0.10), (0.22, 0.40), (0.52, 0.50), (0.8, 0.40), (0.95, round_tip))
    left, right = [], []
    for t, hw in prof:
        x, y, a = _axis(base, angle, length, bend, t)
        nx, ny = math.cos(a), -math.sin(a)
        left.append((x - nx * hw * width, y - ny * hw * width))
        right.append((x + nx * hw * width, y + ny * hw * width))
    tip = _axis(base, angle, length, bend, 1.0)[:2]
    return pl.shape_mask(c, left + [tip] + list(reversed(right)))


def leaf(c, base, angle, length, width, colour=G_MID, bend=0.3, rib=True, round_tip=0.22):
    m = piece(c, leaf_mask(c, base, angle, length, width, bend, round_tip), colour)
    if rib:
        path = [_axis(base, angle, length, bend, t)[:2] for t in (0.08, 0.4, 0.75)]
        vein(c, m, path, colour, strength=0.45)
    return m


def tube_mask(c, path, radii):
    """A smooth tapering tube (stems, stalks): sampled densely so it never beads."""
    span = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(path, path[1:]))
    curve = pl.spline(path, closed=False, steps=max(4, int(span * 8 / max(1, len(path) - 1))))
    rs = []
    for i in range(len(curve)):
        t = i / max(1, len(curve) - 1) * (len(radii) - 1)
        j = min(int(t), len(radii) - 2)
        rs.append(radii[j] + (radii[j + 1] - radii[j]) * (t - j))

    def draw(d):
        for (x, y), r in zip(curve, rs):
            px, py = c.p(x, y)
            d.ellipse([px - r * K, py - r * K, px + r * K, py + r * K], fill=255)
    return c._mask(draw)


def tube(c, path, radii, colour, shade=0.84):
    return piece(c, tube_mask(c, path, radii), colour, shade, d=0.5)


def fruit(c, centre, rx, ry, colour, shine=0.8):
    m = piece(c, ellipse_mask(c, centre, rx, ry), colour, 0.82, d=max(0.6, min(rx, ry) * 0.45))
    if shine:
        highlight(c, (centre[0] - rx * 0.38, centre[1] + ry * 0.38), rx * 0.26, ry * 0.2, shine, m)
    return m


def flower(c, centre, r, petal=WHITE, middle=(250, 200, 70), n=5):
    x, y = centre
    petals = [ellipse_mask(c, (x + math.cos(2 * math.pi * k / n + 0.3) * r * 0.62, y + math.sin(2 * math.pi * k / n + 0.3) * r * 0.62),
                           r * 0.52, r * 0.52) for k in range(n)]
    piece(c, merge(petals, 0.15), petal, 0.9, d=0.3, line=0.25)
    fruit(c, centre, r * 0.36, r * 0.36, middle, shine=0)


def mound(c, w=6.5):
    m = piece(c, ellipse_mask(c, (0, 0.5), w, 1.9), EARTH, 0.82, d=0.8)
    c.put(pl._blur(ellipse_mask(c, (-w * 0.25, 1.2), w * 0.4, 0.45), K * 0.25) * m * 0.35, (196, 150, 108))


def green(i, n):
    """Back leaves darker, front ones lighter."""
    return GREENS[min(2, i * 3 // max(1, n))]


def sprout(c, r, tint=G_FRONT):
    mound(c, 5.0)
    tube(c, [(0, 0.6), (0.1, 2.6), (0, 4.4)], [0.55, 0.5, 0.45], STEM)
    leaf(c, (0, 4.2), -1.15, 4.4, 3.4, G_MID, bend=0.35, round_tip=0.3)
    leaf(c, (0, 4.2), 1.05, 4.6, 3.5, tint, bend=0.35, round_tip=0.3)


# --- the crops ---------------------------------------------------------------------

def carrot(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 6.5)
    if st >= 2:  # the orange shoulder peeking out of the soil
        w = 2.4 if st == 2 else 3.6
        m = fruit(c, (0, 1.5), w, 1.7 if st == 2 else 2.2, (246, 136, 50), shine=0.55)
        if st == 3:
            for y in (0.6, 1.5):
                c.put(c._mask(lambda d, y=y: d.line([c.p(-w * 0.55, y), c.p(-w * 0.15, y)], fill=255, width=int(K * 0.3))) * m * 0.55, (196, 92, 30))
    n, length = (3, 7.5) if st == 1 else ((5, 11.5) if st == 2 else (6, 14.5))
    size = (1.7, 2.2, 2.6)[st - 1]
    fronds = []
    for i in range(n):
        a = -0.85 + 1.7 * i / (n - 1) + r.uniform(-0.07, 0.07)
        ln = length * r.uniform(0.85, 1.05) * (1.0 if abs(a) < 0.5 else 0.88)
        fronds.append((a, ln))
    for a, ln in sorted(fronds, key=lambda f: abs(f[0]), reverse=True):  # the middle ones in front
        tip = (math.sin(a) * ln, 2.0 + math.cos(a) * ln)
        col = G_BACK if abs(a) > 0.55 else (G_MID if abs(a) > 0.2 else G_FRONT)
        parts = [tube_mask(c, [(0, 2.0), (tip[0] * 0.5, 2.0 + (tip[1] - 2.0) * 0.5), tip], [0.4, 0.38, 0.35])]
        for k in range(5):  # a fluffy cloud of round leaflets along the frond's end
            t = 0.55 + 0.45 * k / 4
            px, py = tip[0] * t + math.cos(a) * (1 if k % 2 else -1) * size * 0.55, 2.0 + (tip[1] - 2.0) * t
            parts.append(ellipse_mask(c, (px, py), size * (0.55 + 0.25 * t), size * (0.5 + 0.2 * t)))
        parts.append(ellipse_mask(c, tip, size * 0.85, size * 0.8))
        m = piece(c, merge(parts, 0.3), col)
        vein(c, m, [(tip[0] * 0.55, 2.0 + (tip[1] - 2.0) * 0.55), tip], col, strength=0.35)


def potato(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 8.5)
    size = (6.5, 9.5, 11.0)[st - 1]
    n = (5, 7, 9)[st - 1]
    leaves = []
    for i in range(n):
        a = -1.25 + 2.5 * i / (n - 1) + r.uniform(-0.12, 0.12)
        leaves.append((a, size * r.uniform(0.8, 1.0) * (1.0 if abs(a) < 0.7 else 0.85)))
    for i, (a, ln) in enumerate(sorted(leaves, key=lambda f: abs(f[0]), reverse=True)):
        leaf(c, (r.uniform(-1.2, 1.2), 1.0), a, ln, ln * 0.5, green(i, n), bend=0.35, round_tip=0.26)
    if st == 3:  # potatoes peeking out of the soil
        for (x, y) in ((-5.6, 0.6), (6.0, 0.4)):
            fruit(c, (x, y), 2.5, 1.8, (214, 170, 112), shine=0.45)
            for dx, dy in ((-0.6, 0.3), (0.7, -0.2)):
                c.put(ellipse_mask(c, (x + dx, y + dy), 0.22, 0.2) * 0.6, (160, 120, 72))
    if st == 3:
        for (x, y) in ((-3.5, 10.5), (3.0, 11.6), (6.0, 7.6)):
            flower(c, (x, y), 1.4, (250, 246, 255), (250, 204, 76))


def tomato(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 6.0)
    h = (13, 26, 36)[st - 1]
    if st >= 2:  # the stake and its tie
        tube(c, [(3.6, 0.4), (3.6, h + 2)], [0.6, 0.55], (200, 156, 104))
    tube(c, [(0, 0.5), (0.4, h * 0.5), (0, h)], [0.75, 0.65, 0.5], STEM)
    n = 2 + st * 2
    for j in range(n):
        y = 3 + j * (h - 4) / n
        side = 1 if j % 2 else -1
        leaf(c, (0.2, y), side * (1.15 - 0.1 * (j / n)), 6.8 - j * 0.25, 4.2, GREENS[(j + 1) % 3], bend=0.45)
    leaf(c, (0, h - 0.5), 0.0, 3.6, 2.8, G_FRONT, bend=0.0)
    if st >= 2:
        col = (238, 78, 62) if st == 3 else (170, 210, 104)
        spots = [(-3.6, h * 0.5), (4.2, h * 0.38), (-2.6, h * 0.8), (4.6, h * 0.7), (0.8, h * 0.26)][:2 if st == 2 else 5]
        for (x, y) in spots:
            rr = 2.5 if st == 3 else 1.9
            fruit(c, (x, y), rr, rr * 0.92, col)
            star = [ellipse_mask(c, (x + math.cos(a) * 0.7, y + rr * 0.85 + math.sin(a) * 0.35), 0.6, 0.32) for a in (0.0, 2.1, 4.2)]
            piece(c, merge(star, 0.1), G_MID, 0.9, d=0.2, line=0.2)


def strawberry(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 8.5)
    n = (4, 6, 7)[st - 1]
    for i in range(n):  # round trefoil leaves on little stalks
        a = -1.2 + 2.4 * i / max(1, n - 1) + r.uniform(-0.08, 0.08)
        ln = (5.5, 7.0, 8.0)[st - 1] * r.uniform(0.85, 1.0)
        tip = (math.sin(a) * ln, 1.0 + math.cos(a) * ln)
        tube(c, [(0, 1.0), tip], [0.35, 0.3], STEM)
        col = GREENS[[0, 2, 1][i % 3]]
        lr = (1.8, 2.2, 2.4)[st - 1]
        lobes = [ellipse_mask(c, (tip[0] + math.sin(a + o) * lr * 0.8, tip[1] + math.cos(a + o) * lr * 0.8), lr * 0.72, lr * 0.66)
                 for o in (-0.9, 0.0, 0.9)]
        m = piece(c, merge(lobes, 0.2), col)
        for o in (-0.9, 0.0, 0.9):
            vein(c, m, [tip, (tip[0] + math.sin(a + o) * lr * 1.1, tip[1] + math.cos(a + o) * lr * 1.1)], col, 0.22, 0.4)
    if st == 2:
        for (x, y) in ((-4.5, 6.5), (4.8, 7.5)):
            flower(c, (x, y), 1.7)
    if st == 3:
        flower(c, (-1.0, 9.6), 1.4)
        for (x, y) in ((-5.5, 3.0), (5.6, 2.6), (0.4, 2.0), (7.8, 6.2)):
            body = pl.shape_mask(c, [(x - 2.3, y + 1.4), (x - 1.6, y - 1.0), (x, y - 2.8), (x + 1.6, y - 1.0), (x + 2.3, y + 1.4), (x, y + 1.9)])
            m = piece(c, body, (240, 64, 78), 0.8, d=0.7)
            for (sx, sy) in ((-1.0, 0.2), (0.4, 0.6), (1.2, -0.4), (-0.4, -1.2), (0.6, -1.7), (-1.4, -0.7)):
                c.put(ellipse_mask(c, (x + sx, y + sy), 0.2, 0.26) * m * 0.9, (255, 226, 130))
            highlight(c, (x - 1.0, y + 0.7), 0.6, 0.4, 0.7, m)
            cap = [ellipse_mask(c, (x + dx, y + 1.8), 0.85, 0.45) for dx in (-0.8, 0.0, 0.8)]
            piece(c, merge(cap, 0.12), G_MID, 0.9, d=0.2, line=0.22)


def corn(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 5.5)
    h = (20, 38, 52)[st - 1]
    stalk = (128, 180, 86)
    n = 2 + st * 2
    for j in range(n):  # ribbon leaves arching out
        y = 2 + j * (h - 8) / n
        side = 1 if j % 2 else -1
        if j % 2 == 0:
            leaf(c, (0, y), side * 0.95, 11 + st * 1.5 - j * 0.4, 2.8, G_BACK if j < n - 2 else G_MID, bend=1.0, round_tip=0.25)
    tube(c, [(0, 0.5), (0.3, h * 0.5), (0, h)], [1.0, 0.9, 0.7], stalk)
    for j in range(n):
        y = 2 + j * (h - 8) / n
        side = 1 if j % 2 else -1
        if j % 2 == 1:
            leaf(c, (0, y), side * 0.95, 11 + st * 1.5 - j * 0.4, 2.8, G_MID if j < n - 2 else G_FRONT, bend=1.0, round_tip=0.25)
    if st >= 2:
        for (x, y) in ((1.4, h * 0.55), (-1.4, h * 0.38))[:1 if st == 2 else 2]:
            sg = 1 if x > 0 else -1
            if st == 3:  # the ear: yellow kernels peeking from the husk
                ear = pl.shape_mask(c, [(x + sg * 0.4, y - 3.0), (x + sg * 2.4, y + 0.5), (x + sg * 2.2, y + 4.4), (x + sg * 0.6, y + 2.0)])
                m = piece(c, ear, (252, 214, 84), 0.84, d=0.5)
                for k in range(4):
                    yy = y - 1.2 + k * 1.2
                    c.put(c._mask(lambda d, yy=yy: d.line([c.p(x + sg * 0.6, yy), c.p(x + sg * 2.6, yy + 0.5)], fill=255, width=int(K * 0.2))) * m * 0.45,
                          (214, 160, 50))
                highlight(c, (x + sg * 1.2, y + 2.4), 0.4, 0.8, 0.6, m)
            leaf(c, (x * 0.4, y - 3.4), sg * 0.28, 6.2, 2.6, (168, 210, 110), bend=0.1, rib=False)
            if st == 3:
                leaf(c, (x * 0.4, y - 3.4), sg * 0.12, 5.6, 1.6, (150, 200, 100), bend=0.0, rib=False)
                for k in range(3):  # the silk
                    tube(c, [(x + sg * 1.6, y + 4.0), (x + sg * (2.2 + k * 0.5), y + 5.6 + k * 0.3)], [0.22, 0.18], (214, 150, 80))
    if st == 3:  # the tassel
        for t in range(5):
            leaf(c, (0, h - 0.5), -0.75 + 0.37 * t, 4.4, 1.2, (238, 210, 128), bend=0.25, rib=False, round_tip=0.3)


def wheat(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 7.5)
    h = (13, 24, 31)[st - 1]
    stalk = (140, 190, 92) if st < 3 else (228, 194, 108)
    head = (160, 204, 104) if st < 3 else (246, 208, 110)
    blade = (G_MID if st < 3 else (206, 188, 104))
    count = 7 + st * 2
    stalks = []
    for i in range(count):
        x = -5.5 + 11 * i / (count - 1) + r.uniform(-0.4, 0.4)
        hh = h * r.uniform(0.84, 1.04)
        lean = x * 0.035 + r.uniform(-0.06, 0.06)
        stalks.append((x, hh, lean))
    for i in range(4):  # a few blades at the foot
        a = (-1.0, -0.4, 0.45, 1.05)[i]
        leaf(c, (0, 0.8), a, h * 0.42, 1.8, blade if i % 2 else tuple(int(v * 0.9) for v in blade), bend=0.4, rib=False)
    for k, (x, hh, lean) in enumerate(sorted(stalks, key=lambda s: abs(s[0]), reverse=True)):
        top = (x + math.sin(lean) * hh, math.cos(lean) * hh)
        tube(c, [(x * 0.4, 0.6), (x * 0.8 + top[0] * 0.2, hh * 0.5), top], [0.35, 0.33, 0.3], stalk)
        if st >= 2:
            g = 4 if st == 3 else 3
            grains = []
            for j in range(g):  # a chubby head: stacked round grains
                gy = top[1] + 0.8 - j * 1.15
                gx = top[0] - math.sin(lean) * j * 1.15
                for sd in (-1, 1):
                    grains.append(ellipse_mask(c, (gx + sd * 0.55, gy - 0.2 * sd * 0), 0.62, 0.78))
            grains.append(ellipse_mask(c, (top[0] + math.sin(lean) * 1.4, top[1] + 1.6), 0.5, 0.75))
            m = piece(c, merge(grains, 0.12), head, 0.82, d=0.3, line=0.24)
            highlight(c, (top[0] - 0.4, top[1] + 1.0), 0.25, 0.5, 0.5, m)
            if st == 3:  # awns
                for sd in (-1, 0, 1):
                    tip = (top[0] + math.sin(lean) * 4.6 + sd * 1.1, top[1] + 2.0 + 2.8)
                    a = c._mask(lambda d, tip=tip: d.line([c.p(top[0] + sd * 0.4, top[1] + 1.4), c.p(*tip)], fill=255, width=max(2, int(K * 0.14))))
                    c.put(a * 0.8, (214, 170, 80))


def sunflower(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 5.5)
    h = (19, 34, 44)[st - 1]
    tube(c, [(0, 0.5), (0.4, h * 0.5), (0, h + 0.5)], [0.95, 0.85, 0.7], (112, 166, 76))
    n = 2 + st
    for j in range(n):  # big heart-shaped leaves
        y = 3 + j * (h - 8) / n
        side = 1 if j % 2 else -1
        leaf(c, (0, y), side * 1.25, 9.0 - j * 0.6, 6.6, GREENS[(j + 1) % 3], bend=0.45, round_tip=0.18)
    if st == 1:
        leaf(c, (0, h - 0.5), -0.5, 3.2, 2.6, G_FRONT, bend=0.2)
        leaf(c, (0, h - 0.5), 0.5, 3.2, 2.6, G_FRONT, bend=0.2)
    if st == 2:  # the bud
        bud = [ellipse_mask(c, (0, h + 2.2), 2.6, 2.4)] + [ellipse_mask(c, (math.cos(a) * 2.4, h + 2.2 + math.sin(a) * 2.2), 0.9, 0.9)
                                                          for a in np.linspace(0, 2 * math.pi, 9)[:-1]]
        m = piece(c, merge(bud, 0.15), (128, 178, 84), 0.84, d=0.6)
        c.put(pl._blur(ellipse_mask(c, (0, h + 2.6), 1.2, 1.0), K * 0.2) * m * 0.8, (250, 210, 80))
    if st == 3:
        cx, cy = 0.0, h + 4.6
        back = [ellipse_mask(c, (cx + math.cos(a) * 5.0, cy + math.sin(a) * 4.8), 1.7, 1.7) for a in np.linspace(0.2, 2 * math.pi + 0.2, 13)[:-1]]
        piece(c, merge(back, 0.1), (240, 168, 40), 0.86, d=0.3, line=0.25)
        front = [ellipse_mask(c, (cx + math.cos(a) * 4.4, cy + math.sin(a) * 4.2), 1.65, 1.65) for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
        pm = piece(c, merge(front, 0.1), (254, 204, 62), 0.86, d=0.3, line=0.25)
        highlight(c, (cx - 3.0, cy + 2.8), 0.9, 0.6, 0.45, pm)
        disc = fruit(c, (cx, cy), 3.3, 3.1, (128, 82, 48), shine=0)
        for k in range(16):
            a, rr = k * 2.4, 0.5 + (k % 4) * 0.55
            c.put(ellipse_mask(c, (cx + math.cos(a) * rr, cy + math.sin(a) * rr), 0.24, 0.24) * disc * 0.7, (92, 56, 34))
        highlight(c, (cx - 1.1, cy + 1.1), 0.7, 0.5, 0.4, disc)


def pumpkin(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 9.5)
    n = (3, 5, 6)[st - 1]
    for i in range(n):  # broad lobed vine leaves
        a = -1.35 + 2.7 * i / max(1, n - 1)
        x0 = r.uniform(-1.5, 1.5)
        ln = (6.5, 8.5, 9.5)[st - 1]
        tip = (x0 + math.sin(a) * ln, 1.0 + math.cos(a) * ln)
        lr = ln * 0.36
        lobes = [ellipse_mask(c, (tip[0] + math.sin(a + o) * lr * 0.6, tip[1] + math.cos(a + o) * lr * 0.6), lr * 0.66, lr * 0.6)
                 for o in (-1.1, 0.0, 1.1)]
        lobes.append(tube_mask(c, [(x0, 1.0), tip], [0.4, 0.4]))
        col = GREENS[[0, 1, 2, 1, 0, 2][i % 6]]
        m = piece(c, merge(lobes, 0.2), col)
        for o in (-1.1, 0.0, 1.1):
            vein(c, m, [(tip[0] - math.sin(a) * lr * 0.4, tip[1] - math.cos(a) * lr * 0.4), (tip[0] + math.sin(a + o) * lr * 1.0,
                                                                                               tip[1] + math.cos(a + o) * lr * 1.0)], col, 0.22, 0.4)
    if st >= 2:  # a curly tendril
        pts = [(4.0 + 1.2 * math.cos(t), 3.0 + 1.0 * math.sin(t) + t * 0.15) for t in np.linspace(0, 4 * math.pi, 14)]
        tm = c._mask(lambda d: d.line([c.p(*q) for q in pl.spline(pts, closed=False, steps=4)], fill=255, width=int(K * 0.25), joint="curve"))
        c.put(tm, (108, 160, 72))
        size = 3.2 if st == 2 else 6.4
        col = (250, 150, 48) if st == 3 else (170, 206, 102)
        lobes = [ellipse_mask(c, (dx * size, size * 0.72), size * 0.5, size * 0.72) for dx in (-0.5, 0.5, 0.0)]
        body = merge(lobes, 0.2)
        flat(c, body, col, 0.8, d=size * 0.18)
        outline(c, body, col, 0.3)
        contour(c, lobes[2], body, col, 0.75)
        highlight(c, (-size * 0.18, size * 1.05), size * 0.09, size * 0.2, 0.6, body)
        tube(c, [(0, size * 1.32), (0.4, size * 1.32 + 1.6), (1.2, size * 1.32 + 2.2)], [0.75, 0.6, 0.5], (130, 108, 64))


CROPS = {"carrot": carrot, "potato": potato, "tomato": tomato, "strawberry": strawberry, "corn": corn, "wheat": wheat,
         "sunflower": sunflower, "pumpkin": pumpkin}


# --- HIBI Market's own crops (D138), in the same hand ------------------------------------------------------------

def daikon(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 6.5)
    if st >= 2:  # the white shoulder standing out of the soil, pale green at its top
        w, hgt = (2.8, 3.8) if st == 2 else (4.2, 7.6)
        m = fruit(c, (0, hgt * 0.45), w, hgt * 0.62, (255, 254, 246), shine=0.7)
        c.put(pl._blur(ellipse_mask(c, (0, hgt * 0.95), w * 0.95, hgt * 0.3), K * 0.4) * m * 0.7, (190, 214, 140))
        for y in (hgt * 0.25, hgt * 0.5):
            c.put(c._mask(lambda d, y=y: d.line([c.p(-w * 0.6, y), c.p(-w * 0.2, y + 0.2)], fill=255, width=int(K * 0.22))) * m * 0.4, (196, 190, 170))
    n, ln = (4, 8.0) if st == 1 else ((6, 11.5) if st == 2 else (7, 13.5))
    base_y = 2.0 if st == 1 else (4.0 if st == 2 else 6.2)
    leaves = [(-0.95 + 1.9 * i / (n - 1) + r.uniform(-0.06, 0.06)) for i in range(n)]
    for i, a in enumerate(sorted(leaves, key=abs, reverse=True)):  # long upright leaves, the middle ones in front
        leaf(c, (r.uniform(-0.6, 0.6), base_y), a * 0.8, ln * r.uniform(0.85, 1.0), ln * 0.34, green(i, n), bend=0.35, round_tip=0.24)


def cabbage(c, st, r):
    if st == 0:
        return sprout(c, r, (176, 214, 120))
    mound(c, 8.0)
    outer = (6, 8, 9)[st - 1]
    size = (6.5, 8.5, 9.5)[st - 1]
    for i in range(outer):  # the open outer leaves, wide and round, darker
        a = -1.45 + 2.9 * i / (outer - 1)
        leaf(c, (r.uniform(-0.8, 0.8), 1.2), a, size * r.uniform(0.85, 1.0), size * 0.7, GREENS[[0, 1, 0, 1, 2][i % 5]], bend=0.2, round_tip=0.4)
    if st >= 2:  # the round head, pale, layered
        hr = 3.2 if st == 2 else 5.0
        pale = (196, 226, 150)
        m = fruit(c, (0, hr * 0.95 + 0.8), hr, hr * 0.9, pale, shine=0.5)
        for k, o in enumerate((-0.9, 0.9, 0.0)):
            lm = ellipse_mask(c, (o * hr * 0.55, hr * 0.8 + 0.6 - k * 0.2), hr * 0.62, hr * 0.78)
            contour(c, lm, m, pale, 0.7)
        vein(c, m, [(0, 0.9), (0, hr * 1.6)], pale, 0.2, 0.35)


def soybeans(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 7.0)
    h = (9, 15, 18)[st - 1]
    tube(c, [(0, 0.5), (0.3, h * 0.5), (0, h)], [0.55, 0.5, 0.4], STEM)
    n = 2 + st * 2
    for j in range(n):  # trefoil leaves up the stem
        y = 2.0 + j * (h - 3) / n
        side = 1 if j % 2 else -1
        tip = (side * (4.0 + st * 0.6), y + 3.0)
        lr = 1.9 + st * 0.25
        lobes = [ellipse_mask(c, (tip[0] + math.sin(o) * lr * 0.8, tip[1] + math.cos(o) * lr * 0.8), lr * 0.62, lr * 0.75) for o in (-1.0, 0.0, 1.0)]
        lobes.append(tube_mask(c, [(0, y), tip], [0.3, 0.28]))
        col = GREENS[(j + 1) % 3]
        piece(c, merge(lobes, 0.2), col)
    if st == 2:
        for (x, y) in ((-1.6, h * 0.5), (1.8, h * 0.7)):
            flower(c, (x, y), 0.9, (232, 190, 236), (250, 230, 120), n=4)
    if st == 3:  # fuzzy pods hanging in pairs
        for (x, y, a) in ((-2.6, h * 0.45, -0.4), (2.4, h * 0.55, 0.5), (-1.8, h * 0.75, -0.2), (2.0, h * 0.3, 0.3), (0.0, h * 0.62, 0.1)):
            pod = leaf_mask(c, (x, y), a + math.pi, 4.4, 2.2, bend=0.2, round_tip=0.45)
            m = piece(c, pod, (168, 196, 104), 0.74, d=0.6)
            for t in (0.3, 0.55, 0.8):
                px, py, _ = _axis((x, y), a + math.pi, 4.4, 0.2, t)
                highlight(c, (px, py), 0.45, 0.45, 0.35, m)


def tea_leaves(c, st, r):
    if st == 0:
        return sprout(c, r, (120, 176, 84))
    mound(c, 9.0)
    w, h = (6.0, 6.0) if st == 1 else ((8.5, 9.0) if st == 2 else (9.5, 10.5))
    dark = (70, 128, 70)
    body = merge([ellipse_mask(c, (dx * w * 0.5, h * 0.55 + abs(dx) * -0.8), w * 0.55, h * 0.55) for dx in (-0.8, 0.0, 0.8)], 0.3)
    piece(c, body, dark, 0.7, d=1.6)  # the clipped round bush
    n = 10 + st * 6
    for i in range(n):  # glossy small leaves over it, lighter near the top
        a = r.uniform(0, math.pi)
        x, y = math.cos(a) * w * r.uniform(0.3, 0.95), h * 0.55 + math.sin(a) * h * r.uniform(0.2, 0.55)
        col = G_FRONT if y > h * 0.8 else (G_MID if y > h * 0.5 else G_BACK)
        leaf(c, (x, y - 0.6), r.uniform(-0.8, 0.8), 2.0, 1.3, col, bend=0.1, rib=False, round_tip=0.35)
    if st == 3:  # the fresh first flush on top, bright
        for i in range(7):
            x = -w * 0.7 + w * 1.4 * i / 6
            leaf(c, (x, h * 0.95 + r.uniform(-0.4, 0.4)), r.uniform(-0.3, 0.3), 2.4, 1.4, (188, 226, 108), bend=0.0, rib=False, round_tip=0.3)


def azuki(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 7.0)
    h = (8, 13, 15)[st - 1]
    for side in (-1, 1):
        tube(c, [(0, 0.5), (side * 1.4, h * 0.5), (side * 2.0, h)], [0.45, 0.4, 0.32], STEM)
    n = 2 + st * 2
    for j in range(n):
        y = 2.0 + j * (h - 2) / n
        side = 1 if j % 2 else -1
        leaf(c, (side * 1.4, y), side * 1.0, 4.8, 3.6, GREENS[(j + 2) % 3], bend=0.3, round_tip=0.35)
    if st == 2:
        for (x, y) in ((-2.4, h * 0.6), (2.6, h * 0.8)):
            flower(c, (x, y), 0.9, (250, 226, 90), (240, 190, 60), n=4)
    if st == 3:  # long thin pods, ripe brown, one open with its red beans
        for (x, y, a) in ((-3.2, h * 0.5, -0.5), (3.0, h * 0.6, 0.6), (-1.2, h * 0.3, -0.2), (1.4, h * 0.42, 0.3)):
            pod = leaf_mask(c, (x, y), a + math.pi, 6.0, 1.4, bend=0.35, round_tip=0.3)
            piece(c, pod, (196, 160, 104), 0.72, d=0.4)
        for k in range(6):  # red beans spilled on the soil
            fruit(c, (-4.6 + k * 1.5 + r.uniform(-0.2, 0.2), 0.6 + (k % 2) * 0.5), 0.75, 0.62, (168, 44, 48), shine=0.6)


def sweet_potato(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 9.0)
    n = (4, 6, 8)[st - 1]
    for i in range(n):  # heart-shaped leaves on trailing vines
        a = -1.35 + 2.7 * i / (n - 1) + r.uniform(-0.1, 0.1)
        ln = (5.5, 7.5, 8.5)[st - 1] * r.uniform(0.85, 1.0)
        tip = (math.sin(a) * ln, 1.0 + math.cos(a) * ln * 0.75)
        tube(c, [(0, 0.8), (tip[0] * 0.6, 1.2 + (tip[1] - 1.0) * 0.4), tip], [0.32, 0.3, 0.28], (130, 120, 84))
        lr = 2.0 + st * 0.3
        heart = merge([ellipse_mask(c, (tip[0] - lr * 0.4, tip[1] + lr * 0.25), lr * 0.6, lr * 0.62),
                       ellipse_mask(c, (tip[0] + lr * 0.4, tip[1] + lr * 0.25), lr * 0.6, lr * 0.62),
                       pl.shape_mask(c, [(tip[0] - lr, tip[1] + 0.3), (tip[0] + lr, tip[1] + 0.3), (tip[0], tip[1] - lr * 1.0)])], 0.2)
        m = piece(c, heart, GREENS[[0, 2, 1][i % 3]])
        vein(c, m, [(tip[0], tip[1] - lr * 0.8), (tip[0], tip[1] + lr * 0.6)], GREENS[1], 0.2, 0.4)
    if st == 3:  # purple-red tubers peeking out of the soil
        for (x, y, a) in ((-5.0, 0.4, 0.3), (5.2, 0.6, -0.3), (0.6, 0.2, 0.1)):
            m = piece(c, leaf_mask(c, (x - 2.0, y), 1.57 + a, 4.2, 2.8, bend=0.1, round_tip=0.5), (176, 70, 96), 0.72, d=0.6)
            highlight(c, (x - 0.6, y + 0.7), 0.7, 0.35, 0.5, m)


def sesame(c, st, r):
    if st == 0:
        return sprout(c, r)
    mound(c, 6.0)
    h = (13, 26, 34)[st - 1]
    tube(c, [(0, 0.5), (0.3, h * 0.5), (0, h)], [0.7, 0.6, 0.45], STEM)
    n = 2 + st * 2
    for j in range(n):  # long soft leaves in pairs
        y = 2.5 + j * (h - 5) / n
        for side in (-1, 1):
            leaf(c, (0, y), side * (1.25 - 0.12 * j / n), 6.0 - j * 0.3, 2.6, GREENS[(j + (side > 0)) % 3], bend=0.45)
    if st >= 2:  # pale bell flowers, then upright pods
        for j in range(4 if st == 2 else 3):
            y = h * (0.55 + 0.11 * j)
            side = 1 if j % 2 else -1
            if st == 2:
                fruit(c, (side * 1.4, y), 0.9, 1.3, (250, 232, 240), shine=0.4)
            else:
                m = piece(c, leaf_mask(c, (side * 0.9, y), side * 0.2, 3.6, 1.6, bend=0.0, round_tip=0.4), (150, 186, 96), 0.74, d=0.5)
                vein(c, m, [(side * 0.9, y + 0.4), (side * 1.1, y + 3.2)], (150, 186, 96), 0.18, 0.5)


def kabocha(c, st, r):
    """Hibi Town's pumpkin as a Japanese kabocha: the same vine, a squat dark green squash with pale stripes."""
    if st < 3:
        return pumpkin(c, st, r)
    mound(c, 9.5)
    for i in range(6):
        a = -1.35 + 2.7 * i / 5
        x0 = r.uniform(-1.5, 1.5)
        ln = 9.5
        tip = (x0 + math.sin(a) * ln, 1.0 + math.cos(a) * ln)
        lr = ln * 0.36
        lobes = [ellipse_mask(c, (tip[0] + math.sin(a + o) * lr * 0.6, tip[1] + math.cos(a + o) * lr * 0.6), lr * 0.66, lr * 0.6) for o in (-1.1, 0.0, 1.1)]
        lobes.append(tube_mask(c, [(x0, 1.0), tip], [0.4, 0.4]))
        piece(c, merge(lobes, 0.2), GREENS[[0, 1, 2, 1, 0, 2][i % 6]])
    size = 6.2
    col = (58, 100, 62)
    lobes = [ellipse_mask(c, (dx * size, size * 0.6), size * 0.52, size * 0.6) for dx in (-0.5, 0.5, 0.0)]
    body = merge(lobes, 0.2)
    flat(c, body, col, 0.7, d=size * 0.2)
    outline(c, body, col, 0.3)
    for dx in (-0.55, -0.2, 0.2, 0.55):  # pale stripes and speckles
        c.put(c._mask(lambda d, dx=dx: d.line([c.p(dx * size, size * 0.15), c.p(dx * size * 1.05, size * 1.1)], fill=255, width=int(K * 0.35))) * body * 0.45,
              (150, 180, 120))
    contour(c, lobes[2], body, col, 0.75)
    highlight(c, (-size * 0.2, size * 0.9), size * 0.1, size * 0.2, 0.5, body)
    tube(c, [(0, size * 1.15), (0.4, size * 1.15 + 1.4), (1.1, size * 1.15 + 2.0)], [0.75, 0.6, 0.5], (150, 128, 76))


CROPS.update({"daikon": daikon, "cabbage": cabbage, "soybeans": soybeans, "tea_leaves": tea_leaves, "azuki": azuki,
              "sweet_potato": sweet_potato, "sesame": sesame, "kabocha": kabocha})
TALL.add("sesame")


def light_pass(img):
    """D138, "more shade and shadow, more realistic": the light from above over the whole plant (its top a little
    brighter, its foot darker) and its own shade pooling round its base."""
    a = np.asarray(img.convert("RGBA")).astype(np.float64) / 255.0
    h, w = a.shape[:2]
    ys = np.nonzero(a[..., 3].max(axis=1) > 0.05)[0]
    if len(ys) == 0:
        return img
    top, bottom = ys.min(), ys.max()
    t = np.clip((np.arange(h) - top) / max(1, bottom - top), 0, 1)[:, None]  # 0 at the top .. 1 at the foot
    light = 1.10 - 0.30 * t ** 1.4
    foot = np.exp(-((1.0 - t) * 6.0) ** 2) * 0.22  # (a darker band just above the soil)
    a[..., :3] *= (light - foot)[..., None]
    a[..., :3] = np.clip(a[..., :3], 0, 1)
    from PIL import Image
    return Image.fromarray((a * 255).astype(np.uint8))


def paint(name, st):
    tall = name in TALL
    canvas = pl.Paint((32, 64) if tall else FRAME, (16, 60) if tall else BASE)
    canvas.no_outline = True  # (every piece draws its own thin coloured outline)
    CROPS[name](canvas, st, random.Random(zlib.crc32(f"{name}:{st}".encode())))
    return light_pass(canvas.image())


if __name__ == "__main__":
    out = sys.argv[1]
    only = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else set()
    os.makedirs(out, exist_ok=True)
    for name in CROPS:
        if only and name not in only:
            continue
        for st in range(4):
            paint(name, st).save(os.path.join(out, f"{name}_{st}.png"))
    print("painted ->", out)
