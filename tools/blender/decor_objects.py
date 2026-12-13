"""Decorations the player places in decoration mode (the owner, 7 Dec: "the town still misses decorations, fences to
separate places; more trees, flowers, decorations; make the game look more cozy and cute"): fences and borders, flower
beds and pots, bushes, trees, town ornaments, little shrines and ground tiles. Every piece stands alone, finished on
all sides, and looks right beside copies of itself, built with the same kit (market_kit, after its chunky pass) and
palette (world_objects, imported as `wo`; neither file is changed here).

  blender -b --factory-startup --python tools/blender/decor_objects.py -- [ids]     # nothing: all

Writes assets/models/world/<id>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base centre, metres, ground
z=0 (lotus_patch_a: z=0 is the water surface).

Tiling pieces repeat along X at their module length (MODULES below): copies placed that far apart line up seamlessly.
Fences have identical, unleaning end posts centred on both ends of the module, so two copies share one post (the two
posts coincide exactly). Ground tiles are 2 x 2 m and tile in a grid.
"""
import contextlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import market_kit as k  # noqa: E402
import world_objects as wo  # noqa: E402
import soft_trees as st  # noqa: E402  (D169: the trees' leaf-by-leaf helpers)
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
MODULES = {"fence_bamboo_a": 2.0, "fence_bamboo_tall_a": 2.0, "fence_wood_a": 2.0, "fence_stone_wall_a": 2.0,
           "fence_plaster_wall_a": 2.0, "hedge_box_a": 2.0, "border_stones_a": 2.0, "lantern_string_a": 6.0,
           "tile_stone_a": 2.0, "tile_brick_a": 2.0, "tile_cobble_a": 2.0, "tile_grass_a": 2.0, "tile_wood_a": 2.0,
           "tile_gravel_a": 2.0}

BAMBOO_OLD = (0.82, 0.74, 0.46)
BAMBOO_NODE = (0.66, 0.58, 0.34)
BAMBOO_GREEN = (0.62, 0.72, 0.40)
TIE = (0.26, 0.20, 0.18)            # black-dyed palm rope (shuro-nawa)
SOIL = (0.50, 0.36, 0.26)
LEAF_CORE = (0.30, 0.48, 0.30)
RED_CLOTH = (0.84, 0.24, 0.20)
INDIGO = (0.26, 0.34, 0.56)
WHITE_CLOTH = (0.97, 0.94, 0.86)
YELLOW_PAPER = (0.99, 0.80, 0.40)
WATER = (0.42, 0.66, 0.70)
WATER_DEEP = (0.28, 0.52, 0.60)
TERRACOTTA = (0.80, 0.46, 0.32)
COBALT = (0.30, 0.42, 0.64)
CELADON = (0.62, 0.76, 0.66)
OCHRE_GLAZE = (0.82, 0.58, 0.30)
COPPER_GREEN = (0.42, 0.66, 0.58)
GRASS = (0.52, 0.66, 0.36)


class DKit(wo.Kit):
    """world_objects' Kit plus the decorations' own materials."""

    def __init__(self, seed):
        super().__init__(seed)
        self.bam = k.mat("BambooOld", BAMBOO_OLD)
        self.bam_node = k.mat("BambooNode", BAMBOO_NODE)
        self.bam_green = k.mat("BambooGreen", BAMBOO_GREEN)
        self.tie = k.mat("Tie", TIE)
        self.soil = k.mat("Soil", SOIL)
        self.core = k.mat("LeafCore", LEAF_CORE)
        self.moss = k.mat("Moss", wo.MOSS)
        self.stone = k.mat("StoneStep", wo.STONE)
        self.stone_dark = k.mat("StoneDark", wo.STONE_DARK)
        self.red = k.mat("RedCloth", RED_CLOTH)
        self.vermilion = k.mat("Vermilion", wo.VERMILION)
        self.indigo = k.mat("Indigo", INDIGO)
        self.cream = k.mat("Cream", wo.CREAM)
        self.white_cloth = k.mat("WhiteCloth", WHITE_CLOTH)
        self.yellow = k.mat("LanternPaperYellow", YELLOW_PAPER, glow=True)
        self.water = k.mat("Water", WATER)
        self.water_deep = k.mat("WaterDeep", WATER_DEEP)
        self.black = k.mat("Black", wo.BLACK)
        self.gold = k.mat("Gold", wo.GOLD)
        self.rope = k.mat("Rope", wo.ROPE)
        self.grass = k.mat("Grass", GRASS)


# --- helpers ------------------------------------------------------------------------------------------------------

def _names():
    return set(o.name for o in bpy.data.objects)


@contextlib.contextmanager
def xform(m):
    """Everything built inside is moved by the 4x4 matrix m afterwards."""
    before = _names()
    yield
    for o in bpy.data.objects:
        if o.name not in before:
            o.matrix_world = m @ o.matrix_world


def placed(loc=(0, 0, 0), yaw=0.0):
    return xform(Matrix.Translation(Vector(loc)) @ Matrix.Rotation(yaw, 4, "Z"))


def exact(size):
    """The size to give k.box so that, after the chunky pass, a part comes out exactly `size` (tiling parts)."""
    size = tuple(size)
    if k.chunky(size) == size:
        return size
    order = sorted(range(3), key=lambda i: size[i])
    nominal = list(size)
    for i in order[:2]:
        s = size[i]
        n = s / k.THICKEN
        nominal[i] = n if n * (k.THICKEN - 1) <= k.THICKEN_MAX else s - k.THICKEN_MAX
    out = k.chunky(tuple(nominal))
    return tuple(nominal) if all(abs(a - b) < 1e-4 for a, b in zip(out, size)) else size


def ebox(name, size, loc, mat, bevel=0.0, rot=(0, 0, 0), segments=1):
    return k.box(name, exact(size), loc, mat, bevel=bevel, rot=rot, segments=segments)


def ecyl(name, r, depth, loc, mat, verts=10, r2=None, rot=(0, 0, 0)):
    """A cylinder of exactly radius r (the chunky pass would otherwise thicken a thin pole)."""
    n = r / k.POLE_THICKEN
    if 0.012 <= n < 0.07 and depth > 6.0 * n:
        return k.cyl(name, n, depth, loc, mat, verts=verts, r2=(r2 / k.POLE_THICKEN if r2 is not None else None), rot=rot)
    return k.cyl(name, r, depth, loc, mat, verts=verts, r2=r2, rot=rot)


def rod_x(name, r, x0, x1, y, z, mat, verts=8):
    """A round rod along X from x0 to x1."""
    return ecyl(name, r, x1 - x0, ((x0 + x1) / 2, y, z), mat, verts=verts, rot=(0, math.pi / 2, 0))


