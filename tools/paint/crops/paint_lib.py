"""Art pass 3: the shared painting kit (way C: drawn by a program at 8x) for
crops, animals and later characters: shapes shaded from the top left with a
soft darker edge, round fruit with highlights, leaves with a midrib, drawn
eyes with shines and blush, a warm outline round the whole picture.
A Paint is one frame: `frame` its size at 1x, `base` the ground point
(x right, y up from it, in 1x units)."""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SCALE = 8          # masters: 8x the game's 1x
SS = 2             # supersampling while painting
K = SCALE * SS
OUTLINE = (58, 40, 24)

LEAF = (104, 170, 82)
LEAF_DARK = (74, 136, 64)
LEAF_LIGHT = (146, 198, 98)


class Paint:
    def __init__(self, frame, base):
        self.frame, self.base = frame, base
        self.w, self.h = self.frame[0] * K, self.frame[1] * K
        self.rgb = np.zeros((self.h, self.w, 3))
        self.a = np.zeros((self.h, self.w))
        self.yy, self.xx = np.mgrid[0:self.h, 0:self.w]

    def p(self, x, y):
        """A point in 1x units from the base (x right, y up) to pixels."""
        return ((self.base[0] + x) * K, (self.base[1] - y) * K)

    def _mask(self, draw_fn):
        m = Image.new("L", (self.w, self.h), 0)
        draw_fn(ImageDraw.Draw(m))
        return np.asarray(m).astype(np.float64) / 255.0

    def shade(self, mask, base, light=(-0.6, -0.8), soft=1.0, rim=0.25):
        """Fills `mask` with `base`, lit from the top left across the shape:
        lighter toward the light, darker away, a darker soft edge."""
        if mask.sum() == 0:
            return
        ys, xs = np.nonzero(mask > 0.5)
        if len(xs) == 0:
            return
        cx, cy = xs.mean(), ys.mean()
        span = max(xs.max() - xs.min(), ys.max() - ys.min(), 1)
        t = ((self.xx - cx) * light[0] + (self.yy - cy) * light[1]) / span  # +: toward the light
        t = np.clip(t * 1.6 * soft, -1, 1)[..., None]
        base = np.array(base) / 255.0
        lit = np.minimum(1, base * 1.22 + 0.04)
        dark = base * 0.68 + np.array([0.06, 0.02, 0.04])
        col = np.where(t > 0, base + (lit - base) * t, base + (base - dark) * t)
        # a soft darker edge (the shape reads round)
        edge = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.7))).astype(np.float64) / 255.0
        col = col * (1 - rim * np.clip(1 - edge, 0, 1)[..., None] * 2)
        self.rgb = self.rgb * (1 - mask[..., None]) + col * mask[..., None]
        self.a = np.maximum(self.a, mask)

    def leaf(self, base, angle, length, width, colour=LEAF, bend=0.25, rib=True):
        """A pointed, curved leaf from `base` (1x units, y up) at `angle`
        (radians from upright, + to the right)."""
        pts_l, pts_r = [], []
        steps = 18
        for i in range(steps + 1):
            t = i / steps
            a = angle + bend * t * (1 if angle >= 0 else -1)
            along = (math.sin(a) * length * t, math.cos(a) * length * t)
            wd = width * math.sin(math.pi * min(1, t * 1.05)) ** 0.8
            nx, ny = math.cos(a), -math.sin(a)
            pts_l.append(self.p(base[0] + along[0] - nx * wd / 2, base[1] + along[1] - ny * wd / 2))
            pts_r.append(self.p(base[0] + along[0] + nx * wd / 2, base[1] + along[1] + ny * wd / 2))
        poly = pts_l + list(reversed(pts_r))
        mask = self._mask(lambda d: d.polygon(poly, fill=255))
        self.shade(mask, colour)
        if rib:
            mid = [self.p(base[0] + math.sin(angle + bend * (i / 12) * (1 if angle >= 0 else -1)) * length * i / 12,
                          base[1] + math.cos(angle + bend * (i / 12) * (1 if angle >= 0 else -1)) * length * i / 12) for i in range(12)]
            ribm = self._mask(lambda d: d.line(mid, fill=255, width=max(1, int(K * 0.35))))
            self.put(ribm * mask * 0.55, tuple(min(255, c + 50) for c in colour))

    def stem(self, a, b, width, colour):
        mask = self._mask(lambda d: d.line([self.p(*a), self.p(*b)], fill=255, width=int(width * K)))
        r = width * K / 2
        mask = np.maximum(mask, self._mask(lambda d: d.ellipse([self.p(*b)[0] - r, self.p(*b)[1] - r, self.p(*b)[0] + r, self.p(*b)[1] + r], fill=255)))
        self.shade(mask, colour, soft=0.6, rim=0.15)

    def ball(self, c, rx, ry, colour, shine=True):
        x, y = self.p(*c)
        mask = self._mask(lambda d: d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255))
        self.shade(mask, colour, rim=0.3)
        if shine:
            sx, sy = x - rx * K * 0.35, y - ry * K * 0.4
            s = self._mask(lambda d: d.ellipse([sx - rx * K * 0.25, sy - ry * K * 0.18, sx + rx * K * 0.25, sy + ry * K * 0.18], fill=255))
            s = np.asarray(Image.fromarray((s * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.25))).astype(np.float64) / 255.0
            self.put(s * 0.75, (255, 255, 255))

    def poly(self, pts, colour, rim=0.25):
        mask = self._mask(lambda d: d.polygon([self.p(*q) for q in pts], fill=255))
        self.shade(mask, colour, rim=rim)

    def put(self, m, colour):
        c = np.array(colour) / 255.0
        self.rgb = self.rgb * (1 - m[..., None]) + c * m[..., None]
        self.a = np.maximum(self.a, m)

    def mound(self, w=7.0):
        x, y = self.p(0, 0.6)
        mask = self._mask(lambda d: d.ellipse([x - w * K, y - 2.2 * K, x + w * K, y + 2.0 * K], fill=255))
        self.shade(mask, (120, 84, 56), rim=0.2)

    def save(self, path):
        # a warm dark outline round the whole plant
        solid = Image.fromarray((np.clip(self.a * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8))
        grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * 0.9) | 1))).astype(np.float64) / 255.0
        ring = np.clip(grown - self.a, 0, 1)
        rgb = self.rgb * (1 - ring[..., None]) + (np.array(OUTLINE) / 255.0) * ring[..., None]
        a = np.maximum(self.a, ring)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8))
        img.resize((self.frame[0] * SCALE, self.frame[1] * SCALE), Image.LANCZOS).save(path)



    def ellipse(self, c, rx, ry, colour, rim=0.25, light=(-0.6, -0.8)):
        x, y = self.p(*c)
        mask = self._mask(lambda d: d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255))
        self.shade(mask, colour, rim=rim, light=light)
        return mask

    def eye(self, c, r, closed=False, look=(0.0, 0.0)):
        """A big simple eye with two shines (or a closed curve when asleep)."""
        x, y = self.p(*c)
        if closed:
            m = self._mask(lambda d: d.arc([x - r * K, y - r * K * 0.6, x + r * K, y + r * K * 0.9], 200, 340, fill=255, width=max(2, int(K * 0.45))))
            self.put(m, (52, 32, 28))
            return
        m = self._mask(lambda d: d.ellipse([x - r * K, y - r * 1.2 * K, x + r * K, y + r * 1.2 * K], fill=255))
        self.put(m, (44, 28, 24))
        sx, sy = x + look[0] * K - r * 0.35 * K, y + look[1] * K - r * 0.45 * K
        m = self._mask(lambda d: d.ellipse([sx - r * 0.42 * K, sy - r * 0.42 * K, sx + r * 0.42 * K, sy + r * 0.42 * K], fill=255))
        self.put(m, (255, 255, 255))
        sx, sy = x + r * 0.3 * K, y + r * 0.45 * K
        m = self._mask(lambda d: d.ellipse([sx - r * 0.2 * K, sy - r * 0.2 * K, sx + r * 0.2 * K, sy + r * 0.2 * K], fill=255))
        self.put(m * 0.8, (255, 255, 255))

    def blush(self, c, rx, ry, strength=0.55):
        x, y = self.p(*c)
        m = self._mask(lambda d: d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255))
        m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.5))).astype(np.float64) / 255.0
        self.rgb = self.rgb * (1 - m[..., None] * strength) + (np.array([255, 130, 140]) / 255.0) * (m[..., None] * strength)

    def patch(self, c, rx, ry, colour, inside):
        """A spot clipped to an earlier shape's mask (a cow's patches)."""
        x, y = self.p(*c)
        m = self._mask(lambda d: d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255)) * inside
        self.shade(m, colour, rim=0.0)
        self.a = np.maximum(self.a, inside)

    soft_line = False  # (pets: a thin line in a darker tone of what's next to it, never black)
    ground_shadow = 0.0  # (pets: a soft shadow under the feet, this wide at 1x)

    def image(self):
        """The finished frame at 8x (with the outline), as a Pillow image."""
        if self.soft_line:
            return self._soft_image()
        if getattr(self, "no_outline", False):  # (vector pets draw their own thin coloured outlines)
            img = Image.fromarray(np.dstack([np.clip(self.rgb, 0, 1) * 255, np.clip(self.a, 0, 1) * 255]).astype(np.uint8))
            return img.resize((self.frame[0] * SCALE, self.frame[1] * SCALE), Image.LANCZOS)
        solid = Image.fromarray((np.clip(self.a * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8))
        grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * 0.9) | 1))).astype(np.float64) / 255.0
        ring = np.clip(grown - self.a, 0, 1)
        rgb = self.rgb * (1 - ring[..., None]) + (np.array(OUTLINE) / 255.0) * ring[..., None]
        a = np.maximum(self.a, ring)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8))
        return img.resize((self.frame[0] * SCALE, self.frame[1] * SCALE), Image.LANCZOS)

    def _soft_image(self):
        """A thin, soft line in a darker, warmer tone of the colour beside it,
        and a soft ground shadow (the painted game-sprite look)."""
        a = self.a
        solid = Image.fromarray((np.clip(a * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8))
        grown = np.asarray(solid.filter(ImageFilter.MaxFilter(int(K * 0.32) | 1))).astype(np.float64) / 255.0
        ring = _blur(np.clip(grown - a * 0.9, 0, 1), K * 0.08)
        # the colour beside each ring pixel: the picture's colour spread outward
        spread = np.dstack([_blur(self.rgb[..., i] * a, K * 0.6) for i in range(3)]) / np.maximum(_blur(a, K * 0.6), 1e-3)[..., None]
        line = np.clip(spread * np.array([0.6, 0.42, 0.34]) + np.array([0.06, 0.02, 0.02]), 0, 1)  # (a warm darker tone)
        rgb = self.rgb * (1 - ring[..., None]) + line * ring[..., None]
        out_a = np.maximum(a, ring * 0.9)
        if self.ground_shadow:
            sx, sy = self.p(0.5, 0.2)
            m = self._mask(lambda d: d.ellipse([sx - self.ground_shadow * K, sy - self.ground_shadow * 0.28 * K,
                                                sx + self.ground_shadow * K, sy + self.ground_shadow * 0.28 * K], fill=255))
            m = _blur(m, K * 0.9) * 0.38 * (1 - out_a)
            shadow = np.array([0.20, 0.20, 0.32])
            rgb = rgb * (1 - m[..., None]) + shadow * m[..., None]
            out_a = np.maximum(out_a, m)
            rgb = np.where(out_a[..., None] > 0, rgb, 0)
        img = Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(out_a, 0, 1) * 255]).astype(np.uint8))
        return img.resize((self.frame[0] * SCALE, self.frame[1] * SCALE), Image.LANCZOS)


