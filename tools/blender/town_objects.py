"""The old town around the lake (an Edo-period town in the market): townhouses, restaurants, street carts, shops,
rest places, the temple and the shrine, built in code with the same kit and palette as the approved stores
(tools/blender/world_objects.py, imported here as `wo`; that file stays untouched). Each building has one signature
element that reads from the game camera, and many glowing parts (lanterns, lit paper, signs) for the night.

  blender -b --factory-startup --python tools/blender/town_objects.py -- [ids]     # nothing: all

Writes assets/models/world/<id>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base centre, metres, ground
z=0. Townhouses (town_machiya_*) are 3.8 m wide bodies under 4.0 m roofs: line them up 4.0 m apart.
"""
import contextlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
import shop_dress  # noqa: E402
import world_objects as wo  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")

TILE_DARK = (0.40, 0.43, 0.48)     # the temple's dark grey kawara
BARK_ROOF = (0.44, 0.31, 0.25)     # cypress bark (hiwada) roofs
BARK_EDGE = (0.66, 0.50, 0.38)     # the layered edge of a bark roof
BRICK = (0.72, 0.42, 0.32)
WATER = (0.56, 0.74, 0.78)
YELLOW_PAPER = (0.99, 0.80, 0.40)
LIT_ROOM = (1.0, 0.80, 0.52)
INDIGO_CLOTH = (0.28, 0.36, 0.56)


class TKit(wo.Kit):
    """world_objects' Kit plus the town's own materials."""

    def __init__(self, seed):
        super().__init__(seed)
        self.red = k.mat("Vermilion", wo.VERMILION)
        self.black = k.mat("Kasagi", wo.BLACK)
        self.gold = k.mat("Gold", wo.GOLD)
        self.bronze = k.mat("Bronze", wo.BRONZE)
        self.stone = k.mat("StoneStep", wo.STONE)
        self.stone_dark = k.mat("StoneDark", wo.STONE_DARK)
        self.tile_dark = k.mat("TileDark", TILE_DARK)
        self.yellow = k.mat("LanternPaperYellow", YELLOW_PAPER, glow=True)
        self.lit = k.mat("LitRoom", LIT_ROOM, glow=True)
        self.water = k.mat("Water", WATER)
        self.cream = k.mat("Cream", wo.CREAM)
        self.indigo = k.mat("Indigo", INDIGO_CLOTH)
        self.rope = k.mat("Rope", wo.ROPE)
        self.moss = k.mat("Moss", wo.MOSS)


# --- placing ----------------------------------------------------------------------------------------------------

def _names():
    return set(o.name for o in bpy.data.objects)


@contextlib.contextmanager
def placed(loc=(0, 0, 0), yaw=0.0):
    """Everything built inside is turned by `yaw` about Z (a part built facing -Y then faces another way: pi/2 faces +X,
    pi faces +Y) and moved to `loc`."""
    before = _names()
    yield
    m = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(yaw, 4, "Z")
    for o in bpy.data.objects:
        if o.name not in before:
            o.matrix_world = m @ o.matrix_world


def tube(name, pts, radii, mat, sides=8):
    """A round rope or log along a path, its radius changing along it (shimenawa, pipes)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(Vector((0, 0, 1)))
        if a.length < 1e-4:
            a = Vector((1, 0, 0))
        a.normalize()
        b = a.cross(t).normalized()
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        rings.append([p + (a * math.cos(2 * math.pi * j / sides) + b * math.sin(2 * math.pi * j / sides)) * r for j in range(sides)])
    return wo.loft(name, rings, [mat], closed=True, caps=True)


# --- roofs ------------------------------------------------------------------------------------------------------

def rect_hip(name, inner, eave, z_eave, z_top, mat, upturn=0.35, flare=0.3, sag=0.12, thick=0.16, n=8, rib_step=0.4,
             rib_mat=None, ribs=True, hip_mat=None):
    """world_objects.hip_roof for a rectangle: deep eaves (half sizes `eave`) whose corners sweep up, rising to an
    inner rectangle (half sizes `inner`) at z_top, tile ribs down each face, hip ridges at the corners."""
    ix, iy = inner
    ex, ey = eave
    hip_mat = hip_mat or k.mat("Ridge", (0.36, 0.40, 0.44))

    def edge(side, s, hx, hy, z, turn, fl):
        c = abs(s) ** 3
        ax, ay = hx + fl * c, hy + fl * c
        x, y = ((s * ax, -ay), (ax, s * ay), (-s * ax, ay), (-ax, -s * ay))[side]
        return Vector((x, y, z + turn * c))

    def ring(u, s_list):
        pts = []
        for side, s in s_list:
            e = edge(side, s, ex, ey, z_eave, upturn, flare)
            i = edge(side, s, ix, iy, z_top, 0.0, 0.0)
            p = e.lerp(i, u)
            p.z -= sag * math.sin(math.pi * u)
            pts.append(p)
        return pts
    s_list = [(side, -1 + 2 * i / n) for side in range(4) for i in range(n)]
    us = (0.0, 0.33, 0.66, 1.0)
    wo.loft(name, [ring(u, s_list) for u in us], [mat], closed=True, solid=thick)
    lift = Vector((0, 0, thick / 2 + 0.03))
    for side in range(4):
        length = 2 * (ex if side % 2 == 0 else ey)
        nr = max(3, int(length / rib_step)) if ribs else 0
        for i in range(nr):
            s = -0.86 + 1.72 * i / (nr - 1)
            wo.sweep(name + "Rib", [ring(u, [(side, s)])[0] + lift for u in (0.0, 0.5, 1.0)], 0.075, 0.07, rib_mat or mat)
        hip = [ring(u, [(side, 1.0)])[0] + lift * 1.6 for u in us]
        wo.sweep(name + "Hip", hip, 0.15, 0.14, hip_mat, bevel=0.02)
        k.box(name + "HipEnd", (0.18, 0.18, 0.22), tuple(hip[0] + Vector((0, 0, 0.07))), hip_mat, bevel=0.03,
              rot=(0, 0, math.pi / 4 + side * math.pi / 2), segments=1)


def irimoya(kt, name, eave, inner, z_eave, z_mid, rise, mat, upturn=0.45, flare=0.35, sag=0.15, thick=0.2, rib_step=0.42,
            gable_mat=None, crest=True, overhang=0.3, step=0.24):
    """A hip-and-gable roof: a hipped skirt with upturned corners up to `inner` at z_mid, a tiled gable above it with
    dark gable boards (and a gold crest) at both ends. Returns the ridge's height."""
    rect_hip(name + "Skirt", inner, eave, z_eave, z_mid, mat, upturn, flare, sag, thick, rib_step=rib_step)
    ix, iy = inner
    tiled_gable(name + "Gable", 2 * ix, 2 * iy, rise, (0, 0, z_mid - 0.05), mat, overhang=overhang, rnd=kt.rnd, step=step)
    for sx in (-1, 1):
        k.prism(name + "Tsuma", [(-iy - 0.05, 0.0), (iy + 0.05, 0.0), (0.0, rise - 0.02)], 0.08, (sx * (ix - 0.02), 0, z_mid - 0.05),
                gable_mat or kt.dark, bevel=0.01)
        k.prism(name + "TsumaBand", [(-iy * 0.7, 0.0), (iy * 0.7, 0.0), (iy * 0.7, 0.07), (-iy * 0.7, 0.07)], 0.1,
                (sx * (ix - 0.02), 0, z_mid + rise * 0.28), kt.plaster, bevel=0)
        if crest:
            k.cyl(name + "Crest", min(0.28, rise * 0.16), 0.04, (sx * (ix + 0.04), 0, z_mid + rise * 0.55), kt.gold, verts=12,
                  rot=(0, math.pi / 2, 0))
    return z_mid - 0.05 + rise


def street_roof(kt, span, d, z, rise, y=0.0, eave=0.55, mat=None, gx=None, gable_mat=None):
    """A gable roof whose ridge runs along the street (hirairi): deep eaves front and back, narrow at the sides so
    neighbours line up roof to roof. d: the walls' depth under it; z: the walls' top; gx: the gable walls' x."""
    ov = 0.1
    dd = d + 2 * (eave - ov)
    tiled_gable("Roof", span - 2 * ov, dd, rise, (0, y, z), mat or kt.tile, overhang=ov, rnd=kt.rnd)
    h_wall = max(0.0, rise * (1 - d / dd) - 0.04)
    prof = [(-d / 2, 0.0), (d / 2, 0.0), (d / 2, h_wall), (0.0, rise - 0.03), (-d / 2, h_wall)]
    gx = span / 2 - 0.15 if gx is None else gx
    for sx in (-1, 1):
        k.prism("Gable", prof, 0.06, (sx * gx, y, z), gable_mat or kt.plaster, bevel=0.012)
    return z + rise


def karahafu(kt, name, width, y0, y1, z_eave, hump, mat, board=None):
    """A curved karahafu porch roof: its cross-section a bell (a round hump in the middle, sweeping down and flicking up
    at the sides), running from y0 (the wall) to y1 (the front), tiles running down the curve, a carved white-edged
    bargeboard along the front with a gold crest, an infilled gable under it."""
    hw = width / 2
    xs = [-hw + width * i / 14 for i in range(15)]

    def zc(x):
        u = abs(x) / hw
        return z_eave + hump * (1 + math.cos(math.pi * u)) / 2 + 0.16 * u ** 8
    rings = [[(x, y, zc(x)) for x in xs] for y in (y0, (y0 + y1) / 2, y1)]
    wo.loft(name, rings, [mat], solid=0.14)
    ny = max(4, int(abs(y1 - y0) / 0.26))
    for i in range(ny):
        y = y0 + (y1 - y0) * (i + 0.5) / ny
        wo.sweep(name + "Rib", [(x * 0.98, y, zc(x) + 0.1) for x in xs], 0.08, 0.07, mat)
    board = board or kt.charred
    wo.sweep(name + "Board", [(x * 1.01, y1 - 0.05, zc(x) - 0.02) for x in xs], 0.12, 0.3, board, upright=True)
    wo.sweep(name + "BoardEdge", [(x * 1.01, y1 - 0.12, zc(x) - 0.19) for x in xs], 0.06, 0.05, kt.plaster, upright=True)
    k.box(name + "RidgeCap", (0.26, abs(y1 - y0) + 0.1, 0.16), (0, (y0 + y1) / 2, zc(0) + 0.13), k.mat("Ridge", (0.36, 0.40, 0.44)),
          bevel=0.04, segments=1)
    zb = z_eave - 0.25
    infill = [[(x, y1 - 0.14, zc(x) - 0.12) for x in xs if abs(x) < hw * 0.82], [(x, y1 - 0.14, zb) for x in xs if abs(x) < hw * 0.82]]
    wo.loft(name + "Infill", infill, [kt.wood], solid=0.04)
    k.box(name + "Beam", (width * 0.86, 0.2, 0.22), (0, y1 - 0.14, zb), kt.charred, bevel=0.03, segments=1)
    k.cyl(name + "Crest", 0.16, 0.05, (0, y1 - 0.13, zc(0) - 0.3), kt.gold, verts=14, rot=(math.pi / 2, 0, 0))
    return zc(0)


def bark_roof(name, width, back, ridge, front, mats, thick=0.3, sag=0.18):
    """A cypress-bark roof (hiwada-buki): a thick curved gable whose front slope runs longer than the back
    (nagare-zukuri), its edges showing the lighter layers. back, ridge, front: (y, z) of the back eave, the ridge and
    the front eave."""
    def slope(a, b, n=6):
        pts = []
        for i in range(n + 1):
            t = i / n
            y = a[0] + (b[0] - a[0]) * t
            z = a[1] + (b[1] - a[1]) * t - sag * math.sin(math.pi * t)
            pts.append((y, z))
        return pts
    prof = slope(back, ridge) + slope(ridge, front)[1:]
    hw = width / 2
    rings = [[(x, y, z) for y, z in prof] for x in (-hw, hw)]
    obj = wo.loft(name, rings, mats, solid=thick)
    obj.modifiers["Solid"].material_offset_rim = 1
    return obj


def tiled_gable(name, width, depth, rise, loc, material, overhang=0.18, thickness=0.08, rnd=None, step=0.24):
    """market_kit.gable_roof with the tiles' spacing as a parameter (big town roofs: fewer, slightly wider columns)."""
    rnd = rnd or random.Random(2)
    s = math.atan2(rise, depth / 2)
    length = (depth / 2 + overhang) / math.cos(s)
    ridge_y, ridge_z = loc[1], loc[2] + rise
    base = material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    span = width + overhang * 2 - 0.1
    columns = max(4, int((width + overhang * 2) / step))
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))
        normal = Vector((0, side * math.sin(s), math.cos(s)))
        tilt = -side * s
        centre = Vector((loc[0], ridge_y, ridge_z)) + down * (length / 2)
        k.box(f"{name}Slab", (width + overhang * 2, length, thickness), tuple(centre), material, bevel=0.03, rot=(tilt, 0, 0), segments=1)
        for c in range(columns):
            x = loc[0] - span / 2 + span * (c + 0.5) / columns
            tone = rnd.uniform(0.9, 1.06)
            tile_mat = k.mat(material.name + f"C{c % 5}", tuple(min(1.0, (ch ** (1 / 2.2)) * tone) for ch in base[:3]))
            mid = Vector((x, ridge_y, ridge_z)) + down * (length / 2) + normal * (thickness * 0.5)
            k.cyl(f"{name}Tiles", 0.05, length - 0.04, tuple(mid), tile_mat, verts=6, rot=(tilt - math.pi / 2, 0, 0))
            eave = Vector((x, ridge_y, ridge_z)) + down * (length - 0.01) + normal * (thickness * 0.5)
            k.cyl(f"{name}TileEnd", 0.06, 0.04, tuple(eave), tile_mat, verts=6, rot=(tilt - math.pi / 2, 0, 0))
    ridge = k.mat("Ridge", (0.36, 0.40, 0.44))
    top = ridge_z + thickness * 0.5 + 0.1
    k.box(f"{name}Ridge", (width + overhang * 2 + 0.06, 0.18, 0.13), (loc[0], ridge_y, top), ridge, bevel=0.05, segments=1)
    for x in (-1, 1):
        k.cyl(f"{name}RidgeEnd", 0.1, 0.08, (loc[0] + x * (width / 2 + overhang + 0.06), ridge_y, top), ridge, verts=10, rot=(0, math.pi / 2, 0))


def pent_tiles(kt, name, width, y_back, z_back, depth, drop, rnd, thickness=0.08, material=None, step=0.24):
    """world_objects.pent_roof with the tiles' spacing as a parameter."""
    mat = material or kt.tile
    s = math.atan2(drop, depth)
    length = depth / math.cos(s)
    top = Vector((0, y_back, z_back))
    down = Vector((0, -math.cos(s), -math.sin(s)))
    normal = Vector((0, -math.sin(s), math.cos(s)))
    k.box(name + "Slab", (width, length, thickness), tuple(top + down * (length / 2)), mat, bevel=0.03, rot=(s, 0, 0), segments=1)
    base = mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    columns = max(4, int(width / step))
    for c in range(columns):
        x = -width / 2 + 0.05 + (width - 0.1) * (c + 0.5) / columns
        tm = k.mat(mat.name + f"C{c % 5}", tuple(min(1.0, (ch ** (1 / 2.2)) * rnd.uniform(0.9, 1.06)) for ch in base[:3]))
        mid = top + down * (length / 2) + normal * (thickness * 0.5)
        mid.x = x
        k.cyl(name + "Tiles", 0.05, length - 0.04, tuple(mid), tm, verts=6, rot=(s + math.pi / 2, 0, 0))
        eave = top + down * (length - 0.01) + normal * (thickness * 0.5)
        eave.x = x
        k.cyl(name + "TileEnd", 0.06, 0.04, tuple(eave), tm, verts=6, rot=(s + math.pi / 2, 0, 0))


def chochin(kt, name, loc, scale=1.0, paper=None, cord=0.2):
    """A lighter round paper lantern for rows of many (world_objects.lantern's shape, fewer sides)."""
    p = [(0.0, 0), (0.14, 0.0), (0.2, 0.195), (0.14, 0.39), (0.0, 0.39)]
    x, y, z = loc
    k.lathe(name, [(r * scale, h * scale) for r, h in p], (x, y, z), paper or kt.paper, verts=8)
    for zz in (z, z + 0.39 * scale):
        k.cyl(name + "Cap", 0.12 * scale, 0.045 * scale, (x, y, zz), kt.dark, verts=6)
    if cord > 0:
        k.cyl(name + "Cord", 0.008, cord, (x, y, z + 0.39 * scale + cord / 2), kt.dark, verts=4)


# --- parts --------------------------------------------------------------------------------------------------------

def shoji_panels(kt, name, w, h, panels=2, open_k=0.0, frame=None):
    """Sliding paper panels facing -Y, built at the origin (bottom centre) for placed(): lit paper in a dark frame."""
    frame = frame or kt.dark
    pw = w / panels
    for p in range(panels):
        x0 = -w / 2 + p * pw + (pw * open_k if p == 0 and open_k else 0)
        yy = -(0.03 if p % 2 else 0)
        k.box(name + "Paper", (pw - 0.04, 0.02, h - 0.04), (x0 + pw / 2, yy + 0.01, h / 2), kt.shoji, bevel=0)
        for zz in (0.025, h - 0.025):
            k.box(name + "Frame", (pw, 0.04, 0.05), (x0 + pw / 2, yy - 0.01, zz), frame, bevel=0, segments=1)
        for xx in (x0 + 0.02, x0 + pw - 0.02):
            k.box(name + "Frame", (0.04, 0.04, h), (xx, yy - 0.01, h / 2), frame, bevel=0, segments=1)
        k.box(name + "Bar", (0.02, 0.03, h - 0.06), (x0 + pw / 2, yy - 0.01, h / 2), frame, bevel=0, segments=1)
        for f in (0.33, 0.66):
            k.box(name + "Bar", (pw - 0.06, 0.03, 0.02), (x0 + pw / 2, yy - 0.01, h * f), frame, bevel=0, segments=1)


def mushiko(kt, name, w, h, bars=None):
    """A plaster slat window (mushiko-mado) facing -Y at the origin: lit paper behind thick plaster bars."""
    k.box(name + "Back", (w, 0.04, h), (0, 0.02, h / 2), kt.shoji, bevel=0)
    n = bars or max(5, int(w / 0.13))
    for i in range(n):
        x = -w / 2 + w * (i + 0.5) / n
        with k.unchunked():  # (chunky bars closed the slots up: a little thicker by hand instead)
            k.box(name + "Bar", (0.078, 0.08, h), (x, -0.03, h / 2), kt.plaster, bevel=0)
    for z in (-0.04, h + 0.04):
        k.box(name + "Frame", (w + 0.14, 0.09, 0.08), (0, -0.03, z), kt.dark, bevel=0.015, segments=1)


def plank_door(kt, name, w, h, lit_gap=0.0):
    """A sliding plank door at the origin facing -Y; lit_gap: how far it stands open (warm light inside)."""
    if lit_gap > 0:
        k.box(name + "Lit", (lit_gap + 0.05, 0.03, h), (w / 2 - lit_gap / 2, 0.12, h / 2), kt.lit, bevel=0)
    dw = w - lit_gap
    n = max(3, int(dw / 0.16))
    for i in range(n):
        k.box(name + "Board", (dw / n - 0.01, 0.05, h), (-w / 2 + dw * (i + 0.5) / n, 0, h / 2), kt.rnd.choice(kt.planks), bevel=0)
    for z in (0.15, h * 0.55, h - 0.08):
        k.box(name + "Batten", (dw, 0.04, 0.07), (-w / 2 + dw / 2, -0.04, z), kt.dark, bevel=0.01, segments=1)


def inuyarai(kt, x0, x1, y):
    """The curved bamboo barrier at the foot of a townhouse wall (inu-yarai): slats bowing out from the wall."""
    n = max(4, int((x1 - x0) / 0.1))
    bam = k.mat("BambooOld", (0.74, 0.62, 0.40))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        wo.sweep("Inuyarai", [(x, y - 0.02, 0.8), (x, y - 0.22, 0.55), (x, y - 0.36, 0.22), (x, y - 0.38, 0.0)], 0.035, 0.03, bam)
    for z, dy in ((0.78, -0.03), (0.3, -0.35)):
        k.box("InuyaraiRail", (x1 - x0 + 0.04, 0.04, 0.04), ((x0 + x1) / 2, y + dy, z), kt.dark, bevel=0, segments=1)


def potted(kt, loc, s=1.0, card="leaves_c"):
    x, y, z = loc
    k.lathe("Pot", [(0.0, 0), (0.1 * s, 0.0), (0.13 * s, 0.18 * s), (0.15 * s, 0.22 * s), (0.0, 0.22 * s)], (x, y, z),
            k.mat("Pot", (0.80, 0.46, 0.32)), verts=10)
    k.crossed_card("PotLeaves", card, (0.45 * s, 0.42 * s), (x, y, z + 0.16 * s))


def bucket_stack(kt, loc):
    """The fire buckets of an Edo street (tensui-oke): a water tub with a pyramid of red buckets on it."""
    x, y, z = loc
    k.lathe("Tub", [(0, 0), (0.28, 0), (0.3, 0.42), (0, 0.42)], (x, y, z), kt.wood, verts=12)
    for zz in (0.08, 0.34):
        k.cyl("TubHoop", 0.3, 0.03, (x, y, z + zz), kt.charred, verts=12)
    red = k.mat("BucketRed", (0.78, 0.28, 0.20))
    pts = [(-0.13, -0.07, 0), (0.13, -0.07, 0), (0.0, 0.12, 0), (0.0, 0.0, 1)]
    for dx, dy, lvl in pts:
        k.lathe("FireBucket", [(0, 0), (0.08, 0), (0.1, 0.16), (0, 0.16)], (x + dx, y + dy, z + 0.42 + lvl * 0.16), red, verts=8)


def barrel_up(kt, loc, s=1.0, mat=None, band=None):
    x, y, z = loc
    k.lathe("Barrel", [(0, 0), (0.2 * s, 0), (0.24 * s, 0.25 * s), (0.2 * s, 0.5 * s), (0, 0.5 * s)], (x, y, z), mat or kt.wood, verts=12)
    for zz in (0.08, 0.42):
        k.cyl("Hoop", 0.225 * s, 0.035 * s, (x, y, z + zz * s), band or kt.charred, verts=12)


def komodaru(kt, loc, s=1.0):
    """A straw-wrapped sake barrel with a red painted label (no writing)."""
    x, y, z = loc
    k.lathe("Komodaru", [(0, 0), (0.23 * s, 0), (0.26 * s, 0.24 * s), (0.23 * s, 0.48 * s), (0, 0.48 * s)], (x, y, z), kt.straw[1], verts=10)
    for zz in (0.1, 0.38):
        k.cyl("KomoRope", 0.255 * s, 0.03 * s, (x, y, z + zz * s), kt.rope, verts=8)
    k.box("KomoLabel", (0.2 * s, 0.03, 0.16 * s), (x, y - 0.25 * s, z + 0.3 * s), k.mat("LabelRed", (0.78, 0.26, 0.20)), bevel=0)
    k.cyl("KomoLid", 0.2 * s, 0.03, (x, y, z + 0.49 * s), kt.light, verts=10)