def poly_slab(name, pts, z0, z1, mat, bevel=0.0):
    """A flat slab from a 2D outline (x, y points, counter-clockwise) between heights z0 and z1."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    bot = [bm.verts.new((x, y, z0)) for x, y in pts]
    top = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(list(reversed(bot)))
    bm.faces.new(top)
    n = len(pts)
    for i in range(n):
        bm.faces.new([bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return k._finish(obj, mat, bevel, segments=2)


def star_disc(name, n, r_out, r_in, depth, loc, rot, mat):
    """A flat star (a sunflower's petal ring)."""
    pts = [((r_out if i % 2 == 0 else r_in) * math.cos(math.pi * i / n), (r_out if i % 2 == 0 else r_in) * math.sin(math.pi * i / n))
           for i in range(2 * n)]
    obj = poly_slab(name, pts, -depth / 2, depth / 2, mat)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def pad(name, r, loc, mat, yaw=0.0, notch=0.5, n=14, thick=0.018):
    """A lotus or lily pad: a round leaf with a V notch."""
    pts = [(0.0, 0.0)]
    for i in range(n + 1):
        a = notch / 2 + (2 * math.pi - notch) * i / n
        pts.append((r * math.cos(a), r * math.sin(a)))
    obj = poly_slab(name, pts, 0, thick, mat)
    obj.location = loc
    obj.rotation_euler = (0, 0, yaw)
    return obj


def crown(name, centre, radii, count, textures, rnd, size=(0.85, 1.15), lift=0.35, min_z=None, shadow=True):
    """A crown of painted cards whose normals point out from its centre (the keyaki's way); min_z drops cards that
    would sink into the ground."""
    centre = Vector(centre)
    for i, p in enumerate(k.ellipsoid_points(count, radii, rnd)):
        pos = centre + p
        if min_z is not None and pos.z < min_z:
            continue
        rot = p.normalized().to_track_quat("Z", "Y").to_euler()
        rot.z += rnd.uniform(-math.pi, math.pi) * 0.3
        s = rnd.uniform(*size)
        k.card(f"{name}{i}", textures[i % len(textures)], (s, s), tuple(pos), tuple(rot),
               normal_from=tuple(centre - Vector((0, 0, lift))), shadow=shadow)


def tuft(name, texture, size, loc, yaw=0.0, normal_up=0.6):
    k.crossed_card(name, texture, size, loc, yaw=yaw, normal_up=normal_up, shadow=False)


def pebble(name, size, loc, mat, yaw=0.0):
    """A rounded stone (a subdivided box, 48 triangles), its base a little under the ground."""
    return k.blob(name, (size[0] * 1.2, size[1] * 1.2, size[2] * 1.25), loc, mat, rot=(0, 0, yaw), subdiv=1)


def chochin(kt, name, loc, scale=1.0, paper=None, cord=0.2):
    """A light round paper lantern for strings of many; loc is its bottom."""
    p = [(0.0, 0), (0.14, 0.0), (0.2, 0.1), (0.21, 0.195), (0.2, 0.29), (0.14, 0.39), (0.0, 0.39)]
    x, y, z = loc
    k.lathe(name, [(r * scale, h * scale) for r, h in p], (x, y, z), paper or kt.paper, verts=8)
    for zz in (z, z + 0.39 * scale):
        k.cyl(name + "Cap", 0.12 * scale, 0.05 * scale, (x, y, zz), kt.dark, verts=8)
    if cord > 0:
        k.cyl(name + "Cord", 0.008, cord, (x, y, z + 0.39 * scale + cord / 2), kt.dark, verts=4)


def end_post_square(kt, x, h, size, mat, cap_mat=None):
    """An unleaning square post centred at (x, 0) with a pyramid cap: the shared post between fence modules."""
    ebox("Post", (size, size, h), (x, 0, h / 2), mat, bevel=0.02, segments=2)
    k.cyl("PostCap", size * 0.78, size * 0.55, (x, 0, h + size * 0.27), cap_mat or mat, verts=4, r2=size * 0.15, rot=(0, 0, math.pi / 4))


def small_roof(kt, name, width, depth, rise, loc, mat=None, ridge_mat=None, thick=0.06, tiles=0, tile_mat=None):
    """A little gabled roof over a `width` x `depth` top at loc: two thick rounded slabs and a round ridge log;
    tiles > 0 lays that many round tiles down each slope (a kawara roof) and ends the ridge in round caps."""
    x, y, z = loc
    mat = mat or kt.dark
    s = math.atan2(rise, depth / 2)
    length = (depth / 2) / math.cos(s)
    for side in (-1, 1):
        k.box(name + "Slab", (width, length, thick), (x, y + side * depth / 4, z + rise / 2), mat, bevel=0.02, rot=(-side * s, 0, 0),
              segments=2)
        for i in range(tiles):
            tx = x - width / 2 + width * (i + 0.5) / tiles
            mid = (tx, y + side * depth / 4 + side * math.sin(s) * thick * 0.5, z + rise / 2 + math.cos(s) * thick * 0.5)
            ecyl(name + "Tile", 0.04, length - 0.04, mid, tile_mat or mat, verts=6, rot=(math.pi / 2 - side * s, 0, 0))
            k.cyl(name + "TileEnd", 0.047, 0.04, (tx, y + side * (depth / 2 - 0.02), z + 0.02 + math.cos(s) * thick * 0.5), tile_mat or mat,
                  verts=8, rot=(math.pi / 2 - side * s, 0, 0))
    ecyl(name + "Ridge", 0.05 if not tiles else 0.065, width + 0.06, (x, y, z + rise + thick * 0.4), ridge_mat or mat, verts=10,
         rot=(0, math.pi / 2, 0))
    if tiles:
        for e in (-1, 1):
            k.cyl(name + "RidgeEnd", 0.09, 0.06, (x + e * (width / 2 + 0.05), y, z + rise + thick * 0.4), ridge_mat or mat, verts=12,
                  rot=(0, math.pi / 2, 0))


def slat_crate(kt, loc, size=(0.6, 0.46, 0.42), yaw=0.0, open_top=False):
    """A wooden crate of separate slats: a darker frame, three slats on each face with gaps, corner battens."""
    x, y, z = loc
    sx, sy, sz = size
    with placed((x, y, z), yaw):
        k.box("CrateCore", (sx - 0.04, sy - 0.04, sz - (0.03 if open_top else 0.02)), (0, 0, sz / 2), kt.charred, bevel=0)
        h = sz / 3
        for r in range(3):
            zz = h * (r + 0.5)
            for side in (-1, 1):
                k.box("Slat", (sx, 0.03, h - 0.025), (0, side * (sy / 2 - 0.015), zz), kt.planks[(r + side) % 3], bevel=0)
                k.box("Slat", (0.03, sy - 0.06, h - 0.025), (side * (sx / 2 - 0.015), 0, zz), kt.planks[(r + 1) % 3], bevel=0)
        if not open_top:
            for i in range(3):
                k.box("Lid", (sx - 0.02, sy / 3 - 0.02, 0.03), (0, -sy / 3 + i * sy / 3, sz - 0.015), kt.pale[i % 3], bevel=0)
        for ex in (-1, 1):
            for ey in (-1, 1):
                ebox("Corner", (0.05, 0.05, sz), (ex * (sx / 2 - 0.01), ey * (sy / 2 - 0.01), sz / 2), kt.wood, bevel=0.01)


# --- fences and borders (modules 2 m along X) ---------------------------------------------------------------------

def fence_bamboo_a():
    """A low four-eyed bamboo fence (yotsume-gaki), chunky and round (D140, the owner: "all the art cute, chunky,
    round, soft"): two fat bamboo end posts with round caps, two thick rails, five plump canes alternating in front
    of and behind them, big black rope ties."""
    k.reset()
    kt = DKit(301)
    for x in (-1.0, 1.0):
        ecyl("Post", 0.1, 0.82, (x, 0, 0.41), kt.bam, verts=12)
        for z in (0.3, 0.6):
            ecyl("PostNode", 0.108, 0.04, (x, 0, z), kt.bam_node, verts=12)
        k.blob("PostCap", (0.2, 0.2, 0.1), (x, 0, 0.83), kt.bam_node, subdiv=2)
    rails = (0.3, 0.62)
    for z in rails:
        rod_x("Rail", 0.045, -1.0, 1.0, 0.0, z, kt.bam, verts=10)
    for i in range(5):
        x = -0.66 + 0.33 * i
        y = -0.07 if i % 2 == 0 else 0.07
        ecyl("Cane", 0.042, 0.74, (x, y, 0.37), kt.bam, verts=10)
        ecyl("CaneNode", 0.048, 0.03, (x, y, 0.45), kt.bam_node, verts=10)
        k.blob("CaneCap", (0.09, 0.09, 0.05), (x, y, 0.75), kt.bam_node, subdiv=1)
        for z in rails:
            k.blob("Tie", (0.09, 0.15, 0.07), (x, y * 0.5, z), kt.tie, subdiv=1)
    return "fence_bamboo_a"


def fence_bamboo_tall_a():
    """A tall bamboo screen (misu-gaki): split bamboo slats stacked tight between charred posts, held by round bamboo
    battens on both faces, tied with black rope, a half-round bamboo cap."""
    k.reset()
    kt = DKit(302)
    for x in (-1.0, 1.0):
        end_post_square(kt, x, 1.78, 0.14, kt.charred)
    tones = k.tones("Slat", BAMBOO_OLD, spread=0.07)
    for i in range(13):
        z = 0.12 + 0.115 * (i + 0.5)
        ebox("Slat", (1.86, 0.05, 0.105), (0, 0, z), tones[(i * 2) % 3], bevel=0)
    rod_x("Cap", 0.055, -0.93, 0.93, 0, 1.655, kt.bam, verts=10)
    for z in (0.42, 1.0, 1.52):
        for y in (-0.055, 0.055):
            rod_x("Batten", 0.033, -1.0, 1.0, y, z, kt.bam_green, verts=8)
        for x in (-0.6, 0.0, 0.6):
            k.box("Tie", (0.05, 0.19, 0.09), (x, 0, z), kt.tie, bevel=0)
    k.box("Sill", (1.86, 0.1, 0.1), (0, 0, 0.06), kt.charred, bevel=0.015, segments=1)
    return "fence_bamboo_tall_a"


def fence_wood_a():
    """A low wooden picket fence, chunky and round (D140): fat square end posts with round caps, two thick rails,
    seven plump pickets with round tops."""
    k.reset()
    kt = DKit(303)
    for x in (-1.0, 1.0):
        k.box("Post", (0.18, 0.18, 0.74), (x, 0, 0.37), kt.wood, bevel=0.06, segments=3)
        k.blob("PostCap", (0.24, 0.24, 0.12), (x, 0, 0.76), kt.dark, subdiv=2)
    for z in (0.2, 0.5):
        k.box("Rail", (2.0, 0.08, 0.11), (0, 0.06, z), kt.wood, bevel=0.035, segments=2)
    for i in range(7):
        x = -0.72 + 0.24 * i
        h = 0.6 if i % 2 == 0 else 0.56
        k.box("Picket", (0.16, 0.07, h - 0.08), (x, -0.01, (h - 0.08) / 2 + 0.02), kt.pale[i % 3], bevel=0.05, segments=3)
        k.blob("PicketTop", (0.16, 0.07, 0.14), (x, -0.01, h - 0.06), kt.pale[i % 3], subdiv=2)
    return "fence_wood_a"


def fence_stone_wall_a():
    """A low dry-stone wall: rounded stones in three uneven courses on both faces and the ends, a soft moss cap
    with tufts and a few drips of moss."""
    k.reset()
    kt = DKit(304)
    rnd = random.Random(304)
    mats = k.tones("WallStone", wo.STONE, n=4, spread=0.12)
    k.box("Core", (2.0, 0.42, 0.5), (0, 0, 0.25), kt.stone_dark, bevel=0)
    course = [(0.0, 0.18), (0.18, 0.34), (0.34, 0.5)]
    for side in (-1, 1):
        for r, (z0, z1) in enumerate(course):
            t = -1.0 + (0.12 if (r + (side > 0)) % 2 else 0.3)
            edges = [-1.0]
            while t < 0.95:
                edges.append(t)
                t += rnd.uniform(0.32, 0.5)
            edges.append(1.0)
            for a, b in zip(edges, edges[1:]):
                if b - a < 0.08:
                    continue
                pebble("Stone", ((b - a) - 0.04, 0.11, (z1 - z0) - 0.02), ((a + b) / 2, side * 0.2, (z0 + z1) / 2), rnd.choice(mats))
    for x in (-1.0, 1.0):  # the ends (hidden inside the next wall when tiled)
        for (z0, z1) in course:
            for y in (-0.1, 0.1):
                pebble("EndStone", (0.1, 0.19, (z1 - z0) - 0.02), (x, y, (z0 + z1) / 2), rnd.choice(mats))
    prof = [(-0.25, 0.47), (-0.24, 0.53), (-0.19, 0.59), (-0.1, 0.625), (0.0, 0.635), (0.1, 0.625), (0.19, 0.59), (0.24, 0.53),
            (0.25, 0.47)]
    k.prism("MossCap", prof, 2.0, (0, 0, 0), kt.moss, bevel=0)
    for (x, side) in ((-0.55, -1), (0.35, -1), (0.7, 1), (-0.2, 1)):
        k.blob("MossDrip", (0.26, 0.06, 0.16), (x, side * 0.25, 0.47), kt.moss, subdiv=1)
    for i, x in enumerate((-0.7, 0.05, 0.6)):
        tuft("Tuft", "grass_tuft", (0.32, 0.22), (x, rnd.uniform(-0.06, 0.06), 0.6), yaw=i)
    return "fence_stone_wall_a"


def fence_plaster_wall_a():
    """A white plaster garden wall (1.6 m): a stone foot, plaster with white bands, a dark beam, a teal tiled cap with
    round tiles down both slopes and a ridge."""
    k.reset()
    kt = DKit(305)
    rnd = random.Random(305)
    mats = k.tones("FootStone", wo.STONE, n=3, spread=0.1)
    k.box("FootCore", (2.0, 0.34, 0.34), (0, 0, 0.17), kt.stone_dark, bevel=0)
    for side in (-1, 1):
        for r, (z0, z1) in enumerate(((0.0, 0.17), (0.17, 0.34))):
            t, edges = -1.0 + (0.2 if r % 2 else 0.0), [-1.0]
            while t < 0.9:
                if t > -1.0:
                    edges.append(t)
                t += rnd.uniform(0.35, 0.5)
            edges.append(1.0)
            for a, b in zip(edges, edges[1:]):
                pebble("FootStone", ((b - a) - 0.04, 0.1, (z1 - z0) - 0.02), ((a + b) / 2, side * 0.17, (z0 + z1) / 2), rnd.choice(mats))
    k.box("Plaster", (2.0, 0.26, 0.98), (0, 0, 0.34 + 0.49), kt.plaster, bevel=0)
    for z in (0.62, 0.98):
        k.box("PlasterLine", (2.0, 0.27, 0.035), (0, 0, z), k.mat("PlasterLine", (0.90, 0.86, 0.78)), bevel=0)
    k.box("Beam", (2.0, 0.3, 0.07), (0, 0, 1.355), kt.dark, bevel=0)
    s = math.atan2(0.15, 0.3)
    k.prism("Cap", [(-0.3, 1.39), (0.3, 1.39), (0.3, 1.42), (0.0, 1.54), (-0.3, 1.42)], 2.0, (0, 0, 0), kt.tile, bevel=0)
    tiles = [k.mat(f"CapTile{i}", tuple(min(1, c * f) for c in wo.TILE)) for i, f in enumerate((0.92, 1.0, 1.06))]
    length = 0.3 / math.cos(s)
    for side in (-1, 1):
        for i in range(10):
            x = -0.9 + 0.2 * i
            mid = (x, side * 0.15, 1.48 - 0.06 + 0.035)
            ecyl("CapTiles", 0.045, length, mid, tiles[(i * 7 + side) % 3], verts=6, rot=(math.pi / 2 - side * s, 0, 0))
            ecyl("CapTileEnd", 0.052, 0.04, (x, side * 0.3, 1.43), tiles[i % 3], verts=8, rot=(math.pi / 2 - side * s, 0, 0))
    k.box("Ridge", (2.0, 0.13, 0.08), (0, 0, 1.56), k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0)
    return "fence_plaster_wall_a"


def border_stones_a():
    """A row of eight round edging stones, half sunk, in a few greys."""
    k.reset()
    kt = DKit(307)
    rnd = random.Random(307)
    mats = k.tones("EdgeStone", wo.STONE, n=4, spread=0.12)
    for i in range(8):
        x = -0.875 + 0.25 * i
        pebble("EdgeStone", (0.2 + rnd.uniform(-0.01, 0.01), 0.17 + rnd.uniform(-0.02, 0.02), 0.2 + rnd.uniform(-0.03, 0.03)),
               (x, rnd.uniform(-0.015, 0.015), 0.04), mats[i % 4], yaw=rnd.uniform(-0.2, 0.2))
    return "border_stones_a"


def gate_small_a():
    """A small roofed garden gate (1.4 m clear opening): posts on round stones, a lintel and tie beam, a teal tiled
    gable roof, two lattice doors standing open inwards, a flat step stone."""
    k.reset()
    kt = DKit(308)
    for x in (-0.78, 0.78):
        k.cyl("PostStone", 0.15, 0.1, (x, 0, 0.05), kt.stone, verts=10)
        ebox("Post", (0.16, 0.16, 2.06), (x, 0, 0.1 + 1.03), kt.dark, bevel=0.02, segments=2)
        k.box("Brace", (0.1, 0.62, 0.1), (x, 0, 2.11), kt.dark, bevel=0.015, segments=1)
    k.box("Lintel", (2.0, 0.17, 0.14), (0, 0, 2.06), kt.wood, bevel=0.025, segments=2)
    ebox("Tie", (1.56, 0.1, 0.12), (0, 0, 1.78), kt.wood, bevel=0.015)
    small_roof(kt, "Roof", 2.3, 1.0, 0.3, (0, 0, 2.13), mat=k.mat("RoofBoard", wo.WOOD_DARK), ridge_mat=k.mat("Ridge", (0.36, 0.40, 0.44)),
               thick=0.08, tiles=10, tile_mat=kt.tile)
    for side, x0 in ((1, -0.7), (-1, 0.7)):
        with xform(Matrix.Translation((x0, 0.09, 0)) @ Matrix.Rotation(side * math.radians(78), 4, "Z")):
            w = 0.68
            for xx in (0.03, w - 0.03):
                ebox("DoorStile", (0.06, 0.045, 1.05), (side * xx, 0, 0.6), kt.light, bevel=0.01)
            for z in (0.12, 0.6, 1.1):
                ebox("DoorRail", (w, 0.045, 0.06), (side * w / 2, 0, z), kt.light, bevel=0.01)
            for j in range(5):
                ebox("DoorBar", (0.028, 0.03, 0.96), (side * (0.12 + j * 0.11), 0, 0.6), kt.wood)
    k.box("StepStone", (1.2, 0.4, 0.06), (0, -0.45, 0.03), kt.stone, bevel=0.02, segments=2)
    return "gate_small_a"


# --- flowers and plants -------------------------------------------------------------------------------------------

def stone_ring_rect(kt, w, d, rnd, step=0.24, size=0.2):
    """Round stones around a w x d bed."""
    mats = k.tones("BedStone", wo.STONE, n=3, spread=0.1)
    per = []
    nx, ny = max(2, round(w / step)), max(2, round(d / step))
    for i in range(nx):
        x = -w / 2 + w * (i + 0.5) / nx
        per += [(x, -d / 2), (x, d / 2)]
    for j in range(ny):
        y = -d / 2 + d * (j + 0.5) / ny
        per += [(-w / 2, y), (w / 2, y)]
    for i, (x, y) in enumerate(per):
        pebble("BedStone", (size * rnd.uniform(0.9, 1.1), size * 0.85, size * rnd.uniform(0.8, 1.0)), (x, y, 0.05), mats[i % 3],
               yaw=rnd.uniform(-0.3, 0.3))


def sunflower(kt, loc, h, lean=0.1, rnd=None):
    """D193, a real sunflower: a sturdy stem, big heart leaves drooping from it, a head facing out and a little up:
    a disc of seeds set in the golden-angle spiral (darkest at the heart), green bracts, then two rings of pointed
    golden petals in mixed yellows, each curving a little. Each flower its own size and tilt."""
    rnd = rnd or random.Random(int(loc[0] * 100) + 7)
    x, y, z = loc
    stem = k.mat("SunStem", (0.38, 0.52, 0.24))
    top = Vector((x, y - lean * h * 0.3, z + h))
    wo.limb("Stem", (x, y, z), tuple(top), 0.042, 0.03, stem)  # (polish-02 #38: a tall, thick, hairy stem)
    twigs = []
    for f in (0.18, 0.32, 0.46, 0.6, 0.74, 0.86):  # (big heart-shaped leaves all the way up, alternating)
        at = Vector((x, y - lean * h * 0.3 * f, z + h * f))
        a = rnd.uniform(0, math.tau) if not twigs else math.atan2(twigs[-1][2].y - twigs[-1][0].y, twigs[-1][2].x - twigs[-1][0].x) + math.pi + rnd.uniform(-0.5, 0.5)
        arm = 0.2 * (1.15 - f * 0.4)
        e = at + Vector((math.cos(a) * arm, math.sin(a) * arm, -0.04))
        twigs.append((at, at.lerp(e, 0.5), e))
    st.leaves("SunLeaves", twigs, st.GREEN, rnd, 1, 0.3, cells=(2, 2), droop=0.7, frame=(Vector((x, y, z + h * 0.5)), 0.5))
    face_d = Vector((0, -math.cos(0.35), math.sin(0.35)))
    side = face_d.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(face_d).normalized()
    R = rnd.uniform(0.14, 0.17)  # (#38: a broad seed disc)
    k.cyl("SunBack", R * 1.05, 0.05, tuple(top - face_d * 0.02), k.mat("SunBack", (0.36, 0.50, 0.24)), verts=20, rot=(math.pi / 2 - 0.35, 0, 0))
    k.cyl("SunDisc", R, 0.04, tuple(top), k.mat("SunSeeds", (0.20, 0.11, 0.05)), verts=32, rot=(math.pi / 2 - 0.35, 0, 0))
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(150):  # (the seeds in their spiral: near black at the heart, warm brown toward the rim)
        rr = R * 0.95 * math.sqrt((i + 0.5) / 150)
        a = i * golden
        p = top + face_d * (0.022 + 0.01 * (1 - rr / R)) + (side * math.cos(a) + up * math.sin(a)) * rr
        tone = (0.12, 0.07, 0.04) if rr < R * 0.45 else ((0.26, 0.15, 0.07) if rr < R * 0.8 else (0.40, 0.26, 0.10))
        k.blob("SunSeed", (0.009, 0.009, 0.006), tuple(p), k.mat("SunSeed%d" % int(rr / R * 3), tone), subdiv=1)
    yellows = [k.mat(f"SunPetal{i}", c) for i, c in enumerate(((1.0, 0.80, 0.10), (0.98, 0.72, 0.06), (1.0, 0.86, 0.22)))]
    for ring, (n, ln, off) in enumerate(((24, 1.0, 0.0), (22, 0.85, 0.13))):
        for i in range(n):
            a = i * math.tau / n + off + rnd.uniform(-0.05, 0.05)
            d = (side * math.cos(a) + up * math.sin(a)).normalized()
            base = top + face_d * (0.005 + 0.004 * ring) + d * R * 0.95
            L = R * ln * rnd.uniform(0.85, 1.1)
            tip = base + d * L + face_d * L * rnd.uniform(-0.1, 0.25)
            w = R * 0.3  # (#38: big broad petals)
            n_ = d.cross(face_d).normalized()
            mid = base.lerp(tip, 0.45) + face_d * 0.01
            verts = [base - n_ * w * 0.3, mid - n_ * w, tip, mid + n_ * w, base + n_ * w * 0.3]
            me = bpy.data.meshes.new("SunPetal")
            me.from_pydata([tuple(v) for v in verts], [], [(0, 1, 2, 3, 4)])
            o = bpy.data.objects.new("SunPetal", me)
            bpy.context.scene.collection.objects.link(o)
            o.modifiers.new("T", "SOLIDIFY").thickness = 0.005  # (#38: a real petal, seen from both sides)
            me.materials.append(rnd.choice(yellows))
    for i in range(14):  # (the green bracts behind)
        a = i * math.tau / 14
        d = side * math.cos(a) + up * math.sin(a)
        base = top - face_d * 0.02 + d * R * 0.9
        tip = base + d * R * 0.4 - face_d * 0.03
        n_ = d.cross(face_d).normalized()
        me = bpy.data.meshes.new("SunBract")
        me.from_pydata([tuple(base - n_ * 0.012), tuple(tip), tuple(base + n_ * 0.012)], [], [(0, 1, 2)])
        o = bpy.data.objects.new("SunBract", me)
        bpy.context.scene.collection.objects.link(o)
        o.modifiers.new("T", "SOLIDIFY").thickness = 0.004
        me.materials.append(k.mat("SunBract", (0.36, 0.52, 0.24)))


def flowerbed_b():
    """A summer bed in a plank edging: three big sunflowers in front, morning glories climbing a bamboo trellis."""
    k.reset()
    kt = DKit(312)
    k.box("Soil", (1.5, 0.74, 0.14), (0, 0, 0.07), kt.soil, bevel=0.02, segments=2)
    for y in (-0.39, 0.39):
        k.box("Edge", (1.62, 0.06, 0.2), (0, y, 0.1), kt.wood, bevel=0.015, segments=2)
    for x in (-0.78, 0.78):
        k.box("Edge", (0.06, 0.72, 0.2), (x, 0, 0.1), kt.wood, bevel=0.015, segments=2)
    for x in (-0.58, 0.58):
        ecyl("TrellisPost", 0.03, 1.45, (x, 0.24, 0.72), kt.bam, verts=8)
    for z in (0.5, 0.85, 1.2):
        rod_x("TrellisRail", 0.016, -0.62, 0.62, 0.24, z, kt.bam, verts=6)
    for x in (-0.3, 0.0, 0.3):
        ecyl("TrellisCane", 0.016, 1.15, (x, 0.24, 0.72), kt.bam, verts=6)
    rnd = random.Random(312)  # (D193, realistic morning glories: vines climbing the canes, heart leaves, trumpet flowers)
    vine_twigs = []
    stem = k.mat("VineStem", (0.40, 0.52, 0.26))
    for cx in (-0.58, -0.3, 0.0, 0.3, 0.58):
        prev = Vector((cx, 0.24, 0.12))
        for j in range(9):
            z = 0.12 + (j + 1) * 0.13
            p = Vector((cx + 0.035 * math.cos(j * 1.9), 0.24 + 0.035 * math.sin(j * 1.9), z))
            st.tube("Vine", [tuple(prev), tuple(prev.lerp(p, 0.5)), tuple(p)], [0.005, 0.0045, 0.004], stem, ring=4, per=2)
            vine_twigs.append((prev, prev.lerp(p, 0.5), p))
            prev = p
    st.leaves("AsagaoLeaves", vine_twigs, st.GREEN, rnd, 4, 0.11, cells=(2, 2, 0), droop=0.3, frame=(Vector((0, 0.24, 0.7)), 0.8))
    colours = [(0.30, 0.42, 0.86), (0.52, 0.34, 0.80), (0.86, 0.40, 0.66), (0.36, 0.52, 0.90)]
    for i in range(16):  # (trumpets: each its own colour, size and turn; a white throat)
        tw = rnd.choice(vine_twigs[4:])
        at = tw[2] + Vector((rnd.uniform(-0.05, 0.05), -0.05, rnd.uniform(-0.04, 0.04)))
        r = rnd.uniform(0.045, 0.07)
        col = k.mat(f"Asagao{i % 4}", colours[i % 4])
        o = k.lathe(f"AsagaoBloom{i}", [(0.0, 0.0), (0.012, 0.0), (0.02, r * 0.5), (r * 0.8, r * 0.9), (r, r * 1.0), (0.0, r * 0.98)],
                    tuple(at), col, verts=14)
        o.rotation_euler = (math.pi / 2 + rnd.uniform(-0.4, 0.2), 0, rnd.uniform(-0.6, 0.6))
        k.cyl(f"AsagaoThroat{i}", r * 0.35, 0.004, tuple(at + Vector((0, -r * 0.95, 0))), k.mat("AsagaoThroat", (0.96, 0.95, 0.98)), verts=10,
              rot=(math.pi / 2, 0, 0))
    for (x, h) in ((-0.45, 1.35), (0.05, 1.7), (0.5, 1.2)):  # (#38: tall)
        sunflower(kt, (x, -0.12, 0.13), h)
    return "flowerbed_b"


def planter_wood_a():
    """A wooden planter box on little feet: plank sides, corner posts, chrysanthemums, cosmos and greenery."""
    k.reset()
    kt = DKit(313)
    w, d, h = 1.0, 0.42, 0.4
    for z in range(3):
        zz = 0.07 + 0.11 * (z + 0.5)
        for y in (-d / 2, d / 2):
            k.box("Board", (w - 0.04, 0.04, 0.1), (0, y, zz), kt.pale[(z + (y > 0)) % 3], bevel=0.01, segments=2)
        for x in (-w / 2, w / 2):
            k.box("Board", (0.04, d - 0.04, 0.1), (x, 0, zz), kt.pale[(z + 1) % 3], bevel=0.01, segments=2)
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            ebox("Corner", (0.07, 0.07, h), (x, y, h / 2), kt.wood, bevel=0.012, segments=2)
    k.box("Soil", (w - 0.06, d - 0.06, 0.04), (0, 0, h - 0.06), kt.soil, bevel=0)
    tuft("Kiku", "flower_kiku", (0.42, 0.42), (-0.3, 0.0, h - 0.06), yaw=0.4)
    tuft("Cosmos", "flower_cosmos", (0.42, 0.5), (0.02, 0.02, h - 0.06), yaw=1.1)
    tuft("Kiku", "flower_kiku", (0.4, 0.4), (0.32, -0.02, h - 0.06), yaw=2.0)
    for x in (-0.15, 0.18):
        tuft("Green", "leaves_c", (0.3, 0.2), (x, 0, h - 0.06), yaw=x * 5)
    return "planter_wood_a"


def pine_pad(name, c, r, rnd, n=8, size=(0.2, 0.28)):
    k.blob(name + "Core", (r[0] * 1.6, r[1] * 1.6, r[2] * 1.3), tuple(c), k.mat("PineCore", (0.30, 0.50, 0.38)), subdiv=1)
    crown(name, tuple(c), r, n, ["pine_a"], rnd, size=size, lift=0.2, shadow=False)


def pot_plant_a():
    """A little pine bonsai in a cobalt glazed tray pot on a low dark stand."""
    k.reset()
    kt = DKit(314)
    rnd = random.Random(314)
    stand = k.mat("StandLacquer", (0.36, 0.24, 0.20))
    k.box("StandTop", (0.6, 0.4, 0.05), (0, 0, 0.12), stand, bevel=0.015, segments=2)
    for x in (-0.25, 0.25):
        k.box("StandLeg", (0.06, 0.36, 0.1), (x, 0, 0.05), stand, bevel=0.012, segments=2)
    glaze = k.mat("Glaze", COBALT)
    k.box("Pot", (0.46, 0.3, 0.12), (0, 0, 0.2), glaze, bevel=0.025, segments=2)
    k.box("PotLip", (0.5, 0.34, 0.03), (0, 0, 0.26), k.mat("GlazeLip", (0.40, 0.52, 0.72)), bevel=0.012, segments=2)
    k.blob("Moss", (0.42, 0.26, 0.06), (0, 0, 0.27), kt.moss, subdiv=1)
    bark = k.mat("BarkDark", (0.46, 0.36, 0.30), grain=True)
    pts = [Vector((0.05, 0, 0.26)), Vector((-0.06, 0.01, 0.4)), Vector((0.08, -0.01, 0.52)), Vector((-0.02, 0, 0.64))]
    rads = [0.05, 0.04, 0.03, 0.022]
    for i in range(3):
        wo.limb("Trunk", pts[i], pts[i + 1], rads[i], rads[i + 1], bark)
    for i, (c, r) in enumerate((((-0.18, 0.02, 0.44), (0.14, 0.11, 0.05)), ((0.17, -0.02, 0.55), (0.13, 0.1, 0.05)),
                                ((-0.02, 0.0, 0.68), (0.12, 0.1, 0.06)))):
        wo.limb("Branch", pts[1 + i], (c[0] * 0.7, c[1], c[2] - 0.02), 0.022, 0.015, bark)
        pine_pad(f"Pad{i}", c, r, rnd)
    return "pot_plant_a"


def pot_plant_b():
    """A round ochre glazed pot with a soft fern spilling out."""
    k.reset()
    kt = DKit(315)
    glaze = k.mat("Glaze", OCHRE_GLAZE)
    k.lathe("Pot", [(0.0, 0), (0.12, 0.0), (0.16, 0.05), (0.19, 0.16), (0.2, 0.25), (0.215, 0.27), (0.215, 0.3), (0.0, 0.3)],
            (0, 0, 0), glaze, verts=14)
    k.cyl("PotBand", 0.197, 0.04, (0, 0, 0.17), k.mat("GlazeBand", (0.36, 0.42, 0.56)), verts=14)
    k.cyl("Soil", 0.19, 0.02, (0, 0, 0.29), kt.soil, verts=12)
    for i in range(3):
        pass
    rnd = random.Random(315)  # (D193: real fern fronds: narrow leaflets along arching midribs)
    fronds = []
    for i in range(12):
        a = i * math.tau / 12 + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        ln = rnd.uniform(0.3, 0.5)
        base = Vector((0, 0, 0.28))
        fronds.append((base, base + out * ln * 0.4 + Vector((0, 0, ln * 0.4)), base + out * ln + Vector((0, 0, ln * 0.15))))
        st.tube("FernRib", [tuple(t) for t in fronds[-1]], [0.004, 0.003, 0.0015], k.mat("FernRib", (0.32, 0.46, 0.20)), ring=4, per=3)
    st.leaves("FernLeaflets", fronds, st.GREEN, rnd, 10, 0.06, "leafatlas_willow", (0, 3), droop=0.5, along=(0.15, 1.0),
              frame=(Vector((0, 0, 0.4)), 0.5))
    return "pot_plant_b"


def pot_cluster_a():
    """Three pots of flowers together: a big terracotta pot of pink hydrangea, a cobalt pot of chrysanthemums and a
    small cream pot of cosmos."""
    k.reset()
    kt = DKit(316)
    pots = (((-0.2, 0.1), 1.0, TERRACOTTA, "hydrangea_b", (0.56, 0.5)), ((0.24, 0.12), 0.8, COBALT, "flower_kiku", (0.42, 0.42)),
            ((0.05, -0.2), 0.62, (0.95, 0.90, 0.80), "flower_cosmos", (0.36, 0.44)))
    for i, ((x, y), s, col, card, size) in enumerate(pots):
        glaze = k.mat(f"PotGlaze{i}", col)
        k.lathe("Pot", [(0.0, 0), (0.13 * s, 0.0), (0.17 * s, 0.22 * s), (0.2 * s, 0.26 * s), (0.2 * s, 0.3 * s), (0.0, 0.3 * s)],
                (x, y, 0), glaze, verts=12)
        k.cyl("Soil", 0.17 * s, 0.02, (x, y, 0.28 * s), kt.soil, verts=10)
        rnd = random.Random(316 + i)  # (D193: real flowers in each pot)
        heads = st_heads = []
        atlas, cells = {"hydrangea_b": ("leafatlas_hydrangea", (3, 3, 1)), "flower_kiku": ("leafatlas_cosmos", (1, 1)),
                        "flower_cosmos": ("leafatlas_cosmos", (0, 2, 3))}.get(card, ("leafatlas_cosmos", (0,)))
        stems = []
        for q in range(9 if card != "hydrangea_b" else 4):
            base = Vector((x, y, 0.27 * s))
            top = base + Vector((rnd.uniform(-0.12, 0.12) * s, rnd.uniform(-0.12, 0.12) * s, rnd.uniform(0.15, 0.3) * s))
            stems.append((base, base.lerp(top, 0.5), top))
        st.leaves(f"PotLeaves{i}", stems, st.GREEN, rnd, 3, 0.07 * s, cells=(0, 1), droop=0.3, frame=(Vector((x, y, 0.35 * s)), 0.3))
        if card == "hydrangea_b":
            for t in stems:
                heads += _head_twigs(t[2], rnd, 10, 0.07 * s)
            st.leaves(f"PotFlowers{i}", heads, FLOWER_SHADE, rnd, 3, 0.055 * s, atlas, cells, droop=-0.4, lift=0.2)
        else:
            st.leaves(f"PotFlowers{i}", stems, FLOWER_SHADE, rnd, 1, 0.09 * s, atlas, cells, droop=-0.7, along=(0.97, 1.0), lift=0.2)
    return "pot_cluster_a"


def bush(name, kt, rnd, w, h, textures, count, size, core_col):
    k.blob(name + "Core", (w * 0.92, w * 0.9, h * 0.95), (0, 0, h * 0.44), k.mat(name + "Core", core_col), subdiv=2)
    crown(name, (0, 0, h * 0.5), (w * 0.5, w * 0.48, h * 0.5), count, textures, rnd, size=size, lift=0.2, min_z=0.08)


def grass_tall_a():
    """D193, a real clump of pampas grass (susuki): long arching narrow blades from the clump, and tall stems topped by
    silvery-beige plumes of fine strands, nodding, each stem its own height and lean."""
    k.reset()
    rnd = random.Random(320)
    blades = []
    for i in range(40):
        a = rnd.uniform(0, math.tau)
        base = Vector((math.cos(a) * rnd.uniform(0, 0.12), math.sin(a) * rnd.uniform(0, 0.12), 0.0))
        out = Vector((math.cos(a), math.sin(a), 0.0))
        h = rnd.uniform(0.45, 0.95)
        blades.append((base, base + out * h * 0.12 + Vector((0, 0, h * 0.55)), base + out * h * 0.5 + Vector((0, 0, h * 0.75))))
    st.leaves("SusukiBlades", blades, ((0.30, 0.40, 0.20), (0.44, 0.54, 0.28), (0.60, 0.66, 0.36), (0.80, 0.80, 0.52)), rnd, 3, 0.2,
              "leafatlas_willow", (0, 3), droop=0.2, along=(0.1, 1.0), frame=(Vector((0, 0, 0.4)), 0.6))
    stem = k.mat("SusukiStem", (0.66, 0.62, 0.40))
    plumes = []
    for i in range(rnd.randint(6, 9)):
        a = rnd.uniform(0, math.tau)
        h = rnd.uniform(1.0, 1.5)
        lean = Vector((math.cos(a), math.sin(a), 0.0)) * rnd.uniform(0.08, 0.25)
        base = Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.0))
        top = base + lean + Vector((0, 0, h))
        st.tube("SusukiStem", [tuple(base), tuple(base.lerp(top, 0.5) + lean * 0.2), tuple(top)], [0.006, 0.005, 0.004], stem, ring=4, per=3)
        for q in range(8):  # (the plume: fine strands drooping from the stem's top)
            d = (lean.normalized() * 0.6 + Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 0.2))).normalized()
            e = top + d * rnd.uniform(0.18, 0.3) - Vector((0, 0, rnd.uniform(0.05, 0.15)))
            plumes.append((top - Vector((0, 0, 0.05)), top.lerp(e, 0.5) + Vector((0, 0, 0.03)), e))
    st.leaves("SusukiPlume", plumes, FLOWER_SHADE, rnd, 4, 0.12, "leafatlas_needle", (0, 1, 2, 3), droop=0.8, along=(0.2, 1.0),
              frame=(Vector((0, 0, 1.2)), 0.5), lift=0.25)
    return st.finish("grass_tall_a", OUT)[0]


