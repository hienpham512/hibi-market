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
# (D1270, the owner: "the join does not look smooth, and not cute round, redraw, more details": every part soft-edged
# and shaded smooth, stones plump and bedded in mortar, the roof one curved surface with rolled ribs over its joins.)

def soft(obj, angle=75):
    """Shade a part smooth across its rounded edges (only real corners stay sharp)."""
    try:
        obj.data.set_sharp_from_angle(angle=math.radians(angle))
    except Exception:
        pass
    return obj


def sbox(name, size, loc, mat, r=0.05, rot=(0, 0, 0)):
    """A soft box: its edges rounded (three bevel segments) and shaded smooth."""
    return soft(k.box(name, size, loc, mat, bevel=r, rot=rot, segments=3))


def rod(name, pts, r, mat):
    """A round rod through points (rails, ribs, ropes): a sweep whose section is fully rounded."""
    return soft(wo.sweep(name, pts, r * 2, r * 2, mat, bevel=r * 0.95), 89)


def fox_statue(rnd, loc, yaw, stone, moss=None, toppled=False):
    """A stone fox guardian: one smooth sitting body (a lathe from the haunches up through the chest into the neck),
    the head with a long soft muzzle and tall rounded ears, the bushy tail curling up its side, front legs, a red bib
    with a white tassel; on a plinth of two soft blocks."""
    x, y, z = loc
    sbox("FoxPlinth", (0.56, 0.56, 0.32), (x, y, z + 0.16), stone[0], r=0.06)
    sbox("FoxPlinthTop", (0.62, 0.62, 0.08), (x, y, z + 0.36), stone[1], r=0.035)
    base = z + 0.4
    cx, cy = math.cos(yaw), math.sin(yaw)
    parts = []
    parts.append(soft(k.lathe("FoxBody", [(0.0, 0.0), (0.19, 0.0), (0.22, 0.06), (0.21, 0.16), (0.16, 0.3), (0.12, 0.4), (0.09, 0.5), (0.0, 0.54)],
                                     (x, y, base), stone[2], verts=20)))
    parts.append(soft(k.lathe("FoxHead", [(0.0, -0.09), (0.08, -0.08), (0.11, -0.02), (0.11, 0.04), (0.08, 0.09), (0.0, 0.11)],
                                     (x + 0.02 * cx, y + 0.02 * cy, base + 0.6), stone[2], verts=16)))
    m = k.cyl("FoxMuzzle", 0.055, 0.17, (x + 0.12 * cx, y + 0.12 * cy, base + 0.57), stone[2], verts=12, r2=0.03, rot=(0, math.pi / 2 + 0.25, yaw))
    parts.append(soft(m))
    nose = k.mat("FoxNose", (0.20, 0.18, 0.17))
    parts.append(soft(k.lathe("FoxNoseTip", [(0.0, 0.0), (0.02, 0.0), (0.018, 0.02), (0.0, 0.025)], (x + 0.2 * cx, y + 0.2 * cy, base + 0.545), nose, verts=8)))
    for sd in (-1, 1):
        ex, ey = x - 0.06 * cy * sd, y + 0.06 * cx * sd
        parts.append(soft(k.cyl("FoxEar", 0.045, 0.18, (ex, ey, base + 0.74), stone[2], verts=10, r2=0.008, rot=(sd * 0.18 * cx, -sd * 0.18 * cy, 0))))
        lx, ly = x + 0.1 * cx - 0.08 * cy * sd, y + 0.1 * cy + 0.08 * cx * sd
        parts.append(soft(k.cyl("FoxLeg", 0.042, 0.3, (lx, ly, base + 0.15), stone[2], verts=10, r2=0.036)))
        parts.append(soft(k.lathe("FoxPaw", [(0.0, 0.0), (0.05, 0.0), (0.055, 0.025), (0.0, 0.04)], (lx + 0.02 * cx, ly + 0.02 * cy, base), stone[2], verts=10)))
    if not toppled:  # (the tail: a fat rounded plume curling up the side; a fallen fox has lost it)
        tail = [(x - 0.16 * cx + 0.14 * cy * t, y - 0.16 * cy - 0.14 * cx * t, base + 0.05 + 0.45 * t) for t in (0.0, 0.3, 0.6, 0.85, 1.0)]
        parts.append(rod("FoxTail", tail, 0.075, stone[2]))
    bib = k.mat("FoxBib", (0.82, 0.22, 0.17) if not toppled else (0.58, 0.32, 0.27))
    parts.append(soft(k.cyl("FoxBib", 0.14, 0.09, (x + 0.05 * cx, y + 0.05 * cy, base + 0.42), bib, verts=16, r2=0.19)))
    parts.append(soft(k.lathe("FoxTassel", [(0.0, 0.0), (0.025, 0.02), (0.02, 0.06), (0.0, 0.07)], (x + 0.2 * cx, y + 0.2 * cy, base + 0.3),
                              k.mat("Tassel", (0.96, 0.94, 0.88)), verts=8)))
    if toppled:
        for o in parts:
            o.rotation_euler.x += 1.35
            o.location.z = z + 0.12 + max(0.0, o.location.z - base) * 0.2
            o.location.y -= 0.55
    if moss is not None:
        rp.moss_on(rnd, (x, y, z), 0.28, 0.36, moss, n=4)


