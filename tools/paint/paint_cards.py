#!/usr/bin/env python3
"""Paints HIBI Market's card textures in code (docs/art-bible.md): leaves,
crops and cloth are painted 2D cards, never modelled balls.

The look follows Hibi Town's painting kit (tools/art_pass_3/paint_lib.py in
its repo): shapes lit warm from the top left, a darker soft edge so they read
round, a cool soft shade underneath; no outline (D56). Painted at 2x and
scaled down (smooth).

  python3 tools/paint/paint_cards.py            # all cards
  python3 tools/paint/paint_cards.py leaves_a   # only some
Writes PNGs into assets/textures/cards/.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/textures/cards"
SS = 2  # supersampling

# Warm, slightly desaturated naturals (art bible "Palette"); never pure white or black.
LEAF_BACK = (78, 128, 74)
LEAF_MID = (106, 158, 84)
LEAF_FRONT = (142, 186, 96)
LEAF_SUN = (196, 214, 120)
DAIKON = (118, 172, 86)
INDIGO = (52, 70, 112)
INDIGO_LINE = (34, 44, 74)
CREAM = (250, 238, 210)
VERMILION = (216, 69, 46)


class Canvas:
    def __init__(self, size):
        self.w = self.h = size * SS
        self.rgb = np.zeros((self.h, self.w, 3))
        self.a = np.zeros((self.h, self.w))
        self.yy, self.xx = np.mgrid[0:self.h, 0:self.w].astype(np.float64)

    def mask(self, draw_fn):
        m = Image.new("L", (self.w, self.h), 0)
        draw_fn(ImageDraw.Draw(m))
        return np.asarray(m).astype(np.float64) / 255.0

    def blur(self, m, r):
        img = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
        return np.asarray(img.filter(ImageFilter.GaussianBlur(r * SS))).astype(np.float64) / 255.0

    def shade(self, m, base, light=(-0.6, -0.8), rim=0.22, cool=0.0):
        """Fills mask m with `base`, lit from the top left; a darker soft edge;
        `cool` pushes the shaded side toward blue-violet (the landscape's shadows)."""
        ys, xs = np.nonzero(m > 0.5)
        if len(xs) == 0:
            return
        cx, cy = xs.mean(), ys.mean()
        span = max(xs.max() - xs.min(), ys.max() - ys.min(), 1)
        t = ((self.xx - cx) * light[0] + (self.yy - cy) * light[1]) / span
        t = np.clip(t * 1.6, -1, 1)[..., None]
        base = np.array(base) / 255.0
        lit = np.minimum(1, base * 1.18 + 0.03)
        dark = base * 0.70 + np.array([0.04, 0.02, 0.06]) + cool * np.array([-0.02, 0.0, 0.06])
        col = np.where(t > 0, base + (lit - base) * t, base + (base - dark) * t)
        edge = self.blur(m, 3)
        col = col * (1 - rim * np.clip(1 - edge, 0, 1)[..., None] * 2)
        self.rgb = self.rgb * (1 - m[..., None]) + col * m[..., None]
        self.a = np.maximum(self.a, m)

    def put(self, m, colour):
        c = np.array(colour) / 255.0
        self.rgb = self.rgb * (1 - m[..., None]) + c * m[..., None]
        self.a = np.maximum(self.a, m)

    def save(self, path):
        """Saves at 1x. No outline (the owner, 7 Dec: no stroke outlines anywhere; D56): the shapes' own soft dark edge
        reads them. Under transparent pixels the colour is the picture's own average (no dark fringe when filtered)."""
        rgb, a = self.rgb, self.a
        mean = (rgb * a[..., None]).sum((0, 1)) / max(a.sum(), 1e-6)
        rgb = np.where(a[..., None] > 0.01, rgb, mean)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8))
        img = img.resize((self.w // SS, self.h // SS), Image.LANCZOS)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        print("wrote", path, img.size)


def scallop_blob(c, cx, cy, r, bumps, rnd, squash=0.85):
    """A cloud-like leaf mass: a soft ellipse ringed by round bumps (scalloped edge)."""
    def draw(d):
        d.ellipse([cx - r, cy - r * squash, cx + r, cy + r * squash], fill=255)
        for i in range(bumps):
            a = 2 * math.pi * i / bumps + rnd.uniform(-0.15, 0.15)
            rr = r * rnd.uniform(0.28, 0.40)
            bx = cx + math.cos(a) * r * 0.92
            by = cy + math.sin(a) * r * squash * 0.92
            d.ellipse([bx - rr, by - rr, bx + rr, by + rr], fill=255)
    return c.mask(draw)


def leaf_flicks(c, m, colour, rnd, count, size):
    """Small pointed leaf flicks along the top edge of a mass (lush, not a blob)."""
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return
    for _ in range(count):
        i = rnd.randrange(len(xs))
        x, y = xs[i], ys[i]
        if m[max(0, y - int(size)), x] > 0.5:
            continue  # only on the outer edge
        a = rnd.uniform(-2.3, -0.8)
        tip = (x + math.cos(a) * size, y + math.sin(a) * size)
        side = (math.cos(a + math.pi / 2) * size * 0.35, math.sin(a + math.pi / 2) * size * 0.35)
        poly = [(x - side[0], y - side[1]), tip, (x + side[0], y + side[1])]
        c.shade(c.mask(lambda d: d.polygon(poly, fill=255)), colour, rim=0.1)


def leaves(name, seed, size=512, palette=None):
    """A leaf cluster card for a tree crown: back, middle and sunlit front
    masses, flicks at the edge, dappled sun spots. `palette`: (back, mid, front, sun) for other foliage (sakura
    blossom, pine needles, bamboo, tea); the keyaki's greens otherwise."""
    LEAF_BACK, LEAF_MID, LEAF_FRONT, LEAF_SUN = palette or (globals()["LEAF_BACK"], globals()["LEAF_MID"],
                                                            globals()["LEAF_FRONT"], globals()["LEAF_SUN"])
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    layers = [
        (LEAF_BACK, [(0.5, 0.52, 0.34)], 0.15),
        (LEAF_MID, [(0.38, 0.50, 0.26), (0.62, 0.46, 0.27), (0.5, 0.36, 0.25)], 0.08),
        (LEAF_FRONT, [(0.42, 0.40, 0.18), (0.58, 0.34, 0.17)], 0.0),
    ]
    union = np.zeros((c.h, c.w))
    for colour, masses, cool in layers:
        for fx, fy, fr in masses:
            jx, jy = rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03)
            m = scallop_blob(c, (fx + jx) * s, (fy + jy) * s, fr * s, rnd.randint(9, 13), rnd)
            # a cool shade underneath each mass (Ghibli: the underside goes blue-green)
            under = m * np.clip((c.yy - (fy + 0.05) * s) / (fr * s), 0, 1)
            c.shade(m, colour, cool=cool + 0.4 * 0)
            c.put(c.blur(under, 6) * m * 0.35, (60, 96, 92))
            union = np.maximum(union, m)
    leaf_flicks(c, union, LEAF_MID, rnd, 70, 0.035 * s)
    # dappled light on the top-left of the front masses
    for _ in range(14):
        x = rnd.uniform(0.28, 0.58) * s
        y = rnd.uniform(0.22, 0.42) * s
        r = rnd.uniform(0.012, 0.03) * s
        spot = c.mask(lambda d: d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=255))
        c.put(c.blur(spot, 1.5) * union * 0.75, LEAF_SUN)
    c.save(os.path.join(OUT, name + ".png"))


def daikon(name, seed, size=256):
    """A daikon's leaf tuft (a crop card): long rounded leaves fanning up from a white shoulder."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    base = (0.5 * s, 0.86 * s)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.32 + rnd.uniform(-0.08, 0.08)
        length = s * rnd.uniform(0.52, 0.66) * (1.0 - abs(i - 3) * 0.06)
        width = s * 0.15
        pts_l, pts_r = [], []
        for k in range(21):
            t = k / 20
            bend = a + 0.25 * t * (1 if a > -math.pi / 2 else -1)
            x = base[0] + math.cos(bend) * length * t
            y = base[1] + math.sin(bend) * length * t
            wd = width * math.sin(math.pi * min(1, t * 1.05)) ** 0.7 / 2
            nx, ny = -math.sin(bend), math.cos(bend)
            pts_l.append((x - nx * wd, y - ny * wd))
            pts_r.append((x + nx * wd, y + ny * wd))
        m = c.mask(lambda d: d.polygon(pts_l + pts_r[::-1], fill=255))
        c.shade(m, tuple(int(v * rnd.uniform(0.92, 1.06)) for v in DAIKON), rim=0.18)
        rib = c.mask(lambda d: d.line(pts_l[::4][:1] + [((pts_l[k][0] + pts_r[k][0]) / 2, (pts_l[k][1] + pts_r[k][1]) / 2) for k in range(0, 21, 2)], fill=255, width=int(s * 0.01)))
        c.put(rib * m * 0.45, (190, 220, 140))
    # the white shoulder of the root peeking out of the soil
    shoulder = c.mask(lambda d: d.ellipse([base[0] - s * 0.09, base[1] - s * 0.05, base[0] + s * 0.09, base[1] + s * 0.08], fill=255))
    c.shade(shoulder, (244, 236, 214), rim=0.2)
    c.save(os.path.join(OUT, name + ".png"))


def noren(name, size=512, cloth=None, line=None):
    """A shop curtain (noren): cloth (indigo unless given) in three panels with a cream family
    crest (a simple circle and leaf, no writing) and a soft fold shading."""
    cloth, line = cloth or INDIGO, line or INDIGO_LINE
    c = Canvas(size)
    s = c.w
    panels = 3
    gap = s * 0.02
    pw = (s - gap * (panels - 1)) / panels
    for i in range(panels):
        x0 = i * (pw + gap)
        m = c.mask(lambda d: d.rounded_rectangle([x0, 0, x0 + pw, s * 0.98], radius=s * 0.02, fill=255))
        c.shade(m, cloth, light=(-0.9, -0.3), rim=0.12)
        # folds: soft vertical darker bands
        for f in range(3):
            fx = x0 + pw * (0.25 + 0.25 * f)
            band = np.exp(-((c.xx - fx) / (pw * 0.06)) ** 2) * m
            c.put(band * 0.18, line)
    # the crest across the middle panels: a cream ring with a leaf inside
    cx, cy, r = s * 0.5, s * 0.48, s * 0.17
    ring = c.mask(lambda d: d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=int(s * 0.03)))
    c.put(ring * (c.a > 0.5), CREAM)
    leaf = c.mask(lambda d: d.polygon([(cx, cy - r * 0.62), (cx + r * 0.42, cy + r * 0.05), (cx, cy + r * 0.62), (cx - r * 0.42, cy + r * 0.05)], fill=255))
    c.put(leaf * (c.a > 0.5), CREAM)
    rib = c.mask(lambda d: d.line([(cx, cy - r * 0.55), (cx, cy + r * 0.55)], fill=255, width=int(s * 0.012)))
    c.put(rib * (c.a > 0.5), cloth)
    c.save(os.path.join(OUT, name + ".png"))


def sign_picture(name, kind, size=256):
    """A shop's sign board, no writing (Phase C): a picture on cream paper in a wooden frame. "vegetable": a daikon
    and a cabbage; "tea": a tea bowl with a leaf."""
    c = Canvas(size)
    s = c.w
    frame = c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255))
    c.shade(frame, (122, 82, 52), rim=0.05)
    paper = c.mask(lambda d: d.rectangle([s * 0.07, s * 0.07, s * 0.93, s * 0.93], fill=255))
    c.shade(paper, (252, 242, 218), light=(-0.5, -0.8), rim=0.06)
    if kind == "vegetable":
        root = c.mask(lambda d: d.polygon([(s * 0.3, s * 0.4), (s * 0.44, s * 0.42), (s * 0.4, s * 0.86), (s * 0.36, s * 0.86)], fill=255))
        c.shade(root, (246, 242, 230), rim=0.2)
        for a in (-0.5, 0.0, 0.5):
            leaf = c.mask(lambda d: d.ellipse([s * (0.33 + a * 0.12) - s * 0.05, s * 0.14, s * (0.33 + a * 0.12) + s * 0.05, s * 0.42], fill=255))
            c.shade(leaf, (120, 172, 86), rim=0.2)
        cab = c.mask(lambda d: d.ellipse([s * 0.5, s * 0.5, s * 0.84, s * 0.84], fill=255))
        c.shade(cab, (168, 206, 120), rim=0.25)
        vein = c.mask(lambda d: d.line([(s * 0.67, s * 0.54), (s * 0.67, s * 0.8)], fill=255, width=int(s * 0.015)))
        c.put(vein * 0.6, (226, 240, 196))
    else:
        bowl = c.mask(lambda d: d.chord([s * 0.2, s * 0.3, s * 0.8, s * 0.9], 0, 180, fill=255))
        c.shade(bowl, (150, 168, 118), rim=0.22)
        tea = c.mask(lambda d: d.ellipse([s * 0.22, s * 0.54, s * 0.78, s * 0.66], fill=255))
        c.put(tea, (120, 160, 70))
        leaf = c.mask(lambda d: d.polygon([(s * 0.5, s * 0.12), (s * 0.64, s * 0.3), (s * 0.5, s * 0.46), (s * 0.36, s * 0.3)], fill=255))
        c.shade(leaf, (96, 150, 72), rim=0.2)
    stamp = c.mask(lambda d: d.rectangle([s * 0.72, s * 0.12, s * 0.86, s * 0.24], fill=255))
    c.put(stamp, VERMILION)
    c.save(os.path.join(OUT, name + ".png"))


def grass_blades(name, seed, size=256):
    """A soft clump of grass for the shader grass: many short rounded blades in
    three greens, lighter at the tips, a gentle outline in a darker green
    (lush and soft, not spiky)."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    greens = [LEAF_MID, LEAF_FRONT, (160, 196, 108)]
    for i in range(26):
        x = s * rnd.gauss(0.5, 0.14)
        h = s * rnd.uniform(0.35, 0.78) * (1.0 - abs(x / s - 0.5) * 0.9)
        lean = rnd.uniform(-0.12, 0.12) * s
        w = s * rnd.uniform(0.07, 0.11)
        tip = (x + lean, s - h)
        mid = ((x + tip[0]) / 2 + lean * 0.15, (s + tip[1]) / 2)
        poly = [(x - w / 2, s), (mid[0] - w * 0.42, mid[1]), (tip[0] - w * 0.12, tip[1] + w * 0.25), tip,
                (tip[0] + w * 0.12, tip[1] + w * 0.25), (mid[0] + w * 0.42, mid[1]), (x + w / 2, s)]
        m = c.mask(lambda d: d.polygon(poly, fill=255))
        c.shade(m, rnd.choice(greens), light=(-0.4, -0.9), rim=0.08)
        tipm = m * np.clip((s * 0.55 - c.yy) / (s * 0.5), 0, 1) * np.clip((c.yy - tip[1]) / (h * 0.5 + 1), 0, 1)
        c.put(tipm * 0.25, LEAF_SUN)
    c.save(os.path.join(OUT, name + ".png"))


WILLOW = [(122, 164, 82), (156, 192, 98), (192, 214, 122)]


def willow_strands(name, seed, size=256):
    """Hanging willow strands (yanagi, world.md: willows over the embankment):
    thin stems falling from the top, curving a little, hung with narrow leaves in
    three greens, lighter near the top. Shown on tall cards (stretched about 2x),
    so the leaves are painted short and plump."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    for k_ in range(11):
        x0 = s * (0.08 + 0.84 * k_ / 10 + rnd.uniform(-0.03, 0.03))
        length = s * rnd.uniform(0.55, 0.98)
        bend = rnd.uniform(-0.08, 0.08) * s
        pts = [(x0 + bend * (t / 20) ** 2, length * t / 20) for t in range(21)]
        stem = c.mask(lambda d: d.line(pts, fill=255, width=max(2, int(s * 0.006))))
        c.put(stem, (96, 112, 60))
        for i in range(2, 21):
            x, y = pts[i]
            for side in (-1, 1):
                if rnd.random() < 0.45:
                    continue
                lw, lh = s * rnd.uniform(0.008, 0.012), s * rnd.uniform(0.022, 0.032)
                cx, cy = x + side * lw * 1.4, y + lh * 0.6
                tilt = -side * rnd.uniform(0.15, 0.4)  # hanging along the stem, tips out a little
                leaf = [(cx + math.sin(a) * lw * math.cos(tilt) - math.cos(a) * lh * math.sin(tilt),
                         cy + math.sin(a) * lw * math.sin(tilt) + math.cos(a) * lh * math.cos(tilt)) for a in [j * math.pi / 6 for j in range(12)]]
                m = c.mask(lambda d: d.polygon(leaf, fill=255))
                light = 1.0 - y / s
                colour = WILLOW[min(2, int(light * 2.2 + rnd.uniform(0, 0.8)))]
                c.shade(m, colour, light=(-0.6, -0.8), rim=0.15)
    c.save(os.path.join(OUT, name + ".png"))


def ichimatsu(name, size=256):
    """A checkered (ichimatsu) paper panel in a wooden lattice (Edo stall
    references): cream and slate-indigo squares with a soft paper wash, a
    darker edge on each square, the lattice bars painted in warm wood."""
    rnd = random.Random(9)
    c = Canvas(size)
    s = c.w
    n = 3
    bar = s * 0.045
    cell = (s - bar * (n + 1)) / n
    full = c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255))
    c.shade(full, (150, 104, 66), light=(-0.6, -0.8), rim=0.05)  # the lattice wood
    for i in range(n):
        for j in range(n):
            x0, y0 = bar + i * (cell + bar), bar + j * (cell + bar)
            m = c.mask(lambda d: d.rectangle([x0, y0, x0 + cell, y0 + cell], fill=255))
            colour = CREAM if (i + j) % 2 == 0 else (96, 110, 132)
            c.shade(m, colour, light=(-0.6, -0.8), rim=0.12)
            for _ in range(3):  # paper fibres: faint soft streaks
                fy = y0 + rnd.uniform(0.15, 0.85) * cell
                streak = np.exp(-((c.yy - fy) / (s * 0.006)) ** 2) * m
                c.put(streak * 0.12, (255, 250, 236))
    c.save(os.path.join(OUT, name + ".png"))


def sign_dango(name, size=256):
    """A tall paper sign for the sweets stall, no writing: three dango on a
    skewer (pink, white, green) and a vermilion stamp, on cream paper with a
    wooden frame (the soba stall reference's sign lantern, made ours)."""
    c = Canvas(size)
    s = c.w
    frame = c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255))
    c.shade(frame, (122, 82, 52), rim=0.05)
    paper = c.mask(lambda d: d.rectangle([s * 0.08, s * 0.05, s * 0.92, s * 0.95], fill=255))
    c.shade(paper, (252, 242, 218), light=(-0.5, -0.8), rim=0.06)
    stick = c.mask(lambda d: d.line([(s * 0.5, s * 0.14), (s * 0.5, s * 0.88)], fill=255, width=int(s * 0.03)))
    c.put(stick, (176, 128, 80))
    for k_, (cy, colour) in enumerate(((0.28, (238, 160, 168)), (0.47, (250, 244, 228)), (0.66, (150, 190, 110)))):
        r = s * 0.13
        ball = c.mask(lambda d: d.ellipse([s * 0.5 - r, s * cy - r, s * 0.5 + r, s * cy + r], fill=255))
        c.shade(ball, colour, rim=0.25)
        ring = c.mask(lambda d: d.ellipse([s * 0.5 - r, s * cy - r, s * 0.5 + r, s * cy + r], outline=255, width=int(s * 0.012)))
        c.put(ring, (120, 70, 60))
    stamp = c.mask(lambda d: d.rectangle([s * 0.66, s * 0.78, s * 0.82, s * 0.9], fill=255))
    c.put(stamp, VERMILION)
    c.save(os.path.join(OUT, name + ".png"))


EYE = (58, 38, 40)          # a warm dark brown, never black
SHINE = (255, 250, 240)
BLUSH = (242, 152, 146)
MOUTH = (150, 62, 58)
FACES = "assets/textures/faces"
# docs/character-pipeline.md 6.3: the expression atlas, 4 x 2 cells, in this order
EXPRESSIONS = ["neutral", "blink", "happy", "surprised", "sleepy", "worried", "talking_a", "talking_b"]


def _almond(cx, cy, w, h, tilt, steps=40):
    pts = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        x, y = math.cos(a) * w, math.sin(a) * h * (1.0 if math.sin(a) > 0 else 1.25)
        pts.append((cx + x * math.cos(tilt) - y * math.sin(tilt), cy + x * math.sin(tilt) + y * math.cos(tilt)))
    return pts


