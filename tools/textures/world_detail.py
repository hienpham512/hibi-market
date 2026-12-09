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

N = 512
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


def wood():
    warp = fbm(2.6, 1.0, 1.0)
    streak = fbm(2.2, 0.12, 1.0)  # (long along U, soft across V: grain, not noise)
    rings = 0.5 + 0.5 * np.sin((np.mgrid[0:N, 0:N][0] / N * 18 + warp * 3.0) * 2 * np.pi)
    h = 0.55 * streak + 0.3 * rings + 0.15 * fbm(2.4)
    seam = (np.mgrid[0:N, 0:N][0] % 128) < 3  # (plank seams every quarter, across V)
    h = np.where(seam, h * 0.3, h)
    detail = 0.5 + (h - 0.5) * 0.34
    detail = np.where(seam, 0.28, detail)
    save("wood", detail, h, 6.0)


def plaster():
    mottle = fbm(2.8)
    speck = fbm(0.6)
    stain = np.clip(fbm(3.2, 1.0, 0.4) - 0.55, 0, 1) * 2.0  # (a few soft vertical stains)
    detail = 0.5 + (mottle - 0.5) * 0.16 + (speck - 0.5) * 0.08 - stain * 0.12
    save("plaster", detail, 0.6 * mottle + 0.4 * speck, 2.5)


def tile():
    y, x = np.mgrid[0:N, 0:N] / N
    rows = 8
    v = (y * rows) % 1.0
    row = np.floor(y * rows).astype(int)
    cols = 10
    u = (x * cols + 0.5 * (row % 2)) % 1.0
    col = np.floor(x * cols + 0.5 * (row % 2)).astype(int)
    lap = v ** 0.7  # (each course rises to its lower edge, where it laps over the next)
    edge = np.exp(-((1 - v) / 0.06) ** 2)  # (the shadowed lower lip)
    seam = np.exp(-(np.minimum(u, 1 - u) / 0.035) ** 2)
    r = np.random.default_rng(11)
    tone = r.random((rows + 1, cols + 2))[row % (rows + 1), col % (cols + 2)]
    grime = np.clip(fbm(2.4, 0.3, 1.0, seed=5) - 0.4, 0, 1)  # (streaks running down the slope)
    h = lap - 0.6 * edge - 0.3 * seam + 0.1 * fbm(1.0)
    detail = 0.5 + (tone - 0.5) * 0.22 + (lap - 0.5) * 0.18 - edge * 0.25 - seam * 0.12 - grime * 0.18
    save("tile", detail, h, 9.0)


def stone():
    dist, cell, tones = voronoi(64)
    mortar = np.clip(dist / 0.012, 0, 1)
    dome = np.clip(dist / 0.05, 0, 1) ** 0.6
    grain = fbm(0.8)
    h = dome * 0.8 + grain * 0.2
    detail = (0.5 + (tones[cell] - 0.5) * 0.3 + (grain - 0.5) * 0.15) * (0.45 + 0.55 * mortar)
    save("stone", detail, h, 8.0)


def straw():
    fibres = fbm(2.0, 1.0, 0.1)  # (long along V)
    clumps = fbm(2.6)
    h = 0.7 * fibres + 0.3 * clumps
    detail = 0.5 + (fibres - 0.5) * 0.32 + (clumps - 0.5) * 0.15
    save("straw", detail, h, 7.0)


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
    for make in (wood, plaster, tile, stone, straw, paper, plain):
        make()