def torii(rnd, loc, w, h, red, black, lean=0.0):
    """A shrine gate: two round tapering posts on black lacquered feet, the tie beam, the plaque, and the top lintel
    (kasagi) as one smooth beam curving up at its ends, its black cap following the curve."""
    x, y, z = loc
    for sd in (-1, 1):
        soft(k.cyl("ToriiPost", 0.13, h, (x + sd * w / 2, y, z + h / 2), red, verts=20, r2=0.105, rot=(lean, 0, 0)))
        soft(k.lathe("ToriiFoot", [(0.0, 0.0), (0.18, 0.0), (0.19, 0.06), (0.15, 0.28), (0.0, 0.28)], (x + sd * w / 2, y, z), black, verts=20))
    yo = lean * h
    sbox("ToriiNuki", (w + 0.6, 0.13, 0.15), (x, y + lean * h * 0.78, z + h * 0.78), red, r=0.05, rot=(lean, 0, 0))
    sbox("ToriiPlaque", (0.34, 0.07, 0.44), (x, y + lean * h * 0.88, z + h * 0.885), black, r=0.03)
    sbox("ToriiPlaqueFace", (0.26, 0.075, 0.36), (x, y + lean * h * 0.88 - 0.005, z + h * 0.885), k.mat("PlaqueGold", (0.78, 0.62, 0.30)), r=0.015)
    span = w / 2 + 0.6
    curve = [(x + span * u, y + yo, z + h + 0.12 + 0.18 * abs(u) ** 2.4) for u in [i / 10 - 1 for i in range(21)]]
    rod("ToriiShimaki", [(p[0], p[1], p[2] - 0.12) for p in curve[2:-2]], 0.08, red)
    rod("ToriiKasagi", curve, 0.11, black)


def stone_lantern_small(rnd, loc, stone, lit, moss=None):
    """A little stone lantern by the steps: footing, round shaft, a fire box with a lit window, a soft hipped cap."""
    x, y, z = loc
    soft(k.lathe("SLanternFoot", [(0.0, 0.0), (0.2, 0.0), (0.21, 0.06), (0.14, 0.12), (0.0, 0.12)], (x, y, z), stone[0], verts=12))
    soft(k.cyl("SLanternShaft", 0.07, 0.5, (x, y, z + 0.37), stone[1], verts=12))
    sbox("SLanternTable", (0.32, 0.32, 0.07), (x, y, z + 0.65), stone[0], r=0.025)
    sbox("SLanternBox", (0.24, 0.24, 0.24), (x, y, z + 0.8), stone[1], r=0.03)
    sbox("SLanternLight", (0.13, 0.26, 0.12), (x, y, z + 0.8), k.mat("LanternGlow", (1.0, 0.82, 0.48), glow=lit), r=0.01)
    soft(k.lathe("SLanternCap", [(0.0, 0.0), (0.27, 0.0), (0.28, 0.03), (0.12, 0.13), (0.05, 0.16), (0.04, 0.22), (0.0, 0.24)], (x, y, z + 0.92), stone[2], verts=6), 50)
    if moss is not None:
        rp.moss_on(rnd, (x, y, z + 0.9), 0.2, 0.2, moss, n=2)


