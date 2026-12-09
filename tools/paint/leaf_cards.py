#!/usr/bin/env python3
"""Paints the trees' leaf-cluster cards (the owner, 8 Dec: trees like a painted reference: crowns of many soft clumps,
each a mass of small pointed leaves, sunny on top, deep blue-green underneath; D95). The cards are painted in light
greys: the tree's vertex colours give the hue (the sun-to-shade gradient), the card gives the leaf shapes, their
light halves and the soft shade between them. Painted at 2x and scaled down.

  python3 tools/paint/leaf_cards.py
Writes assets/textures/cards/{leafclump_a, blossomclump_a, needleclump_a, willowstrand_a}.png.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/textures/cards"
SS = 2


def leaf_poly(cx, cy, length, width, angle, n=18):
    """A pointed leaf (two arcs meeting at a sharp tip and a rounder base), along `angle` from its base at (cx, cy)."""
    pts = []
    ca, sa = math.cos(angle), math.sin(angle)
    for side in (1, -1):
        rng = range(n + 1) if side == 1 else range(n, -1, -1)
        for i in rng:
            t = i / n
            w = width * 0.5 * math.sin(math.pi * t) ** 0.8 * (1.0 - 0.25 * t)
            x, y = t * length, side * w
            pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return pts


def mask_of(size, poly):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return np.asarray(m, dtype=np.float32) / 255.0


class Card:
    def __init__(self, w, h=None):
        self.w, self.h = w * SS, (h or w) * SS
        self.rgb = np.zeros((self.h, self.w), dtype=np.float32)
        self.a = np.zeros((self.h, self.w), dtype=np.float32)

    def shadow(self, m, strength=0.35, blur=6):
        """The soft shade a leaf throws on what is under it (painted depth, not an outline)."""
        img = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(blur * SS))
        s = np.asarray(img, dtype=np.float32) / 255.0
        self.rgb *= 1.0 - strength * s * (self.a > 0)

    def paint(self, m, value):
        """Lay a shape: value is a per-pixel brightness array (or a number)."""
        self.rgb = self.rgb * (1 - m) + value * m
        self.a = np.maximum(self.a, m)

    def save(self, name):
        rgb = np.clip(self.rgb, 0, 1)
        warm = np.stack([rgb * 1.0, rgb * 0.99, rgb * 0.95], axis=-1)  # (a touch warm: never a cold grey)
        img = np.dstack([warm, self.a])
        out = Image.fromarray((img * 255).astype(np.uint8)).resize((self.w // SS, self.h // SS), Image.LANCZOS)
        os.makedirs(OUT, exist_ok=True)
        out.save(os.path.join(OUT, name + ".png"))
        print("wrote", name)


def leaf_value(size, poly_base, length, angle, light, half=True):
    """A leaf's shading: lighter towards its tip, one half lighter (the midrib's crease), a darker rim."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    bx, by = poly_base
    ca, sa = math.cos(angle), math.sin(angle)
    along = ((xx - bx) * ca + (yy - by) * sa) / length
    across = -(xx - bx) * sa + (yy - by) * ca
    v = light * (0.86 + 0.18 * np.clip(along, 0, 1))
    if half:
        up = 1.0 if math.sin(angle) < 0.2 else -1.0  # (the half facing the sun is lighter)
        v = v * np.where(across * up < 0, 1.06, 0.9)
    return v


def edge_dark(m, amount=0.16, blur=3):
    img = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur * SS))
    inner = np.asarray(img, dtype=np.float32) / 255.0
    return 1.0 - amount * np.clip(1.0 - inner * 1.6, 0, 1)


def leafclump(seed=7):
    """A soft round clump of ~50 small pointed leaves (the reference's leaf masses): leaves round the rim point out and
    droop a little, the ones in the middle and on top come last (in front) and lighter; the edge is all leaf tips."""
    rnd = random.Random(seed)
    c = Card(512)
    s = c.w
    leaves = []
    for i in range(150):
        r = 0.33 * math.sqrt(rnd.random())
        a = rnd.uniform(0, 2 * math.pi)
        mx, my = s / 2 + math.cos(a) * r * s, s / 2 + math.sin(a) * r * s * 0.9
        out = math.atan2(my - s / 2, mx - s / 2) if r > 0.05 else rnd.uniform(0, 2 * math.pi)
        ang = out + rnd.uniform(-0.6, 0.6)
        ang += 0.3 * math.cos(ang)  # (a little droop: tips lean down)
        L = s * rnd.uniform(0.11, 0.15)
        x, y = mx - math.cos(ang) * L * 0.45, my - math.sin(ang) * L * 0.45  # (its base, so the leaf sits on its spot)
        top = 0.5 - (my / s - 0.5) * 1.6  # (0 low .. 1 high)
        light = 0.68 + 0.28 * max(0.0, min(1.0, top)) + 0.06 * rnd.random()
        leaves.append((r, x, y, L, L * rnd.uniform(0.5, 0.6), ang, light))
    leaves.sort(key=lambda e: -e[0] + 0.1 * (e[2] / s))  # (rim first, centre last: the middle in front)
    for (_, x, y, L, W, a, light) in leaves:
        poly = leaf_poly(x, y, L, W, a)
        m = mask_of(s, poly)
        if c.a.any():
            c.shadow(m, 0.26, 4)
        c.paint(m, leaf_value(s, (x, y), L, a, light) * edge_dark(m, 0.12, 2))
    c.save("leafclump_a")


def blossomclump(seed=11):
    """A cluster of five-petal blossoms with a few leaves peeking out: petals near white, deeper centres."""
    rnd = random.Random(seed)
    c = Card(512)
    s = c.w
    for i in range(3):  # (a few leaves behind)
        a = rnd.uniform(0, 2 * math.pi)
        x, y = s / 2 + math.cos(a) * s * 0.12, s / 2 + math.sin(a) * s * 0.12
        poly = leaf_poly(x, y, s * 0.3, s * 0.13, a)
        m = mask_of(s, poly)
        c.paint(m, leaf_value(s, (x, y), s * 0.3, a, 0.78) * edge_dark(m))
    flowers = []
    for i in range(22):
        a, r = rnd.uniform(0, 2 * math.pi), s * 0.3 * math.sqrt(rnd.random())
        flowers.append((s / 2 + math.cos(a) * r, s / 2 + math.sin(a) * r * 0.9, s * rnd.uniform(0.075, 0.1)))
    flowers.sort(key=lambda f: f[1])  # (back to front: the lower ones in front)
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    for (fx, fy, fr) in flowers:
        m = np.zeros((s, s), dtype=np.float32)
        rot = rnd.uniform(0, 2 * math.pi)
        for k in range(5):
            pa = rot + k * 2 * math.pi / 5
            px, py = fx + math.cos(pa) * fr * 0.62, fy + math.sin(pa) * fr * 0.62
            d = ((xx - px) ** 2 + (yy - py) ** 2) / (fr * 0.55) ** 2
            m = np.maximum(m, (d < 1.0).astype(np.float32))
        m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32) / 255.0
        c.shadow(m, 0.25, 4)
        d0 = np.sqrt((xx - fx) ** 2 + (yy - fy) ** 2) / fr
        v = 0.9 + 0.1 * np.clip(-(yy - fy) / fr, -1, 1)
        v = v * np.where(d0 < 0.28, 0.72, 1.0)  # (the deeper centre)
        c.paint(m, v * edge_dark(m, 0.12, 2))
    c.save("blossomclump_a")