def face_cell(kind, expression, size=256):
    """One painted chibi face (art bible "Characters and spirits"): big simple
    eyes with a shine, blush and a small mouth, on transparency (alpha is cut at
    0.5 in the game, so every feature has a crisp edge). kind: "human" or "fox"."""
    c = Canvas(size)
    s = c.w
    e = expression

    def arc(box, start, end, width, colour):
        c.put(c.mask(lambda d: d.arc([v * s for v in box], start, end, fill=255, width=int(s * width))), colour)

    def oval(box, colour):
        c.put(c.mask(lambda d: d.ellipse([v * s for v in box], fill=255)), colour)

    for side in (-1, 1):
        if kind == "human":
            cx, cy, ew, eh = 0.5 + side * 0.25, 0.42, 0.085, 0.13
            if e == "blink":
                arc([cx - ew, cy - 0.05, cx + ew, cy + 0.07], 20, 160, 0.03, EYE)
            elif e == "happy":
                arc([cx - ew, cy - 0.02, cx + ew, cy + 0.12], 200, 340, 0.032, EYE)
            elif e == "sleepy":
                arc([cx - ew, cy - 0.02, cx + ew, cy + 0.04], 0, 180, 0.03, EYE)
                c.put(c.mask(lambda d: d.line([(cx - ew) * s, cy * s, (cx + ew) * s, cy * s], fill=255, width=int(s * 0.02))), EYE)
            else:
                grow = 1.15 if e == "surprised" else 1.0
                oval([cx - ew * grow, cy - eh * grow, cx + ew * grow, cy + eh * grow], EYE)
                if e != "surprised":
                    low = c.mask(lambda d: d.ellipse([(cx - ew * 0.7) * s, (cy + eh * 0.25) * s, (cx + ew * 0.7) * s, (cy + eh * 0.9) * s], fill=255))
                    eye = c.mask(lambda d: d.ellipse([(cx - ew) * s, (cy - eh) * s, (cx + ew) * s, (cy + eh) * s], fill=255))
                    c.put(low * eye, (104, 70, 66))
                oval([cx - 0.055, cy - eh * 0.75, cx + 0.005, cy - eh * 0.75 + 0.06], SHINE)
                oval([cx + 0.02, cy + eh * 0.35, cx + 0.05, cy + eh * 0.35 + 0.03], SHINE)
            if e == "worried":
                c.put(c.mask(lambda d: d.line([(cx - side * 0.07) * s, 0.24 * s, (cx + side * 0.06) * s, 0.2 * s], fill=255, width=int(s * 0.02))), (92, 60, 50))
            elif e == "surprised":
                arc([cx - 0.07, 0.15, cx + 0.07, 0.25], 200, 340, 0.018, (92, 60, 50))
            else:
                arc([cx - 0.07, 0.2, cx + 0.07, 0.3], 200, 340, 0.018, (92, 60, 50))
            oval([cx - 0.08 + side * 0.05, 0.6, cx + 0.08 + side * 0.05, 0.68], BLUSH)
        else:  # fox spirit: tilted almond eyes, a vermilion flick at the corner, maro brows
            cx, cy = 0.5 + side * 0.25, 0.52
            tilt = -side * 0.35
            ox, oy = cx + side * 0.1, cy - 0.04
            c.put(c.mask(lambda d: d.polygon([((ox - side * 0.02) * s, (oy + 0.03) * s), ((ox + side * 0.11) * s, (oy - 0.09) * s),
                                              ((ox + side * 0.02) * s, (oy - 0.02) * s)], fill=255)), VERMILION)
            if e in ("blink", "sleepy"):
                arc([cx - 0.09, cy - 0.07, cx + 0.09, cy + 0.05], 15, 165, 0.03, EYE)
            elif e == "happy":
                arc([cx - 0.09, cy - 0.03, cx + 0.09, cy + 0.1], 200, 340, 0.032, EYE)
            else:
                grow = 1.3 if e == "surprised" else 1.0
                eye = c.mask(lambda d: d.polygon(_almond(cx * s, cy * s, s * 0.095 * grow, s * 0.06 * grow, tilt), fill=255))
                c.put(eye, EYE)
                low = c.mask(lambda d: d.polygon(_almond(cx * s, (cy + 0.025) * s, s * 0.06, s * 0.025, tilt), fill=255))
                c.put(low * eye, (150, 92, 40))
                oval([cx - 0.04, cy - 0.045, cx - 0.005, cy - 0.01], SHINE)
            brow_y = 0.2 if e == "surprised" else (0.27 if e == "worried" else 0.24)
            oval([cx - 0.045 - side * 0.02, brow_y, cx + 0.045 - side * 0.02, brow_y + 0.08], VERMILION)
            oval([cx - 0.06 + side * 0.05, 0.68, cx + 0.06 + side * 0.05, 0.75], BLUSH)
    # mouths
    if kind == "human":
        if e in ("neutral", "blink", "sleepy"):
            arc([0.44, 0.6, 0.56, 0.72], 20, 160, 0.022, MOUTH)
        elif e == "happy":
            c.put(c.mask(lambda d: d.chord([0.42 * s, 0.6 * s, 0.58 * s, 0.76 * s], 0, 180, fill=255)), MOUTH)
        elif e == "surprised":
            oval([0.47, 0.64, 0.53, 0.72], MOUTH)
        elif e == "worried":
            arc([0.44, 0.66, 0.56, 0.74], 200, 340, 0.022, MOUTH)
        elif e == "talking_a":
            oval([0.46, 0.64, 0.54, 0.69], MOUTH)
        elif e == "talking_b":
            oval([0.45, 0.63, 0.55, 0.73], MOUTH)
    elif e in ("happy", "talking_a", "talking_b", "surprised"):  # the fox's mouth sits on its snout: only open ones show
        oval([0.47, 0.8, 0.53, 0.86 if e != "talking_b" else 0.89], MOUTH)
    rgb = np.where(c.a[..., None] > 0.01, c.rgb, np.array(EYE) / 255.0)
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(c.a, 0, 1) * 255]).astype(np.uint8))
    return img.resize((size, size), Image.LANCZOS)


def face_atlas(name, kind, size=256):
    """An expression atlas (docs/character-pipeline.md 6.3): 4 x 2 cells of
    `size` px, in EXPRESSIONS order (row 0 at the top). Draft faces by Claude
    Code for the placeholders; the owner or an artist paints the final ones."""
    atlas = Image.new("RGBA", (size * 4, size * 2), (0, 0, 0, 0))
    for i, expression in enumerate(EXPRESSIONS):
        atlas.alpha_composite(face_cell(kind, expression, size), ((i % 4) * size, (i // 4) * size))
    os.makedirs(FACES, exist_ok=True)
    path = os.path.join(FACES, name + ".png")
    atlas.save(path)
    print("wrote", path, atlas.size)


# --- faces from the owner's references (art_source/characters/customer_*/ref) ---------------
FACE_STYLES = {
    # Hibi Town's chibi face (its eyes_gentle, nose_button, mouth_cat and soft blush): small dark eyes with a tiny
    # highlight, short thin brows, a button nose, a tiny mouth, all small and low on the big round face
    "hibi": {"eye_w": 0.062, "eye_h": 0.085, "eye_y": 0.55, "eye_x": 0.205, "iris": (48, 34, 38), "brow": (120, 84, 70),
             "brow_w": 0.016, "brow_y": 0.41, "lashes": False, "blush": (246, 150, 150), "blush_w": 0.13,
             "mouth": (170, 70, 70), "smile": 0.05, "lips": False, "hibi": True},
    # the male villager: thick straight brows, small bright eyes, a wide warm smile
    "male": {"eye_w": 0.06, "eye_h": 0.075, "eye_y": 0.44, "eye_x": 0.2, "iris": (52, 36, 32), "brow": (34, 28, 30),
             "brow_w": 0.05, "brow_y": 0.3, "lashes": False, "blush": (240, 150, 140), "blush_w": 0.09, "mouth": (150, 70, 62),
             "smile": 0.17, "lips": False, "ghibli": True},
    # the female customer: large warm-brown eyes with lashes, soft brows, rosy cheeks, small red lips
    "female": {"eye_w": 0.085, "eye_h": 0.105, "eye_y": 0.45, "eye_x": 0.2, "iris": (110, 62, 44), "brow": (52, 40, 44),
               "brow_w": 0.016, "brow_y": 0.29, "lashes": True, "blush": (246, 150, 150), "blush_w": 0.12,
               "mouth": (214, 72, 78), "smile": 0.09, "lips": True, "ghibli": True},
}


def styled_face(style, expression, size=256):
    """A painted face in one of the FACE_STYLES (the owner's male and female references), one expression."""
    st = FACE_STYLES[style]
    c = Canvas(size)
    s = c.w
    e = expression

    def oval(box, colour):
        c.put(c.mask(lambda d: d.ellipse([v * s for v in box], fill=255)), colour)

    def arc(box, a0, a1, width, colour):
        c.put(c.mask(lambda d: d.arc([v * s for v in box], a0, a1, fill=255, width=max(2, int(s * width)))), colour)

    for side in (-1, 1):
        cx, cy, ew, eh = 0.5 + side * st["eye_x"], st["eye_y"], st["eye_w"], st["eye_h"]
        bw = st["blush_w"]
        if st.get("hibi"):  # a soft, blurred blush (Hibi Town's)
            m = c.mask(lambda d: d.ellipse([(cx - bw + side * 0.04) * s, 0.63 * s, (cx + bw + side * 0.04) * s, (0.63 + bw * 0.7) * s], fill=255))
            soft_m = c.blur(m, 7)
            c.rgb = np.where(soft_m[..., None] > 0.002, np.array(st["blush"]) / 255.0, c.rgb)  # pure pink; only its alpha fades
            c.a = np.maximum(c.a, soft_m * 0.55)
        elif st.get("ghibli"):  # a pale blush with three hatch strokes (the hand-drawn Ghibli blush)
            light = tuple(min(255, int(c + (255 - c) * 0.45)) for c in st["blush"])
            oval([cx - bw + side * 0.04, 0.6, cx + bw + side * 0.04, 0.6 + bw * 0.62], light)
            for h in range(3):
                hx = cx + side * 0.04 - bw * 0.55 + h * bw * 0.5
                c.put(c.mask(lambda d: d.line([((hx + 0.02) * s, 0.605 * s), ((hx - 0.015) * s, (0.6 + bw * 0.55) * s)],
                                              fill=255, width=max(2, int(s * 0.011)))), st["blush"])
        else:
            oval([cx - bw + side * 0.04, 0.6, cx + bw + side * 0.04, 0.6 + bw * 0.7], st["blush"])
        if e in ("blink", "sleepy"):
            arc([cx - ew, cy - eh * 0.6, cx + ew, cy + eh * 0.6], 15, 165, 0.028, EYE)
        elif e == "happy":
            arc([cx - ew, cy - eh * 0.2, cx + ew, cy + eh * 1.2], 200, 340, 0.03, EYE)
        else:
            grow = 1.15 if e == "surprised" else 1.0
            oval([cx - ew * grow, cy - eh * grow, cx + ew * grow, cy + eh * grow], EYE)
            oval([cx - ew * 0.75, cy - eh * 0.55, cx + ew * 0.75, cy + eh * 0.85], st["iris"])
            oval([cx - ew * 0.38, cy - eh * 0.2, cx + ew * 0.38, cy + eh * 0.5], EYE)
            if st.get("hibi"):  # one small highlight, like Hibi Town's eyes
                oval([cx - ew * 0.6, cy - eh * 0.7, cx - ew * 0.05, cy - eh * 0.2], SHINE)
            else:
                oval([cx - ew * 0.75, cy - eh * 0.8, cx - ew * 0.05, cy - eh * 0.15], SHINE)
                oval([cx + ew * 0.25, cy + eh * 0.3, cx + ew * 0.6, cy + eh * 0.62], SHINE)
            if st.get("ghibli"):  # a thick upper lid line sweeping a little outward, a short lower lid tick
                lid = [((cx - side * ew * 1.1) * s, (cy - eh * 0.55) * s), (cx * s, (cy - eh * 1.12) * s),
                       ((cx + side * ew * 1.25) * s, (cy - eh * 0.75) * s), ((cx + side * ew * 1.35) * s, (cy - eh * 0.45) * s)]
                c.put(c.mask(lambda d: d.line(lid, fill=255, width=max(3, int(s * (0.026 if st["lashes"] else 0.02))), joint="curve")), EYE)
                c.put(c.mask(lambda d: d.line([((cx - ew * 0.3) * s, (cy + eh * 1.12) * s), ((cx + side * ew * 0.6) * s, (cy + eh * 1.05) * s)],
                                              fill=255, width=max(2, int(s * 0.01)))), (120, 80, 70))
            if st["lashes"]:
                arc([cx - ew * 1.15, cy - eh * 1.15, cx + ew * 1.15, cy + eh * 0.9], 190, 350, 0.018, EYE)
                tip = (cx + side * ew * 1.1, cy - eh * 0.35)
                c.put(c.mask(lambda d: d.line([(tip[0] * s, tip[1] * s), ((tip[0] + side * 0.03) * s, (tip[1] - 0.03) * s)],
                                              fill=255, width=max(2, int(s * 0.012)))), EYE)
        by = st["brow_y"] + (-0.04 if e == "surprised" else 0.0)
        tilt = 0.03 if e == "worried" else 0.0
        if st.get("hibi"):  # short thin brows
            arc([cx - 0.07, by, cx + 0.07, by + 0.07], 210, 330, st["brow_w"], st["brow"])
        elif st["brow_w"] > 0.03:  # thick straight brows (male)
            # friendly: the inner ends a touch higher than the outer ones (inner-low reads stern)
            c.put(c.mask(lambda d: d.polygon([((cx - side * 0.09) * s, (by - 0.01 - tilt) * s), ((cx + side * 0.08) * s, (by + 0.01 + tilt) * s),
                                              ((cx + side * 0.08) * s, (by + 0.01 + st["brow_w"] * 0.8 + tilt) * s), ((cx - side * 0.09) * s, (by - 0.01 + st["brow_w"] - tilt) * s)],
                                             fill=255)), st["brow"])
        else:
            arc([cx - 0.08, by, cx + 0.08, by + 0.07], 200, 340, st["brow_w"], st["brow"])
    if st.get("nose_mark") and e not in ("surprised",):  # a tiny nose: a short warm stroke (only without a modelled nose)
        c.put(c.mask(lambda d: d.line([(0.505 * s, 0.56 * s), (0.49 * s, 0.585 * s)], fill=255, width=max(2, int(s * 0.012)))), (196, 120, 100))
    w = st["smile"]
    if st.get("hibi"):  # a button nose and a tiny mouth (a cat "w" at rest)
        nose = c.blur(c.mask(lambda d: d.ellipse([0.483 * s, 0.615 * s, 0.517 * s, 0.64 * s], fill=255)), 1)
        c.rgb = np.where(nose[..., None] > 0.002, np.array((226, 150, 128)) / 255.0, c.rgb)
        c.a = np.maximum(c.a, nose * 0.8)
        if e in ("surprised", "talking_b"):
            oval([0.475, 0.685, 0.525, 0.75], st["mouth"])
        elif e == "talking_a":
            oval([0.47, 0.69, 0.53, 0.725], st["mouth"])
        elif e == "happy":
            c.put(c.mask(lambda d: d.chord([0.45 * s, 0.675 * s, 0.55 * s, 0.745 * s], 0, 180, fill=255)), st["mouth"])
        elif e == "worried":
            arc([0.465, 0.695, 0.535, 0.73], 200, 340, 0.016, st["mouth"])
        else:
            for x0 in (0.457, 0.5):
                arc([x0, 0.675, x0 + 0.043, 0.715], 20, 160, 0.015, st["mouth"])
        rgb = np.where(c.a[..., None] > 0.01, c.rgb, np.array(st["blush"]) / 255.0)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(c.a, 0, 1) * 255]).astype(np.uint8))
        return img.resize((size, size), Image.LANCZOS)
    if st["lips"]:
        if e in ("surprised", "talking_b"):
            oval([0.47, 0.66, 0.53, 0.74], st["mouth"])
        elif e == "talking_a":
            oval([0.465, 0.67, 0.535, 0.72], st["mouth"])
        elif e == "worried":
            arc([0.45, 0.69, 0.55, 0.75], 200, 340, 0.02, st["mouth"])
        else:
            c.put(c.mask(lambda d: d.chord([0.455 * s, 0.655 * s, 0.545 * s, 0.725 * s], 0, 180, fill=255)), st["mouth"])
            c.put(c.mask(lambda d: d.ellipse([0.47 * s, 0.655 * s, 0.53 * s, 0.68 * s], fill=255)), st["mouth"])
    else:
        if e in ("surprised", "talking_b"):
            oval([0.46, 0.68, 0.54, 0.77], st["mouth"])
        elif e == "talking_a":
            oval([0.455, 0.69, 0.545, 0.74], st["mouth"])
        elif e == "worried":
            arc([0.42, 0.7, 0.58, 0.78], 200, 340, 0.022, st["mouth"])
        elif e == "happy":
            c.put(c.mask(lambda d: d.chord([(0.5 - w) * s, 0.6 * s, (0.5 + w) * s, 0.78 * s], 0, 180, fill=255)), st["mouth"])
        else:
            arc([0.5 - w, 0.58, 0.5 + w, 0.74], 25, 155, 0.024, st["mouth"])
    rgb = np.where(c.a[..., None] > 0.01, c.rgb, np.array(EYE) / 255.0)
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(c.a, 0, 1) * 255]).astype(np.uint8))
    return img.resize((size, size), Image.LANCZOS)


