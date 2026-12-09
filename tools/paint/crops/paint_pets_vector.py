#!/usr/bin/env python3
"""Art pass 3, stage 6, round 5 (the owner's reference: flat vector cartoon
cats): pets drawn as clean vector cartoons: wide oval heads, flat colours with
one crisp soft shade, a thin outline in a darker tone of each colour, simple
round eyes with a white shine, a small nose, a "w" mouth, dark whiskers past
the cheeks, clean patches and stripes, bows. Frames as AnimalSheet's.
  python3 tools/art_pass_3/paint_pets_vector.py <out dir>
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import paint_lib as pl  # noqa: E402
from paint_lib import K  # noqa: E402

INK = (70, 62, 66)


def flat(c, mask, colour, shade=0.86, d=1.1):
    """A flat fill with one crisp, soft-edged shade on the bottom-right side."""
    base = np.array(colour) / 255.0
    core = np.clip(mask - pl._shift(mask, -d * K, -d * K * 1.2), 0, 1)
    core = pl._blur(core, K * 0.25) * mask
    col = np.ones(mask.shape + (3,)) * base
    col = col * (1 - core[..., None]) + (base * shade) * core[..., None]
    c.rgb = c.rgb * (1 - mask[..., None]) + col * mask[..., None]
    c.a = np.maximum(c.a, mask)
    return mask


def outline(c, mask, colour, width=0.35):
    """A thin outline in a darker tone of a part's colour."""
    from PIL import Image, ImageFilter
    solid = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8))
    grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * width) * 2 + 1))).astype(np.float64) / 255.0
    ring = pl._blur(np.clip(grown - mask, 0, 1), K * 0.035)  # (polish 25, item 48: crisper)
    dark = tuple(int(v * 0.62) for v in colour)
    c.put(ring, dark)


def part(c, mask, colour, shade=0.86):
    flat(c, mask, colour, shade)
    outline(c, mask, colour)
    return mask


def ellipse_mask(c, centre, rx, ry):
    x, y = c.p(*centre)
    return c._mask(lambda d: d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255))


def round_eye(c, centre, r, iris, closed=False):
    x, y = c.p(*centre)
    if closed:  # a happy closed eye: a soft arc
        m = c._mask(lambda d: d.arc([x - r * K, y - r * 0.5 * K, x + r * K, y + r * 1.2 * K], 200, 340, fill=255, width=max(2, int(K * 0.5))))
        c.put(m, INK)
        return
    c.put(c._mask(lambda d: d.ellipse([x - r * K, y - r * K, x + r * K, y + r * K], fill=255)), INK)
    c.put(c._mask(lambda d: d.ellipse([x - r * 0.78 * K, y - r * 0.78 * K, x + r * 0.78 * K, y + r * 0.78 * K], fill=255)), iris)
    c.put(c._mask(lambda d: d.ellipse([x - r * 0.48 * K, y - r * 0.5 * K, x + r * 0.48 * K, y + r * 0.5 * K], fill=255)), (34, 28, 30))
    sx, sy = x - r * 0.32 * K, y - r * 0.35 * K
    c.put(c._mask(lambda d: d.ellipse([sx - r * 0.3 * K, sy - r * 0.3 * K, sx + r * 0.3 * K, sy + r * 0.3 * K], fill=255)), (255, 255, 255))


def whisker_set(c, at, length, side):
    x, y = c.p(*at)
    for a in (-0.22, 0.0, 0.22):
        ex, ey = x + side * math.cos(a) * length * K, y + math.sin(a) * length * K
        c.put(c._mask(lambda d, ex=ex, ey=ey: d.line([(x, y), (ex, ey)], fill=255, width=max(1, int(K * 0.2)))), INK)


def merge(masks, r=0.9):
    """Joins shapes into one smooth silhouette (soft curved fillets where they meet)."""
    u = np.clip(sum(masks), 0, 1)
    b = pl._blur(u, K * r)
    return np.clip((b - 0.45) * 14.0, 0, 1)  # (crisp edges; only the joins round off)