def lotus_flower(kt, loc, s=1.0, rnd=None):
    x, y, z = loc
    pink = k.mat("LotusPetal", (0.97, 0.72, 0.80))
    pale = k.mat("LotusPetalIn", (0.99, 0.88, 0.90))
    for ring, (n, tilt, r, m) in enumerate(((7, 0.95, 0.07, pink), (5, 0.45, 0.035, pale))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * ring) / n
            with xform(Matrix.Translation((x + math.cos(a) * r * s, y + math.sin(a) * r * s, z)) @ Matrix.Rotation(a, 4, "Z")
                       @ Matrix.Rotation(tilt, 4, "Y")):
                k.blob("Petal", (0.035 * s, 0.075 * s, 0.17 * s), (0, 0, 0.07 * s), m, subdiv=1)
    k.cyl("Pod", 0.04 * s, 0.05 * s, (x, y, z + 0.06 * s), k.mat("LotusPod", (0.96, 0.82, 0.36)), verts=8)


def lotus_patch_a():
    """Lotus on still water (z=0 is the water surface): notched round pads floating, two open pink flowers, a bud on
    its stem and a raised cupped leaf."""
    k.reset()
    kt = DKit(319)
    rnd = random.Random(319)
    greens = [k.mat(f"LotusPad{i}", c) for i, c in enumerate(((0.44, 0.62, 0.34), (0.52, 0.68, 0.38), (0.38, 0.56, 0.32)))]
    pads = ((-0.5, 0.2, 0.3), (0.1, 0.35, 0.26), (0.55, 0.1, 0.32), (-0.15, -0.3, 0.24), (0.42, -0.4, 0.2), (-0.65, -0.35, 0.18),
            (0.0, 0.0, 0.16))
    for i, (x, y, r) in enumerate(pads):
        pad("Pad", r, (x, y, 0.004 + 0.002 * (i % 3)), greens[i % 3], yaw=rnd.uniform(0, 6.28))
    stem = k.mat("LotusStem", (0.46, 0.60, 0.32))
    for (x, y, h, s) in ((-0.3, 0.05, 0.22, 1.0), (0.35, -0.1, 0.32, 0.85)):
        ecyl("Stem", 0.014, h, (x, y, h / 2), stem, verts=6)
        lotus_flower(kt, (x, y, h - 0.02), s)
    ecyl("BudStem", 0.012, 0.5, (0.05, 0.15, 0.25), stem, verts=6)
    k.lathe("Bud", [(0, 0), (0.035, 0.02), (0.05, 0.07), (0.035, 0.13), (0.0, 0.18)], (0.05, 0.15, 0.48), k.mat("LotusBud", (0.94, 0.62, 0.72)), verts=8)
    ecyl("LeafStem", 0.014, 0.42, (-0.55, -0.05, 0.21), stem, verts=6)
    k.cyl("RaisedLeaf", 0.24, 0.07, (-0.55, -0.05, 0.45), greens[1], verts=14, r2=0.03, rot=(math.pi, 0, 0))
    return "lotus_patch_a"


# --- trees -------------------------------------------------------------------------------------------------------

