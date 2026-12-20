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


# --- the Lantern Shrine ---------------------------------------------------------------------------------------------

def fox_statue(rnd, loc, yaw, stone, moss=None, toppled=False):
    """A stone fox guardian (kitsune) on a plinth: a sitting body (lathed), a chest, a head with a long muzzle and two
    tall ears, a bushy tail curled up its side, a red bib; carved, never a ball."""
    x, y, z = loc
    obj = []
    k.box("FoxPlinth", (0.5, 0.5, 0.3), (x, y, z + 0.15), stone[0], bevel=0.03)
    k.box("FoxPlinthTop", (0.56, 0.56, 0.06), (x, y, z + 0.33), stone[1], bevel=0.02)
    base = z + 0.36
    body = k.lathe("FoxBody", [(0.0, 0.0), (0.17, 0.0), (0.19, 0.12), (0.15, 0.3), (0.1, 0.42), (0.0, 0.45)], (x, y, base), stone[2], verts=12)
    head = k.lathe("FoxHead", [(0.0, -0.08), (0.09, -0.06), (0.1, 0.02), (0.07, 0.08), (0.0, 0.1)], (x, y, base + 0.5), stone[2], verts=10)
    muzzle = k.cyl("FoxMuzzle", 0.045, 0.16, (x + 0.1 * math.cos(yaw), y + 0.1 * math.sin(yaw), base + 0.47), stone[1], verts=8, r2=0.02,
                   rot=(0, math.pi / 2, yaw))
    parts = [body, head, muzzle]
    for s in (-1, 1):
        ex, ey = x - 0.05 * math.sin(yaw) * s, y + 0.05 * math.cos(yaw) * s
        parts.append(k.prism("FoxEar", [(-0.035, 0.0), (0.035, 0.0), (0.0, 0.16)], 0.025, (ex, ey, base + 0.56), stone[2], bevel=0.005))
        lx, ly = x + 0.08 * math.cos(yaw) - 0.09 * math.sin(yaw) * s, y + 0.08 * math.sin(yaw) + 0.09 * math.cos(yaw) * s
        parts.append(k.cyl("FoxPaw", 0.04, 0.3, (lx, ly, base + 0.15), stone[1], verts=8))
    tail = [(x - 0.15 * math.cos(yaw) + 0.1 * math.sin(yaw), y - 0.15 * math.sin(yaw) - 0.1 * math.cos(yaw), base + 0.05 + 0.4 * t) for t in (0.0, 0.35, 0.7, 1.0)]
    if not toppled:  # (a fallen fox has lost its tail: broken off, the stump only)
        parts.append(wo.sweep("FoxTail", tail, 0.12, 0.1, stone[2]))
    bib = k.mat("FoxBib", (0.80, 0.20, 0.16) if not toppled else (0.55, 0.30, 0.26))
    parts.append(k.cyl("FoxBib", 0.13, 0.08, (x + 0.06 * math.cos(yaw), y + 0.06 * math.sin(yaw), base + 0.33), bib, verts=10, r2=0.17))
    if toppled:
        for o in parts:
            o.rotation_euler.x += 1.35
            o.location.z = z + 0.1 + (o.location.z - base) * 0.15
            o.location.y -= 0.5
    if moss is not None:
        rp.moss_on(rnd, (x, y, z), 0.25, 0.35, moss, n=3)


