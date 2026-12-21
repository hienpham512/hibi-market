"""Polish-05 §8 (D1265): the sea's ships in the realistic style (the owner, 21 Dec: "detailed, respect the realistic like
the crops, trees we have"): real parts at their real sizes, every repeated piece its own shade and state.
- ship_mothership       Grandmother's sengoku-bune repaired: a planked hull (single strakes, seams, nail heads, a
                        vermilion sheer strake), a planked deck, the lattice bulwarks, a tiled stern house with lit
                        shoji, chochin along the rails, cargo (rice bales, barrels, crates, coiled ropes, buckets), a
                        shimenawa with paper shide at the bow, a cream sail of single cloth panels with indigo bands.
- ship_mothership_worn  the same ship waiting at the port: sun-greyed strakes, faded and flaking vermilion, barnacles
                        and weed at the waterline, moss in the seams, the yard lowered and the sail furled and lashed,
                        a patched indigo tarp roped over the waist, a torn unlit lantern, a slack line.

  blender -b --factory-startup --python tools/blender/sea_ships.py -- [names]     # nothing: all

Writes assets/models/world/<name>.glb (the same frame as ship_sengoku_a: about 16 m, bow +X, waterline z 0).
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
XS0, XS1 = -7.3, 7.4


def tt(x):
    return (x - XS0) / (XS1 - XS0)


def w(t):
    return max(0.16, 2.2 * math.sin(math.pi * (0.22 + 0.78 * t)))


def zt(t):
    return 1.25 + 1.3 * max(0.0, (0.3 - t) / 0.3) ** 2 + 1.75 * max(0.0, (t - 0.55) / 0.45) ** 2


def zb(t):
    return -0.85 + 1.3 * max(0.0, (t - 0.72) / 0.28) ** 1.5 + 0.35 * max(0.0, (0.12 - t) / 0.12)


def zm(t):
    return zb(t) + 0.5 * (zt(t) - zb(t))


def zd(x):
    return zt(tt(x)) - 0.5


# --- the soft style (D1270, D1271: "the join does not look smooth, and not cute round"): every part soft-edged and
# shaded smooth; rails, wales and ropes fully round.

def soft(obj, angle=75):
    try:
        obj.data.set_sharp_from_angle(angle=math.radians(angle))
    except Exception:
        pass
    return obj


def box(name, size, loc, mat, bevel=0.03, rot=(0, 0, 0), segments=3):
    r = max(bevel, min(0.06, min(size) * 0.28))
    return soft(k.box(name, size, loc, mat, bevel=r, rot=rot, segments=3))


def sweep(name, pts, w, h, mat, bevel=0.0, upright=False):
    return soft(wo.sweep(name, pts, w, h, mat, bevel=min(w, h) * 0.47, upright=upright), 89)


def loft(name, rings, mats, closed=False, caps=False, solid=0.0, face_mat=None):
    return soft(wo.loft(name, rings, mats, closed=closed, caps=caps, solid=solid, face_mat=face_mat), 60)


def cyl(name, r, depth, loc, mat, verts=20, r2=None, rot=(0, 0, 0), bevel=0.0):
    return soft(k.cyl(name, r, depth, loc, mat, verts=max(verts, 12), r2=r2, rot=rot, bevel=max(bevel, min(r, depth) * 0.25)))


def stud(name, loc, r, mat, facing=(0, 0, 0)):
    """A round nail head (a little dome)."""
    o = soft(k.lathe(name, [(0.0, 0.0), (r, 0.0), (r * 0.8, r * 0.5), (0.0, r * 0.7)], loc, mat, verts=8), 89)
    o.rotation_euler = facing
    return o


def tile_roof_soft(rnd, w, d, rise, loc, tiles, ridge_mat, overhang=0.3):
    """A small curved roof: the boards' slope sagging gently and lifting at the eaves, covered in rows of round tiles
    (rods down the slope, side by side), a round ridge with rolled ends."""
    x0, y0, z0 = loc
    half = d / 2 + overhang
    n = max(4, int((w + 2 * overhang) / 0.17))
    for sy in (-1, 1):
        for i in range(n + 1):
            x = x0 - w / 2 - overhang + i * (w + 2 * overhang) / n
            pts = []
            for q in range(7):
                t = q / 6
                yy = sy * half * t
                zz = z0 + rise * (1 - t) - 0.06 * math.sin(math.pi * t) + 0.1 * t ** 4
                pts.append((x, y0 + yy, zz + 0.04))
            sweep("RoofTileRow", pts, 0.15, 0.09, rnd.choice(tiles))
        rings = [[(x0 - w / 2 - overhang, y0 + sy * half * t, z0 + rise * (1 - t) - 0.06 * math.sin(math.pi * t) + 0.1 * t ** 4),
                  (x0 + w / 2 + overhang, y0 + sy * half * t, z0 + rise * (1 - t) - 0.06 * math.sin(math.pi * t) + 0.1 * t ** 4)] for t in [q / 6 for q in range(7)]]
        loft("RoofBoard", rings, [k.mat("RoofBoard", (0.30, 0.22, 0.16))], solid=0.04)
    sweep("RoofRidge", [(x0 - w / 2 - overhang - 0.05, y0, z0 + rise + 0.1), (x0 + w / 2 + overhang + 0.05, y0, z0 + rise + 0.1)], 0.2, 0.2, ridge_mat)
    for sx in (-1, 1):
        soft(k.lathe("RidgeEnd", [(0.0, 0.0), (0.13, 0.0), (0.14, 0.06), (0.0, 0.12)], (x0 + sx * (w / 2 + overhang + 0.08), y0, z0 + rise + 0.04), ridge_mat, verts=12))


def place_model(path, foot, height, yaw=0.0):
    """Import a game model (a rigged animal from Tripo), bake its rest pose, drop its armature and stand it with its feet
    at `foot`, `height` tall, turned to `yaw`; returns its box (lo, hi) after placing, None if missing."""
    full = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", path.replace("res://../", "")))
    if not os.path.exists(full):
        return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=full)
    new = [o for o in bpy.data.objects if o not in before]
    # (only the skinned body: Tripo files carry a stray helper sphere that isn't part of the animal)
    meshes = [o for o in new if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)] \
        or [o for o in new if o.type == "MESH"]
    stray = [o for o in new if o.type == "MESH" and o not in meshes]
    new = [o for o in new if o not in stray]
    for o in stray:
        bpy.data.objects.remove(o)
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            if m.type == "ARMATURE":
                bpy.ops.object.modifier_apply(modifier=m.name)
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    sc = height / max(0.001, hi.z - lo.z)
    centre = (lo + hi) / 2
    from mathutils import Matrix
    xf = Matrix.Translation(Vector(foot)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(sc, 4) @ Matrix.Translation(Vector((-centre.x, -centre.y, -lo.z)))
    for o in meshes:
        o.matrix_world = xf @ o.matrix_world
        o.name = "ShipCat"
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    return (Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))),
            Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts))))


def side_pt(x, f, sy, out=0.0):
    """A point on the hull's side at height share f (0: the bottom's edge, 1: the sheer), pushed out by `out`."""
    t = tt(x)
    ww = w(t)
    if f < 0.5:
        g = f / 0.5
        y, z = 0.48 * ww + (0.9 * ww - 0.48 * ww) * g, zb(t) + (zm(t) - zb(t)) * g
        ny, nz = 0.95, -0.3
    else:
        g = (f - 0.5) / 0.5
        y, z = 0.9 * ww + (ww - 0.9 * ww) * g, zm(t) + (zt(t) - zm(t)) * g
        ny, nz = 0.99, 0.1
    return (x, sy * (y + ny * out), z + nz * out)


def hull(kt, rnd, worn):
    base = (0.60, 0.57, 0.51) if worn else (0.74, 0.53, 0.33)
    strakes = [k.mat("Strake", rp.jit(base, rnd, 0.07), grain=True) for _ in range(7)]
    seam = k.mat("HullSeam", (0.44, 0.31, 0.20) if not worn else (0.40, 0.39, 0.33))
    sheer = k.mat("SheerVermilion", (0.78, 0.47, 0.40) if worn else (0.80, 0.24, 0.16), grain=True)
    flake = k.mat("SheerFlaked", (0.62, 0.58, 0.52), grain=True)
    stations = [XS0 + (XS1 - XS0) * i / 31 for i in range(32)]
    # the inner skin (the seams' colour shows between the strakes)
    rings = [[side_pt(x, f, sy) for sy, f in ((-1, 1.0), (-1, 0.5), (-1, 0.0), (1, 0.0), (1, 0.5), (1, 1.0))] for x in stations]
    loft("HullSkin", rings, [seam], caps=True, solid=0.08)
    # the flat bottom, lacquered dark (worn: weed-green and patchy)
    bottom = k.mat("HullBottom", (0.20, 0.21, 0.17) if worn else (0.16, 0.13, 0.12))
    loft("Bottom", [[side_pt(x, 0.0, -1, 0.012), side_pt(x, 0.0, 1, 0.012)] for x in stations], [bottom], solid=0.05)
    n = 10
    nail = k.mat("NailHead", (0.22, 0.20, 0.19) if not worn else (0.45, 0.30, 0.20))
    for sy in (-1, 1):
        for s in range(n):
            f0, f1 = s / n + 0.006, (s + 1) / n - 0.006
            top = s == n - 1
            # each strake runs most of the length; a few are two planks butted (a scarf joint: its own shade each)
            cut = rnd.uniform(0.35, 0.65) if rnd.random() < 0.5 and not top else None
            parts = [(0, len(stations))] if cut is None else [(0, int(len(stations) * cut) + 1), (int(len(stations) * cut), len(stations))]
            for a, b in parts:
                xs = stations[a:b]
                lift = rnd.uniform(0.006, 0.011)
                if top:
                    mats = [sheer, flake] if worn else [sheer]
                    fm = (lambda i, j: 1 if (i * 7 + j * 3) % 5 == 0 else 0) if worn else None
                else:
                    mats, fm = [strakes[rnd.randrange(len(strakes))]], None
                loft("Strake", [[side_pt(x, f0, sy, lift), side_pt(x, f1, sy, lift)] for x in xs], mats, solid=0.045, face_mat=fm)
            # nail heads along every other seam
            if s % 2 == 1:
                for x in stations[1:-1:2]:
                    p = side_pt(x + rnd.uniform(-0.1, 0.1), f1 + 0.003, sy, 0.05)
                    stud("Nail", p, 0.03, nail, facing=(sy * math.pi / 2, 0, 0))
    # wales and the heavy gunwale (charred)
    sx = [XS0 + 0.1 + (XS1 - 0.25 - XS0 - 0.1) * i / 20 for i in range(21)]
    for sy in (-1, 1):
        for f, size in ((0.58, 0.12), (0.82, 0.15)):
            sweep("Wale", [side_pt(x, f, sy, 0.09) for x in sx], 0.1, size, kt.charred, upright=True)
        sweep("Gunwale", [(x, sy * (w(tt(x)) + 0.05), zt(tt(x)) + 0.05) for x in sx], 0.17, 0.15, kt.charred, upright=True)
    if worn:  # barnacles and weed along the waterline; moss in the seams above it
        barn = [k.mat("Barnacle", rp.jit((0.80, 0.78, 0.72), rnd, 0.06)) for _ in range(3)]
        weed = [k.mat("Weed", rp.jit((0.30, 0.38, 0.20), rnd, 0.05)) for _ in range(3)]
        moss = [k.mat("SeamMoss", rp.jit((0.38, 0.47, 0.25), rnd, 0.05)) for _ in range(2)]
        for sy in (-1, 1):
            for i in range(140):
                x = rnd.uniform(XS0 + 1.0, XS1 - 1.2)
                f = rnd.uniform(0.18, 0.46)
                r = rnd.uniform(0.025, 0.06)
                p = side_pt(x, f, sy, 0.05)
                cyl("Barnacle", r, r * 1.1, p, barn[i % 3], verts=7, r2=r * 0.35, rot=(sy * 1.45, 0, 0))
            for i in range(60):
                x = rnd.uniform(XS0 + 0.8, XS1 - 1.4)
                p = side_pt(x, rnd.uniform(0.2, 0.38), sy, 0.06)
                box("WeedStrand", (rnd.uniform(0.04, 0.08), 0.015, rnd.uniform(0.18, 0.42)), (p[0], p[1], p[2] - 0.12), weed[i % 3],
                      bevel=0, rot=(rnd.uniform(-0.2, 0.2), rnd.uniform(-0.3, 0.3), 0), segments=1)
            for i in range(50):
                x = rnd.uniform(XS0 + 0.6, XS1 - 1.0)
                s = rnd.randrange(3, 9)
                p = side_pt(x, s / 10, sy, 0.055)
                box("Moss", (rnd.uniform(0.15, 0.5), 0.02, 0.035), p, moss[i % 2], bevel=0, segments=1)


def deck(kt, rnd, worn):
    base = (0.66, 0.62, 0.55) if worn else (0.88, 0.72, 0.50)
    shades = [k.mat("DeckPlank", rp.jit(base, rnd, 0.06), grain=True) for _ in range(5)]
    xs = [XS0 + 0.3 + (XS1 - 0.8 - XS0 - 0.3) * i / 20 for i in range(21)]
    loft("DeckUnder", [[(x, -0.88 * w(tt(x)), zd(x) - 0.02), (x, 0.88 * w(tt(x)), zd(x) - 0.02)] for x in xs],
            [k.mat("DeckGap", (0.22, 0.17, 0.12))], solid=0.04)
    n = 14
    for j in range(n):
        a, b = -1 + 2 * j / n + 0.006, -1 + 2 * (j + 1) / n - 0.006
        lift = rnd.uniform(0.0, 0.008)
        loft("DeckPlank", [[(x, a * 0.86 * w(tt(x)), zd(x) + lift), (x, b * 0.86 * w(tt(x)), zd(x) + lift)] for x in xs],
                [shades[rnd.randrange(len(shades))]], solid=0.04)
    # the lattice bulwarks along the waist
    bx = [-3.6 + 7.4 * i / 20 for i in range(21)]
    for sy in (-1, 1):
        top = [(x, sy * (w(tt(x)) + 0.02), zt(tt(x)) + 0.75) for x in bx]
        sweep("BulwarkRail", top, 0.12, 0.12, kt.charred, upright=True)
        sweep("BulwarkMid", [(x, y, z - 0.38) for x, y, z in top], 0.06, 0.06, kt.charred, upright=True)
        for i, x in enumerate(bx):
            t = tt(x)
            heavy = i % 4 == 0
            box("BulwarkSlat", (0.1 if heavy else 0.05, 0.05, 0.72), (x, sy * (w(t) + 0.02), zt(t) + 0.4),
                  kt.charred if heavy else kt.planks[rnd.randrange(len(kt.planks))], bevel=0, rot=(rnd.uniform(-0.02, 0.02), 0, 0))
        if worn:  # two slats gone, one hanging
            box("SlatLoose", (0.05, 0.05, 0.7), (bx[7] + 0.1, sy * (w(tt(bx[7])) + 0.1), zt(tt(bx[7])) + 0.3), kt.wood, bevel=0, rot=(0.6 * sy, 0.2, 0))


def bow(kt, rnd, worn):
    sweep("Stem", [(7.15, 0, 0.2), (7.7, 0, 1.3), (8.1, 0, 2.5), (8.35, 0, 3.4), (8.45, 0, 3.75)], 0.24, 0.32, kt.charred, bevel=0.02)
    box("BowBoard", (0.9, 0.55, 0.12), (7.5, 0, zt(tt(7.4)) + 0.02), kt.charred, bevel=0, rot=(0, -0.45, 0))
    rope = k.mat("Rope", wo.ROPE if not worn else (0.66, 0.60, 0.48), grain=True)
    for i, (x, z) in enumerate(((7.85, 1.75), (8.0, 2.1), (8.15, 2.45))):  # rope wrapped round the stem
        rp.rope_ring("StemWrap", (x, 0, z), 0.2, 0.03, rope, axis="x", z=0.0)
    # a shimenawa across the bow with paper shide (worn: one torn off)
    a, b = (7.0, -0.8, zt(tt(7.0)) + 0.55), (7.0, 0.8, zt(tt(7.0)) + 0.55)
    wo.rope("Shimenawa", a, b, r=0.05, mat=rope, sag=0.18, n=6)
    paper = k.mat("Shide", (0.97, 0.96, 0.92) if not worn else (0.80, 0.78, 0.70))
    for i, y in enumerate((-0.45, 0.0, 0.45)):
        if worn and i == 1:
            continue
        zz = a[2] - 0.18 * math.sin(math.pi * (y + 0.8) / 1.6) - 0.05
        for s in range(4):  # the zigzag paper, four folds
            box("Shide", (0.012, 0.1, 0.08), (7.0, y + (0.03 if s % 2 else -0.03), zz - 0.07 * s), paper, bevel=0, segments=1)
    for sy in (-1, 1):  # the anchors at the bow, their ropes coiled
        x = 6.3
        z = zt(tt(x))
        cyl("AnchorShank", 0.05, 1.0, (x, sy * 0.95, z - 0.3), kt.iron, verts=6, rot=(0.25 * sy, 0.3, 0))
        for a2 in range(4):
            ang = a2 * math.pi / 2
            box("AnchorFluke", (0.32, 0.05, 0.05), (x + 0.13 * math.cos(ang), sy * 0.95 + 0.13 * math.sin(ang), z - 0.78), kt.iron, bevel=0, rot=(0, -0.6, ang))
        for c in range(4):
            rp.rope_ring("AnchorCoil", (5.7, sy * 0.55, 0), 0.32 - 0.05 * c, 0.03, rope, z=zd(5.7) + 0.04 + 0.05 * c)


def stern(kt, rnd, worn):
    box("AfterDeck", (3.6, 2.7, 0.2), (-5.35, 0, 1.85), kt.light, bevel=0.02, segments=1)
    box("AfterDeckFace", (0.08, 2.7, 0.9), (-3.55, 0, 1.4), kt.dark, bevel=0.01, segments=1)
    hx0, hx1, hhw, hz0, hz1 = -6.8, -4.3, 1.05, 1.95, 3.25
    wall = [k.mat("HouseBoard", rp.jit((0.58, 0.55, 0.50) if worn else wo.WOOD_DARK, rnd, 0.05), grain=True) for _ in range(3)]
    box("HouseCore", (hx1 - hx0 - 0.04, hhw * 2 - 0.04, hz1 - hz0), ((hx0 + hx1) / 2, 0, (hz0 + hz1) / 2), kt.dark, bevel=0, segments=1)
    for sy in (-1, 1):  # the walls as boards, one by one
        for i in range(10):
            z = hz0 + 0.04 + i * 0.13
            box("HouseBoard", (hx1 - hx0, 0.04, 0.12), ((hx0 + hx1) / 2, sy * hhw, z), wall[rnd.randrange(3)], bevel=0.005, segments=1)
    for x in (hx0, hx1):
        for sy in (-1, 1):
            box("HousePost", (0.12, 0.12, hz1 - hz0), (x, sy * hhw, (hz0 + hz1) / 2), kt.charred, bevel=0.01, segments=1)
    shoji = kt.shoji if not worn else k.mat("ShojiTorn", (0.74, 0.70, 0.62))
    for sy in (-1, 1):
        box("HouseWindow", (1.7, 0.03, 0.55), ((hx0 + hx1) / 2, sy * (hhw + 0.03), hz0 + 0.8), shoji, bevel=0)
        for f in (-0.56, -0.28, 0.0, 0.28, 0.56):
            box("HouseWindowBar", (0.03, 0.04, 0.55), ((hx0 + hx1) / 2 + f, sy * (hhw + 0.045), hz0 + 0.8), kt.charred, bevel=0)
        for z in (0.0, -0.18, 0.18):
            box("HouseWindowRail", (1.7, 0.04, 0.025), ((hx0 + hx1) / 2, sy * (hhw + 0.045), hz0 + 0.8 + z), kt.charred, bevel=0)
    box("HouseDoor", (0.03, 0.8, 1.0), (hx1 + 0.02, 0, hz0 + 0.5), shoji, bevel=0)
    if not worn:  # an indigo noren at the door
        noren = k.mat("Noren", wo.INDIGO)
        for i in range(3):
            box("Noren", (0.02, 0.26, 0.42), (hx1 + 0.06, -0.27 + 0.27 * i, hz0 + 0.8), noren, bevel=0, rot=(rnd.uniform(-0.04, 0.04), 0, 0))
        tiles = [k.mat("RoofTile", rp.jit((0.32, 0.34, 0.40), rnd, 0.04)) for _ in range(3)]
        tile_roof_soft(rnd, hx1 - hx0, hhw * 2, 0.5, ((hx0 + hx1) / 2, 0, hz1), tiles, tiles[0], overhang=0.3)
    else:
        boards = [k.mat("RoofBoard", rp.jit((0.55, 0.53, 0.49), rnd, 0.05), grain=True) for _ in range(3)]
        k.board_roof("HouseRoof", hx1 - hx0, hhw * 2, 0.4, ((hx0 + hx1) / 2, 0, hz1 + 0.02), kt.charred, boards, rnd, overhang=0.28, thickness=0.08)
        moss = k.mat("RoofMoss", (0.40, 0.50, 0.26))
        for i in range(14):
            box("RoofMoss", (rnd.uniform(0.2, 0.5), rnd.uniform(0.1, 0.3), 0.04), (rnd.uniform(hx0, hx1), rnd.uniform(-hhw, hhw), hz1 + 0.27), moss, bevel=0.01)
    # the rudder, its iron bands, stock and tiller
    box("Rudder", (1.5, 0.14, 2.6), (-8.0, 0, 0.1), kt.charred, bevel=0.03, rot=(0, 0.12, 0), segments=1)
    for z in (-0.6, 0.2, 1.0):
        box("RudderBand", (1.52, 0.17, 0.08), (-8.0 + 0.12 * z, 0, z), kt.iron, bevel=0, rot=(0, 0.12, 0))
    cyl("RudderStock", 0.13, 2.6, (-7.55, 0, 2.05), kt.dark, verts=8, rot=(0, 0.12, 0))
    wo.beam("Tiller", (-7.4, 0, 3.1), (-6.95, 0, 3.15), 0.12, 0.12, kt.dark)


def lanterns(kt, rnd, worn):
    paper = k.mat("ChochinPaper", (0.98, 0.62, 0.30), glow=True)
    frame = k.mat("ChochinCap", (0.12, 0.10, 0.09))
    if worn:  # one lantern left, torn and dark
        old = k.mat("ChochinOld", (0.70, 0.62, 0.52))
        rp.chochin(rnd, (-7.4, 0, 2.6), 0.16, 0.34, old, frame)
        box("ChochinTear", (0.12, 0.02, 0.1), (-7.4, -0.16, 2.75), k.mat("Dark", (0.15, 0.12, 0.1)), bevel=0)
        return
    rp.chochin(rnd, (-7.4, 0, 2.6), 0.2, 0.42, paper, frame)
    for sy in (-1, 1):  # a line of chochin along each bulwark, each hanging on its cord
        for i, x in enumerate((-3.0, -1.6, -0.2, 1.2, 2.6)):
            top = zt(tt(x)) + 0.78
            wo.rope("ChochinCord", (x, sy * (w(tt(x)) + 0.02), top), (x, sy * (w(tt(x)) + 0.02), top - 0.18), r=0.008)
            rp.chochin(rnd, (x, sy * (w(tt(x)) + 0.02), top - 0.5), 0.12 + 0.01 * (i % 2), 0.3, paper, frame)


def cargo(kt, rnd, worn):
    staves = rp.shades("BarrelStave", wo.WOOD, rnd, 3, 0.05)
    hoop = k.mat("IronHoop", wo.IRON)
    rope = k.mat("Rope", wo.ROPE, grain=True)
    if not worn:
        for i, x in enumerate((-2.9, -2.35, -1.8)):
            for j in range(3):
                wo.tawara(kt, (x, -0.69 + j * 0.69, zd(x)), yaw=math.pi / 2 + rnd.uniform(-0.08, 0.08), s=1.3)
        for j in range(2):
            wo.tawara(kt, (-2.62, -0.35 + j * 0.69, zd(-2.6) + 0.5), yaw=math.pi / 2, s=1.3)
        for (x, y) in ((2.0, -0.7), (2.0, 0.0), (2.7, -0.4)):
            wo.cargo_crate(kt, (x, y, zd(x)), size=(0.6, 0.6, 0.55), yaw=rnd.uniform(-0.08, 0.08))
        for (x, y, r) in ((2.75, 0.45, 0.28), (3.3, 0.5, 0.26), (3.25, -0.2, 0.3)):
            rp.barrel(rnd, (x, y, zd(x)), r, 0.72, staves, hoop)
    else:  # the waist under a patched tarp roped down; a few barrels at its ends
        tarps = [k.mat("Tarp", rp.jit(c, rnd, 0.03)) for c in ((0.26, 0.33, 0.48), (0.30, 0.37, 0.52), (0.22, 0.28, 0.42))]
        patch = [k.mat("TarpPatch", c) for c in ((0.52, 0.42, 0.30), (0.62, 0.58, 0.48))]
        xs = [-3.5 + 7.0 * i / 22 for i in range(23)]
        ys = [-1 + 2 * j / 14 for j in range(15)]
        rings = []
        for x in xs:
            ww = w(tt(x)) + 0.06
            row = []
            for v in ys:
                hump = 0.95 * (1 - abs(v) ** 2.2) * (0.75 + 0.25 * math.sin(x * 1.7)) * min(1.0, (3.5 - abs(x)) * 1.2)
                sag = 0.06 * math.sin(x * 4.0) * math.cos(v * 3.0)
                row.append((x, v * ww, zt(tt(x)) + 0.12 + hump + sag))
            rings.append(row)
        pick = {}

        def fm(i, j):
            if (i // 3, j // 3) not in pick:
                rr = rnd.random()
                pick[(i // 3, j // 3)] = 3 if rr < 0.08 else (4 if rr < 0.13 else rnd.randrange(3))
            return pick[(i // 3, j // 3)]
        loft("Tarp", rings, tarps + patch, solid=0.02, face_mat=fm)
        for x in (-2.6, -1.0, 0.6, 2.2):  # the ropes over it, tied down to the rails
            i = min(range(len(xs)), key=lambda q: abs(xs[q] - x))
            sweep("TarpRope", [(p[0], p[1], p[2] + 0.03) for p in rings[i]], 0.04, 0.04, rope)
        for (x, y) in ((3.55, -0.5), (3.6, 0.25), (-3.7, 0.6)):
            rp.barrel(rnd, (x, y, zd(x)), 0.27, 0.7, staves, hoop)
    for (x, y) in ((4.4, -0.6), (-3.2, -0.9)):  # coiled ropes and a bucket on deck
        for c in range(5):
            rp.rope_ring("RopeCoil", (x, y, 0), 0.34 - 0.055 * c, 0.03, rope, z=zd(x) + 0.03 + 0.045 * c)
    rp.bucket(rnd, (4.0, 0.7, zd(4.0)), 0.16, 0.28, staves, hoop)
    for sy in (-1, 1):  # rope fenders hanging down the sides
        for x in (-1.5, 1.5):
            z = zt(tt(x)) - 0.5
            for c in range(6):
                rp.rope_ring("Fender", (x, sy * (w(tt(x)) + 0.22), 0), 0.16, 0.035, rope, z=z + 0.05 * c)
            wo.rope("FenderLine", (x, sy * (w(tt(x)) + 0.22), z + 0.3), (x, sy * (w(tt(x)) + 0.05), zt(tt(x)) + 0.1), r=0.015)


def rig(kt, rnd, worn):
    mx = 0.4
    cyl("Mast", 0.22, 13.6, (mx, 0, zd(mx) + 6.8), kt.dark, verts=12, r2=0.13)
    box("MastPartner", (0.7, 0.9, 0.5), (mx, 0, zd(mx) + 0.25), kt.charred, bevel=0)
    for z in (1.2, 3.0, 5.0):  # iron bands round the mast
        cyl("MastBand", 0.215 - 0.006 * z, 0.08, (mx, 0, zd(mx) + z), kt.iron, verts=12)
    cyl("MastHead", 0.16, 0.3, (mx, 0, zd(mx) + 13.55), kt.charred, verts=10)
    head = (mx, 0, zd(mx) + 13.4)
    yz = zd(mx) + (12.9 if not worn else 4.6)
    for sy in (-1, 1):
        cyl("Yard", 0.14, 5.3, (mx + 0.25, sy * 2.6, yz), kt.light, verts=10, r2=0.07, rot=(-sy * math.pi / 2, 0, 0))
    if not worn:
        ztop, zbot, half = yz - 0.2, zd(mx) + 4.2, 4.7
        vs = [i / 16 for i in range(17)]
        us = [i / 20 for i in range(21)]
        bands = {3, 4, 8, 9, 13, 14}
        cloth = [k.mat("Sail", rp.jit((0.95, 0.92, 0.84), rnd, 0.07)) for _ in range(4)]
        indigo = k.mat("SailBand", (0.22, 0.27, 0.42))
        srings = []
        for v in vs:
            z = ztop + (zbot - ztop) * v
            srings.append([(mx + 0.42 + 1.5 * math.sin(math.pi * u) ** 0.8 * math.sin(math.pi * min(1.0, v * 0.62))
                            + 0.04 * math.sin(u * 40.0), (-half + 2 * half * u) * (1 - 0.04 * v), z) for u in us])
        panel = {j: rnd.randrange(4) for j in range(len(us))}  # one cloth a panel (its own shade)
        loft("Sail", srings, cloth + [indigo], solid=0.03, face_mat=lambda i, j: 4 if i in bands else panel[j])
        seam = k.mat("SailSeam", (0.66, 0.62, 0.54))
        for j in range(2, len(us) - 1, 2):
            sweep("SailSeam", [(srings[i][j][0] + 0.03, srings[i][j][1], srings[i][j][2]) for i in range(len(vs))], 0.03, 0.02, seam)
        bolt = k.mat("BoltRope", wo.ROPE, grain=True)  # (the rope sewn round the sail's edges)
        for j in (0, len(us) - 1):
            sweep("BoltRope", [srings[i][j] for i in range(len(vs))], 0.05, 0.05, bolt)
        sweep("BoltRope", srings[-1], 0.05, 0.05, bolt)
        for sy in (-1, 1):
            foot = srings[-1][0 if sy < 0 else -1]
            wo.rope("Sheet", foot, (-3.4, sy * 1.25, 2.0), sag=0.25, n=4)
            wo.rope("Brace", (mx + 0.25, sy * 5.2, yz), (-6.6, sy * 0.9, 3.2), sag=0.4, n=4)
    else:  # the sail furled along the lowered yard: lumpy canvas, lashed every half metre
        canvas = [k.mat("Furled", rp.jit((0.74, 0.69, 0.58), rnd, 0.06)) for _ in range(3)]
        stain = k.mat("Stain", (0.58, 0.55, 0.46))
        rope = k.mat("Rope", (0.66, 0.60, 0.48), grain=True)
        for sy in (-1, 1):
            rings = []
            for i in range(19):
                y = sy * (0.25 + 4.8 * i / 18)
                rr = 0.46 * (1 - 0.5 * i / 18) * rnd.uniform(0.88, 1.15)
                rings.append([(mx + 0.3 + rr * math.cos(a), y, yz - 0.28 + rr * math.sin(a) * 0.85) for a in [q / 10 * math.tau for q in range(10)]])
            loft("FurledSail", rings, canvas + [stain], closed=True, face_mat=lambda i, j: 3 if (i * 5 + j * 7) % 23 == 0 else (i // 3) % 3)  # (soft bands of canvas, a few stains)
            for i in range(1, 18, 2):
                y = sy * (0.25 + 4.8 * i / 18)
                rp.rope_ring("Lashing", (mx + 0.3, 0, yz - 0.28), 0.46 * (1 - 0.5 * i / 18) * 0.9, 0.026, rope, axis="y", z=y)
        wo.rope("SlackLine", head, (-3.2, -1.0, 2.1), sag=1.2, n=8)
    wo.rope("Forestay", head, (8.4, 0, 3.6))
    wo.rope("Backstay", head, (-6.9, 0, 3.4))
    for sy in (-1, 1):
        for xo in (-0.6, 0.6, 1.6):
            wo.rope("Shroud", head, (mx + xo, sy * (w(tt(mx + xo)) + 0.04), zt(tt(mx + xo)) + 0.8))


def mothership(worn):
    k.reset()
    kt = wo.Kit(902 if worn else 901)
    rnd = random.Random(77 if worn else 76)
    hull(kt, rnd, worn)
    deck(kt, rnd, worn)
    bow(kt, rnd, worn)
    stern(kt, rnd, worn)
    lanterns(kt, rnd, worn)
    cargo(kt, rnd, worn)
    rig(kt, rnd, worn)
    return "ship_mothership_worn" if worn else "ship_mothership"


def ship_mothership():
    return mothership(False)


def ship_mothership_worn():
    return mothership(True)


def ship_pirate_neko():
    """The Kaizoku-neko's little boat (polish-05 §5: comic, never scary), about 6 m: a chubby round hull of single
    strakes (tarred dark, one bright patch), a cat-ear figurehead on the stem, a short mast with a crow's nest, a patched
    sail with a cat's paw sewn on in darker cloth, grappling hooks hanging on ropes ready to throw, a barrel, a fish-bone
    pennant (painted), coiled lines."""
    k.reset()
    kt = wo.Kit(903)
    rnd = random.Random(78)
    L, B = 3.0, 1.15

    def hw(x):
        return max(0.12, B * (1 - (abs(x) / L) ** 2.2))

    def top(x):
        return 0.9 + 0.35 * (abs(x) / L) ** 2

    def bot(x):
        return -0.35 + 0.45 * (abs(x) / L) ** 2

    def pt(x, f, sy, out=0.0):
        y = hw(x) * (0.45 + 0.55 * math.sin(f * math.pi / 2))
        z = bot(x) + (top(x) - bot(x)) * f
        return (x, sy * (y + out), z)
    stations = [-L + 2 * L * i / 22 for i in range(23)]
    tar = [k.mat("TarredStrake", rp.jit((0.30, 0.24, 0.20), rnd, 0.05), grain=True) for _ in range(4)]
    patch = k.mat("PatchPlank", (0.72, 0.55, 0.34), grain=True)
    loft("HullSkin", [[pt(x, f, sy) for sy, f in ((-1, 1.0), (-1, 0.0), (1, 0.0), (1, 1.0))] for x in stations],
            [k.mat("HullSeam", (0.14, 0.11, 0.09))], caps=True, solid=0.06)
    n = 7
    for sy in (-1, 1):
        for s in range(n):
            f0, f1 = s / n + 0.008, (s + 1) / n - 0.008
            loft("Strake", [[pt(x, f0, sy, 0.015), pt(x, f1, sy, 0.015)] for x in stations],
                    [tar[rnd.randrange(4)]], solid=0.04)
        # one bright patch nailed over a hole, its nails
        x0 = 0.6 * sy
        box("Patch", (0.6, 0.03, 0.32), pt(x0, 0.55, sy, 0.05), patch, bevel=0.01, rot=(0, 0, 0.05 * sy), segments=1)
        for dx in (-0.25, 0.25):
            for dz in (-0.12, 0.12):
                p = pt(x0 + dx, 0.55, sy, 0.07)
                box("Nail", (0.04, 0.02, 0.04), (p[0], p[1], p[2] + dz), kt.iron, bevel=0, segments=1)
        sweep("Gunwale", [(x, sy * (hw(x) + 0.03), top(x) + 0.04) for x in stations[1:-1]], 0.1, 0.1, kt.charred, upright=True)
    deck = [k.mat("DeckPlank", rp.jit((0.62, 0.48, 0.32), rnd, 0.06), grain=True) for _ in range(3)]
    for j in range(6):
        a, b = -1 + 2 * j / 6 + 0.01, -1 + 2 * (j + 1) / 6 - 0.01
        loft("DeckPlank", [[(x, a * hw(x) * 0.9, top(x) - 0.25), (x, b * hw(x) * 0.9, top(x) - 0.25)] for x in stations[2:-2]], [deck[j % 3]], solid=0.03)
    # the stem and the ship's cat on its bow: the game's own ginger cat (assets/models/animals/pet_ginger_cat.glb, the
    # owner: "take ref from the cat model we have"), sitting on a round plinth, a black pirate bandana with a white paw
    sweep("Stem", [(L - 0.1, 0, 0.0), (L + 0.2, 0, 0.8), (L + 0.32, 0, 1.25)], 0.16, 0.2, kt.charred)
    plinth = [k.mat("Plinth", c, grain=True) for c in ((0.62, 0.44, 0.28), (0.40, 0.29, 0.20))]
    soft(k.lathe("CatPlinth", [(0.0, 0.0), (0.15, 0.0), (0.16, 0.03), (0.15, 0.07), (0.12, 0.09), (0.0, 0.09)], (L + 0.32, 0, 1.22), plinth[0], verts=20))
    cat = place_model("res://../assets/models/animals/pet_ginger_cat.glb", (L + 0.32, 0, 1.31), 0.62, yaw=math.pi / 2)
    cloth = k.mat("Bandana", (0.14, 0.13, 0.14))
    if cat is not None:
        lo, hi = cat
        hx, hz = (lo.x + hi.x) / 2 + (hi.x - lo.x) * 0.3, lo.z + (hi.z - lo.z) * 0.83
        rr = (hi.y - lo.y) * 0.3
        soft(k.lathe("Bandana", [(0.0, 0.0), (rr, 0.0), (rr * 1.02, 0.05), (rr * 0.7, 0.11), (0.0, 0.13)], (hx - 0.02, 0, hz), cloth, verts=20), 89)
        for sy in (-1, 1):  # the knot's two tails at the back
            sweep("BandanaTail", [(hx - rr, 0.0, hz + 0.03), (hx - rr - 0.06, sy * 0.05, hz - 0.03), (hx - rr - 0.1, sy * 0.07, hz - 0.1)], 0.05, 0.02, cloth)
        stud("BandanaPaw", (hx + rr * 0.72, 0, hz + 0.075), 0.025, k.mat("PawWhite", (0.97, 0.96, 0.92)), facing=(0, math.pi / 2 - 0.5, 0))
    for sy in (-1, 1):  # a rope hand-line along the stem
        sweep("BowRope", [(L - 0.4, sy * 0.25, 0.95), (L + 0.0, sy * 0.12, 1.1), (L + 0.3, sy * 0.05, 1.22)], 0.03, 0.03, k.mat("Rope", wo.ROPE, grain=True))
    # the mast, crow's nest and the patched sail with a paw
    mx = 0.2
    cyl("Mast", 0.09, 5.2, (mx, 0, top(mx) + 2.3), kt.dark, verts=10, r2=0.06)
    nest = [k.mat("NestSlat", rp.jit((0.55, 0.40, 0.25), rnd, 0.05), grain=True) for _ in range(3)]
    for i in range(14):
        a = i / 14 * math.tau
        box("NestSlat", (0.1, 0.03, 0.4), (mx + 0.3 * math.cos(a), 0.3 * math.sin(a), top(mx) + 4.2), nest[i % 3], bevel=0, rot=(0, 0, a + math.pi / 2), segments=1)
    cyl("NestFloor", 0.3, 0.05, (mx, 0, top(mx) + 4.0), kt.charred, verts=14)
    rp.rope_ring("NestRim", (mx, 0, 0), 0.31, 0.022, k.mat("Rope", wo.ROPE, grain=True), z=top(mx) + 4.4)
    sail = [k.mat("Sail", rp.jit((0.86, 0.80, 0.68), rnd, 0.07)) for _ in range(3)]
    patchc = [k.mat("SailPatch", c) for c in ((0.62, 0.50, 0.38), (0.55, 0.60, 0.68))]
    yz, foot, half = top(mx) + 3.85, top(mx) + 0.9, 1.5
    vs = [i / 10 for i in range(11)]
    us = [i / 12 for i in range(13)]
    rings = [[(mx + 0.12 + 0.45 * math.sin(math.pi * u) * math.sin(math.pi * min(1.0, v * 0.65)), -half + 2 * half * u, yz + (foot - yz) * v) for u in us] for v in vs]
    pmap = {(3, 9): 3, (4, 9): 3, (7, 2): 4, (7, 3): 4}
    loft("Sail", rings, sail + patchc, solid=0.02, face_mat=lambda i, j: pmap.get((i, j), (j // 2) % 3))
    paw = k.mat("PawPrint", (0.30, 0.22, 0.20))
    cz = (yz + foot) / 2 - 0.2  # the paw: a pad and four toes, sewn on both faces of the sail at its belly
    vi = min(range(len(vs)), key=lambda q: abs((yz + (foot - yz) * vs[q]) - cz))
    belly = rings[vi][6][0]
    for cx in (belly + 0.03, belly - 0.03):
        cyl("PawPad", 0.32, 0.015, (cx, 0, cz), paw, verts=16, rot=(0, math.pi / 2, 0))
        for i, (dy, dz) in enumerate(((-0.34, 0.3), (-0.12, 0.45), (0.12, 0.45), (0.34, 0.3))):
            cyl("PawToe", 0.12, 0.015, (cx, dy, cz + dz), paw, verts=12, rot=(0, math.pi / 2, 0))
    stitch = k.mat("Stitch", (0.45, 0.38, 0.30))
    for (i, j) in pmap:  # stitches round each patch
        a, b = rings[i][j], rings[i + 1][j + 1]
        for t in range(6):
            q = t / 5
            box("Stitch", (0.02, 0.05, 0.01), (a[0] + 0.02, a[1] + (b[1] - a[1]) * q, a[2]), stitch, bevel=0)
            box("Stitch", (0.02, 0.05, 0.01), (b[0] + 0.02, a[1] + (b[1] - a[1]) * q, b[2]), stitch, bevel=0)
    cyl("Yard", 0.06, 3.2, (mx + 0.1, 0, yz + 0.05), kt.light, verts=8, rot=(math.pi / 2, 0, 0))
    wo.rope("Forestay", (mx, 0, top(mx) + 4.9), (L + 0.2, 0, 0.9))
    wo.rope("Backstay", (mx, 0, top(mx) + 4.9), (-L + 0.2, 0, top(-L + 0.2)))
    # the pennant, a fish bone painted on it
    flag = k.mat("Pennant", (0.18, 0.16, 0.16))
    k.prism("Pennant", [(0.0, 0.0), (0.0, 0.4), (0.9, 0.2)], 0.02, (mx, 0, top(mx) + 4.95), flag, bevel=0)
    bone = k.mat("Bone", (0.95, 0.93, 0.86))
    box("FishBone", (0.5, 0.025, 0.03), (mx + 0.4, 0.015, top(mx) + 5.15), bone, bevel=0)
    for i in range(4):
        box("FishRib", (0.02, 0.025, 0.14), (mx + 0.25 + 0.09 * i, 0.015, top(mx) + 5.15), bone, bevel=0)
    # grappling hooks on coiled lines, ready to throw; a barrel; a coil at the stern
    rope = k.mat("Rope", wo.ROPE, grain=True)
    for sy in (-1, 1):
        for x in (-1.2, 1.0):
            base = (x, sy * (hw(x) - 0.2), top(x) - 0.2)
            for c in range(4):
                rp.rope_ring("HookCoil", (base[0], base[1], 0), 0.2 - 0.03 * c, 0.022, rope, z=base[2] + 0.04 * c)
            cyl("HookShank", 0.03, 0.45, (base[0], base[1], base[2] + 0.4), kt.iron, verts=6)
            for a in range(3):
                ang = a * math.tau / 3
                sweep("HookClaw", [(base[0], base[1], base[2] + 0.62), (base[0] + 0.12 * math.cos(ang), base[1] + 0.12 * math.sin(ang), base[2] + 0.66),
                                      (base[0] + 0.16 * math.cos(ang), base[1] + 0.16 * math.sin(ang), base[2] + 0.55)], 0.03, 0.03, kt.iron)
    staves = rp.shades("BarrelStave", wo.WOOD, rnd, 3, 0.05)
    rp.barrel(rnd, (-1.9, 0.3, top(-1.9) - 0.25), 0.25, 0.6, staves, k.mat("IronHoop", wo.IRON))
    box("Tiller", (0.9, 0.06, 0.06), (-L + 0.2, 0, top(-L) - 0.1), kt.dark, bevel=0.01, rot=(0, 0.2, 0))
    return "ship_pirate_neko"


SHIPS = {f.__name__: f for f in (ship_mothership, ship_mothership_worn, ship_pirate_neko)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(SHIPS):
        out = SHIPS[name]()
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("SHIP", out, "objects", len(bpy.data.objects), "triangles", tris)