def styled_atlas(name, style, size=256):
    atlas = Image.new("RGBA", (size * 4, size * 2), (0, 0, 0, 0))
    for i, expression in enumerate(EXPRESSIONS):
        atlas.alpha_composite(styled_face(style, expression, size), ((i % 4) * size, (i // 4) * size))
    os.makedirs(FACES, exist_ok=True)
    atlas.save(os.path.join(FACES, name + ".png"))
    print("wrote", os.path.join(FACES, name + ".png"))


# --- fabric patterns (tileable, laid on clothes by the toon shader) --------------------------
PATTERNS = "assets/textures/patterns"


def _tiled(c, draw_motif, x, y):
    s = c.w
    for dx in (-s, 0, s):
        for dy in (-s, 0, s):
            draw_motif(x + dx, y + dy)


def pattern(name, kind, size=256, seed=5):
    """A tileable fabric pattern on transparency: "sakura" (pink blossoms, teal leaves: her kimono), "kiku" (small
    orange flowers: his haori), "gold" (large gold flowers: his skirt)."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w

    def flower(x, y, r, petals, colour, centre):
        for i in range(petals):
            a = 2 * math.pi * i / petals
            px, py = x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55
            m = c.mask(lambda d: d.ellipse([px - r * 0.5, py - r * 0.5, px + r * 0.5, py + r * 0.5], fill=255))
            c.shade(m, colour, rim=0.12)
        oval = c.mask(lambda d: d.ellipse([x - r * 0.25, y - r * 0.25, x + r * 0.25, y + r * 0.25], fill=255))
        c.put(oval, centre)

    def leaf(x, y, r, a, colour):
        pts = [(x + math.cos(a + t) * r * (1.0 if abs(t) < 0.01 else 0.4), y + math.sin(a + t) * r * (1.0 if abs(t) < 0.01 else 0.4))
               for t in (0.0, 1.6, math.pi, -1.6)]
        c.shade(c.mask(lambda d: d.polygon(pts, fill=255)), colour, rim=0.1)

    if kind == "sakura":
        for _ in range(7):
            x, y, r = rnd.uniform(0, s), rnd.uniform(0, s), s * rnd.uniform(0.07, 0.12)
            a = rnd.uniform(0, 6.28)
            _tiled(c, lambda X, Y: (leaf(X + r * 0.9, Y + r * 0.4, r * 0.9, a, (92, 140, 138)), leaf(X - r * 0.8, Y + r * 0.6, r * 0.7, a + 2.5, (120, 160, 150)),
                                    flower(X, Y, r, 5, (244, 168, 186), (226, 104, 132))), x, y)
    elif kind == "kiku":
        for _ in range(14):
            x, y, r = rnd.uniform(0, s), rnd.uniform(0, s), s * rnd.uniform(0.035, 0.05)
            _tiled(c, lambda X, Y: flower(X, Y, r, 6, (232, 120, 72), (250, 200, 90)), x, y)
    elif kind == "gold":
        for _ in range(3):
            x, y, r = rnd.uniform(0, s), rnd.uniform(0, s), s * rnd.uniform(0.14, 0.18)
            _tiled(c, lambda X, Y: flower(X, Y, r, 6, (222, 170, 76), (150, 92, 40)), x, y)
    os.makedirs(PATTERNS, exist_ok=True)
    c.a = np.clip(c.a, 0, 1)
    rgb = np.where(c.a[..., None] > 0.01, c.rgb, 0.5)
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, c.a * 255]).astype(np.uint8)).resize((size, size), Image.LANCZOS)
    img.save(os.path.join(PATTERNS, name + ".png"))
    print("wrote", os.path.join(PATTERNS, name + ".png"))



# The layered face (asset-pipeline 6.3): each cell is one layer in the same frame as the face card, stacked by
# face_layers.gdshader per expression; the iris slides (look-at) inside the eye white, brows move up and down.
# Style from the owner's reference (assets/refs/Screenshot 2026-12-06 at 22.46.47.png, 6 Dec): big eyes with
# whites, a large warm-brown iris with a dark pupil and two shines, a thick upper lash line flicking out at the
# corner and a thin lower lid, soft arched brows, a small nose shadow, a gentle closed smile. Lines warm dark brown,
# never black (art bible).
FACE_LAYERS = ["eye_white", "iris", "eyes_closed", "eyes_happy", "brows", "mouth_rest", "mouth_open", "mouth_o",
               "mouth_wavy", "blush", "nose", "eyes_sleepy", "eye_lid", "mouth_smile"]
LASH = (46, 30, 30)
WHITE = (252, 248, 240)
PUPIL = (40, 24, 22)
# Each character's own face in the reference style (the owner, 6 Dec: "own face each"): eye size and shape, iris
# colour, lashes, brows, mouth and blush. The eyes stay centred 0.19 of the face either side of the middle (the
# shader slides the iris about there).
FACE_BASE = {"ew": 0.092, "eh": 0.07, "low": 0.85, "iris": (122, 72, 46), "iris_dark": (78, 44, 30), "iris_r": 0.069,
             "lash": (0.014, 0.016), "flick": True, "lashes": 0, "lower": True, "brow": (58, 40, 36), "brow_w": 0.022,
             "brow_y": 0.362, "brow_arch": 0.1, "brow_len": 0.18, "brow_tilt": 0.0, "mouth_w": 0.045, "mouth_curve": 0.01,
             "lip": (166, 82, 72), "blush": 0.45, "wrinkles": False,
             # the 24 day customers' extras (docs/faces.md section 3): where the iris rests (dx, dy in face widths),
             # an upper lid lowered over the eye (0-0.6: half-closed, downcast, squinting), each brow raised (left,
             # right of the picture), a tilted or flat resting mouth, a grin with teeth as the resting mouth, a
             # bigger happy mouth, and small marks painted with the nose (always shown)
             "iris_at": (0.0, 0.0), "lid": 0.0, "brow_raise": (0.0, 0.0), "mouth_tilt": 0.0, "grin": False,
             "tooth_gap": False, "happy_k": 1.0, "marks": (),
             # never an open mouth, even talking or surprised (the owner, 7 Dec: Kenta)
             "never_open": False,
             # no painted brows: the model has its own (the owner, 7 Dec: Fumi, Genzo, Goro)
             "no_brows": False,
             # the special layouts of the spirits and special characters (docs/faces.md section 3c, Phase A2), all off
             # by default. "eyes": 2 is the usual pair; 1 is one big eye in the middle of the face (x 0.5; its size from
             # the character's own ew, eh and iris_r; Ichi, Karakasa); "dots" is two small round dark dot eyes with one
             # shine, "dot_r" across, that close to a short curve (Ittan-momen, Kodama).
             "eyes": 2, "dot_r": 0.03,
             # "big_mouth": a paper-lantern mouth this wide (half width of the face card, e.g. 0.15; Chochin): a wide
             # gentle curve when closed, a big rounded opening with a tongue when talking or surprised.
             "big_mouth": 0.0,
             # "tongue": a small tongue out of the open (talking) mouth only (Karakasa); the resting mouth stays closed.
             "tongue": False,
             # "glow_only": no face at all, only a soft warm glow in the hood's shadow with two faint eye glows in
             # "glow" colour (the Lantern Ferryman); blinking dims the eye glows, nothing else changes.
             "glow_only": False, "glow": (255, 194, 116),
             # "no_mouth": no painted mouth (a modelled beak sits there: Amabie)
             "no_mouth": False,
             # "no_eyes": the model has its own painted eyes: none painted here, the rest placed by them (the owner,
             # 7 Dec: "if the model already has a face or part of it, render only what is missing")
             "no_eyes": False,
             # "cat_mouth": the closed mouths as a small soft cat mouth (two little curves side by side) for the cat,
             # fox and rabbit spirits; talking still opens a normal small mouth.
             "cat_mouth": False,
             # "no_nose": no nose shadow (D1109: the guard Kaze's face is his eyes only)
             "no_nose": False}
CAST_FACES = {
    # Hana, the bright schoolgirl: big warm eyes with two lashes, soft brown brows, rosy cheeks
    "c01_hana": {"hana_style": True, "ew": 0.096, "eh": 0.078, "iris": (104, 66, 52), "iris_dark": (56, 34, 30), "iris_r": 0.072, "lashes": 2,
                 "brow": (96, 62, 44), "brow_w": 0.018, "brow_arch": 0.12, "blush": 0.6, "mouth_w": 0.04, "marks": ("freckles",)},
    # Kenta, the energetic boy: round dark eyes, no flick, bold straight brows, a wide grin
    "c02_kenta": {"ew": 0.088, "eh": 0.072, "iris": (74, 46, 34), "iris_dark": (42, 26, 22), "iris_r": 0.066, "flick": False,
                  "lash": (0.016, 0.008), "brow": (34, 26, 26), "brow_w": 0.03, "brow_arch": 0.04, "brow_tilt": 0.008,
                  "mouth_w": 0.06, "mouth_curve": 0.022, "blush": 0.35, "grin": True, "tooth_gap": True, "marks": ("plaster",),
                  "never_open": True},
    # Mio, the shy little girl: very big round dark eyes, small high brows, a tiny mouth, strong blush
    "c03_mio": {"ew": 0.1, "eh": 0.088, "low": 0.95, "iris": (62, 40, 32), "iris_dark": (36, 22, 20), "iris_r": 0.082, "lashes": 1,
                "brow": (40, 30, 30), "brow_w": 0.014, "brow_y": 0.33, "brow_arch": 0.08, "brow_len": 0.14,
                "mouth_w": 0.026, "mouth_curve": 0.006, "blush": 0.75},
    # Grandma Fumi: gentle narrow smiling eyes, light grey brows drooping kindly, laugh lines, a big kind smile
    "c04_fumi": {"ew": 0.085, "eh": 0.046, "low": 0.45, "iris": (112, 76, 56), "iris_r": 0.056, "lash": (0.012, 0.01),
                 "flick": False, "lower": False, "brow": (150, 140, 136), "brow_w": 0.016, "brow_arch": 0.06,
                 "brow_tilt": 0.016, "wrinkles": True, "mouth_w": 0.05, "mouth_curve": 0.016, "blush": 0.4,
                 "no_brows": True},
    # Grandpa Genzo: small kind eyes (behind his glasses), fluffy white drooping brows, laugh lines, a small mouth
    "c05_genzo": {"no_mouth": True, "ew": 0.088, "eh": 0.066, "low": 0.6, "iris": (92, 62, 46), "iris_r": 0.064, "lash": (0.012, 0.008),
                  "flick": False, "lower": False, "brow": (236, 232, 224), "brow_w": 0.03, "brow_tilt": 0.02,
                  "wrinkles": True, "mouth_w": 0.035, "blush": 0.35, "no_brows": True},
    # Yui, the young mother: warm almond eyes with lashes, thin arched brows, a soft smile with a little lip colour
    "c06_yui": {"ew": 0.094, "eh": 0.07, "low": 0.75, "iris": (112, 64, 42), "iris_r": 0.068, "lashes": 2, "brow": (52, 38, 36),
                "brow_w": 0.016, "brow_arch": 0.11, "brow_len": 0.17, "mouth_w": 0.045, "mouth_curve": 0.012,
                "lip": (178, 94, 88), "blush": 0.45, "marks": ("tired",)},
    # Sota, the serious schoolboy: dark eyes a little narrowed, straight brows frowning slightly, a small straight mouth
    "c07_sota": {"ew": 0.086, "eh": 0.062, "iris": (60, 40, 34), "iris_dark": (34, 22, 20), "iris_r": 0.062, "lid": 0.18,
                 "flick": False, "lash": (0.015, 0.008), "brow": (30, 24, 26), "brow_w": 0.024, "brow_arch": 0.0,
                 "brow_tilt": -0.012, "mouth_w": 0.03, "mouth_curve": 0.0, "blush": 0.25},
    # Old Tetsu, the fisherman: narrow squinting sun-worn eyes, sparse drooping white brows, a crooked half smile
    "c08_tetsu": {"ew": 0.074, "eh": 0.046, "low": 0.5, "iris": (84, 58, 44), "iris_r": 0.046, "lid": 0.35,
                  "lash": (0.013, 0.008), "flick": False, "lower": False, "brow": (232, 226, 216), "brow_w": 0.02,
                  "brow_arch": 0.03, "brow_tilt": 0.024, "wrinkles": True, "mouth_w": 0.034, "mouth_curve": 0.012,
                  "mouth_tilt": 0.01, "blush": 0.3, "marks": ("deep_wrinkles",)},
    # Kaito, the travelling merchant: clever bright eyes, one brow higher, a confident smile, faint stubble
    "c09_kaito": {"ew": 0.084, "eh": 0.062, "iris": (104, 66, 40), "iris_r": 0.06, "lid": 0.1, "flick": True,
                  "brow": (40, 30, 28), "brow_w": 0.022, "brow_arch": 0.06, "brow_raise": (0.0, 0.022),
                  "mouth_w": 0.044, "mouth_curve": 0.014, "mouth_tilt": -0.006, "blush": 0.25, "marks": ("stubble",)},
    # Sakura, the painter: dreamy hazel eyes looking a little up, soft arches, a gentle smile, a paint smudge
    "c10_sakura": {"ew": 0.094, "eh": 0.074, "iris": (126, 104, 56), "iris_dark": (80, 64, 36), "iris_r": 0.068, "lashes": 2,
                   "iris_at": (0.0, -0.012), "brow": (128, 58, 40), "brow_w": 0.016, "brow_arch": 0.12,
                   "mouth_w": 0.038, "mouth_curve": 0.01, "blush": 0.45, "marks": ("paint_smudge",)},
    # Ren, the street musician: relaxed half-closed eyes, soft brows, an easy smile, a beauty mark under one eye
    "c11_ren": {"no_mouth": True, "ew": 0.09, "eh": 0.064, "iris": (82, 54, 42), "iris_r": 0.062, "lid": 0.42, "lashes": 1,
                "brow": (36, 28, 28), "brow_w": 0.018, "brow_arch": 0.06, "brow_tilt": 0.006,
                "mouth_w": 0.042, "mouth_curve": 0.013, "blush": 0.3, "marks": ("beauty_mark",)},
    # Daichi, the carpenter: big friendly eyes, thick strong brows, a big laugh, a small scar through one brow
    "c12_daichi": {"ew": 0.092, "eh": 0.074, "iris": (88, 56, 38), "iris_r": 0.07, "flick": False, "lash": (0.016, 0.008),
                   "brow": (32, 24, 24), "brow_w": 0.034, "brow_arch": 0.05, "mouth_w": 0.06, "mouth_curve": 0.02,
                   "grin": True, "blush": 0.35},  # (his brow scar read as a scratch, the owner, 7 Dec)
    # Akane, the shrine maiden: calm deep-brown eyes with long lashes, neat thin brows, a serene small smile, red dots
    "c13_akane": {"ew": 0.09, "eh": 0.066, "iris": (78, 44, 30), "iris_dark": (44, 24, 18), "iris_r": 0.064, "lashes": 3,
                  "lid": 0.12, "brow": (36, 26, 26), "brow_w": 0.014, "brow_arch": 0.08, "brow_len": 0.16,
                  "mouth_w": 0.03, "mouth_curve": 0.008, "lip": (176, 84, 80), "blush": 0.35, "marks": ("red_dots",)},
    # Shun, the young monk: gentle downcast eyes, thin peaceful brows, a soft closed smile
    "c14_shun": {"ew": 0.086, "eh": 0.06, "iris": (80, 56, 44), "iris_r": 0.058, "lid": 0.3, "iris_at": (0.0, 0.012),
                 "flick": False, "lower": False, "brow": (92, 74, 66), "brow_w": 0.014, "brow_arch": 0.07,
                 "brow_tilt": 0.01, "mouth_w": 0.032, "mouth_curve": 0.01, "blush": 0.3},
    # Chiyo, the elegant lady: narrow elegant eyes with long lashes, thin high arches, a refined smile, red lips
    "c15_chiyo": {"ew": 0.09, "eh": 0.058, "low": 0.7, "iris": (72, 44, 34), "iris_r": 0.056, "lid": 0.2, "lashes": 3,
                  "brow": (34, 26, 26), "brow_w": 0.013, "brow_y": 0.34, "brow_arch": 0.14, "brow_len": 0.17,
                  "mouth_w": 0.028, "mouth_curve": 0.008, "lip": (188, 64, 64), "blush": 0.3},
    # Haru, the pilgrim: kind tired eyes, soft slightly worried brows, a small hopeful smile, dusty sun on the cheeks
    "c16_haru": {"ew": 0.088, "eh": 0.064, "iris": (96, 64, 46), "iris_r": 0.062, "lid": 0.2, "flick": False,
                 "brow": (46, 34, 30), "brow_w": 0.018, "brow_arch": 0.05, "brow_tilt": -0.014,
                 "mouth_w": 0.032, "mouth_curve": 0.009, "blush": 0.3, "marks": ("tired", "dust")},
    # Kotaro, the sumo apprentice: small round happy eyes, thick high brows, a big cheerful smile, very round blush
    "c17_kotaro": {"ew": 0.07, "eh": 0.062, "iris": (70, 46, 36), "iris_r": 0.056, "flick": False, "lash": (0.015, 0.006),
                   "brow": (30, 24, 24), "brow_w": 0.03, "brow_y": 0.33, "brow_arch": 0.06, "brow_len": 0.15,
                   "mouth_w": 0.058, "mouth_curve": 0.024, "grin": True, "blush": 0.9},
    # Nao, the poet: thoughtful grey-brown eyes looking aside, thin soft brows, a faint smile
    "c18_nao": {"ew": 0.088, "eh": 0.066, "iris": (104, 92, 82), "iris_dark": (66, 58, 52), "iris_r": 0.06,
                "iris_at": (0.016, 0.0), "lid": 0.15, "flick": False, "brow": (36, 30, 30), "brow_w": 0.015,
                "brow_arch": 0.06, "mouth_w": 0.028, "mouth_curve": 0.005, "blush": 0.25},
    # Midori-sensei: sharp but kind eyes behind round spectacles, thin slightly raised brows, a tidy smile, soft wrinkles
    "c19_midori": {"ew": 0.078, "eh": 0.056, "low": 0.6, "iris": (86, 62, 48), "iris_r": 0.052, "flick": True,
                   "lower": False, "brow": (196, 190, 184), "brow_w": 0.016, "brow_arch": 0.09, "brow_tilt": -0.008,
                   "wrinkles": True, "mouth_w": 0.03, "mouth_curve": 0.008, "blush": 0.3, "marks": ("glasses",)},
    # Riku, the town clerk: bright eager eyes, neat brows, a friendly smile
    "c20_riku": {"ew": 0.092, "eh": 0.074, "iris": (98, 62, 40), "iris_r": 0.07, "flick": False, "lash": (0.015, 0.008),
                 "brow": (32, 26, 26), "brow_w": 0.02, "brow_arch": 0.07, "mouth_w": 0.044, "mouth_curve": 0.016,
                 "blush": 0.35},
    # Emi, the festival lover: sparkling big eyes with extra shine, arched happy brows, an open smile, a flower blush
    "c21_emi": {"ew": 0.098, "eh": 0.08, "iris": (130, 76, 46), "iris_r": 0.074, "lashes": 2, "brow": (46, 32, 30),
                "brow_w": 0.016, "brow_arch": 0.13, "mouth_w": 0.044, "mouth_curve": 0.018, "grin": True,
                "blush": 0.6, "marks": ("sparkle", "flower_blush")},
    # Goro, the grumpy woodcutter: small eyes under heavy frowning grey brows, a flat mouth; a big surprised smile when happy
    "c22_goro": {"no_mouth": True, "lip": (206, 104, 96), "mouth_w": 0.042, "ew": 0.066, "eh": 0.048, "low": 0.6, "iris": (74, 52, 40), "iris_r": 0.046, "lid": 0.2, "flick": False,
                 "lower": False, "brow": (150, 146, 140), "brow_w": 0.036, "brow_y": 0.37, "brow_arch": 0.02,
                 "brow_tilt": -0.026, "brow_len": 0.2, "wrinkles": True, "mouth_w": 0.036, "mouth_curve": -0.004,
                 "happy_k": 1.45, "blush": 0.2, "marks": ("deep_wrinkles",), "no_brows": True},
    # Little Asa: big determined dark eyes, small slightly furrowed brows, a small brave smile, rosy cheeks
    # (the owner, 7 Dec: "make it look cute": round eyes a little smaller, soft arched brows, a little smile)
    "c23_asa": {"ew": 0.094, "eh": 0.084, "low": 0.95, "iris": (66, 42, 34), "iris_dark": (36, 22, 20), "iris_r": 0.072,
                "lashes": 1, "brow": (52, 36, 32), "brow_w": 0.014, "brow_y": 0.35, "brow_arch": 0.08, "brow_len": 0.12,
                "brow_tilt": 0.0, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.75},
    # Yoshi, the shy noble boy: refined dark eyes looking down, thin worried brows, a small shy smile
    "c24_yoshi": {"ew": 0.088, "eh": 0.066, "iris": (58, 40, 34), "iris_r": 0.06, "lid": 0.22, "iris_at": (0.0, 0.012),
                  "lashes": 1, "brow": (30, 24, 26), "brow_w": 0.014, "brow_arch": 0.06, "brow_tilt": 0.018,
                  "mouth_w": 0.026, "mouth_curve": 0.007, "blush": 0.4},
    # --- the sellers and farm workers (docs/faces.md section 3b, Phase A1) ---
    "s01_okane": {"no_brows": True, "ew": 0.09, "eh": 0.07, "iris": (112, 66, 42), "iris_r": 0.066, "brow": (48, 34, 30), "brow_w": 0.022,
                  "brow_arch": 0.1, "brow_raise": (0.008, 0.008), "mouth_w": 0.052, "mouth_curve": 0.018, "blush": 0.65},
    "s02_momo": {"ew": 0.096, "eh": 0.08, "iris": (128, 80, 56), "iris_r": 0.072, "lashes": 1, "brow": (128, 88, 62),
                 "brow_w": 0.016, "brow_arch": 0.13, "mouth_w": 0.036, "mouth_curve": 0.016, "blush": 0.85},
    "s03_shizu": {"ew": 0.088, "eh": 0.058, "low": 0.7, "iris": (70, 44, 34), "iris_r": 0.058, "lashes": 2, "lid": 0.12,
                  "brow": (40, 28, 26), "brow_w": 0.014, "brow_arch": 0.09, "mouth_w": 0.034, "mouth_curve": 0.008,
                  "lip": (178, 88, 84), "blush": 0.4},
    "s04_jiro": {"ew": 0.08, "eh": 0.056, "low": 0.6, "iris": (92, 62, 46), "iris_r": 0.054, "lid": 0.3, "flick": False,
                 "lower": False, "brow": (150, 146, 140), "brow_w": 0.018, "brow_arch": 0.04, "brow_tilt": 0.02,
                 "mouth_w": 0.034, "mouth_curve": 0.01, "blush": 0.35},
    "s05_ryo": {"ew": 0.088, "eh": 0.068, "iris": (70, 44, 32), "iris_r": 0.064, "flick": False, "brow": (34, 26, 24),
                "brow_w": 0.026, "brow_arch": 0.02, "brow_tilt": -0.012, "mouth_w": 0.044, "mouth_curve": 0.014,
                "mouth_tilt": -0.004, "blush": 0.3},
    "s06_masa": {"ew": 0.092, "eh": 0.074, "iris": (64, 42, 32), "iris_r": 0.068, "flick": False, "brow": (30, 24, 22),
                 "brow_w": 0.03, "brow_arch": 0.04, "mouth_w": 0.056, "mouth_curve": 0.02, "blush": 0.35},
    "s07_benji": {"ew": 0.078, "eh": 0.05, "low": 0.55, "iris": (88, 60, 44), "iris_r": 0.052, "lid": 0.32, "flick": False,
                  "lower": False, "brow": (236, 232, 224), "brow_w": 0.024, "brow_arch": 0.05, "brow_tilt": 0.018,
                  "mouth_w": 0.036, "mouth_curve": 0.014, "blush": 0.45},
    "s08_kiku": {"ew": 0.088, "eh": 0.064, "iris": (66, 42, 36), "iris_r": 0.06, "iris_at": (0.0, 0.01), "lid": 0.18,
                 "lashes": 1, "brow": (36, 26, 26), "brow_w": 0.014, "brow_arch": 0.07, "mouth_w": 0.03,
                 "mouth_curve": 0.008, "blush": 0.45, "marks": ("paint_smudge",)},
    "s09_toshi": {"ew": 0.094, "eh": 0.078, "iris": (84, 54, 38), "iris_r": 0.07, "flick": False, "brow": (36, 28, 26),
                  "brow_w": 0.018, "brow_arch": 0.1, "brow_raise": (0.01, 0.01), "mouth_w": 0.042, "mouth_curve": 0.016,
                  "blush": 0.4},
    "s10_sanzo": {"ew": 0.078, "eh": 0.054, "low": 0.6, "iris": (86, 62, 48), "iris_r": 0.052, "iris_at": (0.012, 0.004),
                  "lid": 0.28, "flick": False, "lower": False, "brow": (176, 170, 162), "brow_w": 0.016,
                  "brow_arch": 0.05, "brow_raise": (0.0, 0.014), "mouth_w": 0.032, "mouth_curve": 0.008, "blush": 0.35},
    "s11_natsu": {"ew": 0.098, "eh": 0.08, "iris": (124, 78, 46), "iris_r": 0.072, "lashes": 1, "brow": (110, 70, 46),
                  "brow_w": 0.016, "brow_arch": 0.13, "mouth_w": 0.05, "mouth_curve": 0.02, "blush": 0.75,
                  "marks": ("freckles", "sparkle")},
    "s12_ishida": {"no_brows": True, "ew": 0.08, "eh": 0.05, "low": 0.7, "iris": (60, 42, 36), "iris_r": 0.05, "lid": 0.15, "flick": False,
                   "lower": False, "brow": (36, 28, 26), "brow_w": 0.016, "brow_arch": 0.0, "mouth_w": 0.03,
                   "mouth_curve": 0.0, "blush": 0.25},
    "f01_hiro": {"no_brows": True, "ew": 0.09, "eh": 0.072, "iris": (78, 50, 36), "iris_r": 0.066, "flick": False, "brow": (32, 26, 24),
                 "brow_w": 0.024, "brow_arch": 0.06, "brow_raise": (0.008, 0.008), "mouth_w": 0.048, "mouth_curve": 0.018,
                 "blush": 0.35},
    "f02_ume": {"no_brows": True, "ew": 0.088, "eh": 0.064, "iris": (92, 60, 42), "iris_r": 0.062, "brow": (44, 32, 28), "brow_w": 0.016,
                "brow_arch": 0.05, "mouth_w": 0.038, "mouth_curve": 0.012, "blush": 0.45},
    "f03_kazu": {"no_mouth": True, "lip": (200, 100, 92), "mouth_w": 0.04, "ew": 0.08, "eh": 0.054, "low": 0.55, "iris": (90, 64, 48), "iris_r": 0.054, "lid": 0.2, "flick": False,
                 "lower": False, "mouth_w": 0.034, "mouth_curve": 0.012, "blush": 0.35, "no_brows": True},
    "f04_nana": {"ew": 0.096, "eh": 0.08, "iris": (118, 74, 44), "iris_r": 0.072, "lashes": 1, "brow": (104, 66, 44),
                 "brow_w": 0.016, "brow_arch": 0.12, "mouth_w": 0.04, "mouth_curve": 0.018, "blush": 0.6,
                 "marks": ("freckles",)},
    "f05_tama": {"no_brows": True, "ew": 0.09, "eh": 0.072, "iris": (100, 64, 44), "iris_r": 0.066, "brow": (46, 34, 30), "brow_w": 0.018,
                 "brow_arch": 0.1, "brow_raise": (0.006, 0.006), "mouth_w": 0.05, "mouth_curve": 0.02, "blush": 0.8},
    "f06_iwao": {"no_mouth": True, "no_brows": True, "lip": (226, 140, 128), "mouth_w": 0.042, "ew": 0.074, "eh": 0.052, "low": 0.7, "iris": (60, 40, 32), "iris_r": 0.05, "lid": 0.1, "flick": False,
                 "lower": False, "brow": (28, 22, 20), "brow_w": 0.032, "brow_y": 0.37, "brow_arch": 0.02,
                 "mouth_w": 0.034, "mouth_curve": 0.01, "blush": 0.25},
    # --- the special characters (docs/faces.md section 3c, Phase A2) ---
    "x01_kuroda": {"no_brows": True, "ew": 0.08, "eh": 0.054, "low": 0.6, "iris": (82, 58, 44), "iris_r": 0.052, "lid": 0.2, "flick": False,
                   "lower": False, "brow": (150, 146, 140), "brow_w": 0.024, "brow_arch": 0.03, "brow_tilt": -0.008,
                   "brow_raise": (0.006, 0.006), "mouth_w": 0.03, "mouth_curve": 0.006, "happy_k": 1.2, "blush": 0.4},
    "x02_funaki": {"no_brows": True, "ew": 0.086, "eh": 0.066, "low": 0.7, "iris": (88, 60, 44), "iris_r": 0.062, "flick": False,
                   "lower": False, "brow": (160, 156, 150), "brow_w": 0.03, "brow_arch": 0.06, "brow_raise": (0.008, 0.008),
                   "mouth_w": 0.042, "mouth_curve": 0.018, "happy_k": 1.2, "blush": 0.6},
    "x03_kinzo": {"ew": 0.084, "eh": 0.056, "low": 0.7, "iris": (128, 90, 44), "iris_dark": (82, 56, 28), "iris_r": 0.056,
                  "lid": 0.18, "brow": (34, 26, 24), "brow_w": 0.018, "brow_arch": 0.06, "brow_raise": (0.0, 0.016),
                  "mouth_w": 0.036, "mouth_curve": 0.01, "mouth_tilt": -0.005, "blush": 0.3},
    "x04_matsuri": {"ew": 0.094, "eh": 0.076, "iris": (96, 60, 38), "iris_r": 0.07, "flick": False, "brow": (34, 26, 24),
                    "brow_w": 0.028, "brow_arch": 0.08, "brow_raise": (0.012, 0.012), "mouth_w": 0.054,
                    "mouth_curve": 0.022, "happy_k": 1.35, "blush": 0.7},
    "x05_hayato": {"ew": 0.09, "eh": 0.07, "iris": (90, 60, 42), "iris_r": 0.066, "flick": False, "brow": (40, 30, 28),
                   "brow_w": 0.018, "brow_arch": 0.06, "brow_tilt": 0.012, "brow_raise": (0.008, 0.008),
                   "mouth_w": 0.04, "mouth_curve": 0.014, "blush": 0.45, "marks": ("plaster",)},
    # the Lantern Ferryman: never a face, only a glow in the hood
    "x06_ferryman": {"glow_only": True},
    # --- the night customers, spirits (docs/faces.md section 3c, Phase A2) ---
    # the animal spirits in human form: the face on the face, the ears and tails modelled; golden fox eyes, green cat
    # eyes, a little cat mouth for the cats, the foxes and the rabbit
    "y01_kitsune_lady": {"ew": 0.09, "eh": 0.062, "low": 0.7, "iris": (204, 146, 58), "iris_dark": (140, 88, 32),
                         "iris_r": 0.06, "lid": 0.16, "lashes": 3, "brow": (190, 178, 170), "brow_w": 0.013,
                         "brow_y": 0.35, "brow_arch": 0.12, "brow_len": 0.16, "mouth_w": 0.03, "mouth_curve": 0.008,
                         "lip": (186, 72, 68), "blush": 0.35, "marks": ("red_dots",)},
    "y02_kitsune_kit": {"ew": 0.096, "eh": 0.082, "low": 0.95, "iris": (212, 146, 54), "iris_dark": (146, 88, 30),
                        "iris_r": 0.074, "flick": False, "lash": (0.015, 0.008), "brow": (186, 100, 50), "brow_w": 0.016,
                        "brow_arch": 0.1, "brow_len": 0.14, "mouth_w": 0.026, "mouth_curve": 0.008, "blush": 0.7,
                        "cat_mouth": True},
    "y03_tanuki": {"ew": 0.088, "eh": 0.074, "low": 0.9, "iris": (112, 72, 42), "iris_r": 0.068, "flick": False,
                   "lash": (0.015, 0.008), "brow": (84, 58, 40), "brow_w": 0.026, "brow_arch": 0.08,
                   "brow_raise": (0.006, 0.006), "mouth_w": 0.054, "mouth_curve": 0.022, "happy_k": 1.25, "blush": 0.75,
                   "marks": ("tired",)},
    "y04_bakeneko": {"ew": 0.094, "eh": 0.072, "low": 0.75, "iris": (118, 168, 72), "iris_dark": (62, 104, 40),
                     "iris_r": 0.068, "lashes": 2, "brow": (36, 30, 32), "brow_w": 0.015, "brow_arch": 0.12,
                     "mouth_w": 0.03, "mouth_curve": 0.01, "blush": 0.55, "cat_mouth": True},
    "y05_nekomata": {"ew": 0.09, "eh": 0.068, "low": 0.6, "iris": (164, 156, 62), "iris_dark": (104, 98, 36),
                     "iris_r": 0.062, "lid": 0.12, "lashes": 1, "lower": False, "brow": (160, 156, 152), "brow_w": 0.016,
                     "brow_arch": 0.06, "brow_tilt": 0.01, "mouth_w": 0.026, "mouth_curve": 0.006, "blush": 0.35,
                     "cat_mouth": True},
    "y06_tsuru": {"ew": 0.088, "eh": 0.06, "low": 0.7, "iris": (58, 42, 40), "iris_dark": (34, 24, 24), "iris_r": 0.058,
                  "lid": 0.22, "iris_at": (0.0, 0.008), "lashes": 2, "brow": (36, 28, 28), "brow_w": 0.013,
                  "brow_arch": 0.08, "brow_tilt": 0.008, "mouth_w": 0.028, "mouth_curve": 0.007, "lip": (184, 78, 76),
                  "blush": 0.35},
    "y07_tengu": {"ew": 0.088, "eh": 0.064, "iris": (132, 88, 38), "iris_dark": (84, 54, 24), "iris_r": 0.062, "lid": 0.12,
                  "brow": (30, 26, 28), "brow_w": 0.024, "brow_arch": 0.03, "brow_tilt": -0.014, "mouth_w": 0.04,
                  "mouth_curve": 0.014, "mouth_tilt": -0.006, "blush": 0.35},
    "y08_moon_rabbit": {"ew": 0.098, "eh": 0.086, "low": 0.95, "iris": (182, 92, 104), "iris_dark": (118, 52, 66),
                        "iris_r": 0.076, "lashes": 1, "brow": (204, 190, 188), "brow_w": 0.014, "brow_y": 0.34,
                        "brow_arch": 0.08, "brow_len": 0.13, "mouth_w": 0.024, "mouth_curve": 0.006, "blush": 0.8,
                        "cat_mouth": True},
    "y09_kamaitachi": {"ew": 0.09, "eh": 0.074, "iris": (152, 100, 48), "iris_dark": (96, 60, 28), "iris_r": 0.068,
                       "flick": False, "lash": (0.015, 0.008), "brow": (90, 60, 40), "brow_w": 0.02, "brow_arch": 0.07,
                       "brow_raise": (0.0, 0.012), "mouth_w": 0.044, "mouth_curve": 0.016, "mouth_tilt": -0.004,
                       "blush": 0.5, "marks": ("plaster",)},
    "y10_mujina": {"ew": 0.08, "eh": 0.054, "low": 0.6, "iris": (92, 68, 50), "iris_r": 0.052, "lid": 0.45,
                   "flick": False, "lower": False, "brow": (156, 152, 146), "brow_w": 0.02, "brow_arch": 0.04,
                   "brow_tilt": 0.022, "mouth_w": 0.03, "mouth_curve": 0.008, "blush": 0.4, "marks": ("tired",)},
    "y11_kame": {"no_mouth": True, "no_brows": True, "ew": 0.086, "eh": 0.064, "low": 0.6, "iris": (98, 98, 66), "iris_dark": (60, 62, 40), "iris_r": 0.06,
                 "lid": 0.16, "flick": False, "lower": False, "brow": (214, 208, 200), "brow_w": 0.02, "brow_arch": 0.04,
                 "brow_tilt": 0.02, "mouth_w": 0.03, "mouth_curve": 0.01, "blush": 0.4},
    "y12_komainu": {"ew": 0.092, "eh": 0.074, "iris": (196, 146, 56), "iris_dark": (130, 90, 30), "iris_r": 0.068,
                    "flick": False, "lash": (0.016, 0.008), "brow": (40, 104, 104), "brow_w": 0.028, "brow_arch": 0.04,
                    "brow_tilt": -0.012, "mouth_w": 0.042, "mouth_curve": 0.012, "blush": 0.35},
    "y13_kappa": {"ew": 0.096, "eh": 0.082, "low": 0.95, "iris": (120, 84, 40), "iris_dark": (74, 50, 24), "iris_r": 0.072,
                  "flick": False, "lash": (0.015, 0.008), "brow": (58, 92, 56), "brow_w": 0.016, "brow_arch": 0.1,
                  "brow_len": 0.14, "mouth_w": 0.04, "mouth_curve": 0.016, "blush": 0.6},
    "y14_zashiki": {"ew": 0.1, "eh": 0.088, "low": 0.95, "iris": (60, 38, 34), "iris_dark": (34, 22, 20), "iris_r": 0.08,
                    "lashes": 1, "lid": 0.08, "mouth_w": 0.024, "mouth_curve": 0.006, "blush": 0.75, "no_brows": True},
    "y15_yuki": {"ew": 0.09, "eh": 0.062, "low": 0.7, "iris": (126, 174, 212), "iris_dark": (66, 106, 152),
                 "iris_r": 0.06, "lid": 0.16, "lashes": 3, "brow": (172, 188, 210), "brow_w": 0.013, "brow_arch": 0.09,
                 "brow_len": 0.16, "mouth_w": 0.028, "mouth_curve": 0.007, "lip": (176, 116, 140), "blush": 0.3},
    # the object spirits (tsukumogami): no painted brows; special layouts
    "y16_chochin": {"ew": 0.086, "eh": 0.08, "low": 0.95, "iris": (70, 44, 32), "iris_dark": (40, 24, 20), "iris_r": 0.064,
                    "flick": False, "lower": False, "lash": (0.016, 0.006), "big_mouth": 0.15, "mouth_curve": 0.03,
                    "lip": (96, 30, 32), "blush": 0.5, "no_brows": True},
    "y17_karakasa": {"eyes": 1, "ew": 0.12, "eh": 0.106, "low": 0.95, "iris": (82, 52, 36), "iris_dark": (48, 28, 22),
                     "iris_r": 0.088, "flick": False, "lower": False, "lash": (0.018, 0.006), "mouth_w": 0.04,
                     "mouth_curve": 0.016, "tongue": True, "blush": 0.55, "no_brows": True},
    "y18_ittan": {"eyes": "dots", "dot_r": 0.026, "iris_dark": (60, 46, 46), "mouth_w": 0.02, "mouth_curve": 0.006,
                  "blush": 0.4, "no_brows": True},
    "y19_hitotsume": {"no_eyes": True, "eyes": 1, "ew": 0.138, "eh": 0.12, "low": 0.95, "iris": (150, 98, 46), "iris_dark": (96, 60, 28),
                      "iris_r": 0.1, "flick": False, "lower": False, "lash": (0.018, 0.006), "mouth_w": 0.04,
                      "mouth_curve": 0.014, "mouth_tilt": -0.006, "blush": 0.6, "no_brows": True},
    "y20_kodama": {"eyes": "dots", "dot_r": 0.036, "iris_dark": (54, 62, 50), "mouth_w": 0.016, "mouth_curve": 0.004,
                   "lip": (120, 110, 96), "blush": 0.5, "no_brows": True},
    # the sea spirit, the oni and the elder of the yokai
    "y21_amabie": {"ew": 0.094, "eh": 0.078, "low": 0.9, "iris": (72, 152, 150), "iris_dark": (40, 96, 104),
                   "iris_r": 0.07, "lashes": 2, "brow": (96, 140, 108), "brow_w": 0.014, "brow_arch": 0.1,
                   "blush": 0.55, "no_mouth": True},
    "y22_ao_oni": {"ew": 0.084, "eh": 0.064, "low": 0.8, "iris": (150, 108, 52), "iris_dark": (96, 66, 30), "iris_r": 0.06,
                   "lid": 0.2, "iris_at": (0.0, 0.01), "flick": False, "brow": (44, 42, 60), "brow_w": 0.022,
                   "brow_arch": 0.05, "brow_tilt": 0.016, "mouth_w": 0.032, "mouth_curve": 0.008, "lip": (84, 86, 136),
                   "blush": 0.65},
    "y23_aka_oni": {"ew": 0.098, "eh": 0.084, "low": 0.95, "iris": (196, 136, 52), "iris_dark": (130, 84, 28),
                    "iris_r": 0.074, "flick": False, "lash": (0.015, 0.008), "brow": (36, 28, 28), "brow_w": 0.018,
                    "brow_arch": 0.1, "brow_len": 0.13, "brow_raise": (0.008, 0.008), "mouth_w": 0.046,
                    "mouth_curve": 0.02, "lip": (130, 40, 40), "happy_k": 1.2, "blush": 0.6},
    "y24_nurarihyon": {"ew": 0.08, "eh": 0.052, "low": 0.6, "iris": (86, 74, 66), "iris_dark": (54, 46, 40),
                       "iris_r": 0.05, "lid": 0.3, "flick": False, "lower": False, "brow": (196, 190, 182),
                       "brow_w": 0.016, "brow_arch": 0.05, "brow_tilt": 0.01, "mouth_w": 0.028, "mouth_curve": 0.008,
                       "blush": 0.35},
    # --- the helpers and animals with a painted card (docs/faces.md 3d, Phase A3): simple cute dot or bean eyes, a
    # tiny mouth, still blinking; the others keep the face painted on the model
    "h01_broom": {"eyes": "dots", "dot_r": 0.034, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.6, "no_brows": True},
    "h03_basket": {"eyes": "dots", "dot_r": 0.036, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.65, "no_brows": True},
    "h04_geta": {"eyes": "dots", "dot_r": 0.034, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.6, "no_brows": True},
    "h05_lantern": {"eyes": "dots", "dot_r": 0.034, "mouth_w": 0.028, "mouth_curve": 0.012, "blush": 0.5, "no_brows": True},
    "h06_ricebale": {"eyes": "dots", "dot_r": 0.036, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.6, "no_brows": True},
    "h08_ricetub": {"eyes": "dots", "dot_r": 0.034, "mouth_w": 0.03, "mouth_curve": 0.014, "blush": 0.6, "no_brows": True},
    "a02_cow": {"ew": 0.085, "eh": 0.068, "iris": (70, 48, 40), "iris_r": 0.064, "flick": False, "no_brows": True,
                "mouth_w": 0.034, "mouth_curve": 0.014, "blush": 0.6, "cat_mouth": False},
    # the market events' people (D1109, docs/cast.md section 10); the spirits keep the faces painted on their models
    # Captain Gonzaemon, the samurai guard: calm steady eyes under his own thick brows; his own beard and mouth
    "e01_guard_a": {"no_mouth": True, "no_brows": True, "ew": 0.074, "eh": 0.054, "low": 0.6, "iris": (70, 46, 34),
                    "iris_r": 0.05, "lid": 0.18, "flick": False, "lower": False, "blush": 0.15},
    # Kaze, the young ninja guard: eyes only, keen and bright (the owner, 18 Dec: "e02_guard_b just need eyes only")
    "e02_guard_b": {"no_mouth": True, "no_brows": True, "no_nose": True, "blush": 0.0, "ew": 0.088, "eh": 0.07,
                    "iris": (64, 44, 36), "iris_dark": (34, 24, 20), "iris_r": 0.064, "lid": 0.08, "flick": True},
    # Nezumi, the pickpocket: quick mischievous eyes glancing aside; his cloth mask covers his mouth
    "e03_pickpocket": {"no_mouth": True, "ew": 0.09, "eh": 0.07, "iris": (92, 60, 40), "iris_r": 0.066,
                       "iris_at": (0.012, 0.0), "brow": (40, 30, 28), "brow_w": 0.02, "brow_raise": (0.0, 0.02),
                       "blush": 0.2},
    # Koneko, the cat burglar: big amber cat-like eyes with lashes, a small cat mouth, rosy cheeks
    "e04_cat_burglar": {"ew": 0.096, "eh": 0.078, "iris": (176, 120, 40), "iris_dark": (110, 70, 24), "iris_r": 0.07,
                        "lashes": 2, "brow": (48, 34, 40), "brow_w": 0.016, "brow_arch": 0.1, "cat_mouth": True,
                        "blush": 0.5},
    # Kitsune-kamen, the master thief: narrow sly eyes, a raised brow, a little smirk
    "e05_master_thief": {"ew": 0.084, "eh": 0.054, "iris": (120, 60, 40), "iris_r": 0.056, "lid": 0.32, "flick": True,
                         "brow": (34, 26, 28), "brow_w": 0.02, "brow_tilt": 0.01, "brow_raise": (0.0, 0.026),
                         "mouth_w": 0.04, "mouth_curve": 0.012, "mouth_tilt": -0.008, "blush": 0.15},
}


# Cuter (the owner, 7 Dec: "you can do much better, make it look cuter"): a bigger shine in the eyes (their size as
# each character's own, the owner: bigger was too big), finer and higher brows, a smaller
# mouth closer under the eyes, a fuller blush. Applied over each character's own numbers, so they stay themselves.
CUTE = {"brow_w": 0.8, "mouth_w": 0.85}  # (eye size as before: the owner, 7 Dec, "the eyes are too big now")
CUTE_BROW_UP = 0.015
CUTE_MOUTH_UP = 0.03  # of the face card's height
CUTE_BLUSH_MIN = 0.5


def cute(st):
    st = dict(st)
    for key, k in CUTE.items():
        st[key] = st[key] * k
    # a floor for the narrowest elder eyes, so every face reads as having eyes from the game camera (the owner,
    # 7 Dec: "Goro, Kazu have no eyes"); every other face keeps its own (approved) size
    st["eh"] = max(st["eh"], 0.058)
    st["iris_r"] = max(st["iris_r"], 0.054)
    st["lid"] = min(st["lid"], 0.22)
    st["brow_y"] -= CUTE_BROW_UP
    st["blush"] = st["blush"] if st.get("no_nose") else max(st["blush"], CUTE_BLUSH_MIN)  # (D1109: an eyes-only face keeps no blush)
    return st


# D194, the owner (10 Dec): "the face will be this new Hana style too" (art_source/characters/_reference/hana_new.glb,
# her face painted by Tripo): big rounded almond eyes set wide apart and fairly low, a thick dark upper lash line
# that thickens to the outer corner and ends in three small spiky lashes, a thin full lower line, white showing on
# both sides of a tall brown iris (darker at the top, a soft pupil, one small sparkle); thin short brows arched a
# little, high; a tiny soft nose; a small thin smile well below the eyes. Every face with the usual pair of eyes gets
# it; each keeps its own colours, lids, marks and (softened) eye size, so they stay themselves.
HANA = {"ex": 0.235, "ew": 0.114, "eh": 0.117, "iris_rx": 0.076, "iris_ry": 0.108, "lash_w": (0.016, 0.03),
        "lower_w": 0.007, "brow_w": 0.017, "brow_len": 0.19, "brow_arch": 0.05, "brow_y": 0.31, "mouth_w": 0.058,
        "mouth_curve": 0.007, "mouth_y": 0.75, "blush": 0.38, "white": (238, 240, 244), "lip": (186, 108, 90), "line": (44, 30, 30),
        "under": (98, 66, 60)}
HANA_MOUTH_DROP = HANA["mouth_y"] - 0.5  # (cast_character.py MOUTH_DROP: the card is sized so the mouth stays on the face)


def hana_style(st):
    """The Hana look over a character's own face (see HANA)."""
    if not st.get("hana_style") or st["eyes"] != 2 or st["glow_only"] or st["no_eyes"] or st.get("old_style"):
        return st  # (D195: only faces that ask for it; the owner kept the older faces for the rest)
    st = dict(st)
    own = (st["ew"] / FACE_BASE["ew"]) ** 0.5, (st["eh"] / FACE_BASE["eh"]) ** 0.4  # (softened: still their own)
    st["hana"] = True
    st["ex"] = HANA["ex"]
    st["ew"], st["eh"] = HANA["ew"] * own[0], HANA["eh"] * own[1]
    st["iris_rx"], st["iris_ry"] = HANA["iris_rx"] * own[0], HANA["iris_ry"] * own[1]
    for key in ("brow_w", "brow_len", "brow_arch", "mouth_curve"):
        st[key] = HANA[key]
    st["brow_y"] = HANA["brow_y"] - st["brow_raise"][0] * 0.0
    st["mouth_w"] = HANA["mouth_w"] * (1.25 if st["grin"] else 1.0)
    st["blush"] = max(HANA["blush"], st["blush"] * 0.6)
    st["lip"] = HANA["lip"]
    return st


def face_layer(layer, look, size=256):
    """One layer of a cast face (the owner's reference style, see FACE_LAYERS; `look` from CAST_FACES)."""
    st = dict(FACE_BASE, **look)
    st = cute(st)
    st = hana_style(st)
    if st["no_eyes"] and layer in ("eye_white", "iris", "eye_lid", "eyes_closed", "eyes_happy", "eyes_sleepy"):
        return Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = Canvas(size)
    s = c.w
    ex, ey, ew, eh = st.get("ex", 0.19), 0.5, st["ew"], st["eh"]  # eye centre offset, centre height, half width, half height
    top = 1.0 - 1.6 * st["lid"]  # how high the top of the eye still reaches (1 = fully open)
    eyes = st["eyes"]
    if eyes == 1:  # one big eye sits a little higher, so the mouth has room under it
        ey = 0.47
    # a nose shadow only on a face with the usual pair of eyes (no nose on a lantern, an umbrella, a cloth, a kodama)
    nosed = eyes == 2 and not st["big_mouth"] and not st["no_nose"]

    def oval(box, colour):
        c.put(c.mask(lambda d: d.ellipse([v * s for v in box], fill=255)), colour)

    def finish(fill):  # the layer at 1x; under transparent pixels the layer's own colour (no dark fringe)
        rgb = np.where(c.a[..., None] > 0.01, c.rgb, np.array(fill) / 255.0)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(c.a, 0, 1) * 255]).astype(np.uint8))
        return img.resize((size, size), Image.LANCZOS)

    def glow_blob(box, alpha, blur):  # a soft light patch in the glow colour
        m = c.blur(c.mask(lambda d: d.ellipse([v * s for v in box], fill=255)), blur)
        c.rgb = np.where(m[..., None] > 0.002, np.array(st["glow"]) / 255.0, c.rgb)
        c.a = np.maximum(c.a, m * alpha)

    if st["glow_only"]:  # the Lantern Ferryman: no face, a warm glow deep in the hood and two faint eye lights
        if layer == "nose":  # always shown: the glow itself
            glow_blob([0.24, 0.3, 0.76, 0.78], 0.2, 26)
            glow_blob([0.34, 0.4, 0.66, 0.64], 0.14, 14)
        for side in (-1, 1):
            cx = 0.5 + side * ex * 0.8
            if layer == "eye_white":  # the eye light's soft halo (the iris slides inside it)
                glow_blob([cx - 0.07, ey - 0.05, cx + 0.07, ey + 0.05], 0.5, 6)
            elif layer == "iris":  # a brighter core
                glow_blob([cx - 0.03, ey - 0.024, cx + 0.03, ey + 0.024], 0.9, 3)
            elif layer == "eyes_closed":  # blinking: the same lights, dimmed
                glow_blob([cx - 0.06, ey - 0.03, cx + 0.06, ey + 0.03], 0.22, 5)
            elif layer == "eyes_sleepy":
                glow_blob([cx - 0.06, ey - 0.018, cx + 0.06, ey + 0.026], 0.3, 4)
            elif layer == "eyes_happy":  # a little lifted, like a smile in the dark
                glow_blob([cx - 0.065, ey - 0.04, cx + 0.065, ey + 0.012], 0.55, 4)
        return finish(st["glow"])

    def arc(box, a0, a1, width, colour):
        c.put(c.mask(lambda d: d.arc([v * s for v in box], a0, a1, fill=255, width=max(2, int(s * width)))), colour)

    def line(pts, width, colour):
        c.put(c.mask(lambda d: d.line([(x * s, y * s) for x, y in pts], fill=255, width=max(2, int(s * width)), joint="curve")), colour)

    def stroke(pts, widths, colour):  # a smooth line of round-capped pieces (widths per piece)
        for i in range(len(pts) - 1):
            line([pts[i], pts[i + 1]], widths[i], colour)
            if i < len(pts) - 2:
                r = widths[i] / 2
                x, y = pts[i + 1]
                oval([x - r, y - r, x + r, y + r], colour)

    for side in (-1, 1):  # side -1: the left of the picture
        cheek = 0.5 + side * ex  # where the blush sits, whatever the eyes
        cx = 0.5 if eyes == 1 else cheek  # one eye: both halves of the loop draw the same centred eye
        out = side  # the outer corner's direction (one eye: its left and right corners)
        if eyes == "dots" and layer in ("eye_white", "iris", "eye_lid", "eyes_closed", "eyes_happy", "eyes_sleepy"):
            r = st["dot_r"]
            if layer == "eye_white":  # the dot (the iris layer slides its shine about inside it)
                oval([cx - r, ey - r * 1.1, cx + r, ey + r * 1.1], st["iris_dark"])
            elif layer == "iris":
                oval([cx - r, ey - r * 1.1, cx + r, ey + r * 1.1], st["iris_dark"])
                oval([cx - r * 0.62, ey - r * 0.74, cx - r * 0.02, ey - r * 0.14], SHINE)
            elif layer == "eyes_closed":  # a short soft curve, like a closed eye seen from the front
                arc([cx - r * 1.3, ey - r * 0.9, cx + r * 1.3, ey + r * 1.0], 20, 160, 0.02, LASH)
            elif layer == "eyes_happy":
                arc([cx - r * 1.3, ey - r * 0.5, cx + r * 1.3, ey + r * 1.5], 205, 335, 0.022, LASH)
            elif layer == "eyes_sleepy":
                line([(cx - r * 1.2, ey + r * 0.3), (cx + r * 1.2, ey + r * 0.3)], 0.02, LASH)
            continue  # (no lash line over dot eyes)
        if st.get("hana") and layer in ("eye_white", "iris", "eye_lid"):
            hana_eye(c, layer, st, cx, ey, ew, eh, out, top, oval, stroke, line)
            continue
        if layer == "eye_white":  # an almond: rounder at the top, flatter at the bottom ("low")
            pts = []
            for i in range(41):
                t = math.pi * 2 * i / 40
                x, y = math.cos(t), math.sin(t)
                y = y * (st["low"] if y > 0 else 1.0)
                y = max(y, -top)  # a lowered upper lid flattens the top
                pts.append(((cx + x * ew) * s, (ey + y * eh) * s))
            c.put(c.mask(lambda d: d.polygon(pts, fill=255)), WHITE)
        elif layer == "iris":
            r = st["iris_r"]
            icx, icy = cx + (0 if eyes == 1 else out * 0.004) + st["iris_at"][0], ey + 0.004 + st["iris_at"][1]
            light = tuple(min(255, int(v * 1.25 + 12)) for v in st["iris"])
            oval([icx - r, icy - r * 1.08, icx + r, icy + r * 1.08], st["iris_dark"])
            oval([icx - r * 0.86, icy - r * 0.9, icx + r * 0.86, icy + r * 0.98], st["iris"])
            oval([icx - r * 0.6, icy + r * 0.2, icx + r * 0.6, icy + r * 0.85], light)  # lighter low in the iris
            oval([icx - r * 0.42, icy - r * 0.46, icx + r * 0.42, icy + r * 0.46], PUPIL)
            oval([icx - r * 0.8, icy - r * 0.86, icx - r * 0.06, icy - r * 0.12], SHINE)
            oval([icx + r * 0.2, icy + r * 0.32, icx + r * 0.56, icy + r * 0.68], SHINE)
            if "sparkle" in st["marks"]:  # a little four-point star in each eye
                sx, sy, k = icx + r * 0.45, icy - r * 0.5, r * 0.42
                c.put(c.mask(lambda d: d.polygon([((sx + dx) * s, (sy + dy) * s) for dx, dy in
                      ((0, -k), (k * 0.22, -k * 0.22), (k, 0), (k * 0.22, k * 0.22), (0, k), (-k * 0.22, k * 0.22),
                       (-k, 0), (-k * 0.22, -k * 0.22))], fill=255)), SHINE)
        elif layer == "eye_lid":  # the upper lash line along the top of the eye, the flick, extra lashes, the lower lid
            pts = [(cx + out * math.cos(t) * ew * 1.04, ey - min(math.sin(t), top) * eh * 1.08)
                   for t in (math.pi * (0.92 - 0.8 * i / 21.0) for i in range(22))]
            if st["flick"]:
                pts.append((cx + out * ew * 1.18, ey - eh * 0.42))
            n = len(pts) - 1
            w0, w1 = st["lash"]
            widths = [w0 + w1 * math.sin(math.pi * 0.5 * i / n) for i in range(n)]
            if st["flick"]:
                widths[-1] = 0.012
            stroke(pts, widths, LASH)
            for k in range(st["lashes"]):  # short lashes off the outer corner
                bx, by = pts[-3 - 3 * k]
                line([(bx, by), (bx + out * 0.03, by - 0.022 - 0.006 * k)], 0.01, LASH)
            if st["lower"]:
                low = [(cx + out * math.cos(t) * ew * 0.85, ey + math.sin(t) * eh * 0.9 * st["low"]) for t in np.linspace(0.35, 1.25, 8)]
                stroke(low, [0.008] * 7, (176, 112, 98))
            if st["wrinkles"] and False:  # (off, the owner, 7 Dec: the laugh lines read as scratches on the cheeks)
                for k in (0, 1):
                    y0 = ey + eh * (0.2 + 0.6 * k)
                    line([(cx + out * ew * 1.25, y0), (cx + out * ew * 1.5, y0 + 0.012 + 0.012 * k)], 0.009, (186, 124, 104))
        elif layer == "eyes_closed":
            arc([cx - ew * 1.05, ey - eh * 0.7, cx + ew * 1.05, ey + eh * 0.9], 15, 165, 0.028, LASH)
        elif layer == "eyes_sleepy":
            line([(cx - out * ew * 1.05, ey + eh * 0.25), (cx, ey + eh * 0.05), (cx + out * ew * 1.15, ey + eh * 0.2)], 0.028, LASH)
        elif layer == "eyes_happy":
            arc([cx - ew * 1.05, ey - eh * 0.4, cx + ew * 1.05, ey + eh * 1.5], 200, 340, 0.03, LASH)
        elif layer == "brows" and not st["no_brows"]:  # an arch from the inner end to the outer one, a little thicker at the inner end
            ln, ar, tl, y0 = st["brow_len"], st["brow_arch"], st["brow_tilt"], st["brow_y"]
            y0 -= st["brow_raise"][0 if side < 0 else 1]
            pts = [(cx + out * (-ln * 0.47 + ln * t), y0 - ar * t * (1 - t) + tl * t) for t in np.linspace(0, 1, 17)]
            if eyes == 1:  # one eye: one soft brow arched over its middle, drawn once
                if side < 0:
                    continue
                y0 = ey - eh - 0.075 - sum(st["brow_raise"]) / 2
                pts = [(0.5 - ln * 0.6 + ln * 1.2 * t, y0 - 2 * ar * t * (1 - t)) for t in np.linspace(0, 1, 17)]
            stroke(pts, [st["brow_w"] * (1.0 - 0.36 * i / 16) for i in range(16)], st["brow"])
            if "brow_scar" in st["marks"] and side < 0:  # a small pale nick through the brow
                mx = cx + out * (-ln * 0.47 + ln * 0.6)
                line([(mx - 0.008, y0 - 0.04), (mx + 0.012, y0 + 0.03)], 0.012, (232, 186, 164))
        elif layer == "blush":
            bw = 0.105
            m = c.mask(lambda d: d.ellipse([(cheek - bw + side * 0.035) * s, 0.585 * s, (cheek + bw + side * 0.035) * s, (0.585 + bw * 0.5) * s], fill=255))
            soft_m = c.blur(m, 8)
            c.rgb = np.where(soft_m[..., None] > 0.002, np.array((240, 150, 140)) / 255.0, c.rgb)
            c.a = np.maximum(c.a, soft_m * st["blush"])
    mw, mc, lip = st["mouth_w"], st["mouth_curve"], st["lip"]

    def soft(m, colour, alpha):
        c.rgb = np.where(m[..., None] > 0.002, np.array(colour) / 255.0, c.rgb)
        c.a = np.maximum(c.a, m * alpha)

    def open_mouth(k, teeth):
        w = mw * k
        c.put(c.mask(lambda d: d.chord([(0.5 - w * 1.1) * s, 0.665 * s, (0.5 + w * 1.1) * s, (0.69 + w) * s], 0, 180, fill=255)), (150, 70, 66))
        if teeth:  # a band of teeth under the top lip (a gap for Kenta)
            c.put(c.mask(lambda d: d.chord([(0.5 - w * 1.0) * s, 0.664 * s, (0.5 + w * 1.0) * s, (0.69 + w * 0.5) * s], 0, 180, fill=255)), WHITE)
            c.put(c.mask(lambda d: d.rectangle([(0.5 - w * 1.1) * s, 0.64 * s, (0.5 + w * 1.1) * s, 0.678 * s], fill=255)), (150, 70, 66))
            if st["tooth_gap"]:
                c.put(c.mask(lambda d: d.rectangle([(0.5 + w * 0.18) * s, 0.676 * s, (0.5 + w * 0.32) * s, 0.69 * s], fill=255)), (150, 70, 66))
        c.put(c.mask(lambda d: d.chord([(0.5 - w * 0.65) * s, (0.69 + w * 0.3) * s, (0.5 + w * 0.65) * s, (0.688 + w) * s], 0, 180, fill=255)), (220, 120, 110))

    def closed(k, curve, tilt):
        """A small anime smile (the owner, 7 Dec: "the mouth look weird, make it cute and anime"): one soft
        symmetric curve, fuller in the middle and tapering to fine ends that turn up a little; no tick at one end."""
        w = mw * k
        if st["cat_mouth"]:  # two little curves meeting in the middle, the ends turned up a touch
            n = 17
            ts = np.linspace(-1, 1, n)
            dip = 0.008 + curve * 0.6
            pts = [(0.5 + w * 1.1 * t, 0.682 + dip * math.sin(math.pi * abs(t)) - 0.004 * t ** 4 + tilt * t) for t in ts]
            stroke(pts, [0.0075] * (n - 1), lip)
            return
        n = 13
        ts = np.linspace(-1, 1, n)
        pts = [(0.5 + w * t, 0.684 + curve * (1 - t * t) - 0.006 * t ** 4 + tilt * t) for t in ts]
        mid = [(ts[i] + ts[i + 1]) / 2 for i in range(n - 1)]
        stroke(pts, [0.006 + 0.007 * (1 - abs(m) ** 1.6) for m in mid], lip)

    bw_, my = st["big_mouth"], 0.7  # the lantern mouth: half width, height of its top line

    def big_closed(curve, k):
        """Chochin's closed mouth: one long gentle curve across the paper, fuller in the middle, ends turned up."""
        w = bw_ * k
        n = 17
        ts = np.linspace(-1, 1, n)
        pts = [(0.5 + w * t, my + curve * (1 - t * t) - 0.012 * t ** 4) for t in ts]
        mid = [(ts[i] + ts[i + 1]) / 2 for i in range(n - 1)]
        stroke(pts, [0.009 + 0.01 * (1 - abs(m) ** 1.6) for m in mid], lip)

    def big_open(depth):
        """Chochin talking: a big rounded opening (flat top, round bottom) with a tongue resting in the bottom."""
        w = bw_
        inside = c.mask(lambda d: d.chord([(0.5 - w) * s, (my - depth) * s, (0.5 + w) * s, (my + depth) * s], 0, 180, fill=255))
        c.put(inside, lip)
        tongue = c.mask(lambda d: d.ellipse([(0.5 - w * 0.55) * s, (my + depth * 0.45) * s, (0.5 + w * 0.55) * s, (my + depth * 1.5) * s], fill=255))
        c.put(tongue * inside, (230, 116, 112))

    if layer == "nose":  # a small soft shadow under the tip, and the character's marks (always shown)
        if nosed:
            soft(c.blur(c.mask(lambda d: d.ellipse([0.49 * s, 0.6 * s, 0.53 * s, 0.618 * s], fill=255)), 2), (200, 128, 108), 0.7)
        marks = st["marks"]
        if "freckles" in marks:
            for fx, fy in ((0.43, 0.585), (0.455, 0.6), (0.47, 0.578), (0.53, 0.578), (0.545, 0.6), (0.57, 0.585)):
                oval([fx - 0.006, fy - 0.006, fx + 0.006, fy + 0.006], (196, 120, 92))
        if "plaster" in marks:  # a sticking plaster on the right cheek
            c.put(c.mask(lambda d: d.rounded_rectangle([0.7 * s, 0.6 * s, 0.8 * s, 0.64 * s], radius=0.015 * s, fill=255)), (240, 214, 170))
            line([(0.74, 0.605), (0.76, 0.635)], 0.006, (206, 170, 130))
            line([(0.76, 0.605), (0.74, 0.635)], 0.006, (206, 170, 130))
        if "tired" in marks:  # soft shade under the eyes
            for side in (-1, 1):
                cx = 0.5 + side * ex
                soft(c.blur(c.mask(lambda d: d.arc([(cx - ew) * s, (ey - eh * 0.2) * s, (cx + ew) * s, (ey + eh * 1.5) * s], 30, 150, fill=255, width=max(2, int(s * 0.012)))), 3), (160, 112, 120), 0.35)
        if "deep_wrinkles" in marks and False:  # (off: they read as scratches, the owner, 7 Dec)
            for side in (-1, 1):
                line([(0.5 + side * (mw + 0.03), 0.64), (0.5 + side * (mw + 0.045), 0.69)], 0.008, (176, 116, 96))
                line([(0.5 + side * (ex - ew * 0.6), ey + eh + 0.025), (0.5 + side * (ex + ew * 0.6), ey + eh + 0.03)], 0.007, (186, 126, 106))
        if "stubble" in marks and False:  # (off: a patch on the cheeks, the owner, 7 Dec)
            soft(c.blur(c.mask(lambda d: d.chord([0.3 * s, 0.6 * s, 0.7 * s, 0.98 * s], 0, 180, fill=255)), 6), (120, 108, 112), 0.16)
        if "paint_smudge" in marks:
            soft(c.blur(c.mask(lambda d: d.ellipse([0.22 * s, 0.62 * s, 0.3 * s, 0.655 * s], fill=255)), 1), (96, 140, 190), 0.85)
        if "beauty_mark" in marks:
            oval([0.745, 0.6, 0.757, 0.612], (90, 56, 48))
        if "red_dots" in marks:
            for side in (-1, 1):
                fx = 0.5 + side * (ex + ew * 1.35)
                oval([fx - 0.008, ey - 0.018, fx + 0.008, ey - 0.002], (200, 60, 56))
        if "dust" in marks and False:  # (off: a patch on the cheeks, the owner, 7 Dec)
            for fx, fy in ((0.24, 0.66), (0.28, 0.69), (0.74, 0.67)):
                soft(c.blur(c.mask(lambda d: d.ellipse([(fx - 0.03) * s, (fy - 0.015) * s, (fx + 0.03) * s, (fy + 0.015) * s], fill=255)), 3), (170, 130, 100), 0.25)
        if "flower_blush" in marks:  # a little painted flower on the left cheek
            fx, fy, r = 0.24, 0.655, 0.012
            for k in range(5):
                a = math.tau * k / 5
                px_, py_ = fx + math.cos(a) * r * 1.3, fy + math.sin(a) * r * 1.3
                oval([px_ - r, py_ - r, px_ + r, py_ + r], (236, 130, 150))
            oval([fx - r * 0.6, fy - r * 0.6, fx + r * 0.6, fy + r * 0.6], (250, 214, 120))
        if "glasses" in marks:  # round spectacles: thin warm rims and a bridge
            for side in (-1, 1):
                cx = 0.5 + side * ex
                r = ew * 1.45
                arc([cx - r, ey - r, cx + r, ey + r], 0, 360, 0.012, (116, 84, 60))
            line([(0.5 - ex + ew * 1.45, ey - 0.01), (0.5, ey - 0.02), (0.5 + ex - ew * 1.45, ey - 0.01)], 0.01, (116, 84, 60))
    elif layer.startswith("mouth_") and st["no_mouth"]:
        pass  # (a modelled beak there)
    elif layer.startswith("mouth_") and bw_ > 0:  # Chochin's big lantern mouth
        if layer == "mouth_rest":
            big_closed(max(mc, 0.02), 1.0)
        elif layer == "mouth_smile":
            big_closed(max(mc, 0.02) * 1.8 + 0.01, 1.08)
        elif layer == "mouth_open":
            big_open(0.11)
        elif layer == "mouth_o":  # a round "oh"
            oval([0.5 - bw_ * 0.45, my - 0.04, 0.5 + bw_ * 0.45, my + 0.08], lip)
        elif layer == "mouth_wavy":
            pts = [(0.5 + bw_ * t, my + 0.012 + 0.012 * math.sin(t * math.pi * 2.5)) for t in np.linspace(-1, 1, 21)]
            stroke(pts, [0.014] * 20, lip)
    elif layer == "mouth_rest":  # always a closed smile, its width, curve and tilt the character's (the owner, 7 Dec:
        # "do not render open mouth like default for any characters"; a grin was the resting mouth for four of them)
        closed(1.0, mc, st["mouth_tilt"])
    elif layer == "mouth_smile":  # happy (buying, waving): a wider closed smile, curving up more
        closed(1.0 + 0.25 * st["happy_k"], max(mc, 0.012) * 1.6 + 0.008, 0.0)
    elif layer == "mouth_open":  # talking: open (a grin shows teeth), or for never_open a closed smile
        if st["never_open"]:
            closed(1.15, max(mc, 0.012) * 1.4, 0.0)
        else:
            open_mouth(st["happy_k"], False)  # (cute: no teeth)
            if st["tongue"]:  # Karakasa: a little tongue out over the lower lip, with a soft middle line
                w = mw * st["happy_k"]
                y0 = 0.69 + w * 0.55
                c.put(c.mask(lambda d: d.rounded_rectangle([(0.5 - w * 0.55) * s, y0 * s, (0.5 + w * 0.55) * s, (y0 + w * 1.25) * s],
                                                           radius=w * 0.55 * s, fill=255)), (232, 118, 116))
                line([(0.5, y0 + w * 0.25), (0.5, y0 + w * 0.8)], 0.006, (196, 88, 90))
    elif layer == "mouth_o":
        if st["never_open"]:
            closed(0.55, 0.004, 0.0)
        else:
            oval([0.5 - mw * 0.5, 0.672, 0.5 + mw * 0.5, 0.672 + mw * 1.25], (150, 70, 66))
    elif layer == "mouth_wavy":
        line([(0.5 - mw, 0.69), (0.5 - mw / 2, 0.682), (0.5, 0.69), (0.5 + mw / 2, 0.682), (0.5 + mw, 0.69)], 0.011, lip)
    if layer.startswith("mouth_"):  # the mouth closer under the eyes (CUTE); Hana's lower down (HANA mouth_y)
        dy = int(round((0.684 - HANA["mouth_y"] if st.get("hana") else CUTE_MOUTH_UP) * c.h))
        c.rgb = np.roll(c.rgb, -dy, axis=0)
        c.a = np.roll(c.a, -dy, axis=0)
    return finish({"blush": (240, 150, 140), "eye_white": WHITE, "iris": st["iris"], "brows": st["brow"]}.get(layer, LASH))


