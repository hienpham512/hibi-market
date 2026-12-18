"""The farm's props redrawn in the realistic style (D203; the owner, 10 Dec: "objects that are flat and not redrawn
in the realistic style, redraw all of them like the trees, crops, fish pond"). Real parts at their real sizes (no
toy "plump" pass): single planks with gaps, staves and hoops, split logs with bark and end grain, stones one by one,
straw as hundreds of single strands, rope as twisted cord; every repeated piece its own size, colour and state.
Materials are named for the game's detail textures (Wood / Plank / Log, Straw / Rope, Stone, Tile, Paper).

  blender -b --factory-startup --python tools/blender/real_props.py -- [names]     # nothing: all

Writes assets/models/world/<name>.glb (the same files the old chunky props used: front -Y, base at z 0).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402,F401
from mathutils import Vector  # noqa: E402
import market_kit as k  # noqa: E402
import soft_trees as st  # noqa: E402
import decor_objects as do  # noqa: E402

OUT = os.path.abspath("assets/models/world")


def jit(c, rnd, a=0.06):
    """A colour a little different for each piece (never two the same): mostly lighter or darker, a touch warmer or
    cooler, never a new hue (stones stay grey, wood stays brown)."""
    lum = rnd.uniform(-a, a)
    warm = rnd.uniform(-a, a) * 0.25
    return tuple(min(1.0, max(0.0, x + lum + w)) for x, w in zip(c, (warm, 0.0, -warm)))


def shades(name, base, rnd, n=4, a=0.06):
    """A few shades of one material (each piece picks one: varied, still few draw calls)."""
    return [k.mat(name, jit(base, rnd, a)) for _ in range(n)]


def plank(name, size, loc, mats, rnd, rot=(0, 0, 0)):
    """A single plank, its own shade, a hair off square."""
    r = (rot[0] + rnd.uniform(-0.01, 0.01), rot[1] + rnd.uniform(-0.01, 0.01), rot[2] + rnd.uniform(-0.015, 0.015))
    return do.ebox(name, size, loc, rnd.choice(mats), bevel=min(size) * 0.18, rot=r, segments=1)


def strand(name, a, b, r, mat, bend=0.0, rnd=None):
    """One straw strand (or twig): a thin tube from a to b, a little bent."""
    a, b = Vector(a), Vector(b)
    mid = a.lerp(b, 0.5) + Vector((rnd.uniform(-bend, bend), rnd.uniform(-bend, bend), rnd.uniform(-bend, bend))) if rnd else a.lerp(b, 0.5)
    st.tube(name, [tuple(a), tuple(mid), tuple(b)], [r, r * 0.9, r * 0.6], mat, ring=3, per=1)


def rope_ring(name, centre, radius, r, mat, axis="z", n=18, z=0.0):
    """A cord round something (a twisted rope: two strands crossing)."""
    c = Vector(centre)
    for s in (0, 1):
        pts = []
        for i in range(n + 1):
            a = i / n * math.tau
            w = r * 0.6 * math.sin(a * 6 + s * math.pi)
            if axis == "z":
                p = c + Vector((math.cos(a) * (radius + w), math.sin(a) * (radius + w), z + r * 0.5 * math.cos(a * 6 + s * math.pi)))
            elif axis == "x":
                p = c + Vector((z + r * 0.5 * math.cos(a * 6 + s * math.pi), math.cos(a) * (radius + w), math.sin(a) * (radius + w)))
            else:
                p = c + Vector((math.cos(a) * (radius + w), z + r * 0.5 * math.cos(a * 6 + s * math.pi), math.sin(a) * (radius + w)))
            pts.append(tuple(p))
        st.tube(name, pts, [r] * len(pts), mat, ring=4, per=1)


# --- straw -----------------------------------------------------------------------------------------------------------

STRAW = (0.86, 0.74, 0.44)
STRAW_PALE = (0.93, 0.86, 0.62)
STRAW_OLD = (0.74, 0.62, 0.38)


def straw_bale(rnd, loc, size, yaw, mats, loose_mat, rope_mat):
    """A rectangular bale of rice straw: a pressed block, loose strands sticking out of its faces and cut ends, two
    cords round it."""
    x, y, z = loc
    w, d, h = size
    k.box("StrawBale", (w, d, h), (x, y, z + h / 2), rnd.choice(mats), bevel=0.05, rot=(0, 0, yaw), segments=2)
    rot = lambda v: Vector((v.x * math.cos(yaw) - v.y * math.sin(yaw), v.x * math.sin(yaw) + v.y * math.cos(yaw), v.z))
    c = Vector((x, y, z + h / 2))
    for i in range(70):  # (strands out of the faces, mostly along the bale)
        face = rnd.random()
        if face < 0.35:   # cut ends: strands poke out along x
            sx = rnd.choice((-1, 1))
            p = Vector((sx * w / 2, rnd.uniform(-d / 2, d / 2), rnd.uniform(-h / 2, h / 2)))
            q = p + Vector((sx * rnd.uniform(0.03, 0.09), rnd.uniform(-0.03, 0.03), rnd.uniform(-0.04, 0.02)))
        else:             # sides and top: strands lying along the bale, ends lifting
            side = rnd.choice(("top", "front", "back"))
            u = rnd.uniform(-w / 2, w / 2)
            if side == "top":
                p = Vector((u, rnd.uniform(-d / 2, d / 2), h / 2))
                q = p + Vector((rnd.uniform(-0.18, 0.18), rnd.uniform(-0.04, 0.04), rnd.uniform(0.0, 0.035)))
            else:
                sy = -1 if side == "front" else 1
                p = Vector((u, sy * d / 2, rnd.uniform(-h / 2, h / 2)))
                q = p + Vector((rnd.uniform(-0.18, 0.18), sy * rnd.uniform(0.0, 0.03), rnd.uniform(-0.05, 0.05)))
        strand("StrawLoose", c + rot(p), c + rot(q), 0.0035, loose_mat, 0.01, rnd)
    for sx in (-0.28, 0.28):  # (two cords)
        pts = []
        for corner in ((-1, -1), (-1, 1), (1, 1), (1, -1), (-1, -1)):
            pass
        ring = [Vector((sx * w, -d / 2 - 0.005, -h / 2 - 0.005)), Vector((sx * w, -d / 2 - 0.008, h / 2 + 0.006)),
                Vector((sx * w, d / 2 + 0.008, h / 2 + 0.006)), Vector((sx * w, d / 2 + 0.005, -h / 2 - 0.005))]
        for i in range(4):
            a, b = ring[i], ring[(i + 1) % 4]
            pts = [tuple(c + rot(a.lerp(b, t / 4))) for t in range(5)]
            st.tube("RopeTwine", pts, [0.008] * len(pts), rope_mat, ring=4, per=1)


def farm_hay_bale():
    """Rice straw bales for the paddocks: two side by side and one across on top, each pressed block its own shade of
    gold (one older and greyer), loose strands poking out, tied with twine."""
    k.reset()
    rnd = random.Random(401)
    mats = [k.mat("StrawBale", c) for c in (STRAW, STRAW_PALE, jit(STRAW, rnd, 0.04), STRAW_OLD)]
    loose = k.mat("StrawLoose", STRAW_PALE)
    rope = k.mat("RopeTwine", (0.62, 0.48, 0.30))
    straw_bale(rnd, (-0.0, -0.18, 0.0), (0.92, 0.44, 0.4), 0.03, mats, loose, rope)
    straw_bale(rnd, (0.06, 0.3, 0.0), (0.92, 0.44, 0.4), -0.05, mats, loose, rope)
    straw_bale(rnd, (0.04, 0.05, 0.4), (0.92, 0.44, 0.4), 1.5, mats, loose, rope)
    for i in range(40):  # (straw fallen on the ground round them)
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.45, 0.8)
        p = Vector((math.cos(a) * r, math.sin(a) * r * 0.8, 0.004))
        strand("StrawLoose", p, p + Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 0.004)), 0.003, loose, 0.0, rnd)
    return finish("farm_hay_bale")


# --- wood -------------------------------------------------------------------------------------------------------------

WOOD = (0.60, 0.44, 0.30)
WOOD_OLD = (0.52, 0.46, 0.40)   # (weathered grey-brown)
WOOD_DARK = (0.36, 0.26, 0.19)
BARK = (0.34, 0.27, 0.21)
END_GRAIN = (0.80, 0.66, 0.46)


def farm_trough():
    """A feed trough of planks: two slanted sides and a bottom of single boards with gaps, notched end boards, four
    splayed legs, iron straps at the ends; rice straw and grain left in it."""
    k.reset()
    rnd = random.Random(402)
    planks = shades("PlankTrough", WOOD_OLD, rnd, 4, 0.05)
    L = 1.5
    for i, yy in enumerate((-0.05, 0.05)):  # (the bottom: two boards)
        plank("PlankBottom", (L, 0.1, 0.025), (0, yy, 0.3), planks, rnd)
    lean = 0.35
    for sy in (-1, 1):  # (each side: two boards standing on the bottom's edge, leaning out)
        for j in range(2):
            up = 0.05 + j * 0.1
            plank("PlankSide", (L, 0.025, 0.1), (0, sy * (0.1 + up * math.sin(lean)), 0.31 + up * math.cos(lean)), planks, rnd,
                  rot=(-sy * lean, 0, 0))
    for sx in (-1, 1):
        plank("PlankEnd", (0.03, 0.34, 0.22), (sx * L / 2, 0, 0.41), planks, rnd)
        for sy in (-1, 1):
            plank("PostLeg", (0.06, 0.06, 0.34), (sx * (L / 2 - 0.12), sy * 0.13, 0.15), planks, rnd, rot=(sy * 0.18, sx * 0.08, 0))
        do.ebox("IronStrap", (0.035, 0.37, 0.025), (sx * (L / 2 - 0.03), 0, 0.53), k.mat("IronStrap", (0.30, 0.29, 0.28)), bevel=0.005)
    feed = k.mat("StrawFeed", STRAW_OLD)
    for i in range(90):  # (straw and grain in it)
        x = rnd.uniform(-L / 2 + 0.06, L / 2 - 0.06)
        p = Vector((x, rnd.uniform(-0.08, 0.08), 0.33 + rnd.uniform(0, 0.03)))
        strand("StrawFeed", p, p + Vector((rnd.uniform(-0.14, 0.14), rnd.uniform(-0.05, 0.05), rnd.uniform(0.0, 0.03))), 0.003, feed, 0.0, rnd)
    grain = k.mat("Grain", (0.92, 0.82, 0.56))
    for i in range(36):
        p = (rnd.uniform(-L / 2 + 0.1, L / 2 - 0.1), rnd.uniform(-0.07, 0.07), 0.335)
        do.ebox("Grain", (0.012, 0.008, 0.006), p, grain, rot=(0, 0, rnd.uniform(0, 3)))
    return finish("farm_trough")


def log(name, a, b, r, bark, end, rnd, split=False):
    """A log (or a split half of one): bark all round, pale end grain with rings at both ends."""
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    length = (b - a).length
    mid = a.lerp(b, 0.5)
    rot = axis.to_track_quat("Z", "Y").to_euler()
    do.ecyl(name, r, length, tuple(mid), bark, verts=9, rot=tuple(rot))
    for p, s in ((a, -1), (b, 1)):
        do.ecyl("LogEnd", r * 0.92, 0.008, tuple(p + axis * s * 0.002), end, verts=9, rot=tuple(rot))


def farm_firewood():
    """Firewood under a small shed: split logs stacked in rows (each its own thickness, bark on, pale end grain toward
    us), a plank roof on four posts, a chopping block with an axe in it and chips round it."""
    k.reset()
    rnd = random.Random(403)
    posts = shades("PostShed", WOOD_DARK, rnd, 3, 0.04)
    for sx in (-0.62, 0.62):
        for sy in (-0.32, 0.3):
            plank("PostShed", (0.07, 0.07, 0.86 if sy < 0 else 0.74), (sx, sy, (0.86 if sy < 0 else 0.74) / 2), posts, rnd)
    roof = shades("PlankRoof", WOOD_OLD, rnd, 4, 0.05)
    for i in range(8):
        y = -0.4 + i * 0.11
        plank("PlankRoof", (1.5, 0.11, 0.022), (0, y, 0.9 - (y + 0.4) * 0.16), roof, rnd, rot=(0.16, 0, 0))
    barks = shades("LogBark", BARK, rnd, 3, 0.05)
    ends = shades("LogEnd", END_GRAIN, rnd, 3, 0.05)
    for row in range(5):
        z = 0.06 + row * 0.12
        n = 11 - row % 2
        for i in range(n):
            x = -0.55 + i * 0.11 + (0.05 if row % 2 else 0) + rnd.uniform(-0.01, 0.01)
            r = rnd.uniform(0.045, 0.062)
            log("LogSplit", (x, -0.3 + rnd.uniform(-0.03, 0.02), z), (x, 0.22 + rnd.uniform(-0.02, 0.03), z), r,
                rnd.choice(barks), rnd.choice(ends), rnd)
    log("LogBlock", (0.86, -0.1, 0.0), (0.86, -0.1, 0.34), 0.17, barks[0], ends[0], rnd)  # (the chopping block)
    do.ebox("AxeHead", (0.12, 0.025, 0.07), (0.84, -0.1, 0.37), k.mat("IronAxe", (0.36, 0.36, 0.38)), rot=(0, 0.4, 0))
    do.ecyl("WoodHandle", 0.016, 0.5, (0.98, -0.1, 0.54), k.mat("WoodHandle", (0.66, 0.50, 0.32)), verts=6, rot=(0, 0.75, 0))
    for i in range(24):  # (chips)
        p = (0.86 + rnd.uniform(-0.3, 0.3), -0.1 + rnd.uniform(-0.3, 0.3), 0.006)
        do.ebox("WoodChip", (rnd.uniform(0.03, 0.06), rnd.uniform(0.015, 0.03), 0.008), p, rnd.choice(ends), rot=(0, 0, rnd.uniform(0, 3)))
    return finish("farm_firewood")


# --- the rice-drying rack, the scarecrow ------------------------------------------------------------------------------

def bamboo(name, a, b, r, mats, rnd, nodes=True):
    """A bamboo pole with its nodes (rings every 25-35 cm)."""
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    m = rnd.choice(mats)
    rot = tuple(axis.to_track_quat("Z", "Y").to_euler())
    do.ecyl(name, r, (b - a).length, tuple(a.lerp(b, 0.5)), m, verts=8, rot=rot)
    if nodes:
        t = rnd.uniform(0.1, 0.25)
        while t < (b - a).length - 0.05:
            do.ecyl("BambooNode", r * 1.12, 0.012, tuple(a + axis * t), m, verts=8, rot=rot)
            t += rnd.uniform(0.25, 0.35)


def sheaf(rnd, top, hang, straw_mat, head_mats, rope_mat):
    """A sheaf of rice hung over the bar: a bundle of stalks tied near the top, both halves hanging down, the grain
    heads drooping at the bottom ends."""
    top = Vector(top)
    for side in (-1, 1):
        for i in range(30):
            off = Vector((rnd.uniform(-0.055, 0.055), side * rnd.uniform(0.0, 0.035), 0))
            a = top + off + Vector((0, side * 0.03, 0.01))
            b = a + Vector((rnd.uniform(-0.04, 0.04), side * rnd.uniform(0.03, 0.08), -hang * rnd.uniform(0.85, 1.0)))
            strand("SheafStraw", a, b, 0.0055, straw_mat, 0.015, rnd)
            if rnd.random() < 0.8:  # (the drooping head of grains)
                head = b + Vector((rnd.uniform(-0.02, 0.02), side * 0.02, -0.06))
                strand("RiceHead", b, head, 0.007, rnd.choice(head_mats), 0.01, rnd)
    rope_ring("RopeTie", tuple(top + Vector((0, 0, -0.02))), 0.05, 0.006, rope_mat, axis="x")


def farm_hazakake():
    """Hazakake, the rice-drying rack: bamboo poles crossed in pairs at each end and in the middle, two long bamboo
    bars tied on with rope, golden rice sheaves hung over them in a row, a few fallen grains below."""
    k.reset()
    rnd = random.Random(404)
    bam = shades("Bamboo", (0.70, 0.62, 0.40), rnd, 3, 0.05)
    rope = k.mat("RopeTie", (0.64, 0.52, 0.34))
    for x in (-1.2, 0.0, 1.2):
        for s in (-1, 1):
            bamboo("BambooLeg", (x + s * 0.22, -0.12, 0.0), (x - s * 0.12, -0.12, 1.32), 0.025, bam, rnd)
        rope_ring("RopeTie", (x, -0.12, 1.12), 0.04, 0.006, rope, axis="y")
    for z in (1.12,):
        bamboo("BambooBar", (-1.35, -0.12, z), (1.35, -0.12, z), 0.028, bam, rnd)
    straw = k.mat("SheafStraw", (0.84, 0.72, 0.40))
    heads = [k.mat("RiceHead", c) for c in ((0.86, 0.70, 0.32), (0.78, 0.62, 0.28), (0.90, 0.78, 0.40))]
    x = -1.15
    while x < 1.15:
        sheaf(rnd, (x, -0.12, 1.15), rnd.uniform(0.55, 0.7), straw, heads, rope)
        x += rnd.uniform(0.13, 0.17)
    for i in range(30):
        p = Vector((rnd.uniform(-1.2, 1.2), rnd.uniform(-0.35, 0.15), 0.004))
        strand("SheafStraw", p, p + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), 0.003)), 0.003, straw, 0.0, rnd)
    return finish("farm_hazakake")


def farm_scarecrow():
    """A kakashi: a weathered post and a crossbar, a head of bundled straw tied at the neck under a straw kasa hat, an
    old indigo kimono with a patch hanging from the bar, straw spilling from its sleeves."""
    k.reset()
    rnd = random.Random(405)
    wood = shades("PostScare", WOOD_OLD, rnd, 2, 0.04)
    do.ecyl("PostScare", 0.035, 1.55, (0, 0, 0.775), wood[0], verts=8)
    do.ecyl("PostBar", 0.028, 1.15, (0, 0, 1.18), wood[1], verts=8, rot=(0, math.pi / 2, 0))
    straw = k.mat("StrawHead", STRAW)
    loose = k.mat("StrawLoose", STRAW_PALE)
    for i in range(80):  # (the head: a bundle of straw bent over, tied at the neck)
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.07, 0.12)
        p = Vector((math.cos(a) * r * 0.7, math.sin(a) * r * 0.7, 1.32))
        top = Vector((math.cos(a) * r * 0.4, math.sin(a) * r * 0.4, 1.56))
        st.tube("StrawHead", [tuple(p), tuple(Vector((math.cos(a) * r, math.sin(a) * r, 1.45))), tuple(top)],
                [0.005, 0.005, 0.004], straw, ring=3, per=1)
    rope_ring("RopeNeck", (0, 0, 1.33), 0.06, 0.008, k.mat("RopeNeck", (0.58, 0.44, 0.28)))
    face = k.mat("ClothFace", (0.94, 0.92, 0.86))
    k.blob("ClothFace", (0.17, 0.05, 0.15), (0, -0.09, 1.45), face, subdiv=2)
    ink = k.mat("Ink", (0.12, 0.12, 0.14))
    for x in (-0.035, 0.035):  # (a painted face: two eyes, a smile)
        do.ebox("Ink", (0.02, 0.006, 0.008), (x, -0.118, 1.47), ink)
    do.ebox("Ink", (0.05, 0.006, 0.006), (0, -0.118, 1.42), ink)
    hat = k.mat("StrawHat", (0.80, 0.68, 0.42))
    k.lathe("StrawHat", [(0.0, 0.26), (0.08, 0.24), (0.22, 0.13), (0.3, 0.06), (0.31, 0.05), (0.29, 0.055), (0.0, 0.24)],
            (0, 0, 1.38), hat, verts=24)
    for i in range(36):  # (the kasa's woven strands, radial)
        a = i / 36 * math.tau
        strand("StrawHat", (math.cos(a) * 0.05, math.sin(a) * 0.05, 1.625), (math.cos(a) * 0.305, math.sin(a) * 0.305, 1.435), 0.004, hat, 0.0, None)
    indigo = k.mat("ClothKimono", (0.26, 0.32, 0.50), pattern="asanoha")
    k.box("ClothKimono", (0.34, 0.14, 0.5), (0, 0, 1.0), indigo, bevel=0.05, segments=2)
    for sx in (-1, 1):
        k.box("ClothSleeve", (0.36, 0.15, 0.24), (sx * 0.34, 0, 1.08), indigo, bevel=0.05, rot=(0, sx * 0.08, 0), segments=2)
        for i in range(14):
            p = Vector((sx * 0.52, rnd.uniform(-0.05, 0.05), 1.07 + rnd.uniform(-0.06, 0.06)))
            strand("StrawLoose", p, p + Vector((sx * rnd.uniform(0.04, 0.12), rnd.uniform(-0.04, 0.04), rnd.uniform(-0.1, 0.02))), 0.004, loose, 0.01, rnd)
    patch = k.mat("ClothPatch", (0.70, 0.40, 0.30))
    do.ebox("ClothPatch", (0.1, 0.005, 0.09), (0.06, -0.073, 0.95), patch, rot=(0, 0.1, 0))
    do.ebox("ClothBelt", (0.36, 0.15, 0.06), (0, 0, 0.84), k.mat("RopeBelt", (0.66, 0.54, 0.34)))
    return finish("farm_scarecrow")


# --- the well, the signpost, the debris, the little shrine ----------------------------------------------------------

STONE = (0.62, 0.60, 0.55)


def stone_ring(rnd, name, centre, r, z0, rows, mats, block=(0.22, 0.14)):
    """A round wall of stones one by one, each its own size and shade, rows offset."""
    cx, cy = centre
    for row in range(rows):
        n = max(8, int(math.tau * r / block[0]))
        for i in range(n):
            a = (i + 0.5 * (row % 2)) / n * math.tau + rnd.uniform(-0.03, 0.03)
            w = math.tau * r / n * rnd.uniform(0.85, 0.98)
            h = block[1] * rnd.uniform(0.85, 1.1)
            k.box(name, (w, 0.16, h), (cx + math.cos(a) * r, cy + math.sin(a) * r, z0 + row * block[1] + h / 2),
                  rnd.choice(mats), bevel=0.025, rot=(rnd.uniform(-0.03, 0.03), 0, a + math.pi / 2), segments=1)


def bucket(rnd, loc, r, h, staves, hoop):
    """A wooden bucket of staves with two hoops."""
    x, y, z = loc
    n = 12
    for i in range(n):
        a = i / n * math.tau
        do.ebox("BucketStave", (math.tau * r / n * 0.98, 0.018, h), (x + math.cos(a) * r, y + math.sin(a) * r, z + h / 2),
                rnd.choice(staves), rot=(0, 0, a + math.pi / 2))
    do.ecyl("BucketBottom", r * 0.96, 0.02, (x, y, z + 0.02), staves[0], verts=12)
    for t in (0.2, 0.8):
        do.ecyl("IronHoop", r + 0.012, 0.018, (x, y, z + h * t), hoop, verts=14)


def farm_well():
    """An old well: a ring wall of stones one by one with a capstone ledge, two posts and a little gabled roof of
    planks, a pulley on the beam, a rope down to a wooden bucket on the ledge, moss on the stones' north side."""
    k.reset()
    rnd = random.Random(406)
    stones = shades("StoneWell", STONE, rnd, 5, 0.06)
    stone_ring(rnd, "StoneWell", (0, 0), 0.5, 0.0, 4, stones)
    for i in range(10):  # (the ledge on top)
        a = i / 10 * math.tau
        k.box("StoneLedge", (0.33, 0.2, 0.06), (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.6), rnd.choice(stones), bevel=0.02, rot=(0, 0, a + math.pi / 2), segments=1)
    moss = k.mat("MossStone", (0.36, 0.48, 0.24))
    for i in range(14):
        a = rnd.uniform(0.3, 2.8)
        k.blob("MossStone", (0.08, 0.02, 0.05), (math.cos(a) * 0.59, math.sin(a) * 0.59, rnd.uniform(0.1, 0.5)), moss, rot=(0, 0, a), subdiv=1)
    water = k.mat("WaterWell", (0.16, 0.24, 0.26))
    do.ecyl("WaterWell", 0.42, 0.02, (0, 0, 0.3), water, verts=16)
    posts = shades("PostWell", WOOD_DARK, rnd, 2, 0.04)
    for sx in (-0.62, 0.62):
        plank("PostWell", (0.09, 0.09, 1.95), (sx, 0, 0.975), posts, rnd)
    plank("BeamWell", (1.4, 0.09, 0.09), (0, 0, 1.9), posts, rnd)
    roof = shades("PlankRoof", WOOD_OLD, rnd, 4, 0.05)
    for sy in (-1, 1):
        for i in range(7):
            yy = sy * (0.06 + i * 0.1)
            plank("PlankRoof", (1.62, 0.115, 0.025), (0, yy, 2.25 - abs(yy) * 0.62), roof, rnd, rot=(-sy * 0.55, 0, 0))
    plank("BeamRidge", (1.66, 0.08, 0.08), (0, 0, 2.28), posts, rnd)
    do.ecyl("WoodPulley", 0.07, 0.04, (0, 0, 1.78), posts[0], verts=12, rot=(math.pi / 2, 0, 0))
    rope = k.mat("RopeWell", (0.60, 0.48, 0.32))
    st.tube("RopeWell", [(0.07, 0, 1.78), (0.07, 0, 0.9), (0.07, 0, 0.35)], [0.007, 0.007, 0.007], rope, ring=4, per=1)
    staves = shades("BucketStave", WOOD, rnd, 3, 0.05)
    bucket(rnd, (0.38, -0.38, 0.63), 0.11, 0.18, staves, k.mat("IronHoop", (0.30, 0.29, 0.28)))
    return finish("farm_well")


