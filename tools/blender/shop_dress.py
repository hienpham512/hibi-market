"""D540 (the owner, 13 Dec: "every stall, store and restaurant has its special iconic icon on top, at every level";
"redraw the stores and stalls that are too closed: half open like the vegetable and sweets stalls, so the player sees
inside and it doesn't look just like a home"). A pass every market shop's builder runs just before export, while its
parts are still separate named objects:

  open_up   the shop body half open: the side walls' front part cut down to a low wall with a rail (open above),
            the front's closers (shoji doors, lattice, skirt boards, the lit panels behind them) taken away, and a
            back wall of lit shelves with goods when it has none, so the inside reads from the street.
  roof_icon the type's own big signature standing on the ridge (a fox mask, a sake barrel, a goldfish…), the same
            on every level and a little bigger each level, for the levels that don't carry one already.

Both work on the scene as built (fronts face -Y, metres, ground z=0). Called from open_shops.py, stall_levels.py and
town_objects.py build(); nothing else changes in those builders.
"""
import math
import re

import bpy
import market_kit as k
from mathutils import Vector

PI = math.pi
LOW_WALL = 1.0  # (the cut-down side wall: counter height)
OPEN_PART = 0.85  # (how much of the side, from the front, is opened: a corner panel stays at the back)

# the type (the model's name without _lvN) -> its rooftop signature
ICON_FOR = {
    "stall_fans_kites": "kite", "stall_flowers": "flower", "stall_fortune": "omikuji", "stall_goldfish": "goldfish",
    "stall_masks": "fox_mask", "stall_oden": "oden", "stall_pottery": "vase", "stall_sake": "sake_barrel",
    "stall_sushi": "nigiri", "stall_taiyaki": "taiyaki", "stall_takoyaki": "octopus", "stall_yakitori": "skewer",
    "store_charm": "omamori", "store_lantern": "chochin", "store_sweets": "dango", "store_tea": "tea_bowl",
    "store_tofu": "tofu", "store_vegetable": "daikon", "town_dango_shop": "dango", "town_izakaya": "akachochin",
    "store_warehouse_tonya": "chest",
}
# the levels whose own model already carries a big signature on top (the radish, the dango, the tea bowl, the
# octopus, the kite, the taiyaki sign…); the fishmonger's fish, the umbrellas and the noodle bowl are on every level
HAS_ICON = {"store_vegetable_lv2", "store_vegetable_lv3", "store_vegetable_lv4", "store_sweets_lv2", "store_sweets_lv3",
            "store_sweets_lv4", "store_tea_lv2", "store_tea_lv3", "store_tea_lv4", "stall_takoyaki_lv3",
            "town_dango_shop_lv2", "town_dango_shop_lv3", "stall_fans_kites_lv3", "stall_taiyaki_lv2", "stall_taiyaki_lv3",
            "stall_masks_lv3"}
# the open-front designs already (D111): not cut
ALREADY_OPEN = ("store_vegetable", "store_sweets", "store_tea", "store_warehouse")  # (and the imported goods' warehouse: a storehouse)
FRONT_CLOSERS = ("Koshi", "Skirt", "Door", "Lit", "DoorLit", "Shoji")


def base_of(out_id):
    return re.sub(r"_lv\d+$", "", out_id)


def level_of(out_id):
    m = re.search(r"_lv(\d+)$", out_id)
    return int(m.group(1)) if m else 2


def dress(out_id):
    """The pass (see above): call just before export."""
    base = base_of(out_id)
    if base not in ICON_FOR and not base.startswith(("stall_", "store_", "town_noodle", "town_izakaya", "town_dango")):
        return
    if not base.startswith(ALREADY_OPEN):  # (the open shops' lv4: its ground floor is the open front already)
        one_storey()  # (D565: an upper floor taken away first: the roof comes down onto the open shop)
    if not base.startswith(ALREADY_OPEN):
        open_up()
    if base in ICON_FOR and out_id not in HAS_ICON:
        roof_icon(ICON_FOR[base], level_of(out_id))


# --- one storey ----------------------------------------------------------------------------------------------------

