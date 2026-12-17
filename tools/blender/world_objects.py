"""Phase C world objects, built in code (D55: no Tripo credits for objects; docs/object-prompts.md is the spec list:
each entry's prompt is the description of what to build). Chunky cozy proportions, bevelled boxes, thick posts,
deep eaves, a slight hand-made lean, detail painted not modelled (asset-pipeline 14-15), the same kit and palette as
the approved look-dev stall (tools/blender/lookdev_models.py), no outlines (D56).

  blender -b --factory-startup --python tools/blender/world_objects.py -- [ids]     # nothing: all

Writes assets/models/world/<id>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base centre, metres.
The cast stands about 1.0-1.3 m tall; counters sit at ~0.95 m, eaves at ~2.0-2.3 m (the look-dev stall's scale).
"""
import contextlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
k.TILE_VERTS = 6  # (round tiles: six sides read the same from the game camera, half the triangles)
k.SMALL_KEEP_SEGMENTS = 0.2  # (the chunky pass: pieces under 20 cm keep their own bevel segments; the triangle budget)

WOOD = (0.86, 0.64, 0.40)
WOOD_LIGHT = (0.96, 0.83, 0.60)
WOOD_DARK = (0.66, 0.46, 0.30)
CHARRED = (0.42, 0.30, 0.22)
CREAM = (0.98, 0.92, 0.78)
PLASTER = (0.97, 0.93, 0.84)
TILE = (0.34, 0.60, 0.62)      # soft teal kawara (Hibi Town's roof family, the look-dev stall)
TILE_GREY = (0.46, 0.50, 0.56)
VERMILION = (0.85, 0.30, 0.20)
FELT = (0.86, 0.26, 0.20)
STONE = (0.78, 0.76, 0.70)
STONE_DARK = (0.64, 0.62, 0.57)
STRAW = (0.86, 0.74, 0.46)
STRAW_DARK = (0.72, 0.60, 0.36)
BAMBOO = (0.78, 0.76, 0.46)
PAPER = (0.95, 0.52, 0.34)     # red-orange lantern paper, glows at night
PAPER_WHITE = (0.99, 0.94, 0.80)
SHOJI = (0.99, 0.95, 0.84)
IRON = (0.30, 0.28, 0.27)
BASKET = (0.86, 0.72, 0.48)


class Kit:
    """The shared materials of one object (made once per build, after k.reset())."""

    def __init__(self, seed):
        self.rnd = random.Random(seed)
        self.wood = k.mat("Wood", WOOD, grain=True)
        self.light = k.mat("WoodLight", WOOD_LIGHT, grain=True)
        self.dark = k.mat("WoodDark", WOOD_DARK, grain=True)
        self.charred = k.mat("WoodCharred", CHARRED, grain=True)
        self.planks = k.tones("Plank", WOOD, spread=0.1, grain=True)
        self.pale = k.tones("PlankPale", WOOD_LIGHT, spread=0.08, grain=True)
        self.stones = k.tones("Stone", STONE, spread=0.1)
        self.felt = k.mat("Felt", FELT)
        self.paper = k.mat("LanternPaper", PAPER, glow=True)
        self.paper_white = k.mat("LanternPaperWhite", PAPER_WHITE, glow=True)
        self.shoji = k.mat("Shoji", SHOJI, glow=True)
        self.plaster = k.mat("Plaster", PLASTER)
        self.tile = k.mat("Tile", TILE)
        self.straw = k.tones("Straw", STRAW, spread=0.08)
        self.bamboo = k.mat("Bamboo", BAMBOO)
        self.iron = k.mat("Iron", IRON)
        self.basket = k.mat("Basket", BASKET, grain=True)

    def lean(self, amount=0.012):
        return (self.rnd.uniform(-amount, amount), self.rnd.uniform(-amount, amount), 0)


# --- parts --------------------------------------------------------------------------------------------------------

def post(kt, x, y, z0, z1, size=0.11, mat=None):
    k.box("Post", (size, size, z1 - z0), (x, y, (z0 + z1) / 2), mat or kt.dark, bevel=0.025, rot=kt.lean(), segments=1)


def lantern(kt, name, loc, scale=1.0, paper=None, cord=0.2):
    """A round paper lantern (chōchin) hanging from a cord, lit at night."""
    p = [(0.0, 0), (0.12, 0.0), (0.18, 0.07), (0.2, 0.19), (0.18, 0.32), (0.12, 0.39), (0.0, 0.39)]
    x, y, z = loc
    k.lathe(name, [(r * scale, h * scale) for r, h in p], (x, y, z), paper or kt.paper, verts=12)
    for zz in (z, z + 0.39 * scale):
        k.cyl(name + "Cap", 0.12 * scale, 0.045 * scale, (x, y, zz), kt.dark, verts=10)
    if cord > 0:
        k.cyl(name + "Cord", 0.008, cord, (x, y, z + 0.39 * scale + cord / 2), kt.dark, verts=6)


def noren(kt, loc, width, height, texture, rod=True):
    x, y, z = loc  # z: the rod's height
    k.card("Noren", texture, (width, height), (x, y, z - height / 2 - 0.02), (math.pi / 2, 0, 0))
    if rod:
        k.box("NorenRod", (width + 0.14, 0.04, 0.04), (x, y, z), kt.dark, bevel=0.012, segments=1)


def sign(kt, loc, texture, size=(0.5, 0.5), glow=False, hang=0.0):
    x, y, z = loc
    k.box("SignBoard", (size[0] + 0.06, 0.05, size[1] + 0.06), (x, y + 0.03, z), kt.dark, bevel=0.015, segments=1)
    k.card("Sign", texture, size, (x, y - 0.002, z), (math.pi / 2, 0, 0), glow=glow)
    if hang > 0:
        for dx in (-0.4, 0.4):
            k.cyl("SignCord", 0.008, hang, (x + dx * size[0], y + 0.03, z + size[1] / 2 + hang / 2), kt.dark, verts=6)


def wheel(kt, name, loc, r, width=0.07):
    """A cart wheel on an axle along Y: a thick rim, a hub and six spokes."""
    x, y, z = loc
    k.cyl(name + "Rim", r, width, (x, y, z), kt.dark, verts=20, rot=(math.pi / 2, 0, 0))
    k.cyl(name + "RimIn", r - 0.06, width + 0.01, (x, y, z), kt.light, verts=20, rot=(math.pi / 2, 0, 0))
    k.cyl(name + "Hub", 0.07, width + 0.06, (x, y, z), kt.dark, verts=10, rot=(math.pi / 2, 0, 0))
    with k.unchunked():  # (the chunky pass made the spokes flush with the wheel's faces: now a clear step proud of them)
        for i in range(6):
            a = i * math.pi / 3
            k.box(name + "Spoke", (0.05, width + 0.03, r * 1.9), (x, y, z), kt.wood, bevel=0, rot=(0, a, 0))


def produce(kt, kind, loc, rnd, n=None):
    """A heap of vegetables on top of a basket or crate at loc (its top centre)."""
    x, y, z = loc
    if kind == "cabbage":
        mats = [k.mat("Cabbage", (0.66, 0.80, 0.46)), k.mat("Cabbage2", (0.58, 0.74, 0.40))]
        for i, (dx, dy, dz) in enumerate(((-0.07, -0.04, 0), (0.08, -0.03, 0), (0.0, 0.06, 0.0), (0.0, -0.0, 0.08))[:n or 4]):
            k.blob("Cabbage", (0.15, 0.15, 0.13), (x + dx, y + dy, z + 0.05 + dz), mats[i % 2], subdiv=1)
    elif kind == "daikon":
        white = k.mat("Daikon", (0.97, 0.95, 0.88))
        for i in range(n or 3):
            dy = -0.08 + i * 0.08
            k.cyl("DaikonRoot", 0.045, 0.42, (x, y + dy, z + 0.05), white, verts=8, r2=0.025, rot=(0, math.pi / 2, 0.15 * (i - 1)))
            k.card("DaikonLeaf", "daikon", (0.28, 0.28), (x - 0.3, y + dy, z + 0.12), (math.pi / 2, 0, math.pi / 2 + 0.3 * (i - 1)), shadow=False)
    elif kind == "carrot":
        orange = k.mat("Carrot", (0.94, 0.52, 0.22))
        for i in range(n or 6):
            dx, dy = rnd.uniform(-0.1, 0.1), rnd.uniform(-0.08, 0.08)
            k.cyl("Carrot", 0.03, 0.2, (x + dx, y + dy, z + 0.04), orange, verts=6, r2=0.005, rot=(math.pi / 2 - 0.2, 0, rnd.uniform(0, 6.28)))
        k.crossed_card("CarrotTops", "leaves_a", (0.22, 0.16), (x, y, z + 0.02))
    elif kind in ("eggplant", "tomato", "sweet_potato"):
        colour = {"eggplant": (0.42, 0.28, 0.50), "tomato": (0.88, 0.32, 0.24), "sweet_potato": (0.70, 0.36, 0.38)}[kind]
        m = k.mat(kind.title().replace("_", ""), colour)
        size = {"eggplant": (0.12, 0.07, 0.07), "tomato": (0.08, 0.08, 0.07), "sweet_potato": (0.14, 0.07, 0.06)}[kind]
        for i in range(n or 6):
            dx, dy = rnd.uniform(-0.1, 0.1), rnd.uniform(-0.08, 0.08)
            k.blob(kind, size, (x + dx, y + dy, z + 0.035 + (i // 4) * 0.05), m, rot=(0, 0, rnd.uniform(0, 3.14)), subdiv=1)


def basket(kt, kind, loc, rnd, r=0.17, h=0.16):
    x, y, z = loc
    k.cyl("Basket", r * 0.85, h, (x, y, z + h / 2), kt.basket, verts=12, r2=r)
    k.cyl("BasketRim", r + 0.01, 0.03, (x, y, z + h), kt.dark, verts=12)
    produce(kt, kind, (x, y, z + h - 0.02), rnd)


def crate(kt, kind, loc, rnd, size=(0.42, 0.32, 0.22)):
    x, y, z = loc
    k.box("Crate", size, (x, y, z + size[2] / 2), rnd.choice(kt.pale), bevel=0.02, segments=1)
    produce(kt, kind, (x, y, z + size[2] - 0.02), rnd)


def felt_bench(kt, loc, length=1.1, yaw=0.0, legs=True):
    """A bench with a red felt cloth (the teahouse shōgi)."""
    from mathutils import Matrix
    x, y, z = loc
    rot = Matrix.Rotation(yaw, 3, "Z")

    def at(dx, dy, dz):
        v = rot @ Vector((dx, dy, dz))
        return (x + v.x, y + v.y, z + v.z)
    if legs:
        for dx in (-length / 2 + 0.07, length / 2 - 0.07):
            for dy in (-0.15, 0.15):
                k.box("BenchLeg", (0.06, 0.06, 0.4), at(dx, dy, 0.2), kt.dark, bevel=0.012, rot=(0, 0, yaw), segments=1)
    k.box("BenchSeat", (length, 0.44, 0.05), at(0, 0, 0.42), kt.light, bevel=0.015, rot=(0, 0, yaw), segments=1)
    k.box("Felt", (length - 0.1, 0.48, 0.02), at(0, 0, 0.455), kt.felt, bevel=0.006, rot=(0, 0, yaw), segments=1)
    k.box("FeltDrape", (length - 0.1, 0.02, 0.12), at(0, -0.24, 0.4), kt.felt, bevel=0.005, rot=(0, 0, yaw), segments=1)


def parasol(kt, loc, tilt=(0.12, -0.1, 0)):
    """A big red paper parasol (nodate-gasa) on a pole, in a stone foot."""
    x, y, z = loc
    k.cyl("ParasolPole", 0.025, 1.8, (x, y, z + 0.9), kt.dark, verts=8, rot=tilt)
    k.box("ParasolStand", (0.24, 0.24, 0.1), (x, y, z + 0.05), k.mat("StoneDark", STONE_DARK), bevel=0.03, segments=1)
    top = (x - 0.1 + 0.2 * tilt[1], y - 0.2 * tilt[0] * 2, z + 1.8)
    k.cyl("Parasol", 0.9, 0.32, top, kt.felt, verts=14, r2=0.05, rot=tilt)
    k.cyl("ParasolUnder", 0.86, 0.28, (top[0], top[1], top[2] - 0.03), k.mat("ParasolInside", (0.96, 0.84, 0.66)), verts=14, r2=0.05, rot=tilt)


def brazier(kt, loc, kettle=True, grill=False):
    """A clay charcoal brazier (hibachi) with glowing coals; a cast-iron kettle on it, or a grill with skewers."""
    x, y, z = loc
    clay = k.mat("Clay", (0.66, 0.44, 0.32))
    k.lathe("Brazier", [(0.0, 0), (0.15, 0.0), (0.18, 0.05), (0.18, 0.2), (0.16, 0.22), (0.0, 0.22)], (x, y, z), clay, verts=12)
    k.cyl("Coals", 0.13, 0.02, (x, y, z + 0.215), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), verts=10)
    if kettle:
        k.lathe("Kettle", [(0.0, 0), (0.1, 0.0), (0.14, 0.06), (0.13, 0.14), (0.07, 0.18), (0.04, 0.2), (0.0, 0.2)], (x, y, z + 0.23), kt.iron, verts=12)
        k.cyl("KettleSpout", 0.018, 0.12, (x - 0.15, y, z + 0.33), kt.iron, verts=6, rot=(0, -0.9, 0))
        k.box("KettleHandle", (0.2, 0.02, 0.02), (x, y, z + 0.5), kt.iron, bevel=0.005, segments=1)
        for dx in (-0.1, 0.1):
            k.box("KettleBail", (0.02, 0.02, 0.1), (x + dx, y, z + 0.45), kt.iron, bevel=0.004, segments=1)
    if grill:
        k.box("Grill", (0.36, 0.2, 0.02), (x, y, z + 0.24), kt.iron, bevel=0.005, segments=1)
        dango_skewers(kt, (x, y, z + 0.27), lying=True)


def dango_skewers(kt, loc, n=3, lying=False):
    x, y, z = loc
    tints = ((0.98, 0.80, 0.82), (0.98, 0.95, 0.88), (0.72, 0.84, 0.56))
    for i in range(n):
        if lying:
            sx = x - 0.1 + i * 0.1
            k.cyl("Skewer", 0.006, 0.26, (sx, y, z), kt.light, verts=6, rot=(math.pi / 2, 0, 0))
            for j, tint in enumerate(tints):
                k.blob("Dango", (0.05, 0.05, 0.05), (sx, y - 0.06 + j * 0.055, z + 0.02), k.mat("Mochi", tint), subdiv=1)
        else:
            sx = x + i * 0.08
            k.cyl("Skewer", 0.006, 0.3, (sx, y, z + 0.08), kt.light, verts=6, rot=(0.3, 0, 0))
            for j, tint in enumerate(tints):
                k.blob("Dango", (0.055, 0.055, 0.055), (sx, y - 0.02 + j * 0.03, z + j * 0.07), k.mat("Mochi", tint), subdiv=1)


def mochi_tray(kt, loc):
    x, y, z = loc
    k.box("Tray", (0.46, 0.32, 0.03), (x, y, z + 0.015), k.mat("Tray", (0.74, 0.40, 0.28)), bevel=0.01, segments=1)
    for i, (mx, my) in enumerate(((-0.1, -0.06), (0.1, -0.06), (0.0, 0.07))):
        tint = ((0.98, 0.95, 0.88), (0.98, 0.80, 0.82), (0.72, 0.84, 0.56))[i % 3]
        k.blob("Mochi", (0.15, 0.14, 0.085), (x + mx, y + my, z + 0.07), k.mat("Mochi", tint), subdiv=1)


def tea_tray(kt, loc, cups=3):
    x, y, z = loc
    k.box("Tray", (0.36, 0.24, 0.025), (x, y, z + 0.012), k.mat("TrayLacquer", (0.30, 0.20, 0.18)), bevel=0.008, segments=1)
    cup = k.mat("Cup", (0.62, 0.70, 0.56))
    for i in range(cups):
        k.lathe("Cup", [(0.0, 0), (0.035, 0.0), (0.045, 0.06), (0.0, 0.06)], (x - 0.1 + i * 0.1, y, z + 0.025), cup, verts=10)


def stool(kt, loc):
    x, y, z = loc
    k.cyl("Stool", 0.16, 0.06, (x, y, z + 0.4), kt.light, verts=12)
    for a in range(3):
        ang = a * 2 * math.pi / 3
        k.box("StoolLeg", (0.04, 0.04, 0.4), (x + 0.1 * math.cos(ang), y + 0.1 * math.sin(ang), z + 0.2), kt.dark, bevel=0.01, segments=1)


THATCH = (0.66, 0.53, 0.34)  # (D179: weathered thatch, golden-brown going grey; baskets keep STRAW)


def lumpy(obj, strength=0.04, size=0.35, levels=2):
    """D179: an uneven, lumpy surface (a thatch's mass): a simple subdivision then a cloud-noise displacement along
    the normals, applied at export."""
    sub = obj.modifiers.new("Sub", "SUBSURF")
    sub.subdivision_type = "SIMPLE"
    sub.levels = sub.render_levels = levels
    tex = bpy.data.textures.get("LumpyClouds") or bpy.data.textures.new("LumpyClouds", "CLOUDS")
    tex.noise_scale = size
    dis = obj.modifiers.new("Lumps", "DISPLACE")
    dis.texture = tex
    dis.texture_coords = "GLOBAL"
    dis.strength = strength
    dis.mid_level = 0.5
    return obj


def straw_roof(kt, name, width, depth, rise, loc, overhang=0.3, thickness=0.22):
    """A thick thatched gable (kayabuki). D179, realistic: a thick rounded mass of weathered golden-brown straw laid in
    soft courses (each lapping the one below), the eave cut into a deep neat face of packed straw ends, a fringe of
    loose straw hanging from it, the bound ridge with moss and ferns."""
    thickness *= 1.35
    tones = k.tones("Thatch", THATCH, spread=0.07)
    s = math.atan2(rise, depth / 2)
    length = (depth / 2 + overhang) / math.cos(s)
    ridge = Vector((loc[0], loc[1], loc[2] + rise))
    W = width + overhang * 2
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))
        tilt = -side * s
        centre = ridge + down * (length / 2)
        lumpy(k.box(name + "Thatch", (W, length, thickness), tuple(centre), tones[1], bevel=0.14, rot=(tilt, 0, 0), segments=4), 0.06, 0.4)
        normal = Vector((0, side * math.sin(s), math.cos(s)))
        courses = 7
        for i in range(courses):
            f = 0.06 + 0.86 * i / courses
            at = ridge + down * (length * f) + normal * (thickness / 2 + 0.02 - 0.002 * i)
            lumpy(k.box(name + "ThatchCourse", (W + 0.02, length / courses + 0.06, 0.08), tuple(at), tones[(i * 2) % 3],
                        bevel=0.035, rot=(tilt, 0, 0), segments=1), 0.05, 0.3, levels=1)
        cut = ridge + down * (length - 0.03)
        k.box(name + "StrawCut", (W + 0.05, 0.14, thickness + 0.08), tuple(cut), k.mat("StrawCut", (0.6, 0.48, 0.3)),
              bevel=0.04, rot=(tilt, 0, 0), segments=2)
        edge = ridge + down * (length + 0.02) + normal * (-thickness * 0.15)
        n_cards = max(2, int(W / 0.55))
        for c in range(n_cards):  # (the loose straw hanging at the eave)
            x = -W / 2 + (c + 0.5) * W / n_cards
            at = edge + Vector((x + kt.rnd.uniform(-0.05, 0.05), 0, -0.06))
            k.card(name + "Fringe", "thatch_fringe", (W / n_cards * 1.3, 0.38), tuple(at + Vector((0, 0, -0.06))), (math.pi / 2 - side * 0.3, 0, 0), shadow=False)
    k.cyl(name + "Ridge", 0.15, W + 0.1, (loc[0], loc[1], ridge.z + thickness * 0.4), k.mat("StrawDark", STRAW_DARK), verts=12, rot=(0, math.pi / 2, 0))
    k.blob(name + "RidgeMoss", (W * 0.42, 0.22, 0.09), (loc[0], loc[1], ridge.z + thickness * 0.4 + 0.13),
           k.mat("Moss", (0.40, 0.48, 0.26)), subdiv=1)
    for i in range(4):
        x = loc[0] + (-0.45 + 0.3 * i) * width + kt.rnd.uniform(-0.1, 0.1)
        k.crossed_card(name + "RidgeFern", "fern_a" if i % 2 else "grass_tuft", (0.45, 0.36), (x, loc[1], ridge.z + thickness * 0.4 + 0.08),
                       yaw=kt.rnd.uniform(0, 3))
    for x in (-0.6, 0.0, 0.6):
        k.cyl(name + "RidgeTie", 0.17, 0.06, (loc[0] + x * width / 2, loc[1], ridge.z + thickness * 0.4), kt.dark, verts=12, rot=(0, math.pi / 2, 0))


def pent_roof(kt, name, width, y_back, z_back, depth, drop, rnd, thickness=0.08, material=None):
    """A one-sided tiled roof (a ground-floor hisashi): from the wall at y_back, z_back down toward the front (-Y)."""
    mat = material or kt.tile
    s = math.atan2(drop, depth)
    length = depth / math.cos(s)
    top = Vector((0, y_back, z_back))
    down = Vector((0, -math.cos(s), -math.sin(s)))
    normal = Vector((0, -math.sin(s), math.cos(s)))
    tilt = s
    centre = top + down * (length / 2)
    k.box(name + "Slab", (width, length, thickness), tuple(centre), mat, bevel=0.03, rot=(tilt, 0, 0))
    base = mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    columns = max(4, int(width / 0.17))
    for c in range(columns):
        x = -width / 2 + 0.05 + (width - 0.1) * (c + 0.5) / columns
        tone = rnd.uniform(0.9, 1.06)
        colour = tuple(min(1.0, (ch ** (1 / 2.2)) * tone) for ch in base[:3])
        tm = k.mat(mat.name + f"C{c % 5}", colour)
        mid = top + down * (length / 2) + normal * (thickness * 0.5)
        mid.x = x
        k.cyl(name + "Tiles", 0.045, length - 0.04, tuple(mid), tm, verts=k.TILE_VERTS, rot=(tilt + math.pi / 2, 0, 0))
        eave = top + down * (length - 0.01) + normal * (thickness * 0.5)
        eave.x = x
        k.cyl(name + "TileEnd", 0.055, 0.04, tuple(eave), tm, verts=k.TILE_VERTS, rot=(tilt + math.pi / 2, 0, 0))


def plank_wall(kt, name, x0, x1, z0, z1, y, axis="X"):
    """A wall of vertical boards (itabari) along X at y (or along Y at x=y)."""
    n = max(3, int(abs(x1 - x0) / 0.24))
    w = (x1 - x0) / n
    for i in range(n):
        c = x0 + w * (i + 0.5)
        size = (abs(w) - 0.012, 0.05, (z1 - z0) * kt.rnd.uniform(0.99, 1.0))
        loc = (c, y, (z0 + z1) / 2) if axis == "X" else (y, c, (z0 + z1) / 2)
        if axis != "X":
            size = (0.05, abs(w) - 0.012, size[2])
        k.box(name, size, loc, kt.rnd.choice(kt.planks), bevel=0, rot=(kt.rnd.uniform(-0.004, 0.004), 0, 0))


def lattice(kt, name, x0, x1, z0, z1, y, bar=0.045, gap=0.07):
    """A wooden lattice (kōshi) of vertical bars in front of a pale backing."""
    k.box(name + "Back", (x1 - x0, 0.03, z1 - z0), ((x0 + x1) / 2, y + 0.04, (z0 + z1) / 2), kt.shoji, bevel=0)
    n = int((x1 - x0) / (bar + gap))
    for i in range(n + 1):
        x = x0 + i * (x1 - x0) / n
        k.box(name, (bar, 0.05, z1 - z0), (x, y, (z0 + z1) / 2), kt.dark, bevel=0, segments=1)
    for z in (z0, z1):
        k.box(name + "Rail", (x1 - x0 + 0.06, 0.07, 0.06), ((x0 + x1) / 2, y, z), kt.dark, bevel=0.012, segments=1)


def shoji(kt, name, x0, x1, z0, z1, y, panels=2, open_k=0.0):
    """Sliding paper doors: lit paper in a dark frame with a grid of bars; open_k slides the first panel aside."""
    pw = (x1 - x0) / panels
    for p in range(panels):
        px0 = x0 + p * pw + (pw * open_k if p == 0 and open_k else 0)
        yy = y - (0.03 if p % 2 else 0)
        k.box(name + "Paper", (pw - 0.04, 0.02, z1 - z0 - 0.04), (px0 + pw / 2, yy + 0.01, (z0 + z1) / 2), kt.shoji, bevel=0)
        k.box(name + "Frame", (pw, 0.04, 0.05), (px0 + pw / 2, yy - 0.01, z0 + 0.025), kt.dark, bevel=0, segments=1)
        k.box(name + "Frame", (pw, 0.04, 0.05), (px0 + pw / 2, yy - 0.01, z1 - 0.025), kt.dark, bevel=0, segments=1)
        for xx in (px0 + 0.02, px0 + pw - 0.02):
            k.box(name + "Frame", (0.04, 0.04, z1 - z0), (xx, yy - 0.01, (z0 + z1) / 2), kt.dark, bevel=0, segments=1)
        for f in (1 / 3, 2 / 3):
            k.box(name + "Bar", (0.02, 0.03, z1 - z0 - 0.06), (px0 + pw * f, yy - 0.01, (z0 + z1) / 2), kt.dark, bevel=0, segments=1)
        for f in (0.25, 0.5, 0.75):
            k.box(name + "Bar", (pw - 0.06, 0.03, 0.02), (px0 + pw / 2, yy - 0.01, z0 + (z1 - z0) * f), kt.dark, bevel=0, segments=1)


def footing_and_deck(kt, width, depth, h=0.16):
    k.stone_band("Footing", (width, depth, h), (0, 0, 0), kt.stones, kt.rnd)
    n = int(width / 0.25)
    for i in range(n):
        x = -width / 2 + 0.12 + i * (width - 0.24) / max(1, n - 1)
        k.box("Deck", ((width - 0.24) / n - 0.012, depth - 0.14 - kt.rnd.uniform(0, 0.04), 0.035), (x, 0, h + 0.015), kt.rnd.choice(kt.pale), bevel=0)


def shop_box(kt, width, depth, wall_h, floor=0.19, open_front=True, side_open=0.0):
    """A one-storey shop body on a stone footing: board walls on the back and sides, thick posts at every corner and
    along the front (open between them), a beam over the front. Returns the top of the walls."""
    footing_and_deck(kt, width, depth)
    top = floor + wall_h
    hw, hd = width / 2 - 0.06, depth / 2 - 0.06
    plank_wall(kt, "WallBack", -hw, hw, floor, top, hd)
    for sx in (-1, 1):
        plank_wall(kt, "WallSide", -hd, hd - (depth * side_open), floor, top, sx * hw, axis="Y")
    fronts = [-hw, -hw / 3, hw / 3, hw] if width > 3 else [-hw, hw]
    for x in fronts:
        post(kt, x, -hd, floor, top + 0.02, size=0.13)
    for x in (-hw, hw):
        post(kt, x, hd, floor, top + 0.02, size=0.13)
    k.box("FrontBeam", (width + 0.04, 0.16, 0.18), (0, -hd, top - 0.04), kt.dark, bevel=0.03, segments=1)
    k.box("BackBeam", (width + 0.04, 0.14, 0.14), (0, hd, top - 0.04), kt.dark, bevel=0.03, segments=1)
    for sx in (-1, 1):
        k.box("SideBeam", (0.14, depth, 0.14), (sx * hw, 0, top - 0.04), kt.dark, bevel=0.03, segments=1)
    if not open_front:
        plank_wall(kt, "WallFront", -hw, hw, floor, top, -hd)
    return top


def upper_floor(kt, width, depth, z0, height, front="lattice"):
    """A second storey set back a little: plaster walls with dark beams (shinkabe), a lattice or paper front."""
    hw, hd = width / 2 - 0.12, depth / 2 - 0.2
    z1 = z0 + height
    k.box("UpperBody", (width - 0.28, depth - 0.44, height), (0, 0.05, z0 + height / 2), kt.plaster, bevel=0.02, segments=1)
    for x in (-hw, hw):
        for y in (-hd, hd + 0.1):
            k.box("UpperPost", (0.12, 0.12, height + 0.02), (x, y, z0 + height / 2), kt.dark, bevel=0.02, segments=1)
    for y in (-hd, hd + 0.1):
        k.box("UpperBeam", (width - 0.16, 0.12, 0.12), (0, y, z1 - 0.06), kt.dark, bevel=0.02, segments=1)
        k.box("UpperSill", (width - 0.16, 0.12, 0.1), (0, y, z0 + 0.05), kt.dark, bevel=0.02, segments=1)
    if front == "lattice":
        lattice(kt, "UpperLattice", -hw + 0.1, hw - 0.1, z0 + 0.18, z1 - 0.18, -hd - 0.07)
    else:
        shoji(kt, "UpperShoji", -hw + 0.1, hw - 0.1, z0 + 0.16, z1 - 0.16, -hd - 0.07, panels=4)
    return z1


def balcony(kt, width, y, z, depth=0.5):
    """A balcony on the second floor's front with a railing."""
    k.box("BalconyFloor", (width, depth, 0.06), (0, y - depth / 2, z), kt.light, bevel=0.015, segments=1)
    for x in [(-width / 2 + 0.05) + i * (width - 0.1) / 6 for i in range(7)]:
        k.box("BalconyBaluster", (0.05, 0.05, 0.42), (x, y - depth + 0.03, z + 0.24), kt.dark, bevel=0.01, segments=1)
    k.box("BalconyRail", (width, 0.08, 0.06), (0, y - depth + 0.03, z + 0.47), kt.dark, bevel=0.015, segments=1)
    for x in (-width / 2 + 0.05, width / 2 - 0.05):
        k.box("BalconyRailSide", (0.06, depth, 0.06), (x, y - depth / 2, z + 0.47), kt.dark, bevel=0.015, segments=1)


def stall_frame(kt, width, depth, top=2.0, roof="boards", counter=0.95):
    """A market stall (the look-dev stall's family): four leaning posts on a plank deck, a counter across the front,
    slatted lower panels on three sides, beams and a roof (boards / tiles / straw) with deep eaves."""
    footing_and_deck(kt, width, depth)
    hw, hd = width / 2 - 0.08, depth / 2 - 0.08
    for x in (-hw, hw):
        for y in (-hd, hd):
            post(kt, x, y, 0.19, top)
    for y in (-hd, hd):
        k.box("Beam", (width - 0.02, 0.12, 0.13), (0, y, top - 0.04), kt.dark, bevel=0.025, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.12, depth - 0.02, 0.12), (x, 0, top - 0.04), kt.dark, bevel=0.025, segments=1)
    k.slats("Slat", -hw + 0.06, hw - 0.06, 0.22, counter - 0.04, -hd, kt.planks, kt.rnd)
    k.slats("Slat", -hw + 0.06, hw - 0.06, 0.22, top - 0.12, hd, kt.planks, kt.rnd, face=1)
    for sx in (-1, 1):
        k.slats("Slat", -hd + 0.06, hd - 0.06, 0.22, counter - 0.04, sx * hw, kt.planks, kt.rnd, face=sx, axis="Y")
    k.box("CounterCore", (width - 0.3, 0.5, counter - 0.24), (0, -hd + 0.28, (counter + 0.22) / 2), kt.wood, bevel=0)
    k.box("Counter", (width - 0.14, 0.62, 0.07), (0, -hd + 0.26, counter), kt.light, bevel=0.025, segments=1)
    k.box("CounterLip", (width - 0.12, 0.06, 0.05), (0, -hd - 0.04, counter + 0.05), kt.dark, bevel=0.015, segments=1)
    if roof == "boards":
        k.board_roof("Roof", width - 0.04, depth, 0.42, (0, 0, top + 0.06), kt.dark, kt.planks, kt.rnd, overhang=0.3)
        for x in (-(width / 2 + 0.02), width / 2 + 0.02):
            k.prism("Gable", [(-depth / 2 + 0.02, 0.0), (depth / 2 - 0.02, 0.0), (0.0, 0.4)], 0.05, (x, 0, top + 0.06), kt.wood, bevel=0.012)
    elif roof == "tiles":
        k.gable_roof("Roof", width - 0.04, depth, 0.5, (0, 0, top + 0.06), kt.tile, overhang=0.28, rnd=kt.rnd)
        for x in (-(width / 2 + 0.02), width / 2 + 0.02):
            k.prism("Gable", [(-depth / 2 + 0.02, 0.0), (depth / 2 - 0.02, 0.0), (0.0, 0.48)], 0.05, (x, 0, top + 0.06), kt.wood, bevel=0.012)
    else:
        straw_roof(kt, "Roof", width - 0.04, depth, 0.45, (0, 0, top + 0.04))
    return top, counter, hd