def hana_eye(c, layer, st, cx, ey, ew, eh, out, top, oval, stroke, line):
    """One eye in the Hana style (see HANA): `out` the outer corner's side, `top` how open the upper lid is."""
    s = c.w

    def outline(k=1.0, lid=True):  # the eye's rim: rounder over the top, flatter underneath; the outer corner a
        pts = []                    # little higher than the inner one
        for i in range(48):
            t = math.tau * i / 48
            x, y = math.cos(t), -math.sin(t)
            if y < 0:  # (the top)
                y = max(y * 1.0, -top) if lid else y
            else:
                y = y * 0.82
            y -= 0.12 * x * out  # (the outer corner up a touch)
            pts.append((cx + x * ew * k, ey + y * eh * k))
        return pts

    if layer == "eye_white":
        pts = outline()
        c.put(c.mask(lambda d: d.polygon([(x * s, y * s) for x, y in pts], fill=255)), HANA["white"])
        # a soft shade under the upper lid
        m = c.blur(c.mask(lambda d: d.ellipse([(cx - ew) * s, (ey - eh * 1.2) * s, (cx + ew) * s, (ey - eh * 0.25) * s], fill=255)), 4)
        inside = c.mask(lambda d: d.polygon([(x * s, y * s) for x, y in pts], fill=255))
        c.rgb = np.where((m * inside)[..., None] > 0.05, c.rgb * (1 - 0.14 * m[..., None]) + np.array((150, 160, 186)) / 255.0 * 0.14 * m[..., None], c.rgb)
    elif layer == "iris":
        rx, ry = st["iris_rx"], st["iris_ry"]
        icx, icy = cx - out * ew * 0.06 + st["iris_at"][0], ey + eh * 0.04 + st["iris_at"][1]
        dark, mid = np.array(st["iris_dark"], float), np.array(st["iris"], float)
        light = np.minimum(255, mid * 1.3 + 14)
        # the iris: a tall oval, dark at the top, its own colour, lighter low down (a smooth blend, no steps)
        yy, xx = np.mgrid[0:c.h, 0:c.w] / float(c.w)
        e = ((xx - icx) / rx) ** 2 + ((yy - icy) / ry) ** 2
        disc = np.clip((1.0 - e) * 60.0, 0, 1)
        f = np.clip((yy - (icy - ry)) / (2 * ry), 0, 1)[..., None]
        col = np.where(f < 0.45, dark + (mid - dark) * (f / 0.45), mid + (light - mid) * ((f - 0.45) / 0.55))
        ring = np.clip((e - 0.78) * 6, 0, 1)[..., None]  # a darker rim
        col = col * (1 - ring) + dark * 0.85 * ring
        pup = np.clip((1.0 - (((xx - icx) / (rx * 0.42)) ** 2 + ((yy - icy + ry * 0.05) / (ry * 0.46)) ** 2)) * 8, 0, 1)[..., None]
        col = col * (1 - 0.55 * pup) + dark * 0.6 * 0.55 * pup  # (a soft pupil, not a hard dot)
        c.rgb = np.where(disc[..., None] > 0, col / 255.0, c.rgb)
        c.a = np.maximum(c.a, disc)
        oval([icx - rx * 0.5, icy - ry * 0.62, icx - rx * 0.16, icy - ry * 0.3], SHINE)  # the sparkle
        oval([icx + rx * 0.24, icy + ry * 0.4, icx + rx * 0.38, icy + ry * 0.54], SHINE)
    elif layer == "eye_lid":
        pts = outline(1.02)
        # the upper line: from the inner corner over the top to the outer corner and a little past it, thickening out
        upper = [p for p in pts if p[1] <= ey + 0.02 * eh]
        upper.sort(key=lambda p: (p[0] - cx) * out)  # (inner corner first)
        tail = (cx + out * ew * 1.16, ey - eh * 0.02)
        upper.append(tail)
        n = len(upper) - 1
        w0, w1 = HANA["lash_w"]
        stroke(upper, [w0 + (w1 - w0) * math.sin(math.pi * 0.5 * min(1.0, i / (0.8 * n))) for i in range(n)], HANA["line"])
        # three small spiky lashes off the outer corner, fanning out
        for k, (ang, ln) in enumerate(((-38, 0.034), (-12, 0.036), (14, 0.03))):
            bx, by = upper[-2 - k * 2]
            a = math.radians(ang)
            line([(bx, by), (bx + out * math.cos(a) * ln, by + math.sin(a) * ln)], 0.007, HANA["line"])
        # the lower line: thin, all along the bottom, a little stronger toward the outer corner
        lower = [p for p in pts if p[1] > ey + 0.02 * eh]
        lower.sort(key=lambda p: (p[0] - cx) * out)
        if len(lower) > 2:
            m = len(lower) - 1
            stroke(lower, [HANA["lower_w"] * (0.6 + 0.6 * i / m) for i in range(m)], HANA["under"])


