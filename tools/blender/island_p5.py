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
import sea_ships as ss  # noqa: E402  (the soft style's helpers, D1271)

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
        ss.sweep("Steam", pts, 0.035, 0.012, mat)


def leaf_litter(rnd, centre, r, z, n, mats):
    """Dry leaves fallen in a heap, one by one, each its own size, colour and turn."""
    cx, cy = centre
    for i in range(n):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
        s = rnd.uniform(0.05, 0.1)
        ss.box("Leaf", (s, s * 0.6, 0.006), (cx + math.cos(a) * d, cy + math.sin(a) * d, z + rnd.uniform(0, 0.08)), rnd.choice(mats),
              bevel=0, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0, math.tau)), segments=1)


def vine(rnd, a, b, mat, leaf_mats, leaves=8):
    """A creeper up a wall: a thin wandering stem and its leaves."""
    pts = []
    for i in range(9):
        t = i / 8
        pts.append(tuple(Vector(a).lerp(Vector(b), t) + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.02, 0.02), 0))))
    ss.sweep("Vine", pts, 0.02, 0.02, mat)
    for i in range(leaves):
        p = Vector(pts[rnd.randrange(1, 8)])
        ss.box("VineLeaf", (0.07, 0.01, 0.06), tuple(p + Vector((rnd.uniform(-0.05, 0.05), -0.02, rnd.uniform(-0.03, 0.03)))), rnd.choice(leaf_mats),
              bevel=0, rot=(rnd.uniform(-0.4, 0.4), 0, rnd.uniform(-0.6, 0.6)), segments=1)