def wagasa(kt, loc, r, colour, rot=(0, 0, 0), closed=False):
    """An oiled-paper umbrella (wagasa): a low cone canopy with a rib ring, a pale inside, a handle; or closed, a
    slim cone. rot tilts it (Euler)."""
    m = Matrix.Translation(Vector(loc)) @ Vector((0, 0, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4() @ \
        (Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X"))
    before = _names()
    mat = k.mat("Wagasa" + str(colour), colour)
    if closed:
        k.cyl("WagasaClosed", 0.06, r * 1.2, (0, 0, r * 0.6 + 0.25), mat, verts=8, r2=0.02)
        k.cyl("WagasaHandle", 0.015, 0.4, (0, 0, 0.2), kt.dark, verts=6)
    else:
        k.cyl("WagasaTop", r, r * 0.32, (0, 0, 0), mat, verts=16, r2=r * 0.08)
        k.cyl("WagasaIn", r * 0.95, r * 0.28, (0, 0, -0.03), k.mat("WagasaInside", (0.96, 0.88, 0.70)), verts=16, r2=r * 0.08)
        k.cyl("WagasaRim", r * 0.62, 0.03, (0, 0, 0.0), k.mat("WagasaRing", (0.98, 0.92, 0.78)), verts=16)
        k.cyl("WagasaHandle", 0.016, r * 1.6, (0, 0, -r * 0.7), kt.dark, verts=6)
        k.cyl("WagasaKnob", 0.04, 0.06, (0, 0, r * 0.18), kt.dark, verts=8)
    for o in bpy.data.objects:
        if o.name not in before:
            o.matrix_world = m @ o.matrix_world


def lantern_row(kt, x0, x1, y, z, n, scale=0.8, mats=None, cord=0.1):
    mats = mats or [kt.paper]
    for i in range(n):
        x = x0 + (x1 - x0) * i / max(1, n - 1)
        chochin(kt, "RowLantern", (x, y, z - 0.39 * scale - cord), scale=scale, paper=mats[i % len(mats)], cord=cord)


def big_lantern(kt, name, loc, s=1.0, paper=None):
    """A big round chōchin (the temple's, the gate's): ribbed paper between black caps, lit at night."""
    x, y, z = loc  # z: its bottom
    p = [(0.0, 0), (0.3, 0.0), (0.5, 0.15), (0.56, 0.5), (0.5, 0.85), (0.3, 1.0), (0.0, 1.0)]
    k.lathe(name, [(r * s, h * s) for r, h in p], (x, y, z), paper or kt.paper, verts=16)
    for f in (0.3, 0.5, 0.7):
        k.cyl(name + "Rib", (0.5 if f != 0.5 else 0.56) * s + 0.01, 0.02, (x, y, z + f * s), k.mat("LanternRib", (0.80, 0.36, 0.24)), verts=16)
    k.cyl(name + "Cap", 0.34 * s, 0.1 * s, (x, y, z), kt.black, verts=14)
    k.cyl(name + "Cap", 0.34 * s, 0.1 * s, (x, y, z + s), kt.black, verts=14)
    k.cyl(name + "Tassel", 0.06 * s, 0.25 * s, (x, y, z - 0.15 * s), kt.black, verts=8, r2=0.1 * s)


def shide(kt, x, y, z, s=1.0):
    """A zigzag paper streamer (shide) hanging from a rope."""
    for i in range(4):
        k.box("Shide", (0.1 * s, 0.012, 0.1 * s), (x + (0.05 if i % 2 else 0) * s, y, z - 0.07 * s - i * 0.09 * s), kt.paper_white, bevel=0)


def stone_floor(kt, w, d, loc=(0, 0, 0), h=0.06, step=0.6):
    """Square stone paving, slightly uneven."""
    x0, y0, z0 = loc
    nx, ny = max(1, int(w / step)), max(1, int(d / step))
    for i in range(nx):
        for j in range(ny):
            k.box("Paving", (w / nx - 0.03, d / ny - 0.03, h + kt.rnd.uniform(0, 0.02)),
                  (x0 - w / 2 + w / nx * (i + 0.5), y0 - d / 2 + d / ny * (j + 0.5), z0 + h / 2), kt.rnd.choice(kt.stones), bevel=0)


def steps(kt, width, y_front, z_top, n, depth=0.32, mat=None, cheeks=True):
    """Stone steps rising toward +Y up to z_top, their front edge at y_front."""
    h = z_top / n
    for i in range(n):
        z = h * (i + 1)
        y = y_front + depth * i
        k.box("Step", (width, depth * (n - i) + 0.02, h), (0, y + depth * (n - i) / 2, z - h / 2), mat or kt.stone, bevel=0.02, segments=1)
    if cheeks:
        for sx in (-1, 1):
            k.box("StepCheek", (0.28, depth * n, z_top + 0.08), (sx * (width / 2 + 0.14), y_front + depth * n / 2, (z_top + 0.08) / 2),
                  kt.stone_dark, bevel=0.03, segments=1)


def saisen_box(kt, loc, w=1.2):
    """An offering box (saisen-bako): a dark wooden chest with a slatted top."""
    x, y, z = loc
    k.box("Saisen", (w, 0.55, 0.55), (x, y, z + 0.275), kt.charred, bevel=0.03, segments=1)
    for i in range(6):
        k.box("SaisenSlat", (w - 0.1, 0.05, 0.05), (x, y - 0.2 + i * 0.08, z + 0.56), kt.light, bevel=0, rot=(0.5, 0, 0))
    k.box("SaisenBand", (w + 0.02, 0.57, 0.05), (x, y, z + 0.4), kt.gold, bevel=0, segments=1)


def hanging_bronze_lantern(kt, loc, s=1.0):
    """A hanging bronze lantern (tsuri-dōrō): a hexagonal lit box under a little roof."""
    x, y, z = loc  # z: its top (the hook)
    k.cyl("TsuriHook", 0.012, 0.25 * s, (x, y, z - 0.12 * s), kt.iron, verts=6)
    k.cyl("TsuriRoof", 0.24 * s, 0.14 * s, (x, y, z - 0.32 * s), kt.bronze, verts=6, r2=0.04 * s)
    k.cyl("TsuriLight", 0.15 * s, 0.26 * s, (x, y, z - 0.53 * s), kt.yellow, verts=6)
    k.cyl("TsuriFrame", 0.17 * s, 0.04 * s, (x, y, z - 0.67 * s), kt.bronze, verts=6)
    k.cyl("TsuriFrame", 0.17 * s, 0.04 * s, (x, y, z - 0.4 * s), kt.bronze, verts=6)


# --- the townhouse kit --------------------------------------------------------------------------------------------

W, D, SPAN = 3.8, 5.4, 4.0


def upper_storey(kt, w, d, z0, h, front="mushiko", udatsu=False):
    """A second storey set back from the street: plaster walls on dark posts and beams, a lit window at the back; the
    front: "mushiko" (plaster slat windows), "lattice", "shoji". udatsu: plaster firewall wings at its sides."""
    yf, yb = -d / 2 + 0.27, d / 2 - 0.17
    hw = w / 2 - 0.14
    k.box("UpperBody", (w - 0.28, yb - yf, h), (0, (yf + yb) / 2, z0 + h / 2), kt.plaster, bevel=0.02, segments=1)
    for x in (-hw, hw):
        for y in (yf - 0.03, yb + 0.03):
            k.box("UpperPost", (0.13, 0.13, h + 0.02), (x, y, z0 + h / 2), kt.dark, bevel=0.02, segments=1)
    for y in (yf - 0.03, yb + 0.03):
        k.box("UpperBeam", (w - 0.12, 0.13, 0.13), (0, y, z0 + h - 0.06), kt.dark, bevel=0.02, segments=1)
        k.box("UpperSill", (w - 0.12, 0.13, 0.1), (0, y, z0 + 0.05), kt.dark, bevel=0.02, segments=1)
    for x in (-hw, hw):
        k.box("UpperSideBeam", (0.13, yb - yf, 0.12), (x, (yf + yb) / 2, z0 + h - 0.06), kt.dark, bevel=0.02, segments=1)
    wz = z0 + 0.22
    if front == "mushiko":
        for x in (-w * 0.24, w * 0.24):
            with placed((x, yf - 0.02, wz)):
                mushiko(kt, "Mushiko", w * 0.34, h - 0.5)
    elif front == "lattice":
        wo.lattice(kt, "UpperLattice", -hw + 0.12, hw - 0.12, wz, z0 + h - 0.2, yf - 0.08)
    else:
        with placed((0, yf - 0.02, wz)):
            shoji_panels(kt, "UpperShoji", w - 0.6, h - 0.42, panels=4)
    with placed((0, yb + 0.02, z0 + 0.35), math.pi):
        shoji_panels(kt, "BackWindow", 1.2, h - 0.7, panels=2)
    if udatsu:
        for sx in (-1, 1):
            x = sx * (w / 2 - 0.02)
            k.box("Udatsu", (0.14, 0.9, h + 0.2), (x, yf + 0.25, z0 + h / 2 + 0.05), kt.plaster, bevel=0.02, segments=1)
            k.box("UdatsuFoot", (0.18, 0.94, 0.12), (x, yf + 0.25, z0 + 0.06), kt.dark, bevel=0.015, segments=1)
            cap = k.prism("UdatsuCap", [(-0.56, 0.0), (0.56, 0.0), (0.0, 0.2)], 0.3, (0, 0, 0), kt.tile)
            cap.location = (x, yf + 0.25, z0 + h + 0.15)
            k.box("UdatsuRidge", (0.3, 0.12, 0.08), (x, yf + 0.25, z0 + h + 0.36), k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0.02, segments=1)
    return z0 + h


def townhouse(kt, front_ground, upper="mushiko", udatsu=False, upper_h=1.55, roof_mat=None, balcony=False, w=W, d=D, span=SPAN):
    """A two-storey machiya (3.8 x 5.4 under a 4.0 m roof unless given): the ground floor (board walls, open front for
    `front_ground(top)` to fill), a tiled pent roof over the front, the upper storey, the main roof, a back door.
    Returns (ground top, upper top)."""
    top = wo.shop_box(kt, w, d, 2.05)
    front_ground(top)
    pent_tiles(kt, "Hisashi", span, -d / 2 + 0.35, top + 0.32, 0.95, 0.42, kt.rnd, material=roof_mat)
    k.box("GroundCeiling", (w - 0.1, d - 0.1, 0.12), (0, 0, top + 0.06), kt.dark, bevel=0.02, segments=1)
    if balcony:
        wo.balcony(kt, w - 0.3, -d / 2 + 0.2, top + 0.42, depth=0.55)
    z1 = upper_storey(kt, w, d, top + 0.12, upper_h, front=upper, udatsu=udatsu)
    street_roof(kt, span, d - 0.44, z1, 1.0, y=0.05, eave=0.6, mat=roof_mat, gx=w / 2 - 0.15)
    with placed((0.6, d / 2 - 0.04, 0.19), math.pi):
        plank_door(kt, "BackDoor", 0.9, 1.75)
    with placed((-0.9, d / 2 - 0.04, 1.0), math.pi):
        shoji_panels(kt, "BackWin", 0.9, 0.6)
    return top, z1


# --- townhouses ---------------------------------------------------------------------------------------------------

def town_machiya_a():
    """A closed two-storey townhouse (a home): lattice (kōshi) ground floor either side of a plank door left a little
    open on a warm room, curved bamboo inu-yarai at the wall's foot, fire buckets, lit plaster slat windows upstairs
    between white udatsu firewall wings (its signature)."""
    k.reset()
    kt = TKit(301)
    hw, hd = W / 2 - 0.06, D / 2 - 0.06

    def front(top):
        for x0, x1 in ((-hw + 0.07, -hw / 3 - 0.07), (hw / 3 + 0.07, hw - 0.07)):
            k.box("KoshiSkirt", (x1 - x0, 0.06, 0.4), ((x0 + x1) / 2, -hd, 0.4), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
            wo.lattice(kt, "Koshi", x0, x1, 0.62, top - 0.16, -hd)
        with placed((0, -hd + 0.02, 0.19)):
            plank_door(kt, "Door", 2 * hw / 3 - 0.08, 1.8, lit_gap=0.42)
        with placed((0, -hd, 2.0)):
            mushiko(kt, "Ranma", 2 * hw / 3 - 0.1, top - 2.12)
        k.box("NamePlate", (0.1, 0.03, 0.3), (-hw / 3 - 0.13, -hd - 0.07, 1.55), kt.light, bevel=0.01, segments=1)
        inuyarai(kt, -hw, -hw / 3 - 0.1, -hd)
        bucket_stack(kt, (hw - 0.45, -hd - 0.45, 0.0))
        potted(kt, (hw / 3 + 0.25, -hd - 0.3, 0.0))
        wo.lantern(kt, "DoorLantern", (-hw / 3 - 0.13, -hd - 0.2, 1.85), scale=0.6, paper=kt.paper_white, cord=0.12)
    townhouse(kt, front, upper="mushiko", udatsu=True)
    return "town_machiya_a"


def town_machiya_b():
    """A two-storey shop-house: an open ground floor shop with shelves of goods (bolts of cloth, jars, lacquer boxes),
    a raised tatami floor, a full-width indigo noren, a big rooftop signboard with a glowing crest on the pent roof (its
    signature), a lit standing sign by the door."""
    k.reset()
    kt = TKit(302)
    hw, hd = W / 2 - 0.06, D / 2 - 0.06

    def front(top):
        k.box("Tatami", (W - 0.3, 2.6, 0.32), (0, 0.6, 0.35), k.mat("Tatami", (0.84, 0.80, 0.56)), bevel=0.015, segments=1)
        k.box("TatamiEdge", (W - 0.3, 0.08, 0.34), (0, -0.7, 0.35), kt.dark, bevel=0.01, segments=1)
        cloth = [(0.28, 0.36, 0.56), (0.86, 0.40, 0.36), (0.92, 0.80, 0.50), (0.48, 0.62, 0.46), (0.94, 0.90, 0.82)]
        for zi, z in enumerate((0.75, 1.2, 1.65)):
            k.box("Shelf", (W - 0.5, 0.45, 0.04), (0, hd - 0.3, z), kt.light, bevel=0.01, segments=1)
            for i in range(7):
                x = -1.35 + i * 0.45
                if zi == 0:
                    k.cyl("ClothBolt", 0.09, 0.4, (x, hd - 0.3, z + 0.11), k.mat("Cloth" + str(i % 5), cloth[i % 5]), verts=10, rot=(math.pi / 2, 0, 0))
                elif zi == 1:
                    k.lathe("Jar", [(0, 0), (0.1, 0), (0.14, 0.12), (0.08, 0.26), (0.05, 0.3), (0, 0.3)], (x, hd - 0.3, z + 0.02),
                            k.mat("Glaze" + str(i % 3), ((0.42, 0.52, 0.58), (0.74, 0.52, 0.36), (0.88, 0.84, 0.74))[i % 3]), verts=10)
                else:
                    k.box("Lacquer", (0.34, 0.26, 0.18), (x, hd - 0.3, z + 0.11), k.mat("Lacquer" + str(i % 2), ((0.62, 0.22, 0.18), (0.22, 0.18, 0.18))[i % 2]),
                          bevel=0.015, segments=1)
        for sx in (-1, 1):
            k.box("ShelfSide", (0.05, 0.47, 1.4), (sx * (W / 2 - 0.25), hd - 0.3, 1.2), kt.dark, bevel=0, segments=1)
        k.box("Display", (2.2, 0.6, 0.5), (0, -hd + 0.55, 0.44), kt.wood, bevel=0.02, segments=1)
        for i in range(5):
            k.cyl("ClothFront", 0.08, 0.55, (-0.8 + i * 0.4, -hd + 0.55, 0.78), k.mat("Cloth" + str(i % 5), cloth[i % 5]), verts=10,
                  rot=(math.pi / 2, 0, 0.15 * (i - 2)))
        for x in (-1.0, 1.0):
            wo.noren(kt, (x, -hd - 0.02, top - 0.14), 1.6, 0.55, "noren_indigo")
        # the standing lit sign (andon-kanban) by the door
        k.box("AndonKanban", (0.34, 0.3, 0.9), (hw + 0.1, -hd - 0.45, 0.6), kt.paper_white, bevel=0.01, segments=1)
        k.box("AndonKanbanTop", (0.42, 0.38, 0.06), (hw + 0.1, -hd - 0.45, 1.08), kt.dark, bevel=0.01, segments=1)
        k.box("AndonKanbanFoot", (0.42, 0.38, 0.15), (hw + 0.1, -hd - 0.45, 0.075), kt.dark, bevel=0.01, segments=1)
        k.cyl("AndonCrest", 0.1, 0.02, (hw + 0.1, -hd - 0.61, 0.7), kt.indigo, verts=12, rot=(math.pi / 2, 0, 0))
        # the rooftop signboard on the pent roof
        k.box("YaneKanban", (2.2, 0.12, 0.62), (0, -hd - 0.12, top + 0.72), kt.charred, bevel=0.03, segments=1)
        k.box("YaneKanbanFace", (2.0, 0.04, 0.46), (0, -hd - 0.19, top + 0.72), kt.yellow, bevel=0)
        k.cyl("KanbanCrest", 0.2, 0.03, (0, -hd - 0.22, top + 0.72), kt.indigo, verts=16, rot=(math.pi / 2, 0, 0))
        k.cyl("KanbanCrestIn", 0.12, 0.035, (0, -hd - 0.225, top + 0.72), kt.yellow, verts=12, rot=(math.pi / 2, 0, 0))
        k.prism("KanbanRoof", [(-0.2, 0.0), (0.2, 0.0), (0.0, 0.14)], 2.4, (0, -hd - 0.12, top + 1.03), kt.tile)
        for x in (-0.9, 0.9):
            k.box("KanbanLeg", (0.07, 0.07, 0.5), (x, -hd - 0.05, top + 0.3), kt.charred, bevel=0, segments=1)
        for x in (-hw + 0.15, hw - 0.15):
            wo.lantern(kt, "ShopLantern", (x, -hd - 0.35, top - 0.62), scale=0.8, cord=0.2)
    townhouse(kt, front, upper="lattice")
    return "town_machiya_b"


def town_machiya_c():
    """A one-storey townhouse behind a small walled front garden: a white plaster wall with a tiled cap and a little
    roofed gate, a gnarled pine peeking over the wall (its signature), a small stone lantern, a lit round window."""
    k.reset()
    kt = TKit(303)
    w, d = W, D
    hd_house = 3.3
    yc = d / 2 - hd_house / 2
    with placed((0, yc, 0)):
        top = wo.shop_box(kt, w, hd_house, 2.15)
        hw, hd = w / 2 - 0.06, hd_house / 2 - 0.06
        with placed((-0.55, -hd + 0.02, 0.19)):
            shoji_panels(kt, "Shoji", 2.4, top - 0.32, panels=4, open_k=0.4)
        k.box("Lit", (1.0, 0.04, 1.6), (-1.2, -hd + 0.4, 1.0), kt.lit, bevel=0)
        # the round window (marumado) on the right, lit
        k.box("WallRight", (1.0, 0.08, top - 0.2), (hw - 0.55, -hd, (top + 0.19) / 2), kt.plaster, bevel=0.01, segments=1)
        k.cyl("Marumado", 0.36, 0.05, (hw - 0.55, -hd - 0.03, 1.25), kt.shoji, verts=20, rot=(math.pi / 2, 0, 0))
        wo.torus("MarumadoRim", 0.38, 0.04, (hw - 0.55, -hd - 0.05, 1.25), kt.dark, rot=(math.pi / 2, 0, 0), seg=20)
        for f in (-0.12, 0.12):
            k.box("MarumadoBar", (0.025, 0.03, 0.7), (hw - 0.55 + f, -hd - 0.06, 1.25), kt.dark, bevel=0)
        k.box("Engawa", (w - 0.2, 0.55, 0.06), (0, -hd - 0.3, 0.42), kt.light, bevel=0.015, segments=1)
        for x in (-hw + 0.1, 0, hw - 0.1):
            k.box("EngawaLeg", (0.08, 0.08, 0.4), (x, -hd - 0.5, 0.2), kt.dark, bevel=0.01, segments=1)
        street_roof(kt, SPAN, hd_house, top, 0.95, eave=0.6, gx=w / 2 - 0.15)
        with placed((0.6, hd_house / 2 - 0.04, 0.19), math.pi):
            plank_door(kt, "BackDoor", 0.9, 1.75)
        wo.lantern(kt, "EaveLantern", (-hw + 0.15, -hd - 0.45, top - 0.55), scale=0.7, paper=kt.paper_white, cord=0.15)
    # the garden
    yw = -d / 2 + 0.1
    yg0, yg1 = yw, yc - hd_house / 2
    k.box("GardenMoss", (w - 0.2, yg1 - yg0 - 0.2, 0.06), (0, (yg0 + yg1) / 2, 0.03), kt.moss, bevel=0.02, segments=1)
    for i, (x, y) in enumerate(((0.95, yg0 + 0.55), (0.7, yg0 + 1.0), (0.3, yg0 + 1.4))):
        k.box("SteppingStone", (0.42, 0.34, 0.08), (x, y, 0.07), kt.stones[i % 3], bevel=0.03, rot=(0, 0, 0.3 * i), segments=1)
    wo.stone_lantern(kt, (1.35, yg1 - 0.45, 0.0), s=0.55)
    wo.garden_stone(kt, (-0.2, yg0 + 1.6, 0.0), s=0.6)
    wo.gnarled_pine(kt, (-1.15, yg0 + 1.0, 0.0), s=0.68, lean=0.7, seed=313)
    # the wall: plaster on a stone foot, a tiled cap; a small roofed gate on the right
    cap_mat = kt.tile
    for x0, x1 in ((-w / 2, 0.45), (1.45, w / 2)):
        k.stone_band("WallFoot", (x1 - x0, 0.32, 0.3), ((x0 + x1) / 2, yw, 0), kt.stones, kt.rnd, course=0.15)
        k.box("Wall", (x1 - x0 - 0.04, 0.24, 1.3), ((x0 + x1) / 2, yw, 0.95), kt.plaster, bevel=0.02, segments=1)
        k.box("WallBand", (x1 - x0 - 0.02, 0.26, 0.06), ((x0 + x1) / 2, yw, 1.25), kt.dark, bevel=0, segments=1)
        k.prism("WallCap", [(-0.3, 0.0), (0.3, 0.0), (0.0, 0.2)], x1 - x0 + 0.1, ((x0 + x1) / 2, yw, 1.6), cap_mat, bevel=0.02)
        k.box("WallCapRidge", (x1 - x0 + 0.12, 0.1, 0.08), ((x0 + x1) / 2, yw, 1.82), k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0.02, segments=1)
    for sx in (-1, 1):  # side walls, so it stands finished alone
        x = sx * (w / 2 - 0.1)
        k.box("SideWall", (0.2, yg1 - yg0, 1.5), (x, (yg0 + yg1) / 2, 0.75), kt.plaster, bevel=0.02, segments=1)
        cap = k.prism("SideWallCap", [(-0.25, 0.0), (0.25, 0.0), (0.0, 0.16)], yg1 - yg0, (x, (yg0 + yg1) / 2, 1.5), cap_mat, bevel=0.02)
        cap.rotation_euler = (0, 0, math.pi / 2)
    gx = 0.95
    for x in (gx - 0.5, gx + 0.5):
        k.box("GatePost", (0.14, 0.14, 2.0), (x, yw, 1.0), kt.charred, bevel=0.02, segments=1)
    k.box("GateBeam", (1.2, 0.14, 0.12), (gx, yw, 1.9), kt.charred, bevel=0.02, segments=1)
    k.board_roof("GateRoof", 1.3, 0.55, 0.22, (gx, yw, 2.02), kt.dark, [k.mat("GateBoard", wo.WOOD_DARK, grain=True)], kt.rnd,
                 overhang=0.2, thickness=0.06)
    for sx in (-1, 1):  # two leaves of a gate standing open inward
        k.box("GateLeaf", (0.45, 0.05, 1.6), (gx + sx * 0.5, yw + 0.28, 0.85), kt.rnd.choice(kt.planks), bevel=0.01, rot=(0, 0, sx * 1.2), segments=1)
    wo.lantern(kt, "GateLantern", (gx + 0.62, yw - 0.12, 1.25), scale=0.6, paper=kt.paper_white, cord=0.35)
    return "town_machiya_c"


def town_machiya_d():
    """A two-storey townhouse with an upper balcony: a bamboo laundry pole with drying cloths, flower pots along the
    rail and by the door (its signature), a string of small lanterns under the balcony, lit shoji on both floors."""
    k.reset()
    kt = TKit(304)
    hw, hd = W / 2 - 0.06, D / 2 - 0.06

    def front(top):
        with placed((-0.95, -hd + 0.02, 0.19)):
            shoji_panels(kt, "Shoji", 1.75, top - 0.35, panels=2, open_k=0.45)
        k.box("Lit", (0.8, 0.04, 1.6), (-1.35, -hd + 0.35, 1.0), kt.lit, bevel=0)
        with placed((0.95, -hd + 0.02, 0.19)):
            plank_door(kt, "Door", 1.7, 0.8)
        wo.lattice(kt, "Koshi", 0.12, hw - 0.07, 1.0, top - 0.16, -hd)
        for x in (1.6, 1.25, -1.65):
            potted(kt, (x, -hd - 0.3, 0.0), s=0.9 + 0.2 * (x > 0), card="leaves_a" if x < 0 else "leaves_c")
        k.box("PlantShelf", (0.9, 0.3, 0.05), (0.6, -hd - 0.25, 0.45), kt.light, bevel=0.01, segments=1)
        for dx in (-0.3, 0.3):
            k.box("PlantShelfLeg", (0.05, 0.05, 0.45), (0.6 + dx, -hd - 0.25, 0.22), kt.dark, bevel=0, segments=1)
        potted(kt, (0.45, -hd - 0.25, 0.48), s=0.7, card="leaves_b")
        potted(kt, (0.78, -hd - 0.25, 0.48), s=0.7)
    top, z1 = townhouse(kt, front, upper="shoji", balcony=True, upper_h=1.65)
    yb = -D / 2 + 0.2 - 0.55 + 0.03  # the balcony's rail line
    zb = top + 0.42
    for x in (-1.5, -0.9, 0.9, 1.5):
        potted(kt, (x, yb + 0.15, zb + 0.03), s=0.75, card="leaves_a" if x < 0 else "leaves_c")
    # the laundry pole on two crossed stakes, cloths hanging
    for x in (-1.6, 1.6):
        for a in (-0.25, 0.25):
            k.box("PoleStake", (0.04, 0.04, 1.2), (x + a * 0.5, yb + 0.05, zb + 0.6), kt.bamboo, bevel=0, rot=(0, a, 0))
    k.cyl("LaundryPole", 0.03, 3.6, (0, yb + 0.05, zb + 1.08), kt.bamboo, verts=8, rot=(0, math.pi / 2, 0))
    cloths = [((0.28, 0.36, 0.56), 0.6, 0.7), ((0.96, 0.92, 0.84), 0.45, 0.5), ((0.90, 0.60, 0.62), 0.5, 0.62), ((0.48, 0.62, 0.46), 0.4, 0.45)]
    x = -1.3
    for i, (col, cw, ch) in enumerate(cloths):
        k.box("Laundry", (cw, 0.025, ch), (x + cw / 2, yb + 0.05, zb + 1.06 - ch / 2), k.mat("Laundry" + str(i), col), bevel=0.008,
              rot=(0.04 * (i % 2), 0, 0), segments=1)
        x += cw + 0.15
    lantern_row(kt, -1.5, 1.5, yb - 0.02, zb - 0.02, 5, scale=0.5, mats=[kt.paper, kt.yellow, kt.paper_white], cord=0.04)
    return "town_machiya_d"


# --- restaurants and food -----------------------------------------------------------------------------------------

def town_noodle_shop():
    """A soba/udon shop: a one-storey shop with a huge brown noren almost to the ground at the door, a giant bowl of
    noodles with chopsticks on the roof as its sign (its signature, lit), a steam vent on the ridge, an open kitchen
    window with a steaming pot, a red lantern, a bench and stacked noodle trays outside."""
    k.reset()
    kt = TKit(311)
    w, d = 4.2, 4.6
    top = wo.shop_box(kt, w, d, 2.15)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    # front: lattice window left, door with the big noren middle, kitchen window right
    k.box("SkirtL", (2 * hw / 3 - 0.1, 0.06, 0.5), (-hw * 2 / 3, -hd, 0.44), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    wo.lattice(kt, "Koshi", -hw + 0.07, -hw / 3 - 0.07, 0.72, top - 0.18, -hd)
    k.box("DoorLit", (2 * hw / 3 - 0.1, 0.04, top - 0.3), (0, -hd + 0.3, (top + 0.19) / 2), kt.lit, bevel=0)
    wo.noren(kt, (0, -hd - 0.06, top - 0.1), 1.3, 1.25, "noren_brown")
    k.box("Counter", (2 * hw / 3 - 0.08, 0.5, 0.08), (hw * 2 / 3, -hd + 0.15, 1.0), kt.light, bevel=0.02, segments=1)
    k.box("CounterBody", (2 * hw / 3 - 0.1, 0.06, 0.8), (hw * 2 / 3, -hd, 0.58), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    k.box("KitchenLit", (2 * hw / 3 - 0.1, 0.04, 1.1), (hw * 2 / 3, hd - 0.4, 1.6), kt.lit, bevel=0)
    k.lathe("Pot", [(0, 0), (0.25, 0), (0.28, 0.3), (0.3, 0.34), (0, 0.34)], (hw * 2 / 3 + 0.2, -hd + 0.6, 1.04), kt.iron, verts=12)
    k.box("PotStand", (0.6, 0.6, 0.9), (hw * 2 / 3 + 0.2, -hd + 0.6, 0.6), k.mat("Clay", (0.66, 0.44, 0.32)), bevel=0.03, segments=1)
    for i in range(3):
        k.blob("Steam", (0.28 - i * 0.05, 0.24 - i * 0.04, 0.2), (hw * 2 / 3 + 0.2 + 0.05 * i, -hd + 0.6, 1.5 + i * 0.22),
               k.mat("Steam", (0.98, 0.97, 0.94)), subdiv=1)
    for i in range(4):
        k.box("Seiro", (0.42, 0.42, 0.09), (hw * 2 / 3 + 0.2, -hd + 0.2, 1.08 + i * 0.1), kt.light if i % 2 else kt.wood, bevel=0.01, segments=1)
    # the pent roof, the main roof with its steam vent
    pent_tiles(kt, "Hisashi", w + 0.3, -d / 2 + 0.3, top + 0.35, 0.9, 0.4, kt.rnd)
    k.box("Fascia", (w + 0.04, d + 0.04, 0.22), (0, 0, top + 0.11), kt.dark, bevel=0.02, segments=1)
    ridge = street_roof(kt, w + 0.4, d, top + 0.22, 1.2, eave=0.5, gx=w / 2 - 0.05)
    k.box("VentBase", (1.0, 0.7, 0.35), (-1.0, 0, ridge + 0.05), kt.plaster, bevel=0.02, segments=1)
    for i in range(5):
        k.box("VentSlat", (0.06, 0.74, 0.22), (-1.4 + i * 0.2, 0, ridge + 0.12), kt.dark, bevel=0, segments=1)
    k.board_roof("VentRoof", 1.1, 0.7, 0.22, (-1.0, 0, ridge + 0.24), kt.dark, kt.planks, kt.rnd, overhang=0.15, thickness=0.05)
    # the giant bowl sign on the front slope, lit
    bz = ridge - 0.35
    by = -0.9
    k.box("BowlStand", (0.12, 0.5, 0.7), (0.8, by + 0.15, bz - 0.15), kt.charred, bevel=0.01, segments=1)
    k.lathe("BigBowl", [(0, 0), (0.3, 0), (0.62, 0.3), (0.72, 0.62), (0.66, 0.64), (0.0, 0.64)], (0.8, by, bz + 0.15),
            k.mat("BowlRed", (0.72, 0.24, 0.20)), verts=20)
    k.cyl("BowlBand", 0.7, 0.07, (0.8, by, bz + 0.68), kt.cream, verts=20)
    k.cyl("Broth", 0.64, 0.04, (0.8, by, bz + 0.76), kt.yellow, verts=20)
    for i in range(5):
        wo.torus("Noodle", 0.13 + 0.03 * i, 0.025, (0.8 + 0.05 * (i - 2), by + 0.04 * (i % 2), bz + 0.8), kt.cream, seg=10, minor_seg=4)
    for dx in (-0.05, 0.05):
        k.box("Chopstick", (0.05, 0.05, 1.3), (0.6 + dx, by + 0.1, bz + 1.2), kt.light, bevel=0, rot=(0, 0.45, 0), segments=1)
    k.box("Naruto", (0.18, 0.18, 0.04), (1.05, by - 0.15, bz + 0.8), k.mat("Naruto", (0.98, 0.88, 0.88)), bevel=0.02, segments=1)
    # outside
    wo.lantern(kt, "RedLantern", (hw + 0.05, -hd - 0.5, top - 0.85), scale=1.4, cord=0.25)
    sign_y = -hd - 0.12
    wo.sign(kt, (-hw - 0.02, sign_y, 1.55), "sign_noodle", (0.42, 0.42), glow=True)
    for x in (-0.9,):
        for dx in (-0.55, 0.55):
            k.box("BenchSupport", (0.1, 0.38, 0.38), (x + dx - 0.5, -hd - 0.75, 0.19), kt.dark, bevel=0.02, segments=1)
        k.box("BenchSeat", (1.5, 0.4, 0.06), (x - 0.5, -hd - 0.75, 0.41), kt.light, bevel=0.015, segments=1)
    barrel_up(kt, (hw + 0.35, 0.8, 0.0), s=1.1)
    for i in range(5):
        k.box("SeiroStack", (0.4, 0.4, 0.09), (hw + 0.35, 0.0, 0.05 + i * 0.1), kt.light if i % 2 else kt.wood, bevel=0.01, segments=1)
    return "town_noodle_shop"


def town_izakaya():
    """A tavern: a low two-storey front whose whole ground floor is hung with a wall of red lanterns (its signature,
    glowing), a cedar ball (sugidama) over the door, a sliding door half open on a warm room, stacked straw sake
    barrels, stools and a barrel table outside, an indigo noren."""
    k.reset()
    kt = TKit(312)
    w, d = 4.4, 4.6
    top = wo.shop_box(kt, w, d, 2.1)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    with placed((-0.55, -hd + 0.02, 0.19)):
        shoji_panels(kt, "Door", 1.5, top - 0.35, panels=2, open_k=0.5)
    k.box("Lit", (1.6, 0.04, 1.7), (-0.55, -hd + 0.45, 1.05), kt.lit, bevel=0)
    wo.noren(kt, (-0.55, -hd - 0.05, top - 0.1), 1.4, 0.5, "noren_indigo")
    wo.lattice(kt, "Koshi", 0.45, hw - 0.07, 0.85, top - 0.18, -hd)
    k.box("Skirt", (hw - 0.52, 0.06, 0.62), ((0.45 + hw - 0.07) / 2, -hd, 0.52), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    k.box("SkirtL", (0.5, 0.06, top - 0.2), (-hw + 0.25, -hd, (top + 0.19) / 2), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
    pent_tiles(kt, "Hisashi", w + 0.3, -d / 2 + 0.35, top + 0.32, 0.95, 0.42, kt.rnd)
    k.box("GroundCeiling", (w - 0.1, d - 0.1, 0.12), (0, 0, top + 0.06), kt.dark, bevel=0.02, segments=1)
    z1 = upper_storey(kt, w, d, top + 0.12, 1.15, front="mushiko")
    street_roof(kt, w + 0.4, d - 0.44, z1, 0.95, y=0.05, eave=0.55, gx=w / 2 - 0.15)
    # the wall of red lanterns: two rows under the eave and a column down each side of the front
    ye = -d / 2 - 0.42
    lantern_row(kt, -hw + 0.1, hw - 0.1, ye, top - 0.12, 7, scale=0.75, cord=0.05)
    for sx in (-1, 1):
        for i in range(3):
            chochin(kt, "SideLantern", (sx * (hw + 0.12), -hd - 0.15, 0.55 + i * 0.4), scale=0.8, cord=0.0)
        k.box("LanternPole", (0.05, 0.05, 1.9), (sx * (hw + 0.12), -hd - 0.15, 1.0), kt.charred, bevel=0, segments=1)
    wo.lantern(kt, "BigLantern", (0.65, -hd - 0.5, top - 1.15), scale=1.5, cord=0.3)
    # the cedar ball
    k.blob("Sugidama", (0.5, 0.5, 0.5), (-0.55, -hd - 0.62, top - 0.55), k.mat("Sugidama", (0.46, 0.56, 0.34)), subdiv=2)
    k.crossed_card("SugidamaLeaves", "pine_a", (0.6, 0.55), (-0.55, -hd - 0.62, top - 0.83))
    k.cyl("SugidamaCord", 0.01, 0.3, (-0.55, -hd - 0.62, top - 0.15), kt.dark, verts=6)
    # sake barrels stacked by the right wall, a barrel table and stools on the left
    xs = hw + 0.45
    for i, (dy, dz) in enumerate(((-0.55, 0), (0.0, 0), (0.55, 0), (-0.28, 0.48), (0.28, 0.48), (0.0, 0.96))):
        komodaru(kt, (xs, dy - 0.6, dz), s=0.95)
    barrel_up(kt, (-hw - 0.2, -hd - 0.75, 0.0), s=1.3)
    k.cyl("TableTop", 0.38, 0.04, (-hw - 0.2, -hd - 0.75, 0.67), kt.light, verts=14)
    k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.02, 0.18), (0.03, 0.2), (0, 0.2)], (-hw - 0.25, -hd - 0.75, 0.69), kt.cream, verts=8)
    for a in (0.6, 2.2, 3.8):
        wo.stool(kt, (-hw - 0.2 + math.cos(a) * 0.65, -hd - 0.75 + math.sin(a) * 0.55, 0.0))
    k.box("MenuBoard", (0.9, 0.05, 0.28), (1.2, -hd - 0.06, top - 0.38), kt.charred, bevel=0.01, segments=1)
    for i in range(5):
        k.box("MenuTag", (0.12, 0.02, 0.22), (0.86 + i * 0.17, -hd - 0.095, top - 0.38), kt.light, bevel=0)
    return "town_izakaya"


def town_dango_shop():
    """A sweets café (kanmidokoro) under a thick straw roof: an open counter of dango and mochi trays with a little
    grill, a giant dango skewer on the ridge as its sign (its signature), a red bench and a red parasol out front, a pink
    noren, paper lanterns."""
    k.reset()
    kt = TKit(313)
    w, d = 3.6, 3.0
    top = wo.shop_box(kt, w, d, 2.0)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    k.box("CounterCore", (w - 0.5, 0.55, 0.62), (0, -hd + 0.38, 0.5), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.3, w / 2 - 0.3, 0.22, 0.8, -hd + 0.1, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, 0.65, 0.07), (0, -hd + 0.38, 0.84), kt.light, bevel=0.025, segments=1)
    wo.mochi_tray(kt, (-0.95, -hd + 0.32, 0.875))
    wo.mochi_tray(kt, (-0.35, -hd + 0.4, 0.875))
    wo.brazier(kt, (0.45, -hd + 0.38, 0.875), kettle=False, grill=True)
    wo.dango_skewers(kt, (0.95, -hd + 0.3, 0.9))
    k.box("BackLit", (w - 0.6, 0.04, 1.2), (0, hd - 0.12, 1.2), kt.lit, bevel=0)
    for z in (1.0, 1.5):
        k.box("BackShelf", (w - 0.6, 0.28, 0.04), (0, hd - 0.3, z), kt.light, bevel=0.01, segments=1)
        for i in range(4):
            k.box("SweetBox", (0.36, 0.22, 0.14), (-1.05 + i * 0.7, hd - 0.3, z + 0.09),
                  k.mat("Lacquer" + str(i % 2), ((0.62, 0.22, 0.18), (0.96, 0.86, 0.66))[i % 2]), bevel=0.012, segments=1)
    wo.noren(kt, (0, -hd - 0.02, top - 0.1), 2.6, 0.5, "noren_pink")
    wo.straw_roof(kt, "Roof", w, d, 1.15, (0, 0, top + 0.02), overhang=0.42, thickness=0.26)
    for sx in (-1, 1):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 1.1)], 0.06, (sx * (w / 2 - 0.02), 0, top + 0.02), kt.wood, bevel=0.012)
    # the giant dango skewer on the ridge, the balls lit
    rz = top + 1.15 + 0.35
    k.cyl("BigSkewer", 0.04, 2.0, (0, -0.05, rz + 0.7), kt.light, verts=8, rot=(0, 0.35, 0))
    for i, tint in enumerate(((0.98, 0.80, 0.82), (0.99, 0.96, 0.88), (0.74, 0.86, 0.56))):
        t = 0.25 + i * 0.32
        k.blob("BigDango", (0.4, 0.4, 0.38), (math.sin(0.35) * (t * 2.0 - 1.0) * 0.5 + 0.0, -0.05, rz + 0.2 + t * 1.55 * math.cos(0.35) * 0.62),
               k.mat("DangoGlow" + str(i), tint, glow=True), subdiv=2)
    k.box("SkewerFoot", (0.3, 0.3, 0.2), (-0.32, -0.05, rz - 0.15), kt.dark, bevel=0.02, segments=1)
    # outside: a red bench, a parasol, a sign, lanterns
    wo.felt_bench(kt, (-0.7, -hd - 1.0, 0.0), length=1.5)
    wo.parasol(kt, (-1.75, -hd - 0.75, 0.0))
    wo.tea_tray(kt, (-0.3, -hd - 1.0, 0.465), cups=2)
    k.box("SignFrame", (0.36, 0.12, 0.46), (hw + 0.12, -hd - 0.08, 1.3), kt.dark, bevel=0.015, segments=1)
    k.card("Sign", "sign_dango", (0.32, 0.42), (hw + 0.12, -hd - 0.145, 1.3), (math.pi / 2, 0, 0), glow=True)
    for x in (-hw + 0.2, hw - 0.2):
        wo.lantern(kt, "Lantern", (x, -hd - 0.38, top - 0.68), cord=0.25)
    return "town_dango_shop"


def yatai_base(kt, length=1.9, depth=0.95, counter=0.92):
    """A street food cart (yatai): a boxy wooden body on two wheels at one end and short legs at the other, a counter
    shelf for the customers along the front, four posts holding a small board roof."""
    hl, hd = length / 2, depth / 2
    k.box("CartBody", (length, depth, counter - 0.25), (0, 0, 0.25 + (counter - 0.25) / 2), kt.wood, bevel=0.02, segments=1)
    k.slats("CartSlat", -hl + 0.05, hl - 0.05, 0.27, counter - 0.04, -hd, kt.planks, kt.rnd)
    k.slats("CartSlat", -hl + 0.05, hl - 0.05, 0.27, counter - 0.04, hd, kt.planks, kt.rnd, face=1)
    k.box("CartTop", (length + 0.06, depth + 0.06, 0.06), (0, 0, counter), kt.light, bevel=0.02, segments=1)
    k.box("CustomerShelf", (length + 0.04, 0.32, 0.05), (0, -hd - 0.14, counter - 0.06), kt.light, bevel=0.015, segments=1)
    for sy in (-1, 1):
        wo.wheel(kt, "Wheel", (hl - 0.35, sy * (hd + 0.06), 0.36), 0.36)
    for sx in (-1,):
        for sy in (-1, 1):
            k.box("CartLeg", (0.08, 0.08, 0.3), (sx * (hl - 0.12), sy * (hd - 0.12), 0.15), kt.dark, bevel=0.01, segments=1)
    k.box("Axle", (0.07, depth + 0.24, 0.07), (hl - 0.35, 0, 0.36), kt.dark, bevel=0.01, segments=1)
    top = 2.05
    for x in (-hl + 0.06, hl - 0.06):
        for y in (-hd + 0.06, hd - 0.06):
            wo.post(kt, x, y, counter, top, size=0.07)
    for y in (-hd + 0.06, hd - 0.06):
        k.box("RoofBeam", (length + 0.04, 0.08, 0.08), (0, y, top - 0.03), kt.dark, bevel=0.015, segments=1)
    k.board_roof("Roof", length + 0.04, depth, 0.3, (0, 0, top + 0.01), kt.dark, kt.planks, kt.rnd, overhang=0.28, thickness=0.06)
    for x in (-(length / 2 + 0.03), length / 2 + 0.03):
        k.prism("Gable", [(-hd, 0.0), (hd, 0.0), (0.0, 0.28)], 0.04, (x, 0, top + 0.01), kt.wood, bevel=0.01)
    return counter, top


def town_yatai_noodle():
    """A street noodle cart (yatai): a small board roof, a short indigo noren along its front eave, a big steaming pot
    on a glowing brazier, bowls, a big red lantern on a pole (its signature), three stools for customers."""
    k.reset()
    kt = TKit(314)
    counter, top = yatai_base(kt)
    k.box("Burner", (0.5, 0.5, 0.2), (0.45, 0.1, counter + 0.13), k.mat("Clay", (0.66, 0.44, 0.32)), bevel=0.03, segments=1)
    k.box("Coals", (0.4, 0.06, 0.1), (0.45, -0.16, counter + 0.12), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0)
    k.lathe("Pot", [(0, 0), (0.22, 0), (0.25, 0.3), (0.27, 0.32), (0, 0.32)], (0.45, 0.1, counter + 0.23), kt.iron, verts=12)
    k.cyl("Lid", 0.2, 0.03, (0.62, 0.0, counter + 0.6), kt.light, verts=12, rot=(0.0, 0.8, 0.0))
    for i in range(3):
        k.blob("Steam", (0.24 - i * 0.04, 0.2 - i * 0.03, 0.16), (0.45 + 0.04 * i, 0.1, counter + 0.68 + i * 0.18),
               k.mat("Steam", (0.98, 0.97, 0.94)), subdiv=1)
    bowl = k.mat("BowlRed", (0.72, 0.24, 0.20))
    for i in range(3):
        k.lathe("Bowl", [(0, 0), (0.05, 0), (0.09, 0.07), (0.0, 0.07)], (-0.6 + i * 0.25, -0.62, counter - 0.03), bowl, verts=10)
    for i in range(4):
        k.lathe("BowlStack", [(0, 0), (0.05, 0), (0.09, 0.07), (0.0, 0.07)], (-0.5, 0.2, counter + 0.03 + i * 0.05), bowl, verts=10)
    k.box("ChopstickPot", (0.1, 0.1, 0.18), (-0.2, 0.25, counter + 0.12), kt.dark, bevel=0.01, segments=1)
    wo.noren(kt, (0, -0.95 / 2 - 0.12, top - 0.02), 1.9, 0.34, "noren_indigo")
    k.box("LanternPole", (0.06, 0.06, 2.6), (-1.15, -0.6, 1.3), kt.charred, bevel=0, segments=1)
    k.box("LanternArm", (0.5, 0.05, 0.05), (-1.3, -0.6, 2.5), kt.charred, bevel=0, segments=1)
    k.box("PoleFoot", (0.3, 0.3, 0.08), (-1.15, -0.6, 0.04), kt.stone_dark, bevel=0.02, segments=1)
    wo.lantern(kt, "RedLantern", (-1.45, -0.6, 1.7), scale=1.5, cord=0.2)
    for x in (-0.6, 0.0, 0.6):
        wo.stool(kt, (x, -1.05, 0.0))
    return "town_yatai_noodle"


def town_yatai_grill():
    """A grilled-skewer cart (yakitori yatai): a long charcoal grill glowing along its front with skewers lying across
    it (its signature), a fan and a sauce pot, plates of skewers, a red noren, a red lantern hanging at the corner, a
    plain bench for customers. No smoke."""
    k.reset()
    kt = TKit(315)
    counter, top = yatai_base(kt, length=2.0, depth=0.9)
    gx, gy = 0.1, -0.15
    k.box("Grill", (1.3, 0.34, 0.16), (gx, gy, counter + 0.11), kt.iron, bevel=0.02, segments=1)
    k.box("GrillCoals", (1.2, 0.26, 0.04), (gx, gy, counter + 0.18), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0)
    meat = k.mat("Yakitori", (0.70, 0.40, 0.24))
    for i in range(9):
        x = gx - 0.55 + i * 0.137
        k.cyl("Skewer", 0.006, 0.42, (x, gy, counter + 0.22), kt.light, verts=6, rot=(math.pi / 2, 0, 0))
        for j in range(3):
            k.box("Meat", (0.05, 0.05, 0.05), (x, gy - 0.08 + j * 0.07, counter + 0.235), meat, bevel=0.015, segments=1)
    k.lathe("SaucePot", [(0, 0), (0.1, 0), (0.12, 0.2), (0, 0.2)], (-0.8, 0.15, counter + 0.03), k.mat("Clay", (0.66, 0.44, 0.32)), verts=10)
    k.box("Uchiwa", (0.24, 0.02, 0.26), (0.85, 0.15, counter + 0.25), kt.cream, bevel=0.01, rot=(0.3, 0, 0.2), segments=1)
    k.box("UchiwaHandle", (0.03, 0.02, 0.2), (0.85, 0.12, counter + 0.07), kt.light, bevel=0, rot=(0.3, 0, 0.2))
    for x in (-0.65, 0.3, 0.75):
        k.box("Plate", (0.26, 0.14, 0.02), (x, -0.62, counter - 0.025), kt.cream, bevel=0.005, segments=1)
        for j in range(2):
            k.cyl("PlateSkewer", 0.006, 0.24, (x - 0.04 + j * 0.08, -0.62, counter), kt.light, verts=6, rot=(0, math.pi / 2, 0.2))
    k.lathe("SakeBottle", [(0, 0), (0.06, 0), (0.07, 0.14), (0.025, 0.26), (0, 0.28)], (-0.45, 0.25, counter + 0.03), kt.cream, verts=8)
    wo.noren(kt, (0, -0.9 / 2 - 0.12, top - 0.02), 2.0, 0.34, "noren_red")
    wo.lantern(kt, "RedLantern", (1.12, -0.6, top - 0.75), scale=1.1, cord=0.32)
    wo.lantern(kt, "WhiteLantern", (-1.12, -0.6, top - 0.6), scale=0.8, paper=kt.paper_white, cord=0.2)
    for dx in (-0.7, 0.7):
        k.box("BenchSupport", (0.1, 0.36, 0.4), (dx, -1.05, 0.2), kt.dark, bevel=0.02, segments=1)
    k.box("BenchSeat", (1.8, 0.38, 0.06), (0, -1.05, 0.43), kt.light, bevel=0.015, segments=1)
    return "town_yatai_grill"


# --- shops (object-prompts section C) ---------------------------------------------------------------------------

def stall_roof_geometry(width, depth, top, rise=0.42, overhang=0.3):
    """Where world_objects.stall_frame's board roof is: (ridge z, slope angle, slope length)."""
    s = math.atan2(rise, depth / 2)
    return top + 0.06 + rise, s, (depth / 2 + overhang) / math.cos(s)


def store_umbrella_lv2():
    """An umbrella shop stall: a shingle-roofed stall with open oiled-paper umbrellas (wagasa) in red, indigo and
    yellow fanned along its roof (its signature) and standing round it, closed umbrellas in a barrel, folded ones on
    the counter, a picture sign, lanterns."""
    k.reset()
    kt = TKit(321)
    w, d = 2.7, 1.5
    top, counter, hd = wo.stall_frame(kt, w, d, roof="boards")
    cols = [(0.84, 0.30, 0.22), (0.30, 0.38, 0.62), (0.96, 0.78, 0.34)]
    rz, s, length = stall_roof_geometry(w - 0.04, d, top)
    for i, x in enumerate((-1.1, -0.55, 0.0, 0.55, 1.1)):  # a fan of open umbrellas standing along the ridge, facing the street
        lift = 0.62 - 0.12 * abs(x)
        k.cyl("FanHandle", 0.02, lift + 0.1, (x * 0.8, 0.0, rz + (lift + 0.1) / 2), kt.dark, verts=6, rot=(0, -0.35 * x, 0))
        wagasa(kt, (x, -0.12, rz + lift + 0.05), 0.52, cols[i % 3], rot=(1.05, -0.4 * x, 0))
    for i in range(5):  # folded umbrellas on the counter
        k.cyl("Folded", 0.045, 0.8, (-0.8 + i * 0.16, -hd + 0.25, counter + 0.08), k.mat("Wagasa" + str(cols[i % 3]), cols[i % 3]), verts=8,
              r2=0.02, rot=(0, math.pi / 2, 0.1 * i))
    for zz, x in ((1.1, -0.6), (1.5, 0.3)):  # open umbrellas hung inside, seen through the front
        wagasa(kt, (x, 0.2, zz + 0.3), 0.35, cols[int(x > 0) + 1], rot=(math.pi / 2 - 0.2, 0, 0))
    barrel_up(kt, (w / 2 + 0.35, -0.3, 0.0), s=1.0)
    for i in range(6):
        a = i * 1.05
        wagasa(kt, (w / 2 + 0.35 + math.cos(a) * 0.08, -0.3 + math.sin(a) * 0.08, 0.15), 0.6, cols[i % 3],
               rot=(math.cos(a) * 0.12, math.sin(a) * 0.12, 0), closed=True)
    for x, y, c, rot in ((-w / 2 - 0.6, -0.75, cols[0], (0.45, -0.25, 0)), (-w / 2 - 0.45, 0.25, cols[2], (0.2, -0.45, 0))):
        k.cyl("UmbrellaPole", 0.022, 1.45, (x, y, 0.72), kt.dark, verts=6)
        wagasa(kt, (x, y, 1.5), 0.6, c, rot=rot)
        k.box("UmbrellaStand", (0.24, 0.24, 0.1), (x, y, 0.05), kt.stone_dark, bevel=0.03, segments=1)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.2, 0.36, "noren_indigo")
    wo.sign(kt, (w / 2 - 0.15, -hd - 0.14, 1.5), "sign_umbrella", (0.4, 0.4), glow=True)
    wo.lantern(kt, "Lantern", (-0.95, -hd - 0.3, top - 0.55), paper=kt.yellow, cord=0.18)
    return "store_umbrella_lv2"