def farm_signpost():
    """A wooden signpost: a weathered square post with a little roof, two boards pointing the ways (pegged on, worn at
    the edges), a stone at its foot."""
    k.reset()
    rnd = random.Random(407)
    wood = shades("PostSign", WOOD_OLD, rnd, 3, 0.05)
    plank("PostSign", (0.1, 0.1, 1.6), (0, 0, 0.8), wood, rnd)
    roof = shades("PlankRoof", WOOD_DARK, rnd, 2, 0.04)
    for sy in (-1, 1):
        plank("PlankRoof", (0.3, 0.16, 0.02), (0, sy * 0.06, 1.66), roof, rnd, rot=(-sy * 0.5, 0, 0))
    boards = shades("BoardSign", (0.70, 0.56, 0.38), rnd, 2, 0.04)
    for (x, z, yaw) in ((0.3, 1.32, 0.0), (-0.28, 1.12, 0.0)):
        plank("BoardSign", (0.6, 0.025, 0.15), (x, -0.065, z), boards, rnd)
        for dx in (-0.08, 0.08):
            do.ecyl("WoodPeg", 0.012, 0.03, (x * 0.2 + dx * 0.3, -0.085, z), wood[0], verts=6, rot=(math.pi / 2, 0, 0))
    ink = k.mat("InkSign", (0.16, 0.14, 0.14))
    for (x, z) in ((0.3, 1.32), (-0.28, 1.12)):  # (brush strokes on the boards)
        for j in range(4):
            do.ebox("InkSign", (0.05, 0.004, 0.012 + 0.04 * rnd.random()), (x - 0.14 + j * 0.09, -0.08, z), ink)
    k.blob("StoneFoot", (0.3, 0.24, 0.14), (0.05, 0.02, 0.04), k.mat("StoneFoot", STONE), subdiv=2)
    return finish("farm_signpost")


def farm_debris_a():
    """Debris to clear from a new field: an old stump with its roots and rings, a fallen branch with twigs, a
    weathered rock, and weeds coming up round them."""
    k.reset()
    rnd = random.Random(408)
    bark = k.mat("LogBark", BARK)
    end = k.mat("LogEnd", (0.72, 0.58, 0.42))
    do.ecyl("LogStump", 0.22, 0.34, (-0.6, 0, 0.17), bark, verts=12, r2=0.26)
    do.ecyl("LogEnd", 0.2, 0.01, (-0.6, 0, 0.345), end, verts=12)
    for i in range(6):  # (roots spreading)
        a = i / 6 * math.tau + rnd.uniform(-0.2, 0.2)
        st.tube("LogRoot", [(-0.6 + math.cos(a) * 0.18, math.sin(a) * 0.18, 0.12), (-0.6 + math.cos(a) * 0.32, math.sin(a) * 0.32, 0.04),
                            (-0.6 + math.cos(a) * 0.48, math.sin(a) * 0.48, -0.01)], [0.06, 0.04, 0.015], bark, ring=6, per=2)
    branch = [(0.3, -0.1, 0.05), (0.75, 0.0, 0.07), (1.25, 0.12, 0.05), (1.6, 0.2, 0.04)]
    st.tube("LogBranch", branch, [0.07, 0.055, 0.04, 0.025], bark, ring=7, per=3)
    for i in range(7):  # (its twigs)
        t = rnd.uniform(0.2, 0.95)
        p = Vector(branch[0]).lerp(Vector(branch[-1]), t)
        q = p + Vector((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.25, 0.25), rnd.uniform(0.05, 0.2)))
        st.tube("LogTwig", [tuple(p), tuple(p.lerp(q, 0.5) + Vector((0, 0, 0.03))), tuple(q)], [0.015, 0.01, 0.005], bark, ring=4, per=2)
    rock = k.mat("StoneRock", (0.56, 0.55, 0.50))
    k.blob("StoneRock", (0.42, 0.34, 0.28), (0.4, 0.28, 0.1), rock, rot=(0.1, 0.2, 0.4), subdiv=2)
    k.blob("StoneRock", (0.2, 0.17, 0.12), (0.62, 0.42, 0.05), rock, rot=(0.2, 0.1, 1.2), subdiv=2)
    weeds = []
    for i in range(16):
        base = Vector((rnd.uniform(-1.0, 1.4), rnd.uniform(-0.35, 0.35), 0.0))
        top = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), rnd.uniform(0.12, 0.32)))
        weeds.append((base, base.lerp(top, 0.5), top))
    st.leaves("WeedLeaves", weeds, st.GREEN, rnd, 6, 0.09, "leafatlas_willow", (0, 3), droop=0.3, along=(0.1, 1.0),
              frame=(Vector((0.2, 0, 0.1)), 1.2))
    return finish("farm_debris_a", vertex_colours=True)


def farm_hokora():
    """A roadside hokora: a base of cut stone blocks, a small wooden shrine with a lattice front and a copper-green
    roof of tiles, a little red torii in front, two stone foxes on plinths, an offering cup and a sake bottle."""
    k.reset()
    rnd = random.Random(409)
    stones = shades("StoneBase", STONE, rnd, 4, 0.05)
    for row in range(2):
        for i in range(3):
            x = -0.3 + i * 0.3 + (0.15 if row else 0) - (0.15 if row and i == 2 else 0)
            k.box("StoneBase", (0.29, 0.5, 0.14), (x if i < 2 or not row else 0.15, 0.1, 0.07 + row * 0.14), rnd.choice(stones), bevel=0.02, segments=1)
    wood = shades("WoodShrine", (0.58, 0.42, 0.28), rnd, 2, 0.04)
    do.ebox("WoodShrine", (0.4, 0.34, 0.34), (0, 0.12, 0.45), wood[0], bevel=0.01)
    for i in range(6):  # (the lattice front)
        do.ebox("WoodLattice", (0.012, 0.012, 0.3), (-0.15 + i * 0.06, -0.06, 0.45), wood[1])
    for j in range(4):
        do.ebox("WoodLattice", (0.36, 0.012, 0.012), (0, -0.06, 0.33 + j * 0.08), wood[1])
    tile = k.mat("TileRoof", (0.42, 0.58, 0.52))
    for sy in (-1, 1):
        for i in range(6):
            do.ebox("TileRoof", (0.58, 0.075, 0.025), (0, 0.12 + sy * (0.04 + i * 0.05), 0.72 - i * 0.03), tile, rot=(-sy * 0.55, 0, 0))
    do.ebox("TileRidge", (0.62, 0.06, 0.06), (0, 0.12, 0.74), tile)
    red = k.mat("WoodTorii", (0.80, 0.24, 0.18))
    for sx in (-0.2, 0.2):
        do.ecyl("WoodTorii", 0.03, 0.62, (sx, -0.55, 0.31), red, verts=10)
    do.ebox("WoodToriiBeam", (0.62, 0.07, 0.05), (0, -0.55, 0.64), k.mat("WoodToriiTop", (0.16, 0.14, 0.14)), rot=(0, 0, 0))
    do.ebox("WoodTorii", (0.5, 0.05, 0.04), (0, -0.55, 0.54), red)
    fox = k.mat("StoneFox", (0.84, 0.82, 0.76))
    for sx in (-0.34, 0.34):  # (two small stone foxes on plinths)
        k.box("StonePlinth", (0.13, 0.13, 0.1), (sx, -0.2, 0.05), stones[0], bevel=0.015, segments=1)
        k.blob("StoneFox", (0.08, 0.12, 0.11), (sx, -0.2, 0.15), fox, subdiv=2)
        k.blob("StoneFox", (0.07, 0.07, 0.07), (sx, -0.24, 0.24), fox, subdiv=2)
        for ex in (-0.02, 0.02):
            k.blob("StoneFox", (0.018, 0.018, 0.04), (sx + ex, -0.24, 0.29), fox, subdiv=1)
        k.blob("ClothBib", (0.075, 0.05, 0.035), (sx, -0.27, 0.19), k.mat("ClothBib", (0.82, 0.22, 0.18)), subdiv=1)
    do.ecyl("Cup", 0.03, 0.03, (-0.08, -0.1, 0.3), k.mat("Ceramic", (0.94, 0.92, 0.86)), verts=10)
    k.lathe("Ceramic", [(0, 0), (0.035, 0), (0.04, 0.06), (0.018, 0.11), (0.012, 0.14), (0, 0.14)], (0.1, -0.1, 0.28), k.mat("CeramicBottle", (0.94, 0.92, 0.86)), verts=10)
    return finish("farm_hokora")


# --- D204: the rest of the farm and the nature pieces ---------------------------------------------------------------

def rock(name, size, loc, mat, rnd, yaw=None, sink=0.25, detail=2):
    """A natural stone: an icosphere pushed in and out by noise (flat faces, sharp-ish edges, never a smooth blob),
    its bottom sunk into the ground."""
    import bmesh
    from mathutils import noise
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
    seed = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), rnd.uniform(0, 50)))
    for v in bm.verts:
        n = noise.noise(v.co * 1.3 + seed) * 0.28 + noise.noise(v.co * 3.1 + seed) * 0.1
        v.co *= 1.0 + n
        v.co.z = max(v.co.z, -0.6)  # (a flat bottom)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for f in me.polygons:
        f.use_smooth = False
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    obj.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    obj.rotation_euler = (rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), rnd.uniform(0, math.tau) if yaw is None else yaw)
    obj.location = (loc[0], loc[1], loc[2] + size[2] / 2 * (1.0 - sink))
    obj.data.materials.append(mat)
    return obj


STONES = (0.60, 0.59, 0.55)
MOSS = (0.38, 0.50, 0.25)


def moss_on(rnd, centre, r, h, mat, n=6):
    """Moss patches on a stone's top and north side."""
    for i in range(n):
        a = rnd.uniform(0.2, 2.9)
        p = (centre[0] + math.cos(a) * r * 0.6, centre[1] + math.sin(a) * r * 0.6, centre[2] + h * rnd.uniform(0.55, 0.95))
        k.blob("MossStone", (r * rnd.uniform(0.25, 0.45), r * rnd.uniform(0.2, 0.35), 0.015), p, mat, rot=(0, 0, a), subdiv=1)


def nature_rocks_a():
    """A group of field rocks: one big weathered stone, two smaller ones leaning on it, pebbles round them, moss on
    the shady sides, grass coming up between."""
    k.reset()
    rnd = random.Random(410)
    mats = shades("StoneRock", STONES, rnd, 4, 0.06)
    rock("StoneRock", (0.95, 0.75, 0.62), (0.05, 0.12, 0), rnd.choice(mats), rnd)
    rock("StoneRock", (0.48, 0.4, 0.34), (-0.48, -0.08, 0), rnd.choice(mats), rnd)
    rock("StoneRock", (0.36, 0.32, 0.24), (0.62, -0.12, 0), rnd.choice(mats), rnd)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(0.5, 0.8)
        s = rnd.uniform(0.06, 0.13)
        rock("StonePebble", (s, s * 0.8, s * 0.6), (math.cos(a) * rr, math.sin(a) * rr * 0.7, 0), rnd.choice(mats), rnd, detail=1)
    grass = []
    for i in range(12):
        base = Vector((rnd.uniform(-0.7, 0.8), rnd.uniform(-0.35, 0.5), 0.0))
        grass.append((base, base + Vector((0, 0, 0.06)), base + Vector((rnd.uniform(-0.04, 0.04), rnd.uniform(-0.04, 0.04), rnd.uniform(0.12, 0.25)))))
    st.leaves("GrassBlades", grass, st.GREEN, rnd, 5, 0.07, "leafatlas_willow", (0, 3), droop=-0.6, along=(0.1, 1.0),
              frame=(Vector((0, 0, 0.1)), 0.9))
    return finish("nature_rocks_a", vertex_colours=True)


def border_stones_a():
    """A border of rounded river stones set in a line along a bed or path, each its own size and tilt."""
    k.reset()
    rnd = random.Random(411)
    mats = shades("StoneBorder", STONES, rnd, 4, 0.07)
    x = -0.92
    while x < 0.92:
        s = rnd.uniform(0.13, 0.2)
        rock("StoneBorder", (s, s * rnd.uniform(0.75, 0.95), s * rnd.uniform(0.6, 0.85)), (x + s / 2, rnd.uniform(-0.02, 0.02), 0),
             rnd.choice(mats), rnd, sink=0.35, detail=2)
        x += s * rnd.uniform(0.85, 1.0)
    return finish("border_stones_a")


def stepping_stones_a():
    """Stepping stones across the lawn (tobi-ishi): flat-topped natural stones of different sizes set low, a little
    moss at their edges, grass between."""
    k.reset()
    rnd = random.Random(412)
    mats = shades("StoneStep", STONES, rnd, 4, 0.06)
    moss = k.mat("MossStone", MOSS)
    pts = [(-1.1, 0.25), (-0.55, -0.15), (0.0, 0.3), (0.55, -0.1), (1.1, 0.35)]
    for (x, y) in pts:
        s = rnd.uniform(0.36, 0.5)
        o = rock("StoneStep", (s, s * rnd.uniform(0.75, 0.95), 0.14), (x, y, 0), rnd.choice(mats), rnd, sink=0.45, detail=2)
        for v in o.data.vertices:  # (a walked flat top)
            v.co.z = min(v.co.z, 0.55)
        for j in range(3):
            a = rnd.uniform(0, math.tau)
            k.blob("MossStone", (0.06, 0.04, 0.012), (x + math.cos(a) * s * 0.45, y + math.sin(a) * s * 0.4, 0.03), moss, rot=(0, 0, a), subdiv=1)
    return finish("stepping_stones_a")