def face_layers_atlas(name, look, size=256, folder=FACES):
    atlas = Image.new("RGBA", (size * 4, size * 4), (0, 0, 0, 0))
    for i, layer in enumerate(FACE_LAYERS):
        atlas.alpha_composite(face_layer(layer, look, size), ((i % 4) * size, (i // 4) * size))
    if dict(FACE_BASE, **look)["eyes"] == 1:  # a flag for face_layers.gdshader (ONE_EYE_FLAG): one centred eye, so
        # the iris scales about the middle of the face (cell 14's top-left corner, opaque)
        ImageDraw.Draw(atlas).rectangle([2 * size, 3 * size, 2 * size + size // 16, 3 * size + size // 16], fill=(255, 255, 255, 255))
    if look.get("hana_style"):  # a flag for face_layers.gdshader (HANA_FLAG): the eyes sit at HANA["ex"] (cell 14's top-right corner)
        ImageDraw.Draw(atlas).rectangle([3 * size - size // 16, 3 * size, 3 * size - 1, 3 * size + size // 16], fill=(255, 255, 255, 255))
    os.makedirs(folder, exist_ok=True)
    atlas.save(os.path.join(folder, name + ".png"))
    print("wrote", os.path.join(folder, name + ".png"))



# --- the old town's cards (tools/blender/town_objects.py) -------------------------------------------------------------

def noren_crest(name, cloth, line, crest, size=512):
    """A noren like noren() with a crest colour of its own (a white noren needs a dark crest)."""
    c = Canvas(size)
    s = c.w
    panels = 3
    gap = s * 0.02
    pw = (s - gap * (panels - 1)) / panels
    for i in range(panels):
        x0 = i * (pw + gap)
        m = c.mask(lambda d: d.rounded_rectangle([x0, 0, x0 + pw, s * 0.98], radius=s * 0.02, fill=255))
        c.shade(m, cloth, light=(-0.9, -0.3), rim=0.12)
        for f in range(3):
            fx = x0 + pw * (0.25 + 0.25 * f)
            band = np.exp(-((c.xx - fx) / (pw * 0.06)) ** 2) * m
            c.put(band * 0.18, line)
    cx, cy, r = s * 0.5, s * 0.48, s * 0.17
    ring = c.mask(lambda d: d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=int(s * 0.03)))
    c.put(ring * (c.a > 0.5), crest)
    for a in range(3):  # three small petals in the ring (a family crest, no writing)
        ang = -math.pi / 2 + a * 2 * math.pi / 3
        px, py = cx + math.cos(ang) * r * 0.36, cy + math.sin(ang) * r * 0.36
        pr = r * 0.3
        petal = c.mask(lambda d: d.ellipse([px - pr, py - pr, px + pr, py + pr], fill=255))
        c.put(petal * (c.a > 0.5), crest)
    c.save(os.path.join(OUT, name + ".png"))


def sign_town(name, kind, size=256):
    """A shop's sign picture, no writing: "fish" (a sea bream over a wave), "noodle" (a bowl of noodles and
    chopsticks), "umbrella" (an open paper umbrella)."""
    c = Canvas(size)
    s = c.w
    frame = c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255))
    c.shade(frame, (122, 82, 52), rim=0.05)
    paper = c.mask(lambda d: d.rectangle([s * 0.07, s * 0.07, s * 0.93, s * 0.93], fill=255))
    c.shade(paper, (252, 242, 218), light=(-0.5, -0.8), rim=0.06)
    if kind == "fish":
        wave = c.mask(lambda d: d.chord([s * 0.12, s * 0.62, s * 0.88, s * 0.98], 180, 360, fill=255))
        c.shade(wave, (96, 140, 176), rim=0.15)
        body = c.mask(lambda d: d.ellipse([s * 0.18, s * 0.28, s * 0.7, s * 0.62], fill=255))
        c.shade(body, (226, 118, 100), rim=0.22)
        tail = c.mask(lambda d: d.polygon([(s * 0.66, s * 0.45), (s * 0.86, s * 0.28), (s * 0.82, s * 0.45), (s * 0.86, s * 0.62)], fill=255))
        c.shade(tail, (210, 100, 86), rim=0.2)
        eye = c.mask(lambda d: d.ellipse([s * 0.27, s * 0.38, s * 0.33, s * 0.44], fill=255))
        c.put(eye, (60, 40, 40))
        fin = c.mask(lambda d: d.polygon([(s * 0.36, s * 0.3), (s * 0.5, s * 0.18), (s * 0.58, s * 0.31)], fill=255))
        c.shade(fin, (214, 108, 92), rim=0.2)
    elif kind == "noodle":
        for dx in (0.0, 0.06):
            stick = c.mask(lambda d: d.line([(s * (0.3 + dx), s * 0.16), (s * (0.62 + dx), s * 0.6)], fill=255, width=int(s * 0.025)))
            c.put(stick, (176, 128, 80))
        bowl = c.mask(lambda d: d.chord([s * 0.16, s * 0.3, s * 0.84, s * 0.9], 0, 180, fill=255))
        c.shade(bowl, (150, 62, 54), rim=0.2)
        soup = c.mask(lambda d: d.ellipse([s * 0.18, s * 0.54, s * 0.82, s * 0.66], fill=255))
        c.put(soup, (226, 186, 120))
        for i in range(4):
            y = s * (0.575 + 0.02 * (i % 2))
            line = c.mask(lambda d: d.arc([s * (0.24 + 0.1 * i), y - s * 0.03, s * (0.4 + 0.1 * i), y + s * 0.03], 0, 180, fill=255, width=int(s * 0.012)))
            c.put(line, (250, 236, 200))
        band = c.mask(lambda d: d.rectangle([s * 0.3, s * 0.74, s * 0.7, s * 0.77], fill=255))
        c.put(band * (bowl > 0.5), (236, 214, 170))
    else:  # umbrella
        dome = c.mask(lambda d: d.pieslice([s * 0.12, s * 0.2, s * 0.88, s * 0.96], 180, 360, fill=255))
        c.shade(dome, (210, 70, 54), rim=0.2)
        for a in range(-3, 4):
            rib = c.mask(lambda d: d.line([(s * 0.5, s * 0.2), (s * (0.5 + a * 0.11), s * 0.58)], fill=255, width=int(s * 0.01)))
            c.put(rib * (dome > 0.5) * 0.6, (240, 200, 170))
        ring = c.mask(lambda d: d.ellipse([s * 0.42, s * 0.34, s * 0.58, s * 0.46], outline=255, width=int(s * 0.02)))
        c.put(ring * (dome > 0.5), (250, 236, 200))
        handle = c.mask(lambda d: d.line([(s * 0.5, s * 0.58), (s * 0.5, s * 0.88)], fill=255, width=int(s * 0.025)))
        c.put(handle, (120, 82, 52))
    stamp = c.mask(lambda d: d.rectangle([s * 0.74, s * 0.1, s * 0.86, s * 0.2], fill=255))
    c.put(stamp, VERMILION)
    c.save(os.path.join(OUT, name + ".png"))

CARDS = {
    "leaves_a": lambda: leaves("leaves_a", 11),
    "leaves_b": lambda: leaves("leaves_b", 23),
    "leaves_c": lambda: leaves("leaves_c", 37),
    "sakura_a": lambda: leaves("sakura_a", 51, palette=((226, 150, 170), (244, 184, 198), (252, 214, 222), (255, 238, 240))),
    "sakura_b": lambda: leaves("sakura_b", 53, palette=((214, 140, 162), (240, 176, 192), (250, 206, 216), (255, 236, 238))),
    "pine_a": lambda: leaves("pine_a", 61, palette=((46, 86, 64), (62, 110, 76), (88, 136, 88), (150, 180, 110))),
    "bamboo_a": lambda: leaves("bamboo_a", 71, palette=((104, 150, 70), (134, 176, 84), (170, 202, 106), (214, 226, 140))),
    "tea_a": lambda: leaves("tea_a", 81, palette=((52, 96, 56), (68, 120, 64), (96, 148, 78), (160, 196, 110))),
    "daikon": lambda: daikon("daikon", 5),
    "noren_indigo": lambda: noren("noren_indigo"),
    "grass_tuft": lambda: grass_blades("grass_tuft", 3),
    "ichimatsu": lambda: ichimatsu("ichimatsu"),
    "willow_a": lambda: willow_strands("willow_a", 41),
    "willow_b": lambda: willow_strands("willow_b", 43),
    "face_kitsune_placeholder": lambda: face_atlas("face_kitsune_placeholder", "fox"),
    "face_male": lambda: styled_atlas("face_male", "male"),
    "face_hibi": lambda: styled_atlas("face_hibi", "hibi"),
    "face_female": lambda: styled_atlas("face_female", "female"),
    # each cast face next to its model (docs/faces.md section 4)
    "face_layers_cast": lambda: [face_layers_atlas("face_" + cid, look, folder="assets/models/characters/" + cid)
                                 for cid, look in CAST_FACES.items()],
    "pattern_sakura": lambda: pattern("sakura", "sakura"),
    "pattern_kiku": lambda: pattern("kiku", "kiku", seed=8),
    "pattern_gold": lambda: pattern("gold", "gold", seed=3),
    "sign_dango": lambda: sign_dango("sign_dango"),
    "noren_green": lambda: noren("noren_green", cloth=(92, 132, 82), line=(60, 92, 56)),
    "noren_pink": lambda: noren("noren_pink", cloth=(226, 150, 160), line=(184, 108, 122)),
    "sign_vegetable": lambda: sign_picture("sign_vegetable", "vegetable"),
    "sign_tea": lambda: sign_picture("sign_tea", "tea"),
    "noren_red": lambda: noren_crest("noren_red", (176, 64, 56), (120, 38, 36), CREAM),
    "noren_white": lambda: noren_crest("noren_white", (240, 234, 220), (196, 186, 166), INDIGO),
    "noren_brown": lambda: noren_crest("noren_brown", (150, 92, 60), (104, 60, 40), CREAM),
    "sign_fish": lambda: sign_town("sign_fish", "fish"),
    "sign_noodle": lambda: sign_town("sign_noodle", "noodle"),
    "sign_umbrella": lambda: sign_town("sign_umbrella", "umbrella"),
}

# --- the market stalls' cards (tools/blender/stall_levels.py): sign pictures, emblems, masks, fans, kites, flowers ---
# No writing anywhere: every sign is a picture. Masks and kites are our own designs.

def _ell(c, X, Y, S, u0, v0, u1, v1):
    return c.mask(lambda d: d.ellipse([X + S * u0, Y + S * v0, X + S * u1, Y + S * v1], fill=255))


def _poly(c, X, Y, S, pts):
    return c.mask(lambda d: d.polygon([(X + S * u, Y + S * v) for u, v in pts], fill=255))


def _line(c, X, Y, S, pts, w):
    return c.mask(lambda d: d.line([(X + S * u, Y + S * v) for u, v in pts], fill=255, width=max(1, int(S * w)), joint="curve"))


def _picture(c, kind, X, Y, S):
    """One stall's picture drawn into the square at X, Y of side S (pixels)."""
    E = lambda *a: _ell(c, X, Y, S, *a)  # noqa: E731
    P = lambda pts: _poly(c, X, Y, S, pts)  # noqa: E731
    L = lambda pts, w: _line(c, X, Y, S, pts, w)  # noqa: E731
    if kind == "yakitori":
        for i in range(3):
            dx = (i - 1) * 0.2
            c.put(L([(0.22 + dx, 0.9), (0.62 + dx, 0.1)], 0.025), (190, 146, 96))
            for j in range(4):
                t = 0.2 + j * 0.17
                cx, cy = 0.22 + dx + (0.4) * t * 1.05, 0.9 - 0.8 * t * 1.05
                c.shade(E(cx - 0.075, cy - 0.06, cx + 0.075, cy + 0.06), (150, 86, 46) if j % 2 else (186, 112, 58), rim=0.25)
                c.put(E(cx - 0.04, cy - 0.04, cx + 0.0, cy - 0.01) * 0.6, (240, 196, 140))
    elif kind == "takoyaki":
        octopus(c, X, Y, S)
    elif kind == "sushi":
        for i, (cx, top) in enumerate(((0.32, (236, 120, 84)), (0.68, (200, 64, 66)))):
            c.shade(E(cx - 0.17, 0.5, cx + 0.17, 0.74), (248, 244, 232), rim=0.2)
            c.shade(E(cx - 0.2, 0.36, cx + 0.2, 0.6), top, rim=0.22)
            if i == 0:
                for s_ in (-0.08, 0.0, 0.08):
                    c.put(L([(cx + s_ - 0.03, 0.42), (cx + s_ + 0.03, 0.55)], 0.018) * 0.8, (252, 214, 190))
        c.shade(P([(0.5, 0.16), (0.62, 0.3), (0.5, 0.34), (0.4, 0.28)]), (110, 160, 80), rim=0.2)
        c.put(L([(0.1, 0.84), (0.9, 0.84)], 0.03), (96, 140, 176))
    elif kind == "oden":
        c.put(L([(0.5, 0.1), (0.5, 0.62)], 0.02), (190, 146, 96))
        c.shade(P([(0.5, 0.14), (0.62, 0.32), (0.38, 0.32)]), (150, 146, 150), rim=0.2)
        c.shade(E(0.4, 0.34, 0.6, 0.48), (250, 236, 196), rim=0.2)
        c.shade(E(0.38, 0.5, 0.62, 0.58), (236, 204, 150), rim=0.2)
        c.shade(P([(0.12, 0.56), (0.88, 0.56), (0.82, 0.88), (0.18, 0.88)]), (150, 96, 60), rim=0.15)
        c.put(L([(0.12, 0.6), (0.88, 0.6)], 0.035), (96, 60, 40))
        for sx in (0.3, 0.7):
            c.put(L([(sx, 0.4), (sx - 0.05, 0.3), (sx, 0.2), (sx - 0.04, 0.1)], 0.02) * 0.6, (200, 200, 210))
    elif kind == "taiyaki":
        taiyaki_fish(c, X + S * 0.08, Y + S * 0.2, S * 0.84)
    elif kind == "sake":
        c.shade(P([(0.42, 0.14), (0.58, 0.14), (0.58, 0.3), (0.7, 0.5), (0.7, 0.86), (0.3, 0.86), (0.3, 0.5), (0.42, 0.3)]), (244, 238, 222), rim=0.2)
        c.put(P([(0.3, 0.58), (0.7, 0.58), (0.7, 0.68), (0.3, 0.68)]), (60, 80, 128))
        c.shade(P([(0.72, 0.66), (0.9, 0.66), (0.88, 0.86), (0.74, 0.86)]), (244, 238, 222), rim=0.2)
        c.put(E(0.12, 0.6, 0.3, 0.78), (176, 64, 56))
    elif kind == "goldfish":
        c.put(c.mask(lambda d: d.chord([X + S * 0.08, Y + S * 0.6, X + S * 0.92, Y + S * 1.0], 180, 360, fill=255)), (120, 176, 206))
        goldfish(c, X + S * 0.5, Y + S * 0.45, S * 0.36, 0.2, (240, 104, 52))
        for bx, by, r in ((0.2, 0.24, 0.04), (0.26, 0.14, 0.03), (0.82, 0.2, 0.035)):
            c.put(c.mask(lambda d: d.ellipse([X + S * (bx - r), Y + S * (by - r), X + S * (bx + r), Y + S * (by + r)], outline=255, width=int(S * 0.012))), (96, 150, 190))
    elif kind == "masks":
        mask_face(c, "fox", X + S * 0.1, Y + S * 0.06, S * 0.8)
    elif kind == "flowers":
        flower_bunch(c, "iris", X + S * 0.1, Y + S * 0.08, S * 0.8, random.Random(4))
    elif kind == "pottery":
        c.shade(P([(0.36, 0.18), (0.64, 0.18), (0.6, 0.26), (0.76, 0.46), (0.7, 0.82), (0.3, 0.82), (0.24, 0.46), (0.4, 0.26)]), (70, 108, 160), rim=0.22)
        c.put(L([(0.27, 0.5), (0.73, 0.5)], 0.02) * 0.7, (200, 220, 236))
        c.shade(c.mask(lambda d: d.chord([X + S * 0.56, Y + S * 0.56, X + S * 0.92, Y + S * 0.96], 0, 180, fill=255)), (176, 120, 82), rim=0.2)
    elif kind == "fans":
        uchiwa(c, X + S * 0.1, Y + S * 0.04, S * 0.8, (210, 70, 54), "wave")
    elif kind == "fortune":
        c.put(L([(0.2, 0.3), (0.8, 0.3)], 0.03), (190, 146, 96))
        for i in range(4):
            x = 0.28 + i * 0.15
            c.shade(P([(x - 0.05, 0.26), (x + 0.05, 0.26), (x + 0.04, 0.62), (x - 0.04, 0.62)]), (250, 246, 236), rim=0.12)
            c.put(P([(x - 0.06, 0.28), (x + 0.06, 0.28), (x + 0.06, 0.33), (x - 0.06, 0.33)]), (176, 64, 56))
        c.put(L([(0.5, 0.62), (0.5, 0.72)], 0.012), (176, 64, 56))
        c.shade(E(0.42, 0.7, 0.58, 0.86), (226, 180, 76), rim=0.25)
        c.put(L([(0.44, 0.8), (0.56, 0.8)], 0.01), (120, 80, 40))


def stall_sign(name, kind, size=256):
    """A stall's sign board picture, no writing: the stall's goods on cream paper in a wooden frame and a stamp."""
    c = Canvas(size)
    s = c.w
    c.shade(c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255)), (122, 82, 52), rim=0.05)
    c.shade(c.mask(lambda d: d.rectangle([s * 0.07, s * 0.07, s * 0.93, s * 0.93], fill=255)), (252, 242, 218), light=(-0.5, -0.8), rim=0.06)
    _picture(c, kind, s * 0.1, s * 0.1, s * 0.8)
    c.put(c.mask(lambda d: d.rectangle([s * 0.76, s * 0.1, s * 0.87, s * 0.19], fill=255)), VERMILION)
    c.save(os.path.join(OUT, name + ".png"))


def octopus(c, X, Y, S, body=(232, 92, 68)):
    """A cute round octopus with a twisted headband (hachimaki), pursed little mouth."""
    E = lambda *a: _ell(c, X, Y, S, *a)  # noqa: E731
    for i in range(6):  # curled legs
        a = math.pi * (0.1 + 0.8 * i / 5)
        cx, cy = 0.5 + math.cos(a) * 0.34, 0.66 + math.sin(a) * 0.2
        c.shade(E(cx - 0.1, cy - 0.07, cx + 0.1, cy + 0.09), body, rim=0.25)
        c.put(E(cx - 0.03, cy, cx + 0.02, cy + 0.04) * 0.8, (250, 200, 170))
    c.shade(E(0.2, 0.08, 0.8, 0.74), body, rim=0.25)
    c.put(E(0.3, 0.14, 0.46, 0.26) * 0.5, (255, 214, 190))
    c.shade(_poly(c, X, Y, S, [(0.18, 0.3), (0.82, 0.3), (0.82, 0.38), (0.18, 0.38)]), (250, 244, 228), rim=0.1)
    c.shade(_poly(c, X, Y, S, [(0.78, 0.3), (0.94, 0.22), (0.9, 0.34), (0.8, 0.38)]), (250, 244, 228), rim=0.1)
    for ex in (0.38, 0.62):
        c.put(E(ex - 0.045, 0.45, ex + 0.045, 0.55), EYE)
        c.put(E(ex - 0.02, 0.46, ex + 0.0, 0.485), SHINE)
    for bx in (0.29, 0.71):
        c.put(E(bx - 0.06, 0.55, bx + 0.06, 0.61) * 0.7, BLUSH)
    c.put(c.mask(lambda d: d.ellipse([X + S * 0.46, Y + S * 0.57, X + S * 0.54, Y + S * 0.65], outline=255, width=int(S * 0.018))), MOUTH)


def taiyaki_fish(c, X, Y, S, colour=(206, 146, 72)):
    """A taiyaki: a plump sea-bream-shaped cake, golden brown, scales and fins pressed in a darker tone."""
    E = lambda *a: _ell(c, X, Y, S, *a)  # noqa: E731
    dark = tuple(int(v * 0.72) for v in colour)
    c.shade(_poly(c, X, Y, S, [(0.72, 0.36), (0.96, 0.12), (0.92, 0.36), (0.98, 0.62), (0.72, 0.5)]), colour, rim=0.25)
    c.shade(_poly(c, X, Y, S, [(0.3, 0.12), (0.56, 0.02), (0.62, 0.2)]), colour, rim=0.25)
    c.shade(E(0.04, 0.1, 0.8, 0.66), colour, rim=0.25)
    c.put(E(0.12, 0.16, 0.44, 0.3) * 0.5, (240, 200, 130))
    for i in range(3):
        for j in range(2):
            cx, cy = 0.42 + i * 0.1, 0.3 + j * 0.14 + (i % 2) * 0.07
            c.put(c.mask(lambda d: d.arc([X + S * (cx - 0.05), Y + S * (cy - 0.05), X + S * (cx + 0.05), Y + S * (cy + 0.05)], 100, 260, fill=255, width=int(S * 0.016))), dark)
    c.put(c.mask(lambda d: d.arc([X + S * 0.18, Y + S * 0.12, X + S * 0.42, Y + S * 0.62], 300, 60, fill=255, width=int(S * 0.016))), dark)
    c.put(E(0.15, 0.28, 0.23, 0.36), (70, 44, 30))
    c.put(c.mask(lambda d: d.arc([X + S * 0.06, Y + S * 0.4, X + S * 0.2, Y + S * 0.5], 0, 120, fill=255, width=int(S * 0.014))), dark)


def goldfish(c, x, y, r, angle, colour, white=False):
    """A goldfish seen from above at pixel x, y, length ~2r: a round body, a big flowing tail, two dark eyes."""
    ca, sa = math.cos(angle), math.sin(angle)
    rot = lambda u, v: (x + (u * ca - v * sa) * r, y + (u * sa + v * ca) * r)  # noqa: E731
    tail = [rot(0.35, 0.0), rot(1.1, -0.55), rot(0.95, 0.0), rot(1.1, 0.55)]
    c.shade(c.mask(lambda d: d.polygon(tail, fill=255)), tuple(min(255, int(v * 1.08)) for v in colour), rim=0.15)
    body = [rot(-0.6 + 1.0 * t, 0.42 * math.sin(math.pi * t) ** 0.8) for t in [i / 12 for i in range(13)]] + \
           [rot(-0.6 + 1.0 * t, -0.42 * math.sin(math.pi * t) ** 0.8) for t in [1 - i / 12 for i in range(13)]]
    c.shade(c.mask(lambda d: d.polygon(body, fill=255)), colour, rim=0.22)
    if white:
        patch = [rot(-0.1, -0.2), rot(0.25, -0.15), rot(0.25, 0.15), rot(-0.1, 0.2)]
        c.put(c.mask(lambda d: d.polygon(patch, fill=255)) * 0.9, (250, 244, 232))
    for side in (-1, 1):
        ex, ey = rot(-0.38, side * 0.16)
        c.put(c.mask(lambda d: d.ellipse([ex - r * 0.07, ey - r * 0.07, ex + r * 0.07, ey + r * 0.07], fill=255)), (40, 30, 30))


def goldfish_school(name, size=256):
    """A few goldfish from above (the scooping tubs): orange, red and a white-patched one, no water."""
    c = Canvas(size)
    s = c.w
    for x, y, a, col, w in ((0.32, 0.26, 0.3, (240, 104, 52), False), (0.72, 0.4, 2.4, (226, 64, 48), True),
                            (0.3, 0.72, -0.6, (244, 134, 58), True), (0.74, 0.8, 3.5, (226, 64, 48), False)):
        goldfish(c, s * x, s * y, s * 0.2, a, col, white=w)
    c.save(os.path.join(OUT, name + ".png"))


def emblem(name, kind, size=256, disc=(250, 240, 214), ring=(176, 64, 56)):
    """A round emblem (a painted plaque, cut out round): the stall's picture on a cream disc with a coloured ring."""
    c = Canvas(size)
    s = c.w
    c.shade(c.mask(lambda d: d.ellipse([0, 0, s, s], fill=255)), ring, rim=0.1)
    c.shade(c.mask(lambda d: d.ellipse([s * 0.07, s * 0.07, s * 0.93, s * 0.93], fill=255)), disc, rim=0.08)
    if kind == "octopus":
        octopus(c, s * 0.12, s * 0.1, s * 0.76)
    elif kind == "taiyaki":
        taiyaki_fish(c, s * 0.1, s * 0.22, s * 0.8)
    else:
        _picture(c, kind, s * 0.15, s * 0.15, s * 0.7)
    c.save(os.path.join(OUT, name + ".png"))


def mask_face(c, kind, X, Y, S):
    """A festival mask (our own designs): "fox" (white, red markings), "tengu" (red, white brows; its long nose is
    modelled), "okame" (round, rosy), "cat" (a white cat spirit)."""
    E = lambda *a: _ell(c, X, Y, S, *a)  # noqa: E731
    P = lambda pts: _poly(c, X, Y, S, pts)  # noqa: E731
    L = lambda pts, w: _line(c, X, Y, S, pts, w)  # noqa: E731
    if kind == "fox":
        c.shade(P([(0.16, 0.02), (0.38, 0.26), (0.62, 0.26), (0.84, 0.02), (0.9, 0.4), (0.74, 0.7), (0.5, 0.98), (0.26, 0.7), (0.1, 0.4)]), (250, 246, 236), rim=0.18)
        for sx in (1, -1):
            c.put(P([(0.5 - sx * 0.31, 0.1), (0.5 - sx * 0.2, 0.26), (0.5 - sx * 0.36, 0.3)]), (214, 70, 60))
            c.put(L([(0.5 - sx * 0.27, 0.46), (0.5 - sx * 0.16, 0.42), (0.5 - sx * 0.07, 0.46)], 0.03), (196, 56, 50))
            c.put(L([(0.5 - sx * 0.25, 0.5), (0.5 - sx * 0.18, 0.52)], 0.02), (210, 170, 70))
        c.put(P([(0.5, 0.2), (0.56, 0.32), (0.5, 0.38), (0.44, 0.32)]), (214, 70, 60))
        c.put(E(0.45, 0.86, 0.55, 0.94), (60, 40, 40))
        c.put(L([(0.38, 0.78), (0.5, 0.84), (0.62, 0.78)], 0.016), (196, 56, 50))
    elif kind == "tengu":
        c.shade(E(0.1, 0.06, 0.9, 0.98), (204, 70, 56), rim=0.22)
        for sx in (1, -1):
            c.shade(P([(0.5 - sx * 0.08, 0.32), (0.5 - sx * 0.4, 0.2), (0.5 - sx * 0.36, 0.34)]), (246, 240, 228), rim=0.1)
            c.put(E(0.5 - sx * 0.22 - 0.07, 0.38, 0.5 - sx * 0.22 + 0.07, 0.48), (246, 220, 120))
            c.put(E(0.5 - sx * 0.22 - 0.035, 0.4, 0.5 - sx * 0.22 + 0.035, 0.47), (50, 34, 30))
        c.shade(P([(0.22, 0.74), (0.5, 0.84), (0.78, 0.74), (0.66, 0.96), (0.34, 0.96)]), (246, 240, 228), rim=0.12)
        c.put(L([(0.36, 0.76), (0.5, 0.8), (0.64, 0.76)], 0.02), (120, 40, 36))
    elif kind == "okame":
        c.shade(E(0.1, 0.06, 0.9, 0.98), (252, 246, 236), rim=0.15)
        c.put(c.mask(lambda d: d.pieslice([X + S * 0.1, Y + S * 0.08, X + S * 0.9, Y + S * 0.6], 180, 360, fill=255)), (48, 40, 44))
        c.put(L([(0.5, 0.08), (0.5, 0.3)], 0.02), (250, 244, 232))
        for sx in (1, -1):
            c.put(E(0.5 - sx * 0.2 - 0.04, 0.32, 0.5 - sx * 0.2 + 0.04, 0.36), (48, 40, 44))
            c.put(c.mask(lambda d: d.arc([X + S * (0.5 - sx * 0.2 - 0.07), Y + S * 0.44, X + S * (0.5 - sx * 0.2 + 0.07), Y + S * 0.54], 200, 340, fill=255, width=int(S * 0.02))), (48, 40, 44))
            c.put(E(0.5 - sx * 0.27 - 0.1, 0.6, 0.5 - sx * 0.27 + 0.1, 0.72) * 0.75, (240, 140, 140))
        c.put(E(0.45, 0.76, 0.55, 0.82), (206, 60, 60))
    else:  # cat
        c.shade(P([(0.12, 0.04), (0.38, 0.24), (0.62, 0.24), (0.88, 0.04), (0.92, 0.5), (0.8, 0.84), (0.5, 0.96), (0.2, 0.84), (0.08, 0.5)]), (250, 246, 236), rim=0.18)
        for sx in (1, -1):
            c.put(P([(0.5 - sx * 0.34, 0.12), (0.5 - sx * 0.22, 0.26), (0.5 - sx * 0.36, 0.3)]), (240, 160, 168))
            c.put(c.mask(lambda d: d.arc([X + S * (0.5 - sx * 0.2 - 0.08), Y + S * 0.42, X + S * (0.5 - sx * 0.2 + 0.08), Y + S * 0.54], 200, 340, fill=255, width=int(S * 0.025))), (60, 44, 44))
            for dy in (0.0, 0.06):
                c.put(L([(0.5 - sx * 0.14, 0.66 + dy), (0.5 - sx * 0.4, 0.62 + dy * 1.6)], 0.01), (120, 100, 100))
        c.put(P([(0.46, 0.6), (0.54, 0.6), (0.5, 0.65)]), (230, 120, 130))
        c.put(E(0.42, 0.12, 0.58, 0.22), (230, 160, 70))


def festival_mask(name, kind, size=256):
    c = Canvas(size)
    mask_face(c, kind, 0, 0, c.w)
    c.save(os.path.join(OUT, name + ".png"))


def uchiwa(c, X, Y, S, colour, motif):
    """A round paper fan (uchiwa) with a bamboo handle and a motif: "wave", "goldfish", "flower"."""
    L = lambda pts, w: _line(c, X, Y, S, pts, w)  # noqa: E731
    c.put(L([(0.5, 0.6), (0.5, 0.98)], 0.06), (190, 160, 100))
    face = _ell(c, X, Y, S, 0.08, 0.02, 0.92, 0.74)
    c.shade(face, colour, rim=0.15)
    for i in range(-4, 5):
        c.put(L([(0.5, 0.66), (0.5 + i * 0.1, 0.06)], 0.006) * face * 0.25, (255, 255, 255))
    if motif == "wave":
        for i, cx in enumerate((0.3, 0.5, 0.7)):
            for r in (0.14, 0.09):
                c.put(c.mask(lambda d: d.arc([X + S * (cx - r), Y + S * (0.56 - r), X + S * (cx + r), Y + S * (0.56 + r)], 180, 360, fill=255, width=int(S * 0.02))) * face, (250, 244, 232))
    elif motif == "goldfish":
        goldfish(c, X + S * 0.45, Y + S * 0.36, S * 0.2, -0.5, (240, 104, 52))
    else:
        for i in range(5):
            a = 2 * math.pi * i / 5
            px, py = 0.5 + math.cos(a) * 0.1, 0.36 + math.sin(a) * 0.1
            c.shade(_ell(c, X, Y, S, px - 0.09, py - 0.09, px + 0.09, py + 0.09), (240, 170, 190), rim=0.1)
        c.put(_ell(c, X, Y, S, 0.46, 0.32, 0.54, 0.4), (250, 220, 120))


def fan_card(name, colour, motif, size=256):
    c = Canvas(size)
    uchiwa(c, 0, 0, c.w, colour, motif)
    c.save(os.path.join(OUT, name + ".png"))


def sensu(name, size=256):
    """An open folding fan (sensu): a half-ring of pleated paper, a soft sky band and a red sun, dark ribs below."""
    c = Canvas(size)
    s = c.w
    cx, cy = s * 0.5, s * 0.82
    paper = c.mask(lambda d: d.pieslice([cx - s * 0.48, cy - s * 0.48, cx + s * 0.48, cy + s * 0.48], 192, 348, fill=255))
    inner = c.mask(lambda d: d.pieslice([cx - s * 0.2, cy - s * 0.2, cx + s * 0.2, cy + s * 0.2], 0, 360, fill=255))
    m = np.clip(paper - inner, 0, 1)
    c.shade(m, (244, 232, 206), rim=0.1)
    for i in range(13):
        a = math.radians(192 + i * (156 / 12))
        c.put(_line(c, 0, 0, 1, [(cx + math.cos(a) * s * 0.2, cy + math.sin(a) * s * 0.2), (cx + math.cos(a) * s * 0.48, cy + math.sin(a) * s * 0.48)], 1.5) * m * 0.35, (150, 120, 90))
    sky = np.clip(c.mask(lambda d: d.pieslice([cx - s * 0.48, cy - s * 0.48, cx + s * 0.48, cy + s * 0.48], 192, 348, fill=255))
                  - c.mask(lambda d: d.ellipse([cx - s * 0.36, cy - s * 0.36, cx + s * 0.36, cy + s * 0.36], fill=255)), 0, 1)
    c.put(sky * 0.7, (110, 150, 196))
    c.put(c.mask(lambda d: d.ellipse([cx - s * 0.08, cy - s * 0.38, cx + s * 0.08, cy - s * 0.22], fill=255)), (214, 70, 54))
    for i in range(13):
        a = math.radians(192 + i * (156 / 12))
        c.put(_line(c, 0, 0, 1, [(cx, cy), (cx + math.cos(a) * s * 0.21, cy + math.sin(a) * s * 0.21)], s * 0.012 / 1), (90, 60, 44))
    c.save(os.path.join(OUT, name + ".png"))


def kite(name, kind, size=256):
    """A rectangular Edo-style kite, no writing: "crane" (a white crane under a red sun on sky blue), "carp" (a big
    friendly carp face over waves on cream). Painted bamboo spars show through."""
    c = Canvas(size)
    s = c.w
    E = lambda *a: _ell(c, 0, 0, s, *a)  # noqa: E731
    P = lambda pts: _poly(c, 0, 0, s, pts)  # noqa: E731
    L = lambda pts, w: _line(c, 0, 0, s, pts, w)  # noqa: E731
    body = P([(0.08, 0.04), (0.92, 0.04), (0.92, 0.96), (0.08, 0.96)])
    if kind == "crane":
        c.shade(body, (150, 196, 220), rim=0.12)
        c.put(E(0.48, 0.1, 0.84, 0.46), (220, 70, 54))
        c.shade(P([(0.2, 0.6), (0.5, 0.42), (0.86, 0.3), (0.6, 0.56), (0.7, 0.7), (0.4, 0.66)]), (252, 248, 240), rim=0.15)
        c.put(P([(0.82, 0.31), (0.88, 0.3), (0.85, 0.34)]), (220, 70, 54))
        c.put(L([(0.86, 0.3), (0.9, 0.24)], 0.02), (60, 50, 50))
        c.put(L([(0.44, 0.66), (0.4, 0.86)], 0.012), (60, 50, 50))
        c.put(P([(0.22, 0.6), (0.34, 0.58), (0.3, 0.66)]), (60, 50, 50))
        for i in range(3):
            c.put(c.mask(lambda d: d.arc([s * (0.1 + i * 0.28), s * 0.8, s * (0.38 + i * 0.28), s * 1.0], 180, 360, fill=255, width=int(s * 0.02))), (250, 244, 232))
    else:
        c.shade(body, (250, 238, 210), rim=0.12)
        c.shade(E(0.16, 0.12, 0.84, 0.78), (214, 76, 56), rim=0.2)
        for sx in (1, -1):
            c.put(E(0.5 - sx * 0.17 - 0.09, 0.3, 0.5 - sx * 0.17 + 0.09, 0.48), (252, 248, 236))
            c.put(E(0.5 - sx * 0.17 - 0.05, 0.34, 0.5 - sx * 0.17 + 0.05, 0.46), (48, 36, 36))
        c.put(E(0.38, 0.56, 0.62, 0.7), (150, 44, 40))
        c.put(E(0.42, 0.58, 0.58, 0.66), (250, 200, 170))
        for sx in (1, -1):
            c.put(L([(0.5 - sx * 0.12, 0.6), (0.5 - sx * 0.34, 0.74)], 0.012), (60, 40, 40))
        for i in range(4):
            c.put(c.mask(lambda d: d.arc([s * (0.04 + i * 0.24), s * 0.76, s * (0.28 + i * 0.24), s * 0.96], 180, 360, fill=255, width=int(s * 0.025))), (60, 90, 140))
    for pts in (((0.08, 0.04), (0.92, 0.96)), ((0.92, 0.04), (0.08, 0.96)), ((0.5, 0.04), (0.5, 0.96))):
        c.put(L(pts, 0.008) * 0.3, (120, 90, 60))
    c.save(os.path.join(OUT, name + ".png"))


def flower_bunch(c, kind, X, Y, S, rnd):
    """A bunch of flowers with stems and leaves: "iris" (purple, sword leaves), "kiku" (yellow and white
    chrysanthemums), "asagao" (blue and pink morning glories with heart leaves)."""
    E = lambda *a: _ell(c, X, Y, S, *a)  # noqa: E731
    P = lambda pts: _poly(c, X, Y, S, pts)  # noqa: E731
    L = lambda pts, w: _line(c, X, Y, S, pts, w)  # noqa: E731
    if kind == "iris":
        for i in range(5):
            x = 0.2 + i * 0.15
            c.shade(P([(x - 0.03, 1.0), (x + 0.05 * (i - 2), 0.3), (x + 0.03, 1.0)]), (96, 150, 80), rim=0.1)
        for i, (x, y) in enumerate(((0.3, 0.26), (0.6, 0.18), (0.45, 0.42), (0.75, 0.38))):
            c.put(L([(x, y + 0.1), (0.5, 1.0)], 0.02), (110, 160, 86))
            col = ((112, 84, 176), (134, 104, 196), (96, 74, 160))[i % 3]
            for a in (-2.1, -1.0, 0.0, 3.14, 1.57):
                px, py = x + math.cos(a) * 0.08, y + math.sin(a) * 0.07
                c.shade(E(px - 0.07, py - 0.05, px + 0.07, py + 0.05), col, rim=0.18)
            c.put(E(x - 0.02, y - 0.01, x + 0.03, y + 0.06), (240, 200, 80))
    elif kind == "kiku":
        for i in range(6):
            c.put(L([(0.2 + i * 0.12, 0.4), (0.5, 1.0)], 0.02), (100, 146, 80))
        for i in range(4):
            c.shade(E(0.1 + i * 0.22, 0.6 - (i % 2) * 0.1, 0.3 + i * 0.22, 0.74 - (i % 2) * 0.1), (96, 140, 76), rim=0.15)
        for i, (x, y) in enumerate(((0.28, 0.3), (0.66, 0.26), (0.46, 0.5), (0.2, 0.56), (0.8, 0.52))):
            col = ((246, 200, 70), (250, 244, 226), (236, 170, 60))[i % 3]
            r = 0.15
            for j in range(14):
                a = 2 * math.pi * j / 14
                px, py = x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6
                c.shade(E(px - 0.05, py - 0.05, px + 0.05, py + 0.05), col, rim=0.15)
            c.shade(E(x - r * 0.5, y - r * 0.5, x + r * 0.5, y + r * 0.5), tuple(int(v * 0.92) for v in col), rim=0.2)
    else:  # asagao
        for i in range(7):
            x, y = rnd.uniform(0.15, 0.85), rnd.uniform(0.2, 0.9)
            c.shade(P([(x, y + 0.12), (x - 0.1, y - 0.02), (x - 0.04, y - 0.08), (x, y - 0.03), (x + 0.04, y - 0.08), (x + 0.1, y - 0.02)]), (98, 150, 82), rim=0.15)
        c.put(L([(0.2, 1.0), (0.3, 0.6), (0.2, 0.3), (0.4, 0.1)], 0.015), (110, 150, 86))
        c.put(L([(0.7, 1.0), (0.6, 0.6), (0.8, 0.3), (0.6, 0.1)], 0.015), (110, 150, 86))
        for i, (x, y) in enumerate(((0.3, 0.24), (0.7, 0.3), (0.5, 0.5), (0.24, 0.66), (0.76, 0.7))):
            col = ((84, 110, 200), (220, 120, 170), (120, 96, 196))[i % 3]
            c.shade(E(x - 0.13, y - 0.13, x + 0.13, y + 0.13), col, rim=0.2)
            c.put(E(x - 0.05, y - 0.05, x + 0.05, y + 0.05), (252, 246, 240))
            for a in range(5):
                ang = a * 2 * math.pi / 5
                c.put(L([(x + math.cos(ang) * 0.05, y + math.sin(ang) * 0.05), (x + math.cos(ang) * 0.12, y + math.sin(ang) * 0.12)], 0.01) * 0.6, (252, 246, 240))


def flower_card(name, kind, size=256, seed=3):
    c = Canvas(size)
    flower_bunch(c, kind, 0, 0, c.w, random.Random(seed))
    c.save(os.path.join(OUT, name + ".png"))


def pinwheel(name, size=256):
    """A paper pinwheel (kazaguruma): four curled blades in red, yellow, blue and green, a cream pin."""
    c = Canvas(size)
    s = c.w
    cx = cy = s * 0.5
    for i, col in enumerate(((220, 70, 54), (246, 200, 70), (84, 120, 200), (110, 170, 90))):
        a = i * math.pi / 2
        p = [(cx, cy), (cx + math.cos(a) * s * 0.46, cy + math.sin(a) * s * 0.46),
             (cx + math.cos(a + 0.9) * s * 0.3, cy + math.sin(a + 0.9) * s * 0.3)]
        c.shade(c.mask(lambda d: d.polygon(p, fill=255)), col, rim=0.15)
    c.shade(c.mask(lambda d: d.ellipse([cx - s * 0.06, cy - s * 0.06, cx + s * 0.06, cy + s * 0.06], fill=255)), (250, 240, 214), rim=0.2)
    c.save(os.path.join(OUT, name + ".png"))


def steam(name, size=256, seed=6):
    """Soft rising steam: a few pale wisps fading upward (on soup pots, griddles and grills)."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    acc = np.zeros((c.h, c.w))
    for i in range(3):
        x = s * (0.3 + 0.2 * i)
        pts = [(x + math.sin(t * 5 + i) * s * 0.06, s * (0.95 - t * 0.85)) for t in [j / 10 for j in range(11)]]
        m = c.mask(lambda d: d.line(pts, fill=255, width=int(s * 0.07), joint="curve"))
        acc = np.maximum(acc, c.blur(m, 6) * (c.yy / s) ** 0.7)
    c.rgb[:] = np.array((250, 248, 244)) / 255.0
    c.a = np.clip(acc * 1.3, 0, 0.85)
    c.save(os.path.join(OUT, name + ".png"))


def sake_wrap(name, crest, band, size=256):
    """The straw-wrapped barrel's printed cover (komodaru), no writing: cream with a big crest and two bands."""
    c = Canvas(size)
    s = c.w
    c.shade(c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255)), (246, 236, 212), rim=0.05)
    for y in (0.08, 0.86):
        c.put(c.mask(lambda d: d.rectangle([0, s * y, s, s * (y + 0.06)], fill=255)), band)
    c.put(c.mask(lambda d: d.ellipse([s * 0.22, s * 0.24, s * 0.78, s * 0.8], fill=255)), crest)
    c.put(c.mask(lambda d: d.polygon([(s * 0.5, s * 0.32), (s * 0.68, s * 0.52), (s * 0.5, s * 0.72), (s * 0.32, s * 0.52)], fill=255)), (246, 236, 212))
    c.put(c.mask(lambda d: d.polygon([(s * 0.5, s * 0.41), (s * 0.59, s * 0.52), (s * 0.5, s * 0.63), (s * 0.41, s * 0.52)], fill=255)), crest)
    c.save(os.path.join(OUT, name + ".png"))