def tree(rnd, bark, trunk, radii, clumps, textures, core_col, card=(0.75, 1.0), roots=5, branch_from=2, core=True,
         branch_r=(0.08, 0.035)):
    """A chunky trunk (limbs through `trunk` points), root flares, one branch to each clump, and each clump a soft
    core with a crown of painted cards around it."""
    pts = [Vector(p) for p in trunk]
    for i in range(len(pts) - 1):
        wo.limb(f"Trunk{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], bark)
    for i in range(roots):
        a = i * 2 * math.pi / roots + rnd.uniform(-0.2, 0.2)
        k.blob("Root", (radii[0] * 1.3, radii[0] * 0.55, radii[0] * 0.55), (math.cos(a) * radii[0] * 0.85, math.sin(a) * radii[0] * 0.85, 0.05),
               bark, rot=(0, 0, a), subdiv=1)
    core_mat = k.mat("CrownCore", core_col)
    for i, (c, r, n) in enumerate(clumps):
        c = Vector(c)
        start = pts[min(len(pts) - 1, branch_from + (i % 2))]
        if (c - start).length > 0.3:
            wo.limb(f"Branch{i}", start, start.lerp(c, 0.8), branch_r[0], branch_r[1], bark)
        if core:
            k.blob(f"Core{i}", (r[0] * 1.45, r[1] * 1.45, r[2] * 1.4), tuple(c), core_mat, subdiv=2)
        crown(f"Clump{i}_", tuple(c), r, n, textures, rnd, size=card)
    return pts


def fallen(name, texture, rnd, n, r0, r1, size=0.45):
    for i in range(n):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(r0, r1)
        k.card(name, texture, (size, size), (math.cos(a) * r, math.sin(a) * r, 0.012 + 0.002 * i), (0, 0, rnd.uniform(0, 3)),
               normal_up=1.0, shadow=False)


def tree_maple_a():
    """A Japanese maple (momiji) in autumn: a dark curving trunk and a wide, layered crown of red and orange star
    leaves, a few leaves fallen at its foot."""
    k.reset()
    rnd = random.Random(321)
    bark = k.mat("BarkDark", (0.44, 0.33, 0.28), grain=True)
    tree(rnd, bark, [(0, 0, 0), (0.12, 0, 0.8), (-0.04, 0.05, 1.5), (0.1, 0, 2.0)], [0.2, 0.16, 0.13, 0.1],
         [((-0.9, 0.2, 2.45), (0.82, 0.78, 0.5), 22), ((0.95, -0.1, 2.5), (0.82, 0.78, 0.5), 22), ((0.1, 0.85, 2.65), (0.78, 0.72, 0.5), 20),
          ((0.15, -0.8, 2.55), (0.78, 0.72, 0.5), 20), ((0.05, 0.0, 3.15), (0.85, 0.8, 0.55), 24)],
         ["maple_a", "maple_b", "maple_a"], (0.66, 0.24, 0.18), card=(0.75, 1.0), branch_from=2)
    fallen("Fallen", "maple_b", rnd, 6, 0.5, 1.5)
    return "tree_maple_a"


def tree_persimmon_a():
    """A persimmon tree (kaki) late in autumn: a sturdy trunk, a round crown of olive and amber leaves hung with
    bright orange fruit."""
    k.reset()
    rnd = random.Random(322)
    bark = k.mat("Bark", (0.50, 0.40, 0.34), grain=True)
    clumps = [((-0.75, 0.1, 2.25), (0.72, 0.68, 0.55), 20), ((0.8, -0.2, 2.35), (0.72, 0.68, 0.55), 20), ((0.0, 0.72, 2.45), (0.7, 0.65, 0.55), 18),
              ((0.1, -0.68, 2.3), (0.7, 0.65, 0.55), 18), ((0.0, 0.0, 2.95), (0.8, 0.75, 0.55), 22)]
    tree(rnd, bark, [(0, 0, 0), (0.08, 0.02, 0.8), (-0.04, 0, 1.45), (0.03, 0, 1.9)], [0.2, 0.17, 0.14, 0.11], clumps,
         ["persimmon_a", "persimmon_a", "leaves_c"], (0.46, 0.46, 0.24), card=(0.7, 0.95))
    fruit = k.mat("Persimmon", wo.PERSIMMON)
    calyx = k.mat("Calyx", (0.36, 0.44, 0.22))
    for i, (c, r, _) in enumerate(clumps):
        for j in range(3 if i < 4 else 2):
            a = math.atan2(c[1], c[0]) + (j - 1) * 0.9 + rnd.uniform(-0.2, 0.2) if i < 4 else j * math.pi + 0.5
            el = rnd.uniform(-0.35, 0.25)
            d = Vector((math.cos(a) * math.cos(el) * r[0], math.sin(a) * math.cos(el) * r[1], math.sin(el) * r[2]))
            q = Vector(c) + d * 1.12
            k.blob("Fruit", (0.22, 0.22, 0.19), tuple(q), fruit, subdiv=1)
            k.cyl("Calyx", 0.06, 0.03, (q.x, q.y, q.z + 0.085), calyx, verts=5)
    fallen("Fallen", "persimmon_a", rnd, 3, 0.5, 1.2, size=0.4)
    return "tree_persimmon_a"


def tree_ginkgo_a():
    """A ginkgo (ichō) in its golden autumn: a straight trunk and a tall, tapering crown of yellow fan leaves, a
    golden carpet of fallen leaves round its foot."""
    k.reset()
    rnd = random.Random(323)
    bark = k.mat("Bark", (0.56, 0.46, 0.38), grain=True)
    tree(rnd, bark, [(0, 0, 0), (0.05, 0, 1.2), (0, 0.03, 2.4), (0.03, 0, 3.5)], [0.22, 0.17, 0.13, 0.08],
         [((0, 0, 1.95), (0.95, 0.9, 0.55), 26), ((0.32, -0.28, 2.65), (0.75, 0.7, 0.5), 18), ((-0.3, 0.25, 2.85), (0.72, 0.68, 0.5), 18),
          ((0, 0, 3.4), (0.62, 0.58, 0.5), 18), ((0.02, 0.0, 3.95), (0.42, 0.4, 0.42), 12)],
         ["ginkgo_a"], (0.84, 0.64, 0.22), card=(0.65, 0.9), branch_from=1, branch_r=(0.07, 0.03))
    fallen("Carpet", "ginkgo_a", rnd, 8, 0.3, 1.3, size=0.55)
    return "tree_ginkgo_a"


def tree_plum_a():
    """A plum tree (ume) in blossom: a dark zigzag trunk and crooked branches, airy clouds of white and pink
    flowers."""
    k.reset()
    rnd = random.Random(324)
    bark = k.mat("BarkDark", (0.36, 0.27, 0.24), grain=True)
    pts = tree(rnd, bark, [(0, 0, 0), (0.25, 0, 0.6), (0.0, 0.1, 1.1), (0.3, 0, 1.6), (0.15, 0.05, 1.95)], [0.17, 0.14, 0.11, 0.085, 0.06],
               [((-0.75, 0.2, 1.95), (0.55, 0.5, 0.38), 14), ((0.85, -0.2, 2.05), (0.55, 0.5, 0.38), 14), ((0.2, 0.65, 2.25), (0.5, 0.45, 0.38), 12),
                ((0.15, -0.55, 2.2), (0.5, 0.45, 0.38), 12), ((0.2, 0.0, 2.5), (0.55, 0.5, 0.4), 14)],
               ["plum_a"], (0.94, 0.84, 0.86), card=(0.7, 0.95), branch_from=2, branch_r=(0.06, 0.03), core=False)
    for i, c in enumerate(((-0.75, 0.2, 1.95), (0.85, -0.2, 2.05), (0.2, 0.65, 2.25), (0.15, -0.55, 2.2))):
        mid = pts[2].lerp(Vector(c), 0.5) + Vector((0, 0, 0.25 if i % 2 else -0.1))
        wo.limb("Crook", pts[2 + i % 2], mid, 0.06, 0.045, bark)
        wo.limb("Crook", mid, Vector(c), 0.045, 0.025, bark)
        k.blob("BlossomCore", (0.5, 0.45, 0.32), c, k.mat("BlossomCore", (0.96, 0.86, 0.88)), subdiv=1)
    fallen("Petals", "sakura_b", rnd, 4, 0.4, 1.1, size=0.35)
    return "tree_plum_a"


def tree_small_round_a():
    """A small round street tree: a straight trunk, one soft round crown, a ring of stones round a bed of soil and
    grass at its foot."""
    k.reset()
    kt = DKit(325)
    rnd = random.Random(325)
    bark = k.mat("Bark", wo.BARK, grain=True)
    tree(rnd, bark, [(0, 0, 0), (0.03, 0, 0.8), (0, 0.02, 1.5)], [0.13, 0.11, 0.09], [((0, 0, 2.0), (0.8, 0.78, 0.68), 40)],
         ["leaves_a", "leaves_b", "leaves_c"], LEAF_CORE, card=(0.6, 0.85), roots=4, branch_from=2)
    k.cyl("Bed", 0.48, 0.05, (0, 0, 0.025), kt.soil, verts=14)
    mats = k.tones("RingStone", wo.STONE, n=3, spread=0.1)
    for i in range(10):
        a = 2 * math.pi * i / 10
        pebble("RingStone", (0.2, 0.15, 0.14), (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.04), mats[i % 3], yaw=a + math.pi / 2)
    for i in range(3):
        a = i * 2.1 + 0.4
        tuft("Grass", "grass_tuft", (0.26, 0.18), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.04), yaw=a)
    return "tree_small_round_a"


# --- town decorations ---------------------------------------------------------------------------------------------

def lantern_string_a():
    """A string of paper lanterns: two posts 6 m apart (centred on the module's ends, shared when strung end to end),
    a sagging rope and seven lit lanterns in red, white and yellow."""
    k.reset()
    kt = DKit(331)
    top = 2.62
    for x in (-3.0, 3.0):
        k.box("PostFoot", (0.3, 0.3, 0.14), (x, 0, 0.07), kt.stone, bevel=0.03, segments=2)
        end_post_square(kt, x, 2.75, 0.13, kt.dark)
        k.box("Hook", (0.2, 0.06, 0.06), (x, 0, top), kt.dark, bevel=0.01, segments=1)
    sag = 0.42
    wo.rope("Rope", (-3.0, 0, top), (3.0, 0, top), r=0.012, mat=kt.rope, sag=sag, n=16)
    papers = [kt.paper, kt.paper_white, kt.yellow]
    for i in range(7):
        t = (i + 1) / 8
        x = -3.0 + 6.0 * t
        z = top - sag * math.sin(math.pi * t)
        chochin(kt, "Lantern", (x, 0, z - 0.06 - 0.39 * 0.95), scale=0.95, paper=papers[i % 3], cord=0.06)
    return "lantern_string_a"


def nobori(colour_body, colour_band, colour_stripe, name):
    """A tall festival banner (nobori) on a bamboo pole in a stone foot: a cloth with plain colour bands, a slight
    wave, loops tying it to the pole."""
    k.reset()
    kt = DKit(332)
    body, band, stripe = (k.mat("NoboriBody", colour_body), k.mat("NoboriBand", colour_band), k.mat("NoboriStripe", colour_stripe))
    k.box("Foot", (0.34, 0.34, 0.22), (0, 0, 0.11), kt.stone, bevel=0.04, segments=2)
    k.box("FootCap", (0.24, 0.24, 0.05), (0, 0, 0.245), kt.stone_dark, bevel=0.015, segments=2)
    ecyl("Pole", 0.04, 3.3, (0, 0, 1.65 + 0.2), kt.bam, verts=8)
    for z in (0.8, 1.6, 2.4, 3.2):
        ecyl("PoleNode", 0.046, 0.03, (0, 0, z), kt.bam_node, verts=8)
    k.cyl("PoleTop", 0.06, 0.08, (0, 0, 3.52), kt.gold, verts=8)
    ecyl("Bar", 0.022, 0.66, (0.33, 0, 3.32), kt.bam, verts=6, rot=(0, math.pi / 2, 0))
    x0, w = 0.07, 0.56
    z_top, z_bot = 3.3, 1.05

    def ring(z):
        return [(x0 + w * i / 6, 0.03 * math.sin(math.pi * 1.5 * i / 6), z) for i in range(7)]
    bands = [(z_top, z_top - 0.34, band), (z_top - 0.34, z_bot + 0.3, body), (z_bot + 0.3, z_bot + 0.2, stripe),
             (z_bot + 0.2, z_bot, body)]
    for i, (za, zb, m) in enumerate(bands):
        wo.loft(f"Cloth{i}", [ring(zb), ring(za)], [m], solid=0.02)
    for j in range(5):
        z = z_top - 0.2 - j * (z_top - z_bot - 0.3) / 4
        k.box("Loop", (0.12, 0.1, 0.05), (0.035, 0, z), band if j else body, bevel=0.01, segments=1)
    for xx in (0.0, 1.0):
        k.box("BarLoop", (0.05, 0.08, 0.08), (x0 + w * (0.15 + 0.7 * xx), 0, 3.32), band, bevel=0.01, segments=1)
    return name


def nobori_banner_a():
    return nobori(RED_CLOTH, WHITE_CLOTH, WHITE_CLOTH, "nobori_banner_a")


def nobori_banner_b():
    return nobori(INDIGO, WHITE_CLOTH, RED_CLOTH, "nobori_banner_b")


def nobori_banner_c():
    return nobori(WHITE_CLOTH, RED_CLOTH, INDIGO, "nobori_banner_c")


def stone_lantern_small_a():
    """A small stone lantern (oki-dōrō) set on a flat rock: a fire box lit on four sides, a round mushroom roof with
    a patch of moss and a jewel on top."""
    k.reset()
    kt = DKit(333)
    st = k.mat("StoneLantern", (0.74, 0.72, 0.66))
    st2 = k.mat("StoneLantern2", (0.66, 0.64, 0.58))
    k.blob("Rock", (0.62, 0.55, 0.22), (0, 0, 0.07), st2, subdiv=2)
    k.box("Foot", (0.3, 0.3, 0.08), (0, 0, 0.19), st, bevel=0.02, segments=2)
    k.box("Fire", (0.28, 0.28, 0.24), (0, 0, 0.35), st, bevel=0.02, segments=2)
    k.box("Light", (0.3, 0.13, 0.13), (0, 0, 0.36), kt.paper_white, bevel=0)
    k.box("Light", (0.13, 0.3, 0.13), (0, 0, 0.36), kt.paper_white, bevel=0)
    k.lathe("Roof", [(0.0, 0), (0.32, 0.0), (0.33, 0.04), (0.26, 0.1), (0.14, 0.17), (0.05, 0.2), (0.0, 0.21)], (0, 0, 0.47), st2, verts=16)
    k.blob("RoofMoss", (0.3, 0.24, 0.06), (0.06, 0.04, 0.6), kt.moss, subdiv=1)
    k.lathe("Jewel", [(0, 0), (0.05, 0), (0.06, 0.05), (0.035, 0.1), (0, 0.13)], (0, 0, 0.67), st, verts=10)
    return "stone_lantern_small_a"


def stone_lantern_tall_a():
    """A snow-viewing stone lantern (yukimi-dōrō) on a flat rock: three curved legs, a hexagonal lit fire box, a
    very wide hexagonal roof with curled corners and a jewel."""
    k.reset()
    kt = DKit(334)
    st = k.mat("StoneLantern", (0.74, 0.72, 0.66))
    st2 = k.mat("StoneLantern2", (0.66, 0.64, 0.58))
    k.blob("Rock", (1.1, 0.95, 0.2), (0, 0, 0.05), k.mat("FlatRock", wo.STONE_DARK), subdiv=2)
    for i in range(3):
        a = math.pi / 2 + 2 * math.pi * i / 3
        c, s = math.cos(a), math.sin(a)
        path = [(c * r, s * r, z) for r, z in ((0.42, 0.12), (0.4, 0.3), (0.32, 0.46), (0.2, 0.58))]
        wo.sweep("Leg", path, 0.1, 0.1, st, bevel=0.02)
        k.blob("LegFoot", (0.16, 0.16, 0.08), (c * 0.42, s * 0.42, 0.12), st, subdiv=1)
    k.cyl("Platform", 0.28, 0.08, (0, 0, 0.62), st2, verts=6)
    k.cyl("FireLight", 0.17, 0.26, (0, 0, 0.79), kt.paper_white, verts=6)
    for i in range(6):
        a = 2 * math.pi * i / 6
        ebox("FirePost", (0.06, 0.06, 0.26), (math.cos(a) * 0.18, math.sin(a) * 0.18, 0.79), st, rot=(0, 0, a))
    k.cyl("FireTop", 0.22, 0.05, (0, 0, 0.945), st2, verts=6)
    k.cyl("Roof", 0.58, 0.2, (0, 0, 1.07), st, verts=6, r2=0.12)
    k.cyl("RoofUnder", 0.58, 0.05, (0, 0, 0.955), st2, verts=6)
    for i in range(6):
        a = 2 * math.pi * i / 6
        k.blob("Curl", (0.12, 0.12, 0.1), (math.cos(a) * 0.56, math.sin(a) * 0.56, 1.0), st, subdiv=1)
    k.blob("RoofMoss", (0.36, 0.28, 0.06), (-0.12, 0.1, 1.12), kt.moss, subdiv=1)
    k.lathe("Jewel", [(0, 0), (0.08, 0), (0.09, 0.07), (0.05, 0.14), (0, 0.19)], (0, 0, 1.17), st, verts=10)
    return "stone_lantern_tall_a"


def wind_chime_stand_a():
    """A wooden stand hung with five glass wind chimes (fūrin), each with a painted colour band and a paper strip,
    under a little board roof."""
    k.reset()
    kt = DKit(335)
    for x in (-0.62, 0.62):
        k.box("Foot", (0.12, 0.46, 0.08), (x, 0, 0.04), kt.dark, bevel=0.02, segments=2)
        ebox("Post", (0.1, 0.1, 1.7), (x, 0, 0.85), kt.wood, bevel=0.015, segments=2)
    ebox("Beam", (1.5, 0.1, 0.1), (0, 0, 1.6), kt.wood, bevel=0.015, segments=2)
    small_roof(kt, "Roof", 1.6, 0.5, 0.16, (0, 0, 1.66), mat=kt.wood, ridge_mat=kt.dark)
    glass = [(0.82, 0.94, 0.95), (0.96, 0.86, 0.90), (0.88, 0.95, 0.84), (0.92, 0.90, 0.98), (0.98, 0.95, 0.82)]
    bands = [(0.84, 0.30, 0.24), (0.30, 0.44, 0.74), (0.40, 0.64, 0.40), (0.56, 0.40, 0.70), (0.94, 0.56, 0.24)]
    strips = [(0.96, 0.70, 0.74), (0.70, 0.84, 0.96), (0.98, 0.90, 0.60), (0.76, 0.92, 0.76), (0.98, 0.80, 0.62)]
    for i in range(5):
        x = -0.46 + 0.23 * i
        cord = (0.14, 0.26, 0.18, 0.3, 0.16)[i]
        z = 1.55 - cord - 0.165
        k.cyl("Cord", 0.006, cord, (x, 0, 1.55 - cord / 2), kt.dark, verts=4)
        f = 1.35
        k.lathe("Furin", [(0.0, 0.0), (0.075 * f, 0.0), (0.08 * f, 0.03 * f), (0.076 * f, 0.07 * f), (0.058 * f, 0.1 * f), (0.028 * f, 0.118 * f),
                          (0.0, 0.122 * f)], (x, 0, z), k.mat(f"Glass{i}", glass[i]), verts=12)
        k.cyl("FurinBand", 0.081 * f, 0.03, (x, 0, z + 0.06), k.mat(f"FurinBand{i}", bands[i]), verts=12)
        k.cyl("Clapper", 0.006, 0.12, (x, 0, z - 0.04), kt.dark, verts=4)
        ebox("Tanzaku", (0.07, 0.012, 0.24), (x, 0, z - 0.22), k.mat(f"Tanzaku{i}", strips[i]))
    return "wind_chime_stand_a"