def stool(rnd, loc, mats):
    """A little wooden bath stool: a seat board on two legs."""
    x, y, z = loc
    ss.box("Stool", (0.32, 0.18, 0.03), (x, y, z + 0.2), rnd.choice(mats))
    for dx in (-0.12, 0.12):
        ss.box("StoolLeg", (0.03, 0.16, 0.19), (x + dx, y, z + 0.095), rnd.choice(mats))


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
        ss.box("Post", (0.14, 0.14, H), (sx, y0 + sy, H / 2 + 0.25), rnd.choice(dark), bevel=0.02, segments=1)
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
        ss.box("FootingStone", (0.38, 0.32, rnd.uniform(0.2, 0.28)), (p[0], p[1], 0.12), rnd.choice(stones), bevel=0.04, rot=(0, 0, rnd.uniform(-0.08, 0.08)), segments=1)
    ss.box("Floor", (W, D, 0.06), (0, y0, 0.28), rnd.choice(dark), bevel=0.01, segments=1)
    gaps = {2, 5, 9} if old else set()
    for side, (xa, xb, yy, axis) in enumerate(((-W / 2, W / 2, y0 + D / 2, "x"), (y0 - D / 2, y0 + D / 2, -W / 2, "y"), (y0 - D / 2, y0 + D / 2, W / 2, "y"))):
        u, n = xa, 0
        while u < xb - 0.02:
            wdt = min(rnd.uniform(0.16, 0.24), xb - u)
            if n not in gaps or side != 0:
                if axis == "x":
                    ss.box("Board", (wdt - 0.008, 0.03, H - 0.05), (u + wdt / 2, yy, 0.3 + H / 2), rnd.choice(wood))
                else:
                    ss.box("Board", (0.03, wdt - 0.008, H - 0.05), (yy, u + wdt / 2, 0.3 + H / 2), rnd.choice(wood))
            u += wdt
            n += 1
    # the front: boards each side of the door, a lattice window, the door with a noren
    fy = y0 - D / 2
    for xa, xb in ((-W / 2, -0.5), (0.5, W / 2)):
        u = xa
        while u < xb - 0.02:
            wdt = min(rnd.uniform(0.16, 0.24), xb - u)
            ss.box("Board", (wdt - 0.008, 0.03, H - 0.05), (u + wdt / 2, fy, 0.3 + H / 2), rnd.choice(wood))
            u += wdt
    shoji = k.mat("Shoji", (0.95, 0.91, 0.80) if not old else (0.72, 0.68, 0.60), glow=not old)
    ss.box("Window", (0.8, 0.02, 0.55), (-1.0, fy - 0.025, 1.55), shoji, bevel=0)
    for i in range(6):
        ss.box("Lattice", (0.025, 0.03, 0.55), (-1.35 + 0.14 * i, fy - 0.04, 1.55), rnd.choice(dark), bevel=0)
    for i in range(4):
        ss.box("Lattice", (0.8, 0.03, 0.025), (-1.0, fy - 0.04, 1.32 + 0.15 * i), rnd.choice(dark), bevel=0)
    ss.box("DoorDark", (1.0, 0.02, 1.9), (0, fy, 1.25), k.mat("Dark", (0.12, 0.10, 0.08)), bevel=0)
    if not old:
        noren = [k.mat("Noren", c) for c in ((0.24, 0.32, 0.52), (0.26, 0.34, 0.55))]
        for i in range(3):  # three panels of indigo cloth, a white wave line painted on each
            ss.box("Noren", (0.31, 0.015, 0.7), (-0.33 + 0.33 * i, fy - 0.05, 1.82), noren[i % 2], bevel=0, rot=(rnd.uniform(-0.05, 0.05), 0, 0))
            ss.box("NorenWave", (0.26, 0.017, 0.03), (-0.33 + 0.33 * i, fy - 0.06, 1.62), k.mat("NorenWhite", (0.94, 0.93, 0.88)), bevel=0)
        ss.cyl("NorenRod", 0.02, 1.15, (0, fy - 0.05, 2.18), rnd.choice(bamboo), verts=6, rot=(0, math.pi / 2, 0))
    # the roof: real tiles (abandoned: rows gone, a sag, fallen tiles)
    if not old:
        ss.tile_roof_soft(rnd, W, D, 0.9, (0, y0, 0.3 + H), tiles, tiles[0], overhang=0.4)
    else:
        ss.tile_roof_soft(rnd, W, D, 0.75, (0, y0, 0.25 + H), tiles, tiles[0], overhang=0.4)
        for obj in [o for o in bpy.data.objects if o.name.startswith("RoofTileRow")]:
            if rnd.random() < 0.2:
                bpy.data.objects.remove(obj)
        for i in range(14):  # fallen tiles on the ground, some broken
            ss.cyl("FallenTile", 0.08, rnd.uniform(0.12, 0.3), (rnd.uniform(-2.2, 2.2), rnd.uniform(-0.5, 0.2), 0.04), rnd.choice(tiles),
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
    ss.cyl("BathFloor", br, 0.05, (bx, by, -0.25), floor, verts=24)
    ss.cyl("BathFloor", br * 0.97, 0.02, (bx, by, -0.22), floor, verts=24).scale.y = 0.8
    if not old:
        water = k.mat("HotWater", WATER)
        wobj = ss.cyl("HotWater", br * 0.95, 0.02, (bx, by, 0.12), water, verts=28)
        wobj.scale.y = 0.8
        steam(rnd, (bx, by, 0.12), 10, k.mat("Steam", (0.97, 0.97, 0.96)))
    else:
        leaf_litter(rnd, (bx, by), br * 0.85, -0.18, 220, [k.mat("DryLeaf", c) for c in LEAF_BROWN])
    sx, sz = bx - br - 1.2, 0.9  # the spout: a bamboo pipe on a forked post, pouring a thin stream (dry when old)
    rp.bamboo("SpoutPost", (sx + 0.3, by + 0.1, 0.0), (sx + 0.3, by + 0.1, sz + 0.1), 0.05, bamboo, rnd)
    rp.bamboo("Spout", (sx + 0.2, by + 0.1, sz + 0.1), (bx - br * 0.55, by + 0.1, sz - 0.1), 0.04, bamboo, rnd)
    if not old:
        ss.sweep("SpoutStream", [(bx - br * 0.55, by + 0.1, sz - 0.12), (bx - br * 0.5, by + 0.1, 0.5), (bx - br * 0.48, by + 0.1, 0.13)], 0.04, 0.04,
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
        ss.sweep("FenceRail", [(fx - 0.03, by - 1.95, z), (fx - 0.03, by + 1.85, z)], 0.05, 0.05, rnd.choice(bamboo))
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
    ss.box("LanternBase", (0.4, 0.4, 0.15), (2.4, -0.4, 0.075), lantern_stone[0], bevel=0.03)
    ss.cyl("LanternShaft", 0.1, 0.6, (2.4, -0.4, 0.45), lantern_stone[1], verts=8)
    ss.box("LanternFire", (0.34, 0.34, 0.3), (2.4, -0.4, 0.9), lantern_stone[2], bevel=0.03)
    ss.box("LanternLight", (0.2, 0.36, 0.16), (2.4, -0.4, 0.9), k.mat("LanternGlow", (1.0, 0.80, 0.45), glow=not old), bevel=0)
    ss.cyl("LanternRoof", 0.32, 0.12, (2.4, -0.4, 1.12), lantern_stone[0], verts=6, r2=0.06)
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


# --- the lodge, the reef pier, the sea cave, the island fields (D1273, the soft style) --------------------------------

def srock(name, size, loc, mat, rnd, sink=0.25, detail=3):
    """A natural rock, smoother: more detail and shaded smooth (the soft style), still its own lumpy shape."""
    o = rp.rock(name, size, loc, mat, rnd, sink=sink, detail=detail)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def walls_of_boards(rnd, x0, x1, y, z0, z1, mats, axis="x", skip=()):
    u, n = x0, 0
    while u < x1 - 0.02:
        wdt = min(rnd.uniform(0.17, 0.24), x1 - u)
        if n not in skip:
            if axis == "x":
                ss.box("Board", (wdt - 0.01, 0.035, z1 - z0), (u + wdt / 2, y, (z0 + z1) / 2), rnd.choice(mats))
            else:
                ss.box("Board", (0.035, wdt - 0.01, z1 - z0), (y, u + wdt / 2, (z0 + z1) / 2), rnd.choice(mats))
        u += wdt
        n += 1


def shoji_door(rnd, x, y, z, w, h, paper, frame, torn=False):
    """A sliding paper door: a round-edged frame, a grid of bars, paper (torn holes when old)."""
    ss.box("ShojiPaper", (w, 0.02, h), (x, y, z + h / 2), paper)
    for i in range(4):
        ss.box("ShojiBar", (0.025, 0.03, h), (x - w / 2 + w * i / 3, y - 0.012, z + h / 2), frame)
    for j in range(6):
        ss.box("ShojiBar", (w, 0.03, 0.025), (x, y - 0.012, z + h * j / 5), frame)
    if torn:
        for i in range(3):
            ss.box("ShojiHole", (rnd.uniform(0.08, 0.16), 0.025, rnd.uniform(0.08, 0.16)), (x + rnd.uniform(-w / 3, w / 3), y - 0.005, z + rnd.uniform(0.3, h - 0.3)),
                   k.mat("Dark", (0.10, 0.09, 0.08)))


def lodge(old):
    """The island lodge (ryokan): two storeys of dark timber and boards on a stone footing; a veranda (engawa) of round
    posts and a rail along the front, rows of lit shoji; a balcony upstairs with a rail and hanging lanterns; a pent roof
    of round tiles between the floors and the main roof above; an entrance with an indigo noren, a blank kanban, a
    stone path, a potted pine, a bench. Abandoned: greyed boards, torn shoji, tiles gone, the balcony rail sagging, the
    sign fallen, creepers and leaves."""
    k.reset()
    rnd = random.Random(812 if old else 811)
    board = shades("WoodBoard", WOOD_OLD if old else (0.58, 0.40, 0.26), rnd, 5, 0.05)
    post = shades("WoodPost", (0.34, 0.25, 0.18) if not old else (0.44, 0.42, 0.38), rnd, 3, 0.04)
    stones = shades("Stone", STONE, rnd, 5, 0.07)
    tiles = shades("Tile", TILE, rnd, 4, 0.04)
    paper = k.mat("Shoji", (1.0, 0.88, 0.62) if not old else (0.72, 0.68, 0.60), glow=not old)
    W, D, H1, H2 = 6.0, 3.6, 2.2, 2.0
    for i in range(int((W + D) * 2 / 0.42)):  # the footing, stone by stone
        t = i / int((W + D) * 2 / 0.42)
        per = t * 2 * (W + D)
        if per < W:
            p = (-W / 2 + per, -D / 2)
        elif per < W + D:
            p = (W / 2, -D / 2 + per - W)
        elif per < 2 * W + D:
            p = (W / 2 - (per - W - D), D / 2)
        else:
            p = (-W / 2, D / 2 - (per - 2 * W - D))
        ss.box("FootingStone", (0.4, 0.34, rnd.uniform(0.22, 0.3)), (p[0], p[1], 0.13), rnd.choice(stones))
    ss.box("Floor1", (W, D, 0.1), (0, 0, 0.32), rnd.choice(post))
    z1 = 0.37
    for x in (-W / 2, -W / 4, 0, W / 4, W / 2):  # the posts through both floors
        for y in (-D / 2, D / 2):
            ss.cyl("Post", 0.08, H1 + H2 + 0.2, (x, y, z1 + (H1 + H2 + 0.2) / 2), rnd.choice(post), verts=14)
    walls_of_boards(rnd, -W / 2, W / 2, D / 2, z1, z1 + H1, board)
    walls_of_boards(rnd, -D / 2, D / 2, -W / 2, z1, z1 + H1, board, axis="y")
    walls_of_boards(rnd, -D / 2, D / 2, W / 2, z1, z1 + H1, board, axis="y", skip=(3, 7) if old else ())
    for i, x in enumerate((-2.25, -0.75, 1.5, 2.25)):  # the front: shoji doors, the entrance between
        if abs(x) < 1.0:
            continue
        shoji_door(rnd, x, -D / 2, z1, 0.72, 1.8, paper, rnd.choice(post), torn=old)
    shoji_door(rnd, -1.5, -D / 2, z1, 0.72, 1.8, paper, rnd.choice(post), torn=old)
    ss.box("Entrance", (1.4, 0.04, 2.0), (0.4, -D / 2, z1 + 1.0), k.mat("Dark", (0.10, 0.09, 0.08)))
    # the veranda: a deck of planks on short posts, round rail posts and a rail
    for i in range(14):
        ss.box("VerandaPlank", (W + 0.4, 0.085, 0.05), (0, -D / 2 - 0.1 - 0.09 * i, 0.4), rnd.choice(board))
    for x in [-W / 2 - 0.1 + i * (W + 0.2) / 8 for i in range(9)]:
        ss.cyl("VerandaLeg", 0.06, 0.4, (x, -D / 2 - 1.3, 0.2), rnd.choice(post), verts=12)
    # the pent roof between the floors: round tiles sloping out over the veranda
    for i in range(int(W / 0.17) + 1):
        x = -W / 2 - 0.2 + i * 0.17
        ss.sweep("PentTile", [(x, -D / 2, z1 + H1 + 0.25), (x, -D / 2 - 0.8, z1 + H1 - 0.05), (x, -D / 2 - 1.45, z1 + H1 - 0.22)], 0.15, 0.09, rnd.choice(tiles))
    # the upper floor: boards, shoji, a balcony with its rail, lanterns
    z2 = z1 + H1 + 0.2
    walls_of_boards(rnd, -W / 2, W / 2, D / 2, z2, z2 + H2, board)
    for x in (-2.25, -0.75, 0.75, 2.25):
        shoji_door(rnd, x, -D / 2, z2, 0.72, 1.6, paper, rnd.choice(post), torn=old and x > 0)
    for i in range(10):
        ss.box("BalconyPlank", (W, 0.09, 0.05), (0, -D / 2 - 0.08 - 0.095 * i, z2), rnd.choice(board))
    sag = 0.25 if old else 0.0
    rail = [(x, -D / 2 - 0.95, z2 + 0.75 - sag * math.sin(math.pi * (x + W / 2) / W)) for x in [-W / 2 + W * i / 12 for i in range(13)]]
    ss.sweep("BalconyRail", rail, 0.08, 0.08, rnd.choice(post))
    for p in rail[::2]:
        ss.cyl("BalconyPost", 0.035, p[2] - z2, (p[0], p[1], (p[2] + z2) / 2), rnd.choice(post), verts=10)
    for p in rail[1::2]:
        ss.cyl("BalconyBaluster", 0.022, p[2] - z2, (p[0], p[1], (p[2] + z2) / 2), rnd.choice(post), verts=8)
    if not old:  # lanterns along the balcony and at the door, a noren, a kanban
        lp = k.mat("ChochinPaper", (0.98, 0.62, 0.30), glow=True)
        cap = k.mat("ChochinCap", (0.12, 0.10, 0.09))
        for x in (-2.4, -0.8, 0.8, 2.4):
            rp.chochin(rnd, (x, -D / 2 - 1.0, z2 + 1.2), 0.13, 0.32, lp, cap)
        for x in (-0.35, 1.15):
            rp.chochin(rnd, (x, -D / 2 - 0.2, z1 + 1.5), 0.16, 0.4, lp, cap)
        noren = [k.mat("Noren", c) for c in ((0.24, 0.32, 0.52), (0.26, 0.34, 0.55))]
        for i in range(4):
            ss.box("Noren", (0.32, 0.015, 0.62), (-0.08 + 0.33 * i, -D / 2 - 0.06, z1 + 1.65), noren[i % 2])
            ss.box("NorenMark", (0.12, 0.017, 0.12), (-0.08 + 0.33 * i, -D / 2 - 0.07, z1 + 1.55), k.mat("NorenWhite", (0.95, 0.94, 0.9)))
        ss.box("Kanban", (1.6, 0.09, 0.45), (0.4, -D / 2 - 0.08, z1 + H1 - 0.05), rnd.choice(post))
        ss.box("KanbanFace", (1.45, 0.095, 0.33), (0.4, -D / 2 - 0.085, z1 + H1 - 0.05), k.mat("KanbanWood", (0.86, 0.72, 0.50), grain=True))
        rp.bucket(rnd, (2.9, -D / 2 - 1.8, 0.0), 0.22, 0.32, shades("PotWood", (0.40, 0.28, 0.18), rnd, 2, 0.03), k.mat("Hoop", (0.25, 0.22, 0.2)))
        pine = shades("Pine", (0.24, 0.42, 0.24), rnd, 3, 0.05)
        ss.sweep("PineTrunk", [(2.9, -D / 2 - 1.8, 0.3), (2.85, -D / 2 - 1.75, 0.7), (2.98, -D / 2 - 1.8, 1.0)], 0.07, 0.07, k.mat("PineBark", (0.36, 0.26, 0.20)))
        for j in range(5):  # cloud-pruned pads, each a bunch of needles fanning from its twig
            a = j * 1.3
            cx, cy, cz = 2.92 + 0.22 * math.cos(a), -D / 2 - 1.8 + 0.22 * math.sin(a), 0.85 + 0.1 * j
            ss.sweep("PineTwig", [(2.92, -D / 2 - 1.8, cz - 0.05), (cx, cy, cz)], 0.03, 0.03, k.mat("PineBark", (0.36, 0.26, 0.20)))
            for q in range(26):
                b2 = rnd.uniform(0, math.tau)
                r2 = rnd.uniform(0.04, 0.18)
                nx, ny = cx + math.cos(b2) * r2, cy + math.sin(b2) * r2
                ss.sweep("PineNeedle", [(cx + math.cos(b2) * r2 * 0.3, cy + math.sin(b2) * r2 * 0.3, cz), (nx, ny, cz + rnd.uniform(0.03, 0.09))], 0.016, 0.016, rnd.choice(pine))
    else:
        ss.box("KanbanFallen", (1.6, 0.45, 0.09), (1.8, -D / 2 - 1.7, 0.06), rnd.choice(post), rot=(0, 0, 0.3))
        vmat = k.mat("Vine", (0.30, 0.38, 0.18))
        vleaf = shades("VineLeaf", (0.32, 0.50, 0.22), rnd, 3, 0.06)
        for x in (-2.9, -1.1, 2.6):
            vine(rnd, (x, -D / 2 - 0.05, 0.35), (x + rnd.uniform(-0.3, 0.3), -D / 2 - 0.05, z2 + 1.0), vmat, vleaf, leaves=14)
        leaf_litter(rnd, (0.0, -D / 2 - 0.7), 2.2, 0.42, 160, [k.mat("DryLeaf", c) for c in LEAF_BROWN])
    # the stone path to the door
    for i in range(6):
        ss.box("PathStone", (rnd.uniform(0.5, 0.65), rnd.uniform(0.38, 0.48), 0.08), (0.4 + rnd.uniform(-0.1, 0.1), -D / 2 - 1.7 - 0.5 * i, 0.04), rnd.choice(stones))
    ss.tile_roof_soft(rnd, W, D, 1.4, (0, 0, z2 + H2), tiles, tiles[0], overhang=0.55)
    if old:
        for obj in [o for o in bpy.data.objects if o.name.startswith(("RoofTileRow", "PentTile"))]:
            if rnd.random() < 0.18:
                bpy.data.objects.remove(obj)
    return "island_lodge_ruin" if old else "island_lodge"


def island_lodge():
    return lodge(False)


def island_lodge_ruin():
    return lodge(True)


def coral(rnd, centre, mats, kind):
    """One coral: a branching staghorn (round branches forking up), a brain coral (a ribbed dome) or a fan."""
    x, y, z = centre
    m = rnd.choice(mats)
    if kind == 0:
        for b in range(rnd.randint(4, 7)):
            a = rnd.uniform(0, math.tau)
            l = rnd.uniform(0.25, 0.45)
            tip = (x + math.cos(a) * l * 0.5, y + math.sin(a) * l * 0.5, z + l)
            ss.sweep("CoralBranch", [(x, y, z), (x + math.cos(a) * l * 0.2, y + math.sin(a) * l * 0.2, z + l * 0.5), tip], 0.06, 0.06, m)
            for c in range(2):
                a2 = a + rnd.uniform(-0.9, 0.9)
                ss.sweep("CoralTwig", [tip, (tip[0] + math.cos(a2) * 0.1, tip[1] + math.sin(a2) * 0.1, tip[2] + 0.14)], 0.04, 0.04, m)
    elif kind == 1:
        r = rnd.uniform(0.18, 0.3)
        soft(k.lathe("BrainCoral", [(0.0, 0.0), (r, 0.0), (r * 1.02, r * 0.3), (r * 0.8, r * 0.7), (0.0, r * 0.85)], (x, y, z), m, verts=20))
        for q in range(7):  # its winding ridges
            a = q / 7 * math.pi
            ss.sweep("CoralRidge", [(x + math.cos(a) * r * 0.85, y + math.sin(a) * r * 0.85, z + r * 0.3), (x, y, z + r * 0.86),
                                    (x - math.cos(a) * r * 0.85, y - math.sin(a) * r * 0.85, z + r * 0.3)], 0.025, 0.025, m)
    else:
        for b in range(5):
            a = rnd.uniform(-0.6, 0.6)
            ss.sweep("FanCoral", [(x, y, z), (x + 0.15 * math.sin(a), y, z + 0.3), (x + 0.3 * math.sin(a), y, z + 0.5)], 0.03, 0.03, m)
        soft(k.lathe("FanWeb", [(0.0, 0.0), (0.25, 0.25), (0.28, 0.45), (0.0, 0.55)], (x, y, z), m, verts=10)).scale = (1.0, 0.08, 1.0)


def reef_pier(old):
    """The reef pier and diving spot: a pier of planks on round piles running out over a coral bed (staghorn, brain and fan
    corals in pinks, orange and lilac, sea grass, shells), a diving platform with a ladder and a rope rail, pearl
    baskets of woven bamboo, oyster shells heaped, a float, shell garlands on the rail posts. Abandoned: planks missing,
    piles leaning, the platform's rail gone, the corals paler, nets tangled."""
    k.reset()
    rnd = random.Random(912 if old else 911)
    board = shades("WoodPlank", WOOD_OLD if old else (0.66, 0.50, 0.33), rnd, 5, 0.06)
    pile = shades("WoodPile", (0.36, 0.28, 0.21), rnd, 3, 0.04)
    rope = k.mat("Rope", (0.80, 0.70, 0.48), grain=True)
    L, Wp, zd = 9.0, 1.6, 0.6
    for i in range(int(L / 0.2)):  # planks across, one by one (gaps where they rotted, when old)
        if old and rnd.random() < 0.14:
            continue
        ss.box("Plank", (0.18, Wp + rnd.uniform(-0.05, 0.05), 0.06), (i * 0.2, rnd.uniform(-0.02, 0.02), zd), rnd.choice(board), rot=(0, 0, rnd.uniform(-0.02, 0.02)))
    for sy in (-1, 1):
        ss.sweep("Stringer", [(0.0, sy * (Wp / 2 - 0.1), zd - 0.08), (L, sy * (Wp / 2 - 0.1), zd - 0.08)], 0.1, 0.12, rnd.choice(pile))
        for x in [i * 1.5 for i in range(7)]:
            lean = rnd.uniform(-0.12, 0.12) if old else 0.0
            ss.cyl("Pile", 0.11, 1.9, (x, sy * (Wp / 2 - 0.05), zd - 0.5), rnd.choice(pile), verts=14, rot=(lean, 0, 0))
            rp.rope_ring("PileRope", (x, sy * (Wp / 2 - 0.05), 0), 0.13, 0.025, rope, z=zd + 0.2)
    # the diving platform at the end: wider, a ladder down, a rope rail on posts (gone when old)
    for i in range(12):
        ss.box("PlatformPlank", (0.2, 3.0, 0.06), (L + 0.2 + i * 0.2, 0.0, zd + 0.02), rnd.choice(board))
    for sx in (L + 0.15, L + 2.45):
        for sy in (-1.45, 1.45):
            ss.cyl("PlatformPost", 0.07, 1.0 if not old else 0.6, (sx, sy, zd + 0.5), rnd.choice(pile), verts=12)
    if not old:
        corners = [(L + 0.15, -1.45), (L + 2.45, -1.45), (L + 2.45, 1.45), (L + 0.15, 1.45)]
        for a, b in zip(corners, corners[1:]):
            ss.sweep("RopeRail", [(a[0], a[1], zd + 0.95), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, zd + 0.82), (b[0], b[1], zd + 0.95)], 0.04, 0.04, rope)
        shells = [k.mat("Shell", c) for c in ((0.97, 0.90, 0.84), (0.96, 0.78, 0.72), (0.92, 0.88, 0.70))]
        for i in range(12):  # a shell garland on the rope rail
            ss.stud("ShellBead", (L + 0.3 + 0.18 * i, -1.45, zd + 0.86 - 0.04 * math.sin(math.pi * i / 11)), 0.035, rnd.choice(shells), facing=(math.pi / 2, 0, 0))
    for i in range(6):  # the ladder down into the water
        ss.cyl("LadderRung", 0.03, 0.5, (L + 2.6, 0.0, zd - 0.2 * i), rnd.choice(pile), verts=10, rot=(math.pi / 2, 0, 0))
    for sy in (-1, 1):
        ss.cyl("LadderSide", 0.04, 1.4, (L + 2.6, sy * 0.25, zd - 0.5), rnd.choice(pile), verts=10)
    # pearl baskets, oyster shells, a glass float
    weave = shades("BambooWeave", (0.82, 0.70, 0.44), rnd, 3, 0.05)
    for j, (x, y) in enumerate(((L + 0.7, 0.9), (L + 1.1, 0.95), (L + 0.9, 0.55))):
        if old and j == 2:
            continue
        soft(k.lathe("PearlBasket", [(0.0, 0.0), (0.2, 0.0), (0.26, 0.12), (0.27, 0.24), (0.0, 0.24)], (x, y, zd + 0.05), rnd.choice(weave), verts=16))
        for q in range(8):
            ss.cyl("BasketWeave", 0.265 - 0.01 * q, 0.012, (x, y, zd + 0.07 + 0.024 * q), rnd.choice(weave), verts=16)
        if not old:
            for q in range(5):
                ss.stud("Pearl", (x + rnd.uniform(-0.1, 0.1), y + rnd.uniform(-0.1, 0.1), zd + 0.3), 0.03, k.mat("Pearl", (0.97, 0.95, 0.92)))
    oyster = shades("Oyster", (0.68, 0.64, 0.58), rnd, 3, 0.06)
    for i in range(14):
        soft(k.lathe("Oyster", [(0.0, 0.0), (0.08, 0.0), (0.09, 0.02), (0.0, 0.035)], (L + 1.9 + rnd.uniform(-0.3, 0.3), -0.8 + rnd.uniform(-0.3, 0.3), zd + 0.06 + 0.02 * (i % 3)),
                     rnd.choice(oyster), verts=10)).scale = (1.3, 1.0, 1.0)
    if not old:
        soft(k.lathe("GlassFloat", [(0.0, 0.0), (0.12, 0.03), (0.15, 0.15), (0.12, 0.27), (0.0, 0.3)], (L + 2.0, 0.9, zd + 0.06), k.mat("FloatGlass", (0.48, 0.74, 0.66)), verts=16))
    else:
        net = k.mat("Net", (0.40, 0.44, 0.36))
        for i in range(10):
            ss.sweep("TangledNet", [(L + 1.0 + rnd.uniform(-0.6, 0.6), rnd.uniform(-1.2, 1.2), zd + 0.05) for _ in range(4)], 0.025, 0.025, net)
    # the coral bed under and round the pier's end (below the water level, z < 0)
    reds = [(0.94, 0.52, 0.56), (0.98, 0.62, 0.40), (0.78, 0.62, 0.86), (0.96, 0.78, 0.52)]
    cmat = [k.mat("Coral", tuple(c * (0.75 if old else 1.0) + (0.15 if old else 0.0) for c in col)) for col in reds]
    sand = k.mat("ReefSand", (0.90, 0.84, 0.66))
    soft(k.lathe("ReefBed", [(0.0, 0.0), (3.4, 0.0), (3.6, 0.15), (0.0, 0.3)], (L + 1.2, 0.0, -0.9), sand, verts=28)).scale = (1.5, 1.0, 1.0)
    for i in range(44):
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0.4, 3.6)
        before = set(bpy.data.objects)
        coral(rnd, (L + 1.2 + math.cos(a) * d * 1.4, math.sin(a) * d, -0.62), cmat, i % 3)
        sc = rnd.uniform(1.4, 2.0)  # (bigger corals: scaled from their foot)
        for o in set(bpy.data.objects) - before:
            o.scale = (o.scale[0] * sc, o.scale[1] * sc, o.scale[2] * sc)
            o.location = (L + 1.2 + math.cos(a) * d * 1.4 + (o.location[0] - (L + 1.2 + math.cos(a) * d * 1.4)) * sc,
                          math.sin(a) * d + (o.location[1] - math.sin(a) * d) * sc, -0.62 + (o.location[2] + 0.62) * sc)
    grass = shades("SeaGrass", (0.34, 0.56, 0.32), rnd, 3, 0.05)
    for i in range(40):
        x, y = L + 1.2 + rnd.uniform(-4.5, 4.5), rnd.uniform(-3.0, 3.0)
        ss.sweep("SeaGrass", [(x, y, -0.62), (x + rnd.uniform(-0.08, 0.08), y + rnd.uniform(-0.08, 0.08), -0.35), (x + rnd.uniform(-0.15, 0.15), y, -0.15)], 0.03, 0.012, rnd.choice(grass))
    return "island_reef_pier_ruin" if old else "island_reef_pier"