# --- detail tools (art pass 3, pets: "more details for each of them") ------------------

def _blur(m, r):
    return np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float64) / 255.0


def fluff(c, centre, rx, ry, colour, tufts=12, tuft=0.9, seed=1, rim=0.22, top_only=False):
    """A furry shape: an ellipse with soft little tufts round its edge (or along
    its top half), shaded as one; returns its mask."""
    import random
    rnd = random.Random(seed)
    x, y = c.p(*centre)

    def draw(d):
        d.ellipse([x - rx * K, y - ry * K, x + rx * K, y + ry * K], fill=255)
        for i in range(tufts):
            a = (math.pi * (1.1 + 0.8 * i / max(1, tufts - 1))) if top_only else (2 * math.pi * i / tufts + rnd.uniform(-0.15, 0.15))
            tx, ty = x + math.cos(a) * rx * K * 0.92, y + math.sin(a) * ry * K * 0.92
            tr = tuft * K * rnd.uniform(0.75, 1.15)
            d.ellipse([tx - tr, ty - tr * 0.8, tx + tr, ty + tr * 0.8], fill=255)
    mask = c._mask(draw)
    c.shade(mask, colour, rim=rim)
    return mask


def fur_strokes(c, mask, colour, count=40, length=1.2, seed=2, dark=0.82, light=1.15):
    """Short soft fur strokes painted inside a shape: lighter toward the top left,
    darker toward the bottom right (texture, not outline)."""
    import random
    rnd = random.Random(seed)
    ys, xs = np.nonzero(mask > 0.6)
    if len(xs) == 0:
        return
    cx, cy = xs.mean(), ys.mean()
    strokes = Image.new("L", (c.w, c.h), 0)
    lights = Image.new("L", (c.w, c.h), 0)
    from PIL import ImageDraw
    ds, dl = ImageDraw.Draw(strokes), ImageDraw.Draw(lights)
    for _ in range(count):
        i = rnd.randrange(len(xs))
        x, y = xs[i], ys[i]
        a = math.atan2(y - cy, x - cx) + rnd.uniform(-0.4, 0.4)
        ln = length * K * rnd.uniform(0.6, 1.2)
        ex, ey = x + math.cos(a) * ln, y + math.sin(a) * ln
        lit = (x - cx) + (y - cy) < 0
        (dl if lit else ds).line([(x, y), (ex, ey)], fill=255, width=max(1, int(K * 0.28)))
    sm = np.asarray(strokes).astype(np.float64) / 255.0 * mask
    lm = np.asarray(lights).astype(np.float64) / 255.0 * mask
    base = np.array(colour) / 255.0
    c.rgb = c.rgb * (1 - sm[..., None] * 0.55) + (base * dark) * (sm[..., None] * 0.55)
    c.rgb = c.rgb * (1 - lm[..., None] * 0.5) + np.minimum(1, base * light + 0.05) * (lm[..., None] * 0.5)