UPPER_PARTS = ("Upper", "Udatsu", "Mushiko", "Balcony", "Hisashi", "BackWindow")
# (a sign standing in the upper floor's band, the noodle shop's giant bowl: kept, brought down with the roof)
SIGN_PARTS = ("Big", "Bowl", "Broth", "Noodle", "Naruto", "Chopstick", "Sign", "Kanban", "Emblem", "Fish", "Dango", "Skewer")


def one_storey():
    """D565 (the owner: "the shops still look like homes; half open"): a shop with an upper floor (a machiya's) made a
    one-storey open shop: the upper floor, its balcony and the pent roof over the front taken away, and everything
    above the upper floor (the main roof, its ridge, a signature on it) lowered by the upper floor's height."""
    bodies = _meshes("UpperBody")
    if not bodies:
        return
    lo = min((o.matrix_world @ Vector(c)).z for o in bodies for c in o.bound_box)
    hi = max((o.matrix_world @ Vector(c)).z for o in bodies for c in o.bound_box)
    drop = hi - lo + 0.12  # (the upper floor and the beam under it)
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        zs = [(o.matrix_world @ Vector(c)).z for c in o.bound_box]
        bottom, top = min(zs), max(zs)
        if not o.name.startswith(UPPER_PARTS) and o.name.startswith(SIGN_PARTS) and bottom >= lo - 0.15:
            o.location.z -= drop  # (a sign in the band or above: kept, lowered with the roof)
        elif o.name.startswith(UPPER_PARTS) or (bottom >= lo - 0.15 and top <= hi + 0.05):
            bpy.data.objects.remove(o, do_unlink=True)  # (the upper floor, and all that stood on it)
        elif bottom >= hi - 0.1:
            o.location.z -= drop  # (the roof and what is on it, brought down)


# --- half open --------------------------------------------------------------------------------------------------

def _meshes(prefix):
    return [o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith(prefix)]


def _centre(o):
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return sum(pts, Vector()) / 8.0


def open_up():
    sides = _meshes("WallSide")
    backs = _meshes("WallBack")
    if not sides:
        return  # (a stall frame: already open at the front and sides)
    ys = [_centre(o).y for o in sides]
    y_front, y_back = min(ys) - 0.12, max(ys) + 0.12
    hw = max(abs(_centre(o).x) for o in sides)
    cut_y = y_front + (y_back - y_front) * OPEN_PART
    floor = min((o.matrix_world @ Vector(c)).z for o in sides for c in o.bound_box)
    # the side walls' front part down to a low wall
    for o in sides:
        if _centre(o).y > cut_y:
            continue
        mw = o.matrix_world
        inv = mw.inverted()
        for v in o.data.vertices:
            p = mw @ v.co
            if p.z > LOW_WALL:
                p.z = LOW_WALL
                v.co = inv @ p
    rail = k.mat("OpenRail", (0.36, 0.24, 0.18))
    for sx in (-1, 1):
        length = cut_y - y_front
        k.box("OpenRail", (0.1, length, 0.07), (sx * hw, (cut_y + y_front) / 2, LOW_WALL + 0.03), rail, bevel=0.015, segments=1)
    top = max((o.matrix_world @ Vector(c)).z for o in sides for c in o.bound_box)
    for sx in (-1, 1):  # (a post where the low wall meets the full one, holding the beam)
        k.box("OpenPost", (0.12, 0.12, top - floor), (sx * hw, cut_y, (top + floor) / 2), rail, bevel=0.02, segments=1)
    # the front's closers away (the back's door and windows stay)
    for o in list(bpy.data.objects):
        if o.type != "MESH" or not o.name.startswith(FRONT_CLOSERS) or o.name.startswith(("BackDoor", "BackWin", "BackLit")):
            continue
        if _centre(o).y < cut_y:
            bpy.data.objects.remove(o, do_unlink=True)
    # a back wall of lit shelves with goods, seen through the open front
    if backs and not _meshes("BackShelf"):
        yb = max(_centre(o).y for o in backs) - 0.08
        width = hw * 2 - 0.5
        k.box("BackLit", (width, 0.03, 1.2), (0, yb - 0.02, floor + 1.25), k.mat("ShelfGlow", (1.0, 0.86, 0.62), glow=True), bevel=0)
        cols = [(0.62, 0.22, 0.18), (0.30, 0.38, 0.58), (0.92, 0.78, 0.44), (0.46, 0.62, 0.42), (0.96, 0.92, 0.84), (0.58, 0.40, 0.30)]
        shelf = k.mat("ShelfWood", (0.78, 0.6, 0.42), grain=True)
        for zi, z in enumerate((floor + 0.85, floor + 1.35)):
            k.box("BackShelf", (width, 0.3, 0.04), (0, yb - 0.17, z), shelf, bevel=0.01, segments=1)
            n = max(3, int(width / 0.36))
            for i in range(n):
                x = -width / 2 + width * (i + 0.5) / n
                c = k.mat("ShelfGood%d" % ((i + zi) % 6), cols[(i + zi) % 6])
                if (i + zi) % 3 == 0:
                    k.lathe("ShelfJar", [(0, 0), (0.09, 0), (0.11, 0.1), (0.07, 0.2), (0.05, 0.22), (0, 0.22)], (x, yb - 0.17, z + 0.02), c, verts=10)
                else:
                    k.box("ShelfBox", (0.22, 0.18, 0.12 + 0.05 * (i % 2)), (x, yb - 0.17, z + 0.09 + 0.025 * (i % 2)), c, bevel=0.012, segments=1)