def farm_terrace_wall_a():
    """A dry-stone terrace wall (ishigaki) holding up a field: fitted stones of all sizes laid in courses, smaller
    chinking stones between, grass and moss along its top."""
    k.reset()
    rnd = random.Random(413)
    mats = shades("StoneWall", STONES, rnd, 5, 0.06)
    for row in range(4):
        x = -2.0 + rnd.uniform(0, 0.15)
        z = row * 0.15
        while x < 2.0:
            w = rnd.uniform(0.22, 0.42)
            h = rnd.uniform(0.13, 0.18)
            rock("StoneWall", (w, 0.42, h), (x + w / 2, rnd.uniform(-0.02, 0.02), z), rnd.choice(mats), rnd, sink=0.0, yaw=rnd.uniform(-0.08, 0.08))
            x += w * 0.92
    moss = k.mat("MossStone", MOSS)
    for i in range(16):
        k.blob("MossStone", (rnd.uniform(0.1, 0.25), 0.18, 0.03), (rnd.uniform(-1.9, 1.9), rnd.uniform(-0.05, 0.1), 0.63), moss, subdiv=1)
    grass = []
    for i in range(24):
        base = Vector((rnd.uniform(-1.95, 1.95), rnd.uniform(-0.1, 0.15), 0.6))
        grass.append((base, base + Vector((0, 0, 0.05)), base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.08, 0.0), rnd.uniform(0.1, 0.22)))))
    st.leaves("GrassBlades", grass, st.GREEN, rnd, 5, 0.07, "leafatlas_willow", (0, 3), droop=-0.4, along=(0.1, 1.0),
              frame=(Vector((0, 0, 0.7)), 2.0))
    return finish("farm_terrace_wall_a", vertex_colours=True)


def seedling_rows(rnd, x0, x1, y0, y1, step, z, mat, height=(0.18, 0.3)):
    """Rice seedlings planted in rows: each hill a little bunch of thin blades."""
    out = []
    x = x0
    while x <= x1:
        y = y0
        while y <= y1:
            base = Vector((x + rnd.uniform(-0.02, 0.02), y + rnd.uniform(-0.02, 0.02), z))
            for b in range(5):
                a = rnd.uniform(0, math.tau)
                h = rnd.uniform(*height)
                tip = base + Vector((math.cos(a) * h * 0.25, math.sin(a) * h * 0.25, h))
                st.tube("RiceSeedling", [tuple(base), tuple(base.lerp(tip, 0.5) + Vector((0, 0, 0.01))), tuple(tip)], [0.004, 0.003, 0.001], mat, ring=3, per=1)
            y += step
        x += step


def farm_paddy_a():
    """A small rice paddy: a still sheet of water over mud, a raised earth bund round it with grass on top, rows of
    young rice seedlings standing in the water."""
    k.reset()
    rnd = random.Random(414)
    k.box("WaterPaddy", (3.0, 1.8, 0.02), (0.15, 0, 0.12), k.mat("WaterPaddy", (0.40, 0.48, 0.42)), bevel=0.0, segments=1)
    k.box("SoilMud", (3.0, 1.8, 0.1), (0.15, 0, 0.05), k.mat("SoilMud", (0.36, 0.28, 0.20)), bevel=0.0, segments=1)
    soil = k.mat("SoilBund", (0.44, 0.34, 0.24))
    for (sx, sy, w, d) in ((0.15, -1.0, 3.4, 0.2), (0.15, 1.0, 3.4, 0.2), (-1.55, 0, 0.2, 2.2), (1.85, 0, 0.2, 2.2)):
        k.box("SoilBund", (w, d, 0.22), (sx, sy, 0.11), soil, bevel=0.06, segments=2)
    seedling_rows(rnd, -1.2, 1.5, -0.7, 0.7, 0.24, 0.12, k.mat("RiceSeedling", (0.46, 0.66, 0.26)))
    grass = []
    for i in range(40):
        side = rnd.choice(((0, -1.0), (0, 1.0)))
        base = Vector((rnd.uniform(-1.5, 1.8), side[1] + rnd.uniform(-0.06, 0.06), 0.22))
        grass.append((base, base + Vector((0, 0, 0.04)), base + Vector((rnd.uniform(-0.04, 0.04), rnd.uniform(-0.04, 0.04), rnd.uniform(0.08, 0.16)))))
    st.leaves("GrassBlades", grass, st.GREEN, rnd, 4, 0.06, "leafatlas_willow", (0, 3), droop=-0.4, along=(0.1, 1.0),
              frame=(Vector((0.15, 0, 0.3)), 2.0))
    # polish-01 item 20 (the owner: "rice plots are too big and overlap"): the whole paddy at 76%, centred (2.6 x 1.7 m
    # with its bunds, inside the 2.9 x 1.9 m spacing: a path of grass between neighbours)
    import bpy
    from mathutils import Matrix
    shrink = Matrix.Scale(0.76, 4) @ Matrix.Translation(Vector((-0.15, 0, 0)))
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.transform(o.matrix_world)
            o.matrix_world = Matrix.Identity(4)
            o.data.transform(shrink)
    return finish("farm_paddy_a", vertex_colours=True)


def orchard_plot_a():
    """An orchard plot: a low mound of dark tilled soil ringed by fieldstones one by one, a mulch of straw on it,
    clover and grass round its edge."""
    k.reset()
    rnd = random.Random(415)
    k.lathe("SoilMound", [(0.0, 0.0), (0.98, 0.0), (0.9, 0.08), (0.6, 0.16), (0.0, 0.2)], (0, 0, 0), k.mat("SoilMound", (0.34, 0.26, 0.19)), verts=28)
    mats = shades("StoneRing", STONES, rnd, 4, 0.06)
    n = 16
    for i in range(n):
        a = i / n * math.tau + rnd.uniform(-0.05, 0.05)
        s = rnd.uniform(0.16, 0.24)
        rock("StoneRing", (s, s * 0.8, s * 0.6), (math.cos(a) * 0.98, math.sin(a) * 0.98, 0), rnd.choice(mats), rnd, sink=0.35)
    straw = k.mat("StrawMulch", (0.78, 0.66, 0.42))
    for i in range(70):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.15, 0.7)
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0.2 - r * 0.07))
        strand("StrawMulch", p, p + Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), 0.004)), 0.003, straw, 0.0, rnd)
    return finish("orchard_plot_a")


def nature_tea_row_a():
    """A row of clipped tea bushes (as on a tea hillside): a long rounded hedge of small glossy leaves, the new light
    green flush on top, the woody stems showing underneath."""
    k.reset()
    rnd = random.Random(416)
    bark = k.mat("LogBark", BARK)
    for i in range(14):
        x = -1.75 + i * 0.27
        st.tube("TeaStem", [(x, rnd.uniform(-0.1, 0.1), 0.08), (x + rnd.uniform(-0.08, 0.08), rnd.uniform(-0.2, 0.2), 0.35),
                            (x + rnd.uniform(-0.1, 0.1), rnd.uniform(-0.35, 0.35), 0.6)], [0.03, 0.02, 0.01], bark, ring=5, per=2)
    tw = []
    for i in range(1000):  # (a dense clipped mound: leaves all over its surface)
        x = rnd.uniform(-1.85, 1.85)
        a = rnd.uniform(-1.5, 1.5)  # (round the top of the row)
        ry, rz = 0.55, 0.5
        tip = Vector((x, math.sin(a) * ry * rnd.uniform(0.92, 1.0), 0.32 + math.cos(a) * rz * rnd.uniform(0.92, 1.0)))
        inner = Vector((x, tip.y * 0.6, 0.32 + (tip.z - 0.32) * 0.6))
        tw.append((inner, inner.lerp(tip, 0.6), tip))
    k.box("TeaShade", (3.6, 0.8, 0.5), (0, 0, 0.42), k.mat("TeaShade", (0.10, 0.22, 0.12)), bevel=0.2, segments=3)
    st.leaves("TeaLeaves", tw, st.DEEP_GREEN, rnd, 4, 0.085, cells=(1, 1, 0), droop=0.0, frame=(Vector((0, 0, 0.35)), 0.6))
    flush = [t for t in tw if t[2].z > 0.74]
    st.leaves("TeaFlush", flush, st.GREEN, rnd, 2, 0.06, cells=(1, 1, 0), droop=-0.2, frame=(Vector((0, 0, 0.35)), 0.6))
    return finish("nature_tea_row_a", vertex_colours=True)


def duck_a():
    """A mallard on the water: a streamlined body (lathe-turned, upswept tail), the drake's green head and white
    collar, chestnut breast, grey flanks, a blue-violet wing patch, a yellow bill."""
    k.reset()
    rnd = random.Random(417)
    grey = k.mat("FeatherGrey", (0.68, 0.68, 0.64))
    k.lathe("FeatherGrey", [(0.0, -0.13), (0.05, -0.12), (0.085, -0.06), (0.095, 0.02), (0.08, 0.1), (0.05, 0.16), (0.02, 0.2), (0.0, 0.22)],
            (0.0, 0, 0.07), grey, verts=18)
    body = [o for o in bpy.data.objects if o.type == "MESH"][-1]
    body.rotation_euler = (0, math.pi / 2 - 0.08, 0)
    body.scale = (1.0, 1.0, 0.75)
    k.blob("FeatherChest", (0.13, 0.16, 0.1), (0.12, 0, 0.09), k.mat("FeatherChest", (0.48, 0.28, 0.20)), subdiv=2)
    k.blob("FeatherTail", (0.07, 0.07, 0.03), (-0.2, 0, 0.11), k.mat("FeatherTail", (0.16, 0.16, 0.18)), rot=(0, -0.4, 0), subdiv=2)
    for sy in (-1, 1):
        k.blob("FeatherWing", (0.17, 0.02, 0.06), (-0.03, sy * 0.075, 0.1), k.mat("FeatherWing", (0.50, 0.46, 0.40)), rot=(0, -0.08, 0), subdiv=2)
        k.blob("FeatherSpeculum", (0.05, 0.022, 0.018), (-0.05, sy * 0.078, 0.085), k.mat("FeatherSpeculum", (0.30, 0.30, 0.62)), subdiv=1)
    k.cyl = getattr(k, "cyl")
    do.ecyl("FeatherCollar", 0.032, 0.012, (0.16, 0, 0.165), k.mat("FeatherCollar", (0.95, 0.95, 0.92)), verts=12, rot=(0, -0.5, 0))
    do.ecyl("FeatherNeck", 0.03, 0.07, (0.17, 0, 0.19), k.mat("FeatherHead", (0.10, 0.36, 0.22)), verts=10, rot=(0, -0.4, 0))
    k.blob("FeatherHead", (0.075, 0.06, 0.07), (0.19, 0, 0.24), k.mat("FeatherHead", (0.10, 0.36, 0.22)), subdiv=2)
    k.blob("Bill", (0.06, 0.03, 0.014), (0.245, 0, 0.23), k.mat("Bill", (0.88, 0.76, 0.24)), rot=(0, 0.15, 0), subdiv=1)
    for sy in (-1, 1):
        k.blob("Eye", (0.012, 0.008, 0.012), (0.21, sy * 0.028, 0.25), k.mat("Eye", (0.08, 0.06, 0.05)), subdiv=1)
    return finish("duck_a")


def weed_clump(name, seed, reeds):
    """Water weeds at a bank: sedge and reed blades rising from the water, bending over at the tips, some flower
    spikes (cattail heads on the reeds)."""
    k.reset()
    rnd = random.Random(seed)
    blades = []
    for i in range(28):
        base = Vector((rnd.uniform(-0.35, 0.35), rnd.uniform(-0.2, 0.25), 0.0))
        h = rnd.uniform(0.35, 0.7)
        lean = Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), 0))
        blades.append((base, base + lean * 0.3 + Vector((0, 0, h * 0.5)), base + lean + Vector((0, 0, h))))
    st.leaves("ReedBlades", blades, st.GREEN, rnd, 3, 0.22, "leafatlas_iris", (2, 3), droop=-1.2, along=(0.0, 0.4),
              frame=(Vector((0, 0, 0.3)), 0.5))
    if reeds:
        stem = k.mat("ReedStem", (0.46, 0.56, 0.30))
        head = k.mat("ReedHead", (0.42, 0.28, 0.18))
        for i in range(5):
            base = Vector((rnd.uniform(-0.25, 0.25), rnd.uniform(-0.12, 0.15), 0.0))
            top = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), rnd.uniform(0.6, 0.8)))
            st.tube("ReedStem", [tuple(base), tuple(base.lerp(top, 0.5)), tuple(top)], [0.005, 0.004, 0.003], stem, ring=4, per=1)
            do.ecyl("ReedHead", 0.014, 0.09, tuple(top - Vector((0, 0, 0.08))), head, verts=8)
    return finish(name, vertex_colours=True)


def weed_clump_a():
    return weed_clump("weed_clump_a", 418, True)


def weed_clump_b():
    return weed_clump("weed_clump_b", 419, False)


def planter_wood_a():
    """A wooden planter box of boards with corner posts, full of real flowers: marigolds, pink cosmos and a trailing
    green spilling over the front edge."""
    k.reset()
    rnd = random.Random(420)
    planks = shades("PlankBox", WOOD, rnd, 3, 0.05)
    for sy in (-1, 1):
        for j in range(2):
            plank("PlankBox", (1.0, 0.025, 0.13), (0, sy * 0.2, 0.08 + j * 0.135), planks, rnd)
    for sx in (-1, 1):
        for j in range(2):
            plank("PlankBox", (0.025, 0.4, 0.13), (sx * 0.5, 0, 0.08 + j * 0.135), planks, rnd)
        for sy in (-1, 1):
            plank("PostBox", (0.05, 0.05, 0.3), (sx * 0.49, sy * 0.19, 0.15), planks, rnd)
    k.box("SoilBox", (0.96, 0.36, 0.04), (0, 0, 0.26), k.mat("SoilBox", (0.30, 0.22, 0.16)), bevel=0.0, segments=1)
    stem = k.mat("Stem", (0.36, 0.52, 0.24))
    stems, leaves = [], []
    for i in range(22):
        base = Vector((rnd.uniform(-0.42, 0.42), rnd.uniform(-0.14, 0.14), 0.27))
        top = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), rnd.uniform(0.18, 0.45)))
        t = do._stem("FlowerStem", base, top, 0.006, stem, 0.04, rnd)
        stems.append(t)
        leaves.append((t[0], t[0].lerp(t[2], 0.35), t[0].lerp(t[2], 0.6)))
    st.leaves("FlowerLeaves", leaves, st.GREEN, rnd, 5, 0.06, cells=(0, 2), droop=0.2, frame=(Vector((0, 0, 0.4)), 0.6))
    st.leaves("Flowers", stems, do.FLOWER_SHADE, rnd, 1, 0.1, "leafatlas_cosmos", (0, 1, 2, 3), droop=-0.6, along=(0.97, 1.0),
              lift=0.2, frame=(Vector((0, 0, 0.5)), 0.6))
    trail = []
    for i in range(10):
        base = Vector((rnd.uniform(-0.4, 0.4), -0.16, 0.28))
        trail.append((base, base + Vector((0, -0.08, 0.02)), base + Vector((rnd.uniform(-0.05, 0.05), -0.12, -0.12))))
    st.leaves("TrailLeaves", trail, st.GREEN, rnd, 6, 0.05, cells=(0, 2), droop=0.6, frame=(Vector((0, -0.2, 0.2)), 0.5))
    return finish("planter_wood_a", vertex_colours=True)


def pot_plant_a():
    """A bonsai pine in a shallow blue glazed tray on a low wooden stand: a twisting trunk, its branches carrying flat
    pads of needles, moss on the soil."""
    k.reset()
    rnd = random.Random(421)
    wood = shades("WoodStand", WOOD_DARK, rnd, 2, 0.03)
    do.ebox("WoodStand", (0.62, 0.36, 0.04), (0, 0, 0.18), wood[0], bevel=0.008)
    for sx in (-0.27, 0.27):
        for sy in (-0.14, 0.14):
            do.ebox("WoodStand", (0.04, 0.04, 0.16), (sx, sy, 0.08), wood[1])
    glaze = k.mat("GlazeTray", (0.28, 0.42, 0.62))
    k.lathe("GlazeTray", [(0.0, 0.0), (0.22, 0.0), (0.25, 0.07), (0.26, 0.08), (0.0, 0.08)], (0, 0, 0.2), glaze, verts=20)
    k.blob("MossSoil", (0.44, 0.24, 0.03), (0, 0, 0.285), k.mat("MossSoil", MOSS), subdiv=2)
    bark = k.mat("LogBark", (0.40, 0.30, 0.24))
    trunk = [(0, 0, 0.28), (0.06, 0, 0.4), (-0.04, 0.02, 0.52), (0.05, 0, 0.64), (0.0, 0.0, 0.74)]
    st.tube("BonsaiTrunk", trunk, [0.04, 0.032, 0.026, 0.018, 0.01], bark, ring=7, per=3)
    pads = []
    for (x, y, z, r) in ((0.2, 0.02, 0.5, 0.14), (-0.18, -0.02, 0.6, 0.13), (0.12, 0.0, 0.7, 0.11), (0.0, 0.0, 0.8, 0.1)):
        st.tube("BonsaiBranch", [(x * 0.2, y, z - 0.06), (x * 0.6, y, z - 0.02), (x, y, z)], [0.014, 0.01, 0.006], bark, ring=5, per=2)
        for j in range(26):
            a = rnd.uniform(0, math.tau)
            rr = r * math.sqrt(rnd.random())
            tip = Vector((x + math.cos(a) * rr, y + math.sin(a) * rr * 0.8, z + rnd.uniform(0.0, 0.04)))
            pads.append((Vector((x, y, z)), Vector((x, y, z)).lerp(tip, 0.6), tip))
    st.leaves("PineNeedles", pads, st.DEEP_GREEN, rnd, 3, 0.05, "leafatlas_needle", (0, 1, 2, 3), droop=-0.1, frame=(Vector((0, 0, 0.6)), 0.35))
    return finish("pot_plant_a", vertex_colours=True)


# --- D205: the town's props ------------------------------------------------------------------------------------------

IRON = (0.30, 0.29, 0.28)
RED_LACQUER = (0.74, 0.20, 0.16)
PAPER = (0.96, 0.92, 0.82)


def barrel(rnd, loc, r, h, staves, hoop, lying=False, lid=None, n=14):
    """A coopered barrel: staves bulging a little at the middle, iron hoops, a lid of boards."""
    x, y, z = loc
    for i in range(n):
        a = i / n * math.tau
        w = math.tau * r / n * 1.02
        if lying:
            k.lathe("BarrelStave", [(r * 0.9, -h / 2), (r, 0.0), (r * 0.9, h / 2)], (x, y, z), rnd.choice(staves), verts=n) if i == 0 else None
            break
        prof = [(0.0, 0.0)]
        do.ebox("BarrelStave", (w, 0.022, h), (x + math.cos(a) * r * 0.96, y + math.sin(a) * r * 0.96, z + h / 2), rnd.choice(staves),
                rot=(0, 0, a + math.pi / 2))
    if lying:
        obj = [o for o in bpy.data.objects if o.type == "MESH"][-1]
        obj.rotation_euler = (math.pi / 2, 0, 0)
        for t in (-0.38, 0.0, 0.38):
            o = do.ecyl("IronHoop", r * (0.93 if t else 1.01) + 0.006, 0.03, (x, y + t * h, z), hoop, verts=n + 2, rot=(math.pi / 2, 0, 0))
        do.ecyl("BarrelLid", r * 0.88, 0.01, (x, y - h / 2, z), lid or staves[0], verts=n, rot=(math.pi / 2, 0, 0))
        return
    for t in (0.12, 0.5, 0.88):
        do.ecyl("IronHoop", r + 0.008, 0.03, (x, y, z + h * t), hoop, verts=n + 2)
    do.ecyl("BarrelLid", r * 0.94, 0.02, (x, y, z + h - 0.025), lid or staves[0], verts=n)