def cat(c, kind, phase, back, look):
    """A chibi cartoon cat, one flowing shape: a big round head, a small round body,
    short stubby legs, a soft curling tail; one thin outline round it all."""
    FUR, INNER, EYE = look["fur"], look.get("inner", (250, 196, 190)), look.get("eye", (150, 196, 110))
    LIGHT = look.get("belly", tuple(min(255, int(v + (255 - v) * 0.55)) for v in FUR))
    bob = (0.4 if phase in (1, 3) else 0.0) if kind == "walk" else (0.25 * phase if kind == "idle" else 0.0)
    step = (0.9, 0.0, -0.9, 0.0)[phase] if kind == "walk" else 0.0
    sleep, eat = kind == "sleep", kind == "eat"
    c.soft_line = False
    c.no_outline = True
    y0 = bob
    HW, HH = 7.2, 5.6
    if sleep:
        hx, hy = 6.4, 5.4
    elif eat:
        hx, hy = 8.4, 6.0 + y0
    else:
        hx, hy = 5.6, 14.0 + y0 + (0.2 * phase if kind == "idle" else 0)
    if back:
        hx -= 0.6
    # the far legs (behind, darker)
    far = []
    if not sleep:
        for x, st in ((-4.2, -step), (2.2, step)):
            far.append(pl.tube_mask(c, [(x, 4.5 + y0), (x + st * 0.5, 1.2)], [1.7, 1.6]))
        farm = merge(far, 0.5)
        flat(c, farm, tuple(int(v * 0.82) for v in FUR))
        outline(c, farm, tuple(int(v * 0.82) for v in FUR))
    # the one flowing shape: body, near legs, tail, neck and head, ears
    parts = []
    if sleep:
        parts.append(pl.shape_mask(c, [(-9.5, 2.6), (-7.5, 7.4), (0, 8.6), (6.5, 7.0), (8.8, 3.2), (5, 0.6), (-6, 0.6)]))
        parts.append(pl.tube_mask(c, [(-9.0, 2.0), (-4, 0.7), (2.5, 0.7), (7.6, 1.6)], [1.5, 1.45, 1.4, 1.4]))
    else:
        parts.append(pl.shape_mask(c, [(4.0, 9.6 + y0), (3.6, 5.8 + y0), (0.0, 3.6 + y0), (-5.0, 3.8 + y0), (-7.6, 6.6 + y0), (-6.4, 9.8 + y0), (-1.0, 10.6 + y0)]))
        for x, st in ((-5.6, step), (3.0, -step)):
            parts.append(pl.tube_mask(c, [(x, 5.0 + y0), (x + st * 0.5, 1.3)], [1.9, 1.8]))
            parts.append(ellipse_mask(c, (x + st * 0.5 + 0.2, 1.2), 2.0, 1.15))
        parts.append(pl.tube_mask(c, [(-6.6, 7.0 + y0), (-9.8, 8.6 + y0), (-11.0, 12.0 + y0), (-10.0, 15.0 + y0), (-8.4, 15.6 + y0)],
                                  [1.6, 1.45, 1.35, 1.3, 1.35]))
        parts.append(pl.tube_mask(c, [(2.2, 8.4 + y0), (hx - 0.6, hy - 2.6)], [2.4, 2.6]))  # the neck joins head and body
    head = ellipse_mask(c, (hx, hy), HW, HH)
    parts.append(head)
    ears = []
    for ex in (-1, 1):
        ears.append(pl.shape_mask(c, [(hx + ex * 1.0, hy + HH * 0.7), (hx + ex * 4.0, hy + HH * 0.8 + 3.8), (hx + ex * 5.6, hy + HH + 2.6),
                                      (hx + ex * 6.6, hy + HH * 0.25)]))
    parts += ears
    sil = merge(parts, 0.38)
    flat(c, sil, FUR, d=1.4)
    outline(c, sil, FUR)
    # inner contour lines where the head and the near legs overlap the body (anime overlaps)
    def contour(m, strength=0.75):
        from PIL import Image, ImageFilter
        solid = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
        grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * 0.3) * 2 + 1))).astype(np.float64) / 255.0
        ring = pl._blur(np.clip(grown - m, 0, 1), K * 0.05) * sil
        c.put(ring * strength, tuple(int(v * 0.62) for v in FUR))
    contour(head)
    if not sleep:
        for x, st in ((3.0, -step),):
            contour(pl.tube_mask(c, [(x, 5.0 + y0), (x + st * 0.5, 1.3)], [1.9, 1.8]), 0.5)
    for em, ex in zip(ears, (-1, 1)):  # ear insides
        inner = pl.shape_mask(c, [(hx + ex * 2.0, hy + HH * 0.75), (hx + ex * 4.2, hy + HH * 0.8 + 2.4), (hx + ex * 5.4, hy + HH + 1.4),
                                  (hx + ex * 5.8, hy + HH * 0.45)]) * sil
        c.put(pl._blur(inner, K * 0.15), INNER if not back else tuple(int(v * 0.9) for v in FUR))
    # markings, clipped to the shape
    belly = ellipse_mask(c, (1.0, 6.0 + y0) if not sleep else (1.0, 3.0), 3.4, 2.4) * sil
    if not back:
        c.put(pl._blur(belly, K * 0.4), LIGHT)
    for (mx, my, mrx, mry, mcol) in look.get("patches", []):
        c.put(pl._blur(ellipse_mask(c, (mx * 0.85, my * 0.85 + y0), mrx * 0.9, mry * 0.9), K * 0.15) * sil, mcol)
    for i in range(look.get("stripes", 0)):
        x = -5.6 + i * 2.2
        m = c._mask(lambda d, x=x: d.line([c.p(x, 10.2 + y0), c.p(x + 0.5, 7.8 + y0)], fill=255, width=int(K * 0.7))) * sil
        c.put(pl._blur(m, K * 0.1), look["stripe"])
    for (tx, ty) in look.get("tail_stripes", []):
        c.put(ellipse_mask(c, (tx + 0.3, ty + 1.2 + y0), 1.5, 0.45) * sil, look["stripe"])
    if look.get("tail_tip") and not sleep:
        c.put(pl._blur(ellipse_mask(c, (-9.0, 15.4 + y0), 1.6, 1.3), K * 0.15) * sil, look["tail_tip"])
    if not sleep:  # paws, lighter
        for x, st in ((-5.6, step), (3.0, -step)):
            c.put(pl._blur(ellipse_mask(c, (x + st * 0.5 + 0.2, 1.1), 1.9, 0.9), K * 0.15) * sil, look.get("paw", LIGHT))
    for (mx, my, mrx, mry, mcol) in look.get("head_patches", []):
        c.put(pl._blur(ellipse_mask(c, (hx + mx * 1.1, hy + my * 1.1), mrx * 1.1, mry * 1.1), K * 0.15) * sil, mcol)
    for i in range(look.get("head_stripes", 0)):
        x = hx - 1.1 + i * 1.1
        m = c._mask(lambda d, x=x: d.line([c.p(x, hy + HH - 0.3), c.p(x, hy + HH - 2.0)], fill=255, width=int(K * 0.65))) * sil
        c.put(m, look["stripe"])
    if back:
        return
    if look.get("muzzle"):
        c.put(pl._blur(ellipse_mask(c, (hx, hy - 2.0), 2.8, 1.7), K * 0.3) * sil, look["muzzle"])
    happy = sleep or look.get("happy", False)
    round_eye(c, (hx - 2.9, hy + 0.0), 1.75, EYE, closed=happy)
    round_eye(c, (hx + 2.9, hy + 0.0), 1.75, EYE, closed=happy)
    nose = pl.shape_mask(c, [(hx - 0.6, hy - 1.3), (hx + 0.6, hy - 1.3), (hx, hy - 1.95)])
    c.put(nose, (240, 120, 130))
    pl.w_mouth(c, (hx, hy - 2.4), 0.6, INK)
    c.blush((hx - 4.3, hy - 1.7), 1.1, 0.6, 0.45)
    c.blush((hx + 4.3, hy - 1.7), 1.1, 0.6, 0.45)
    whisker_set(c, (hx - 4.6, hy - 1.5), 3.4, -1)
    whisker_set(c, (hx + 4.6, hy - 1.5), 3.4, 1)
    if look.get("bow"):
        bx, by = hx + 3.4, hy + HH - 0.4
        for sg in (-1, 1):
            c.put(pl.shape_mask(c, [(bx, by), (bx + sg * 1.9, by + 1.0), (bx + sg * 1.9, by - 1.0)]), look["bow"])
        c.put(ellipse_mask(c, (bx, by), 0.5, 0.5), tuple(int(v * 0.8) for v in look["bow"]))


