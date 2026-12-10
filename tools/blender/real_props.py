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


def finish(name, vertex_colours=False):
    st.finish(name, OUT)
    path = os.path.join(OUT, name + ".glb")
    (st.export if vertex_colours else k.export)(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("PROP", name, "triangles", tris)
    return name


PROPS = {f.__name__: f for f in (farm_hay_bale, farm_trough, farm_firewood, farm_hazakake, farm_scarecrow, farm_well,
                                  farm_signpost, farm_debris_a, farm_hokora)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or list(PROPS):
        PROPS[n]()