def cart(kt, length=1.4, depth=0.75, bed=0.62, wheel_r=0.4):
    """A wooden hand cart (daihachi-guruma): a plank bed with low sides on two big wheels and long shafts, standing
    level on a prop leg. Returns the bed's top."""
    k.box("CartBed", (length, depth, 0.07), (0, 0, bed), kt.light, bevel=0.02, segments=1)
    for y in (-depth / 2, depth / 2):
        k.box("CartSide", (length, 0.05, 0.16), (0, y, bed + 0.1), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    for x in (-length / 2, length / 2):
        k.box("CartEnd", (0.05, depth, 0.16), (x, 0, bed + 0.1), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    for y in (-depth / 2 - 0.08, depth / 2 + 0.08):
        wheel(kt, "Wheel", (-0.1, y, wheel_r), wheel_r)
        k.box("Shaft", (length + 0.9, 0.06, 0.06), (0.35, y * 0.92, bed - 0.06), kt.dark, bevel=0.012, segments=1)
    k.box("Axle", (0.07, depth + 0.3, 0.07), (-0.1, 0, wheel_r), kt.dark, bevel=0.01, segments=1)
    k.box("CrossBar", (0.06, depth + 0.1, 0.06), (length / 2 + 0.75, 0, bed - 0.06), kt.dark, bevel=0.012, segments=1)
    k.box("PropLeg", (0.06, 0.06, bed - 0.06), (length / 2 + 0.6, 0, (bed - 0.06) / 2), kt.dark, bevel=0.012, segments=1)
    k.box("PropLeg", (0.06, 0.06, bed - 0.06), (-length / 2 + 0.05, 0, (bed - 0.06) / 2), kt.dark, bevel=0.012, segments=1)
    return bed + 0.035


def canopy(kt, width, depth, z, poles, cloth_colour=(0.30, 0.38, 0.58)):
    """A cloth canopy on bamboo poles: a shallow gable of cloth, edged."""
    for (x, y) in poles:
        k.cyl("BambooPole", 0.03, z, (x, y, z / 2), kt.bamboo, verts=8)
    cloth = k.mat("Canopy", cloth_colour)
    edge = k.mat("CanopyEdge", CREAM)
    s = math.atan2(0.18, depth / 2)
    for side in (-1, 1):
        k.box("CanopyCloth", (width, depth / 2 / math.cos(s) + 0.08, 0.025), (0, side * depth / 4, z + 0.09), cloth, bevel=0.01, rot=(-side * s, 0, 0), segments=1)
        k.box("CanopyEdge", (width + 0.02, 0.04, 0.07), (0, side * (depth / 2 + 0.04), z - 0.02), edge, bevel=0.01, segments=1)


# --- the stores (the vegetable, sweets and tea shops themselves are in open_shops.py since D111) --------------------

def display_steps(kt, width, y_front, z0, kinds, rows=3, step_d=0.38, step_h=0.24):
    """Stepped wooden displays rising toward the back, with baskets and crates of goods on each step."""
    for r in range(rows):
        y = y_front + step_d * (r + 0.5)
        z = z0 + step_h * (r + 1)
        k.box("Step", (width, step_d + 0.02, z - z0), (0, y, (z + z0) / 2), kt.rnd.choice(kt.pale), bevel=0.015, segments=1)
        n = int(width / 0.5)
        for j in range(n):
            x = -width / 2 + (width / n) * (j + 0.5)
            kind = kinds[(j + r) % len(kinds)]
            if (j + r) % 3 == 2:
                crate(kt, kind, (x, y, z), kt.rnd, size=(0.4, 0.3, 0.16))
            else:
                basket(kt, kind, (x, y, z), kt.rnd, r=0.15, h=0.12)


def two_storey(kt, w, d, ground_h=2.05, upper_h=1.5, upper_front="lattice", balcony_too=False):
    """A two-storey machiya: the ground-floor shop, a tiled pent roof over its front, the upper floor and its gable.
    Returns (ground top, upper top)."""
    top = shop_box(kt, w, d, ground_h)
    pent_roof(kt, "Hisashi", w + 0.5, -d / 2 + 0.35, top + 0.3, 0.95, 0.42, kt.rnd)
    k.box("GroundCeiling", (w - 0.1, d - 0.1, 0.12), (0, 0, top + 0.06), kt.dark, bevel=0.02, segments=1)
    z1 = upper_floor(kt, w, d, top + 0.12, upper_h, front=upper_front)
    if balcony_too:
        balcony(kt, w - 0.4, -d / 2 + 0.13, top + 0.42)
    k.gable_roof("Roof", w - 0.2, d - 0.3, 0.75, (0, 0.05, z1 + 0.02), kt.tile, overhang=0.36, rnd=kt.rnd)
    for x in (-(w - 0.2) / 2, (w - 0.2) / 2):
        k.prism("Gable", [(-(d - 0.3) / 2, 0.0), ((d - 0.3) / 2, 0.0), (0.0, 0.72)], 0.06, (x, 0.05, z1 + 0.02), kt.plaster, bevel=0.012)
    return top, z1


def display_case(kt, loc, width=1.0):
    """An open-fronted sweets case on the counter: a light frame, two shelves of pastel sweets."""
    x, y, z = loc
    for dx in (-width / 2, width / 2):
        k.box("CasePost", (0.05, 0.36, 0.4), (x + dx, y, z + 0.2), kt.light, bevel=0.012, segments=1)
    for zz in (0.0, 0.2, 0.4):
        k.box("CaseShelf", (width + 0.05, 0.38, 0.03), (x, y, z + zz + 0.015), kt.light, bevel=0.008, segments=1)
    k.box("CaseBack", (width, 0.02, 0.4), (x, y + 0.18, z + 0.2), kt.wood, bevel=0)
    tints = ((0.98, 0.80, 0.82), (0.98, 0.95, 0.88), (0.72, 0.84, 0.56), (0.96, 0.86, 0.60))
    for r, zz in enumerate((0.03, 0.23)):
        for i in range(5):
            k.blob("Sweet", (0.12, 0.11, 0.07), (x - width / 2 + 0.12 + i * (width - 0.24) / 4, y - 0.02, z + zz + 0.05), k.mat("Mochi", tints[(i + r) % 4]), subdiv=1)


def garden_stone(kt, loc, s=1.0):
    x, y, z = loc
    k.blob("GardenStone", (0.5 * s, 0.38 * s, 0.3 * s), (x, y, z + 0.12 * s), k.mat("StoneGarden", STONE_DARK), rot=(0, 0, 0.4), subdiv=2)
    k.blob("Moss", (0.3 * s, 0.22 * s, 0.06 * s), (x - 0.05 * s, y, z + 0.27 * s), k.mat("Moss", (0.56, 0.66, 0.40)), subdiv=1)


# --- the market street ------------------------------------------------------------------------------------------

def hero_market_gate():
    """A wooden market gate arch over the street: two thick dark wooden posts, a tiled roof beam on top, a large sign
    board, round red paper lanterns hanging from the beam (object-prompts D)."""
    k.reset()
    kt = Kit(41)
    span, h = 4.2, 3.3
    for sx in (-1, 1):
        x = sx * span / 2
        k.stone_band("Footing", (0.7, 0.7, 0.3), (x, 0, 0), kt.stones, kt.rnd)
        k.box("GatePost", (0.3, 0.3, h), (x, 0, 0.3 + h / 2), kt.charred, bevel=0.04, rot=(0, sx * 0.008, 0), segments=2)
        k.box("PostCap", (0.36, 0.36, 0.1), (x, 0, 0.3 + h), kt.dark, bevel=0.02, segments=1)
        for y in (-1, 1):  # side braces
            k.box("Brace", (0.14, 0.14, 1.0), (x, y * 0.42, 0.75), kt.charred, bevel=0.02, rot=(y * 0.55, 0, 0), segments=1)
    k.box("Nuki", (span + 0.7, 0.16, 0.2), (0, 0, 0.3 + h - 0.75), kt.dark, bevel=0.03, segments=1)
    k.box("TopBeam", (span + 1.0, 0.36, 0.26), (0, 0, 0.3 + h + 0.18), kt.charred, bevel=0.04, segments=2)
    k.gable_roof("Roof", span + 0.9, 0.5, 0.35, (0, 0, 0.3 + h + 0.31), kt.tile, overhang=0.32, rnd=kt.rnd)
    # the big sign board between the beams, a painted crest (no writing)
    k.box("SignBoard", (1.9, 0.1, 0.62), (0, -0.02, 0.3 + h - 0.32), kt.light, bevel=0.03, segments=1)
    k.box("SignFrame", (2.02, 0.08, 0.72), (0, 0.03, 0.3 + h - 0.32), kt.charred, bevel=0.02, segments=1)
    k.cyl("Crest", 0.22, 0.02, (0, -0.08, 0.3 + h - 0.32), kt.felt, verts=20, rot=(math.pi / 2, 0, 0))
    k.cyl("CrestIn", 0.15, 0.025, (0, -0.085, 0.3 + h - 0.32), kt.light, verts=20, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        for x in (0.95, 1.6):
            lantern(kt, "GateLantern", (sx * x, -0.05, 0.3 + h - 1.35), scale=1.15, cord=0.42)
    return "hero_market_gate"


def river_railing():
    """A 2 m module of wooden railing along the river street: three posts with round caps, two rails."""
    k.reset()
    kt = Kit(51)
    for x in (-1.0, 0.0, 1.0):
        k.box("RailPost", (0.1, 0.1, 0.95), (x, 0, 0.475), kt.dark, bevel=0.02, rot=kt.lean(0.01), segments=1)
        k.cyl("RailCap", 0.075, 0.06, (x, 0, 0.97), kt.charred, verts=10)
    k.box("RailTop", (2.08, 0.1, 0.07), (0, 0, 0.88), kt.light, bevel=0.02, segments=1)
    k.box("RailMid", (2.04, 0.06, 0.05), (0, 0, 0.5), kt.wood, bevel=0.012, segments=1)
    return "river_railing_a"


def bench_wood():
    """A plain wooden bench (the river street's seating)."""
    k.reset()
    kt = Kit(61)
    for x in (-0.6, 0.6):
        k.box("BenchSupport", (0.1, 0.42, 0.38), (x, 0, 0.19), kt.dark, bevel=0.02, segments=1)
    for i, y in enumerate((-0.12, 0.0, 0.12)):
        k.box("BenchBoard", (1.5, 0.11, 0.05), (0, y, 0.41), kt.pale[i % 3], bevel=0.012, rot=kt.lean(0.004), segments=1)
    return "bench_wood_a"


def bench_felt():
    """A teahouse bench with a red felt cloth, and a tea tray on it."""
    k.reset()
    kt = Kit(62)
    felt_bench(kt, (0, 0, 0), length=1.4)
    tea_tray(kt, (0.4, 0.0, 0.465), cups=2)
    return "bench_felt_a"


def andon_post():
    """A standing paper lantern on a post (andon): a square lit paper box under a small roof cap, on a stone foot."""
    k.reset()
    kt = Kit(71)
    k.box("Foot", (0.34, 0.34, 0.14), (0, 0, 0.07), k.mat("StoneDark", STONE_DARK), bevel=0.03, segments=1)
    k.box("Pole", (0.09, 0.09, 1.2), (0, 0, 0.74), kt.dark, bevel=0.02, segments=1)
    k.box("LampBase", (0.36, 0.36, 0.05), (0, 0, 1.36), kt.dark, bevel=0.012, segments=1)
    k.box("LampPaper", (0.3, 0.3, 0.38), (0, 0, 1.58), kt.paper_white, bevel=0.01, segments=1)
    for x in (-0.15, 0.15):
        for y in (-0.15, 0.15):
            k.box("LampFrame", (0.035, 0.035, 0.4), (x, y, 1.58), kt.dark, bevel=0.005, segments=1)
    k.box("LampTop", (0.36, 0.36, 0.04), (0, 0, 1.79), kt.dark, bevel=0.01, segments=1)
    k.cyl("LampRoof", 0.3, 0.16, (0, 0, 1.89), kt.charred, verts=4, r2=0.04, rot=(0, 0, math.pi / 4))
    return "prop_andon_a"


# --- the farm (C2) ------------------------------------------------------------------------------------------------

SOIL = (0.62, 0.43, 0.29)
SOIL_DARK = (0.54, 0.36, 0.24)
PADDY_WATER = (0.62, 0.76, 0.74)
PERSIMMON = (0.95, 0.52, 0.20)


def group_under(name, pivot, names_from):
    """Parents the objects made since `names_from` (a set of names that existed before) under an empty at `pivot`, so
    the game can move them as one (the water wheel turns)."""
    import bpy
    empty = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(empty)
    empty.location = pivot
    bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o.name not in names_from and o is not empty and o.type == "MESH":
            mw = o.matrix_world.copy()
            o.parent = empty
            o.matrix_world = mw
    return empty


def names_now():
    import bpy
    return {o.name for o in bpy.data.objects}


def farm_farmhouse():
    """An old farmhouse (kominka): a thick steep thatched roof, dark wooden walls with white plaster panels, a wide
    engawa veranda along the front, paper sliding doors, a smoke vent on the ridge, dried persimmons at one corner."""
    k.reset()
    kt = Kit(81)
    w, d, wall = 6.0, 4.2, 2.1
    k.stone_band("Footing", (w + 0.2, d + 0.2, 0.3), (0, 0, 0), kt.stones, kt.rnd)
    z0 = 0.3
    k.box("Body", (w - 0.2, d - 0.2, wall), (0, 0, z0 + wall / 2), kt.plaster, bevel=0.02, segments=1)
    hw, hd = w / 2 - 0.1, d / 2 - 0.1
    for x in [-hw + i * (2 * hw) / 5 for i in range(6)]:
        for y in (-hd, hd):
            k.box("Pillar", (0.16, 0.16, wall + 0.04), (x, y, z0 + wall / 2), kt.charred, bevel=0.02, segments=1)
    for y in [-hd + i * (2 * hd) / 3 for i in range(4)]:
        for x in (-hw, hw):
            k.box("Pillar", (0.16, 0.16, wall + 0.04), (x, y, z0 + wall / 2), kt.charred, bevel=0.02, segments=1)
    for z in (z0 + 0.06, z0 + 0.75, z0 + wall - 0.06):
        for y in (-hd, hd):
            k.box("Beam", (w - 0.1, 0.12, 0.12), (0, y, z), kt.charred, bevel=0.015, segments=1)
        for x in (-hw, hw):
            k.box("Beam", (0.12, d - 0.1, 0.12), (x, 0, z), kt.charred, bevel=0.015, segments=1)
    for y in (hd + 0.01,):  # dark board wainscot at the back and sides, below the middle beam
        k.box("Wainscot", (w - 0.2, 0.04, 0.68), (0, y, z0 + 0.4), kt.charred, bevel=0)
    for x in (-hw - 0.01, hw + 0.01):
        k.box("Wainscot", (0.04, d - 0.2, 0.68), (x, 0, z0 + 0.4), kt.charred, bevel=0)
    # the front: paper doors behind the veranda, one pair half open
    for i, (x0, x1) in enumerate(((-hw + 0.1, -hw + 2.3), (-hw + 2.4, hw - 2.4 + 2.1), (hw - 1.9, hw - 0.1))):
        shoji(kt, f"Shoji{i}", x0, x1, z0 + 0.12, z0 + wall - 0.12, -hd - 0.02, panels=2, open_k=0.5 if i == 1 else 0.0)
    k.box("Engawa", (w + 0.3, 0.8, 0.08), (0, -hd - 0.48, z0 + 0.12), kt.light, bevel=0.02, segments=1)
    for x in [-w / 2 + i * w / 5 for i in range(6)]:
        k.box("EngawaPost", (0.1, 0.1, z0 + 0.1), (x, -hd - 0.82, (z0 + 0.1) / 2), kt.dark, bevel=0.012, segments=1)
    k.box("Step", (0.7, 0.4, 0.16), (0.3, -hd - 1.05, 0.08), k.mat("StoneStep", STONE), bevel=0.04, segments=1)
    # the thatched roof, raised over a dark board band (D121: a kominka's layered roofs), a smoke vent on the ridge
    top = z0 + wall
    lift = 0.6
    k.box("RoofBand", (w - 0.1, d - 0.1, lift), (0, 0, top + lift / 2), kt.charred, bevel=0.02, segments=1)
    straw_roof(kt, "Roof", w, d, 1.7, (0, 0, top + lift), overhang=0.6, thickness=0.42)
    k.box("Vent", (0.7, 0.5, 0.35), (0, 0, top + lift + 1.95), kt.charred, bevel=0.03, segments=1)
    k.prism("VentRoof", [(-0.4, 0.0), (0.4, 0.0), (0.0, 0.22)], 0.9, (0, 0, top + lift + 2.12), kt.straw[0], bevel=0.02)
    # a tiled skirt roof (hisashi) over the veranda, on posts at its edge
    pent_roof(kt, "Hisashi", w + 0.5, -hd + 0.02, top + 0.4, 1.05, 0.5, kt.rnd, material=k.mat("TileSlate", (0.42, 0.46, 0.54)))
    for x in [-w / 2 + 0.1 + i * (w - 0.2) / 4 for i in range(5)]:
        post(kt, x, -hd - 0.82, z0 + 0.12, top - 0.05, size=0.1)
    for x in (-w / 2 + 0.9, 0.0, w / 2 - 0.9):  # (paper lanterns under the hisashi)
        lantern(kt, "Lantern", (x, -hd - 0.72, top - 0.55), scale=0.8, paper=kt.paper_white, cord=0.18)
    # life on the veranda: baskets of the harvest, straw bundles, potted plants, sandals at the step
    for i, kind in enumerate(("tomato", "cabbage", "sweet_potato")):  # (no leaf cards: no extra textures)
        basket(kt, kind, (-w / 2 + 0.7 + i * 0.55, -hd - 0.45, z0 + 0.16), kt.rnd, r=0.17, h=0.12)
    for i in range(2):
        k.blob("StrawBundle", (0.35, 0.22, 0.26), (w / 2 - 0.6 - i * 0.45, -hd - 0.4, z0 + 0.3), kt.straw[i], rot=(0, 0, 0.3 * i), subdiv=1)
    for x in (-w / 2 - 0.35, w / 2 + 0.35):
        k.lathe("Pot", [(0.0, 0), (0.14, 0.0), (0.17, 0.24), (0.19, 0.28), (0.0, 0.28)], (x, -hd - 0.9, 0.0), k.mat("Pot", (0.70, 0.42, 0.30)), verts=8)
        k.blob("PotShrub", (0.4, 0.4, 0.34), (x, -hd - 0.9, 0.46), k.mat("Shrub", (0.36, 0.50, 0.26)), subdiv=1)
    for dx in (-0.12, 0.12):
        k.box("Geta", (0.1, 0.22, 0.04), (0.3 + dx, -hd - 1.05, 0.18), kt.dark, bevel=0.01, segments=1)
    # dried persimmons hanging at the front right corner
    for i in range(3):
        x = hw - 0.25 - i * 0.22
        k.cyl("PersimmonCord", 0.006, 0.7, (x, -hd - 0.6, top - 0.5), kt.dark, verts=5)
        for j in range(4):
            k.blob("Persimmon", (0.07, 0.07, 0.08), (x, -hd - 0.6, top - 0.25 - j * 0.15), k.mat("Persimmon", PERSIMMON), subdiv=1)
    k.cyl("RainBarrel", 0.26, 0.6, (-w / 2 - 0.45, -0.6, 0.3), kt.wood, verts=12)
    k.box("Woodpile", (0.9, 0.4, 0.5), (w / 2 + 0.5, 0.8, 0.25), kt.light, bevel=0.04, segments=1)
    for i in range(6):
        k.cyl("Log", 0.07, 0.42, (w / 2 + 0.2 + (i % 3) * 0.28, 0.6, 0.55 + (i // 3) * 0.13), kt.wood, verts=8, rot=(math.pi / 2, 0, 0))
    cat(kt, (1.2, -2.4, 0.62), yaw=0.2, s=0.9, coat="white")  # (D156: a cat dozing on the veranda, flowers at the windows)
    for x in (-1.8, 1.0):
        flower_box(kt, (x, -2.2, 1.1), 0.7)
    return "farm_farmhouse"


def farm_kura_storehouse():
    """A kura storehouse: thick white plaster walls, a dark tiled gable with heavy ends, a black base band, a heavy
    door with iron studs, a small high window with a shutter."""
    k.reset()
    kt = Kit(82)
    w, d, wall = 3.0, 3.4, 3.0
    k.stone_band("Footing", (w + 0.3, d + 0.3, 0.35), (0, 0, 0), kt.stones, kt.rnd)
    z0 = 0.35
    k.box("Walls", (w, d, wall), (0, 0, z0 + wall / 2), kt.plaster, bevel=0.06, segments=2)
    k.box("BaseBand", (w + 0.06, d + 0.06, 0.8), (0, 0, z0 + 0.4), k.mat("KuraBase", (0.28, 0.28, 0.30)), bevel=0.03, segments=1)
    for y in (-d / 2 - 0.035,):
        for z in (z0 + 0.8 + 0.25 * i for i in range(1, 2)):
            pass
    k.box("DoorFrame", (1.2, 0.18, 2.0), (0, -d / 2 - 0.05, z0 + 1.0), kt.charred, bevel=0.03, segments=1)
    k.box("Door", (1.0, 0.12, 1.8), (0, -d / 2 - 0.12, z0 + 0.95), kt.dark, bevel=0.02, segments=1)
    stud = k.mat("Iron", IRON)
    for x in (-0.35, 0.0, 0.35):
        for z in (0.35, 0.95, 1.55):
            k.cyl("Stud", 0.03, 0.03, (x, -d / 2 - 0.19, z0 + z), stud, verts=8, rot=(math.pi / 2, 0, 0))
    k.box("WindowShutter", (0.5, 0.1, 0.42), (0, -d / 2 - 0.04, z0 + 2.45), kt.charred, bevel=0.02, segments=1)
    k.box("WindowSill", (0.62, 0.16, 0.06), (0, -d / 2 - 0.06, z0 + 2.2), kt.dark, bevel=0.01, segments=1)
    # D122: namako walls (white grout in a diamond lattice over the dark base tiles), a little tiled roof over the
    # door on brackets, a white crest on the gable, barrels by the door
    grout = k.mat("Grout", (0.92, 0.90, 0.86))
    with k.unchunked():
        for face_y, sgn in ((-d / 2 - 0.04, -1), (d / 2 + 0.04, 1)):
            for i in range(-4, 5):
                for tilt in (0.785, -0.785):
                    k.box("Namako", (0.035, 0.02, 0.85), (i * 0.3, face_y, z0 + 0.4), grout, bevel=0, rot=(0, tilt, 0))
        for face_x in (-w / 2 - 0.04, w / 2 + 0.04):
            for i in range(-4, 5):
                for tilt in (0.785, -0.785):
                    k.box("Namako", (0.02, 0.035, 0.85), (face_x, i * 0.35, z0 + 0.4), grout, bevel=0, rot=(tilt, 0, 0))
    pent_roof(kt, "DoorRoof", 1.7, -d / 2 - 0.02, z0 + 2.2, 0.6, 0.22, kt.rnd, material=k.mat("TileGrey", TILE_GREY))
    for x in (-0.7, 0.7):
        k.box("DoorBracket", (0.08, 0.5, 0.08), (x, -d / 2 - 0.25, z0 + 2.05), kt.charred, bevel=0.01, rot=(0.6, 0, 0), segments=1)
    for sx in (-1, 1):
        k.cyl("Crest", 0.32, 0.03, (sx * (w / 2 + 0.06), 0, z0 + wall + 0.35), k.mat("Grout", (0.92, 0.90, 0.86)), verts=16, rot=(0, math.pi / 2, 0))
        k.cyl("CrestRing", 0.22, 0.035, (sx * (w / 2 + 0.065), 0, z0 + wall + 0.35), kt.charred, verts=16, rot=(0, math.pi / 2, 0))
    barrel(kt, (-w / 2 - 0.45, -d / 2 + 0.3, 0.0))
    barrel(kt, (-w / 2 - 0.45, -d / 2 + 0.85, 0.0), s=0.85)
    roof_mat = k.mat("TileGrey", TILE_GREY)
    k.gable_roof("Roof", w, d, 0.95, (0, 0, z0 + wall + 0.02), roof_mat, overhang=0.32, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.93)], 0.08, (x, 0, z0 + wall + 0.02), kt.plaster, bevel=0.02)
    k.box("Bales", (0.9, 0.6, 0.5), (w / 2 + 0.55, -0.9, 0.25), kt.straw[1], bevel=0.12, segments=2)
    k.box("Bales", (0.9, 0.6, 0.5), (w / 2 + 0.55, -0.9, 0.75), kt.straw[2], bevel=0.12, rot=(0, 0, 0.2), segments=2)
    return "farm_kura_storehouse"


def farm_water_wheel():
    """A wooden water wheel (suisha) on a small mill hut, chunky paddles, a wooden channel on posts feeding its top
    (no water). The wheel's parts sit under "WaterWheel" (pivot on the axle, axis X) so the game turns it."""
    k.reset()
    kt = Kit(83)
    w, d, wall = 2.2, 2.0, 1.9
    footing_and_deck(kt, w, d)
    plank_wall(kt, "HutWall", -w / 2 + 0.06, w / 2 - 0.06, 0.19, wall, -d / 2 + 0.06)
    plank_wall(kt, "HutWall", -w / 2 + 0.06, w / 2 - 0.06, 0.19, wall, d / 2 - 0.06)
    plank_wall(kt, "HutWall", -d / 2 + 0.06, d / 2 - 0.06, 0.19, wall, -w / 2 + 0.06, axis="Y")
    plank_wall(kt, "HutWall", -d / 2 + 0.06, d / 2 - 0.06, 0.19, wall, w / 2 - 0.06, axis="Y")
    for x in (-w / 2 + 0.06, w / 2 - 0.06):
        for y in (-d / 2 + 0.06, d / 2 - 0.06):
            post(kt, x, y, 0.19, wall + 0.02, size=0.12)
    k.box("HutDoor", (0.7, 0.06, 1.3), (-0.3, -d / 2 + 0.02, 0.85), kt.charred, bevel=0.015, segments=1)
    k.board_roof("Roof", w, d, 0.5, (0, 0, wall + 0.04), kt.dark, kt.planks, kt.rnd, overhang=0.3)
    for x in (-w / 2 - 0.02, w / 2 + 0.02):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.48)], 0.05, (x, 0, wall + 0.04), kt.wood, bevel=0.012)
    # the wheel on the hut's right side, axle along X
    r, ax, az = 1.25, w / 2 + 0.35, 1.25
    before = names_now()
    for dx in (-0.16, 0.16):
        k.cyl("WheelRim", r, 0.07, (ax + dx, 0, az), kt.dark, verts=24, rot=(0, math.pi / 2, 0))
        k.cyl("WheelRimIn", r - 0.1, 0.075, (ax + dx, 0, az), kt.wood, verts=24, rot=(0, math.pi / 2, 0))
    k.cyl("WheelHub", 0.18, 0.5, (ax, 0, az), kt.charred, verts=12, rot=(0, math.pi / 2, 0))
    for i in range(8):
        a = i * math.pi / 4
        k.box("WheelSpoke", (0.06, 0.06, 2 * r - 0.1), (ax, 0, az), kt.wood, bevel=0.01, rot=(a, 0, 0), segments=1)
    for i in range(16):
        a = i * math.pi / 8
        y, z = math.cos(a) * (r - 0.02), math.sin(a) * (r - 0.02)
        k.box("WheelPaddle", (0.4, 0.05, 0.28), (ax, y, az + z), kt.rnd.choice(kt.planks), bevel=0.01, rot=(a + math.pi / 2, 0, 0), segments=1)
    group_under("WaterWheel", (ax, 0, az), before)
    k.box("Axle", (0.9, 0.12, 0.12), (w / 2 + 0.1, 0, az), kt.charred, bevel=0.02, segments=1)
    # the channel feeding the top of the wheel, on posts
    for i, y in enumerate((-0.9, -2.0, -3.1)):
        k.box("ChannelPost", (0.1, 0.1, az + r + 0.05), (ax, y, (az + r + 0.05) / 2), kt.dark, bevel=0.015, segments=1)
    k.box("ChannelFloor", (0.3, 3.0, 0.05), (ax, -1.9, az + r + 0.1), kt.wood, bevel=0.01, rot=(0.04, 0, 0), segments=1)
    for dx in (-0.15, 0.15):
        k.box("ChannelSide", (0.04, 3.0, 0.16), (ax + dx, -1.9, az + r + 0.18), kt.light, bevel=0.01, rot=(0.04, 0, 0), segments=1)
    k.blob("Moss", (0.3, 0.6, 0.06), (ax, -1.0, az + r + 0.15), k.mat("Moss", (0.56, 0.66, 0.40)), subdiv=1)
    return "farm_water_wheel"


def farm_well():
    """A farm well: a round stone rim, a small wooden roof on two posts, a pulley, a wooden bucket on a rope."""
    k.reset()
    kt = Kit(84)
    stone = k.mat("StoneWell", STONE)
    k.lathe("WellRim", [(0.0, 0), (0.55, 0.0), (0.58, 0.05), (0.58, 0.7), (0.62, 0.72), (0.62, 0.8), (0.42, 0.8), (0.42, 0.1), (0.0, 0.1)], (0, 0, 0), stone, verts=16)
    k.cyl("WellWater", 0.42, 0.02, (0, 0, 0.45), k.mat("WellDark", (0.30, 0.40, 0.42)), verts=16)
    for x in (-0.55, 0.55):
        k.box("WellPost", (0.1, 0.1, 1.9), (x, 0, 0.95), kt.dark, bevel=0.02, rot=kt.lean(0.008), segments=1)
    k.box("WellBeam", (1.4, 0.1, 0.1), (0, 0, 1.75), kt.dark, bevel=0.015, segments=1)
    k.board_roof("Roof", 1.3, 0.9, 0.3, (0, 0, 1.9), kt.dark, kt.planks, kt.rnd, overhang=0.18, thickness=0.07)
    k.cyl("Pulley", 0.1, 0.05, (0, 0, 1.63), kt.light, verts=12, rot=(0, math.pi / 2, 0))
    k.cyl("Rope", 0.01, 0.75, (0, 0.0, 1.22), k.mat("Rope", (0.84, 0.74, 0.52)), verts=5)
    k.lathe("Bucket", [(0.0, 0), (0.11, 0.0), (0.13, 0.2), (0.0, 0.2)], (0.0, 0.0, 0.76), kt.wood, verts=10)
    k.lathe("Bucket2", [(0.0, 0), (0.11, 0.0), (0.13, 0.2), (0.0, 0.2)], (0.75, -0.35, 0.0), kt.wood, verts=10)
    return "farm_well"


def farm_signpost():
    """A wooden signpost with two arrow boards (pictures, no writing: a stall and a field) and a straw rope."""
    k.reset()
    kt = Kit(85)
    k.box("Post", (0.12, 0.12, 1.7), (0, 0, 0.85), kt.dark, bevel=0.02, rot=kt.lean(0.01), segments=1)
    k.cyl("Rope", 0.075, 0.08, (0, 0, 0.9), kt.straw[1], verts=10)
    for i, (z, yaw) in enumerate(((1.45, 0.2), (1.15, -0.35))):
        k.prism(f"Arrow{i}", [(-0.05, -0.1), (0.05, -0.1), (0.05, 0.1), (-0.05, 0.1)], 0.6, (0.25 * (1 if i == 0 else -1), 0, z), kt.light, bevel=0.015)
        tip = 0.58 * (1 if i == 0 else -1)
        k.prism(f"ArrowTip{i}", [(-0.05, -0.13), (0.05, -0.13), (0.0, 0.13)], 0.1, (tip, 0, z), kt.light, bevel=0.01)
    return "farm_signpost"


def workshop(kind, level):
    """A farm factory (D123b, the owner: "they don't all need to look like a house, they can be outdoor; mirror Hibi
    Town's farm"). Like Hibi Town's feed mill (a windmill on the mill) and bakery (the roof a loaf), each one's shape
    says what it makes, readable from the farm camera, and grows over its three looks:
    the sweets kitchen a wagashi house with a giant dango on its ridge; the feed mill a mill hut with a water wheel;
    and six in the open air: the tea roaster's terrace pavilion, the tofu press's well and lever press, the grill's
    robata hearth, the sushi bench's counter under a parasol, the noodle stall's yatai cart, the smokehouse's tower."""
    k.reset()
    kt = Kit({"sweets_kitchen": 90, "tea_roaster": 91, "tofu_press": 92, "feed_mill": 93, "grill": 94, "sushi_bench": 95, "noodle_stall": 96, "smokehouse": 97}[kind] * 10 + level)
    with softened():
        FACTORY_BUILDERS[kind](kt, level)
    greenery(kt, kind, level)
    return f"ws_{kind}_lv{level}"


FRAME_PARTS = ("Post", "Beam", "Leg", "Rail", "Pole", "Lever", "Shaft", "Axle", "Lintel", "Brace", "Stilt", "Pillar")


@contextlib.contextmanager
def softened(frame_only=False):
    """D124 (the owner: "softer, cuter, like the reference"): every box and cylinder built inside is rounded off
    like a pillow (a bevel a fifth of its thinnest side, three segments, smooth), so posts, planks, counters and
    roofs read soft and plump instead of cut."""
    box0, cyl0 = k.box, k.cyl

    def box(name, size, loc, material, bevel=0.03, rot=(0, 0, 0), segments=3):
        if frame_only and not any(t in name for t in FRAME_PARTS):  # (a building: only its frame changes; its many
            return box0(name, size, loc, material, bevel=bevel, rot=rot, segments=segments)  # tiles stay light: D120)
        size = plump(name, size)
        round_by = min(0.11, 0.22 * min(size))
        return box0(name, size, loc, material, bevel=max(bevel, round_by), rot=rot, segments=max(segments, 3))

    def cyl(name, r, depth, loc, material, verts=20, r2=None, rot=(0, 0, 0), bevel=0.0):
        if frame_only and not any(t in name for t in FRAME_PARTS):
            return cyl0(name, r, depth, loc, material, verts=verts, r2=r2, rot=rot, bevel=bevel)
        if r < 0.09 and depth > 5 * r and not any(t in name for t in THIN_KEEP):
            grow = max(1.0, min(2.2, 0.075 / r))
            r, r2 = r * grow, (r2 * grow if r2 is not None else None)
        round_by = min(0.07, 0.3 * min(r if r2 is None else min(r, max(r2, 0.04)), depth / 2))
        return cyl0(name, r, depth, loc, material, verts=max(verts, 10), r2=r2, rot=rot, bevel=max(bevel, round_by))

    k.box, k.cyl = box, cyl
    try:
        yield
    finally:
        k.box, k.cyl = box0, cyl0


GREEN_CARDS = ["grass_tuft", "grass_tuft", "fern_a", "fern_a", "hydrangea_a", "azalea_a",
               "flower_cosmos", "flower_kiku", "flower_iris", "hydrangea_b"]  # (the game swaps in the _soft paintings itself)
THIN_KEEP = ("Skewer", "Noodle", "Strand", "Rope", "Cord", "Fish", "Spoke", "Paddle", "Band", "Water", "Coals", "Glow", "Tray", "Cleat")


def plump(name, size):
    """D124 (the owner: "still odd, like sticks; thicker and cuter"): a long thin part (a post, beam, leg, rail) grows
    across to at least 0.17 m, up to twice as thick, so the frames read chunky like toys."""
    if any(t in name for t in THIN_KEEP):
        return size
    dims = sorted(range(3), key=lambda i: size[i])
    a, b, c = (size[i] for i in dims)
    if c > 3.0 * b and b < 0.17:
        grow = min(2.0, 0.17 / max(b, 0.01))
        out = list(size)
        out[dims[0]] = a * grow if a * grow <= 0.17 else max(a, 0.17)
        out[dims[1]] = b * grow
        return tuple(out)
    return size


def greenery(kt, kind, level, w=3.4, d=2.8):
    """D124: the reference's lushness: grass, ferns, flowering bushes and flowers bunched round a factory's back and
    sides (the front, where the work shows, left clear), more each level."""
    rnd = random.Random(sum(map(ord, kind)) * 10 + level)  # (not hash(): it changes per run)
    spots = []
    for i in range(7 + 3 * level):
        side = rnd.random()
        if side < 0.45:  # (behind)
            spots.append((rnd.uniform(-w / 2 - 0.3, w / 2 + 0.3), d / 2 + rnd.uniform(0.05, 0.45)))
        elif side < 0.75:  # (left)
            spots.append((-w / 2 - rnd.uniform(0.05, 0.4), rnd.uniform(-d / 2, d / 2 + 0.3)))
        else:  # (the front corners)
            sx = rnd.choice((-1, 1))
            spots.append((sx * (w / 2 + rnd.uniform(-0.1, 0.35)), -d / 2 - rnd.uniform(0.0, 0.35)))
    for i, (x, y) in enumerate(spots):
        tex = GREEN_CARDS[rnd.randrange(len(GREEN_CARDS))]
        big = "hydrangea" in tex or "azalea" in tex
        sz = rnd.uniform(0.95, 1.3) if big else rnd.uniform(0.55, 0.85)
        k.crossed_card(f"Green{i}", tex, (sz, sz), (x, y, 0.0), yaw=rnd.uniform(0, 3.1), normal_up=0.5)
    bushes = [(-w / 2 - 0.45, d / 2 + 0.2), (w / 2 + 0.35, d / 2 + 0.35), (-w / 2 - 0.5, -0.4)][:1 + level]
    for i, (x, y) in enumerate(bushes):  # (plump leafy bushes: the mass of green the reference wraps buildings in)
        r = 0.55 + 0.12 * level + rnd.uniform(-0.05, 0.1)
        crown(f"Bush{i}", (x, y, r * 0.75), (r, r, r * 0.8), 9 + 2 * level, ["leaves_a", "leaves_b", "azalea_a"] if i == 1 else ["leaves_a", "leaves_b"],
              rnd, size=(0.75, 1.0), lift=0.3)


def thatch_hat(name, r, h, loc, mat, eave_mat):
    """A soft, round thatched roof like a straw hat (the tea pavilion's): a plump dome with a rolled eave."""
    x, y, z = loc
    k.lathe(name, [(0.0, -0.06), (r - 0.18, -0.12), (r + 0.06, -0.04), (r + 0.1, 0.06), (r - 0.05, 0.2), (r * 0.62, h * 0.55),
                   (r * 0.3, h * 0.88), (0.0, h)], (x, y, z), mat, verts=20)
    k.lathe(name + "Ridge", [(0.0, 0.0), (0.2, 0.0), (0.16, 0.14), (0.0, 0.2)], (x, y, z + h - 0.04), eave_mat, verts=12)


def yard(kt, w, d, level):
    """An outdoor factory's packed-earth yard with a stone edge from level 2, a straw mat and a lantern post."""
    k.blob("Yard", (w + 0.2, d + 0.2, 0.08), (0, 0, 0.0), k.mat("YardEarth", (0.70, 0.60, 0.46)), subdiv=2)  # (a soft-edged patch)
    if level >= 2:
        for i in range(int(w / 0.34)):
            x = -w / 2 + 0.17 + i * 0.34
            for y in (-d / 2, d / 2):
                k.blob("EdgeStone", (0.3, 0.2, 0.1), (x, y, 0.05), kt.rnd.choice(kt.stones), rot=(0, 0, kt.rnd.uniform(0, 3)), subdiv=1)
    if level == 3:
        lamp_x = -w / 2 + 0.1
        k.box("LampPost", (0.1, 0.1, 1.7), (lamp_x, -d / 2 + 0.1, 0.85), kt.dark, bevel=0.015, segments=1)
        k.box("LampArm", (0.4, 0.06, 0.06), (lamp_x + 0.18, -d / 2 + 0.1, 1.66), kt.dark, bevel=0.01, segments=1)
        lantern(kt, "Lantern", (lamp_x + 0.34, -d / 2 + 0.1, 1.45), scale=0.75, cord=0.1)


def pavilion_roof(kt, w, d, z, kind="thatch"):
    """An azumaya's roof: a round straw hat (thatch), or a four-sided board one."""
    if kind == "thatch":
        thatch_hat("PavilionThatch", max(w, d) / 2 * 1.3 + 0.2, 1.1, (0, 0, z), k.mat("StrawHat", (0.84, 0.72, 0.46)),
                   k.mat("Moss", (0.52, 0.62, 0.36)))
        return
    mat = kt.dark
    r = max(w, d) / 2 * 1.42 + 0.25
    k.cyl("PyramidRoof", r, 0.9, (0, 0, z + 0.45), mat, verts=4, r2=0.08, rot=(0, 0, math.pi / 4))
    k.cyl("PyramidEave", r + 0.02, 0.12, (0, 0, z + 0.04), kt.charred if kind != "thatch" else k.mat("StrawCut", (0.62, 0.52, 0.34)), verts=4, rot=(0, 0, math.pi / 4))
    k.lathe("RoofFinial", [(0, 0), (0.12, 0.0), (0.1, 0.12), (0.0, 0.22)], (0, 0, z + 0.86), kt.charred, verts=8)


def house_shell(kt, w, d, level, roof_mat=None, noren_tex="noren_pink"):
    """A small open-fronted work house (the sweets kitchen's, the mill's): straw shed, plank house, plaster house."""
    if level == 1:
        footing_and_deck(kt, w, d)
        top = 2.0
        for x in (-w / 2 + 0.1, w / 2 - 0.1):
            for y in (-d / 2 + 0.1, d / 2 - 0.1):
                post(kt, x, y, 0.19, top, size=0.11)
        k.slats("Slat", -w / 2 + 0.16, w / 2 - 0.16, 0.22, 1.2, d / 2 - 0.1, kt.planks, kt.rnd, face=1)
        straw_roof(kt, "Roof", w, d, 0.6, (0, 0, top), overhang=0.32, thickness=0.24)
        return top + 0.6
    if level == 2:
        top = shop_box(kt, w, d, 1.9)
        k.board_roof("Roof", w - 0.04, d, 0.5, (0, 0, top + 0.04), kt.dark, kt.planks, kt.rnd, overhang=0.3)
        for x in (-w / 2, w / 2):
            k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.48)], 0.05, (x, 0, top + 0.04), kt.wood, bevel=0.012)
        noren(kt, (0, -d / 2, top - 0.1), 1.6, 0.4, noren_tex)
        return top + 0.5
    footing_and_deck(kt, w, d)
    top = 0.19 + 2.0
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    k.box("WallBack", (w - 0.12, 0.14, 2.0), (0, hd, 0.19 + 1.0), kt.plaster, bevel=0.02, segments=1)
    for sx in (-1, 1):
        k.box("WallSide", (0.14, d - 0.12, 2.0), (sx * hw, 0, 0.19 + 1.0), kt.plaster, bevel=0.02, segments=1)
        k.box("WallSideBeam", (0.16, d - 0.1, 0.1), (sx * hw, 0, 0.19 + 1.2), kt.charred, bevel=0.01, segments=1)
    for x in (-hw, hw):
        for y in (-hd - 0.02, hd):
            post(kt, x, y, 0.19, top + 0.02, size=0.13, mat=kt.charred)
    k.box("Beam", (w + 0.02, 0.14, 0.13), (0, -hd - 0.02, top - 0.05), kt.charred, bevel=0.02, segments=1)
    k.gable_roof("Roof", w, d, 0.75, (0, 0, top + 0.04), roof_mat or kt.tile, overhang=0.32, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.73)], 0.06, (x, 0, top + 0.04), kt.plaster, bevel=0.012)
    noren(kt, (0, -hd - 0.08, top - 0.15), 1.7, 0.42, noren_tex)
    k.box("Interior", (w - 0.4, 0.03, 1.1), (0, hd - 0.1, 0.19 + 1.3), k.mat("Interior", (1.0, 0.86, 0.62), glow=True), bevel=0)
    flower_box(kt, (w / 2 - 0.55, -hd - 0.16, 0.95), 0.7)  # (D156: friendly little details)
    cat(kt, (-w / 2 + 0.55, -hd - 0.35, 0.19), yaw=0.4, s=0.9, coat="ginger")
    for sx in (-1, 1):
        lantern(kt, "Lantern", (sx * (w / 2 - 0.12), -hd - 0.3, 1.45), scale=0.75, cord=0.25)
    return top + 0.75


