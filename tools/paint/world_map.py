#!/usr/bin/env python3
"""Polish-03 #38 (the owner: "a world map like Hibi Town: Farm, Market, Woods, Mountain, Island (locked, later)"): the
world map's painting, assets/ui/art/world_map.png (1600 x 1000): the land on washi paper as an old painted map: the sea
round it in soft blue with wave strokes, the farm's patchwork fields in the hills (west), the woods' dark green crowns
(north-west), the mountain's ridges with snow on top (north), the market town round its lake and river (east), and a
small misty island off the south-east coast. No writing (the game draws the names). Positions match
WorldMap.PLACES (0..1 of the picture).

  python3 tools/paint/world_map.py
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

W, H = 1600, 1000
OUT = "assets/ui/art/world_map.png"
R = random.Random(38)
PAPER = (238, 226, 196)
SEA = (128, 172, 196)
SEA_DEEP = (98, 146, 178)
LAND = (176, 196, 132)
INK = (92, 66, 44)


def mask(draw_fn, blur=0):
    m = Image.new("L", (W, H), 0)
    draw_fn(ImageDraw.Draw(m))
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m


def paint(img, m, colour, alpha=1.0):
    layer = Image.new("RGB", (W, H), colour)
    img.paste(layer, (0, 0), m.point(lambda v: int(v * alpha)))


def blob(cx, cy, rx, ry, rnd, n=40, wobble=0.14):
    pts = []
    for i in range(n):
        a = i / n * math.tau
        r = 1.0 + wobble * (math.sin(a * 3 + rnd.uniform(0, 6)) * 0.6 + rnd.uniform(-0.5, 0.5))
        pts.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    return pts


def main():
    img = Image.new("RGB", (W, H), PAPER)
    # the sea everywhere, the land a big soft shape; a deeper band far out
    paint(img, mask(lambda d: d.rectangle([0, 0, W, H], fill=255)), SEA)
    paint(img, mask(lambda d: d.rectangle([0, 0, W, H], fill=255)).point(lambda v: 0), SEA_DEEP)
    land_pts = blob(W * 0.47, H * 0.45, W * 0.42, H * 0.4, random.Random(3), n=64, wobble=0.1)
    land = mask(lambda d: d.polygon(land_pts, fill=255), blur=6)
    shore = mask(lambda d: d.polygon(land_pts, fill=255), blur=22)
    paint(img, shore, (214, 206, 170), 0.9)  # (sandy shallows round the coast)
    paint(img, land, LAND)
    # gentle colour patches over the land
    for i in range(40):
        x, y = R.uniform(W * 0.12, W * 0.82), R.uniform(H * 0.12, H * 0.8)
        r = R.uniform(40, 110)
        m = mask(lambda d, x=x, y=y, r=r: d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=255), blur=30)
        m = ImageChops.multiply(m, land)
        paint(img, m, (R.randint(150, 190), R.randint(178, 206), R.randint(110, 140)), 0.5)
    # the farm's fields (west): a patchwork of small plots in greens and golds, a farmhouse roof
    for i in range(26):
        x, y = W * 0.30 + R.uniform(-110, 110), H * 0.56 + R.uniform(-70, 70)
        w_, h_ = R.uniform(36, 70), R.uniform(24, 44)
        a = R.uniform(-0.3, 0.3)
        pts = [(x + math.cos(a) * dx - math.sin(a) * dy, y + math.sin(a) * dx + math.cos(a) * dy)
               for dx, dy in ((-w_ / 2, -h_ / 2), (w_ / 2, -h_ / 2), (w_ / 2, h_ / 2), (-w_ / 2, h_ / 2))]
        paint(img, mask(lambda d, pts=pts: d.polygon(pts, fill=255), blur=1), R.choice([(198, 186, 102), (150, 184, 96), (126, 166, 84), (214, 196, 120)]), 0.85)
        ImageDraw.Draw(img).line(pts + [pts[0]], fill=(120, 110, 70), width=1)
    d = ImageDraw.Draw(img)
    fx, fy = W * 0.30, H * 0.50
    d.polygon([(fx - 26, fy + 6), (fx, fy - 20), (fx + 26, fy + 6)], fill=(150, 120, 80))
    d.rectangle([fx - 18, fy + 6, fx + 18, fy + 26], fill=(214, 196, 160))
    # the woods (north-west): many dark round crowns, shaded
    for i in range(160):
        x, y = W * 0.30 + R.gauss(0, 70), H * 0.29 + R.gauss(0, 42)
        r = R.uniform(9, 16)
        d.ellipse([x - r + 2, y - r + 4, x + r + 2, y + r + 4], fill=(70, 96, 58))
        d.ellipse([x - r, y - r, x + r, y + r], fill=R.choice([(84, 126, 70), (96, 140, 76), (74, 116, 64)]))
        d.ellipse([x - r * 0.5, y - r * 0.7, x + r * 0.1, y - r * 0.1], fill=(126, 164, 96))
    # the mountain (north): ridges of peaks with snowy tops, shaded on one side
    for i, (px, py, s) in enumerate(((0.44, 0.14, 1.0), (0.53, 0.11, 1.25), (0.62, 0.15, 0.9), (0.38, 0.19, 0.7), (0.68, 0.2, 0.7), (0.5, 0.2, 0.8))):
        cx, cy, hh, ww = W * px, H * py + 60 * s, 130 * s, 110 * s
        d.polygon([(cx - ww, cy), (cx, cy - hh), (cx + ww, cy)], fill=(150, 140, 120))
        d.polygon([(cx, cy - hh), (cx + ww, cy), (cx + ww * 0.15, cy)], fill=(118, 108, 92))
        d.polygon([(cx - ww * 0.32, cy - hh * 0.68), (cx, cy - hh), (cx + ww * 0.32, cy - hh * 0.68), (cx + ww * 0.1, cy - hh * 0.6), (cx - ww * 0.12, cy - hh * 0.62)],
                  fill=(246, 244, 238))
    # the market (east): a lake, its river to the sea, little roofs round them
    mx, my = W * 0.63, H * 0.55
    paint(img, mask(lambda d: d.polygon(blob(mx - 20, my - 30, 70, 46, random.Random(8)), fill=255), blur=2), (110, 160, 190))
    river = [(mx + 30, my - 10), (mx + 90, my + 40), (mx + 150, my + 70), (mx + 230, my + 140), (W * 0.82, H * 0.82)]
    d = ImageDraw.Draw(img)
    d.line(river, fill=(110, 160, 190), width=16, joint="curve")
    for i in range(34):
        a = R.uniform(0, math.tau)
        rr = R.uniform(90, 150)
        x, y = mx + math.cos(a) * rr * 1.2, my + math.sin(a) * rr * 0.75
        c = R.choice([(70, 120, 140), (170, 70, 56), (90, 96, 110)])
        d.polygon([(x - 10, y), (x, y - 9), (x + 10, y)], fill=c)
        d.rectangle([x - 8, y, x + 8, y + 8], fill=(226, 212, 180))
    # the island (south-east): small, half in mist
    ix, iy = W * 0.88, H * 0.82
    paint(img, mask(lambda d: d.polygon(blob(ix, iy, 70, 40, random.Random(11)), fill=255), blur=3), (168, 188, 128))
    for i in range(14):
        x, y = ix + R.uniform(-40, 40), iy + R.uniform(-20, 14)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(90, 130, 76))
    paint(img, mask(lambda d: d.ellipse([ix - 130, iy - 70, ix + 130, iy + 70], fill=255), blur=40), (236, 240, 244), 0.55)
    # wave strokes on the sea
    for i in range(140):
        x, y = R.uniform(0, W), R.uniform(0, H)
        if land.getpixel((int(min(W - 1, x)), int(min(H - 1, y)))) > 10:
            continue
        d.arc([x - 14, y - 6, x + 14, y + 6], 200, 340, fill=(236, 244, 248), width=2)
    # paper grain and an old map's darker edges
    grain = Image.effect_noise((W, H), 18).convert("L")
    img = Image.blend(img, ImageChops.multiply(img, Image.merge("RGB", [grain.point(lambda v: 200 + v // 5)] * 3)), 0.35)
    vign = mask(lambda d: d.rectangle([60, 60, W - 60, H - 60], fill=255), blur=120)
    dark = Image.new("RGB", (W, H), (120, 92, 64))
    img = Image.composite(img, dark, vign.point(lambda v: 110 + v * 145 // 255))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT)
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()