def cute_eye(c, centre, r, iris=(110, 70, 50), closed=False, lashes=False):
    """A big cute eye: dark pupil, a coloured iris glowing at the bottom, a big
    and a small shine, a soft upper lid (or a happy closed curve)."""
    x, y = c.p(*centre)
    if closed:
        m = c._mask(lambda d: d.arc([x - r * K, y - r * 0.7 * K, x + r * K, y + r * 1.0 * K], 200, 340, fill=255, width=max(2, int(K * 0.5))))
        c.put(m, (60, 38, 34))
        return
    eye = c._mask(lambda d: d.ellipse([x - r * K, y - r * 1.18 * K, x + r * K, y + r * 1.18 * K], fill=255))
    c.put(eye, (42, 28, 26))
    ir = c._mask(lambda d: d.ellipse([x - r * 0.8 * K, y - r * 0.15 * K, x + r * 0.8 * K, y + r * 1.05 * K], fill=255)) * eye
    c.put(_blur(ir, K * 0.35) * eye * 0.85, iris)
    for (sx, sy, sr, a) in ((-0.32, -0.42, 0.42, 1.0), (0.34, 0.42, 0.2, 0.85)):
        px, py = x + sx * r * K, y + sy * r * K
        m = c._mask(lambda d, px=px, py=py, sr=sr: d.ellipse([px - sr * r * K, py - sr * r * K, px + sr * r * K, py + sr * r * K], fill=255))
        c.put(m * a, (255, 255, 255))
    lid = c._mask(lambda d: d.arc([x - r * 1.05 * K, y - r * 1.25 * K, x + r * 1.05 * K, y + r * 1.2 * K], 200, 340, fill=255, width=max(2, int(K * 0.45))))
    c.put(lid, (40, 26, 24))
    if lashes:
        for dx in (0.75, 1.0):
            m = c._mask(lambda d, dx=dx: d.line([(x + dx * r * K, y - 0.9 * r * K), (x + (dx + 0.35) * r * K, y - 1.3 * r * K)], fill=255, width=max(2, int(K * 0.35))))
            c.put(m, (40, 26, 24))