def store_charm_lv2():
    """A charm shop stall (omamori): a stall whose roof edges are lacquered vermilion, rows of small colourful charm
    bags hanging across its front and stepped on the counter (its signature), a roofed rack of blank wooden ema
    plaques, a gold bell, white paper lanterns."""
    k.reset()
    kt = TKit(322)
    w, d = 2.6, 1.4
    top, counter, hd = wo.stall_frame(kt, w, d, roof="boards")
    rz, s, length = stall_roof_geometry(w - 0.04, d, top)
    span = w - 0.04 + 0.6
    for side in (-1, 1):  # vermilion eave boards and bargeboards
        eave = Vector((0, side * math.cos(s) * length, rz - math.sin(s) * length))
        k.box("RedEave", (span + 0.04, 0.06, 0.14), (0, eave.y + side * 0.02, eave.z - 0.02), kt.red, bevel=0.015, segments=1)
        for sx in (-1, 1):
            wo.beam("RedBarge", (sx * (span / 2 + 0.02), 0, rz + 0.08), (sx * (span / 2 + 0.02), eave.y + side * 0.03, eave.z), 0.06, 0.18, kt.red)
    k.box("RedRidge", (span + 0.12, 0.16, 0.1), (0, 0, rz + 0.14), kt.red, bevel=0.03, segments=1)
    for sx in (-1, 1):
        for y in (-hd, hd):
            k.box("RedPost", (0.13, 0.13, top - 0.2), (sx * (w / 2 - 0.08), y, (top + 0.2) / 2), kt.red, bevel=0.02, segments=1)
    bag_cols = [(0.86, 0.30, 0.24), (0.30, 0.40, 0.66), (0.96, 0.78, 0.36), (0.48, 0.66, 0.46), (0.94, 0.66, 0.72), (0.58, 0.40, 0.64)]
    bags = [k.mat("Charm" + str(i), c) for i, c in enumerate(bag_cols)]
    for r, z in enumerate((top - 0.3, top - 0.62)):  # two rods of hanging charms across the front
        k.cyl("CharmRod", 0.018, w - 0.2, (0, -hd - 0.08, z + 0.04), kt.dark, verts=6, rot=(0, math.pi / 2, 0))
        for i in range(12):
            x = -w / 2 + 0.22 + i * (w - 0.44) / 11
            k.box("CharmBag", (0.08, 0.03, 0.12), (x, -hd - 0.08, z - 0.16), bags[(i + r) % 6], bevel=0.01, segments=1)
            k.cyl("CharmCord", 0.006, 0.12, (x, -hd - 0.08, z - 0.04), kt.gold, verts=4)
    for t in range(3):  # stepped stand of charms on the counter
        z = counter + 0.04 + t * 0.12
        y = -hd + 0.18 + t * 0.15
        k.box("CharmStep", (w - 0.5, 0.15, 0.12 * (t + 1)), (0, y, counter + 0.035 + 0.06 * (t + 1)), kt.light, bevel=0.01, segments=1)
        for i in range(10):
            k.box("CharmBagLying", (0.07, 0.03, 0.1), (-0.95 + i * 0.21, y - 0.02, counter + 0.035 + 0.12 * (t + 1) + 0.05), bags[(i + t) % 6], bevel=0.008,
                  rot=(0.3, 0, 0), segments=1)
    # the ema rack beside the stall
    ex = -w / 2 - 0.75
    for sx in (-1, 1):
        k.box("EmaPost", (0.08, 0.08, 1.8), (ex + sx * 0.55, -0.1, 0.9), kt.dark, bevel=0.015, segments=1)
    k.board_roof("EmaRoof", 1.3, 0.45, 0.16, (ex, -0.1, 1.82), kt.dark, [kt.red], kt.rnd, overhang=0.12, thickness=0.04)
    for z in (0.95, 1.4):
        k.box("EmaBar", (1.2, 0.05, 0.05), (ex, -0.1, z), kt.dark, bevel=0, segments=1)
        for i in range(6):
            o = k.prism("Ema", [(-0.06, 0.0), (0.06, 0.0), (0.06, 0.1), (0.0, 0.14), (-0.06, 0.1)], 0.02, (0, 0, 0), kt.light, bevel=0.005)
            o.rotation_euler = (0, 0, math.pi / 2)
            o.location = (ex - 0.425 + i * 0.17, -0.13 - 0.01 * (i % 2), z - 0.2)  # (clear of the chunkier posts)
            k.cyl("EmaCord", 0.005, 0.06, (ex - 0.425 + i * 0.17, -0.13, z - 0.04), kt.red, verts=4)
    k.lathe("Suzu", [(0, 0), (0.07, 0.02), (0.09, 0.08), (0.06, 0.15), (0, 0.17)], (w / 2 - 0.15, -hd - 0.12, top - 0.6), kt.gold, verts=10)
    tube("SuzuRope", [(w / 2 - 0.15, -hd - 0.12, top - 0.43), (w / 2 - 0.15, -hd - 0.12, top - 0.05)], 0.02, kt.red, sides=6)
    for x in (-w / 2 + 0.1, w / 2 - 0.1):
        wo.lantern(kt, "WhiteLantern", (x, -hd - 0.3, 0.75), scale=0.75, paper=kt.paper_white, cord=0.0)
        k.box("LanternStand", (0.05, 0.05, 0.75), (x, -hd - 0.3, 0.375), kt.dark, bevel=0, segments=1)
    return "store_charm_lv2"


def store_lantern_lv2():
    """A lantern shop stall: hung all over with round paper lanterns in red, white and yellow, glowing at night (its
    signature): a row along each eave, a tall stand of stacked lanterns at the side, a half-made lantern frame and a
    roll of paper on the counter."""
    k.reset()
    kt = TKit(323)
    w, d = 2.7, 1.5
    top, counter, hd = wo.stall_frame(kt, w, d, roof="boards")
    mats = [kt.paper, kt.paper_white, kt.yellow]
    lantern_row(kt, -w / 2 + 0.15, w / 2 - 0.15, -hd - 0.16, top - 0.1, 6, scale=0.75, mats=mats, cord=0.06)
    lantern_row(kt, -w / 2 + 0.4, w / 2 - 0.4, -hd + 0.25, top - 0.15, 4, scale=0.95, mats=[kt.yellow, kt.paper, kt.paper_white], cord=0.25)
    for sx in (-1, 1):
        for i in range(3):
            chochin(kt, "SideLantern", (sx * (w / 2 + 0.12), -0.3 + i * 0.32, top - 0.55 - 0.15 * (i % 2)), scale=0.6,
                       paper=mats[(i + (sx > 0)) % 3], cord=0.2 + 0.15 * (i % 2))
        k.box("SideRod", (0.04, 1.1, 0.04), (sx * (w / 2 + 0.12), 0.0, top - 0.1), kt.dark, bevel=0, segments=1)
    # the tall stand of lanterns on the right
    sx = w / 2 + 0.6
    k.box("StandPole", (0.08, 0.08, 2.4), (sx, -0.45, 1.2), kt.dark, bevel=0.015, segments=1)
    k.box("StandFoot", (0.4, 0.4, 0.1), (sx, -0.45, 0.05), kt.stone_dark, bevel=0.02, segments=1)
    for i, z in enumerate((0.75, 1.3, 1.85)):
        k.box("StandArm", (0.7, 0.04, 0.04), (sx, -0.45, z + 0.45), kt.dark, bevel=0, segments=1)
        for dx in (-0.3, 0.3):
            chochin(kt, "StandLantern", (sx + dx, -0.45, z), scale=0.85 - 0.1 * i, paper=mats[(i + (dx > 0)) % 3], cord=0.08)
    # on the counter: a half-made frame (bamboo rings), finished small lanterns, a roll of paper, brushes
    fx, fy, fz = -0.55, -hd + 0.3, counter + 0.04
    for i, (r, z) in enumerate(((0.12, 0.0), (0.18, 0.08), (0.2, 0.2), (0.18, 0.32), (0.12, 0.4))):
        wo.torus("FrameRing", r, 0.008, (fx, fy, fz + z), kt.bamboo, seg=12, minor_seg=4)
    for i in range(6):
        a = i * math.pi / 3
        k.cyl("FrameStick", 0.006, 0.42, (fx + math.cos(a) * 0.17, fy + math.sin(a) * 0.17, fz + 0.2), kt.bamboo, verts=4)
    k.cyl("PaperRoll", 0.06, 0.6, (0.2, -hd + 0.35, counter + 0.1), kt.cream, verts=10, rot=(0, math.pi / 2, 0))
    wo.lantern(kt, "Finished", (0.75, -hd + 0.3, counter + 0.04), scale=0.55, paper=kt.paper, cord=0.0)
    wo.lantern(kt, "Finished", (1.0, -hd + 0.3, counter + 0.04), scale=0.45, paper=kt.yellow, cord=0.0)
    k.box("BrushPot", (0.1, 0.1, 0.14), (-0.95, -hd + 0.45, counter + 0.1), kt.dark, bevel=0.01, segments=1)
    for dx in (-0.02, 0.02):
        k.cyl("Brush", 0.008, 0.2, (-0.95 + dx, -hd + 0.45, counter + 0.25), kt.light, verts=4, rot=(0, dx * 6, 0))
    wo.noren(kt, (0, -hd - 0.06, top - 0.04), 2.2, 0.26, "noren_red")
    return "store_lantern_lv2"


def fish(kt, loc, yaw, s=1.0, mat=None):
    x, y, z = loc
    mat = mat or k.mat("FishSilver", (0.66, 0.72, 0.80))
    c, sn = math.cos(yaw), math.sin(yaw)
    k.blob("Fish", (0.34 * s, 0.1 * s, 0.07 * s), (x, y, z + 0.03 * s), mat, rot=(0, 0, yaw), subdiv=1)
    k.blob("FishTail", (0.08 * s, 0.11 * s, 0.03 * s), (x + c * 0.19 * s, y + sn * 0.19 * s, z + 0.03 * s), mat, rot=(0, 0, yaw), subdiv=1)


def store_fishmonger_lv2():
    """A fishmonger stall: a shingle-roofed stall with a slanted display of fish on crushed ice in wooden trays, a big
    sea bream sign board on the ridge (its signature), dried fish strung under the eave, a big barrel, buckets, an
    indigo noren, a lit picture sign."""
    k.reset()
    kt = TKit(324)
    w, d = 2.7, 1.5
    top, counter, hd = wo.stall_frame(kt, w, d, roof="boards")
    ice = k.mat("Ice", (0.86, 0.94, 0.96))
    fish_mats = [k.mat("FishSilver", (0.66, 0.72, 0.80)), k.mat("FishRed", (0.88, 0.46, 0.40)), k.mat("FishBlue", (0.42, 0.52, 0.66))]
    tilt = 0.32
    with placed((0, -hd + 0.42, counter + 0.22)):
        k.box("IceTray", (w - 0.35, 0.8, 0.1), (0, 0, 0), kt.wood, bevel=0.02, rot=(tilt, 0, 0), segments=1)
        k.box("Ice", (w - 0.45, 0.7, 0.06), (0, 0, 0.05), ice, bevel=0.02, rot=(tilt, 0, 0), segments=1)
        for r in range(2):
            for i in range(6):
                x = -1.0 + i * 0.4 + 0.15 * r
                y = -0.18 + r * 0.32
                z = 0.08 - y * math.tan(tilt) * -1 * -1 + y * math.sin(tilt)
                fish(kt, (x, y, 0.07 + y * math.sin(tilt)), 0.3 * (i % 2) - 0.15, s=0.9, mat=fish_mats[(i + r) % 3])
    k.box("IceTrayLeg", (w - 0.4, 0.06, 0.3), (0, -hd + 0.2, counter + 0.1), kt.dark, bevel=0, segments=1)
    # the sea bream sign on the ridge
    rz, s, length = stall_roof_geometry(w - 0.04, d, top)
    with placed((0, 0, rz + 0.75)):
        k.blob("BreamBody", (1.4, 0.12, 0.72), (0, 0, 0), k.mat("BreamGlow", (0.94, 0.52, 0.42), glow=True), subdiv=2)
        tail = k.mat("BreamTail", (0.86, 0.42, 0.34))
        for sz in (-1, 1):
            k.blob("BreamTail", (0.42, 0.08, 0.22), (0.62, 0, sz * 0.13), tail, rot=(0, sz * 0.6, 0), subdiv=1)
        k.blob("BreamFin", (0.6, 0.06, 0.2), (0.0, 0, 0.3), tail, rot=(0, 0.15, 0), subdiv=1)
        for sy in (-1, 1):
            k.cyl("BreamEye", 0.08, 0.03, (-0.4, sy * 0.045, 0.08), kt.cream, verts=10, rot=(math.pi / 2, 0, 0))
            k.cyl("BreamPupil", 0.04, 0.035, (-0.4, sy * 0.055, 0.08), kt.black, verts=8, rot=(math.pi / 2, 0, 0))
    k.box("BreamPost", (0.08, 0.08, 0.5), (0, 0, rz + 0.25), kt.charred, bevel=0, segments=1)
    # dried fish strung under the front eave
    k.cyl("DryRope", 0.008, w - 0.4, (0, -hd - 0.2, top - 0.25), kt.rope, verts=4, rot=(0, math.pi / 2, 0))
    dried = k.mat("DriedFish", (0.74, 0.62, 0.46))
    for i in range(8):
        x = -w / 2 + 0.4 + i * (w - 0.8) / 7
        k.blob("DriedFish", (0.07, 0.035, 0.24), (x, -hd - 0.2, top - 0.33), dried, subdiv=1)
    barrel_up(kt, (-w / 2 - 0.45, -0.2, 0.0), s=1.5)
    k.cyl("BarrelWater", 0.3, 0.02, (-w / 2 - 0.45, -0.2, 0.75), kt.water, verts=12)
    for i, (x, y) in enumerate(((w / 2 + 0.35, -0.55), (w / 2 + 0.4, 0.05))):
        k.lathe("Bucket", [(0, 0), (0.17, 0), (0.2, 0.28), (0, 0.28)], (x, y, 0.0), kt.wood, verts=10)
        k.cyl("BucketWater", 0.18, 0.02, (x, y, 0.27), kt.water, verts=10)
    fish(kt, (w / 2 + 0.35, -0.55, 0.28), 0.5, s=0.6)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.2, 0.36, "noren_indigo")
    wo.sign(kt, (w / 2 - 0.15, -hd - 0.14, 1.55), "sign_fish", (0.4, 0.4), glow=True)
    wo.lantern(kt, "Lantern", (-0.95, -hd - 0.3, top - 0.55), cord=0.18)
    return "store_fishmonger_lv2"


def store_tofu_lv2():
    """A tofu shop stall: a shingle-roofed stall with a wooden water tank of white tofu blocks, trays of golden fried
    tofu, a steaming soy-milk pot, a white noren and a pair of tall white lanterns (its signature: all white and clean,
    glowing at night), buckets of water."""
    k.reset()
    kt = TKit(325)
    w, d = 2.6, 1.4
    top, counter, hd = wo.stall_frame(kt, w, d, roof="boards")
    tofu = k.mat("Tofu", (0.98, 0.97, 0.92))
    fried = k.mat("FriedTofu", (0.90, 0.66, 0.32))
    tx, ty = -0.5, -hd + 0.32
    k.box("Tank", (1.1, 0.55, 0.3), (tx, ty, counter + 0.15), kt.wood, bevel=0.02, segments=1)
    k.box("TankWater", (1.0, 0.45, 0.02), (tx, ty, counter + 0.27), kt.water, bevel=0)
    for i in range(4):
        for j in range(2):
            k.box("TofuBlock", (0.16, 0.13, 0.1), (tx - 0.35 + i * 0.23, ty - 0.1 + j * 0.2, counter + 0.27), tofu, bevel=0.015, segments=1)
    for i, x in enumerate((0.45, 0.95)):
        k.box("Tray", (0.42, 0.32, 0.04), (x, -hd + 0.3, counter + 0.055), kt.light, bevel=0.01, segments=1)
        for a in range(3):
            for b in range(2):
                k.box("FriedTofu", (0.11, 0.1, 0.05), (x - 0.12 + a * 0.12, -hd + 0.24 + b * 0.12, counter + 0.1 + 0.02 * ((a + b) % 2)), fried,
                      bevel=0.012, segments=1)
    wo.brazier(kt, (0.7, hd - 0.4, counter + 0.035), kettle=False)
    k.lathe("SoyPot", [(0, 0), (0.18, 0), (0.2, 0.24), (0, 0.24)], (0.7, hd - 0.4, counter + 0.27), kt.iron, verts=12)
    for i in range(2):
        k.blob("Steam", (0.2 - i * 0.04, 0.18, 0.14), (0.72, hd - 0.4, counter + 0.6 + i * 0.16), k.mat("Steam", (0.98, 0.97, 0.94)), subdiv=1)
    k.box("Scoop", (0.04, 0.3, 0.03), (tx + 0.62, ty, counter + 0.31), kt.bamboo, bevel=0, rot=(0.3, 0, 0.3))
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.2, 0.48, "noren_white")
    for sx in (-1, 1):
        x = sx * (w / 2 + 0.3)
        k.box("LanternPost", (0.07, 0.07, 1.4), (x, -hd - 0.1, 0.7), kt.dark, bevel=0.01, segments=1)
        k.box("LanternFoot", (0.28, 0.28, 0.08), (x, -hd - 0.1, 0.04), kt.stone_dark, bevel=0.02, segments=1)
        k.lathe("TallLantern", [(0, 0), (0.14, 0.02), (0.18, 0.2), (0.18, 0.5), (0.14, 0.68), (0, 0.7)], (x, -hd - 0.1, 1.42), kt.paper_white, verts=12)
        for z in (1.42, 2.12):
            k.cyl("TallLanternCap", 0.14, 0.05, (x, -hd - 0.1, z), kt.dark, verts=10)
    for i, (x, y) in enumerate(((-w / 2 - 0.35, 0.3), (-w / 2 - 0.3, -0.25))):
        k.lathe("Bucket", [(0, 0), (0.17, 0), (0.2, 0.28), (0, 0.28)], (x, y, 0.0), kt.wood, verts=10)
        k.cyl("BucketWater", 0.18, 0.02, (x, y, 0.27), kt.water, verts=10)
    return "store_tofu_lv2"


# --- rest and town life -------------------------------------------------------------------------------------------

def gate_small(kt, loc, width=1.3, h=2.1):
    """A small roofed gate (kabuki-mon): two posts, a beam and a board roof, its leaves standing open."""
    x, y, z = loc
    for sx in (-1, 1):
        k.box("GatePost", (0.15, 0.15, h), (x + sx * width / 2, y, z + h / 2), kt.charred, bevel=0.02, segments=1)
    k.box("GateBeam", (width + 0.3, 0.16, 0.14), (x, y, z + h - 0.1), kt.charred, bevel=0.02, segments=1)
    tiled_gable("GateRoof", width + 0.2, 0.5, 0.25, (x, y, z + h + 0.0), kt.tile, overhang=0.2, rnd=kt.rnd)
    for sx in (-1, 1):
        k.box("GateLeaf", (width / 2 - 0.05, 0.05, h - 0.35), (x + sx * (width / 2 - 0.05), y + 0.32, z + (h - 0.35) / 2 + 0.05),
              kt.rnd.choice(kt.planks), bevel=0.01, rot=(0, 0, -sx * 1.3), segments=1)