# --- the rooftop signature ----------------------------------------------------------------------------------------

def _ridge_top():
    """The highest point of the roof near the middle (where the signature stands): rays cast down onto it (a big flat
    roof board has no vertices near the middle to measure)."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    z = 0.0
    for x in (-0.3, 0.0, 0.3):
        for y in (-0.3, 0.0, 0.3):
            hit, at, _n, _i, _o, _m = bpy.context.scene.ray_cast(dg, Vector((x, y, 30.0)), Vector((0, 0, -1)))
            if hit and at.z > z:
                z = at.z
    return z


def roof_icon(kind, level):
    ridge = _ridge_top()  # (before the signature is there to be hit)
    before = set(bpy.data.objects)
    ICONS[kind]()
    parts = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    if not parts:
        return
    stand = k.mat("IconStand", (0.36, 0.24, 0.18))
    k.cyl("IconStand", 0.035, 0.36, (0, 0, -0.16), stand, verts=8)
    k.box("IconFoot", (0.36, 0.2, 0.06), (0, 0, -0.33), stand, bevel=0.02, segments=1)
    parts = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    icon = bpy.context.view_layer.objects.active
    icon.name = "RoofIcon"
    s = {1: 0.85, 2: 1.0, 3: 1.15, 4: 1.25}.get(level, 1.0)
    icon.scale = (s, s, s)
    icon.location = (0, 0, ridge + 0.33 * s)
    icon.rotation_euler = (0.25, 0, 0)  # (leant a little toward the street and the camera)


def _front(o):
    """A prism's outline is drawn in the side (YZ) plane: turned to face the street (-Y)."""
    o.rotation_euler = (0, 0, PI / 2)
    return o


def _m(name, c, glow=False):
    return k.mat("Icon" + name, c, glow=glow)


def _ball(name, r, loc, mat, scale=(1, 1, 1)):
    return k.blob(name, (r * 2 * scale[0], r * 2 * scale[1], r * 2 * scale[2]), loc, mat, subdiv=2)