def giant_dango(kt, loc, s):
    """The sweets kitchen's sign, like Hibi Town's loaf roof: a giant dango skewer on the ridge (pink, white, green)."""
    x, y, z = loc
    k.cyl("DangoStick", 0.05 * s, 2.4 * s, (x, y, z + 0.2 * s), kt.light, verts=8, rot=(0, 1.15, 0))
    for i, c in enumerate(((0.96, 0.66, 0.72), (0.98, 0.96, 0.90), (0.62, 0.80, 0.48))):
        t = (i - 1) * 0.62 * s
        k.blob(f"Dango{i}", (0.62 * s, 0.6 * s, 0.6 * s), (x + t * 0.91, y, z + 0.2 * s + t * 0.41), k.mat(f"DangoBall{i}", c), subdiv=2)


def fac_sweets_kitchen(kt, level):
    w, d = (2.4, 2.0) if level == 1 else (2.8, 2.3) if level == 2 else (3.2, 2.6)
    ridge = house_shell(kt, w, d, level, roof_mat=k.mat("TileSakura", (0.78, 0.52, 0.54)), noren_tex="noren_pink")
    giant_dango(kt, (0.1, 0, ridge + 0.25), 0.85 + 0.2 * level)
    y0 = -d / 2 + 0.55
    k.lathe("Usu", [(0.0, 0), (0.28, 0.0), (0.32, 0.36), (0.26, 0.42), (0.0, 0.38)], (-0.5, y0, 0.19), k.mat("UsuWood", (0.58, 0.40, 0.26)), verts=12)
    k.blob("MochiDough", (0.34, 0.34, 0.12), (-0.5, y0, 0.6), k.mat("Mochi", (0.98, 0.95, 0.88)), subdiv=1)
    k.box("Kine", (0.06, 0.06, 0.9), (-0.15, y0 + 0.1, 0.65), kt.light, bevel=0.01, rot=(0, -0.4, 0), segments=1)
    k.cyl("KineHead", 0.11, 0.34, (0.0, y0 + 0.1, 0.25), kt.wood, verts=10, rot=(0, math.pi / 2, 0))
    k.box("Table", (0.9, 0.5, 0.05), (0.45, d / 2 - 0.45, 0.8), kt.light, bevel=0.015, segments=1)
    mochi_tray(kt, (0.45, d / 2 - 0.45, 0.83))
    bamboo = k.mat("Steamer", (0.82, 0.70, 0.44))
    sx = w / 2 + 0.5
    k.box("Hearth", (0.8, 0.8, 0.35), (sx, -0.2, 0.17), k.mat("StoneHearth", STONE_DARK), bevel=0.04, segments=1)
    for i in range(level + 1):
        k.cyl("Steamer", 0.34, 0.26, (sx, -0.2, 0.48 + i * 0.27), bamboo, verts=12)
        k.cyl("SteamerBand", 0.36, 0.05, (sx, -0.2, 0.37 + i * 0.27), kt.dark, verts=12)
    k.lathe("SteamerLid", [(0, 0), (0.36, 0), (0.2, 0.14), (0, 0.18)], (sx, -0.2, 0.35 + (level + 1) * 0.27), bamboo, verts=12)


