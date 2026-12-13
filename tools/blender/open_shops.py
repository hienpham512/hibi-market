"""Open-front market shops (D111, the owner 9 Dec: "I don't want the roof removed when zooming in, I want a redesign,
like Oboro no Ichi's design"). Roofs always stay on: the goods and the life show because every shop is designed open at
the front, under a deep eave, with its goods pushed forward onto tilted shelves, trays and a porch, readable from the
market camera (25-35 degrees down). Oboro no Ichi is the quality and feel target only; these designs are our own (D24).

What every level has (docs/art-bible.md "Buildings and the look of the market"):
  lv1  a yatai: a cart or stand with its own little roof and a lit counter          ~2.4 x 1.8 m
  lv2  an open stall under a deep roof, the counter at the front edge, a porch       ~3.0 x 2.2 m
  lv3  a shop with a wide open ground floor, goods spilling onto the porch          ~3.6 x 2.8 m
  lv4  a two-storey shop with a lit upper floor and a balcony                        ~3.8 x 3.0 m
Heavy curved roofs (kawara tile rows, ridge caps, barge boards, rafters under the eave) in muted teal-blue and slate,
wood shingle or thatch for the small ones. Shoji and lanterns glow at night (the toon "__glow" look).

The goods are chunky piles, each joined into one object named after its kind (Cabbage, Daikon, Carrot, eggplant,
tomato, sweet_potato, Mochi, Dango, Sweet, Box, TeaCaddy, TeaBox, Cup), so StockDisplay can empty the shelves pile by
pile as they sell.

  blender -b --factory-startup --python tools/blender/open_shops.py -- [ids]     # nothing: all 12

Writes assets/models/world/store_<kind>_lv<n>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base centre,
metres; the footprint is two market cells (4 x 4 m): nothing past y = -2.1 below 1.8 m (customers stand at 2.7 m).
"""
import contextlib
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
import shop_dress  # noqa: E402
import world_objects as wo  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
PI = math.pi

TEAL = (0.36, 0.56, 0.62)       # muted teal-blue kawara
SLATE = (0.42, 0.46, 0.54)      # slate-grey kawara
RIDGE = (0.30, 0.33, 0.38)
SOFFIT = (0.78, 0.58, 0.38)     # the warm wood under the eaves
INTERIOR = (1.0, 0.86, 0.62)    # the warm back of the shop, glowing at night
SHINGLE_TONES = ((0.74, 0.54, 0.36), (0.66, 0.47, 0.31), (0.80, 0.60, 0.40))
LACQUER = (0.62, 0.20, 0.17)
PINK = (0.98, 0.76, 0.80)
MATCHA = (0.66, 0.80, 0.50)


def M(name, colour, **kw):
    return k.mat(name, colour, **kw)


SHINGLES = []  # (made after each reset: the materials of a build)


# --- grouping ------------------------------------------------------------------------------------------------------

def _new_since(before):
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def _join(objs, name):
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    return obj


@contextlib.contextmanager
def good(name):
    """Everything made inside is one good: joined into one object called `name` (StockDisplay shows or hides it)."""
    before = set(bpy.data.objects)
    yield
    _join(_new_since(before), name)


@contextlib.contextmanager
def tilted(pivot, angle):
    """Everything made inside is tipped about the X axis through `pivot`, its back rising (a display shelf leaning
    toward the street and the camera)."""
    before = set(bpy.data.objects)
    yield
    p = Vector(pivot)
    turn = Matrix.Translation(p) @ Matrix.Rotation(angle, 4, "X") @ Matrix.Translation(-p)
    for o in [o for o in bpy.data.objects if o not in before]:
        o.matrix_world = turn @ o.matrix_world


# --- the goods (chunky piles, big enough to read at the default zoom) ------------------------------------------------

def zaru(kt, loc, r=0.22, h=0.08):
    """A wide shallow bamboo basket (zaru): goods heap on it."""
    x, y, z = loc
    k.cyl("Zaru", r * 0.78, h, (x, y, z + h / 2), kt.basket, verts=8, r2=r)
    k.cyl("ZaruRim", r + 0.012, 0.03, (x, y, z + h), kt.dark, verts=8)
    return z + h - 0.01


def cabbages(kt, loc, s=1.0):
    x, y, z = loc
    greens = (M("Cabbage", (0.66, 0.82, 0.46)), M("Cabbage2", (0.56, 0.74, 0.38)))
    with good("Cabbage"):
        for i, (dx, dy, dz) in enumerate(((-0.1, -0.05, 0), (0.1, -0.05, 0), (0.0, 0.07, 0.06))):
            k.blob("Head", (0.23 * s, 0.22 * s, 0.18 * s), (x + dx * s, y + dy * s, z + 0.08 * s + dz * s), greens[i % 2], rot=(0, 0, i), subdiv=1)
            if i == 2:
                k.blob("Leaf", (0.15 * s, 0.13 * s, 0.04 * s), (x + dx * s, y + dy * s - 0.02, z + 0.17 * s + dz * s), M("CabbageLeaf", (0.80, 0.90, 0.60)), subdiv=1)


def daikon(kt, loc, s=1.0, n=3, yaw=0.0):
    x, y, z = loc
    white, leaf = M("Daikon", (0.98, 0.96, 0.90)), M("DaikonLeaf", (0.44, 0.66, 0.30))
    c, sn = math.cos(yaw), math.sin(yaw)
    with good("Daikon"):
        for i in range(n):
            off = (-0.5 + i / max(1, n - 1)) * 0.3 * s
            px, py = x - sn * off, y + c * off
            k.cyl("Root", 0.055 * s, 0.46 * s, (px, py, z + 0.06 * s + (i % 2) * 0.03), white, verts=8, r2=0.02 * s, rot=(0, PI / 2, yaw + 0.08 * (i - 1)))
            k.blob("Tops", (0.24 * s, 0.13 * s, 0.09 * s), (px - c * 0.3 * s, py - sn * 0.3 * s, z + 0.09 * s), leaf, rot=(0, 0.25, yaw), subdiv=1)


def carrots(kt, loc, s=1.0):
    x, y, z = loc
    orange, top = M("Carrot", (0.96, 0.52, 0.20)), M("CarrotTop", (0.46, 0.70, 0.30))
    with good("Carrot"):
        for i in range(4):
            a = -0.6 + i * 0.4
            k.cyl("Root", 0.04 * s, 0.26 * s, (x + math.sin(a) * 0.08 * s, y - 0.04 * s + (i % 2) * 0.05 * s, z + 0.04 * s + (i % 3) * 0.02),
                  orange, verts=6, r2=0.006, rot=(PI / 2 - 0.15, 0, a))
        k.blob("Tops", (0.3 * s, 0.14 * s, 0.1 * s), (x, y + 0.14 * s, z + 0.08 * s), top, subdiv=1)


def heap(kt, kind, loc, s=1.0):
    """A heap of round goods (eggplant, tomato, sweet_potato)."""
    x, y, z = loc
    colour = {"eggplant": (0.42, 0.26, 0.52), "tomato": (0.92, 0.30, 0.22), "sweet_potato": (0.74, 0.36, 0.40)}[kind]
    size = {"eggplant": (0.15, 0.08, 0.08), "tomato": (0.1, 0.1, 0.09), "sweet_potato": (0.17, 0.08, 0.075)}[kind]
    m = M(kind.title().replace("_", ""), colour)
    cap = M("Calyx", (0.36, 0.56, 0.28))
    spots = ((-0.09, -0.05, 0), (0.09, -0.05, 0), (0.0, 0.07, 0), (0.0, 0.0, 0.08))  # (D120: four, chunkier)
    with good(kind):
        for i, (dx, dy, dz) in enumerate(spots):
            at = (x + dx * s, y + dy * s, z + size[2] * s / 2 + dz * s)
            k.blob("Fruit", tuple(v * s * 1.25 for v in size), at, m, rot=(0, 0, 0.7 * i), subdiv=1)
            if kind != "sweet_potato" and i == 3:
                k.blob("Cap", (0.04 * s, 0.04 * s, 0.02 * s), (at[0], at[1], at[2] + size[2] * s / 2), cap, subdiv=1)


VEG = ("cabbage", "daikon", "carrot", "tomato", "eggplant", "sweet_potato")


def veg(kt, kind, loc, s=1.0, basket=True):
    """One good on a zaru (or straight on the shelf)."""
    z = zaru(kt, loc, r=0.23 * s) if basket else loc[2]
    at = (loc[0], loc[1], z)
    if kind == "cabbage":
        cabbages(kt, at, s * 0.95)
    elif kind == "daikon":
        daikon(kt, at, s * 0.9)
    elif kind == "carrot":
        carrots(kt, at, s)
    else:
        heap(kt, kind, at, s)