def icon_fox_mask():
    white, red, ink = _m("FoxWhite", (0.98, 0.96, 0.92)), _m("FoxRed", (0.86, 0.24, 0.2)), _m("Ink", (0.12, 0.1, 0.1))
    _ball("FoxFace", 0.42, (0, 0, 0.5), white, (1.0, 0.35, 1.1))
    _ball("FoxSnout", 0.2, (0, -0.16, 0.32), white, (0.8, 0.9, 0.7))
    for sx in (-1, 1):
        _front(k.prism("FoxEar", [(-0.15, 0.0), (0.15, 0.0), (0.0, 0.4)], 0.1, (sx * 0.26, 0, 0.84), white, bevel=0.02))
        _front(k.prism("FoxEarIn", [(-0.09, 0.0), (0.09, 0.0), (0.0, 0.26)], 0.02, (sx * 0.26, -0.06, 0.88), red, bevel=0.005))
        k.box("FoxEye", (0.2, 0.04, 0.06), (sx * 0.17, -0.16, 0.6), ink, bevel=0.015, segments=1, rot=(0, sx * 0.4, 0))
        k.box("FoxEyeRed", (0.22, 0.03, 0.04), (sx * 0.18, -0.155, 0.66), red, bevel=0.01, segments=1, rot=(0, sx * 0.4, 0))
        for i in range(2):
            k.box("FoxWhisker", (0.14, 0.03, 0.035), (sx * (0.2 + 0.03 * i), -0.14, 0.4 - 0.06 * i), red, bevel=0.01, segments=1, rot=(0, -sx * 0.2, 0))
    k.box("FoxBrow", (0.1, 0.04, 0.2), (0, -0.155, 0.76), red, bevel=0.015, segments=1)
    _ball("FoxNose", 0.045, (0, -0.33, 0.36), ink)


def icon_vase():
    glaze, band = _m("Glaze", (0.26, 0.36, 0.56)), _m("GlazeBand", (0.94, 0.9, 0.8))
    k.lathe("Vase", [(0, 0), (0.22, 0), (0.36, 0.25), (0.38, 0.45), (0.26, 0.72), (0.16, 0.86), (0.2, 0.96), (0.0, 0.96)], (0, 0, 0), glaze, verts=24)
    k.cyl("VaseBand", 0.385, 0.08, (0, 0, 0.42), band, verts=24)
    k.cyl("VaseBand2", 0.25, 0.04, (0, 0, 0.7), band, verts=24)


def icon_sake_barrel():
    straw, red, rope = _m("Straw", (0.94, 0.86, 0.66)), _m("SakeRed", (0.82, 0.22, 0.18)), _m("Rope", (0.6, 0.46, 0.3))
    k.cyl("Barrel", 0.42, 0.78, (0, 0, 0.39), straw, verts=20)
    k.cyl("BarrelWrap", 0.425, 0.34, (0, 0, 0.42), red, verts=20)
    for z in (0.12, 0.72):
        k.cyl("BarrelRope", 0.43, 0.05, (0, 0, z), rope, verts=20)
    k.cyl("BarrelLid", 0.4, 0.04, (0, 0, 0.8), _m("Lid", (0.78, 0.62, 0.42)), verts=20)
    k.box("BarrelMark", (0.3, 0.03, 0.22), (0, -0.43, 0.43), straw, bevel=0.02, segments=1)


def icon_nigiri():
    rice, fish, stripe = _m("Rice", (0.98, 0.97, 0.92)), _m("Salmon", (0.98, 0.52, 0.32)), _m("Fat", (0.99, 0.86, 0.76))
    _ball("Rice", 0.4, (0, 0, 0.22), rice, (1.3, 0.75, 0.6))
    k.box("Fish", (1.05, 0.62, 0.14), (0, 0, 0.5), fish, bevel=0.06, segments=3, rot=(0, 0.06, 0))
    for i in range(4):
        k.box("FishFat", (0.05, 0.64, 0.02), (-0.36 + i * 0.24, 0, 0.575), stripe, bevel=0.01, segments=1, rot=(0, 0, 0.5))


def icon_skewer():
    stick, meat, negi = _m("Stick", (0.86, 0.72, 0.5)), _m("Meat", (0.6, 0.32, 0.16)), _m("Negi", (0.56, 0.74, 0.34))
    k.cyl("Stick", 0.03, 1.3, (0, 0, 0.55), stick, verts=8)
    for i, z in enumerate((0.4, 0.62, 0.84, 1.06)):
        if i % 2:
            k.cyl("Negi", 0.12, 0.16, (0, 0, z), negi, verts=12)
        else:
            _ball("Meat", 0.17, (0, 0, z), meat, (1.2, 1.0, 0.9))