def rain_barrel_a():
    """A wooden rain barrel on a flat stone: hoops, still water inside, a bamboo ladle resting across its rim."""
    k.reset()
    kt = DKit(336)
    k.cyl("Stone", 0.38, 0.08, (0, 0, 0.04), kt.stone, verts=12)
    k.lathe("Barrel", [(0, 0), (0.27, 0), (0.3, 0.4), (0.29, 0.78), (0, 0.78)], (0, 0, 0.08), kt.wood, verts=14)
    for z in (0.16, 0.44, 0.74):
        k.cyl("Hoop", (0.285 if z < 0.3 else 0.3) + 0.012, 0.04, (0, 0, 0.08 + z), kt.charred, verts=14)
    wo.torus("Rim", 0.285, 0.022, (0, 0, 0.865), kt.dark, seg=16, minor_seg=6)
    k.cyl("Water", 0.28, 0.012, (0, 0, 0.866), kt.water, verts=14)
    k.cyl("LadleHandle", 0.014, 0.7, (0.05, -0.02, 0.9), kt.bam, verts=6, rot=(0, math.pi / 2 - 0.08, 0.3))
    k.lathe("LadleCup", [(0, 0), (0.06, 0), (0.065, 0.08), (0, 0.08)], (-0.28, 0.08, 0.86), kt.light, verts=10)
    return "rain_barrel_a"


def crate_pile_a():
    """A pile of wooden crates: two banded crates below, an open crate of cabbages on top, a sack leaning at the
    side."""
    k.reset()
    kt = DKit(337)
    slat_crate(kt, (-0.32, 0, 0))
    slat_crate(kt, (0.32, 0.03, 0), yaw=0.05)
    slat_crate(kt, (0.05, 0.02, 0.42), size=(0.5, 0.38, 0.27), yaw=0.18, open_top=True)
    with placed((0.05, 0.02, 0.42 + 0.24), 0.18):
        wo.produce(kt, "cabbage", (0, 0, 0), kt.rnd)
    k.blob("Sack", (0.36, 0.3, 0.48), (0.78, -0.05, 0.22), k.mat("Sack", (0.86, 0.78, 0.62)), rot=(0, 0.12, 0.3), subdiv=2)
    k.cyl("SackTie", 0.07, 0.06, (0.8, -0.05, 0.45), kt.rope, verts=8)
    return "crate_pile_a"


