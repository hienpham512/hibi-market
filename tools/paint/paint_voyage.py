#!/usr/bin/env python3
"""D1382 (the owner: "the loading painting should look Japanese style like the map"): the sea crossing's picture, painted
like the world map (tools/paint/paint_ezu_map.py, whose brushes it uses): a sea chart on washi paper, the mainland's
coast and port on the left, Hoshimi-jima on the right, the sea between in watercolour with rows of inked waves, gold
kasumi clouds, a title cartouche (星見島航路) and the red seal. VoyageCurtain sails the mothership's picture across it.

  python3 tools/paint/paint_voyage.py   -> assets/ui/art/map/voyage_sea.png (2400 x 1500)
                                           assets/ui/art/map/voyage_ship_r.png, voyage_ship_l.png (from RENDERS, below)

The ship's pictures come from the mothership model rendered from each side in Blender (tools/blender/render_icon.py
with ICON_YAW 15 / 165, ICON_PITCH 12, ICON_SIZE 900), passed as SHIP_R / SHIP_L; they get the map's treatment (warmed
to the paper, an ink contour).
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import paint_ezu_map as ez  # noqa: E402  (its brushes: wash, ink, stroke_mask, curve, kasumi's gold, place)

W, H = ez.W, ez.H
P = ez.P
OUT_DIR = os.path.join(ez.ROOT, "assets", "ui", "art", "map")
RNG = np.random.default_rng(1382)


def ship_picture(src, out, height=520):
    img = Image.open(src).convert("RGBA")
    img = img.crop(img.getbbox())
    w = int(img.width * height / img.height)
    img = img.resize((w, height), Image.LANCZOS)
    a = np.asarray(img, np.float32) / 255.0
    rgb = a[..., :3] * 0.86 + np.array([0.95, 0.89, 0.76]) * 0.14
    a[..., :3] = rgb * 0.9 + rgb.mean(axis=2, keepdims=True) * 0.1
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(0.5))
    ring = img.split()[3].filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.9))
    line = Image.new("RGBA", img.size, (52, 36, 26, 0))
    line.putalpha(ring.point(lambda v: int(v * 0.8)))
    line.alpha_composite(img)
    line.save(out)
    print("wrote", out, line.size)


def paint():
    base = np.array([0.95, 0.91, 0.81], np.float32)
    c = np.ones((H, W, 3), np.float32) * base
    c *= (0.93 + 0.09 * ez.value_noise(3, 4, 211))[..., None]
    fibres = ez.value_noise(220, 1, 212)
    streak = np.asarray(Image.fromarray((fibres * 255).astype(np.uint8)).resize((W // 6, H)).resize((W, H), Image.BILINEAR), np.float32) / 255.0
    c *= (0.97 + 0.04 * streak)[..., None]

    # the lands: the mainland's coast (left) and the island (right)
    main_pts = ez.curve([P(-0.02, 0.1), P(0.14, 0.12), P(0.2, 0.3), P(0.16, 0.46), P(0.22, 0.6), P(0.18, 0.78), P(0.24, 0.92), P(0.2, 1.02)], 200)
    mainland = ez.mask_from(lambda d: d.polygon(main_pts + [P(-0.02, 1.02)], fill=255), 10)
    isle_pts = ez.curve([P(0.74, 0.5), P(0.78, 0.3), P(0.88, 0.22), P(0.98, 0.26), P(1.02, 0.4), P(1.0, 0.66), P(0.9, 0.74), P(0.8, 0.7), P(0.74, 0.5)], 220)
    isle = ez.mask_from(lambda d: d.polygon(isle_pts, fill=255), 10)
    land = np.maximum(mainland, isle)
    sea = np.clip(1.0 - land, 0, 1)

    c = ez.wash(c, land * 0.9, (0.80, 0.84, 0.62), 0.55, 0.0, 0.3, 214)
    patches = np.clip((ez.value_noise(4, 3, 215) - 0.45) * 3.0, 0, 1) * land
    c = ez.wash(c, patches, (0.58, 0.70, 0.44), 0.55, 0.2, 0.35, 216)
    # the sea: graded deeper toward the middle and the bottom, then inked wave rows
    c = ez.wash(c, sea, (0.45, 0.62, 0.66), 0.8, 0.45, 0.3, 221)
    yy, xx = np.mgrid[0:H, 0:W] / np.array([H, W], np.float32)[:, None, None]
    deep = sea * np.clip(1.0 - np.abs(xx - 0.48) * 2.4, 0, 1) * np.clip(0.4 + yy * 0.8, 0, 1)
    c = ez.wash(c, deep, (0.28, 0.46, 0.55), 0.55, 0.0, 0.2, 222)
    # the beaches: a sand ring round each land, inked shore
    beach = land * np.clip((0.95 - ez.blur(land, 16)) * 3.0, 0, 1)  # (the land's rim)
    c = ez.wash(c, beach, (0.9, 0.83, 0.64), 0.75, 0.3, 0.3, 224)
    shore = np.clip(ez.blur(land, 2) - ez.blur(land, 6), 0, 1) * 2.0
    c = ez.ink(c, np.clip(shore, 0, 1), (0.22, 0.24, 0.24), 0.5)
    for k in range(420):  # (the inked waves, rows of little arcs)
        x, y = RNG.uniform(0.15, 0.85), RNG.uniform(0.05, 0.97)
        if sea[min(H - 1, int(y * H)), min(W - 1, int(x * W))] < 0.8:
            continue
        r = RNG.uniform(12, 26)
        cx, cy = x * W, y * H
        for ring in range(2):  # (a wave and the one under it)
            rr = r * (1.0 - ring * 0.4)
            arc = [(cx + rr * math.cos(a), cy + ring * 4 - rr * 0.5 * math.sin(a)) for a in np.linspace(0.2, math.pi - 0.2, 12)]
            c = ez.ink(c, ez.stroke_mask(arc, 2.2, 0.8, 0, 300 + k * 2 + ring), (0.2, 0.33, 0.38), 0.5)

    # hills: the mainland's ink-wash ridge at the top left, the island's own hill
    def hill(cx, cy, w, h, seed, colour, strength):
        m = ez.mask_from(lambda d: d.polygon([P(cx - w, cy), P(cx - w * 0.4, cy - h * 0.8), P(cx, cy - h), P(cx + w * 0.5, cy - h * 0.6), P(cx + w, cy)], fill=255), 8)
        fade = np.clip(1.0 - (yy - (cy - h * 0.3)) / 0.12, 0, 1)
        return ez.wash(c, m * fade, colour, strength, 0.3, 0.3, seed)
    c = hill(0.06, 0.34, 0.1, 0.2, 231, (0.42, 0.5, 0.56), 0.6)
    c = hill(0.12, 0.3, 0.08, 0.14, 232, (0.28, 0.34, 0.4), 0.65)
    c = hill(0.9, 0.42, 0.09, 0.16, 233, (0.36, 0.48, 0.38), 0.65)

    # the routes' anchorages: dotted red-brown road on each land to its pier
    for path in [[P(0.05, 0.62), P(0.11, 0.6), P(0.17, 0.6)], [P(0.79, 0.56), P(0.84, 0.54), P(0.9, 0.5)]]:
        pts = ez.curve(path, 80)
        m = ez.mask_from(lambda d: [d.ellipse([x - 3.5, y - 3.5, x + 3.5, y + 3.5], fill=255) for k, (x, y) in enumerate(pts) if k % 4 == 0], 0.8)
        c = ez.ink(c, m, (0.62, 0.24, 0.16), 0.75)

    # the pictures (the game's own), back to front
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    things = []
    for k in range(14):  # (pines on both lands)
        things.append((RNG.uniform(0.15, 0.3), "catalog_pine", RNG.uniform(0.0, 0.14), RNG.uniform(50, 70)))
    for k in range(10):
        things.append((RNG.uniform(0.3, 0.4), "catalog_pine", RNG.uniform(0.82, 0.97), RNG.uniform(50, 66)))
    things += [  # the mainland's port: homes and shops by the water
        (0.5, "town_home_machiya_a", 0.06, 120), (0.54, "town_fishmonger", 0.12, 125), (0.7, "town_home_machiya_b", 0.07, 115),
        (0.74, "town_izakaya", 0.13, 120), (0.88, "catalog_sakura", 0.08, 90), (0.44, "catalog_tree_maple_a", 0.15, 80),
        (0.64, "catalog_stone_lantern_tall_a", 0.17, 70), (0.98, "catalog_tree_small_round_a", 0.04, 70),
        # Hoshimi-jima: its village round the quay, the shrine's torii in the water, the lantern on the hill
        (0.47, "town_home_machiya_c", 0.84, 110), (0.5, "town_tea_store", 0.91, 115), (0.62, "town_home_machiya_d", 0.86, 105),
        (0.64, "town_charm_shop", 0.93, 110), (0.27, "catalog_stone_lantern_tall_a", 0.9, 80), (0.42, "catalog_sakura", 0.79, 80),
        (0.7, "catalog_water_torii_a", 0.77, 110), (0.66, "catalog_tree_persimmon_a", 0.97, 70)]
    for y, name, x, hgt in sorted(things, key=lambda t: t[0]):
        ez.place(img, name, x, y, hgt)

    # gold kasumi clouds (as the map's)
    c = np.asarray(img.convert("RGB"), np.float32) / 255.0

    def kasumi(cx, cy, w, h, steps, seed):
        rng = np.random.default_rng(seed)

        def fn(d):
            for k in range(steps):
                off = (k - (steps - 1) / 2) * w * 0.18 + rng.uniform(-0.01, 0.01)
                ww = w * (1.0 - abs(k - (steps - 1) / 2) * 0.22)
                y = cy + (k - (steps - 1) / 2) * h * 0.9
                x0, x1 = (cx + off - ww / 2) * W, (cx + off + ww / 2) * W
                d.rounded_rectangle([x0, (y - h / 2) * H, x1, (y + h / 2) * H], radius=int(h * H / 2), fill=255)
        return ez.mask_from(fn, 2.5)
    clouds = np.zeros((H, W), np.float32)
    for spec in [(0.36, 0.06, 0.4, 0.03, 2, 241), (0.78, 0.12, 0.3, 0.026, 3, 242), (0.3, 0.95, 0.4, 0.03, 2, 243),
                 (0.74, 0.92, 0.26, 0.026, 2, 244), (0.5, 0.3, 0.18, 0.022, 2, 245)]:
        clouds = np.maximum(clouds, kasumi(*spec))
    goldtex = ez.value_noise(40, 3, 280)
    flecks = np.clip((ez.value_noise(400, 1, 281) - 0.7) * 6.0, 0, 1)
    gold = np.stack([0.90 + 0.06 * goldtex + 0.08 * flecks, 0.74 + 0.07 * goldtex + 0.08 * flecks, 0.40 + 0.06 * goldtex + 0.04 * flecks], axis=2)
    inner = ez.blur(clouds, 8)[..., None]
    c = c * (1 - clouds[..., None] * 0.88) + gold * (0.78 + 0.26 * inner) * clouds[..., None] * 0.88
    c = ez.ink(c, np.clip(ez.blur(clouds, 1) - ez.blur(clouds, 3), 0, 1) * 2.2, (0.6, 0.42, 0.18), 0.6)

    # the cartouche (星見島航路, "the Hoshimi-jima sea route") and the red seal
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img)
    try:
        f_big = ImageFont.truetype(ez.BRUSH, 64)
        f_small = ImageFont.truetype(ez.BRUSH, 46)
    except OSError:
        f_big = f_small = ImageFont.load_default()
    bx, by = int(0.235 * W), int(0.15 * H)  # (inside a 16:9 screen's crop of the painting)
    d.rectangle([bx, by, bx + 92, by + 340], fill=(248, 240, 222, 255), outline=(120, 70, 40, 255), width=4)
    d.rectangle([bx + 8, by + 8, bx + 84, by + 332], outline=(160, 100, 60, 255), width=1)
    for k, ch in enumerate("星見島航路"):
        d.text((bx + 14, by + 12 + k * 64), ch, font=f_big, fill=(40, 26, 20, 255))
    sx, sy = int(0.93 * W), int(0.84 * H)
    d.rounded_rectangle([sx - 70, sy - 70, sx + 70, sy + 70], radius=14, fill=(190, 40, 32, 235))
    d.rounded_rectangle([sx - 60, sy - 60, sx + 60, sy + 60], radius=10, outline=(250, 230, 220, 255), width=3)
    d.text((sx - 46, sy - 50), "日々", font=f_small, fill=(250, 236, 228, 255))

    c = np.asarray(img.convert("RGB"), np.float32) / 255.0
    c *= (0.96 + 0.06 * ez.value_noise(300, 1, 290))[..., None]
    py, px = np.mgrid[0:H, 0:W]
    edge = np.clip(np.minimum(np.minimum(px, W - px), np.minimum(py, H - py)) / 90.0, 0, 1)
    burn = (1 - edge) * (0.6 + 0.4 * ez.value_noise(20, 2, 291))
    c = c * (1 - burn[..., None] * 0.35) + np.array([0.55, 0.4, 0.24]) * burn[..., None] * 0.35
    out = os.path.join(OUT_DIR, "voyage_sea.png")
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(out)
    print("wrote", out)


if __name__ == "__main__":
    if os.environ.get("SHIP_R"):
        ship_picture(os.environ["SHIP_R"], os.path.join(OUT_DIR, "voyage_ship_r.png"))
    if os.environ.get("SHIP_L"):
        ship_picture(os.environ["SHIP_L"], os.path.join(OUT_DIR, "voyage_ship_l.png"))
    paint()
