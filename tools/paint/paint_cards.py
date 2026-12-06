#!/usr/bin/env python3
"""Paints HIBI Market's card textures in code (docs/art-bible.md): leaves,
crops and cloth are painted 2D cards, never modelled balls.

The look follows Hibi Town's painting kit (tools/art_pass_3/paint_lib.py in
its repo): shapes lit warm from the top left, a darker soft edge so they read
round, a cool soft shade underneath, and a thin outline in a darker tone of
the colour beside it (never black). Painted at 2x and scaled down (smooth).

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
LEAF_LINE = (52, 90, 58)
DAIKON = (118, 172, 86)
DAIKON_LINE = (58, 98, 52)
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

    def save(self, path, line=LEAF_LINE, width=2.2):
        """Outlines the whole picture in `line` (a darker tone, never black), then saves at 1x."""
        solid = Image.fromarray((np.clip(self.a * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8))
        grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(width * SS * 2) | 1))).astype(np.float64) / 255.0
        ring = np.clip(grown - self.a, 0, 1)
        rgb = self.rgb * (1 - ring[..., None]) + (np.array(line) / 255.0) * ring[..., None]
        a = np.maximum(self.a, ring)
        # Premultiplied-safe edge: colour under transparent pixels = the line colour (no dark fringes).
        rgb = np.where(a[..., None] > 0.01, rgb, np.array(line) / 255.0)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8))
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


def leaves(name, seed, size=512):
    """A leaf cluster card for a tree crown: back, middle and sunlit front
    masses, flicks at the edge, dappled sun spots."""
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
    c.save(os.path.join(OUT, name + ".png"), line=DAIKON_LINE, width=2.0)


def noren(name, size=512):
    """A shop curtain (noren): indigo cloth in three panels with a cream family
    crest (a simple circle and leaf, no writing) and a soft fold shading."""
    c = Canvas(size)
    s = c.w
    panels = 3
    gap = s * 0.02
    pw = (s - gap * (panels - 1)) / panels
    for i in range(panels):
        x0 = i * (pw + gap)
        m = c.mask(lambda d: d.rounded_rectangle([x0, 0, x0 + pw, s * 0.98], radius=s * 0.02, fill=255))
        c.shade(m, INDIGO, light=(-0.9, -0.3), rim=0.12)
        # folds: soft vertical darker bands
        for f in range(3):
            fx = x0 + pw * (0.25 + 0.25 * f)
            band = np.exp(-((c.xx - fx) / (pw * 0.06)) ** 2) * m
            c.put(band * 0.18, INDIGO_LINE)
    # the crest across the middle panels: a cream ring with a leaf inside
    cx, cy, r = s * 0.5, s * 0.48, s * 0.17
    ring = c.mask(lambda d: d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=int(s * 0.03)))
    c.put(ring * (c.a > 0.5), CREAM)
    leaf = c.mask(lambda d: d.polygon([(cx, cy - r * 0.62), (cx + r * 0.42, cy + r * 0.05), (cx, cy + r * 0.62), (cx - r * 0.42, cy + r * 0.05)], fill=255))
    c.put(leaf * (c.a > 0.5), CREAM)
    rib = c.mask(lambda d: d.line([(cx, cy - r * 0.55), (cx, cy + r * 0.55)], fill=255, width=int(s * 0.012)))
    c.put(rib * (c.a > 0.5), INDIGO)
    c.save(os.path.join(OUT, name + ".png"), line=INDIGO_LINE, width=1.6)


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
    c.save(os.path.join(OUT, name + ".png"), line=(84, 132, 72), width=0.9)


WILLOW = [(122, 164, 82), (156, 192, 98), (192, 214, 122)]
WILLOW_LINE = (70, 104, 56)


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
    c.save(os.path.join(OUT, name + ".png"), line=WILLOW_LINE, width=0.7)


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
    c.save(os.path.join(OUT, name + ".png"), line=(98, 64, 40), width=1.2)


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
    c.save(os.path.join(OUT, name + ".png"), line=(88, 56, 36), width=1.0)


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
    # the male villager: thick straight brows, small bright eyes, a wide warm smile
    "male": {"eye_w": 0.06, "eye_h": 0.075, "eye_y": 0.44, "eye_x": 0.2, "iris": (52, 36, 32), "brow": (34, 28, 30),
             "brow_w": 0.05, "brow_y": 0.3, "lashes": False, "blush": (240, 150, 140), "blush_w": 0.09, "mouth": (150, 70, 62),
             "smile": 0.17, "lips": False},
    # the female customer: large warm-brown eyes with lashes, soft brows, rosy cheeks, small red lips
    "female": {"eye_w": 0.085, "eye_h": 0.105, "eye_y": 0.45, "eye_x": 0.2, "iris": (110, 62, 44), "brow": (52, 40, 44),
               "brow_w": 0.016, "brow_y": 0.29, "lashes": True, "blush": (246, 150, 150), "blush_w": 0.12,
               "mouth": (214, 72, 78), "smile": 0.09, "lips": True},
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
            oval([cx - ew * 0.75, cy - eh * 0.8, cx - ew * 0.05, cy - eh * 0.15], SHINE)
            oval([cx + ew * 0.25, cy + eh * 0.3, cx + ew * 0.6, cy + eh * 0.62], SHINE)
            if st["lashes"]:
                arc([cx - ew * 1.15, cy - eh * 1.15, cx + ew * 1.15, cy + eh * 0.9], 190, 350, 0.018, EYE)
                tip = (cx + side * ew * 1.1, cy - eh * 0.35)
                c.put(c.mask(lambda d: d.line([(tip[0] * s, tip[1] * s), ((tip[0] + side * 0.03) * s, (tip[1] - 0.03) * s)],
                                              fill=255, width=max(2, int(s * 0.012)))), EYE)
        by = st["brow_y"] + (-0.04 if e == "surprised" else 0.0)
        tilt = 0.03 if e == "worried" else 0.0
        if st["brow_w"] > 0.03:  # thick straight brows (male)
            # friendly: the inner ends a touch higher than the outer ones (inner-low reads stern)
            c.put(c.mask(lambda d: d.polygon([((cx - side * 0.09) * s, (by - 0.01 - tilt) * s), ((cx + side * 0.08) * s, (by + 0.01 + tilt) * s),
                                              ((cx + side * 0.08) * s, (by + 0.01 + st["brow_w"] * 0.8 + tilt) * s), ((cx - side * 0.09) * s, (by - 0.01 + st["brow_w"] - tilt) * s)],
                                             fill=255)), st["brow"])
        else:
            arc([cx - 0.08, by, cx + 0.08, by + 0.07], 200, 340, st["brow_w"], st["brow"])
    w = st["smile"]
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



CARDS = {
    "leaves_a": lambda: leaves("leaves_a", 11),
    "leaves_b": lambda: leaves("leaves_b", 23),
    "leaves_c": lambda: leaves("leaves_c", 37),
    "daikon": lambda: daikon("daikon", 5),
    "noren_indigo": lambda: noren("noren_indigo"),
    "grass_tuft": lambda: grass_blades("grass_tuft", 3),
    "ichimatsu": lambda: ichimatsu("ichimatsu"),
    "willow_a": lambda: willow_strands("willow_a", 41),
    "willow_b": lambda: willow_strands("willow_b", 43),
    "face_kitsune_placeholder": lambda: face_atlas("face_kitsune_placeholder", "fox"),
    "face_male": lambda: styled_atlas("face_male", "male"),
    "face_female": lambda: styled_atlas("face_female", "female"),
    "pattern_sakura": lambda: pattern("sakura", "sakura"),
    "pattern_kiku": lambda: pattern("kiku", "kiku", seed=8),
    "pattern_gold": lambda: pattern("gold", "gold", seed=3),
    "sign_dango": lambda: sign_dango("sign_dango"),
}

if __name__ == "__main__":
    wanted = sys.argv[1:] or list(CARDS)
    for key in wanted:
        CARDS[key]()
