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


if __name__ == "__main__":
    leafclump()
    blossomclump()
    needleclump()
    willowstrand()