def heart_nose(c, centre, r, colour=(90, 52, 58)):
    x, y = c.p(*centre)

    def draw(d):
        d.ellipse([x - r * K, y - r * 0.8 * K, x, y + r * 0.2 * K], fill=255)
        d.ellipse([x, y - r * 0.8 * K, x + r * K, y + r * 0.2 * K], fill=255)
        d.polygon([(x - r * K, y - r * 0.25 * K), (x + r * K, y - r * 0.25 * K), (x, y + r * 0.9 * K)], fill=255)
    m = c._mask(draw)
    c.shade(m, colour, rim=0.1)
    s = c._mask(lambda d: d.ellipse([x - r * 0.55 * K, y - r * 0.55 * K, x - r * 0.15 * K, y - r * 0.2 * K], fill=255))
    c.put(s * 0.8, (255, 255, 255))


def w_mouth(c, centre, w, colour=(90, 52, 52)):
    x, y = c.p(*centre)
    for dx in (-1, 1):
        m = c._mask(lambda d, dx=dx: d.arc([x + (dx - 1) * w * K / 2, y - w * 0.5 * K, x + (dx + 1) * w * K / 2, y + w * 0.5 * K], 20, 160,
                                          fill=255, width=max(2, int(K * 0.35))))
        c.put(m, colour)