def crate(rnd, loc, size, slats, yaw=0.0, goods=None):
    """A crate of slats with gaps, corner battens, goods showing over its rim."""
    x, y, z = loc
    w, d, h = size
    c, sn = math.cos(yaw), math.sin(yaw)
    P = lambda dx, dy, dz: (x + dx * c - dy * sn, y + dx * sn + dy * c, z + dz)
    rows = 3
    for j in range(rows):
        zz = (j + 0.5) * h / rows
        for sy in (-1, 1):
            plank("PlankCrate", (w, 0.016, h / rows * 0.78), P(0, sy * d / 2, zz), slats, rnd, rot=(0, 0, yaw))
        for sx in (-1, 1):
            plank("PlankCrate", (0.016, d, h / rows * 0.78), P(sx * w / 2, 0, zz), slats, rnd, rot=(0, 0, yaw))
    for sx in (-1, 1):
        for sy in (-1, 1):
            plank("PostCrate", (0.03, 0.03, h), P(sx * (w / 2 - 0.015), sy * (d / 2 - 0.015), h / 2), slats, rnd, rot=(0, 0, yaw))
    plank("PlankCrate", (w, d, 0.015), P(0, 0, 0.01), slats, rnd, rot=(0, 0, yaw))
    if goods:
        mat, r = goods
        for i in range(min(10, int(w * d / (r * r * 6.0)))):
            p = P(rnd.uniform(-w / 2 + r, w / 2 - r), rnd.uniform(-d / 2 + r, d / 2 - r), h - r * 0.6 + rnd.uniform(0, r * 0.4))
            k.blob("FoodGoods", (r * 2 * rnd.uniform(0.85, 1.1),) * 2 + (r * 1.8,), p, mat, rot=(0, 0, rnd.uniform(0, 3)), subdiv=2)


def chochin(rnd, loc, r, h, paper, frame_mat, glow_text=None):
    """A paper lantern (chochin): a ribbed paper body of many bamboo rings (lathe with ridges), black lacquer caps."""
    x, y, z = loc
    prof = []
    n = 14
    for i in range(n + 1):
        t = i / n
        rr = r * math.sin(math.pi * (0.12 + 0.76 * t)) * (1.0 if i % 2 else 0.97)
        prof.append((rr, -h / 2 + t * h))
    k.lathe("PaperLantern", [(0.0, -h / 2)] + prof + [(0.0, h / 2)], (x, y, z), paper, verts=16)
    for sz in (-1, 1):
        do.ecyl("LacquerCap", r * 0.55, 0.035, (x, y, z + sz * (h / 2 + 0.01)), frame_mat, verts=14)


def bench_wood_a():
    """A plain wooden bench: a seat of two thick boards on through-tenoned legs with a stretcher, the edges worn."""
    k.reset()
    rnd = random.Random(430)
    wood = shades("PlankBench", WOOD, rnd, 3, 0.05)
    for yy in (-0.095, 0.095):
        plank("PlankBench", (1.5, 0.18, 0.05), (0, yy, 0.43), wood, rnd)
    for sx in (-0.6, 0.6):
        plank("PostBench", (0.06, 0.34, 0.38), (sx, 0, 0.2), wood, rnd)
        plank("PostBench", (0.08, 0.04, 0.06), (sx, 0, 0.455), wood, rnd)  # (the tenon through the seat)
    plank("BeamBench", (1.2, 0.05, 0.05), (0, 0, 0.12), wood, rnd)
    return finish("bench_wood_a")


def bench_stone_a():
    """A stone garden bench: a rough-cut slab on two stone blocks, its edges chipped, lichen spots."""
    k.reset()
    rnd = random.Random(431)
    mats = shades("StoneBench", STONES, rnd, 3, 0.05)
    o = rock("StoneBench", (1.36, 0.44, 0.14), (0, 0, 0.36), mats[0], rnd, yaw=0.0, sink=0.0, detail=3)
    for sx in (-0.45, 0.45):
        rock("StoneBench", (0.3, 0.34, 0.38), (sx, 0, 0.0), rnd.choice(mats), rnd, yaw=rnd.uniform(-0.1, 0.1), sink=0.0)
    lichen = k.mat("Lichen", (0.72, 0.74, 0.56))
    for i in range(8):
        k.blob("Lichen", (0.05, 0.04, 0.006), (rnd.uniform(-0.6, 0.6), rnd.uniform(-0.18, 0.18), 0.5), lichen, subdiv=1)
    return finish("bench_stone_a")


def felt_bench(rnd, x, y, yaw, red, wood):
    """A teahouse bench (shogi) with a red felt cloth (mosen) laid over it, hanging down at the sides."""
    c, s = math.cos(yaw), math.sin(yaw)
    P = lambda dx, dy, dz: (x + dx * c - dy * s, y + dx * s + dy * c, dz)
    for dx in (-0.6, 0.6):
        for dy in (-0.18, 0.18):
            plank("PostBench", (0.05, 0.05, 0.42), P(dx, dy, 0.21), wood, rnd, rot=(0, 0, yaw))
    plank("PlankBench", (1.4, 0.46, 0.04), P(0, 0, 0.44), wood, rnd, rot=(0, 0, yaw))
    do.ebox("ClothFelt", (1.42, 0.5, 0.012), P(0, 0, 0.466), red, rot=(0, 0, yaw))
    for sy in (-1, 1):
        do.ebox("ClothFelt", (1.42, 0.01, 0.1), P(0, sy * 0.25, 0.42), red, rot=(0, 0, yaw))


def bench_felt_a():
    """A teahouse bench under red felt (mosen), a tray with tea and dango on it."""
    k.reset()
    rnd = random.Random(432)
    wood = shades("PlankBench", WOOD_DARK, rnd, 2, 0.04)
    red = k.mat("ClothFelt", (0.78, 0.18, 0.16))
    felt_bench(rnd, 0, 0, 0, red, wood)
    do.ebox("WoodTray", (0.3, 0.2, 0.02), (0.3, 0, 0.485), k.mat("WoodTray", (0.30, 0.20, 0.14)), bevel=0.005)
    do.ecyl("Ceramic", 0.035, 0.06, (0.25, 0, 0.525), k.mat("CeramicCup", (0.70, 0.62, 0.48)), verts=12)
    for j, col in enumerate(((0.96, 0.84, 0.84), (0.95, 0.95, 0.9), (0.62, 0.78, 0.48))):
        k.blob("FoodDango", (0.03, 0.03, 0.03), (0.36 + j * 0.028, 0, 0.51), k.mat(f"FoodDango{j}", col), subdiv=2)
    return finish("bench_felt_a")


def parasol(rnd, loc, r, h, cloth, rib_mat, pole_mat):
    """A big paper parasol (nodate-gasa): a shallow cone of oiled paper over many bamboo ribs, a bamboo pole."""
    x, y, z = loc
    do.ecyl("BambooPole", 0.025, h, (x, y, z + h / 2), pole_mat, verts=8)
    k.lathe("PaperParasol", [(0.0, 0.32), (r * 0.15, 0.3), (r, 0.0), (r * 1.0, -0.01), (0.0, 0.31)], (x, y, z + h - 0.3), cloth, verts=32)
    for i in range(32):
        a = i / 32 * math.tau
        st.tube("BambooRib", [(x, y, z + h - 0.02), (x + math.cos(a) * r * 0.98, y + math.sin(a) * r * 0.98, z + h - 0.315)], [0.005, 0.004], rib_mat, ring=3, per=1)
        st.tube("BambooRib", [(x, y, z + h - 0.75), (x + math.cos(a) * r * 0.5, y + math.sin(a) * r * 0.5, z + h - 0.16)], [0.003, 0.003], rib_mat, ring=3, per=1)


def bench_shogi_red_a():
    """A teahouse corner: a red-felt bench beside a big red paper parasol on a bamboo pole."""
    k.reset()
    rnd = random.Random(433)
    wood = shades("PlankBench", WOOD_DARK, rnd, 2, 0.04)
    felt_bench(rnd, 0, 0, 0, k.mat("ClothFelt", (0.78, 0.18, 0.16)), wood)
    parasol(rnd, (0.95, 0.75, 0), 0.75, 1.95, k.mat("PaperParasol", (0.82, 0.22, 0.18)), k.mat("BambooRib", (0.72, 0.60, 0.40)),
            k.mat("BambooPole", (0.70, 0.62, 0.40)))
    return finish("bench_shogi_red_a")


def barrel_pile_a():
    """Sake barrels (komodaru) and a water barrel: straw-wrapped barrels with rope ties and printed labels, stacked two
    and one, a plain stave barrel beside them."""
    k.reset()
    rnd = random.Random(434)
    staves = shades("BarrelStave", WOOD, rnd, 3, 0.05)
    hoop = k.mat("IronHoop", IRON)
    straw = k.mat("StrawWrap", (0.86, 0.76, 0.52))
    rope = k.mat("RopeTie", (0.62, 0.48, 0.30))
    labels = [k.mat("PaperLabel", c) for c in ((0.86, 0.22, 0.18), (0.16, 0.24, 0.48))]
    for (x, z) in ((-0.28, 0.0), (0.28, 0.0), (0.0, 0.5)):
        k.lathe("StrawWrap", [(0.0, 0.0), (0.22, 0.0), (0.25, 0.08), (0.255, 0.25), (0.25, 0.42), (0.22, 0.5), (0.0, 0.5)], (x, 0, z), straw, verts=18)
        for t in (0.12, 0.38):
            rope_ring("RopeTie", (x, 0, z + t * 1.0 + 0.0), 0.255, 0.008, rope, n=20)
        for i in range(6):  # (the straw's woven texture: vertical strands)
            a = rnd.uniform(-0.9, 0.9) - math.pi / 2
            strand("StrawWrap", (x + math.cos(a) * 0.258, math.sin(a) * 0.258, z + 0.06), (x + math.cos(a) * 0.258, math.sin(a) * 0.258, z + 0.44), 0.004, straw, 0.0, None)
        do.ebox("PaperLabel", (0.2, 0.006, 0.22), (x, -0.257, z + 0.25), rnd.choice(labels))
        ink = k.mat("Ink", (0.08, 0.06, 0.06))
        for j in range(3):
            do.ebox("Ink", (0.025, 0.004, 0.04 + 0.03 * rnd.random()), (x - 0.04 + j * 0.04, -0.262, z + 0.25), ink)
    barrel(rnd, (0.78, 0.0, 0.0), 0.22, 0.62, staves, hoop)
    return finish("barrel_pile_a")


def crate_pile_a():
    """Crates at a stall's side: two slatted crates of vegetables and fruit, a smaller one stacked on them, a rice sack
    leaning against them."""
    k.reset()
    rnd = random.Random(435)
    slats = shades("PlankCrate", (0.74, 0.60, 0.42), rnd, 3, 0.05)
    crate(rnd, (-0.3, 0, 0), (0.58, 0.44, 0.34), slats, 0.03, (k.mat("FoodDaikon", (0.94, 0.92, 0.86)), 0.045))
    crate(rnd, (0.32, 0.02, 0), (0.58, 0.44, 0.34), slats, -0.04, (k.mat("FoodMikan", (0.94, 0.56, 0.18)), 0.04))
    crate(rnd, (0.0, 0.0, 0.34), (0.46, 0.36, 0.26), slats, 0.12, (k.mat("FoodPersimmon", (0.90, 0.46, 0.16)), 0.042))
    k.blob("BurlapSack", (0.3, 0.24, 0.5), (0.78, -0.05, 0.25), k.mat("BurlapSack", (0.76, 0.68, 0.52)), rot=(0, -0.25, 0), subdiv=2)
    rope_ring("RopeTie", (0.84, -0.05, 0.46), 0.06, 0.007, k.mat("RopeTie", (0.62, 0.48, 0.30)))
    return finish("crate_pile_a")


def spoked_wheel(rnd, loc, r, wood, iron, n=10):
    """A cart wheel: a hub, turned spokes, a felloe of wood and an iron tyre."""
    x, y, z = loc
    rot = (math.pi / 2, 0, 0)
    do.ecyl("WheelHub", 0.07, 0.12, (x, y, z), wood[0], verts=12, rot=rot)
    for i in range(n):
        a = i / n * math.tau
        st.tube("WoodSpoke", [(x + math.cos(a) * 0.06, y, z + math.sin(a) * 0.06), (x + math.cos(a) * (r - 0.05), y, z + math.sin(a) * (r - 0.05))],
                [0.016, 0.012], wood[1], ring=5, per=1)
    pts = [(x + math.cos(i / 24 * math.tau) * (r - 0.03), y, z + math.sin(i / 24 * math.tau) * (r - 0.03)) for i in range(25)]
    st.tube("WheelFelloe", pts, [0.032] * 25, wood[0], ring=5, per=1)
    pts = [(x + math.cos(i / 24 * math.tau) * r, y, z + math.sin(i / 24 * math.tau) * r) for i in range(25)]
    st.tube("IronTyre", pts, [0.012] * 25, iron, ring=4, per=1)


def handcart_a():
    """A daihachi-guruma handcart: a long bed of boards on two side rails that run on as shafts with a cross bar, two
    big spoked wheels with iron tyres, loaded with rice sacks and a crate."""
    k.reset()
    rnd = random.Random(436)
    wood = shades("WoodCart", WOOD, rnd, 3, 0.05)
    for sy in (-0.42, 0.42):
        plank("BeamCart", (2.3, 0.07, 0.08), (-0.2, sy, 0.62), wood, rnd)
    plank("BeamCart", (0.08, 0.9, 0.06), (-1.32, 0, 0.62), wood, rnd)
    for i in range(10):
        plank("PlankCart", (0.13, 0.84, 0.03), (-0.75 + i * 0.14, 0, 0.67), wood, rnd)
    for sy in (-0.42, 0.42):
        plank("PlankCart", (1.4, 0.025, 0.12), (-0.1, sy, 0.75), wood, rnd)
    iron = k.mat("IronTyre", IRON)
    for sy in (-0.52, 0.52):
        spoked_wheel(rnd, (0.15, sy, 0.48), 0.48, wood, iron)
    do.ecyl("WoodAxle", 0.03, 1.1, (0.15, 0, 0.48), wood[0], verts=8, rot=(math.pi / 2, 0, 0))
    sack = k.mat("BurlapSack", (0.82, 0.74, 0.56))
    rope = k.mat("RopeTie", (0.62, 0.48, 0.30))
    for (x, y) in ((-0.45, -0.18), (-0.45, 0.2), (-0.05, 0.0)):
        k.blob("BurlapSack", (0.36, 0.3, 0.2), (x, y, 0.79), sack, rot=(0, 0, rnd.uniform(-0.3, 0.3)), subdiv=2)
    slats = shades("PlankCrate", (0.74, 0.60, 0.42), rnd, 2, 0.04)
    crate(rnd, (0.42, 0.0, 0.68), (0.4, 0.4, 0.28), slats, 0.1, (k.mat("FoodCabbage", (0.62, 0.78, 0.46)), 0.06))
    return finish("handcart_a")


def rain_barrel_a():
    """A rain barrel by a wall: a big stave barrel with iron hoops, full to the brim, a wooden lid half on it, a ladle
    across, standing on a flat stone."""
    k.reset()
    rnd = random.Random(437)
    staves = shades("BarrelStave", WOOD_OLD, rnd, 3, 0.05)
    rock("StoneBase", (0.8, 0.78, 0.14), (0, 0, 0), k.mat("StoneBase", STONES), rnd, sink=0.4)
    barrel(rnd, (0, 0, 0.08), 0.33, 0.78, staves, k.mat("IronHoop", IRON), lid=staves[1])
    do.ecyl("WaterBarrel", 0.31, 0.01, (0, 0, 0.83), k.mat("WaterBarrel", (0.22, 0.32, 0.34)), verts=14)
    do.ebox("PlankLid", (0.36, 0.5, 0.025), (0.12, 0.02, 0.87), staves[0], rot=(0, 0.05, 0.4))
    do.ecyl("WoodLadle", 0.012, 0.55, (-0.05, 0.0, 0.9), staves[2], verts=6, rot=(0.0, math.pi / 2 - 0.1, 0.5))
    do.ecyl("WoodLadle", 0.05, 0.06, (-0.28, -0.1, 0.89), staves[2], verts=10)
    return finish("rain_barrel_a")


def tsukubai_a():
    """A tsukubai: a round stone basin with a square cut, a bamboo spout trickling water into it, a bamboo ladle laid
    across, flat stones round it in gravel, ferns and moss."""
    k.reset()
    rnd = random.Random(438)
    mats = shades("StoneBasin", STONES, rnd, 4, 0.05)
    k.lathe("StoneBasin", [(0.0, 0.0), (0.3, 0.0), (0.34, 0.1), (0.33, 0.38), (0.3, 0.42), (0.12, 0.42), (0.12, 0.34), (0.0, 0.34)], (0, 0, 0), mats[0], verts=16)
    do.ecyl("WaterBasin", 0.12, 0.01, (0, 0, 0.405), k.mat("WaterBasin", (0.22, 0.34, 0.36)), verts=12)
    for (x, y, s) in ((-0.5, -0.3, 0.36), (0.48, -0.32, 0.3), (0.1, -0.55, 0.42), (-0.45, 0.4, 0.28)):
        rock("StoneFlat", (s, s * 0.8, 0.12), (x, y, 0), rnd.choice(mats), rnd, sink=0.5)
    k.blob("Gravel", (1.5, 1.5, 0.04), (0, 0, 0.0), k.mat("StoneGravel", (0.74, 0.72, 0.66)), subdiv=2)
    bam = shades("Bamboo", (0.62, 0.64, 0.36), rnd, 2, 0.04)
    bamboo("BambooSpout", (0.38, 0.25, 0.0), (0.38, 0.25, 0.68), 0.03, bam, rnd)
    bamboo("BambooSpout", (0.38, 0.25, 0.62), (0.05, 0.08, 0.55), 0.018, bam, rnd, nodes=False)
    do.ecyl("BambooLadle", 0.007, 0.45, (-0.05, 0.0, 0.44), bam[0], verts=6, rot=(0, math.pi / 2, 0.3))
    do.ecyl("BambooLadle", 0.035, 0.07, (0.17, 0.07, 0.45), bam[1], verts=10, rot=(0, math.pi / 2, 0.3))
    fronds = do._fern_fronds(rnd, (-0.55, 0.15, 0.02), 8, (0.18, 0.3))
    st.leaves("FernLeaflets", fronds, st.GREEN, rnd, 14, 0.035, "leafatlas_willow", (0, 3), droop=0.5, along=(0.12, 1.0),
              frame=(Vector((-0.55, 0.15, 0.15)), 0.4))
    return finish("tsukubai_a", vertex_colours=True)