def icon_oden():
    stick = _m("Stick", (0.86, 0.72, 0.5))
    k.cyl("Stick", 0.03, 1.3, (0, 0, 0.55), stick, verts=8)
    _front(k.prism("Konnyaku", [(-0.24, 0.0), (0.24, 0.0), (0.0, 0.36)], 0.14, (0, 0, 0.98), _m("Konnyaku", (0.5, 0.46, 0.44)), bevel=0.03))
    _ball("Tamago", 0.16, (0, 0, 0.76), _m("Egg", (0.86, 0.66, 0.38)), (1.0, 1.0, 1.2))
    k.cyl("Daikon", 0.22, 0.16, (0, 0, 0.48), _m("Daikon", (0.96, 0.86, 0.62)), verts=16, rot=(PI / 2, 0, 0))


def icon_taiyaki():
    crust, dark = _m("Crust", (0.84, 0.58, 0.28)), _m("CrustDark", (0.56, 0.34, 0.16))
    _ball("Body", 0.4, (0, 0, 0.5), crust, (1.2, 0.35, 0.8))
    _front(k.prism("Tail", [(0.0, -0.24), (0.0, 0.24), (-0.32, 0.0)], 0.12, (0.42, 0.0, 0.5), crust, bevel=0.03))
    for i in range(4):
        k.box("Scale", (0.06, 0.03, 0.18), (-0.2 + i * 0.14, -0.14, 0.5), dark, bevel=0.01, segments=1, rot=(0, 0.3, 0))
    _ball("Eye", 0.05, (-0.3, -0.13, 0.6), dark)


def icon_goldfish():
    red, white, ink = _m("Kingyo", (0.96, 0.36, 0.2)), _m("Belly", (0.99, 0.92, 0.86)), _m("Ink", (0.12, 0.1, 0.1))
    _ball("Body", 0.34, (0, 0, 0.5), red, (1.25, 0.7, 0.9))
    _ball("Belly", 0.22, (-0.05, -0.12, 0.38), white, (1.2, 0.6, 0.6))
    for sx, rz in ((-1, 0.5), (1, -0.5)):
        _ball("TailFin", 0.22, (0.5, sx * 0.08, 0.55 + 0.1 * sx), red, (1.2, 0.12, 0.8))
    _ball("Fin", 0.12, (0.0, 0, 0.82), red, (1.0, 0.15, 0.8))
    for sx in (-1, 1):
        _ball("Eye", 0.07, (-0.32, sx * 0.17, 0.58), white)
        _ball("Pupil", 0.035, (-0.37, sx * 0.2, 0.58), ink)


def icon_flower():
    petal, middle, stem = _m("Petal", (0.96, 0.58, 0.68)), _m("Middle", (0.98, 0.82, 0.3)), _m("Stem", (0.4, 0.62, 0.32))
    k.cyl("Stem", 0.035, 0.5, (0, 0, 0.25), stem, verts=8)
    for i in range(6):
        a = i * PI / 3
        k.cyl("Petal", 0.19, 0.06, (math.cos(a) * 0.27, -0.04, 0.72 + math.sin(a) * 0.27), petal, verts=16, rot=(PI / 2, 0, 0))
    k.cyl("Middle", 0.15, 0.1, (0, -0.09, 0.72), middle, verts=16, rot=(PI / 2, 0, 0))
    _ball("Leaf", 0.12, (0.16, 0, 0.3), stem, (1.4, 0.3, 0.6))


def icon_omikuji():
    red, white, gold = _m("OmikujiRed", (0.82, 0.22, 0.18)), _m("Paper", (0.98, 0.96, 0.9)), _m("Gold", (0.92, 0.76, 0.36))
    k.cyl("Box", 0.3, 0.72, (0, 0, 0.36), red, verts=6)
    k.cyl("BoxRim", 0.31, 0.05, (0, 0, 0.72), gold, verts=6)
    k.cyl("Stick", 0.03, 0.5, (0.06, 0, 0.92), _m("Stick", (0.9, 0.78, 0.56)), verts=6, rot=(0, 0.2, 0))
    k.box("Slip", (0.14, 0.03, 0.34), (-0.12, -0.31, 0.4), white, bevel=0.01, segments=1)