def island_reef_pier():
    return reef_pier(False)


def island_reef_pier_ruin():
    return reef_pier(True)


def sea_cave(old):
    """The sea cave and the path up to the hilltop forest: a cliff of big natural rocks round a dark arched mouth, moss and
    ferns on the ledges, a rope fence on round posts, a blank wooden sign, a lantern on a post at the mouth, sea glass
    and shells glinting at its foot, a little tide pool with a starfish. Closed (before the project): rocks fallen in the
    mouth, no lantern, the fence down."""
    k.reset()
    rnd = random.Random(1012 if old else 1011)
    stones = shades("CliffRock", (0.56, 0.54, 0.50), rnd, 6, 0.08)
    moss = k.mat("Moss", (0.40, 0.54, 0.26))
    dark = k.mat("CaveDark", (0.06, 0.06, 0.07))
    soft(k.lathe("CaveMouth", [(0.0, 0.0), (1.1, 0.0), (1.15, 0.9), (0.9, 1.6), (0.0, 1.85)], (0, 0.3, 0.0), dark, verts=24)).scale = (1.0, 0.4, 1.0)
    for i in range(34):  # the cliff: rocks built round the mouth and up behind it
        a = math.pi * (i % 17) / 16
        row = i // 17
        r = 1.6 + 0.9 * row + rnd.uniform(0.0, 0.3)
        x, z = math.cos(a) * r, math.sin(a) * r * 1.2
        srock("CliffRock", (rnd.uniform(0.9, 1.5), rnd.uniform(1.0, 1.6), rnd.uniform(0.8, 1.3)), (x, 0.6 + 0.4 * row, max(0.0, z - 0.5)), rnd.choice(stones), rnd, sink=0.1)
        if rnd.random() < 0.5:
            rp.moss_on(rnd, (x, 0.6, max(0.0, z - 0.5)), 0.6, 1.0, moss, n=3)
    for i in range(10):
        srock("BackRock", (rnd.uniform(1.4, 2.2), 1.8, rnd.uniform(1.2, 2.0)), (rnd.uniform(-2.6, 2.6), 2.0, rnd.uniform(0.4, 2.3)), rnd.choice(stones), rnd, sink=0.1)
    fern = shades("Fern", (0.36, 0.56, 0.26), rnd, 3, 0.05)
    for i in range(12):
        x, z = rnd.uniform(-3.0, 3.0), rnd.uniform(1.5, 3.4)
        for f in range(5):
            b = f / 5 * math.tau
            rod("FernFrond", [(x, 0.2, z), (x + 0.2 * math.cos(b), 0.2 - 0.15, z + 0.2), (x + 0.35 * math.cos(b), -0.1, z + 0.1)], 0.02, rnd.choice(fern))
    wood = shades("WoodPost", (0.48, 0.34, 0.22), rnd, 3, 0.04)
    rope = k.mat("Rope", (0.80, 0.70, 0.48), grain=True)
    posts = [(-2.2, -1.2), (-1.4, -1.6), (1.4, -1.6), (2.2, -1.2)]
    for j, (x, y) in enumerate(posts):
        if old and j in (1, 2):
            ss.cyl("FencePostFallen", 0.05, 0.9, (x, y - 0.3, 0.06), rnd.choice(wood), verts=10, rot=(math.pi / 2, 0, rnd.uniform(-0.5, 0.5)))
            continue
        ss.cyl("FencePost", 0.05, 0.9, (x, y, 0.45), rnd.choice(wood), verts=10)
        soft(k.lathe("PostCap", [(0.0, 0.0), (0.06, 0.0), (0.0, 0.06)], (x, y, 0.9), rnd.choice(wood), verts=10))
    if not old:
        for a, b in ((posts[0], posts[1]), (posts[2], posts[3])):
            ss.sweep("FenceRope", [(a[0], a[1], 0.8), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.68), (b[0], b[1], 0.8)], 0.035, 0.035, rope)
        ss.cyl("LanternPost", 0.06, 1.8, (1.25, -0.6, 0.9), rnd.choice(wood), verts=12)
        ss.sweep("LanternArm", [(1.25, -0.6, 1.75), (1.0, -0.6, 1.8), (0.85, -0.6, 1.75)], 0.05, 0.05, rnd.choice(wood))
        rp.chochin(rnd, (0.85, -0.6, 1.3), 0.13, 0.32, k.mat("ChochinPaper", (0.98, 0.62, 0.30), glow=True), k.mat("ChochinCap", (0.12, 0.10, 0.09)))
    else:
        for i in range(10):  # rocks fallen in the mouth
            srock("FallenRock", (rnd.uniform(0.5, 0.8), 0.6, rnd.uniform(0.4, 0.7)), (rnd.uniform(-0.8, 0.8), 0.1, rnd.uniform(0.0, 0.9)), rnd.choice(stones), rnd, sink=0.2)
    ss.box("Sign", (0.9, 0.08, 0.45), (-2.0, -1.0, 1.1), rnd.choice(wood), rot=(0, 0, 0.1) if not old else (0, 0.5, 0.1))
    ss.cyl("SignPost", 0.05, 1.0, (-2.0, -0.95, 0.5), rnd.choice(wood), verts=10)
    glass = [k.mat("SeaGlass", c) for c in ((0.52, 0.80, 0.70), (0.56, 0.70, 0.88), (0.90, 0.92, 0.84), (0.60, 0.84, 0.56))]
    shells = [k.mat("Shell", c) for c in ((0.97, 0.90, 0.84), (0.96, 0.78, 0.72))]
    for i in range(30):
        x, y = rnd.uniform(-1.6, 1.6), rnd.uniform(-1.5, -0.2)
        if i % 3:
            ss.stud("SeaGlass", (x, y, 0.0), rnd.uniform(0.03, 0.05), rnd.choice(glass))
        else:
            soft(k.lathe("Shell", [(0.0, 0.0), (0.06, 0.0), (0.05, 0.02), (0.0, 0.04)], (x, y, 0.0), rnd.choice(shells), verts=8)).scale = (1.0, 1.3, 1.0)
    pool = k.mat("PoolWater", (0.44, 0.70, 0.72))
    for i in range(9):
        a = i / 9 * math.tau
        srock("PoolRim", (0.35, 0.3, 0.22), (2.6 + math.cos(a) * 0.55, -1.0 + math.sin(a) * 0.45, 0.0), rnd.choice(stones), rnd, sink=0.4)
    ss.cyl("PoolWater", 0.5, 0.02, (2.6, -1.0, 0.04), pool, verts=20).scale = (1.0, 0.85, 1.0)
    star = k.mat("Starfish", (0.95, 0.56, 0.36))
    for a in range(5):
        ang = a / 5 * math.tau
        ss.sweep("StarArm", [(2.55, -1.0, 0.07), (2.55 + 0.11 * math.cos(ang), -1.0 + 0.11 * math.sin(ang), 0.07)], 0.05, 0.03, star)
    return "island_sea_cave_closed" if old else "island_sea_cave"