def noren_wave(name, size=512):
    """An indigo noren in three panels with a cream wave (seigaiha) pattern along the bottom and a fish crest."""
    c = Canvas(size)
    s = c.w
    gap = s * 0.02
    pw = (s - gap * 2) / 3
    allm = np.zeros((c.h, c.w))
    for i in range(3):
        x0 = i * (pw + gap)
        m = c.mask(lambda d: d.rounded_rectangle([x0, 0, x0 + pw, s * 0.98], radius=s * 0.02, fill=255))
        c.shade(m, INDIGO, light=(-0.9, -0.3), rim=0.12)
        allm = np.maximum(allm, m)
    r = s * 0.07
    for row in range(4):
        y = s * 0.66 + row * r * 0.75
        for j in range(-1, int(s / (r * 2)) + 2):
            x = j * r * 2 + (r if row % 2 else 0)
            for rr in (r, r * 0.68, r * 0.36):
                arc = c.mask(lambda d: d.arc([x - rr, y - rr, x + rr, y + rr], 180, 360, fill=255, width=int(s * 0.008)))
                c.put(arc * allm, (240, 230, 206))
    cx, cy = s * 0.5, s * 0.3
    c.put(c.mask(lambda d: d.ellipse([cx - s * 0.13, cy - s * 0.07, cx + s * 0.09, cy + s * 0.07], fill=255)) * allm, CREAM)
    c.put(c.mask(lambda d: d.polygon([(cx + s * 0.07, cy), (cx + s * 0.16, cy - s * 0.07), (cx + s * 0.16, cy + s * 0.07)], fill=255)) * allm, CREAM)
    c.put(c.mask(lambda d: d.ellipse([cx - s * 0.1, cy - s * 0.02, cx - s * 0.075, cy + s * 0.005], fill=255)) * allm, INDIGO)
    c.save(os.path.join(OUT, name + ".png"))


