"""Phase C world objects, built in code (D55: no Tripo credits for objects; docs/object-prompts.md is the spec list:
each entry's prompt is the description of what to build). Chunky cozy proportions, bevelled boxes, thick posts,
deep eaves, a slight hand-made lean, detail painted not modelled (asset-pipeline 14-15), the same kit and palette as
the approved look-dev stall (tools/blender/lookdev_models.py), no outlines (D56).

  blender -b --factory-startup --python tools/blender/world_objects.py -- [ids]     # nothing: all

Writes assets/models/world/<id>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base centre, metres.
The cast stands about 1.0-1.3 m tall; counters sit at ~0.95 m, eaves at ~2.0-2.3 m (the look-dev stall's scale).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
k.TILE_VERTS = 6  # (round tiles: six sides read the same from the game camera, half the triangles)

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
    for i in range(6):
        a = i * math.pi / 3
        k.box(name + "Spoke", (0.035, width * 0.8, r * 1.9), (x, y, z), kt.wood, bevel=0, rot=(0, a, 0))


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


def straw_roof(kt, name, width, depth, rise, loc, overhang=0.3, thickness=0.22):
    """A thick thatched gable (kayabuki, chunky): two rounded straw slabs in a few tones, a bound ridge."""
    s = math.atan2(rise, depth / 2)
    length = (depth / 2 + overhang) / math.cos(s)
    ridge = Vector((loc[0], loc[1], loc[2] + rise))
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))
        tilt = -side * s
        centre = ridge + down * (length / 2)
        k.box(name + "Thatch", (width + overhang * 2, length, thickness), tuple(centre), kt.straw[1], bevel=0.08, rot=(tilt, 0, 0), segments=3)
        for f in (0.35, 0.7):  # a few bundles' edges, a shade darker
            at = ridge + down * (length * f) + Vector((0, side * math.sin(s), math.cos(s))) * (thickness / 2)
            k.box(name + "Band", (width + overhang * 2 + 0.02, 0.06, 0.03), tuple(at), kt.straw[0], bevel=0.015, rot=(tilt, 0, 0), segments=1)
    k.cyl(name + "Ridge", 0.13, width + overhang * 2 + 0.1, (loc[0], loc[1], ridge.z + thickness * 0.4), k.mat("StrawDark", STRAW_DARK), verts=10, rot=(0, math.pi / 2, 0))
    for x in (-0.6, 0.0, 0.6):
        k.cyl(name + "RidgeTie", 0.15, 0.06, (loc[0] + x * width / 2, loc[1], ridge.z + thickness * 0.4), kt.dark, verts=10, rot=(0, math.pi / 2, 0))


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


# --- the stores -------------------------------------------------------------------------------------------------

def store_vegetable_lv1():
    """Level 1 vegetable seller: a small wooden hand cart with two big wheels, baskets of daikon, cabbages and
    carrots, a cloth canopy on bamboo poles."""
    k.reset()
    kt = Kit(11)
    top = cart(kt)
    for x, kind in ((-0.42, "daikon"), (0.0, "cabbage"), (0.42, "carrot")):
        basket(kt, kind, (x, -0.05, top), kt.rnd, r=0.18)
    canopy(kt, 1.8, 1.25, 1.85, [(-0.72, -0.48), (-0.72, 0.48), (0.62, -0.48), (0.62, 0.48)], cloth_colour=(0.36, 0.52, 0.36))
    crate(kt, "eggplant", (-1.05, -0.35, 0.0), kt.rnd)
    basket(kt, "tomato", (-1.0, 0.25, 0.0), kt.rnd, r=0.16)
    return "store_vegetable_lv1"


def store_vegetable_lv2():
    """Level 2 vegetable stall (yaoya): a wooden market stall with a slanted shingle roof, tiered shelves of
    vegetable baskets, a sign board, a green noren."""
    k.reset()
    kt = Kit(12)
    top, counter, hd = stall_frame(kt, 2.7, 1.5, roof="boards")
    # tiered shelves rising toward the back, baskets on each
    for i, (z, y) in enumerate(((counter + 0.04, -hd + 0.3), (counter + 0.3, -hd + 0.72), (counter + 0.56, -hd + 1.1))):
        if i:
            k.box("Tier", (2.3, 0.36, 0.05), (0, y, z), kt.light, bevel=0.015, segments=1)
            k.box("TierFront", (2.3, 0.04, z - 0.2), (0, y - 0.18, (z + 0.2) / 2), kt.wood, bevel=0, segments=1)
        kinds = (("cabbage", "daikon", "carrot", "tomato"), ("eggplant", "sweet_potato", "cabbage", "carrot"), ("daikon", "tomato", "eggplant", "cabbage"))[i]
        for j, kind in enumerate(kinds):
            basket(kt, kind, (-0.85 + j * 0.57, y, z + 0.03), kt.rnd, r=0.15, h=0.12)
    noren(kt, (0, -hd - 0.08, top - 0.08), 2.2, 0.42, "noren_green")
    sign(kt, (1.18, -hd - 0.14, 1.5), "sign_vegetable", (0.4, 0.4))
    crate(kt, "cabbage", (-1.65, -0.35, 0.0), kt.rnd)
    crate(kt, "carrot", (-1.62, -0.32, 0.22), kt.rnd, size=(0.36, 0.3, 0.2))
    basket(kt, "daikon", (1.65, -0.3, 0.0), kt.rnd)
    lantern(kt, "Lantern", (-1.02, -hd - 0.3, top - 0.55), cord=0.18)
    return "store_vegetable_lv2"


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


def store_vegetable_lv3():
    """Level 3 vegetable shop: a small one-storey wooden shop with a tiled roof, an open front with stepped displays
    of vegetables in baskets and crates, a hanging sign board, paper lanterns."""
    k.reset()
    kt = Kit(13)
    w, d = 3.4, 2.6
    top = shop_box(kt, w, d, 2.05)
    k.gable_roof("Roof", w, d, 0.8, (0, 0, top + 0.04), kt.tile, overhang=0.34, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.78)], 0.06, (x, 0, top + 0.04), kt.plaster, bevel=0.012)
    display_steps(kt, w - 0.5, -d / 2 + 0.2, 0.19, ("cabbage", "daikon", "carrot", "tomato", "eggplant", "sweet_potato"))
    noren(kt, (0, -d / 2 + 0.0, top - 0.12), 1.4, 0.36, "noren_green")
    sign(kt, (-w / 2 + 0.06, -d / 2 - 0.14, 1.5), "sign_vegetable", (0.44, 0.44))
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        lantern(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.62), cord=0.25)
    for x, kind in ((-1.35, "cabbage"), (-0.85, "daikon"), (0.85, "carrot"), (1.35, "tomato")):
        crate(kt, kind, (x, -d / 2 - 0.35, 0.0), kt.rnd, size=(0.42, 0.34, 0.24))
    k.cyl("Barrel", 0.22, 0.5, (w / 2 + 0.35, 0.4, 0.25), kt.wood, verts=12)
    k.blob("Sack", (0.32, 0.26, 0.36), (w / 2 + 0.3, -0.25, 0.18), k.mat("Burlap", (0.80, 0.68, 0.48)), subdiv=1)
    return "store_vegetable_lv3"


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


def store_vegetable_lv4():
    """Level 4 vegetable shop: a two-storey wooden machiya, tiled roofs on both floors, an open ground-floor front
    with abundant vegetable displays, a wooden lattice on the upper floor, lanterns and a green noren."""
    k.reset()
    kt = Kit(14)
    w, d = 3.8, 3.0
    top, z1 = two_storey(kt, w, d)
    display_steps(kt, w - 0.5, -d / 2 + 0.2, 0.19, ("cabbage", "daikon", "carrot", "tomato", "eggplant", "sweet_potato"))
    noren(kt, (0, -d / 2 + 0.0, top - 0.12), 1.6, 0.36, "noren_green")
    sign(kt, (0, -d / 2 + 0.02, top + 0.95), "sign_vegetable", (0.56, 0.56))
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        lantern(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.62), cord=0.25)
    # stands of goods out on the street in front
    for x in (-1.4, 1.4):
        k.box("Stand", (0.9, 0.5, 0.06), (x, -d / 2 - 0.5, 0.42), kt.light, bevel=0.015, segments=1)
        for dx in (-0.3, 0.3):
            for dy in (-0.18, 0.18):
                k.box("StandLeg", (0.05, 0.05, 0.4), (x + dx, -d / 2 - 0.5 + dy, 0.2), kt.dark, bevel=0.01, segments=1)
        basket(kt, "cabbage" if x < 0 else "tomato", (x - 0.2, -d / 2 - 0.5, 0.45), kt.rnd, r=0.15, h=0.12)
        basket(kt, "daikon" if x < 0 else "eggplant", (x + 0.22, -d / 2 - 0.5, 0.45), kt.rnd, r=0.15, h=0.12)
    k.cyl("Barrel", 0.22, 0.5, (w / 2 + 0.35, 0.5, 0.25), kt.wood, verts=12)
    k.crossed_card("PotLeaves", "leaves_c", (0.5, 0.5), (-w / 2 - 0.3, -d / 2 + 0.2, 0.24))
    k.lathe("Pot", [(0.0, 0), (0.12, 0.0), (0.15, 0.2), (0.17, 0.24), (0.0, 0.24)], (-w / 2 - 0.3, -d / 2 + 0.2, 0.0), k.mat("Pot", (0.80, 0.46, 0.32)), verts=12)
    return "store_vegetable_lv4"


def store_sweets_lv1():
    """Level 1 sweets seller: a small wooden cart with a red parasol, a tray of colourful dango skewers and mochi, a
    little charcoal grill."""
    k.reset()
    kt = Kit(21)
    top = cart(kt, length=1.2, depth=0.7)
    mochi_tray(kt, (-0.28, -0.05, top))
    brazier(kt, (0.3, 0.0, top), kettle=False, grill=True)
    dango_skewers(kt, (-0.1, 0.18, top + 0.02))
    parasol(kt, (-0.6, 0.55, 0.0), tilt=(-0.08, 0.1, 0))
    k.box("Lacquer", (0.22, 0.22, 0.08), (-0.45, 0.2, top + 0.04), k.mat("Lacquer", (0.62, 0.22, 0.18)), bevel=0.012, segments=1)
    stool(kt, (-1.1, -0.45, 0.0))
    return "store_sweets_lv1"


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


def store_sweets_lv2():
    """Level 2 sweets stall (kanmidokoro): a wooden stall with a shingle roof, a display case with pastel sweets, a
    red bench with a red parasol beside it, a pink noren."""
    k.reset()
    kt = Kit(22)
    top, counter, hd = stall_frame(kt, 2.6, 1.4, roof="boards")
    display_case(kt, (-0.45, -hd + 0.3, counter + 0.035))
    mochi_tray(kt, (0.55, -hd + 0.25, counter + 0.035))
    dango_skewers(kt, (0.85, -hd + 0.45, counter + 0.05))
    noren(kt, (0, -hd - 0.08, top - 0.08), 2.1, 0.42, "noren_pink")
    k.box("SignFrame", (0.34, 0.12, 0.42), (1.38, -hd - 0.12, 1.42), kt.dark, bevel=0.015, segments=1)
    k.card("Sign", "sign_dango", (0.3, 0.38), (1.38, -hd - 0.185, 1.42), (math.pi / 2, 0, 0), glow=True)
    felt_bench(kt, (-2.25, -0.5, 0.0))
    parasol(kt, (-2.05, -0.2, 0.0))
    lantern(kt, "Lantern", (-0.95, -hd - 0.3, top - 0.55), cord=0.18)
    return "store_sweets_lv2"


def store_sweets_lv3():
    """Level 3 sweets shop: a cozy one-storey shop with a tiled roof, an open counter with trays of dango and mochi, a
    red-felt bench in front, paper lanterns, a pink noren."""
    k.reset()
    kt = Kit(23)
    w, d = 3.4, 2.6
    top = shop_box(kt, w, d, 2.05)
    k.gable_roof("Roof", w, d, 0.8, (0, 0, top + 0.04), kt.tile, overhang=0.34, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.78)], 0.06, (x, 0, top + 0.04), kt.plaster, bevel=0.012)
    hd = d / 2 - 0.06
    k.box("CounterCore", (w - 0.5, 0.6, 0.74), (0, -hd + 0.42, 0.56), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.3, w / 2 - 0.3, 0.22, 0.9, -hd + 0.12, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, 0.7, 0.07), (0, -hd + 0.42, 0.95), kt.light, bevel=0.025, segments=1)
    for x in (-1.0, 0.0):
        mochi_tray(kt, (x, -hd + 0.35, 0.985))
    display_case(kt, (0.95, -hd + 0.5, 0.985), width=0.9)
    dango_skewers(kt, (0.45, -hd + 0.3, 1.0))
    # shelves of boxes on the back wall
    for z in (1.3, 1.7):
        k.box("BackShelf", (w - 0.6, 0.3, 0.04), (0, hd - 0.2, z), kt.light, bevel=0.01, segments=1)
        for i in range(5):
            k.box("Box", (0.3, 0.22, 0.14), (-1.1 + i * 0.55, hd - 0.2, z + 0.09), k.mat("Lacquer" + str(i % 2), ((0.62, 0.22, 0.18), (0.96, 0.86, 0.66))[i % 2]), bevel=0.012, segments=1)
    noren(kt, (0, -d / 2 + 0.0, top - 0.12), 1.6, 0.4, "noren_pink")
    k.box("SignFrame", (0.36, 0.12, 0.46), (w / 2 + 0.12, -d / 2 - 0.05, 1.3), kt.dark, bevel=0.015, segments=1)
    k.card("Sign", "sign_dango", (0.32, 0.42), (w / 2 + 0.12, -d / 2 - 0.115, 1.3), (math.pi / 2, 0, 0), glow=True)
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        lantern(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.62), cord=0.25)
    felt_bench(kt, (-0.9, -d / 2 - 0.75, 0.0), length=1.2)
    felt_bench(kt, (0.9, -d / 2 - 0.75, 0.0), length=1.2)
    return "store_sweets_lv3"


def store_sweets_lv4():
    """Level 4 sweets house: a two-storey wooden sweets shop, tiled roofs, an open ground floor with display counters,
    an upper balcony with red lanterns, a red parasol and benches outside."""
    k.reset()
    kt = Kit(24)
    w, d = 3.8, 3.0
    top, z1 = two_storey(kt, w, d, upper_front="shoji", balcony_too=True)
    hd = d / 2 - 0.06
    k.box("CounterCore", (w - 0.5, 0.6, 0.74), (0, -hd + 0.42, 0.56), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.3, w / 2 - 0.3, 0.22, 0.9, -hd + 0.12, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, 0.7, 0.07), (0, -hd + 0.42, 0.95), kt.light, bevel=0.025, segments=1)
    display_case(kt, (-0.9, -hd + 0.5, 0.985), width=1.1)
    display_case(kt, (0.9, -hd + 0.5, 0.985), width=1.1)
    mochi_tray(kt, (0.0, -hd + 0.3, 0.985))
    noren(kt, (0, -d / 2 + 0.0, top - 0.12), 1.8, 0.4, "noren_pink")
    for x in (-1.3, -0.45, 0.45, 1.3):  # red lanterns along the balcony
        lantern(kt, "BalconyLantern", (x, -d / 2 - 0.42, top + 0.55), scale=0.8, cord=0.0)
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        lantern(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.62), cord=0.25)
    felt_bench(kt, (-1.0, -d / 2 - 0.85, 0.0), length=1.2)
    felt_bench(kt, (1.0, -d / 2 - 0.85, 0.0), length=1.2)
    parasol(kt, (w / 2 + 0.55, -d / 2 - 0.6, 0.0))
    k.box("SignFrame", (0.36, 0.12, 0.46), (-w / 2 - 0.12, -d / 2 - 0.05, 1.3), kt.dark, bevel=0.015, segments=1)
    k.card("Sign", "sign_dango", (0.32, 0.42), (-w / 2 - 0.12, -d / 2 - 0.115, 1.3), (math.pi / 2, 0, 0), glow=True)
    return "store_sweets_lv4"


def store_tea_lv1():
    """Level 1 tea seller: a small wooden stand with a straw roof, a kettle on a charcoal brazier, tea cups on a tray,
    a small wooden stool."""
    k.reset()
    kt = Kit(31)
    w, d, top = 1.5, 1.0, 1.85
    for x in (-w / 2 + 0.08, w / 2 - 0.08):
        for y in (-d / 2 + 0.08, d / 2 - 0.08):
            post(kt, x, y, 0.0, top, size=0.09)
    k.box("StandCounter", (w - 0.1, 0.55, 0.06), (0, -d / 2 + 0.33, 0.85), kt.light, bevel=0.02, segments=1)
    k.slats("Slat", -w / 2 + 0.12, w / 2 - 0.12, 0.05, 0.82, -d / 2 + 0.06, kt.planks, kt.rnd)
    for sx in (-1, 1):
        k.slats("Slat", -d / 2 + 0.12, d / 2 - 0.12, 0.05, 0.82, sx * (w / 2 - 0.08), kt.planks, kt.rnd, face=sx, axis="Y")
    k.box("Beam", (w, 0.1, 0.1), (0, -d / 2 + 0.08, top - 0.04), kt.dark, bevel=0.02, segments=1)
    k.box("Beam", (w, 0.1, 0.1), (0, d / 2 - 0.08, top - 0.04), kt.dark, bevel=0.02, segments=1)
    straw_roof(kt, "Roof", w, d, 0.4, (0, 0, top + 0.02), overhang=0.28, thickness=0.2)
    brazier(kt, (0.35, -d / 2 + 0.33, 0.88))
    tea_tray(kt, (-0.3, -d / 2 + 0.3, 0.88))
    k.box("TeaBox", (0.16, 0.16, 0.2), (-0.55, -d / 2 + 0.45, 0.98), k.mat("TeaCaddy", (0.36, 0.48, 0.32)), bevel=0.015, segments=1)
    stool(kt, (-0.95, -0.85, 0.0))
    lantern(kt, "Lantern", (w / 2 - 0.08, -d / 2 - 0.12, top - 0.6), scale=0.8, paper=kt.paper_white, cord=0.15)
    return "store_tea_lv1"


def store_tea_lv2():
    """Level 2 tea stall (chaya): a wooden stall with a shingle roof, a tatami bench (shōgi) with a red cloth, a red
    parasol, a kettle on a brazier, a green noren."""
    k.reset()
    kt = Kit(32)
    top, counter, hd = stall_frame(kt, 2.5, 1.4, roof="boards")
    brazier(kt, (0.6, -hd + 0.3, counter + 0.035))
    tea_tray(kt, (-0.2, -hd + 0.25, counter + 0.035))
    for i in range(3):
        k.box("TeaCaddy", (0.16, 0.16, 0.22), (-0.8 + i * 0.2, -hd + 0.45, counter + 0.145), k.mat("TeaCaddy" + str(i), ((0.36, 0.48, 0.32), (0.62, 0.22, 0.18), (0.80, 0.66, 0.40))[i]), bevel=0.015, segments=1)
    noren(kt, (0, -hd - 0.08, top - 0.08), 2.0, 0.42, "noren_green")
    sign(kt, (-1.08, -hd - 0.14, 1.5), "sign_tea", (0.4, 0.4))
    felt_bench(kt, (-2.2, -0.45, 0.0))
    parasol(kt, (-2.0, -0.15, 0.0))
    lantern(kt, "Lantern", (1.0, -hd - 0.3, top - 0.55), paper=kt.paper_white, cord=0.18)
    return "store_tea_lv2"


def garden_stone(kt, loc, s=1.0):
    x, y, z = loc
    k.blob("GardenStone", (0.5 * s, 0.38 * s, 0.3 * s), (x, y, z + 0.12 * s), k.mat("StoneGarden", STONE_DARK), rot=(0, 0, 0.4), subdiv=2)
    k.blob("Moss", (0.3 * s, 0.22 * s, 0.06 * s), (x - 0.05 * s, y, z + 0.27 * s), k.mat("Moss", (0.56, 0.66, 0.40)), subdiv=1)


def store_tea_lv3():
    """Level 3 tea house: a small elegant wooden tea house with a tiled roof, sliding paper doors partly open, a wide
    bench outside with red cloth, hanging lanterns, a small garden stone."""
    k.reset()
    kt = Kit(33)
    w, d = 3.4, 2.6
    top = shop_box(kt, w, d, 2.05)
    hd = d / 2 - 0.06
    k.gable_roof("Roof", w, d, 0.8, (0, 0, top + 0.04), kt.tile, overhang=0.36, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.78)], 0.06, (x, 0, top + 0.04), kt.plaster, bevel=0.012)
    k.box("Engawa", (w + 0.1, 0.5, 0.06), (0, -hd - 0.22, 0.42), kt.light, bevel=0.015, segments=1)
    for x in (-w / 2 + 0.1, 0, w / 2 - 0.1):
        k.box("EngawaLeg", (0.08, 0.08, 0.42), (x, -hd - 0.4, 0.21), kt.dark, bevel=0.01, segments=1)
    shoji(kt, "Shoji", -w / 2 + 0.12, -0.05, 0.25, top - 0.15, -hd + 0.02, panels=2, open_k=0.5)
    shoji(kt, "Shoji", 0.05, w / 2 - 0.12, 0.25, top - 0.15, -hd + 0.02, panels=2)
    # inside, seen through the open door: a low table, a kettle
    k.box("Tatami", (w - 0.3, d - 0.3, 0.05), (0, 0, 0.23), k.mat("Tatami", (0.84, 0.80, 0.56)), bevel=0.01, segments=1)
    k.box("LowTable", (0.6, 0.4, 0.05), (-0.8, 0.1, 0.5), kt.dark, bevel=0.015, segments=1)
    brazier(kt, (-0.8, 0.5, 0.25))
    felt_bench(kt, (0.0, -d / 2 - 0.95, 0.0), length=1.8)
    for x in (-w / 2 + 0.25, w / 2 - 0.25):
        lantern(kt, "Lantern", (x, -d / 2 - 0.4, top - 0.65), paper=kt.paper_white, cord=0.28)
    garden_stone(kt, (w / 2 + 0.4, -d / 2 - 0.4, 0.0))
    sign(kt, (w / 2 - 0.06, -d / 2 - 0.14, 1.5), "sign_tea", (0.44, 0.44))
    return "store_tea_lv3"


def store_tea_lv4():
    """Level 4 tea house: a two-storey wooden tea house, tiled roofs, a balcony with a railing, sliding paper doors,
    lanterns along the eaves, red benches and parasols in front."""
    k.reset()
    kt = Kit(34)
    w, d = 3.8, 3.0
    top, z1 = two_storey(kt, w, d, upper_front="shoji", balcony_too=True)
    hd = d / 2 - 0.06
    shoji(kt, "Shoji", -w / 2 + 0.12, -0.05, 0.25, top - 0.15, -hd + 0.02, panels=2, open_k=0.5)
    shoji(kt, "Shoji", 0.05, w / 2 - 0.12, 0.25, top - 0.15, -hd + 0.02, panels=2, open_k=0.0)
    k.box("Tatami", (w - 0.3, d - 0.3, 0.05), (0, 0, 0.23), k.mat("Tatami", (0.84, 0.80, 0.56)), bevel=0.01, segments=1)
    k.box("Engawa", (w + 0.1, 0.5, 0.06), (0, -hd - 0.22, 0.42), kt.light, bevel=0.015, segments=1)
    for x in (-w / 2 + 0.1, 0, w / 2 - 0.1):
        k.box("EngawaLeg", (0.08, 0.08, 0.42), (x, -hd - 0.4, 0.21), kt.dark, bevel=0.01, segments=1)
    for x in (-1.5, -0.75, 0.0, 0.75, 1.5):  # lanterns along the eave
        lantern(kt, "EaveLantern", (x, -d / 2 - 0.62, top + 0.02), scale=0.75, paper=kt.paper_white, cord=0.12)
    for x in (-1.1, 1.1):
        felt_bench(kt, (x, -d / 2 - 1.05, 0.0), length=1.2)
    parasol(kt, (-w / 2 - 0.5, -d / 2 - 0.8, 0.0))
    parasol(kt, (w / 2 + 0.5, -d / 2 - 0.8, 0.0), tilt=(0.12, 0.1, 0))
    sign(kt, (0, -d / 2 + 0.02, top + 0.95), "sign_tea", (0.5, 0.5))
    garden_stone(kt, (-w / 2 - 0.3, 0.6, 0.0), s=0.8)
    return "store_tea_lv4"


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
    # the thatched roof: thick, steep, deep eaves; a smoke vent on the ridge
    top = z0 + wall
    straw_roof(kt, "Roof", w, d, 1.7, (0, 0, top), overhang=0.75, thickness=0.42)
    k.box("Vent", (0.7, 0.5, 0.35), (0, 0, top + 1.95), kt.charred, bevel=0.03, segments=1)
    k.prism("VentRoof", [(-0.4, 0.0), (0.4, 0.0), (0.0, 0.22)], 0.9, (0, 0, top + 2.12), kt.straw[0], bevel=0.02)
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
    """A farm workshop: lv1 an open shed with a straw roof; lv2 a plank workshop with a board roof, an open front
    and a noren; lv3 a white-walled, tiled-roof workshop with dark beams, a chimney and a noren (object-prompts B)."""
    k.reset()
    kt = Kit({"sweets_kitchen": 90, "tea_roaster": 91, "tofu_press": 92}[kind] * 10 + level)
    noren_tex = {"sweets_kitchen": "noren_pink", "tea_roaster": "noren_green", "tofu_press": "noren_indigo"}[kind]
    w, d = (2.6, 2.0) if level == 1 else (3.0, 2.4) if level == 2 else (3.4, 2.7)
    if level == 1:
        footing_and_deck(kt, w, d)
        top = 2.0
        for x in (-w / 2 + 0.1, w / 2 - 0.1):
            for y in (-d / 2 + 0.1, d / 2 - 0.1):
                post(kt, x, y, 0.19, top, size=0.11)
        for y in (-d / 2 + 0.1, d / 2 - 0.1):
            k.box("Beam", (w, 0.11, 0.11), (0, y, top - 0.04), kt.dark, bevel=0.02, segments=1)
        k.slats("Slat", -w / 2 + 0.16, w / 2 - 0.16, 0.22, 1.2, d / 2 - 0.1, kt.planks, kt.rnd, face=1)
        straw_roof(kt, "Roof", w, d, 0.6, (0, 0, top), overhang=0.32, thickness=0.24)
    elif level == 2:
        top = shop_box(kt, w, d, 1.9)
        k.board_roof("Roof", w - 0.04, d, 0.5, (0, 0, top + 0.04), kt.dark, kt.planks, kt.rnd, overhang=0.3)
        for x in (-w / 2, w / 2):
            k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.48)], 0.05, (x, 0, top + 0.04), kt.wood, bevel=0.012)
        noren(kt, (0, -d / 2 + 0.0, top - 0.1), 1.6, 0.4, noren_tex)
    else:
        footing_and_deck(kt, w, d)
        top = 0.19 + 2.0
        hw, hd = w / 2 - 0.06, d / 2 - 0.06
        k.box("WallBack", (w - 0.12, 0.14, 2.0), (0, hd, 0.19 + 1.0), kt.plaster, bevel=0.02, segments=1)
        for sx in (-1, 1):  # plaster sides, the front left open (the owner can see the work inside)
            k.box("WallSide", (0.14, d - 0.12, 2.0), (sx * hw, 0, 0.19 + 1.0), kt.plaster, bevel=0.02, segments=1)
            k.box("WallSideBeam", (0.16, d - 0.1, 0.1), (sx * hw, 0, 0.19 + 1.2), kt.charred, bevel=0.01, segments=1)
        k.box("WallBackBeam", (w - 0.1, 0.16, 0.1), (0, hd, 0.19 + 1.2), kt.charred, bevel=0.01, segments=1)
        for x in (-hw, -hw / 2 + 0.2, hw / 2 - 0.2, hw):
            post(kt, x, -hd - 0.02, 0.19, top + 0.02, size=0.13, mat=kt.charred)
        for x in (-hw, hw):
            post(kt, x, hd, 0.19, top + 0.02, size=0.13, mat=kt.charred)
        for z in (0.25, top - 0.05):
            k.box("Beam", (w + 0.02, 0.14, 0.13), (0, -hd - 0.02, z), kt.charred, bevel=0.02, segments=1)
        k.gable_roof("Roof", w, d, 0.75, (0, 0, top + 0.04), kt.tile, overhang=0.32, rnd=kt.rnd)
        for x in (-w / 2, w / 2):
            k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 0.73)], 0.06, (x, 0, top + 0.04), kt.plaster, bevel=0.012)
        k.box("Chimney", (0.36, 0.36, 1.3), (w / 2 - 0.55, 0.45, top + 0.55), k.mat("Brick", (0.70, 0.46, 0.36)), bevel=0.03, segments=1)
        k.box("ChimneyCap", (0.46, 0.46, 0.08), (w / 2 - 0.55, 0.45, top + 1.24), kt.charred, bevel=0.015, segments=1)
        noren(kt, (0, -hd - 0.08, top - 0.15), 1.7, 0.42, noren_tex)
    # what they make, in front and inside
    y0 = -d / 2 + 0.55
    if kind == "sweets_kitchen":
        stone = k.mat("Mortar", STONE_DARK)
        k.lathe("Mortar", [(0.0, 0), (0.26, 0.0), (0.3, 0.32), (0.24, 0.38), (0.18, 0.3), (0.0, 0.3)], (-0.5, y0, 0.19), stone, verts=14)
        k.blob("MochiDough", (0.3, 0.3, 0.1), (-0.5, y0, 0.55), k.mat("Mochi", (0.98, 0.95, 0.88)), subdiv=1)
        k.box("MalletHandle", (0.05, 0.05, 0.85), (-0.15, y0 + 0.1, 0.62), kt.light, bevel=0.01, rot=(0, -0.4, 0), segments=1)
        k.cyl("MalletHead", 0.1, 0.3, (-0.0, y0 + 0.1, 0.25), kt.wood, verts=10, rot=(0, math.pi / 2, 0))
        brazier(kt, (0.6, y0 + 0.2, 0.19), kettle=True)
        k.box("Table", (0.9, 0.5, 0.05), (0.3, d / 2 - 0.45, 0.8), kt.light, bevel=0.015, segments=1)
        for x in (-0.05, 0.6):
            k.box("TableLeg", (0.06, 0.4, 0.6), (x, d / 2 - 0.45, 0.5), kt.dark, bevel=0.01, segments=1)
        mochi_tray(kt, (0.3, d / 2 - 0.45, 0.83))
        if level >= 2:
            for i in range(3):
                k.cyl("Steamer", 0.2, 0.12, (-0.95, d / 2 - 0.5, 0.25 + i * 0.13), kt.basket, verts=12)
    elif kind == "tea_roaster":
        clay = k.mat("Clay", (0.66, 0.44, 0.32))
        k.box("Stove", (0.8, 0.6, 0.55), (-0.3, y0 + 0.1, 0.19 + 0.275), clay, bevel=0.05, segments=2)
        k.cyl("RoastPan", 0.36, 0.08, (-0.3, y0 + 0.1, 0.8), kt.iron, verts=16, r2=0.3)
        k.blob("Leaves", (0.5, 0.5, 0.06), (-0.3, y0 + 0.1, 0.84), k.mat("TeaLeaves", (0.42, 0.58, 0.30)), subdiv=1)
        for x in (0.55, 0.95):
            basket(kt, "cabbage", (x, y0, 0.19), kt.rnd, r=0.17)
        k.cyl("DryingTray", 0.5, 0.04, (0.3, d / 2 - 0.45, 1.1 if level > 1 else 0.6), kt.bamboo, verts=16)
        k.blob("DryLeaves", (0.7, 0.7, 0.04), (0.3, d / 2 - 0.45, (1.13 if level > 1 else 0.63)), k.mat("TeaDry", (0.52, 0.62, 0.36)), subdiv=1)
        if level > 1:
            for x in (-0.1, 0.7):
                k.box("RackPost", (0.05, 0.05, 1.1), (x, d / 2 - 0.45, 0.74), kt.dark, bevel=0.01, segments=1)
        if level == 3:
            k.cyl("MillBase", 0.24, 0.16, (-1.05, d / 2 - 0.55, 0.27), k.mat("StoneMill", STONE), verts=14)
            k.cyl("MillTop", 0.22, 0.14, (-1.05, d / 2 - 0.55, 0.42), k.mat("StoneMill", STONE), verts=14)
            for i in range(3):
                k.lathe("TeaJar", [(0.0, 0), (0.1, 0.0), (0.13, 0.12), (0.08, 0.24), (0.0, 0.24)], (0.9 + i * 0.25 - 0.25, d / 2 - 0.3, 0.19), k.mat("Jar", (0.36, 0.48, 0.32)), verts=10)
    else:  # tofu
        k.cyl("SoyBarrel", 0.3, 0.7, (-0.7, y0 + 0.1, 0.19 + 0.35), kt.wood, verts=12)
        for z in (0.3, 0.75):
            k.cyl("Hoop", 0.31, 0.04, (-0.7, y0 + 0.1, 0.19 + z), kt.dark, verts=12)
        k.box("PressBox", (0.5, 0.4, 0.3), (0.15, y0, 0.19 + 0.15), kt.light, bevel=0.02, segments=1)
        k.blob("WeightStone", (0.3, 0.28, 0.2), (0.15, y0, 0.19 + 0.38), k.mat("StoneWeight", STONE_DARK), subdiv=1)
        for x in (0.75, 1.05):
            k.lathe("Bucket", [(0.0, 0), (0.13, 0.0), (0.16, 0.26), (0.0, 0.26)], (x, y0 - 0.1, 0.19), kt.wood, verts=10)
        k.box("Trough", (1.2, 0.45, 0.4), (0.2, d / 2 - 0.45, 0.19 + 0.2), kt.wood, bevel=0.02, segments=1)
        k.box("TroughWater", (1.1, 0.35, 0.02), (0.2, d / 2 - 0.45, 0.19 + 0.39), k.mat("Water", PADDY_WATER), bevel=0)
        for i in range(3):
            k.box("Tofu", (0.16, 0.16, 0.1), (-0.15 + i * 0.22, d / 2 - 0.45, 0.19 + 0.42), k.mat("Tofu", (0.98, 0.96, 0.90)), bevel=0.02, segments=1)
        if level >= 2:
            k.lathe("BigPot", [(0.0, 0), (0.3, 0.0), (0.34, 0.36), (0.0, 0.36)], (-1.0 if level == 3 else -0.95, d / 2 - 0.5, 0.19), kt.iron, verts=14)
        if level == 3:
            for i in range(4):
                k.box("Mould", (0.36, 0.26, 0.1), (1.0, -0.1, 0.24 + i * 0.11), kt.light, bevel=0.012, segments=1)
    return f"ws_{kind}_lv{level}"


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


OBJECTS = {f.__name__: f for f in (
    store_vegetable_lv1, store_vegetable_lv2, store_vegetable_lv3, store_vegetable_lv4,
    store_sweets_lv1, store_sweets_lv2, store_sweets_lv3, store_sweets_lv4,
    store_tea_lv1, store_tea_lv2, store_tea_lv3, store_tea_lv4,
    hero_market_gate, river_railing, bench_wood, bench_felt, andon_post,
    farm_farmhouse, farm_kura_storehouse, farm_water_wheel, farm_well, farm_signpost, paddy_plot, terrace_wall, debris_set,
    tree_sakura, tree_pine, bamboo_clump, tea_bush_row, rock_cluster, boat_rowboat, boat_lantern_boat, floating_lantern,
    mooring_post)}
for _kind in ("sweets_kitchen", "tea_roaster", "tofu_press"):
    for _lv in (1, 2, 3):
        OBJECTS[f"ws_{_kind}_lv{_lv}"] = (lambda kind=_kind, lv=_lv: workshop(kind, lv))


def build(name):
    out_id = OBJECTS[name]()
    import bpy
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH":
            m = o.evaluated_get(dg).to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
    k.export(os.path.join(OUT, out_id + ".glb"))
    print("OBJECT", out_id, "triangles", tris)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(OBJECTS):
        build(name)