def fac_feed_mill(kt, level):
    """Hibi Town's feed mill wears a windmill; ours a water wheel turning the millstones (and sacks of feed)."""
    w, d = (2.2, 1.9) if level == 1 else (2.6, 2.2) if level == 2 else (3.0, 2.4)
    house_shell(kt, w, d, level, roof_mat=k.mat("TileMill", (0.50, 0.46, 0.40)), noren_tex="noren_green")
    r = 0.9 + 0.25 * level
    ax, az = w / 2 + 0.3, r + 0.08
    for dx in (-0.14, 0.14):
        torus("WheelRim", r, 0.06, (ax + dx, 0, az), kt.dark, rot=(0, math.pi / 2, 0), seg=20, minor_seg=5)
    k.cyl("WheelHub", 0.16, 0.45, (ax, 0, az), kt.charred, verts=10, rot=(0, math.pi / 2, 0))
    for i in range(6):
        k.box("WheelSpoke", (0.06, 0.06, 2 * r - 0.1), (ax, 0, az), kt.wood, bevel=0.01, rot=(i * math.pi / 6, 0, 0), segments=1)
    for i in range(12):
        a = i * math.pi / 6
        k.box("WheelPaddle", (0.36, 0.05, 0.26), (ax, math.cos(a) * (r - 0.02), az + math.sin(a) * (r - 0.02)), kt.rnd.choice(kt.planks), bevel=0.01, rot=(a + math.pi / 2, 0, 0), segments=1)
    k.box("WaterRace", (0.5, 2 * r + 0.6, 0.08), (ax, 0, 0.04), k.mat("PaddyWater", PADDY_WATER), bevel=0.01, segments=1)
    stone = k.mat("Millstone", (0.62, 0.60, 0.56))
    y0 = -d / 2 + 0.6
    k.cyl("MillBed", 0.48, 0.2, (-0.35, y0, 0.29), stone, verts=16)
    k.cyl("MillStone", 0.42, 0.18, (-0.35, y0, 0.48), stone, verts=16)
    k.blob("Meal", (0.5, 0.5, 0.05), (-0.35, y0, 0.39), k.mat("Meal", (0.86, 0.76, 0.52)), subdiv=1)
    if level == 3:
        k.cyl("Hopper", 0.3, 0.45, (-0.35, y0, 1.05), kt.wood, verts=10, r2=0.12)
    sack = k.mat("Burlap", (0.80, 0.70, 0.50))
    for i in range(2 + level):
        k.blob("Sack", (0.34, 0.28, 0.42), (-w / 2 - 0.35, -0.6 + (i % 3) * 0.42, 0.21 + 0.36 * (i // 3)), sack, rot=(0, 0, i), subdiv=1)


def fac_tea_roaster(kt, level):
    """In the open: a terrace among tea bushes; a roasting stove under a cloth (lv1), a pavilion (lv2, thatched at lv3);
    racks of drying leaves beside it."""
    w, d = 3.2, 2.6
    yard(kt, w, d, level)
    clay = k.mat("Clay", (0.66, 0.44, 0.32))
    k.box("Stove", (0.9, 0.7, 0.6), (-0.3, -0.1, 0.35), clay, bevel=0.06, segments=2)
    k.cyl("Hoiro", 0.44, 0.1, (-0.3, -0.1, 0.72), kt.iron, verts=16, r2=0.36)
    k.blob("Leaves", (0.66, 0.66, 0.07), (-0.3, -0.1, 0.77), k.mat("TeaLeaves", (0.40, 0.58, 0.30)), subdiv=1)
    k.box("Firebox", (0.3, 0.05, 0.2), (-0.3, -0.46, 0.25), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0.01, segments=1)
    if level == 1:
        canopy(kt, 1.8, 1.4, 1.9, [(-1.1, -0.8), (0.5, -0.8), (-1.1, 0.6), (0.5, 0.6)], cloth_colour=(0.42, 0.56, 0.36))
    else:
        for x in (-1.15, 0.55):
            for y in (-0.85, 0.65):
                post(kt, x, y, 0.05, 2.0, size=0.11, mat=kt.dark)
        k.box("RingBeam", (1.9, 1.7, 0.1), (-0.3, -0.1, 2.0), kt.dark, bevel=0.02, segments=1)
        pavilion_roof(kt, 1.9, 1.7, 2.0, "thatch" if level == 3 else "boards")
    leaf = k.mat("TeaDry", (0.52, 0.62, 0.36))
    for x in (1.0, 1.4):
        post(kt, x, 0.2, 0.05, 0.6 + 0.4 * (level + 1), size=0.06)
    for i in range(level + 1):
        z = 0.45 + i * 0.4
        k.cyl("DryingTray", 0.42, 0.05, (1.2, 0.2, z), kt.basket, verts=12)
        k.blob("DryLeaves", (0.7, 0.7, 0.08), (1.2, 0.2, z + 0.05), leaf, subdiv=1)
    bush = k.mat("TeaBush", (0.30, 0.48, 0.26))
    for i in range(2 + 2 * level):  # (rows of round-clipped tea bushes behind)
        k.blob("TeaBush", (0.62, 0.55, 0.5), (-w / 2 + 0.35 + i * (w - 0.7) / max(1, 1 + 2 * level), d / 2 - 0.1, 0.28), bush, subdiv=1)
    if level >= 2:
        for i in range(level):
            k.lathe("TeaJar", [(0, 0), (0.16, 0), (0.24, 0.22), (0.22, 0.44), (0.1, 0.56), (0, 0.58)], (0.9 + i * 0.42, -1.0, 0.05), k.mat("JarGlaze", (0.36, 0.44, 0.40)), verts=10)


def fac_tofu_press(kt, level):
    """In the open: a lever press weighted with a stone over a tofu box, tubs of soaking beans in clear water, and a
    well (from level 2, roofed at 3)."""
    w, d = 3.2, 2.6
    yard(kt, w, d, level)
    px = -0.5
    for x in (px - 0.45, px + 0.45):
        post(kt, x, 0.3, 0.05, 1.7, size=0.13)
    k.box("PressBeam", (1.1, 0.18, 0.18), (px, 0.3, 1.65), kt.charred, bevel=0.02, segments=1)
    k.box("PressLever", (0.12, 2.0, 0.12), (px, -0.35, 1.05), kt.dark, bevel=0.02, rot=(0.35, 0, 0), segments=1)
    k.blob("PressStone", (0.5, 0.45, 0.4), (px, -1.15, 0.75), k.mat("StoneWeight", STONE_DARK), subdiv=1)
    k.box("PressBox", (0.7, 0.6, 0.5), (px, 0.3, 0.3), kt.wood, bevel=0.02, segments=1)
    water = k.mat("ClearWater", (0.70, 0.84, 0.86))
    for i in range(1 + level // 2 + (level == 3)):
        x = 0.6 + i * 0.6
        k.lathe("Tub", [(0, 0), (0.24, 0), (0.28, 0.32), (0, 0.32)], (x, -0.7, 0.05), kt.wood, verts=12)
        k.cyl("TubWater", 0.25, 0.02, (x, -0.7, 0.35), water, verts=12)
        k.blob("Beans", (0.3, 0.3, 0.04), (x, -0.7, 0.36), k.mat("Soybeans", (0.92, 0.82, 0.52)), subdiv=1)
    k.box("TofuTank", (0.9, 0.5, 0.35), (0.9, 0.5, 0.22), kt.light, bevel=0.02, segments=1)
    k.box("TankWater", (0.8, 0.4, 0.02), (0.9, 0.5, 0.39), water, bevel=0)
    for i in range(2 + level):
        k.box("Tofu", (0.16, 0.16, 0.1), (0.62 + i * 0.18, 0.5, 0.4), k.mat("Tofu", (0.98, 0.97, 0.92)), bevel=0.02, segments=1)
    if level >= 2:  # (the well)
        stone = k.mat("StoneWell", STONE)
        wx, wy = -w / 2 + 0.55, -0.6
        k.lathe("WellRim", [(0.0, 0), (0.45, 0.0), (0.48, 0.6), (0.5, 0.66), (0.36, 0.66), (0.36, 0.1), (0.0, 0.1)], (wx, wy, 0.05), stone, verts=14)
        k.cyl("WellWater", 0.36, 0.02, (wx, wy, 0.45), k.mat("WellDark", (0.30, 0.40, 0.42)), verts=14)
        if level == 3:
            for x in (wx - 0.45, wx + 0.45):
                k.box("WellPost", (0.09, 0.09, 1.7), (x, wy, 0.9), kt.dark, bevel=0.015, segments=1)
            k.board_roof("WellRoof", 1.2, 0.8, 0.28, (wx, wy, 1.75), kt.dark, kt.planks, kt.rnd, overhang=0.15, thickness=0.07)
            k.cyl("Pulley", 0.09, 0.05, (wx, wy, 1.55), kt.light, verts=10, rot=(0, math.pi / 2, 0))
    for i in range(level):
        k.blob("BeanSack", (0.34, 0.28, 0.42), (w / 2 - 0.3, -0.8 + i * 0.42, 0.26), k.mat("Burlap", (0.80, 0.70, 0.50)), rot=(0, 0, i), subdiv=1)


def fac_grill(kt, level):
    """In the open: a long robata hearth with fish on skewers over glowing coals, a red lantern on a pole, a bench; a
    cloth awning from level 2 and a smoke hood with its chimney at 3."""
    w, d = 3.2, 2.6
    yard(kt, w, d, level)
    L = 1.4 + 0.3 * level
    k.box("Hearth", (L, 0.7, 0.7), (-0.1, 0.1, 0.4), k.mat("StoneHearth", STONE_DARK), bevel=0.05, segments=2)
    k.box("Coals", (L - 0.15, 0.5, 0.04), (-0.1, 0.1, 0.76), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0.01, segments=1)
    fish = k.mat("GrilledFish", (0.72, 0.60, 0.46))
    n = 4 + 2 * level
    for i in range(n):
        x = -0.1 - L / 2 + 0.15 + i * (L - 0.3) / (n - 1)
        k.cyl("Skewer", 0.012, 0.7, (x, -0.2, 0.95), kt.light, verts=6, rot=(0.5, 0, 0))
        k.blob("Fish", (0.07, 0.06, 0.26), (x, -0.16, 1.02), fish, rot=(0.5, 0, 0), subdiv=1)
    k.cyl("LanternPole", 0.04, 2.4, (L / 2 + 0.3, -0.6, 1.2), kt.bamboo, verts=8)
    lantern(kt, "RedLantern", (L / 2 + 0.3, -0.6, 1.9), scale=1.0 + 0.2 * level, paper=k.mat("RedPaper", (0.90, 0.30, 0.22), glow=True), cord=0.1)
    k.box("Bench", (1.2, 0.35, 0.06), (-0.3, -1.0, 0.42), kt.light, bevel=0.015, segments=1)
    for x in (-0.8, 0.2):
        k.box("BenchLeg", (0.06, 0.3, 0.4), (x, -1.0, 0.2), kt.dark, bevel=0.01, segments=1)
    if level >= 2:
        canopy(kt, L + 0.8, 1.6, 2.1, [(-0.1 - L / 2 - 0.3, -0.7), (-0.1 + L / 2 + 0.3 - 0.4, -0.7), (-0.1 - L / 2 - 0.3, 0.9), (-0.1 + L / 2 + 0.3 - 0.4, 0.9)], cloth_colour=(0.24, 0.26, 0.34))
    if level == 3:
        k.box("Chimney", (0.28, 0.28, 1.6), (-0.1, 0.75, 2.4), kt.charred, bevel=0.02, segments=1)
        k.box("ChimneyCap", (0.4, 0.4, 0.08), (-0.1, 0.75, 3.24), kt.charred, bevel=0.015, segments=1)
    for i in range(1 + level):
        k.cyl("Charcoal", 0.18, 0.4, (w / 2 - 0.3, 0.8 - i * 0.4, 0.25), k.mat("CharcoalBale", (0.30, 0.28, 0.26)), verts=8)


def fac_sushi_bench(kt, level):
    """In the open: a pale cypress counter under a big red parasol (a cloth roof from level 2), stools for tasters,
    an ice box of fish, and the koi-banner pole (level 2 up), like a fish market's sign."""
    w, d = 3.2, 2.6
    yard(kt, w, d, level)
    hinoki = k.mat("Hinoki", (0.92, 0.82, 0.62))
    k.box("Counter", (2.0, 0.6, 0.85), (-0.2, 0.2, 0.47), hinoki, bevel=0.03, segments=2)
    k.box("CounterTop", (2.1, 0.68, 0.05), (-0.2, 0.2, 0.92), kt.light, bevel=0.015, segments=1)
    k.lathe("Hangiri", [(0.0, 0), (0.3, 0.0), (0.32, 0.12), (0.0, 0.12)], (-0.8, 0.2, 0.945), kt.wood, verts=16)
    k.blob("SushiRice", (0.5, 0.5, 0.08), (-0.8, 0.2, 1.06), k.mat("Rice", (0.98, 0.97, 0.94)), subdiv=1)
    k.box("Geta", (0.6, 0.22, 0.05), (0.1, 0.2, 0.97), kt.wood, bevel=0.01, segments=1)
    for i in range(4):
        x = -0.1 + i * 0.13
        k.blob("Nigiri", (0.1, 0.06, 0.05), (x, 0.2, 1.02), k.mat("Rice", (0.98, 0.97, 0.94)), subdiv=1)
        k.blob("Neta", (0.11, 0.065, 0.025), (x, 0.2, 1.055), k.mat("Tai" if i % 2 else "Tuna", (0.96, 0.66, 0.58) if i % 2 else (0.86, 0.34, 0.32)), subdiv=1)
    k.blob("WholeFish", (0.5, 0.14, 0.12), (0.6, 0.25, 1.0), k.mat("FishBody", (0.62, 0.72, 0.74)), subdiv=2)
    for i in range(1 + level):
        k.cyl("Stool", 0.16, 0.45, (-0.9 + i * 0.5, -0.45, 0.27), kt.wood, verts=10)
    if level == 1:
        parasol(kt, (-1.3, -0.5, 0.05))
    else:
        canopy(kt, 2.6, 1.8, 2.1, [(-1.4, -0.75), (1.0, -0.75), (-1.4, 0.95), (1.0, 0.95)], cloth_colour=(0.84, 0.30, 0.24))
        k.box("IceBox", (0.6, 0.45, 0.4), (-w / 2 + 0.35, 0.8, 0.25), kt.light, bevel=0.02, segments=1)
        k.box("Ice", (0.5, 0.35, 0.04), (-w / 2 + 0.35, 0.8, 0.46), k.mat("Ice", (0.86, 0.94, 0.98)), bevel=0)
    if level >= 2:
        h = 2.6 + 0.6 * level
        bx = w / 2 - 0.25
        k.cyl("BannerPole", 0.05, h, (bx, -0.6, h / 2), kt.bamboo, verts=8)
        k.lathe("PoleBall", [(0, 0), (0.1, 0.05), (0.1, 0.12), (0, 0.18)], (bx, -0.6, h), k.mat("Gold", GOLD), verts=8)
        colours = [(0.20, 0.30, 0.56), (0.84, 0.26, 0.22), (0.96, 0.62, 0.20)]
        for i in range(level):
            z = h - 0.35 - i * 0.55
            L = 1.1 - i * 0.15
            fish = k.lathe("FishBanner", [(0, 0), (0.16, 0.08), (0.2, L * 0.4), (0.14, L * 0.85), (0.2, L)], (bx + 0.05, -0.6, z), k.mat(f"Banner{i}", colours[i % 3]), verts=8)
            fish.rotation_euler = (0, math.pi / 2, 0.15 * i)


def fac_noodle_stall(kt, level):
    """A yatai: a noodle cart with its own little roof and a steaming pot on it, curtains of noodles drying on racks
    beside it (one more each level), a bench for eaters."""
    w, d = 3.2, 2.6
    yard(kt, w, d, level)
    bed = cart(kt, length=1.4, depth=0.8, bed=0.7, wheel_r=0.42)
    for x in (-0.6, 0.6):
        for y in (-0.35, 0.35):
            k.box("CartPost", (0.06, 0.06, 1.3), (x, y, bed + 0.65), kt.dark, bevel=0.01, segments=1)
    k.board_roof("CartRoof", 1.6, 1.1, 0.3, (0, 0, bed + 1.3), kt.dark, kt.planks, kt.rnd, overhang=0.12, thickness=0.07)
    noren(kt, (0, -0.42, bed + 1.25), 1.3, 0.35, "noren_pink")
    k.lathe("Pot", [(0, 0), (0.24, 0), (0.3, 0.24), (0.3, 0.34), (0, 0.34)], (-0.3, 0.0, bed), kt.iron, verts=12)
    k.cyl("Broth", 0.28, 0.02, (-0.3, 0.0, bed + 0.33), k.mat("Broth", (0.86, 0.66, 0.38)), verts=12)
    for i in range(3):
        k.lathe("Bowl", [(0, 0), (0.07, 0), (0.12, 0.08), (0, 0.08)], (0.25 + i * 0.16, -0.15, bed), k.mat("BowlRed", (0.70, 0.22, 0.18)), verts=10)
    noodle = k.mat("Noodles", (0.98, 0.95, 0.86))
    rack_h = 1.5
    for r in range(level):
        y = -0.7 + r * 0.55
        rx = -w / 2 + 0.45
        for x in (rx - 0.05, rx + 0.85):
            post(kt, x, y, 0.05, rack_h, size=0.06)
        k.cyl("DryingPole", 0.025, 1.0, (rx + 0.4, y, rack_h - 0.05), kt.bamboo, verts=6, rot=(0, math.pi / 2, 0))
        with k.unchunked():
            for i in range(8):
                k.box("NoodleStrands", (0.07, 0.02, rack_h * 0.7), (rx + 0.05 + i * 0.105, y, rack_h * 0.62), noodle, bevel=0)
    k.box("Bench", (1.1, 0.32, 0.06), (0.4, -1.05, 0.42), kt.light, bevel=0.015, segments=1)
    for x in (-0.05, 0.85):
        k.box("BenchLeg", (0.06, 0.28, 0.4), (x, -1.05, 0.2), kt.dark, bevel=0.01, segments=1)


def fac_smokehouse(kt, level):
    """A round clay smoke-kiln (taller each level, on a stone base at 3) with bands of rope, a little door and a straw
    hat with a smoke hole; fish hung on poles before it; a stack of cherry-wood logs."""
    w, d = 3.0, 2.6
    yard(kt, w, d, level)
    h = 1.6 + 0.4 * level
    r = 0.62 + 0.06 * level
    base = 0.0
    if level == 3:
        k.cyl("StoneBase", r + 0.22, 0.4, (0, 0.35, 0.2), k.mat("StoneHearth", STONE_DARK), verts=16)
        base = 0.4
    clay = k.mat("KilnClay", (0.78, 0.58, 0.44))
    k.lathe("Kiln", [(0.0, 0.0), (r, 0.0), (r * 1.04, h * 0.3), (r * 0.96, h * 0.7), (r * 0.78, h * 0.95), (r * 0.6, h), (0.0, h)],
            (0, 0.35, base), clay, verts=20)
    for z in (h * 0.35, h * 0.7):
        k.lathe("KilnBand", [(0.0, 0.0), (r * 1.06 - z / h * 0.08, 0.0), (r * 1.06 - z / h * 0.08, 0.08), (0.0, 0.08)], (0, 0.35, base + z),
                k.mat("Rope", (0.62, 0.50, 0.32)), verts=20)
    k.box("KilnDoor", (0.42, 0.12, 0.6), (0, 0.35 - r + 0.02, base + 0.35), kt.dark, bevel=0.06, segments=3)
    k.box("KilnGlow", (0.26, 0.05, 0.12), (0, 0.35 - r - 0.04, base + 0.18), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0.02)
    thatch_hat("KilnHat", r + 0.25, 0.75, (0, 0.35, base + h + 0.12), k.mat("StrawHat", (0.84, 0.72, 0.46)), kt.charred)
    for a in range(4):
        x, y = math.cos(a * math.pi / 2 + 0.6) * r * 0.55, math.sin(a * math.pi / 2 + 0.6) * r * 0.55
        k.cyl("HatPost", 0.035, 0.2, (x, 0.35 + y, base + h + 0.06), kt.dark, verts=8)
    fish = k.mat("SmokedFish", (0.62, 0.40, 0.24))
    for row in range(1 + (level >= 2)):
        y = -0.8 - row * 0.45
        for x in (-1.05, 1.05):
            post(kt, x, y, 0.05, 1.5, size=0.07)
        k.cyl("FishPole", 0.025, 2.2, (0, y, 1.45), kt.bamboo, verts=8, rot=(0, math.pi / 2, 0))
        for i in range(3 + 2 * level):
            k.blob("HangingFish", (0.09, 0.06, 0.3), (-0.9 + i * 1.8 / (2 + 2 * level), y, 1.2), fish, subdiv=1)
    for row in range(level):
        for i in range(4 - row):
            k.cyl("Log", 0.08, 0.6, (w / 2 - 0.35, 0.2 + i * 0.17 + 0.085 * row, 0.13 + row * 0.15), kt.wood, verts=8, rot=(math.pi / 2, 0, 0))


FACTORY_BUILDERS = {"sweets_kitchen": fac_sweets_kitchen, "feed_mill": fac_feed_mill, "tea_roaster": fac_tea_roaster,
                    "tofu_press": fac_tofu_press, "grill": fac_grill, "sushi_bench": fac_sushi_bench,
                    "noodle_stall": fac_noodle_stall, "smokehouse": fac_smokehouse}


def paddy_plot():
    """A rice paddy: still water between raised earth bunds, rows of green rice tufts (cards), a straw bundle."""
    k.reset()
    kt = Kit(86)
    soil = k.mat("Soil", SOIL)
    bund = k.mat("Bund", SOIL_DARK)
    k.box("PaddyBed", (3.0, 2.0, 0.08), (0, 0, 0.0), soil, bevel=0.02, segments=1)
    k.box("PaddyWater", (2.7, 1.7, 0.02), (0, 0, 0.06), k.mat("PaddyWater", PADDY_WATER), bevel=0)
    for x, y, sx, sy in ((0, -0.93, 3.1, 0.24), (0, 0.93, 3.1, 0.24), (-1.43, 0, 0.24, 2.0), (1.43, 0, 0.24, 2.0)):
        k.blob("Bund", (sx, sy, 0.2), (x, y, 0.08), bund, subdiv=1)
    for r in range(5):
        for c in range(8):
            x, y = -1.1 + c * 0.31 + kt.rnd.uniform(-0.03, 0.03), -0.62 + r * 0.31
            k.crossed_card("Rice", "grass_tuft", (0.26, 0.3), (x, y, 0.06), yaw=kt.rnd.uniform(0, math.pi), normal_up=0.7)
    k.cyl("StrawBundle", 0.1, 0.5, (1.75, -0.6, 0.25), kt.straw[1], verts=8, r2=0.05)
    return "farm_paddy_a"


def terrace_wall():
    """A 4 m module of the low dry-stone wall between terraces, a grassy lip on top."""
    k.reset()
    kt = Kit(87)
    k.stone_band("TerraceWall", (4.0, 0.5, 0.6), (0, 0, 0), kt.stones, kt.rnd, course=0.2, block=0.5)
    k.box("TurfLip", (4.0, 0.56, 0.06), (0, 0, 0.63), k.mat("Turf", (0.50, 0.64, 0.38)), bevel=0.02, segments=1)
    return "farm_terrace_wall_a"


def debris_set():
    """Overgrown debris to clear on new land: a stump, a boulder and a tuft of tall weeds (world.md 4.1)."""
    k.reset()
    kt = Kit(88)
    k.cyl("Stump", 0.32, 0.4, (-0.9, 0, 0.2), kt.wood, verts=12, r2=0.27)
    k.cyl("StumpTop", 0.27, 0.02, (-0.9, 0, 0.41), kt.light, verts=12)
    for a in (0.4, 2.3, 4.2):
        k.box("Root", (0.4, 0.1, 0.1), (-0.9 + 0.3 * math.cos(a), 0.3 * math.sin(a), 0.05), kt.wood, bevel=0.03, rot=(0, 0.3, a), segments=1)
    k.blob("Boulder", (0.7, 0.55, 0.5), (0.3, 0.1, 0.22), k.mat("Boulder", STONE_DARK), rot=(0, 0, 0.5), subdiv=2)
    k.blob("Moss", (0.4, 0.3, 0.08), (0.25, 0.1, 0.46), k.mat("Moss", (0.56, 0.66, 0.40)), subdiv=1)
    for i in range(3):
        k.crossed_card("Weeds", "leaves_b", (0.5, 0.6), (1.1 + i * 0.2, -0.1 + i * 0.12, 0.0), yaw=i, normal_up=0.5)
    return "farm_debris_a"


# --- nature and water (C3) --------------------------------------------------------------------------------------

BARK = (0.62, 0.48, 0.38)
BARK_DARK = (0.40, 0.30, 0.26)


def crown(name, centre, radii, count, textures, rnd, size=(0.85, 1.15), lift=0.35):
    """A tree crown of painted cards whose normals point out from its centre (the look-dev keyaki's way)."""
    centre = Vector(centre)
    for i, p in enumerate(k.ellipsoid_points(count, radii, rnd)):
        pos = centre + p
        out = p.normalized()
        rot = out.to_track_quat("Z", "Y").to_euler()
        rot.z += rnd.uniform(-math.pi, math.pi) * 0.3
        s = rnd.uniform(*size)
        k.card(f"{name}{i}", textures[i % len(textures)], (s, s), tuple(pos), tuple(rot), normal_from=tuple(centre - Vector((0, 0, lift))))


def limb(name, start, end, r0, r1, mat):
    start, end = Vector(start), Vector(end)
    d = end - start
    k.cyl(name, r0, d.length, tuple(start + d / 2), mat, verts=10, r2=r1, rot=d.to_track_quat("Z", "Y").to_euler())


def tree_sakura():
    """A cherry tree: a dark curved trunk, a wide spreading crown of soft pink blossom clumps, petals at its foot."""
    k.reset()
    rnd = random.Random(101)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    pts = [Vector((0, 0, 0)), Vector((0.15, 0, 0.9)), Vector((0.05, 0.05, 1.7)), Vector((0.3, 0.0, 2.3))]
    radii = [0.24, 0.19, 0.15, 0.11]
    for i in range(3):
        limb(f"Trunk{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], bark)
    for i in range(5):
        a = i * 2 * math.pi / 5
        k.blob("Root", (0.28, 0.12, 0.12), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), bark, rot=(0, 0, a))
    centres = [(-1.0, 0.3, 2.9), (1.2, -0.2, 3.0), (0.2, 0.9, 3.2), (0.3, -0.8, 2.9), (0.2, 0.1, 3.5)]
    for i, c in enumerate(centres):
        limb(f"Branch{i}", pts[2] + Vector((0, 0, 0.2 * i % 0.5)), Vector(c) * 0.85 + Vector((0, 0, 0.1)), 0.08, 0.035, bark)
        crown(f"Blossom{i}", c, (1.0, 0.95, 0.6), 26, ["sakura_a", "sakura_b"], rnd, size=(0.8, 1.05))
    for i in range(6):  # fallen petals
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(0.6, 1.8)
        k.card("Petals", "sakura_b", (0.5, 0.5), (math.cos(a) * r, math.sin(a) * r, 0.015), (0, 0, rnd.uniform(0, 3)), normal_up=1.0, shadow=False)
    return "tree_sakura_a"


def tree_pine():
    """A black pine: a rugged twisting trunk, flat cloud-shaped pads of needles on its branches."""
    k.reset()
    rnd = random.Random(102)
    bark = k.mat("BarkDark", (0.46, 0.36, 0.30), grain=True)
    pts = [Vector((0, 0, 0)), Vector((0.3, 0, 1.0)), Vector((-0.1, 0.1, 2.0)), Vector((0.25, -0.05, 3.0)), Vector((0.0, 0.0, 3.7))]
    radii = [0.22, 0.17, 0.14, 0.1, 0.06]
    for i in range(4):
        limb(f"Trunk{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], bark)
    pads = [((1.1, 0.2, 1.9), (0.9, 0.7, 0.22)), ((-1.0, -0.3, 2.5), (0.85, 0.7, 0.22)), ((0.8, -0.5, 3.1), (0.8, 0.65, 0.2)),
            ((-0.3, 0.4, 3.6), (0.85, 0.75, 0.22)), ((0.2, 0.0, 4.05), (0.55, 0.5, 0.18))]
    for i, (c, r) in enumerate(pads):
        base = pts[min(4, 1 + i)]
        limb(f"Branch{i}", base, Vector(c) - Vector((0.2 * math.copysign(1, c[0]), 0, 0.05)), 0.07, 0.04, bark)
        k.blob(f"PadCore{i}", (r[0] * 1.6, r[1] * 1.6, r[2] * 1.2), c, k.mat("PineCore", (0.30, 0.50, 0.38)), subdiv=2)
        crown(f"Needles{i}", c, r, 16, ["pine_a"], rnd, size=(0.6, 0.85), lift=0.5)
    return "tree_pine_a"


def bamboo_clump():
    """A clump of tall green bamboo: jointed stalks leaning a little, leaf clusters at the tops, young shoots."""
    k.reset()
    rnd = random.Random(103)
    stalk = k.mat("BambooStalk", (0.56, 0.70, 0.36))
    node = k.mat("BambooNode", (0.44, 0.56, 0.30))
    for i in range(9):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.0, 0.55)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(3.6, 5.0)
        lean = (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), 0)
        k.cyl("Stalk", 0.05, h, (x, y, h / 2), stalk, verts=8, rot=lean)
        for z in [0.5 + j * 0.62 for j in range(int(h / 0.62))]:
            k.cyl("Node", 0.058, 0.035, (x + lean[1] * z, y - lean[0] * z, z), node, verts=8, rot=lean)
        top = Vector((x + lean[1] * h, y - lean[0] * h, h - 0.4))
        crown(f"Leaves{i}", tuple(top), (0.55, 0.55, 0.6), 7, ["bamboo_a"], rnd, size=(0.7, 0.95))
    for i in range(3):
        a = rnd.uniform(0, 6.28)
        k.cyl("Shoot", 0.07, 0.35, (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.17), k.mat("Shoot", (0.66, 0.56, 0.36)), verts=8, r2=0.0)
    return "nature_bamboo_a"


def tea_bush_row():
    """A row of tea bushes clipped into a long smooth hedge (chabatake), dense green."""
    k.reset()
    rnd = random.Random(104)
    core = k.mat("TeaCore", (0.30, 0.52, 0.32))
    k.blob("Hedge", (3.6, 0.9, 0.8), (0, 0, 0.42), core, subdiv=2)
    centre = Vector((0, 0, 0.2))
    for i in range(46):
        x = rnd.uniform(-1.7, 1.7)
        a = rnd.uniform(-1.4, 1.4)
        pos = Vector((x, math.sin(a) * 0.45, 0.42 + math.cos(a) * 0.38))
        out = (pos - Vector((x, 0, 0.2))).normalized()
        rot = out.to_track_quat("Z", "Y").to_euler()
        k.card(f"Tea{i}", "tea_a", (0.55, 0.55), tuple(pos), tuple(rot), normal_from=(x, 0, 0.0), shadow=False)
    return "nature_tea_row_a"


def rock_cluster():
    """Three mossy grey rocks of different sizes, rounded and chunky, moss on top."""
    k.reset()
    stone = k.mat("Rock", STONE_DARK)
    stone2 = k.mat("Rock2", STONE)
    moss = k.mat("Moss", (0.56, 0.66, 0.40))
    for (x, y, s, m, rz) in ((0, 0, 1.0, stone, 0.3), (0.75, 0.25, 0.6, stone2, 1.2), (-0.5, 0.45, 0.45, stone2, 2.0)):
        k.blob("Rock", (0.9 * s, 0.75 * s, 0.6 * s), (x, y, 0.25 * s), m, rot=(0, 0, rz), subdiv=2)
        k.blob("Moss", (0.55 * s, 0.45 * s, 0.1 * s), (x - 0.05 * s, y, 0.53 * s), moss, rot=(0, 0, rz), subdiv=1)
    return "nature_rocks_a"


def hull(name, length, width, depth, mat, rise=0.12, rings=11, around=9):
    """A boat's hull: rings of half-ellipse sections along X, narrowing to the bow and stern and rising at the ends,
    given thickness (an open boat seen from above)."""
    import bpy
    import bmesh
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    loops = []
    for i in range(rings):
        t = i / (rings - 1)
        x = -length / 2 + length * t
        half = width / 2 * max(0.04, math.sin(math.pi * t) ** 0.55)
        lift = rise * (2 * t - 1) ** 4
        deep = depth * max(0.25, math.sin(math.pi * t) ** 0.4)
        ring = []
        for j in range(around):
            a = math.pi * j / (around - 1)  # 0..pi: one gunwale, the keel, the other
            ring.append(bm.verts.new((x, -math.cos(a) * half, depth - math.sin(a) * deep + lift)))
        loops.append(ring)
    for a, b in zip(loops, loops[1:]):
        for j in range(around - 1):
            bm.faces.new([a[j], b[j], b[j + 1], a[j + 1]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    solid = obj.modifiers.new("Solid", "SOLIDIFY")
    solid.thickness = 0.05
    solid.offset = 1.0
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def boat_rowboat():
    """A small wooden rowboat with two oars resting inside, a coil of rope, a straw mat (no water)."""
    k.reset()
    kt = Kit(105)
    hull("Hull", 2.6, 0.95, 0.42, kt.wood)
    k.box("Gunwale", (2.2, 0.05, 0.05), (0, -0.46, 0.43), kt.dark, bevel=0.01, segments=1)
    k.box("Gunwale", (2.2, 0.05, 0.05), (0, 0.46, 0.43), kt.dark, bevel=0.01, segments=1)
    k.box("Floor", (1.9, 0.6, 0.03), (0, 0, 0.1), kt.light, bevel=0.005, segments=1)
    for x in (-0.5, 0.45):
        k.box("Thwart", (0.2, 0.88, 0.05), (x, 0, 0.32), kt.light, bevel=0.012, segments=1)
    for y in (-0.15, 0.15):
        k.box("Oar", (1.8, 0.04, 0.03), (0.05, y, 0.37), kt.light, bevel=0.008, rot=(0, 0.04, 0.05 * (1 if y > 0 else -1)), segments=1)
        k.box("OarBlade", (0.3, 0.12, 0.02), (0.95, y, 0.4), kt.light, bevel=0.01, rot=(0, 0.04, 0), segments=1)
    k.cyl("RopeCoil", 0.14, 0.06, (-0.85, 0, 0.16), k.mat("Rope", (0.84, 0.74, 0.52)), verts=12)
    k.box("StrawMat", (0.5, 0.45, 0.02), (-0.05, 0, 0.13), kt.straw[1], bevel=0.005, segments=1)
    return "boat_rowboat_a"


def boat_lantern_boat():
    """A small wooden spirit boat: a curved prow, a round paper lantern on a pole at the front, a little roof of woven
    reeds, a gentle glow (night only, the game decides)."""
    k.reset()
    kt = Kit(106)
    hull("Hull", 2.2, 0.8, 0.36, kt.charred, rise=0.35)
    k.box("Floor", (1.5, 0.5, 0.03), (0, 0, 0.1), kt.light, bevel=0.005, segments=1)
    for x in (-0.45, 0.25):
        for y in (-0.3, 0.3):
            k.cyl("RoofStick", 0.02, 0.7, (x, y, 0.45), kt.bamboo, verts=6)
    k.box("ReedRoof", (0.9, 0.8, 0.06), (-0.1, 0, 0.82), kt.straw[0], bevel=0.03, rot=(0, 0, 0), segments=2)
    k.cyl("LanternPole", 0.02, 1.0, (0.85, 0, 0.75), kt.dark, verts=6, rot=(0, 0.35, 0))
    lantern(kt, "BoatLantern", (1.05, 0, 1.0), scale=0.8, cord=0.1)
    return "boat_lantern_a"


def floating_lantern():
    """A floating paper lantern (tōrō nagashi): a small square paper lantern on a wooden base, a warm glow."""
    k.reset()
    kt = Kit(107)
    k.box("Base", (0.32, 0.32, 0.06), (0, 0, 0.03), kt.light, bevel=0.012, segments=1)
    k.box("Paper", (0.24, 0.24, 0.26), (0, 0, 0.19), kt.paper_white, bevel=0.008, segments=1)
    for x in (-0.12, 0.12):
        for y in (-0.12, 0.12):
            k.box("Frame", (0.025, 0.025, 0.28), (x, y, 0.19), kt.dark, bevel=0, segments=1)
    k.box("Top", (0.28, 0.28, 0.025), (0, 0, 0.33), kt.dark, bevel=0.005, segments=1)
    return "water_floating_lantern_a"


def mooring_post():
    """A thick wooden mooring post with rope wrapped round it and a small lantern hook."""
    k.reset()
    kt = Kit(108)
    k.cyl("Post", 0.13, 1.6, (0, 0, 0.8 - 0.6), kt.charred, verts=10)
    k.cyl("PostTop", 0.14, 0.06, (0, 0, 1.0), kt.dark, verts=10)
    rope = k.mat("Rope", (0.84, 0.74, 0.52))
    for z in (0.62, 0.7, 0.78):
        k.cyl("Rope", 0.15, 0.05, (0, 0, z), rope, verts=10)
    k.box("Hook", (0.2, 0.03, 0.03), (0.12, 0, 0.92), kt.iron, bevel=0.005, segments=1)
    return "water_mooring_post_a"


# --- the market on the water and the skyline (C4) ------------------------------------------------------------------
# Water convention: for anything standing in the water, z=0 is the water surface; the street (and every deck top) is
# at +0.75 and posts reach the lake bed at -2.5. Boats: the hull below 0, the origin on the waterline, bow toward +X.

DECK = 0.75
BED = -2.5
GOLD = (0.93, 0.75, 0.36)
BLACK = (0.22, 0.20, 0.20)
BRONZE = (0.44, 0.54, 0.46)
DRIFT = (0.88, 0.84, 0.76)
SAIL = (0.97, 0.95, 0.90)
SAIL_STRIPE = (0.25, 0.27, 0.36)
INDIGO = (0.28, 0.36, 0.56)
SKY_BLUE = (0.40, 0.60, 0.84)
MOSS = (0.56, 0.66, 0.40)
ROPE = (0.84, 0.74, 0.52)
ROPE_DARK = (0.46, 0.36, 0.28)


def _new_mesh(name):
    import bpy
    import bmesh
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj, mesh, bmesh.new()


def sweep(name, pts, w, h, mat, bevel=0.0, upright=False):
    """A bar of section w x h along a path of points (curved rails, girders, the kasagi, roof ribs, ropes).
    upright: the section stays vertical (a rail following an arch) instead of square to the path."""
    import bmesh
    pts = [Vector(p) for p in pts]
    obj, mesh, bm = _new_mesh(name)
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = t.cross(Vector((0, 0, 1)))
        if side.length < 1e-4:
            side = Vector((1, 0, 0))
        side.normalize()
        up = Vector((0, 0, 1)) if upright else side.cross(t).normalized()
        rings.append([bm.verts.new(p + side * sx * w / 2 + up * sz * h / 2) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for j in range(4):
            bm.faces.new([a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j]])
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return k._finish(obj, mat, bevel, segments=1)


def beam(name, a, b, w, h, mat, bevel=0.0):
    return sweep(name, [a, b], w, h, mat, bevel)


def rope(name, a, b, r=0.018, mat=None, sag=0.0, n=1):
    """A thin line between two points (rigging, cords), sagging in the middle if asked."""
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, i / n) - Vector((0, 0, sag * math.sin(math.pi * i / n))) for i in range(n + 1)]
    return sweep(name, pts, r * 2, r * 2, mat or k.mat("RopeDark", ROPE_DARK))


def loft(name, rings, mats, closed=False, caps=False, solid=0.0, face_mat=None):
    """A surface through rings of points (hulls, roofs, sails); face_mat(i, j) picks each face's material index."""
    import bmesh
    obj, mesh, bm = _new_mesh(name)
    vr = [[bm.verts.new(Vector(p)) for p in r] for r in rings]
    m = len(rings[0])
    for i, (a, b) in enumerate(zip(vr, vr[1:])):
        for j in range(m if closed else m - 1):
            f = bm.faces.new([a[j], a[(j + 1) % m], b[(j + 1) % m], b[j]])
            if face_mat:
                f.material_index = face_mat(i, j)
    if caps:
        bm.faces.new(list(reversed(vr[0])))
        bm.faces.new(vr[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    for mm in mats:
        obj.data.materials.append(mm)
    if solid:
        s = obj.modifiers.new("Solid", "SOLIDIFY")
        s.thickness = solid
        s.offset = 0.0
    for p in obj.data.polygons:
        p.use_smooth = True
    try:
        obj.data.set_sharp_from_angle(angle=math.radians(40))
    except Exception:
        pass
    return obj


def torus(name, major, minor, loc, mat, rot=(0, 0, 0), seg=12, minor_seg=6):
    import bpy
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=seg, minor_segments=minor_seg,
                                     location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return k._finish(obj, mat, 0)


def lamp(kt, name, loc, s=1.0, paper=None, cord=0.15, frame=None):
    """A cheap little hanging lantern (about 70 triangles) for strings of lights: a six-sided lit paper body with
    dark caps; loc is its bottom."""
    x, y, z = loc
    frame = frame or kt.dark
    k.cyl(name, 0.11 * s, 0.24 * s, (x, y, z + 0.12 * s), paper or kt.paper, verts=6)
    for zz in (z, z + 0.24 * s):
        k.cyl(name + "Cap", 0.075 * s, 0.035 * s, (x, y, zz), frame, verts=6)
    if cord > 0:
        k.cyl(name + "Cord", 0.007, cord, (x, y, z + 0.24 * s + cord / 2), kt.dark, verts=4)


def giboshi(name, loc, s, mat):
    """The onion-shaped cap on a bridge or railing post (giboshi), painted gold."""
    p = [(0.0, 0.0), (0.07, 0.0), (0.075, 0.035), (0.058, 0.06), (0.078, 0.1), (0.07, 0.15), (0.035, 0.2), (0.012, 0.25), (0.0, 0.26)]
    k.lathe(name, [(r * s, z * s) for r, z in p], loc, mat, verts=10)


def water_post(kt, x, y, top, r=0.12, mat=None, verts=8):
    """A round post from the lake bed up to `top`, a little lean, a darker wet band at the waterline."""
    k.cyl("Stilt", r, top - BED, (x, y, (top + BED) / 2), mat or kt.charred, verts=verts, rot=kt.lean(0.008))
    k.cyl("WetBand", r + 0.012, 0.3, (x, y, 0.02), k.mat("WetWood", (0.34, 0.30, 0.26)), verts=verts)


def deck_planks(kt, x0, x1, y0, y1, top, across="Y", width=0.22, mats=None):
    """A plank deck whose top is at `top`; planks run across `across` (their long side), laid side by side."""
    mats = mats or kt.pale
    if across == "Y":
        n = max(2, int(round((x1 - x0) / width)))
        step = (x1 - x0) / n
        for i in range(n):
            trim = kt.rnd.uniform(0, 0.05)
            k.box("Plank", (step - 0.018, (y1 - y0) - trim, 0.06), (x0 + step * (i + 0.5), (y0 + y1) / 2 + kt.rnd.uniform(-trim, trim) / 2,
                  top - 0.03 - kt.rnd.uniform(0, 0.008)), kt.rnd.choice(mats), bevel=0, rot=(kt.rnd.uniform(-0.006, 0.006), 0, 0))
    else:
        n = max(2, int(round((y1 - y0) / width)))
        step = (y1 - y0) / n
        for i in range(n):
            trim = kt.rnd.uniform(0, 0.05)
            k.box("Plank", ((x1 - x0) - trim, step - 0.018, 0.06), ((x0 + x1) / 2 + kt.rnd.uniform(-trim, trim) / 2, y0 + step * (i + 0.5),
                  top - 0.03 - kt.rnd.uniform(0, 0.008)), kt.rnd.choice(mats), bevel=0, rot=(0, kt.rnd.uniform(-0.006, 0.006), 0))


def railing(kt, a, b, posts, h=0.85, mat=None, cap=None, rail_mat=None, mid=True):
    """A straight railing from a to b (points at deck level): posts, a top rail and a middle rail."""
    a, b = Vector(a), Vector(b)
    mat = mat or kt.dark
    for i in range(posts):
        p = a.lerp(b, i / (posts - 1))
        k.box("RailPost", (0.09, 0.09, h), (p.x, p.y, p.z + h / 2), mat, bevel=0, rot=kt.lean(0.008))
        if cap is not None:
            k.cyl("RailCap", 0.065, 0.05, (p.x, p.y, p.z + h + 0.02), cap, verts=6)
    beam("RailTop", a + Vector((0, 0, h - 0.04)), b + Vector((0, 0, h - 0.04)), 0.09, 0.07, rail_mat or kt.light, bevel=0.015)
    if mid:
        beam("RailMid", a + Vector((0, 0, h * 0.45)), b + Vector((0, 0, h * 0.45)), 0.05, 0.05, mat)


def stone_lantern(kt, loc, s=1.0, yaw=0.0):
    """A stone lantern (ishi-dōrō): a foot, a round shaft, a platform, a fire box with lit openings, a wide square
    roof with lifted corners and a jewel on top."""
    x, y, z = loc
    st = k.mat("StoneLantern", (0.74, 0.72, 0.66))
    st2 = k.mat("StoneLantern2", (0.68, 0.66, 0.60))
    k.box("TouroFoot", (0.46 * s, 0.46 * s, 0.12 * s), (x, y, z + 0.06 * s), st2, bevel=0.025 * s, rot=(0, 0, yaw), segments=1)
    k.cyl("TouroShaft", 0.1 * s, 0.56 * s, (x, y, z + 0.4 * s), st, verts=8)
    k.box("TouroPlatform", (0.42 * s, 0.42 * s, 0.1 * s), (x, y, z + 0.73 * s), st2, bevel=0.025 * s, rot=(0, 0, yaw), segments=1)
    k.box("TouroFire", (0.28 * s, 0.28 * s, 0.26 * s), (x, y, z + 0.91 * s), st, bevel=0.015 * s, rot=(0, 0, yaw), segments=1)
    k.box("TouroLight", (0.3 * s, 0.14 * s, 0.14 * s), (x, y, z + 0.92 * s), kt.paper_white, bevel=0, rot=(0, 0, yaw))
    k.box("TouroLight", (0.14 * s, 0.3 * s, 0.14 * s), (x, y, z + 0.92 * s), kt.paper_white, bevel=0, rot=(0, 0, yaw))
    k.cyl("TouroRoof", 0.42 * s, 0.18 * s, (x, y, z + 1.13 * s), st2, verts=4, r2=0.08 * s, rot=(0, 0, math.pi / 4 + yaw))
    k.lathe("TouroJewel", [(0, 0), (0.06 * s, 0), (0.07 * s, 0.06 * s), (0.04 * s, 0.11 * s), (0, 0.15 * s)], (x, y, z + 1.21 * s), st, verts=8)


def torii(kt, name, loc, h, span, r, bottom=None, plaque=True, sode=False, over=None, collar=None):
    """A myōjin torii: two round vermilion legs leaning in a little, a black kasagi with upturned ends over a
    vermilion shimaki, a nuki tie beam through the legs, a centre strut with a blank plaque. loc: the legs' feet at
    loc.z; bottom: where the legs really end (into the water); sode: the side legs of a torii standing in water."""
    x, y, z = loc
    red = k.mat("Vermilion", VERMILION)
    black = k.mat("Kasagi", BLACK)
    bottom = z if bottom is None else bottom
    top = z + h
    kh, sh = 0.075 * h, 0.06 * h
    leg_top = top - kh - sh + 0.02
    over = over if over is not None else 0.2 * span
    for sx in (-1, 1):
        lx = x + sx * span / 2
        k.cyl(name + "Leg", r * 1.08, leg_top - bottom, (lx, y, (leg_top + bottom) / 2), red, verts=12, r2=r * 0.9, rot=(0, -sx * 0.018, 0))
        ch = collar if collar is not None else min(0.5, 0.1 * h)
        k.cyl(name + "Collar", r * 1.22, ch, (lx, y, z + ch / 2 - (0.15 if bottom < z else 0)), black, verts=12)
        if sode:  # side legs fore and aft, tied to the main leg, each with a little black cap
            for sy in (-1, 1):
                ay = y + sy * span * 0.3
                ah = 0.42 * h
                k.cyl(name + "SodeLeg", r * 0.6, ah - bottom + z, (lx, ay, (z + ah + bottom) / 2), red, verts=10)
                k.box(name + "SodeCap", (r * 1.6, r * 1.6, 0.12), (lx, ay, z + ah + 0.06), black, bevel=0.02, segments=1)
                k.cyl(name + "SodeCollar", r * 0.72, ch * 0.8, (lx, ay, z + ch * 0.4 - (0.15 if bottom < z else 0)), black, verts=10)
                for zz in (0.22 * h, 0.38 * h):
                    k.box(name + "SodeTie", (r * 0.7, abs(ay - y), r * 0.6), (lx, (ay + y) / 2, z + zz), red, bevel=0.01, segments=1)
    half = span / 2 + over
    xs = [-half + 2 * half * i / 12 for i in range(13)]
    up = 0.07 * h
    sweep(name + "Kasagi", [(x + xx, y, top - kh / 2 + up * (abs(xx) / half) ** 2.4) for xx in xs], r * 2.5, kh, black, bevel=0.01, upright=True)
    xs2 = [xx * 0.9 for xx in xs]
    sweep(name + "Shimaki", [(x + xx, y, top - kh - sh / 2 + 0.01 + up * 0.9 * (abs(xx) / half) ** 2.4) for xx in xs2], r * 2.1, sh, red, bevel=0.01, upright=True)
    nz = top - 0.27 * h
    k.box(name + "Nuki", (span + r * 5.0, r * 1.1, 0.055 * h), (x, y, nz), red, bevel=0.015, segments=1)
    if plaque:
        k.box(name + "Strut", (0.05 * h, r * 0.9, leg_top - nz), (x, y, (leg_top + nz) / 2), red, bevel=0.01, segments=1)
        pw, ph = 0.1 * h, 0.14 * h
        k.box(name + "PlaqueFrame", (pw, r * 0.8, ph), (x, y - r * 0.4, (leg_top + nz) / 2), black, bevel=0.012, segments=1)
        k.box(name + "PlaqueFace", (pw * 0.74, 0.02, ph * 0.8), (x, y - r * 0.8 - 0.005, (leg_top + nz) / 2), k.mat("PlaqueFace", (0.36, 0.26, 0.22), grain=True), bevel=0)


def hip_roof(name, inner, eave, z_eave, z_top, mat, upturn=0.35, flare=0.3, sag=0.12, thick=0.16, n=8, ribs=10, rib_mat=None):
    """A square hipped roof with deep eaves whose corners sweep up (pagoda, bell tower, lighthouse): a surface from
    the eave line (half size `eave`) up to an inner square (half size `inner`) at z_top, sagging a little between, tile
    ribs down each face, hip ridges at the corners. Leaves the top open (the storey above, or a cap, closes it)."""
    def edge(side, s, half, z, turn, fl):
        c = abs(s) ** 3
        h2 = half + fl * c
        x, y = ((s * h2, -h2), (h2, s * h2), (-s * h2, h2), (-h2, -s * h2))[side]
        return Vector((x, y, z + turn * c))

    def ring(u, s_list):
        pts = []
        for side, s in s_list:
            e = edge(side, s, eave, z_eave, upturn, flare)
            i = edge(side, s, inner, z_top, 0.0, 0.0)
            p = e.lerp(i, u)
            p.z -= sag * math.sin(math.pi * u)
            pts.append(p)
        return pts
    s_list = [(side, -1 + 2 * i / n) for side in range(4) for i in range(n)]
    us = (0.0, 0.33, 0.66, 1.0)
    loft(name, [ring(u, s_list) for u in us], [mat], closed=True, solid=thick)
    rib_mat = rib_mat or mat
    lift = Vector((0, 0, thick / 2 + 0.03))
    for side in range(4):
        for i in range(ribs):
            s = -0.8 + 1.6 * i / (ribs - 1)
            sweep(name + "Rib", [p + lift for p in ring_pts(ring, side, s, us)], 0.075, 0.07, rib_mat)
        hip = [p + lift * 1.6 for p in ring_pts(ring, side, 1.0, us)]
        sweep(name + "Hip", hip, 0.14, 0.13, k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0.02)
        k.box(name + "HipEnd", (0.16, 0.16, 0.2), tuple(hip[0] + Vector((0, 0, 0.06))), k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0.03,
              rot=(0, 0, math.pi / 4 + side * math.pi / 2), segments=1)


def ring_pts(ring, side, s, us):
    return [ring(u, [(side, s)])[0] for u in us]


def tawara(kt, loc, yaw=0.0, s=1.0):
    """A straw rice bale (tawara) lying on its side, round end lids and two rope bands."""
    x, y, z = loc
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    straw = kt.straw[kt.rnd.randrange(3)]
    body = k.lathe("Tawara", [(0, -0.28 * s), (0.155 * s, -0.28 * s), (0.2 * s, -0.16 * s), (0.2 * s, 0.16 * s),
                              (0.155 * s, 0.28 * s), (0, 0.28 * s)], (x, y, z + 0.2 * s), straw, verts=8)
    body.rotation_euler = (0, math.pi / 2, yaw)
    for e in (-0.55, 0.55):
        p = Vector((x, y, z + 0.2 * s)) + d * e * 0.2 * s
        k.cyl("TawaraRope", 0.207 * s, 0.035 * s, tuple(p), k.mat("Rope", ROPE), verts=6, rot=(0, math.pi / 2, yaw))


def barrel(kt, loc, s=1.0):
    x, y, z = loc
    k.lathe("Barrel", [(0, 0), (0.2 * s, 0), (0.24 * s, 0.25 * s), (0.2 * s, 0.5 * s), (0, 0.5 * s)], (x, y, z), kt.wood, verts=12)
    for zz in (0.08, 0.42):
        k.cyl("Hoop", 0.225 * s, 0.035 * s, (x, y, z + zz * s), kt.charred, verts=12)
    k.cyl("BarrelLid", 0.19 * s, 0.02 * s, (x, y, z + 0.505 * s), kt.light, verts=12)


def cargo_crate(kt, loc, size=(0.6, 0.45, 0.42), yaw=0.0):
    x, y, z = loc
    k.box("Crate", size, (x, y, z + size[2] / 2), kt.rnd.choice(kt.pale), bevel=0.02, rot=(0, 0, yaw), segments=1)
    for f in (-0.32, 0.32):
        c, s_ = math.cos(yaw), math.sin(yaw)
        k.box("CrateBand", (0.05, size[1] + 0.02, size[2] + 0.02), (x + f * size[0] * c, y + f * size[0] * s_, z + size[2] / 2),
              kt.dark, bevel=0, rot=(0, 0, yaw))


def hull_at(name, length, width, depth, draft, mat, rise=0.12, rings=11, around=9):
    """The C3 hull, sunk so its waterline is at z=0 (draft below, the rest above)."""
    obj = hull(name, length, width, depth, mat, rise=rise, rings=rings, around=around)
    obj.location.z = -draft
    return obj


def hull_half(length, width, x):
    t = (x + length / 2) / length
    return width / 2 * max(0.04, math.sin(math.pi * min(1, max(0, t))) ** 0.55)


def hull_top(length, depth, rise, x):
    t = (x + length / 2) / length
    return depth + rise * (2 * t - 1) ** 4


def gunwales(kt, length, width, depth, draft, rise, mat=None, inset=0.92):
    """Dark rails along the hull's top edges, following its curve."""
    xs = [-length / 2 * inset + length * inset * i / 12 for i in range(13)]
    for sy in (-1, 1):
        sweep("Gunwale", [(x, sy * (hull_half(length, width, x) + 0.02), hull_top(length, depth, rise, x) - draft + 0.02) for x in xs],
              0.08, 0.08, mat or kt.charred)


def hull_width_at(length, width, depth, rise, draft, x, z):
    """Half the inside width of a hull_at() hull at x and height z (0 below the keel)."""
    t = (x + length / 2) / length
    if t <= 0 or t >= 1:
        return 0.0
    half = width / 2 * max(0.04, math.sin(math.pi * t) ** 0.55)
    lift = rise * (2 * t - 1) ** 4
    deep = depth * max(0.25, math.sin(math.pi * t) ** 0.4)
    s = (depth + lift - (z + draft)) / deep
    if s >= 1:
        return 0.0
    return half * math.sqrt(1 - max(0.0, s) ** 2)


def hull_floor(name, length, width, depth, rise, draft, z, mat, inset=0.07, x0=None, x1=None, n=16):
    """A plank floor or deck laid inside a hull_at() hull at height z, following its sides."""
    x0 = -length / 2 if x0 is None else x0
    x1 = length / 2 if x1 is None else x1
    rings = []
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        hw = hull_width_at(length, width, depth, rise, draft, x, z - 0.03) - inset
        if hw > 0.05:
            rings.append([(x, -hw, z), (x, hw, z)])
    loft(name, rings, [mat], solid=0.04)
    for i in range(1, 6):  # plank seams, painted as thin dark strips
        f = -1 + 2 * i / 6
        pts = [(r[0][0], r[1][1] * f, z + 0.022) for r in rings[1:-1]]
        if len(pts) > 1:
            sweep(name + "Seam", pts, 0.015, 0.004, k.mat("Seam", (0.62, 0.48, 0.34)))


def paper_room(kt, name, cx, cy, half, z0, z1, frame=None):
    """A little lit room (a lantern house): corner posts and paper panels on four sides with a few bars."""
    frame = frame or kt.dark
    k.box(name + "Paper", (half * 2 - 0.04, half * 2 - 0.04, z1 - z0), (cx, cy, (z0 + z1) / 2), kt.paper_white, bevel=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box(name + "Post", (0.1, 0.1, z1 - z0 + 0.04), (cx + sx * half, cy + sy * half, (z0 + z1) / 2), frame, bevel=0.015, segments=1)
    for z in (z0 + 0.03, z1 - 0.03, (z0 + z1) / 2):
        for sy in (-1, 1):
            k.box(name + "Bar", (half * 2, 0.04, 0.04), (cx, cy + sy * (half - 0.005), z), frame, bevel=0)
            k.box(name + "Bar", (0.04, half * 2, 0.04), (cx + sy * (half - 0.005), cy, z), frame, bevel=0)
    for f in (-0.33, 0.33):
        for sy in (-1, 1):
            k.box(name + "Bar", (0.03, 0.04, z1 - z0), (cx + f * half * 2, cy + sy * (half - 0.005), (z0 + z1) / 2), frame, bevel=0)
            k.box(name + "Bar", (0.04, 0.03, z1 - z0), (cx + sy * (half - 0.005), cy + f * half * 2, (z0 + z1) / 2), frame, bevel=0)


def gnarled_pine(kt, base, s=1.0, lean=0.5, seed=0):
    """A small gnarled black pine leaning out (the islet's single pine): a twisting trunk, flat cloud pads of
    needle cards (the C3 pine's way)."""
    rnd = random.Random(seed)
    bark = k.mat("BarkDark", (0.44, 0.34, 0.28), grain=True)
    b = Vector(base)
    pts = [b, b + Vector((0.25, 0.05, 0.9)) * s, b + Vector((0.2 + lean * 0.4, -0.15, 1.7)) * s,
           b + Vector((0.5 + lean * 0.9, 0.05, 2.4)) * s, b + Vector((0.4 + lean * 1.3, -0.05, 2.9)) * s]
    radii = [0.2 * s, 0.16 * s, 0.13 * s, 0.09 * s, 0.06 * s]
    for i in range(4):
        limb(f"PineTrunk{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], bark)
    for i in range(4):
        a = i * 2.1
        k.blob("PineRoot", (0.36 * s, 0.13 * s, 0.12 * s), (b.x + math.cos(a) * 0.18 * s, b.y + math.sin(a) * 0.18 * s, b.z + 0.04), bark, rot=(0, 0, a), subdiv=1)
    pads = [(pts[2] + Vector((-0.9, 0.3, 0.1)) * s, (0.75, 0.6, 0.2)), (pts[3] + Vector((0.7, -0.3, -0.05)) * s, (0.8, 0.65, 0.2)),
            (pts[3] + Vector((-0.5, 0.4, 0.35)) * s, (0.7, 0.55, 0.18)), (pts[4] + Vector((0.4, 0.1, 0.25)) * s, (0.7, 0.6, 0.2)),
            (pts[4] + Vector((-0.2, -0.2, 0.55)) * s, (0.45, 0.4, 0.16))]
    for i, (c, r) in enumerate(pads):
        r = tuple(v * s for v in r)
        limb(f"PineBranch{i}", pts[min(4, 2 + i // 2)], c - Vector((0, 0, 0.06)), 0.06 * s, 0.035 * s, bark)
        k.blob(f"PinePad{i}", (r[0] * 1.6, r[1] * 1.6, r[2] * 1.2), tuple(c), k.mat("PineCore", (0.30, 0.50, 0.38)), subdiv=2)
        crown(f"PineNeedles{i}", tuple(c), r, 13, ["pine_a"], rnd, size=(0.55 * s, 0.8 * s), lift=0.5)
    return pts


# landmarks on the water ------------------------------------------------------------------------------------------

def hero_arched_bridge():
    """A red-lacquered arched taiko bridge (object-prompts D): a high curved plank deck on red girders and red legs in
    the river, red railings with gold-painted giboshi caps, stone footings at both ends. Land object: both ends at z=0
    (street) at x=±4.5; the river below is at z=-0.75, the legs reach -2.5."""
    k.reset()
    kt = Kit(201)
    red = k.mat("Lacquer", VERMILION)
    gold = k.mat("Gold", GOLD)
    # D479 (the owner: "make the bridge higher so the boats can go under it, naturally"): the arch's crown 2.6 m over
    # the street (was 1.9): about 3 m clear over the water at its middle, the steep round rise of a taiko bridge
    half, peak, w = 4.5, 2.6, 2.2

    def zf(x):
        return peak * math.cos(math.pi / 2 * min(1.0, abs(x) / half))
    # the deck: planks across, laid along the arch
    n = 40
    xs = [-half + 2 * half * i / n for i in range(n + 1)]
    for a, b in zip(xs, xs[1:]):
        pa, pb = Vector((a, 0, zf(a))), Vector((b, 0, zf(b)))
        d = pb - pa
        mid = (pa + pb) / 2
        ang = math.atan2(d.z, d.x)
        k.box("DeckPlank", (d.length - 0.02, w - kt.rnd.uniform(0, 0.04), 0.07), (mid.x, 0, mid.z - 0.035), kt.rnd.choice(kt.planks),
              bevel=0, rot=(0, -ang, 0))
    # two red girders under the deck edges, cross beams, legs in the river
    gx = [-half + 2 * half * i / 24 for i in range(25)]
    for sy in (-1, 1):
        sweep("Girder", [(x, sy * (w / 2 - 0.12), zf(x) - 0.22) for x in gx], 0.2, 0.3, red, bevel=0.02, upright=True)
        sweep("Fascia", [(x, sy * (w / 2 + 0.02), zf(x) - 0.06) for x in gx], 0.08, 0.14, red, upright=True)
    for lx in (-2.2, 0.0, 2.2):
        under = zf(lx) - 0.36
        k.box("CrossBeam", (0.22, w + 0.2, 0.22), (lx, 0, under), red, bevel=0.02, segments=1)
        if lx != 0.0:
            for sy in (-1, 1):
                k.cyl("BridgeLeg", 0.13, under - BED, (lx, sy * (w / 2 - 0.12), (under + BED) / 2), red, verts=10)
                k.cyl("LegCollar", 0.15, 0.5, (lx, sy * (w / 2 - 0.12), -0.85), k.mat("Kasagi", BLACK), verts=10)
            k.box("LegTie", (0.14, w, 0.16), (lx, 0, -0.35), red, bevel=0.015, segments=1)
            for sy in (-1, 1):  # sway braces between the leg pairs
                beam("LegBrace", (lx, -sy * (w / 2 - 0.12), -0.35), (lx, sy * (w / 2 - 0.12), under - 0.12), 0.1, 0.1, red)
    # railings: posts on the arch with gold caps, a curved top rail, a middle rail, a low kerb
    rx = [-half + 0.12 + (2 * half - 0.24) * i / 10 for i in range(11)]
    for sy in (-1, 1):
        y = sy * (w / 2 + 0.02)
        for i, x in enumerate(rx):
            end = i in (0, 10)
            ps = 0.16 if end else 0.11
            ph = 1.0 if end else 0.86
            k.box("RailPost", (ps, ps, ph + 0.1), (x, y, zf(x) + ph / 2 - 0.05), red, bevel=0.02, segments=1)
            giboshi("Giboshi", (x, y, zf(x) + ph), 1.45 if end else 1.0, gold)
        tx = [rx[0] + (rx[-1] - rx[0]) * i / 30 for i in range(31)]
        sweep("RailTop", [(x, y, zf(x) + 0.8) for x in tx], 0.11, 0.08, red, bevel=0.015, upright=True)
        sweep("RailMid", [(x, y, zf(x) + 0.45) for x in tx], 0.06, 0.06, red, upright=True)
        sweep("Kerb", [(x, y, zf(x) + 0.06) for x in tx], 0.12, 0.1, red, upright=True)
    for sy in (-1, 1):  # lanterns hung out over the water from the crown of the arch
        for x in (-0.95, 0.95):
            k.box("LampArm", (0.06, 0.4, 0.06), (x, sy * (w / 2 + 0.2), zf(x) + 0.75), red, bevel=0)
            lamp(kt, "BridgeLamp", (x, sy * (w / 2 + 0.36), zf(x) + 0.2), s=1.1, cord=0.27)
    # stone footings (abutments) at both ends, and a flat stone at each landing
    for sx in (-1, 1):
        k.stone_band("Footing", (1.3, w + 0.7, 1.05), (sx * (half - 0.35), 0, -1.05), kt.stones, kt.rnd, course=0.26, block=0.55)
        k.box("Landing", (0.7, w + 0.3, 0.12), (sx * (half + 0.3), 0, -0.05), k.mat("StoneStep", STONE), bevel=0.03, segments=1)
    return "hero_arched_bridge"


def hero_tea_house_stilts():
    """A tea house on stilts over the lake (object-prompts D): a small tiled-roof house on a plank deck (top at +0.75)
    held by posts down to the lake bed, a railing on three sides (the back meets the boardwalk), paper doors, lanterns,
    a red-felt bench on the front deck. Water convention: z=0 is the water surface."""
    k.reset()
    kt = Kit(202)
    W, D = 5.2, 4.2
    # stilts on a grid, beams under the deck, cross braces on the outer rows
    gx, gy = (-2.45, -0.8, 0.8, 2.45), (-1.95, 0.0, 1.95)
    for x in gx:
        for y in gy:
            water_post(kt, x, y, DECK - 0.2, r=0.12)
    for y in gy:
        k.box("DeckBeam", (W, 0.16, 0.18), (0, y, DECK - 0.15), kt.charred, bevel=0.02, segments=1)
    for x in (-2.45, 2.45):
        k.box("DeckBeamY", (0.14, D, 0.14), (x, 0, DECK - 0.3), kt.charred, bevel=0.02, segments=1)
    for y in (-1.95, 1.95):
        for a, b in zip(gx, gx[1:]):
            beam("Brace", (a, y, -0.55), (b, y, DECK - 0.3), 0.08, 0.08, kt.charred)
    for x in (-2.45, 2.45):
        beam("Brace", (x, -1.95, DECK - 0.3), (x, 0.0, -0.55), 0.08, 0.08, kt.charred)
        beam("Brace", (x, 1.95, DECK - 0.3), (x, 0.0, -0.55), 0.08, 0.08, kt.charred)
    deck_planks(kt, -W / 2, W / 2, -D / 2, D / 2, DECK, across="Y")
    # railing: front and both sides (the back stays open toward the shore)
    red = k.mat("Lacquer", VERMILION)
    railing(kt, (-W / 2 + 0.06, -D / 2 + 0.06, DECK), (W / 2 - 0.06, -D / 2 + 0.06, DECK), 6, h=0.8, cap=kt.charred, rail_mat=red)
    for sx in (-1, 1):
        railing(kt, (sx * (W / 2 - 0.06), -D / 2 + 0.06, DECK), (sx * (W / 2 - 0.06), D / 2 - 0.3, DECK), 5, h=0.8, cap=kt.charred, rail_mat=red)
    # the house, set back on the deck
    hw, y0, y1 = 1.6, -0.35, 1.85
    z0, top = DECK, DECK + 2.0
    k.box("HouseFloor", (hw * 2, y1 - y0, 0.08), (0, (y0 + y1) / 2, z0 + 0.06), k.mat("Tatami", (0.84, 0.80, 0.56)), bevel=0.01, segments=1)
    plank_wall(kt, "WallBack", -hw + 0.05, hw - 0.05, z0, top, y1 - 0.04)
    for sx in (-1, 1):
        k.box("WallSide", (0.1, y1 - y0, top - z0 - 0.9), (sx * (hw - 0.04), (y0 + y1) / 2, top - (top - z0 - 0.9) / 2), kt.plaster, bevel=0.01, segments=1)
        plank_wall(kt, "WallSideLow", y0 + 0.05, y1 - 0.05, z0, z0 + 0.9, sx * (hw - 0.04), axis="Y")
        k.box("SideWindow", (0.04, 0.8, 0.5), (sx * (hw + 0.005), (y0 + y1) / 2, z0 + 1.3), kt.shoji, bevel=0)
        k.box("SideWindowFrame", (0.06, 0.88, 0.06), (sx * (hw + 0.02), (y0 + y1) / 2, z0 + 1.02), kt.dark, bevel=0)
    for x in (-hw, -hw / 3, hw / 3, hw):
        post(kt, x, y0, z0, top + 0.02, size=0.13, mat=kt.charred)
    for x in (-hw, hw):
        post(kt, x, y1, z0, top + 0.02, size=0.13, mat=kt.charred)
    k.box("FrontBeam", (hw * 2 + 0.1, 0.16, 0.18), (0, y0, top - 0.04), kt.charred, bevel=0.03, segments=1)
    k.box("BackBeam", (hw * 2 + 0.1, 0.14, 0.14), (0, y1, top - 0.04), kt.charred, bevel=0.03, segments=1)
    shoji(kt, "Shoji", -hw + 0.08, -0.03, z0 + 0.1, top - 0.14, y0 + 0.06, panels=2, open_k=0.55)
    shoji(kt, "Shoji", 0.03, hw - 0.08, z0 + 0.1, top - 0.14, y0 + 0.06, panels=2)
    k.box("LowTable", (0.6, 0.4, 0.05), (-0.75, 0.6, z0 + 0.32), kt.dark, bevel=0.015, segments=1)
    tea_tray(kt, (-0.75, 0.6, z0 + 0.345), cups=2)
    k.gable_roof("Roof", hw * 2, y1 - y0, 0.75, (0, (y0 + y1) / 2, top + 0.04), kt.tile, overhang=0.5, rnd=kt.rnd)
    for x in (-hw, hw):
        k.prism("Gable", [(-(y1 - y0) / 2, 0.0), ((y1 - y0) / 2, 0.0), (0.0, 0.73)], 0.06, (x, (y0 + y1) / 2, top + 0.04), kt.plaster, bevel=0.012)
    # lanterns under the front eave, one red on the corner post, a bench and parasol on the front deck
    for x in (-1.2, 1.2):
        lantern(kt, "EaveLantern", (x, y0 - 0.42, top - 0.5), scale=0.85, paper=kt.paper_white, cord=0.2)
    k.box("LanternArm", (0.5, 0.05, 0.05), (W / 2 - 0.3, -D / 2 + 0.06, DECK + 1.45), kt.dark, bevel=0.01, segments=1)
    k.box("LanternPost", (0.09, 0.09, 1.5), (W / 2 - 0.06, -D / 2 + 0.06, DECK + 0.75), kt.charred, bevel=0.015, segments=1)
    lantern(kt, "PostLantern", (W / 2 - 0.5, -D / 2 + 0.06, DECK + 0.95), scale=0.85, cord=0.15)
    for i in range(9):  # a ring of little lanterns along the railing: front and both sides
        lamp(kt, "RailLamp", (-W / 2 + 0.06 + (W - 0.12) * (i + 0.5) / 9, -D / 2 + 0.06, DECK + 0.95), s=0.8, paper=kt.paper if i % 2 else kt.paper_white, cord=0.0)
    for sx in (-1, 1):
        for i in range(4):
            lamp(kt, "RailLamp", (sx * (W / 2 - 0.06), -D / 2 + 0.06 + (D - 0.36) * (i + 0.7) / 4, DECK + 0.95), s=0.8, paper=kt.paper_white if i % 2 else kt.paper, cord=0.0)
    felt_bench(kt, (-1.2, -1.35, DECK), length=1.3)
    felt_bench(kt, (0.5, -1.35, DECK), length=1.0)
    tea_tray(kt, (0.6, -1.35, DECK + 0.465), cups=2)
    parasol(kt, (-2.1, -1.0, DECK), tilt=(0.1, 0.12, 0))
    return "hero_tea_house_stilts"


def hero_islet_shrine():
    """A tiny shrine on a small rocky islet (object-prompts D): mossy rocks from below the water up to ~+0.6, a little
    hokora with a vermilion roof on a stone base, a small red torii in front, stone lanterns, one gnarled black pine
    leaning over the water with a straw rope, stepping stones at the front. Water convention: z=0 is the surface."""
    k.reset()
    kt = Kit(203)
    rocks = [k.mat("IsletRock0", (0.58, 0.56, 0.52)), k.mat("IsletRock1", (0.66, 0.64, 0.58)), k.mat("IsletRock2", (0.52, 0.50, 0.47))]
    moss = k.mat("Moss", MOSS)
    moss2 = k.mat("MossDark", (0.46, 0.58, 0.36))
    # the island's body: one broad low mass under the water, a ring of boulders, a flat mossy top
    k.blob("IsletBase", (5.6, 4.8, 1.8), (0, 0, -0.75), rocks[2], subdiv=2)
    for i in range(13):
        a = i * 2 * math.pi / 13 + kt.rnd.uniform(-0.2, 0.2)
        r = kt.rnd.uniform(1.9, 2.6)
        s = kt.rnd.uniform(0.7, 1.5)
        x, y = math.cos(a) * r * 1.08, math.sin(a) * r * 0.9
        zt = kt.rnd.uniform(-0.05, 0.55) if i % 3 else kt.rnd.uniform(-0.2, 0.15)
        size = (s * kt.rnd.uniform(1.2, 1.9), s * kt.rnd.uniform(0.8, 1.2), s * kt.rnd.uniform(0.5, 0.8) + 0.6)
        tilt = (kt.rnd.uniform(-0.25, 0.25), kt.rnd.uniform(-0.25, 0.25), a + math.pi / 2 + kt.rnd.uniform(-0.5, 0.5))
        k.blob("Boulder", size, (x, y, zt - size[2] * 0.4), kt.rnd.choice(rocks), rot=tilt)
        if zt > 0.2 and i % 2 == 0:
            k.blob("BoulderMoss", (size[0] * 0.55, size[1] * 0.5, 0.12), (x * 0.95, y * 0.95, zt - 0.06), moss if i % 3 else moss2, rot=tilt)
    for i in range(6):  # small rocks at the waterline
        a = kt.rnd.uniform(0, 6.28)
        r = kt.rnd.uniform(2.4, 2.7)
        k.blob("Pebble", (0.5, 0.4, 0.35), (math.cos(a) * r, math.sin(a) * r * 0.9, -0.05), kt.rnd.choice(rocks), rot=(0.2, 0.1, a), subdiv=1)
    k.blob("IsletTop", (3.8, 3.3, 0.7), (0, 0.15, 0.22), moss, subdiv=2)
    k.blob("IsletTopRock", (1.3, 1.0, 0.8), (1.25, 1.0, 0.35), rocks[1], rot=(0, 0, 0.6))
    k.blob("IsletTopRockMoss", (0.9, 0.7, 0.14), (1.2, 1.0, 0.72), moss2, rot=(0, 0, 0.6))
    top = 0.56
    for i, (x, y) in enumerate(((0.0, -2.8), (0.2, -3.55), (-0.1, -4.3))):  # stepping stones toward the shore
        k.blob("SteppingStone", (0.75, 0.6, 0.4), (x, y, -0.08), rocks[i % 2], rot=(0, 0, i * 0.7), subdiv=1)
    for i, y in enumerate((-2.0, -1.45)):  # a few flat steps up onto the top
        k.box("StoneStep", (0.8, 0.45, 0.16), (0.0, y, 0.2 + i * 0.16), k.mat("StoneStep", STONE), bevel=0.05, rot=(0, 0, kt.rnd.uniform(-0.06, 0.06)), segments=1)
    # the hokora on a stone base
    k.stone_band("HokoraBase", (1.1, 1.0, 0.36), (0, 0.55, top - 0.06), kt.stones, kt.rnd, course=0.18, block=0.4)
    z = top + 0.3
    k.box("HokoraBody", (0.66, 0.56, 0.62), (0, 0.6, z + 0.31), kt.wood, bevel=0.02, segments=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("HokoraPost", (0.07, 0.07, 0.66), (sx * 0.33, 0.6 + sy * 0.28, z + 0.33), kt.dark, bevel=0.01, segments=1)
    k.box("HokoraDoor", (0.42, 0.03, 0.46), (0, 0.6 - 0.29, z + 0.3), kt.dark, bevel=0.008, segments=1)
    k.box("HokoraDoorPaper", (0.34, 0.02, 0.38), (0, 0.6 - 0.305, z + 0.3), kt.paper_white, bevel=0)
    k.box("HokoraBeam", (0.82, 0.7, 0.07), (0, 0.6, z + 0.65), kt.dark, bevel=0.015, segments=1)
    roof = k.mat("VermilionRoof", (0.82, 0.30, 0.22))
    k.board_roof("HokoraRoof", 0.74, 0.6, 0.26, (0, 0.6, z + 0.69), roof, [k.mat("VermilionBoard0", (0.84, 0.32, 0.22)), k.mat("VermilionBoard1", (0.78, 0.28, 0.20))],
                 kt.rnd, overhang=0.18, thickness=0.06)
    k.box("HokoraStep", (0.5, 0.25, 0.1), (0, 0.6 - 0.42, z - 0.02), kt.light, bevel=0.015, segments=1)
    for dx in (-0.12, 0.12):  # offerings: a sake bottle pair, a little dish
        k.lathe("Tokkuri", [(0, 0), (0.035, 0), (0.045, 0.06), (0.015, 0.13), (0, 0.14)], (dx, 0.6 - 0.42, z + 0.03), kt.paper_white, verts=8)
    k.box("Shimenawa", (0.74, 0.06, 0.06), (0, 0.6 - 0.33, z + 0.6), k.mat("Rope", ROPE), bevel=0.02, segments=1)
    # a small red torii in front, stone lanterns either side
    torii(kt, "Torii", (0, -0.9, top - 0.12), 1.9, 1.2, 0.075, collar=0.14)
    lamp(kt, "ToriiLamp", (0, -0.9, top - 0.12 + 1.9 * 0.73 - 0.42), s=0.85, cord=0.14)
    stone_lantern(kt, (-0.9, -0.35, top - 0.08), s=0.75)
    stone_lantern(kt, (0.9, -0.35, top - 0.08), s=0.75)
    # the pine, rope tied round it
    base = Vector((-1.3, 0.8, top - 0.05))
    pts = gnarled_pine(kt, base, s=1.05, lean=-0.6, seed=204)
    torus("PineRope", 0.2, 0.035, (base.x + 0.12, base.y + 0.02, base.z + 0.55), k.mat("Rope", ROPE), rot=(0, 0.12, 0), seg=12)
    for a in (0.0, 2.1, 4.2):
        k.box("Shide", (0.04, 0.03, 0.16), (base.x + 0.12 + math.cos(a) * 0.23, base.y + 0.02 + math.sin(a) * 0.23, base.z + 0.45), kt.paper_white, bevel=0)
    for i in range(4):  # tufts of grass between the rocks
        a = kt.rnd.uniform(0, 6.28)
        k.crossed_card("Tuft", "grass_tuft", (0.4, 0.35), (math.cos(a) * 1.7, math.sin(a) * 1.4, 0.45), yaw=a, normal_up=0.6)
    return "hero_islet_shrine"


def hero_water_torii():
    """A great torii standing in the lake: vermilion legs from the lake bed, black collars at the waterline, side legs
    fore and aft, a black kasagi with upturned ends, a blank plaque. About 6 m above the water (z=0)."""
    k.reset()
    kt = Kit(205)
    torii(kt, "GreatTorii", (0, 0, 0), 6.0, 4.4, 0.27, bottom=BED, sode=True, collar=0.6)
    lamp(kt, "NukiLamp", (0, 0, 6.0 * 0.73 - 0.95), s=2.0, cord=0.38)
    for sx in (-1, 1):  # a stone lantern on a rock in front of each leg, lit at night
        k.blob("LanternRock", (1.4, 1.2, 2.9), (sx * 2.2, -1.7, -1.0), k.mat("IsletRock0", (0.58, 0.56, 0.52)), subdiv=2)
        k.blob("LanternRockMoss", (0.9, 0.8, 0.12), (sx * 2.2, -1.7, 0.16), k.mat("Moss", MOSS), subdiv=1)
        stone_lantern(kt, (sx * 2.2, -1.7, 0.16), s=1.1)
    return "hero_water_torii"


# modules on the water and the port ---------------------------------------------------------------------------------

def pier_straight_a():
    """A straight pier module (object-prompts E): 8 m along Y, a 2.4 m plank deck (top +0.75), pairs of round posts
    every 2 m down to the lake bed (at y=±1, ±3 so modules tile), stringers and caps, a low rail with rope swags on
    the +X side. Water convention."""
    k.reset()
    kt = Kit(211)
    L, W = 8.0, 2.4
    for y in (-3.0, -1.0, 1.0, 3.0):
        for sx in (-1, 1):
            water_post(kt, sx * (W / 2 - 0.1), y, DECK - 0.1, r=0.13)
        k.box("PierCap", (W + 0.1, 0.18, 0.16), (0, y, DECK - 0.17), kt.charred, bevel=0.02, segments=1)
    for x in (-0.75, 0.0, 0.75):
        k.box("Stringer", (0.12, L, 0.12), (x, 0, DECK - 0.1), kt.dark, bevel=0, segments=1)
    for sx in (-1, 1):
        k.box("EdgeBoard", (0.06, L, 0.16), (sx * (W / 2 + 0.03), 0, DECK - 0.09), kt.charred, bevel=0.01, segments=1)
    deck_planks(kt, -W / 2, W / 2, -L / 2, L / 2, DECK, across="X", width=0.22)
    x = W / 2 - 0.08
    rope_m = k.mat("Rope", ROPE)
    for y in (-3.0, -1.0, 1.0, 3.0):
        k.box("RailPost", (0.1, 0.1, 0.62), (x, y, DECK + 0.31), kt.dark, bevel=0.015, rot=kt.lean(0.01), segments=1)
        k.cyl("RailCap", 0.07, 0.05, (x, y, DECK + 0.64), kt.charred, verts=8)
    k.box("RailTop", (0.08, L, 0.06), (x, 0, DECK + 0.58), kt.light, bevel=0.015, segments=1)
    for a, b in ((-3.0, -1.0), (-1.0, 1.0), (1.0, 3.0)):
        rope("RopeSwag", (x, a, DECK + 0.4), (x, b, DECK + 0.4), r=0.016, mat=rope_m, sag=0.14, n=6)
    return "pier_straight_a"


def pier_end_platform():
    """The pier's end platform (object-prompts E): a 5 × 5 m plank deck on thick posts, a railing on the far (+Y) and
    the +X sides, steps down to the water on the -X side for boats, a lantern post, a small bell on a roofed frame,
    two mooring bollards. Joins a pier_straight_a at its -Y edge. Water convention."""
    k.reset()
    kt = Kit(212)
    S = 5.0
    g = (-2.3, 0.0, 2.3)
    for x in g:
        for y in g:
            water_post(kt, x, y, DECK - 0.1, r=0.15, verts=6)
    for y in g:
        k.box("PierCap", (S + 0.1, 0.18, 0.16), (0, y, DECK - 0.17), kt.charred, bevel=0)
    for sx in (-1, 1):
        k.box("EdgeBoard", (0.06, S, 0.16), (sx * (S / 2 + 0.03), 0, DECK - 0.09), kt.charred, bevel=0)
        k.box("EdgeBoard", (S, 0.06, 0.16), (0, sx * (S / 2 + 0.03), DECK - 0.09), kt.charred, bevel=0)
    deck_planks(kt, -S / 2, S / 2, -S / 2, S / 2, DECK, across="X", width=0.24)
    railing(kt, (-S / 2 + 0.06, S / 2 - 0.06, DECK), (S / 2 - 0.06, S / 2 - 0.06, DECK), 6, h=0.85)
    railing(kt, (S / 2 - 0.06, -S / 2 + 0.06, DECK), (S / 2 - 0.06, S / 2 - 0.06, DECK), 6, h=0.85)
    # steps down to the water on the open -X side (a boat landing)
    for i in range(3):
        z = DECK - 0.25 * (i + 1)
        x = -S / 2 - 0.2 - 0.3 * i
        k.box("LandingStep", (0.3, 1.6, 0.07), (x, -0.9, z), kt.rnd.choice(kt.pale), bevel=0)
    for y in (-1.7, -0.1):
        beam("StepStringer", (-S / 2, y, DECK - 0.08), (-S / 2 - 1.0, y, -0.05), 0.08, 0.16, kt.charred)
    # the lantern post on the far corner
    lx, ly = S / 2 - 0.35, S / 2 - 0.35
    k.box("LanternFoot", (0.3, 0.3, 0.1), (lx, ly, DECK + 0.05), kt.charred, bevel=0.02, segments=1)
    k.box("LanternPole", (0.12, 0.12, 2.0), (lx, ly, DECK + 1.05), kt.dark, bevel=0.02, segments=1)
    k.box("LanternArm", (0.7, 0.06, 0.06), (lx - 0.3, ly, DECK + 1.98), kt.dark, bevel=0.01, segments=1)
    lantern(kt, "PierLantern", (lx - 0.55, ly, DECK + 1.45), scale=1.0, cord=0.12)
    k.box("LanternArm", (0.06, 0.7, 0.06), (lx, ly - 0.3, DECK + 1.98), kt.dark, bevel=0, segments=1)
    lamp(kt, "PierLantern2", (lx, ly - 0.55, DECK + 1.5), s=1.5, paper=kt.paper_white, cord=0.1)
    # the bell on a small roofed frame, near the landing
    bx, by = -1.6, 1.6
    for sx in (-1, 1):
        k.box("BellPost", (0.1, 0.1, 1.9), (bx + sx * 0.42, by, DECK + 0.95), kt.charred, bevel=0, rot=kt.lean(0.008))
        k.box("BellFoot", (0.2, 0.3, 0.08), (bx + sx * 0.42, by, DECK + 0.04), kt.dark, bevel=0)
    k.box("BellBeam", (1.1, 0.12, 0.12), (bx, by, DECK + 1.82), kt.dark, bevel=0.02, segments=1)
    for sx in (-1, 1):
        lamp(kt, "BellLamp", (bx + sx * 0.62, by, DECK + 1.35), s=0.8, paper=kt.paper_white, cord=0.22)
    for sy in (-1, 1):
        k.box("BellRoof", (1.4, 0.5, 0.06), (bx, by + sy * 0.2, DECK + 2.0), kt.charred, bevel=0.015, rot=(sy * 0.5, 0, 0), segments=1)
    k.box("BellRidge", (1.46, 0.1, 0.08), (bx, by, DECK + 2.12), kt.dark, bevel=0.015, segments=1)
    bronze = k.mat("Bronze", BRONZE)
    k.lathe("Bell", [(0, 0), (0.17, 0), (0.18, 0.03), (0.15, 0.08), (0.14, 0.22), (0.11, 0.3), (0, 0.32)], (bx, by, DECK + 1.36), bronze, verts=12)
    k.cyl("BellHanger", 0.02, 0.14, (bx, by, DECK + 1.72), kt.iron, verts=6)
    k.cyl("BellRope", 0.012, 0.55, (bx + 0.05, by - 0.05, DECK + 1.14), k.mat("Rope", ROPE), verts=5)
    for x, y in ((-S / 2 + 0.3, -S / 2 + 0.3), (S / 2 - 0.3, -S / 2 + 0.3)):
        k.cyl("Bollard", 0.13, 0.42, (x, y, DECK + 0.21), kt.charred, verts=10)
        k.cyl("BollardCap", 0.15, 0.06, (x, y, DECK + 0.44), kt.iron, verts=10)
    return "pier_end_platform"


def boardwalk_a():
    """A boardwalk module (world.md 5.2, the lakeside promenade): 4 m along X, 2.6 m wide, deck at +0.75 on round posts
    (at x=±1 so modules tile), no rail. Water convention."""
    k.reset()
    kt = Kit(213)
    L, W = 4.0, 2.6
    for x in (-1.0, 1.0):
        for sy in (-1, 1):
            water_post(kt, x, sy * (W / 2 - 0.12), DECK - 0.1, r=0.12)
        k.box("WalkCap", (0.18, W + 0.1, 0.16), (x, 0, DECK - 0.17), kt.charred, bevel=0.02, segments=1)
    for y in (-0.9, 0.0, 0.9):
        k.box("Stringer", (L, 0.12, 0.12), (0, y, DECK - 0.1), kt.dark, bevel=0, segments=1)
    for sy in (-1, 1):
        k.box("EdgeBoard", (L, 0.06, 0.16), (0, sy * (W / 2 + 0.03), DECK - 0.09), kt.charred, bevel=0.01, segments=1)
    deck_planks(kt, -L / 2, L / 2, -W / 2, W / 2, DECK, across="Y", width=0.2)
    return "boardwalk_a"


def port_quay_a():
    """A dressed-stone quay module (the port): 8 m along X, 3 m deep, the wharf wall from the lake bed up to the street
    (+0.75) facing the water at -Y, in battered courses of big stones, coping stones on the edge, paving on top, two
    wooden bollards and an iron mooring ring. Water convention."""
    k.reset()
    kt = Kit(214)
    L, D = 8.0, 3.0
    stones = [k.mat("Quay0", (0.80, 0.78, 0.72)), k.mat("Quay1", (0.74, 0.72, 0.67)), k.mat("Quay2", (0.85, 0.82, 0.75)),
              k.mat("Quay3", (0.77, 0.73, 0.64))]
    wet = [k.mat("QuayWet0", (0.56, 0.56, 0.52)), k.mat("QuayWet1", (0.50, 0.51, 0.48))]
    k.box("QuayCore", (L, D, DECK - BED), (0, 0, (DECK + BED) / 2), k.mat("QuayJoint", (0.58, 0.56, 0.52)), bevel=0, segments=1)
    rows, z0, z1 = 6, BED, DECK - 0.24
    h = (z1 - z0) / rows
    for r in range(rows):
        z = z0 + h * (r + 0.5)
        yf = -D / 2 - 0.05 - 0.2 * (z1 - z) / (z1 - z0)  # the wall leans back as it rises
        x = -L / 2 - (r % 2) * 0.6
        while x < L / 2:
            ln = kt.rnd.uniform(0.9, 1.5)
            a, b = max(x, -L / 2), min(x + ln, L / 2)
            if b - a > 0.15:
                hh = h - kt.rnd.uniform(0.04, 0.08)
                k.box("WallStone", (b - a - 0.05, 0.4, hh), ((a + b) / 2, yf + 0.2 - kt.rnd.uniform(0, 0.03), z), kt.rnd.choice(stones if z > -0.1 else wet),
                      bevel=0.03 if z > -0.1 else 0, rot=(kt.rnd.uniform(-0.02, 0.02), 0, kt.rnd.uniform(-0.01, 0.01)), segments=1)
            x = b
    k.box("WaterlineMoss", (L, 0.06, 0.18), (0, -D / 2 - 0.17, 0.02), k.mat("WaterWeed", (0.46, 0.56, 0.38)), bevel=0)
    x = -L / 2
    while x < L / 2 - 0.1:
        ln = min(kt.rnd.uniform(0.9, 1.2), L / 2 - x)
        k.box("Coping", (ln - 0.03, 0.62, 0.24), (x + ln / 2, -D / 2 + 0.25, DECK - 0.12), stones[2], bevel=0.03, segments=1)
        x += ln
    for row, y in enumerate((-0.25, 0.55, 1.2)):
        x = -L / 2 - (row % 2) * 0.4
        while x < L / 2 - 0.05:
            a, b = max(x, -L / 2), min(x + kt.rnd.uniform(0.9, 1.3), L / 2)
            k.box("Paving", (b - a - 0.04, 0.62 if row < 2 else 0.56, 0.04), ((a + b) / 2, y, DECK + 0.0), kt.rnd.choice(stones), bevel=0)
            x = b
    for x in (-2.5, 2.5):
        k.cyl("Bollard", 0.16, 0.55, (x, -D / 2 + 0.38, DECK + 0.27), kt.charred, verts=10)
        k.cyl("BollardCap", 0.19, 0.07, (x, -D / 2 + 0.38, DECK + 0.57), kt.iron, verts=10)
        k.cyl("BollardRope", 0.17, 0.05, (x, -D / 2 + 0.38, DECK + 0.38), k.mat("Rope", ROPE), verts=10)
    iron = kt.iron
    k.box("RingPlate", (0.22, 0.04, 0.22), (0.0, -D / 2 - 0.08, DECK - 0.45), iron, bevel=0.01, segments=1)
    torus("MooringRing", 0.16, 0.025, (0.0, -D / 2 - 0.12, DECK - 0.62), iron, rot=(0, math.pi / 2, 0), seg=14)
    return "port_quay_a"


def port_bollard_a():
    """A wooden mooring bollard for the street edge: a thick post with an iron cap and band, a loop of rope."""
    k.reset()
    kt = Kit(215)
    k.cyl("Bollard", 0.17, 0.62, (0, 0, 0.31), kt.charred, verts=12, r2=0.15)
    k.cyl("BollardCap", 0.19, 0.08, (0, 0, 0.64), kt.iron, verts=12)
    k.cyl("BollardBand", 0.175, 0.05, (0, 0, 0.12), kt.iron, verts=12)
    rope_m = k.mat("Rope", ROPE)
    for z in (0.4, 0.46):
        k.cyl("RopeWrap", 0.175, 0.05, (0, 0, z), rope_m, verts=12)
    rope("RopeEnd", (0.12, -0.12, 0.43), (0.47, -0.36, 0.1), r=0.022, mat=rope_m, sag=0.1, n=4)
    for i, (r, z) in enumerate(((0.15, 0.03), (0.13, 0.08))):
        torus("RopeCoil", r, 0.03, (0.58, -0.42, z), rope_m, seg=14)
    return "port_bollard_a"


def store_warehouse_tonya():
    """A small market warehouse (tonya, object-prompts C): white plaster walls in dark beams, a dark board base, a teal
    tiled roof, big sliding wooden doors (one slid aside), a little pent roof over them, crates, barrels and rice
    bales stacked in front."""
    k.reset()
    kt = Kit(216)
    w, d, wall = 6.0, 4.5, 3.5
    k.stone_band("Footing", (w + 0.2, d + 0.2, 0.3), (0, 0, 0), kt.stones, kt.rnd, course=0.3, block=0.6)
    z0 = 0.3
    k.box("Body", (w - 0.1, d - 0.1, wall), (0, 0, z0 + wall / 2), kt.plaster, bevel=0.02, segments=1)
    k.box("Base", (w - 0.02, d - 0.02, 0.85), (0, 0, z0 + 0.425), kt.charred, bevel=0.015, segments=1)
    hw, hd = w / 2 - 0.05, d / 2 - 0.05
    for x in (-hw, -hw / 2, 0, hw / 2, hw):
        for y in (-hd, hd):
            if x == 0 and y < 0:
                continue
            k.box("Pillar", (0.18, 0.18, wall + 0.04), (x, y, z0 + wall / 2), kt.charred, bevel=0.02, segments=1)
    for y in (-hd / 2, hd / 2):
        for x in (-hw, hw):
            k.box("Pillar", (0.18, 0.18, wall + 0.04), (x, y, z0 + wall / 2), kt.charred, bevel=0.02, segments=1)
    for z in (z0 + 0.88, z0 + wall - 0.08):
        for y in (-hd, hd):
            k.box("Beam", (w + 0.04, 0.14, 0.16), (0, y, z), kt.charred, bevel=0.015, segments=1)
        for x in (-hw, hw):
            k.box("Beam", (0.14, d + 0.04, 0.16), (x, 0, z), kt.charred, bevel=0.015, segments=1)
    # the doorway: a dark opening, two big plank doors on a top rail, one slid aside over the wall
    dw, dh = 2.4, 2.25
    k.box("Doorway", (dw, 0.06, dh), (0, -hd - 0.02, z0 + dh / 2), k.mat("Dark", (0.20, 0.16, 0.14)), bevel=0)
    k.box("DoorRail", (dw * 2.1, 0.1, 0.1), (0.6, -hd - 0.2, z0 + dh + 0.08), kt.charred, bevel=0.015, segments=1)
    k.box("DoorSill", (dw + 0.3, 0.2, 0.08), (0, -hd - 0.1, z0 + 0.04), kt.dark, bevel=0.015, segments=1)
    for i, x in enumerate((-dw / 4, dw / 2 + dw / 4 + 0.1)):
        plank_wall(kt, f"Door{i}", x - dw / 4, x + dw / 4, z0 + 0.04, z0 + dh, -hd - 0.14)
        for z in (z0 + 0.4, z0 + dh - 0.35):
            k.box("DoorBatten", (dw / 2 - 0.04, 0.05, 0.12), (x, -hd - 0.19, z), kt.charred, bevel=0.01, segments=1)
        k.box("DoorHandle", (0.06, 0.05, 0.3), (x + (dw / 4 - 0.15) * (1 if i == 0 else -1), -hd - 0.21, z0 + 1.1), kt.iron, bevel=0.01, segments=1)
    pent_roof(kt, "Hisashi", 3.6, -hd, z0 + dh + 0.62, 0.8, 0.34, kt.rnd)
    for sx in (-1, 1):
        k.box("HisashiBracket", (0.08, 0.7, 0.08), (sx * 1.6, -hd - 0.35, z0 + dh + 0.32), kt.charred, bevel=0.01, rot=(0.4, 0, 0), segments=1)
    k.box("MidBeam", (w + 0.04, 0.14, 0.16), (0, -hd, z0 + dh + 0.66), kt.charred, bevel=0.015, segments=1)
    k.box("WindowGrille", (0.7, 0.08, 0.36), (-1.9, -hd - 0.04, z0 + wall - 0.5), kt.shoji, bevel=0.01, segments=1)
    k.box("WindowGrille", (0.7, 0.08, 0.36), (1.9, -hd - 0.04, z0 + wall - 0.5), kt.shoji, bevel=0.01, segments=1)
    for x in (-1.9, 1.9):
        lantern(kt, "DoorLantern", (x * 0.8, -hd - 0.35, z0 + dh - 0.25), scale=0.9, paper=kt.paper_white if x < 0 else kt.paper, cord=0.25)
        for f in (-0.2, 0.0, 0.2):
            k.box("GrilleBar", (0.04, 0.1, 0.32), (x + f, -hd - 0.06, z0 + wall - 0.5), kt.light, bevel=0)
    top = z0 + wall
    k.gable_roof("Roof", w, d, 1.05, (0, 0, top + 0.02), kt.tile, overhang=0.42, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 1.03)], 0.08, (x, 0, top + 0.02), kt.plaster, bevel=0.02)
        k.box("GableBeam", (0.1, d, 0.12), (x * 1.01, 0, top + 0.08), kt.charred, bevel=0.01, segments=1)
    # goods in front: crates, rice bales, barrels, a hand cart's worth of stuff
    for i, (x, y, z) in enumerate(((-2.4, -2.85, 0.0), (-1.75, -2.9, 0.0), (-2.1, -2.85, 0.42))):
        cargo_crate(kt, (x, y, z), size=(0.62, 0.5, 0.42), yaw=kt.rnd.uniform(-0.08, 0.08))
    for (x, y, z) in ((1.75, -2.75, 0.0), (2.33, -2.75, 0.0), (2.04, -2.75, 0.36)):
        tawara(kt, (x, y, z), yaw=math.pi / 2 + kt.rnd.uniform(-0.1, 0.1))
    barrel(kt, (2.7, -1.75, 0.3))
    barrel(kt, (-3.25, -1.6, 0.3), s=0.9)
    tawara(kt, (1.4, -3.3, 0.0), yaw=0.3)
    k.blob("Sack", (0.36, 0.3, 0.38), (-1.2, -2.7, 0.19), k.mat("Burlap", (0.80, 0.68, 0.48)), subdiv=1)
    return "store_warehouse_tonya"


def port_lighthouse_a():
    """An Edo-style stone lighthouse (tōmyōdai): a stepped stone base, a tall tapering pedestal of big stones, a wooden
    lantern house of lit paper on top under a small upturned roof with a jewel, a ladder up the side. Land object."""
    k.reset()
    kt = Kit(217)
    st = [k.mat("Tomyo0", (0.76, 0.74, 0.68)), k.mat("Tomyo1", (0.70, 0.68, 0.63)), k.mat("Tomyo2", (0.80, 0.78, 0.72))]
    k.stone_band("Base", (3.2, 3.2, 0.45), (0, 0, 0), kt.stones, kt.rnd, course=0.22, block=0.6)
    k.stone_band("Base2", (2.5, 2.5, 0.4), (0, 0, 0.45), kt.stones, kt.rnd, course=0.2, block=0.55)
    # the pedestal: five courses of big dressed stones, each a little narrower
    z = 0.85
    half = 0.95
    for i in range(5):
        h = 0.78
        top_half = half - 0.07
        k.cyl("Pedestal", half * math.sqrt(2), h - 0.03, (0, 0, z + (h - 0.03) / 2), st[i % 3], verts=4, r2=top_half * math.sqrt(2), rot=(0, 0, math.pi / 4))
        k.box("Joint", (top_half * 2 + 0.06, top_half * 2 + 0.06, 0.05), (0, 0, z + h - 0.02), st[2], bevel=0.01, segments=1)
        z += h
        half = top_half - 0.02
    # a cap slab, then the lantern house of paper
    k.box("CapSlab", (1.7, 1.7, 0.18), (0, 0, z + 0.09), st[0], bevel=0.04, segments=1)
    z += 0.18
    k.box("HouseSill", (1.4, 1.4, 0.1), (0, 0, z + 0.05), kt.charred, bevel=0.015, segments=1)
    paper_room(kt, "Lamp", 0, 0, 0.6, z + 0.1, z + 1.3, frame=kt.charred)
    z += 1.3
    k.box("HouseTop", (1.42, 1.42, 0.12), (0, 0, z + 0.06), kt.charred, bevel=0.015, segments=1)
    hip_roof("LampRoof", 0.25, 1.15, z + 0.14, z + 0.75, kt.tile, upturn=0.22, flare=0.15, sag=0.06, thick=0.1, n=6, ribs=6)
    k.cyl("RoofCap", 0.36, 0.3, (0, 0, z + 0.88), kt.tile, verts=4, r2=0.06, rot=(0, 0, math.pi / 4))
    k.lathe("Jewel", [(0, 0), (0.1, 0), (0.13, 0.1), (0.08, 0.2), (0, 0.28)], (0, 0, z + 1.0), kt.charred, verts=10)
    # a wooden ladder leaning on the pedestal (the lamp-keeper's)
    lx = 1.25
    for sy in (-1, 1):
        beam("LadderRail", (lx, sy * 0.22, 0.85), (0.72, sy * 0.22, 4.9), 0.06, 0.06, kt.wood)
    for i in range(12):
        f = (i + 0.5) / 12
        x = lx + (0.72 - lx) * f
        k.box("LadderRung", (0.05, 0.44, 0.04), (x, 0, 0.85 + (4.9 - 0.85) * f), kt.light, bevel=0)
    return "port_lighthouse_a"


# boats (origin on the waterline, hull below 0, bow toward +X) ------------------------------------------------------

def boat_ferry_a():
    """A small wooden passenger ferry (object-prompts E): an open hull about 6 m long, benches across, a curved reed
    roof on bamboo posts over them, a long steering oar (ro) at the stern, a rope coiled at the bow."""
    k.reset()
    kt = Kit(221)
    L, Wd, dep, dr, rise = 6.0, 1.8, 0.72, 0.3, 0.3
    hull_at("Hull", L, Wd, dep, dr, kt.wood, rise=rise, rings=13)
    gunwales(kt, L, Wd, dep, dr, rise)
    hull_floor("Floor", L, Wd, dep, rise, dr, 0.0, kt.light)
    for x in (-1.5, -0.5, 0.5, 1.5):
        hw = hull_width_at(L, Wd, dep, rise, dr, x, 0.27) - 0.04
        k.box("Bench", (0.3, hw * 2, 0.06), (x, 0, 0.3), kt.rnd.choice(kt.pale), bevel=0.012, segments=1)
    # the reed roof: a shallow barrel vault of woven reed on four bamboo posts
    for x in (-1.75, 1.75):
        for sy in (-1, 1):
            k.cyl("RoofPost", 0.035, 1.3, (x, sy * 0.72, 0.95), kt.bamboo, verts=6)
        k.box("RoofBeam", (0.07, 1.6, 0.07), (x, 0, 1.6), kt.dark, bevel=0.01, segments=1)
    rings = []
    for x in (-2.1, -0.7, 0.7, 2.1):
        rings.append([(x, y, 1.62 + 0.28 * math.cos(math.pi / 2 * y / 1.0)) for y in [-1.0 + 0.25 * j for j in range(9)]])
    loft("ReedRoof", rings, [kt.straw[1]], solid=0.08)
    for x in (-1.4, 0.0, 1.4):
        sweep("RoofBand", [(x, y, 1.67 + 0.28 * math.cos(math.pi / 2 * y / 1.0)) for y in [-1.02 + 0.255 * j for j in range(9)]], 0.06, 0.03, kt.straw[0])
    # the steering oar at the stern, its blade in the water; a rope coil at the bow
    sweep("RoLoom", [(-2.55, 0.35, 0.62), (-3.6, 0.45, 0.15), (-4.2, 0.5, -0.12)], 0.07, 0.07, kt.light)
    beam("RoBlade", (-3.9, 0.48, 0.02), (-4.7, 0.52, -0.3), 0.06, 0.22, kt.light)
    k.cyl("RoPin", 0.04, 0.2, (-2.55, 0.35, 0.55), kt.charred, verts=6)
    k.cyl("RopeCoil", 0.2, 0.08, (2.35, 0, 0.18), k.mat("Rope", ROPE), verts=12)
    for x in (-1.75, 1.75):
        lamp(kt, "RoofLamp", (x, 0, 1.18), s=1.0, paper=kt.paper if x > 0 else kt.paper_white, cord=0.18)
    k.cyl("RopeCoilIn", 0.13, 0.1, (2.35, 0, 0.19), k.mat("RopeDark2", (0.72, 0.62, 0.42)), verts=10)
    k.box("StrawMat", (0.9, 0.9, 0.02), (0, 0, 0.03), kt.straw[2], bevel=0.005, segments=1)
    return "boat_ferry_a"


def boat_merchant_a():
    """A merchant cargo boat (object-prompts E): a wide wooden boat about 7 m long stacked with crates, rice bales and
    barrels, a short mast with its cloth sail rolled up on the yard, a long pole along the side."""
    k.reset()
    kt = Kit(222)
    L, Wd, dep, dr, rise = 7.0, 2.6, 0.95, 0.42, 0.28
    hull_at("Hull", L, Wd, dep, dr, kt.wood, rise=rise, rings=13)
    gunwales(kt, L, Wd, dep, dr, rise)
    xs = [-L / 2 * 0.9 + L * 0.9 * i / 12 for i in range(13)]
    for sy in (-1, 1):  # a darker wale band along each side
        sweep("Wale", [(x, sy * (hull_half(L, Wd, x) + 0.01), hull_top(L, dep, rise, x) - dr - 0.22) for x in xs], 0.06, 0.1, kt.charred)
    hull_floor("Deck", L, Wd, dep, rise, dr, 0.12, kt.light)
    # cargo: crates aft, rice bales mid, barrels forward
    for (x, y, z) in ((-1.9, -0.45, 0.14), (-1.9, 0.4, 0.14), (-1.4, -0.45, 0.14), (-1.65, 0.0, 0.56)):
        cargo_crate(kt, (x, y, z), size=(0.55, 0.5, 0.42), yaw=kt.rnd.uniform(-0.1, 0.1))
    for i in range(3):
        tawara(kt, (-0.45 + i * 0.0, -0.55 + i * 0.42, 0.14), yaw=0.0)
        tawara(kt, (0.2, -0.55 + i * 0.42, 0.14), yaw=0.0)
    for i in range(2):
        tawara(kt, (-0.12, -0.34 + i * 0.42, 0.52), yaw=0.0)
    for (x, y) in ((1.35, -0.35), (1.35, 0.35), (1.85, 0.0)):
        barrel(kt, (x, y, 0.14), s=0.95)
    # the mast, the yard and the rolled sail
    mx = 0.75
    k.cyl("Mast", 0.1, 4.6, (mx, 0, 2.3), kt.dark, verts=8, r2=0.07)
    k.box("MastStep", (0.4, 0.4, 0.2), (mx, 0, 0.24), kt.charred, bevel=0.02, segments=1)
    k.cyl("Yard", 0.06, 3.0, (mx + 0.08, 0, 3.6), kt.light, verts=8, rot=(math.pi / 2, 0, 0))
    lantern(kt, "MastLantern", (mx + 0.3, 0, 3.95), scale=0.8, cord=0.15)
    k.box("MastArm", (0.36, 0.04, 0.04), (mx + 0.16, 0, 4.36), kt.dark, bevel=0)
    k.cyl("RolledSail", 0.16, 2.7, (mx + 0.12, 0, 3.47), k.mat("Sail", SAIL), verts=10, rot=(math.pi / 2, 0, 0), bevel=0.06)
    for y in (-0.9, -0.3, 0.3, 0.9):
        k.cyl("SailTie", 0.17, 0.04, (mx + 0.12, y, 3.47), k.mat("Rope", ROPE), verts=10, rot=(math.pi / 2, 0, 0))
    rope("Stay", (mx, 0, 4.5), (3.3, 0, hull_top(L, dep, rise, 3.3) - dr + 0.05))
    rope("Stay", (mx, 0, 4.5), (-3.2, 0, hull_top(L, dep, rise, -3.2) - dr + 0.05))
    for sy in (-1, 1):
        rope("Shroud", (mx, 0, 4.2), (mx - 0.2, sy * (hull_half(L, Wd, mx - 0.2)), hull_top(L, dep, rise, mx) - dr + 0.04))
    # the long pole resting along the starboard gunwale, a stern sweep oar
    beam("Pole", (-3.3, 0.95, 0.65), (3.4, 0.9, 0.7), 0.06, 0.06, kt.bamboo)
    beam("Ro", (-2.9, -0.4, 0.7), (-4.2, -0.5, -0.1), 0.07, 0.07, kt.light)
    beam("RoBlade", (-3.95, -0.48, 0.05), (-4.6, -0.52, -0.3), 0.06, 0.24, kt.light)
    return "boat_merchant_a"


def boat_yakatabune_a():
    """A yakatabune pleasure boat (object-prompts E): a long wooden hull about 9 m, a little house on deck with glowing
    paper windows down both sides, a low dark roof, red lanterns hanging all along the roof edges, a curved prow."""
    k.reset()
    kt = Kit(223)
    L, Wd, dep, dr, rise = 9.0, 2.7, 0.78, 0.34, 0.38
    hull_at("Hull", L, Wd, dep, dr, kt.wood, rise=rise, rings=15)
    gunwales(kt, L, Wd, dep, dr, rise)
    hull_floor("Deck", L, Wd, dep, rise, dr, 0.36, kt.light)
    x0, x1, hw = -2.7, 2.3, 0.86
    z0, z1 = 0.4, 1.75
    for x in [x0 + (x1 - x0) * i / 5 for i in range(6)]:
        for sy in (-1, 1):
            k.box("HousePost", (0.1, 0.1, z1 - z0), (x, sy * hw, (z0 + z1) / 2), kt.charred, bevel=0.015, segments=1)
    for sy in (-1, 1):
        k.box("HouseSill", (x1 - x0 + 0.1, 0.12, 0.3), (( x0 + x1) / 2, sy * hw, z0 + 0.15), kt.charred, bevel=0.015, segments=1)
        k.box("HouseHead", (x1 - x0 + 0.1, 0.12, 0.12), ((x0 + x1) / 2, sy * hw, z1 - 0.06), kt.charred, bevel=0.015, segments=1)
        k.box("Window", (x1 - x0 - 0.1, 0.03, z1 - z0 - 0.48), ((x0 + x1) / 2, sy * (hw + 0.01), (z0 + 0.3 + z1 - 0.12) / 2), kt.shoji, bevel=0)
        for i in range(10):
            x = x0 + (x1 - x0) * (i + 0.5) / 10
            k.box("WindowBar", (0.025, 0.04, z1 - z0 - 0.48), (x, sy * (hw + 0.025), (z0 + 0.3 + z1 - 0.12) / 2), kt.dark, bevel=0)
        k.box("WindowBarH", (x1 - x0, 0.04, 0.025), ((x0 + x1) / 2, sy * (hw + 0.025), (z0 + 0.3 + z1 - 0.12) / 2), kt.dark, bevel=0)
    for x, open_ in ((x0, False), (x1, True)):  # the end walls: paper doors, the front one open
        k.box("EndWall", (0.06, hw * 2, z1 - z0), (x, 0, (z0 + z1) / 2), kt.shoji if not open_ else k.mat("Dark", (0.30, 0.22, 0.18)), bevel=0)
    k.box("Tatami", (x1 - x0, hw * 2 - 0.1, 0.04), ((x0 + x1) / 2, 0, z0 + 0.02), k.mat("Tatami", (0.84, 0.80, 0.56)), bevel=0)
    k.box("LowTable", (1.6, 0.5, 0.05), (-0.2, 0, z0 + 0.3), kt.dark, bevel=0.01, segments=1)
    # the roof: low and wide, dark boards, a ridge, deep enough to hang lanterns from
    k.board_roof("Roof", x1 - x0 + 0.4, hw * 2, 0.22, ((x0 + x1) / 2, 0, z1 + 0.02), kt.charred, k.tones("RoofBoard", (0.40, 0.36, 0.34), grain=True), kt.rnd,
                 overhang=0.3, thickness=0.08)
    k.box("RoofEdge", (x1 - x0 + 0.9, 0.06, 0.1), ((x0 + x1) / 2, -(hw + 0.31), z1 - 0.05), kt.charred, bevel=0.01, segments=1)
    k.box("RoofEdge", (x1 - x0 + 0.9, 0.06, 0.1), ((x0 + x1) / 2, hw + 0.31, z1 - 0.05), kt.charred, bevel=0.01, segments=1)
    for sy in (-1, 1):
        for i in range(5):
            x = x0 + 0.2 + (x1 - x0 - 0.4) * i / 4
            lantern(kt, "RoofLantern", (x, sy * (hw + 0.33), z1 - 0.5), scale=0.75, cord=0.14)
    # the prow: a curved stem post; a pole at the stern
    sweep("Stem", [(4.2, 0, 0.3), (4.55, 0, 0.75), (4.7, 0, 1.15)], 0.12, 0.14, kt.charred)
    beam("Pole", (-3.8, 0.5, 0.5), (-2.6, 0.6, 2.4), 0.05, 0.05, kt.bamboo)
    return "boat_yakatabune_a"


def boat_fishing_a():
    """A small fishing boat about 4 m long: a heap of net in the stern with floats, a basket, a little paper lantern
    on a bent pole at the bow (for night fishing)."""
    k.reset()
    kt = Kit(224)
    L, Wd, dep, dr, rise = 4.0, 1.25, 0.5, 0.22, 0.24
    hull_at("Hull", L, Wd, dep, dr, kt.wood, rise=rise, rings=11)
    gunwales(kt, L, Wd, dep, dr, rise)
    hull_floor("Floor", L, Wd, dep, rise, dr, -0.06, kt.light)
    for x in (-0.6, 0.6):
        k.box("Thwart", (0.22, hull_width_at(L, Wd, dep, rise, dr, x, 0.16) * 2 - 0.08, 0.05), (x, 0, 0.18), kt.light, bevel=0.012, segments=1)
    net = k.mat("Net", (0.44, 0.48, 0.40))
    k.blob("NetHeap", (0.9, 0.7, 0.32), (-1.0, 0.0, 0.05), net, rot=(0, 0, 0.3), subdiv=2)
    k.blob("NetFold", (0.5, 0.4, 0.2), (-0.85, 0.15, 0.22), net, rot=(0, 0, -0.4), subdiv=1)
    for i, (x, y) in enumerate(((-1.2, -0.2), (-0.8, 0.22), (-1.05, 0.25), (-0.7, -0.15))):
        k.blob("Float", (0.1, 0.1, 0.1), (x, y, 0.22 + 0.03 * (i % 2)), k.mat("GlassFloat", (0.58, 0.76, 0.66)), subdiv=1)
    k.cyl("FishBasket", 0.14, 0.2, (0.05, 0.15, 0.03), kt.basket, verts=10, r2=0.17)
    for i in range(3):
        k.blob("Fish", (0.16, 0.05, 0.04), (0.0 + i * 0.05, 0.12 + i * 0.03, 0.15), k.mat("Fish", (0.70, 0.74, 0.78)), rot=(0, 0, i), subdiv=1)
    sweep("LanternPole", [(1.4, 0, 0.1), (1.6, 0, 0.8), (1.9, 0, 1.25), (2.2, 0, 1.35)], 0.04, 0.04, kt.bamboo)
    lantern(kt, "BowLantern", (2.2, 0, 0.92), scale=0.7, paper=kt.paper_white, cord=0.16)
    beam("Oar", (-0.3, -0.5, 0.28), (-1.9, -0.6, 0.35), 0.04, 0.04, kt.light)
    return "boat_fishing_a"


def ship_sengoku_a():
    """A big Edo cargo sailing ship (sengoku-bune / kitamae-bune), about 16 m: a high flat-bottomed hull whose sheer
    sweeps up to a tall bow stem, dark wales, the lattice bulwarks (kakitatsu) along the waist, deck cargo of rice bales
    and crates under straw mats, a stern house with lit windows on a raised after deck, a huge hanging rudder, one
    tall mast with a big white square sail with dark stripes (no text), a few lines of rigging."""
    k.reset()
    kt = Kit(225)
    xs0, xs1 = -7.3, 7.4

    def tt(x):
        return (x - xs0) / (xs1 - xs0)

    def w(t):
        return max(0.16, 2.2 * math.sin(math.pi * (0.22 + 0.78 * t)))

    def zt(t):
        return 1.25 + 1.3 * max(0.0, (0.3 - t) / 0.3) ** 2 + 1.75 * max(0.0, (t - 0.55) / 0.45) ** 2

    def zb(t):
        return -0.85 + 1.3 * max(0.0, (t - 0.72) / 0.28) ** 1.5 + 0.35 * max(0.0, (0.12 - t) / 0.12)

    def zm(t):
        return zb(t) + 0.5 * (zt(t) - zb(t))

    def zd(x):  # the deck height at x
        t = tt(x)
        return zt(t) - 0.5

    hull_mat = k.mat("ShipHull", (0.78, 0.58, 0.40), grain=True)
    stations = [xs0 + (xs1 - xs0) * i / 23 for i in range(24)]
    rings = []
    for x in stations:
        t = tt(x)
        ww = w(t)
        rings.append([(x, y, z) for y, z in ((-ww, zt(t)), (-0.9 * ww, zm(t)), (-0.48 * ww, zb(t)), (0.48 * ww, zb(t)), (0.9 * ww, zm(t)), (ww, zt(t)))])
    loft("Hull", rings, [hull_mat], caps=True, solid=0.1)
    # a dark bottom below the waterline, wales along the sides, a heavy gunwale
    dark_bottom = k.mat("HullBottom", (0.36, 0.28, 0.24))
    brings = []
    for x in stations[:-2]:
        t = tt(x)
        ww = w(t)
        zw = min(0.05, zm(t))
        brings.append([(x, y, z) for y, z in ((-0.9 * ww * 1.01 - 0.01, zw), (-0.48 * ww * 1.01, zb(t) - 0.03), (0.48 * ww * 1.01, zb(t) - 0.03), (0.9 * ww * 1.01 + 0.01, zw))])
    loft("HullBottom", brings, [dark_bottom])
    sx_list = [xs0 + 0.1 + (xs1 - 0.25 - xs0 - 0.1) * i / 16 for i in range(17)]
    for sy in (-1, 1):
        for f, size in ((0.3, 0.12), (0.62, 0.14)):
            pts = []
            for x in sx_list:
                t = tt(x)
                ww = w(t)
                pts.append((x, sy * ((0.9 + 0.1 * f) * ww + 0.06), zm(t) + f * (zt(t) - zm(t))))
            sweep("Wale", pts, 0.1, size, kt.charred, upright=True)
        sweep("Gunwale", [(x, sy * (w(tt(x)) + 0.04), zt(tt(x)) + 0.05) for x in sx_list], 0.16, 0.14, kt.charred, upright=True)
    # the deck: a strip inside the hull following the sheer
    drings = []
    for x in [xs0 + 0.3 + (xs1 - 0.8 - xs0 - 0.3) * i / 18 for i in range(19)]:
        t = tt(x)
        drings.append([(x, -0.86 * w(t), zd(x)), (x, 0.86 * w(t), zd(x))])
    loft("Deck", drings, [kt.light], solid=0.06)
    # the bulwark lattice (kakitatsu) along the waist: a top rail on short posts, slats between
    bx = [-3.6 + 7.4 * i / 16 for i in range(17)]
    for sy in (-1, 1):
        top = [(x, sy * (w(tt(x)) + 0.02), zt(tt(x)) + 0.75) for x in bx]
        sweep("BulwarkRail", top, 0.12, 0.12, kt.charred, upright=True)
        sweep("BulwarkMid", [(x, y, z - 0.38) for x, y, z in top], 0.06, 0.06, kt.charred, upright=True)
        for i, x in enumerate(bx):
            t = tt(x)
            zz = zt(t)
            k.box("BulwarkSlat", (0.1 if i % 4 == 0 else 0.05, 0.05, 0.72), (x, sy * (w(t) + 0.02), zz + 0.4), kt.charred if i % 4 == 0 else kt.wood, bevel=0)
    # the bow stem (misaki), sweeping up and forward, a rope fender ball on it
    sweep("Stem", [(7.15, 0, 0.2), (7.7, 0, 1.3), (8.1, 0, 2.5), (8.35, 0, 3.4), (8.45, 0, 3.75)], 0.24, 0.32, kt.charred, bevel=0.02)
    k.box("BowBoard", (0.9, 0.55, 0.12), (7.5, 0, zt(tt(7.4)) + 0.02), kt.charred, bevel=0, rot=(0, -0.45, 0))
    for i in range(2):  # anchors hung at the bow
        sy = (-1, 1)[i]
        k.cyl("AnchorShank", 0.05, 1.0, (6.3, sy * 0.95, zt(tt(6.3)) - 0.3), kt.iron, verts=6, rot=(0.25 * sy, 0.3, 0))
        for a in range(4):
            ang = a * math.pi / 2
            k.box("AnchorFluke", (0.32, 0.05, 0.05), (6.3 + 0.13 * math.cos(ang), sy * 0.95 + 0.13 * math.sin(ang), zt(tt(6.3)) - 0.78),
                  kt.iron, bevel=0, rot=(0, -0.6, ang))
    # the after deck (raised) and the stern house with lit windows
    k.box("AfterDeck", (3.6, 2.7, 0.2), (-5.35, 0, 1.85), kt.light, bevel=0.02, segments=1)
    k.box("AfterDeckFace", (0.08, 2.7, 0.9), (-3.55, 0, 1.4), kt.dark, bevel=0.01, segments=1)
    hx0, hx1, hhw, hz0, hz1 = -6.8, -4.3, 1.05, 1.95, 3.25
    k.box("HouseBody", (hx1 - hx0, hhw * 2, hz1 - hz0), ((hx0 + hx1) / 2, 0, (hz0 + hz1) / 2), kt.wood, bevel=0.015, segments=1)
    for x in (hx0, hx1):
        for sy in (-1, 1):
            k.box("HousePost", (0.1, 0.1, hz1 - hz0), (x, sy * hhw, (hz0 + hz1) / 2), kt.charred, bevel=0.01, segments=1)
    for sy in (-1, 1):
        k.box("HouseWindow", (1.7, 0.03, 0.55), ((hx0 + hx1) / 2, sy * (hhw + 0.01), hz0 + 0.8), kt.shoji, bevel=0)
        for f in (-0.56, -0.28, 0.0, 0.28, 0.56):
            k.box("HouseWindowBar", (0.03, 0.04, 0.55), ((hx0 + hx1) / 2 + f, sy * (hhw + 0.025), hz0 + 0.8), kt.charred, bevel=0)
    k.box("HouseDoor", (0.03, 0.8, 1.0), (hx1 + 0.01, 0, hz0 + 0.5), kt.shoji, bevel=0)
    k.board_roof("HouseRoof", hx1 - hx0, hhw * 2, 0.4, ((hx0 + hx1) / 2, 0, hz1 + 0.02), kt.charred, kt.planks, kt.rnd, overhang=0.28, thickness=0.08)
    for x in (hx0 - 0.02, hx1 + 0.02):
        k.prism("HouseGable", [(-hhw, 0.0), (hhw, 0.0), (0.0, 0.38)], 0.05, (x, 0, hz1 + 0.02), kt.wood, bevel=0.01)
    lantern(kt, "SternLantern", (-7.4, 0, 2.75), scale=0.8, cord=0.0)
    for sy in (-1, 1):
        for x in (-6.2, -4.9):
            lamp(kt, "HouseLamp", (x, sy * (hhw + 0.24), hz1 - 0.42), s=1.0, cord=0.18)
    k.box("LanternArm", (0.5, 0.05, 0.05), (-7.3, 0, 3.1), kt.charred, bevel=0.01, segments=1)
    k.cyl("LanternCord", 0.01, 0.1, (-7.4, 0, 3.05), kt.dark, verts=5)
    # the big rudder hanging from the stern, its stock and a tiller over the after deck
    k.box("Rudder", (1.5, 0.14, 2.6), (-8.0, 0, 0.1), kt.charred, bevel=0.03, rot=(0, 0.12, 0), segments=1)
    for z in (-0.6, 0.2, 1.0):
        k.box("RudderBand", (1.52, 0.17, 0.08), (-8.0 + 0.12 * z, 0, z), kt.iron, bevel=0, rot=(0, 0.12, 0))
    k.cyl("RudderStock", 0.13, 2.6, (-7.55, 0, 2.05), kt.dark, verts=8, rot=(0, 0.12, 0))
    beam("Tiller", (-7.4, 0, 3.1), (-6.95, 0, 3.15), 0.12, 0.12, kt.dark)
    # cargo: rice bales and crates in the waist, under straw mats
    for i, x in enumerate((-2.9, -2.35, -1.8)):
        for j in range(3):
            tawara(kt, (x, -0.69 + j * 0.69, zd(x)), yaw=math.pi / 2, s=1.3)
    for j in range(2):
        tawara(kt, (-2.62, -0.35 + j * 0.69, zd(-2.6) + 0.5), yaw=math.pi / 2, s=1.3)
        tawara(kt, (-2.07, -0.35 + j * 0.69, zd(-2.1) + 0.5), yaw=math.pi / 2, s=1.3)
    for (x, y, zz, sz) in ((2.0, -0.7, 0, 0.6), (2.0, 0.0, 0, 0.6), (2.0, 0.7, 0, 0.6), (2.7, -0.4, 0, 0.6), (2.7, 0.35, 0, 0.6)):
        cargo_crate(kt, (x, y, zd(x) + zz), size=(sz, sz, 0.55), yaw=kt.rnd.uniform(-0.08, 0.08))
    for sy in (-1, 1):  # straw mats thrown over the bales, hanging down the sides
        k.box("StrawMat", (1.5, 0.9, 0.05), (-2.35, sy * 0.42, zd(-2.3) + 0.98), kt.straw[0], bevel=0.02, rot=(sy * 0.42, 0, 0), segments=1)
    k.box("CargoCloth", (1.25, 1.5, 0.04), (2.32, -0.05, zd(2.3) + 0.58), k.mat("CoverIndigo", INDIGO), bevel=0.015, rot=(0.05, 0, 0.06), segments=1)
    for x in (2.05, 2.6):
        k.box("CargoRope", (0.04, 1.55, 0.05), (x, -0.05, zd(2.3) + 0.61), k.mat("Rope", ROPE), bevel=0, rot=(0.05, 0, 0.06))
    # the mast, yard and the big square sail, bellied forward by the wind
    mx = 0.4
    k.cyl("Mast", 0.22, 13.6, (mx, 0, zd(mx) + 6.8), kt.dark, verts=10, r2=0.13)
    k.box("MastPartner", (0.7, 0.9, 0.5), (mx, 0, zd(mx) + 0.25), kt.charred, bevel=0)
    k.cyl("MastHead", 0.16, 0.3, (mx, 0, zd(mx) + 13.55), kt.charred, verts=10)
    yz = zd(mx) + 12.9
    for sy in (-1, 1):
        k.cyl("Yard", 0.14, 5.3, (mx + 0.25, sy * 2.6, yz), kt.light, verts=8, r2=0.07, rot=(-sy * math.pi / 2, 0, 0))
    ztop, zbot, half = yz - 0.2, zd(mx) + 4.2, 4.7
    vs = [0.0, 0.14, 0.24, 0.27, 0.42, 0.52, 0.55, 0.70, 0.80, 0.83, 1.0]
    stripe = {2, 5, 8}
    us = [i / 12 for i in range(13)]
    srings = []
    for v in vs:
        z = ztop + (zbot - ztop) * v
        row = []
        for u in us:
            y = -half + 2 * half * u
            belly = 1.5 * math.sin(math.pi * u) ** 0.8 * math.sin(math.pi * min(1.0, v * 0.62))
            row.append((mx + 0.42 + belly, y * (1 - 0.04 * v), z))
        srings.append(row)
    loft("Sail", srings, [k.mat("Sail", SAIL), k.mat("SailStripe", SAIL_STRIPE)], solid=0.03,
         face_mat=lambda i, j: 1 if i in stripe else 0)
    for j in (3, 6, 9):  # vertical seams of the cloth, painted darker
        u = us[j]
        sweep("SailSeam", [(srings[i][j][0] + 0.03, srings[i][j][1], srings[i][j][2]) for i in range(len(vs))], 0.025, 0.02, k.mat("SailSeam", (0.86, 0.84, 0.78)))
    # rigging: forestay to the stem, a backstay to the stern, shrouds, sheets from the sail's foot
    head = (mx, 0, zd(mx) + 13.4)
    rope("Forestay", head, (8.4, 0, 3.6))
    rope("Backstay", head, (-6.9, 0, 3.4))
    for sy in (-1, 1):
        rope("Shroud", head, (mx - 0.6, sy * (w(tt(mx - 0.6)) + 0.04), zt(tt(mx - 0.6)) + 0.8))
        rope("Shroud", head, (mx + 1.6, sy * (w(tt(mx + 1.6)) + 0.04), zt(tt(mx + 1.6)) + 0.8))
        foot = srings[-1][0 if sy < 0 else -1]
        rope("Sheet", foot, (-3.4, sy * 1.25, 2.0), sag=0.25, n=4)
        rope("Brace", (mx + 0.25, sy * 5.2, yz), (-6.6, sy * 0.9, 3.2), sag=0.4, n=4)
    return "ship_sengoku_a"


# the beach --------------------------------------------------------------------------------------------------------

def store_beach_stall_lv2():
    """A summer beach stall (umi no ie, object-prompts C): a light wooden stall on the sand with a reed-screen roof, reed
    blinds at the back, a counter with a shaved-ice machine, syrup bottles in four colours, a tub of bottles in water,
    a blank blue-and-white flag on a pole, a bench in front."""
    k.reset()
    kt = Kit(231)
    W, D, top = 2.8, 1.7, 2.05
    hw, hd = W / 2 - 0.08, D / 2 - 0.08
    for x in (-hw, hw):
        for y in (-hd, hd):
            post(kt, x, y, -0.15, top, size=0.1, mat=kt.light)
    for y in (-hd, hd):
        k.box("Beam", (W + 0.1, 0.1, 0.1), (0, y, top - 0.04), kt.wood, bevel=0.015, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.1, D + 0.1, 0.1), (x, 0, top - 0.04), kt.wood, bevel=0.015, segments=1)
    k.box("Floor", (W - 0.1, D - 0.1, 0.06), (0, 0, 0.12), kt.light, bevel=0.01, segments=1)
    for x in (-hw, 0, hw):
        k.box("FloorLeg", (0.08, D - 0.2, 0.12), (x, 0, 0.05), kt.wood, bevel=0, segments=1)
    # the reed-screen roof: a light frame sloping to the front, reed matting on it, battens
    slope = 0.22
    k.box("RoofFrame", (W + 0.6, D + 0.6, 0.06), (0, 0, top + 0.12), kt.wood, bevel=0.015, rot=(-slope, 0, 0), segments=1)
    n = 40
    for i in range(n):
        x = -(W + 0.5) / 2 + (W + 0.5) * (i + 0.5) / n
        k.box("Reed", ((W + 0.5) / n - 0.012, D + 0.62 - kt.rnd.uniform(0, 0.08), 0.035), (x, 0, top + 0.165), kt.rnd.choice(kt.straw), bevel=0, rot=(-slope, 0, 0))
    for f in (-0.35, 0.0, 0.35):
        y = f * (D + 0.5)
        k.box("RoofBatten", (W + 0.6, 0.05, 0.04), (0, y, top + 0.2 - y * math.tan(slope)), kt.wood, bevel=0, rot=(-slope, 0, 0))
    for i in range(7):  # a festive string of little lanterns under the front edge of the roof
        lamp(kt, "StringLamp", (-W / 2 + 0.1 + (W - 0.2) * i / 6, -hd - 0.22, top - 0.22 - 0.06 * math.sin(math.pi * i / 6)), s=0.75,
             paper=(kt.paper, kt.paper_white, k.mat("LanternPaperBlue", (0.62, 0.78, 0.96), glow=True))[i % 3], cord=0.12)
    # reed blinds (sudare) at the back and one side
    reed_wall = k.mat("ReedBlind", (0.84, 0.72, 0.46))
    k.box("BackBlind", (W - 0.2, 0.03, 1.6), (0, hd + 0.02, 1.05), reed_wall, bevel=0)
    k.box("SideBlind", (0.03, D - 0.2, 1.1), (-hw - 0.02, 0, 1.3), reed_wall, bevel=0)
    for z in (0.4, 1.0, 1.6):
        k.box("BlindTie", (W - 0.2, 0.04, 0.02), (0, hd - 0.0, z + 0.05), kt.dark, bevel=0)
    # the counter and what's on it
    k.box("CounterCore", (W - 0.3, 0.5, 0.72), (0, -hd + 0.3, 0.51), kt.pale[1], bevel=0.01, segments=1)
    k.slats("Slat", -W / 2 + 0.2, W / 2 - 0.2, 0.18, 0.86, -hd + 0.04, kt.pale, kt.rnd)
    k.box("Counter", (W - 0.14, 0.62, 0.06), (0, -hd + 0.28, 0.9), kt.light, bevel=0.02, segments=1)
    cz = 0.93
    # shaved-ice machine: a heavy foot, a column, a big crank wheel on top, an ice block, a bowl beneath
    iron = k.mat("IceMachine", (0.36, 0.52, 0.62))
    ix, iy = -0.55, -hd + 0.3
    k.box("IceFoot", (0.34, 0.3, 0.05), (ix, iy, cz + 0.025), iron, bevel=0.01, segments=1)
    k.box("IceColumn", (0.07, 0.07, 0.62), (ix, iy + 0.12, cz + 0.33), iron, bevel=0.01, segments=1)
    k.box("IceArm", (0.3, 0.26, 0.06), (ix, iy, cz + 0.6), iron, bevel=0.01, segments=1)
    k.box("IceBlock", (0.18, 0.18, 0.16), (ix, iy, cz + 0.49), k.mat("Ice", (0.84, 0.94, 0.98)), bevel=0.02, segments=1)
    k.cyl("IceWheel", 0.2, 0.03, (ix, iy, cz + 0.72), k.mat("WheelRed", (0.82, 0.28, 0.22)), verts=16)
    k.cyl("IceWheelIn", 0.15, 0.035, (ix, iy, cz + 0.72), k.mat("WheelHole", (0.98, 0.92, 0.80)), verts=16)
    for a in range(4):
        k.box("IceSpoke", (0.3, 0.03, 0.03), (ix, iy, cz + 0.725), k.mat("WheelRed", (0.82, 0.28, 0.22)), bevel=0, rot=(0, 0, a * math.pi / 4))
    k.cyl("IceCrank", 0.015, 0.12, (ix + 0.17, iy, cz + 0.79), kt.dark, verts=6)
    k.lathe("IceBowl", [(0, 0), (0.05, 0), (0.09, 0.07), (0, 0.07)], (ix, iy, cz + 0.05), k.mat("GlassBowl", (0.78, 0.90, 0.92)), verts=10)
    k.blob("ShavedIce", (0.15, 0.15, 0.12), (ix, iy, cz + 0.15), k.mat("ShavedIce", (0.98, 0.98, 0.98)), subdiv=1)
    k.blob("Syrup", (0.11, 0.11, 0.05), (ix, iy, cz + 0.2), k.mat("SyrupRed", (0.92, 0.30, 0.34)), subdiv=1)
    for i, c in enumerate(((0.92, 0.30, 0.34), (0.46, 0.78, 0.40), (0.98, 0.84, 0.32), (0.40, 0.66, 0.92))):
        k.lathe("SyrupBottle", [(0, 0), (0.05, 0), (0.05, 0.16), (0.02, 0.22), (0.02, 0.26), (0, 0.26)], (0.0 + i * 0.13, -hd + 0.42, cz), k.mat(f"Syrup{i}", c), verts=8)
    for (x, y) in ((0.62, -hd + 0.2), (0.78, -hd + 0.26)):
        k.lathe("Cup", [(0, 0), (0.04, 0), (0.055, 0.08), (0, 0.08)], (x, y, cz), k.mat("PaperCup", (0.98, 0.96, 0.92)), verts=8)
    # a tub of bottles cooling in water, a cooler box, a bench out front
    k.cyl("Tub", 0.3, 0.32, (hw + 0.55, -0.45, 0.16), kt.wood, verts=12)
    k.cyl("TubHoop", 0.31, 0.04, (hw + 0.55, -0.45, 0.25), kt.charred, verts=12)
    k.cyl("TubWater", 0.27, 0.02, (hw + 0.55, -0.45, 0.29), k.mat("TubWater", (0.62, 0.82, 0.88)), verts=12)
    for i in range(5):
        a = i * 1.3
        k.cyl("Bottle", 0.035, 0.22, (hw + 0.55 + math.cos(a) * 0.14, -0.45 + math.sin(a) * 0.14, 0.33), k.mat("Ramune", (0.56, 0.80, 0.76)), verts=6, rot=(0.25 * math.cos(a), 0.25 * math.sin(a), 0))
    k.box("CoolerBox", (0.55, 0.38, 0.38), (hw + 0.5, 0.35, 0.19), k.mat("CoolerBlue", (0.40, 0.58, 0.78)), bevel=0.03, segments=1)
    k.box("CoolerLid", (0.58, 0.4, 0.05), (hw + 0.5, 0.35, 0.4), k.mat("CoolerLid", (0.96, 0.95, 0.90)), bevel=0.015, segments=1)
    for x in (-0.6, 0.6):
        k.box("BenchLeg", (0.08, 0.34, 0.4), (x, -hd - 0.95, 0.2), kt.light, bevel=0.01, segments=1)
    k.box("BenchSeat", (1.6, 0.4, 0.05), (0, -hd - 0.95, 0.42), kt.pale[2], bevel=0.015, segments=1)
    # the flag: a pole at the front corner, a white cloth with blue bands, blank
    fx, fy = hw + 0.12, -hd - 0.12
    k.cyl("FlagPole", 0.025, 2.4, (fx, fy, 1.05), kt.bamboo, verts=6)
    k.box("FlagArm", (0.6, 0.025, 0.025), (fx - 0.3, fy, 2.2), kt.bamboo, bevel=0)
    k.box("Flag", (0.56, 0.02, 0.72), (fx - 0.3, fy, 1.82), k.mat("FlagWhite", (0.98, 0.97, 0.94)), bevel=0)
    for z in (1.52, 2.1):
        k.box("FlagBand", (0.56, 0.026, 0.12), (fx - 0.3, fy, z), k.mat("FlagBlue", SKY_BLUE), bevel=0)
    k.box("FlagWave", (0.56, 0.026, 0.06), (fx - 0.3, fy, 1.65), k.mat("FlagBlueDark", (0.26, 0.42, 0.72)), bevel=0)
    return "store_beach_stall_lv2"


def beach_parasol_a():
    """A big paper beach parasol (bangasa) leaning on its pole in the sand, indigo with a white ring, ribs beneath,
    a straw mat (goza) under it with indigo cloth edges, a pair of sandals."""
    k.reset()
    kt = Kit(232)
    tilt = (0.16, -0.1, 0)
    from mathutils import Euler
    rot = Euler(tilt).to_matrix()
    base = Vector((0.2, 0.3, -0.25))
    up = rot @ Vector((0, 0, 1))
    k.cyl("ParasolPole", 0.03, 2.55, tuple(base + up * 1.27), kt.bamboo, verts=8, rot=tilt)
    canopy = base + up * 2.3
    k.cyl("Canopy", 1.35, 0.42, tuple(canopy), k.mat("ParasolIndigo", INDIGO), verts=16, r2=0.06, rot=tilt)
    k.cyl("CanopyRing", 0.78, 0.2, tuple(canopy + up * 0.07), k.mat("ParasolWhite", (0.97, 0.94, 0.86)), verts=16, r2=0.5, rot=tilt)
    k.cyl("CanopyUnder", 1.3, 0.38, tuple(canopy - up * 0.03), k.mat("ParasolInside", (0.94, 0.86, 0.68)), verts=16, r2=0.05, rot=tilt)
    for i in range(8):
        a = i * math.pi / 4
        tip = canopy + rot @ Vector((math.cos(a) * 1.25, math.sin(a) * 1.25, -0.2))
        beam("Rib", canopy + up * 0.12, tip, 0.025, 0.025, kt.bamboo)
        beam("Stretcher", base + up * 1.85, canopy + rot @ Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, -0.1)), 0.018, 0.018, kt.bamboo)
    k.cyl("Runner", 0.06, 0.1, tuple(base + up * 1.85), kt.dark, verts=8, rot=tilt)
    # the mat: straw slats, cloth edges
    n = 12
    for i in range(n):
        y = -0.65 + 1.3 * (i + 0.5) / n
        k.box("MatStraw", (1.9, 1.3 / n - 0.008, 0.02), (0, y, 0.01), kt.rnd.choice(kt.straw), bevel=0)
    for sx in (-1, 1):
        k.box("MatEdge", (0.08, 1.32, 0.03), (sx * 0.97, 0, 0.015), k.mat("ParasolIndigo", INDIGO), bevel=0)
    for dx in (-0.08, 0.08):
        k.box("Geta", (0.1, 0.22, 0.03), (0.75 + dx, -0.95, 0.04), kt.light, bevel=0.01, segments=1)
        k.box("GetaStrap", (0.08, 0.02, 0.03), (0.75 + dx, -0.98, 0.07), kt.felt, bevel=0)
    return "beach_parasol_a"


def beach_driftwood_a():
    """A few pieces of pale, sea-bleached driftwood and some shells on the sand."""
    k.reset()
    kt = Kit(233)
    drift = k.mat("Driftwood", DRIFT, grain=True)
    drift2 = k.mat("Driftwood2", (0.80, 0.76, 0.68), grain=True)
    # a bent, weathered log: a few kinked segments, thinner toward the tip, roots splayed at its foot
    path = [(-1.05, -0.12, 0.15), (-0.55, -0.02, 0.14), (-0.05, 0.02, 0.12), (0.45, 0.16, 0.1), (0.95, 0.2, 0.08), (1.25, 0.34, 0.06)]
    radii = (0.16, 0.14, 0.12, 0.1, 0.075, 0.05)
    for i in range(len(path) - 1):
        limb("DriftLog", path[i], path[i + 1], radii[i], radii[i + 1], drift if i % 2 else drift2)
        k.cyl("DriftJoint", radii[i + 1] * 1.02, 0.05, path[i + 1], drift, verts=10, rot=(0, math.pi / 2, 0.15 * i))
    k.blob("DriftKnot", (0.34, 0.3, 0.3), (-1.08, -0.12, 0.15), drift2, subdiv=1)
    for a in (2.5, 3.7):
        limb("DriftRoot", (-1.12, -0.12, 0.14), (-1.12 + math.cos(a) * 0.3, -0.12 + math.sin(a) * 0.3, 0.06), 0.08, 0.045, drift2)
    limb("DriftBranch", (0.4, 0.15, 0.12), (0.7, -0.15, 0.08), 0.06, 0.045, drift)
    limb("DriftBranch", (0.7, -0.15, 0.08), (0.95, -0.5, 0.05), 0.045, 0.025, drift)
    limb("DriftTwig", (-0.5, -0.02, 0.18), (-0.62, 0.3, 0.12), 0.045, 0.03, drift2)
    limb("DriftTwig", (-0.62, 0.3, 0.12), (-0.8, 0.55, 0.05), 0.03, 0.018, drift2)
    limb("DriftStick", (-0.45, -0.7, 0.035), (0.05, -0.78, 0.04), 0.045, 0.035, drift2)
    limb("DriftStick", (0.05, -0.78, 0.04), (0.45, -0.95, 0.03), 0.035, 0.022, drift2)
    limb("DriftStick", (0.9, 0.7, 0.035), (1.4, 0.45, 0.03), 0.04, 0.025, drift)
    shells = [k.mat("ShellPink", (0.96, 0.80, 0.76)), k.mat("ShellCream", (0.98, 0.92, 0.82)), k.mat("ShellPeach", (0.96, 0.74, 0.58))]
    for i, (x, y) in enumerate(((0.2, -0.45), (-0.2, 0.55), (1.25, -0.2), (-1.3, 0.5), (0.6, 0.65))):
        if i % 2 == 0:
            k.blob("Scallop", (0.13, 0.12, 0.04), (x, y, 0.02), shells[i % 3], rot=(0, 0, i), subdiv=1)
            for r in range(3):
                k.box("ScallopRib", (0.11, 0.012, 0.012), (x, y + (r - 1) * 0.03, 0.036), shells[(i + 1) % 3], bevel=0, rot=(0, 0, i + 1.57))
        else:
            k.cyl("Conch", 0.05, 0.14, (x, y, 0.04), shells[i % 3], verts=8, r2=0.005, rot=(math.pi / 2, 0, i))
    k.blob("Pebble", (0.16, 0.12, 0.08), (-0.1, -0.35, 0.03), k.mat("Pebble", (0.62, 0.60, 0.56)), subdiv=1)
    return "beach_driftwood_a"


# spiritual landmarks for the mountain skyline (land) ---------------------------------------------------------------

def hero_pagoda_a():
    """A three-storey pagoda (sanjū-no-tō) about 14 m tall for the mountain skyline: a stone platform, dark wooden
    storeys getting smaller toward the top, deep teal tiled roofs whose corners sweep up, bracket bands under each
    eave, little balconies, a tall bronze finial spire with nine rings and a jewel."""
    k.reset()
    kt = Kit(241)
    k.stone_band("Platform", (5.6, 5.6, 0.6), (0, 0, 0), kt.stones, kt.rnd, course=0.3, block=1.2)
    for sx in (-1, 1):
        stone_lantern(kt, (sx * 1.5, -3.7, 0.0), s=1.0)
    for i in range(3):
        k.box("Step", (1.6, 0.36, 0.2), (0, -2.8 - 0.18 - 0.36 * (2 - i) + 0.0, 0.1 + 0.2 * i), k.mat("StoneStep", STONE), bevel=0.02, segments=1)
    storeys = [(1.75, 2.0, 3.0), (1.5, 1.7, 2.65), (1.28, 1.55, 2.35)]  # (body half, wall height, eave half)
    z = 0.6
    bronze = k.mat("Bronze", BRONZE)
    plaster = kt.plaster
    for si, (b, wh, eh) in enumerate(storeys):
        k.box("Body", (b * 2, b * 2, wh), (0, 0, z + wh / 2), kt.dark, bevel=0.02, segments=1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                k.box("CornerPost", (0.18, 0.18, wh + 0.02), (sx * b, sy * b, z + wh / 2), kt.charred, bevel=0.02, segments=1)
        for side in range(4):  # on each face: two posts, a central plank door, white plaster at the top
            ang = side * math.pi / 2
            c, s = math.cos(ang), math.sin(ang)

            def at(u, v=0.0):  # u along the face, v out of it (front face at -Y when side=0)
                return (u * c - (-b - v) * s, u * s + (-b - v) * c)
            for u in (-b / 3, b / 3):
                x, y = at(u, 0.02)
                k.box("FacePost", (0.14, 0.14, wh), (x, y, z + wh / 2), kt.charred, bevel=0, rot=(0, 0, ang))
            x, y = at(0, 0.02)
            k.box("Door", (b * 2 / 3 - 0.18, 0.05, wh * 0.68), (x, y, z + wh * 0.36), kt.shoji if si == 0 and side == 0 else kt.wood, bevel=0.01, rot=(0, 0, ang), segments=1)
            x, y = at(0, 0.05)
            k.box("DoorBand", (b * 2 / 3 - 0.18, 0.03, 0.05), (x, y, z + wh * 0.36), kt.charred, bevel=0, rot=(0, 0, ang))
            x, y = at(0, 0.015)
            k.box("Plaster", (b * 2 - 0.1, 0.03, wh * 0.16), (x, y, z + wh * 0.86), plaster, bevel=0, rot=(0, 0, ang))
        k.box("Lintel", (b * 2 + 0.1, b * 2 + 0.1, 0.14), (0, 0, z + wh - 0.07), kt.charred, bevel=0.02, segments=1)
        k.box("Bracket", (b * 2 + 0.5, b * 2 + 0.5, 0.22), (0, 0, z + wh + 0.11), kt.charred, bevel=0.02, segments=1)
        k.box("Bracket", (b * 2 + 0.95, b * 2 + 0.95, 0.2), (0, 0, z + wh + 0.31), kt.dark, bevel=0.02, segments=1)
        k.box("BracketWhite", (b * 2 + 0.52, b * 2 + 0.52, 0.06), (0, 0, z + wh + 0.0), plaster, bevel=0, segments=1)
        ze = z + wh + 0.42
        nxt = storeys[si + 1][0] if si < 2 else 0.4
        rise = 0.9 if si < 2 else 1.1
        hip_roof(f"Roof{si}", nxt + 0.1, eh, ze, ze + rise, kt.tile, upturn=0.5, flare=0.35, sag=0.16, thick=0.2, n=8, ribs=9)
        for sx in (-1, 1):  # a lantern hung under each eave corner, lit at night
            for sy in (-1, 1):
                c = (eh + 0.2) * 0.86
                lamp(kt, "EaveLamp", (sx * c, sy * c, ze + 0.05), s=1.3, paper=kt.paper, cord=0.25, frame=bronze)
        z = ze + rise - 0.15
        if si < 2:  # a small balcony round the next storey
            nb = storeys[si + 1][0]
            k.box("Balcony", (nb * 2 + 0.7, nb * 2 + 0.7, 0.1), (0, 0, z + 0.05), kt.charred, bevel=0.015, segments=1)
            for side in range(4):
                ang = side * math.pi / 2
                c, s = math.cos(ang), math.sin(ang)
                r = nb + 0.32
                k.box("BalconyRail", (r * 2, 0.07, 0.07), (r * s, -r * c, z + 0.45), kt.light, bevel=0.01, rot=(0, 0, ang), segments=1)
                for u in (-r, -r / 2, 0, r / 2):
                    k.box("BalconyPost", (0.06, 0.06, 0.38), (u * c + r * s, u * s - r * c, z + 0.27), kt.charred, bevel=0, rot=(0, 0, ang))
            z += 0.1
    # the spire
    k.cyl("RoofCap", 0.62, 0.45, (0, 0, z + 0.2), kt.tile, verts=4, r2=0.2, rot=(0, 0, math.pi / 4))
    k.box("Roban", (0.5, 0.5, 0.25), (0, 0, z + 0.5), bronze, bevel=0.02, segments=1)
    k.lathe("Fukubachi", [(0, 0), (0.3, 0), (0.3, 0.1), (0.18, 0.22), (0, 0.22)], (0, 0, z + 0.62), bronze, verts=12)
    k.cyl("SpireShaft", 0.06, 3.6, (0, 0, z + 0.84 + 1.8), bronze, verts=8)
    for i in range(9):
        r = 0.34 - i * 0.017
        k.cyl("SpireRing", r, 0.07, (0, 0, z + 1.05 + i * 0.3), bronze, verts=10)
    k.lathe("Suien", [(0, 0), (0.18, 0.05), (0.22, 0.22), (0.12, 0.42), (0, 0.5)], (0, 0, z + 3.9), bronze, verts=8)
    k.lathe("Hoju", [(0, 0), (0.12, 0.02), (0.14, 0.14), (0.07, 0.28), (0, 0.36)], (0, 0, z + 4.42), k.mat("Gold", GOLD), verts=10)
    return "hero_pagoda_a"


def temple_hall_a():
    """D147, after the owner's temple reference (mood only): a temple hall on its own flowery lawn. A battered stone
    base with a big wooden double door, a white plaster storey with red window frames, red vents and red rafter ends
    under the eave, curved red-tiled hipped roofs with upswept corners (a gable on top), paper lanterns hung from the
    eave corners; a red gate with its own little tiled roof and lanterns in front, low red fences round the lawn, four
    stone lanterns, two benches, flowers in the grass (its cherry and maple trees are separate pieces). Chunky and round (D124)."""
    k.reset()
    kt = Kit(247)
    red = k.mat("TempleRed", (0.80, 0.18, 0.14))
    red_tile = k.mat("TileRed", (0.62, 0.15, 0.13))
    stone = kt.stones
    white = k.mat("TemplePlaster", (0.95, 0.93, 0.88))
    W, D = 14.0, 13.0
    with softened(frame_only=True):
        # (no lawn slab: the compound stands on the land's own grass, its flowers in it)
        # the stone base, battered (wider at its foot), a big door
        hx, hy, hz = 2.7, 2.4, 1.7
        for i in range(4):
            f = 1.0 - 0.035 * i
            k.box("StoneBase", (hx * 2 * f + 0.3, hy * 2 * f + 0.3, hz / 4 + 0.02), (0, 0.0, hz / 8 + i * hz / 4), stone[i % len(stone)], bevel=0.08, segments=2)
        for i in range(26):  # (stones standing out of its faces)
            side = kt.rnd.choice((-1, 1))
            if kt.rnd.random() < 0.5:
                x, y = kt.rnd.uniform(-hx, hx), side * (hy + 0.12)
            else:
                x, y = side * (hx + 0.12), kt.rnd.uniform(-hy, hy)
            k.blob("WallStone", (kt.rnd.uniform(0.35, 0.6), 0.18, kt.rnd.uniform(0.22, 0.36)), (x, y, kt.rnd.uniform(0.2, hz - 0.2)),
                   kt.rnd.choice(stone), rot=(0, 0, 0 if abs(y) > hy else math.pi / 2), subdiv=1)
        k.box("Door", (1.5, 0.12, 1.45), (0, -hy - 0.2, 0.75), kt.wood, bevel=0.04)
        for x in (-0.38, 0.38):
            k.box("DoorBand", (0.06, 0.14, 1.4), (x, -hy - 0.24, 0.75), kt.charred, bevel=0.02)
        k.box("DoorBand", (1.5, 0.14, 0.07), (0, -hy - 0.24, 0.9), kt.charred, bevel=0.02)
        # the white storey
        bx, by, bz = 2.4, 2.1, 3.4
        z0 = hz
        k.box("Storey", (bx * 2, by * 2, bz), (0, 0.0, z0 + bz / 2), white, bevel=0.05)
        for x in (-1.5, -0.5, 0.5, 1.5):  # red-framed barred windows on its front
            fx = x * 1.05
            k.box("WinFrame", (0.62, 0.1, 0.95), (fx, -by - 0.03, z0 + 1.55), red, bevel=0.06, segments=2)
            k.box("WinDark", (0.44, 0.1, 0.75), (fx, -by - 0.06, z0 + 1.52), kt.charred, bevel=0.02)
            for b in (-0.12, 0.0, 0.12):
                k.box("WinBar", (0.04, 0.12, 0.72), (fx + b, -by - 0.07, z0 + 1.52), red, bevel=0.01)
        for x in (-1.7, 1.7):
            k.box("Vent", (0.34, 0.08, 0.3), (x, -by - 0.03, z0 + 2.75), red, bevel=0.04)
        for i in range(13):  # red rafter ends under the eave, front and back
            x = -bx + 0.2 + i * (bx * 2 - 0.4) / 12
            for y in (-by - 0.2, by + 0.2):
                k.box("RafterEnd", (0.14, 0.42, 0.16), (x, y, z0 + bz - 0.12), red, bevel=0.04)
        for i in range(11):
            y = -by + 0.2 + i * (by * 2 - 0.4) / 10
            for x in (-bx - 0.2, bx + 0.2):
                k.box("RafterEnd", (0.42, 0.14, 0.16), (x, y, z0 + bz - 0.12), red, bevel=0.04)
    ze = z0 + bz + 0.05
    hip_roof("TempleRoof", 1.5, 3.3, ze, ze + 1.1, red_tile, upturn=0.55, flare=0.4, sag=0.16, thick=0.22, n=8, ribs=12)
    with softened(frame_only=True):
        k.box("RoofTop", (3.1, 3.1, 0.3), (0, 0.0, ze + 1.15), red_tile, bevel=0.08)
    k.gable_roof("TopGable", 2.8, 3.2, 1.2, (0, 0.0, ze + 1.25), red_tile, overhang=0.3, rnd=kt.rnd)
    for x in (-1.4, 1.4):
        k.prism("GableFace", [(-1.6, 0.0), (1.6, 0.0), (0.0, 1.15)], 0.08, (x, 0.0, ze + 1.25), k.mat("GableStone", (0.62, 0.60, 0.58)), bevel=0.02)
    for x in (-1.1, 1.1):  # little ornaments at the ridge ends
        k.cyl("RidgeFinial", 0.06, 0.35, (x * 1.25, 0.0, ze + 2.55), red, verts=8)
    for sx in (-1, 1):  # paper lanterns hung from the eave corners
        for sy in (-1, 1):
            lamp(kt, "EaveLamp", (sx * 3.0, sy * 3.0, ze - 0.05), s=1.8, paper=kt.paper_white, cord=0.5, frame=red)
    # the red gate with its own little roof, in front
    gy = -D / 2 + 1.0  # (in the fence's gap, well before the hall, like the reference)
    with softened(frame_only=True):
        for x in (-1.7, 1.7):
            k.cyl("GatePost", 0.2, 3.3, (x, gy, 1.65), red, verts=16)
            k.cyl("GatePostFoot", 0.26, 0.2, (x, gy, 0.1), k.mat("StoneFoot", STONE_DARK), verts=16)
        k.box("GateBeam", (4.2, 0.3, 0.3), (0, gy, 3.1), red, bevel=0.08)
        k.box("GateTie", (3.8, 0.2, 0.2), (0, gy, 2.55), red, bevel=0.06)
    k.gable_roof("GateRoof", 4.9, 1.6, 0.5, (0, gy, 3.25), red_tile, overhang=0.25, rnd=kt.rnd)
    for x in (-1.3, 1.3):
        lamp(kt, "GateLamp", (x, gy - 0.1, 2.5), s=1.4, paper=kt.paper_white, cord=0.5, frame=red)
    # low red fences round the lawn's front and sides, a gap at the gate
    with softened(frame_only=True):
        def fence_run(x0, y0, x1, y1):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 1.3))
            for i in range(n + 1):
                t = i / n
                k.cyl("FencePost", 0.08, 0.75, (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0.38), red, verts=10)
            ang = math.atan2(y1 - y0, x1 - x0)
            for z in (0.35, 0.6):
                k.box("FenceRail", (math.hypot(x1 - x0, y1 - y0), 0.08, 0.08), ((x0 + x1) / 2, (y0 + y1) / 2, z), red, bevel=0.03, rot=(0, 0, ang))
        fx, fy = W / 2 - 1.0, D / 2 - 1.0
        fence_run(-fx, -fy, -2.4, -fy)
        fence_run(2.4, -fy, fx, -fy)
        fence_run(-fx, -fy, -fx, fy - 1.5)
        fence_run(fx, -fy, fx, fy - 1.5)
    for (x, y) in ((-3.0, gy + 0.9), (3.0, gy + 0.9), (-fx + 0.6, 2.6), (fx - 0.6, 2.6)):
        stone_lantern(kt, (x, y, 0.0), s=1.4)
    for x in (-2.6, 2.6):  # benches before the hall
        with softened(frame_only=True):
            k.box("BenchSeat", (1.4, 0.42, 0.1), (x, -1.6, 0.48), kt.light, bevel=0.04)
            for dx in (-0.55, 0.55):
                k.box("BenchLeg", (0.1, 0.38, 0.44), (x + dx, -1.6, 0.22), kt.charred, bevel=0.03)
            k.box("BenchBack", (1.4, 0.08, 0.36), (x, -1.4, 0.78), kt.light, bevel=0.03)
    # (its trees are the market's own tree pieces placed round it: MarketWorld.STARTING, D147)
    flowers = [k.mat("FlowerPink", (0.92, 0.36, 0.72)), k.mat("FlowerWhite", (0.98, 0.96, 0.92))]
    for i in range(70):
        x, y = kt.rnd.uniform(-W / 2 + 0.8, W / 2 - 0.8), kt.rnd.uniform(-D / 2 + 0.8, D / 2 - 0.8)
        if abs(x) < 3.2 and -2.2 < y < 3.4:
            continue
        k.blob("Flower", (0.12, 0.12, 0.06), (x, y, 0.08), flowers[i % 2], subdiv=1)
    return "temple_hall_a"


def shrine_torii_path_a():
    """A short tunnel path of five small vermilion torii (senbon-torii, ~6 m along Y), stone slabs underneath, a pair of
    stone lanterns at the entrance (front, -Y)."""
    k.reset()
    kt = Kit(242)
    for i, y in enumerate((-2.5, -1.25, 0.0, 1.25, 2.5)):
        torii(kt, f"T{i}", (0, y, 0.0), 2.35 - 0.04 * i, 1.55, 0.085, plaque=(i == 0), collar=0.2)
        if i:
            lamp(kt, "ToriiLamp", (0, y, (2.35 - 0.04 * i) * 0.73 - 0.48), s=0.9, cord=0.17)
    for i in range(9):
        y = -3.0 + 6.0 * (i + 0.5) / 9
        k.box("PathSlab", (0.9 + kt.rnd.uniform(-0.08, 0.08), 0.6, 0.08), (kt.rnd.uniform(-0.05, 0.05), y, 0.03), kt.rnd.choice(kt.stones), bevel=0.02, rot=(0, 0, kt.rnd.uniform(-0.05, 0.05)), segments=1)
    for sx in (-1, 1):
        stone_lantern(kt, (sx * 1.35, -3.3, 0.0), s=0.85)
    for i in range(6):
        y = -2.6 + i * 1.05
        k.crossed_card("Tuft", "grass_tuft", (0.35, 0.3), ((-1 if i % 2 else 1) * 1.05, y, 0.0), yaw=i, normal_up=0.6)
    return "shrine_torii_path_a"


def temple_bell_tower_a():
    """A small temple bell tower (shōrō) about 4 m tall: a stone base, four dark posts leaning in a little, tie beams, a
    teal hipped roof with upturned corners, a big bronze bell with raised bands, a striking log hung on ropes."""
    k.reset()
    kt = Kit(243)
    k.stone_band("Base", (3.0, 3.0, 0.45), (0, 0, 0), kt.stones, kt.rnd, course=0.22, block=0.55)
    z0, z1 = 0.45, 3.2
    p = 1.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("Pillar", (0.2, 0.2, z1 - z0 + 0.05), (sx * p, sy * p, (z0 + z1) / 2), kt.dark, bevel=0.025, rot=(sy * 0.025, -sx * 0.025, 0), segments=1)
            k.box("PillarFoot", (0.34, 0.34, 0.1), (sx * (p + 0.03), sy * (p + 0.03), z0 + 0.05), k.mat("StoneStep", STONE), bevel=0.02, segments=1)
    for z in (z1 - 0.1, 1.05):
        for sy in (-1, 1):
            k.box("Tie", (2 * p + 0.5, 0.16, 0.16), (0, sy * (p - 0.03), z), kt.charred, bevel=0.02, segments=1)
            k.box("Tie", (0.16, 2 * p + 0.5, 0.16), (sy * (p - 0.03), 0, z), kt.charred, bevel=0.02, segments=1)
    k.box("BellBeam", (0.2, 2 * p + 0.1, 0.22), (0, 0, z1 - 0.1), kt.charred, bevel=0.02, segments=1)
    for sx in (-1, 1):
        lamp(kt, "TowerLamp", (sx * (p + 0.18), -(p - 0.03), z1 - 0.65), s=1.1, paper=kt.paper_white, cord=0.3)
    k.box("Bracket", (2 * p + 0.6, 2 * p + 0.6, 0.18), (0, 0, z1 + 0.09), kt.dark, bevel=0.02, segments=1)
    k.box("BracketWhite", (2 * p + 0.42, 2 * p + 0.42, 0.06), (0, 0, z1 - 0.02), kt.plaster, bevel=0, segments=1)
    hip_roof("Roof", 0.3, 1.55, z1 + 0.2, z1 + 0.85, kt.tile, upturn=0.28, flare=0.2, sag=0.1, thick=0.16, n=8, ribs=10)
    k.cyl("RoofCap", 0.42, 0.25, (0, 0, z1 + 0.93), kt.tile, verts=4, r2=0.08, rot=(0, 0, math.pi / 4))
    k.lathe("Jewel", [(0, 0), (0.09, 0), (0.11, 0.08), (0.06, 0.17), (0, 0.22)], (0, 0, z1 + 1.03), k.mat("Bronze", BRONZE), verts=10)
    # the bell (bonshō)
    bronze = k.mat("Bronze", BRONZE)
    bz = 1.62
    k.lathe("Bell", [(r * 1.12, z * 1.12) for r, z in ((0, 0), (0.42, 0), (0.44, 0.05), (0.41, 0.12), (0.39, 0.5), (0.37, 0.88), (0.3, 1.0), (0.16, 1.06), (0, 1.07))], (0, 0, bz), bronze, verts=16)
    for zz in (0.12, 0.42, 0.78):
        k.cyl("BellBand", 1.12 * (0.4 - zz * 0.03), 0.04, (0, 0, bz + zz * 1.12), k.mat("BronzeDark", (0.34, 0.42, 0.36)), verts=16)
    for sy in (-1, 1):
        k.cyl("BellBand", 0.03, 0.74, (0, sy * 0.43, bz + 0.67), k.mat("BronzeDark", (0.34, 0.42, 0.36)), verts=6)
    k.cyl("StrikeSeat", 0.07, 0.03, (-0.44, 0, bz + 0.33), k.mat("BronzeDark", (0.34, 0.42, 0.36)), verts=10, rot=(0, math.pi / 2, 0))
    torus("Ryuzu", 0.1, 0.035, (0, 0, bz + 1.27), bronze, rot=(math.pi / 2, 0, 0), seg=10)
    k.cyl("Hanger", 0.03, z1 - 0.2 - bz - 1.27, (0, 0, (z1 - 0.2 + bz + 1.27) / 2), kt.iron, verts=6)
    # the striking log on two ropes
    k.cyl("Shumoku", 0.1, 1.2, (-1.1, 0, bz + 0.33), kt.light, verts=10, rot=(0, math.pi / 2, 0))
    for x in (-1.45, -0.75):
        rope("LogRope", (x, 0, bz + 0.38), (x, 0.0, z1 - 0.12), r=0.014, mat=k.mat("Rope", ROPE))
    k.box("RopeBar", (1.0, 0.08, 0.08), (-1.1, 0, z1 - 0.1), kt.charred, bevel=0.01, segments=1)
    return "temple_bell_tower_a"


C4_OBJECTS = (hero_arched_bridge, hero_tea_house_stilts, hero_islet_shrine, hero_water_torii, pier_straight_a, pier_end_platform,
              boardwalk_a, port_quay_a, port_bollard_a, store_warehouse_tonya, port_lighthouse_a, boat_ferry_a, boat_merchant_a,
              boat_yakatabune_a, boat_fishing_a, ship_sengoku_a, store_beach_stall_lv2, beach_parasol_a, beach_driftwood_a,
              hero_pagoda_a, shrine_torii_path_a, temple_bell_tower_a, temple_hall_a)


def farm_fish_pond():
    """D127 (the owner: "the farm needs a fish pond, like Hibi Town's"): a round pond ringed with soft stones, koi near
    the surface, lily pads with a flower, a little wooden deck at the front with a fish basket and a pail of feed,
    reeds and greenery behind."""
    k.reset()
    kt = Kit(85)
    rx, ry = 2.3, 1.8
    with softened():
        k.cyl("PondBed", 1.0, 0.1, (0, 0.15, -0.02), k.mat("PondBed", (0.28, 0.34, 0.30)), verts=24)
        bpy_scale("PondBed", rx * 1.02, ry * 1.02)
        k.cyl("PondWater", 1.0, 0.06, (0, 0.15, 0.1), k.mat("PondWater", (0.40, 0.60, 0.60)), verts=28)
        bpy_scale("PondWater", rx, ry)
        n = 22
        for i in range(n):  # (the stone rim)
            a = i * 2 * math.pi / n
            s = kt.rnd.uniform(0.85, 1.2)
            k.blob("RimStone", (0.5 * s, 0.38 * s, 0.26 * s), (math.cos(a) * (rx + 0.12), 0.15 + math.sin(a) * (ry + 0.12), 0.1),
                   kt.rnd.choice(kt.stones), rot=(0, 0, a + kt.rnd.uniform(-0.3, 0.3)), subdiv=2)
        koi = [((0.95, 0.46, 0.20), (0.98, 0.96, 0.92)), ((0.98, 0.96, 0.92), (0.90, 0.32, 0.20)), ((0.96, 0.62, 0.22), (0.96, 0.62, 0.22))]
        for i, (body, patch) in enumerate(koi):  # (koi at the surface)
            a = i * 2.1 + 0.4
            x, y = math.cos(a) * 1.1, 0.15 + math.sin(a) * 0.8
            k.blob("Koi", (0.62, 0.22, 0.1), (x, y, 0.15), k.mat(f"Koi{i}", body), rot=(0, 0, a + 1.6), subdiv=2)
            k.blob("KoiPatch", (0.24, 0.17, 0.06), (x + math.cos(a + 1.6) * 0.08, y + math.sin(a + 1.6) * 0.08, 0.18), k.mat(f"KoiPatch{i}", patch),
                   rot=(0, 0, a + 1.6), subdiv=1)
            k.blob("KoiTail", (0.2, 0.18, 0.04), (x - math.cos(a + 1.6) * 0.36, y - math.sin(a + 1.6) * 0.36, 0.15), k.mat(f"Koi{i}", body),
                   rot=(0, 0, a + 1.6), subdiv=1)
        pad = k.mat("LilyPad", (0.36, 0.56, 0.30))
        for i, (x, y, r) in enumerate(((-1.2, 0.9, 0.3), (-0.8, 1.2, 0.22), (1.3, 0.8, 0.26), (-1.5, 0.2, 0.2))):
            k.cyl("LilyPad", r, 0.03, (x, y, 0.15), pad, verts=12)
            if i % 2 == 0:
                k.blob("LilyFlower", (0.14, 0.14, 0.1), (x + 0.05, y, 0.2), k.mat("Lotus", (0.98, 0.74, 0.82)), subdiv=2)
        # the little deck at the front, on posts into the water
        for i in range(5):
            k.box("DeckPlank", (0.24, 1.2, 0.08), (0.7 + i * 0.26, -ry + 0.25, 0.3), kt.rnd.choice(kt.planks), bevel=0.02, segments=2)
        for x in (0.62, 1.78):
            for y in (-ry - 0.25, -ry + 0.75):
                post(kt, x, y, -0.05, 0.28, size=0.12)
        k.lathe("FishBasket", [(0, 0), (0.18, 0), (0.24, 0.16), (0.2, 0.3), (0.12, 0.34), (0, 0.34)], (1.0, -ry + 0.05, 0.34), kt.basket, verts=12)
        k.lathe("FeedPail", [(0, 0), (0.15, 0), (0.18, 0.24), (0, 0.24)], (1.55, -ry + 0.35, 0.34), kt.wood, verts=12)
        k.blob("Feed", (0.28, 0.28, 0.05), (1.55, -ry + 0.35, 0.58), k.mat("Soybeans", (0.92, 0.82, 0.52)), subdiv=1)
    for i in range(7):  # (reeds and grasses behind the pond)
        a = math.pi * (0.15 + 0.7 * i / 6)
        k.crossed_card(f"Reed{i}", "pampas_a" if i % 3 == 0 else "grass_tuft", (0.7, 0.9) if i % 3 == 0 else (0.55, 0.55),
                       (math.cos(a) * (rx + 0.55), 0.15 + math.sin(a) * (ry + 0.55), 0.0), yaw=i, normal_up=0.5)
    greenery(kt, "fish_pond", 2)
    return "farm_fish_pond"


def farm_order_board():
    """D131 (Hibi Town's order board, by the farm's path): a kōsatsu notice board, two chunky posts, a little tiled
    roof, paper orders pinned to its boards with red seals, a lantern at its side, flowers at its feet."""
    k.reset()
    kt = Kit(86)
    with softened():
        for x in (-0.85, 0.85):
            post(kt, x, 0, 0.0, 2.0, size=0.16, mat=kt.charred)
        k.box("Board", (1.7, 0.1, 1.0), (0, 0, 1.25), kt.light, bevel=0.03)
        k.box("BoardFrame", (1.82, 0.14, 0.12), (0, 0, 1.78), kt.dark, bevel=0.03)
        k.box("BoardFrame", (1.82, 0.14, 0.12), (0, 0, 0.72), kt.dark, bevel=0.03)
        paper = k.mat("OrderPaper", (0.98, 0.95, 0.88))
        seal = k.mat("OrderSeal", (0.86, 0.26, 0.20))
        for i, (x, z, rz) in enumerate(((-0.55, 1.42, 0.05), (0.0, 1.3, -0.04), (0.55, 1.45, 0.03), (-0.3, 0.98, -0.06), (0.35, 0.98, 0.05))):
            k.box("Order", (0.36, 0.03, 0.42), (x, -0.07, z), paper, bevel=0.01, rot=(0, rz, 0))
            k.cyl("Seal", 0.05, 0.02, (x + 0.08, -0.09, z - 0.12), seal, verts=10, rot=(math.pi / 2, 0, 0))
        k.board_roof("Roof", 2.1, 0.7, 0.3, (0, 0, 2.0), kt.dark, kt.planks, kt.rnd, overhang=0.15, thickness=0.08)
        k.box("Step", (1.2, 0.5, 0.12), (0, -0.45, 0.06), k.mat("StoneStep", STONE), bevel=0.05)
    lantern(kt, "Lantern", (1.05, -0.15, 1.6), scale=0.7, cord=0.15)
    greenery(kt, "order_board", 1, 2.2, 1.2)
    return "farm_order_board"


def cat(kt, loc, yaw=0.0, s=1.0, coat="ginger"):
    """D156, a friendly little detail: a cat dozing in a loaf, its head on its paws, ears up, tail curled round,
    eyes closed."""
    x, y, z = loc
    fur = {"ginger": (0.92, 0.60, 0.30), "white": (0.97, 0.95, 0.92), "grey": (0.62, 0.62, 0.64), "black": (0.24, 0.22, 0.24)}[coat]
    m_fur = k.mat("CatFur" + coat, fur)
    c, sn = math.cos(yaw), math.sin(yaw)

    def at(dx, dy, dz):
        return (x + dx * c - dy * sn, y + dx * sn + dy * c, z + dz)
    k.blob("CatBody", (0.42 * s, 0.26 * s, 0.2 * s), at(0, 0, 0.1 * s), m_fur, rot=(0, 0, yaw), subdiv=2)
    k.blob("CatHead", (0.22 * s, 0.22 * s, 0.19 * s), at(-0.22 * s, 0, 0.17 * s), m_fur, rot=(0, 0, yaw), subdiv=2)
    for e in (-1, 1):
        k.cyl("CatEar", 0.045 * s, 0.08 * s, at(-0.24 * s, e * 0.07 * s, 0.28 * s), m_fur, verts=4, r2=0.0, rot=(0, 0, yaw))
        k.box("CatEye", (0.012 * s, 0.04 * s, 0.008 * s), at(-0.33 * s, e * 0.045 * s, 0.19 * s), k.mat("CatInk", (0.18, 0.12, 0.12)), bevel=0, rot=(0, 0, yaw))
    k.blob("CatTail", (0.36 * s, 0.07 * s, 0.07 * s), at(0.05 * s, -0.14 * s, 0.05 * s), m_fur, rot=(0, 0, yaw - 0.5), subdiv=1)


def flower_box(kt, loc, width=0.8, yaw=0.0):
    """D156: a little wooden window box of flowers and leaves."""
    x, y, z = loc
    k.box("FlowerBox", (width, 0.2, 0.16), (x, y, z), kt.light, bevel=0.03, rot=(0, 0, yaw))
    colours = [k.mat("BoxFlowerPink", (0.96, 0.56, 0.68)), k.mat("BoxFlowerWhite", (0.98, 0.96, 0.92)), k.mat("BoxFlowerYellow", (0.98, 0.84, 0.40))]
    leaf = k.mat("BoxLeaf", (0.42, 0.64, 0.32))
    n = max(3, int(width / 0.14))
    for i in range(n):
        dx = -width / 2 + 0.07 + i * (width - 0.14) / (n - 1)
        px, py = x + dx * math.cos(yaw), y + dx * math.sin(yaw)
        k.blob("BoxLeaves", (0.14, 0.12, 0.08), (px, py, z + 0.1), leaf, subdiv=1)
        k.blob("BoxFlower", (0.08, 0.08, 0.06), (px, py, z + 0.16), colours[i % 3], subdiv=1)


def bpy_scale(name_prefix, sx, sy):
    """Stretches the newest object named `name_prefix` across X and Y (a round part made oval)."""
    import bpy
    objs = [o for o in bpy.data.objects if o.name.startswith(name_prefix)]
    o = objs[-1]
    o.scale = (o.scale.x * sx, o.scale.y * sy, o.scale.z)
    bpy.context.view_layer.objects.active = o
    for other in bpy.context.selected_objects:
        other.select_set(False)
    o.select_set(True)
    bpy.ops.object.transform_apply(scale=True)


def boat_stall_big():
    """D259 (the owner: "the boat store is too small: redraw it bigger and more beautiful"): a floating shop the size
    of its spot (about 5.6 m by 3 m): a long wooden hull with a raised prow, a plank deck, a tiled gable roof on four
    posts over an open front with a counter of goods under an indigo noren, red lanterns along the eaves, a paper
    lantern on a pole at the prow, a coil of rope and a mooring rope down to the water."""
    k.reset()
    kt = Kit(111)
    _boat_stall_parts(kt)
    return "boat_stall_a"


def _boat_stall_parts(kt):
    """The boat stall as it is (D259): returns the top of its posts."""
    hull_at("Hull", 5.8, 2.9, 0.75, 0.3, kt.wood, rise=0.5, rings=13)
    k.box("Wale", (5.0, 0.08, 0.1), (0, -1.38, 0.38), kt.dark, bevel=0.02, segments=1)
    k.box("Wale", (5.0, 0.08, 0.1), (0, 1.38, 0.38), kt.dark, bevel=0.02, segments=1)
    k.box("Deck", (4.6, 2.4, 0.05), (0, 0, 0.42), kt.pale[0], bevel=0.01, segments=1)
    top = 0.45 + 2.0
    for x in (-1.6, 1.6):
        for y in (-0.95, 0.95):
            k.box("Post", (0.14, 0.14, 2.0), (x, y, 0.45 + 1.0), kt.dark, bevel=0.02, segments=1)
    k.box("BeamFront", (3.5, 0.16, 0.18), (0, -0.95, top), kt.dark, bevel=0.02, segments=1)
    k.box("BeamBack", (3.5, 0.16, 0.18), (0, 0.95, top), kt.dark, bevel=0.02, segments=1)
    k.gable_roof("Roof", 3.6, 2.1, 0.7, (0, 0, top + 0.08), kt.tile, overhang=0.4, rnd=kt.rnd)
    for x in (-1.85, 1.85):
        k.prism("Gable", [(-1.05, 0.0), (1.05, 0.0), (0.0, 0.68)], 0.06, (x, 0, top + 0.08), kt.wood, bevel=0.012)
    k.box("BackWall", (3.2, 0.08, 1.6), (0, 0.92, 0.45 + 0.8), kt.planks[0], bevel=0.01, segments=1)
    k.box("Counter", (3.0, 0.5, 0.75), (0, -0.7, 0.45 + 0.375), kt.wood, bevel=0.03)
    k.box("CounterTop", (3.15, 0.6, 0.06), (0, -0.7, 0.45 + 0.78), kt.light, bevel=0.015, segments=1)
    for i, x in enumerate((-1.1, -0.4, 0.35, 1.05)):
        k.cyl(f"Plate{i}", 0.18, 0.03, (x, -0.72, 0.45 + 0.83), k.mat("Plate", (0.95, 0.93, 0.86)), verts=16)
        k.blob(f"Sushi{i}", (0.16, 0.08, 0.05), (x, -0.72, 0.45 + 0.87), k.mat("Rice", (0.98, 0.97, 0.94)))
        k.blob(f"Topping{i}", (0.15, 0.08, 0.025), (x, -0.72, 0.45 + 0.905), k.mat(f"Fish{i % 2}", ((0.96, 0.52, 0.40), (0.98, 0.74, 0.60))[i % 2]))
    noren(kt, (0, -1.0, top - 0.12), 3.0, 0.55, "noren_indigo")
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        lantern(kt, f"EaveLantern{i}", (x, -1.15, top - 0.95), scale=0.85, paper=kt.paper, cord=0.25)
    k.cyl("ProwPole", 0.03, 1.6, (2.55, 0, 1.2), kt.dark, verts=8, rot=(0, 0.3, 0))
    lantern(kt, "ProwLantern", (2.85, 0, 1.75), scale=1.1, cord=0.12)
    k.cyl("RopeCoil", 0.2, 0.08, (-2.2, 0.6, 0.48), k.mat("Rope", (0.84, 0.74, 0.52)), verts=14)
    k.cyl("MooringRope", 0.025, 1.4, (-2.7, -1.2, 0.1), k.mat("Rope", (0.84, 0.74, 0.52)), verts=6, rot=(0.9, 0.3, 0))
    k.box("Sign", (1.0, 0.06, 0.4), (0, -1.0, top + 0.95), kt.dark, bevel=0.02, segments=1)
    return top


def _boat_stall_dressing(kt, top):
    """D906 (the owner: "the sushi stand has only one level? add more"): level 2's dressing, on the same hull (it keeps
    its 6 × 4 m on the water): a vermilion bench under the eaves, a nobori banner at the stern, a string of
    lanterns from the prow pole to the roof, flower boxes on the rails."""
    red = k.mat("Vermilion", (0.84, 0.24, 0.18))
    # (the wagasa cut through the roof's corner in the preview: the bench stays under the eaves, no umbrella)
    k.box("Bench", (0.9, 0.35, 0.08), (-2.0, -0.6, 0.45 + 0.42), red, bevel=0.02, segments=1)
    for x in (-2.35, -1.65):
        k.box("BenchLeg", (0.06, 0.3, 0.42), (x, -0.6, 0.45 + 0.21), kt.dark, bevel=0.01, segments=1)
    k.cyl("BannerPole", 0.025, 2.6, (-2.4, 0.9, 0.45 + 1.3), kt.dark, verts=8)
    k.box("Banner", (0.05, 0.45, 1.5), (-2.4, 0.66, 0.45 + 1.75), k.mat("BannerRed", (0.88, 0.30, 0.22)), bevel=0.0, segments=1)
    k.box("BannerBand", (0.06, 0.46, 0.12), (-2.4, 0.66, 0.45 + 2.45), k.mat("BannerWhite", (0.98, 0.95, 0.88)), bevel=0.0, segments=1)
    for i in range(3):  # (a string of little lanterns from the prow pole up to the eave)
        t = (i + 1) / 4.0
        lantern(kt, f"StringLantern{i}", (2.7 - t * 1.0, -0.4 * t, 1.75 + t * (top - 1.75)), scale=0.55, paper=kt.paper, cord=0.08)
    flower_box(kt, (0.9, -1.35, 0.5), 1.0)
    flower_box(kt, (-0.9, 1.35, 0.5), 1.0)


def boat_stall_lv2():
    k.reset()
    kt = Kit(111)
    top = _boat_stall_parts(kt)
    _boat_stall_dressing(kt, top)
    return "boat_stall_lv2"


def boat_stall_lv3():
    """D906: level 3: level 2's dressing and a little upper room on the roof (a yakatabune's), with its railing, paper
    windows and its own tiled roof, a gold-edged sign, more lanterns."""
    k.reset()
    kt = Kit(111)
    top = _boat_stall_parts(kt)
    _boat_stall_dressing(kt, top)
    base = top + 0.75
    k.box("LoftFloor", (2.2, 1.5, 0.08), (0, 0.1, base), kt.light, bevel=0.01, segments=1)
    for x in (-1.0, 1.0):
        for y in (-0.55, 0.75):
            k.box("LoftPost", (0.1, 0.1, 1.1), (x, y, base + 0.55), kt.dark, bevel=0.015, segments=1)
    paper = k.mat("Shoji", (0.98, 0.95, 0.86))
    k.box("LoftWall", (2.0, 0.06, 0.8), (0, 0.75, base + 0.5), paper, bevel=0.0, segments=1)
    for x in (-0.5, 0.5):
        k.box("ShojiBar", (0.04, 0.07, 0.8), (x, 0.74, base + 0.5), kt.dark, bevel=0.0, segments=1)
    k.box("Railing", (2.1, 0.06, 0.06), (0, -0.6, base + 0.35), kt.dark, bevel=0.01, segments=1)
    for x in (-0.9, -0.3, 0.3, 0.9):
        k.box("Baluster", (0.05, 0.05, 0.3), (x, -0.6, base + 0.2), kt.dark, bevel=0.0, segments=1)
    k.gable_roof("LoftRoof", 2.5, 1.7, 0.5, (0, 0.1, base + 1.12), kt.tile, overhang=0.3, rnd=kt.rnd)
    for i, x in enumerate((-0.8, 0.0, 0.8)):
        lantern(kt, f"LoftLantern{i}", (x, -0.75, base + 0.85), scale=0.6, paper=kt.paper, cord=0.12)
    k.box("SignGold", (1.15, 0.05, 0.5), (0, -1.02, top + 0.95), k.mat("Gold", (0.86, 0.68, 0.32)), bevel=0.02, segments=1)
    k.cyl("BannerPole2", 0.025, 2.6, (2.1, 0.9, 0.45 + 1.3), kt.dark, verts=8)
    k.box("Banner2", (0.05, 0.45, 1.5), (2.1, 0.66, 0.45 + 1.75), k.mat("BannerIndigo", (0.22, 0.28, 0.52)), bevel=0.0, segments=1)
    return "boat_stall_lv3"


def cargo_ship():
    """D259: the port's cargo ship (a sturdy coastal freighter, bezaisen-like): a long hull, a deck stacked with wooden
    crates and straw bales, a short mast with a furled sail, a little stern cabin, lanterns."""
    k.reset()
    kt = Kit(112)
    hull_at("Hull", 10.0, 3.6, 1.2, 0.5, kt.wood, rise=0.9, rings=15)
    k.box("Deck", (8.4, 3.0, 0.06), (0, 0, 0.7), kt.pale[0], bevel=0.01, segments=1)
    for i in range(10):  # (crates in two rows, some stacked)
        x = -3.0 + (i % 5) * 1.1
        y = -0.65 if i < 5 else 0.65
        h = 0.7 + (0.7 if (i * 7) % 3 == 0 else 0.0)
        k.box(f"Crate{i}", (0.9, 0.9, 0.7), (x, y, 0.73 + 0.35), kt.planks[i % len(kt.planks)], bevel=0.03)
        if h > 0.8:
            k.box(f"CrateTop{i}", (0.8, 0.8, 0.6), (x, y, 0.73 + 0.7 + 0.3), kt.planks[(i + 1) % len(kt.planks)], bevel=0.03)
    for i in range(3):
        k.cyl(f"Bale{i}", 0.35, 0.8, (2.4, -0.8 + i * 0.8, 1.08), kt.straw[i % len(kt.straw)], verts=12, rot=(math.pi / 2, 0, 0))
    k.cyl("Mast", 0.11, 5.0, (0.8, 0, 3.2), kt.dark, verts=10)
    k.cyl("Yard", 0.07, 4.2, (0.8, 0, 5.2), kt.dark, verts=8, rot=(math.pi / 2, 0, 0))
    k.cyl("FurledSail", 0.18, 4.0, (0.8, 0, 5.05), k.mat("Sail", (0.94, 0.90, 0.80)), verts=10, rot=(math.pi / 2, 0, 0))
    k.box("Cabin", (1.6, 2.2, 1.2), (-4.0, 0, 1.33), kt.wood, bevel=0.03)
    k.box("CabinRoof", (1.9, 2.6, 0.12), (-4.0, 0, 2.0), kt.dark, bevel=0.03, segments=1)
    lantern(kt, "SternLantern", (-4.95, 0, 2.0), scale=0.9, cord=0.2)
    return "cargo_ship_a"


def trader_ship():
    """D259: the trader ship from other lands: a tall sailing ship with a big square sail in pale cloth with a red
    band, a raised stern castle with a carved rail, banners, and a deck of chests and jars of foreign goods."""
    k.reset()
    kt = Kit(113)
    hull_at("Hull", 11.0, 3.8, 1.4, 0.55, kt.charred, rise=1.2, rings=15)
    k.box("Wale", (9.6, 0.1, 0.14), (0, -1.82, 0.7), k.mat("Lacquer", (0.62, 0.16, 0.12)), bevel=0.02, segments=1)
    k.box("Wale", (9.6, 0.1, 0.14), (0, 1.82, 0.7), k.mat("Lacquer", (0.62, 0.16, 0.12)), bevel=0.02, segments=1)
    k.box("Deck", (9.2, 3.2, 0.06), (0, 0, 0.82), kt.pale[0], bevel=0.01, segments=1)
    k.cyl("Mast", 0.14, 7.5, (0.6, 0, 4.6), kt.dark, verts=10)
    k.cyl("Yard", 0.08, 5.6, (0.6, 0, 7.6), kt.dark, verts=8, rot=(math.pi / 2, 0, 0))
    k.box("Sail", (0.08, 5.2, 4.6), (0.75, 0, 5.2), k.mat("SailCloth", (0.95, 0.92, 0.84)), bevel=0.04)
    k.box("SailBand", (0.1, 5.22, 0.6), (0.77, 0, 5.6), k.mat("SailRed", (0.80, 0.22, 0.18)), bevel=0.02, segments=1)
    k.box("Castle", (2.4, 3.0, 1.4), (-4.0, 0, 1.55), kt.wood, bevel=0.04)
    k.box("CastleRail", (2.5, 3.1, 0.12), (-4.0, 0, 2.35), k.mat("Lacquer", (0.62, 0.16, 0.12)), bevel=0.03, segments=1)
    k.cyl("Banner", 0.04, 2.2, (-4.9, 1.2, 3.4), kt.dark, verts=6)
    k.box("BannerCloth", (0.04, 0.6, 1.2), (-4.9, 1.5, 3.8), k.mat("BannerBlue", (0.20, 0.34, 0.62)), bevel=0.01, segments=1)
    for i in range(4):
        k.box(f"Chest{i}", (0.8, 0.55, 0.5), (2.4 + (i % 2) * 0.95, -0.6 + (i // 2) * 1.2, 1.1), k.mat("ChestRed", (0.58, 0.20, 0.14)), bevel=0.04)
    for i in range(3):
        k.lathe(f"Jar{i}", [(0.0, 0.0), (0.22, 0.0), (0.3, 0.25), (0.26, 0.5), (0.14, 0.62), (0.0, 0.62)], (-1.6 + i * 0.6, 0.9, 0.85),
                k.mat("Jar", (0.36, 0.42, 0.52)), verts=12)
    lantern(kt, "BowLantern", (4.9, 0, 2.2), scale=1.0, cord=0.3)
    return "trader_ship_a"


# (tree_sakura, tree_pine, bamboo_clump are replaced by soft_trees.py and the bamboo's own model: out of "build all", D156)
OBJECTS = {f.__name__: f for f in (
    hero_market_gate, river_railing, bench_wood, bench_felt, andon_post,
    farm_farmhouse, farm_kura_storehouse, farm_water_wheel, farm_well, farm_order_board,  # (farm_fish_pond: real_pond.py, D181)
    farm_signpost, paddy_plot, terrace_wall, debris_set,
    tea_bush_row, rock_cluster, boat_rowboat, boat_lantern_boat, floating_lantern,
    mooring_post, boat_stall_big, boat_stall_lv2, boat_stall_lv3, cargo_ship, trader_ship) + C4_OBJECTS}
for _kind in ("sweets_kitchen", "tea_roaster", "tofu_press", "feed_mill", "grill", "sushi_bench", "noodle_stall", "smokehouse"):
    for _lv in (1, 2, 3):
        OBJECTS[f"ws_{_kind}_lv{_lv}"] = (lambda kind=_kind, lv=_lv: workshop(kind, lv))


def chunky_tile_ends():
    """The chunky pass thickens the round tiles (they are poles to the kit) but not their short eave end caps, which
    then sink inside the tiles: grow the caps by the same factor so the round ends show at the eave again."""
    import bpy
    for o in bpy.data.objects:
        if o.type == "MESH" and "TileEnd" in o.name:
            o.scale = (o.scale.x * k.POLE_THICKEN, o.scale.y * k.POLE_THICKEN, o.scale.z)


SOFT_BUILDINGS = ("farm_farmhouse", "farm_kura_storehouse", "farm_well", "farm_water_wheel", "farm_signpost")


def build(name):
    if name in SOFT_BUILDINGS:  # (D133: the farm's buildings rounded and their frames chunky, like the factories)
        with softened(frame_only=True):
            out_id = OBJECTS[name]()
    else:
        out_id = OBJECTS[name]()
    chunky_tile_ends()
    import bpy
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH":
            m = o.evaluated_get(dg).to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
    import shop_dress  # (D540: the imported goods' warehouse gets its signature on top; here, as shop_dress needs no world_objects)
    shop_dress.dress(out_id)
    k.export(os.path.join(OUT, out_id + ".glb"))
    print("OBJECT", out_id, "triangles", tris)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(OBJECTS):
        build(name)