def torii(rnd, loc, w, h, red, black, lean=0.0):
    """A shrine gate: two round posts, the lower tie beam, the upper lintel curving up at its ends, a plaque."""
    x, y, z = loc
    for s in (-1, 1):
        k.cyl("ToriiPost", 0.12, h, (x + s * w / 2, y, z + h / 2), red, verts=12, r2=0.1, rot=(lean, 0, 0))
        k.cyl("ToriiFoot", 0.15, 0.25, (x + s * w / 2, y, z + 0.12), black, verts=12)
    k.box("ToriiNuki", (w + 0.5, 0.12, 0.14), (x, y, z + h * 0.78), red, bevel=0.02, rot=(lean, 0, 0))
    k.box("ToriiKasagi", (w + 0.9, 0.22, 0.14), (x, y + lean * h, z + h + 0.07), black, bevel=0.03, rot=(lean, 0, 0))
    for s in (-1, 1):
        k.box("ToriiTip", (0.4, 0.2, 0.12), (x + s * (w / 2 + 0.55), y + lean * h, z + h + 0.12), black, bevel=0.03, rot=(lean, s * 0.25, 0))
    k.box("ToriiShimaki", (w + 0.7, 0.16, 0.1), (x, y + lean * h, z + h - 0.05), red, bevel=0.02, rot=(lean, 0, 0))
    k.box("ToriiPlaque", (0.3, 0.06, 0.4), (x, y + lean * h * 0.9, z + h * 0.89), black, bevel=0.02)