def jizo_statue_a():
    """A stone Jizo by the road: a weathered standing monk with a calm face, a red knitted cap and a red bib, a
    staff, on a stone plinth, a little wooden roof over him, offerings at his feet."""
    k.reset()
    rnd = random.Random(439)
    stone = k.mat("StoneJizo", (0.66, 0.65, 0.60))
    plinth = shades("StonePlinth", STONES, rnd, 2, 0.04)
    k.box("StonePlinth", (0.5, 0.4, 0.2), (0, 0, 0.1), plinth[0], bevel=0.03, segments=1)
    k.lathe("StoneJizo", [(0.0, 0.0), (0.15, 0.0), (0.16, 0.1), (0.15, 0.42), (0.12, 0.5), (0.07, 0.54), (0.0, 0.54)], (0, 0, 0.2), stone, verts=16)
    k.blob("StoneJizo", (0.19, 0.18, 0.2), (0, 0, 0.84), stone, subdiv=2)
    for sx in (-1, 1):
        k.blob("StoneJizo", (0.025, 0.03, 0.05), (sx * 0.093, 0, 0.84), stone, subdiv=1)  # (the long ears)
    ink = k.mat("StoneCarve", (0.44, 0.43, 0.40))
    for sx in (-0.03, 0.03):
        do.ebox("StoneCarve", (0.03, 0.006, 0.006), (sx, -0.088, 0.85), ink)
    do.ebox("StoneCarve", (0.03, 0.006, 0.005), (0, -0.088, 0.8), ink)
    red = k.mat("ClothRed", (0.80, 0.18, 0.16))
    k.lathe("ClothCap", [(0.0, 0.0), (0.1, 0.0), (0.095, 0.05), (0.06, 0.09), (0.0, 0.1)], (0, 0, 0.9), red, verts=14)
    k.lathe("ClothBib", [(0.0, -0.12), (0.14, -0.12), (0.12, 0.0), (0.0, 0.02)], (0, -0.01, 0.73), red, verts=14)
    do.ecyl("WoodStaff", 0.01, 0.62, (0.14, -0.06, 0.53), k.mat("WoodStaff", WOOD_DARK), verts=6, rot=(0.05, -0.05, 0))
    roof = shades("PlankRoof", WOOD_OLD, rnd, 3, 0.05)
    for sx in (-0.33, 0.33):
        plank("PostRoof", (0.05, 0.05, 1.2), (sx, 0.2, 0.6), roof, rnd)
    for sy in (-1, 1):
        for i in range(4):
            yy = 0.2 + sy * (0.05 + i * 0.1)
            plank("PlankRoof", (0.86, 0.11, 0.02), (0, yy, 1.28 - abs(yy - 0.2) * 0.5), roof, rnd, rot=(-sy * 0.45, 0, 0))
    k.lathe("CeramicCup", [(0, 0), (0.03, 0), (0.035, 0.04), (0, 0.04)], (-0.12, -0.18, 0.2), k.mat("CeramicCup", (0.94, 0.92, 0.86)), verts=10)
    for j in range(3):
        k.blob("FoodMikan", (0.04, 0.04, 0.035), (0.08 + j * 0.04, -0.15, 0.22), k.mat("FoodMikan", (0.94, 0.56, 0.18)), subdiv=2)
    return finish("jizo_statue_a")


def stone_lantern(name, rnd, tall):
    """A stone lantern (toro): a footing, a round shaft, a carved platform, the light box with its window openings and a
    lit paper inside, a curved roof with upturned corners, a jewel finial; lichen and moss on it."""
    k.reset()
    mats = shades("StoneLantern", STONES, rnd, 3, 0.04)
    s = 1.0 if tall else 0.62
    z = 0.0
    k.lathe("StoneLantern", [(0.0, 0.0), (0.28 * s, 0.0), (0.3 * s, 0.05 * s), (0.22 * s, 0.12 * s), (0.0, 0.12 * s)], (0, 0, z), mats[0], verts=8)
    z += 0.12 * s
    k.lathe("StoneLantern", [(0.0, 0.0), (0.09 * s, 0.0), (0.08 * s, 0.45 * s), (0.1 * s, 0.5 * s), (0.0, 0.5 * s)], (0, 0, z), mats[1], verts=12)
    z += 0.5 * s
    k.lathe("StoneLantern", [(0.0, 0.0), (0.12 * s, 0.0), (0.24 * s, 0.08 * s), (0.25 * s, 0.12 * s), (0.0, 0.12 * s)], (0, 0, z), mats[2], verts=6)
    z += 0.12 * s
    box_h = 0.22 * s
    for i in range(6):  # (six posts of the light box, the windows between)
        a = i / 6 * math.tau
        do.ebox("StoneLantern", (0.05 * s, 0.05 * s, box_h), (math.cos(a) * 0.15 * s, math.sin(a) * 0.15 * s, z + box_h / 2), mats[0], rot=(0, 0, a))
    do.ecyl("PaperLight", 0.12 * s, box_h * 0.9, (0, 0, z + box_h / 2), k.mat("PaperLight", (1.0, 0.86, 0.56), glow=True), verts=6)
    z += box_h
    roof = [(0.0, 0.0), (0.36 * s, 0.0), (0.38 * s, 0.04 * s), (0.3 * s, 0.07 * s), (0.12 * s, 0.16 * s), (0.06 * s, 0.2 * s), (0.0, 0.2 * s)]
    k.lathe("StoneLantern", roof, (0, 0, z), mats[1], verts=6)
    for i in range(6):  # (the upturned corners, warabite)
        a = i / 6 * math.tau
        k.blob("StoneLantern", (0.07 * s, 0.05 * s, 0.05 * s), (math.cos(a) * 0.36 * s, math.sin(a) * 0.36 * s, z + 0.05 * s), mats[1], rot=(0, 0, a), subdiv=1)
    z += 0.2 * s
    k.lathe("StoneLantern", [(0.0, 0.0), (0.05 * s, 0.0), (0.07 * s, 0.05 * s), (0.04 * s, 0.11 * s), (0.0, 0.14 * s)], (0, 0, z), mats[2], verts=10)
    moss = k.mat("MossStone", MOSS)
    for i in range(5):
        a = rnd.uniform(0.3, 2.8)
        k.blob("MossStone", (0.08 * s, 0.05 * s, 0.015), (math.cos(a) * 0.25 * s, math.sin(a) * 0.25 * s, 0.12 * s), moss, rot=(0, 0, a), subdiv=1)
    return finish(name)


def stone_lantern_small_a():
    return stone_lantern("stone_lantern_small_a", random.Random(440), False)


def stone_lantern_tall_a():
    return stone_lantern("stone_lantern_tall_a", random.Random(441), True)


def prop_andon_a():
    """A standing andon lamp: a square frame of thin lacquered wood, paper panels lit from inside, a little roof cap,
    on a post with a foot."""
    k.reset()
    rnd = random.Random(442)
    wood = k.mat("WoodLacquer", (0.24, 0.16, 0.12))
    do.ebox("WoodFoot", (0.34, 0.34, 0.05), (0, 0, 0.025), wood, bevel=0.01)
    do.ecyl("PostLamp", 0.03, 1.4, (0, 0, 0.72), wood, verts=8)
    paper = k.mat("PaperAndon", PAPER, glow=True)
    do.ebox("PaperAndon", (0.3, 0.3, 0.38), (0, 0, 1.62), paper)
    for sx in (-1, 1):
        for sy in (-1, 1):
            do.ebox("WoodLacquer", (0.025, 0.025, 0.42), (sx * 0.155, sy * 0.155, 1.62), wood)
    for z in (1.43, 1.81):
        for (w, d) in ((0.34, 0.025), (0.025, 0.34)):
            for sgn in (-1, 1):
                do.ebox("WoodLacquer", (w, d, 0.025), (sgn * 0.155 if d > w else 0, sgn * 0.155 if w > d else 0, z), wood)
    k.lathe("WoodLacquer", [(0.0, 0.0), (0.22, 0.0), (0.2, 0.03), (0.06, 0.1), (0.0, 0.12)], (0, 0, 1.83), wood, verts=4)
    return finish("prop_andon_a")


def lantern_string_a():
    """A string of red and white paper lanterns between two posts: a sagging rope, each lantern its own size and a
    little swing, lit at night."""
    k.reset()
    rnd = random.Random(443)
    wood = shades("PostLantern", WOOD_DARK, rnd, 2, 0.04)
    for sx in (-3.05, 3.05):
        plank("PostLantern", (0.1, 0.1, 2.8), (sx, 0, 1.4), wood, rnd)
    rope = k.mat("RopeString", (0.40, 0.34, 0.26))
    pts = [(-3.05 + i * 0.61, 0.0, 2.62 - 0.35 * math.sin(i / 10 * math.pi)) for i in range(11)]
    st.tube("RopeString", pts, [0.008] * 11, rope, ring=4, per=2)
    reds = [k.mat("PaperLantern", c, glow=True) for c in ((0.86, 0.22, 0.16), (0.96, 0.90, 0.78), (0.90, 0.34, 0.18))]
    cap = k.mat("LacquerCap", (0.12, 0.1, 0.1))
    for i in range(1, 10):
        x, y, z = pts[i]
        h = rnd.uniform(0.3, 0.38)
        chochin(rnd, (x, y, z - h / 2 - 0.08), h * 0.42, h, reds[i % 3 if rnd.random() > 0.2 else 0], cap)
    return finish("lantern_string_a")


def nobori(name, body, band, stripe, seed):
    """A nobori banner: a long cloth with stitched hems and loops round a bamboo pole and a top crossbar, a little
    wave in it, a printed band and stripe, the pole set in a stone base."""
    k.reset()
    rnd = random.Random(seed)
    bam = shades("Bamboo", (0.70, 0.62, 0.40), rnd, 2, 0.04)
    bamboo("BambooPole", (0, 0, 0.0), (0, 0, 3.5), 0.022, bam, rnd)
    bamboo("BambooBar", (0, 0, 3.35), (0.62, 0, 3.35), 0.012, bam, rnd, nodes=False)
    rock("StoneBase", (0.3, 0.3, 0.14), (0, 0, 0), k.mat("StoneBase", STONES), rnd, sink=0.3)
    import bmesh
    bm = bmesh.new()
    cols, rows = 6, 18
    verts = []
    for j in range(rows + 1):
        for i in range(cols + 1):
            u, v = i / cols, j / rows
            x = 0.04 + u * 0.56
            z = 3.32 - v * 2.6
            y = math.sin(u * 2.2 + v * 4.0) * 0.03 * u
            verts.append(bm.verts.new((x, y, z)))
    for j in range(rows):
        for i in range(cols):
            a = j * (cols + 1) + i
            bm.faces.new((verts[a], verts[a + 1], verts[a + cols + 2], verts[a + cols + 1]))
    me = bpy.data.meshes.new("ClothBanner")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("ClothBanner", me)
    bpy.context.scene.collection.objects.link(obj)
    mod = obj.modifiers.new("thick", "SOLIDIFY")
    mod.thickness = 0.008
    obj.data.materials.append(k.mat("ClothBanner", body))
    do.ebox("ClothBand", (0.57, 0.012, 0.36), (0.32, 0, 3.1), k.mat("ClothBand", band))
    do.ebox("ClothStripe", (0.57, 0.012, 0.06), (0.32, 0, 0.78), k.mat("ClothStripe", stripe))
    for j in range(7):  # (loops round the pole)
        do.ecyl("ClothLoop", 0.032, 0.03, (0, 0, 3.25 - j * 0.4), k.mat("ClothLoop", band), verts=10)
    ink = k.mat("Ink", (0.1, 0.08, 0.08))
    for j in range(4):  # (brushed characters down the middle: a few strokes each, not blocks)
        brush_character(rnd, (0.33, -0.012, 2.6 - j * 0.38), 0.17, ink)
    return finish(name)


def brush_character(rnd, centre, size, ink, depth_axis="y"):
    """A brushed kanji-like character: four to six thin strokes (horizontal, vertical, sweeping), never a block."""
    x, y, z = centre
    for i in range(rnd.randint(4, 6)):
        kind = rnd.random()
        w = 0.012 * size / 0.17
        if kind < 0.4:      # (a horizontal stroke)
            sz = (size * rnd.uniform(0.5, 0.95), 0.006, w)
            rot = (0, rnd.uniform(-0.12, 0.05), 0)
        elif kind < 0.75:   # (a vertical stroke)
            sz = (w, 0.006, size * rnd.uniform(0.5, 0.95))
            rot = (0, 0, 0)
        else:               # (a sweep)
            sz = (size * rnd.uniform(0.4, 0.6), 0.006, w)
            rot = (0, rnd.choice((-0.8, 0.8)), 0)
        do.ebox("Ink", sz, (x + rnd.uniform(-size * 0.25, size * 0.25), y, z + rnd.uniform(-size * 0.3, size * 0.3)), ink, rot=rot)


def nobori_banner_a():
    return nobori("nobori_banner_a", (0.86, 0.22, 0.18), (0.96, 0.92, 0.84), (0.96, 0.92, 0.84), 444)


def nobori_banner_b():
    return nobori("nobori_banner_b", (0.20, 0.30, 0.56), (0.96, 0.92, 0.84), (0.86, 0.22, 0.18), 445)


def nobori_banner_c():
    return nobori("nobori_banner_c", (0.95, 0.92, 0.84), (0.86, 0.22, 0.18), (0.20, 0.30, 0.56), 446)


def wind_chime_stand_a():
    """A stand of wind chimes (furin): a wooden frame with a little roof, glass bells painted with goldfish and
    flowers hanging on cords, each with a paper strip (tanzaku) under it."""
    k.reset()
    rnd = random.Random(447)
    wood = shades("WoodFrame", WOOD, rnd, 2, 0.04)
    for sx in (-0.75, 0.75):
        plank("PostFrame", (0.06, 0.06, 1.8), (sx, 0, 0.9), wood, rnd)
        plank("PostFoot", (0.08, 0.4, 0.05), (sx, 0, 0.025), wood, rnd)
    plank("BeamFrame", (1.62, 0.07, 0.07), (0, 0, 1.72), wood, rnd)
    roof = shades("PlankRoof", WOOD_DARK, rnd, 2, 0.04)
    for sy in (-1, 1):
        plank("PlankRoof", (1.75, 0.2, 0.02), (0, sy * 0.09, 1.84), roof, rnd, rot=(-sy * 0.4, 0, 0))
    glass = [k.mat("GlassBell", c) for c in ((0.82, 0.92, 0.96), (0.96, 0.88, 0.90), (0.88, 0.96, 0.88))]
    cord = k.mat("RopeCord", (0.80, 0.24, 0.20))
    strips = [k.mat("PaperStrip", c) for c in ((0.96, 0.78, 0.82), (0.76, 0.86, 0.96), (0.98, 0.92, 0.66), (0.80, 0.92, 0.76))]
    for i in range(6):
        x = -0.6 + i * 0.24
        z = 1.68 - rnd.uniform(0.15, 0.3)
        st.tube("RopeCord", [(x, 0, 1.69), (x, 0, z + 0.08)], [0.003, 0.003], cord, ring=3, per=1)
        k.lathe("GlassBell", [(0.0, 0.08), (0.035, 0.075), (0.06, 0.04), (0.065, 0.0), (0.06, -0.003), (0.0, 0.07)], (x, 0, z), rnd.choice(glass), verts=14)
        k.blob("PaintFish", (0.025, 0.004, 0.014), (x, -0.058, z + 0.035), k.mat("PaintFish", (0.90, 0.30, 0.18)), subdiv=1)
        st.tube("RopeCord", [(x, 0, z), (x, 0, z - 0.12)], [0.002, 0.002], cord, ring=3, per=1)
        do.ebox("PaperStrip", (0.05, 0.004, 0.2), (x, 0, z - 0.22), rnd.choice(strips), rot=(0, 0, rnd.uniform(-0.3, 0.3)))
    return finish("wind_chime_stand_a")


def fence_wood_a():
    """A wooden fence: posts with weathered tops, two rails, upright boards with small gaps, each board its own width
    and shade."""
    k.reset()
    rnd = random.Random(448)
    wood = shades("PlankFence", WOOD_OLD, rnd, 4, 0.06)
    for sx in (-1.05, 0.0, 1.05):
        plank("PostFence", (0.08, 0.08, 0.82), (sx, 0.02, 0.41), wood, rnd)
    for z in (0.22, 0.6):
        plank("BeamFence", (2.18, 0.05, 0.07), (0, 0.05, z), wood, rnd)
    x = -1.04
    while x < 1.02:
        w = rnd.uniform(0.09, 0.13)
        h = rnd.uniform(0.7, 0.76)
        plank("PlankFence", (w, 0.022, h), (x + w / 2, -0.0, h / 2 + 0.02), wood, rnd)
        x += w + rnd.uniform(0.008, 0.02)
    return finish("fence_wood_a")


def fence_wood_short_a():
    """D214: the same wooden fence a metre long (posts at both ends), for the coop's and barn's snug pens (the owner:
    "the ground of the cow and chicken is too large, make it close")."""
    k.reset()
    rnd = random.Random(452)
    wood = shades("PlankFence", WOOD_OLD, rnd, 4, 0.06)
    for sx in (-0.52, 0.52):
        plank("PostFence", (0.08, 0.08, 0.82), (sx, 0.02, 0.41), wood, rnd)
    for z in (0.22, 0.6):
        plank("BeamFence", (1.12, 0.05, 0.07), (0, 0.05, z), wood, rnd)
    x = -0.5
    while x < 0.48:
        w = rnd.uniform(0.09, 0.13)
        h = rnd.uniform(0.7, 0.76)
        plank("PlankFence", (w, 0.022, h), (x + w / 2, -0.0, h / 2 + 0.02), wood, rnd)
        x += w + rnd.uniform(0.008, 0.02)
    return finish("fence_wood_short_a")


def fence_bamboo(name, seed, tall):
    """A bamboo fence (yotsume-gaki / tall: misu-gaki): bamboo posts, horizontal bamboo rails, uprights lashed at each
    crossing with black twine knots."""
    k.reset()
    rnd = random.Random(seed)
    bam = shades("Bamboo", (0.72, 0.64, 0.40), rnd, 3, 0.05)
    h = 1.8 if tall else 0.85
    twine = k.mat("RopeTwine", (0.12, 0.10, 0.09))
    for sx in (-1.06, 1.06):
        bamboo("BambooPost", (sx, 0, 0), (sx, 0, h), 0.035, bam, rnd)
    rails = (0.25, 0.75, 1.25, 1.7) if tall else (0.3, 0.65)
    for z in rails:
        bamboo("BambooRail", (-1.08, -0.03, z), (1.08, -0.03, z), 0.018, bam, rnd, nodes=False)
    step = 0.06 if tall else 0.3
    x = -0.95
    while x < 0.96:
        bamboo("BambooUpright", (x, 0.0, 0.0), (x, 0.0, h - (0.05 if tall else 0.1)), 0.016 if tall else 0.02, bam, rnd)
        if not tall:
            for z in rails:
                do.ebox("RopeTwine", (0.05, 0.05, 0.03), (x, -0.02, z), twine, rot=(0, 0.6, 0.6))
        x += step
    if tall:
        for z in rails:
            for x2 in (-0.7, 0.0, 0.7):
                do.ebox("RopeTwine", (0.05, 0.05, 0.03), (x2, -0.045, z), twine, rot=(0, 0.6, 0.6))
    return finish(name)


def fence_bamboo_a():
    return fence_bamboo("fence_bamboo_a", 449, False)


def fence_bamboo_tall_a():
    return fence_bamboo("fence_bamboo_tall_a", 450, True)