def town_ryokan():
    """A big two-storey inn (ryokan), 9 x 7: walls of lit shoji on both floors, a wide balcony across the upper front
    and down its right side, a hip-and-gable teal roof, an entrance porch with a big noren, eave lanterns, and in front
    a forecourt with a bamboo fence, a roofed garden gate, stepping stones, a stone lantern and a small pine (its
    signature: the glowing paper house behind the gate)."""
    k.reset()
    kt = TKit(331)
    w, d = 9.0, 7.0
    top = wo.shop_box(kt, w, d, 2.25)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    for x0, x1 in ((-hw + 0.1, -1.0), (1.0, hw - 0.1)):
        with placed(((x0 + x1) / 2, -hd + 0.02, 0.19)):
            shoji_panels(kt, "Shoji", x1 - x0, top - 0.32, panels=3)
    k.box("EntranceLit", (2.0, 0.04, top - 0.3), (0, -hd + 0.6, (top + 0.19) / 2), kt.lit, bevel=0)
    for sx in (-1, 1):  # side and back: lit shoji windows
        with placed((sx * (hw + 0.02), 0.0, 0.9), -sx * math.pi / 2 if False else (math.pi / 2 if sx > 0 else -math.pi / 2)):
            shoji_panels(kt, "SideWin", 3.0, 1.0, panels=3)
    with placed((-2.0, hd + 0.02, 0.9), math.pi):
        shoji_panels(kt, "BackWin", 3.0, 1.0, panels=4)
    with placed((2.2, hd + 0.02, 0.19), math.pi):
        plank_door(kt, "BackDoor", 1.0, 1.8)
    # the porch
    py = -hd - 1.2
    for sx in (-1, 1):
        wo.post(kt, sx * 1.15, py, 0.0, top + 0.2, size=0.16)
    k.box("PorchFloor", (2.6, 1.3, 0.2), (0, py + 0.55, 0.1), kt.stone, bevel=0.03, segments=1)
    with placed((0, py + 0.6, top + 0.18)):
        before = _names()
        tiled_gable("PorchRoof", 1.3, 2.6, 0.6, (0, 0, 0), kt.tile, overhang=0.25, rnd=kt.rnd)
        k.prism("PorchGable", [(-1.3, 0.0), (1.3, 0.0), (0.0, 0.58)], 0.06, (0, 0, 0), kt.charred, bevel=0.01)
    for o in bpy.data.objects:  # turn the porch roof so its gable faces the street
        if o.name not in before:
            o.matrix_world = Matrix.Translation(Vector((0, py + 0.6, 0))) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ \
                Matrix.Translation(Vector((0, -(py + 0.6), 0))) @ o.matrix_world
    k.box("PorchBeam", (2.5, 0.16, 0.18), (0, py, top + 0.1), kt.charred, bevel=0.02, segments=1)
    k.box("PorchSideBeam", (0.14, 1.4, 0.16), (1.15, py + 0.65, top + 0.1), kt.charred, bevel=0.02, segments=1)
    k.box("PorchSideBeam", (0.14, 1.4, 0.16), (-1.15, py + 0.65, top + 0.1), kt.charred, bevel=0.02, segments=1)
    k.cyl("PorchCrest", 0.18, 0.04, (0, py - 0.14, top + 0.55), kt.gold, verts=14, rot=(math.pi / 2, 0, 0))
    wo.noren(kt, (0, -hd - 0.05, top - 0.1), 2.0, 0.9, "noren_indigo")
    for sx in (-1, 1):
        wo.lantern(kt, "PorchLantern", (sx * 1.15, py - 0.2, top - 0.75), scale=1.0, paper=kt.paper_white, cord=0.25)
    # between floors: a pent roof, the upper floor, its balcony, the main roof
    pent_tiles(kt, "Hisashi", w + 0.5, -d / 2 + 0.35, top + 0.3, 0.85, 0.36, kt.rnd, step=0.3)
    k.box("GroundCeiling", (w - 0.1, d - 0.1, 0.12), (0, 0, top + 0.06), kt.dark, bevel=0.02, segments=1)
    z0, uh = top + 0.12, 1.9
    z1 = z0 + uh
    yf, yb = -d / 2 + 0.6, d / 2 - 0.2
    uw = w - 0.4
    k.box("UpperBody", (uw, yb - yf, uh), (0, (yf + yb) / 2, z0 + uh / 2), kt.plaster, bevel=0.02, segments=1)
    for x in (-uw / 2, -uw / 6, uw / 6, uw / 2):
        k.box("UpperPost", (0.14, 0.14, uh), (x, yf - 0.04, z0 + uh / 2), kt.dark, bevel=0.02, segments=1)
    for x0 in (-uw / 2, -uw / 6, uw / 6):
        with placed((x0 + uw / 6, yf - 0.02, z0 + 0.15)):
            shoji_panels(kt, "UpperShoji", uw / 3 - 0.2, uh - 0.4, panels=3)
    with placed((uw / 2 + 0.02, (yf + yb) / 2, z0 + 0.4), math.pi / 2):
        shoji_panels(kt, "UpperSide", 3.2, uh - 0.8, panels=3)
    with placed((-uw / 2 - 0.02, (yf + yb) / 2, z0 + 0.4), -math.pi / 2):
        shoji_panels(kt, "UpperSide", 3.2, uh - 0.8, panels=3)
    with placed((0, yb + 0.02, z0 + 0.4), math.pi):
        shoji_panels(kt, "UpperBack", 4.0, uh - 0.8, panels=4)
    k.box("UpperBeam", (uw + 0.1, yb - yf + 0.1, 0.14), (0, (yf + yb) / 2, z1 - 0.07), kt.dark, bevel=0.02, segments=1)
    wo.balcony(kt, w - 0.1, yf - 0.05, top + 0.45, depth=0.75)
    with placed((0, 0, 0)):
        bb = _names()
        wo.balcony(kt, yb - yf + 0.5, uw / 2 + 0.05, top + 0.45, depth=0.6)
    for o in bpy.data.objects:  # the side balcony: the same piece turned to the right side
        if o.name not in bb:
            o.matrix_world = Matrix.Translation(Vector((0, (yf + yb) / 2, 0))) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ o.matrix_world
    lantern_row(kt, -3.6, 3.6, yf - 0.75, z1 - 0.15, 7, scale=0.7, mats=[kt.paper_white, kt.paper], cord=0.15)
    with placed((0, (yf + yb) / 2, 0)):
        irimoya(kt, "Roof", (uw / 2 + 0.85, (yb - yf) / 2 + 0.85), (uw / 2 - 1.2, (yb - yf) / 2 - 1.3), z1 + 0.05, z1 + 0.95, 1.1, kt.tile,
                upturn=0.3, flare=0.25, sag=0.1, thick=0.18, rib_step=0.7, step=0.3)
    # forecourt: bamboo fence with a roofed gate, stepping stones, a stone lantern, a pine
    fy = -d / 2 - 2.3
    bam = k.mat("BambooFence", (0.70, 0.66, 0.42))
    for x0, x1 in ((-w / 2, -0.9), (0.9, w / 2)):
        n = int((x1 - x0) / 0.13)
        for i in range(n + 1):
            k.box("FenceStake", (0.06, 0.06, 0.95), (x0 + (x1 - x0) * i / n, fy, 0.475), bam, bevel=0)
        for z in (0.35, 0.8):
            k.box("FenceRail", (x1 - x0, 0.05, 0.05), ((x0 + x1) / 2, fy - 0.04, z), kt.dark, bevel=0, segments=1)
    gate_small(kt, (0, fy, 0), width=1.5, h=2.3)
    for i in range(4):
        y = fy + 0.5 + i * 0.4
        k.box("SteppingStone", (0.5, 0.32, 0.08), (0.1 * (i % 2) - 0.05, y, 0.04), kt.stones[i % 3], bevel=0.03, rot=(0, 0, 0.2 * i), segments=1)
    wo.stone_lantern(kt, (2.6, fy + 1.1, 0.0), s=0.75)
    wo.gnarled_pine(kt, (-3.0, fy + 1.0, 0.0), s=0.75, lean=0.8, seed=331)
    wo.garden_stone(kt, (-1.7, fy + 1.3, 0.0), s=0.7)
    return "town_ryokan"