def lantern_shrine(stage):
    """The Lantern Shrine on its hill (stage 0 the ruin, 1 the stone tower, 2 lit): a round tower of plump stones bedded in
    pale mortar, course by course, a fat shimenawa with paper shide and tassels; stone steps to a studded door; the lamp
    room (a soft floor ring, round posts, paper panels, a rounded rail) under a curved octagonal roof of weathered copper
    with rolled ribs and a brass finial; a curved torii, two stone foxes, little stone lanterns, an ema rack, an offering
    box, ferns and flowers at the foot. Ruin: the stump, fallen stones, the torii leaning, a fox toppled, moss and
    weeds. Lit: the lamp glowing with a flame, chochin on the torii, offerings, the lanterns lit."""
    k.reset()
    rnd = random.Random(700 + stage)
    stones = shades("Stone", (0.66, 0.64, 0.59), rnd, 6, 0.07)
    mortar = k.mat("Mortar", (0.80, 0.78, 0.72))
    moss = k.mat("Moss", (0.40, 0.54, 0.26))
    red = k.mat("ToriiRed", (0.86, 0.30, 0.20) if stage else (0.62, 0.36, 0.30))
    black = k.mat("ToriiBlack", (0.14, 0.12, 0.11))
    wood = shades("WoodFrame", (0.50, 0.34, 0.22), rnd, 3, 0.04)
    lit = stage == 2
    courses = 26 if stage else 9
    r0, r1, ch = 1.6, 1.12, 0.3
    top_r = r0 + (r1 - r0) * courses / 26
    core_h = courses * ch - (0.5 if stage == 0 else 0.0)
    soft(k.cyl("TowerMortar", r0 - 0.08, core_h, (0, 0, core_h / 2), mortar, verts=32, r2=top_r - 0.08))
    for c in range(courses):  # plump stones, each its own size, bulge and shade, bedded in the mortar
        t = c / 26
        r = r0 + (r1 - r0) * t
        n = max(10, int(math.tau * r / 0.46))
        for i in range(n):
            if stage == 0 and c > 5 and rnd.random() < (c - 5) / 4:
                continue
            a = (i + 0.5 * (c % 2)) / n * math.tau + rnd.uniform(-0.02, 0.02)
            wdt = math.tau * r / n * rnd.uniform(0.86, 0.94)
            hh = ch * rnd.uniform(0.82, 0.9)
            sbox("TowerStone", (wdt, 0.26 + rnd.uniform(0.0, 0.05), hh), (math.cos(a) * (r + 0.02), math.sin(a) * (r + 0.02), c * ch + ch / 2),
                 rnd.choice(stones), r=0.075, rot=(rnd.uniform(-0.02, 0.02), 0, a + math.pi / 2))
            if rnd.random() < (0.05 if stage else 0.2):  # moss tucked in a joint
                soft(k.blob("JointMoss", (0.16, 0.05, 0.05), (math.cos(a) * (r + 0.13), math.sin(a) * (r + 0.13), c * ch + ch * 0.05), moss, rot=(0, 0, a + math.pi / 2), subdiv=1))
    # the doorway: an arched dark opening, a studded wooden door, three stone steps
    dy = -r0 - 0.02
    soft(k.cyl("DoorArch", 0.42, 0.4, (0, dy + 0.1, 1.28), k.mat("Dark", (0.10, 0.09, 0.08)), verts=20, rot=(math.pi / 2, 0, 0)))
    sbox("DoorDark", (0.84, 0.4, 1.28), (0, dy + 0.1, 0.64), k.mat("Dark", (0.10, 0.09, 0.08)), r=0.02)
    if stage:
        dwood = shades("WoodDoor", (0.48, 0.30, 0.18), rnd, 3, 0.04)
        for i in range(4):
            sbox("DoorPlank", (0.19, 0.06, 1.55), (-0.29 + 0.195 * i, dy - 0.08, 0.8), rnd.choice(dwood), r=0.02)
        iron = k.mat("Iron", (0.22, 0.20, 0.19))
        for zz in (0.35, 1.25):
            sbox("DoorBand", (0.8, 0.07, 0.06), (0, dy - 0.12, zz), iron, r=0.02)
            for j in range(5):
                soft(k.lathe("DoorStud", [(0.0, 0.0), (0.025, 0.0), (0.0, 0.025)], (-0.32 + 0.16 * j, dy - 0.155, zz), iron, verts=8, ), 89).rotation_euler.x = math.pi / 2
        soft(k.cyl("DoorRing", 0.05, 0.02, (0.24, dy - 0.15, 0.85), k.mat("Brass", (0.82, 0.66, 0.32)), verts=12, rot=(math.pi / 2, 0, 0)))
    for i in range(3):
        sbox("Step", (1.3 - 0.1 * i, 0.42, 0.16), (0, dy - 0.55 + 0.32 * i, 0.08 + 0.16 * i - 0.12), rnd.choice(stones), r=0.05)
    top = courses * ch
    if stage == 0:
        for i in range(36):
            a, d = rnd.uniform(0, math.tau), rnd.uniform(1.9, 3.6)
            sbox("FallenStone", (rnd.uniform(0.32, 0.46), 0.28, 0.24), (math.cos(a) * d, math.sin(a) * d, 0.1), rnd.choice(stones), r=0.07,
                 rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), rnd.uniform(0, math.tau)))
            if rnd.random() < 0.4:
                rp.moss_on(rnd, (math.cos(a) * d, math.sin(a) * d, 0.0), 0.2, 0.22, moss, n=2)
        for i in range(24):
            a, d = rnd.uniform(0, math.tau), rnd.uniform(0, r0 - 0.4)
            sbox("Rubble", (rnd.uniform(0.25, 0.4), 0.26, 0.2), (math.cos(a) * d, math.sin(a) * d, core_h + rnd.uniform(0.0, 0.2)), rnd.choice(stones), r=0.06,
                 rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0, math.tau)))
    else:
        rope = k.mat("Shimenawa", (0.84, 0.74, 0.48), grain=True)
        zr = 0.3 * 26 * ch
        rr = r0 + (r1 - r0) * 0.3 + 0.2
        for strand in range(3):  # a fat twisted rope: three strands round each other
            pts = []
            for i in range(97):
                a = i / 96 * math.tau
                tw = a * 14 + strand * math.tau / 3
                pts.append((math.cos(a) * (rr + 0.05 * math.cos(tw)), math.sin(a) * (rr + 0.05 * math.cos(tw)), zr + 0.05 * math.sin(tw)))
            rod("Shimenawa", pts, 0.055, rope)
        paper = k.mat("Shide", (0.98, 0.97, 0.93))
        for i in range(12):
            a = i / 12 * math.tau
            px, py = math.cos(a) * (rr + 0.08), math.sin(a) * (rr + 0.08)
            for f in range(4):
                sbox("Shide", (0.11, 0.015, 0.085), (px + 0.015 * (f % 2) * math.cos(a), py + 0.015 * (f % 2) * math.sin(a), zr - 0.14 - 0.075 * f), paper, r=0.006,
                     rot=(0, 0, a + math.pi / 2))
            if i % 3 == 0:  # straw tassels hanging between
                for q in range(5):
                    rod("Tassel", [(px, py, zr - 0.04), (px + 0.02 * (q - 2) * math.cos(a + 1.57), py + 0.02 * (q - 2) * math.sin(a + 1.57), zr - 0.42)], 0.012, rope)
        # the lamp room
        soft(k.lathe("LampFloor", [(0.0, 0.0), (r1 + 0.28, 0.0), (r1 + 0.36, 0.06), (r1 + 0.36, 0.16), (r1 + 0.3, 0.22), (0.0, 0.22)], (0, 0, top - 0.02), wood[0], verts=32))
        rail_r = r1 + 0.24
        for i in range(16):
            a = i / 16 * math.tau
            soft(k.cyl("RailPost", 0.035, 0.5, (math.cos(a) * rail_r, math.sin(a) * rail_r, top + 0.45), rnd.choice(wood), verts=10))
            soft(k.lathe("RailKnob", [(0.0, 0.0), (0.045, 0.0), (0.05, 0.03), (0.0, 0.06)], (math.cos(a) * rail_r, math.sin(a) * rail_r, top + 0.69), wood[1], verts=10))
        rod("Rail", [(math.cos(i / 48 * math.tau) * rail_r, math.sin(i / 48 * math.tau) * rail_r, top + 0.66) for i in range(49)], 0.04, wood[1])
        rod("RailLow", [(math.cos(i / 48 * math.tau) * rail_r, math.sin(i / 48 * math.tau) * rail_r, top + 0.42) for i in range(49)], 0.025, wood[1])
        lr, lh = r1 - 0.22, 1.6
        panel = k.mat("LampPaper", (1.0, 0.82, 0.48) if lit else (0.95, 0.91, 0.80), glow=lit)
        soft(k.cyl("LampPaper", lr - 0.02, lh * 0.86, (0, 0, top + 0.2 + lh / 2), panel, verts=8, rot=(0, 0, math.pi / 8)), 30)
        for i in range(8):
            a = i / 8 * math.tau
            soft(k.cyl("LampPost", 0.06, lh, (math.cos(a) * lr, math.sin(a) * lr, top + 0.2 + lh / 2), rnd.choice(wood), verts=12))
        for zz in (0.22, 0.5, 0.78):  # the paper's crosspieces, rounded, all the way round
            rod("LampBar", [(math.cos(a2) * (lr + 0.01), math.sin(a2) * (lr + 0.01), top + 0.2 + lh * zz) for a2 in [j / 8 * math.tau for j in range(9)]], 0.022, wood[1])
        for i in range(8):
            a = i / 8 * math.tau + math.pi / 8
            rod("LampMullion", [(math.cos(a) * (lr - 0.01), math.sin(a) * (lr - 0.01), top + 0.3), (math.cos(a) * (lr - 0.01), math.sin(a) * (lr - 0.01), top + 0.1 + lh)], 0.018, wood[1])
        # the roof: one curved octagonal surface, its corners sweeping up, a thick rolled eave, ribs over the joins
        copper = [k.mat("Copper", rp.jit((0.36, 0.58, 0.50), rnd, 0.04)) for _ in range(3)]
        zr0, R, H = top + 0.2 + lh, lr + 0.75, 1.55
        rings = []
        for q in range(13):
            tq = q / 12
            ring = []
            for j in range(65):
                a = j / 64 * math.tau
                corner = (math.cos(4 * a) + 1) / 2  # (1 at the octagon's eight corners)
                rad = R * (1 - tq) ** 1.35 * (0.93 + 0.07 * corner) + 0.05
                ring.append((math.cos(a) * rad, math.sin(a) * rad, zr0 + H * (1 - (1 - tq) ** 0.75) + 0.28 * corner * (1 - tq) ** 4))
            rings.append(ring)
        roof = wo.loft("Roof", rings, copper, solid=0.07, face_mat=lambda i, j: (j // 8 + i // 4) % 3)
        soft(roof, 50)
        rod("RoofEave", rings[0], 0.08, copper[0])
        for j in range(0, 64, 8):
            rod("RoofRib", [rings[q][j] for q in range(12)], 0.05, copper[1])
            soft(k.lathe("RibEnd", [(0.0, 0.0), (0.07, 0.0), (0.08, 0.05), (0.0, 0.1)], (rings[0][j][0], rings[0][j][1], rings[0][j][2] - 0.05),
                         k.mat("Brass", (0.82, 0.66, 0.32)), verts=10))
        soft(k.lathe("Finial", [(0.0, 0.0), (0.16, 0.0), (0.12, 0.12), (0.18, 0.24), (0.14, 0.34), (0.06, 0.42), (0.1, 0.5), (0.0, 0.72)],
                     (0, 0, zr0 + H - 0.1), k.mat("Brass", (0.82, 0.66, 0.32)), verts=16))
        if lit:
            soft(k.lathe("FlameBowl", [(0.0, 0.0), (0.32, 0.04), (0.38, 0.18), (0.36, 0.22), (0.0, 0.22)], (0, 0, top + 0.5), k.mat("Iron", (0.24, 0.21, 0.19)), verts=16))
            flame = k.mat("Flame", (1.0, 0.72, 0.32), glow=True)
            for j, (dx, h) in enumerate(((0.0, 0.85), (0.1, 0.55), (-0.1, 0.6))):
                soft(k.lathe("Flame", [(0.0, 0.0), (0.13, 0.08), (0.11, h * 0.45), (0.04, h * 0.85), (0.0, h)], (dx, 0, top + 0.68), flame, verts=12))
    # before the tower: the torii, the foxes, little stone lanterns, an ema rack, an offering box, ferns and flowers
    torii(rnd, (0, -4.8, 0.0), 2.5, 3.0, red, black, lean=0.12 if stage == 0 else 0.0)
    fstone = shades("FoxStone", (0.70, 0.69, 0.64), rnd, 3, 0.05)
    fox_statue(rnd, (-1.5, -3.3, 0.0), math.pi * 0.5 - 0.35, fstone, moss if stage == 0 else None)
    fox_statue(rnd, (1.5, -3.3, 0.0), math.pi * 0.5 + 0.35, fstone, moss if stage == 0 else None, toppled=stage == 0)
    lstone = shades("LanternStone", (0.68, 0.67, 0.62), rnd, 3, 0.04)
    for sd in (-1, 1):
        stone_lantern_small(rnd, (sd * 0.95, -2.35, 0.0), lstone, lit, moss if stage == 0 else None)
    if stage:
        ema_wood = shades("WoodEma", (0.86, 0.68, 0.44), rnd, 3, 0.05)
        sbox("EmaBeam", (1.2, 0.08, 0.08), (2.6, -2.2, 1.1), rnd.choice(wood), r=0.03)
        for sd in (-1, 1):
            soft(k.cyl("EmaPost", 0.04, 1.15, (2.6 + sd * 0.55, -2.2, 0.57), rnd.choice(wood), verts=10))
        for i in range(7):  # wooden wish plaques, each its own tilt, a red cord
            ex = 2.1 + 0.16 * i
            sbox("Ema", (0.14, 0.02, 0.1), (ex, -2.25, 0.98 - 0.02 * (i % 2)), rnd.choice(ema_wood), r=0.012, rot=(rnd.uniform(-0.15, 0.15), 0, rnd.uniform(-0.1, 0.1)))
            rod("EmaCord", [(ex, -2.24, 1.05), (ex, -2.23, 1.1)], 0.005, k.mat("Cord", (0.82, 0.2, 0.16)))
        sbox("Saisen", (0.62, 0.38, 0.36), (0, -1.0, 0.36), rnd.choice(wood), r=0.035)
        for i in range(5):
            sbox("SaisenSlat", (0.6, 0.04, 0.03), (0, -1.12 + 0.06 * i, 0.55), rnd.choice(wood), r=0.012)
    leaf = shades("Fern", (0.36, 0.56, 0.26), rnd, 3, 0.05)
    petals = [k.mat("Flower", c) for c in ((0.96, 0.82, 0.30), (0.96, 0.70, 0.76), (0.95, 0.95, 0.92))]
    for i in range(14 if stage else 22):  # ferns and little flowers round the foot (weeds when ruined)
        a = rnd.uniform(0, math.tau)
        d = r0 + rnd.uniform(0.25, 0.6)
        fx, fy = math.cos(a) * d, math.sin(a) * d
        if fy < -r0 + 0.3 and abs(fx) < 0.8:
            continue
        for f in range(6):
            b = f / 6 * math.tau + rnd.uniform(-0.2, 0.2)
            rod("FernFrond", [(fx, fy, 0.02), (fx + 0.15 * math.cos(b), fy + 0.15 * math.sin(b), 0.22), (fx + 0.3 * math.cos(b), fy + 0.3 * math.sin(b), 0.12)],
                0.02, rnd.choice(leaf))
        if stage and i % 3 == 0:
            for q in range(3):
                soft(k.lathe("Flower", [(0.0, 0.0), (0.05, 0.01), (0.03, 0.03), (0.0, 0.035)], (fx + rnd.uniform(-0.12, 0.12), fy + rnd.uniform(-0.12, 0.12), 0.25),
                             rnd.choice(petals), verts=6))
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