def beach_driftwood_a():
    """Driftwood on the sand: a sea-bleached trunk with a broken limb and stubs of roots, two smaller sticks, a few
    shells."""
    k.reset()
    rnd = random.Random(451)
    bleach = k.mat("LogDrift", (0.82, 0.78, 0.70))
    st.tube("LogDrift", [(-1.3, -0.2, 0.08), (-0.4, 0.0, 0.11), (0.5, 0.1, 0.09), (1.3, 0.3, 0.06)], [0.11, 0.09, 0.07, 0.04], bleach, ring=8, per=3)
    st.tube("LogDrift", [(-0.2, 0.02, 0.1), (0.0, -0.45, 0.16), (0.1, -0.8, 0.12)], [0.045, 0.03, 0.015], bleach, ring=6, per=2)
    for i in range(5):
        a = rnd.uniform(0, math.tau)
        st.tube("LogDrift", [(-1.3, -0.2, 0.08), (-1.3 + math.cos(a) * 0.3, -0.2 + math.sin(a) * 0.3, 0.06 + rnd.uniform(-0.03, 0.1))], [0.04, 0.012], bleach, ring=5, per=1)
    for (a, b) in (((0.4, 0.5, 0.02), (1.2, 0.68, 0.03)), ((-0.9, 0.4, 0.02), (-0.3, 0.6, 0.02))):
        st.tube("LogDrift", [a, b], [0.03, 0.02], bleach, ring=5, per=1)
    shell = [k.mat("Shell", c) for c in ((0.96, 0.90, 0.86), (0.92, 0.78, 0.74))]
    for i in range(5):
        k.lathe("Shell", [(0, 0), (0.035, 0), (0.03, 0.012), (0, 0.016)], (rnd.uniform(-1, 1), rnd.uniform(-0.7, 0.6), 0.0), rnd.choice(shell), verts=8)
    return finish("beach_driftwood_a")


def daruma_doll(rnd, loc, s, colour, gold):
    """A papier-mache daruma: a weighted round body (lathe), a white face with painted brows and beard, the eyes'
    blank whites, gold calligraphy on the belly."""
    x, y, z = loc
    body = k.mat("PaperDaruma", colour)
    k.lathe("PaperDaruma", [(0.0, 0.0), (0.08 * s, 0.0), (0.12 * s, 0.05 * s), (0.125 * s, 0.12 * s), (0.1 * s, 0.2 * s), (0.05 * s, 0.24 * s), (0.0, 0.25 * s)],
            (x, y, z), body, verts=18)
    face = k.mat("PaperFace", (0.97, 0.94, 0.88))
    k.blob("PaperFace", (0.14 * s, 0.03 * s, 0.11 * s), (x, y - 0.1 * s, z + 0.15 * s), face, subdiv=2)
    ink = k.mat("Ink", (0.08, 0.06, 0.06))
    for sx in (-1, 1):
        k.blob("PaperEye", (0.032 * s, 0.01 * s, 0.032 * s), (x + sx * 0.03 * s, y - 0.118 * s, z + 0.16 * s), k.mat("PaperEye", (1, 1, 1)), subdiv=1)
        do.ebox("Ink", (0.04 * s, 0.006 * s, 0.01 * s), (x + sx * 0.032 * s, y - 0.12 * s, z + 0.195 * s), ink, rot=(0, sx * 0.3, 0))
    do.ebox("Ink", (0.06 * s, 0.006 * s, 0.012 * s), (x, y - 0.122 * s, z + 0.11 * s), ink)
    do.ebox("PaintGold", (0.06 * s, 0.006 * s, 0.05 * s), (x, y - 0.12 * s, z + 0.05 * s), gold)


def daruma_stand_a():
    """A daruma stall shelf: a stepped wooden stand with a little roof, rows of daruma in red, gold, white and black,
    each its own size."""
    k.reset()
    rnd = random.Random(452)
    wood = shades("PlankShelf", WOOD, rnd, 3, 0.05)
    for sx in (-0.6, 0.6):
        plank("PostShelf", (0.06, 0.06, 1.5), (sx, 0.3, 0.75), wood, rnd)
        plank("PostShelf", (0.06, 0.06, 0.55), (sx, -0.25, 0.275), wood, rnd)
    for j, (y, z) in enumerate(((-0.25, 0.55), (0.0, 0.85), (0.25, 1.15))):
        plank("PlankShelf", (1.25, 0.24, 0.035), (0, y, z), wood, rnd)
    roof = shades("PlankRoof", WOOD_DARK, rnd, 2, 0.04)
    for i in range(4):
        plank("PlankRoof", (1.4, 0.14, 0.02), (0, -0.1 + i * 0.13, 1.6 - i * 0.04), roof, rnd, rot=(0.3, 0, 0))
    gold = k.mat("PaintGold", (0.86, 0.68, 0.24))
    colours = [(0.82, 0.16, 0.12), (0.82, 0.16, 0.12), (0.86, 0.70, 0.26), (0.95, 0.94, 0.90), (0.14, 0.12, 0.12)]
    for j, (y, z) in enumerate(((-0.25, 0.57), (0.0, 0.87), (0.25, 1.17))):
        x = -0.5
        while x < 0.5:
            s = rnd.uniform(0.7, 1.1)
            daruma_doll(rnd, (x + 0.12 * s, y, z), s, rnd.choice(colours), gold)
            x += 0.26 * s
    return finish("daruma_stand_a")


def maneki_signboard_a():
    """A shop's standing signboard (A-frame): a board of planks with a painted lucky cat and brushed text under a
    little roof, on two legs."""
    k.reset()
    rnd = random.Random(453)
    wood = shades("PlankSign", WOOD, rnd, 3, 0.05)
    for i in range(5):
        plank("PlankSign", (0.6, 0.025, 0.15), (0, -0.02, 0.35 + i * 0.152), wood, rnd)
    for sx in (-0.33, 0.33):
        plank("PostSign", (0.05, 0.05, 1.08), (sx, 0, 0.54), wood, rnd, rot=(0.18, 0, 0))
        plank("PostSign", (0.04, 0.04, 0.95), (sx, 0.17, 0.47), wood, rnd, rot=(-0.3, 0, 0))
    roof = shades("PlankRoof", WOOD_DARK, rnd, 2, 0.04)
    for sy in (-1, 1):
        plank("PlankRoof", (0.8, 0.14, 0.02), (0, sy * 0.06, 1.12), roof, rnd, rot=(-sy * 0.45, 0, 0))
    white = k.mat("PaintWhite", (0.97, 0.95, 0.90))
    k.blob("PaintWhite", (0.18, 0.01, 0.2), (0, -0.04, 0.85), white, subdiv=2)
    k.blob("PaintWhite", (0.15, 0.01, 0.12), (0, -0.041, 0.98), white, subdiv=2)
    red = k.mat("PaintRed", (0.82, 0.20, 0.16))
    do.ebox("PaintRed", (0.12, 0.006, 0.02), (0, -0.046, 0.93), red)
    k.blob("PaintGold", (0.04, 0.006, 0.04), (0, -0.048, 0.9), k.mat("PaintGold", (0.88, 0.70, 0.26)), subdiv=1)
    ink = k.mat("Ink", (0.1, 0.08, 0.08))
    for j in range(3):
        do.ebox("Ink", (0.08, 0.006, 0.06), (-0.14 + j * 0.14, -0.04, 0.5), ink)
    return finish("maneki_signboard_a")


def water_floating_lantern_a():
    """A floating lantern (toro-nagashi) on the water: a small wooden base, four thin posts, paper walls lit from
    inside, an open top."""
    k.reset()
    rnd = random.Random(454)
    wood = shades("WoodBase", WOOD, rnd, 2, 0.04)
    do.ebox("WoodBase", (0.36, 0.36, 0.05), (0, 0, 0.025), wood[0], bevel=0.008)
    paper = k.mat("PaperLantern", PAPER, glow=True)
    for (w, d, x, y) in ((0.3, 0.008, 0, -0.15), (0.3, 0.008, 0, 0.15), (0.008, 0.3, -0.15, 0), (0.008, 0.3, 0.15, 0)):
        do.ebox("PaperLantern", (w, d, 0.3), (x, y, 0.2), paper)
    for sx in (-1, 1):
        for sy in (-1, 1):
            do.ebox("WoodPost", (0.022, 0.022, 0.32), (sx * 0.15, sy * 0.15, 0.21), wood[1])
    brush_character(rnd, (0, -0.157, 0.2), 0.1, k.mat("Ink", (0.1, 0.08, 0.08)))
    return finish("water_floating_lantern_a")


def water_mooring_post_a():
    """A mooring post in the water: a weathered round pile, its top worn, rope wound round it, green weed at the
    waterline."""
    k.reset()
    rnd = random.Random(455)
    do.ecyl("LogPile", 0.09, 1.2, (0, 0, 0.6), k.mat("LogPile", WOOD_OLD), verts=12)
    k.lathe("LogPile", [(0.0, 0.0), (0.09, 0.0), (0.07, 0.05), (0.0, 0.06)], (0, 0, 1.2), k.mat("LogEnd", END_GRAIN), verts=12)
    rope = k.mat("RopeMoor", (0.62, 0.50, 0.32))
    for t in range(3):
        rope_ring("RopeMoor", (0, 0, 0.95 + t * 0.03), 0.095, 0.012, rope)
    k.lathe("WeedSlime", [(0.0, 0.0), (0.1, 0.0), (0.092, 0.15), (0.0, 0.15)], (0, 0, 0.0), k.mat("WeedSlime", (0.30, 0.40, 0.24)), verts=12)
    return finish("water_mooring_post_a")


# --- D206: the lawn's scattered plants (MultiMesh in the game: each very light) --------------------------------------

def lawn_flowers_a():
    """A small clump of lawn wild flowers: white daisies with yellow hearts, two pink clover heads, a violet, their
    leaves low among the grass (light: it is scattered hundreds of times)."""
    k.reset()
    rnd = random.Random(460)
    stem = k.mat("Stem", (0.36, 0.52, 0.24))
    heads = []
    for i in range(5):
        base = Vector((rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), 0.0))
        top = base + Vector((rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02), rnd.uniform(0.07, 0.14)))
        st.tube("Stem", [tuple(base), tuple(top)], [0.0025, 0.002], stem, ring=3, per=1)
        heads.append((base, base.lerp(top, 0.5), top))
    st.leaves("Flowers", heads, do.FLOWER_SHADE, rnd, 1, 0.045, "leafatlas_cosmos", (0, 1, 2, 3), droop=-0.8, along=(0.98, 1.0),
              lift=0.1, frame=(Vector((0, 0, 0.08)), 0.15))
    low = []
    for i in range(6):
        base = Vector((rnd.uniform(-0.09, 0.09), rnd.uniform(-0.09, 0.09), 0.0))
        low.append((base, base + Vector((0, 0, 0.01)), base + Vector((rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), 0.03))))
    st.leaves("FlowerLeaves", low, st.GREEN, rnd, 1, 0.05, cells=(0, 2), droop=0.6, frame=(Vector((0, 0, 0.02)), 0.15))
    return finish("lawn_flowers_a", vertex_colours=True)


def mushroom(rnd, loc, h, cap_r, cap_mat, gill_mat, stem_mat, spots=None):
    """A mushroom: a slightly bulging stem, a domed cap with a rolled rim, the gills underneath, maybe white spots."""
    x, y, z = loc
    lean = (rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15))
    k.lathe("MushroomStem", [(0.0, 0.0), (cap_r * 0.32, 0.0), (cap_r * 0.26, h * 0.5), (cap_r * 0.22, h), (0.0, h)], (x, y, z), stem_mat, verts=6)
    k.lathe("MushroomGill", [(cap_r * 0.22, 0.0), (cap_r * 0.95, -cap_r * 0.08), (0.0, 0.0)], (x, y, z + h), gill_mat, verts=8)
    k.lathe("MushroomCap", [(cap_r * 0.95, -cap_r * 0.08), (cap_r * 1.0, 0.0), (cap_r * 0.8, cap_r * 0.42), (cap_r * 0.4, cap_r * 0.62), (0.0, cap_r * 0.66)],
            (x, y, z + h), cap_mat, verts=8)
    if spots:
        for i in range(3):
            a = rnd.uniform(0, math.tau)
            r = cap_r * rnd.uniform(0.3, 0.7)
            k.blob("MushroomSpot", (cap_r * 0.18, cap_r * 0.18, cap_r * 0.06), (x + math.cos(a) * r, y + math.sin(a) * r, z + h + cap_r * (0.66 - 0.5 * (r / cap_r) ** 2)), spots, subdiv=0)


def lawn_mushrooms_a():
    """A little group of mushrooms in the lawn: two brown ones of different ages (one still a closed button) and a red
    fly agaric with white spots."""
    k.reset()
    rnd = random.Random(461)
    gill = k.mat("MushroomGill", (0.86, 0.78, 0.66))
    stem = k.mat("MushroomStem", (0.94, 0.90, 0.82))
    brown = k.mat("MushroomCap", (0.56, 0.38, 0.24))
    mushroom(rnd, (0.0, 0.0, 0), 0.07, 0.045, brown, gill, stem)
    mushroom(rnd, (0.05, 0.03, 0), 0.035, 0.025, k.mat("MushroomCapDark", (0.46, 0.30, 0.18)), gill, stem)
    mushroom(rnd, (-0.05, 0.04, 0), 0.06, 0.035, k.mat("MushroomRed", (0.82, 0.18, 0.12)), gill, stem, spots=k.mat("MushroomSpot", (0.97, 0.95, 0.90)))
    return finish("lawn_mushrooms_a")


def lawn_reeds_a():
    """A reed clump at a bank (light): a fan of sword blades bending over at the tips, one cattail."""
    k.reset()
    rnd = random.Random(462)
    blades = []
    for i in range(7):
        base = Vector((rnd.uniform(-0.08, 0.08), rnd.uniform(-0.06, 0.06), 0.0))
        h = rnd.uniform(0.4, 0.7)
        lean = Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 0))
        blades.append((base, base + lean * 0.3 + Vector((0, 0, h * 0.5)), base + lean + Vector((0, 0, h))))
    st.leaves("ReedBlades", blades, st.GREEN, rnd, 2, 0.26, "leafatlas_iris", (2, 3), droop=-1.2, along=(0.0, 0.3),
              frame=(Vector((0, 0, 0.3)), 0.4))
    top = Vector((0.02, 0.0, 0.72))
    st.tube("ReedStem", [(0.02, 0.0, 0.0), tuple(top)], [0.004, 0.003], k.mat("ReedStem", (0.46, 0.56, 0.30)), ring=3, per=1)
    do.ecyl("ReedHead", 0.013, 0.09, tuple(top - Vector((0, 0, 0.07))), k.mat("ReedHead", (0.42, 0.28, 0.18)), verts=6)
    return finish("lawn_reeds_a", vertex_colours=True)


def lawn_stone_a():
    """A bank stone half in the water (light): one faceted natural stone with a moss cap."""
    k.reset()
    rnd = random.Random(463)
    rock("StoneBank", (1.0, 0.8, 0.55), (0, 0, 0), k.mat("StoneBank", STONES), rnd, sink=0.3, detail=2)
    return finish("lawn_stone_a")


# --- D207: the larger structures ------------------------------------------------------------------------------------

PLASTER = (0.93, 0.91, 0.86)
TILE = (0.40, 0.42, 0.46)


def plank_wall(rnd, x0, x1, y, z0, z1, mats, axis="x", width=(0.16, 0.24), name="PlankWall"):
    """A wall of upright boards, each its own width and shade, the seams showing."""
    u = x0
    while u < x1 - 0.02:
        w = min(rnd.uniform(*width), x1 - u)
        if axis == "x":
            plank(name, (w - 0.006, 0.03, z1 - z0), (u + w / 2, y, (z0 + z1) / 2), mats, rnd)
        else:
            plank(name, (0.03, w - 0.006, z1 - z0), (y, u + w / 2, (z0 + z1) / 2), mats, rnd)
        u += w


def tile_roof(rnd, name, w, d, rise, z, mats, overhang=0.3, ridge=None):
    """A gable roof of real tiles: rows of round-backed tiles (half cylinders) running down each slope, a ridge."""
    half = d / 2 + overhang
    slope = math.atan2(rise, d / 2)
    length = math.hypot(half, rise * half / (d / 2))
    n = int((w + 2 * overhang) / 0.2)
    for sy in (-1, 1):
        for i in range(n):
            x = -w / 2 - overhang + (i + 0.5) * (w + 2 * overhang) / n
            cy = sy * half / 2
            cz = z + rise - rise * (half / 2) / (d / 2)
            do.ecyl(name, 0.085, length, (x, cy, cz + 0.03), rnd.choice(mats), verts=6, rot=(math.pi / 2 - sy * slope, 0, 0) if False else (sy * (math.pi / 2 - slope), 0, 0))
    do.ecyl(ridge or name, 0.12, w + 2 * overhang, (0, 0, z + rise + 0.06), mats[0], verts=8, rot=(0, math.pi / 2, 0))
    for sy in (-1, 1):  # (the roof boards under the tiles)
        do.ebox("PlankRoofBoard", (w + 2 * overhang, length, 0.03), (0, sy * half / 2, z + rise - rise * (half / 2) / (d / 2)), k.mat("PlankRoofBoard", WOOD_DARK),
                rot=(-sy * slope, 0, 0))


def small_tile_roof(rnd, w, ridge_z, half, slope, tiles, ridge_r=0.08):
    """A little gable roof of tiles: roof boards under, round-backed tiles side by side (touching) down each slope,
    a ridge along the top."""
    length = half / math.cos(slope)
    drop = half * math.tan(slope)
    n = max(2, int(w / 0.19))
    for sy in (-1, 1):
        cy, cz = sy * half / 2, ridge_z - drop / 2
        do.ebox("PlankRoofBoard", (w, length, 0.025), (0, cy, cz - 0.05), k.mat("PlankRoofBoard", WOOD_DARK), rot=(-sy * slope, 0, 0))
        for i in range(n):
            x = -w / 2 + (i + 0.5) * w / n
            do.ecyl("TileRoof", w / n * 0.55, length, (x, cy, cz), rnd.choice(tiles), verts=6, rot=(sy * (math.pi / 2 - slope), 0, 0))
    do.ecyl("TileRoof", ridge_r, w + 0.05, (0, 0, ridge_z + 0.03), tiles[0], verts=8, rot=(0, math.pi / 2, 0))


def tatefuda_rent_a():
    """D216: a tatefuda (a notice board on a stake) standing on land the player can rent: a weathered post, a pale
    cypress board (blank: the game writes 貸地 and the price on it), a little tiled roof, a stone at its foot and a red
    tasselled cord. Front: -Y."""
    k.reset()
    rnd = random.Random(481)
    wood = shades("PostSign", WOOD_OLD, rnd, 3, 0.05)
    plank("PostSign", (0.1, 0.1, 1.75), (0, 0.04, 0.85), wood, rnd)
    board = k.mat("PlankSignBoard", (0.86, 0.78, 0.62))
    do.ebox("PlankSignBoard", (0.86, 0.035, 0.56), (0, -0.03, 1.3), board, bevel=0.012)
    for z in (1.02, 1.58):
        plank("BeamSign", (0.94, 0.05, 0.045), (0, -0.04, z), wood, rnd)
    tiles = shades("TileRoof", TILE, rnd, 3, 0.04)
    small_tile_roof(rnd, 1.04, 1.78, 0.2, 0.5, tiles, ridge_r=0.04)
    rock("StoneFoot", (0.36, 0.3, 0.16), (0.12, 0.1, 0), k.mat("StoneFoot", STONES), rnd, sink=0.35, yaw=0.4)
    cord = k.mat("RopeCordRed", (0.72, 0.16, 0.12))
    st.tube("RopeCordRed", [(-0.4, -0.06, 1.56), (-0.44, -0.07, 1.3), (-0.42, -0.07, 1.16)], [0.008, 0.008, 0.008], cord, ring=4, per=2)
    do.ecyl("RopeTassel", 0.02, 0.09, (-0.42, -0.07, 1.1), cord, verts=8)
    return finish("tatefuda_rent_a")