def icon_omamori():
    red, gold, white = _m("CharmRed", (0.84, 0.24, 0.22)), _m("Gold", (0.92, 0.76, 0.36)), _m("CharmWhite", (0.98, 0.96, 0.9))
    k.box("Bag", (0.56, 0.16, 0.78), (0, 0, 0.42), red, bevel=0.08, segments=3)
    _front(k.prism("BagTop", [(-0.28, 0.0), (0.28, 0.0), (0.18, 0.12), (-0.18, 0.12)], 0.16, (0, 0, 0.81), red, bevel=0.03))
    k.box("Panel", (0.3, 0.03, 0.42), (0, -0.09, 0.42), gold, bevel=0.02, segments=1)
    for sx in (-1, 1):
        _ball("Knot", 0.06, (sx * 0.06, -0.02, 0.96), white)
    k.cyl("Loop", 0.12, 0.03, (0, 0, 1.08), white, verts=12, rot=(PI / 2, 0, 0))


def icon_chochin():
    paper, cap = _m("Paper", (0.98, 0.94, 0.84), glow=True), _m("Cap", (0.16, 0.12, 0.1))
    k.lathe("Lantern", [(0, 0), (0.24, 0), (0.38, 0.12), (0.42, 0.4), (0.38, 0.68), (0.24, 0.8), (0, 0.8)], (0, 0, 0.1), paper, verts=20)
    for z in (0.1, 0.9):
        k.cyl("LanternCap", 0.25, 0.08, (0, 0, z), cap, verts=20)
    k.cyl("LanternBand", 0.425, 0.12, (0, 0, 0.5), _m("LanternRed", (0.86, 0.26, 0.22)), verts=20)


def icon_akachochin():
    red, cap = _m("AkaPaper", (0.9, 0.24, 0.18), glow=True), _m("Cap", (0.16, 0.12, 0.1))
    k.lathe("Lantern", [(0, 0), (0.3, 0), (0.44, 0.14), (0.48, 0.45), (0.44, 0.76), (0.3, 0.9), (0, 0.9)], (0, 0, 0.1), red, verts=20)
    for z in (0.1, 1.0):
        k.cyl("LanternCap", 0.31, 0.08, (0, 0, z), cap, verts=20)
    for z in (0.35, 0.75):
        k.cyl("LanternRib", 0.475, 0.025, (0, 0, z), cap, verts=20)
    k.box("LanternMark", (0.36, 0.03, 0.3), (0, -0.47, 0.55), _m("Ink", (0.12, 0.1, 0.1)), bevel=0.02, segments=1)


def icon_tofu():
    tofu, tray = _m("Tofu", (0.98, 0.96, 0.9)), _m("Tray", (0.62, 0.42, 0.26))
    k.box("Tray", (0.9, 0.6, 0.12), (0, 0, 0.06), tray, bevel=0.03, segments=1)
    k.box("TofuBlock", (0.6, 0.44, 0.4), (0, 0, 0.34), tofu, bevel=0.05, segments=3)
    k.box("TofuSmall", (0.24, 0.2, 0.2), (0.24, -0.16, 0.66), tofu, bevel=0.04, segments=2)


def icon_daikon():
    white, leaf = _m("Daikon", (0.98, 0.97, 0.92)), _m("Leaf", (0.42, 0.66, 0.32))
    k.lathe("Root", [(0, 0), (0.05, 0.02), (0.16, 0.3), (0.2, 0.62), (0.18, 0.75), (0, 0.78)], (0, 0, 0), white, verts=16)
    for i in range(5):
        a = (i - 2) * 0.35
        _ball("Leaf", 0.13, (math.sin(a) * 0.22, 0, 0.98 + math.cos(a) * 0.1), leaf, (0.6, 0.25, 1.5)).rotation_euler = (0, a, 0)


