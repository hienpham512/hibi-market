"""Polish-05 §8 (D1269): Hoshimi-jima's new places in the realistic style (the owner, 21 Dec: "detailed, respect the
realistic like the crops, trees we have"): real parts at their real sizes, stones one by one, boards with seams, real
tiles, every repeated piece its own shade and state; each place abandoned (_ruin) and restored.

  blender -b --factory-startup --python tools/blender/island_p5.py -- [names]     # nothing: all

Writes assets/models/world/<name>.glb (front -Y, base at z 0, metres).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402,F401
from mathutils import Vector  # noqa: E402
import market_kit as k  # noqa: E402
import world_objects as wo  # noqa: E402
import real_props as rp  # noqa: E402

OUT = os.path.abspath("assets/models/world")
WOOD = (0.62, 0.45, 0.29)
WOOD_OLD = (0.55, 0.52, 0.47)
TILE = (0.34, 0.36, 0.40)
STONE = (0.60, 0.59, 0.55)
WATER = (0.42, 0.70, 0.72)
LEAF_BROWN = [(0.55, 0.36, 0.18), (0.66, 0.48, 0.22), (0.45, 0.30, 0.16), (0.72, 0.58, 0.30)]


def shades(name, base, rnd, n=4, a=0.06):
    return [k.mat(name, rp.jit(base, rnd, a), grain=name.startswith(("Wood", "Board", "Plank"))) for _ in range(n)]


def steam(rnd, centre, n, mat):
    """Wisps of steam rising and curling over the hot water: thin twisting ribbons, each its own height."""
    cx, cy, cz = centre
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.2, 1.0)
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        h = rnd.uniform(0.5, 1.0)
        ph = rnd.uniform(0, math.tau)
        pts = [(x + 0.22 * math.sin(ph + t * 7.0) * t, y + 0.22 * math.cos(ph + t * 6.0) * t, cz + 0.05 + h * t) for t in [q / 12 for q in range(13)]]
        wo.sweep("Steam", pts, 0.035, 0.012, mat)


def leaf_litter(rnd, centre, r, z, n, mats):
    """Dry leaves fallen in a heap, one by one, each its own size, colour and turn."""
    cx, cy = centre
    for i in range(n):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
        s = rnd.uniform(0.05, 0.1)
        k.box("Leaf", (s, s * 0.6, 0.006), (cx + math.cos(a) * d, cy + math.sin(a) * d, z + rnd.uniform(0, 0.08)), rnd.choice(mats),
              bevel=0, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0, math.tau)), segments=1)


def vine(rnd, a, b, mat, leaf_mats, leaves=8):
    """A creeper up a wall: a thin wandering stem and its leaves."""
    pts = []
    for i in range(9):
        t = i / 8
        pts.append(tuple(Vector(a).lerp(Vector(b), t) + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.02, 0.02), 0))))
    wo.sweep("Vine", pts, 0.02, 0.02, mat)
    for i in range(leaves):
        p = Vector(pts[rnd.randrange(1, 8)])
        k.box("VineLeaf", (0.07, 0.01, 0.06), tuple(p + Vector((rnd.uniform(-0.05, 0.05), -0.02, rnd.uniform(-0.03, 0.03)))), rnd.choice(leaf_mats),
              bevel=0, rot=(rnd.uniform(-0.4, 0.4), 0, rnd.uniform(-0.6, 0.6)), segments=1)


def stool(rnd, loc, mats):
    """A little wooden bath stool: a seat board on two legs."""
    x, y, z = loc
    rp.plank("Stool", (0.32, 0.18, 0.03), (x, y, z + 0.2), mats, rnd)
    for dx in (-0.12, 0.12):
        rp.plank("StoolLeg", (0.03, 0.16, 0.19), (x + dx, y, z + 0.095), mats, rnd)


# --- the onsen -----------------------------------------------------------------------------------------------------

def onsen(old):
    """The island's hot spring: a rock-edged outdoor bath (rotenburo) steaming under a bamboo spout, a small bathhouse of
    boards on a stone footing with a lattice window, a tiled roof and a noren at its door, a bamboo fence for privacy,
    stacked buckets and stools, a stone lantern. Abandoned: the bath dry and full of leaves, the roof sagging with tiles
    gone (some fallen on the ground), boards missing, the fence fallen, creepers, moss."""
    k.reset()
    rnd = random.Random(612 if old else 611)
    wood = shades("WoodBoard", WOOD_OLD if old else WOOD, rnd, 5, 0.06)
    dark = shades("WoodPost", (0.40, 0.30, 0.22) if not old else (0.42, 0.40, 0.37), rnd, 3, 0.04)
    stones = shades("Stone", STONE, rnd, 5, 0.07)
    moss = k.mat("Moss", (0.38, 0.50, 0.25))
    tiles = shades("Tile", TILE, rnd, 4, 0.04)
    bamboo = shades("Bamboo", (0.62, 0.66, 0.36) if not old else (0.70, 0.64, 0.46), rnd, 3, 0.05)
    # the bathhouse (centred at x 0, y 1.6): stone footing, posts, board walls, a lattice window, the door and noren
    W, D, H, y0 = 3.2, 2.4, 2.2, 1.6
    for sx, sy in ((-W / 2, -D / 2), (W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2)):
        k.box("Post", (0.14, 0.14, H), (sx, y0 + sy, H / 2 + 0.25), rnd.choice(dark), bevel=0.02, segments=1)
    for i in range(int((W + D) * 2 / 0.4)):  # the footing: one stone at a time all round
        t = i / int((W + D) * 2 / 0.4)
        per = t * 2 * (W + D)
        if per < W:
            p = (-W / 2 + per, y0 - D / 2)
        elif per < W + D:
            p = (W / 2, y0 - D / 2 + per - W)
        elif per < 2 * W + D:
            p = (W / 2 - (per - W - D), y0 + D / 2)
        else:
            p = (-W / 2, y0 + D / 2 - (per - 2 * W - D))
        k.box("FootingStone", (0.38, 0.32, rnd.uniform(0.2, 0.28)), (p[0], p[1], 0.12), rnd.choice(stones), bevel=0.04, rot=(0, 0, rnd.uniform(-0.08, 0.08)), segments=1)
    k.box("Floor", (W, D, 0.06), (0, y0, 0.28), rnd.choice(dark), bevel=0.01, segments=1)
    gaps = {2, 5, 9} if old else set()
    for side, (xa, xb, yy, axis) in enumerate(((-W / 2, W / 2, y0 + D / 2, "x"), (y0 - D / 2, y0 + D / 2, -W / 2, "y"), (y0 - D / 2, y0 + D / 2, W / 2, "y"))):
        u, n = xa, 0
        while u < xb - 0.02:
            wdt = min(rnd.uniform(0.16, 0.24), xb - u)
            if n not in gaps or side != 0:
                if axis == "x":
                    rp.plank("Board", (wdt - 0.008, 0.03, H - 0.05), (u + wdt / 2, yy, 0.3 + H / 2), wood, rnd)
                else:
                    rp.plank("Board", (0.03, wdt - 0.008, H - 0.05), (yy, u + wdt / 2, 0.3 + H / 2), wood, rnd)
            u += wdt
            n += 1
    # the front: boards each side of the door, a lattice window, the door with a noren
    fy = y0 - D / 2
    for xa, xb in ((-W / 2, -0.5), (0.5, W / 2)):
        u = xa
        while u < xb - 0.02:
            wdt = min(rnd.uniform(0.16, 0.24), xb - u)
            rp.plank("Board", (wdt - 0.008, 0.03, H - 0.05), (u + wdt / 2, fy, 0.3 + H / 2), wood, rnd)
            u += wdt
    shoji = k.mat("Shoji", (0.95, 0.91, 0.80) if not old else (0.72, 0.68, 0.60), glow=not old)
    k.box("Window", (0.8, 0.02, 0.55), (-1.0, fy - 0.025, 1.55), shoji, bevel=0)
    for i in range(6):
        k.box("Lattice", (0.025, 0.03, 0.55), (-1.35 + 0.14 * i, fy - 0.04, 1.55), rnd.choice(dark), bevel=0)
    for i in range(4):
        k.box("Lattice", (0.8, 0.03, 0.025), (-1.0, fy - 0.04, 1.32 + 0.15 * i), rnd.choice(dark), bevel=0)
    k.box("DoorDark", (1.0, 0.02, 1.9), (0, fy, 1.25), k.mat("Dark", (0.12, 0.10, 0.08)), bevel=0)
    if not old:
        noren = [k.mat("Noren", c) for c in ((0.24, 0.32, 0.52), (0.26, 0.34, 0.55))]
        for i in range(3):  # three panels of indigo cloth, a white wave line painted on each
            k.box("Noren", (0.31, 0.015, 0.7), (-0.33 + 0.33 * i, fy - 0.05, 1.82), noren[i % 2], bevel=0, rot=(rnd.uniform(-0.05, 0.05), 0, 0))
            k.box("NorenWave", (0.26, 0.017, 0.03), (-0.33 + 0.33 * i, fy - 0.06, 1.62), k.mat("NorenWhite", (0.94, 0.93, 0.88)), bevel=0)
        k.cyl("NorenRod", 0.02, 1.15, (0, fy - 0.05, 2.18), rnd.choice(bamboo), verts=6, rot=(0, math.pi / 2, 0))
    # the roof: real tiles (abandoned: rows gone, a sag, fallen tiles)
    if not old:
        rp.tile_roof(rnd, "RoofTile", W, D, 0.9, 0.3 + H, tiles, overhang=0.4)
        for obj in [o for o in bpy.data.objects if o.name.startswith(("RoofTile", "PlankRoofBoard"))]:
            obj.location.y += y0
    else:
        rp.tile_roof(rnd, "RoofTile", W, D, 0.75, 0.25 + H, tiles, overhang=0.4)
        for obj in [o for o in bpy.data.objects if o.name.startswith(("RoofTile", "PlankRoofBoard"))]:
            obj.location.y += y0
            if obj.name.startswith("RoofTile") and rnd.random() < 0.22:
                bpy.data.objects.remove(obj)
        for i in range(14):  # fallen tiles on the ground, some broken
            k.cyl("FallenTile", 0.08, rnd.uniform(0.12, 0.3), (rnd.uniform(-2.2, 2.2), rnd.uniform(-0.5, 0.2), 0.04), rnd.choice(tiles),
                  verts=6, r2=0.07, rot=(math.pi / 2, rnd.uniform(-0.3, 0.3), rnd.uniform(0, math.tau)))
        vmat = k.mat("Vine", (0.30, 0.38, 0.18))
        vleaf = shades("VineLeaf", (0.32, 0.50, 0.22), rnd, 3, 0.06)
        for x in (-1.4, 1.2, 0.7):
            vine(rnd, (x, fy - 0.04, 0.3), (x + rnd.uniform(-0.3, 0.3), fy - 0.04, 2.2), vmat, vleaf, leaves=12)
    # the outdoor bath in front: a ring of natural rocks, the water (or leaves), the bamboo spout
    bx, by, br = 0.3, -2.0, 1.35
    for i in range(16):
        a = i / 16 * math.tau
        rr = br * rnd.uniform(0.95, 1.08)
        rp.rock("BathRock", (rnd.uniform(0.5, 0.75), rnd.uniform(0.45, 0.6), rnd.uniform(0.4, 0.55)), (bx + math.cos(a) * rr, by + math.sin(a) * rr * 0.8, 0.0),
                rnd.choice(stones), rnd, sink=0.3)
        if rnd.random() < (0.6 if old else 0.3):
            rp.moss_on(rnd, (bx + math.cos(a) * rr, by + math.sin(a) * rr * 0.8, 0.0), 0.3, 0.45, moss, n=3)
    floor = k.mat("BathFloor", (0.46, 0.44, 0.40))
    k.cyl("BathFloor", br, 0.05, (bx, by, -0.25), floor, verts=24)
    k.cyl("BathFloor", br * 0.97, 0.02, (bx, by, -0.22), floor, verts=24).scale.y = 0.8
    if not old:
        water = k.mat("HotWater", WATER)
        wobj = k.cyl("HotWater", br * 0.95, 0.02, (bx, by, 0.12), water, verts=28)
        wobj.scale.y = 0.8
        steam(rnd, (bx, by, 0.12), 10, k.mat("Steam", (0.97, 0.97, 0.96)))
    else:
        leaf_litter(rnd, (bx, by), br * 0.85, -0.18, 220, [k.mat("DryLeaf", c) for c in LEAF_BROWN])
    sx, sz = bx - br - 1.2, 0.9  # the spout: a bamboo pipe on a forked post, pouring a thin stream (dry when old)
    rp.bamboo("SpoutPost", (sx + 0.3, by + 0.1, 0.0), (sx + 0.3, by + 0.1, sz + 0.1), 0.05, bamboo, rnd)
    rp.bamboo("Spout", (sx + 0.2, by + 0.1, sz + 0.1), (bx - br * 0.55, by + 0.1, sz - 0.1), 0.04, bamboo, rnd)
    if not old:
        wo.sweep("SpoutStream", [(bx - br * 0.55, by + 0.1, sz - 0.12), (bx - br * 0.5, by + 0.1, 0.5), (bx - br * 0.48, by + 0.1, 0.13)], 0.04, 0.04,
                 k.mat("StreamWater", (0.80, 0.92, 0.94)))
    # the bamboo fence along the bath's open side (east), for privacy (fallen in pieces when old)
    fx = bx + br + 0.75
    for i in range(20):
        y = by - 1.9 + i * 0.19
        if old and 5 < i < 12:
            rp.bamboo("FenceFallen", (fx + 0.06, y, 0.06), (fx + rnd.uniform(0.4, 0.9), y + 0.4, 0.06), 0.035, bamboo, rnd)
            continue
        h = rnd.uniform(1.7, 1.85)
        rp.bamboo("Fence", (fx, y, 0.0), (fx, y + rnd.uniform(-0.02, 0.02), h), 0.035, bamboo, rnd)
    rope = k.mat("Rope", (0.74, 0.62, 0.42), grain=True)
    for z in (0.5, 1.2):
        wo.sweep("FenceRail", [(fx - 0.03, by - 1.95, z), (fx - 0.03, by + 1.85, z)], 0.05, 0.05, rnd.choice(bamboo))
        for i in range(0, 20, 3):
            rp.rope_ring("FenceTie", (fx - 0.03, by - 1.9 + i * 0.19, 0), 0.05, 0.012, rope, z=z)
    # buckets and stools by the bath; a stone lantern
    staves = shades("WoodStave", WOOD if not old else WOOD_OLD, rnd, 3, 0.05)
    hoop = k.mat("BambooHoop", (0.55, 0.55, 0.30))
    for j, (x, y) in enumerate(((-1.7, -0.6), (-1.45, -0.75))):
        rp.bucket(rnd, (x, y, 0.0), 0.14, 0.2, staves, hoop)
    rp.bucket(rnd, (-1.58, -0.68, 0.2), 0.14, 0.2, staves, hoop)
    for x in (-1.2, -0.85):
        stool(rnd, (x, -1.0, 0.0), staves)
    lantern_stone = shades("StoneLantern", STONE, rnd, 3, 0.04)
    k.box("LanternBase", (0.4, 0.4, 0.15), (2.4, -0.4, 0.075), lantern_stone[0], bevel=0.03)
    k.cyl("LanternShaft", 0.1, 0.6, (2.4, -0.4, 0.45), lantern_stone[1], verts=8)
    k.box("LanternFire", (0.34, 0.34, 0.3), (2.4, -0.4, 0.9), lantern_stone[2], bevel=0.03)
    k.box("LanternLight", (0.2, 0.36, 0.16), (2.4, -0.4, 0.9), k.mat("LanternGlow", (1.0, 0.80, 0.45), glow=not old), bevel=0)
    k.cyl("LanternRoof", 0.32, 0.12, (2.4, -0.4, 1.12), lantern_stone[0], verts=6, r2=0.06)
    if old:
        rp.moss_on(rnd, (2.4, -0.4, 0.8), 0.3, 0.4, moss, n=4)
    return "island_onsen_ruin" if old else "island_onsen"


def island_onsen():
    return onsen(False)


def island_onsen_ruin():
    return onsen(True)


MODELS = {f.__name__: f for f in (island_onsen, island_onsen_ruin)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        out = MODELS[name]()
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("MODEL", out, "objects", len(bpy.data.objects), "triangles", tris)