def whiskers(c, centre, length, side=1, colour=(250, 246, 240)):
    x, y = c.p(*centre)
    for i, a in enumerate((-0.18, 0.05, 0.28)):
        ex, ey = x + side * math.cos(a) * length * K, y + math.sin(a) * length * K
        m = c._mask(lambda d, ex=ex, ey=ey: d.line([(x, y), (ex, ey)], fill=255, width=max(1, int(K * 0.22))))
        c.put(m * 0.85, colour)


def collar(c, centre, rx, colour=(220, 70, 80), bell=(250, 210, 90)):
    """A little collar with a bell under the chin."""
    x, y = c.p(*centre)
    m = c._mask(lambda d: d.arc([x - rx * K, y - rx * 0.55 * K, x + rx * K, y + rx * 0.55 * K], 10, 170, fill=255, width=int(K * 0.9)))
    c.shade(m, colour, rim=0.1)
    c.ellipse((centre[0], centre[1] - rx * 0.55), 0.85, 0.85, bell, rim=0.25)


def bow(c, centre, size, colour=(250, 130, 160)):
    x, y = centre
    c.poly([(x, y), (x - size * 1.4, y + size * 0.8), (x - size * 1.4, y - size * 0.8)], colour, rim=0.2)
    c.poly([(x, y), (x + size * 1.4, y + size * 0.8), (x + size * 1.4, y - size * 0.8)], colour, rim=0.2)
    c.ellipse((x, y), size * 0.45, size * 0.45, tuple(int(v * 0.9) for v in colour), rim=0.2)