def taiyaki_side(name, size=256):
    """One taiyaki on transparency, filling the card (the iron's cakes, the giant sign's faces)."""
    c = Canvas(size)
    taiyaki_fish(c, 0, c.w * 0.17, c.w)
    c.save(os.path.join(OUT, name + ".png"))


STALL_KINDS = ("yakitori", "takoyaki", "sushi", "oden", "taiyaki", "sake", "goldfish", "masks", "flowers", "pottery", "fans", "fortune")
STALL_CARDS = {f"stall_sign_{kind}": (lambda kind=kind: stall_sign(f"stall_sign_{kind}", kind)) for kind in STALL_KINDS}
STALL_CARDS.update({
    "emblem_octopus": lambda: emblem("emblem_octopus", "octopus", ring=(232, 150, 60)),
    "emblem_taiyaki": lambda: emblem("emblem_taiyaki", "taiyaki", ring=(120, 82, 52)),
    "emblem_fortune": lambda: emblem("emblem_fortune", "fortune", ring=(204, 70, 50)),
    "goldfish_school": lambda: goldfish_school("goldfish_school"),
    "taiyaki_side": lambda: taiyaki_side("taiyaki_side"),
    "mask_fox": lambda: festival_mask("mask_fox", "fox"),
    "mask_tengu": lambda: festival_mask("mask_tengu", "tengu"),
    "mask_okame": lambda: festival_mask("mask_okame", "okame"),
    "mask_cat": lambda: festival_mask("mask_cat", "cat"),
    "uchiwa_red": lambda: fan_card("uchiwa_red", (210, 70, 54), "wave"),
    "uchiwa_blue": lambda: fan_card("uchiwa_blue", (70, 96, 160), "goldfish"),
    "uchiwa_white": lambda: fan_card("uchiwa_white", (246, 238, 220), "flower"),
    "sensu_sky": lambda: sensu("sensu_sky"),
    "kite_crane": lambda: kite("kite_crane", "crane"),
    "kite_carp": lambda: kite("kite_carp", "carp"),
    "flower_iris": lambda: flower_card("flower_iris", "iris"),
    "flower_kiku": lambda: flower_card("flower_kiku", "kiku"),
    "flower_asagao": lambda: flower_card("flower_asagao", "asagao"),
    "pinwheel": lambda: pinwheel("pinwheel"),
    "steam_a": lambda: steam("steam_a"),
    "sake_wrap_red": lambda: sake_wrap("sake_wrap_red", (196, 56, 48), (52, 70, 112)),
    "sake_wrap_indigo": lambda: sake_wrap("sake_wrap_indigo", (52, 70, 112), (196, 56, 48)),
    "sake_wrap_green": lambda: sake_wrap("sake_wrap_green", (70, 120, 80), (150, 92, 60)),
    "noren_wave": lambda: noren_wave("noren_wave"),
    "noren_orange": lambda: noren_crest("noren_orange", (226, 128, 60), (170, 86, 40), CREAM),
    "noren_sky": lambda: noren_crest("noren_sky", (120, 170, 204), (84, 128, 166), CREAM),
    "noren_purple": lambda: noren_crest("noren_purple", (120, 90, 150), (86, 62, 112), CREAM),
    "noren_ochre": lambda: noren_crest("noren_ochre", (206, 160, 76), (156, 116, 50), (120, 70, 40)),
})
CARDS.update(STALL_CARDS)