def lantern_shrine(stage):
    """The Lantern Shrine on its hill (stage 0 the ruin, 1 the stone tower, 2 lit): a round tower of stones laid one by
    one in tapering courses, a band of shimenawa with paper shide round it, the lamp room on top (a timber frame with
    paper panels and a pointed roof), a red torii before it and two stone foxes. Ruin: a stump of tumbled courses, the
    stones fallen round it, the torii leaning, a fox toppled, moss. Lit: the lamp room glowing, a flame inside, lanterns
    hung at the torii, offerings (sake, rice cakes) at the foxes."""
    k.reset()
    rnd = random.Random(700 + stage)
    stones = shades("Stone", STONE, rnd, 6, 0.08)
    moss = k.mat("Moss", (0.38, 0.50, 0.25))
    red = k.mat("ToriiRed", (0.80, 0.24, 0.16) if stage else (0.58, 0.32, 0.26))
    black = k.mat("ToriiBlack", (0.12, 0.11, 0.10))
    wood = shades("WoodFrame", (0.40, 0.29, 0.20), rnd, 3, 0.04)
    courses = 30 if stage else 11
    r0, r1, ch = 1.6, 1.05, 0.26
    for c in range(courses):  # the tower: course by course, each stone its own size and shade
        t = c / 30
        r = r0 + (r1 - r0) * t
        n = max(10, int(math.tau * r / 0.42))
        for i in range(n):
            if stage == 0 and c > 6 and rnd.random() < (c - 6) / 6:
                continue  # (the ruin's top courses broken away)
            a = (i + 0.5 * (c % 2)) / n * math.tau + rnd.uniform(-0.02, 0.02)
            wdt = math.tau * r / n * rnd.uniform(0.88, 0.98)
            hh = ch * rnd.uniform(0.9, 1.05)
            k.box("TowerStone", (wdt, 0.3, hh), (math.cos(a) * r, math.sin(a) * r, c * ch + hh / 2), rnd.choice(stones),
                  bevel=0.03, rot=(rnd.uniform(-0.02, 0.02), 0, a + math.pi / 2), segments=1)
    core_h = courses * ch - (0.6 if stage == 0 else 0.0)
    k.cyl("TowerCore", r0 - 0.2, core_h, (0, 0, core_h / 2), k.mat("TowerCore", (0.30, 0.29, 0.27)), verts=16, r2=(r0 + (r1 - r0) * courses / 30) - 0.2)
    if stage == 0:  # (rubble heaped in the broken top: no flat lid)
        for i in range(30):
            a, d = rnd.uniform(0, math.tau), rnd.uniform(0, r0 - 0.3)
            k.box("Rubble", (rnd.uniform(0.25, 0.4), 0.25, 0.2), (math.cos(a) * d, math.sin(a) * d, core_h + rnd.uniform(0.0, 0.25)), rnd.choice(stones),
                  bevel=0.03, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0, math.tau)), segments=1)
    k.box("Doorway", (0.7, 0.4, 1.3), (0, -r0 + 0.1, 0.65), k.mat("Dark", (0.10, 0.09, 0.08)), bevel=0)
    k.box("Lintel", (1.0, 0.36, 0.22), (0, -r0 + 0.02, 1.4), stones[0], bevel=0.03)
    top = courses * ch
    if stage == 0:
        for i in range(40):  # fallen stones round the stump, half buried, mossy
            a, d = rnd.uniform(0, math.tau), rnd.uniform(1.9, 3.6)
            k.box("FallenStone", (rnd.uniform(0.3, 0.45), 0.28, 0.22), (math.cos(a) * d, math.sin(a) * d, 0.08), rnd.choice(stones), bevel=0.03,
                  rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), rnd.uniform(0, math.tau)), segments=1)
            if rnd.random() < 0.4:
                rp.moss_on(rnd, (math.cos(a) * d, math.sin(a) * d, 0.0), 0.2, 0.2, moss, n=2)
        for i in range(12):
            a = rnd.uniform(0, math.tau)
            rp.moss_on(rnd, (math.cos(a) * r0, math.sin(a) * r0, rnd.uniform(0.3, top - 0.4)), 0.3, 0.3, moss, n=2)
    else:
        rope = k.mat("Shimenawa", (0.80, 0.70, 0.46), grain=True)
        rp.rope_ring("Shimenawa", (0, 0, 0), r0 + (r1 - r0) * 0.3 + 0.18, 0.07, rope, n=40, z=0.3 * 30 * ch)
        paper = k.mat("Shide", (0.97, 0.96, 0.92))
        rr = r0 + (r1 - r0) * 0.3 + 0.24
        for i in range(10):
            a = i / 10 * math.tau
            for f in range(4):
                k.box("Shide", (0.1, 0.012, 0.08), (math.cos(a) * rr, math.sin(a) * rr, 0.3 * 30 * ch - 0.12 - 0.07 * f + (0.02 if f % 2 else 0)), paper,
                      bevel=0, rot=(0, 0, a + math.pi / 2), segments=1)
        # the lamp room: a floor ring, eight posts, paper panels between, a rail, the pointed roof and its finial
        k.cyl("LampFloor", r1 + 0.3, 0.18, (0, 0, top + 0.09), wood[0], verts=16)
        rail_r = r1 + 0.22
        for i in range(16):
            a = i / 16 * math.tau
            k.box("RailPost", (0.06, 0.06, 0.5), (math.cos(a) * rail_r, math.sin(a) * rail_r, top + 0.43), rnd.choice(wood), bevel=0.01)
        rp.rope_ring("Rail", (0, 0, 0), rail_r, 0.035, wood[1], n=32, z=top + 0.66)
        lr, lh = r1 - 0.25, 1.6
        lit = stage == 2
        panel = k.mat("LampPaper", (1.0, 0.82, 0.48) if lit else (0.86, 0.82, 0.72), glow=lit)
        for i in range(8):
            a = i / 8 * math.tau
            k.box("LampPost", (0.1, 0.1, lh), (math.cos(a) * lr, math.sin(a) * lr, top + 0.18 + lh / 2), rnd.choice(wood), bevel=0.01)
            b = a + math.pi / 8
            wdt = 2 * lr * math.sin(math.pi / 8)
            k.box("LampPanel", (wdt * 0.92, 0.03, lh * 0.8), (math.cos(b) * lr * 0.95, math.sin(b) * lr * 0.95, top + 0.2 + lh / 2), panel, bevel=0,
                  rot=(0, 0, b + math.pi / 2))
            for z in (0.33, 0.66):  # the paper's crosspieces
                k.box("LampBar", (wdt * 0.92, 0.035, 0.03), (math.cos(b) * lr * 0.96, math.sin(b) * lr * 0.96, top + 0.2 + lh * z), rnd.choice(wood), bevel=0,
                      rot=(0, 0, b + math.pi / 2))
        roof = shades("RoofCopper", (0.32, 0.52, 0.46), rnd, 3, 0.04)
        for i in range(8):  # the roof in eight boarded facets of green-weathered copper
            a = i / 8 * math.tau + math.pi / 8
            facet = k.prism("RoofFacet", [(-lr * 0.92, 0.0), (lr * 0.92, 0.0), (0.0, 1.45)], 0.05,
                            (math.cos(a) * lr * 0.98, math.sin(a) * lr * 0.98, top + 0.2 + lh), rnd.choice(roof), bevel=0.01)
            # (stand the triangle up along the facet's eave, then lean it in toward the middle)
            facet.rotation_mode = "XYZ"
            facet.rotation_euler = (-math.asin(min(0.99, lr * 0.98 / 1.45)), 0.0, a + math.pi / 2)  # (its apex at the middle)
        k.lathe("Finial", [(0.0, 0.0), (0.12, 0.0), (0.1, 0.15), (0.16, 0.28), (0.06, 0.45), (0.0, 0.6)], (0, 0, top + lh + 1.25), k.mat("Brass", (0.80, 0.64, 0.30)), verts=12)
        if lit:  # the flame inside: a bowl and a tall soft flame of three tongues
            k.lathe("FlameBowl", [(0.0, 0.0), (0.35, 0.05), (0.4, 0.2), (0.0, 0.2)], (0, 0, top + 0.45), k.mat("Iron", (0.25, 0.22, 0.20)), verts=12)
            flame = k.mat("Flame", (1.0, 0.70, 0.30), glow=True)
            for j, (dx, h) in enumerate(((0.0, 0.9), (0.12, 0.6), (-0.12, 0.65))):
                k.lathe("Flame", [(0.0, 0.0), (0.12, 0.1), (0.1, h * 0.5), (0.0, h)], (dx, 0, top + 0.62), flame, verts=10)
    # the torii before the tower, the two foxes; lit: lanterns on the torii and offerings
    tz = 0.0
    torii(rnd, (0, -4.6, tz), 2.4, 3.0, red, black, lean=0.12 if stage == 0 else 0.0)
    stone = shades("FoxStone", (0.66, 0.65, 0.60), rnd, 3, 0.05)
    fox_statue(rnd, (-1.6, -3.4, 0.0), math.pi * 0.5 - 0.3, stone, moss if stage == 0 else None, toppled=False)
    fox_statue(rnd, (1.6, -3.4, 0.0), math.pi * 0.5 + 0.3, stone, moss if stage == 0 else None, toppled=stage == 0)
    if stage == 2:
        paper = k.mat("ChochinPaper", (0.98, 0.62, 0.30), glow=True)
        frame = k.mat("ChochinCap", (0.12, 0.10, 0.09))
        for s in (-1, 1):
            wo.rope("ChochinCord", (s * 1.0, -4.6, 2.34), (s * 1.0, -4.6, 2.1), r=0.008)
            rp.chochin(rnd, (s * 1.0, -4.6, 1.75), 0.16, 0.36, paper, frame)
        sake = k.mat("SakeJar", (0.92, 0.90, 0.84))
        for s in (-1, 1):
            k.lathe("Sake", [(0.0, 0.0), (0.06, 0.0), (0.07, 0.1), (0.03, 0.18), (0.035, 0.22), (0.0, 0.22)], (s * 1.6 + 0.18, -3.1, 0.36), sake, verts=10)
            for m in range(3):  # rice cakes stacked on a stand
                k.cyl("Mochi", 0.07 - 0.015 * m, 0.04, (s * 1.6 - 0.15, -3.1, 0.38 + 0.04 * m), k.mat("Mochi", (0.97, 0.96, 0.92)), verts=12)
    names = {0: "island_lantern_shrine_ruin", 1: "island_lantern_shrine_tower", 2: "island_lantern_shrine_lit"}
    return names[stage]


def island_lantern_shrine_ruin():
    return lantern_shrine(0)


def island_lantern_shrine_tower():
    return lantern_shrine(1)


def island_lantern_shrine_lit():
    return lantern_shrine(2)


MODELS = {f.__name__: f for f in (island_onsen, island_onsen_ruin, island_lantern_shrine_ruin, island_lantern_shrine_tower,
                                   island_lantern_shrine_lit)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        out = MODELS[name]()
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("MODEL", out, "objects", len(bpy.data.objects), "triangles", tris)
