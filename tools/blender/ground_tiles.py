"""Ground tiles the market's build mode needs that the decoration set lacks (D75): a packed-earth path tile.
2 x 2 m, top at z = 0.06, tiles seamlessly. Built with the market kit.

  blender -b --factory-startup --python tools/blender/ground_tiles.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402

R = random.Random(4)


def dirt():
    k.reset()
    with k.unchunked():
        k.box("Earth", (2.0, 2.0, 0.06), (0, 0, 0.03), k.mat("Earth", (0.70, 0.56, 0.40)), bevel=0.0, segments=1)
        for i in range(9):
            k.blob(f"Pebble{i}", (0.12, 0.1, 0.05), (R.uniform(-0.85, 0.85), R.uniform(-0.85, 0.85), 0.06),
                   k.mat("Pebble", (0.62, 0.58, 0.52)), subdiv=1)
        for i in range(4):
            k.box(f"Rut{i}", (1.9, 0.05, 0.01), (0, -0.6 + i * 0.4, 0.062), k.mat("Rut", (0.62, 0.48, 0.34)), bevel=0.0, segments=1)
    k.export(os.path.abspath("assets/models/world/tile_dirt_a.glb"))


dirt()