def scales(c, mask, colour, size=1.4, seed=3):
    """Overlapping rounded scales over a shape (a dragon's back), in a lighter and a
    darker tone of its colour."""
    import random
    rnd = random.Random(seed)
    ys, xs = np.nonzero(mask > 0.7)
    if len(xs) == 0:
        return
    step = int(size * K)
    edge = Image.new("L", (c.w, c.h), 0)
    from PIL import ImageDraw
    d = ImageDraw.Draw(edge)
    for row, y in enumerate(range(ys.min(), ys.max(), step)):
        for x in range(xs.min() + (step // 2 if row % 2 else 0), xs.max(), step):
            if mask[min(c.h - 1, y), min(c.w - 1, x)] > 0.7:
                d.arc([x - step * 0.6, y - step * 0.6, x + step * 0.6, y + step * 0.6], 20, 160, fill=255, width=max(1, int(K * 0.25)))
    em = np.asarray(edge).astype(np.float64) / 255.0 * mask
    base = np.array(colour) / 255.0
    c.rgb = c.rgb * (1 - em[..., None] * 0.55) + (base * 0.7) * (em[..., None] * 0.55)


def sparkle(c, centre, r, colour=(255, 250, 220)):
    x, y = c.p(*centre)

    def draw(d):
        d.polygon([(x, y - r * K), (x + r * 0.25 * K, y), (x, y + r * K), (x - r * 0.25 * K, y)], fill=255)
        d.polygon([(x - r * K, y), (x, y + r * 0.25 * K), (x + r * K, y), (x, y - r * 0.25 * K)], fill=255)
    c.put(c._mask(draw), colour)


# --- curves and cartoon volume (art pass 3, pets: "more cartoon animated and realistic") ---

def spline(points, closed=True, steps=10):
    """A smooth Catmull-Rom curve through `points` (1x units, y up)."""
    pts = list(points)
    n = len(pts)
    out = []
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = pts[(i - 1) % n] if closed else pts[max(0, i - 1)]
        p1, p2 = pts[i], pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if closed else pts[min(n - 1, i + 2)]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not closed:
        out.append(pts[-1])
    return out


def shape_mask(c, points):
    """The mask of a smooth closed shape through `points`."""
    curve = [c.p(*q) for q in spline(points)]
    return c._mask(lambda d: d.polygon(curve, fill=255))


def tube_mask(c, path, radii):
    """A tapering tube along a smooth path (tails, legs): radii per path point."""
    curve = spline(path, closed=False, steps=6)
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


def _shift(m, dx, dy):
    out = np.zeros_like(m)
    h, w = m.shape
    dx, dy = int(dx), int(dy)
    ys = slice(max(0, dy), min(h, h + dy))
    yd = slice(max(0, -dy), min(h, h - dy))
    xs = slice(max(0, dx), min(w, w + dx))
    xd = slice(max(0, -dx), min(w, w - dx))
    out[ys, xs] = m[yd, xd]
    return out


def volume(c, mask, base, shadow=None, light=None, depth=1.6, rim=0.9, gloss=0.0):
    """Cartoon volume on a shape: the base colour, a soft core shadow on the side
    away from the light (bottom right), a light rim on the lit side (top left),
    an optional soft highlight; then the shape is laid down."""
    if mask.sum() == 0:
        return mask
    base_a = np.array(base) / 255.0
    sh = np.array(shadow) / 255.0 if shadow else base_a * 0.68 + np.array([0.05, 0.0, 0.05])
    li = np.array(light) / 255.0 if light else np.minimum(1, base_a * 1.18 + 0.06)
    d = depth * K
    # the core shadow: where the shape, pushed toward the light, no longer covers
    core = np.clip(mask - _shift(mask, -d, -d * 1.1), 0, 1)
    core = _blur(core, K * 0.9) * mask
    lit = np.clip(mask - _shift(mask, d * 0.6, d * 0.7), 0, 1)
    lit = _blur(lit, K * 0.6) * mask * rim
    col = np.ones(mask.shape + (3,)) * base_a
    col = col * (1 - core[..., None]) + sh * core[..., None]
    col = col * (1 - lit[..., None]) + li * lit[..., None]
    if gloss:
        ys, xs = np.nonzero(mask > 0.5)
        cx, cy = xs.mean() - (xs.max() - xs.min()) * 0.18, ys.mean() - (ys.max() - ys.min()) * 0.22
        r = (xs.max() - xs.min()) * 0.2
        g = np.clip(1 - np.hypot(c.xx - cx, (c.yy - cy) * 1.3) / max(r, 1), 0, 1) ** 2 * mask * gloss
        col = col * (1 - g[..., None]) + np.ones(3) * g[..., None]
    c.rgb = c.rgb * (1 - mask[..., None]) + col * mask[..., None]
    c.a = np.maximum(c.a, mask)
    return mask


def fur_edge(c, mask, colour, count=60, length=1.0, seed=7):
    """Little fur tufts breaking the silhouette (strokes outward from the edge)."""
    import random
    rnd = random.Random(seed)
    edge = np.clip(_blur(mask, K * 0.35) - _blur(mask, K * 0.9), 0, 1)
    ys, xs = np.nonzero((edge > 0.08) & (mask > 0.4))
    if len(xs) == 0:
        return
    cx, cy = xs.mean(), ys.mean()
    m = Image.new("L", (c.w, c.h), 0)
    from PIL import ImageDraw
    d = ImageDraw.Draw(m)
    for _ in range(count):
        i = rnd.randrange(len(xs))
        x, y = xs[i], ys[i]
        a = math.atan2(y - cy, x - cx) + rnd.uniform(-0.5, 0.5)
        ln = length * K * rnd.uniform(0.6, 1.3)
        d.line([(x, y), (x + math.cos(a) * ln, y + math.sin(a) * ln)], fill=255, width=max(2, int(K * 0.45)))
    fm = np.asarray(m).astype(np.float64) / 255.0 * mask  # (inside the edge: soft tufts, never spikes)
    c.put(_blur(fm, K * 0.15) * 0.45, colour)


def almond_eye(c, centre, w, h, iris, angle=0.0, closed=False):
    """A cartoon almond eye: white, a big coloured iris with a dark pupil, a big and
    a small highlight, a dark upper lid line (or a closed happy curve)."""
    x, y = c.p(*centre)
    if closed:
        m = c._mask(lambda d: d.arc([x - w * K, y - h * 0.6 * K, x + w * K, y + h * 1.1 * K], 200, 340, fill=255, width=max(2, int(K * 0.55))))
        c.put(m, (50, 34, 30))
        return
    pts = [(x - w * K, y + h * 0.05 * K), (x - w * 0.55 * K, y - h * 0.92 * K), (x + w * 0.55 * K, y - h * 0.92 * K), (x + w * K, y + h * 0.05 * K),
           (x + w * 0.5 * K, y + h * 0.85 * K), (x - w * 0.5 * K, y + h * 0.85 * K)]  # (a round, friendly top: never a frown)
    eye = c._mask(lambda d: d.polygon(pts, fill=255))
    eye = _blur(eye, K * 0.2)
    c.put(eye, (252, 250, 246))
    ir = c._mask(lambda d: d.ellipse([x - w * 0.62 * K, y - h * 0.95 * K, x + w * 0.62 * K, y + h * 0.95 * K], fill=255)) * eye
    c.put(ir, iris)
    lower = c._mask(lambda d: d.ellipse([x - w * 0.5 * K, y - h * 0.1 * K, x + w * 0.5 * K, y + h * 0.95 * K], fill=255)) * ir
    c.put(_blur(lower, K * 0.4) * ir * 0.5, tuple(min(255, int(v * 1.35 + 30)) for v in iris))
    pu = c._mask(lambda d: d.ellipse([x - w * 0.3 * K, y - h * 0.65 * K, x + w * 0.3 * K, y + h * 0.6 * K], fill=255)) * ir
    c.put(pu, (24, 16, 16))
    for sx, sy, r, a in ((-0.2, -0.36, 0.32, 1.0), (0.3, 0.38, 0.15, 0.85)):
        px, py = x + sx * w * K, y + sy * h * K
        m = c._mask(lambda d, px=px, py=py, r=r: d.ellipse([px - r * w * K, py - r * w * K, px + r * w * K, py + r * w * K], fill=255))
        c.put(m * a, (255, 255, 255))
    lid = c._mask(lambda d: d.arc([x - w * 1.02 * K, y - h * 0.98 * K, x + w * 1.02 * K, y + h * 0.95 * K], 195, 345, fill=255, width=max(2, int(K * 0.38))))
    c.put(_blur(lid, K * 0.1), (52, 34, 30))  # (a thin curve following the eye's round top)


def brush_fur(c, mask, base, flow=(0.0, -1.0), count=260, length=1.1, width=0.3, seed=11, light=1.16, dark=0.8, alpha=0.38,
              hue_shadow=(0.92, 0.84, 1.0)):
    """Painted fur: many short brush strokes laid along the fur's flow, in a few
    tones (lighter on the lit side, darker and a little cooler in the shade),
    clipped to the shape."""
    import random
    from PIL import ImageDraw
    rnd = random.Random(seed)
    ys, xs = np.nonzero(mask > 0.55)
    if len(xs) == 0:
        return
    cx, cy = xs.mean(), ys.mean()
    span = max(xs.max() - xs.min(), ys.max() - ys.min(), 1)
    base_a = np.array(base) / 255.0
    layers = {"light": Image.new("L", (c.w, c.h), 0), "dark": Image.new("L", (c.w, c.h), 0), "mid": Image.new("L", (c.w, c.h), 0)}
    draws = {k: ImageDraw.Draw(v) for k, v in layers.items()}
    fa = math.atan2(-flow[1], flow[0])
    for _ in range(count):
        i = rnd.randrange(len(xs))
        x, y = xs[i], ys[i]
        side = ((x - cx) * -0.6 + (y - cy) * -0.8) / span
        tone = "light" if side > 0.12 + rnd.uniform(-0.15, 0.15) else ("dark" if side < -0.1 + rnd.uniform(-0.15, 0.15) else "mid")
        a = fa + rnd.uniform(-0.45, 0.45)
        ln = length * K * rnd.uniform(0.6, 1.3)
        mx, my = x + math.cos(a) * ln * 0.5 + rnd.uniform(-1, 1) * K * 0.15, y + math.sin(a) * ln * 0.5
        draws[tone].line([(x, y), (mx, my), (x + math.cos(a) * ln, y + math.sin(a) * ln)], fill=255, width=max(1, int(width * K)), joint="curve")
    for tone, img in layers.items():
        m = _blur(np.asarray(img).astype(np.float64) / 255.0, K * 0.08) * mask * alpha
        col = np.minimum(1, base_a * light + 0.03) if tone == "light" else (base_a * dark * np.array(hue_shadow) if tone == "dark" else base_a * 0.96)
        c.rgb = c.rgb * (1 - m[..., None]) + col * m[..., None]


def tufts(c, mask, base, where=(0.0, 0.0), radius=4.0, count=18, length=1.2, seed=13, outward=True):
    """Fur tufts that break the outline (cheeks, chest ruff): little tapered
    strands growing out from the shape near `where`, in the shape's own colour."""
    import random
    from PIL import ImageDraw
    rnd = random.Random(seed)
    edge = np.clip(_blur(mask, K * 0.3) - _blur(mask, K * 0.8), 0, 1)
    wx, wy = c.p(*where)
    ys, xs = np.nonzero((edge > 0.05) & (np.hypot(c.xx - wx, c.yy - wy) < radius * K))
    if len(xs) == 0:
        return
    ys0, xs0 = np.nonzero(mask > 0.5)
    cx, cy = xs0.mean(), ys0.mean()
    m = Image.new("L", (c.w, c.h), 0)
    d = ImageDraw.Draw(m)
    for _ in range(count):
        i = rnd.randrange(len(xs))
        x, y = xs[i], ys[i]
        a = math.atan2(y - cy, x - cx) + rnd.uniform(-0.6, 0.6)
        ln = length * K * rnd.uniform(0.7, 1.3)
        w = K * 0.55
        tip = (x + math.cos(a) * ln, y + math.sin(a) * ln)
        nx, ny = -math.sin(a) * w, math.cos(a) * w
        d.polygon([(x + nx, y + ny), (x - nx, y - ny), tip], fill=255)
    tm = np.asarray(m).astype(np.float64) / 255.0
    col = np.ones(tm.shape + (3,)) * (np.array(base) / 255.0)
    c.rgb = c.rgb * (1 - tm[..., None]) + col * tm[..., None]
    c.a = np.maximum(c.a, tm)