def island_sea_cave():
    return sea_cave(False)


def island_sea_cave_closed():
    return sea_cave(True)


def cane(rnd, x, y, h, stalk_mats, leaf_mats, dry=False):
    """One sugar cane: a jointed stalk (rings at each node, colour varying up it) and long arching leaves from the top
    third, each its own length and droop."""
    lean = (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06))
    nodes = int(h / 0.22)
    m = rnd.choice(stalk_mats)
    pts = [(x + lean[0] * (i / nodes) * h, y + lean[1] * (i / nodes) * h, i * h / nodes) for i in range(nodes + 1)]
    ss.sweep("CaneStalk", pts, 0.05, 0.05, m)
    for p in pts[1:-1]:
        ss.cyl("CaneNode", 0.032, 0.025, p, m, verts=10)
    for l in range(4 if not dry else 2):
        p = pts[-1 - l]
        a = rnd.uniform(0, math.tau)
        ln = rnd.uniform(0.6, 1.0)
        droop = rnd.uniform(0.3, 0.6) if not dry else 0.9
        ss.sweep("CaneLeaf", [p, (p[0] + math.cos(a) * ln * 0.4, p[1] + math.sin(a) * ln * 0.4, p[2] + 0.25),
                              (p[0] + math.cos(a) * ln * 0.8, p[1] + math.sin(a) * ln * 0.8, p[2] + 0.2 - droop * 0.4),
                              (p[0] + math.cos(a) * ln, p[1] + math.sin(a) * ln, p[2] - droop * 0.5)], 0.07, 0.012, rnd.choice(leaf_mats))