# --- the decoration pieces' cards (tools/blender/decor_objects.py): autumn and blossom crowns, bush flowers, ferns,
# pampas, meadow tufts. Appended; the cards above stay as they are.

def _clear_bottom(c, px=3):
    """Clears the last few rows: a tuft card's opaque bottom row would bleed onto its top edge when the texture
    repeats."""
    c.a[-px * SS:, :] = 0
    c.a[:px * SS, :] = 0


def _leaf_masses(c, rnd, palette):
    """leaves()' three layers of scalloped masses with flicks and dappled sun, on canvas c; returns their mask."""
    back, mid, front, sun = palette
    s = c.w
    layers = [(back, [(0.5, 0.52, 0.34)]), (mid, [(0.38, 0.50, 0.26), (0.62, 0.46, 0.27), (0.5, 0.36, 0.25)]),
              (front, [(0.42, 0.40, 0.18), (0.58, 0.34, 0.17)])]
    union = np.zeros((c.h, c.w))
    for colour, masses in layers:
        for fx, fy, fr in masses:
            jx, jy = rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03)
            m = scallop_blob(c, (fx + jx) * s, (fy + jy) * s, fr * s, rnd.randint(9, 13), rnd)
            under = m * np.clip((c.yy - (fy + 0.05) * s) / (fr * s), 0, 1)
            c.shade(m, colour)
            c.put(c.blur(under, 6) * m * 0.3, tuple(int(v * 0.62) for v in back))
            union = np.maximum(union, m)
    leaf_flicks(c, union, mid, rnd, 60, 0.035 * s)
    for _ in range(12):
        x, y, r = rnd.uniform(0.28, 0.58) * s, rnd.uniform(0.22, 0.42) * s, rnd.uniform(0.012, 0.03) * s
        spot = c.mask(lambda d: d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=255))
        c.put(c.blur(spot, 1.5) * union * 0.7, sun)
    return union


def _star_leaf(c, x, y, r, angle, colour, points=5):
    """A maple leaf: a five-pointed star with rounded lobes and a short stem."""
    pts = []
    for i in range(points * 2):
        a = angle + math.pi * i / points
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    m = c.mask(lambda d: d.polygon(pts, fill=255))
    c.shade(m, colour, rim=0.14)


def _fan_leaf(c, x, y, r, angle, colour):
    """A ginkgo leaf: a little fan with a notch, on a short stem."""
    a0, a1 = math.degrees(angle) - 55, math.degrees(angle) + 55
    m = c.mask(lambda d: d.pieslice([x - r, y - r, x + r, y + r], a0, a1, fill=255))
    nx, ny = x + math.cos(angle) * r, y + math.sin(angle) * r
    notch = c.mask(lambda d: d.ellipse([nx - r * 0.12, ny - r * 0.12, nx + r * 0.12, ny + r * 0.12], fill=255))
    c.shade(np.clip(m - notch, 0, 1), colour, rim=0.12)


def _blossom(c, x, y, r, colour, centre, petals=5, rot=0.0):
    """A round five-petal flower (plum, azalea): petals around a small coloured centre."""
    for i in range(petals):
        a = rot + 2 * math.pi * i / petals
        px, py = x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55
        c.shade(c.mask(lambda d: d.ellipse([px - r * 0.5, py - r * 0.5, px + r * 0.5, py + r * 0.5], fill=255)), colour, rim=0.12)
    c.put(c.mask(lambda d: d.ellipse([x - r * 0.22, y - r * 0.22, x + r * 0.22, y + r * 0.22], fill=255)), centre)


def autumn_leaves(name, seed, palette, kind, accents, size=512):
    """A crown card for the autumn trees: leaves()' masses in autumn colours, maple stars or ginkgo fans scattered
    over the edge and the front so the tree reads as its kind."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    union = _leaf_masses(c, rnd, palette)
    ys, xs = np.nonzero(union > 0.5)
    for i in range(46):
        j = rnd.randrange(len(xs))
        x, y = xs[j], ys[j]
        col = accents[i % len(accents)]
        r = s * rnd.uniform(0.035, 0.055)
        if kind == "maple":
            _star_leaf(c, x, y, r, rnd.uniform(0, 6.28), col)
        elif kind == "ginkgo":
            _fan_leaf(c, x, y, r, rnd.uniform(-2.6, -0.5), col)
    c.save(os.path.join(OUT, name + ".png"))


def flowering_leaves(name, seed, palette, flowers, count, size=512, centre=(250, 226, 120), petal=0.05):
    """A bush card covered in round flowers (azalea): green masses with many five-petal flowers on top."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    union = _leaf_masses(c, rnd, palette)
    ys, xs = np.nonzero(union > 0.5)
    for i in range(count):
        j = rnd.randrange(len(xs))
        _blossom(c, xs[j], ys[j], s * petal * rnd.uniform(0.8, 1.2), flowers[i % len(flowers)], centre, rot=rnd.uniform(0, 6.28))
    c.save(os.path.join(OUT, name + ".png"))


def plum_twigs(name, seed, size=512):
    """Plum blossom (ume) before its leaves: dark zigzag twigs spreading from the middle, crowded with white-pink
    round flowers and a few deep pink buds (a crown card, like the sakura's)."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    twig = (92, 62, 56)
    tips = []
    for i in range(9):
        x, y = s * 0.5 + rnd.uniform(-0.05, 0.05) * s, s * 0.55
        pts = [(x, y)]
        a = 2 * math.pi * i / 9 + rnd.uniform(-0.2, 0.2)
        for step in range(4):
            a += rnd.uniform(-0.5, 0.5)
            x, y = x + math.cos(a) * s * 0.085, y + math.sin(a) * s * 0.085
            pts.append((x, y))
        tips += pts[1:]
        c.put(c.mask(lambda d: d.line(pts, fill=255, width=int(s * 0.018), joint="curve")), twig)
    cols = [(252, 244, 244), (250, 222, 230), (244, 196, 210), (255, 250, 246)]
    for i in range(120):
        x, y = rnd.choice(tips)
        x += rnd.gauss(0, s * 0.035)
        y += rnd.gauss(0, s * 0.035)
        if i % 10 == 0:
            r = s * 0.022
            c.shade(c.mask(lambda d: d.ellipse([x - r, y - r, x + r, y + r], fill=255)), (214, 86, 112), rim=0.15)
        else:
            _blossom(c, x, y, s * rnd.uniform(0.05, 0.065), rnd.choice(cols), (226, 120, 120), rot=rnd.uniform(0, 6.28))
    c.save(os.path.join(OUT, name + ".png"))


def hydrangea(name, seed, heads, size=512):
    """A hydrangea clump (ajisai): broad green leaves below, round heads of tiny four-petal florets on top, each head
    lighter on its top left."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    for i in range(10):
        a = math.pi * (0.05 + 0.9 * i / 9) + rnd.uniform(-0.1, 0.1)
        x, y = s * 0.5 + math.cos(a) * s * 0.28, s * 0.62 + math.sin(a) * s * 0.18
        w, h = s * 0.15, s * 0.085
        leaf = Image.new("L", (c.w, c.h), 0)
        ImageDraw.Draw(leaf).ellipse([x - w, y - h, x + w, y + h], fill=255)
        leaf = leaf.rotate(-math.degrees(a), center=(x, y), resample=Image.BILINEAR)
        c.shade(np.asarray(leaf).astype(np.float64) / 255.0, [LEAF_BACK, LEAF_MID, LEAF_FRONT][i % 3], rim=0.18)
    for (hx, hy, hr) in ((0.32, 0.42, 0.2), (0.66, 0.38, 0.21), (0.5, 0.58, 0.19), (0.5, 0.24, 0.16)):
        hx, hy, hr = hx * s, hy * s, hr * s
        head = c.mask(lambda d: d.ellipse([hx - hr, hy - hr * 0.9, hx + hr, hy + hr * 0.9], fill=255))
        col = rnd.choice(heads)
        c.shade(head, tuple(int(v * 0.86) for v in col), rim=0.25)
        for _ in range(42):
            a, rr = rnd.uniform(0, 6.28), hr * math.sqrt(rnd.random()) * 0.92
            fx, fy = hx + math.cos(a) * rr, hy + math.sin(a) * rr * 0.9
            lit = 1.0 + 0.18 * ((hx - fx) + (hy - fy)) / hr
            fc = tuple(int(min(255, v * lit)) for v in rnd.choice(heads))
            f = s * 0.022
            for k_ in range(4):
                b = k_ * math.pi / 2 + 0.4
                px, py = fx + math.cos(b) * f * 0.7, fy + math.sin(b) * f * 0.7
                c.put(c.mask(lambda d: d.ellipse([px - f * 0.6, py - f * 0.6, px + f * 0.6, py + f * 0.6], fill=255)), fc)
            c.put(c.mask(lambda d: d.ellipse([fx - f * 0.25, fy - f * 0.25, fx + f * 0.25, fy + f * 0.25], fill=255)), (250, 246, 236))
    c.save(os.path.join(OUT, name + ".png"))


def cosmos(name, seed, size=256):
    """Cosmos: thin stems, feathery leaves, eight-petal flowers in pink, white and magenta with yellow centres."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    heads = []
    for i in range(7):
        x0 = s * rnd.uniform(0.35, 0.65)
        x1, y1 = s * rnd.uniform(0.12, 0.88), s * rnd.uniform(0.12, 0.5)
        pts = [(x0, s), ((x0 + x1) / 2 + rnd.uniform(-0.05, 0.05) * s, (s + y1) / 2), (x1, y1)]
        c.put(c.mask(lambda d: d.line(pts, fill=255, width=int(s * 0.012), joint="curve")), (104, 150, 80))
        for f in (0.45, 0.7):
            bx, by = pts[1][0] * f + pts[0][0] * (1 - f), pts[1][1] * f + pts[0][1] * (1 - f)
            for side in (-1, 1):
                c.put(c.mask(lambda d: d.line([(bx, by), (bx + side * s * 0.07, by - s * 0.05)], fill=255, width=int(s * 0.01))), (120, 170, 90))
        heads.append((x1, y1))
    cols = [(240, 150, 186), (252, 240, 240), (206, 70, 130), (246, 186, 206)]
    for i, (x, y) in enumerate(heads):
        r = s * rnd.uniform(0.07, 0.09)
        col = cols[i % len(cols)]
        for k_ in range(8):
            a = k_ * math.pi / 4 + rnd.uniform(-0.1, 0.1)
            px, py = x + math.cos(a) * r * 0.62, y + math.sin(a) * r * 0.62
            c.shade(c.mask(lambda d: d.ellipse([px - r * 0.42, py - r * 0.42, px + r * 0.42, py + r * 0.42], fill=255)), col, rim=0.12)
        c.shade(c.mask(lambda d: d.ellipse([x - r * 0.28, y - r * 0.28, x + r * 0.28, y + r * 0.28], fill=255)), (240, 196, 70), rim=0.2)
    _clear_bottom(c)
    c.save(os.path.join(OUT, name + ".png"))


def fern(name, seed, size=256):
    """A fern clump: arching fronds fanning from the base, each a midrib with paired rounded leaflets."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    greens = [(84, 140, 72), (108, 162, 82), (132, 184, 94)]
    for i in range(9):
        a = -math.pi / 2 + (i - 4) * 0.3 + rnd.uniform(-0.08, 0.08)
        length = s * rnd.uniform(0.62, 0.86)
        col = greens[i % 3]
        bend = 0.5 * (i - 4) / 4
        for j in range(20):
            t = j / 19
            ang = a + bend * t * t
            x = s * 0.5 + math.cos(a) * length * t + math.cos(ang) * 0
            y = s * 0.98 + math.sin(a) * length * t + bend * t * t * s * 0.25
            w = s * 0.12 * (1 - t * 0.75)
            for side in (-1, 1):
                b = ang + side * 1.2
                px, py = x + math.cos(b) * w * 0.6, y + math.sin(b) * w * 0.6
                c.shade(c.mask(lambda d: d.ellipse([px - w * 0.55, py - w * 0.3, px + w * 0.55, py + w * 0.3], fill=255)), col, rim=0.12)
    _clear_bottom(c)
    c.save(os.path.join(OUT, name + ".png"))


def pampas(name, seed, size=256):
    """Pampas / susuki grass: long arching blades and soft cream plumes nodding at the top."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    for i in range(22):
        x = s * rnd.gauss(0.5, 0.1)
        lean = rnd.uniform(-0.3, 0.3) * s
        top = (x + lean, s * rnd.uniform(0.25, 0.6))
        mid = (x + lean * 0.35, (s + top[1]) / 2)
        c.put(c.mask(lambda d: d.line([(x, s), mid, top], fill=255, width=int(s * 0.018), joint="curve")),
              rnd.choice([(118, 160, 84), (146, 180, 96), (170, 176, 96)]))
    for i in range(6):
        x = s * (0.3 + 0.08 * i + rnd.uniform(-0.03, 0.03))
        tx, ty = x + rnd.uniform(-0.12, 0.12) * s, s * rnd.uniform(0.04, 0.16)
        c.put(c.mask(lambda d: d.line([(x, s), (tx, ty + s * 0.2)], fill=255, width=int(s * 0.01))), (150, 150, 100))
        for j in range(16):
            t = j / 15
            px, py = tx + (rnd.uniform(-1, 1) * 0.03 + 0.04 * t) * s, ty + t * s * 0.24
            r = s * 0.035 * (1 - t * 0.5)
            c.shade(c.mask(lambda d: d.ellipse([px - r * 0.6, py - r, px + r * 0.6, py + r], fill=255)),
                    rnd.choice([(244, 232, 204), (236, 220, 186), (250, 242, 222)]), rim=0.1)
    _clear_bottom(c)
    c.save(os.path.join(OUT, name + ".png"))


def meadow(name, seed, size=256):
    """A grass tuft dotted with tiny meadow flowers (white, yellow, pink): the grass ground tile's tufts."""
    rnd = random.Random(seed)
    c = Canvas(size)
    s = c.w
    greens = [LEAF_MID, LEAF_FRONT, (160, 196, 108)]
    for i in range(22):
        x = s * rnd.gauss(0.5, 0.15)
        h = s * rnd.uniform(0.3, 0.6) * (1.0 - abs(x / s - 0.5) * 0.9)
        lean = rnd.uniform(-0.12, 0.12) * s
        w = s * rnd.uniform(0.07, 0.1)
        tip = (x + lean, s - h)
        poly = [(x - w / 2, s), (x + lean * 0.5 - w * 0.4, s - h / 2), tip, (x + lean * 0.5 + w * 0.4, s - h / 2), (x + w / 2, s)]
        c.shade(c.mask(lambda d: d.polygon(poly, fill=255)), rnd.choice(greens), light=(-0.4, -0.9), rim=0.08)
    cols = [(252, 248, 236), (246, 210, 80), (240, 160, 186)]
    for i in range(9):
        x, y = s * rnd.uniform(0.2, 0.8), s * rnd.uniform(0.5, 0.78)
        c.put(c.mask(lambda d: d.line([(x, y), (x + rnd.uniform(-8, 8), s)], fill=255, width=int(s * 0.008))), (110, 150, 80))
        _blossom(c, x, y, s * 0.05, cols[i % 3], (240, 190, 70), rot=rnd.uniform(0, 6.28))
    _clear_bottom(c)
    c.save(os.path.join(OUT, name + ".png"))


DECOR_CARDS = {
    "maple_a": lambda: autumn_leaves("maple_a", 201, ((150, 40, 34), (196, 64, 42), (226, 102, 52), (246, 170, 90)), "maple",
                                     [(214, 58, 40), (236, 120, 50), (190, 40, 36)]),
    "maple_b": lambda: autumn_leaves("maple_b", 203, ((176, 70, 36), (220, 112, 48), (240, 152, 62), (250, 200, 110)), "maple",
                                     [(244, 140, 50), (220, 80, 40), (248, 186, 72)]),
    "ginkgo_a": lambda: autumn_leaves("ginkgo_a", 211, ((176, 128, 40), (214, 168, 54), (240, 200, 76), (252, 232, 140)), "ginkgo",
                                      [(246, 206, 70), (230, 178, 50), (252, 224, 110)]),
    "persimmon_a": lambda: leaves("persimmon_a", 221, palette=((96, 104, 52), (140, 134, 60), (190, 156, 70), (232, 196, 110))),
    "plum_a": lambda: plum_twigs("plum_a", 231),
    "azalea_a": lambda: flowering_leaves("azalea_a", 241, ((60, 104, 56), (80, 128, 64), (106, 152, 76), (160, 192, 104)),
                                         [(236, 104, 150), (246, 140, 176), (222, 80, 132), (250, 176, 200)], 70),
    "hydrangea_a": lambda: hydrangea("hydrangea_a", 251, [(108, 140, 220), (140, 120, 210), (120, 170, 226), (176, 150, 222)]),
    "hydrangea_b": lambda: hydrangea("hydrangea_b", 253, [(232, 140, 180), (196, 140, 214), (244, 176, 200), (214, 120, 170)]),
    "hedge_a": lambda: leaves("hedge_a", 261, palette=((58, 104, 60), (80, 134, 70), (112, 164, 86), (172, 204, 118))),
    "flower_cosmos": lambda: cosmos("flower_cosmos", 271),
    "fern_a": lambda: fern("fern_a", 281),
    "pampas_a": lambda: pampas("pampas_a", 291),
    "meadow_a": lambda: meadow("meadow_a", 301),
}
CARDS.update(DECOR_CARDS)


# --- polish-03 #27: the land office's sign and the painted map board on its front ----------------------------------

def sign_land(name, size=256):
    """The land office's sign, no writing: a little field map (four plots, one green with a vermilion seal), a
    surveyor's measuring rod across it, on cream paper in a dark frame."""
    c = Canvas(size)
    s = c.w
    frame = c.mask(lambda d: d.rectangle([0, 0, s, s], fill=255))
    c.shade(frame, (92, 60, 40), rim=0.05)
    paper = c.mask(lambda d: d.rectangle([s * 0.07, s * 0.07, s * 0.93, s * 0.93], fill=255))
    c.shade(paper, (250, 240, 214), light=(-0.5, -0.8), rim=0.06)
    plots = [((0.16, 0.18, 0.48, 0.48), (156, 196, 112)), ((0.52, 0.18, 0.84, 0.48), (236, 214, 150)),
             ((0.16, 0.52, 0.48, 0.82), (236, 214, 150)), ((0.52, 0.52, 0.84, 0.82), (210, 196, 160))]
    for (x0, y0, x1, y1), col in plots:
        m = c.mask(lambda d, b=(x0, y0, x1, y1): d.rectangle([s * b[0], s * b[1], s * b[2], s * b[3]], fill=255))
        c.shade(m, col, rim=0.12)
        edge = c.mask(lambda d, b=(x0, y0, x1, y1): d.rectangle([s * b[0], s * b[1], s * b[2], s * b[3]], outline=255, width=int(s * 0.014)))
        c.put(edge, (88, 58, 40))
    seal = c.mask(lambda d: d.ellipse([s * 0.24, s * 0.26, s * 0.40, s * 0.42], fill=255))
    c.put(seal, VERMILION)
    rod = c.mask(lambda d: d.line([(s * 0.14, s * 0.88), (s * 0.88, s * 0.12)], fill=255, width=int(s * 0.03)))
    c.put(rod, (196, 70, 52))
    for t in (0.25, 0.45, 0.65):
        tick = c.mask(lambda d, t=t: d.line([(s * (0.14 + 0.74 * t), s * (0.88 - 0.76 * t)), (s * (0.14 + 0.74 * t) + s * 0.03, s * (0.88 - 0.76 * t) + s * 0.03)],
                                           fill=255, width=int(s * 0.03)))
        c.put(tick, (246, 240, 226))
    c.save(os.path.join(OUT, name + ".png"))


def land_board(name, w=512, h=320):
    """The map board on the land office's front: the market's land painted on washi, the river and the lake in blue,
    green land in patches, plots inked in brown with gold edges, a few vermilion seals on the plots taken, a compass
    rose, framed in dark wood."""
    import random as _r
    rnd = _r.Random(27)
    c = Canvas(max(w, h))
    s = c.w
    sy = h / w
    frame = c.mask(lambda d: d.rectangle([0, 0, s, s * sy], fill=255))
    c.shade(frame, (70, 44, 30), rim=0.04)
    paper = c.mask(lambda d: d.rectangle([s * 0.03, s * 0.03, s * 0.97, s * sy - s * 0.03], fill=255))
    c.shade(paper, (240, 228, 196), light=(-0.5, -0.8), rim=0.05)
    for i in range(14):  # (green land in soft patches)
        x, y = rnd.uniform(0.16, 0.84) * s, rnd.uniform(0.3, 0.72) * s * sy
        r = rnd.uniform(0.05, 0.09) * s
        g = c.mask(lambda d, x=x, y=y, r=r: d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=255))
        c.shade(c.blur(g, 6), (rnd.randint(150, 176), rnd.randint(184, 204), rnd.randint(118, 140)), rim=0.0)
    river = c.mask(lambda d: d.line([(s * 0.5, s * 0.03), (s * 0.46, s * sy * 0.4), (s * 0.54, s * sy * 0.7), (s * 0.5, s * sy - s * 0.03)],
                                    fill=255, width=int(s * 0.05), joint="curve"))
    c.shade(river, (120, 170, 200), rim=0.2)
    lake = c.mask(lambda d: d.ellipse([s * 0.1, s * 0.05, s * 0.42, s * sy * 0.34], fill=255))
    c.shade(lake, (126, 176, 206), rim=0.25)
    plots = [(0.08, 0.42, 0.36, 0.86), (0.58, 0.1, 0.9, 0.42), (0.6, 0.5, 0.92, 0.9), (0.16, 0.06, 0.4, 0.3)]
    for i, (x0, y0, x1, y1) in enumerate(plots):
        b = [s * x0, s * sy * y0, s * x1, s * sy * y1]
        edge = c.mask(lambda d, b=b: d.rectangle(b, outline=255, width=int(s * 0.008)))
        c.put(edge, (96, 62, 40) if i else (64, 120, 60))
        if i in (0, 2):
            cx, cy = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
            seal = c.mask(lambda d, cx=cx, cy=cy: d.ellipse([cx - s * 0.03, cy - s * 0.03, cx + s * 0.03, cy + s * 0.03], fill=255))
            c.put(seal, VERMILION)
    cx, cy, r = s * 0.88, s * sy * 0.82, s * 0.05  # (the compass rose)
    rose = c.mask(lambda d: d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=int(s * 0.006)))
    c.put(rose, (96, 62, 40))
    needle = c.mask(lambda d: d.polygon([(cx, cy - r * 0.9), (cx - r * 0.25, cy), (cx, cy + r * 0.9), (cx + r * 0.25, cy)], fill=255))
    c.put(needle, (176, 64, 56))
    from PIL import Image as _Im
    c.save(os.path.join(OUT, name + ".png"))
    full = _Im.open(os.path.join(OUT, name + ".png"))  # (saved square: cut to the board's shape)
    full.crop((0, 0, full.width, int(full.width * sy))).save(os.path.join(OUT, name + ".png"))


CARDS.update({"sign_land": lambda: sign_land("sign_land"), "land_board": lambda: land_board("land_board")})


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(CARDS)
    for key in wanted:
        CARDS[key]()
