#!/usr/bin/env python3
"""D781 (the owner: "redraw the map: make it look like a real painting by a professional artist"): the world map as an
old Japanese painted map (ezu), painted in layers like watercolour and sumi ink on washi paper, with the game's own
painted pictures (trees, the farm's buildings, the market's shops and homes, boats) set into it so the map and the
places match.

  python3 tools/paint/paint_ezu_map.py            -> assets/ui/art/map/ezu_world_painted.png (2400 x 1500)

Layers, back to front: washi paper (fibres, warm stains) · the sea (graded wash, wave strokes) and the island · the
mountains (ink-wash ranges, far ones paler, fading into mist; ridges brushed) · the lake and the river (blue wash,
darker pooled edges, inked banks) · the farm's patchwork of paddies · the forest's ground wash · the town's ground ·
roads (dotted, red-brown) · the pictures (each warmed toward the paper, a soft shadow under it) · gold kasumi clouds ·
the title cartouche and the red seal · a last pass of paper grain and an aged edge. Positions are shares of the map,
matching WorldMap.PINS.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ITEMS = os.path.join(ROOT, "assets", "ui", "art", "items")
OUT = os.environ.get("EZU_OUT", os.path.join(ROOT, "assets", "ui", "art", "map", "ezu_world_painted.png"))
BRUSH = os.path.join(ROOT, "assets", "fonts", "sign", "YujiSyuku-Regular.ttf")
W, H = 2400, 1500
RNG = np.random.default_rng(1215)


# --- helpers -------------------------------------------------------------------------------------------------------------

def P(x, y):
    """A share of the map to pixels."""
    return (x * W, y * H)


def value_noise(cells, octaves=4, seed=0):
    rng = np.random.default_rng(seed)
    out = np.zeros((H, W), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        c = max(2, int(cells * (2 ** o)))
        grid = rng.random((max(2, int(c * H / W)), c)).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8), "L").resize((W, H), Image.BICUBIC)
        out += np.asarray(img, np.float32) / 255.0 * amp
        total += amp
        amp *= 0.5
    return out / total


def blur(a, r):
    img = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(r))
    return np.asarray(img, np.float32) / 255.0


def mask_from(draw_fn, soft=2.0):
    img = Image.new("L", (W, H), 0)
    draw_fn(ImageDraw.Draw(img))
    if soft > 0:
        img = img.filter(ImageFilter.GaussianBlur(soft))
    return np.asarray(img, np.float32) / 255.0


def wash(canvas, mask, colour, strength=0.75, edge=0.35, grain=0.25, seed=1):
    """Watercolour: uneven pigment, darker where it pooled at the edges, granulation; laid subtractively."""
    n = value_noise(6, 4, seed)
    g = value_noise(90, 2, seed + 7)
    m = mask * (0.78 + 0.44 * n) * (1.0 - grain * 0.5 + grain * g)
    rim = np.clip(mask - blur(mask, 7), 0, 1) * edge * 2.2
    a = np.clip(m * strength + rim, 0, 1)[..., None]
    col = np.array(colour, np.float32)[None, None, :]
    return canvas * (1 - a * (1 - col))


def ink(canvas, mask, colour=(0.16, 0.14, 0.13), strength=0.85):
    a = np.clip(mask * strength, 0, 1)[..., None]
    col = np.array(colour, np.float32)[None, None, :]
    return canvas * (1 - a) + col * a


def stroke_mask(points, width, soft=1.2, wobble=0.0, seed=3):
    rng = np.random.default_rng(seed)

    def fn(d):
        pts = [(x + rng.normal(0, wobble), y + rng.normal(0, wobble)) for x, y in points]
        for i in range(len(pts) - 1):
            t = i / max(1, len(pts) - 2)
            w = max(1, int(width * (0.55 + 0.45 * math.sin(t * math.pi))))  # (a brush: thin, full, thin)
            d.line([pts[i], pts[i + 1]], fill=255, width=w)
            d.ellipse([pts[i][0] - w / 2, pts[i][1] - w / 2, pts[i][0] + w / 2, pts[i][1] + w / 2], fill=255)
    return mask_from(fn, soft)


def curve(ctrl, n=240):
    """A smooth path through points (Catmull-Rom)."""
    pts = []
    c = [ctrl[0]] + ctrl + [ctrl[-1]]
    for i in range(1, len(c) - 2):
        p0, p1, p2, p3 = c[i - 1], c[i], c[i + 1], c[i + 2]
        for k in range(n // (len(ctrl) - 1)):
            t = k / (n // (len(ctrl) - 1))
            t2, t3 = t * t, t * t * t
            x = 0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            pts.append((x, y))
    pts.append(ctrl[-1])
    return pts


def picture(name, height):
    path = os.path.join(ITEMS, name + ".png")
    if not os.path.exists(path):
        return None
    img = Image.open(path).convert("RGBA")
    box = img.getbbox()
    if box:
        img = img.crop(box)
    w = max(1, int(img.width * height / img.height))
    img = img.resize((w, int(height)), Image.LANCZOS)
    # (warmed toward the paper and softened a touch, so it sits in the painting)
    a = np.asarray(img, np.float32) / 255.0
    rgb = a[..., :3] * 0.86 + np.array([0.95, 0.89, 0.76]) * 0.14
    lum = rgb.mean(axis=2, keepdims=True)
    rgb = rgb * 0.88 + lum * 0.12
    a[..., :3] = rgb
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(0.4))
    # (an ink contour round it, as an illustrator's line)
    alpha = img.split()[3]
    ring = alpha.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    line = Image.new("RGBA", img.size, (52, 36, 26, 0))
    line.putalpha(ring.point(lambda v: int(v * 0.75)))
    line.alpha_composite(img)
    return line


def place(canvas_img, name, x, y, height, shadow=True):
    """A picture with its feet at (x, y) (shares)."""
    pic = picture(name, height)
    if pic is None:
        return
    px, py = int(x * W - pic.width / 2), int(y * H - pic.height)
    if shadow:
        sh = Image.new("RGBA", pic.size, (60, 44, 30, 0))
        alpha = pic.split()[3].point(lambda v: int(v * 0.28))
        sh.putalpha(alpha)
        sh = sh.resize((pic.width, max(1, pic.height // 4))).filter(ImageFilter.GaussianBlur(5))
        canvas_img.alpha_composite(sh, (px + 6, py + pic.height - sh.height // 2))
    canvas_img.alpha_composite(pic, (px, py))


# --- the painting --------------------------------------------------------------------------------------------------------

def paint():
    # washi paper
    base = np.array([0.95, 0.91, 0.81], np.float32)
    c = np.ones((H, W, 3), np.float32) * base
    stains = value_noise(3, 4, 11)
    c *= (0.93 + 0.09 * stains)[..., None]
    fibres = value_noise(220, 1, 12)
    streak = np.asarray(Image.fromarray((fibres * 255).astype(np.uint8)).resize((W // 6, H)).resize((W, H), Image.BILINEAR), np.float32) / 255.0
    c *= (0.97 + 0.04 * streak)[..., None]

    # the sea (lower right), graded and with wave strokes; the island kept out of it
    isle = mask_from(lambda d: d.ellipse([*P(0.68, 0.82), *P(0.82, 0.93)], fill=255), 10)
    sea = mask_from(lambda d: d.polygon([P(1.02, 0.52), P(0.92, 0.6), P(0.84, 0.66), P(0.74, 0.72), P(0.66, 0.8), P(0.6, 0.9), P(0.56, 1.02), P(1.02, 1.02)], fill=255), 18)
    land = np.clip(1.0 - sea, 0, 1)
    # the land: meadow washes in passes (light, then patchy deeper greens and ochres), lit from the upper left
    light = np.clip(1.15 - (np.arange(W)[None, :] / W) * 0.35 - (np.arange(H)[:, None] / H) * 0.25, 0.6, 1.1)
    c = wash(c, land * 0.9, (0.80, 0.84, 0.62), 0.55, 0.0, 0.3, 14)
    patches = np.clip((value_noise(4, 3, 15) - 0.45) * 3.0, 0, 1) * land
    c = wash(c, patches, (0.58, 0.70, 0.44), 0.55, 0.2, 0.35, 16)
    ochre = np.clip((value_noise(5, 3, 17) - 0.55) * 3.0, 0, 1) * land
    c = wash(c, ochre, (0.86, 0.74, 0.5), 0.45, 0.2, 0.3, 18)
    c *= light[..., None] * 0.08 + 0.92
    sea = np.clip(sea - isle, 0, 1)
    c = wash(c, sea, (0.45, 0.62, 0.66), 0.8, 0.45, 0.3, 21)
    deep = sea * np.clip((np.arange(W)[None, :] / W - 0.6) * 2.2 + (np.arange(H)[:, None] / H - 0.6) * 1.6, 0, 1)
    c = wash(c, deep, (0.28, 0.46, 0.55), 0.55, 0.0, 0.2, 22)
    for k in range(70):  # (little ink waves, in rows)
        x, y = RNG.uniform(0.6, 1.0), RNG.uniform(0.62, 0.98)
        if sea[int(y * H) - 1, int(x * W) - 1] < 0.6:
            continue
        r = RNG.uniform(10, 22)
        cx, cy = x * W, y * H
        arc = [(cx + r * math.cos(a), cy - r * 0.5 * math.sin(a)) for a in np.linspace(0.2, math.pi - 0.2, 12)]
        c = ink(c, stroke_mask(arc, 2.2, 0.8, 0, 100 + k), (0.2, 0.33, 0.38), 0.55)
    # the island: a sand ring, green in the middle
    c = wash(c, isle, (0.9, 0.83, 0.64), 0.7, 0.3, 0.3, 23)
    c = wash(c, isle * blur(mask_from(lambda d: d.ellipse([*P(0.71, 0.835), *P(0.79, 0.905)], fill=255), 0), 14), (0.52, 0.66, 0.42), 0.7, 0.25, 0.3, 24)
    shore = np.clip(blur(isle, 2) - blur(isle, 6), 0, 1) * 2.0
    c = ink(c, np.clip(shore, 0, 1), (0.25, 0.22, 0.2), 0.45)
    coast = np.clip(blur(sea, 2) - blur(sea, 7), 0, 1) * 2.4
    c = ink(c, np.clip(coast, 0, 1), (0.22, 0.24, 0.24), 0.5)

    # the mountains: ranges, far ones paler, misting downward; ridge strokes
    def range_mask(base_y, peaks, seed):
        rng = np.random.default_rng(seed)
        pts = [(0, H)]
        for i, (px, ph) in enumerate(peaks):
            pts.append((px * W - 90 - rng.uniform(0, 60), base_y * H))
            pts.append((px * W + rng.uniform(-20, 20), (base_y - ph) * H))
            pts.append((px * W + 90 + rng.uniform(0, 60), base_y * H))
        pts.append((W, H))
        m = mask_from(lambda d: d.polygon(pts, fill=255), 6)
        fade = np.clip(1.0 - (np.arange(H)[:, None] / H - (base_y - 0.12)) / 0.2, 0, 1)
        return m * fade, pts

    far, _ = range_mask(0.36, [(x, RNG.uniform(0.12, 0.2)) for x in np.linspace(0.04, 0.98, 14)], 31)
    c = wash(c, far, (0.62, 0.68, 0.74), 0.55, 0.15, 0.2, 32)
    mid, _ = range_mask(0.30, [(x, RNG.uniform(0.1, 0.18)) for x in np.linspace(0.28, 0.98, 9)], 33)
    c = wash(c, mid, (0.42, 0.5, 0.56), 0.6, 0.3, 0.3, 34)
    front, pts = range_mask(0.26, [(0.58, 0.16), (0.66, 0.22), (0.75, 0.17), (0.86, 0.14), (0.95, 0.12)], 35)
    c = wash(c, front, (0.28, 0.34, 0.4), 0.7, 0.4, 0.35, 36)
    for i in range(1, len(pts) - 2, 3):  # (a ridge stroke down each front peak)
        top = pts[i + 1]
        side = [top, (top[0] - 40, top[1] + 70), (top[0] - 70, top[1] + 150)]
        c = ink(c, stroke_mask(curve(side, 30), 4, 1.5, 1.0, 40 + i), (0.18, 0.2, 0.24), 0.5)
    snow = mask_from(lambda d: [d.polygon([(px - 26, py + 42), (px, py), (px + 26, py + 42), (px + 8, py + 34), (px - 6, py + 46)], fill=255)
                                for px, py in [pts[i + 1] for i in range(1, len(pts) - 2, 3)]], 3)
    c = c * (1 - snow[..., None] * 0.7) + np.array([0.97, 0.96, 0.93]) * snow[..., None] * 0.7
    mist = blur(mask_from(lambda d: d.rectangle([0, 0.29 * H, W, 0.36 * H], fill=255), 0), 40)
    c = c * (1 - mist[..., None] * 0.45) + base * mist[..., None] * 0.45

    # the lake (by the woods) and the river (from the mountains through the town to the sea)
    lake = mask_from(lambda d: d.ellipse([*P(0.27, 0.27), *P(0.39, 0.35)], fill=255), 10)
    river_pts = curve([P(0.64, 0.28), P(0.58, 0.36), P(0.52, 0.44), P(0.5, 0.52), P(0.56, 0.6), P(0.64, 0.66), P(0.72, 0.7), P(0.78, 0.74)])
    stream_pts = curve([P(0.34, 0.35), P(0.38, 0.42), P(0.45, 0.47), P(0.5, 0.5)])
    water = np.maximum(np.maximum(lake, stroke_mask(river_pts, 46, 4, 2, 42)), stroke_mask(stream_pts, 20, 3, 1.5, 44))
    lift = blur(water, 3)[..., None] * 0.85  # (the paper left clean where the water goes, as a painter would)
    c = c * (1 - lift) + base * lift
    c = wash(c, lake, (0.5, 0.68, 0.72), 0.8, 0.5, 0.3, 41)
    rmask = stroke_mask(river_pts, 46, 4, 2, 42)
    c = wash(c, rmask, (0.56, 0.72, 0.74), 0.75, 0.55, 0.25, 43)
    banks = np.clip(blur(rmask, 1.5) - blur(rmask, 4), 0, 1) * 2.0
    c = ink(c, np.clip(banks, 0, 1) + np.clip(blur(lake, 1.5) - blur(lake, 4), 0, 1) * 2.0, (0.2, 0.24, 0.24), 0.45)
    smask = stroke_mask(stream_pts, 20, 3, 1.5, 44)
    c = wash(c, smask, (0.5, 0.68, 0.72), 0.8, 0.4, 0.2, 45)

    # the farm: a patchwork of paddies and fields, inked edges
    def fields(cx, cy, cols, rows, w, h, seed):
        rng = np.random.default_rng(seed)
        out = c
        for i in range(cols):
            for j in range(rows):
                x0, y0 = cx + i * (w + 0.004), cy + j * (h + 0.006)
                quad = [P(x0, y0), P(x0 + w, y0 - 0.004), P(x0 + w + 0.006, y0 + h), P(x0 + 0.004, y0 + h + 0.003)]
                m = mask_from(lambda d: d.polygon(quad, fill=255), 1.5)
                col = [(0.62, 0.74, 0.42), (0.74, 0.78, 0.44), (0.84, 0.76, 0.42), (0.56, 0.7, 0.5)][rng.integers(0, 4)]
                out = wash(out, m, col, 0.75, 0.45, 0.35, seed + i * 10 + j)
                out = ink(out, np.clip(blur(m, 0.8) - blur(m, 2.2), 0, 1) * 1.8, (0.3, 0.26, 0.2), 0.4)
        return out
    c = fields(0.08, 0.6, 5, 3, 0.045, 0.045, 50)
    c = fields(0.37, 0.74, 3, 2, 0.04, 0.04, 70)

    # the forest's ground, the town's ground
    woods = mask_from(lambda d: d.ellipse([*P(0.0, 0.3), *P(0.24, 0.54)], fill=255), 30)
    c = wash(c, woods, (0.42, 0.56, 0.36), 0.7, 0.2, 0.35, 61)
    town = mask_from(lambda d: d.ellipse([*P(0.44, 0.36), *P(0.66, 0.6)], fill=255), 26)
    c = wash(c, town, (0.86, 0.76, 0.6), 0.5, 0.2, 0.3, 62)
    hills = mask_from(lambda d: [d.ellipse([*P(x - 0.08, y - 0.03), *P(x + 0.08, y + 0.03)], fill=255) for x, y in
                                 [(0.32, 0.56), (0.42, 0.7), (0.12, 0.86), (0.3, 0.84), (0.86, 0.42)]], 24)
    c = wash(c, hills, (0.6, 0.7, 0.46), 0.45, 0.25, 0.3, 63)

    # the roads: dotted, red-brown, between the places
    for path in [[P(0.2, 0.6), P(0.3, 0.55), P(0.42, 0.5), P(0.5, 0.47)], [P(0.12, 0.42), P(0.2, 0.47), P(0.3, 0.5), P(0.44, 0.48)],
                 [P(0.56, 0.42), P(0.6, 0.34), P(0.64, 0.24), P(0.66, 0.16)], [P(0.58, 0.52), P(0.64, 0.6), P(0.7, 0.68), P(0.73, 0.78)]]:
        pts = curve(path, 120)
        m = mask_from(lambda d: [d.ellipse([x - 3.5, y - 3.5, x + 3.5, y + 3.5], fill=255) for k, (x, y) in enumerate(pts) if k % 4 == 0], 0.8)
        c = ink(c, m, (0.62, 0.24, 0.16), 0.75)

    # the pictures, back to front (y order)
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    things = []
    for k in range(60):  # (the forest: a crowd of trees)
        a, r = RNG.uniform(0, math.tau), math.sqrt(RNG.uniform(0, 1))
        x, y = 0.12 + math.cos(a) * 0.1 * r, 0.42 + math.sin(a) * 0.1 * r
        things.append((y, RNG.choice(["catalog_pine", "catalog_tree_maple_a", "catalog_tree_ginkgo_a", "catalog_tree_small_round_a", "catalog_pine"]), x, RNG.uniform(70, 110)))
    for k in range(16):  # (pines along the mountain foot)
        things.append((0.3 + RNG.uniform(0, 0.02), "catalog_pine", RNG.uniform(0.02, 0.98), RNG.uniform(50, 70)))
    for k in range(40):  # (copses across the land, away from the town, the fields and the water)
        x, y = RNG.uniform(0.04, 0.96), RNG.uniform(0.36, 0.96)
        if (0.44 < x < 0.66 and 0.36 < y < 0.6) or (0.06 < x < 0.36 and 0.56 < y < 0.8) or (0.35 < x < 0.52 and 0.72 < y < 0.88) \
                or sea[int(y * H) - 1, int(x * W) - 1] > 0.2 or water[int(y * H) - 1, int(x * W) - 1] > 0.2:
            continue
        things.append((y, RNG.choice(["catalog_pine", "catalog_tree_small_round_a", "catalog_tree_maple_a", "catalog_bamboo"]), x, RNG.uniform(55, 80)))
    for x, y in [(0.07, 0.56), (0.31, 0.58), (0.36, 0.72), (0.06, 0.8), (0.22, 0.84), (0.42, 0.62), (0.9, 0.46), (0.8, 0.5)]:
        things.append((y, RNG.choice(["catalog_sakura", "catalog_tree_maple_a", "catalog_tree_persimmon_a"]), x, 80))
    things += [(0.6, "fac_cow_barn", 0.15, 120), (0.64, "home", 0.25, 120), (0.66, "fac_chicken_coop", 0.33, 90), (0.62, "fac_tea_roaster", 0.08, 90)]
    shops = ["town_vegetable_store", "town_tea_store", "town_sweets_store", "town_home_machiya_a", "town_fishmonger", "town_home_machiya_b",
             "town_lantern_shop", "town_ryokan", "town_home_machiya_c", "town_izakaya", "town_sento", "town_home_machiya_d", "town_charm_shop"]
    for k, name in enumerate(shops):
        col, row = k % 5, k // 5
        things.append((0.4 + row * 0.06, name, 0.47 + col * 0.04 + (0.02 if row % 2 else 0), 120 if "home" in name else 135))
    things += [(0.5, "catalog_arched_bridge", 0.505, 70), (0.2, "catalog_shrine_mini_a", 0.66, 80), (0.27, "catalog_stone_lantern_tall_a", 0.63, 60),
               (0.88, "catalog_water_torii_a", 0.76, 110), (0.84, "catalog_lantern_boat_stall", 0.86, 80), (0.74, "catalog_lantern_boat_stall", 0.79, 70)]
    for y, name, x, hgt in sorted(things, key=lambda t: t[0]):
        place(img, name, x, y, hgt)

    # gold kasumi clouds, laid over the edges (gold leaf: graded, textured, an ink rim)
    c = np.asarray(img.convert("RGB"), np.float32) / 255.0
    def kasumi(cx, cy, w, h, steps, seed):
        """Suyari-gasumi: long gold bars with rounded ends, stepped one over the next."""
        rng = np.random.default_rng(seed)
        def fn(d):
            for k in range(steps):
                off = (k - (steps - 1) / 2) * w * 0.18 + rng.uniform(-0.01, 0.01)
                ww = w * (1.0 - abs(k - (steps - 1) / 2) * 0.22)
                y = cy + (k - (steps - 1) / 2) * h * 0.9
                x0, x1 = (cx + off - ww / 2) * W, (cx + off + ww / 2) * W
                d.rounded_rectangle([x0, (y - h / 2) * H, x1, (y + h / 2) * H], radius=int(h * H / 2), fill=255)
        return mask_from(fn, 2.5)
    clouds = np.zeros((H, W), np.float32)
    for spec in [(0.2, 0.06, 0.34, 0.03, 2, 1), (0.86, 0.36, 0.24, 0.026, 3, 3), (0.2, 0.95, 0.36, 0.03, 2, 4),
                 (0.5, 0.985, 0.2, 0.024, 1, 5), (0.42, 0.22, 0.16, 0.022, 2, 7)]:
        clouds = np.maximum(clouds, kasumi(*spec))
    goldtex = value_noise(40, 3, 80)
    flecks = np.clip((value_noise(400, 1, 81) - 0.7) * 6.0, 0, 1)
    gold = np.stack([0.90 + 0.06 * goldtex + 0.08 * flecks, 0.74 + 0.07 * goldtex + 0.08 * flecks, 0.40 + 0.06 * goldtex + 0.04 * flecks], axis=2)
    inner = blur(clouds, 8)[..., None]
    c = c * (1 - clouds[..., None] * 0.88) + gold * (0.78 + 0.26 * inner) * clouds[..., None] * 0.88
    c = ink(c, np.clip(blur(clouds, 1) - blur(clouds, 3), 0, 1) * 2.2, (0.6, 0.42, 0.18), 0.6)

    # the title cartouche and the red seal, in brush lettering
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img)
    try:
        f_big = ImageFont.truetype(BRUSH, 64)
        f_small = ImageFont.truetype(BRUSH, 46)
    except OSError:
        f_big = f_small = ImageFont.load_default()
    bx, by = int(0.035 * W), int(0.16 * H)
    d.rectangle([bx, by, bx + 92, by + 404], fill=(248, 240, 222, 255), outline=(120, 70, 40, 255), width=4)
    d.rectangle([bx + 8, by + 8, bx + 84, by + 396], outline=(160, 100, 60, 255), width=1)
    for k, ch in enumerate("日々市場絵図"):
        d.text((bx + 14, by + 12 + k * 64), ch, font=f_big, fill=(40, 26, 20, 255))
    sx, sy = int(0.93 * W), int(0.06 * H)
    d.rounded_rectangle([sx - 70, sy - 70, sx + 70, sy + 70], radius=14, fill=(190, 40, 32, 235))
    d.rounded_rectangle([sx - 60, sy - 60, sx + 60, sy + 60], radius=10, outline=(250, 230, 220, 255), width=3)
    d.text((sx - 46, sy - 50), "日々", font=f_small, fill=(250, 236, 228, 255))

    # a last pass: paper grain over everything, an aged edge
    c = np.asarray(img.convert("RGB"), np.float32) / 255.0
    grain = value_noise(300, 1, 90)
    c *= (0.96 + 0.06 * grain)[..., None]
    yy, xx = np.mgrid[0:H, 0:W]
    edge = np.clip(np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) / 90.0, 0, 1)
    burn = (1 - edge) * (0.6 + 0.4 * value_noise(20, 2, 91))
    c = c * (1 - burn[..., None] * 0.35) + np.array([0.55, 0.4, 0.24]) * burn[..., None] * 0.35
    out = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    print("wrote", OUT, out.size)


if __name__ == "__main__":
    paint()