def barrel_pile_a():
    """Barrels on a rack: three lying barrels in a pyramid with their round ends to the front, a straw-wrapped sake
    barrel standing beside them."""
    k.reset()
    kt = DKit(338)
    for y in (-0.2, 0.2):
        k.box("Rack", (1.1, 0.12, 0.1), (0, y, 0.05), kt.charred, bevel=0.015, segments=1)
    lid = k.mat("BarrelLid", wo.WOOD_LIGHT, grain=True)
    for (x, z) in ((-0.26, 0.1 + 0.24), (0.26, 0.1 + 0.24), (0.0, 0.1 + 0.24 + 0.42)):
        with xform(Matrix.Translation((x, 0.25, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
            k.lathe("Barrel", [(0, 0), (0.2, 0), (0.24, 0.25), (0.2, 0.5), (0, 0.5)], (0, 0, 0), kt.wood, verts=12)
            for zz in (0.08, 0.42):
                k.cyl("Hoop", 0.225, 0.035, (0, 0, zz), kt.charred, verts=12)
            for zz in (-0.005, 0.505):
                k.cyl("Lid", 0.185, 0.02, (0, 0, zz), lid, verts=12)
    for x in (-0.48, 0.48):
        k.box("Chock", (0.1, 0.5, 0.08), (x, 0, 0.14), kt.dark, bevel=0.015, segments=1)
    x, s = 0.82, 1.0
    k.lathe("Komodaru", [(0, 0), (0.23 * s, 0), (0.26 * s, 0.24 * s), (0.23 * s, 0.48 * s), (0, 0.48 * s)], (x, 0, 0), kt.straw[1], verts=12)
    for zz in (0.1, 0.38):
        k.cyl("KomoRope", 0.255, 0.03, (x, 0, zz), kt.rope, verts=10)
    k.box("KomoLabel", (0.2, 0.03, 0.16), (x, -0.25, 0.3), k.mat("LabelRed", (0.78, 0.26, 0.20)), bevel=0)
    k.cyl("KomoLid", 0.2, 0.03, (x, 0, 0.49), kt.light, verts=12)
    return "barrel_pile_a"


def handcart_a():
    """A parked big handcart (daihachi-guruma): a plank bed on two big spoked wheels, long shafts with a cross handle
    resting on a prop, loaded with rice sacks and a straw bale."""
    k.reset()
    kt = DKit(339)
    bed = 0.62
    for y in (-0.38, 0.38):
        ebox("Rail", (2.4, 0.09, 0.1), (-0.2, y, bed - 0.05), kt.dark, bevel=0.015, segments=2)
    for i in range(8):
        x = -0.75 + 0.2 * i
        k.box("Plank", (0.18, 0.84, 0.04), (x, 0, bed + 0.02), kt.pale[i % 3], bevel=0.008, segments=1)
    for y in (-0.38, 0.38):
        ebox("Side", (1.6, 0.05, 0.1), (-0.05, y, bed + 0.1), kt.wood, bevel=0.012)
    ebox("Handle", (0.08, 0.86, 0.08), (-1.36, 0, bed - 0.05), kt.light, bevel=0.015, segments=2)
    ebox("Axle", (0.08, 1.1, 0.08), (0.1, 0, 0.42), kt.charred)
    for y in (-0.5, 0.5):
        wo.wheel(kt, "Wheel", (0.1, y, 0.42), 0.42)
    ebox("Prop", (0.07, 0.07, bed - 0.1), (-1.2, 0, (bed - 0.1) / 2), kt.dark, bevel=0.012)
    k.box("PropFoot", (0.14, 0.3, 0.05), (-1.2, 0, 0.025), kt.dark, bevel=0.01, segments=1)
    sack = k.mat("Sack", (0.88, 0.80, 0.64))
    sack2 = k.mat("Sack2", (0.80, 0.72, 0.56))
    for i, (x, y, z, yaw) in enumerate(((-0.5, -0.12, 0, 0.1), (-0.05, -0.15, 0, -0.1), (-0.3, 0.18, 0, 0.2), (-0.28, -0.02, 0.25, 0.0))):
        k.blob("Sack", (0.56, 0.4, 0.32), (x, y, bed + 0.17 + z), sack if i % 2 else sack2, rot=(0, 0, yaw), subdiv=1)
        k.cyl("SackTie", 0.05, 0.05, (x + 0.22 * math.cos(yaw), y + 0.22 * math.sin(yaw), bed + 0.18 + z), kt.rope, verts=6,
              rot=(0, math.pi / 2, yaw))
    wo.tawara(kt, (0.35, 0.05, bed + 0.04), yaw=math.pi / 2, s=1.0)
    return "handcart_a"


def bench_stone_a():
    """A stone bench: a thick rounded slab on two stone blocks, moss on one end."""
    k.reset()
    kt = DKit(340)
    st = k.tones("BenchStone", wo.STONE, n=3, spread=0.08)
    for x in (-0.45, 0.45):
        k.box("Leg", (0.24, 0.36, 0.36), (x, 0, 0.18), st[0], bevel=0.04, segments=2)
    k.box("Slab", (1.35, 0.46, 0.13), (0, 0, 0.42), st[1], bevel=0.05, segments=3)
    k.blob("Moss", (0.3, 0.3, 0.05), (0.52, 0.06, 0.48), kt.moss, subdiv=1)
    k.blob("MossFoot", (0.34, 0.44, 0.08), (-0.47, 0.0, 0.03), kt.moss, subdiv=1)
    return "bench_stone_a"


def bench_shogi_red_a():
    """A teahouse bench with a red felt cloth under a big red paper parasol, a tea tray waiting on it."""
    k.reset()
    kt = DKit(341)
    wo.felt_bench(kt, (0, 0, 0), length=1.5)
    wo.parasol(kt, (0.55, 0.42, 0), tilt=(0.1, -0.08, 0))
    wo.tea_tray(kt, (-0.38, 0.0, 0.465), cups=2)
    return "bench_shogi_red_a"


def koi(kt, loc, yaw, colour, patch=None, s=1.0):
    x, y, z = loc
    with placed((x, y, z), yaw):
        body = k.mat("Koi" + str(colour), colour)
        k.blob("Koi", (0.24 * s, 0.085 * s, 0.04), (0, 0, 0), body, subdiv=1)
        if patch:
            k.blob("KoiPatch", (0.1 * s, 0.07 * s, 0.03), (0.04 * s, 0, 0.01), k.mat("Koi" + str(patch), patch), subdiv=1)
        star_disc("KoiTail", 3, 0.07 * s, 0.03 * s, 0.012, (-0.14 * s, 0, 0), (0, 0, math.pi), body)
        for side in (-1, 1):
            k.box("Fin", (0.05 * s, 0.05 * s, 0.008), (0.03 * s, side * 0.06 * s, -0.005), body, bevel=0, rot=(0, 0, side * 0.6))


def koi_pond_a():
    """A small round koi pond: a ring of rounded stones, blue-teal water deepening to the middle, five koi, lily pads,
    an iris and grass at the rim."""
    k.reset()
    kt = DKit(342)
    rnd = random.Random(342)
    k.cyl("Water", 1.02, 0.03, (0, 0, 0.035), kt.water, verts=24)
    k.cyl("WaterMid", 0.78, 0.03, (0, 0, 0.037), k.mat("WaterMid", (0.35, 0.59, 0.65)), verts=20)
    k.cyl("WaterDeep", 0.48, 0.03, (0, 0, 0.039), kt.water_deep, verts=16)
    mats = k.tones("RimStone", wo.STONE, n=4, spread=0.12)
    for i in range(16):
        a = 2 * math.pi * i / 16 + rnd.uniform(-0.05, 0.05)
        r = 1.08 + rnd.uniform(-0.03, 0.03)
        pebble("RimStone", (0.38, 0.3, 0.2 + rnd.uniform(0, 0.06)), (math.cos(a) * r, math.sin(a) * r, 0.07), mats[i % 4], yaw=a + math.pi / 2)
    fish = (((0.3, 0.1), 0.4, (0.96, 0.52, 0.22), (0.98, 0.95, 0.90)), ((-0.25, 0.3), 2.5, (0.98, 0.95, 0.90), (0.92, 0.36, 0.22)),
            ((-0.1, -0.35), -0.6, (0.94, 0.44, 0.20), None), ((0.45, -0.3), 1.9, (0.98, 0.82, 0.40), None),
            ((-0.5, -0.05), -1.4, (0.96, 0.52, 0.22), (0.30, 0.28, 0.27)))
    for (x, y), yaw, col, patch in fish:
        koi(kt, (x, y, 0.06), yaw, col, patch, s=rnd.uniform(0.9, 1.1))
    greens = [k.mat("LilyPad", (0.46, 0.64, 0.36)), k.mat("LilyPad2", (0.54, 0.70, 0.40))]
    for i, (x, y, r) in enumerate(((0.55, 0.45, 0.16), (0.7, 0.2, 0.12), (-0.6, -0.5, 0.14))):
        pad("LilyPad", r, (x, y, 0.056), greens[i % 2], yaw=rnd.uniform(0, 6.28), thick=0.012)
    k.blob("LilyFlower", (0.08, 0.08, 0.05), (0.55, 0.45, 0.085), k.mat("LilyFlower", (0.98, 0.90, 0.92)), subdiv=1)
    k.card("Iris", "flower_iris", (0.42, 0.55), (-0.85, 0.75, 0.32), (math.pi / 2, 0, -0.7), shadow=False)
    k.card("Iris", "flower_iris", (0.42, 0.55), (-0.85, 0.75, 0.32), (math.pi / 2, 0, 0.9), shadow=False)
    for a in (0.4, 2.4, 4.4):
        tuft("Grass", "grass_tuft", (0.3, 0.22), (math.cos(a) * 1.2, math.sin(a) * 1.2, 0.0), yaw=a)
    return "koi_pond_a"


def stepping_stones_a():
    """A gently curving line of five flat stepping stones (tobi-ishi) with grass tufts between them."""
    k.reset()
    kt = DKit(343)
    rnd = random.Random(343)
    mats = k.tones("StepStone", wo.STONE, n=3, spread=0.08)
    for i in range(5):
        t = i / 4
        x, y = -1.1 + 2.2 * t, 0.28 * math.sin(math.pi * (t * 1.6 - 0.3))
        r = rnd.uniform(0.24, 0.3)
        pts = []
        for j in range(10):
            a = 2 * math.pi * j / 10
            rr = r * rnd.uniform(0.86, 1.08)
            pts.append((x + math.cos(a) * rr * 1.1, y + math.sin(a) * rr * 0.9))
        poly_slab("Stone", pts, -0.02, 0.05 + rnd.uniform(-0.005, 0.005), mats[i % 3], bevel=0.018)
    for i in range(4):
        t = (i + 0.5) / 4
        x, y = -1.1 + 2.2 * t, 0.28 * math.sin(math.pi * (t * 1.6 - 0.3))
        side = 1 if i % 2 else -1
        tuft("Grass", "grass_tuft", (0.24, 0.16), (x, y + side * 0.3, 0.0), yaw=i)
    return "stepping_stones_a"


def tsukubai_a():
    """A stone water basin (tsukubai): a round basin with still water, a bamboo pipe trickling into it, a ladle on its
    rim, a front stone and side stones on a bed of dark pebbles, a fern behind."""
    k.reset()
    kt = DKit(344)
    rnd = random.Random(344)
    k.cyl("PebbleBed", 0.78, 0.03, (0, 0, 0.015), k.mat("Pebbles", (0.50, 0.50, 0.50)), verts=18)
    for i in range(10):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.45, 0.72)
        pebble("Pebble", (0.07, 0.06, 0.05), (math.cos(a) * r, math.sin(a) * r, 0.03), kt.stones[i % 3])
    basin = k.mat("Basin", (0.70, 0.68, 0.62))
    k.lathe("Basin", [(0, 0), (0.27, 0), (0.31, 0.12), (0.3, 0.36), (0.27, 0.42), (0.19, 0.42), (0.17, 0.34), (0, 0.33)], (0, 0.05, 0), basin, verts=16)
    k.cyl("Water", 0.18, 0.01, (0, 0.05, 0.38), kt.water_deep, verts=12)
    k.blob("BasinMoss", (0.26, 0.2, 0.06), (0.15, 0.2, 0.36), kt.moss, subdiv=1)
    ecyl("SpoutPost", 0.05, 0.8, (0.52, 0.32, 0.4), kt.bam_green, verts=8)
    k.cyl("SpoutPostTop", 0.052, 0.02, (0.52, 0.32, 0.8), kt.bam_node, verts=8)
    wo.limb("Spout", (0.52, 0.32, 0.7), (0.12, 0.12, 0.6), 0.032, 0.03, kt.bam_green)
    wo.limb("Trickle", (0.11, 0.115, 0.59), (0.06, 0.08, 0.385), 0.012, 0.016, k.mat("Trickle", (0.78, 0.90, 0.94)))
    wo.limb("LadleHandle", (-0.25, -0.12, 0.44), (0.18, 0.02, 0.45), 0.012, 0.012, kt.bam)
    k.lathe("LadleCup", [(0, 0), (0.05, 0), (0.055, 0.06), (0, 0.06)], (-0.28, -0.13, 0.42), kt.light, verts=10)
    k.box("FrontStone", (0.5, 0.32, 0.12), (0, -0.55, 0.06), kt.stone, bevel=0.04, segments=2)
    pebble("SideStone", (0.32, 0.28, 0.3), (-0.55, 0.1, 0.12), kt.stone_dark, yaw=0.4)
    pebble("SideStone", (0.3, 0.26, 0.22), (0.5, -0.32, 0.09), kt.stones[1], yaw=1.0)
    tuft("Fern", "fern_a", (0.5, 0.42), (-0.4, 0.45, 0.02), yaw=0.4)
    tuft("Fern", "fern_a", (0.42, 0.36), (0.3, 0.55, 0.02), yaw=1.2)
    return "tsukubai_a"


def maneki_signboard_a():
    """A standing A-frame menu board, blank: two framed slate boards leaning together under a little roof."""
    k.reset()
    kt = DKit(345)
    slate = k.mat("Slate", (0.26, 0.31, 0.28))
    tilt = 0.2
    for side in (-1, 1):
        with xform(Matrix.Translation((0, side * 0.19, 0.0)) @ Matrix.Rotation(side * tilt, 4, "X")):
            for x in (-0.3, 0.3):
                ebox("Leg", (0.06, 0.05, 1.0), (x, 0, 0.5), kt.wood, bevel=0.012, segments=2)
            for z in (0.28, 0.98):
                ebox("Rail", (0.66, 0.05, 0.06), (0, 0, z), kt.wood, bevel=0.012, segments=2)
            k.box("Board", (0.54, 0.03, 0.66), (0, 0, 0.63), slate, bevel=0.008, segments=1)
            k.box("Trim", (0.5, 0.032, 0.02), (0, 0, 0.92), kt.vermilion, bevel=0)
    k.prism("Roof", [(-0.2, 0.0), (0.2, 0.0), (0.0, 0.12)], 0.8, (0, 0, 1.03), kt.dark, bevel=0.02)
    k.box("Shelf", (0.6, 0.36, 0.03), (0, 0, 0.27), kt.light, bevel=0.01, segments=1)
    return "maneki_signboard_a"


def daruma(kt, loc, s, colour, face):
    x, y, z = loc
    body = k.mat("Daruma" + str(colour), colour)
    k.lathe("Daruma", [(0, 0), (0.08 * s, 0), (0.12 * s, 0.05 * s), (0.13 * s, 0.12 * s), (0.11 * s, 0.2 * s), (0.06 * s, 0.25 * s),
                       (0, 0.265 * s)], (x, y, z), body, verts=9)
    k.blob("DarumaFace", (0.13 * s, 0.05 * s, 0.1 * s), (x, y - 0.1 * s, z + 0.16 * s), face, subdiv=1)
    for dx in (-0.03, 0.03):
        k.box("Brow", (0.035 * s, 0.01, 0.012 * s), (x + dx * s, y - 0.125 * s, z + 0.19 * s), kt.black, bevel=0, rot=(0, dx * 8, 0))
    k.cyl("Belly", 0.028 * s, 0.01, (x, y - 0.12 * s, z + 0.075 * s), kt.gold, verts=8, rot=(math.pi / 2 - 0.3, 0, 0))


def daruma_stand_a():
    """A stepped wooden shelf of good-luck daruma, big to small, red with a white and a gold one, under a small board
    roof."""
    k.reset()
    kt = DKit(346)
    face = k.mat("DarumaFace", (0.98, 0.93, 0.84))
    steps = ((0.3, -0.2), (0.55, 0.0), (0.8, 0.2))
    for h, y in steps:
        k.box("Step", (1.0, 0.22, 0.04), (0, y, h), kt.pale[int(h * 10) % 3], bevel=0)
        ebox("StepFront", (1.0, 0.03, 0.08), (0, y - 0.11, h - 0.05), kt.wood)
    for x in (-0.5, 0.5):
        k.prism("Side", [(-0.31, 0.0), (0.31, 0.0), (0.31, 0.82), (0.11, 0.82), (-0.09, 0.57), (-0.31, 0.32)], 0.04, (x, 0, 0), kt.wood, bevel=0.01)
        ebox("RoofPost", (0.06, 0.06, 1.3), (x, 0.28, 0.65), kt.dark, bevel=0.012)
    k.box("Back", (1.0, 0.03, 0.5), (0, 0.3, 0.9), kt.dark, bevel=0.008, segments=1)
    small_roof(kt, "Roof", 1.24, 0.8, 0.2, (0, 0.06, 1.3), mat=kt.wood, ridge_mat=kt.dark)
    red, white, gold = (0.84, 0.22, 0.18), (0.97, 0.94, 0.88), (0.94, 0.76, 0.34)
    rows = ((0.32, -0.2, 1.2, [red, red, white]), (0.57, 0.0, 1.0, [red, gold, red]), (0.82, 0.2, 0.8, [red, red, white, red]))
    for z, y, s, cols in rows:
        n = len(cols)
        for i, col in enumerate(cols):
            daruma(kt, (-0.4 + 0.8 * (i + 0.5) / n, y, z), s, col, face)
    return "daruma_stand_a"


def jizo_statue_a():
    """A small stone jizō in a red bib, under a little board roof on two posts; a cup of water, a pinwheel and a vase
    of chrysanthemums as offerings."""
    k.reset()
    kt = DKit(347)
    st = k.mat("JizoStone", (0.74, 0.72, 0.68))
    k.box("Base", (0.46, 0.4, 0.16), (0, 0, 0.08), kt.stone_dark, bevel=0.03, segments=2)
    k.lathe("Body", [(0, 0), (0.15, 0), (0.16, 0.12), (0.14, 0.32), (0.1, 0.42), (0.06, 0.45), (0, 0.45)], (0, 0, 0.16), st, verts=14)
    k.lathe("Head", [(0, 0), (0.06, 0.005), (0.1, 0.05), (0.11, 0.1), (0.09, 0.16), (0.05, 0.195), (0, 0.205)], (0, 0, 0.58), st, verts=14)
    for dx in (-0.035, 0.035):
        k.box("Eye", (0.03, 0.01, 0.007), (dx, -0.107, 0.69), k.mat("EyeLine", (0.40, 0.38, 0.36)), bevel=0)
    k.lathe("Bib", [(0, 0), (0.17, 0), (0.15, 0.06), (0.1, 0.13), (0.07, 0.16), (0, 0.16)], (0, -0.01, 0.43), kt.red, verts=14)
    k.blob("Hands", (0.08, 0.06, 0.08), (0, -0.14, 0.38), st, subdiv=1)
    for x in (-0.32, 0.32):
        ebox("Post", (0.07, 0.07, 1.12), (x, 0.16, 0.56), kt.dark, bevel=0.012)
    small_roof(kt, "Roof", 0.9, 0.78, 0.2, (0, 0.06, 1.1), mat=kt.wood, ridge_mat=kt.dark)
    k.lathe("Cup", [(0, 0), (0.03, 0), (0.04, 0.05), (0, 0.05)], (0.15, -0.14, 0.16), kt.cream, verts=8)
    k.cyl("Vase", 0.03, 0.14, (-0.16, -0.12, 0.23), kt.bam_green, verts=8)
    tuft("Kiku", "flower_kiku", (0.2, 0.22), (-0.16, -0.12, 0.26), yaw=0.3)
    k.cyl("PinwheelStick", 0.006, 0.4, (0.32, -0.22, 0.2), kt.light, verts=4)
    k.card("Pinwheel", "pinwheel", (0.16, 0.16), (0.32, -0.225, 0.42), (math.pi / 2, 0, 0.2), shadow=False)
    return "jizo_statue_a"


def shrine_mini_a():
    """A roadside shrine (hokora): a little wooden house with a lattice door on a stone pedestal, a copper-green
    gable roof with crossed chigi and ridge logs, a straw rope with paper streamers, an offering ledge."""
    k.reset()
    kt = DKit(348)
    k.box("Pedestal", (0.66, 0.56, 0.32), (0, 0, 0.16), kt.stone, bevel=0.04, segments=2)
    k.box("Pedestal2", (0.54, 0.46, 0.1), (0, 0, 0.37), kt.stone_dark, bevel=0.025, segments=2)
    k.box("Floor", (0.5, 0.42, 0.05), (0, 0, 0.445), kt.dark, bevel=0.012, segments=1)
    k.box("House", (0.4, 0.32, 0.36), (0, 0.02, 0.65), kt.wood, bevel=0.015, segments=2)
    for x in (-0.21, 0.21):
        for y in (-0.15, 0.19):
            ebox("Pillar", (0.05, 0.05, 0.4), (x, y, 0.66), kt.dark, bevel=0.008)
    k.box("Door", (0.28, 0.02, 0.28), (0, -0.145, 0.64), kt.lit if hasattr(kt, "lit") else kt.shoji, bevel=0)
    for i in range(5):
        ebox("DoorBar", (0.02, 0.02, 0.28), (-0.12 + 0.06 * i, -0.16, 0.64), kt.dark)
    ebox("DoorRail", (0.3, 0.025, 0.025), (0, -0.165, 0.7), kt.dark)
    roof = k.mat("CopperRoof", COPPER_GREEN)
    s = math.atan2(0.2, 0.25)
    length = 0.4 / math.cos(s)
    for side in (-1, 1):
        k.box("RoofSlab", (0.62, length, 0.05), (0, 0.02 + side * 0.17, 0.92), roof, bevel=0.012, rot=(-side * s, 0, 0), segments=2)
    k.box("Ridge", (0.66, 0.08, 0.06), (0, 0.02, 1.04), roof, bevel=0.015, segments=1)
    for x in (-0.33, 0.33):
        for side in (-1, 1):
            ebox("Chigi", (0.03, 0.03, 0.26), (x, 0.02 + side * 0.06, 1.1), kt.dark, rot=(side * 0.6, 0, 0))
    for x in (-0.15, 0.0, 0.15):
        k.cyl("Katsuogi", 0.03, 0.12, (x, 0.02, 1.09), kt.gold, verts=8, rot=(math.pi / 2, 0, 0))
    wo.rope("Shimenawa", (-0.27, -0.2, 0.82), (0.27, -0.2, 0.82), r=0.025, mat=kt.straw[1], sag=0.04, n=6)
    for x in (-0.12, 0.12):
        for i in range(3):
            k.box("Shide", (0.05, 0.008, 0.05), (x + (0.025 if i % 2 else 0), -0.205, 0.77 - i * 0.05), kt.paper_white, bevel=0)
    k.box("Ledge", (0.4, 0.14, 0.03), (0, -0.35, 0.3), kt.light, bevel=0.008, segments=1)
    for x in (-0.15, 0.15):
        ebox("LedgeLeg", (0.04, 0.04, 0.3), (x, -0.35, 0.15), kt.dark)
    k.lathe("Cup", [(0, 0), (0.03, 0), (0.04, 0.05), (0, 0.05)], (0.08, -0.35, 0.315), kt.cream, verts=8)
    k.blob("Mochi", (0.07, 0.07, 0.05), (-0.08, -0.35, 0.335), kt.cream, subdiv=1)
    return "shrine_mini_a"


# --- ground tiles (2 x 2 m, tile in a grid) ----------------------------------------------------------------------

def base_slab(mat, top=0.03):
    k.box("Base", (2.0, 2.0, top), (0, 0, top / 2), mat, bevel=0.01, segments=2)


def tile_stone_a():
    """Irregular flagstones in grey-beige tones with grout between them; the stones on the edges end straight so
    tiles meet seamlessly."""
    k.reset()
    rnd = random.Random(351)
    base_slab(k.mat("Grout", (0.56, 0.52, 0.46)))
    mats = k.tones("Flag", (0.80, 0.77, 0.70), n=4, spread=0.12)
    n = 4
    grid = [[Vector((-1 + 2 * i / n, -1 + 2 * j / n)) for j in range(n + 1)] for i in range(n + 1)]
    for i in range(1, n):
        for j in range(1, n):
            grid[i][j] += Vector((rnd.uniform(-0.14, 0.14), rnd.uniform(-0.14, 0.14)))
    for i in range(n):
        for j in range(n):
            quad = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
            mid = sum(quad, Vector((0, 0))) / 4
            pts = [tuple(mid + (p - mid) * 1.0 - (p - mid).normalized() * 0.035) for p in quad]
            # a fifth point on a random side so the stones are not all four-sided
            side = rnd.randrange(4)
            a, b = Vector(pts[side]), Vector(pts[(side + 1) % 4])
            m = (a + b) / 2 + (mid - (a + b) / 2).normalized() * rnd.uniform(-0.03, 0.04)
            on_edge = all(abs(c) > 0.999 - 0.04 for c in (a.x, b.x)) or all(abs(c) > 0.999 - 0.04 for c in (a.y, b.y))
            if not on_edge:
                pts.insert(side + 1, tuple(m))
            poly_slab("Flag", pts, 0.02, 0.05 + rnd.uniform(-0.004, 0.004), mats[rnd.randrange(4)], bevel=0.012)
    return "tile_stone_a"


def tile_brick_a():
    """Warm red-brown bricks in running bond, rows along X, half bricks at the ends of every other row."""
    k.reset()
    rnd = random.Random(352)
    base_slab(k.mat("Mortar", (0.74, 0.66, 0.56)), top=0.025)
    mats = k.tones("Brick", (0.74, 0.42, 0.32), n=4, spread=0.12)
    rows, length = 16, 0.25
    h = 2.0 / rows
    for r in range(rows):
        y = -1 + h * (r + 0.5)
        x = -1.0
        edges = [-1.0] + ([-1.0 + length / 2] if r % 2 else []) + []
        while edges[-1] + length < 1.0 + 1e-6:
            edges.append(edges[-1] + length)
        if edges[-1] < 1.0 - 1e-6:
            edges.append(1.0)
        for a, b in zip(edges, edges[1:]):
            k.box("Brick", (b - a - 0.018, h - 0.018, 0.028 + rnd.uniform(0, 0.006)), ((a + b) / 2, y, 0.025 + 0.015),
                  mats[rnd.randrange(4)], bevel=0)
    return "tile_brick_a"


def tile_cobble_a():
    """Rounded grey and warm cobbles set in a 7 x 7 grid with a little jitter, in sandy joints."""
    k.reset()
    rnd = random.Random(353)
    base_slab(k.mat("CobbleSand", (0.66, 0.60, 0.50)), top=0.02)
    mats = k.tones("Cobble", (0.72, 0.70, 0.66), n=3, spread=0.12) + k.tones("CobbleWarm", (0.76, 0.66, 0.56), n=2, spread=0.08)
    n = 7
    p = 2.0 / n
    for i in range(n):
        for j in range(n):
            sx, sy = p * rnd.uniform(0.86, 0.94), p * rnd.uniform(0.86, 0.94)
            x = -1 + p * (i + 0.5) + rnd.uniform(-1, 1) * (p - sx) / 2
            y = -1 + p * (j + 0.5) + rnd.uniform(-1, 1) * (p - sy) / 2
            k.blob("Cobble", (sx, sy, 0.1), (x, y, 0.015), mats[rnd.randrange(5)], subdiv=1)
    return "tile_cobble_a"


def tile_grass_a():
    """Soft green grass with tufts and a few little meadow flowers."""
    k.reset()
    rnd = random.Random(354)
    base_slab(k.mat("GrassGround", GRASS), top=0.03)
    for i in range(5):  # soft patches of lighter and darker grass, kept inside the tile
        cx, cy, r = rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), rnd.uniform(0.18, 0.3)
        pts = [(cx + math.cos(a) * r * rnd.uniform(0.8, 1.15), cy + math.sin(a) * r * rnd.uniform(0.8, 1.15) * 0.8)
               for a in [2 * math.pi * j / 9 for j in range(9)]]
        poly_slab("Patch", pts, 0.02, 0.032, k.mat(f"GrassPatch{i % 2}", (0.60, 0.72, 0.40) if i % 2 else (0.46, 0.60, 0.32)))
    for i in range(26):
        x, y = rnd.uniform(-0.82, 0.82), rnd.uniform(-0.82, 0.82)
        tex = "meadow_a" if i % 3 == 0 else "grass_tuft"
        s = rnd.uniform(0.24, 0.34)
        tuft("Tuft", tex, (s, s * 0.75), (x, y, 0.03), yaw=rnd.uniform(0, 3))
    return "tile_grass_a"


def tile_wood_a():
    """A wooden deck: ten boards running along X on a dark under-floor, some rows joined part way, joints and ends
    on the tile's edges."""
    k.reset()
    rnd = random.Random(355)
    base_slab(k.mat("DeckUnder", (0.34, 0.26, 0.20)), top=0.01)
    mats = k.tones("Deck", wo.WOOD, n=4, spread=0.1, grain=True)
    n = 10
    w = 2.0 / n
    for r in range(n):
        y = -1 + w * (r + 0.5)
        cut = [(-1.0, 1.0)] if r % 3 == 0 else ([(-1.0, -0.2), (-0.2, 1.0)] if r % 3 == 1 else [(-1.0, 0.4), (0.4, 1.0)])
        for a, b in cut:
            k.box("Board", (b - a - 0.012, w - 0.016, 0.04), ((a + b) / 2, y, 0.01 + 0.02), mats[rnd.randrange(4)], bevel=0.006, segments=1)
    return "tile_wood_a"


def tile_gravel_a():
    """Raked gravel (karesansui): pale grey gravel combed into straight ridges along X, a few small pebbles."""
    k.reset()
    rnd = random.Random(356)
    base_slab(k.mat("Gravel", (0.70, 0.68, 0.63)), top=0.03)
    ridge = k.mat("GravelRidge", (0.84, 0.82, 0.76))
    for j in range(20):
        y = -0.95 + 0.1 * j
        rod_x("Ridge", 0.032, -1.0, 1.0, y, 0.03, ridge, verts=6)
    for i in range(6):
        pebble("Pebble", (0.12, 0.1, 0.07), (rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), 0.05), k.mat("GravelPebble", (0.56, 0.54, 0.50)),
               yaw=rnd.uniform(0, 3))
    return "tile_gravel_a"


# --- D169: the realistic plants (the trees' way: twigs and single painted leaves and flowers) -------------------------

FLOWER_SHADE = ((0.5, 0.5, 0.5), (0.7, 0.7, 0.7), (0.88, 0.88, 0.88), (1.0, 1.0, 1.0))  # (full-colour flowers: shade only)
REAL_PLANTS = {"hedge_box_a", "flowerbed_a", "hydrangea_bush_a", "azalea_bush_a", "flowerbed_b", "grass_tall_a", "pot_plant_b",
               "pot_cluster_a", "fern_clump_a", "flower_clump_a", "farm_cosmos"}  # (exported with their vertex colours)


def _shell_twigs(rnd, n, centre, radii, inner=0.65, min_z=0.04, upper=True):
    """Short twigs from inside an ellipsoid out to its surface (a clipped shape's leaves), none below min_z."""
    out = []
    c = Vector(centre)
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        z = rnd.uniform(-0.35 if upper else -1.0, 1.0)
        rr = math.sqrt(max(0.0, 1 - z * z))
        d = Vector((math.cos(a) * rr, math.sin(a) * rr, z))
        surf = c + Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2]))
        if surf.z < min_z:
            continue
        ins = c + (surf - c) * inner
        out.append((ins, ins.lerp(surf, 0.5), surf))
    return out