def farm_kura_storehouse():
    """A kura storehouse: a footing of stones one by one, thick white plaster walls, namako tiles (grey squares with
    raised white joints) round the base, a tiled gable roof, a heavy door with iron studs under a little tiled roof, a
    shuttered window, straw bales and a barrel by the door."""
    k.reset()
    rnd = random.Random(470)
    w, d, wall = 3.0, 3.4, 3.0
    stones = shades("StoneFooting", STONES, rnd, 4, 0.05)
    for sy, (sx0, sx1, yy) in enumerate(((-w / 2 - 0.15, w / 2 + 0.15, -d / 2 - 0.08), (-w / 2 - 0.15, w / 2 + 0.15, d / 2 + 0.08))):
        x = sx0
        while x < sx1:
            bw = rnd.uniform(0.3, 0.5)
            rock("StoneFooting", (bw, 0.3, 0.36), (x + bw / 2, yy, 0), rnd.choice(stones), rnd, sink=0.05, yaw=0.0)
            x += bw * 0.95
    for xx in (-w / 2 - 0.08, w / 2 + 0.08):
        y = -d / 2
        while y < d / 2:
            bw = rnd.uniform(0.3, 0.5)
            rock("StoneFooting", (0.3, bw, 0.36), (xx, y + bw / 2, 0), rnd.choice(stones), rnd, sink=0.05, yaw=0.0)
            y += bw * 0.95
    z0 = 0.32
    do.ebox("PlasterWall", (w, d, wall), (0, 0, z0 + wall / 2), k.mat("PlasterWall", PLASTER), bevel=0.02)
    tile = k.mat("TileNamako", (0.36, 0.37, 0.40))
    grout = k.mat("PlasterGrout", (0.95, 0.94, 0.90))
    for face, (along, fixed) in (("y", (w, -d / 2 - 0.02)), ("y2", (w, d / 2 + 0.02)), ("x", (d, -w / 2 - 0.02)), ("x2", (d, w / 2 + 0.02))):
        n = int(along / 0.25)
        for i in range(n):
            for j in range(3):
                u = -along / 2 + (i + 0.5) * along / n
                zz = z0 + 0.15 + j * 0.25
                if face.startswith("y"):
                    do.ebox("TileNamako", (0.22, 0.02, 0.22), (u, fixed, zz), tile, rot=(0, 0.785, 0))
                    do.ebox("PlasterGrout", (0.035, 0.03, 0.3), (u + 0.125, fixed, zz), grout, rot=(0, 0.785, 0))
                else:
                    do.ebox("TileNamako", (0.02, 0.22, 0.22), (fixed, u, zz), tile, rot=(0.785, 0, 0))
                    do.ebox("PlasterGrout", (0.03, 0.035, 0.3), (fixed, u + 0.125, zz), grout, rot=(0.785, 0, 0))
    dark = shades("WoodCharred", (0.18, 0.15, 0.13), rnd, 2, 0.03)
    plank_wall(rnd, -0.5, 0.5, -d / 2 - 0.1, z0, z0 + 1.85, dark, width=(0.2, 0.26), name="PlankDoor")
    for x in (-0.36, -0.12, 0.12, 0.36):
        for z in (0.35, 0.95, 1.55):
            do.ecyl("IronStud", 0.025, 0.03, (x, -d / 2 - 0.13, z0 + z), k.mat("IronStud", IRON), verts=8, rot=(math.pi / 2, 0, 0))
    plank("WoodShutter", (0.5, 0.08, 0.42), (0, -d / 2 - 0.04, z0 + 2.45), dark, rnd)
    tiles = shades("TileRoof", TILE, rnd, 3, 0.04)
    tile_roof(rnd, "TileRoof", w, d, 0.95, z0 + wall, tiles, overhang=0.32)
    for x in (-w / 2, w / 2):
        k.prism("PlasterGable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.93)], 0.05, (x, 0, z0 + wall), k.mat("PlasterWall", PLASTER), bevel=0.01)
    for sy in (-1,):  # (the little roof over the door)
        for i in range(8):
            do.ecyl("TileRoof", 0.06, 0.6, (-0.7 + i * 0.2, -d / 2 - 0.3, z0 + 2.12), rnd.choice(tiles), verts=6, rot=(math.pi / 2 - 0.5, 0, 0))
    straw_mats = [k.mat("StrawBale", c) for c in (STRAW, STRAW_PALE, STRAW_OLD)]
    straw_bale(rnd, (w / 2 + 0.6, -0.9, 0.0), (0.9, 0.44, 0.4), 0.1, straw_mats, k.mat("StrawLoose", STRAW_PALE), k.mat("RopeTwine", (0.62, 0.48, 0.30)))
    staves = shades("BarrelStave", WOOD, rnd, 3, 0.05)
    barrel(rnd, (-w / 2 - 0.45, -d / 2 + 0.4, 0.0), 0.24, 0.62, staves, k.mat("IronHoop", IRON))
    return finish("farm_kura_storehouse")


def farm_water_wheel():
    """A water wheel (suisha) on a small mill hut: a hut of upright boards with a plank roof, a big wheel of two rims,
    sixteen spokes and paddle boards (grouped under "WaterWheel" on the axle so the game turns it), a wooden channel on
    posts carrying water to its top, moss and drips."""
    k.reset()
    rnd = random.Random(471)
    w, d, wall = 2.2, 2.0, 1.9
    stones = shades("StoneFooting", STONES, rnd, 3, 0.05)
    for (x, y) in ((-w / 2, -d / 2), (w / 2, -d / 2), (-w / 2, d / 2), (w / 2, d / 2)):
        rock("StoneFooting", (0.3, 0.3, 0.22), (x, y, 0), rnd.choice(stones), rnd, sink=0.2)
    planks = shades("PlankHut", WOOD_OLD, rnd, 4, 0.05)
    plank_wall(rnd, -w / 2, w / 2, -d / 2, 0.18, wall, planks)
    plank_wall(rnd, -w / 2, w / 2, d / 2, 0.18, wall, planks)
    plank_wall(rnd, -d / 2, d / 2, -w / 2, 0.18, wall, planks, axis="y")
    plank_wall(rnd, -d / 2, d / 2, w / 2, 0.18, wall, planks, axis="y")
    posts = shades("PostHut", WOOD_DARK, rnd, 2, 0.04)
    for (x, y) in ((-w / 2, -d / 2), (w / 2, -d / 2), (-w / 2, d / 2), (w / 2, d / 2)):
        plank("PostHut", (0.12, 0.12, wall + 0.1), (x, y, (wall + 0.1) / 2 + 0.1), posts, rnd)
    roof = shades("PlankRoof", WOOD_DARK, rnd, 3, 0.05)
    for sy in (-1, 1):
        for i in range(8):
            yy = sy * (0.07 + i * 0.16)
            plank("PlankRoof", (w + 0.6, 0.17, 0.03), (0, yy, wall + 0.55 - abs(yy) * 0.42), roof, rnd, rot=(-sy * 0.4, 0, 0))
    plank_wall(rnd, -0.65, 0.05, -d / 2 - 0.03, 0.2, 1.5, shades("PlankDoor", (0.26, 0.20, 0.16), rnd, 2, 0.03), width=(0.14, 0.2), name="PlankDoor")
    before = {o.name for o in bpy.data.objects}
    r, ax, az = 1.25, w / 2 + 0.35, 1.25
    wheel = shades("WheelWood", (0.50, 0.38, 0.28), rnd, 3, 0.05)
    for dx in (-0.17, 0.17):
        pts = [(ax + dx, math.cos(i / 32 * math.tau) * r, az + math.sin(i / 32 * math.tau) * r) for i in range(33)]
        st.tube("WheelRim", pts, [0.05] * 33, wheel[0], ring=6, per=1)
    do.ecyl("WheelHub", 0.17, 0.5, (ax, 0, az), wheel[1], verts=12, rot=(0, math.pi / 2, 0))
    for i in range(16):
        a = i / 16 * math.tau
        for dx in (-0.17, 0.17):
            st.tube("WheelSpoke", [(ax + dx * 0.6, math.cos(a) * 0.15, az + math.sin(a) * 0.15), (ax + dx, math.cos(a) * (r - 0.03), az + math.sin(a) * (r - 0.03))],
                    [0.03, 0.025], wheel[2], ring=5, per=1)
        y, z = math.cos(a) * (r - 0.02), math.sin(a) * (r - 0.02)
        do.ebox("WheelPaddle", (0.42, 0.03, 0.3), (ax, y, az + z), rnd.choice(wheel), rot=(a + math.pi / 2, 0, 0))
    wheel_parts = [o for o in bpy.data.objects if o.name not in before]
    do.ecyl("WoodAxle", 0.07, 0.9, (w / 2 + 0.1, 0, az), posts[0], verts=10, rot=(0, math.pi / 2, 0))
    for y in (-0.9, -2.0, -3.1):
        plank("PostChannel", (0.1, 0.1, az + r + 0.05), (ax, y, (az + r + 0.05) / 2), posts, rnd)
    chan = shades("PlankChannel", WOOD_OLD, rnd, 3, 0.05)
    plank("PlankChannel", (0.32, 3.0, 0.04), (ax, -1.9, az + r + 0.1), chan, rnd, rot=(0.04, 0, 0))
    for dx in (-0.16, 0.16):
        plank("PlankChannel", (0.03, 3.0, 0.16), (ax + dx, -1.9, az + r + 0.18), chan, rnd, rot=(0.04, 0, 0))
    do.ebox("WaterChannel", (0.28, 2.95, 0.02), (ax, -1.9, az + r + 0.15), k.mat("WaterChannel", (0.50, 0.66, 0.70)), rot=(0.04, 0, 0))
    moss = k.mat("MossWood", MOSS)
    for i in range(6):
        k.blob("MossWood", (0.12, 0.3, 0.025), (ax + rnd.uniform(-0.12, 0.12), rnd.uniform(-3.0, -0.8), az + r + 0.13), moss, subdiv=1)
    st.finish("farm_water_wheel", OUT)
    empty = bpy.data.objects.new("WaterWheel", None)
    bpy.context.scene.collection.objects.link(empty)
    empty.location = (ax, 0, az)
    bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.data.materials and o.data.materials[0].name.startswith("WheelWood"):
            mw = o.matrix_world.copy()
            o.parent = empty
            o.matrix_world = mw
    k.export(os.path.join(OUT, "farm_water_wheel.glb"))
    print("PROP farm_water_wheel triangles", sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons))
    return "farm_water_wheel"


def farm_order_board():
    """The farm's order board (kosatsu): two weathered posts, a board of planks with paper orders pinned on it (red
    seals, brushed lines), a little tiled roof, a stone step, a hanging lantern."""
    k.reset()
    rnd = random.Random(472)
    posts = shades("PostBoard", WOOD_DARK, rnd, 2, 0.04)
    for x in (-0.85, 0.85):
        plank("PostBoard", (0.14, 0.14, 2.05), (x, 0, 1.025), posts, rnd)
    boards = shades("PlankBoard", (0.70, 0.58, 0.42), rnd, 3, 0.05)
    for j in range(6):
        plank("PlankBoard", (1.66, 0.04, 0.17), (0, 0, 0.82 + j * 0.172), boards, rnd)
    for z in (0.72, 1.86):
        plank("BeamBoard", (1.86, 0.08, 0.08), (0, 0, z), posts, rnd)
    paper = k.mat("PaperOrder", (0.98, 0.95, 0.88))
    seal = k.mat("PaintSeal", (0.86, 0.26, 0.20))
    ink = k.mat("Ink", (0.1, 0.08, 0.08))
    for (x, z, rz) in ((-0.55, 1.42, 0.05), (0.0, 1.3, -0.04), (0.55, 1.45, 0.03), (-0.3, 0.98, -0.06), (0.35, 0.98, 0.05)):
        do.ebox("PaperOrder", (0.34, 0.006, 0.42), (x, -0.025, z), paper, rot=(0, rz, 0))
        do.ecyl("PaintSeal", 0.035, 0.004, (x + 0.08, -0.03, z - 0.13), seal, verts=10, rot=(math.pi / 2, 0, 0))
        for l in range(4):
            do.ebox("Ink", (0.012, 0.004, 0.24), (x - 0.1 + l * 0.06, -0.03, z + 0.03), ink, rot=(0, rz, 0))
        do.ecyl("WoodPeg", 0.012, 0.03, (x, -0.035, z + 0.19), posts[0], verts=6, rot=(math.pi / 2, 0, 0))
    tiles = shades("TileRoof", TILE, rnd, 3, 0.04)
    small_tile_roof(rnd, 2.3, 2.32, 0.42, 0.5, tiles)
    rock("StoneStep", (1.2, 0.5, 0.14), (0, -0.45, 0), k.mat("StoneStep", STONES), rnd, sink=0.4, yaw=0.0)
    chochin(rnd, (1.05, -0.12, 1.55), 0.1, 0.24, k.mat("PaperLantern", (0.86, 0.22, 0.16), glow=True), k.mat("LacquerCap", (0.12, 0.1, 0.1)))
    return finish("farm_order_board")


def gate_small_a():
    """A small garden gate (kabuki-mon style): two posts on stone footings, a tie beam, a little tiled roof, a pair of
    lattice doors of thin slats, one ajar."""
    k.reset()
    rnd = random.Random(473)
    posts = shades("PostGate", WOOD_DARK, rnd, 2, 0.04)
    for x in (-1.0, 1.0):
        rock("StoneFooting", (0.3, 0.3, 0.16), (x, 0, 0), k.mat("StoneFooting", STONES), rnd, sink=0.3)
        plank("PostGate", (0.13, 0.13, 2.25), (x, 0, 1.13), posts, rnd)
    plank("BeamGate", (2.3, 0.12, 0.14), (0, 0, 2.2), posts, rnd)
    plank("BeamGate", (2.1, 0.08, 0.08), (0, 0, 1.95), posts, rnd)
    tiles = shades("TileRoof", TILE, rnd, 3, 0.04)
    small_tile_roof(rnd, 2.6, 2.56, 0.5, 0.45, tiles)
    slat = shades("WoodSlat", WOOD, rnd, 2, 0.04)
    for side, (x0, yaw) in enumerate(((-0.93, 0.0), (0.93, 2.6))):
        for i in range(8):
            u = 0.05 + i * 0.11
            x = x0 + (u if side == 0 else -u * math.cos(0.55))
            y = 0 if side == 0 else -u * math.sin(0.55)
            do.ebox("WoodSlat", (0.025, 0.025, 1.6), (x, y, 0.95), rnd.choice(slat))
        for z in (0.3, 1.0, 1.65):
            mid = (x0 + 0.45, 0) if side == 0 else (x0 - 0.45 * math.cos(0.55), -0.45 * math.sin(0.55))
            do.ebox("WoodSlat", (0.9, 0.03, 0.04), (mid[0], mid[1], z), slat[0], rot=(0, 0, 0 if side == 0 else -0.55))
    do.ebox("StoneSill", (1.9, 0.3, 0.06), (0, 0, 0.03), k.mat("StoneSill", STONES), bevel=0.01)
    return finish("gate_small_a")


def pile(name, x, y, top, bottom, r, mat):
    do.ecyl(name, r, top - bottom, (x, y, (top + bottom) / 2), mat, verts=10)


def deck(rnd, x0, x1, y0, y1, z, mats, along="y"):
    """Deck boards with gaps, each its own width and shade, nail heads at the joists."""
    if along == "y":
        x = x0
        while x < x1 - 0.02:
            bw = rnd.uniform(0.15, 0.22)
            plank("PlankDeck", (bw - 0.012, y1 - y0, 0.04), (x + bw / 2, (y0 + y1) / 2, z), mats, rnd)
            x += bw
    else:
        y = y0
        while y < y1 - 0.02:
            bw = rnd.uniform(0.15, 0.22)
            plank("PlankDeck", (x1 - x0, bw - 0.012, 0.04), ((x0 + x1) / 2, y + bw / 2, z), mats, rnd)
            y += bw


def boardwalk_a():
    """A low boardwalk over the shallows: deck boards on joists and round piles going down into the water, cross
    bracing, weed at the waterline."""
    k.reset()
    rnd = random.Random(474)
    piles = k.mat("LogPile", WOOD_OLD)
    for x in (-1.8, 0.0, 1.8):
        for y in (-1.2, 1.2):
            pile("LogPile", x, y, 0.66, -2.5, 0.08, piles)
    joist = shades("BeamJoist", WOOD_DARK, rnd, 2, 0.04)
    for x in (-1.8, 0.0, 1.8):
        plank("BeamJoist", (0.12, 2.6, 0.12), (x, 0, 0.62), joist, rnd)
    deck(rnd, -2.0, 2.0, -1.35, 1.35, 0.7, shades("PlankDeck", WOOD_OLD, rnd, 4, 0.06), along="x")
    for x in (-0.9, 0.9):
        do.ebox("BeamBrace", (1.9, 0.06, 0.08), (x, 1.2, 0.0), joist[0], rot=(0, 0.7, 0))
    slime = k.mat("WeedSlime", (0.30, 0.40, 0.24))
    for x in (-1.8, 0.0, 1.8):
        for y in (-1.2, 1.2):
            do.ecyl("WeedSlime", 0.088, 0.14, (x, y, -0.02), slime, verts=10)
    return finish("boardwalk_a")


def pier_straight_a():
    """A straight pier: deck boards across joists on pairs of round piles, a low railing of posts and a rope, cleats."""
    k.reset()
    rnd = random.Random(475)
    piles = k.mat("LogPile", WOOD_OLD)
    joist = shades("BeamJoist", WOOD_DARK, rnd, 2, 0.04)
    for y in (-3.6, -1.2, 1.2, 3.6):
        for x in (-1.05, 1.05):
            pile("LogPile", x, y, 0.62, -2.5, 0.09, piles)
        plank("BeamJoist", (2.3, 0.12, 0.12), (0, y, 0.6), joist, rnd)
    for x in (-1.05, 1.05):
        plank("BeamJoist", (0.1, 8.0, 0.1), (x, 0, 0.5), joist, rnd)
    deck(rnd, -1.2, 1.2, -4.0, 4.0, 0.7, shades("PlankDeck", WOOD_OLD, rnd, 4, 0.06), along="x")
    rope = k.mat("RopeRail", (0.62, 0.50, 0.32))
    for x in (-1.15,):
        for y in (-3.6, -1.2, 1.2, 3.6):
            plank("PostRail", (0.08, 0.08, 0.6), (x, y, 1.0), joist, rnd)
        st.tube("RopeRail", [(x, -3.6, 1.25), (x, -2.4, 1.15), (x, -1.2, 1.25), (x, 0.0, 1.15), (x, 1.2, 1.25), (x, 2.4, 1.15), (x, 3.6, 1.25)],
                [0.012] * 7, rope, ring=4, per=3)
    for y in (-2.4, 2.4):
        do.ebox("IronCleat", (0.18, 0.05, 0.05), (1.1, y, 0.75), k.mat("IronCleat", IRON))
    return finish("pier_straight_a")