def fields(old):
    """The island fields: rows of sugar cane on ridged earth (each cane its own height, joints and leaves), a stone-bordered
    path, a wooden roller press (two rollers, a pole to turn it, a trough), bundles of cut cane, a basket of kokuto
    lumps. Overgrown (before the project): weeds and a few dried canes fallen over, the press broken."""
    k.reset()
    rnd = random.Random(1112 if old else 1111)
    earth = shades("FieldEarth", (0.48, 0.36, 0.26), rnd, 3, 0.05)
    stalk = shades("CaneStalk", (0.62, 0.70, 0.36) if not old else (0.70, 0.62, 0.42), rnd, 4, 0.06)
    leaf = shades("CaneLeaf", (0.40, 0.62, 0.30) if not old else (0.62, 0.58, 0.36), rnd, 4, 0.06)
    for r in range(5):  # ridged rows of earth
        y = -2.0 + r * 0.9
        ss.sweep("Ridge", [(-3.0, y, 0.05), (3.0, y, 0.05)], 0.55, 0.16, rnd.choice(earth))
        for i in range(14):
            x = -2.8 + i * 0.42 + rnd.uniform(-0.08, 0.08)
            if old:
                if rnd.random() < 0.15:
                    ss.sweep("FallenCane", [(x, y, 0.1), (x + rnd.uniform(0.6, 1.0), y + rnd.uniform(-0.3, 0.3), 0.08)], 0.05, 0.05, rnd.choice(stalk))
                continue
            cane(rnd, x, y, rnd.uniform(1.6, 2.3), stalk, leaf)
    if old:
        weed = shades("Weed", (0.42, 0.54, 0.28), rnd, 3, 0.06)
        for i in range(60):
            x, y = rnd.uniform(-3.0, 3.0), rnd.uniform(-2.3, 1.9)
            for b in range(4):
                a = rnd.uniform(0, math.tau)
                ss.sweep("Weed", [(x, y, 0.05), (x + 0.12 * math.cos(a), y + 0.12 * math.sin(a), 0.3 + rnd.uniform(0, 0.2))], 0.025, 0.01, rnd.choice(weed))
    stones = shades("Stone", STONE, rnd, 4, 0.07)
    for i in range(14):  # the path along the front, edged with stones
        ss.box("PathStone", (0.42, 0.3, 0.08), (-2.8 + i * 0.44, -2.75, 0.04), rnd.choice(stones), rot=(0, 0, rnd.uniform(-0.1, 0.1)))
    wood = shades("WoodPress", (0.52, 0.38, 0.24) if not old else (0.55, 0.52, 0.46), rnd, 3, 0.05)
    px, py = 3.9, -1.0
    ss.box("PressBase", (1.1, 0.9, 0.2), (px, py, 0.1), rnd.choice(wood))
    for sx in (-0.42, 0.42):
        ss.box("PressFrame", (0.12, 0.8, 1.1), (px + sx, py, 0.75), rnd.choice(wood))
    ss.box("PressTop", (1.1, 0.9, 0.14), (px, py, 1.35), rnd.choice(wood))
    for j, dy in enumerate((-0.16, 0.16)):
        if old and j == 1:
            ss.cyl("PressRollerFallen", 0.14, 0.75, (px + 0.6, py + 0.6, 0.14), rnd.choice(wood), verts=16, rot=(math.pi / 2, 0, 0.4))
            continue
        ss.cyl("PressRoller", 0.14, 0.75, (px, py + dy, 0.75), rnd.choice(wood), verts=16, rot=(0, math.pi / 2, 0))
    if not old:
        ss.sweep("PressPole", [(px, py, 1.45), (px - 0.2, py - 0.9, 1.5), (px - 0.4, py - 1.9, 1.4)], 0.08, 0.08, rnd.choice(wood))
        ss.box("PressTrough", (0.9, 0.3, 0.16), (px, py - 0.6, 0.28), rnd.choice(wood))
        rope = k.mat("Rope", (0.80, 0.70, 0.48), grain=True)
        for b in range(2):  # bundles of cut cane tied with rope
            for c in range(9):
                ss.cyl("CutCane", 0.04, 1.3, (px - 0.8 + b * 0.5, py + 0.9 + rnd.uniform(-0.12, 0.12), 0.05 + 0.08 * (c % 3)), rnd.choice(stalk), verts=10,
                       rot=(0, math.pi / 2, rnd.uniform(-0.05, 0.05)))
            rp.rope_ring("CaneTie", (px - 0.8 + b * 0.5, py + 0.9, 0.15), 0.18, 0.02, rope, axis="x", z=0.0)
        weave = shades("BasketWeave", (0.82, 0.70, 0.44), rnd, 2, 0.05)
        soft(k.lathe("KokutoBasket", [(0.0, 0.0), (0.18, 0.0), (0.24, 0.1), (0.25, 0.18), (0.0, 0.18)], (px + 0.8, py - 0.4, 0.0), weave[0], verts=16))
        kok = shades("Kokuto", (0.34, 0.20, 0.12), rnd, 3, 0.05)
        for q in range(9):
            rp.rock("Kokuto", (0.09, 0.08, 0.07), (px + 0.8 + rnd.uniform(-0.12, 0.12), py - 0.4 + rnd.uniform(-0.12, 0.12), 0.19), rnd.choice(kok), rnd, sink=0.0, detail=1)
    return "island_fields_overgrown" if old else "island_fields"


def island_fields():
    return fields(False)


def island_fields_overgrown():
    return fields(True)


MODELS = {f.__name__: f for f in (island_onsen, island_onsen_ruin, island_lantern_shrine_ruin, island_lantern_shrine_tower,
                                   island_lantern_shrine_lit, island_lodge, island_lodge_ruin, island_reef_pier, island_reef_pier_ruin,
                                   island_sea_cave, island_sea_cave_closed, island_fields, island_fields_overgrown)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        out = MODELS[name]()
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("MODEL", out, "objects", len(bpy.data.objects), "triangles", tris)
