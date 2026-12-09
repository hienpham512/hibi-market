"""Tileable detail textures for the soft style (D115): for each material family, a detail map (grey, 0.5 = the
painted colour, darker and lighter around it) and a normal map, 512 px, seamless. soft.gdshader lays them over the
models' own colours, projected from three sides in the model's own space.

  python3 tools/textures/world_detail.py        # writes assets/textures/detail/<family>_detail.png, _normal.png

Families: wood (grain along U), plaster (mottled, fine speckle), tile (kawara courses along U, tile seams, grime),
stone (cobbles with mortar), straw (fibres along V), paper (fine fibre), plain (a soft mottling for everything else).
"""
import os

import numpy as np
from PIL import Image

N = 1024  # (D179: finer, more real detail)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures", "detail")
rng = np.random.default_rng(7)


def fbm(beta=2.0, scale_x=1.0, scale_y=1.0, seed=None):
    """Periodic noise by spectral synthesis (1/f^beta), stretched by scale_x/scale_y (bigger = finer along that
    axis), normalised to 0..1."""
    r = np.random.default_rng(seed) if seed is not None else rng
    fx = np.fft.fftfreq(N)[None, :] * N / scale_x
    fy = np.fft.fftfreq(N)[:, None] * N / scale_y
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    spectrum = (r.normal(size=(N, N)) + 1j * r.normal(size=(N, N))) / f ** (beta / 2.0)
    spectrum[0, 0] = 0
    out = np.real(np.fft.ifft2(spectrum))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def voronoi(count, seed=3):
    """Periodic Voronoi: distance to the nearest edge (0 at mortar lines), and each pixel's cell index."""
    r = np.random.default_rng(seed)
    side = int(round(count ** 0.5))  # (a jittered grid: cobbles of even size, no slivers)
    gy, gx = np.mgrid[0:side, 0:side]
    pts = np.stack([(gx.ravel() + 0.5 + r.uniform(-0.3, 0.3, side * side)) / side,
                    (gy.ravel() + 0.5 + r.uniform(-0.3, 0.3, side * side)) / side], -1) % 1.0
    count = side * side
    y, x = np.mgrid[0:N, 0:N] / N
    d1 = np.full((N, N), 9.0)
    d2 = np.full((N, N), 9.0)
    cell = np.zeros((N, N), dtype=int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(x - px)
        dx = np.minimum(dx, 1 - dx)
        dy = np.abs(y - py)
        dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        cell = np.where(closer, i, cell)
        d1 = np.where(closer, d, d1)
    return d2 - d1, cell, r.random(count)


def save(name, detail, height, strength):
    os.makedirs(OUT, exist_ok=True)
    d = np.clip(detail, 0, 1)
    Image.fromarray((d * 255).astype(np.uint8)).save(os.path.join(OUT, f"{name}_detail.png"))
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    nz = np.ones_like(height)
    length = np.sqrt(gx * gx + gy * gy + nz * nz)
    nrm = np.stack([-gx / length, gy / length, nz / length], -1) * 0.5 + 0.5
    Image.fromarray((nrm * 255).astype(np.uint8)).save(os.path.join(OUT, f"{name}_normal.png"))
    print("wrote", name)


def _lines(img_size, count, length, width, angle_fn, seed, lo=0.0, hi=1.0, wrap=True):
    """D179: many short fine strokes (straw strands, cracks), drawn wrapped so the texture tiles; returns 0..1."""
    from PIL import ImageDraw
    r = np.random.default_rng(seed)
    im = Image.new("L", (img_size, img_size), 128)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = r.uniform(0, img_size), r.uniform(0, img_size)
        a = angle_fn(r)
        L = r.uniform(*length)
        v = int(255 * r.uniform(lo, hi))
        for ox in ((-img_size, 0, img_size) if wrap else (0,)):
            for oy in ((-img_size, 0, img_size) if wrap else (0,)):
                d.line([(x + ox, y + oy), (x + ox + np.cos(a) * L, y + oy + np.sin(a) * L)], fill=v, width=int(r.uniform(*width)))
    return np.asarray(im, dtype=np.float32) / 255.0


def wood():
    """D179, realistic wood: planks (seams across V) each its own tone and grain: flowing grain lines along U bent round
    the odd knot, fine pores, the seams dark and a little worn."""
    y, x = np.mgrid[0:N, 0:N] / N
    planks = 4
    pv = (y * planks) % 1.0
    pid = np.floor(y * planks).astype(int)
    r = np.random.default_rng(21)
    offs = r.uniform(0, 10, planks + 1)[pid]
    tone = r.uniform(-0.12, 0.12, planks + 1)[pid]
    warp = fbm(2.8, 1.0, 1.0, seed=31) * 2.4 + fbm(2.2, 0.25, 1.0, seed=32) * 1.2
    knots = np.zeros((N, N))
    for k in range(5):  # (knots: the grain swirls round them)
        kx, ky = r.uniform(0, 1), (r.integers(0, planks) + r.uniform(0.3, 0.7)) / planks
        dx = np.minimum(np.abs(x - kx), 1 - np.abs(x - kx)) * 3.0
        dy = (y - ky) * planks * 1.6
        dd = np.sqrt(dx * dx + dy * dy)
        knots += np.exp(-dd * dd * 18) * 1.6
        warp += np.exp(-dd * dd * 4) * 1.2
    phase = (pv * 7 + offs + warp * 0.7) % 1.0
    grain = 1.0 - np.exp(-((np.minimum(phase, 1 - phase)) / 0.06) ** 2)  # (distinct flowing grain lines, darker)
    grain = 0.6 * grain + 0.4 * (0.5 + 0.5 * np.sin((pv * 7 + offs + warp * 0.7) * 2 * np.pi))
    pores = fbm(1.4, 0.08, 1.0, seed=33)
    h = 0.55 * grain + 0.25 * pores + 0.2 * fbm(2.4, seed=34)
    seam = np.exp(-(np.minimum(pv, 1 - pv) / 0.012) ** 2)
    h = h * (1 - 0.7 * seam)
    detail = 0.5 + tone + (grain - 0.5) * 0.3 + (pores - 0.5) * 0.12 - knots * 0.18 - seam * 0.32
    save("wood", detail, h, 7.0)


def plaster():
    """D179, realistic lime plaster: trowel sweeps, a soft mottle, fine speckle, faint hairline cracks, rain stains
    running down from the top and grime low down (V up the wall)."""
    y, x = np.mgrid[0:N, 0:N] / N
    mottle = fbm(2.8, seed=41)
    speck = fbm(0.5, seed=42)
    sweep = 0.5 + 0.5 * np.sin((x * 6 + fbm(2.6, seed=43) * 2.0 + y * 2) * 2 * np.pi)  # (trowel arcs)
    cracks = _lines(N, 60, (8, 30), (1, 2), lambda r: r.uniform(0, 2 * np.pi), seed=44, lo=0.3, hi=0.42)
    cracks = np.clip((0.5 - cracks) * 4, 0, 1)
    stain = np.clip(fbm(3.0, 1.0, 0.25, seed=45) - 0.55, 0, 1) * 2.4
    detail = 0.5 + (mottle - 0.5) * 0.18 + (speck - 0.5) * 0.08 + (sweep - 0.5) * 0.05 - stain * 0.16 - cracks * 0.2
    save("plaster", detail, 0.5 * mottle + 0.3 * speck + 0.2 * sweep - cracks * 0.3, 3.0)


def tile():
    """D179, realistic Japanese kawara: wavy pantiles in columns along V (rounded and hollow by turns across U),
    courses overlapping down the slope with a shadowed lower lip, each tile its own tone, grime streaks."""
    y, x = np.mgrid[0:N, 0:N] / N
    cols = 8
    rows = 8
    wave = np.sin(x * cols * 2 * np.pi)  # (+1 the rounded crest, -1 the hollow)
    v = (y * rows) % 1.0
    row = np.floor(y * rows).astype(int)
    col = np.floor(x * cols).astype(int)
    lap = v ** 0.6
    lip = np.exp(-((1 - v) / 0.05) ** 2)
    r = np.random.default_rng(51)
    tone = r.uniform(-0.1, 0.1, (rows + 1, cols + 1))[row % (rows + 1), col % (cols + 1)]
    grime = np.clip(fbm(2.4, 0.25, 1.0, seed=52) - 0.42, 0, 1)
    h = 0.55 * (0.5 + 0.5 * wave) + 0.35 * lap - 0.5 * lip + 0.05 * fbm(1.0, seed=53)
    light = 0.5 + 0.5 * np.cos(x * cols * 2 * np.pi - 0.9)  # (one side of each wave catching the light)
    detail = 0.5 + tone + (light - 0.5) * 0.22 + (lap - 0.5) * 0.14 - lip * 0.3 - grime * 0.2 - (wave < -0.6) * 0.06
    save("tile", detail, h, 10.0)


def stone():
    """D179, realistic stonework: rounded stones of mixed sizes, each its own tone and pitted surface, darker towards
    its edges, set in deep mortar."""
    dist, cell, tones = voronoi(49, seed=61)
    mortar = np.clip(dist / 0.014, 0, 1)
    dome = np.clip(dist / 0.07, 0, 1) ** 0.5
    pits = fbm(0.6, seed=62)
    grain = fbm(1.6, seed=63)
    h = dome * 0.75 + grain * 0.15 + pits * 0.1
    gx = np.roll(h, -2, 1) - np.roll(h, 2, 1)
    gy = np.roll(h, -2, 0) - np.roll(h, 2, 0)
    lit = np.clip(0.5 - (gx * 0.7 + gy * 0.7) * 6.0, 0, 1)  # (each stone rounded: lit on its upper side, shaded below)
    detail = (0.5 + (tones[cell] - 0.5) * 0.36 + (grain - 0.5) * 0.14 + (pits - 0.5) * 0.1 + (lit - 0.5) * 0.4) * (0.35 + 0.65 * mortar)
    save("stone", detail, h, 9.0)


def straw():
    """D179, realistic thatch surface: long coarse straws laid down the slope (V), in clumps and combed bundles, the
    colour patchy (weathered grey patches, fresher golden ones), no hard lines (the model's courses give the layers)."""
    strands = _lines(N, 7000, (90, 300), (2, 5), lambda r: np.pi / 2 + r.uniform(-0.14, 0.14), seed=71, lo=0.2, hi=0.85)
    fine = _lines(N, 9000, (30, 90), (1, 2), lambda r: np.pi / 2 + r.uniform(-0.2, 0.2), seed=73, lo=0.3, hi=0.75)
    clumps = fbm(2.2, 0.6, 1.0, seed=72)
    patches = fbm(3.0, seed=74)
    h = 0.5 * strands + 0.2 * fine + 0.3 * clumps
    detail = 0.5 + (strands - 0.5) * 0.4 + (fine - 0.5) * 0.15 + (clumps - 0.5) * 0.18 + (patches - 0.5) * 0.22
    save("straw", detail, h, 8.0)


def strawend():
    """D179, a thatch's cut eave seen end-on: tightly packed straw ends (tiny dark-centred rings) in layered bands,
    darker deeper in."""
    from PIL import ImageDraw
    r = np.random.default_rng(81)
    im = Image.new("L", (N, N), 110)
    d = ImageDraw.Draw(im)
    for _ in range(26000):
        x, y = r.uniform(0, N), r.uniform(0, N)
        rad = r.uniform(3, 7)
        v = int(r.uniform(150, 230))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d.ellipse((x + ox - rad, y + oy - rad * 0.8, x + ox + rad, y + oy + rad * 0.8), fill=v)
                d.ellipse((x + ox - rad * 0.35, y + oy - rad * 0.3, x + ox + rad * 0.35, y + oy + rad * 0.3), fill=int(v * 0.45))
    ends = np.asarray(im, dtype=np.float32) / 255.0
    y = np.mgrid[0:N, 0:N][0] / N
    bands = 0.5 + 0.5 * np.sin(y * 5 * 2 * np.pi + fbm(2.4, 1.0, 0.3, seed=82) * 2)
    detail = 0.5 + (ends - 0.5) * 0.6 + (bands - 0.5) * 0.12
    save("strawend", detail, ends * 0.8 + bands * 0.2, 6.0)


def paper():
    fibre = fbm(0.9, 0.3, 0.3)
    detail = 0.5 + (fibre - 0.5) * 0.06
    save("paper", detail, fibre, 1.0)


def plain():
    m = fbm(2.6)
    s = fbm(0.8)
    detail = 0.5 + (m - 0.5) * 0.12 + (s - 0.5) * 0.06
    save("plain", detail, 0.7 * m + 0.3 * s, 2.0)


if __name__ == "__main__":
    for make in (wood, plaster, tile, stone, straw, strawend, paper, plain):
        make()