def pier_end_platform():
    """The pier's end: a square platform of deck boards on piles, a railing of posts and rails round three sides, a
    lantern post, a bench, coiled rope and a mooring post."""
    k.reset()
    rnd = random.Random(476)
    piles = k.mat("LogPile", WOOD_OLD)
    joist = shades("BeamJoist", WOOD_DARK, rnd, 2, 0.04)
    for x in (-2.3, -0.8, 0.8, 2.3):
        for y in (-2.3, -0.8, 0.8, 2.3):
            if abs(x) < 2 and abs(y) < 2 and rnd.random() < 0.5:
                continue
            pile("LogPile", x, y, 0.62, -2.5, 0.1, piles)
    for y in (-2.3, -0.8, 0.8, 2.3):
        plank("BeamJoist", (4.9, 0.12, 0.12), (0, y, 0.6), joist, rnd)
    deck(rnd, -2.5, 2.5, -2.5, 2.5, 0.7, shades("PlankDeck", WOOD_OLD, rnd, 4, 0.06), along="y")
    rail = shades("PlankRail", WOOD_DARK, rnd, 2, 0.04)
    for (a, b) in (((-2.4, -2.4), (-2.4, 2.4)), ((-2.4, 2.4), (2.4, 2.4)), ((2.4, 2.4), (2.4, -2.4))):
        a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
        n = 5
        for i in range(n + 1):
            p = a.lerp(b, i / n)
            plank("PostRail", (0.08, 0.08, 0.75), (p.x, p.y, 1.07), rail, rnd)
        mid = a.lerp(b, 0.5)
        horiz = abs(b.x - a.x) > abs(b.y - a.y)
        for z in (1.0, 1.4):
            plank("PlankRail", ((b - a).length if horiz else 0.05, 0.05 if horiz else (b - a).length, 0.06), (mid.x, mid.y, z), rail, rnd)
    plank("PostLantern", (0.1, 0.1, 2.2), (-2.4, -2.4, 1.8), rail, rnd)
    chochin(rnd, (-2.2, -2.4, 2.6), 0.13, 0.32, k.mat("PaperLantern", (0.96, 0.90, 0.78), glow=True), k.mat("LacquerCap", (0.12, 0.1, 0.1)))
    for i in range(3):
        rope_ring("RopeCoil", (1.6, -1.6, 0.74 + i * 0.025), 0.22 - i * 0.04, 0.02, k.mat("RopeCoil", (0.62, 0.50, 0.32)))
    return finish("pier_end_platform")


def fence_plaster_wall_a():
    """A plastered garden wall (tsuiji-bei): a footing of stones, a white plaster wall with a darker band of exposed
    timber, a little tiled coping roof along its top."""
    k.reset()
    rnd = random.Random(477)
    stones = shades("StoneFooting", STONES, rnd, 4, 0.05)
    x = -1.0
    while x < 1.0:
        bw = rnd.uniform(0.25, 0.4)
        rock("StoneFooting", (bw, 0.5, 0.3), (x + bw / 2, 0, 0), rnd.choice(stones), rnd, sink=0.05, yaw=0.0)
        x += bw * 0.92
    do.ebox("PlasterWall", (2.0, 0.42, 1.0), (0, 0, 0.78), k.mat("PlasterWall", PLASTER), bevel=0.02)
    for x in (-0.98, 0.0, 0.98):
        do.ebox("PostWall", (0.1, 0.44, 1.02), (x, 0, 0.78), k.mat("PostWall", WOOD_DARK))
    do.ebox("BeamWall", (2.0, 0.44, 0.08), (0, 0, 1.25), k.mat("PostWall", WOOD_DARK))
    tiles = shades("TileRoof", TILE, rnd, 3, 0.04)
    small_tile_roof(rnd, 2.1, 1.5, 0.34, 0.45, tiles, ridge_r=0.07)
    return finish("fence_plaster_wall_a")


def fence_stone_wall_a():
    """A low garden wall of fitted natural stones, moss and ferns on its top."""
    k.reset()
    rnd = random.Random(478)
    mats = shades("StoneWall", STONES, rnd, 5, 0.06)
    for row in range(4):
        x = -1.05 + rnd.uniform(0, 0.1)
        while x < 1.05:
            w = rnd.uniform(0.2, 0.34)
            h = rnd.uniform(0.16, 0.22)
            rock("StoneWall", (w, 0.48, h), (x + w / 2, rnd.uniform(-0.02, 0.02), row * 0.19), rnd.choice(mats), rnd, sink=0.0, yaw=rnd.uniform(-0.06, 0.06))
            x += w * 0.92
    moss = k.mat("MossStone", MOSS)
    for i in range(10):
        k.blob("MossStone", (rnd.uniform(0.12, 0.25), 0.3, 0.03), (rnd.uniform(-0.95, 0.95), rnd.uniform(-0.05, 0.05), 0.8), moss, subdiv=1)
    fronds = do._fern_fronds(rnd, (0.5, 0.0, 0.8), 7, (0.15, 0.25))
    st.leaves("FernLeaflets", fronds, st.GREEN, rnd, 12, 0.03, "leafatlas_willow", (0, 3), droop=0.5, along=(0.12, 1.0),
              frame=(Vector((0.5, 0, 0.9)), 0.3))
    return finish("fence_stone_wall_a", vertex_colours=True)


def komainu(rnd, loc, yaw, open_mouth, stone, plinth_mats):
    """A komainu guardian dog in stone, seated on a tall plinth: a muscular chest, the curly mane in rows of round
    curls, a broad head (one mouth open, one shut), front legs straight, a curled tail of curls, moss in the hollows."""
    x, y, z = loc
    c, s = math.cos(yaw), math.sin(yaw)
    P = lambda dx, dy, dz: (x + dx * c - dy * s, y + dx * s + dy * c, z + dz)
    k.box("StonePlinth", (0.55, 0.55, 0.9), P(0, 0, 0.45), plinth_mats[0], bevel=0.03, rot=(0, 0, yaw), segments=1)
    k.box("StonePlinth", (0.65, 0.65, 0.12), P(0, 0, 0.96), plinth_mats[1], bevel=0.03, rot=(0, 0, yaw), segments=1)
    zb = 1.02
    k.blob("StoneKomainu", (0.34, 0.42, 0.3), P(0, 0.05, zb + 0.16), stone, rot=(0, 0, yaw), subdiv=2)
    k.blob("StoneKomainu", (0.3, 0.26, 0.4), P(0, -0.1, zb + 0.38), stone, rot=(0.25, 0, yaw), subdiv=2)
    for sx in (-0.09, 0.09):
        do.ecyl("StoneKomainu", 0.05, 0.36, P(sx, -0.18, zb + 0.18), stone, verts=8)
        k.blob("StoneKomainu", (0.08, 0.1, 0.05), P(sx, -0.21, zb + 0.02), stone, rot=(0, 0, yaw), subdiv=1)
    k.blob("StoneKomainu", (0.3, 0.26, 0.26), P(0, -0.2, zb + 0.66), stone, rot=(0, 0, yaw), subdiv=2)
    k.blob("StoneKomainu", (0.16, 0.1, 0.1), P(0, -0.34, zb + 0.61), stone, rot=(0, 0, yaw), subdiv=1)  # (the muzzle)
    if open_mouth:
        k.blob("StoneShadow", (0.1, 0.03, 0.04), P(0, -0.39, zb + 0.57), k.mat("StoneShadow", (0.30, 0.29, 0.27)), rot=(0, 0, yaw), subdiv=1)
    for sx in (-0.07, 0.07):
        k.blob("StoneShadow", (0.035, 0.02, 0.025), P(sx, -0.32, zb + 0.7), k.mat("StoneShadow", (0.30, 0.29, 0.27)), rot=(0, 0, yaw), subdiv=1)
    for i in range(18):  # (the mane: rows of round curls round the head and down the back)
        a = i / 18 * math.tau
        k.blob("StoneCurl", (0.07, 0.07, 0.07), P(math.cos(a) * 0.16, -0.12 + math.sin(a) * 0.12, zb + 0.6 + math.sin(a * 2) * 0.05), stone, subdiv=1)
    for i in range(6):  # (the tail: a cluster of curls against the back)
        k.blob("StoneCurl", (0.09, 0.07, 0.09), P(rnd.uniform(-0.09, 0.09), 0.24, zb + 0.18 + rnd.uniform(0, 0.16)), stone, subdiv=1)
    moss = k.mat("MossStone", MOSS)
    for i in range(4):
        k.blob("MossStone", (0.1, 0.08, 0.02), P(rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), 0.9), moss, subdiv=1)


def shrine_komainu_pair():
    """The shrine's pair of komainu facing each other across the path, one mouth open (a), one closed (un)."""
    k.reset()
    rnd = random.Random(479)
    stone = k.mat("StoneKomainu", (0.70, 0.69, 0.64))
    plinths = shades("StonePlinth", STONES, rnd, 2, 0.04)
    komainu(rnd, (-1.75, 0, 0), -math.pi / 2 + math.pi, True, stone, plinths)
    komainu(rnd, (1.75, 0, 0), math.pi / 2 + math.pi, False, stone, plinths)
    for o in bpy.data.objects:  # (the dogs half again as big on their plinths: they read at the shrine's scale)
        if o.type == "MESH" and o.data.materials and o.data.materials[0].name.startswith(("StoneKomainu", "StoneCurl", "StoneShadow")):
            for v in o.data.vertices:
                w = o.matrix_world @ v.co
                cx = -1.75 if w.x < 0 else 1.75
                nw = Vector((cx + (w.x - cx) * 1.5, w.y * 1.5, 1.02 + (w.z - 1.02) * 1.5))
                v.co = o.matrix_world.inverted() @ nw
    return finish("shrine_komainu_pair")


def thatch_fringe_strip():
    """D208: the loose straw hanging at a thatched eave, real strands in place of the painted fringe card. Built in a
    card's own frame (a 1 x 1 plane in X-Y, +Y up, Z out of it) so the game puts it exactly where each card hung:
    strands from the top edge down to different lengths, splaying a little, bowing outward, a few shorter tufts."""
    k.reset()
    rnd = random.Random(480)
    mats = [k.mat("StrawFringe", c) for c in ((0.78, 0.64, 0.40), (0.70, 0.56, 0.34), (0.84, 0.72, 0.48))]
    for i in range(52):
        x = rnd.uniform(-0.5, 0.5)
        length = rnd.uniform(0.55, 1.0)
        top = Vector((x, 0.5, rnd.uniform(-0.02, 0.02)))
        bot = top + Vector((rnd.uniform(-0.06, 0.06), -length, rnd.uniform(0.02, 0.08)))
        mid = top.lerp(bot, 0.5) + Vector((0, 0, 0.04))
        st.tube("StrawFringe", [tuple(top), tuple(mid), tuple(bot)], [0.007, 0.006, 0.003], rnd.choice(mats), ring=3, per=1)
    return finish("thatch_fringe_strip")


# --- D1131: the market's defences against the giant spirits (docs/requests/market-event-01.md Phase 3) -------------
def defence_brazier_a():
    """A kagaribi brazier: three pale wooden legs crossed and tied with rope a little above the middle, an iron
    basket of bands and hoops on top (each band its own rust), split logs heaped in it, charred at the top, a ring of
    stones round the feet against sparks. The fire itself is the game's (lights and sparks)."""
    k.reset()
    rnd = random.Random(1131)
    legs = shades("WoodLeg", WOOD, rnd, 3, 0.05)
    tie = 1.0
    for i in range(3):
        a = i / 3 * math.tau + 0.3
        foot = Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.0))
        top = Vector((-math.cos(a) * 0.16, -math.sin(a) * 0.16, 1.32))
        st.tube("WoodLeg", [tuple(foot), tuple(foot.lerp(top, 0.5)), tuple(top)], [0.04, 0.036, 0.032], rnd.choice(legs), ring=8, per=1)
    rope_ring("Rope", (0, 0, 0), 0.075, 0.018, k.mat("Rope", STRAW_OLD), z=tie)
    rope_ring("Rope", (0, 0, 0), 0.07, 0.016, k.mat("Rope", STRAW_OLD), z=tie + 0.05)
    irons = [k.mat("IronBasket", jit(IRON, rnd, 0.05)) for _ in range(3)]
    rust = k.mat("IronRust", (0.42, 0.26, 0.18))
    for z, r in ((1.18, 0.2), (1.32, 0.26), (1.46, 0.3)):  # (open hoops, the fire seen through them)
        ring = [(math.cos(i / 28 * math.tau) * r, math.sin(i / 28 * math.tau) * r, z) for i in range(29)]
        st.tube("IronBasket", ring, [0.014] * len(ring), rnd.choice(irons), ring=5, per=1)
    for i in range(10):
        a = i / 10 * math.tau
        st.tube("IronBasket", [(math.cos(a) * 0.2, math.sin(a) * 0.2, 1.17), (math.cos(a) * 0.26, math.sin(a) * 0.26, 1.32),
                               (math.cos(a) * 0.31, math.sin(a) * 0.31, 1.48)], [0.011, 0.011, 0.011],
                rust if i % 4 == 0 else rnd.choice(irons), ring=4, per=1)
    barks = shades("LogBark", BARK, rnd, 3, 0.05)
    ends = shades("LogEnd", END_GRAIN, rnd, 3, 0.05)
    char = k.mat("LogCharred", (0.12, 0.10, 0.09))
    for i in range(11):  # (split logs leaning in a cone, as a fire is laid)
        a = i / 11 * math.tau + rnd.uniform(-0.15, 0.15)
        base = Vector((math.cos(a) * rnd.uniform(0.2, 0.25), math.sin(a) * rnd.uniform(0.2, 0.25), 1.22))
        tip = Vector((math.cos(a + 2.4) * 0.04, math.sin(a + 2.4) * 0.04, rnd.uniform(1.62, 1.74)))
        log("LogSplit", tuple(base), tuple(tip), rnd.uniform(0.03, 0.045), rnd.choice(barks) if i % 3 else char, rnd.choice(ends), rnd)
    do.ecyl("Embers", 0.2, 0.04, (0, 0, 1.22), k.mat("Embers", (0.95, 0.42, 0.12), glow=True), verts=16)
    flames = [k.mat("FireFlame", c, glow=True) for c in ((1.0, 0.56, 0.16), (1.0, 0.74, 0.3))]
    for i in range(7):  # (flame tongues licking up between the logs: lit at night, the light's point)
        a = i / 7 * math.tau + rnd.uniform(-0.2, 0.2)
        r0 = rnd.uniform(0.04, 0.13)
        base = Vector((math.cos(a) * r0, math.sin(a) * r0, 1.3))
        h = rnd.uniform(0.32, 0.55)
        tip = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), h))
        st.tube("FireFlame", [tuple(base), tuple(base.lerp(tip, 0.45) + Vector((0.02, 0, 0))), tuple(tip)],
                [rnd.uniform(0.06, 0.08), 0.05, 0.004], flames[i % 2], ring=6, per=1)
    stones = shades("StoneRing", STONE, rnd, 4, 0.06)
    for i in range(18):  # (river stones touching, each its own size)
        a = i / 18 * math.tau + rnd.uniform(-0.05, 0.05)
        rock("StoneRing", (rnd.uniform(0.2, 0.26), rnd.uniform(0.17, 0.22), rnd.uniform(0.1, 0.14)),
             (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.04), rnd.choice(stones), rnd, sink=0.3, detail=2)
    do.ecyl("Ash", 0.5, 0.01, (0, 0, 0.005), k.mat("Ash", (0.30, 0.28, 0.26)), verts=24)
    return finish("defence_brazier_a")


def defence_shimenawa_gate_a():
    """A shimenawa rope gate over a path: two unpainted cedar posts on stone footings, a thick twisted straw rope
    sagging between them (thickest in the middle, tapering to the posts, bound at each end), white zigzag shide papers
    and straw tassels hanging from it."""
    k.reset()
    rnd = random.Random(1132)
    posts = shades("WoodPost", (0.66, 0.52, 0.38), rnd, 2, 0.04)
    stones = shades("StoneFooting", STONE, rnd, 2, 0.05)
    span = 1.3
    for sx in (-span, span):
        k.box("StoneFooting", (0.3, 0.3, 0.16), (sx, 0, 0.08), rnd.choice(stones), bevel=0.03, segments=1)
        do.ecyl("WoodPost", 0.085, 2.3, (sx, 0, 1.31), rnd.choice(posts), verts=12)
        do.ecyl("WoodPostCap", 0.095, 0.05, (sx, 0, 2.48), k.mat("CopperCap", (0.40, 0.56, 0.48)), verts=12)
    straw = [k.mat("StrawRope", jit(STRAW, rnd, 0.05)) for _ in range(3)]
    n = 24
    for s in range(3):  # (three strands twisted round each other)
        pts, rad = [], []
        for i in range(n + 1):
            t = i / n
            x = -span + t * 2 * span
            sag = 0.32 * math.sin(math.pi * t)
            thick = 0.05 + 0.08 * math.sin(math.pi * t)
            a = t * 9 * math.pi + s * math.tau / 3
            pts.append((x, math.cos(a) * thick * 0.55, 2.05 - sag + math.sin(a) * thick * 0.55))
            rad.append(thick * 0.62)
        st.tube("StrawRope", pts, rad, straw[s], ring=8, per=1)
    for sx in (-span, span):
        rope_ring("Rope", (sx, 0, 0), 0.1, 0.014, k.mat("Rope", STRAW_OLD), z=2.05)
    paper = k.mat("PaperShide", (0.98, 0.97, 0.94))
    for i, t in enumerate((0.25, 0.5, 0.75)):
        x = -span + t * 2 * span
        z = 2.05 - 0.32 * math.sin(math.pi * t) - 0.1
        for j in range(4):  # (the shide zigzag: four steps)
            do.ebox("PaperShide", (0.1, 0.006, 0.09), (x + (0.025 if j % 2 else -0.025), -0.08, z - j * 0.085), paper,
                    rot=(0, 0, 0), segments=1)
    for t in (0.375, 0.625):  # (straw tassels between the papers)
        x = -span + t * 2 * span
        top = 2.05 - 0.32 * math.sin(math.pi * t) - 0.08
        for _ in range(16):
            dx = rnd.uniform(-0.04, 0.04)
            strand("StrawTassel", (x + dx, -0.02, top), (x + dx * 1.6, -0.02 + rnd.uniform(-0.02, 0.02), top - rnd.uniform(0.28, 0.36)),
                   0.006, rnd.choice(straw), 0.02, rnd)
    return finish("defence_shimenawa_gate_a")


def finish(name, vertex_colours=False):
    st.finish(name, OUT)
    path = os.path.join(OUT, name + ".glb")
    (st.export if vertex_colours else k.export)(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("PROP", name, "triangles", tris)
    return name


PROPS = {f.__name__: f for f in (tatefuda_rent_a, fence_wood_short_a, farm_hay_bale, farm_trough, farm_firewood, farm_hazakake, farm_scarecrow, farm_well,
                                  farm_signpost, farm_debris_a, farm_hokora,
                                  nature_rocks_a, border_stones_a, stepping_stones_a, farm_terrace_wall_a, farm_paddy_a,
                                  orchard_plot_a, nature_tea_row_a, duck_a, weed_clump_a, weed_clump_b, planter_wood_a,
                                  pot_plant_a,
                                  bench_wood_a, bench_stone_a, bench_felt_a, bench_shogi_red_a, barrel_pile_a, crate_pile_a,
                                  handcart_a, rain_barrel_a, tsukubai_a, jizo_statue_a, stone_lantern_small_a,
                                  stone_lantern_tall_a, prop_andon_a, lantern_string_a, nobori_banner_a, nobori_banner_b,
                                  nobori_banner_c, wind_chime_stand_a, fence_wood_a, fence_bamboo_a, fence_bamboo_tall_a,
                                  beach_driftwood_a, daruma_stand_a, maneki_signboard_a, water_floating_lantern_a,
                                  water_mooring_post_a, lawn_flowers_a, lawn_mushrooms_a, lawn_reeds_a, lawn_stone_a,
                                  farm_kura_storehouse, farm_water_wheel, farm_order_board, gate_small_a, boardwalk_a,
                                  pier_straight_a, pier_end_platform, fence_plaster_wall_a, fence_stone_wall_a,
                                  thatch_fringe_strip, defence_brazier_a, defence_shimenawa_gate_a)}
# (shrine_komainu_pair is not built: made of blobs it read as a poodle, not a carved guardian; it needs a sculpted
# model, D207. The function stays as a start.)

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or list(PROPS):
        PROPS[n]()