def needleclump(seed=5):
    """A pine's needle tuft: fans of thin needles from a few centres, a soft top-lit mass (niwaki pads)."""
    rnd = random.Random(seed)
    c = Card(512)
    s = c.w
    for tuft in range(7):
        cx, cy = s / 2 + rnd.uniform(-0.16, 0.16) * s, s / 2 + rnd.uniform(-0.1, 0.12) * s
        layer = Image.new("L", (s, s), 0)
        d = ImageDraw.Draw(layer)
        for i in range(90):
            a = rnd.uniform(-math.pi, 0.15) if rnd.random() < 0.8 else rnd.uniform(0, math.pi)
            L = s * rnd.uniform(0.12, 0.22)
            d.line([(cx, cy), (cx + math.cos(a) * L, cy + math.sin(a) * L * 0.8)], fill=255, width=int(5 * SS))
        m = np.asarray(layer.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0
        if c.a.any():
            c.shadow(m, 0.3, 5)
        yy = np.mgrid[0:s, 0:s][0].astype(np.float32)
        v = 0.7 + 0.3 * np.clip((cy - yy) / (s * 0.2), -0.6, 1.0)
        c.paint(m, v * (0.8 + 0.2 * tuft / 6))
    c.save("needleclump_a")


def willowstrand(seed=3):
    """A willow's falling strand: a thin stem hung with small narrow leaves, long and narrow (1:4)."""
    rnd = random.Random(seed)
    c = Card(128, 512)
    w, h = c.w, c.h
    stem = Image.new("L", (w, h), 0)
    ImageDraw.Draw(stem).line([(w / 2, 0), (w / 2 + 4 * SS, h)], fill=255, width=int(2 * SS))
    m = np.asarray(stem, dtype=np.float32) / 255.0
    c.paint(m, 0.55)
    for i in range(26):
        t = (i + 0.5) / 26
        y = t * h * 0.97
        x = w / 2 + 4 * SS * t
        side = 1 if i % 2 else -1
        a = math.pi / 2 - side * rnd.uniform(0.35, 0.6)
        L = w * rnd.uniform(0.38, 0.46) * (1.1 - 0.3 * t)
        layer = Image.new("L", (w, h), 0)
        ImageDraw.Draw(layer).polygon(leaf_poly(x, y, L, L * 0.32, a), fill=255)
        lm = np.asarray(layer, dtype=np.float32) / 255.0
        c.paint(lm, (0.95 - 0.25 * t) * (1.0 if side > 0 else 0.86))
    c.save("willowstrand_a")


def _ragged_radius(rnd):
    """A clump's outline: a circle broken by a few lobes and dents (never a clean disc)."""
    lobes = [(rnd.uniform(0.08, 0.16), rnd.randint(3, 7), rnd.uniform(0, 6.3)) for _ in range(3)]
    return lambda a: 1.0 + sum(amp * math.sin(k * a + ph) for amp, k, ph in lobes)


def _fine_clump(name, seed, count, size_range, rim=0.40, blossoms=0):
    """The soft style's leaf mass (D116): hundreds of small leaves in a ragged clump, each laid over a slightly larger,
    darker copy of itself (the gap and shade between leaves), lighter towards the top, darker deep inside. Drawn with
    PIL per leaf (fast), then a soft inner shade over the whole clump. blossoms: small five-petal flowers on top."""
    rnd = random.Random(seed)
    S = 1024
    val = Image.new("L", (S, S), 0)
    alpha = Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    radius = _ragged_radius(rnd)
    leaves = []
    for _ in range(count):
        a = rnd.uniform(0, 2 * math.pi)
        r = rim * radius(a) * math.sqrt(rnd.random()) ** 0.8
        mx, my = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.92
        out = math.atan2(my - S / 2, mx - S / 2) if r > 0.04 else rnd.uniform(0, 2 * math.pi)
        ang = out + rnd.uniform(-0.9, 0.9) + 0.25 * math.cos(out)
        L = S * rnd.uniform(*size_range)
        top = 0.5 - (my / S - 0.5) * 1.7
        light = 0.74 + 0.24 * max(0.0, min(1.0, top)) + rnd.uniform(-0.06, 0.06) - 0.1 * (1 - r / rim)
        leaves.append((r, mx - math.cos(ang) * L * 0.45, my - math.sin(ang) * L * 0.45, L, L * rnd.uniform(0.42, 0.56), ang, light))
    leaves.sort(key=lambda e: -e[0] + 0.15 * (e[2] / S))  # (rim first; the middle and the top in front)
    for (_, x, y, L, W, ang, light) in leaves:
        dv.polygon(leaf_poly(x, y, L * 1.12, W * 1.25, ang, 8), fill=int(255 * max(0.0, light * 0.8)))
        da.polygon(leaf_poly(x, y, L * 1.12, W * 1.25, ang, 8), fill=255)
        dv.polygon(leaf_poly(x, y, L, W, ang, 8), fill=int(255 * min(1.0, light)))
        half = leaf_poly(x, y, L, W, ang, 8)[: 9]  # (one half a shade lighter: the midrib's crease)
        dv.polygon(half + [(x, y)], fill=int(255 * min(1.0, light * 1.08)))
    for _ in range(blossoms):
        a = rnd.uniform(0, 2 * math.pi)
        r = rim * 0.9 * math.sqrt(rnd.random())
        fx, fy = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.92
        fr = S * rnd.uniform(0.026, 0.04)
        rot = rnd.uniform(0, 2 * math.pi)
        for k in range(5):
            pa = rot + k * 2 * math.pi / 5
            px, py = fx + math.cos(pa) * fr * 0.6, fy + math.sin(pa) * fr * 0.6
            box = (px - fr * 0.55, py - fr * 0.55, px + fr * 0.55, py + fr * 0.55)
            dv.ellipse(box, fill=int(255 * rnd.uniform(0.9, 1.0)))
            da.ellipse(box, fill=255)
        dv.ellipse((fx - fr * 0.25, fy - fr * 0.25, fx + fr * 0.25, fy + fr * 0.25), fill=180)
    v = np.asarray(val, dtype=np.float32) / 255.0
    al = np.asarray(alpha, dtype=np.float32) / 255.0
    inner = np.asarray(alpha.filter(ImageFilter.GaussianBlur(40)), dtype=np.float32) / 255.0
    v *= 1.0 - 0.18 * np.clip((inner - 0.55) / 0.45, 0, 1)  # (deep inside the clump: shade)
    rgb = np.stack([v, v * 0.99, v * 0.95], -1)
    img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def _anime_clump(name, seed, count=560, size_range=(0.06, 0.095), rim=0.32):
    """D158, the owner's anime tree reference: a leaf clump that reads as a lit ball. Medium pointed leaves with crisp
    tips round a ragged outline; each leaf's brightness set by where it sits on the ball (sunny upper-left, deep
    lower-right, a soft step between, like cel light); a darker, slightly larger copy under each leaf for the gap
    between them; a few bright little leaves on the lit rim (the painted highlights)."""
    rnd = random.Random(seed)
    S = 1024
    val = Image.new("L", (S, S), 0)
    alpha = Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    radius = _ragged_radius(rnd)
    sun = (-0.62, -0.78)  # (image coords: up and to the left)
    core = [(S / 2 + math.cos(q * math.tau / 64) * rim * 0.82 * radius(q * math.tau / 64) * S,
             S / 2 + math.sin(q * math.tau / 64) * rim * 0.82 * radius(q * math.tau / 64) * S * 0.94) for q in range(64)]
    dv.polygon(core, fill=int(255 * 0.5))  # (a solid core under the leaves: no holes through the clump)
    da.polygon(core, fill=255)
    leaves = []
    for _ in range(count):
        a = rnd.uniform(0, 2 * math.pi)
        rr = math.sqrt(rnd.random()) ** 0.7
        r = rim * radius(a) * rr
        mx, my = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.94
        out = math.atan2(my - S / 2, mx - S / 2) if r > 0.04 else rnd.uniform(0, 2 * math.pi)
        ang = out + rnd.uniform(-0.7, 0.7) + 0.2 * math.cos(out)
        L = S * rnd.uniform(*size_range)
        nx, ny = math.cos(a) * rr, math.sin(a) * rr
        d = nx * sun[0] + ny * sun[1]  # (-1 .. 1: where it faces)
        t = max(0.0, min(1.0, (d + 0.15) / 0.7))
        cel = t * t * (3 - 2 * t)
        light = 0.5 + 0.48 * cel + rnd.uniform(-0.04, 0.04) - 0.08 * (1 - rr)
        leaves.append((r, mx - math.cos(ang) * L * 0.45, my - math.sin(ang) * L * 0.45, L, L * rnd.uniform(0.44, 0.56), ang, light))
    leaves.sort(key=lambda e: -e[0] + 0.12 * (e[2] / S))  # (rim first; the middle and the top in front)
    for (_, x, y, L, W, ang, light) in leaves:
        dv.polygon(leaf_poly(x, y, L * 1.1, W * 1.22, ang, 8), fill=int(255 * max(0.0, light * 0.82)))  # (a soft gap, not an ink line)
        da.polygon(leaf_poly(x, y, L * 1.1, W * 1.22, ang, 8), fill=255)
        dv.polygon(leaf_poly(x, y, L, W, ang, 8), fill=int(255 * min(1.0, light)))
        half = leaf_poly(x, y, L, W, ang, 8)[: 9]
        dv.polygon(half + [(x, y)], fill=int(255 * min(1.0, light * 1.07)))
    for _ in range(26):  # (the painted highlights: small bright leaves on the lit rim)
        a = math.atan2(sun[1], sun[0]) + rnd.uniform(-0.9, 0.9)
        r = rim * radius(a) * rnd.uniform(0.55, 0.95)
        mx, my = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.94
        L = S * rnd.uniform(0.035, 0.055)
        ang = a + rnd.uniform(-0.8, 0.8)
        dv.polygon(leaf_poly(mx, my, L, L * 0.5, ang, 6), fill=255)
        da.polygon(leaf_poly(mx, my, L, L * 0.5, ang, 6), fill=255)
    v = np.asarray(val, dtype=np.float32) / 255.0
    al = np.asarray(alpha, dtype=np.float32) / 255.0
    rgb = np.stack([v, v * 0.99, v * 0.95], -1)
    img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def _serrated_leaf(cx, cy, length, width, angle, teeth=9, n=40):
    """D160, the owner's autumn tree reference: a broad leaf with a pointed tip and a toothed (serrated) edge, from
    its base at (cx, cy) along `angle`. Returns the outline."""
    pts = []
    ca, sa = math.cos(angle), math.sin(angle)
    for side in (1, -1):
        rng = range(n + 1) if side == 1 else range(n, -1, -1)
        for i in rng:
            t = i / n
            w = width * 0.5 * math.sin(math.pi * t ** 0.85) ** 0.9 * (1.0 - 0.35 * t ** 2)
            saw = (t * teeth) % 1.0
            w *= 1.0 + 0.1 * (saw if t > 0.12 else 0.0)  # (the teeth: a saw along the edge)
            x, y = t * length, side * w
            pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return pts


def _bigleaf_clump(name, seed, count=64, size_range=(0.15, 0.22), rim=0.31):
    """D160: a clump of big leaves you can read one by one (the reference's broad leaves): each with a toothed edge,
    a lighter and a darker half (the midrib's fold), a midrib and side veins, its own shade, lit by where it sits on
    the clump (sunny upper-left). A darker slightly larger copy under each leaf separates them. Gaps allowed between
    the outer leaves, like the reference's ragged edge."""
    rnd = random.Random(seed)
    S = 1024
    val = Image.new("L", (S, S), 0)
    alpha = Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    sun = (-0.62, -0.78)
    leaves = []
    for _ in range(count):
        a = rnd.uniform(0, 2 * math.pi)
        rr = math.sqrt(rnd.random()) ** 0.8
        r = rim * rr
        mx, my = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.92
        out = math.atan2(my - S / 2, mx - S / 2) if r > 0.05 else rnd.uniform(0, 2 * math.pi)
        ang = out + rnd.uniform(-0.75, 0.75)
        ang += 0.35 * math.cos(ang)  # (a droop: tips lean down)
        L = S * rnd.uniform(*size_range)
        d = math.cos(a) * rr * sun[0] + math.sin(a) * rr * sun[1]
        t = max(0.0, min(1.0, (d + 0.2) / 0.8))
        light = 0.55 + 0.38 * (t * t * (3 - 2 * t)) + rnd.uniform(-0.12, 0.12) - 0.06 * (1 - rr)
        bx, by = mx - math.cos(ang) * L * 0.5, my - math.sin(ang) * L * 0.5
        leaves.append((r, bx, by, L, L * rnd.uniform(0.55, 0.68), ang, light))
    leaves.sort(key=lambda e: -e[0] + 0.12 * (e[2] / S))  # (rim first; the middle and the top in front)
    for (_, x, y, L, W, ang, light) in leaves:
        under = _serrated_leaf(x, y, L * 1.06, W * 1.14, ang)
        dv.polygon(under, fill=int(255 * max(0.0, light * 0.62)))
        da.polygon(under, fill=255)
        poly = _serrated_leaf(x, y, L, W, ang)
        dv.polygon(poly, fill=int(255 * min(1.0, light)))
        half = poly[: len(poly) // 2] + [(x, y)]
        lighter = math.sin(ang) < 0.2
        dv.polygon(half, fill=int(255 * min(1.0, light * (1.08 if lighter else 0.9))))
        ca, sa = math.cos(ang), math.sin(ang)
        vein = int(255 * max(0.0, light * 0.74))
        tip = (x + ca * L * 0.92, y + sa * L * 0.92)
        dv.line([(x, y), tip], fill=vein, width=max(2, int(L * 0.025)))
        for k in range(1, 5):  # (side veins, angled toward the tip)
            t = k / 5.2
            px, py = x + ca * L * t, y + sa * L * t
            for side in (1, -1):
                va = ang + side * 0.85
                ln = W * 0.42 * (1 - t * 0.6)
                dv.line([(px, py), (px + math.cos(va) * ln, py + math.sin(va) * ln)], fill=vein, width=max(1, int(L * 0.014)))
    v = np.asarray(val, dtype=np.float32) / 255.0
    al = np.asarray(alpha, dtype=np.float32) / 255.0
    rgb = np.stack([v, v * 0.99, v * 0.95], -1)
    img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def _lobed_leaf(cx, cy, length, angle, lobes=3, n=90):
    """D161: a momiji-like leaf (three or five pointed lobes, toothed), its base at (cx, cy), pointing along `angle`."""
    pts = []
    for i in range(n):
        th = -math.pi + 2 * math.pi * i / n  # (round the leaf; 0 = towards the tip)
        k = lobes
        lobe = abs(math.cos(th * k / 2)) ** 3  # (peaks at the lobe tips)
        r = length * (0.32 + 0.68 * lobe) * (0.55 + 0.45 * math.cos(th * 0.5) ** 2)
        r *= 1.0 + 0.05 * ((i * 7) % 3 - 1)  # (teeth)
        if abs(th) > math.pi * 0.86:
            r *= 0.25  # (the notch at the stalk)
        x, y = math.cos(th) * r, math.sin(th) * r
        ca, sa = math.cos(angle), math.sin(angle)
        ox, oy = cx + length * 0.42 * ca, cy + length * 0.42 * sa
        pts.append((ox + x * ca - y * sa, oy + x * sa + y * ca))
    return pts


def leaf_atlas(name="leafatlas_a"):
    """D161, the owner: "a tree with the most detail, realistic": the texture for leaves modelled one by one. A 2x2
    atlas of single leaves pointing up (stalk at the bottom of each cell): two broad toothed leaves, two lobed ones.
    Light greys (the vertex colours give the hue), a lighter and a darker half, a midrib and veins."""
    S = 1024
    val = Image.new("L", (S, S), 0)
    alpha = Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    cell = S // 2
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.95
        up = -math.pi / 2
        L = cell * 0.86
        if q < 3:
            poly = _serrated_leaf(bx, by, L * (1.0 if q < 2 else 0.86), L * (0.62, 0.5, 0.74)[q], up, teeth=11, n=60)
        else:  # (three-pointed: a centre lobe and two shorter side lobes, toothed)
            for side in (-1, 1):
                sp = _serrated_leaf(bx, by - L * 0.12, L * 0.5, L * 0.32, up + side * 0.62, teeth=8, n=40)
                dv.polygon(sp, fill=int(255 * (0.95 if side > 0 else 0.84)))
                da.polygon(sp, fill=255)
            poly = _serrated_leaf(bx, by, L * 0.92, L * 0.46, up, teeth=10, n=60)
        dv.polygon(poly, fill=int(255 * 0.86))
        da.polygon(poly, fill=255)
        right = [pt for pt in poly if pt[0] >= bx]
        if len(right) > 2:
            dv.polygon(right + [(bx, by)], fill=int(255 * 0.95))  # (the lit half of the fold)
        vein = int(255 * 0.68)
        top = min(pt[1] for pt in poly)
        dv.line([(bx, by), (bx, top + 6)], fill=vein, width=5)
        dv.line([(bx, by), (bx, by + cell * 0.04)], fill=int(255 * 0.55), width=7)  # (the stalk)
        da.line([(bx, by), (bx, by + cell * 0.04)], fill=255, width=7)
        for kk in range(1, 7):
            t = kk / 7.5
            py = by - (by - top) * t
            for side in (1, -1):
                ln = cell * 0.22 * (1 - t * 0.7) * (1.2 if q == 2 else 1.0)
                dv.line([(bx, py), (bx + side * ln, py - ln * 0.75)], fill=vein, width=3)
        # (only inside the leaf: clip the veins with the alpha)
    v = np.asarray(val, dtype=np.float32) / 255.0
    al = np.asarray(alpha, dtype=np.float32) / 255.0
    edge = np.asarray(alpha.filter(ImageFilter.GaussianBlur(4)), dtype=np.float32) / 255.0
    v *= 1.0 - 0.18 * np.clip(1.0 - edge * 1.4, 0, 1)  # (a darker rim)
    rgb = np.stack([v, v * 0.99, v * 0.95], -1)
    img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def _atlas_save(name, val, alpha, rim=0.16):
    v = np.asarray(val, dtype=np.float32) / 255.0
    al = np.asarray(alpha, dtype=np.float32) / 255.0
    edge = np.asarray(alpha.filter(ImageFilter.GaussianBlur(4)), dtype=np.float32) / 255.0
    v *= 1.0 - rim * np.clip(1.0 - edge * 1.4, 0, 1)
    rgb = np.stack([v, v * 0.99, v * 0.95], -1)
    img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def ginkgo_atlas(name="leafatlas_ginkgo"):
    """D162: ginkgo fans (2x2, stalk at the bottom of each cell): a fan with a notch at the top, a wavy rim and veins
    radiating from the stalk; one cell a pair of fans."""
    S, cell = 1024, 512
    val, alpha = Image.new("L", (S, S), 0), Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    rnd = random.Random(5)
    def fan(bx, by, L, ang, spread=1.0):
        pts = [(bx, by)]
        n = 40
        for i in range(n + 1):
            t = i / n
            th = ang + (-0.95 + 1.9 * t) * spread
            r = L * (1.0 + 0.04 * math.sin(t * 40)) * (0.82 if abs(t - 0.5) < 0.05 else 1.0)  # (wavy; the notch)
            pts.append((bx + math.cos(th) * r * 0.55 + math.cos(ang) * L * 0.42, by + math.sin(th) * r * 0.55 + math.sin(ang) * L * 0.42))
        dv.line([(bx, by), (bx + math.cos(ang) * L * 0.42, by + math.sin(ang) * L * 0.42)], fill=140, width=7)
        da.line([(bx, by), (bx + math.cos(ang) * L * 0.42, by + math.sin(ang) * L * 0.42)], fill=255, width=7)
        dv.polygon(pts[1:] + [(bx + math.cos(ang) * L * 0.42, by + math.sin(ang) * L * 0.42)], fill=int(255 * 0.9))
        da.polygon(pts[1:] + [(bx + math.cos(ang) * L * 0.42, by + math.sin(ang) * L * 0.42)], fill=255)
        cx, cy = bx + math.cos(ang) * L * 0.42, by + math.sin(ang) * L * 0.42
        for i in range(12):
            th = ang + (-0.85 + 1.7 * i / 11) * spread
            dv.line([(cx, cy), (cx + math.cos(th) * L * 0.5, cy + math.sin(th) * L * 0.5)], fill=int(255 * 0.78), width=3)
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        if q < 3:
            fan(bx, by, cell * (0.9, 0.8, 0.85)[q], -math.pi / 2, (1.0, 0.85, 1.1)[q])
        else:
            fan(bx, by, cell * 0.62, -math.pi / 2 - 0.5)
            fan(bx, by, cell * 0.62, -math.pi / 2 + 0.5)
    _atlas_save(name, val, alpha)


def blossom_atlas(name="leafatlas_blossom"):
    """D162: cherry / plum blossom clusters (2x2): five-petal flowers with notched petals and a darker eye, three to
    five in a bunch on a short stalk; one cell a single open flower."""
    S, cell = 1024, 512
    val, alpha = Image.new("L", (S, S), 0), Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    rnd = random.Random(8)
    def flower(fx, fy, fr, light):
        rot = rnd.uniform(0, 2 * math.pi)
        for kk in range(5):
            pa = rot + kk * 2 * math.pi / 5
            px, py = fx + math.cos(pa) * fr * 0.55, fy + math.sin(pa) * fr * 0.55
            pr = fr * 0.5
            dv.ellipse((px - pr, py - pr, px + pr, py + pr), fill=int(255 * light * rnd.uniform(0.92, 1.0)))
            da.ellipse((px - pr, py - pr, px + pr, py + pr), fill=255)
            nx, ny = fx + math.cos(pa) * fr * 1.02, fy + math.sin(pa) * fr * 1.02  # (the notch at the petal's tip)
            dv.ellipse((nx - fr * 0.1, ny - fr * 0.1, nx + fr * 0.1, ny + fr * 0.1), fill=0)
            da.ellipse((nx - fr * 0.1, ny - fr * 0.1, nx + fr * 0.1, ny + fr * 0.1), fill=0)
        dv.ellipse((fx - fr * 0.28, fy - fr * 0.28, fx + fr * 0.28, fy + fr * 0.28), fill=int(255 * light * 0.62))
        for kk in range(7):
            a = kk * 2 * math.pi / 7
            dv.line([(fx, fy), (fx + math.cos(a) * fr * 0.42, fy + math.sin(a) * fr * 0.42)], fill=int(255 * 0.5), width=3)
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        dv.line([(bx, by), (bx, by - cell * 0.3)], fill=110, width=8)
        da.line([(bx, by), (bx, by - cell * 0.3)], fill=255, width=8)
        if q == 3:
            flower(bx, oy + cell * 0.45, cell * 0.36, 0.98)
            continue
        n = (5, 4, 3)[q]
        for kk in range(n):
            fx = bx + rnd.uniform(-0.26, 0.26) * cell
            fy = oy + cell * rnd.uniform(0.2, 0.62)
            flower(fx, fy, cell * rnd.uniform(0.15, 0.2), rnd.uniform(0.86, 1.0))
    _atlas_save(name, val, alpha, rim=0.1)


def needle_atlas(name="leafatlas_needle"):
    """D162: pine needle tufts (2x2): thirty-odd fine needles fanning up from a short shoot, lighter tips."""
    S, cell = 1024, 512
    val, alpha = Image.new("L", (S, S), 0), Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    rnd = random.Random(12)
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        top = (bx, by - cell * 0.35)
        dv.line([(bx, by), top], fill=100, width=10)
        da.line([(bx, by), top], fill=255, width=10)
        for i in range(46):
            a = -math.pi / 2 + rnd.uniform(-0.95, 0.95)
            st = (bx, by - cell * rnd.uniform(0.15, 0.4))
            L = cell * rnd.uniform(0.35, 0.58)
            en = (st[0] + math.cos(a) * L, st[1] + math.sin(a) * L)
            light = rnd.uniform(0.72, 1.0)
            dv.line([st, en], fill=int(255 * light), width=5)
            da.line([st, en], fill=255, width=5)
    _atlas_save(name, val, alpha, rim=0.05)


def willow_atlas(name="leafatlas_willow"):
    """D162: willow leaves (2x2): long narrow pointed leaves, one, two or three to a cell, a midrib each."""
    S, cell = 1024, 512
    val, alpha = Image.new("L", (S, S), 0), Image.new("L", (S, S), 0)
    dv, da = ImageDraw.Draw(val), ImageDraw.Draw(alpha)
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        angs = ([-math.pi / 2], [-math.pi / 2 - 0.2, -math.pi / 2 + 0.2], [-math.pi / 2 - 0.3, -math.pi / 2, -math.pi / 2 + 0.3], [-math.pi / 2 + 0.12])[q]
        for j, a in enumerate(angs):
            poly = _serrated_leaf(bx, by, cell * 0.92, cell * 0.2, a, teeth=20, n=40)
            dv.polygon(poly, fill=int(255 * (0.9 if j % 2 == 0 else 0.82)))
            da.polygon(poly, fill=255)
            dv.line([(bx, by), (bx + math.cos(a) * cell * 0.85, by + math.sin(a) * cell * 0.85)], fill=int(255 * 0.7), width=3)
    _atlas_save(name, val, alpha)


def lawn(name="lawn_a", seed=31):
    """D168, the owner: "full 100% grass, no space, in the realistic tree style": a tileable lawn seen from above (1.5 m
    a tile, 1024 px): deep shade between the blades, some twelve thousand short blades in mixed greens, each tapering
    to a sunlit yellow-green tip with a darker half along its midrib, now and then a clover leaf. Drawn wrapped so
    the edges meet. Written to assets/textures/ground/."""
    rnd = random.Random(seed)
    S = 1024
    img = Image.new("RGB", (S, S), (34, 58, 22))
    d = ImageDraw.Draw(img)
    for _ in range(9000):  # (the shade below: darker short strokes)
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        a = rnd.uniform(0, 2 * math.pi)
        L = rnd.uniform(20, 45)
        c = (rnd.randint(30, 48), rnd.randint(56, 78), rnd.randint(18, 30))
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                d.line([(x + ox, y + oy), (x + ox + math.cos(a) * L, y + oy + math.sin(a) * L)], fill=c, width=4)
    greens = [(70, 118, 34), (88, 136, 40), (104, 150, 46), (62, 104, 34), (120, 160, 56), (134, 150, 60)]
    for _ in range(12000):
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        a = rnd.uniform(0, 2 * math.pi)
        L = rnd.uniform(34, 72)
        w = rnd.uniform(4, 7)
        base = rnd.choice(greens)
        tip = tuple(min(255, int(v * 1.35 + (18 if i == 0 else 10 if i == 1 else 0))) for i, v in enumerate(base))
        dark = tuple(int(v * 0.55) for v in base)
        ca, sa = math.cos(a), math.sin(a)
        nx, ny = -sa, ca
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                bx, by = x + ox, y + oy
                if bx < -80 or by < -80 or bx > S + 80 or by > S + 80:
                    continue
                pts = [(bx + nx * w / 2, by + ny * w / 2), (bx + ca * L, by + sa * L), (bx - nx * w / 2, by - ny * w / 2)]
                d.polygon(pts, fill=dark)  # (its shade, a little wider)
                pts = [(bx + nx * w * 0.42, by + ny * w * 0.42), (bx + ca * L * 0.96, by + sa * L * 0.96), (bx - nx * w * 0.42, by - ny * w * 0.42)]
                d.polygon(pts, fill=base)
                d.polygon([(bx, by), (bx + ca * L * 0.96, by + sa * L * 0.96), (bx + nx * w * 0.42, by + ny * w * 0.42)], fill=tuple(int(v * 0.86) for v in base))
                d.line([(bx + ca * L * 0.55, by + sa * L * 0.55), (bx + ca * L * 0.95, by + sa * L * 0.95)], fill=tip, width=2)
    for _ in range(140):  # (clover)
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        for k in range(3):
            aa = k * 2 * math.pi / 3 + rnd.uniform(-0.2, 0.2)
            cx, cy = x + math.cos(aa) * 7, y + math.sin(aa) * 7
            for ox in (-S, 0, S):
                for oy in (-S, 0, S):
                    d.ellipse((cx + ox - 7, cy + oy - 7, cx + ox + 7, cy + oy + 7), fill=(58, 104, 40))
    os.makedirs("assets/textures/ground", exist_ok=True)
    img.save(os.path.join("assets/textures/ground", name + ".png"))
    print("wrote", name)


def _colour_save(name, img, alpha):
    """Saves a full-colour atlas (the flowers carry their own colours; the vertex colours only shade them)."""
    a = np.asarray(alpha, dtype=np.float32) / 255.0
    edge = np.asarray(alpha.filter(ImageFilter.GaussianBlur(3)), dtype=np.float32) / 255.0
    rgb = np.asarray(img, dtype=np.float32) / 255.0
    rgb *= (1.0 - 0.14 * np.clip(1.0 - edge * 1.4, 0, 1))[..., None]
    out = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    out.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def _shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def flower_atlases():
    """D169, the realistic flowers (2x2 atlases, stalk at the bottom of each cell, full colour):
    leafatlas_hydrangea (mounds of four-petal florets: blue, lilac, blue-violet, mauve), leafatlas_azalea (five-petal
    trumpets with freckles and stamens), leafatlas_cosmos (eight notched petals round a yellow eye; a bud),
    leafatlas_iris (the flower: three falls with a yellow signal and three standards; sword leaves)."""
    S, cell = 1024, 512
    rnd = random.Random(44)

    # hydrangea
    img, al = Image.new("RGB", (S, S), (0, 0, 0)), Image.new("L", (S, S), 0)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(al)
    hues = [[(108, 140, 214), (128, 160, 226), (92, 124, 200)], [(170, 140, 214), (188, 160, 226), (150, 124, 200)],
            [(120, 130, 220), (160, 140, 220), (100, 150, 214)], [(206, 150, 196), (220, 170, 206), (190, 130, 184)]]
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        d.line([(bx, by), (bx, oy + cell * 0.55)], fill=(70, 104, 50), width=10)
        da.line([(bx, by), (bx, oy + cell * 0.55)], fill=255, width=10)
        for _ in range(16):
            fx, fy = bx + rnd.uniform(-0.3, 0.3) * cell, oy + cell * rnd.uniform(0.18, 0.62)
            fr = cell * rnd.uniform(0.07, 0.1)
            col = rnd.choice(hues[q])
            rot = rnd.uniform(0, math.pi / 2)
            for kk in range(4):
                pa = rot + kk * math.pi / 2
                px, py = fx + math.cos(pa) * fr * 0.55, fy + math.sin(pa) * fr * 0.55
                pr = fr * 0.52
                d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=_shade(col, rnd.uniform(0.9, 1.08)), outline=_shade(col, 0.72))
                da.ellipse((px - pr, py - pr, px + pr, py + pr), fill=255)
            d.ellipse((fx - fr * 0.14, fy - fr * 0.14, fx + fr * 0.14, fy + fr * 0.14), fill=_shade(col, 0.6))
    _colour_save("leafatlas_hydrangea", img, al)

    # azalea
    img, al = Image.new("RGB", (S, S), (0, 0, 0)), Image.new("L", (S, S), 0)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(al)
    pinks = [(232, 92, 140), (240, 120, 160), (246, 160, 190), (226, 80, 128)]
    def azalea(fx, fy, fr, col):
        rot = -math.pi / 2
        for kk in range(5):
            pa = rot + kk * 2 * math.pi / 5
            px, py = fx + math.cos(pa) * fr * 0.55, fy + math.sin(pa) * fr * 0.55
            pr = fr * 0.56
            d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=_shade(col, 1.0 if kk else 1.06), outline=_shade(col, 0.78))
            da.ellipse((px - pr, py - pr, px + pr, py + pr), fill=255)
            if kk == 0:
                for _ in range(9):
                    sx, sy = px + rnd.uniform(-0.3, 0.3) * fr, py + rnd.uniform(-0.1, 0.35) * fr
                    d.ellipse((sx - 4, sy - 4, sx + 4, sy + 4), fill=_shade(col, 0.55))
        d.ellipse((fx - fr * 0.28, fy - fr * 0.28, fx + fr * 0.28, fy + fr * 0.28), fill=(250, 220, 228))
        for kk in range(6):
            a = math.pi / 2 + (kk - 2.5) * 0.18
            ex, ey = fx + math.cos(a) * fr * 0.95, fy - math.sin(a) * fr * 0.95
            d.line([(fx, fy), (ex, ey)], fill=_shade(col, 0.8), width=3)
            d.ellipse((ex - 5, ey - 5, ex + 5, ey + 5), fill=(120, 60, 50))
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        d.line([(bx, by), (bx, oy + cell * 0.7)], fill=(70, 100, 50), width=8)
        da.line([(bx, by), (bx, oy + cell * 0.7)], fill=255, width=8)
        if q < 3:
            azalea(bx, oy + cell * 0.42, cell * 0.33, pinks[q])
        else:
            azalea(bx - cell * 0.18, oy + cell * 0.36, cell * 0.24, pinks[3])
            azalea(bx + cell * 0.18, oy + cell * 0.5, cell * 0.24, pinks[1])
    _colour_save("leafatlas_azalea", img, al)

    # cosmos
    img, al = Image.new("RGB", (S, S), (0, 0, 0)), Image.new("L", (S, S), 0)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(al)
    cols = [(240, 140, 180), (248, 226, 236), (214, 70, 140), (240, 150, 190)]
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        d.line([(bx, by), (bx, oy + cell * 0.5)], fill=(80, 120, 52), width=7)
        da.line([(bx, by), (bx, oy + cell * 0.5)], fill=255, width=7)
        fx, fy, fr = bx, oy + cell * 0.38, cell * 0.34
        col = cols[q]
        if q == 3:  # (a bud)
            d.ellipse((fx - fr * 0.25, fy - fr * 0.1, fx + fr * 0.25, fy + fr * 0.55), fill=col, outline=_shade(col, 0.75))
            da.ellipse((fx - fr * 0.25, fy - fr * 0.1, fx + fr * 0.25, fy + fr * 0.55), fill=255)
            continue
        for kk in range(8):
            pa = kk * 2 * math.pi / 8 + 0.2
            ca, sa = math.cos(pa), math.sin(pa)
            nx, ny = -sa, ca
            w = fr * 0.22
            pts = [(fx + nx * w * 0.4, fy + ny * w * 0.4), (fx + ca * fr + nx * w, fy + sa * fr + ny * w),
                   (fx + ca * fr * 0.9, fy + sa * fr * 0.9), (fx + ca * fr - nx * w, fy + sa * fr - ny * w), (fx - nx * w * 0.4, fy - ny * w * 0.4)]
            d.polygon(pts, fill=_shade(col, rnd.uniform(0.92, 1.05)), outline=_shade(col, 0.8))
            da.polygon(pts, fill=255)
            d.line([(fx, fy), (fx + ca * fr * 0.8, fy + sa * fr * 0.8)], fill=_shade(col, 0.86), width=2)
        d.ellipse((fx - fr * 0.2, fy - fr * 0.2, fx + fr * 0.2, fy + fr * 0.2), fill=(240, 196, 50), outline=(200, 140, 30))
        da.ellipse((fx - fr * 0.2, fy - fr * 0.2, fx + fr * 0.2, fy + fr * 0.2), fill=255)
        for _ in range(30):
            sx, sy = fx + rnd.uniform(-0.15, 0.15) * fr, fy + rnd.uniform(-0.15, 0.15) * fr
            d.ellipse((sx - 3, sy - 3, sx + 3, sy + 3), fill=(210, 150, 30))
    _colour_save("leafatlas_cosmos", img, al)

    # iris
    img, al = Image.new("RGB", (S, S), (0, 0, 0)), Image.new("L", (S, S), 0)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(al)
    for q in range(4):
        ox, oy = (q % 2) * cell, (q // 2) * cell
        bx, by = ox + cell / 2, oy + cell * 0.97
        if q >= 2:  # (sword leaves)
            for j, a in enumerate((-math.pi / 2 - 0.12, -math.pi / 2 + 0.06, -math.pi / 2 + 0.2)[: 2 + (q == 3)]):
                poly = _serrated_leaf(bx, by, cell * 0.95, cell * 0.12, a, teeth=1, n=30)
                d.polygon(poly, fill=(74, 122, 58) if j % 2 == 0 else (90, 140, 66))
                da.polygon(poly, fill=255)
                d.line([(bx, by), (bx + math.cos(a) * cell * 0.9, by + math.sin(a) * cell * 0.9)], fill=(60, 100, 48), width=3)
            continue
        d.line([(bx, by), (bx, oy + cell * 0.5)], fill=(80, 120, 60), width=8)
        da.line([(bx, by), (bx, oy + cell * 0.5)], fill=255, width=8)
        fx, fy, fr = bx, oy + cell * 0.4, cell * 0.36
        purple = (110, 70, 190) if q == 0 else (150, 100, 210)
        for kk, a in enumerate((math.pi / 2 + 1.2, math.pi / 2, math.pi / 2 - 1.2)):  # (the falls, hanging)
            ex, ey = fx + math.cos(a) * fr * 0.55, fy + math.sin(a) * fr * 0.55
            d.ellipse((ex - fr * 0.3, ey - fr * 0.42, ex + fr * 0.3, ey + fr * 0.42), fill=purple, outline=_shade(purple, 0.7))
            da.ellipse((ex - fr * 0.3, ey - fr * 0.42, ex + fr * 0.3, ey + fr * 0.42), fill=255)
            d.ellipse((ex - fr * 0.07, ey - fr * 0.2, ex + fr * 0.07, ey + fr * 0.05), fill=(246, 200, 60))
        for a in (-math.pi / 2 - 0.5, -math.pi / 2, -math.pi / 2 + 0.5):  # (the standards, upright)
            ex, ey = fx + math.cos(a) * fr * 0.45, fy + math.sin(a) * fr * 0.45
            c2 = _shade(purple, 1.15)
            d.ellipse((ex - fr * 0.17, ey - fr * 0.32, ex + fr * 0.17, ey + fr * 0.32), fill=c2, outline=_shade(purple, 0.8))
            da.ellipse((ex - fr * 0.17, ey - fr * 0.32, ex + fr * 0.17, ey + fr * 0.32), fill=255)
    _colour_save("leafatlas_iris", img, al)


def leaf_vein(name="leafvein_a"):
    """D170, realistic crops: the detail painted over each modelled crop leaf (opaque, light greys, mapped across the
    leaf u 0..1 and along it v 0 base .. 1 tip, the tip at the top of the image): a light midrib, seven pairs of side
    veins sweeping toward the tip, one half a little darker (the fold), a soft darker rim, a faint mottle. Its mean is
    near white: it multiplies the leaf's painted vertex colours."""
    W, H = 256, 512
    rnd = random.Random(70)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u = xx / (W - 1)
    v = 1.0 - yy / (H - 1)
    val = np.where(u < 0.5, 0.84, 0.92).astype(np.float32)
    val *= 1.0 - 0.16 * np.clip((np.abs(u - 0.5) - 0.38) / 0.12, 0, 1)  # (the rim)
    img = Image.fromarray((np.clip(val, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    d.line([(W / 2, H), (W / 2, 0)], fill=255, width=7)
    for kk in range(7):
        t = 0.1 + kk * 0.12
        y0 = H * (1 - t)
        for side in (-1, 1):
            pts = []
            for j in range(9):
                f = j / 8
                x = W / 2 + side * f * W * 0.46
                y = y0 - f * H * 0.13 - f * f * H * 0.03
                pts.append((x, y))
            d.line(pts, fill=242 if side < 0 else 255, width=3)
    arr = np.asarray(img, dtype=np.float32) / 255.0
    noise = np.asarray(Image.effect_noise((W // 8, H // 8), 40).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255.0
    arr *= 0.95 + 0.06 * (noise - 0.5)
    rgb = np.stack([arr, arr, arr * 0.97], -1)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def cabbage_leaf(name="cabbageleaf_a"):
    """D170, a realistic cabbage leaf's detail (opaque light greys over the leaf's vertex colours; u across, v base ..
    tip with the tip at the top): a thick pale midrib, pale veins branching out and up to the rim and forking, the
    leaf between them mottled with the puckers' shade, paler towards its base."""
    W = H = 512
    rnd = random.Random(71)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    v = 1.0 - yy / (H - 1)
    noise = np.asarray(Image.effect_noise((W // 12, H // 12), 60).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255.0
    val = (0.66 + 0.14 * noise + 0.12 * np.clip(0.3 - v, 0, 0.3) / 0.3).astype(np.float32)  # (D171: veins stand out more)
    img = Image.fromarray((np.clip(val, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for w, y0, y1 in ((22, H, H * 0.55), (14, H * 0.55, H * 0.2), (7, H * 0.2, 0)):
        d.line([(W / 2, y0), (W / 2, y1)], fill=250, width=int(w))
    def vein(x, y, ang, L, w, depth):
        pts = [(x, y)]
        for j in range(1, 9):
            f = j / 8
            a = ang + 0.25 * f * (1 if math.cos(ang) > 0 else -1) * -1
            x2, y2 = x + math.cos(a) * L * f, y + math.sin(a) * L * f
            pts.append((x2, y2))
        d.line(pts, fill=244, width=max(1, int(w)))
        if depth > 0:
            for f in (0.45, 0.75):
                bx, by = pts[int(f * 8)]
                for side in (-1, 1):
                    vein(bx, by, ang + side * 0.6, L * 0.4, w * 0.55, depth - 1)
    for kk in range(6):
        y = H * (0.88 - kk * 0.13)
        for side in (-1, 1):
            ang = -math.pi / 2 + side * (1.05 - kk * 0.06)
            vein(W / 2, y, ang, W * 0.5, 7 - kk * 0.6, 1)
    arr = np.asarray(img, dtype=np.float32) / 255.0
    rgb = np.stack([arr, arr, arr * 0.97], -1)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def thatch_fringe(name="thatch_fringe"):
    """D179: the loose straw hanging at a thatched roof's eave: hundreds of fine strands, golden-brown, a little
    ragged at their lower ends, denser at the top (2:1, the top edge on the eave). Full colour; written also as
    _soft."""
    rnd = random.Random(91)
    W, H = 1024, 512
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(2600):
        x = rnd.uniform(-20, W + 20)
        L = H * rnd.uniform(0.35, 0.95) * (1.0 if rnd.random() < 0.7 else 0.6)
        a = math.pi / 2 + rnd.uniform(-0.12, 0.12)
        c = rnd.choice([(176, 140, 84), (160, 124, 74), (196, 160, 98), (140, 110, 70), (186, 152, 96)])
        c = tuple(int(v * rnd.uniform(0.85, 1.1)) for v in c)
        d.line([(x, 0), (x + math.cos(a) * L, math.sin(a) * L)], fill=c + (255,), width=int(rnd.uniform(2, 5)))
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    img.save(os.path.join(OUT, name + "_soft.png"))
    print("wrote", name)


def lotus_pad(name="lotuspad_a"):
    """D181, a lotus pad's face (opaque light greys over its vertex colours; u, v across the round pad, its centre at
    the middle): veins radiating from the centre and forking towards the rim, a pale navel, a soft waxy mottle."""
    S = 512
    rnd = random.Random(81)
    noise = np.asarray(Image.effect_noise((S // 10, S // 10), 50).resize((S, S), Image.BICUBIC), dtype=np.float32) / 255.0
    img = Image.fromarray((np.clip(0.82 + 0.1 * (noise - 0.5), 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    c = S / 2
    for k in range(22):
        a = k * 2 * math.pi / 22 + rnd.uniform(-0.05, 0.05)
        pts = [(c, c)]
        for j in range(1, 10):
            f = j / 9
            aa = a + 0.08 * math.sin(f * 5 + k)
            pts.append((c + math.cos(aa) * f * S * 0.5, c + math.sin(aa) * f * S * 0.5))
        d.line(pts, fill=246, width=4)
        for f in (0.55, 0.78):
            bx, by = pts[int(f * 9)]
            for sd in (-1, 1):
                aa = a + sd * 0.35
                d.line([(bx, by), (bx + math.cos(aa) * S * 0.12, by + math.sin(aa) * S * 0.12)], fill=238, width=2)
    d.ellipse((c - 14, c - 14, c + 14, c + 14), fill=252)
    img.convert("RGB").save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def waterweed(name="waterweed_a"):
    """D181: underwater weed for a pond's bed: long wavy ribbon fronds in dark and olive greens rising from the bottom
    of the card (full colour, cut out; also _soft)."""
    rnd = random.Random(82)
    W, H = 512, 1024
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(26):
        x = rnd.uniform(60, W - 60)
        L = H * rnd.uniform(0.5, 0.95)
        ph = rnd.uniform(0, 6.3)
        col = rnd.choice([(46, 92, 48), (60, 108, 52), (78, 118, 56), (38, 80, 50)])
        prev = (x, H)
        for j in range(1, 30):
            f = j / 29
            nx = x + math.sin(f * 7 + ph) * 22 * f
            ny = H - L * f
            w = int(max(2, 12 * (1 - f * 0.8)))
            d.line([prev, (nx, ny)], fill=col + (255,), width=w)
            prev = (nx, ny)
    img.save(os.path.join(OUT, name + ".png"))
    img.save(os.path.join(OUT, name + "_soft.png"))
    print("wrote", name)


def bamboo_soft(seed=31):
    """Bamboo leaves for the soft style (D116): sprays of long narrow leaves fanning down from thin twigs, in greens
    from deep to sunlit (a coloured card, like the painted bamboo_a)."""
    rnd = random.Random(seed)
    S = 1024
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    greens = [(52, 86, 40), (74, 112, 48), (98, 136, 58), (132, 160, 70), (160, 178, 84)]
    sprays = []
    for _ in range(34):
        a = rnd.uniform(0, 2 * math.pi)
        r = 0.3 * math.sqrt(rnd.random())
        sprays.append((S / 2 + math.cos(a) * r * S, S * 0.42 + math.sin(a) * r * S * 0.8))
    sprays.sort(key=lambda p: p[1])
    for (sx, sy) in sprays:
        base = rnd.uniform(-0.5, 0.5) + math.pi / 2  # (hanging down)
        top = 0.5 - (sy / S - 0.45) * 1.8
        for k in range(rnd.randint(4, 7)):
            ang = base + rnd.uniform(-1.1, 1.1)
            L = S * rnd.uniform(0.09, 0.14)
            shade = max(0, min(len(greens) - 1, int(top * 3 + rnd.uniform(0, 2))))
            d.polygon(leaf_poly(sx, sy, L * 1.06, L * 0.2, ang, 8), fill=(28, 46, 24, 255))
            d.polygon(leaf_poly(sx, sy, L, L * 0.16, ang, 8), fill=greens[shade] + (255,))
        d.line((sx, sy - S * 0.03, sx, sy), fill=(70, 80, 40, 255), width=3)
    img = img.resize((512, 512), Image.LANCZOS)
    img.save(os.path.join(OUT, "bamboo_a_soft.png"))
    print("wrote bamboo_a_soft")


def _coloured(name, size, draw):
    S = size * 2
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw(ImageDraw.Draw(img), S)
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def grass_soft(seed=41):
    """A tuft of many thin blades, dark at the foot and sunlit at the tips (D117)."""
    rnd = random.Random(seed)

    def draw(d, S):
        for i in range(70):
            x0 = S / 2 + rnd.gauss(0, S * 0.09)
            lean = rnd.uniform(-0.45, 0.45)
            h = S * rnd.uniform(0.45, 0.9)
            w = S * rnd.uniform(0.012, 0.022)
            tone = rnd.random()
            base = (int(46 + 20 * tone), int(70 + 24 * tone), int(30 + 10 * tone), 255)
            tip = (int(120 + 50 * tone), int(150 + 40 * tone), int(60 + 20 * tone), 255)
            steps = 6
            for k in range(steps):
                t0, t1 = k / steps, (k + 1) / steps
                y0, y1 = S - t0 * h, S - t1 * h
                xa = x0 + lean * h * t0 ** 1.6
                xb = x0 + lean * h * t1 ** 1.6
                wa, wb = w * (1 - t0), w * (1 - t1)
                col = tuple(int(base[c] + (tip[c] - base[c]) * t1) for c in range(3)) + (255,)
                d.polygon([(xa - wa, y0), (xa + wa, y0), (xb + wb, y1), (xb - wb, y1)], fill=col)
    _coloured("grass_tuft_soft", 256, draw)


def flower_bush_soft(name, seed, petals, floret=0.018, count=120):
    """A bush of small leaves under many small florets (hydrangea and azalea, D117)."""
    rnd = random.Random(seed)

    def draw(d, S):
        radius = _ragged_radius(rnd)
        for i in range(380):
            a = rnd.uniform(0, 2 * math.pi)
            r = 0.4 * radius(a) * math.sqrt(rnd.random())
            x, y = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.9
            L = S * rnd.uniform(0.04, 0.065)
            g = rnd.uniform(0.7, 1.15) * (0.75 + 0.4 * (1 - y / S))
            d.polygon(leaf_poly(x, y, L, L * 0.5, rnd.uniform(0, 6.3), 8), fill=(int(52 * g), int(88 * g), int(42 * g), 255))
        for i in range(count):
            a = rnd.uniform(0, 2 * math.pi)
            r = 0.34 * radius(a) * math.sqrt(rnd.random())
            cx, cy = S / 2 + math.cos(a) * r * S, S / 2 + math.sin(a) * r * S * 0.9 - S * 0.03
            base = rnd.choice(petals)
            for k in range(rnd.randint(5, 9)):  # (a head of tiny florets)
                fx, fy = cx + rnd.gauss(0, S * 0.018), cy + rnd.gauss(0, S * 0.016)
                fr = S * floret * rnd.uniform(0.7, 1.2)
                v = rnd.uniform(0.8, 1.1) * (0.85 + 0.3 * (1 - fy / S))
                d.ellipse((fx - fr, fy - fr, fx + fr, fy + fr), fill=tuple(min(255, int(c * v)) for c in base) + (255,))
    _coloured(name, 512, draw)


def soft_cards():
    """The soft style's cards (D116): used instead of the painted ones when ToonMaterials.soft_world is on."""
    _bigleaf_clump("leafclump_a_soft", 21)  # (D160: big readable leaves; D158 was: the anime tree reference's lit leaf ball; was _fine_clump's 700 tiny leaves)
    _fine_clump("blossomclump_a_soft", 22, 260, (0.04, 0.06), blossoms=110)
    bamboo_soft()
    grass_soft()
    flower_bush_soft("hydrangea_a_soft", 51, [(120, 140, 214), (150, 130, 210), (104, 150, 220)], count=65)
    flower_bush_soft("hydrangea_b_soft", 52, [(220, 150, 190), (200, 130, 186), (232, 176, 206)], count=65)
    flower_bush_soft("azalea_a_soft", 53, [(226, 96, 128), (240, 130, 150), (214, 80, 112)], floret=0.022, count=55)


if __name__ == "__main__":
    import sys
    if "--pond" in sys.argv:
        lotus_pad()
        waterweed()
        raise SystemExit
    if "--thatch" in sys.argv:
        thatch_fringe()
        raise SystemExit
    if "--vein" in sys.argv:
        leaf_vein()
        cabbage_leaf()
        raise SystemExit
    if "--flowers" in sys.argv:
        flower_atlases()
        raise SystemExit
    if "--lawn" in sys.argv:
        lawn()
        raise SystemExit
    if "--atlas" in sys.argv:
        leaf_atlas()
        ginkgo_atlas()
        blossom_atlas()
        needle_atlas()
        willow_atlas()
        raise SystemExit
    if "--anime" in sys.argv:
        _bigleaf_clump("leafclump_a_soft", 21)
        raise SystemExit
    if "--soft" in sys.argv:
        soft_cards()
        raise SystemExit
    leafclump()
    blossomclump()
    needleclump()
    willowstrand()