def icon_dango():
    stick = _m("Stick", (0.86, 0.72, 0.5))
    k.cyl("Stick", 0.03, 1.2, (0, 0, 0.5), stick, verts=8)
    for z, c in ((0.42, (0.62, 0.8, 0.5)), (0.7, (0.99, 0.97, 0.92)), (0.98, (0.98, 0.72, 0.78))):
        _ball("Dango", 0.16, (0, 0, z), _m("Dango" + str(z), c))


def icon_tea_bowl():
    clay, tea = _m("Chawan", (0.42, 0.3, 0.24)), _m("Matcha", (0.56, 0.74, 0.32))
    k.lathe("Bowl", [(0, 0), (0.18, 0), (0.22, 0.05), (0.42, 0.3), (0.46, 0.5), (0.42, 0.5), (0.0, 0.5)], (0, 0, 0), clay, verts=24)
    k.cyl("Tea", 0.41, 0.03, (0, 0, 0.47), tea, verts=24)
    for i in range(3):
        _ball("Steam", 0.1 - 0.02 * i, (0.05 * i, 0, 0.66 + 0.16 * i), _m("Steam", (0.98, 0.97, 0.94)))


def icon_octopus():
    red, white, ink = _m("Tako", (0.88, 0.36, 0.3)), _m("Band", (0.98, 0.96, 0.9)), _m("Ink", (0.12, 0.1, 0.1))
    _ball("Head", 0.36, (0, 0, 0.62), red, (1.0, 1.0, 1.1))
    k.cyl("Hachimaki", 0.36, 0.08, (0, 0, 0.6), white, verts=20)
    for i in range(6):
        a = i * PI / 3
        _ball("Leg", 0.1, (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.2), red, (1.6, 0.8, 0.7)).rotation_euler = (0, 0, a)
    for sx in (-1, 1):
        _ball("Eye", 0.06, (sx * 0.13, -0.33, 0.5), white)
        _ball("Pupil", 0.03, (sx * 0.13, -0.38, 0.5), ink)


def icon_kite():
    paper, red, rope = _m("KitePaper", (0.98, 0.94, 0.84)), _m("KiteRed", (0.86, 0.24, 0.2)), _m("Rope", (0.6, 0.46, 0.3))
    _front(k.prism("Kite", [(0.0, 0.0), (0.42, 0.55), (0.0, 1.15), (-0.42, 0.55)], 0.05, (0, 0, 0), paper, bevel=0.01))
    k.cyl("Sun", 0.2, 0.05, (0, -0.04, 0.55), red, verts=20, rot=(PI / 2, 0, 0))
    for i in range(3):
        k.box("Tail", (0.08, 0.02, 0.14), (0.04 * i, 0, -0.1 - i * 0.16), red if i % 2 == 0 else paper, bevel=0.01, segments=1, rot=(0, 0.3, 0))


def icon_chest():
    lacquer, gold = _m("Lacquer", (0.36, 0.14, 0.12)), _m("Gold", (0.92, 0.76, 0.36))
    k.box("Chest", (0.9, 0.56, 0.5), (0, 0, 0.25), lacquer, bevel=0.04, segments=2)
    k.box("Lid", (0.94, 0.6, 0.14), (0, 0, 0.56), lacquer, bevel=0.05, segments=2)
    for x in (-0.3, 0.3):
        k.box("Band", (0.08, 0.62, 0.64), (x, 0, 0.34), gold, bevel=0.01, segments=1)
    k.box("Lock", (0.16, 0.04, 0.16), (0, -0.31, 0.46), gold, bevel=0.02, segments=1)


ICONS = {"fox_mask": icon_fox_mask, "vase": icon_vase, "sake_barrel": icon_sake_barrel, "nigiri": icon_nigiri,
         "skewer": icon_skewer, "oden": icon_oden, "taiyaki": icon_taiyaki, "goldfish": icon_goldfish,
         "flower": icon_flower, "omikuji": icon_omikuji, "omamori": icon_omamori, "chochin": icon_chochin,
         "akachochin": icon_akachochin, "tofu": icon_tofu, "daikon": icon_daikon, "dango": icon_dango,
         "tea_bowl": icon_tea_bowl, "octopus": icon_octopus, "kite": icon_kite, "chest": icon_chest}
