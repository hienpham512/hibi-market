"""An empty lot waiting for a building (docs/game-flow.md section 2): a patch of raked earth, four stakes with a
straw rope round it, a small wooden sign, a stack of timber and a few stones. Built with the market kit.

  blender -b --factory-startup --python tools/blender/town_lot.py

Writes assets/models/world/town_lot.glb (5 x 4.4 m, base at z=0, front -Y).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402

R = random.Random(3)
EARTH = (0.72, 0.58, 0.42)
EARTH_DARK = (0.62, 0.48, 0.34)
STAKE = (0.70, 0.52, 0.34)
ROPE = (0.88, 0.78, 0.52)
TIMBER = (0.86, 0.68, 0.46)
STONE = (0.74, 0.72, 0.66)
PAPER = (0.98, 0.95, 0.86)


def main():
    k.reset()
    w, d = 5.0, 4.4
    k.box("Earth", (w, d, 0.08), (0, 0, 0.04), k.mat("Earth", EARTH), bevel=0.04)
    for i in range(7):  # (raked lines)
        y = -d / 2 + 0.5 + i * (d - 1.0) / 6
        k.box(f"Rake{i}", (w - 0.8, 0.06, 0.02), (0, y, 0.085), k.mat("Rake", EARTH_DARK), bevel=0.0, segments=1)
    corners = [(-w / 2 + 0.15, -d / 2 + 0.15), (w / 2 - 0.15, -d / 2 + 0.15), (w / 2 - 0.15, d / 2 - 0.15), (-w / 2 + 0.15, d / 2 - 0.15)]
    for i, (x, y) in enumerate(corners):
        k.box(f"Stake{i}", (0.1, 0.1, 0.7), (x, y, 0.35), k.mat("Stake", STAKE), bevel=0.02)
    for i in range(4):  # (the rope, sagging a little between stakes)
        (x0, y0), (x1, y1) = corners[i], corners[(i + 1) % 4]
        length = math.dist((x0, y0), (x1, y1))
        k.cyl(f"Rope{i}", 0.025, length, ((x0 + x1) / 2, (y0 + y1) / 2, 0.55), k.mat("Rope", ROPE), verts=8,
              rot=(0, math.pi / 2, math.atan2(y1 - y0, x1 - x0)))
        for j in range(3):  # (paper shide hanging from the rope)
            t = (j + 1) / 4
            k.box(f"Shide{i}_{j}", (0.08, 0.02, 0.18), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0.44), k.mat("Shide", PAPER),
                  bevel=0.0, segments=1, rot=(0, 0, math.atan2(y1 - y0, x1 - x0)))
    k.box("SignPost", (0.1, 0.1, 1.1), (-1.3, -d / 2 - 0.15, 0.55), k.mat("Stake", STAKE), bevel=0.02)
    k.box("Sign", (0.9, 0.06, 0.55), (-1.3, -d / 2 - 0.2, 1.0), k.mat("Board", TIMBER), bevel=0.03)
    k.box("SignPaper", (0.7, 0.01, 0.38), (-1.3, -d / 2 - 0.24, 1.0), k.mat("Paper", PAPER), bevel=0.0, segments=1)
    for i in range(4):  # (a stack of timber at the back)
        k.box(f"Timber{i}", (1.8, 0.16, 0.16), (1.1, d / 2 - 0.6 - (i % 2) * 0.18, 0.16 + (i // 2) * 0.17),
              k.mat("Timber", TIMBER), bevel=0.02)
    for i in range(5):
        k.blob(f"Stone{i}", (0.3, 0.26, 0.18), (R.uniform(-2, 2), R.uniform(-1.6, 1.6), 0.1), k.mat("Stone", STONE))
    k.export(os.path.abspath("assets/models/world/town_lot.glb"))


main()