LOOKS = {
    "cat_tabby": {"fur": (247, 152, 54), "stripe": (222, 112, 30), "stripes": 3, "head_stripes": 3, "eye": (140, 196, 96),
                  "tail_stripes": [(-11.4, 10.8), (-11.8, 13.4)], "paw": (255, 226, 190), "muzzle": (255, 214, 170)},
    "cat_grey": {"fur": (150, 152, 156), "stripe": (104, 106, 112), "stripes": 3, "head_stripes": 3, "eye": (140, 200, 120),
                 "bow": (250, 120, 150), "paw": (226, 228, 232)},
    "cat_calico": {"fur": (252, 240, 222), "patches": [(-5.0, 9.6, 2.6, 2.0, (238, 140, 50)), (0.4, 9.4, 2.2, 1.8, (110, 84, 70))],
                   "head_patches": [(3.6, 2.6, 2.6, 2.0, (238, 140, 50)), (-4.0, -0.6, 1.6, 1.4, (110, 84, 70))], "eye": (120, 90, 60),
                   "ear": (238, 140, 50), "ear_left": (252, 240, 222), "tail_tip": (110, 84, 70)},
    "cat_black": {"fur": (58, 56, 62), "inner": (120, 100, 110), "eye": (150, 210, 120), "paw": (90, 88, 96), "belly": (78, 76, 84)},
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, look in LOOKS.items():
        for kind, phase, back in (("idle", 0, False), ("walk", 0, False), ("idle", 0, True), ("eat", 0, False), ("sleep", 0, False)):
            c = pl.Paint((36, 32), (19.0, 29.0))
            cat(c, kind, phase, back, look)
            c.image().save(os.path.join(out, f"{name}_{kind}{phase}{'_back' if back else ''}.png"))
    print("vector ->", out)