def _head_twigs(tip, rnd, n=7, length=0.07):
    """A flower head's florets: short twigs fanning out from a twig tip."""
    out = []
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        z = rnd.uniform(-0.2, 1.0)
        rr = math.sqrt(max(0.0, 1 - z * z))
        e = tip + Vector((math.cos(a) * rr, math.sin(a) * rr, z)) * length
        out.append((tip, tip.lerp(e, 0.5), e))
    return out


def _stem(name, base, top, r, mat, bend=0.05, rnd=None):
    mid = Vector(base).lerp(Vector(top), 0.5) + Vector((rnd.uniform(-bend, bend), rnd.uniform(-bend, bend), 0)) if rnd else Vector(base).lerp(Vector(top), 0.5)
    st.tube(name, [tuple(base), tuple(mid), tuple(top)], [r, r * 0.85, r * 0.7], mat, ring=4, per=2)
    return (Vector(base), mid, Vector(top))


def hedge_box_a():
    """A clipped hedge module (D169, realistic): a long rounded dark core under hundreds of small single leaves on
    short twigs, sunny on top and the lit side, deep in its hollows; leaves on its ends too."""
    k.reset()
    kt = DKit(306)
    rnd = random.Random(306)
    prof = []
    for i in range(18):
        a = -math.pi / 2 + 2 * math.pi * i / 18
        c, s_ = math.cos(a), math.sin(a)
        y = 0.24 * math.copysign(abs(c) ** 0.6, c)
        z = 0.38 + 0.3 * math.copysign(abs(s_) ** 0.6, s_)
        prof.append((y, max(0.0, z)))
    k.prism("Hedge", prof, 1.96, (0, 0, 0), k.mat("HedgeCore", (0.12, 0.22, 0.1)), bevel=0)
    for seg in range(8):
        x0 = -1.0 + seg * 0.25
        tw = []
        for _ in range(70):
            x = x0 + rnd.uniform(0, 0.25)
            a = rnd.uniform(-math.pi * 0.62, math.pi * 0.62)
            surf = Vector((x, 0.27 * math.sin(a), 0.38 + 0.34 * math.cos(a)))
            ins = Vector((x, 0.12 * math.sin(a), 0.38 + 0.16 * math.cos(a)))
            tw.append((ins, ins.lerp(surf, 0.5), surf))
        if seg in (0, 7):
            sx = -1.0 if seg == 0 else 1.0
            for _ in range(14):
                surf = Vector((sx * 1.0, rnd.uniform(-0.22, 0.22), rnd.uniform(0.1, 0.68)))
                ins = Vector((sx * 0.86, surf.y * 0.5, 0.38 + (surf.z - 0.38) * 0.5))
                tw.append((ins, ins.lerp(surf, 0.5), surf))
        st.leaves(f"HedgeLeaves{seg}", tw, st.DEEP_GREEN, rnd, 6, 0.09, cells=(0, 1, 1, 2), droop=0.1,
                  frame=(Vector((x0 + 0.125, 0, 0.36)), 0.42))
    return st.finish("hedge_box_a", OUT)[0]


def hydrangea_bush_a():
    """A round hydrangea bush (ajisai, D169 realistic): short stems branching into twigs of broad leaves, round heads
    of small four-petal florets at the twig tips, blue and lilac."""
    k.reset()
    rnd = random.Random(317)
    bark = k.mat("Stem", (0.42, 0.40, 0.28))
    st.trunk([(0, 0, 0), (0.02, 0, 0.1), (0, 0, 0.18)], [0.035, 0.03, 0.025], bark, rnd, roots=0, flare=0.0)
    k.blob("BushCore", (0.62, 0.6, 0.4), (0, 0, 0.36), k.mat("BushCore", (0.12, 0.22, 0.12)), subdiv=2)
    tw = st.real_branches(rnd, Vector((0, 0, 0.16)), limbs=7, reach=0.3, tilt=(0.45, 1.05), sub=(2, 3), r0=0.02)
    st.leaves("HydrangeaLeaves", tw, st.GREEN, rnd, 7, 0.13, cells=(0, 1, 2, 2), droop=0.35)
    centre, _ = st.crown_frame(tw)
    tips = sorted((t[2] for t in tw), key=lambda p: -((p - centre).length + 0.6 * p.z))[:26]
    blue, lilac = [], []
    for i, p in enumerate(tips):
        (blue if i % 3 else lilac).extend(_head_twigs(p + (p - centre).normalized() * 0.06, rnd, 12, 0.11))
    st.leaves("HydrangeaBlue", blue, FLOWER_SHADE, rnd, 3, 0.085, "leafatlas_hydrangea", (0, 0, 2), droop=-0.4, lift=0.15)
    st.leaves("HydrangeaLilac", lilac, FLOWER_SHADE, rnd, 3, 0.085, "leafatlas_hydrangea", (1, 1, 3), droop=-0.4, lift=0.15)
    return st.finish("hydrangea_bush_a", OUT)[0]


def azalea_bush_a():
    """A clipped azalea dome (tsutsuji, D169 realistic): small glossy leaves all over a rounded dome, covered in pink
    five-petal flowers with freckled throats."""
    k.reset()
    rnd = random.Random(318)
    k.blob("BushCore", (0.9, 0.86, 0.6), (0, 0, 0.32), k.mat("BushCore", (0.12, 0.22, 0.12)), subdiv=2)
    tw = _shell_twigs(rnd, 260, (0, 0, 0.3), (0.52, 0.5, 0.4))
    st.leaves("AzaleaLeaves", tw, st.DEEP_GREEN, rnd, 5, 0.06, cells=(1, 1, 0), droop=0.0, frame=(Vector((0, 0, 0.3)), 0.55))
    fl = [t for t in tw if rnd.random() < 0.7]
    st.leaves("AzaleaFlowers", fl, FLOWER_SHADE, rnd, 1, 0.1, "leafatlas_azalea", (0, 1, 2, 3), droop=-0.5,
              along=(0.92, 1.0), lift=0.2, frame=(Vector((0, 0, 0.3)), 0.55))
    return st.finish("azalea_bush_a", OUT)[0]


def flowerbed_a():
    """A flower bed edged with round stones (D169 realistic): tall pink and white cosmos on thin stems with feathery
    leaves at the back, two small hydrangea heads in the middle, purple iris with sword leaves at the front."""
    k.reset()
    kt = DKit(311)
    rnd = random.Random(311)
    k.box("Soil", (1.5, 0.8, 0.12), (0, 0, 0.06), kt.soil, bevel=0.03, segments=2)
    stone_ring_rect(kt, 1.6, 0.9, rnd)
    stem = k.mat("Stem", (0.36, 0.52, 0.24))
    cos_stems, cos_leaf = [], []
    for cx in (-0.48, 0.02, 0.5):
        for j in range(10):
            base = Vector((cx + rnd.uniform(-0.12, 0.12), 0.2 + rnd.uniform(-0.08, 0.08), 0.12))
            top = base + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.06, 0.06), rnd.uniform(0.45, 0.72)))
            t = _stem("CosmosStem", base, top, 0.008, stem, 0.06, rnd)
            cos_stems.append(t)
            cos_leaf.append((t[0], t[0].lerp(t[2], 0.3), t[0].lerp(t[2], 0.6)))
    st.leaves("CosmosLeaves", cos_leaf, st.GREEN, rnd, 6, 0.12, "leafatlas_needle", (0, 1, 2, 3), droop=-0.3, frame=(Vector((0, 0.2, 0.4)), 0.6))
    st.leaves("Cosmos", cos_stems, FLOWER_SHADE, rnd, 1, 0.14, "leafatlas_cosmos", (0, 0, 1, 2, 3), droop=-0.7,
              along=(0.97, 1.0), lift=0.2, frame=(Vector((0, 0.2, 0.4)), 0.6))
    hy_leaf, hy_head = [], []
    for cx in (-0.3, 0.32):
        for j in range(4):
            base = Vector((cx + rnd.uniform(-0.08, 0.08), rnd.uniform(-0.06, 0.06), 0.12))
            top = base + Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.1, 0.1), rnd.uniform(0.2, 0.32)))
            t = _stem("HyStem", base, top, 0.01, stem, 0.04, rnd)
            hy_leaf.append(t)
        hy_head += _head_twigs(Vector((cx, 0.0, 0.42)), rnd, 16, 0.1)
    st.leaves("HyLeaves", hy_leaf, st.GREEN, rnd, 6, 0.12, cells=(0, 2), droop=0.3, frame=(Vector((0, 0, 0.25)), 0.5))
    st.leaves("HyHeads", hy_head, FLOWER_SHADE, rnd, 3, 0.08, "leafatlas_hydrangea", (0, 1, 2, 3), droop=-0.4, lift=0.2)
    ir_leaf, ir_flower = [], []
    for cx in (-0.55, -0.05, 0.25, 0.58):
        base = Vector((cx, -0.24, 0.12))
        for j in range(7):
            ir_leaf.append((base, base + Vector((0, 0, 0.04)), base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.03, 0.03), 0.08))))
        for j in range(2):
            top = base + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.03, 0.03), rnd.uniform(0.34, 0.48)))
            ir_flower.append(_stem("IrisStem", base, top, 0.007, stem, 0.02, rnd))
    st.leaves("IrisLeaves", ir_leaf, FLOWER_SHADE, rnd, 3, 0.22, "leafatlas_iris", (2, 3), droop=-1.4, along=(0.0, 0.3),
              frame=(Vector((0, -0.24, 0.3)), 0.6))
    st.leaves("Iris", ir_flower, FLOWER_SHADE, rnd, 1, 0.16, "leafatlas_iris", (0, 1), droop=-0.6, along=(0.97, 1.0), lift=0.2,
              frame=(Vector((0, -0.24, 0.3)), 0.6))
    return st.finish("flowerbed_a", OUT)[0]


def _fern_fronds(rnd, centre, n, reach=(0.3, 0.5), lift=0.0):
    """Fern fronds round a crown: narrow leaflets along arching midribs (pot_plant_b's, D193), each its own length."""
    fronds = []
    for i in range(n):
        a = i * math.tau / n + rnd.uniform(-0.25, 0.25)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        ln = rnd.uniform(*reach)
        base = Vector(centre) + Vector((0, 0, lift))
        rise = rnd.uniform(0.35, 0.55)
        fronds.append((base, base + out * ln * 0.4 + Vector((0, 0, ln * rise)), base + out * ln + Vector((0, 0, ln * rise * 0.3))))
        st.tube("FernRib", [tuple(t) for t in fronds[-1]], [0.004, 0.003, 0.0015], k.mat("FernRib", (0.32, 0.46, 0.20)), ring=4, per=3)
    return fronds


def fern_clump_a():
    """D202 (the owner: "objects still flat… redraw all of them like the trees, crops, fish pond"): a free-standing
    fern clump for the edges of buildings and paths, in place of the old flat fern card: fourteen arching fronds of
    narrow leaflets from one crown, the young ones shorter and lighter."""
    k.reset()
    rnd = random.Random(331)
    fronds = _fern_fronds(rnd, (0, 0, 0.02), 18, (0.28, 0.52))
    young = _fern_fronds(rnd, (0, 0, 0.02), 6, (0.14, 0.24))
    st.leaves("FernLeaflets", fronds, st.GREEN, rnd, 26, 0.042, "leafatlas_willow", (0, 3), droop=0.5, along=(0.12, 1.0),
              frame=(Vector((0, 0, 0.2)), 0.5))
    st.leaves("FernYoung", young, st.GREEN, rnd, 16, 0.035, "leafatlas_willow",
              (0, 3), droop=0.3, along=(0.15, 1.0), frame=(Vector((0, 0, 0.15)), 0.4))
    return st.finish("fern_clump_a", OUT)[0]


def flower_clump_a():
    """D202: a free-standing clump of garden flowers in place of the old flat flower cards: pink and white cosmos on
    thin stems with feathery leaves, a few chrysanthemums, and purple iris with sword leaves, each flower its own
    height and stage."""
    k.reset()
    rnd = random.Random(332)
    stem = k.mat("Stem", (0.36, 0.52, 0.24))
    cos_stems, cos_leaf = [], []
    for j in range(9):
        base = Vector((rnd.uniform(-0.16, 0.16), rnd.uniform(-0.12, 0.12), 0.0))
        top = base + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.08, 0.08), rnd.uniform(0.32, 0.55)))
        t = _stem("CosmosStem", base, top, 0.007, stem, 0.06, rnd)
        cos_stems.append(t)
        cos_leaf.append((t[0], t[0].lerp(t[2], 0.3), t[0].lerp(t[2], 0.6)))
    st.leaves("CosmosLeaves", cos_leaf, st.GREEN, rnd, 6, 0.1, "leafatlas_needle", (0, 1, 2, 3), droop=-0.3, frame=(Vector((0, 0, 0.25)), 0.5))
    st.leaves("Cosmos", cos_stems, FLOWER_SHADE, rnd, 1, 0.12, "leafatlas_cosmos", (0, 0, 2, 3), droop=-0.7,
              along=(0.97, 1.0), lift=0.2, frame=(Vector((0, 0, 0.3)), 0.5))
    kiku = []
    for j in range(5):
        base = Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.14, -0.02), 0.0))
        top = base + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.05, 0.05), rnd.uniform(0.18, 0.3)))
        kiku.append(_stem("KikuStem", base, top, 0.008, stem, 0.03, rnd))
    st.leaves("KikuLeaves", kiku, st.GREEN, rnd, 4, 0.06, cells=(0, 2), droop=0.2, along=(0.1, 0.7), frame=(Vector((0, -0.08, 0.12)), 0.3))
    st.leaves("Kiku", kiku, FLOWER_SHADE, rnd, 1, 0.1, "leafatlas_cosmos", (1, 1), droop=-0.6, along=(0.97, 1.0), lift=0.2,
              frame=(Vector((0, -0.08, 0.2)), 0.3))
    ir_leaf, ir_flower = [], []
    for cx in (-0.14, 0.15):
        base = Vector((cx, 0.12, 0.0))
        for j in range(6):
            ir_leaf.append((base, base + Vector((0, 0, 0.04)), base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.03, 0.03), 0.08))))
        top = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.03, 0.03), rnd.uniform(0.32, 0.44)))
        ir_flower.append(_stem("IrisStem", base, top, 0.007, stem, 0.02, rnd))
    st.leaves("IrisLeaves", ir_leaf, FLOWER_SHADE, rnd, 3, 0.2, "leafatlas_iris", (2, 3), droop=-1.4, along=(0.0, 0.3),
              frame=(Vector((0, 0.12, 0.25)), 0.5))
    st.leaves("Iris", ir_flower, FLOWER_SHADE, rnd, 1, 0.15, "leafatlas_iris", (0, 1), droop=-0.6, along=(0.97, 1.0), lift=0.2,
              frame=(Vector((0, 0.12, 0.3)), 0.5))
    return st.finish("flower_clump_a", OUT)[0]


def farm_cosmos():
    """D202 (the owner's screenshot: flat paddle leaves under the flowers): the farm's patch of cosmos, real: some
    forty stems of different heights with feathery needle leaves, pink, white and deep-rose flowers, buds and a few
    fading ones, in a loose drift about a metre and a half across."""
    k.reset()
    rnd = random.Random(333)
    stem = k.mat("Stem", (0.36, 0.52, 0.24))
    stems, leaves = [], []
    for j in range(42):
        r = 0.72 * math.sqrt(rnd.random())
        a = rnd.uniform(0, math.tau)
        base = Vector((r * math.cos(a) * 1.1, r * math.sin(a) * 0.8, 0.0))
        h = rnd.uniform(0.45, 0.85) * (1.0 - 0.3 * r)
        top = base + Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.1, 0.1), h))
        t = _stem("CosmosStem", base, top, 0.008, stem, 0.07, rnd)
        stems.append(t)
        leaves.append((t[0], t[0].lerp(t[2], 0.3), t[0].lerp(t[2], 0.65)))
    st.leaves("CosmosLeaves", leaves, st.GREEN, rnd, 8, 0.13, "leafatlas_needle", (0, 1, 2, 3), droop=-0.3,
              frame=(Vector((0, 0, 0.35)), 0.9))
    st.leaves("Cosmos", stems, FLOWER_SHADE, rnd, 1, 0.15, "leafatlas_cosmos", (0, 0, 1, 2, 3), droop=-0.7,
              along=(0.97, 1.0), lift=0.2, frame=(Vector((0, 0, 0.5)), 0.9))
    return st.finish("farm_cosmos", OUT)[0]


# --- D509: decorations that float on the water (z=0 is the water surface) ------------------------------------------