def mochi_tray(kt, loc, w=0.5, s=1.0):
    x, y, z = loc
    k.box("Tray", (w, 0.34, 0.035), (x, y, z + 0.018), M("TrayRed", (0.72, 0.30, 0.24)), bevel=0.012, segments=1)
    tints = (M("MochiWhite", (0.99, 0.96, 0.90)), M("MochiPink", PINK), M("MochiGreen", MATCHA))
    with good("Mochi"):
        for i in range(6):
            mx = x - w / 2 + 0.09 + (i % 3) * (w - 0.18) / 2
            my = y - 0.07 + (i // 3) * 0.14
            k.blob("Mochi", (0.13 * s, 0.12 * s, 0.08 * s), (mx, my, z + 0.075), tints[i % 3], subdiv=1)


def dango_stand(kt, loc, n=5):
    """Skewers of three-colour dango standing in a wooden block."""
    x, y, z = loc
    k.box("DangoBlock", (0.12 + n * 0.08, 0.12, 0.08), (x, y, z + 0.04), kt.dark, bevel=0.015, segments=1)
    tints = (M("MochiPink", PINK), M("MochiWhite", (0.99, 0.96, 0.90)), M("MochiGreen", MATCHA))
    with good("Dango"):
        for i in range(n):
            sx = x - (n - 1) * 0.04 + i * 0.08
            k.cyl("Stick", 0.008, 0.36, (sx, y, z + 0.22), kt.light, verts=4, rot=(0.12, 0, 0))
            for j, t in enumerate(tints):
                k.blob("Ball", (0.075, 0.075, 0.07), (sx, y - 0.012 - j * 0.008, z + 0.2 + j * 0.075), t, subdiv=1)


def wagashi_tray(kt, loc, w=0.5):
    """A lacquer tray of little seasonal sweets in pastel colours."""
    x, y, z = loc
    k.box("Tray", (w, 0.34, 0.035), (x, y, z + 0.018), M("TrayBlack", (0.22, 0.16, 0.16)), bevel=0.012, segments=1)
    tints = (M("SweetPeach", (0.98, 0.72, 0.66)), M("SweetYellow", (0.98, 0.86, 0.48)), M("SweetLilac", (0.80, 0.70, 0.90)), M("MochiGreen", MATCHA))
    with good("Sweet"):
        for i in range(6):
            mx = x - w / 2 + 0.09 + (i % 3) * (w - 0.18) / 2
            my = y - 0.07 + (i // 3) * 0.14
            k.blob("Sweet", (0.11, 0.11, 0.08), (mx, my, z + 0.075), tints[i % 4], rot=(0, 0, 0.4 * i), subdiv=1)
            k.blob("Dot", (0.035, 0.035, 0.02), (mx, my, z + 0.12), tints[(i + 2) % 4], subdiv=1)


def gift_boxes(kt, loc, n=3):
    x, y, z = loc
    red, cream, band = M("Lacquer", LACQUER), M("BoxCream", (0.97, 0.90, 0.74)), M("Ribbon", (0.96, 0.80, 0.40))
    with good("Box"):
        for i in range(n):
            bx = x - (n - 1) * 0.17 + i * 0.34
            k.box("Box", (0.3, 0.24, 0.13), (bx, y, z + 0.065), (red, cream)[i % 2], bevel=0.015, segments=1)
            k.box("Band", (0.31, 0.05, 0.135), (bx, y, z + 0.066), band, bevel=0.005, segments=1)
            if i % 2 == 0:
                k.box("Box", (0.24, 0.2, 0.1), (bx, y, z + 0.18), (cream, red)[i % 2], bevel=0.015, segments=1)


def caddies(kt, loc, n=3):
    x, y, z = loc
    tins = (M("CaddyGreen", (0.36, 0.52, 0.36)), M("Lacquer", LACQUER), M("CaddyGold", (0.86, 0.68, 0.36)))
    label = M("CaddyLabel", (0.98, 0.94, 0.84))
    with good("TeaCaddy"):
        for i in range(n):
            cx = x - (n - 1) * 0.1 + i * 0.2
            k.cyl("Tin", 0.075, 0.22, (cx, y, z + 0.11), tins[i % 3], verts=10)
            k.cyl("Lid", 0.08, 0.04, (cx, y, z + 0.235), kt.dark, verts=10)
            k.box("Label", (0.07, 0.02, 0.1), (cx, y - 0.072, z + 0.11), label, bevel=0.004, segments=1)


def tea_box(kt, loc):
    """An open wooden box heaped with green tea leaves."""
    x, y, z = loc
    k.box("LeafBox", (0.36, 0.28, 0.12), (x, y, z + 0.06), kt.rnd.choice(kt.pale), bevel=0.015, segments=1)
    with good("TeaBox"):
        k.blob("Leaves", (0.32, 0.24, 0.12), (x, y, z + 0.13), M("TeaLeaf", (0.40, 0.58, 0.30)), subdiv=1)
        k.blob("Leaves", (0.2, 0.16, 0.08), (x + 0.04, y - 0.02, z + 0.19), M("TeaLeafLight", (0.54, 0.70, 0.36)), subdiv=1)


def cups(kt, loc, n=4):
    x, y, z = loc
    k.box("Tray", (0.12 + n * 0.11, 0.24, 0.025), (x, y, z + 0.012), M("TrayBlack", (0.22, 0.16, 0.16)), bevel=0.008, segments=1)
    cup = M("Cup", (0.64, 0.72, 0.58))
    with good("Cup"):
        for i in range(n):
            k.lathe("Cup", [(0.0, 0), (0.04, 0.0), (0.052, 0.075), (0.0, 0.075)], (x - (n - 1) * 0.055 + i * 0.11, y, z + 0.025), cup, verts=10)


def tea_jar(kt, loc, s=1.0, colour=(0.58, 0.42, 0.30)):
    x, y, z = loc
    k.lathe("Jar", [(r * s, h * s) for r, h in ((0, 0), (0.1, 0), (0.17, 0.12), (0.17, 0.24), (0.09, 0.34), (0.08, 0.38), (0, 0.38))], (x, y, z), M("JarGlaze", colour), verts=12)
    k.cyl("JarLid", 0.1 * s, 0.05 * s, (x, y, z + 0.4 * s), M("JarCloth", (0.86, 0.80, 0.66)), verts=10)


# --- the structure ---------------------------------------------------------------------------------------------------

def andon(kt, loc, s=1.0):
    """A small square paper lamp on a counter (the lit counter of a yatai)."""
    x, y, z = loc
    k.box("AndonPaper", (0.16 * s, 0.16 * s, 0.24 * s), (x, y, z + 0.14 * s), kt.paper_white, bevel=0.01, segments=1)
    for dz in (0.02, 0.26):
        k.box("AndonFrame", (0.19 * s, 0.19 * s, 0.03 * s), (x, y, z + dz * s), kt.dark, bevel=0.006, segments=1)


def kawara_roof(kt, name, half_w, y_front, y_back, z_front, z_back, y_ridge, z_ridge, mat, style="tile", sag=0.07,
                upturn=0.1, thick=0.13, gable=None, rafters=None):
    """A heavy curved gable roof, its ridge along X (the eave faces the street): two lofted slopes that sag a little
    (sori) and lift at the corners, kawara tile ribs with round ends (style "tile") or courses of wood shingle
    ("shingle"), a stacked ridge with end tiles, dark barge boards on the gable ends. gable: (x_wall, y_front_wall,
    y_back_wall, z_wall) fills the gable triangles in plaster; rafters: (y_wall, z_wall) shows rafters under the front
    eave."""

    def P(x, u, front):
        ye, ze = (y_front, z_front) if front else (y_back, z_back)
        corner = (abs(x) / half_w) ** 4
        return Vector((x, ye + (y_ridge - ye) * u, ze + (z_ridge - ze) * u - sag * math.sin(PI * u) + upturn * corner * (1 - u) ** 2))

    us = (0.0, 0.2, 0.5, 1.0)  # (D120: lighter roofs)
    xs = [-half_w + 2 * half_w * i / 6 for i in range(7)]
    lift = Vector((0, 0, thick / 2))
    for front in (True, False):
        wo.loft(name + ("Front" if front else "Back"), [[P(x, u, front) for x in xs] for u in us], [mat], solid=thick)
        if style == "tile":
            base = mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
            tones = [M(mat.name + f"R{i}", tuple(min(1.0, (c ** (1 / 2.2)) * f) for c in base[:3])) for i, f in enumerate((0.9, 1.0, 1.08))]
            cols = max(5, int(2 * half_w / 0.3))
            for c in range(cols):
                x = -half_w + 0.08 + (2 * half_w - 0.16) * (c + 0.5) / cols
                tm = tones[(c * 7) % 3]
                pts = [P(x, u, front) + lift + Vector((0, 0, 0.03)) for u in us]
                wo.sweep(name + "Tiles", pts, 0.085, 0.075, tm)
                d = (pts[1] - pts[0]).normalized()
                k.cyl(name + "TileEnd", 0.058, 0.05, tuple(pts[0] - d * 0.01), tm, verts=8, rot=(math.atan2(-d.y, d.z), 0, 0))
            eave = [P(x, 0.0, front) + lift + Vector((0, 0, 0.005)) for x in xs]
            wo.sweep(name + "EaveTiles", eave, 0.12, 0.09, tones[0])
        elif style == "shingle":  # wood shingle in overlapping courses, each a step proud of the one above
            courses = 9
            for i in range(courses):
                u = 0.02 + 0.94 * i / courses
                wo.sweep(name + "Shingle", [P(x, u, front) + lift + Vector((0, 0, 0.03 - 0.002 * i)) for x in xs], 0.2, 0.05,
                         SHINGLES[i % len(SHINGLES)])
        else:  # thatch: thick straw bundles in courses, a darker cut edge at the eave
            straws = [M(f"Thatch{i}", c) for i, c in enumerate(((0.80, 0.64, 0.38), (0.88, 0.74, 0.46), (0.72, 0.58, 0.34)))]
            for i in range(7):
                u = 0.02 + 0.92 * i / 7
                wo.sweep(name + "Thatch", [P(x, u, front) + lift + Vector((0, 0, 0.07 - 0.008 * i)) for x in xs], 0.42, 0.15,
                         straws[i % 3], bevel=0.06)
            wo.sweep(name + "ThatchEdge", [P(x, 0.0, front) + Vector((0, 0, 0.02)) for x in xs], 0.16, thick + 0.12, M("StrawCut", wo.STRAW_DARK), bevel=0.03)
        for sx in (-1, 1):  # barge boards along the gable edge
            x = sx * (half_w + 0.03)
            pts = [P(sx * half_w, u, front) - Vector((0, 0, thick * 0.15)) for u in us]
            for p in pts:
                p.x = x
            wo.sweep(name + "Barge", pts, 0.07, 0.2, kt.charred)
    if style == "tile":  # (ferns and grass growing on the old tiles, along the ridge and low on the slope: D116)
        for i in range(kt.rnd.randint(7, 11)):
            front = kt.rnd.random() < 0.6
            x = kt.rnd.uniform(-half_w + 0.3, half_w - 0.3)
            u = kt.rnd.choice((kt.rnd.uniform(0.04, 0.2), kt.rnd.uniform(0.9, 0.97)))
            at = P(x, u, front) + Vector((0, 0, thick / 2 + 0.06))
            sz = kt.rnd.uniform(0.4, 0.65)
            k.crossed_card("RoofFern", kt.rnd.choice(("fern_a", "grass_tuft", "fern_a")), (sz, sz * 0.8), tuple(at), yaw=kt.rnd.uniform(0, 3))
        for sx in ([kt.rnd.choice((-1, 1))] if kt.rnd.random() < 0.8 else []):  # (ivy trailing from an eave corner)
            corner = P(sx * (half_w - 0.12), 0.02, True)
            for j in range(kt.rnd.randint(4, 6)):
                sz = 0.42 - j * 0.04
                k.card("RoofIvy", "hedge_a", (sz, sz), (corner.x + kt.rnd.uniform(-0.05, 0.05), corner.y - 0.04, corner.z - 0.1 - j * 0.24),
                       (math.pi / 2, kt.rnd.uniform(-0.3, 0.3), 0), shadow=False)
    top = z_ridge + thick / 2
    span = 2 * half_w
    if style == "tile":
        ridge = M("Ridge", RIDGE)
        k.box(name + "Ridge", (span + 0.1, 0.24, 0.12), (0, y_ridge, top + 0.04), ridge, bevel=0.03, segments=1)
        k.box(name + "RidgeNoshi", (span + 0.04, 0.18, 0.1), (0, y_ridge, top + 0.14), ridge, bevel=0.025, segments=1)
        k.cyl(name + "RidgeCap", 0.075, span + 0.02, (0, y_ridge, top + 0.22), ridge, verts=8, rot=(0, PI / 2, 0))
        for sx in (-1, 1):  # onigawara, simplified
            k.box(name + "Oni", (0.12, 0.3, 0.32), (sx * (half_w + 0.05), y_ridge, top + 0.16), ridge, bevel=0.05, segments=2)
    elif style == "thatch":
        k.cyl(name + "Ridge", 0.17, span + 0.12, (0, y_ridge, top + 0.1), M("StrawDark", wo.STRAW_DARK), verts=10, rot=(0, PI / 2, 0))
        k.blob(name + "RidgeMoss", (span * 0.7, 0.16, 0.06), (0, y_ridge, top + 0.26), M("Moss", (0.50, 0.62, 0.36)), subdiv=1)
        for i in range(5):
            k.cyl(name + "RidgeTie", 0.19, 0.07, (-span / 2 + span * (i + 0.5) / 5, y_ridge, top + 0.1), kt.charred, verts=10, rot=(0, PI / 2, 0))
    else:
        k.box(name + "Ridge", (span + 0.1, 0.2, 0.1), (0, y_ridge, top + 0.03), kt.charred, bevel=0.03, segments=1)
        k.box(name + "RidgeBoard", (span + 0.14, 0.08, 0.14), (0, y_ridge, top + 0.12), kt.dark, bevel=0.02, segments=1)
    if gable is not None:
        x_wall, yf, yb, zw = gable

        def under(y):
            front = y < y_ridge
            ye, ze = (y_front, z_front) if front else (y_back, z_back)
            u = (y - ye) / (y_ridge - ye)
            return ze + (z_ridge - ze) * u - sag * math.sin(PI * u) - thick / 2
        profile = [(yf, zw), (yb, zw), (yb, under(yb)), (y_ridge, under(y_ridge) - 0.02), (yf, under(yf))]
        for sx in (-1, 1):
            k.prism(name + "GableFill", profile, 0.08, (sx * x_wall, 0, 0), kt.plaster, bevel=0.0)
            k.box(name + "GableBeam", (0.1, yb - yf + 0.1, 0.1), (sx * (x_wall + 0.02), (yf + yb) / 2, zw + 0.05), kt.dark, bevel=0.015, segments=1)
            k.box(name + "GablePost", (0.1, 0.08, under(y_ridge) - zw), (sx * (x_wall + 0.02), y_ridge, (zw + under(y_ridge)) / 2), kt.dark, bevel=0.015, segments=1)
    if rafters is not None:
        y_wall, z_wall = rafters
        n = max(4, int(span / 0.32))
        for i in range(n):
            x = -half_w + 0.12 + (span - 0.24) * i / (n - 1)
            a = Vector((x, y_wall + 0.05, z_wall))
            b = P(x, 0.04, True) - Vector((0, 0, thick / 2 + 0.035))
            wo.beam(name + "Rafter", a, b, 0.06, 0.07, kt.dark)
        k.box(name + "Soffit", (span - 0.1, abs(y_wall - y_front) - 0.1, 0.02), (0, (y_wall + y_front) / 2, (z_wall + z_front) / 2 + 0.02), M("Soffit", SOFFIT, grain=True),
              bevel=0, rot=(-math.atan2(z_wall - z_front, y_wall - y_front), 0, 0))


def frame(kt, w, d, top, floor=0.24, corner=0.15, mid_posts=False):
    """The open frame of a stall or shop on a stone footing and wooden floor: corner posts (thick at the front), a deep
    front beam, beams round the top. Returns (half width, half depth) of the post lines."""
    k.stone_band("Footing", (w, d, floor - 0.05), (0, 0, 0), kt.stones, kt.rnd)
    n = max(4, int(w / 0.26))
    for i in range(n):
        x = -w / 2 + 0.1 + (w - 0.2) * (i + 0.5) / n
        k.box("Floor", ((w - 0.2) / n - 0.014, d - 0.12, 0.05), (x, 0, floor - 0.025), kt.rnd.choice(kt.pale), bevel=0)
    hw, hd = w / 2 - 0.08, d / 2 - 0.08
    for x in (-hw, hw):
        wo.post(kt, x, -hd, floor, top, size=corner)
        wo.post(kt, x, hd, floor, top, size=0.12)
    if mid_posts:
        for x in (-hw / 3, hw / 3):
            wo.post(kt, x, hd, floor, top, size=0.11)
    k.box("FrontBeam", (w + 0.1, 0.18, 0.24), (0, -hd, top - 0.08), kt.dark, bevel=0.03, segments=1)
    k.box("BackBeam", (w + 0.06, 0.14, 0.16), (0, hd, top - 0.06), kt.dark, bevel=0.03, segments=1)
    for sx in (-1, 1):
        k.box("SideBeam", (0.14, d, 0.16), (sx * hw, 0, top - 0.06), kt.dark, bevel=0.03, segments=1)
    return hw, hd


def back_wall(kt, hw, hd, floor, top, lit=True, shelves=2):
    """The back of the shop: boards to the knee, then warm-lit paper panels (glowing at night) in a dark frame, with
    plain shelves in front of them. Returns the shelves' heights."""
    wo.plank_wall(kt, "WallBack", -hw, hw, floor, floor + 0.7, hd + 0.02)
    glow = M("Interior", INTERIOR, glow=True) if lit else kt.plaster
    k.box("Interior", (2 * hw - 0.1, 0.04, top - floor - 0.85), (0, hd + 0.04, (floor + 0.7 + top - 0.15) / 2), glow, bevel=0)
    panels = max(2, int(2 * hw / 0.7))
    for i in range(panels + 1):
        x = -hw + 2 * hw * i / panels
        k.box("WallFrame", (0.06, 0.05, top - floor - 0.8), (x, hd + 0.01, (floor + 0.7 + top - 0.1) / 2), kt.dark, bevel=0, segments=1)
    k.box("WallRail", (2 * hw, 0.06, 0.06), (0, hd + 0.01, floor + 0.72), kt.dark, bevel=0.01, segments=1)
    zs = [floor + 0.95 + i * 0.5 for i in range(shelves)]
    for z in zs:
        k.box("Shelf", (2 * hw - 0.2, 0.32, 0.04), (0, hd - 0.16, z), kt.light, bevel=0.01, segments=1)
        for sx in (-1, 1):
            k.box("ShelfBracket", (0.04, 0.26, 0.12), (sx * (hw - 0.2), hd - 0.14, z - 0.08), kt.dark, bevel=0.008, segments=1)
    return zs


def side_walls(kt, hw, hd, floor, top, open_part=0.45):
    """Side walls on the back part only (the front part stays open): boards low, a wooden lattice above."""
    y0 = -hd + 2 * hd * open_part
    for sx in (-1, 1):
        wo.plank_wall(kt, "WallSide", y0, hd, floor, floor + 0.85, sx * hw, axis="Y")
        n = max(3, int((hd - y0) / 0.12))
        for i in range(n + 1):
            y = y0 + (hd - y0) * i / n
            k.box("SideLattice", (0.04, 0.04, top - floor - 1.0), (sx * hw, y, (floor + 0.85 + top - 0.15) / 2), kt.dark, bevel=0, segments=1)
        k.box("SideLatticeBack", (0.02, hd - y0, top - floor - 1.0), (sx * (hw + 0.03), (y0 + hd) / 2, (floor + 0.85 + top - 0.15) / 2), M("Interior", INTERIOR, glow=True), bevel=0)
        wo.post(kt, sx * hw, y0, floor, top, size=0.11)


def tiers(kt, w, y_front, floor, rows=3, depth=0.34, rise=0.2, tilt=0.18, kinds=VEG, fill=veg, spacing=0.52, z0=0.3):
    """A hinadan: stepped shelves at the front of the shop, rising toward the back and tipped toward the street, with
    goods on every step."""
    with tilted((0, y_front, floor), tilt):
        for r in range(rows):
            y = y_front + depth * (r + 0.5)
            z = floor + z0 + rise * r
            k.box("Step", (w, depth + 0.02, 0.05), (0, y, z), kt.light, bevel=0.012, segments=1)
            k.box("StepFace", (w, 0.04, z - floor), (0, y - depth / 2, floor + (z - floor) / 2), kt.rnd.choice(kt.planks), bevel=0, segments=1)
            n = max(1, int(w / spacing))
            for j in range(n):
                x = -w / 2 + (w / n) * (j + 0.5)
                fill(kt, kinds[(j + r * 2) % len(kinds)], (x, y, z + 0.025))
        for sx in (-1, 1):
            k.box("TierSide", (0.05, depth * rows, z0 + rise * (rows - 1)), (sx * (w / 2 + 0.03), y_front + depth * rows / 2, floor + (z0 + rise * (rows - 1)) / 2), kt.dark, bevel=0.01, segments=1)


def front_rack(kt, x, y, floor, w=0.9, tilt=0.35, kinds=("cabbage", "tomato"), fill=None):
    """A low slanted rack out on the porch or the street, goods tipped toward passers-by."""
    fill = fill or veg
    for dx in (-w / 2 + 0.04, w / 2 - 0.04):
        for dy in (-0.16, 0.16):
            k.box("RackLeg", (0.05, 0.05, 0.42), (x + dx, y + dy, floor + 0.21), kt.dark, bevel=0.01, segments=1)
    with tilted((x, y, floor + 0.44), tilt):
        k.box("Rack", (w, 0.46, 0.05), (x, y, floor + 0.44), kt.light, bevel=0.015, segments=1)
        k.box("RackLip", (w, 0.04, 0.08), (x, y - 0.23, floor + 0.48), kt.dark, bevel=0.01, segments=1)
        n = max(1, int(w / 0.45))
        for j in range(n):
            fill(kt, kinds[j % len(kinds)], (x - w / 2 + w / n * (j + 0.5), y, floor + 0.465))


def eave_lanterns(kt, xs, y, z, white=False, s=1.0):
    for x in xs:
        wo.lantern(kt, "Lantern", (x, y, z), scale=s, paper=kt.paper_white if white else kt.paper, cord=0.14)


def short_noren(kt, x, y, z, width, texture):
    """A short noren under the front beam: it names the shop without hiding the goods."""
    wo.noren(kt, (x, y, z), width, 0.32, texture)


def kanban(kt, x, y, z, texture, size=0.5, cap=False):
    """A shop-name board (a picture, never text); cap: a little roof over it (a standing board by the road)."""
    k.box("KanbanBoard", (size + 0.1, 0.06, size + 0.1), (x, y + 0.04, z), kt.charred, bevel=0.02, segments=1)
    k.card("Kanban", texture, (size, size), (x, y - 0.002, z), (PI / 2, 0, 0), glow=True)
    if cap:
        k.prism("KanbanCap", [(-0.12, 0.0), (0.12, 0.0), (0.0, 0.08)], size + 0.24, (x, y + 0.04, z + size / 2 + 0.05), kt.charred, bevel=0.01)


def corner_sign(kt, hw, hd, texture, z=1.55, side=-1, size=0.38):
    """A shop-name board hung out from a front corner post on a bracket, facing the street."""
    x = side * (hw + 0.34)
    k.box("SignBracket", (0.46, 0.06, 0.06), (side * (hw + 0.2), -hd, z + size / 2 + 0.14), kt.dark, bevel=0.01, segments=1)
    for dx in (-0.12, 0.12):
        k.cyl("SignCord", 0.008, 0.1, (x + dx, -hd, z + size / 2 + 0.08), kt.dark, verts=4)
    k.box("KanbanBoard", (size + 0.08, 0.06, size + 0.08), (x, -hd, z), kt.charred, bevel=0.02, segments=1)
    for f in (-1, 1):
        k.card("Kanban", texture, (size, size), (x, -hd + f * 0.032, z), (PI / 2, 0, 0 if f < 0 else PI), glow=True)


def potted(kt, x, y, z=0.0, s=1.0, flowers=False):
    k.lathe("Pot", [(0.0, 0), (0.12 * s, 0.0), (0.15 * s, 0.2 * s), (0.17 * s, 0.24 * s), (0.0, 0.24 * s)], (x, y, z), M("Pot", (0.80, 0.46, 0.32)), verts=10)
    k.blob("Shrub", (0.34 * s, 0.34 * s, 0.3 * s), (x, y, z + 0.36 * s), M("Shrub", (0.50, 0.70, 0.34)), subdiv=2)
    if flowers:
        for i in range(4):
            a = i * 1.7
            k.blob("Bloom", (0.07 * s, 0.07 * s, 0.05 * s), (x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s, z + 0.48 * s),
                   M("Bloom", (0.86, 0.32, 0.46)), subdiv=1)


def step_stone(kt, x, y, w=0.7):
    k.box("StepStone", (w, 0.34, 0.12), (x, y, 0.06), k.mat("StoneDark", wo.STONE_DARK), bevel=0.04, segments=2)


def kit(seed):
    """The shared materials of one build (after k.reset())."""
    kt = wo.Kit(seed)
    SHINGLES[:] = [M(f"Shingle{i}", c, grain=True) for i, c in enumerate(SHINGLE_TONES)]
    return kt


# --- shells shared by the three kinds -----------------------------------------------------------------------------------

def yatai(kt, roof_style="shingle", roof_mat=None, w=1.7, d=1.05, top=1.95):
    """A yatai on two big wheels: a counter box with its own little curved roof on four posts. Returns the counter
    top and its front edge."""
    counter = 0.92
    k.box("Body", (w, d, counter - 0.36), (0, 0, (counter + 0.36) / 2), kt.wood, bevel=0.02, segments=1)
    k.slats("Slat", -w / 2 + 0.05, w / 2 - 0.05, 0.38, counter - 0.04, -d / 2, kt.planks, kt.rnd)
    for sx in (-1, 1):
        wo.wheel(kt, "Wheel", (sx * (w / 2 - 0.25), -d / 2 - 0.06, 0.36), 0.36)
        wo.wheel(kt, "Wheel", (sx * (w / 2 - 0.25), d / 2 + 0.06, 0.36), 0.36)
    k.box("Axle", (0.07, d + 0.2, 0.07), (-(w / 2 - 0.25), 0, 0.36), kt.dark, bevel=0.01, segments=1)
    k.box("Axle", (0.07, d + 0.2, 0.07), (w / 2 - 0.25, 0, 0.36), kt.dark, bevel=0.01, segments=1)
    k.box("Counter", (w + 0.16, d + 0.24, 0.07), (0, -0.04, counter), kt.light, bevel=0.025, segments=1)
    hw, hd = w / 2 - 0.02, d / 2 - 0.02
    for x in (-hw, hw):
        for y in (-hd + 0.05, hd):
            wo.post(kt, x, y, counter, top, size=0.08)
    k.box("TopBeam", (w + 0.1, 0.1, 0.1), (0, -hd + 0.05, top - 0.04), kt.dark, bevel=0.02, segments=1)
    k.box("TopBeam", (w + 0.1, 0.1, 0.1), (0, hd, top - 0.04), kt.dark, bevel=0.02, segments=1)
    kawara_roof(kt, "Roof", w / 2 + 0.38, -d / 2 - 0.55, d / 2 + 0.3, top - 0.12, top - 0.02, 0.05, top + 0.5,
                roof_mat or kt.straw[1], style=roof_style, sag=0.05 if roof_style != "thatch" else 0.0, upturn=0.06 if roof_style != "thatch" else 0.0,
                thick=0.1 if roof_style != "thatch" else 0.16)
    return counter + 0.035, -d / 2


def open_stall(kt, roof_style, roof_mat, w=3.0, d=2.0, top=2.25):
    """A lv2 open stall: a frame with a deep curved roof whose front eave reaches out over a porch; a long counter at
    the very front edge. Returns (hw, hd, floor, counter)."""
    floor = 0.22
    hw, hd = frame(kt, w, d, top, floor=floor)
    side_walls(kt, hw, hd, floor, top, open_part=0.55)
    back_wall(kt, hw, hd, floor, top, shelves=1)
    kawara_roof(kt, "Roof", w / 2 + 0.34, -d / 2 - 0.6, d / 2 + 0.36, top + 0.02, top + 0.12, 0.15, top + 0.9, roof_mat,
                style=roof_style, sag=0.07, upturn=0.1, thick=0.12, gable=(hw, -hd, hd, top), rafters=(-hd, top))
    counter = 0.95
    k.box("CounterBody", (w - 0.3, 0.42, counter - floor - 0.04), (0, -hd + 0.24, (counter + floor) / 2), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.16, w / 2 - 0.16, floor + 0.02, counter - 0.04, -hd + 0.02, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.12, 0.56, 0.07), (0, -hd + 0.2, counter), kt.light, bevel=0.025, segments=1)
    k.box("CounterLip", (w - 0.1, 0.06, 0.05), (0, -hd - 0.07, counter + 0.05), kt.dark, bevel=0.015, segments=1)
    return hw, hd, floor, counter + 0.035


def open_shop(kt, roof_style, roof_mat, w=3.6, d=2.8, top=2.4, porch=0.55, lit=True):
    """A lv3 shop: a wide open ground floor (posts only at the corners), lit paper panels and shelves at the back,
    lattice side walls, a porch in front; the curved roof's eave deep over the porch. Returns (hw, hd, floor, shelves)."""
    floor = 0.26
    hw, hd = frame(kt, w, d, top, floor=floor, corner=0.16, mid_posts=True)
    side_walls(kt, hw, hd, floor, top)
    shelves = back_wall(kt, hw, hd, floor, top, lit=lit)
    # the porch (a lower deck all along the front) and a stone step
    k.box("PorchFooting", (w - 0.1, porch, 0.1), (0, -d / 2 - porch / 2 + 0.02, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    n = max(4, int(w / 0.3))
    for i in range(n):
        x = -w / 2 + 0.1 + (w - 0.2) * (i + 0.5) / n
        k.box("Porch", ((w - 0.2) / n - 0.014, porch - 0.04, 0.05), (x, -d / 2 - porch / 2 + 0.02, 0.13), kt.rnd.choice(kt.pale), bevel=0)
    kawara_roof(kt, "Roof", w / 2 + 0.2, -d / 2 - porch - 0.12, d / 2 + 0.38, top - 0.02, top + 0.2, 0.1, top + 1.0, roof_mat,
                style=roof_style, sag=0.09, upturn=0.12, thick=0.14, gable=(hw, -hd, hd, top), rafters=(-hd, top))
    return hw, hd, floor, shelves


def two_storey_shop(kt, main_mat, hisashi_mat, w=3.8, d=3.0, ground=2.35, upper=1.55, porch=0.5, front="shoji"):
    """A lv4 two-storey shop: the open ground floor of open_shop under a curved pent roof (hisashi) that reaches over
    the porch; above it a plaster upper floor with glowing shoji and a balcony; a heavy curved main roof. Returns
    (hw, hd, floor, shelves, z_upper)."""
    floor = 0.26
    hw, hd = frame(kt, w, d, ground, floor=floor, corner=0.17, mid_posts=True)
    side_walls(kt, hw, hd, floor, ground)
    shelves = back_wall(kt, hw, hd, floor, ground)
    k.box("PorchFooting", (w - 0.1, porch, 0.1), (0, -d / 2 - porch / 2 + 0.02, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    n = max(4, int(w / 0.3))
    for i in range(n):
        x = -w / 2 + 0.1 + (w - 0.2) * (i + 0.5) / n
        k.box("Porch", ((w - 0.2) / n - 0.014, porch - 0.04, 0.05), (x, -d / 2 - porch / 2 + 0.02, 0.13), kt.rnd.choice(kt.pale), bevel=0)
    # the hisashi: a curved pent roof from the upper wall out over the porch
    z0 = ground + 0.02
    k.box("Ceiling", (w - 0.06, d - 0.06, 0.12), (0, 0, z0 + 0.06), kt.dark, bevel=0.02, segments=1)
    y_wall = -hd + 0.28
    hz = z0 + 0.62
    hx = min(w / 2 + 0.15, 1.98)
    hisashi_pts = lambda x, u: Vector((x, (-d / 2 - porch + 0.02) + (y_wall - (-d / 2 - porch + 0.02)) * u,
                                       (ground + 0.02) + (hz - (ground + 0.02)) * u - 0.05 * math.sin(PI * u) + 0.06 * (abs(x) / hx) ** 4 * (1 - u) ** 2))
    xs = [-hx + 2 * hx * i / 10 for i in range(11)]
    us = (0.0, 0.25, 0.5, 0.75, 1.0)
    wo.loft("Hisashi", [[hisashi_pts(x, u) for x in xs] for u in us], [hisashi_mat], solid=0.1)
    base = hisashi_mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    tones = [M(hisashi_mat.name + f"R{i}", tuple(min(1.0, (c ** (1 / 2.2)) * f) for c in base[:3])) for i, f in enumerate((0.9, 1.0, 1.08))]
    cols = int(2 * hx / 0.3)
    for c in range(cols):
        x = -hx + 0.08 + (2 * hx - 0.16) * (c + 0.5) / cols
        pts = [hisashi_pts(x, u) + Vector((0, 0, 0.08)) for u in us]
        wo.sweep("HisashiTiles", pts, 0.085, 0.075, tones[(c * 7) % 3])
        dd = (pts[1] - pts[0]).normalized()
        k.cyl("HisashiTileEnd", 0.058, 0.05, tuple(pts[0]), tones[(c * 7) % 3], verts=8, rot=(math.atan2(-dd.y, dd.z), 0, 0))
    for i in range(8):
        x = -hw + 0.1 + (2 * hw - 0.2) * i / 7
        wo.beam("HisashiRafter", Vector((x, -hd, ground - 0.05)), hisashi_pts(x, 0.05) - Vector((0, 0, 0.09)), 0.06, 0.07, kt.dark)
    # the upper floor: plaster, dark posts and beams, a glowing shoji front set back behind a balcony
    uw, ud = w - 0.3, d - 0.5
    zu1 = z0 + 0.12 + upper
    k.box("UpperBody", (uw, ud, upper), (0, 0.2, z0 + 0.12 + upper / 2), kt.plaster, bevel=0.02, segments=1)
    yf = 0.2 - ud / 2
    for x in (-uw / 2, uw / 2):
        for y in (yf, 0.2 + ud / 2):
            k.box("UpperPost", (0.13, 0.13, upper + 0.04), (x, y, z0 + 0.12 + upper / 2), kt.dark, bevel=0.02, segments=1)
    k.box("UpperBeam", (uw + 0.1, 0.13, 0.13), (0, yf, zu1 - 0.05), kt.dark, bevel=0.02, segments=1)
    if front == "shoji":
        wo.shoji(kt, "UpperShoji", -uw / 2 + 0.1, uw / 2 - 0.1, z0 + 0.3, zu1 - 0.15, yf - 0.04, panels=4, open_k=0.45)
    else:
        wo.lattice(kt, "UpperLattice", -uw / 2 + 0.1, uw / 2 - 0.1, z0 + 0.3, zu1 - 0.15, yf - 0.05)
        k.box("UpperGlow", (uw - 0.24, 0.02, upper - 0.5), (0, yf - 0.005, (z0 + 0.3 + zu1 - 0.15) / 2), M("Interior", INTERIOR, glow=True), bevel=0)
    # the balcony on the hisashi's top, its railing in dark wood
    by = yf - 0.12
    k.box("BalconyFloor", (uw - 0.2, 0.36, 0.05), (0, by, z0 + 0.6), kt.light, bevel=0.015, segments=1)
    wo.railing(kt, (-uw / 2 + 0.15, by - 0.16, z0 + 0.62), (uw / 2 - 0.15, by - 0.16, z0 + 0.62), 7, h=0.5, mid=True)
    kawara_roof(kt, "Roof", min(uw / 2 + 0.3, 1.98), yf - 0.62, 0.2 + ud / 2 + 0.36, zu1 - 0.12, zu1 + 0.06, 0.25, zu1 + 1.0, main_mat,
                style="tile", sag=0.09, upturn=0.14, thick=0.14, gable=(uw / 2, yf, 0.2 + ud / 2, zu1), rafters=(yf, zu1))
    return hw, hd, floor, shelves, z0, by


# --- the vegetable seller (yaoya) ---------------------------------------------------------------------------------------

def store_vegetable_lv1():
    """A vegetable yatai: a two-wheeled cart under a little shingle roof, a slanted tray of cabbages, daikon and
    carrots tipped toward the street, a lit andon on the counter, baskets on the ground beside it."""
    k.reset()
    kt = kit(111)
    top, yf = yatai(kt, "shingle", SHINGLES[1])
    with tilted((0, yf, top), 0.32):
        k.box("Tray", (1.6, 0.62, 0.05), (0, yf + 0.34, top + 0.02), kt.light, bevel=0.012, segments=1)
        k.box("TrayLip", (1.6, 0.05, 0.1), (0, yf + 0.04, top + 0.06), kt.dark, bevel=0.01, segments=1)
        for x, kind in ((-0.52, "cabbage"), (0.0, "daikon"), (0.52, "carrot")):
            veg(kt, kind, (x, yf + 0.36, top + 0.045), s=0.95)
    andon(kt, (0.68, 0.32, top))
    wo.lantern(kt, "Lantern", (-0.75, yf - 0.32, 1.5), paper=kt.paper, cord=0.2)
    veg(kt, "tomato", (-1.18, -0.3, 0.0), s=1.0)
    veg(kt, "eggplant", (-1.14, 0.28, 0.0), s=1.0)
    wo.crate(kt, "sweet_potato", (1.15, -0.15, 0.0), kt.rnd, size=(0.42, 0.32, 0.2))
    kanban(kt, 1.0, yf - 0.35, 1.45, "sign_vegetable", size=0.34)
    k.box("KanbanPost", (0.06, 0.06, 1.25), (1.0, yf - 0.31, 0.62), kt.dark, bevel=0.01, segments=1)
    return "store_vegetable_lv1"


def store_vegetable_lv2():
    """A vegetable stall: a deep shingle roof reaching over the counter, stepped shelves of goods tipped toward the
    street right at the front, a porch rack of cabbages and tomatoes, lanterns at the eave corners."""
    k.reset()
    kt = kit(112)
    hw, hd, floor, counter = open_stall(kt, "shingle", SHINGLES[1])
    with tilted((0, -hd, counter), 0.22):
        for j, kind in enumerate(("cabbage", "daikon", "carrot", "tomato", "eggplant")):
            veg(kt, kind, (-1.1 + j * 0.55, -hd + 0.22, counter), s=0.9)
    tiers(kt, 2.4, -hd + 0.55, floor, rows=2, depth=0.4, rise=0.28, z0=0.95, tilt=0.12, kinds=("sweet_potato", "cabbage", "daikon", "carrot", "eggplant"))
    front_rack(kt, -0.75, -hd - 0.72, 0.0, w=1.1, kinds=("cabbage", "tomato"), tilt=0.42)
    front_rack(kt, 0.8, -hd - 0.72, 0.0, w=1.1, kinds=("daikon", "eggplant"), tilt=0.42)
    short_noren(kt, 0, -hd - 0.1, 2.08, 2.5, "noren_green")
    eave_lanterns(kt, (-1.55, 1.55), -hd - 0.62, 1.7)
    corner_sign(kt, hw, hd, "sign_vegetable", side=-1)
    wo.crate(kt, "cabbage", (1.75, 0.3, 0.0), kt.rnd, size=(0.4, 0.32, 0.22))
    return "store_vegetable_lv2"


def store_vegetable_lv3():
    """A vegetable shop: a wide open ground floor under a deep teal-tiled roof; a three-step hinadan of zaru heaped
    with vegetables at the front edge tipped to the street, more on the porch and out in front, lit paper panels and
    shelves at the back, lanterns along the eave."""
    k.reset()
    kt = kit(113)
    w, d = 3.6, 2.8
    hw, hd, floor, shelves = open_shop(kt, "tile", M("Tile", TEAL))
    tiers(kt, 3.0, -hd - 0.12, floor, rows=3, depth=0.38, rise=0.22, z0=0.28, tilt=0.22)
    for z in shelves:
        for i in range(4):
            wo.basket(kt, VEG[(i + int(z * 3)) % 6], (-1.05 + i * 0.7, hd - 0.16, z + 0.02), kt.rnd, r=0.13, h=0.1)
    front_rack(kt, -1.0, -d / 2 - 0.28, 0.16, w=1.1, kinds=("cabbage", "carrot"))
    front_rack(kt, 1.0, -d / 2 - 0.28, 0.16, w=1.1, kinds=("tomato", "daikon"))
    short_noren(kt, 0, -hd - 0.1, 2.24, 1.6, "noren_green")
    eave_lanterns(kt, (-1.6, 0.0, 1.6), -d / 2 - 0.62, 1.82)
    corner_sign(kt, hw, hd, "sign_vegetable", side=-1, z=1.7, size=0.42)
    wo.crate(kt, "cabbage", (-1.62, -d / 2 - 0.6, 0.0), kt.rnd, size=(0.36, 0.3, 0.22))
    potted(kt, 1.7, -d / 2 - 0.62, s=0.7)
    step_stone(kt, 0.0, -d / 2 - 0.7)
    return "store_vegetable_lv3"


def store_vegetable_lv4():
    """A two-storey vegetable shop (machiya): the open ground floor heaped with vegetables under a curved hisashi, a
    lattice upper floor glowing warm at night, a balcony with potted plants, a slate main roof, lanterns along the
    hisashi, stands of goods on the porch."""
    k.reset()
    kt = kit(114)
    w, d = 3.8, 3.0
    hw, hd, floor, shelves, z0, by = two_storey_shop(kt, M("TileSlate", SLATE), M("Tile", TEAL), front="lattice")
    tiers(kt, 3.2, -hd - 0.12, floor, rows=3, depth=0.4, rise=0.22, z0=0.28, tilt=0.22)
    for z in shelves:
        for i in range(4):
            wo.basket(kt, VEG[(i + int(z * 3)) % 6], (-1.1 + i * 0.73, hd - 0.16, z + 0.02), kt.rnd, r=0.13, h=0.1)
    front_rack(kt, -1.05, -d / 2 - 0.26, 0.16, w=1.1, kinds=("cabbage", "carrot"))
    front_rack(kt, 1.05, -d / 2 - 0.26, 0.16, w=1.1, kinds=("tomato", "daikon"))
    short_noren(kt, 0, -hd - 0.1, 2.2, 1.8, "noren_green")
    eave_lanterns(kt, (-1.7, -0.6, 0.6, 1.7), -d / 2 - 0.4, 1.8)
    kanban(kt, 0.0, by - 0.24, z0 + 0.95, "sign_vegetable", size=0.46)
    for x in (-1.2, 1.2):
        potted(kt, x, by, z0 + 0.62, s=0.55, flowers=x > 0)
    wo.crate(kt, "sweet_potato", (-1.66, -d / 2 - 0.58, 0.0), kt.rnd, size=(0.34, 0.3, 0.22))
    potted(kt, 1.72, -d / 2 - 0.6, s=0.7, flowers=True)
    step_stone(kt, 0.0, -d / 2 - 0.66)
    return "store_vegetable_lv4"


# --- the sweets seller (kanmidokoro) ----------------------------------------------------------------------------------

def sweets_fill(kt, kind, loc):
    {"mochi": lambda: mochi_tray(kt, loc, w=0.46), "wagashi": lambda: wagashi_tray(kt, loc, w=0.46),
     "dango": lambda: dango_stand(kt, loc, n=4), "box": lambda: gift_boxes(kt, loc, n=1)}[kind]()


SWEETS = ("mochi", "dango", "wagashi", "mochi", "box")


def store_sweets_lv1():
    """A sweets yatai: a cart under a little slate-tiled roof, trays of mochi and wagashi tipped to the street, dango
    standing in a block, a lit andon, a red parasol and a red-felt stool beside it."""
    k.reset()
    kt = kit(121)
    top, yf = yatai(kt, "tile", M("TileSlate", SLATE))
    with tilted((0, yf, top), 0.3):
        mochi_tray(kt, (-0.45, yf + 0.3, top), w=0.56)
        wagashi_tray(kt, (0.2, yf + 0.3, top), w=0.5)
    dango_stand(kt, (0.62, 0.05, top), n=4)
    andon(kt, (-0.7, 0.3, top))
    wo.lantern(kt, "Lantern", (0.78, yf - 0.32, 1.5), cord=0.2)
    wo.parasol(kt, (-1.35, 0.35, 0.0), tilt=(-0.08, 0.12, 0))
    wo.felt_bench(kt, (-1.25, -0.55, 0.0), length=0.8)
    kanban(kt, 1.18, yf - 0.3, 1.4, "sign_dango", size=0.32)
    k.box("KanbanPost", (0.06, 0.06, 1.2), (1.18, yf - 0.26, 0.6), kt.dark, bevel=0.01, segments=1)
    return "store_sweets_lv1"


def store_sweets_lv2():
    """A sweets stall: a deep shingle roof, the counter at the front with trays of mochi, wagashi and dango tipped to
    the street, boxes of sweets on a step behind, a red bench and parasol on the porch, a short pink noren."""
    k.reset()
    kt = kit(122)
    hw, hd, floor, counter = open_stall(kt, "shingle", SHINGLES[1])
    with tilted((0, -hd, counter), 0.22):
        for j, kind in enumerate(("mochi", "wagashi", "dango", "mochi", "wagashi")):
            sweets_fill(kt, kind, (-1.1 + j * 0.55, -hd + 0.22, counter))
    tiers(kt, 2.4, -hd + 0.55, floor, rows=2, depth=0.4, rise=0.28, z0=0.95, tilt=0.12, kinds=("box", "mochi", "wagashi", "box"), fill=sweets_fill, spacing=0.6)
    wo.felt_bench(kt, (-1.05, -hd - 0.68, 0.0), length=0.9)
    front_rack(kt, 0.45, -hd - 0.72, 0.0, w=1.2, kinds=("mochi", "dango"), fill=sweets_fill, tilt=0.42)
    wo.parasol(kt, (1.35, -hd - 0.3, 0.0), tilt=(0.1, -0.1, 0))
    short_noren(kt, 0, -hd - 0.1, 2.08, 2.5, "noren_pink")
    eave_lanterns(kt, (-1.55, 1.55), -hd - 0.62, 1.7)
    corner_sign(kt, hw, hd, "sign_dango", side=1)
    return "store_sweets_lv2"


def store_sweets_lv3():
    """A sweets shop: an open front under a slate-tiled roof, a long counter of sweets trays tipped toward the street,
    lacquer boxes on the lit back shelves, red-felt benches on the porch, a parasol, lanterns along the eave."""
    k.reset()
    kt = kit(123)
    w, d = 3.6, 2.8
    hw, hd, floor, shelves = open_shop(kt, "tile", M("TileSlate", SLATE))
    counter = floor + 0.7
    k.box("CounterBody", (w - 0.5, 0.5, counter - floor), (0, -hd + 0.3, (counter + floor) / 2), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.26, w / 2 - 0.26, floor + 0.02, counter - 0.03, -hd + 0.05, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, 0.62, 0.07), (0, -hd + 0.28, counter), kt.light, bevel=0.025, segments=1)
    with tilted((0, -hd, counter + 0.035), 0.2):
        for j, kind in enumerate(("mochi", "wagashi", "dango", "mochi", "wagashi", "dango")):
            sweets_fill(kt, kind, (-1.32 + j * 0.53, -hd + 0.27, counter + 0.035))
    for z in shelves:
        gift_boxes(kt, (-0.7, hd - 0.16, z + 0.02), n=2)
        gift_boxes(kt, (0.7, hd - 0.16, z + 0.02), n=2)
    wo.felt_bench(kt, (-1.25, -d / 2 - 0.3, 0.16), length=0.9, legs=False)
    front_rack(kt, 0.35, -d / 2 - 0.28, 0.16, w=1.3, kinds=("mochi", "dango", "wagashi"), fill=sweets_fill)
    wo.parasol(kt, (1.55, -d / 2 - 0.62, 0.0), tilt=(0.1, -0.08, 0))
    short_noren(kt, 0, -hd - 0.1, 2.24, 1.6, "noren_pink")
    eave_lanterns(kt, (-1.6, 0.0, 1.6), -d / 2 - 0.62, 1.82)
    corner_sign(kt, hw, hd, "sign_dango", side=-1, z=1.7, size=0.42)
    potted(kt, -1.7, -d / 2 - 0.62, s=0.7, flowers=True)
    step_stone(kt, 0.0, -d / 2 - 0.7)
    return "store_sweets_lv3"


def store_sweets_lv4():
    """A two-storey sweets house: the open counter of sweets under a slate hisashi, a glowing shoji upper floor with
    a balcony hung with red lanterns, a teal main roof, red benches and a parasol on the porch."""
    k.reset()
    kt = kit(124)
    w, d = 3.8, 3.0
    hw, hd, floor, shelves, z0, by = two_storey_shop(kt, M("Tile", TEAL), M("TileSlate", SLATE), front="shoji")
    counter = floor + 0.7
    k.box("CounterBody", (w - 0.5, 0.5, counter - floor), (0, -hd + 0.3, (counter + floor) / 2), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.26, w / 2 - 0.26, floor + 0.02, counter - 0.03, -hd + 0.05, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, 0.62, 0.07), (0, -hd + 0.28, counter), kt.light, bevel=0.025, segments=1)
    with tilted((0, -hd, counter + 0.035), 0.2):
        for j, kind in enumerate(("mochi", "wagashi", "dango", "mochi", "wagashi", "dango")):
            sweets_fill(kt, kind, (-1.4 + j * 0.56, -hd + 0.27, counter + 0.035))
    for z in shelves:
        gift_boxes(kt, (-0.75, hd - 0.16, z + 0.02), n=2)
        gift_boxes(kt, (0.75, hd - 0.16, z + 0.02), n=2)
    wo.felt_bench(kt, (-1.3, -d / 2 - 0.27, 0.16), length=0.9, legs=False)
    front_rack(kt, 0.35, -d / 2 - 0.26, 0.16, w=1.3, kinds=("wagashi", "dango", "mochi"), fill=sweets_fill)
    wo.parasol(kt, (1.6, -d / 2 - 0.6, 0.0), tilt=(0.1, -0.08, 0))
    short_noren(kt, 0, -hd - 0.1, 2.2, 1.8, "noren_pink")
    eave_lanterns(kt, (-1.7, -0.6, 0.6, 1.7), -d / 2 - 0.4, 1.8)
    for x in (-1.3, -0.45, 0.45, 1.3):  # red lanterns along the balcony
        wo.lantern(kt, "BalconyLantern", (x, by - 0.3, z0 + 1.2), scale=0.7, cord=0.25)
    corner_sign(kt, hw, hd, "sign_dango", side=-1, z=1.7, size=0.42)
    potted(kt, -1.72, -d / 2 - 0.6, s=0.7, flowers=True)
    step_stone(kt, 0.0, -d / 2 - 0.66)
    return "store_sweets_lv4"


# --- the tea seller (chaya) ----------------------------------------------------------------------------------------------

def tea_fill(kt, kind, loc):
    {"caddy": lambda: caddies(kt, loc, n=2), "leaf": lambda: tea_box(kt, loc), "cups": lambda: cups(kt, loc, n=3)}[kind]()


def store_tea_lv1():
    """A tea yatai: a cart under a thick little thatch, a kettle steaming on a brazier, cups and tea caddies on a tray
    tipped to the street, a box of leaf, a white lantern, a red-felt bench."""
    k.reset()
    kt = kit(131)
    top, yf = yatai(kt, "thatch")
    with tilted((0, yf, top), 0.28):
        k.box("Tray", (1.1, 0.5, 0.04), (-0.25, yf + 0.3, top + 0.02), kt.light, bevel=0.012, segments=1)
        cups(kt, (-0.5, yf + 0.3, top + 0.04), n=3)
        caddies(kt, (0.05, yf + 0.3, top + 0.04), n=2)
    wo.brazier(kt, (0.55, 0.1, top))
    tea_box(kt, (-0.55, 0.3, top))
    wo.lantern(kt, "Lantern", (0.8, yf - 0.32, 1.5), paper=kt.paper_white, cord=0.2)
    wo.felt_bench(kt, (-1.35, -0.4, 0.0), length=0.9)
    tea_jar(kt, (1.2, 0.2, 0.0))
    kanban(kt, -1.2, yf - 0.3, 1.4, "sign_tea", size=0.32)
    k.box("KanbanPost", (0.06, 0.06, 1.2), (-1.2, yf - 0.26, 0.6), kt.dark, bevel=0.01, segments=1)
    return "store_tea_lv1"


def store_tea_lv2():
    """A tea stall: a deep thatched roof, the counter at the front with caddies, cups and boxes of leaf tipped to the
    street, big tea jars on a step behind, a kettle on the brazier, a red bench and parasol on the porch."""
    k.reset()
    kt = kit(132)
    floor = 0.22
    w, d, top = 3.0, 2.0, 2.2
    hw, hd = frame(kt, w, d, top, floor=floor)
    side_walls(kt, hw, hd, floor, top, open_part=0.55)
    back_wall(kt, hw, hd, floor, top, shelves=0)
    kawara_roof(kt, "Roof", w / 2 + 0.34, -d / 2 - 0.6, d / 2 + 0.36, top + 0.02, top + 0.12, 0.15, top + 0.95, kt.straw[1],
                style="thatch", sag=0.0, upturn=0.0, thick=0.18, gable=(hw, -hd, hd, top), rafters=(-hd, top))
    counter = 0.95
    k.box("CounterBody", (w - 0.3, 0.42, counter - floor - 0.04), (0, -hd + 0.24, (counter + floor) / 2), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.16, w / 2 - 0.16, floor + 0.02, counter - 0.04, -hd + 0.02, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.12, 0.56, 0.07), (0, -hd + 0.2, counter), kt.light, bevel=0.025, segments=1)
    with tilted((0, -hd, counter + 0.035), 0.22):
        for j, kind in enumerate(("caddy", "leaf", "cups", "leaf", "caddy")):
            tea_fill(kt, kind, (-1.1 + j * 0.55, -hd + 0.22, counter + 0.035))
    k.box("BackStep", (2.4, 0.4, 0.05), (0, hd - 0.3, 0.95), kt.light, bevel=0.012, segments=1)
    for i, x in enumerate((-0.9, -0.3, 0.3, 0.9)):
        tea_jar(kt, (x, hd - 0.3, 0.975), s=0.9, colour=((0.58, 0.42, 0.30), (0.36, 0.44, 0.40))[i % 2])
    wo.brazier(kt, (1.25, -0.1, floor))
    wo.felt_bench(kt, (-0.7, -hd - 0.68, 0.0), length=1.1)
    wo.parasol(kt, (1.2, -hd - 0.5, 0.0), tilt=(0.1, -0.1, 0))
    short_noren(kt, 0, -hd - 0.1, 2.05, 2.5, "noren_green")
    eave_lanterns(kt, (-1.5, 1.5), -hd - 0.55, 1.65, white=True)
    corner_sign(kt, hw, hd, "sign_tea", side=-1)
    return "store_tea_lv2"


def store_tea_lv3():
    """A tea shop: an open front under a deep teal-tiled roof; at the front a hinadan of tea caddies, boxes of leaf
    and cups tipped to the street, tea jars and caddies on the lit back shelves, an engawa porch with a red-felt
    bench, a stone lantern and white lanterns along the eave."""
    k.reset()
    kt = kit(133)
    w, d = 3.6, 2.8
    hw, hd, floor, shelves = open_shop(kt, "tile", M("Tile", TEAL))
    tiers(kt, 3.0, -hd - 0.12, floor, rows=3, depth=0.38, rise=0.22, z0=0.28, tilt=0.22, kinds=("caddy", "leaf", "cups", "leaf"), fill=tea_fill, spacing=0.6)
    for z in shelves:
        for i, x in enumerate((-1.1, -0.4, 0.4, 1.1)):
            if i % 2:
                tea_jar(kt, (x, hd - 0.16, z + 0.02), s=0.75, colour=((0.58, 0.42, 0.30), (0.36, 0.44, 0.40))[i // 2])
            else:
                caddies(kt, (x, hd - 0.16, z + 0.02), n=2)
    wo.felt_bench(kt, (-0.95, -d / 2 - 0.3, 0.16), length=1.1, legs=False)
    front_rack(kt, 1.0, -d / 2 - 0.28, 0.16, w=1.0, kinds=("leaf", "caddy"), fill=tea_fill)
    short_noren(kt, 0, -hd - 0.1, 2.24, 1.6, "noren_green")
    eave_lanterns(kt, (-1.6, 0.0, 1.6), -d / 2 - 0.62, 1.82, white=True)
    corner_sign(kt, hw, hd, "sign_tea", side=-1, z=1.7, size=0.42)
    wo.stone_lantern(kt, (1.7, -d / 2 - 0.62, 0.0), s=0.55)
    potted(kt, -1.72, -d / 2 - 0.62, s=0.7)
    step_stone(kt, 0.0, -d / 2 - 0.7)
    return "store_tea_lv3"


def store_tea_lv4():
    """A two-storey tea house: the open front of tea under a teal hisashi hung with white lanterns, a glowing shoji
    upper floor and balcony, a slate main roof, red benches and a parasol, a stone lantern."""
    k.reset()
    kt = kit(134)
    w, d = 3.8, 3.0
    hw, hd, floor, shelves, z0, by = two_storey_shop(kt, M("TileSlate", SLATE), M("Tile", TEAL), front="shoji")
    tiers(kt, 3.2, -hd - 0.12, floor, rows=3, depth=0.4, rise=0.22, z0=0.28, tilt=0.22, kinds=("caddy", "leaf", "cups", "leaf"), fill=tea_fill, spacing=0.6)
    for z in shelves:
        for i, x in enumerate((-1.15, -0.4, 0.4, 1.15)):
            if i % 2:
                tea_jar(kt, (x, hd - 0.16, z + 0.02), s=0.75, colour=((0.58, 0.42, 0.30), (0.36, 0.44, 0.40))[i // 2])
            else:
                caddies(kt, (x, hd - 0.16, z + 0.02), n=2)
    wo.felt_bench(kt, (-1.0, -d / 2 - 0.27, 0.16), length=1.1, legs=False)
    wo.felt_bench(kt, (1.0, -d / 2 - 0.27, 0.16), length=1.1, legs=False)
    wo.parasol(kt, (-1.6, -d / 2 - 0.6, 0.0), tilt=(0.1, 0.1, 0))
    short_noren(kt, 0, -hd - 0.1, 2.2, 1.8, "noren_green")
    eave_lanterns(kt, (-1.7, -0.6, 0.6, 1.7), -d / 2 - 0.4, 1.8, white=True)
    corner_sign(kt, hw, hd, "sign_tea", side=1, z=1.7, size=0.42)
    wo.stone_lantern(kt, (1.72, -d / 2 - 0.6, 0.0), s=0.55)
    for x in (-1.2, 1.2):
        potted(kt, x, by, z0 + 0.62, s=0.55)
    step_stone(kt, 0.0, -d / 2 - 0.66)
    return "store_tea_lv4"


SHOPS = {f.__name__: f for f in (
    store_vegetable_lv1, store_vegetable_lv2, store_vegetable_lv3, store_vegetable_lv4,
    store_sweets_lv1, store_sweets_lv2, store_sweets_lv3, store_sweets_lv4,
    store_tea_lv1, store_tea_lv2, store_tea_lv3, store_tea_lv4)}


# --- D143, the owner's diorama reference (a lived-in corner stall, mood only): a giant cute food mascot on the roof,
# tall nobori banners, a menu board, stools and crates crowding the front -----------------------------------------

def _bounds():
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for o in bpy.data.objects:
        if o.type == "MESH":
            for c in o.bound_box:
                w = o.matrix_world @ Vector(c)
                lo = Vector(map(min, lo, w))
                hi = Vector(map(max, hi, w))
    return lo, hi


def face(kt, at, r, look=(0, -1, 0)):
    """A happy little face on a mascot's front: closed smiling eyes, pink cheeks, a small open smile."""
    x, y, z = at
    ink = k.mat("MascotInk", (0.16, 0.10, 0.10))
    for sx in (-1, 1):
        eye = k.cyl("MascotEye", r * 0.11, r * 0.05, (x + sx * r * 0.32, y, z + r * 0.1), ink, verts=10, r2=r * 0.02, rot=(math.pi / 2 + 0.6, 0, 0))
        eye.scale = (1.6, 1.0, 0.7)
        k.blob("MascotCheek", (r * 0.22, r * 0.06, r * 0.13), (x + sx * r * 0.5, y + r * 0.01, z - r * 0.1), k.mat("MascotCheek", (0.98, 0.58, 0.60)), subdiv=1)
    k.blob("MascotMouth", (r * 0.16, r * 0.06, r * 0.12), (x, y, z - r * 0.2), k.mat("MascotMouth", (0.70, 0.22, 0.24)), subdiv=1)


def mascot(kt, kind, base, s):
    """The shop's giant cute food on its roof, smiling."""
    x, y, z = base
    if kind == "vegetable":  # a plump daikon with its leafy top
        k.lathe("MascotDaikon", [(0.0, 0.0), (0.16 * s, 0.05 * s), (0.36 * s, 0.4 * s), (0.42 * s, 0.75 * s), (0.36 * s, 1.0 * s), (0.0, 1.08 * s)],
                (x, y, z), k.mat("MascotWhite", (0.99, 0.97, 0.92)), verts=20)
        k.lathe("MascotDaikonTop", [(0.0, 0.9 * s), (0.37 * s, 0.9 * s), (0.25 * s, 1.06 * s), (0.0, 1.1 * s)], (x, y, z), k.mat("MascotPaleGreen", (0.74, 0.88, 0.56)), verts=20)
        for i in range(5):
            a = -0.9 + 0.45 * i
            k.blob("MascotLeaf", (0.16 * s, 0.07 * s, 0.4 * s), (x + math.sin(a) * 0.2 * s, y + 0.05 * s, z + 1.38 * s + math.cos(a) * 0.05 * s),
                   k.mat("MascotLeafGreen", (0.42, 0.68, 0.30)), rot=(0.25, a * 0.9, 0), subdiv=2)
        face(kt, (x, y - 0.4 * s, z + 0.62 * s), 0.42 * s)
    elif kind == "sweets":  # a dango skewer, the middle ball smiling
        k.cyl("MascotStick", 0.035 * s, 1.7 * s, (x, y, z + 0.75 * s), k.mat("MascotStick", (0.86, 0.72, 0.48)), verts=8)
        for i, c in enumerate(((0.62, 0.82, 0.46), (0.99, 0.97, 0.92), (0.96, 0.64, 0.72))):
            k.blob(f"MascotDango{i}", (0.6 * s, 0.6 * s, 0.56 * s), (x, y, z + (0.34 + 0.52 * i) * s), k.mat(f"MascotDango{i}", c), subdiv=2)
        face(kt, (x, y - 0.29 * s, z + 0.86 * s), 0.3 * s)
    else:  # tea: a round teacup, green tea and curls of steam
        k.lathe("MascotCup", [(0.0, 0.0), (0.26 * s, 0.0), (0.44 * s, 0.2 * s), (0.5 * s, 0.62 * s), (0.46 * s, 0.66 * s), (0.4 * s, 0.6 * s), (0.0, 0.58 * s)],
                (x, y, z), k.mat("MascotCupGlaze", (0.48, 0.62, 0.52)), verts=20)
        k.cyl("MascotTea", 0.41 * s, 0.02 * s, (x, y, z + 0.6 * s), k.mat("MascotTea", (0.62, 0.80, 0.36)), verts=20)
        for i in range(3):
            k.blob("MascotSteam", (0.12 * s, 0.12 * s, 0.12 * s), (x + (i - 1) * 0.14 * s, y, z + (0.85 + 0.2 * i) * s), k.mat("MascotSteam", (0.98, 0.98, 0.96)), subdiv=2)
        face(kt, (x, y - 0.47 * s, z + 0.32 * s), 0.34 * s)


def nobori(kt, x, y, h, colour, emblem=(0.98, 0.96, 0.9)):
    """A tall shop banner on a bamboo pole: a long cloth with a white circle mark."""
    k.cyl("NoboriPole", 0.035, h, (x, y, h / 2), kt.bam if hasattr(kt, "bam") else k.mat("Bamboo", (0.78, 0.70, 0.42)), verts=8)
    k.box("NoboriBar", (0.5, 0.04, 0.04), (x + 0.25, y, h - 0.08), k.mat("NoboriBar", (0.72, 0.62, 0.38)), bevel=0.01)
    k.box("Nobori", (0.44, 0.03, h * 0.62), (x + 0.25, y, h - 0.1 - h * 0.31), k.mat("NoboriCloth", colour), bevel=0.01)
    k.cyl("NoboriMark", 0.13, 0.035, (x + 0.25, y - 0.01, h - 0.5), k.mat("NoboriMark", emblem), verts=14, rot=(math.pi / 2, 0, 0))


def menu_board(kt, x, y, yaw=0.3):
    """An A-frame menu board: a dark slate face in a wooden frame, little cards pinned on it."""
    wood = k.mat("MenuWood", (0.62, 0.44, 0.28))
    for s2 in (-1, 1):
        k.box("MenuLeg", (0.07, 0.07, 0.9), (x + s2 * 0.25, y, 0.42), wood, bevel=0.02, rot=(0.18, 0, yaw))
    k.box("MenuFace", (0.5, 0.05, 0.62), (x, y - 0.06, 0.55), k.mat("MenuSlate", (0.20, 0.22, 0.20)), bevel=0.02, rot=(0.18, 0, yaw))
    for i in range(3):
        k.box("MenuCard", (0.12, 0.02, 0.1), (x - 0.12 + i * 0.12, y - 0.1, 0.62 - (i % 2) * 0.15), k.mat("MenuCard", (0.98, 0.94, 0.84)), bevel=0.005, rot=(0.18, 0, yaw))


DRESS = {"vegetable": ((0.30, 0.52, 0.30), (0.86, 0.36, 0.24)), "sweets": ((0.90, 0.56, 0.64), (0.98, 0.84, 0.40)),
         "tea": ((0.32, 0.50, 0.36), (0.40, 0.48, 0.70))}


def dress(name):
    """D143: the shop's mascot, banners and the clutter of a busy front, from its kind and level."""
    kind = name.split("_")[1]
    level = int(name[-1])
    kt = kit(900 + level)
    lo, hi = _bounds()
    cols = DRESS.get(kind, DRESS["vegetable"])
    front = lo.y - 0.25
    if level >= 2:
        mascot(kt, kind, (0.0, (lo.y + hi.y) / 2 + 0.1, hi.z - 0.12), 0.75 + 0.15 * level)
    nobori(kt, hi.x + 0.25, front + 0.1, 2.3 + 0.2 * level, cols[0])
    if level >= 3:
        nobori(kt, lo.x - 0.25, front + 0.1, 2.3 + 0.2 * level, cols[1])
    menu_board(kt, lo.x + 0.35, front - 0.35, yaw=0.35)
    for i in range(1 + level // 2):  # stools for a sitter or two
        k.cyl("Stool", 0.17, 0.42, (hi.x - 0.5 - i * 0.45, front - 0.5, 0.21), k.mat("StoolWood", (0.66, 0.46, 0.30)), verts=12)
        k.cyl("StoolSeat", 0.2, 0.05, (hi.x - 0.5 - i * 0.45, front - 0.5, 0.44), k.mat("StoolSeat", (0.82, 0.30, 0.26)), verts=12)
    for i in range(2 + (level >= 3)):  # stacked wooden crates
        k.box("Crate", (0.42, 0.34, 0.28), (lo.x - 0.1 + (i % 2) * 0.06, lo.y + 0.5, 0.14 + 0.29 * i), k.mat("CrateWood", (0.72, 0.54, 0.34)), bevel=0.03)
    if level >= 3:
        wo.parasol(kt, (hi.x + 0.6, front - 0.9, 0.0))
    wo.flower_box(kt, (hi.x - 0.6, lo.y + 0.05, 0.95), 0.7)  # (D156: friendly little details)
    if level >= 2:  # a cat dozing on the roof's edge, or by the door
        coat = ("ginger", "white", "grey", "black")[(level + len(kind)) % 4]
        if level >= 3:
            wo.cat(kt, (lo.x + 0.6, (lo.y + hi.y) / 2 - 0.4, hi.z * 0.62), yaw=1.2, s=0.9, coat=coat)
        else:
            wo.cat(kt, (hi.x - 0.3, front - 0.15, 0.0), yaw=0.6, s=0.8, coat=coat)


def build(name):
    with wo.softened(frame_only=True):  # (D134: chunky, rounded frames like the farm's: posts, beams, rails)
        out_id = SHOPS[name]()
    dress(name)
    shop_dress.dress(out_id)  # (D540: its signature on top at every level)
    wo.chunky_tile_ends()
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH":
            m = o.evaluated_get(dg).to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
    k.export(os.path.join(OUT, out_id + ".glb"))
    print("SHOP", out_id, "triangles", tris)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(SHOPS):
        build(name)
