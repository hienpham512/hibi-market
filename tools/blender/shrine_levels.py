"""D1229 (the owner chose "upgrade the model": each shrine's and the old temple's level its own model, reading from the
default camera better than D1181's dressing): level 2 and level 3 of the four guardian buildings, each built on its
own level-1 model (kept as it is, in the same place and size) with the pieces a real shrine or temple gains:

  roadside shrine  2: a small vermilion torii before it, a straw shimenawa rope with paper shide under its eave
                   3: + a pair of stone lanterns, paper lanterns hung at the eave, a gold jewel on the ridge
  Inari shrine     2: a shimenawa on the hall, an offering box at its step, red nobori banners along the way in
                   3: + two more torii in the tunnel, a pair of stone lanterns, gold ornaments on the ridge's ends
  Jizo             2: colourful pinwheels and flower vases at its feet
                   3: + a pair of stone lanterns and red cloth banners
  old temple       2: a great bronze incense burner before the steps, two big paper lanterns at the front eave
                   3: + a second stone lantern (the pair), gold ornaments at the ridge's ends, a temple curtain
                      across the front

  blender -b --factory-startup --python tools/blender/shrine_levels.py -- [name ...]

Writes assets/models/world/<model>_lv2.glb and _lv3.glb. The front is -Y (Blender; +Z in Godot); places on the
building are found by casting rays at it, so each piece sits on what is there.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WORLD = os.path.join(ROOT, "assets", "models", "world")

VERMILION = (0.86, 0.27, 0.16)
STRAW = (0.86, 0.74, 0.46)
PAPER = (0.98, 0.97, 0.92)
STONE = (0.62, 0.6, 0.56)
WOOD_DARK = (0.32, 0.2, 0.12)
GOLD = (0.95, 0.75, 0.3)
BRONZE = (0.42, 0.36, 0.26)
RED_CLOTH = (0.78, 0.16, 0.14)


# --- what is there ----------------------------------------------------------------------------------------------------

def bounds():
    pts = []
    for o in bpy.data.objects:
        if o.type == "MESH":
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def hit(origin, direction):
    """The first surface along the ray (a point), or None."""
    dg = bpy.context.evaluated_depsgraph_get()
    ok, at, _n, _i, _o, _m = bpy.context.scene.ray_cast(dg, Vector(origin), Vector(direction).normalized())
    return at if ok else None


def face_y(x, z, lo):
    """How far forward (-Y) the building comes at (x, z): the first thing a ray from the front meets."""
    p = hit((x, lo.y - 5.0, z), (0, 1, 0))
    return p.y if p is not None else lo.y


def top_z(x, y, hi):
    p = hit((x, y, hi.z + 5.0), (0, 0, -1))
    return p.z if p is not None else hi.z


# --- the pieces -------------------------------------------------------------------------------------------------------

def torii(at, width, height, name="Torii"):
    """A vermilion torii: two posts, the kasagi (black-capped, its ends curving up) and the nuki below it."""
    x, y, z = at
    post = width * 0.065
    red = k.mat("ToriiRed", VERMILION)
    black = k.mat("ToriiCap", (0.12, 0.1, 0.1))
    for s in (-1, 1):
        k.cyl(name + "Post", post * 0.5, height * 0.88, (x + s * width * 0.36, y, z + height * 0.44), red, verts=14)
        k.cyl(name + "Foot", post * 0.62, height * 0.06, (x + s * width * 0.36, y, z + height * 0.03), black, verts=14)
    k.box(name + "Nuki", (width * 0.86, post * 0.7, post * 0.75), (x, y, z + height * 0.7), red, bevel=0.01)
    k.box(name + "Kasagi", (width * 1.06, post * 1.1, post * 0.9), (x, y, z + height * 0.88), red, bevel=0.01)
    k.box(name + "Cap", (width * 1.16, post * 1.25, post * 0.5), (x, y, z + height * 0.88 + post * 0.68), black, bevel=0.01)
    for s in (-1, 1):  # (the ends sweep up)
        k.box(name + "Tip", (width * 0.12, post * 1.25, post * 0.5), (x + s * width * 0.6, y, z + height * 0.88 + post * 0.9), black,
              bevel=0.01, rot=(0, s * math.radians(-14), 0))
    k.box(name + "Gakuzuka", (post * 0.7, post * 0.6, height * 0.16), (x, y, z + height * 0.79), red, bevel=0.005)


def shimenawa(x0, x1, y, z, thick, sag, shide=3, name="Rope"):
    """A twisted straw rope hung between two points, sagging in the middle, with white zigzag paper shide below."""
    straw = k.mat("Straw", STRAW, grain=True)
    paper = k.mat("ShidePaper", PAPER)
    n = 14
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((x0 + (x1 - x0) * t, y, z - sag * 4 * t * (1 - t))))
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        mid = (a + b) / 2
        d = b - a
        ang = math.atan2(d.z, d.x)
        r = thick * (0.5 + 0.18 * math.sin(math.pi * (i + 0.5) / n))  # (thicker in the middle)
        k.cyl(name, r, d.length * 1.08, mid, straw, verts=10, rot=(0, math.pi / 2 - ang, 0))
        k.cyl(name + "Twist", r * 0.55, d.length * 0.7, mid + Vector((0, -r * 0.6, r * 0.35)), straw, verts=8,
              rot=(0, math.pi / 2 - ang, 0))
    for j in range(shide):
        t = (j + 1) / (shide + 1)
        top = Vector((x0 + (x1 - x0) * t, y - thick * 0.6, z - sag * 4 * t * (1 - t) - thick * 0.4))
        step = thick * 1.1
        for s in range(4):  # (four folds, each hanging a little out to the other side)
            off = (s % 2) * step * 0.45
            k.box(name + "Shide", (step * 0.8, 0.004 + thick * 0.04, step * 0.95), (top.x + off, top.y, top.z - step * (s + 0.5)), paper,
                  bevel=0)
    # (the straw tassels hanging between)
    for j in range(shide + 1):
        t = (j + 0.5) / (shide + 1)
        p = Vector((x0 + (x1 - x0) * t, y, z - sag * 4 * t * (1 - t) - thick * 0.5))
        k.cyl(name + "Tassel", thick * 0.22, thick * 1.6, p - Vector((0, 0, thick * 0.8)), straw, verts=8, r2=thick * 0.05)


def offering_box(at, w, name="Saisen"):
    """A saisen box: dark wood, slats on top, a gold crest on its front."""
    x, y, z = at
    wood = k.mat("OfferingWood", WOOD_DARK, grain=True)
    gold = k.mat("Gold", GOLD)
    h = w * 0.55
    d = w * 0.5
    k.box(name, (w, d, h), (x, y, z + h / 2), wood, bevel=0.01)
    with k.unchunked():
        for i in range(5):
            k.box(name + "Slat", (w * 0.9, d * 0.08, w * 0.05), (x, y - d * 0.35 + i * d * 0.18, z + h + w * 0.02), wood, bevel=0)
    k.cyl(name + "Crest", w * 0.11, 0.01 + w * 0.02, (x, y - d / 2 - 0.006, z + h * 0.55), gold, verts=16, rot=(math.pi / 2, 0, 0))


def stone_lantern(at, height, name="Toro"):
    """A stone lantern (ishi-dōrō): footing, post, the platform, the fire box (glowing), its curved cap, the jewel."""
    x, y, z = at
    st = k.mat("LanternStone", STONE, grain=True)
    glow = k.mat("LanternFire", (1.0, 0.82, 0.5), glow=True)
    u = height
    k.cyl(name + "Foot", u * 0.17, u * 0.07, (x, y, z + u * 0.035), st, verts=6)
    k.cyl(name + "Post", u * 0.07, u * 0.38, (x, y, z + u * 0.26), st, verts=12)
    k.cyl(name + "Deck", u * 0.15, u * 0.06, (x, y, z + u * 0.48), st, verts=6)
    k.box(name + "Box", (u * 0.2, u * 0.2, u * 0.17), (x, y, z + u * 0.595), st, bevel=0.01)
    k.box(name + "Fire", (u * 0.13, u * 0.215, u * 0.1), (x, y, z + u * 0.6), glow, bevel=0)
    k.cyl(name + "Cap", u * 0.24, u * 0.12, (x, y, z + u * 0.74), st, verts=6, r2=u * 0.05)
    k.blob(name + "Jewel", (u * 0.07, u * 0.07, u * 0.09), (x, y, z + u * 0.84), st)


def paper_lantern(at, size, colour=RED_CLOTH, name="Chochin"):
    """A hanging chōchin: a glowing round paper body, dark rims, its cord."""
    x, y, z = at
    body = k.mat("ChochinPaper", colour, glow=True)
    rim = k.mat("ChochinRim", (0.12, 0.1, 0.1))
    k.blob(name, (size * 0.5, size * 0.5, size * 0.62), (x, y, z), body)
    for s in (-1, 1):
        k.cyl(name + "Rim", size * 0.3, size * 0.08, (x, y, z + s * size * 0.6), rim, verts=14)
    k.cyl(name + "Cord", size * 0.03, size * 0.5, (x, y, z + size * 0.9), rim, verts=6)


def nobori(at, height, colour=RED_CLOTH, name="Nobori"):
    """A tall nobori banner: a bamboo pole with the cloth hung from its cross bar."""
    x, y, z = at
    pole = k.mat("BambooPole", (0.55, 0.5, 0.32), grain=True)
    cloth = k.mat("NoboriCloth", colour)
    white = k.mat("NoboriWhite", PAPER)
    k.cyl(name + "Pole", height * 0.018, height, (x, y, z + height / 2), pole, verts=8)
    k.cyl(name + "Bar", height * 0.012, height * 0.2, (x + height * 0.1, y, z + height * 0.96), pole, verts=6, rot=(0, math.pi / 2, 0))
    k.box(name + "Cloth", (height * 0.19, 0.012, height * 0.7), (x + height * 0.105, y, z + height * 0.6), cloth, bevel=0)
    k.box(name + "Band", (height * 0.19, 0.016, height * 0.05), (x + height * 0.105, y, z + height * 0.93), white, bevel=0)


def pinwheel(at, height, colours, name="Kazaguruma"):
    """A kazaguruma: a stick and four bright paper blades, a little turned."""
    x, y, z = at
    stick = k.mat("PinwheelStick", (0.55, 0.45, 0.3))
    k.cyl(name + "Stick", height * 0.025, height, (x, y, z + height / 2), stick, verts=6)
    r = height * 0.28
    for i in range(4):
        a = i * math.pi / 2 + 0.3
        c = k.mat("Pinwheel%d" % i, colours[i % len(colours)])
        k.box(name + "Blade", (r, 0.008, r * 0.5), (x + math.cos(a) * r * 0.5, y - 0.01, z + height + math.sin(a) * r * 0.5), c, bevel=0,
              rot=(0, -a, 0))


def vase(at, height, name="Vase"):
    """A small bamboo vase of flowers (shikimi green, a few blossoms)."""
    x, y, z = at
    bamboo = k.mat("VaseBamboo", (0.45, 0.6, 0.3))
    leaf = k.mat("VaseLeaf", (0.25, 0.48, 0.22))
    bloom = k.mat("VaseBloom", (0.98, 0.85, 0.35))
    k.cyl(name, height * 0.18, height * 0.6, (x, y, z + height * 0.3), bamboo, verts=10)
    rnd = random.Random(int(x * 100) + int(y * 100))
    for i in range(5):
        a = rnd.uniform(0, math.tau)
        k.blob(name + "Leaf", (height * 0.14, height * 0.14, height * 0.22),
               (x + math.cos(a) * height * 0.12, y + math.sin(a) * height * 0.12, z + height * (0.7 + rnd.uniform(0, 0.2))), leaf)
    for i in range(3):
        a = rnd.uniform(0, math.tau)
        k.blob(name + "Bloom", (height * 0.08,) * 3, (x + math.cos(a) * height * 0.1, y + math.sin(a) * height * 0.1, z + height * 0.95), bloom)


def incense_burner(at, height, name="Jokoro"):
    """A great bronze incense burner (jōkōro): legs, a round bowl, a roofed top, a thread of glowing incense."""
    x, y, z = at
    br = k.mat("Bronze", BRONZE)
    glow = k.mat("IncenseTip", (1.0, 0.55, 0.3), glow=True)
    for i in range(3):
        a = i * math.tau / 3
        k.cyl(name + "Leg", height * 0.04, height * 0.22, (x + math.cos(a) * height * 0.2, y + math.sin(a) * height * 0.2, z + height * 0.11), br, verts=8)
    k.cyl(name + "Bowl", height * 0.32, height * 0.24, (x, y, z + height * 0.33), br, verts=20, r2=height * 0.24)
    k.cyl(name + "Rim", height * 0.34, height * 0.04, (x, y, z + height * 0.46), br, verts=20)
    for i in range(4):
        a = i * math.tau / 4 + 0.4
        k.cyl(name + "Post", height * 0.025, height * 0.24, (x + math.cos(a) * height * 0.22, y + math.sin(a) * height * 0.22, z + height * 0.6), br, verts=6)
    k.cyl(name + "Roof", height * 0.36, height * 0.16, (x, y, z + height * 0.8), br, verts=8, r2=height * 0.06)
    k.blob(name + "Jewel", (height * 0.06,) * 3, (x, y, z + height * 0.93), k.mat("Gold", GOLD))
    k.cyl(name + "Ember", height * 0.15, height * 0.03, (x, y, z + height * 0.47), glow, verts=12)


def gold_jewel(at, size, name="Hoju"):
    """The flaming jewel (hōju) of gold that crowns a roof."""
    x, y, z = at
    gold = k.mat("Gold", GOLD)
    k.cyl(name + "Base", size * 0.35, size * 0.25, (x, y, z + size * 0.12), gold, verts=12, r2=size * 0.25)
    k.blob(name, (size * 0.42, size * 0.42, size * 0.5), (x, y, z + size * 0.6), gold)
    k.cyl(name + "Tip", size * 0.14, size * 0.35, (x, y, z + size * 1.1), gold, verts=8, r2=0.0)


def curtain(x0, x1, y, z, drop, name="Maku"):
    """A temple curtain (maku) across the front: purple-and-white panels hung in soft swags under a bar."""
    purple = k.mat("MakuPurple", (0.36, 0.2, 0.42))
    white = k.mat("MakuWhite", PAPER)
    n = 6
    w = (x1 - x0) / n
    for i in range(n):
        cx = x0 + w * (i + 0.5)
        k.box(name, (w * 0.98, 0.03, drop), (cx, y, z - drop / 2), purple if i % 2 == 0 else white, bevel=0)
        k.blob(name + "Swag", (w * 0.5, 0.05, drop * 0.18), (cx, y - 0.02, z - drop), purple if i % 2 == 0 else white)
    k.cyl(name + "Bar", drop * 0.05, x1 - x0, ((x0 + x1) / 2, y + 0.02, z), k.mat("Gold", GOLD), verts=8, rot=(0, math.pi / 2, 0))


# --- each building, each level -----------------------------------------------------------------------------------------

def roadside(level, lo, hi):
    W, H = hi.x - lo.x, hi.z - lo.z
    front = lo.y
    torii((0, front - 0.24, 0), W * 1.05, H * 0.74)
    fy = face_y(0, H * 0.62, Vector((lo.x, front + 0.05, lo.z)))
    shimenawa(-W * 0.36, W * 0.36, fy - 0.03, H * 0.66, H * 0.03, H * 0.05, shide=2)
    if level >= 3:
        for s in (-1, 1):
            stone_lantern((s * W * 0.95, front + 0.05, 0), H * 0.55)
            paper_lantern((s * W * 0.42, fy - 0.06, H * 0.56), H * 0.09)
        gold_jewel((0, (lo.y + hi.y) / 2, top_z(0, (lo.y + hi.y) / 2, hi)), H * 0.08)


def inari(level, lo, hi):
    W, D, H = hi.x - lo.x, hi.y - lo.y, hi.z - lo.z
    # (the torii tunnel runs up the middle, x = 0, from the way in to the hall: the hall's front is found past the
    # last torii)
    p = hit((0, -0.3, H * 0.4), (0, 1, 0))
    fy = p.y if p is not None else lo.y + D * 0.55
    shimenawa(-W * 0.16, W * 0.16, fy - 0.06, H * 0.5, H * 0.03, H * 0.04, shide=3)
    offering_box((0, fy - 0.3, 0), W * 0.09)
    for yy in (lo.y + D * 0.12, lo.y + D * 0.3):
        for s in (-1, 1):
            nobori((s * W * 0.2, yy, 0), H * 0.7)
    if level >= 3:
        for s in (-1, 1):
            stone_lantern((s * W * 0.36, lo.y + D * 0.08, 0), H * 0.42)
            paper_lantern((s * W * 0.12, fy - 0.1, H * 0.56), H * 0.07)
            ry = fy + D * 0.2
            gold_jewel((s * W * 0.16, ry, top_z(s * W * 0.16, ry, hi) - H * 0.02), H * 0.06)


def jizo(level, lo, hi):
    W, H = hi.x - lo.x, hi.z - lo.z
    front = lo.y
    colours = [(0.95, 0.3, 0.3), (0.98, 0.8, 0.25), (0.35, 0.6, 0.95), (0.5, 0.85, 0.45)]
    for s in (-1, 1):
        pinwheel((s * W * 0.42, front - 0.05, 0), H * 0.42, colours[::s])
        vase((s * W * 0.2, front - 0.08, 0), H * 0.14)
    if level >= 3:
        for s in (-1, 1):
            stone_lantern((s * W * 0.85, front + 0.15, 0), H * 0.6)
            nobori((s * W * 0.95 - 0.1, hi.y - 0.05, 0), H * 1.0)


def temple(level, lo, hi):
    W, D, H = hi.x - lo.x, hi.y - lo.y, hi.z - lo.z
    # (its own bronze burner stands before the steps at x = 0; the steps rise from y = -5.75 between cheeks at x = ±2.1)
    fy = face_y(0, H * 0.3, Vector((lo.x, -5.0, lo.z)))
    for s in (-1, 1):
        stone_lantern((s * 2.9, -6.4, 0), H * 0.26)
        paper_lantern((s * W * 0.16, fy - 0.4, H * 0.36), H * 0.09)
    if level >= 3:
        for s in (-1, 1):
            ry = (lo.y + hi.y) / 2
            gold_jewel((s * W * 0.27, ry, top_z(s * W * 0.27, ry, hi)), H * 0.05)
            nobori((s * 4.2, -7.6, 0), H * 0.5)
        curtain(-W * 0.2, W * 0.2, fy - 0.15, H * 0.3, H * 0.06)


BUILDINGS = {"shrine_mini_a": roadside, "shrine_inari": inari, "jizo_statue_a": jizo, "temple_main_hall": temple}


def build(name, level):
    k.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(WORLD, name + ".glb"))
    lo, hi = bounds()
    BUILDINGS[name](level, lo, hi)
    out = os.path.join(WORLD, "%s_lv%d.glb" % (name, level))
    k.export(out)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for n in (names or list(BUILDINGS)):
    for lv in (2, 3):
        build(n, lv)