def floating_lanterns_a():
    """Toro nagashi: three paper lanterns adrift, each a little wooden raft with a square paper box on it, its four
    sides glowing at night, a thin wooden frame at the corners and a dark lid."""
    k.reset()
    with xform(Matrix.Scale(2.0, 4)):  # (big enough to read from the game's camera)
        rnd = random.Random(911)
        wood = k.mat("RaftWood", (0.52, 0.38, 0.24), grain=True)
        frame = k.mat("LanternFrame", (0.30, 0.20, 0.13))
        papers = [k.mat("FloatPaper", c, glow=True) for c in ((0.99, 0.93, 0.80), (0.99, 0.86, 0.70), (0.98, 0.80, 0.72))]
        for i, (x, y, yaw) in enumerate(((-0.42, 0.18, 0.2), (0.38, 0.32, -0.35), (0.05, -0.38, 0.6))):
            with xform(Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(yaw, 4, "Z")):
                k.box("Raft", (0.34, 0.34, 0.05), (0, 0, 0.02), wood, bevel=0.012)
                k.box("Paper", (0.22, 0.22, 0.26), (0, 0, 0.18), papers[i % 3], bevel=0.006)
                for cx in (-0.11, 0.11):
                    for cy in (-0.11, 0.11):
                        k.box("Post", (0.02, 0.02, 0.28), (cx, cy, 0.18), frame, bevel=0.004)
                k.box("Lid", (0.26, 0.26, 0.025), (0, 0, 0.325), frame, bevel=0.008)
                k.cyl("Knob", 0.025, 0.03, (0, 0, 0.35), frame, verts=8)
    return "floating_lanterns_a"


def flower_raft_a():
    """Hanaikada: a small raft of bamboo poles lashed together, heaped with pink blossoms and a few camellias, petals
    drifting on the water round it."""
    k.reset()
    with xform(Matrix.Scale(1.6, 4)):  # (big enough to read from the game's camera)
        rnd = random.Random(927)
        bamboo = k.mat("RaftBamboo", (0.70, 0.66, 0.38))
        node = k.mat("RaftNode", (0.58, 0.54, 0.30))
        rope = k.mat("RaftRope", (0.80, 0.70, 0.52))
        for i in range(6):
            y = -0.36 + i * 0.145
            k.cyl("Pole", 0.065, 1.0, (0, y, 0.04), bamboo, verts=10, rot=(0, math.pi / 2, 0))
            for nx in (-0.25, 0.22):
                k.cyl("Node", 0.069, 0.03, (nx, y, 0.04), node, verts=10, rot=(0, math.pi / 2, 0))
        for rx in (-0.38, 0.38):
            k.box("Lash", (0.05, 0.92, 0.03), (rx, 0, 0.1), rope, bevel=0.01)
        pinks = [k.mat(f"Blossom{i}", c) for i, c in enumerate(((0.98, 0.76, 0.82), (0.99, 0.86, 0.90), (0.95, 0.66, 0.76)))]
        red = k.mat("Camellia", (0.86, 0.20, 0.24))
        yellow = k.mat("CamelliaHeart", (0.98, 0.84, 0.30))
        leaf = k.mat("RaftLeaf", (0.36, 0.52, 0.28))
        for i in range(10):  # (green leaves tucked under the heap)
            x, y = rnd.uniform(-0.4, 0.4), rnd.uniform(-0.34, 0.34)
            k.blob("Leaf", (0.12, 0.06, 0.02), (x, y, 0.11), leaf, rot=(0, 0, rnd.uniform(0, 3.1)), subdiv=1)
        for i in range(48):  # (a soft heap of blossoms, higher in the middle)
            x, y = rnd.uniform(-0.44, 0.44), rnd.uniform(-0.36, 0.36)
            h = 0.13 + 0.12 * max(0.0, 1.0 - (x * x / 0.2 + y * y / 0.14))
            k.blob("Bloom", (0.13, 0.13, 0.08), (x, y, h + rnd.uniform(0, 0.04)), pinks[i % 3], subdiv=1)
        for (x, y) in ((-0.22, 0.1), (0.16, -0.14), (0.3, 0.2), (-0.05, -0.02)):
            k.blob("CamelliaFlower", (0.16, 0.16, 0.08), (x, y, 0.27), red, subdiv=2)
            k.blob("Heart", (0.05, 0.05, 0.04), (x, y, 0.33), yellow, subdiv=1)
        for i in range(14):  # (petals adrift)
            a = rnd.uniform(0, math.tau)
            r = rnd.uniform(0.6, 0.85)
            k.blob("Petal", (0.04, 0.025, 0.006), (math.cos(a) * r, math.sin(a) * r * 0.9, 0.004), pinks[i % 3], rot=(0, 0, a), subdiv=1)
    return "flower_raft_a"


def water_torii_a():
    """A small vermilion torii standing in the water, as before a sea shrine: two round pillars with black feet, the
    curved top beam (kasagi) over a straight one (nuki), a little plaque between them."""
    k.reset()
    red = k.mat("ToriiRed", (0.84, 0.22, 0.14))
    black = k.mat("ToriiBlack", (0.12, 0.10, 0.10))
    gold = k.mat("ToriiPlaque", (0.30, 0.20, 0.12))
    for x in (-0.75, 0.75):
        k.cyl("Pillar", 0.09, 2.2, (x, 0, 1.1), red, verts=14)
        k.cyl("Foot", 0.12, 0.35, (x, 0, 0.12), black, verts=14)
    k.box("Nuki", (1.9, 0.12, 0.14), (0, 0, 1.65), red, bevel=0.02)
    k.box("Shimaki", (2.1, 0.22, 0.16), (0, 0, 2.18), red, bevel=0.03)
    k.box("KasagiRed", (2.3, 0.26, 0.12), (0, 0, 2.3), red, bevel=0.03)  # (the top beam: red, a black cap lifted at the ends)
    k.box("Kasagi", (1.6, 0.32, 0.1), (0, 0, 2.41), black, bevel=0.03)
    for side in (-1, 1):
        k.box("KasagiEnd", (0.62, 0.32, 0.1), (side * 1.02, 0, 2.45), black, bevel=0.03, rot=(0, -side * 0.16, 0))
    for x in (-0.75, 0.75):  # (stones round each foot, half in the water)
        k.blob("FootStone", (0.2, 0.16, 0.08), (x + 0.12, 0.08, 0.0), k.mat("FootRock", (0.46, 0.45, 0.42)), subdiv=2)
    k.box("Plaque", (0.26, 0.05, 0.34), (0, 0, 1.92), gold, bevel=0.02)
    return "water_torii_a"


def cave_a():
    """D514: a small cave in the mountain's rock, for animal traps: one big mossy rock mound with a dark arched mouth set
    into its front, framed by boulders at its sides and over its top, loose stones at its foot. Mouth faces -Y."""
    k.reset()
    rnd = random.Random(1514)
    greys = [k.mat(f"CaveRock{i}", c) for i, c in enumerate(((0.52, 0.51, 0.48), (0.45, 0.44, 0.42), (0.58, 0.56, 0.52)))]
    dark = k.mat("CaveDark", (0.05, 0.04, 0.04))
    moss = k.mat("CaveMoss", (0.36, 0.48, 0.26))
    k.blob("Mound", (3.0, 2.4, 2.2), (0, 0.4, 1.0), greys[1], subdiv=3)  # (sizes are full widths)
    k.blob("Mouth", (1.0, 0.45, 1.25), (0, -0.72, 0.55), dark, subdiv=2)
    for (x, y, z, sx, sy, sz) in ((-0.72, -0.7, 0.5, 0.6, 0.6, 1.0), (0.72, -0.7, 0.5, 0.6, 0.6, 1.0),
                                  (0.0, -0.66, 1.25, 1.3, 0.55, 0.45), (-1.55, -0.2, 0.35, 0.85, 0.95, 0.75),
                                  (1.55, -0.15, 0.32, 0.85, 0.95, 0.7), (-0.5, 0.4, 1.95, 1.0, 0.95, 0.55), (0.6, 0.6, 1.9, 0.9, 0.85, 0.5)):
        k.blob("Rock", (sx, sy, sz), (x, y, z), greys[rnd.randrange(3)], rot=(0, 0, rnd.uniform(-0.3, 0.3)), subdiv=2)
    for (x, y, z, sx) in ((-0.4, 0.3, 2.15, 0.9), (0.55, 0.5, 2.1, 0.7), (0.0, -0.55, 1.45, 0.8)):
        k.blob("Moss", (sx, 0.6, 0.14), (x, y, z), moss, subdiv=2)
    for i in range(8):
        k.blob("Pebble", (0.18, 0.14, 0.1), (rnd.uniform(-1.4, 1.4), rnd.uniform(-1.3, -1.0), 0.05), greys[i % 3], subdiv=1)
    return "cave_a"


def wild_bee_nest_a():
    """D518: a wild bees' nest in the woods: an old broken tree stump with a bare branch, a striped paper nest hanging
    from it (bands of tan and brown, a dark hole at its foot), moss and a fern at the stump's foot."""
    k.reset()
    rnd = random.Random(1518)
    bark = k.mat("NestBark", (0.40, 0.30, 0.22), grain=True)
    bark_dark = k.mat("NestBarkDark", (0.30, 0.22, 0.16), grain=True)
    tan = k.mat("NestPaper", (0.80, 0.66, 0.44))
    brown = k.mat("NestBand", (0.56, 0.42, 0.28))
    dark = k.mat("NestHole", (0.08, 0.06, 0.05))
    moss = k.mat("NestMoss", (0.36, 0.50, 0.26))
    k.cyl("Stump", 0.42, 1.5, (0, 0, 0.75), bark, verts=14, r2=0.34)
    k.cyl("StumpTop", 0.36, 0.2, (0.05, 0, 1.55), bark_dark, verts=10, r2=0.18, rot=(0.25, 0.1, 0))
    for i in range(5):  # (roots)
        a = i * math.tau / 5 + 0.3
        k.cyl("Root", 0.12, 0.7, (math.cos(a) * 0.45, math.sin(a) * 0.45, 0.08), bark, verts=8, r2=0.04,
              rot=(math.pi / 2 - 0.25, 0, a + math.pi / 2))
    k.cyl("Branch", 0.09, 1.3, (0.55, 0, 1.3), bark, verts=8, r2=0.05, rot=(0, math.radians(62), 0))
    for j, (z, s_) in enumerate(((0.95, 0.34), (0.8, 0.38), (0.65, 0.37), (0.5, 0.32), (0.38, 0.24))):  # (the nest, banded)
        k.blob("Nest", (s_ * 2, s_ * 2, 0.18), (0.95, 0, z), tan if j % 2 == 0 else brown, subdiv=2)
    k.cyl("NestHang", 0.03, 0.25, (0.95, 0, 1.12), bark_dark, verts=6)
    k.blob("NestHole", (0.12, 0.06, 0.1), (0.95, -0.25, 0.42), dark, subdiv=1)
    k.blob("Moss", (0.9, 0.8, 0.12), (-0.1, 0.05, 0.02), moss, subdiv=2)
    for i in range(6):  # (a few bees about the nest: tiny dark-and-gold specks)
        x, y, z = 0.95 + rnd.uniform(-0.6, 0.6), rnd.uniform(-0.5, 0.4), rnd.uniform(0.3, 1.2)
        k.blob("Bee", (0.05, 0.03, 0.03), (x, y, z), k.mat("Bee", (0.85, 0.65, 0.15)), subdiv=1)
    return "wild_bee_nest_a"


def _stick(name, a, b, r, mat):
    """A thin rod from point a to point b (a rib, a spoke): its length and its turn from the two points."""
    d = b - a
    o = k.cyl(name, r, d.length, tuple((a + b) / 2), mat, verts=6)
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    return o


def held_wagasa_a():
    """D533 (the owner: "the NPC holds the umbrella; it looks too simple: detailed, like an old Japanese umbrella, in
    many colours"): a janome-style oiled-paper umbrella, open, held: a shallow cone of paper panels stretched over 30
    split-bamboo ribs (each panel its own piece, a little sagging between the ribs), a coloured band ring, the lacquered
    top cap (kashira) with its paper wrap and cord ring, the inner spokes from the runner (rokuro) to the ribs, a
    bamboo shaft with its nodes and a rattan-bound grip. Pivot at the grip's foot, the canopy's top at about 0.95 m.
    Recoloured in the game: the paper is "WagasaPaper", the band "WagasaBand"."""
    k.reset()
    rnd = random.Random(1533)
    paper = k.mat("WagasaPaper", (0.86, 0.30, 0.24))
    band = k.mat("WagasaBand", (0.96, 0.93, 0.86))
    rib = k.mat("WagasaRib", (0.72, 0.58, 0.38), grain=True)
    lacquer = k.mat("WagasaLacquer", (0.16, 0.10, 0.08))
    bamboo = k.mat("WagasaShaft", (0.74, 0.62, 0.40), grain=True)
    rattan = k.mat("WagasaRattan", (0.36, 0.22, 0.14))
    cord = k.mat("WagasaCord", (0.80, 0.18, 0.16))
    ribs = 30
    top_z, rim_z, radius = 0.95, 0.80, 0.56
    for i in range(ribs):
        a0 = i * math.tau / ribs
        a1 = (i + 1) * math.tau / ribs
        am = (a0 + a1) / 2
        for ring_, (r_in, r_out, mat_) in enumerate(((0.03, 0.30, paper), (0.30, 0.38, band), (0.38, radius, paper))):
            def at(a, r, sag=0.0):
                z = top_z - (top_z - rim_z) * (r / radius) - sag
                return (r * math.cos(a), r * math.sin(a), z)
            sag = 0.008
            verts = [at(a0, r_in), at(a1, r_in), at(a1, r_out), at(am, r_out, sag), at(a0, r_out)]
            me = bpy.data.meshes.new(f"Panel{i}_{ring_}")
            me.from_pydata(verts, [], [[0, 1, 2, 3, 4]])
            o = bpy.data.objects.new("Canopy" if mat_ is paper else "Band", me)
            bpy.context.scene.collection.objects.link(o)
            o.modifiers.new("T", "SOLIDIFY").thickness = 0.004
            me.materials.append(mat_)
        # (D533: the rib lying on the paper from the cap to the rim, and its spoke underneath from the runner up to the
        # rib's middle: each a rod set exactly between its two points, never past the rim)
        def surf(r, lift):
            return Vector((r * math.cos(a0), r * math.sin(a0), top_z - (top_z - rim_z) * (r / radius) + lift))
        _stick("Rib", surf(0.05, 0.004), surf(radius - 0.004, 0.003), 0.0035, rib)
        _stick("Spoke", Vector((0.0, 0.0, 0.62)), surf(0.26, -0.004), 0.003, rib)
    k.cyl("Kashira", 0.05, 0.05, (0, 0, top_z + 0.02), lacquer, verts=24, r2=0.035)
    k.cyl("KashiraWrap", 0.052, 0.018, (0, 0, top_z - 0.004), band, verts=24)
    k.cyl("CordRing", 0.012, 0.03, (0, 0, top_z + 0.06), cord, verts=12)
    k.cyl("Runner", 0.03, 0.06, (0, 0, 0.62), rib, verts=16)
    k.cyl("Shaft", 0.012, top_z, (0, 0, top_z / 2), bamboo, verts=12)
    for z_ in (0.25, 0.45, 0.72):  # (the bamboo's nodes)
        k.cyl("Node", 0.0145, 0.012, (0, 0, z_), bamboo, verts=12)
    k.cyl("Grip", 0.017, 0.16, (0, 0, 0.09), rattan, verts=12)
    for z_ in range(7):
        k.cyl("Bind", 0.018, 0.006, (0, 0, 0.025 + z_ * 0.022), cord if z_ in (0, 6) else rattan, verts=12)
    return "held_wagasa_a"


OBJECTS = {f.__name__: f for f in (
    fence_bamboo_a, fence_bamboo_tall_a, fence_wood_a, fence_stone_wall_a, fence_plaster_wall_a, hedge_box_a, border_stones_a,
    gate_small_a,
    flowerbed_a, flowerbed_b, planter_wood_a, pot_plant_a, pot_plant_b, pot_cluster_a, hydrangea_bush_a, azalea_bush_a,
    grass_tall_a, lotus_patch_a, fern_clump_a, flower_clump_a, farm_cosmos,
    # (the trees are soft_trees.py's since D95/D126/D142: these old builders stay out of "build all", D156)
    lantern_string_a, nobori_banner_a, nobori_banner_b, nobori_banner_c, stone_lantern_small_a, stone_lantern_tall_a,
    wind_chime_stand_a, rain_barrel_a, crate_pile_a, barrel_pile_a, handcart_a, bench_stone_a, bench_shogi_red_a, koi_pond_a,
    stepping_stones_a, tsukubai_a, maneki_signboard_a, daruma_stand_a, jizo_statue_a, shrine_mini_a,
    tile_stone_a, tile_brick_a, tile_cobble_a, tile_grass_a, tile_wood_a, tile_gravel_a,
    floating_lanterns_a, flower_raft_a, water_torii_a, cave_a, wild_bee_nest_a, held_wagasa_a)}


def build(name):
    out_id = OBJECTS[name]()
    tris = 0
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH":
            ev = o.evaluated_get(dg)
            m = ev.to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
            for v in m.vertices:
                w = o.matrix_world @ v.co
                lo = Vector(map(min, lo, w))
                hi = Vector(map(max, hi, w))
            ev.to_mesh_clear()
    (st.export if out_id in REAL_PLANTS else k.export)(os.path.join(OUT, out_id + ".glb"))
    size = hi - lo
    mod = f" module {MODULES[out_id]} m" if out_id in MODULES else ""
    print(f"OBJECT {out_id} triangles {tris} size {size.x:.2f} x {size.y:.2f} x {size.z:.2f} "
          f"bounds ({lo.x:.2f},{lo.y:.2f},{lo.z:.2f})..({hi.x:.2f},{hi.y:.2f},{hi.z:.2f}){mod}")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(OBJECTS):
        build(name)