def town_sento():
    """A public bathhouse (sentō): a tall single storey, a curved karahafu porch roof over the entrance with a big noren
    split in two colours, lit high lattice windows and a steam monitor along the ridge, a tall brick chimney at the
    back right (its signature with the karahafu), a boiler shed with a stack of firewood."""
    k.reset()
    kt = TKit(332)
    w, d = 6.0, 7.0
    top = wo.shop_box(kt, w, d, 3.1, open_front=False)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    for sx in (-1, 1):  # high lit windows along both sides
        for i in range(2):
            with placed((sx * (hw + 0.03), -1.4 + i * 2.8, 2.3), math.pi / 2 if sx > 0 else -math.pi / 2):
                wo.lattice(kt, "HighWin", -0.6, 0.6, 0.0, 0.7, -0.02)
    for x in (-1.9, 1.9):
        with placed((x, -hd - 0.03, 2.3)):
            wo.lattice(kt, "HighWin", -0.6, 0.6, 0.0, 0.7, -0.02)
    k.box("Fascia", (w + 0.04, d + 0.04, 0.2), (0, 0, top + 0.1), kt.dark, bevel=0.02, segments=1)
    ridge = street_roof(kt, w + 0.6, d, top + 0.2, 2.0, eave=0.6, mat=kt.tile_dark, gx=w / 2 - 0.05)
    # the steam monitor along the ridge (koshi-yane)
    mz = ridge - 0.1
    k.box("MonitorBody", (3.2, 0.9, 0.5), (0, 0, mz + 0.25), kt.plaster, bevel=0.02, segments=1)
    for sy in (-1, 1):
        wo.lattice(kt, "MonitorLattice", -1.4, 1.4, mz + 0.08, mz + 0.45, sy * 0.47) if sy < 0 else \
            [k.box("MonitorLit", (2.8, 0.03, 0.37), (0, 0.47, mz + 0.27), kt.shoji, bevel=0)]
    tiled_gable("MonitorRoof", 3.4, 0.9, 0.35, (0, 0, mz + 0.5), kt.tile_dark, overhang=0.25, rnd=kt.rnd, step=0.3)
    # the karahafu porch
    pw = 3.2
    for x in (-pw / 2 + 0.15, pw / 2 - 0.15):
        for y in (-hd - 1.45, -hd - 0.15):
            wo.post(kt, x, y, 0.0, 2.75, size=0.18)
    k.box("PorchFloor", (pw + 0.2, 1.7, 0.2), (0, -hd - 0.8, 0.1), kt.stone, bevel=0.03, segments=1)
    k.box("PorchBeam", (pw + 0.2, 0.2, 0.22), (0, -hd - 1.45, 2.75), kt.charred, bevel=0.02, segments=1)
    for sx in (-1, 1):
        k.box("PorchSideBeam", (0.18, 1.5, 0.2), (sx * (pw / 2 - 0.15), -hd - 0.8, 2.75), kt.charred, bevel=0.02, segments=1)
    karahafu(kt, "Karahafu", pw + 0.9, -hd + 0.2, -hd - 1.85, 2.95, 1.05, kt.tile_dark)
    k.box("PorchWall", (pw - 0.2, 0.08, 2.5), (0, -hd - 0.02, 1.4), kt.charred, bevel=0.01, segments=1)
    k.box("EntranceLit", (2.4, 0.04, 2.2), (0, -hd - 0.08, 1.3), kt.lit, bevel=0)
    wo.noren(kt, (-0.6, -hd - 0.12, 2.55), 1.15, 1.3, "noren_indigo", rod=False)
    wo.noren(kt, (0.6, -hd - 0.12, 2.55), 1.15, 1.3, "noren_red", rod=False)
    k.box("NorenRod", (2.6, 0.05, 0.05), (0, -hd - 0.12, 2.57), kt.dark, bevel=0.012, segments=1)
    k.box("SentoPlaque", (1.1, 0.08, 0.45), (0, -hd - 1.52, 3.15), kt.light, bevel=0.02, segments=1)
    k.cyl("PlaqueCrest", 0.15, 0.03, (0, -hd - 1.57, 3.15), kt.red, verts=12, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        wo.lantern(kt, "PorchLantern", (sx * (pw / 2 - 0.15), -hd - 1.6, 1.85), scale=0.9, paper=kt.paper_white, cord=0.3)
    # the chimney: brick courses, a dark band at the top
    cx, cy = 2.1, d / 2 + 0.9
    bricks = [k.mat("Brick0", BRICK), k.mat("Brick1", tuple(c * 0.92 for c in BRICK)), k.mat("Brick2", tuple(min(1, c * 1.06) for c in BRICK))]
    k.stone_band("ChimneyFoot", (1.5, 1.5, 0.5), (cx, cy, 0), kt.stones, kt.rnd, course=0.25)
    n = 16
    H = 9.5
    for i in range(n):
        z0 = 0.5 + (H - 0.5) * i / n
        z1 = 0.5 + (H - 0.5) * (i + 1) / n
        s0 = 1.1 - 0.35 * i / n
        k.box("Chimney", (s0, s0, z1 - z0 + 0.005), (cx, cy, (z0 + z1) / 2), bricks[i % 3], bevel=0.01, segments=1)
    k.box("ChimneyBand", (0.9, 0.9, 0.2), (cx, cy, H - 0.6), kt.charred, bevel=0.02, segments=1)
    k.box("ChimneyTop", (0.86, 0.86, 0.25), (cx, cy, H + 0.05), kt.charred, bevel=0.02, segments=1)
    k.box("ChimneySoot", (0.6, 0.6, 0.04), (cx, cy, H + 0.18), kt.black, bevel=0)
    # the boiler shed behind, firewood
    k.box("ShedBody", (2.2, 1.6, 2.0), (-0.6, d / 2 + 0.85, 1.0), kt.rnd.choice(kt.planks), bevel=0.02, segments=1)
    pent_tiles(kt, "ShedRoof", 2.6, 0.0, 2.3, 1.9, 0.5, kt.rnd, material=kt.tile_dark)
    shed_roof = [o for o in bpy.data.objects if o.name.startswith("ShedRoof")]
    for o in shed_roof:  # the pent roof slopes toward -Y; turn it to slope away from the bath
        o.matrix_world = Matrix.Translation(Vector((-0.6, d / 2 - 0.05, 0))) @ Matrix.Rotation(math.pi, 4, "Z") @ o.matrix_world
    k.box("FireMouth", (0.6, 0.05, 0.5), (-0.6, d / 2 + 1.66, 0.4), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0)
    log = k.mat("Log", (0.66, 0.50, 0.36))
    for r in range(3):
        for i in range(5 - r):
            k.cyl("Firewood", 0.07, 0.6, (-2.6 + i * 0.15 + r * 0.075, d / 2 + 0.6, 0.07 + r * 0.13), log, verts=6, rot=(math.pi / 2, 0, 0))
    return "town_sento"


def town_tea_pavilion():
    """An open rest pavilion (azumaya): four round log posts on a stone floor, a thick thatched hipped roof with a
    finial (its signature silhouette), benches on three sides, a low table with tea, a paper lantern hanging inside."""
    k.reset()
    kt = TKit(333)
    s = 3.2
    k.stone_band("Floor", (s + 0.4, s + 0.4, 0.2), (0, 0, 0), kt.stones, kt.rnd, course=0.1)
    p = s / 2 - 0.15
    bark = k.mat("LogPost", (0.56, 0.42, 0.32), grain=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.cyl("Post", 0.1, 2.3, (sx * p, sy * p, 0.2 + 1.15), bark, verts=10, rot=kt.lean(0.015))
    for sy in (-1, 1):
        k.box("Beam", (s, 0.14, 0.16), (0, sy * p, 2.42), kt.dark, bevel=0.02, segments=1)
        k.box("Beam", (0.14, s, 0.16), (sy * p, 0, 2.42), kt.dark, bevel=0.02, segments=1)
    rect_hip("Roof", (0.2, 0.2), (s / 2 + 0.75, s / 2 + 0.75), 2.5, 3.85, kt.straw[1], upturn=0.08, flare=0.08, sag=0.05, thick=0.38,
             n=6, ribs=False, hip_mat=k.mat("StrawDark", wo.STRAW_DARK))
    for side in range(4):  # a band of darker straw near the eaves
        ang = side * math.pi / 2
        k.box("EaveBand", (s + 1.35, 0.1, 0.06), (math.sin(ang) * (s / 2 + 0.45), -math.cos(ang) * (s / 2 + 0.45), 2.72),
              kt.straw[0], bevel=0.02, rot=(-0.6, 0, ang), segments=1)
    k.cyl("RoofCap", 0.45, 0.4, (0, 0, 3.95), k.mat("StrawDark", wo.STRAW_DARK), verts=4, r2=0.15, rot=(0, 0, math.pi / 4))
    k.box("CapBoard", (0.5, 0.5, 0.08), (0, 0, 4.18), kt.charred, bevel=0.02, segments=1)
    k.lathe("Finial", [(0, 0), (0.1, 0), (0.12, 0.1), (0.06, 0.25), (0, 0.32)], (0, 0, 4.22), kt.bronze, verts=10)
    # benches on three sides (open at the front), a table, tea, the lantern
    for sx, yaw in ((-1, math.pi / 2), (1, math.pi / 2)):
        k.box("BenchSeat", (0.42, s - 0.6, 0.06), (sx * (p - 0.25), 0.1, 0.62), kt.light, bevel=0.015, segments=1)
        for y in (-1.0, 1.1):
            k.box("BenchLeg", (0.36, 0.08, 0.4), (sx * (p - 0.25), y, 0.4), kt.dark, bevel=0.01, segments=1)
    k.box("BenchSeat", (s - 1.2, 0.42, 0.06), (0, p - 0.25, 0.62), kt.light, bevel=0.015, segments=1)
    for x in (-0.8, 0.8):
        k.box("BenchLeg", (0.08, 0.36, 0.4), (x, p - 0.25, 0.4), kt.dark, bevel=0.01, segments=1)
    k.box("TableTop", (0.9, 0.6, 0.05), (0, 0.15, 0.62), kt.dark, bevel=0.015, segments=1)
    for dx in (-0.35, 0.35):
        k.box("TableLeg", (0.06, 0.5, 0.4), (dx, 0.15, 0.4), kt.dark, bevel=0.01, segments=1)
    wo.tea_tray(kt, (0.05, 0.15, 0.645))
    wo.lantern(kt, "HangingLantern", (0, 0, 1.7), scale=0.9, paper=kt.paper_white, cord=0.65)
    k.box("CrossTie", (s - 0.2, 0.08, 0.08), (0, 0, 2.42), kt.dark, bevel=0, segments=1)
    return "town_tea_pavilion"


def town_well_plaza():
    """A town well (ido-bata): a round stone well curb on square paving, a small tiled gable roof on two posts with a
    pulley, a rope and a bucket (its signature), more buckets, a stone basin with water and a bamboo ladle, a lantern."""
    k.reset()
    kt = TKit(334)
    stone_floor(kt, 3.4, 3.4, step=0.68)
    st = k.mat("WellStone", (0.70, 0.68, 0.62))
    k.lathe("WellCurb", [(0, 0), (0.62, 0), (0.64, 0.7), (0.6, 0.78), (0.5, 0.78), (0.5, 0.3), (0, 0.3)], (0, 0, 0.06), st, verts=20)
    k.cyl("WellWater", 0.5, 0.02, (0, 0, 0.55), kt.water, verts=16)
    k.box("WellLid", (0.62, 0.24, 0.05), (0.2, 0.3, 0.86), kt.light, bevel=0.01, rot=(0, 0, 0.3), segments=1)
    for sx in (-1, 1):
        k.box("WellPost", (0.14, 0.14, 2.3), (sx * 0.85, 0, 1.2), kt.dark, bevel=0.02, rot=kt.lean(), segments=1)
    k.box("WellBeam", (2.0, 0.14, 0.16), (0, 0, 2.3), kt.charred, bevel=0.02, segments=1)
    tiled_gable("WellRoof", 2.0, 1.3, 0.5, (0, 0, 2.4), kt.tile, overhang=0.25, rnd=kt.rnd)
    for sx in (-1, 1):
        k.prism("WellGable", [(-0.65, 0.0), (0.65, 0.0), (0.0, 0.48)], 0.05, (sx * 1.0, 0, 2.4), kt.wood, bevel=0.01)
    k.cyl("Pulley", 0.13, 0.06, (0, 0, 2.1), kt.light, verts=12, rot=(math.pi / 2, 0, 0))
    k.box("PulleyHolder", (0.06, 0.12, 0.25), (0, 0, 2.2), kt.iron, bevel=0, segments=1)
    k.cyl("Rope", 0.012, 1.4, (0.13, 0, 1.38), kt.rope, verts=4)
    k.cyl("Rope", 0.012, 1.0, (-0.13, 0, 1.6), kt.rope, verts=4)
    k.lathe("Bucket", [(0, 0), (0.14, 0), (0.16, 0.24), (0, 0.24)], (0.13, 0, 0.45), kt.wood, verts=10)
    k.box("BucketBail", (0.3, 0.02, 0.02), (0.13, 0, 0.75), kt.dark, bevel=0)
    for i, (x, y) in enumerate(((-1.0, -0.8), (-1.25, -0.5), (1.0, 0.9))):
        k.lathe("Bucket", [(0, 0), (0.15, 0), (0.18, 0.26), (0, 0.26)], (x, y, 0.06), kt.wood, verts=10)
        k.cyl("BucketHoop", 0.17, 0.03, (x, y, 0.2), kt.charred, verts=10)
    # the stone basin
    bx, by = 1.0, -1.05
    k.box("Basin", (1.1, 0.6, 0.55), (bx, by, 0.335), st, bevel=0.06, segments=2)
    k.box("BasinWater", (0.9, 0.42, 0.02), (bx, by, 0.6), kt.water, bevel=0)
    k.cyl("Ladle", 0.015, 0.5, (bx - 0.1, by, 0.66), kt.bamboo, verts=6, rot=(0, math.pi / 2, 0))
    k.cyl("LadleCup", 0.05, 0.08, (bx + 0.15, by, 0.66), kt.bamboo, verts=8)
    wo.lantern(kt, "WellLantern", (-0.85, -0.25, 1.4), scale=0.7, paper=kt.paper_white, cord=0.7)
    k.box("LanternArm", (0.06, 0.4, 0.05), (-0.85, -0.12, 2.15), kt.dark, bevel=0, segments=1)
    return "town_well_plaza"


def town_notice_board():
    """A notice board (kōsatsu): two posts on stone feet, a wide panel of blank boards, a small tiled roof (its
    signature), a low stake fence before it, a lantern hanging at one end."""
    k.reset()
    kt = TKit(335)
    w = 2.4
    for sx in (-1, 1):
        k.box("BoardFoot", (0.36, 0.36, 0.2), (sx * w / 2, 0, 0.1), kt.stone_dark, bevel=0.03, segments=1)
        k.box("BoardPost", (0.16, 0.16, 2.6), (sx * w / 2, 0, 1.4), kt.charred, bevel=0.02, rot=kt.lean(0.006), segments=1)
    k.box("Panel", (w, 0.08, 1.15), (0, 0, 1.75), kt.dark, bevel=0.02, segments=1)
    for i in range(4):
        h = (0.85, 0.75, 0.9, 0.7)[i]
        k.box("Notice", (0.5, 0.03, h), (-0.85 + i * 0.57, -0.055, 1.78 + (0.9 - h) / 2 * (i % 2)), kt.light if i % 2 else kt.cream, bevel=0.01, segments=1)
    k.box("PanelTopBeam", (w + 0.3, 0.14, 0.12), (0, 0, 2.39), kt.charred, bevel=0.02, segments=1)
    tiled_gable("BoardRoof", w + 0.2, 0.55, 0.32, (0, 0, 2.45), kt.tile, overhang=0.22, rnd=kt.rnd)
    for sx in (-1, 1):
        k.prism("BoardGable", [(-0.28, 0.0), (0.28, 0.0), (0.0, 0.3)], 0.04, (sx * (w / 2 + 0.1), 0, 2.45), kt.wood, bevel=0.01)
    for sx in (-1, 1):
        for y in (-0.8,):
            pass
    xs = [-w / 2 - 0.1 + i * (w + 0.2) / 9 for i in range(10)]
    for x in xs:
        k.box("FenceStake", (0.07, 0.07, 0.6), (x, -0.75, 0.3), kt.wood, bevel=0.01, rot=kt.lean(0.02), segments=1)
    k.box("FenceRail", (w + 0.3, 0.05, 0.05), (0, -0.78, 0.48), kt.dark, bevel=0, segments=1)
    k.box("LanternArm", (0.5, 0.06, 0.06), (w / 2 + 0.2, -0.05, 2.25), kt.dark, bevel=0, segments=1)
    wo.lantern(kt, "NoticeLantern", (w / 2 + 0.38, -0.05, 1.7), scale=0.75, paper=kt.paper_white, cord=0.25)
    return "town_notice_board"


def town_fire_tower():
    """A fire watchtower (hinomi-yagura) about 9 m tall: four splayed legs on stone feet, X braces in every bay, a
    ladder up the front, a lookout deck with a railing, a little hipped roof and the alarm bell hanging under it (its
    signature), a lantern at the lookout."""
    k.reset()
    kt = TKit(336)
    b, t, zt = 1.25, 0.8, 6.3
    legs = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("LegFoot", (0.5, 0.5, 0.3), (sx * b, sy * b, 0.15), kt.stone_dark, bevel=0.04, segments=1)
            legs.append((Vector((sx * b, sy * b, 0.3)), Vector((sx * t, sy * t, zt))))
            wo.beam("Leg", (sx * b, sy * b, 0.25), (sx * t, sy * t, zt + 1.6), 0.2, 0.2, kt.charred, bevel=0.02)

    def at(sx, sy, z):
        f = (z - 0.3) / (zt - 0.3)
        r = b + (t - b) * f
        return Vector((sx * r, sy * r, z))
    levels = (0.9, 2.7, 4.5, zt)
    for z in levels:
        for (ax, ay), (bx_, by_) in ((((-1, -1)), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            wo.beam("Tie", at(ax, ay, z), at(bx_, by_, z), 0.13, 0.15, kt.dark)
    for z0, z1 in zip(levels, levels[1:]):
        for (ax, ay), (bx_, by_) in ((((-1, -1)), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            if (ax, ay) == (-1, -1) and (bx_, by_) == (1, -1):
                continue  # the front stays open for the ladder
            wo.beam("Brace", at(ax, ay, z0), at(bx_, by_, z1), 0.08, 0.09, kt.wood)
            wo.beam("Brace", at(bx_, by_, z0), at(ax, ay, z1), 0.08, 0.09, kt.wood)
    # the ladder up the front, leaning on the deck
    for sx in (-0.28, 0.28):
        wo.beam("LadderRail", (sx, -b - 0.55, 0.0), (sx, -t - 0.1, zt + 0.9), 0.07, 0.07, kt.light)
    for i in range(20):
        f = (i + 0.5) / 20
        y = -b - 0.55 + (-t - 0.1 + b + 0.55) * f
        z = (zt + 0.9) * f
        if z < zt + 0.1:
            k.box("Rung", (0.56, 0.05, 0.04), (0, y, z), kt.light, bevel=0, segments=1)
    # the deck, its railing, the roof
    k.box("Deck", (2.4, 2.4, 0.12), (0, 0, zt + 0.06), kt.light, bevel=0.02, segments=1)
    for side in range(4):
        ang = side * math.pi / 2
        c, s = math.cos(ang), math.sin(ang)
        k.box("DeckRail", (2.4, 0.08, 0.08), (1.15 * s, -1.15 * c, zt + 1.05), kt.dark, bevel=0.01, rot=(0, 0, ang), segments=1)
        k.box("DeckRailLow", (2.4, 0.06, 0.06), (1.15 * s, -1.15 * c, zt + 0.55), kt.dark, bevel=0, rot=(0, 0, ang), segments=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("RoofPost", (0.12, 0.12, 1.9), (sx * 1.1, sy * 1.1, zt + 1.05), kt.charred, bevel=0.015, segments=1)
    k.box("RoofBeam", (2.5, 2.5, 0.14), (0, 0, zt + 2.0), kt.charred, bevel=0.02, segments=1)
    wo.hip_roof("Roof", 0.15, 1.75, zt + 2.05, zt + 2.9, kt.tile, upturn=0.25, flare=0.2, sag=0.08, thick=0.14, n=8, ribs=9)
    k.cyl("RoofCap", 0.3, 0.2, (0, 0, zt + 2.95), kt.tile, verts=4, r2=0.06, rot=(0, 0, math.pi / 4))
    k.lathe("Jewel", [(0, 0), (0.08, 0), (0.1, 0.08), (0.05, 0.16), (0, 0.2)], (0, 0, zt + 3.05), kt.bronze, verts=8)
    # the bell (hanshō) and its striker; a lantern
    k.lathe("Bell", [(0, 0), (0.3, 0), (0.31, 0.05), (0.27, 0.15), (0.25, 0.45), (0.2, 0.58), (0.1, 0.63), (0, 0.64)], (0, 0, zt + 1.2),
            kt.bronze, verts=14)
    k.cyl("BellBand", 0.28, 0.03, (0, 0, zt + 1.3), k.mat("BronzeDark", (0.34, 0.42, 0.36)), verts=14)
    k.cyl("BellHanger", 0.025, 0.2, (0, 0, zt + 1.93), kt.iron, verts=6)
    k.cyl("Striker", 0.025, 0.5, (0.45, -0.4, zt + 1.4), kt.light, verts=6, rot=(0, 0.3, 0))
    k.cyl("StrikerCord", 0.008, 0.45, (0.52, -0.4, zt + 1.8), kt.rope, verts=4)
    wo.lantern(kt, "TowerLantern", (-0.9, -0.95, zt + 1.35), scale=0.7, cord=0.3)
    return "town_fire_tower"


def town_stone_bridge():
    """A stone arch footbridge 7 m long along X (ends at z=0 at x = +-3.5), 2.4 m wide: a ring of voussoir stones
    standing proud of the spandrel walls, a gently humped slab deck, stone parapets with posts and caps, a lantern post at
    each end on the left. The river below is at about z=-0.75; the abutments reach -1.6."""
    k.reset()
    kt = TKit(337)
    half, peak, W_ = 3.5, 0.75, 2.4

    def zd(x):
        return peak * math.cos(math.pi / 2 * min(1.0, abs(x) / half))
    zc, R, th = -2.906, 3.056, 0.36
    spring = 2.6
    stones = [k.mat("BridgeStone0", (0.74, 0.72, 0.66)), k.mat("BridgeStone1", (0.68, 0.66, 0.61)), k.mat("BridgeStone2", (0.79, 0.77, 0.71))]
    a0 = math.atan2(-1.3 - zc, spring)
    n = 17
    for i in range(n):
        a = a0 + (math.pi - 2 * a0) * (i + 0.5) / n
        r = R + th / 2
        k.box("Voussoir", ((math.pi - 2 * a0) / n * r - 0.02, W_ + 0.04, th), (r * math.cos(a), 0, zc + r * math.sin(a)), stones[i % 3],
              bevel=0.02, rot=(0, math.pi / 2 - a, 0), segments=1)
    xs = [-half - 0.2 + (2 * half + 0.4) * i / 22 for i in range(23)]
    for x0, x1 in zip(xs, xs[1:]):
        xm = (x0 + x1) / 2
        top = min(zd(x0), zd(x1)) - 0.12
        if abs(xm) < spring + 0.25:
            ex = max(abs(x0), abs(x1))
            bot = zc + math.sqrt(max(0.0, (R + th * 0.6) ** 2 - min(ex, R) ** 2)) if ex < R + th else -1.6
            bot = max(-1.6, bot - 0.05)
        else:
            bot = -1.6
        if top - bot > 0.05:
            k.box("Spandrel", (x1 - x0 + 0.01, W_ - 0.06, top - bot), (xm, 0, (top + bot) / 2), kt.rnd.choice(stones), bevel=0)
    for x0, x1 in zip(xs[1:-1], xs[2:-1]):
        pa, pb = Vector((x0, 0, zd(x0))), Vector((x1, 0, zd(x1)))
        dv = pb - pa
        mid = (pa + pb) / 2
        k.box("DeckSlab", (dv.length - 0.02, W_ + 0.1, 0.14), (mid.x, 0, mid.z - 0.07), kt.rnd.choice(kt.stones), bevel=0.015,
              rot=(0, -math.atan2(dv.z, dv.x), 0), segments=1)
    for sx in (-1, 1):
        k.box("Landing", (0.6, W_ + 0.5, 0.12), (sx * (half + 0.1), 0, -0.05), kt.stone, bevel=0.03, segments=1)
        k.stone_band("Abutment", (1.0, W_ + 0.6, 1.5), (sx * (half - 0.2), 0, -1.6), kt.stones, kt.rnd, course=0.3, block=0.5)
    # parapets
    px = [-half + 0.2 + (2 * half - 0.4) * i / 6 for i in range(7)]
    for sy in (-1, 1):
        y = sy * (W_ / 2 + 0.02)
        for i, x in enumerate(px):
            end = i in (0, 6)
            h = 0.85 if end else 0.7
            k.box("ParapetPost", (0.18, 0.18, h), (x, y, zd(x) + h / 2 - 0.02), stones[1], bevel=0.03, segments=1)
            k.lathe("PostCap", [(0, 0), (0.1, 0), (0.11, 0.05), (0.06, 0.12), (0, 0.16)], (x, y, zd(x) + h - 0.02), stones[2], verts=8)
        tx = [px[0] + (px[-1] - px[0]) * i / 24 for i in range(25)]
        wo.sweep("ParapetRail", [(x, y, zd(x) + 0.55) for x in tx], 0.12, 0.1, stones[0], upright=True)
        wo.sweep("ParapetKerb", [(x, y, zd(x) + 0.08) for x in tx], 0.16, 0.16, stones[1], upright=True)
    for sx in (-1, 1):
        x, y = sx * (half + 0.15), -(W_ / 2 + 0.35)
        k.box("LampFoot", (0.3, 0.3, 0.12), (x, y, 0.06), kt.stone_dark, bevel=0.03, segments=1)
        k.box("LampPost", (0.1, 0.1, 1.3), (x, y, 0.75), kt.dark, bevel=0.02, segments=1)
        k.box("LampBox", (0.26, 0.26, 0.32), (x, y, 1.55), kt.paper_white, bevel=0.01, segments=1)
        k.cyl("LampRoof", 0.26, 0.14, (x, y, 1.78), kt.charred, verts=4, r2=0.04, rot=(0, 0, math.pi / 4))
    return "town_stone_bridge"


def town_lantern_post():
    """A tall wooden street lantern (about 2.7 m): a stone foot, a square post, a bracket and a lit paper box under a
    little roof. Cheap: used along every street."""
    k.reset()
    kt = TKit(338)
    k.box("Foot", (0.36, 0.36, 0.18), (0, 0, 0.09), kt.stone_dark, bevel=0.03, segments=1)
    k.box("Post", (0.11, 0.11, 2.1), (0, 0, 1.23), kt.dark, bevel=0.02, segments=1)
    k.box("Bracket", (0.4, 0.4, 0.05), (0, 0, 2.29), kt.dark, bevel=0.01, segments=1)
    k.box("Paper", (0.32, 0.32, 0.42), (0, 0, 2.52), kt.paper_white, bevel=0.01, segments=1)
    for x in (-0.16, 0.16):
        for y in (-0.16, 0.16):
            k.box("Frame", (0.035, 0.035, 0.44), (x, y, 2.52), kt.dark, bevel=0, segments=1)
    k.box("Band", (0.34, 0.34, 0.03), (0, 0, 2.52), kt.dark, bevel=0)
    k.cyl("Roof", 0.36, 0.2, (0, 0, 2.83), kt.charred, verts=4, r2=0.05, rot=(0, 0, math.pi / 4))
    k.lathe("Knob", [(0, 0), (0.04, 0), (0.05, 0.05), (0, 0.1)], (0, 0, 2.92), kt.charred, verts=6)
    return "town_lantern_post"


# --- temple and shrine --------------------------------------------------------------------------------------------

def temple_main_hall():
    """A temple main hall (hondō), about 12 x 10: a high stone base with wide front steps, a veranda with a railing all
    round, dark round pillars, lit lattice doors across the front, bracket bands under the eaves, a heavy dark-grey
    hip-and-gable roof whose eaves sweep up at the corners (its signature), a big red lantern hanging over the steps,
    an offering box, a bronze incense burner before the steps. Footprint with the burner: about 13 x 15."""
    k.reset()
    kt = TKit(341)
    bw, bd, bh = 12.0, 10.0, 0.9
    k.stone_band("Base", (bw, bd, bh), (0, 0, 0), kt.stones, kt.rnd, course=0.45, block=1.1)
    steps(kt, 4.0, -bd / 2 - 1.5, bh, 5, depth=0.3)
    deck = bh + 0.08
    nboards = 30
    for i in range(nboards):
        x = -bw / 2 + 0.25 + (bw - 0.5) * (i + 0.5) / nboards
        k.box("Veranda", ((bw - 0.5) / nboards - 0.015, bd - 0.5, 0.08), (x, 0, bh + 0.04), kt.rnd.choice(kt.pale), bevel=0)
    rail = bw / 2 - 0.35, bd / 2 - 0.35
    for a, b in (((-rail[0], -rail[1]), (-2.2, -rail[1])), ((2.2, -rail[1]), (rail[0], -rail[1])), ((rail[0], -rail[1]), (rail[0], rail[1])),
                 ((rail[0], rail[1]), (-rail[0], rail[1])), ((-rail[0], rail[1]), (-rail[0], -rail[1]))):
        length = (Vector(b) - Vector(a)).length
        wo.railing(kt, (a[0], a[1], deck), (b[0], b[1], deck), max(2, int(length / 1.4)), h=0.7, cap=kt.gold, rail_mat=kt.charred)
    # the hall body
    hx, hy = 4.4, 3.4
    ztop = deck + 3.4
    k.box("HallCore", (2 * hx - 0.2, 2 * hy - 0.2, ztop - deck), (0, 0, (deck + ztop) / 2), kt.plaster, bevel=0.02, segments=1)
    cols_x = [-hx + 2 * hx * i / 5 for i in range(6)]
    cols_y = [-hy + 2 * hy * i / 4 for i in range(5)]
    pillar = k.mat("PillarDark", (0.46, 0.32, 0.24), grain=True)
    for x in cols_x:
        for y in (-hy, hy):
            k.cyl("Pillar", 0.19, ztop - deck, (x, y, (deck + ztop) / 2), pillar, verts=10)
            k.cyl("PillarBase", 0.26, 0.12, (x, y, deck + 0.06), kt.stone, verts=10)
    for y in cols_y[1:-1]:
        for x in (-hx, hx):
            k.cyl("Pillar", 0.19, ztop - deck, (x, y, (deck + ztop) / 2), pillar, verts=10)
            k.cyl("PillarBase", 0.26, 0.12, (x, y, deck + 0.06), kt.stone, verts=10)
    bay = 2 * hx / 5
    for i in range(5):  # lit lattice doors in every front bay; plank walls and lattice windows on the sides and back
        x = -hx + bay * (i + 0.5)
        wo.lattice(kt, "FrontDoor", x - bay / 2 + 0.22, x + bay / 2 - 0.22, deck + 0.15, ztop - 0.75, -hy - 0.06, bar=0.05, gap=0.11)
        k.box("Kamachi", (bay - 0.4, 0.08, 0.12), (x, -hy - 0.08, deck + 1.4), kt.charred, bevel=0, segments=1)
    for sx in (-1, 1):
        for j in (1, 2):
            y = -hy + 2 * hy / 4 * (j + 0.5)
            with placed((sx * (hx + 0.08), y, deck + 1.0), math.pi / 2 if sx > 0 else -math.pi / 2):
                wo.lattice(kt, "SideWin", -0.5, 0.5, 0.0, 1.2, 0.0)
    for i in range(5):
        x = -hx + bay * (i + 0.5)
        if i in (1, 3):
            with placed((x, hy + 0.08, deck + 1.0), math.pi):
                wo.lattice(kt, "BackWin", -0.5, 0.5, 0.0, 1.2, 0.0)
    for z in (deck + 2.55, ztop - 0.12):  # tie beams (nageshi) round the hall, white plaster above
        k.box("Nageshi", (2 * hx + 0.5, 2 * hy + 0.5, 0.18), (0, 0, z), kt.charred, bevel=0.02, segments=1)
    k.box("PlasterBand", (2 * hx + 0.3, 2 * hy + 0.3, 0.5), (0, 0, ztop - 0.48), kt.plaster, bevel=0.01, segments=1)
    # bracket bands under the eaves
    k.box("Bracket", (2 * hx + 1.0, 2 * hy + 1.0, 0.24), (0, 0, ztop + 0.12), kt.charred, bevel=0.03, segments=1)
    k.box("BracketWhite", (2 * hx + 1.2, 2 * hy + 1.2, 0.08), (0, 0, ztop + 0.28), kt.plaster, bevel=0, segments=1)
    k.box("Bracket", (2 * hx + 1.8, 2 * hy + 1.8, 0.26), (0, 0, ztop + 0.45), kt.dark, bevel=0.03, segments=1)
    for x in cols_x:
        for y in (-hy - 0.55, hy + 0.55):
            k.box("Masu", (0.32, 0.32, 0.18), (x, y, ztop + 0.12), kt.dark, bevel=0.02, segments=1)
    k.box("Bracket", (2 * hx + 2.4, 2 * hy + 2.4, 0.2), (0, 0, ztop + 0.66), kt.charred, bevel=0.03, segments=1)
    ridge = irimoya(kt, "Roof", (hx + 2.4, hy + 2.3), (hx - 0.6, hy - 1.4), ztop + 0.7, ztop + 2.6, 2.0, k.mat("TileRed", (0.66, 0.16, 0.13)),  # (D148: red)
                    upturn=0.75, flare=0.6, sag=0.25, thick=0.28, rib_step=0.62)
    ridge_mat = k.mat("Ridge", (0.36, 0.40, 0.44))
    k.box("RidgeBig", (2 * (hx - 0.6) + 0.8, 0.4, 0.4), (0, 0, ridge + 0.3), ridge_mat, bevel=0.06, segments=1)
    for sx in (-1, 1):  # big end tiles (onigawara), curling up
        k.box("Onigawara", (0.35, 0.5, 0.8), (sx * (hx - 0.6 + 0.5), 0, ridge + 0.55), ridge_mat, bevel=0.08, rot=(0, -sx * 0.2, 0), segments=2)
        k.cyl("OniCrest", 0.15, 0.04, (sx * (hx - 0.6 + 0.69), 0, ridge + 0.6), kt.gold, verts=12, rot=(0, math.pi / 2, 0))
    # the big lantern, the offering box, the burner
    big_lantern(kt, "TempleLantern", (0, -hy - 1.1, ztop - 1.65), s=1.25)
    k.cyl("LanternCord", 0.02, 0.5, (0, -hy - 1.1, ztop - 0.15), kt.black, verts=6)
    k.box("LanternBeam", (0.2, 1.4, 0.16), (0, -hy - 0.6, ztop + 0.1), kt.charred, bevel=0.02, segments=1)
    saisen_box(kt, (0, -hy - 0.55, deck), w=1.6)
    for sx in (-1, 1):
        hanging_bronze_lantern(kt, (sx * (hx - bay / 2), -hy - 0.9, ztop + 0.05), s=1.2)
    bx, by = 0, -bd / 2 - 3.4
    k.box("BurnerBase", (1.2, 1.2, 0.35), (bx, by, 0.175), kt.stone, bevel=0.04, segments=1)
    for a in range(3):
        ang = a * 2 * math.pi / 3 + math.pi / 2
        k.box("BurnerLeg", (0.12, 0.12, 0.4), (bx + 0.3 * math.cos(ang), by + 0.3 * math.sin(ang), 0.5), kt.bronze, bevel=0.03, segments=1)
    k.lathe("Burner", [(0, 0), (0.3, 0), (0.45, 0.15), (0.48, 0.4), (0.42, 0.45), (0, 0.45)], (bx, by, 0.65), kt.bronze, verts=14)
    k.cyl("Ash", 0.4, 0.02, (bx, by, 1.1), k.mat("Ash", (0.86, 0.82, 0.76)), verts=12)
    for i in range(5):
        k.cyl("Incense", 0.01, 0.25, (bx - 0.15 + i * 0.07, by + 0.05 * (i % 2), 1.22), k.mat("IncenseTip", (0.96, 0.44, 0.22), glow=True), verts=4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("BurnerPost", (0.06, 0.06, 0.7), (bx + sx * 0.38, by + sy * 0.38, 1.45), kt.bronze, bevel=0, segments=1)
    wo.hip_roof("BurnerRoof", 0.08, 0.7, 1.8, 2.25, kt.bronze, upturn=0.12, flare=0.1, sag=0.03, thick=0.06, n=6, ribs=0, rib_mat=kt.bronze)
    k.lathe("BurnerJewel", [(0, 0), (0.07, 0), (0.08, 0.07), (0.04, 0.14), (0, 0.18)], (bx, by, 2.25), kt.gold, verts=8)
    for o in bpy.data.objects:  # the burner's roof was built at the origin
        if o.name.startswith("BurnerRoof"):
            o.location.y += by
    return "temple_main_hall"


def temple_gate():
    """A two-storey temple gate (sanmon), about 8 m wide: vermilion pillars on a stone base with steps, lattice niches
    in the side bays, a giant red lantern hanging in the open middle bay (its signature), a skirt roof round the first
    storey, a balcony round the upper storey with lit lattice windows, a dark-grey hip-and-gable roof with sweeping
    eaves, about 10 m tall."""
    k.reset()
    kt = TKit(342)
    bw, bd = 8.4, 4.8
    k.stone_band("Base", (bw, bd, 0.45), (0, 0, 0), kt.stones, kt.rnd, course=0.22, block=0.6)
    steps(kt, 3.0, -bd / 2 - 0.9, 0.45, 3, depth=0.3)
    with placed((0, 0, 0), math.pi):
        steps(kt, 3.0, -bd / 2 - 0.9, 0.45, 3, depth=0.3)
    z0 = 0.45
    xs = (-3.6, -1.3, 1.3, 3.6)
    ys = (-1.9, 0.0, 1.9)
    z1 = 4.0
    for x in xs:
        for y in ys:
            k.cyl("Pillar", 0.22, z1 - z0, (x, y, (z0 + z1) / 2), kt.red, verts=12)
            k.cyl("PillarBase", 0.3, 0.14, (x, y, z0 + 0.07), kt.stone, verts=12)
    for y in ys:
        k.box("Tie", (bw - 0.4, 0.22, 0.26), (0, y, z1 - 0.3), kt.red, bevel=0.02, segments=1)
        k.box("TieLow", (bw - 0.4, 0.18, 0.2), (0, y, z1 - 1.2), kt.red, bevel=0.02, segments=1)
    for x in xs:
        k.box("TieY", (0.2, bd - 0.8, 0.24), (x, 0, z1 - 0.3), kt.red, bevel=0.02, segments=1)
    for sx in (-1, 1):  # side bays: lattice fronts and backs, plaster walls on the outer sides
        xc = sx * 2.45
        for y in (-1.9, 1.9):
            with placed((xc, y - 0.05 * (1 if y < 0 else -1), z0 + 0.6), 0 if y < 0 else math.pi):
                wo.lattice(kt, "Niche", -1.0, 1.0, 0.0, 2.3, 0.0)
                k.box("NicheSkirt", (2.0, 0.06, 0.6), (0, 0.0, -0.3), kt.charred, bevel=0.01, segments=1)
        k.box("NicheSide", (0.1, 3.8, z1 - 1.3 - z0), (sx * 3.6, 0, (z0 + z1 - 1.3) / 2), kt.plaster, bevel=0.01, segments=1)
        k.box("NicheSideUpper", (0.1, 3.8, 0.7), (sx * 3.6, 0, z1 - 0.75), kt.plaster, bevel=0.01, segments=1)
    k.box("BracketLow", (bw + 0.3, bd + 0.3, 0.25), (0, 0, z1 + 0.12), kt.charred, bevel=0.03, segments=1)
    rect_hip("SkirtRoof", (3.9, 2.0), (5.0, 3.1), z1 + 0.25, z1 + 1.05, kt.tile_dark, upturn=0.45, flare=0.35, sag=0.12, thick=0.2, rib_step=0.6)
    # the upper storey
    u0 = z1 + 0.95
    u1 = u0 + 2.3
    k.box("UpperBody", (6.6, 2.8, u1 - u0), (0, 0, (u0 + u1) / 2), kt.plaster, bevel=0.02, segments=1)
    k.box("UpperFloor", (8.0, 4.0, 0.14), (0, 0, u0 + 0.25), kt.charred, bevel=0.02, segments=1)
    for x in (-3.3, -1.1, 1.1, 3.3):
        for y in (-1.4, 1.4):
            k.cyl("UpperPillar", 0.15, u1 - u0, (x, y, (u0 + u1) / 2), kt.red, verts=10)
    for y, yaw in ((-1.42, 0.0), (1.42, math.pi)):
        for x in (-2.2, 0.0, 2.2):
            with placed((x, y, u0 + 0.7), yaw):
                wo.lattice(kt, "UpperWin", -0.8, 0.8, 0.0, 1.1, -0.02)
    rail = (3.85, 1.85)
    for a, b in (((-rail[0], -rail[1]), (rail[0], -rail[1])), ((rail[0], -rail[1]), (rail[0], rail[1])), ((rail[0], rail[1]), (-rail[0], rail[1])),
                 ((-rail[0], rail[1]), (-rail[0], -rail[1]))):
        length = (Vector(b) - Vector(a)).length
        wo.railing(kt, (a[0], a[1], u0 + 0.32), (b[0], b[1], u0 + 0.32), max(2, int(length / 1.3)), h=0.6, mat=kt.red, cap=kt.gold, rail_mat=kt.red)
    for z in (u1 - 0.15,):
        k.box("UpperTie", (6.9, 3.1, 0.2), (0, 0, z), kt.red, bevel=0.02, segments=1)
    k.box("BracketUp", (7.4, 3.6, 0.25), (0, 0, u1 + 0.12), kt.charred, bevel=0.03, segments=1)
    k.box("BracketUpWhite", (7.6, 3.8, 0.07), (0, 0, u1 + 0.27), kt.plaster, bevel=0, segments=1)
    ridge = irimoya(kt, "Roof", (5.1, 3.0), (3.0, 0.95), u1 + 0.3, u1 + 1.5, 1.1, kt.tile_dark, upturn=0.6, flare=0.45, sag=0.18, thick=0.24,
                    rib_step=0.6, step=0.3)
    ridge_mat = k.mat("Ridge", (0.36, 0.40, 0.44))
    for sx in (-1, 1):
        k.box("Onigawara", (0.3, 0.4, 0.6), (sx * 3.5, 0, ridge + 0.4), ridge_mat, bevel=0.06, rot=(0, -sx * 0.2, 0), segments=2)
    # the giant lantern in the middle bay, a plaque above
    big_lantern(kt, "GateLantern", (0, 0, z1 - 2.6), s=1.9)
    k.cyl("LanternCord", 0.03, 0.5, (0, 0, z1 - 0.55), kt.black, verts=6)
    k.box("Plaque", (1.4, 0.1, 0.6), (0, -2.05, z1 + 0.55), kt.charred, bevel=0.03, segments=1)
    k.box("PlaqueFace", (1.2, 0.04, 0.44), (0, -2.11, z1 + 0.55), kt.gold, bevel=0)
    return "temple_gate"


def shrine_haiden():
    """A shrine worship hall (haiden), about 6 x 5: vermilion pillars and frames, white plaster walls, a thick curved
    cypress-bark roof whose front slope runs long over the steps (nagare style) with crossed chigi and katsuogi on the
    ridge, a thick straw shimenawa rope with paper streamers across the front (its signature), a gold bell on a
    red-and-white rope, an offering box, hanging bronze lanterns."""
    k.reset()
    kt = TKit(343)
    k.stone_band("Base", (6.0, 5.0, 0.45), (0, 0.3, 0), kt.stones, kt.rnd, course=0.22, block=0.55)
    steps(kt, 2.2, -2.2 - 0.9, 0.45, 3, depth=0.3)
    deck = 0.75
    for i in range(18):
        x = -2.8 + 5.6 * (i + 0.5) / 18
        k.box("Floor", (5.6 / 18 - 0.012, 4.6, 0.08), (x, 0.3, deck - 0.04), kt.rnd.choice(kt.pale), bevel=0)
    k.box("FloorBeam", (5.8, 4.8, 0.26), (0, 0.3, 0.58), kt.red, bevel=0.02, segments=1)
    for i in range(3):  # wooden steps up from the stone base to the floor
        k.box("WoodStep", (1.8, 0.28, 0.1), (0, -2.05 - 0.0 + 0.28 * i - 0.28, 0.5 + 0.1 * i), kt.light, bevel=0.01, segments=1)
    hx, hy0, hy1 = 2.4, -1.4, 2.2
    ztop = deck + 2.6
    xs = (-2.4, -0.8, 0.8, 2.4)
    for x in xs:
        for y in (hy0, hy1):
            k.cyl("Pillar", 0.14, ztop - deck, (x, y, (deck + ztop) / 2), kt.red, verts=12)
    for y in (0.4,):
        for x in (-2.4, 2.4):
            k.cyl("Pillar", 0.14, ztop - deck, (x, y, (deck + ztop) / 2), kt.red, verts=12)
    k.box("Core", (4.6, 3.4, ztop - deck - 0.1), (0, 0.45, (deck + ztop) / 2), kt.plaster, bevel=0.02, segments=1)
    for z in (deck + 0.15, deck + 1.9, ztop - 0.1):
        for y in (hy0, hy1):
            k.box("Nuki", (5.0, 0.12, 0.14), (0, y, z), kt.red, bevel=0.015, segments=1)
        for x in (-2.4, 2.4):
            k.box("NukiSide", (0.12, hy1 - hy0, 0.14), (x, (hy0 + hy1) / 2, z), kt.red, bevel=0.015, segments=1)
    # front: lit lattice doors in the side bays, open middle bay showing a lit inner room
    for xc in (-1.6, 1.6):
        wo.lattice(kt, "Door", xc - 0.72, xc + 0.72, deck + 0.2, deck + 1.85, hy0 - 0.06, bar=0.045, gap=0.08)
    k.box("InnerLit", (1.5, 0.04, 1.7), (0, -1.1, deck + 0.95), kt.lit, bevel=0)
    k.box("Mirror", (0.36, 0.04, 0.36), (0, -1.14, deck + 1.0), kt.gold, bevel=0.02, segments=1)
    # the roof
    roof = bark_roof("BarkRoof", 6.6, (3.3, ztop + 0.1), (0.35, ztop + 2.0), (-3.1, ztop - 0.05),
                     [k.mat("BarkRoof", BARK_ROOF), k.mat("BarkEdge", BARK_EDGE)], thick=0.32, sag=0.22)
    for sx in (-1, 1):
        k.prism("Gable", [(hy0 - 0.05, 0.0), (hy1 + 0.05, 0.0), (0.35, 1.8)], 0.08, (sx * 2.45, 0, ztop), kt.plaster, bevel=0.01)
        wo.beam("GableFrame", (sx * 2.5, hy0 - 0.1, ztop + 0.02), (sx * 2.5, 0.35, ztop + 1.85), 0.1, 0.12, kt.red)
        wo.beam("GableFrame", (sx * 2.5, hy1 + 0.1, ztop + 0.02), (sx * 2.5, 0.35, ztop + 1.85), 0.1, 0.12, kt.red)
        k.box("GableTie", (0.1, hy1 - hy0, 0.14), (sx * 2.5, (hy0 + hy1) / 2, ztop + 0.03), kt.red, bevel=0.01, segments=1)
        # chigi: crossed boards at the ridge ends
        for a in (-0.55, 0.55):
            k.box("Chigi", (0.08, 0.12, 1.2), (sx * 3.2, 0.35 + a * 0.35, ztop + 2.35), kt.charred, bevel=0.01, rot=(a, 0, 0), segments=1)
            k.box("ChigiGold", (0.09, 0.13, 0.1), (sx * 3.2, 0.35 + a * 0.75, ztop + 2.7), kt.gold, bevel=0, rot=(a, 0, 0), segments=1)
    k.box("RidgeBox", (6.8, 0.36, 0.26), (0, 0.35, ztop + 2.1), k.mat("BarkEdge", BARK_EDGE), bevel=0.05, segments=1)
    for i in range(5):
        k.cyl("Katsuogi", 0.1, 0.62, (-2.2 + i * 1.1, 0.35, ztop + 2.32), kt.charred, verts=8, rot=(math.pi / 2, 0, 0))
        for sy in (-1, 1):
            k.cyl("KatsuogiCap", 0.105, 0.06, (-2.2 + i * 1.1, 0.35 + sy * 0.29, ztop + 2.32), kt.gold, verts=8, rot=(math.pi / 2, 0, 0))
    # the shimenawa with shide, the bell rope
    ry, rz = hy0 - 0.35, ztop - 0.35
    pts = []
    for i in range(17):
        t = i / 16
        x = -2.0 + 4.0 * t
        pts.append((x, ry, rz - 0.4 * math.sin(math.pi * t)))
    radii = [0.06 + 0.12 * math.sin(math.pi * i / 16) ** 0.8 for i in range(17)]
    tube("Shimenawa", pts, radii, kt.rope, sides=8)
    for i in range(1, 16, 2):
        p = pts[i]
        k.cyl("ShimeBand", radii[i] + 0.012, 0.04, p, k.mat("RopeBand", (0.72, 0.60, 0.40)), verts=8, rot=(0, math.pi / 2, 0))
    for sx in (-1, 1):
        tube("ShimeEnd", [(sx * 2.0, ry, rz), (sx * 2.25, ry, rz + 0.05)], [0.07, 0.02], kt.rope, sides=6)
    for t in (0.2, 0.4, 0.6, 0.8):
        x = -2.0 + 4.0 * t
        shide(kt, x, ry - 0.05, rz - 0.4 * math.sin(math.pi * t) - 0.12, s=1.3)
    for i, t in enumerate((0.12, 0.3, 0.5, 0.7, 0.88)):  # short straw tassels (shibe) between the shide
        x = -2.0 + 4.0 * t
        k.cyl("Shibe", 0.04, 0.25, (x, ry, rz - 0.4 * math.sin(math.pi * t) - 0.3), kt.straw[0], verts=6, r2=0.06)
    k.lathe("Suzu", [(0, 0), (0.14, 0.03), (0.2, 0.15), (0.15, 0.3), (0, 0.34)], (0, ry + 0.25, rz - 0.75), kt.gold, verts=12)
    for i in range(6):
        k.cyl("BellRope", 0.045, 0.27, (0, ry + 0.25, rz - 0.92 - i * 0.27), kt.red if i % 2 else kt.paper_white, verts=8)
    saisen_box(kt, (0, hy0 - 0.75, deck), w=1.3)
    for sx in (-1, 1):
        hanging_bronze_lantern(kt, (sx * 1.6, hy0 - 0.35, ztop + 0.1), s=1.0)
        wo.lantern(kt, "PaperLantern", (sx * 2.4, hy0 - 0.4, deck + 1.1), scale=0.9, paper=kt.paper_white, cord=0.6)
    return "shrine_haiden"


def kasuga_lantern(kt, loc, s=1.0):
    """A tall hexagonal stone lantern (kasuga-dōrō) for a shrine path, about 2.3 m: a stepped foot, a round shaft with
    a middle ring, a hexagonal platform, a lit fire box, a wide hexagonal roof with curled corners, a jewel."""
    x, y, z = loc
    st = k.mat("StoneLantern", (0.74, 0.72, 0.66))
    st2 = k.mat("StoneLantern2", (0.66, 0.64, 0.59))
    k.cyl("KFoot", 0.42 * s, 0.14 * s, (x, y, z + 0.07 * s), st2, verts=6)
    k.cyl("KFoot2", 0.34 * s, 0.14 * s, (x, y, z + 0.21 * s), st, verts=6, r2=0.24 * s)
    k.cyl("KShaft", 0.12 * s, 0.85 * s, (x, y, z + 0.7 * s), st, verts=10)
    k.cyl("KRing", 0.16 * s, 0.07 * s, (x, y, z + 0.7 * s), st2, verts=10)
    k.cyl("KPlatform", 0.24 * s, 0.16 * s, (x, y, z + 1.2 * s), st2, verts=6, r2=0.34 * s)
    k.cyl("KFire", 0.24 * s, 0.38 * s, (x, y, z + 1.47 * s), st, verts=6)
    for a in range(3):
        ang = a * math.pi / 3
        k.box("KLight", (0.5 * s, 0.14 * s, 0.22 * s), (x, y, z + 1.48 * s), kt.paper_white, bevel=0, rot=(0, 0, ang + math.pi / 6))
    k.cyl("KRoof", 0.5 * s, 0.28 * s, (x, y, z + 1.8 * s), st2, verts=6, r2=0.08 * s)
    for a in range(6):
        ang = a * math.pi / 3 + math.pi / 6
        k.blob("KWarabi", (0.11 * s, 0.11 * s, 0.1 * s), (x + math.cos(ang) * 0.48 * s, y + math.sin(ang) * 0.48 * s, z + 1.665 * s), st2, subdiv=1)
    k.lathe("KJewel", [(0, 0), (0.09 * s, 0), (0.11 * s, 0.08 * s), (0.06 * s, 0.17 * s), (0, 0.24 * s)], (x, y, z + 1.94 * s), st, verts=8)
    k.blob("KMoss", (0.3 * s, 0.25 * s, 0.05 * s), (x - 0.05, y, z + 1.86 * s), kt.moss, subdiv=1)


def shrine_stone_lanterns():
    """A pair of tall hexagonal stone lanterns (kasuga tōrō) for a shrine path, 3 m apart, lit fire boxes, moss on the
    roofs. Each about 2.4 m tall; place the pair across a path (the path runs along Y between them)."""
    k.reset()
    kt = TKit(344)
    for sx in (-1, 1):
        kasuga_lantern(kt, (sx * 1.5, 0, 0), s=1.15)
    return "shrine_stone_lanterns"


def komainu(kt, loc, open_mouth, flip):
    """One chunky guardian lion-dog sitting on a plinth, facing -Y, turned a little toward the path's middle: a round
    body and haunches, front legs and big paws, a big head with a square snout, a solid curly mane behind the head
    (rows of round curls on a mass), droopy ears, a flame tail, big round eyes, a red bib."""
    before = _names()
    st = k.mat("Komainu", (0.76, 0.74, 0.68))
    st2 = k.mat("KomainuDark", (0.64, 0.62, 0.57))
    k.stone_band("Plinth", (0.9, 0.8, 0.7), (0, 0, 0), kt.stones, kt.rnd, course=0.35, block=0.5)
    k.box("PlinthCap", (1.0, 0.9, 0.12), (0, 0, 0.76), kt.stone, bevel=0.04, segments=1)
    z = 0.82
    k.box("Slab", (0.8, 0.7, 0.08), (0, 0, z + 0.04), st2, bevel=0.03, segments=1)
    z += 0.08
    k.blob("Haunch", (0.66, 0.58, 0.44), (0, 0.1, z + 0.22), st)
    k.blob("Chest", (0.5, 0.44, 0.66), (0, -0.04, z + 0.52), st, rot=(-0.2, 0, 0))
    for sx in (-1, 1):
        k.blob("Leg", (0.17, 0.18, 0.48), (sx * 0.15, -0.2, z + 0.25), st, subdiv=1)
        k.blob("Paw", (0.2, 0.24, 0.12), (sx * 0.15, -0.27, z + 0.06), st, subdiv=1)
        k.blob("HindPaw", (0.22, 0.28, 0.13), (sx * 0.3, -0.02, z + 0.07), st, subdiv=1)
    hz = z + 1.0
    k.blob("Mane", (0.7, 0.34, 0.66), (0, 0.06, hz + 0.02), st2)
    for i in range(7):  # curls on the mane's rim
        a = math.pi * (0.1 + 0.8 * i / 6)
        k.blob("Curl", (0.17, 0.12, 0.17), (math.cos(a) * 0.33, 0.0, hz + 0.02 + math.sin(a) * 0.3 - 0.05), st2, subdiv=1)
    k.blob("Head", (0.52, 0.44, 0.44), (0, -0.14, hz), st)
    k.blob("Snout", (0.34, 0.22, 0.2), (0, -0.36, hz - 0.08), st)
    k.blob("Nose", (0.14, 0.08, 0.08), (0, -0.47, hz - 0.02), st2, subdiv=1)
    if open_mouth:
        k.blob("Mouth", (0.24, 0.1, 0.09), (0, -0.4, hz - 0.18), k.mat("KomainuMouth", (0.50, 0.36, 0.34)), subdiv=1)
        k.blob("Jaw", (0.26, 0.18, 0.08), (0, -0.35, hz - 0.24), st, subdiv=1)
    else:
        k.box("MouthLine", (0.22, 0.02, 0.02), (0, -0.465, hz - 0.13), st2, bevel=0)
    for sx in (-1, 1):
        k.blob("Eye", (0.13, 0.08, 0.12), (sx * 0.12, -0.34, hz + 0.08), k.mat("KomainuEye", (0.92, 0.90, 0.84)), subdiv=1)
        k.blob("Pupil", (0.055, 0.03, 0.065), (sx * 0.12, -0.38, hz + 0.08), kt.black, subdiv=1)
        k.box("Brow", (0.15, 0.06, 0.05), (sx * 0.12, -0.33, hz + 0.18), st2, bevel=0.015, rot=(0, -sx * 0.3, 0), segments=1)
        k.blob("Ear", (0.1, 0.16, 0.2), (sx * 0.27, -0.1, hz + 0.04), st2, rot=(0.3, sx * 0.5, 0), subdiv=1)
    for i, (dz, sz) in enumerate(((0.3, 0.26), (0.5, 0.22), (0.68, 0.16))):
        k.blob("Tail", (sz, sz * 0.8, sz), (0, 0.38 + 0.02 * i, z + dz), st2, subdiv=1)
    bib = k.prism("Bib", [(-0.21, 0.0), (0.21, 0.0), (0.0, -0.3)], 0.02, (0, 0, 0), k.mat("Bib", (0.84, 0.28, 0.22)))
    bib.rotation_euler = (-0.25, 0, math.pi / 2)
    bib.location = (0, -0.29, z + 0.8)
    if not open_mouth:
        k.blob("Ball", (0.22, 0.22, 0.22), (flip * 0.17, -0.4, z + 0.13), st2, subdiv=1)
    k.blob("MossCap", (0.3, 0.22, 0.06), (0.05, -0.05, hz + 0.21), kt.moss, subdiv=1)
    m = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(-flip * 0.25, 4, "Z")
    for o in bpy.data.objects:
        if o.name not in before:
            o.matrix_world = m @ o.matrix_world


def shrine_komainu_pair():
    """Two chunky stylised guardian lion-dogs (komainu) on stone plinths, 3 m apart, facing -Y and turned a little
    toward the middle: the left one's mouth open (a), the right one's closed (un) with a ball under its paw; red bibs.
    About 1.9 m tall with the plinths; the path runs along Y between them."""
    k.reset()
    kt = TKit(345)
    komainu(kt, (-1.5, 0, 0), True, -1)
    komainu(kt, (1.5, 0, 0), False, 1)
    return "shrine_komainu_pair"


# --- upgrade levels (lv1 a cart or stand, lv2 the stall or shop above, lv3 a grander shop) --------------------------

def bowl_sign(kt, loc, s=1.0):
    """The noodle shop's emblem: a giant red bowl of noodles with chopsticks, its broth lit. loc: the bowl's foot."""
    x, y, z = loc
    k.lathe("BigBowl", [(0, 0), (0.3 * s, 0), (0.62 * s, 0.3 * s), (0.72 * s, 0.62 * s), (0.66 * s, 0.64 * s), (0.0, 0.64 * s)], (x, y, z),
            k.mat("BowlRed", (0.72, 0.24, 0.20)), verts=18)
    k.cyl("BowlBand", 0.7 * s, 0.07 * s, (x, y, z + 0.53 * s), kt.cream, verts=18)
    k.cyl("Broth", 0.64 * s, 0.04, (x, y, z + 0.61 * s), kt.yellow, verts=18)
    for i in range(4):
        wo.torus("Noodle", (0.13 + 0.04 * i) * s, 0.025 * s, (x + 0.05 * (i - 1.5) * s, y + 0.04 * (i % 2) * s, z + 0.65 * s), kt.cream, seg=10, minor_seg=4)
    for dx in (-0.05, 0.05):
        k.box("Chopstick", (0.05 * s, 0.05 * s, 1.3 * s), (x - 0.2 * s + dx * s, y + 0.1 * s, z + 1.05 * s), kt.light, bevel=0, rot=(0, 0.45, 0), segments=1)


def dango_sign(kt, loc, s=1.0):
    """The sweets café's emblem: a giant dango skewer standing up, its three balls lit. loc: the skewer's foot."""
    x, y, z = loc
    k.box("SkewerFoot", (0.3 * s, 0.3 * s, 0.2 * s), (x, y, z + 0.1 * s), kt.dark, bevel=0.02, segments=1)
    k.cyl("BigSkewer", 0.04 * s, 2.0 * s, (x, y, z + 1.0 * s), kt.light, verts=8)
    for i, tint in enumerate(((0.74, 0.86, 0.56), (0.99, 0.96, 0.88), (0.98, 0.80, 0.82))):
        k.blob("BigDango", (0.42 * s, 0.42 * s, 0.4 * s), (x, y, z + (0.55 + i * 0.42) * s), k.mat("DangoGlow" + str(i), tint, glow=True), subdiv=2)


def bream_sign(kt, loc, s=1.0):
    """The fishmonger's emblem: a big lit sea bream on a post. loc: the post's foot."""
    x, y, z = loc
    k.box("BreamPost", (0.08 * s, 0.08 * s, 0.55 * s), (x, y, z + 0.27 * s), kt.charred, bevel=0, segments=1)
    with placed((x, y, z + 0.8 * s)):
        k.blob("BreamBody", (1.4 * s, 0.12 * s, 0.72 * s), (0, 0, 0), k.mat("BreamGlow", (0.94, 0.52, 0.42), glow=True), subdiv=2)
        tail = k.mat("BreamTail", (0.86, 0.42, 0.34))
        for sz in (-1, 1):
            k.blob("BreamTail", (0.42 * s, 0.08 * s, 0.22 * s), (0.62 * s, 0, sz * 0.13 * s), tail, rot=(0, sz * 0.6, 0), subdiv=1)
        k.blob("BreamFin", (0.6 * s, 0.06 * s, 0.2 * s), (0.0, 0, 0.3 * s), tail, rot=(0, 0.15, 0), subdiv=1)
        for sy in (-1, 1):
            k.cyl("BreamEye", 0.08 * s, 0.03, (-0.4 * s, sy * 0.045 * s, 0.08 * s), kt.cream, verts=10, rot=(math.pi / 2, 0, 0))
            k.cyl("BreamPupil", 0.04 * s, 0.035, (-0.4 * s, sy * 0.055 * s, 0.08 * s), kt.black, verts=8, rot=(math.pi / 2, 0, 0))


def umbrella_fan(kt, x0, x1, y, z, n, r, cols):
    """Open umbrellas standing in a fan, facing the street, their handles down to z."""
    for i in range(n):
        f = i / max(1, n - 1) * 2 - 1
        x = x0 + (x1 - x0) * (i / max(1, n - 1))
        lift = r * 1.2 - r * 0.25 * abs(f)
        k.cyl("FanHandle", 0.02, lift + 0.1, (x, y + 0.1, z + (lift + 0.1) / 2), kt.dark, verts=6)
        wagasa(kt, (x, y, z + lift + 0.05), r, cols[i % len(cols)], rot=(1.05, -0.45 * f, 0))


def ice_display(kt, loc, w, d=0.75, tilt=0.32, rows=2):
    """A tilted wooden tray of crushed ice with fish laid on it, facing -Y."""
    ice = k.mat("Ice", (0.86, 0.94, 0.96))
    fm = [k.mat("FishSilver", (0.66, 0.72, 0.80)), k.mat("FishRed", (0.88, 0.46, 0.40)), k.mat("FishBlue", (0.42, 0.52, 0.66))]
    with placed(loc):
        k.box("IceTray", (w, d, 0.1), (0, 0, 0), kt.wood, bevel=0.02, rot=(tilt, 0, 0), segments=1)
        k.box("Ice", (w - 0.1, d - 0.1, 0.06), (0, 0, 0.05), ice, bevel=0.02, rot=(tilt, 0, 0), segments=1)
        n = max(2, int(w / 0.4))
        for r in range(rows):
            for i in range(n):
                yy = -d * 0.25 + r * d * 0.42
                fish(kt, (-w / 2 + 0.25 + i * (w - 0.5) / max(1, n - 1) + 0.1 * r, yy, 0.07 + yy * math.sin(tilt)), 0.3 * (i % 2) - 0.15,
                     s=0.85, mat=fm[(i + r) % 3])


def tofu_tank(kt, loc, w=1.1):
    x, y, z = loc
    tofu = k.mat("Tofu", (0.98, 0.97, 0.92))
    k.box("Tank", (w, 0.55, 0.3), (x, y, z + 0.15), kt.wood, bevel=0.02, segments=1)
    k.box("TankWater", (w - 0.1, 0.45, 0.02), (x, y, z + 0.27), kt.water, bevel=0)
    n = int((w - 0.2) / 0.23)
    for i in range(n):
        for j in range(2):
            k.box("TofuBlock", (0.16, 0.13, 0.1), (x - (n - 1) * 0.115 + i * 0.23, y - 0.1 + j * 0.2, z + 0.27), tofu, bevel=0.015, segments=1)


def fried_tofu_tray(kt, loc):
    x, y, z = loc
    fried = k.mat("FriedTofu", (0.90, 0.66, 0.32))
    k.box("Tray", (0.42, 0.32, 0.04), (x, y, z + 0.02), kt.light, bevel=0.01, segments=1)
    for a in range(3):
        for b in range(2):
            k.box("FriedTofu", (0.11, 0.1, 0.05), (x - 0.12 + a * 0.12, y - 0.06 + b * 0.12, z + 0.065 + 0.02 * ((a + b) % 2)), fried, bevel=0.012, segments=1)


def tall_white_lantern(kt, x, y, h=1.4, s=1.0):
    k.box("LanternPost", (0.07, 0.07, h), (x, y, h / 2), kt.dark, bevel=0.01, segments=1)
    k.box("LanternFoot", (0.28, 0.28, 0.08), (x, y, 0.04), kt.stone_dark, bevel=0.02, segments=1)
    k.lathe("TallLantern", [(0, 0), (0.14 * s, 0.02 * s), (0.18 * s, 0.2 * s), (0.18 * s, 0.5 * s), (0.14 * s, 0.68 * s), (0, 0.7 * s)], (x, y, h + 0.02),
            kt.paper_white, verts=12)
    for zz in (h + 0.02, h + 0.02 + 0.7 * s):
        k.cyl("TallLanternCap", 0.14 * s, 0.05, (x, y, zz), kt.dark, verts=10)


def steam(kt, loc, n=3, s=1.0):
    x, y, z = loc
    for i in range(n):
        k.blob("Steam", ((0.26 - i * 0.05) * s, (0.22 - i * 0.04) * s, 0.18 * s), (x + 0.04 * i, y, z + i * 0.2 * s), k.mat("Steam", (0.98, 0.97, 0.94)), subdiv=1)


def pot_on_burner(kt, loc, s=1.0):
    x, y, z = loc
    k.box("Burner", (0.5 * s, 0.5 * s, 0.2 * s), (x, y, z + 0.1 * s), k.mat("Clay", (0.66, 0.44, 0.32)), bevel=0.03, segments=1)
    k.box("Coals", (0.4 * s, 0.06, 0.1 * s), (x, y - 0.26 * s, z + 0.1 * s), k.mat("Coals", (0.96, 0.44, 0.22), glow=True), bevel=0)
    k.lathe("Pot", [(0, 0), (0.22 * s, 0), (0.25 * s, 0.3 * s), (0.27 * s, 0.32 * s), (0, 0.32 * s)], (x, y, z + 0.2 * s), kt.iron, verts=12)
    steam(kt, (x, y, z + 0.65 * s), s=s)


def bench_plain(kt, loc, length=1.5, yaw=0.0):
    with placed(loc, yaw):
        for dx in (-length / 2 + 0.2, length / 2 - 0.2):
            k.box("BenchSupport", (0.1, 0.38, 0.38), (dx, 0, 0.19), kt.dark, bevel=0.02, segments=1)
        k.box("BenchSeat", (length, 0.4, 0.06), (0, 0, 0.41), kt.light, bevel=0.015, segments=1)


def one_storey_shop(kt, w, d, wall_h=2.2, roof_mat=None, rise=1.1, eave=0.55):
    """A grand one-storey shop (the lv3 stores): the open shop body, a fascia, a tiled street roof. Returns (top, ridge)."""
    top = wo.shop_box(kt, w, d, wall_h)
    k.box("Fascia", (w + 0.04, d + 0.04, 0.2), (0, 0, top + 0.1), kt.dark, bevel=0.02, segments=1)
    ridge = street_roof(kt, w + 0.4, d, top + 0.2, rise, eave=eave, mat=roof_mat, gx=w / 2 - 0.05)
    with placed((0.8, d / 2 - 0.04, 0.19), math.pi):
        plank_door(kt, "BackDoor", 0.9, 1.75)
    with placed((-1.0, d / 2 - 0.04, 1.0), math.pi):
        shoji_panels(kt, "BackWin", 1.0, 0.6)
    return top, ridge


# noodles

def town_noodle_shop_lv1():
    """Noodles lv1: a street noodle stand (yatai) with the giant bowl emblem on its roof, a brown noren, a steaming pot,
    a red lantern, two stools."""
    k.reset()
    kt = TKit(411)
    counter, top = yatai_base(kt, length=1.8, depth=0.9)
    pot_on_burner(kt, (0.4, 0.1, counter + 0.03))
    for i in range(3):
        k.lathe("Bowl", [(0, 0), (0.05, 0), (0.09, 0.07), (0.0, 0.07)], (-0.55 + i * 0.25, -0.6, counter - 0.03), k.mat("BowlRed", (0.72, 0.24, 0.20)), verts=10)
    wo.noren(kt, (0, -0.45 - 0.12, top - 0.02), 1.8, 0.36, "noren_brown")
    k.box("BowlStand", (0.1, 0.1, 0.3), (0, 0, top + 0.42), kt.charred, bevel=0, segments=1)
    bowl_sign(kt, (0.0, -0.05, top + 0.55), s=0.55)
    wo.lantern(kt, "RedLantern", (1.05, -0.58, top - 0.75), scale=1.1, cord=0.3)
    for x in (-0.45, 0.35):
        wo.stool(kt, (x, -1.0, 0.0))
    return "town_noodle_shop_lv1"


def town_noodle_shop_lv3():
    """Noodles lv3: a two-storey noodle house: a huge brown noren, a lit kitchen counter with steaming pots, the giant
    bowl emblem lit on the pent roof, a steam vent on the ridge, lit shoji and a row of lanterns upstairs, two big red
    lanterns, benches."""
    k.reset()
    kt = TKit(412)
    w, d = 4.4, 5.0
    hw, hd = w / 2 - 0.06, d / 2 - 0.06

    def front(top):
        k.box("DoorLit", (1.5, 0.04, top - 0.3), (-0.75, -hd + 0.35, (top + 0.19) / 2), kt.lit, bevel=0)
        wo.noren(kt, (-0.75, -hd - 0.06, top - 0.08), 1.6, 1.35, "noren_brown")
        k.box("Counter", (1.7, 0.55, 0.08), (1.2, -hd + 0.15, 1.0), kt.light, bevel=0.02, segments=1)
        k.box("CounterBody", (1.7, 0.06, 0.8), (1.2, -hd, 0.58), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
        k.box("KitchenLit", (1.7, 0.04, 1.2), (1.2, hd - 0.5, 1.5), kt.lit, bevel=0)
        for x in (0.85, 1.55):
            pot_on_burner(kt, (x, -hd + 0.75, 0.75), s=0.9)
            k.box("PotStand", (0.55, 0.55, 0.56), (x, -hd + 0.75, 0.47), k.mat("Clay", (0.66, 0.44, 0.32)), bevel=0.03, segments=1)
        for i in range(5):
            k.box("Seiro", (0.42, 0.42, 0.09), (-hw - 0.35, -0.6, 0.05 + i * 0.1), kt.light if i % 2 else kt.wood, bevel=0.01, segments=1)
        bench_plain(kt, (-1.0, -hd - 0.95, 0.0), 1.6)
        bench_plain(kt, (1.2, -hd - 0.95, 0.0), 1.3)
        for x in (-hw - 0.05, hw + 0.05):
            wo.lantern(kt, "RedLantern", (x, -hd - 0.5, top - 0.85), scale=1.3, cord=0.25)
        k.box("SignPlank", (0.14, 0.04, 0.6), (hw + 0.14, -hd - 0.12, 1.4), kt.dark, bevel=0.01, segments=1)
        wo.sign(kt, (-hw - 0.02, -hd - 0.12, 1.55), "sign_noodle", (0.42, 0.42), glow=True)
        k.box("BowlStand", (0.12, 0.4, 0.45), (0, -hd - 0.15, top + 0.28), kt.charred, bevel=0.01, segments=1)
        bowl_sign(kt, (0, -hd - 0.3, top + 0.45), s=0.8)
    top, z1 = townhouse(kt, front, upper="shoji", w=w, d=d, span=w + 0.2)
    lantern_row(kt, -1.8, 1.8, -d / 2 + 0.1, z1 - 0.05, 6, scale=0.6, mats=[kt.paper, kt.paper_white], cord=0.05)
    ridge = z1 + 1.0
    k.box("VentBase", (1.0, 0.7, 0.35), (1.1, 0.05, ridge + 0.05), kt.plaster, bevel=0.02, segments=1)
    for i in range(5):
        k.box("VentSlat", (0.06, 0.74, 0.22), (0.7 + i * 0.2, 0.05, ridge + 0.12), kt.dark, bevel=0, segments=1)
    k.board_roof("VentRoof", 1.1, 0.7, 0.22, (1.1, 0.05, ridge + 0.24), kt.dark, kt.planks, kt.rnd, overhang=0.15, thickness=0.05)
    steam(kt, (1.1, 0.05, ridge + 0.75), n=2, s=1.2)
    return "town_noodle_shop_lv3"


# izakaya

def lantern_wall(kt, x0, x1, y, z_top, rows, cols, scale=0.7):
    """A frame hung with a grid of red lanterns (the izakaya's emblem)."""
    for r in range(rows):
        zz = z_top - r * 0.45 * scale / 0.7
        k.box("LanternBar", (x1 - x0 + 0.1, 0.05, 0.05), ((x0 + x1) / 2, y, zz), kt.charred, bevel=0, segments=1)
        for c in range(cols):
            x = x0 + (x1 - x0) * c / max(1, cols - 1)
            chochin(kt, "WallLantern", (x, y, zz - 0.39 * scale - 0.04), scale=scale, cord=0.04)


def town_izakaya_lv1():
    """Izakaya lv1: a standing bar stall: a cart with a frame hung with two rows of red lanterns (the emblem), a cedar
    ball, straw sake barrels, a barrel table and stools."""
    k.reset()
    kt = TKit(421)
    counter, top = yatai_base(kt, length=1.8, depth=0.9)
    for sx in (-1, 1):
        k.box("FramePost", (0.07, 0.07, top - 0.1), (sx * 0.95, -0.62, (top - 0.1) / 2), kt.charred, bevel=0.01, segments=1)
    lantern_wall(kt, -0.85, 0.85, -0.62, top - 0.12, 2, 5, scale=0.55)
    wo.noren(kt, (0, -0.45 - 0.12, top - 0.02), 1.8, 0.3, "noren_indigo")
    k.blob("Sugidama", (0.36, 0.36, 0.36), (-1.15, -0.3, top - 0.45), k.mat("Sugidama", (0.46, 0.56, 0.34)), subdiv=2)
    k.box("SugiArm", (0.3, 0.05, 0.05), (-1.05, -0.3, top - 0.2), kt.charred, bevel=0, segments=1)
    k.cyl("SugiCord", 0.01, 0.1, (-1.15, -0.3, top - 0.24), kt.dark, verts=4)
    for i, (x, y, z) in enumerate(((1.25, 0.1, 0), (1.25, 0.6, 0), (1.25, 0.35, 0.47))):
        komodaru(kt, (x, y, z), s=0.95)
    barrel_up(kt, (-0.5, -1.25, 0.0), s=1.2)
    k.cyl("TableTop", 0.34, 0.04, (-0.5, -1.25, 0.62), kt.light, verts=12)
    for a in (0.3, 2.8):
        wo.stool(kt, (-0.5 + math.cos(a) * 0.6, -1.25 + math.sin(a) * 0.45, 0.0))
    return "town_izakaya_lv1"


def town_izakaya_lv3():
    """Izakaya lv3: a two-storey tavern blazing with red lanterns (rows under both eaves, down the sides, along the
    balcony), a giant lantern at the door, a big cedar ball, a pyramid of straw sake barrels, two barrel tables."""
    k.reset()
    kt = TKit(422)
    w, d = 4.4, 5.0
    hw, hd = w / 2 - 0.06, d / 2 - 0.06

    def front(top):
        with placed((-0.7, -hd + 0.02, 0.19)):
            shoji_panels(kt, "Door", 1.6, top - 0.35, panels=2, open_k=0.5)
        k.box("Lit", (1.7, 0.04, 1.7), (-0.7, -hd + 0.45, 1.05), kt.lit, bevel=0)
        wo.noren(kt, (-0.7, -hd - 0.05, top - 0.1), 1.5, 0.55, "noren_indigo")
        wo.lattice(kt, "Koshi", 0.3, hw - 0.07, 0.85, top - 0.18, -hd)
        k.box("Skirt", (hw - 0.37, 0.06, 0.62), ((0.3 + hw - 0.07) / 2, -hd, 0.52), kt.rnd.choice(kt.planks), bevel=0.01, segments=1)
        lantern_row(kt, -hw + 0.1, hw - 0.1, -hd - 0.4, top - 0.1, 8, scale=0.7, cord=0.05)
        for sx in (-1, 1):
            k.box("LanternPole", (0.05, 0.05, 2.0), (sx * (hw + 0.12), -hd - 0.15, 1.0), kt.charred, bevel=0, segments=1)
            for i in range(4):
                chochin(kt, "SideLantern", (sx * (hw + 0.12), -hd - 0.15, 0.3 + i * 0.42), scale=0.75, cord=0.0)
        wo.lantern(kt, "BigLantern", (0.8, -hd - 0.55, top - 1.3), scale=1.8, cord=0.3)
        k.blob("Sugidama", (0.6, 0.6, 0.6), (-0.7, -hd - 0.65, top - 0.6), k.mat("Sugidama", (0.46, 0.56, 0.34)), subdiv=2)
        k.cyl("SugidamaCord", 0.01, 0.25, (-0.7, -hd - 0.65, top - 0.17), kt.dark, verts=6)
    top, z1 = townhouse(kt, front, upper="mushiko", balcony=True, w=w, d=d, span=w + 0.2)
    yb = -d / 2 + 0.2 - 0.55 + 0.03
    lantern_row(kt, -1.8, 1.8, yb, top + 0.95, 7, scale=0.6, cord=0.05)
    lantern_row(kt, -1.8, 1.8, -d / 2 + 0.05, z1 - 0.05, 6, scale=0.6, cord=0.05)
    xs = w / 2 + 0.45
    n = 0
    for lvl, count in enumerate((4, 3, 2, 1)):
        for i in range(count):
            komodaru(kt, (xs, -1.2 + (i - (count - 1) / 2) * 0.52, lvl * 0.47), s=0.95)
            n += 1
    for x in (-1.3, 0.9):
        barrel_up(kt, (x, -d / 2 - 1.3, 0.0), s=1.25)
        k.cyl("TableTop", 0.36, 0.04, (x, -d / 2 - 1.3, 0.65), kt.light, verts=12)
        for a in (0.4, 2.7):
            wo.stool(kt, (x + math.cos(a) * 0.62, -d / 2 - 1.3 + math.sin(a) * 0.5, 0.0))
    return "town_izakaya_lv3"


# dango

def town_dango_shop_lv1():
    """Sweets lv1: a little hand cart with the giant lit dango skewer standing on it (the emblem), a grill, a tray of
    mochi, a red parasol, a small red bench."""
    k.reset()
    kt = TKit(431)
    top = wo.cart(kt, length=1.3, depth=0.75)
    wo.brazier(kt, (0.3, 0.0, top), kettle=False, grill=True)
    wo.mochi_tray(kt, (-0.25, -0.08, top))
    dango_sign(kt, (-0.5, 0.22, top), s=0.6)
    wo.parasol(kt, (-0.9, 0.7, 0.0), tilt=(-0.1, 0.12, 0))
    wo.felt_bench(kt, (0.3, -1.05, 0.0), length=1.1)
    wo.lantern(kt, "Lantern", (0.62, -0.32, top + 0.55), scale=0.6, cord=0.0)
    k.box("LanternStick", (0.03, 0.03, 0.55), (0.62, -0.32, top + 0.28), kt.dark, bevel=0, segments=1)
    return "town_dango_shop_lv1"


def town_dango_shop_lv3():
    """Sweets lv3: a two-storey sweets house: an open counter of trays and a grill, a pink noren, a balcony hung with
    lanterns and a red felt rail, the giant lit dango skewer on the roof, two red benches and two parasols."""
    k.reset()
    kt = TKit(432)
    w, d = 4.4, 5.0
    hw, hd = w / 2 - 0.06, d / 2 - 0.06

    def front(top):
        k.box("CounterCore", (w - 0.5, 0.55, 0.62), (0, -hd + 0.38, 0.5), kt.wood, bevel=0)
        k.slats("Slat", -w / 2 + 0.3, w / 2 - 0.3, 0.22, 0.8, -hd + 0.1, kt.planks, kt.rnd)
        k.box("Counter", (w - 0.36, 0.65, 0.07), (0, -hd + 0.38, 0.84), kt.light, bevel=0.025, segments=1)
        for x in (-1.4, -0.75):
            wo.mochi_tray(kt, (x, -hd + 0.35, 0.875))
        wo.brazier(kt, (0.1, -hd + 0.38, 0.875), kettle=False, grill=True)
        wo.display_case(kt, (1.2, -hd + 0.45, 0.875), width=1.0)
        k.box("BackLit", (w - 0.6, 0.04, 1.2), (0, hd - 0.12, 1.2), kt.lit, bevel=0)
        wo.noren(kt, (0, -hd - 0.02, top - 0.1), 3.0, 0.5, "noren_pink")
        for x in (-1.0, 1.0):
            wo.felt_bench(kt, (x, -hd - 1.05, 0.0), length=1.4)
        wo.parasol(kt, (-w / 2 - 0.45, -hd - 0.7, 0.0))
        wo.parasol(kt, (w / 2 + 0.45, -hd - 0.7, 0.0), tilt=(0.12, 0.1, 0))
        k.box("SignFrame", (0.36, 0.12, 0.46), (hw + 0.12, -hd - 0.08, 1.4), kt.dark, bevel=0.015, segments=1)
        k.card("Sign", "sign_dango", (0.32, 0.42), (hw + 0.12, -hd - 0.145, 1.4), (math.pi / 2, 0, 0), glow=True)
    top, z1 = townhouse(kt, front, upper="shoji", balcony=True, w=w, d=d, span=w + 0.2)
    yb = -d / 2 + 0.2 - 0.55 + 0.03
    k.box("FeltRail", (w - 0.4, 0.1, 0.06), (0, yb, top + 0.92), kt.felt, bevel=0.01, segments=1)
    lantern_row(kt, -1.8, 1.8, yb - 0.05, top + 0.9, 6, scale=0.6, mats=[kt.paper, kt.paper_white], cord=0.04)
    dango_sign(kt, (0, 0.05, z1 + 1.15), s=1.0)
    return "town_dango_shop_lv3"


# umbrellas

UMB_COLS = [(0.84, 0.30, 0.22), (0.30, 0.38, 0.62), (0.96, 0.78, 0.34)]


def store_umbrella_lv1():
    """Umbrellas lv1: a hand cart with a fan of three open umbrellas raised on a pole (the emblem), folded umbrellas on
    the bed, a tub of closed ones, a lit lantern."""
    k.reset()
    kt = TKit(441)
    top = wo.cart(kt, length=1.3, depth=0.75)
    k.box("FanPole", (0.07, 0.07, 1.3), (-0.45, 0.25, top + 0.65), kt.dark, bevel=0.01, segments=1)
    umbrella_fan(kt, -0.95, 0.05, 0.25, top + 1.1, 3, 0.5, UMB_COLS)
    for i in range(6):
        k.cyl("Folded", 0.045, 0.8, (-0.1 + 0.0 * i, -0.25 + i * 0.1, top + 0.06), k.mat("Wagasa" + str(UMB_COLS[i % 3]), UMB_COLS[i % 3]), verts=8,
              r2=0.02, rot=(0, math.pi / 2, 0.1 * i))
    barrel_up(kt, (-1.0, -0.6, 0.0), s=0.9)
    for i in range(5):
        a = i * 1.25
        wagasa(kt, (-1.0 + math.cos(a) * 0.07, -0.6 + math.sin(a) * 0.07, 0.15), 0.55, UMB_COLS[i % 3], rot=(math.cos(a) * 0.12, math.sin(a) * 0.12, 0), closed=True)
    wo.lantern(kt, "Lantern", (0.5, -0.35, top + 0.62), scale=0.6, paper=kt.yellow, cord=0.0)
    k.box("LanternStick", (0.03, 0.03, 0.62), (0.5, -0.35, top + 0.31), kt.dark, bevel=0, segments=1)
    return "store_umbrella_lv1"


def store_umbrella_lv3():
    """Umbrellas lv3: a grand umbrella shop: a fan of seven big open umbrellas along the ridge (the emblem), open
    umbrellas drying inside the open front, two big umbrellas on stands outside, tubs of closed ones, yellow lanterns,
    a lit picture sign, an indigo noren."""
    k.reset()
    kt = TKit(442)
    w, d = 4.6, 4.0
    top, ridge = one_storey_shop(kt, w, d)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    umbrella_fan(kt, -2.0, 2.0, 0.0, ridge, 7, 0.62, UMB_COLS)
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        wagasa(kt, (x, 0.3, 1.45 + 0.15 * (i % 2)), 0.45, UMB_COLS[i % 3], rot=(math.pi / 2 - 0.15, 0, 0))
    k.box("Display", (w - 0.8, 0.5, 0.45), (0, -hd + 0.5, 0.42), kt.wood, bevel=0.02, segments=1)
    for i in range(8):
        k.cyl("Folded", 0.045, 0.8, (-1.6 + i * 0.45, -hd + 0.5, 0.7), k.mat("Wagasa" + str(UMB_COLS[i % 3]), UMB_COLS[i % 3]), verts=8,
              r2=0.02, rot=(math.pi / 2, 0, 0.1))
    wo.noren(kt, (0, -hd - 0.02, top - 0.1), 3.6, 0.4, "noren_indigo")
    for x, y, c in ((-w / 2 - 0.55, -hd - 0.5, UMB_COLS[0]), (w / 2 + 0.55, -hd - 0.5, UMB_COLS[1])):
        k.cyl("UmbrellaPole", 0.025, 1.8, (x, y, 0.9), kt.dark, verts=6)
        wagasa(kt, (x, y, 1.85), 0.85, c, rot=(0.25, 0, 0))
        k.box("UmbrellaStand", (0.28, 0.28, 0.1), (x, y, 0.05), kt.stone_dark, bevel=0.03, segments=1)
    for x in (-w / 2 - 0.4, w / 2 + 0.4):
        barrel_up(kt, (x, 0.6, 0.0), s=0.9)
        for i in range(5):
            a = i * 1.25
            wagasa(kt, (x + math.cos(a) * 0.07, 0.6 + math.sin(a) * 0.07, 0.15), 0.55, UMB_COLS[i % 3], rot=(math.cos(a) * 0.12, math.sin(a) * 0.12, 0), closed=True)
    wo.sign(kt, (hw - 0.2, -hd - 0.14, 1.55), "sign_umbrella", (0.46, 0.46), glow=True)
    for x in (-hw + 0.2, hw - 0.2):
        wo.lantern(kt, "Lantern", (x, -hd - 0.35, top - 0.7), paper=kt.yellow, cord=0.25)
    return "store_umbrella_lv3"


# charms

CHARM_COLS = [(0.86, 0.30, 0.24), (0.30, 0.40, 0.66), (0.96, 0.78, 0.36), (0.48, 0.66, 0.46), (0.94, 0.66, 0.72), (0.58, 0.40, 0.64)]


def charm_rod(kt, x0, x1, y, z, n, offset=0):
    bags = [k.mat("Charm" + str(i), c) for i, c in enumerate(CHARM_COLS)]
    k.cyl("CharmRod", 0.018, x1 - x0 + 0.1, ((x0 + x1) / 2, y, z + 0.04), kt.dark, verts=6, rot=(0, math.pi / 2, 0))
    for i in range(n):
        x = x0 + (x1 - x0) * i / max(1, n - 1)
        k.box("CharmBag", (0.08, 0.03, 0.12), (x, y, z - 0.16), bags[(i + offset) % 6], bevel=0.01, segments=1)
        k.cyl("CharmCord", 0.006, 0.12, (x, y, z - 0.04), kt.gold, verts=4)


def ema_rack(kt, loc, width=1.3, rows=2, roof=True):
    """A rack of blank wooden ema plaques on red cords, under a little red-boarded roof."""
    ex, ey, _ = loc
    for sx in (-1, 1):
        k.box("EmaPost", (0.08, 0.08, 1.8), (ex + sx * width / 2, ey, 0.9), kt.dark, bevel=0.015, segments=1)
    if roof:
        k.board_roof("EmaRoof", width + 0.1, 0.45, 0.16, (ex, ey, 1.82), kt.dark, [kt.red], kt.rnd, overhang=0.12, thickness=0.04)
    for r in range(rows):
        z = 1.4 - r * 0.45
        k.box("EmaBar", (width - 0.1, 0.05, 0.05), (ex, ey, z), kt.dark, bevel=0, segments=1)
        n = int((width - 0.2) / 0.2)
        for i in range(n):
            x = ex - (width - 0.2) / 2 + (width - 0.2) * (i + 0.5) / n  # (evenly between the posts, clear of them)
            o = k.prism("Ema", [(-0.08, 0.0), (0.08, 0.0), (0.08, 0.13), (0.0, 0.18), (-0.08, 0.13)], 0.02, (0, 0, 0), kt.light, bevel=0.005)
            o.rotation_euler = (0, 0, math.pi / 2)
            o.location = (x, ey - 0.04 - 0.01 * (i % 2), z - 0.26)
            k.cyl("EmaCord", 0.005, 0.08, (x, ey - 0.04, z - 0.05), kt.red, verts=4)


def store_charm_lv1():
    """Charms lv1: a table under a red cloth canopy, rows of colourful charm bags hanging from its front (the emblem),
    a small ema rack, a white lantern on a stand, a gold bell."""
    k.reset()
    kt = TKit(451)
    k.box("Table", (1.6, 0.7, 0.06), (0, 0, 0.82), kt.light, bevel=0.015, segments=1)
    for sx in (-0.72, 0.72):
        for sy in (-0.28, 0.28):
            k.box("TableLeg", (0.06, 0.06, 0.8), (sx, sy, 0.4), kt.dark, bevel=0.01, segments=1)
    k.box("TableCloth", (1.64, 0.74, 0.02), (0, 0, 0.86), kt.felt, bevel=0.005, segments=1)
    k.box("ClothDrape", (1.64, 0.02, 0.35), (0, -0.37, 0.7), kt.felt, bevel=0.005, segments=1)
    wo.canopy(kt, 2.0, 1.3, 1.95, [(-0.92, -0.55), (-0.92, 0.55), (0.92, -0.55), (0.92, 0.55)], cloth_colour=(0.82, 0.28, 0.22))
    charm_rod(kt, -0.85, 0.85, -0.66, 1.75, 9)
    charm_rod(kt, -0.85, 0.85, -0.66, 1.45, 9, offset=3)
    bags = [k.mat("Charm" + str(i), c) for i, c in enumerate(CHARM_COLS)]
    for i in range(8):
        k.box("CharmBagLying", (0.07, 0.03, 0.1), (-0.6 + i * 0.17, -0.1, 0.92), bags[i % 6], bevel=0.008, rot=(0.3, 0, 0), segments=1)
    ema_rack(kt, (-1.55, 0.1, 0), width=0.9, rows=2)
    wo.lantern(kt, "WhiteLantern", (1.25, -0.4, 0.85), scale=0.75, paper=kt.paper_white, cord=0.0)
    k.box("LanternStand", (0.05, 0.05, 0.85), (1.25, -0.4, 0.425), kt.dark, bevel=0, segments=1)
    k.lathe("Suzu", [(0, 0), (0.07, 0.02), (0.09, 0.08), (0.06, 0.15), (0, 0.17)], (0.45, 0.15, 0.88), kt.gold, verts=10)
    return "store_charm_lv1"


def store_charm_lv3():
    """Charms lv3: a grand charm house with vermilion posts and red-trimmed tiled roofs, a little shimenawa rope over
    its open front, three rows of hanging charms (the emblem), a wall of ema plaques at the side, white lanterns, a gold
    bell on a red-and-white rope."""
    k.reset()
    kt = TKit(452)
    w, d = 4.6, 4.0
    top, ridge = one_storey_shop(kt, w, d)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    for x in (-hw, -hw / 3, hw / 3, hw):
        k.box("RedPost", (0.15, 0.15, top - 0.2), (x, -hd, (top + 0.2) / 2), kt.red, bevel=0.02, segments=1)
    k.box("RedBeam", (w + 0.1, 0.18, 0.2), (0, -hd, top - 0.04), kt.red, bevel=0.02, segments=1)
    eave_y = -d / 2 - 0.55 + 0.1
    k.box("RedEave", (w + 0.5, 0.06, 0.16), (0, eave_y, top + 0.12), kt.red, bevel=0.015, segments=1)
    for r, z in enumerate((top - 0.25, top - 0.55, top - 0.85)):
        charm_rod(kt, -hw + 0.3, hw - 0.3, -hd - 0.1, z, 16, offset=r)
    k.box("CounterCore", (w - 0.6, 0.5, 0.6), (0, -hd + 0.5, 0.5), kt.wood, bevel=0)
    k.box("Counter", (w - 0.5, 0.6, 0.07), (0, -hd + 0.5, 0.83), kt.felt, bevel=0.02, segments=1)
    bags = [k.mat("Charm" + str(i), c) for i, c in enumerate(CHARM_COLS)]
    for i in range(14):
        k.box("CharmBagLying", (0.07, 0.03, 0.1), (-1.7 + i * 0.26, -hd + 0.45, 0.92), bags[i % 6], bevel=0.008, rot=(0.3, 0, 0), segments=1)
    pts = [(-1.4 + 2.8 * t / 10, -hd - 0.12, top + 0.02 - 0.22 * math.sin(math.pi * t / 10)) for t in range(11)]
    tube("Shimenawa", pts, [0.04 + 0.06 * math.sin(math.pi * t / 10) for t in range(11)], kt.rope, sides=6)
    for t in (0.25, 0.5, 0.75):
        shide(kt, -1.4 + 2.8 * t, -hd - 0.16, top - 0.2 * math.sin(math.pi * t) - 0.05)
    with placed((-w / 2 - 0.75, -0.2, 0.0), -math.pi / 2):
        ema_rack(kt, (0, 0, 0), width=2.4, rows=3)
    for x in (-hw - 0.05, hw + 0.05):
        wo.lantern(kt, "WhiteLantern", (x, -hd - 0.45, top - 0.75), scale=1.0, paper=kt.paper_white, cord=0.25)
    k.lathe("Suzu", [(0, 0), (0.12, 0.03), (0.16, 0.12), (0.12, 0.24), (0, 0.27)], (hw / 3 + 0.4, -hd - 0.15, top - 0.7), kt.gold, verts=12)
    for i in range(4):
        k.cyl("BellRope", 0.035, 0.2, (hw / 3 + 0.4, -hd - 0.15, top - 0.8 - i * 0.2), kt.red if i % 2 else kt.paper_white, verts=6)
    return "store_charm_lv3"


# lanterns

def store_lantern_lv1():
    """Lanterns lv1: a wooden frame stand hung with glowing paper lanterns in red, white and yellow (the emblem), a
    little work table with a half-made frame and a roll of paper."""
    k.reset()
    kt = TKit(461)
    mats = [kt.paper, kt.paper_white, kt.yellow]
    for sx in (-1, 1):
        k.box("FramePost", (0.09, 0.09, 2.2), (sx * 1.0, 0.0, 1.1), kt.dark, bevel=0.015, rot=kt.lean(), segments=1)
        k.box("FrameFoot", (0.14, 0.6, 0.1), (sx * 1.0, 0.0, 0.05), kt.dark, bevel=0.015, segments=1)
    for z, n, sc in ((2.15, 5, 0.75), (1.6, 4, 0.6)):
        k.box("FrameBar", (2.2, 0.07, 0.07), (0, 0.0, z), kt.dark, bevel=0.01, segments=1)
        lantern_row(kt, -0.8, 0.8, -0.05 if n == 5 else 0.05, z - 0.04, n, scale=sc, mats=mats[(n % 3):] + mats[:(n % 3)], cord=0.06)
    k.box("Table", (1.2, 0.55, 0.05), (0, -0.75, 0.75), kt.light, bevel=0.015, segments=1)
    for sx in (-0.52, 0.52):
        k.box("TableLeg", (0.05, 0.45, 0.72), (sx, -0.75, 0.36), kt.dark, bevel=0.01, segments=1)
    fx, fy, fz = -0.25, -0.75, 0.78
    for r, z in ((0.1, 0.0), (0.15, 0.07), (0.17, 0.17), (0.15, 0.27), (0.1, 0.34)):
        wo.torus("FrameRing", r, 0.008, (fx, fy, fz + z), kt.bamboo, seg=12, minor_seg=4)
    k.cyl("PaperRoll", 0.05, 0.45, (0.3, -0.75, 0.83), kt.cream, verts=10, rot=(0, math.pi / 2, 0))
    return "store_lantern_lv1"


def store_lantern_lv3():
    """Lanterns lv3: a two-storey lantern house hung all over with glowing lanterns (rows under the pent roof, along the
    balcony and the upper eave, down the sides), a giant yellow lantern hanging at the centre as its sign, a counter of
    half-made frames."""
    k.reset()
    kt = TKit(462)
    w, d = 4.4, 5.0
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    mats = [kt.paper, kt.paper_white, kt.yellow]

    def front(top):
        k.box("CounterCore", (w - 0.6, 0.5, 0.6), (0, -hd + 0.45, 0.5), kt.wood, bevel=0)
        k.box("Counter", (w - 0.5, 0.6, 0.07), (0, -hd + 0.45, 0.83), kt.light, bevel=0.02, segments=1)
        for i, x in enumerate((-1.4, -0.6, 0.6, 1.4)):
            chochin(kt, "Finished", (x, -hd + 0.45, 0.87), scale=0.5 + 0.1 * (i % 2), paper=mats[i % 3], cord=0.0)
        for r, z in ((0.12, 0.0), (0.18, 0.08), (0.2, 0.2), (0.18, 0.32), (0.12, 0.4)):
            wo.torus("FrameRing", r, 0.008, (0.0, -hd + 0.45, 0.87 + z), kt.bamboo, seg=12, minor_seg=4)
        k.box("BackLit", (w - 0.6, 0.04, 1.3), (0, hd - 0.12, 1.3), kt.lit, bevel=0)
        lantern_row(kt, -hw, hw, -hd - 0.4, top - 0.1, 8, scale=0.7, mats=mats, cord=0.05)
        lantern_row(kt, -hw + 0.3, hw - 0.3, -hd + 0.3, top - 0.15, 5, scale=0.8, mats=[kt.yellow, kt.paper, kt.paper_white], cord=0.3)
        for sx in (-1, 1):
            k.box("LanternPole", (0.05, 0.05, 2.0), (sx * (hw + 0.12), -hd - 0.15, 1.0), kt.charred, bevel=0, segments=1)
            for i in range(4):
                chochin(kt, "SideLantern", (sx * (hw + 0.12), -hd - 0.15, 0.3 + i * 0.42), scale=0.75, paper=mats[(i + (sx > 0)) % 3], cord=0.0)
        big_lantern(kt, "GiantLantern", (0, -hd - 0.75, top - 1.55), s=1.0, paper=kt.yellow)
        k.cyl("GiantCord", 0.015, 0.4, (0, -hd - 0.75, top - 0.35), kt.black, verts=6)
        wo.noren(kt, (0, -hd - 0.02, top - 0.06), 3.6, 0.26, "noren_red")
    top, z1 = townhouse(kt, front, upper="shoji", balcony=True, w=w, d=d, span=w + 0.2)
    yb = -d / 2 + 0.2 - 0.55 + 0.03
    lantern_row(kt, -1.8, 1.8, yb - 0.02, top + 0.9, 7, scale=0.6, mats=mats, cord=0.04)
    lantern_row(kt, -1.8, 1.8, -d / 2 + 0.05, z1 - 0.05, 6, scale=0.6, mats=mats[1:] + mats[:1], cord=0.05)
    return "store_lantern_lv3"


# fish

def store_fishmonger_lv1():
    """Fish lv1: a hand cart under an indigo cloth canopy with a tilted tray of fish on ice, the lit sea bream emblem on
    a pole, buckets."""
    k.reset()
    kt = TKit(471)
    top = wo.cart(kt, length=1.4, depth=0.8)
    ice_display(kt, (0, -0.05, top + 0.12), 1.3, d=0.65, rows=2)
    wo.canopy(kt, 1.9, 1.3, 1.95, [(-0.8, -0.55), (-0.8, 0.55), (0.7, -0.55), (0.7, 0.55)], cloth_colour=(0.30, 0.38, 0.58))
    bream_sign(kt, (-0.05, 0.0, 2.1), s=0.5)
    for i, (x, y) in enumerate(((-1.15, -0.4), (-1.2, 0.2))):
        k.lathe("Bucket", [(0, 0), (0.17, 0), (0.2, 0.28), (0, 0.28)], (x, y, 0.0), kt.wood, verts=10)
        k.cyl("BucketWater", 0.18, 0.02, (x, y, 0.27), kt.water, verts=10)
    fish(kt, (-1.15, -0.4, 0.28), 0.5, s=0.6)
    wo.lantern(kt, "Lantern", (0.7, -0.55, 1.45), scale=0.7, cord=0.3)
    return "store_fishmonger_lv1"


def store_fishmonger_lv3():
    """Fish lv3: a grand fish shop: two tiers of tilted ice displays across the open front, the big lit sea bream on
    the ridge (the emblem, bigger), two lines of drying fish, barrels and buckets, a wide indigo noren, lanterns."""
    k.reset()
    kt = TKit(472)
    w, d = 4.6, 4.0
    top, ridge = one_storey_shop(kt, w, d)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    k.box("DisplayCore", (w - 0.5, 1.1, 0.75), (0, -hd + 0.65, 0.56), kt.wood, bevel=0.02, segments=1)
    ice_display(kt, (0, -hd + 0.4, 1.05), w - 0.6, d=0.6, rows=2)
    ice_display(kt, (0, -hd + 0.95, 1.3), w - 0.8, d=0.5, rows=1)
    bream_sign(kt, (0, 0, ridge + 0.1), s=1.2)
    dried = k.mat("DriedFish", (0.74, 0.62, 0.46))
    for r, z in enumerate((top - 0.25, top - 0.6)):
        k.cyl("DryRope", 0.008, w - 0.4, (0, -hd - 0.2, z), kt.rope, verts=4, rot=(0, math.pi / 2, 0))
        for i in range(10):
            k.blob("DriedFish", (0.07, 0.035, 0.24), (-hw + 0.35 + i * (w - 0.7) / 9, -hd - 0.2, z - 0.08), dried, subdiv=1)
    wo.noren(kt, (0, -hd - 0.02, top - 0.08), 3.8, 0.3, "noren_indigo")
    for x in (-w / 2 - 0.45, w / 2 + 0.45):
        barrel_up(kt, (x, -0.4, 0.0), s=1.5)
        k.cyl("BarrelWater", 0.3, 0.02, (x, -0.4, 0.75), kt.water, verts=12)
        k.lathe("Bucket", [(0, 0), (0.17, 0), (0.2, 0.28), (0, 0.28)], (x, 0.6, 0.0), kt.wood, verts=10)
    wo.sign(kt, (hw - 0.15, -hd - 0.14, 1.75), "sign_fish", (0.44, 0.44), glow=True)
    for x in (-hw + 0.2, hw - 0.2):
        wo.lantern(kt, "Lantern", (x, -hd - 0.4, top - 0.75), cord=0.25)
    return "store_fishmonger_lv3"


# tofu

def store_tofu_lv1():
    """Tofu lv1: a small cart with a water tank of white tofu, a tray of fried tofu, a short white noren and a pair of
    tall white lanterns (the emblem, smaller)."""
    k.reset()
    kt = TKit(481)
    counter, top = yatai_base(kt, length=1.6, depth=0.85)
    tofu_tank(kt, (-0.3, -0.1, counter + 0.03), w=0.9)
    fried_tofu_tray(kt, (0.45, -0.1, counter + 0.03))
    wo.noren(kt, (0, -0.425 - 0.12, top - 0.02), 1.6, 0.34, "noren_white")
    for sx in (-1, 1):
        tall_white_lantern(kt, sx * 1.15, -0.55, h=1.2, s=0.8)
    k.lathe("Bucket", [(0, 0), (0.17, 0), (0.2, 0.28), (0, 0.28)], (-1.2, 0.3, 0.0), kt.wood, verts=10)
    k.cyl("BucketWater", 0.18, 0.02, (-1.2, 0.3, 0.27), kt.water, verts=10)
    return "store_tofu_lv1"


def store_tofu_lv3():
    """Tofu lv3: a grand white tofu house: white plaster walls above the boards, two water tanks of tofu and trays of
    fried tofu across the open front, a steaming soy-milk cauldron, a little chimney with steam, a wide white noren,
    two pairs of tall white lanterns (the emblem, doubled), lit back windows."""
    k.reset()
    kt = TKit(482)
    w, d = 4.6, 4.0
    top, ridge = one_storey_shop(kt, w, d, roof_mat=kt.tile_dark)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    for sx in (-1, 1):
        k.box("PlasterBand", (0.08, d - 0.3, 0.9), (sx * (hw + 0.04), 0, top - 0.5), kt.plaster, bevel=0.01, segments=1)
    k.box("PlasterBack", (w - 0.3, 0.08, 0.9), (0, hd + 0.04, top - 0.5), kt.plaster, bevel=0.01, segments=1)
    k.box("CounterCore", (w - 0.6, 0.6, 0.6), (0, -hd + 0.45, 0.5), kt.wood, bevel=0)
    k.box("Counter", (w - 0.5, 0.7, 0.07), (0, -hd + 0.45, 0.83), kt.light, bevel=0.02, segments=1)
    tofu_tank(kt, (-1.3, -hd + 0.45, 0.87), w=1.1)
    tofu_tank(kt, (0.0, -hd + 0.45, 0.87), w=1.1)
    fried_tofu_tray(kt, (1.0, -hd + 0.35, 0.87))
    fried_tofu_tray(kt, (1.5, -hd + 0.55, 0.87))
    k.lathe("Cauldron", [(0, 0), (0.35, 0), (0.42, 0.35), (0.45, 0.4), (0, 0.4)], (0.9, hd - 0.8, 0.19), kt.iron, verts=14)
    k.box("CauldronFire", (0.9, 0.9, 0.3), (0.9, hd - 0.8, 0.15), k.mat("Clay", (0.66, 0.44, 0.32)), bevel=0.03, segments=1)
    steam(kt, (0.9, hd - 0.8, 0.85), n=3, s=1.2)
    k.box("BackLit", (1.6, 0.04, 0.8), (-1.0, hd - 0.12, 1.5), kt.lit, bevel=0)
    cx, cy = -1.4, 0.8
    k.box("Chimney", (0.45, 0.45, 1.2), (cx, cy, ridge - 0.5), kt.plaster, bevel=0.02, segments=1)
    k.box("ChimneyCap", (0.55, 0.55, 0.1), (cx, cy, ridge + 0.12), kt.charred, bevel=0.02, segments=1)
    steam(kt, (cx, cy, ridge + 0.45), n=3, s=1.0)
    wo.noren(kt, (0, -hd - 0.02, top - 0.08), 3.8, 0.55, "noren_white")
    for x in (-w / 2 - 0.35, -w / 2 - 0.85, w / 2 + 0.35, w / 2 + 0.85):
        tall_white_lantern(kt, x, -hd - 0.35, h=1.5)
    return "store_tofu_lv3"


# --- the town office, a small temple, an Inari shrine -----------------------------------------------------------

def plaster_wall(kt, a, b, h=1.9, t=0.3):
    """A compound wall (tsuiji-bei) from a to b (x, y): a stone foot, white plaster with a dark band, a tiled cap."""
    a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
    mid = (a + b) / 2
    length = (b - a).length
    yaw = math.atan2(b.y - a.y, b.x - a.x)
    with placed((mid.x, mid.y, 0), yaw):
        k.box("WallFoot", (length, t + 0.08, 0.35), (0, 0, 0.175), kt.stone_dark, bevel=0.03, segments=1)
        k.box("Wall", (length - 0.02, t, h - 0.35), (0, 0, 0.35 + (h - 0.35) / 2), kt.plaster, bevel=0.02, segments=1)
        k.box("WallBand", (length, t + 0.02, 0.07), (0, 0, h - 0.35), kt.dark, bevel=0, segments=1)
        for f in (0.33, 0.66):  # white lines on the wall's band (sujibei), painted as thin strips
            k.box("WallLine", (length, t + 0.01, 0.03), (0, 0, 0.35 + (h - 0.35) * f), k.mat("PlasterLine", (0.90, 0.86, 0.78)), bevel=0)
        k.prism("WallCap", [(-t / 2 - 0.18, 0.0), (t / 2 + 0.18, 0.0), (0.0, 0.24)], length + 0.1, (0, 0, h), kt.tile, bevel=0.02)
        k.box("WallCapRidge", (length + 0.12, 0.12, 0.09), (0, 0, h + 0.26), k.mat("Ridge", (0.36, 0.40, 0.44)), bevel=0.02, segments=1)


def nobori(kt, loc, colour, h=3.6):
    """A tall banner (nobori) on a pole, blank but for a painted crest."""
    x, y, z = loc
    k.cyl("NoboriPole", 0.03, h, (x, y, z + h / 2), kt.bamboo, verts=6)
    k.box("NoboriBar", (0.5, 0.03, 0.03), (x + 0.25, y, z + h - 0.05), kt.bamboo, bevel=0)
    k.box("Nobori", (0.46, 0.02, h * 0.62), (x + 0.26, y, z + h - 0.1 - h * 0.31), k.mat("Nobori" + str(colour), colour), bevel=0.005, segments=1)
    k.cyl("NoboriCrest", 0.12, 0.025, (x + 0.26, y - 0.015, z + h - 0.55), kt.cream, verts=12, rot=(math.pi / 2, 0, 0))


def town_hall():
    """The town office (machi-bugyōsho style), about 14 x 12: a walled compound of white plaster walls with tiled caps,
    a big roofed gate (yakui-mon) with its doors open, two big lanterns on it, banners inside the wall, a stone path to
    a grand hall on a stone base under a hip-and-gable teal roof with a curved karahafu porch and walls of lit shoji, a
    drum tower with a big taiko in the yard (its signature with the gate), stone lanterns and a pine."""
    k.reset()
    kt = TKit(491)
    W_, D_ = 14.0, 12.0
    k.box("Yard", (W_ - 0.4, D_ - 0.4, 0.04), (0, 0, 0.02), k.mat("Gravel", (0.86, 0.82, 0.72)), bevel=0)
    yw = -D_ / 2 + 0.2
    gx = 1.8
    plaster_wall(kt, (-W_ / 2, yw), (-gx - 0.25, yw))
    plaster_wall(kt, (gx + 0.25, yw), (W_ / 2, yw))
    plaster_wall(kt, (-W_ / 2 + 0.15, yw), (-W_ / 2 + 0.15, D_ / 2))
    plaster_wall(kt, (W_ / 2 - 0.15, yw), (W_ / 2 - 0.15, D_ / 2))
    plaster_wall(kt, (-W_ / 2, D_ / 2 - 0.15), (W_ / 2, D_ / 2 - 0.15))
    # the gate
    for sx in (-1, 1):
        k.box("GatePost", (0.34, 0.34, 3.4), (sx * gx, yw, 1.7), kt.charred, bevel=0.03, segments=1)
        k.box("GateBackPost", (0.24, 0.24, 3.1), (sx * gx, yw + 1.3, 1.55), kt.charred, bevel=0.03, segments=1)
        k.box("GateTie", (0.2, 1.4, 0.22), (sx * gx, yw + 0.65, 3.0), kt.charred, bevel=0.02, segments=1)
        k.box("GateDoor", (gx - 0.25, 0.1, 2.6), (sx * gx * 0.95, yw + 0.75, 1.35), kt.rnd.choice(kt.planks), bevel=0.02, rot=(0, 0, sx * 1.45), segments=1)
        for z in (0.7, 1.35, 2.0):
            k.cyl("DoorStud", 0.03, 0.12, (sx * (gx - 0.08), yw + 0.75 + 0.0, z), kt.iron, verts=6)
    k.box("GateBeam", (2 * gx + 0.6, 0.3, 0.32), (0, yw, 3.25), kt.charred, bevel=0.03, segments=1)
    k.box("GateBeamBack", (2 * gx + 0.5, 0.24, 0.26), (0, yw + 1.3, 3.05), kt.charred, bevel=0.03, segments=1)
    with placed((0, yw + 0.6, 0)):
        tiled_gable("GateRoof", 2 * gx + 1.0, 2.0, 1.0, (0, 0, 3.4), kt.tile, overhang=0.45, rnd=kt.rnd, step=0.26)
        for sx in (-1, 1):
            k.prism("GateGable", [(-1.0, 0.0), (1.0, 0.0), (0.0, 0.98)], 0.08, (sx * (gx + 0.5), 0, 3.4), kt.charred, bevel=0.01)
            k.cyl("GateCrest", 0.2, 0.05, (sx * (gx + 0.56), 0, 3.85), kt.gold, verts=12, rot=(0, math.pi / 2, 0))
    k.box("GatePlaque", (1.3, 0.1, 0.5), (0, yw - 0.18, 2.75), kt.charred, bevel=0.03, segments=1)
    k.box("GatePlaqueFace", (1.1, 0.04, 0.34), (0, yw - 0.24, 2.75), kt.gold, bevel=0)
    for sx in (-1, 1):
        big_lantern(kt, "GateLantern", (sx * 1.05, yw - 0.35, 1.75), s=0.75)
        k.cyl("GateLanternCord", 0.015, 0.6, (sx * 1.05, yw - 0.35, 2.8), kt.black, verts=6)
    # banners along the inside of the front wall
    for i, x in enumerate((-5.6, -4.4, 3.6, 4.8)):
        nobori(kt, (x, yw + 0.55, 0.0), ((0.28, 0.36, 0.56), (0.86, 0.32, 0.26))[i % 2])
    # the path
    for i in range(9):
        y = yw + 1.6 + i * 0.6
        k.box("PathSlab", (1.4, 0.5, 0.08), (0, y, 0.05), kt.rnd.choice(kt.stones), bevel=0.02, rot=(0, 0, kt.rnd.uniform(-0.04, 0.04)), segments=1)
    for sx in (-1, 1):
        wo.stone_lantern(kt, (sx * 1.4, yw + 3.0, 0.0), s=1.0)
    # the hall
    hy = 2.2
    with placed((0, hy, 0)):
        k.stone_band("HallBase", (10.4, 6.2, 0.6), (0, 0, 0), kt.stones, kt.rnd, course=0.3, block=0.9)
        steps(kt, 3.0, -3.1 - 0.75, 0.6, 3, depth=0.25)
        z0 = 0.6
        hx, hyy = 4.6, 2.5
        zt = z0 + 2.9
        k.box("HallCore", (2 * hx - 0.2, 2 * hyy - 0.2, zt - z0), (0, 0.1, (z0 + zt) / 2), kt.plaster, bevel=0.02, segments=1)
        for i in range(7):
            x = -hx + 2 * hx * i / 6
            for y in (-hyy, hyy):
                k.box("Pillar", (0.22, 0.22, zt - z0), (x, y, (z0 + zt) / 2), kt.dark, bevel=0.03, segments=1)
        for i in range(6):
            x = -hx + 2 * hx / 6 * (i + 0.5)
            with placed((x, -hyy - 0.02, z0 + 0.1)):
                shoji_panels(kt, "HallShoji", 2 * hx / 6 - 0.2, 2.1, panels=2, open_k=0.4 if i in (2, 3) else 0.0)
        k.box("HallLit", (2.6, 0.04, 2.0), (0, -hyy + 0.4, z0 + 1.1), kt.lit, bevel=0)
        for sx in (-1, 1):
            for j in (0, 1):
                with placed((sx * (hx + 0.02), -1.0 + 2.0 * j, z0 + 0.9), math.pi / 2 if sx > 0 else -math.pi / 2):
                    shoji_panels(kt, "SideShoji", 1.4, 1.2, panels=2)
        k.box("Veranda", (2 * hx + 0.6, 0.6, 0.1), (0, -hyy - 0.3, z0 + 0.02), kt.light, bevel=0.015, segments=1)
        for z in (zt - 0.1,):
            k.box("HallBeam", (2 * hx + 0.3, 2 * hyy + 0.3, 0.2), (0, 0, z), kt.charred, bevel=0.02, segments=1)
        k.box("HallBracket", (2 * hx + 0.9, 2 * hyy + 0.9, 0.22), (0, 0, zt + 0.11), kt.dark, bevel=0.02, segments=1)
        irimoya(kt, "HallRoof", (hx + 1.5, hyy + 1.4), (hx - 1.4, hyy - 1.2), zt + 0.2, zt + 1.4, 1.4, kt.tile, upturn=0.45, flare=0.35,
                sag=0.15, thick=0.22, rib_step=0.6, step=0.3)
        karahafu(kt, "Porch", 3.4, -hyy - 0.1, -hyy - 1.9, zt - 0.25, 0.9, kt.tile)
        for sx in (-1, 1):
            k.box("PorchPost", (0.2, 0.2, zt - 0.25 - z0 + 0.05), (sx * 1.45, -hyy - 1.7, (zt - 0.25 + z0) / 2 - 0.3), kt.dark, bevel=0.02, segments=1)
        for sx in (-1, 1):
            hanging_bronze_lantern(kt, (sx * 1.0, -hyy - 1.3, zt - 0.3), s=1.0)
    # the drum tower in the yard, front right
    tx, ty = 4.4, -2.0
    with placed((tx, ty, 0)):
        for sx in (-1, 1):
            for sy in (-1, 1):
                k.box("TowerPost", (0.16, 0.16, 3.6), (sx * 0.8, sy * 0.8, 1.8), kt.charred, bevel=0.02, rot=(sy * 0.02, -sx * 0.02, 0), segments=1)
        k.box("TowerFloor", (2.0, 2.0, 0.12), (0, 0, 2.3), kt.light, bevel=0.02, segments=1)
        for side in range(4):
            ang = side * math.pi / 2
            c, s_ = math.cos(ang), math.sin(ang)
            k.box("TowerRail", (1.9, 0.07, 0.07), (0.95 * s_, -0.95 * c, 2.9), kt.dark, bevel=0, rot=(0, 0, ang), segments=1)
            k.box("TowerBrace", (1.6, 0.06, 0.08), (0.8 * s_, -0.8 * c, 1.1), kt.wood, bevel=0, rot=(0.0, 0.6 if side % 2 else -0.6, ang), segments=1)
        k.box("TowerTie", (1.8, 1.8, 0.14), (0, 0, 3.55), kt.charred, bevel=0.02, segments=1)
        wo.hip_roof("TowerRoof", 0.12, 1.35, 3.65, 4.4, kt.tile, upturn=0.25, flare=0.18, sag=0.07, thick=0.14, n=6, ribs=7)
        k.cyl("TowerCap", 0.24, 0.16, (0, 0, 4.45), kt.tile, verts=4, r2=0.05, rot=(0, 0, math.pi / 4))
        k.cyl("Taiko", 0.45, 0.6, (0, 0, 2.95), k.mat("TaikoBody", (0.62, 0.24, 0.18)), verts=16, rot=(0, math.pi / 2, 0))
        for sx in (-1, 1):
            k.cyl("TaikoHead", 0.47, 0.03, (sx * 0.31, 0, 2.95), kt.cream, verts=16, rot=(0, math.pi / 2, 0))
            k.cyl("TaikoCrest", 0.15, 0.02, (sx * 0.33, 0, 2.95), kt.black, verts=12, rot=(0, math.pi / 2, 0))
        k.box("TaikoStand", (0.5, 0.9, 0.18), (0, 0, 2.45), kt.dark, bevel=0.02, segments=1)
        for sx in (-1, 1):
            k.cyl("Stick", 0.02, 0.45, (0.4 * sx, -0.35, 2.75), kt.light, verts=4, rot=(0.6, 0, 0))
        wo.lantern(kt, "TowerLantern", (0.9, -0.9, 3.0), scale=0.7, cord=0.2)
        for i in range(8):
            k.box("TowerRung", (0.5, 0.05, 0.04), (0, -0.82, 0.3 + i * 0.27), kt.light, bevel=0, segments=1)
        for sx in (-0.23, 0.23):
            k.box("TowerLadder", (0.05, 0.05, 2.3), (sx, -0.82, 1.15), kt.light, bevel=0, segments=1)
    wo.gnarled_pine(kt, (-4.6, -2.3, 0.0), s=0.95, lean=-0.7, seed=491)
    for x in (-W_ / 2 + 1.0, W_ / 2 - 1.0):
        k.box("YardLampFoot", (0.3, 0.3, 0.12), (x, yw + 0.9, 0.06), kt.stone_dark, bevel=0.03, segments=1)
        k.box("YardLampPost", (0.1, 0.1, 1.4), (x, yw + 0.9, 0.8), kt.dark, bevel=0.02, segments=1)
        k.box("YardLampBox", (0.28, 0.28, 0.36), (x, yw + 0.9, 1.68), kt.paper_white, bevel=0.01, segments=1)
        k.cyl("YardLampRoof", 0.28, 0.16, (x, yw + 0.9, 1.93), kt.charred, verts=4, r2=0.04, rot=(0, 0, math.pi / 4))
    return "town_hall"


def incense_burner(kt, loc, s=1.0):
    """A bronze incense burner (jōkōro) on a stone base: a bowl on three legs with glowing incense sticks, four posts,
    a little bronze roof with a gold jewel."""
    with placed(loc):
        k.box("BurnerBase", (1.0 * s, 1.0 * s, 0.3 * s), (0, 0, 0.15 * s), kt.stone, bevel=0.04, segments=1)
        for a in range(3):
            ang = a * 2 * math.pi / 3 + math.pi / 2
            k.box("BurnerLeg", (0.1 * s, 0.1 * s, 0.35 * s), (0.25 * s * math.cos(ang), 0.25 * s * math.sin(ang), 0.45 * s), kt.bronze, bevel=0.02, segments=1)
        k.lathe("Burner", [(0, 0), (0.25 * s, 0), (0.38 * s, 0.13 * s), (0.4 * s, 0.34 * s), (0.35 * s, 0.38 * s), (0, 0.38 * s)], (0, 0, 0.58 * s), kt.bronze, verts=12)
        k.cyl("Ash", 0.33 * s, 0.02, (0, 0, 0.95 * s), k.mat("Ash", (0.86, 0.82, 0.76)), verts=12)
        for i in range(5):
            k.cyl("Incense", 0.01, 0.22 * s, (-0.12 * s + i * 0.06 * s, 0.04 * (i % 2) * s, 1.06 * s), k.mat("IncenseTip", (0.96, 0.44, 0.22), glow=True), verts=4)
        for sx in (-1, 1):
            for sy in (-1, 1):
                k.box("BurnerPost", (0.05 * s, 0.05 * s, 0.6 * s), (sx * 0.32 * s, sy * 0.32 * s, 1.25 * s), kt.bronze, bevel=0, segments=1)
        rect_hip("BurnerRoof", (0.06 * s, 0.06 * s), (0.6 * s, 0.6 * s), 1.55 * s, 1.95 * s, kt.bronze, upturn=0.1 * s, flare=0.08 * s, sag=0.03 * s,
                 thick=0.06 * s, n=6, ribs=False, hip_mat=kt.bronze)
        k.lathe("BurnerJewel", [(0, 0), (0.06 * s, 0), (0.07 * s, 0.06 * s), (0.035 * s, 0.12 * s), (0, 0.16 * s)], (0, 0, 1.97 * s), kt.gold, verts=8)


def temple_small_hall():
    """A small neighbourhood temple hall, about 7 x 6: a chunky square hall on a stone base with a pyramid roof (hōgyō)
    crowned by a bronze jewel finial, dark pillars, lit lattice doors, a veranda with a low railing, a big round white
    paper lantern hanging over the steps (its signature), a bronze incense burner and a stone water basin in front."""
    k.reset()
    kt = TKit(492)
    bw, bd, bh = 7.0, 6.0, 0.5
    k.stone_band("Base", (bw, bd, bh), (0, 0, 0), kt.stones, kt.rnd, course=0.25, block=0.7)
    steps(kt, 2.4, -bd / 2 - 0.75, bh, 3, depth=0.25)
    deck = bh + 0.07
    for i in range(16):
        x = -bw / 2 + 0.25 + (bw - 0.5) * (i + 0.5) / 16
        k.box("Veranda", ((bw - 0.5) / 16 - 0.015, bd - 0.5, 0.07), (x, 0, bh + 0.035), kt.rnd.choice(kt.pale), bevel=0)
    rx, ry = bw / 2 - 0.35, bd / 2 - 0.35
    for a, b in (((-rx, -ry), (-1.3, -ry)), ((1.3, -ry), (rx, -ry)), ((rx, -ry), (rx, ry)), ((rx, ry), (-rx, ry)), ((-rx, ry), (-rx, -ry))):
        length = (Vector(b) - Vector(a)).length
        wo.railing(kt, (a[0], a[1], deck), (b[0], b[1], deck), max(2, int(length / 1.2)), h=0.55, cap=kt.gold, rail_mat=kt.charred, mid=False)
    hx, hy = 2.4, 2.0
    zt = deck + 2.7
    k.box("HallCore", (2 * hx - 0.2, 2 * hy - 0.2, zt - deck), (0, 0, (deck + zt) / 2), kt.plaster, bevel=0.02, segments=1)
    pillar = k.mat("PillarDark", (0.46, 0.32, 0.24), grain=True)
    for x in (-hx, -hx / 3, hx / 3, hx):
        for y in (-hy, hy):
            k.cyl("Pillar", 0.16, zt - deck, (x, y, (deck + zt) / 2), pillar, verts=10)
    for y in (-hy / 3, hy / 3):
        for x in (-hx, hx):
            k.cyl("Pillar", 0.16, zt - deck, (x, y, (deck + zt) / 2), pillar, verts=10)
    for i in range(3):
        x = -hx + 2 * hx / 3 * (i + 0.5)
        wo.lattice(kt, "FrontDoor", x - hx / 3 + 0.18, x + hx / 3 - 0.18, deck + 0.12, zt - 0.6, -hy - 0.06, bar=0.05, gap=0.1)
    for sx in (-1, 1):
        with placed((sx * (hx + 0.06), 0.0, deck + 0.9), math.pi / 2 if sx > 0 else -math.pi / 2):
            wo.lattice(kt, "SideWin", -0.6, 0.6, 0.0, 1.0, 0.0)
    k.box("Nageshi", (2 * hx + 0.4, 2 * hy + 0.4, 0.18), (0, 0, zt - 0.12), kt.charred, bevel=0.02, segments=1)
    k.box("PlasterBand", (2 * hx + 0.25, 2 * hy + 0.25, 0.4), (0, 0, zt - 0.42), kt.plaster, bevel=0.01, segments=1)
    k.box("Bracket", (2 * hx + 0.9, 2 * hy + 0.9, 0.22), (0, 0, zt + 0.11), kt.charred, bevel=0.03, segments=1)
    k.box("Bracket", (2 * hx + 1.5, 2 * hy + 1.5, 0.2), (0, 0, zt + 0.32), kt.dark, bevel=0.03, segments=1)
    wo.hip_roof("Roof", 0.3, 3.5, zt + 0.4, zt + 2.6, kt.tile, upturn=0.5, flare=0.4, sag=0.2, thick=0.22, n=8, ribs=13)
    k.cyl("RoofCap", 0.55, 0.35, (0, 0, zt + 2.68), kt.tile, verts=4, r2=0.18, rot=(0, 0, math.pi / 4))
    k.box("Roban", (0.4, 0.4, 0.2), (0, 0, zt + 2.95), kt.bronze, bevel=0.02, segments=1)
    k.lathe("Fukubachi", [(0, 0), (0.25, 0), (0.25, 0.08), (0.15, 0.18), (0, 0.18)], (0, 0, zt + 3.05), kt.bronze, verts=12)
    k.lathe("Hoju", [(0, 0), (0.14, 0.02), (0.17, 0.16), (0.09, 0.32), (0, 0.42)], (0, 0, zt + 3.22), kt.gold, verts=12)
    big_lantern(kt, "HallLantern", (0, -hy - 0.7, zt - 1.55), s=1.05, paper=kt.paper_white)
    k.cyl("LanternCord", 0.015, 0.45, (0, -hy - 0.7, zt - 0.27), kt.black, verts=6)
    saisen_box(kt, (0, -hy - 0.45, deck), w=1.2)
    incense_burner(kt, (0, -bd / 2 - 2.2, 0.0), s=0.85)
    bx, by = -2.4, -bd / 2 - 1.5
    st = k.mat("WellStone", (0.70, 0.68, 0.62))
    k.box("Basin", (1.1, 0.65, 0.6), (bx, by, 0.3), st, bevel=0.06, segments=2)
    k.box("BasinWater", (0.9, 0.45, 0.02), (bx, by, 0.6), kt.water, bevel=0)
    k.box("SpoutPost", (0.12, 0.12, 1.0), (bx + 0.7, by + 0.1, 0.5), kt.stone_dark, bevel=0.02, segments=1)
    k.cyl("Spout", 0.035, 0.6, (bx + 0.45, by + 0.1, 0.95), kt.bamboo, verts=8, rot=(0, math.pi / 2 + 0.25, 0))
    for i in range(3):
        k.cyl("Ladle", 0.012, 0.45, (bx - 0.2 + i * 0.15, by - 0.2, 0.64), kt.bamboo, verts=4, rot=(math.pi / 2, 0, 0))
        k.cyl("LadleCup", 0.04, 0.07, (bx - 0.2 + i * 0.15, by - 0.42, 0.66), kt.bamboo, verts=8)
    wo.stone_lantern(kt, (2.4, -bd / 2 - 1.5, 0.0), s=0.9)
    return "temple_small_hall"


def fox_statue(kt, loc, flip, holds="key"):
    """A white stone fox (Inari's messenger) sitting on a plinth, facing -Y and turned toward the middle: pointed snout
    and tall ears, a bushy tail curling up, a red bib, a gold key or jewel in its mouth."""
    before = _names()
    white = k.mat("FoxStone", (0.94, 0.92, 0.87))
    k.stone_band("FoxPlinth", (0.6, 0.5, 0.55), (0, 0, 0), kt.stones, kt.rnd, course=0.28, block=0.35)
    k.box("FoxCap", (0.66, 0.56, 0.08), (0, 0, 0.59), kt.stone, bevel=0.03, segments=1)
    z = 0.63
    k.blob("FoxHaunch", (0.4, 0.42, 0.26), (0, 0.06, z + 0.13), white)
    k.blob("FoxBody", (0.3, 0.28, 0.5), (0, -0.01, z + 0.32), white, rot=(-0.2, 0, 0))
    for sx in (-1, 1):
        k.blob("FoxLeg", (0.08, 0.09, 0.34), (sx * 0.07, -0.11, z + 0.17), white, subdiv=1)
    k.blob("FoxHead", (0.24, 0.24, 0.22), (0, -0.07, z + 0.64), white)
    k.cyl("FoxSnout", 0.07, 0.2, (0, -0.23, z + 0.61), white, verts=8, r2=0.02, rot=(math.pi / 2 + 0.15, 0, 0))
    for sx in (-1, 1):
        k.cyl("FoxEar", 0.05, 0.16, (sx * 0.07, -0.04, z + 0.8), white, verts=6, r2=0.008, rot=(0, sx * 0.25, 0))
        k.box("FoxEye", (0.06, 0.01, 0.015), (sx * 0.06, -0.185, z + 0.67), kt.red, bevel=0, rot=(0, sx * 0.4, 0))
    k.blob("FoxTail", (0.17, 0.16, 0.5), (0, 0.22, z + 0.45), white, rot=(-0.35, 0, 0))
    k.blob("FoxTailTip", (0.13, 0.12, 0.16), (0, 0.32, z + 0.72), white, subdiv=1)
    bib = k.prism("FoxBib", [(-0.13, 0.0), (0.13, 0.0), (0.0, -0.2)], 0.02, (0, 0, 0), k.mat("Bib", (0.84, 0.28, 0.22)))
    bib.rotation_euler = (-0.25, 0, math.pi / 2)
    bib.location = (0, -0.16, z + 0.5)
    if holds == "key":
        k.box("FoxKey", (0.2, 0.03, 0.04), (0, -0.32, z + 0.58), kt.gold, bevel=0.005, segments=1)
        wo.torus("FoxKeyRing", 0.04, 0.012, (0.11, -0.32, z + 0.58), kt.gold, rot=(math.pi / 2, 0, 0), seg=8, minor_seg=4)
    else:
        k.blob("FoxJewel", (0.09, 0.09, 0.1), (0, -0.33, z + 0.57), kt.gold, subdiv=1)
    m = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(-flip * 0.3, 4, "Z")
    for o in bpy.data.objects:
        if o.name not in before:
            o.matrix_world = m @ o.matrix_world


def shrine_inari():
    """A small Inari shrine, about 5 x 4: a row of small vermilion torii leading to a vermilion hokora on a stone base
    under a dark bark roof, its paper door lit, two white fox statues with red bibs (one with a key, one with a jewel),
    offerings of sake, rice balls and fried tofu, a pair of small red lanterns."""
    k.reset()
    kt = TKit(493)
    k.box("Gravel", (5.0, 4.0, 0.04), (0, 0, 0.02), k.mat("Gravel", (0.86, 0.82, 0.72)), bevel=0)
    hy = 1.15
    k.stone_band("HokoraBase", (1.8, 1.5, 0.45), (0, hy, 0), kt.stones, kt.rnd, course=0.22, block=0.4)
    z = 0.45
    k.box("HokoraBody", (1.1, 0.9, 0.95), (0, hy + 0.05, z + 0.475), kt.red, bevel=0.02, segments=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("HokoraPost", (0.1, 0.1, 1.0), (sx * 0.57, hy + 0.05 + sy * 0.47, z + 0.5), kt.red, bevel=0.015, segments=1)
    k.box("HokoraDoorFrame", (0.72, 0.04, 0.72), (0, hy - 0.42, z + 0.45), kt.charred, bevel=0.01, segments=1)
    k.box("HokoraDoor", (0.62, 0.03, 0.62), (0, hy - 0.44, z + 0.45), kt.shoji, bevel=0)
    for f in (-0.1, 0.1):
        k.box("HokoraBar", (0.025, 0.02, 0.62), (f, hy - 0.46, z + 0.45), kt.charred, bevel=0)
    k.cyl("Mirror", 0.09, 0.02, (0, hy - 0.465, z + 0.5), kt.gold, verts=12, rot=(math.pi / 2, 0, 0))
    k.box("HokoraBeam", (1.35, 1.15, 0.1), (0, hy + 0.05, z + 1.0), kt.charred, bevel=0.015, segments=1)
    bark_roof("HokoraRoof", 1.7, (hy + 0.9, z + 1.05), (hy + 0.1, z + 1.55), (hy - 0.9, z + 0.95),
              [k.mat("BarkRoof", BARK_ROOF), k.mat("BarkEdge", BARK_EDGE)], thick=0.16, sag=0.08)
    k.box("HokoraRidge", (1.8, 0.16, 0.12), (0, hy + 0.1, z + 1.55), k.mat("BarkEdge", BARK_EDGE), bevel=0.03, segments=1)
    for sx in (-1, 1):
        for a in (-0.55, 0.55):
            k.box("Chigi", (0.04, 0.06, 0.45), (sx * 0.86, hy + 0.1 + a * 0.15, z + 1.7), kt.charred, bevel=0.005, rot=(a, 0, 0), segments=1)
    tube("HokoraRope", [(-0.5, hy - 0.5, z + 0.95), (0, hy - 0.5, z + 0.85), (0.5, hy - 0.5, z + 0.95)], [0.03, 0.05, 0.03], kt.rope, sides=6)
    shide(kt, -0.2, hy - 0.52, z + 0.88, s=0.7)
    shide(kt, 0.2, hy - 0.52, z + 0.88, s=0.7)
    # offerings
    k.box("OfferingTable", (1.1, 0.4, 0.06), (0, hy - 0.95, 0.62), kt.light, bevel=0.01, segments=1)
    for sx in (-0.48, 0.48):
        k.box("OfferingLeg", (0.05, 0.35, 0.6), (sx, hy - 0.95, 0.3), kt.dark, bevel=0, segments=1)
    for dx in (-0.4, -0.28):
        k.lathe("Tokkuri", [(0, 0), (0.045, 0), (0.055, 0.08), (0.02, 0.18), (0.03, 0.2), (0, 0.2)], (dx, hy - 0.95, 0.65), kt.cream, verts=8)
    k.cyl("Dish", 0.12, 0.02, (0.05, hy - 0.95, 0.66), kt.cream, verts=12)
    fried = k.mat("FriedTofu", (0.90, 0.66, 0.32))
    for i in range(2):
        k.box("Aburaage", (0.12, 0.08, 0.03), (0.02 + i * 0.06, hy - 0.95, 0.685 + i * 0.03), fried, bevel=0.01, segments=1)
    for dx in (0.3, 0.4):
        k.blob("RiceBall", (0.08, 0.06, 0.08), (dx, hy - 0.95, 0.69), kt.cream, subdiv=1)
    # the foxes, the lanterns, the torii row
    fox_statue(kt, (-1.25, 0.5, 0.0), -1, holds="key")
    fox_statue(kt, (1.25, 0.5, 0.0), 1, holds="jewel")
    for sx in (-1, 1):
        k.box("LanternPost", (0.06, 0.06, 1.1), (sx * 1.9, 1.3, 0.55), kt.red, bevel=0.01, segments=1)
        chochin(kt, "RedLantern", (sx * 1.9 - sx * 0.0, 1.3, 1.1), scale=0.7, paper=kt.paper, cord=0.0)
    for i, y in enumerate((-1.75, -1.15, -0.55)):
        wo.torii(kt, f"T{i}", (0, y, 0.0), 1.85 - 0.06 * i, 1.15, 0.065, plaque=(i == 0), collar=0.15)
    for i in range(6):
        y = -1.95 + i * 0.4
        k.box("PathSlab", (0.75, 0.32, 0.06), (0, y, 0.05), kt.rnd.choice(kt.stones), bevel=0.02, segments=1)
    k.crossed_card("Tuft", "grass_tuft", (0.4, 0.3), (-2.1, -1.3, 0.04), yaw=0.4)
    k.crossed_card("Tuft", "grass_tuft", (0.4, 0.3), (2.0, -0.6, 0.04), yaw=1.3)
    return "shrine_inari"


def _alias(fn, new_id):
    def f():
        fn()
        return new_id
    f.__name__ = new_id
    return f


def town_kusuriya():
    """D216: a pharmacy (kusuriya), the town doctor's medicine shop, 6 x 5: an open front under a deep tiled street
    roof, a wall of a hundred little herb drawers (hyakumi-dansu) behind the counter with brass pulls, a big gilded
    gourd hanging from the eave (the medicine sellers' sign: its signature), a green noren, a stone grinding mortar
    (yagen) and ceramic jars on the counter, flat baskets of drying herbs on a rack outside, a lantern each side."""
    k.reset()
    kt = TKit(341)
    w, d = 6.0, 5.0
    top = wo.shop_box(kt, w, d, 2.35)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    ridge = street_roof(kt, w + 0.5, d, top + 0.02, 1.5, eave=0.75, gx=w / 2 - 0.05)
    k.box("Fascia", (w + 0.04, 0.12, 0.16), (0, -hd, top + 0.06), kt.dark, bevel=0.02, segments=1)
    # the wall of herb drawers behind the counter
    cab = k.mat("WoodCabinet", (0.50, 0.32, 0.20), grain=True)
    brass = k.mat("Brass", (0.82, 0.64, 0.30))
    k.box("CabinetBody", (4.6, 0.5, 2.0), (0, hd - 0.4, 0.19 + 1.0), cab, bevel=0.02, segments=1)
    for row in range(8):
        for col in range(12):
            x = -2.2 + col * 0.4
            z = 0.36 + row * 0.24
            k.box("Drawer", (0.36, 0.03, 0.2), (x, hd - 0.66, z), kt.rnd.choice(kt.planks), bevel=0.008, segments=1)
            k.cyl("DrawerPull", 0.018, 0.03, (x, hd - 0.69, z), brass, verts=6, rot=(math.pi / 2, 0, 0))
            if kt.rnd.random() < 0.3:
                k.box("DrawerLabel", (0.14, 0.005, 0.07), (x, hd - 0.685, z + 0.05), kt.paper_white, bevel=0)
    # the counter, the mortar, jars, paper packets, scales
    k.box("Counter", (4.2, 0.7, 0.85), (0, -0.4, 0.19 + 0.425), kt.dark, bevel=0.03, segments=2)
    k.box("CounterTop", (4.4, 0.8, 0.06), (0, -0.4, 1.07), kt.light, bevel=0.015, segments=1)
    stone = k.mat("StoneMortar", (0.58, 0.56, 0.52))
    k.box("YagenBoat", (0.6, 0.18, 0.14), (-1.2, -0.45, 1.17), stone, bevel=0.04, segments=2)
    k.cyl("YagenWheel", 0.11, 0.03, (-1.2, -0.45, 1.3), kt.iron, verts=14, rot=(0, math.pi / 2, 0))
    k.cyl("YagenAxle", 0.012, 0.4, (-1.2, -0.45, 1.3), kt.wood, verts=6, rot=(0, math.pi / 2, 0))
    jars = [k.mat("JarGlaze0", (0.30, 0.42, 0.36)), k.mat("JarGlaze1", (0.62, 0.48, 0.34)), k.mat("JarGlaze2", (0.88, 0.86, 0.80))]
    for i, x in enumerate((0.2, 0.55, 0.9, 1.25)):
        r = kt.rnd.uniform(0.09, 0.13)
        k.lathe("HerbJar", [(0, 0), (r, 0), (r * 1.15, r * 1.2), (r * 0.6, r * 2.0), (r * 0.65, r * 2.2), (0, r * 2.2)], (x, -0.4, 1.1), jars[i % 3], verts=12)
        k.cyl("JarLid", r * 0.7, 0.04, (x, -0.4, 1.1 + r * 2.2 + 0.02), kt.wood, verts=10)
    for i in range(5):
        k.box("PaperPacket", (0.12, 0.09, 0.03), (1.6 + (i % 3) * 0.14, -0.55 + (i // 3) * 0.12, 1.12), kt.paper_white, bevel=0.005, rot=(0, 0, kt.rnd.uniform(-0.3, 0.3)))
    k.cyl("ScaleBeam", 0.01, 0.6, (-0.4, -0.35, 1.5), brass, verts=6, rot=(0, math.pi / 2, 0))
    k.cyl("ScalePost", 0.015, 0.4, (-0.4, -0.35, 1.3), kt.dark, verts=6)
    for sx in (-1, 1):
        k.cyl("ScalePan", 0.08, 0.015, (-0.4 + sx * 0.28, -0.35, 1.36), brass, verts=10)
    # the gourd sign (hyotan) hanging from the eave: two bulbs, a waist cord, gold leaf
    gold = k.mat("GourdGold", (0.92, 0.70, 0.26))
    gx, gy = 1.9, -hd - 0.5
    k.box("GourdArm", (0.08, 0.9, 0.08), (gx, -hd - 0.15, top + 0.25), kt.charred, bevel=0.01, segments=1)
    k.cyl("GourdCord", 0.012, 0.3, (gx, gy, top + 0.08), kt.rope, verts=4)
    k.blob("GourdTop", (0.26, 0.26, 0.28), (gx, gy, top - 0.26), gold, subdiv=2)
    k.cyl("GourdWaist", 0.12, 0.08, (gx, gy, top - 0.48), k.mat("RopeRed", (0.72, 0.16, 0.12)), verts=12)
    k.blob("GourdBottom", (0.38, 0.38, 0.4), (gx, gy, top - 0.82), gold, subdiv=2)
    k.box("GourdPlate", (0.22, 0.02, 0.26), (gx, gy - 0.2, top - 0.84), kt.dark, bevel=0.01, segments=1)
    wo.noren(kt, (-1.2, -hd - 0.08, top - 0.05), 2.2, 0.95, "noren_green")
    # a rack of flat baskets with drying herbs beside the front
    herbs = [k.mat("HerbDry0", (0.52, 0.60, 0.34)), k.mat("HerbDry1", (0.70, 0.56, 0.30)), k.mat("HerbDry2", (0.62, 0.30, 0.22))]
    rx = -hw - 0.55
    for sy in (-1, 1):
        k.box("RackLeg", (0.06, 0.06, 1.1), (rx, -hd + 0.4 + sy * 0.5, 0.55), kt.dark, bevel=0.01, segments=1)
    for i, z in enumerate((0.4, 0.75, 1.08)):
        k.cyl("HerbBasket", 0.42, 0.05, (rx, -hd + 0.4, z), kt.basket, verts=16)
        for j in range(9):
            a = kt.rnd.uniform(0, math.tau)
            rr = kt.rnd.uniform(0, 0.3)
            k.blob("HerbLeaf", (0.07, 0.05, 0.012), (rx + math.cos(a) * rr, -hd + 0.4 + math.sin(a) * rr, z + 0.035), herbs[(i + j) % 3], rot=(0, 0, a), subdiv=1)
    for sx in (-1, 1):
        wo.lantern(kt, "FrontLantern", (sx * (hw - 0.15), -hd - 0.25, top - 0.55), scale=0.9, paper=kt.paper_white, cord=0.3)
    k.box("Bench", (1.2, 0.36, 0.06), (2.0, -hd - 0.9, 0.45), kt.light, bevel=0.015, segments=1)
    for dx in (-0.5, 0.5):
        k.box("BenchLeg", (0.06, 0.3, 0.42), (2.0 + dx, -hd - 0.9, 0.21), kt.dark, bevel=0.01, segments=1)
    return "town_kusuriya"


def town_land_office():
    """Polish-03 #27 (the owner: "a real building in a visible spot, not a signboard"): the land office (地所役場), 5.4 x
    3.6: an open front under a tiled street roof, the clerk's counter with an abacus, ledgers and the seal box, shelves
    of rolled maps behind; outside, the painted map of the market's land on a board between two posts (its signature),
    the land sign hung from the eave, an indigo noren, survey stakes and a red-and-white measuring rod leaning by the
    door, a lantern each side."""
    k.reset()
    kt = TKit(353)
    w, d = 5.4, 3.6
    top = wo.shop_box(kt, w, d, 2.3)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    street_roof(kt, w + 0.5, d, top + 0.02, 1.3, eave=0.7, gx=w / 2 - 0.05)
    k.box("Fascia", (w + 0.04, 0.12, 0.16), (0, -hd, top + 0.06), kt.dark, bevel=0.02, segments=1)
    # shelves of rolled maps and ledgers on the back wall
    k.box("Shelf", (3.6, 0.45, 1.8), (0, hd - 0.3, 0.19 + 0.9), kt.dark, bevel=0.02, segments=1)
    for row in range(4):
        z = 0.45 + row * 0.42
        k.box("ShelfBoard", (3.5, 0.42, 0.03), (0, hd - 0.32, z - 0.12), kt.light, bevel=0.005, segments=1)
        for i in range(11):
            x = -1.6 + i * 0.32
            if (row + i) % 3 == 0:
                k.cyl("MapRoll", 0.06, 0.4, (x, hd - 0.34, z), kt.paper_white, verts=10, rot=(math.pi / 2, 0, 0))
                k.cyl("MapTie", 0.062, 0.03, (x, hd - 0.34, z), k.mat("TieRed", (0.72, 0.18, 0.14)), verts=10, rot=(math.pi / 2, 0, 0))
            else:
                k.box("Ledger", (0.08, 0.3, 0.26), (x, hd - 0.34, z + 0.02), kt.rnd.choice(kt.planks), bevel=0.006, segments=1)
    # the counter: an abacus, ledgers, the seal box
    k.box("Counter", (3.4, 0.7, 0.85), (0, -0.3, 0.19 + 0.425), kt.dark, bevel=0.03, segments=2)
    k.box("CounterTop", (3.6, 0.8, 0.06), (0, -0.3, 1.07), kt.light, bevel=0.015, segments=1)
    k.box("Soroban", (0.5, 0.16, 0.03), (-0.9, -0.35, 1.12), kt.dark, bevel=0.006, segments=1)
    bead = k.mat("Bead", (0.30, 0.20, 0.14))
    for i in range(9):
        k.cyl("SorobanBead", 0.012, 0.025, (-1.1 + i * 0.05, -0.35, 1.14), bead, verts=8, rot=(math.pi / 2, 0, 0))
    k.box("LedgerOpen", (0.5, 0.36, 0.03), (0.1, -0.35, 1.115), kt.paper_white, bevel=0.004, segments=1)
    k.box("SealBox", (0.18, 0.12, 0.1), (0.8, -0.35, 1.15), k.mat("Lacquer", (0.55, 0.12, 0.10)), bevel=0.01, segments=1)
    k.cyl("InkPad", 0.05, 0.03, (1.05, -0.35, 1.12), k.mat("InkRed", (0.78, 0.18, 0.14)), verts=12)
    # the map board on its posts, left of the front (the painted land: tools/paint/paint_cards.py land_board)
    bx, by = -hw + 0.9, -hd - 0.65
    for sx in (-1, 1):
        k.box("BoardPost", (0.1, 0.1, 2.0), (bx + sx * 0.95, by, 1.0), kt.dark, bevel=0.015, segments=1)
    k.box("BoardBack", (1.86, 0.06, 1.2), (bx, by + 0.03, 1.25), kt.dark, bevel=0.015, segments=1)
    k.card("LandBoard", "land_board", (1.76, 1.1), (bx, by - 0.005, 1.25), (math.pi / 2, 0, 0))
    k.box("BoardRoof", (2.2, 0.4, 0.05), (bx, by, 1.95), kt.dark, bevel=0.02, segments=1, rot=(0.25, 0, 0))
    # the land sign hung from the eave, the noren, lanterns
    wo.sign(kt, (hw - 0.7, -hd - 0.3, top - 0.45), "sign_land", size=(0.55, 0.55), hang=0.25)
    wo.noren(kt, (0.3, -hd - 0.08, top - 0.05), 2.2, 0.9, "noren_indigo")
    for sx in (-1, 1):
        wo.lantern(kt, "FrontLantern", (sx * (hw - 0.15), -hd - 0.25, top - 0.55), scale=0.9, paper=kt.paper_white, cord=0.3)
    # survey stakes and the measuring rod by the door
    for i in range(5):
        k.box("Stake", (0.05, 0.05, 0.9), (hw + 0.25 + i * 0.07, -hd + 0.3, 0.45), kt.light, bevel=0.008, segments=1, rot=(0.12, -0.1 + i * 0.05, 0))
    red = k.mat("RodRed", (0.80, 0.20, 0.16))
    for i in range(6):
        k.box("RodBand", (0.06, 0.06, 0.34), (hw + 0.2, -hd - 0.2, 0.2 + i * 0.34), red if i % 2 == 0 else kt.paper_white, bevel=0.004, segments=1, rot=(0, -0.12, 0))
    return "town_land_office"


def town_terakoya():
    """D216: the town school (terakoya), 8 x 5.5: a long low hall on a raised floor with a veranda (engawa) along the
    front, its shoji slid open on low writing desks, an inkstone and brush on each; a hip-and-gable tiled roof; a
    school bell hanging in a little frame by the steps (its signature) and a wooden signboard; a sandy yard edge with a
    willow-pattern fence of stakes, a stone lantern."""
    k.reset()
    kt = TKit(342)
    w, d = 8.0, 5.5
    floor_z = 0.55
    k.stone_band("Footing", (w + 0.2, d + 0.2, floor_z - 0.05), (0, 0, 0), kt.stones, kt.rnd, course=0.22)
    k.box("FloorDeck", (w, d, 0.1), (0, 0, floor_z), kt.light, bevel=0.02, segments=1)
    hw, hd = w / 2 - 0.08, d / 2 - 0.08
    wall_top = floor_z + 2.2
    wo.plank_wall(kt, "WallBack", -hw, hw, floor_z, wall_top, hd)
    for sx in (-1, 1):
        wo.plank_wall(kt, "WallSide", -hd + 0.9, hd, floor_z, wall_top, sx * hw, axis="Y")
    front = -hd + 0.9
    for x in [-hw + i * (2 * hw) / 4 for i in range(5)]:
        wo.post(kt, x, front, floor_z, wall_top, size=0.14)
        wo.post(kt, x, -hd, 0.0, wall_top - 0.1, size=0.12)
    for i in range(4):  # shoji panels, slid half open
        x0 = -hw + i * (2 * hw) / 4
        wo.shoji(kt, "Shoji", x0 + 0.06, x0 + (2 * hw) / 8, floor_z + 0.05, wall_top - 0.3, front - 0.02, panels=2)
    k.box("Lintel", (w, 0.14, 0.16), (0, front, wall_top - 0.22), kt.dark, bevel=0.02, segments=1)
    k.box("Engawa", (w, 0.9, 0.08), (0, -hd + 0.45, floor_z - 0.02), kt.light, bevel=0.015, segments=1)
    for x in [-hw + i * (2 * hw) / 6 for i in range(7)]:
        k.box("EngawaLeg", (0.1, 0.1, floor_z), (x, -hd + 0.1, floor_z / 2), kt.dark, bevel=0.01, segments=1)
    steps(kt, 1.4, -hd - 0.05, floor_z, 2)
    # the desks inside, an inkstone and a brush on each, a teacher's desk at the back
    for row in range(2):
        for col in range(5):
            x = -2.8 + col * 1.4
            y = front + 0.9 + row * 1.2
            k.box("Desk", (0.9, 0.4, 0.05), (x, y, floor_z + 0.34), kt.wood, bevel=0.012, segments=1)
            for sx in (-1, 1):
                k.box("DeskLeg", (0.05, 0.36, 0.3), (x + sx * 0.4, y, floor_z + 0.18), kt.dark, bevel=0.008, segments=1)
            k.box("Inkstone", (0.12, 0.18, 0.03), (x + 0.3, y, floor_z + 0.38), kt.charred, bevel=0.01, segments=1)
            k.box("Paper", (0.26, 0.34, 0.005), (x - 0.12, y, floor_z + 0.37), kt.paper_white, bevel=0)
            k.cyl("Brush", 0.008, 0.22, (x + 0.12, y - 0.12, floor_z + 0.38), kt.bamboo, verts=5, rot=(0, math.pi / 2, 0.3))
            k.box("Cushion", (0.4, 0.4, 0.06), (x, y - 0.4, floor_z + 0.08), kt.indigo, bevel=0.03, segments=2)
    k.box("TeacherDesk", (1.4, 0.55, 0.06), (0, hd - 0.7, floor_z + 0.38), kt.dark, bevel=0.015, segments=1)
    k.box("Scroll", (1.2, 0.02, 0.9), (0, hd - 0.12, floor_z + 1.3), kt.paper_white, bevel=0.005, segments=1)
    for l in range(4):
        k.box("Ink", (0.03, 0.005, 0.6), (-0.3 + l * 0.2, hd - 0.135, floor_z + 1.3), k.mat("Ink", (0.1, 0.08, 0.08)), bevel=0)
    # the roof
    irimoya(kt, "Roof", (w / 2 + 0.7, d / 2 + 0.7), (w / 2 - 1.0, d / 2 - 1.2), wall_top + 0.05, wall_top + 1.1, 1.0, kt.tile)
    # the school bell in a little frame by the steps, a signboard
    bx = 2.6
    for sx in (-1, 1):
        wo.post(kt, bx + sx * 0.4, -hd - 1.0, 0.0, 2.0, size=0.1)
    k.box("BellBeam", (1.0, 0.12, 0.12), (bx, -hd - 1.0, 2.0), kt.charred, bevel=0.015, segments=1)
    tiled_gable("BellRoof", 1.1, 0.6, 0.25, (bx, -hd - 1.0, 2.08), kt.tile, overhang=0.15, rnd=kt.rnd)
    k.lathe("Bell", [(0, 0), (0.2, 0), (0.18, 0.05), (0.15, 0.32), (0.08, 0.4), (0, 0.42)], (bx, -hd - 1.0, 1.4), kt.bronze, verts=14)
    k.cyl("BellRope", 0.012, 0.9, (bx + 0.05, -hd - 1.05, 0.95), kt.rope, verts=4)
    k.box("SignPost", (0.1, 0.1, 1.9), (-2.8, -hd - 0.9, 0.95), kt.charred, bevel=0.01, segments=1)
    k.box("SignBoard", (0.32, 0.05, 1.3), (-2.8, -hd - 0.96, 1.2), kt.light, bevel=0.01, segments=1)
    for l in range(3):
        k.box("Ink", (0.14, 0.006, 0.12), (-2.8, -hd - 0.99, 1.6 - l * 0.32), k.mat("Ink", (0.1, 0.08, 0.08)), bevel=0)
    for x in [-hw + i * (2 * hw) / 13 for i in range(14)]:
        if abs(x) < 1.0:
            continue
        k.box("Stake", (0.06, 0.06, 0.55), (x, -hd - 1.8, 0.27), kt.wood, bevel=0.01, rot=kt.lean(0.02), segments=1)
    k.box("StakeRail", (w, 0.04, 0.04), (0, -hd - 1.82, 0.45), kt.dark, bevel=0, segments=1)
    for sx in (-1, 1):
        wo.lantern(kt, "EaveLantern", (sx * (hw - 0.3), -hd - 0.1, wall_top - 0.4), scale=0.85, paper=kt.paper_white, cord=0.3)
    return "town_terakoya"


OBJECTS = {f.__name__: f for f in (
    town_machiya_a, town_machiya_b, town_machiya_c, town_machiya_d,
    town_noodle_shop, town_izakaya, town_dango_shop, town_yatai_noodle, town_yatai_grill,
    store_umbrella_lv2, store_charm_lv2, store_lantern_lv2, store_fishmonger_lv2, store_tofu_lv2,
    town_ryokan, town_sento, town_tea_pavilion, town_well_plaza, town_notice_board, town_fire_tower, town_stone_bridge,
    town_lantern_post,
    temple_main_hall, temple_gate, shrine_haiden, shrine_stone_lanterns, shrine_komainu_pair,
    town_noodle_shop_lv1, _alias(town_noodle_shop, "town_noodle_shop_lv2"), town_noodle_shop_lv3,
    town_izakaya_lv1, _alias(town_izakaya, "town_izakaya_lv2"), town_izakaya_lv3,
    town_dango_shop_lv1, _alias(town_dango_shop, "town_dango_shop_lv2"), town_dango_shop_lv3,
    store_umbrella_lv1, store_umbrella_lv3, store_charm_lv1, store_charm_lv3, store_lantern_lv1, store_lantern_lv3,
    store_fishmonger_lv1, store_fishmonger_lv3, store_tofu_lv1, store_tofu_lv3,
    town_hall, temple_small_hall, shrine_inari, town_kusuriya, town_terakoya, town_land_office)}


def build(name):
    out_id = OBJECTS[name]()
    wo.chunky_tile_ends()
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for o in bpy.data.objects:
        if o.type == "MESH":
            ev = o.evaluated_get(dg)
            m = ev.to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
            for v in m.vertices:
                p = o.matrix_world @ v.co
                lo = Vector((min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)))
                hi = Vector((max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)))
            ev.to_mesh_clear()
    shop_dress.dress(out_id)  # (D540: half open, its signature on top)
    k.export(os.path.join(OUT, out_id + ".glb"))
    print("OBJECT", out_id, "triangles", tris, "bounds x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % (lo.x, hi.x, lo.y, hi.y, lo.z, hi.z))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(OBJECTS):
        build(name)
