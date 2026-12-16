"""The market's stall types, three levels each (the owner: "many types of stall, each with its own look and iconic
even for upgrade; a crowded, living place"). Built in code with the approved stores' kit (world_objects.py): chunky
bevelled boxes, thick leaning posts, deep eaves, warm palette, detail painted not modelled, no text anywhere (signs are
pictures; tools/paint/paint_cards.py STALL_CARDS).

Every type has one signature that reads from the game camera and grows each level (bigger, more of it, brighter),
and more lanterns and lit parts each level, so an upgrade is a visible step and lovely at night:
  lv1  a small cart or stand        ~2.5 x 2 m      < 3,000 triangles
  lv2  a proper stall, roof+counter ~3.5 x 2.8 m    < 5,000
  lv3  a small shop or grand stall  ~4.5 x 4.5 m    < 9,000

  blender -b --factory-startup --python tools/blender/stall_levels.py -- [ids]     # nothing: all 36

Writes assets/models/world/stall_<type>_lv<n>.glb. Fronts face -Y in Blender (+Z in Godot), pivot at the base
centre, metres, ground at z=0. The cast stands 1.0-1.35 m; counters ~0.95 m.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
import shop_dress  # noqa: E402
import world_objects as wo  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
PI = math.pi

RED = (0.84, 0.26, 0.22)
ORANGE = (0.94, 0.56, 0.26)
CREAM = wo.CREAM
INDIGO = wo.INDIGO
SKY = (0.56, 0.76, 0.88)
OCHRE = (0.86, 0.66, 0.32)
BENGARA = (0.62, 0.30, 0.24)    # red-brown iron-oxide paint
CYPRESS = (0.94, 0.84, 0.66)    # pale hinoki
GREEN_COPPER = (0.46, 0.66, 0.58)
GOLD = wo.GOLD
WATER = (0.56, 0.80, 0.84)
TAKO = (0.92, 0.42, 0.32)
TAIYAKI = (0.80, 0.56, 0.28)


def M(name, colour, **kw):
    return k.mat(name, colour, **kw)


# --- small parts ---------------------------------------------------------------------------------------------------

def sphere(name, r, loc, mat, seg=10, rings=6, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return k._finish(obj, mat, 0)


def tube(name, pts, radii, mat, sides=6):
    """A round tube along a path, its radius changing point by point (tentacles, ropes, stems)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
        u = t.cross(a).normalized()
        v = t.cross(u).normalized()
        rings.append([tuple(p + (u * math.cos(2 * PI * j / sides) + v * math.sin(2 * PI * j / sides)) * radii[i]) for j in range(sides)])
    return wo.loft(name, rings, [mat], closed=True, caps=True)


def plate(name, outline, thick, loc, mat, bevel=0.015):
    """A flat cut-out board: an (x, z) outline in the front plane, `thick` deep along Y, centred on loc."""
    obj, mesh, bm = wo._new_mesh(name)
    f = [bm.verts.new((x, -thick / 2, z)) for x, z in outline]
    b = [bm.verts.new((x, thick / 2, z)) for x, z in outline]
    bm.faces.new(f)
    bm.faces.new(list(reversed(b)))
    n = len(outline)
    for i in range(n):
        bm.faces.new([f[i], f[(i + 1) % n], b[(i + 1) % n], b[i]])
    import bmesh
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj.location = loc
    return k._finish(obj, mat, bevel, segments=1)


def card_front(name, tex, size, loc, back=True, glow=False, shadow=True):
    """A painted card facing the front (-Y) at loc, and its mirror facing the back."""
    x, y, z = loc
    k.card(name, tex, size, (x, y, z), (PI / 2, 0, 0), glow=glow, shadow=shadow)
    if back is not False:
        k.card(name + "Back", tex, size, (x, y + (back if isinstance(back, float) else 0.004), z), (PI / 2, 0, PI), glow=glow, shadow=shadow)


def chochin(kt, name, loc, s=1.0, paper=None, cord=0.12, tall=1.0, verts=8, band=None, bottom_cap=True):
    """A paper lantern hanging from a cord, lit at night; loc is its bottom. tall > 1: the long red akachōchin."""
    x, y, z = loc
    h = 0.4 * tall * s
    p = [(0.0, 0), (0.12, 0.0), (0.185, 0.1 * tall), (0.2, 0.2 * tall), (0.185, 0.3 * tall), (0.12, 0.4 * tall), (0.0, 0.4 * tall)]
    k.lathe(name, [(r * s, hh * s) for r, hh in p], (x, y, z), paper or kt.paper, verts=verts)
    for zz in ((z, z + h) if bottom_cap else (z + h,)):
        k.cyl(name + "Cap", 0.125 * s, 0.045 * s, (x, y, zz), band or kt.dark, verts=verts)
    if cord > 0:
        k.cyl(name + "Cord", 0.008, cord, (x, y, z + h + cord / 2), kt.dark, verts=4)
    return z + h + cord


def red_lantern(kt, name, loc, s=1.0, cord=0.12):
    return chochin(kt, name, loc, s=s, paper=M("LanternRed", (0.90, 0.30, 0.24), glow=True), cord=cord, tall=1.45)


def lantern_string(kt, a, b, n, s=0.8, paper=None, sag=0.12, drop=0.08):
    """A sagging rope from a to b with n small lanterns hanging along it."""
    wo.rope("LanternRope", a, b, r=0.012, sag=sag, n=6)
    a, b = Vector(a), Vector(b)
    for i in range(n):
        t = (i + 0.5) / n
        p = a.lerp(b, t) - Vector((0, 0, sag * math.sin(PI * t)))
        papers = paper if isinstance(paper, (list, tuple)) else [paper or kt.paper]
        wo.lamp(kt, "StringLamp", (p.x, p.y, p.z - 0.24 * s - drop), s=s, paper=papers[i % len(papers)], cord=drop)


def wheel_x(kt, name, loc, r, width=0.07):
    """A cart wheel on an axle along X (seen from the side), thick rim, hub and six spokes."""
    x, y, z = loc
    k.cyl(name + "Rim", r, width, (x, y, z), kt.dark, verts=16, rot=(0, PI / 2, 0))
    k.cyl(name + "RimIn", r - 0.05, width + 0.01, (x, y, z), kt.light, verts=16, rot=(0, PI / 2, 0))
    k.cyl(name + "Hub", 0.06, width + 0.06, (x, y, z), kt.dark, verts=8, rot=(0, PI / 2, 0))
    with k.unchunked():  # (the chunky pass made the spokes flush with the wheel's faces: now a clear step proud of them)
        for i in range(3):
            k.box(name + "Spoke", (width + 0.03, 0.05, r * 1.9), (x, y, z), kt.wood, bevel=0, rot=(i * PI / 3, 0, 0))


def nobori(kt, loc, h, cloth, emblem_tex=None, w=0.42):
    """A tall shop banner (nobori) on a bamboo pole in a stone foot: coloured cloth, a picture, no writing."""
    x, y, z = loc
    k.cyl("NoboriPole", 0.022, h, (x, y, z + h / 2), kt.bamboo, verts=6)
    k.box("NoboriFoot", (0.2, 0.2, 0.12), (x, y, z + 0.06), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    k.cyl("NoboriArm", 0.012, w + 0.06, (x + w / 2 + 0.02, y, z + h - 0.04), kt.bamboo, verts=4, rot=(0, PI / 2, 0))
    k.box("NoboriCloth", (w, 0.012, h * 0.62), (x + w / 2 + 0.03, y, z + h - 0.06 - h * 0.31), cloth, bevel=0.004, segments=1)
    if emblem_tex:
        card_front("NoboriPic", emblem_tex, (w * 0.8, w * 0.8), (x + w / 2 + 0.03, y - 0.009, z + h - 0.12 - w * 0.5), back=0.018)


def smoke(name, loc, size=(0.6, 0.9)):
    k.crossed_card(name, "steam_a", size, loc, normal_up=0.2)


def stool(kt, loc):
    x, y, z = loc
    k.cyl("Stool", 0.15, 0.06, (x, y, z + 0.42), kt.light, verts=8)
    for a in range(3):
        ang = a * 2 * PI / 3 + 0.3
        k.box("StoolLeg", (0.04, 0.04, 0.4), (x + 0.09 * math.cos(ang), y + 0.09 * math.sin(ang), z + 0.2), kt.dark, bevel=0, segments=1)


def table(kt, loc, w, d, h=0.75, top=None, cloth=None):
    """A plain trestle table; a cloth over it if given. Returns its top."""
    x, y, z = loc
    k.box("TableTop", (w, d, 0.05), (x, y, z + h - 0.025), top or kt.light, bevel=0.012, segments=1)
    for dx in (-w / 2 + 0.07, w / 2 - 0.07):
        k.box("TableLeg", (0.05, d - 0.08, 0.05), (x + dx, y, z + 0.15), kt.dark, bevel=0, segments=1)
        for dy in (-d / 2 + 0.06, d / 2 - 0.06):
            k.box("TableLeg", (0.05, 0.05, h - 0.05), (x + dx, y + dy, z + (h - 0.05) / 2), kt.dark, bevel=0, segments=1, rot=kt.lean(0.01))
    if cloth:
        k.box("TableCloth", (w + 0.04, d + 0.04, 0.02), (x, y, z + h + 0.008), cloth, bevel=0.006, segments=1)
        k.box("TableDrape", (w + 0.04, 0.02, 0.22), (x, y - d / 2 - 0.02, z + h - 0.1), cloth, bevel=0.004, segments=1)
    return z + h + (0.018 if cloth else 0)


# --- bodies ---------------------------------------------------------------------------------------------------------

def yatai(kt, w=1.7, d=0.9, top=1.95, counter=0.95, roof="boards", roof_mats=None, slab=None, front_shelf=0.26):
    """A wheeled food stall (yatai): a slatted body on two big side wheels, a counter with a front shelf, four posts
    and a little roof. Returns (counter top, roof eave height, front y)."""
    hw, hd = w / 2, d / 2
    k.box("YataiBase", (w, d, 0.06), (0, 0, 0.32), kt.dark, bevel=0.015, segments=1)
    k.slats("Slat", -hw + 0.05, hw - 0.05, 0.35, counter - 0.04, -hd + 0.03, kt.planks, kt.rnd)
    for sx in (-1, 1):
        k.slats("Slat", -hd + 0.06, hd - 0.06, 0.35, counter - 0.04, sx * (hw - 0.03), kt.planks, kt.rnd, face=sx, axis="Y")
        wheel_x(kt, "Wheel", (sx * (hw + 0.07), 0.05, 0.36), 0.36)
    k.box("YataiAxle", (w + 0.24, 0.06, 0.06), (0, 0.05, 0.36), kt.dark, bevel=0, segments=1)
    for x in (-hw + 0.1, hw - 0.1):
        k.box("YataiLeg", (0.06, 0.06, 0.3), (x, hd - 0.1, 0.15), kt.dark, bevel=0, segments=1)
    k.slats("Slat", -hw + 0.05, hw - 0.05, 0.35, counter - 0.04, hd - 0.03, kt.planks, kt.rnd, face=1)
    k.box("YataiCounter", (w + 0.1, d + 0.04, 0.06), (0, 0, counter), kt.light, bevel=0.02, segments=1)
    if front_shelf:
        k.box("YataiShelf", (w - 0.1, front_shelf, 0.05), (0, -hd - front_shelf / 2 + 0.02, counter - 0.06), kt.light, bevel=0.012, segments=1)
        for x in (-hw + 0.15, hw - 0.15):
            k.box("ShelfBracket", (0.04, front_shelf - 0.04, 0.04), (x, -hd - front_shelf / 2 + 0.02, counter - 0.12), kt.dark, bevel=0, segments=1, rot=(0.5, 0, 0))
    for x in (-hw + 0.05, hw - 0.05):
        for y in (-hd + 0.05, hd - 0.05):
            wo.post(kt, x, y, counter, top, size=0.08)
    for y in (-hd + 0.05, hd - 0.05):
        k.box("YataiBeam", (w + 0.06, 0.08, 0.09), (0, y, top - 0.03), kt.dark, bevel=0.015, segments=1)
    if roof == "boards":
        k.board_roof("Roof", w, d, 0.3, (0, 0, top + 0.02), slab or kt.dark, roof_mats or kt.planks, kt.rnd, overhang=0.26, thickness=0.08)
        for x in (-w / 2 - 0.02, w / 2 + 0.02):
            k.prism("Gable", [(-hd, 0.0), (hd, 0.0), (0.0, 0.29)], 0.04, (x, 0, top + 0.02), kt.wood, bevel=0.01)
    elif roof == "straw":
        wo.straw_roof(kt, "Roof", w, d, 0.32, (0, 0, top + 0.02), overhang=0.26, thickness=0.18)
    elif isinstance(roof, tuple):
        awning_roof(kt, w + 0.1, d + 0.1, top, roof, rise=0.26, overhang=0.22)
    return counter + 0.03, top, -hd


def frame(kt, w, d, top=2.05, counter=0.95, roof="boards", roof_mats=None, slab=None, rise=0.45, back_wall=True, gable=None):
    """A market stall (stall_frame's family) with more roofs: "boards" (board_mats / slab colours), "straw", "tiles",
    a tuple of cloth colours (a striped awning) or None. Returns (top, counter, hd)."""
    wo.footing_and_deck(kt, w, d)
    hw, hd = w / 2 - 0.08, d / 2 - 0.08
    for x in (-hw, hw):
        for y in (-hd, hd):
            wo.post(kt, x, y, 0.19, top)
    for y in (-hd, hd):
        k.box("Beam", (w - 0.02, 0.12, 0.13), (0, y, top - 0.04), kt.dark, bevel=0.025, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.12, d - 0.02, 0.12), (x, 0, top - 0.04), kt.dark, bevel=0.025, segments=1)
    k.slats("Slat", -hw + 0.06, hw - 0.06, 0.22, counter - 0.04, -hd, kt.planks, kt.rnd)
    if back_wall:
        k.slats("Slat", -hw + 0.06, hw - 0.06, 0.22, top - 0.12, hd, kt.planks, kt.rnd, face=1)
    for sx in (-1, 1):
        k.slats("Slat", -hd + 0.06, hd - 0.06, 0.22, counter - 0.04, sx * hw, kt.planks, kt.rnd, face=sx, axis="Y")
    k.box("CounterCore", (w - 0.3, 0.5, counter - 0.24), (0, -hd + 0.28, (counter + 0.22) / 2), kt.wood, bevel=0)
    k.box("Counter", (w - 0.14, 0.62, 0.07), (0, -hd + 0.26, counter), kt.light, bevel=0.025, segments=1)
    k.box("CounterLip", (w - 0.12, 0.06, 0.05), (0, -hd - 0.04, counter + 0.05), kt.dark, bevel=0.015, segments=1)
    gm = gable or kt.wood
    if roof == "boards":
        k.board_roof("Roof", w - 0.04, d, rise, (0, 0, top + 0.06), slab or kt.dark, roof_mats or kt.planks, kt.rnd, overhang=0.3)
        for x in (-(w / 2 + 0.02), w / 2 + 0.02):
            k.prism("Gable", [(-d / 2 + 0.02, 0.0), (d / 2 - 0.02, 0.0), (0.0, rise - 0.02)], 0.05, (x, 0, top + 0.06), gm, bevel=0.012)
    elif roof == "tiles":
        k.gable_roof("Roof", w - 0.04, d, rise, (0, 0, top + 0.06), slab or kt.tile, overhang=0.28, rnd=kt.rnd)
        for x in (-(w / 2 + 0.02), w / 2 + 0.02):
            k.prism("Gable", [(-d / 2 + 0.02, 0.0), (d / 2 - 0.02, 0.0), (0.0, rise - 0.02)], 0.05, (x, 0, top + 0.06), gm, bevel=0.012)
    elif roof == "straw":
        wo.straw_roof(kt, "Roof", w - 0.04, d, rise, (0, 0, top + 0.04))
    elif isinstance(roof, tuple):
        awning_roof(kt, w, d, top, roof, rise=rise)
    return top, counter, hd


def awning_roof(kt, w, d, top, colours, rise=0.4, overhang=0.3, valance=True):
    """A striped cloth roof: stripes running down both slopes in alternating colours, a scalloped valance along the
    front and back eaves, a ridge pole."""
    s = math.atan2(rise, d / 2)
    length = (d / 2 + overhang) / math.cos(s)
    span = w + overhang * 2 - 0.2
    n = max(4, int(span / 0.32))
    mats = [M(f"Cloth{i}", c) for i, c in enumerate(colours)]
    ridge = Vector((0, 0, top + 0.06 + rise))
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))
        tilt = -side * s
        for i in range(n):
            x = -span / 2 + span * (i + 0.5) / n
            c = ridge + down * (length / 2)
            k.box("AwningStripe", (span / n + 0.003, length, 0.03), (x, c.y, c.z + (i % 2) * 0.004), mats[i % len(mats)], bevel=0, rot=(tilt, 0, 0))
        eave = ridge + down * length
        if valance:
            for i in range(n):
                x = -span / 2 + span * (i + 0.5) / n
                r = span / n * 0.42
                k.cyl("Valance", r, 0.02, (x, eave.y, eave.z - 0.06 - r * 0.25), mats[(i + 1) % len(mats)], verts=6, rot=(PI / 2, 0, 0))
                k.box("ValanceBand", (span / n + 0.003, 0.022, 0.1), (x, eave.y, eave.z - 0.04), mats[(i + 1) % len(mats)], bevel=0)
    k.cyl("RidgePole", 0.05, span + 0.12, (0, 0, ridge.z + 0.02), kt.bamboo, verts=8, rot=(0, PI / 2, 0))
    return ridge.z


def boards_roof(kt, w, d, top, slab=None, mats=None, rise=0.7, overhang=0.36, gable=None):
    k.board_roof("Roof", w, d, rise, (0, 0, top + 0.04), slab or kt.dark, mats or kt.planks, kt.rnd, overhang=overhang, thickness=0.12)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, rise - 0.02)], 0.06, (x, 0, top + 0.04), gable or kt.plaster, bevel=0.012)
    return top + 0.04 + rise


def tile_roof(kt, w, d, top, mat=None, rise=0.75, overhang=0.34, gable=None):
    k.gable_roof("Roof", w, d, rise, (0, 0, top + 0.04), mat or kt.tile, overhang=overhang, rnd=kt.rnd)
    for x in (-w / 2, w / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, rise - 0.02)], 0.06, (x, 0, top + 0.04), gable or kt.plaster, bevel=0.012)
    return top + 0.04 + rise + 0.2


def shop_counter(kt, w, hd, depth=0.6, z=0.95, inset=0.42):
    """The open shop front's counter (the sweets shop's): a slatted base and a light top. Returns its top."""
    k.box("CounterCore", (w - 0.5, depth - 0.1, z - 0.21), (0, -hd + inset, (z + 0.17) / 2), kt.wood, bevel=0)
    k.slats("Slat", -w / 2 + 0.3, w / 2 - 0.3, 0.22, z - 0.05, -hd + inset - depth / 2 + 0.05, kt.planks, kt.rnd)
    k.box("Counter", (w - 0.36, depth + 0.1, 0.07), (0, -hd + inset, z), kt.light, bevel=0.025, segments=1)
    return z + 0.035


def shelf_wall(kt, w, y, zs, depth=0.3):
    for z in zs:
        k.box("BackShelf", (w, depth, 0.04), (0, y, z), kt.light, bevel=0.01, segments=1)
    for x in (-w / 2 + 0.05, w / 2 - 0.05):
        k.box("ShelfSide", (0.04, depth, zs[-1] - zs[0] + 0.3), (x, y, (zs[0] + zs[-1]) / 2 + 0.1), kt.dark, bevel=0, segments=1)


# === 1. yakitori: skewers over a long charcoal grill, red lanterns ===================================================

def grill(kt, loc, length, depth=0.26, skewers=None):
    """A long clay-and-iron charcoal grill (konro) with glowing coals and skewers of chicken and leek across it."""
    x, y, z = loc
    k.box("Konro", (length, depth, 0.15), (x, y, z + 0.075), M("Clay", (0.66, 0.44, 0.32)), bevel=0.02, segments=1)
    k.box("KonroRim", (length + 0.02, depth + 0.02, 0.025), (x, y, z + 0.16), kt.iron, bevel=0.006, segments=1)
    k.box("Coals", (length - 0.08, depth - 0.08, 0.02), (x, y, z + 0.155), M("Coals", (0.98, 0.46, 0.22), glow=True), bevel=0)
    meat = (M("Yakitori", (0.66, 0.38, 0.20)), M("YakitoriDark", (0.50, 0.28, 0.16)), M("Negi", (0.80, 0.86, 0.56)))
    n = skewers or int(length / (0.12 if length < 2 else 0.15))
    for i in range(n):
        sx = x - length / 2 + 0.07 + i * (length - 0.14) / max(1, n - 1)
        k.cyl("Skewer", 0.006, depth + 0.16, (sx, y - 0.04, z + 0.19), kt.light, verts=4, rot=(PI / 2, 0, 0))
        for j in range(3):
            k.box("Chunk", (0.05, 0.05, 0.045), (sx, y - 0.08 + j * 0.065, z + 0.195), meat[2] if j == 1 else meat[(i + j) % 2], bevel=0,
                  rot=(0, 0, kt.rnd.uniform(-0.3, 0.3)))
    smoke("GrillSmoke", (x, y, z + 0.2), (min(0.9, length * 0.5), 0.9))


def charcoal_sacks(kt, loc, n=2):
    x, y, z = loc
    for i in range(n):
        k.blob("CharcoalSack", (0.34, 0.26, 0.4), (x + i * 0.3, y + (i % 2) * 0.1, z + 0.2), M("StrawSack", (0.74, 0.64, 0.44)), subdiv=1, rot=(0, 0, 0.3 * i))
        k.box("Charcoal", (0.2, 0.14, 0.06), (x + i * 0.3, y + (i % 2) * 0.1, z + 0.42), M("CharcoalBlack", (0.24, 0.22, 0.22)), bevel=0, segments=1)


def stall_yakitori_lv1():
    """Yakitori lv1: a wheeled yatai with a dark board roof, a long charcoal grill of skewers on the counter, smoke,
    one big red lantern, a short red noren, two stools."""
    k.reset()
    kt = wo.Kit(101)
    cz, top, fy = yatai(kt, w=1.7, d=0.9, slab=kt.charred, roof_mats=k.tones("Charred", (0.50, 0.38, 0.28), grain=True))
    grill(kt, (0, fy + 0.2, cz), 1.3)
    wo.noren(kt, (0, fy - 0.02, top - 0.04), 1.5, 0.3, "noren_red")
    red_lantern(kt, "BigRed", (0.98, fy - 0.12, top - 0.75), s=1.0, cord=0.3)
    k.box("LanternArm", (0.3, 0.05, 0.05), (0.88, fy - 0.1, top - 0.03), kt.dark, bevel=0, segments=1)
    wo.sign(kt, (-0.93, fy + 0.25, 1.35), "stall_sign_yakitori", (0.3, 0.3))
    k.box("SignArm", (0.05, 0.05, 0.6), (-0.93, fy + 0.3, 1.15), kt.dark, bevel=0, segments=1)
    for x in (-0.45, 0.4):
        stool(kt, (x, fy - 0.55, 0))
    charcoal_sacks(kt, (-1.15, 0.35, 0), 1)
    return "stall_yakitori_lv1"


def stall_yakitori_lv2():
    """Yakitori lv2: a stall with a charred board roof, the grill now the whole counter, three red lanterns along the
    eave, a red noren and banner, stools and charcoal sacks."""
    k.reset()
    kt = wo.Kit(102)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", slab=kt.charred, roof_mats=k.tones("Charred", (0.50, 0.38, 0.28), grain=True))
    grill(kt, (0, -hd + 0.26, counter + 0.035), 2.2)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.4, 0.4, "noren_red")
    for x in (-1.0, 0.0, 1.0):
        red_lantern(kt, "EaveRed", (x, -hd - 0.36, top - 0.72), s=0.9, cord=0.28)
    wo.sign(kt, (1.48, -hd - 0.05, 1.45), "stall_sign_yakitori", (0.4, 0.4))
    nobori(kt, (-1.75, -0.7, 0), 2.3, M("BannerRed", (0.80, 0.24, 0.20)), "stall_sign_yakitori")
    for x in (-0.9, 0.0, 0.9):
        stool(kt, (x, -hd - 0.6, 0))
    charcoal_sacks(kt, (1.6, 0.3, 0), 2)
    return "stall_yakitori_lv2"


def lantern_wall(kt, x0, x1, y, z0, z1, cols, rows, s=0.8):
    """A wall of red lanterns: a dark frame of rails with red chōchin hanging in rows (the izakaya's front)."""
    for x in (x0, x1):
        wo.post(kt, x, y, 0.0, z1 + 0.1, size=0.09)
    step_z = (z1 - z0) / rows
    for r in range(rows):
        zr = z1 - r * step_z
        k.box("LanternRail", (x1 - x0 + 0.1, 0.06, 0.05), ((x0 + x1) / 2, y, zr), kt.dark, bevel=0, segments=1)
        for c in range(cols):
            x = x0 + (x1 - x0) * (c + 0.5) / cols
            chochin(kt, "WallRed", (x, y, zr - 0.025 - 0.58 * s), s=s, paper=M("LanternRed", (0.90, 0.30, 0.24), glow=True),
                    cord=0.0, tall=1.45, verts=6, bottom_cap=False)


def stall_yakitori_lv3():
    """Yakitori lv3: a little izakaya with a grey tiled roof, the long grill counter under a red noren and a giant red
    lantern, and a wall of red lanterns either side of its front."""
    k.reset()
    kt = wo.Kit(103)
    w, d = 3.6, 2.8
    top = wo.shop_box(kt, w, d, 2.05)
    tile_roof(kt, w, d, top, mat=M("TileGrey", (0.40, 0.42, 0.46)), rise=0.75, gable=kt.charred)
    hd = d / 2 - 0.06
    cz = shop_counter(kt, w, hd)
    grill(kt, (0, -hd + 0.42, cz), 2.6)
    wo.noren(kt, (0, -d / 2, top - 0.12), 2.2, 0.42, "noren_red")
    red_lantern(kt, "GiantRed", (0, -d / 2 - 0.42, top - 1.0), s=1.6, cord=0.12)
    k.box("LanternArm", (0.06, 0.4, 0.06), (0, -d / 2 - 0.2, top - 0.02), kt.dark, bevel=0, segments=1)
    for sx in (-1, 1):
        lantern_wall(kt, sx * (w / 2 + 0.12), sx * (w / 2 - 0.9), -d / 2 - 0.62, 0.7, 2.25, 3, 3, s=0.62)
    shelf_wall(kt, w - 0.6, hd - 0.2, (1.25, 1.65))
    for i in range(4):
        k.lathe("SakeBottle", [(0, 0), (0.06, 0), (0.07, 0.1), (0.03, 0.18), (0.025, 0.24), (0, 0.24)], (-1.05 + i * 0.7, hd - 0.2, 1.67),
                M("Tokkuri", (0.94, 0.92, 0.86)), verts=6)
    for x in (-0.8, 0.0, 0.8):
        stool(kt, (x, -d / 2 - 0.35, 0))
    charcoal_sacks(kt, (w / 2 + 0.35, 0.6, 0), 2)
    return "stall_yakitori_lv3"


# === 2. takoyaki: the dimpled griddle with balls, the octopus ======================================================

def griddle(kt, loc, cols, rows, yaw=0.0):
    """The takoyaki griddle: a dark iron plate on a burner, rows of golden balls in their dimples, sauce and flakes."""
    x, y, z = loc
    p = 0.075
    gw, gd = cols * p + 0.08, rows * p + 0.08
    k.box("Burner", (gw - 0.04, gd - 0.04, 0.1), (x, y, z + 0.05), kt.iron, bevel=0.01, segments=1)
    k.box("BurnerGlow", (gw - 0.08, 0.01, 0.04), (x, y - gd / 2 + 0.015, z + 0.04), M("Coals", (0.98, 0.46, 0.22), glow=True), bevel=0)
    k.box("Griddle", (gw, gd, 0.04), (x, y, z + 0.12), M("IronPlate", (0.24, 0.22, 0.22)), bevel=0.008, segments=1)
    ball = M("Takoyaki", (0.86, 0.60, 0.30))
    sauce = M("Sauce", (0.42, 0.24, 0.16))
    for c in range(cols):
        for r in range(rows):
            bx, by = x - gw / 2 + 0.04 + p * (c + 0.5), y - gd / 2 + 0.04 + p * (r + 0.5)
            sphere("Ball", 0.033, (bx, by, z + 0.155), ball, seg=6, rings=4)
            if (c + r) % 2 == 0:
                k.box("SauceDab", (0.035, 0.03, 0.008), (bx, by, z + 0.188), sauce, bevel=0)


def boats_stack(kt, loc, n=4):
    """A stack of little wooden boat trays (funa) for the takoyaki."""
    x, y, z = loc
    for i in range(n):
        k.box("Funa", (0.2, 0.12, 0.03), (x, y, z + 0.015 + i * 0.03), kt.pale[i % 3], bevel=0, rot=(0, 0, 0.05 * i))


def octopus3d(kt, loc, s=1.0, yaw=0.0):
    """A big cute octopus (the takoyaki shop's mascot): a round head with a twisted headband, painted-style eyes and
    blushing cheeks, a pursed little mouth, six curling legs."""
    x, y, z = loc
    body = M("Tako", TAKO)
    R = 0.42 * s
    cz = z + 0.42 * s
    sphere("TakoHead", R, (x, y, cz + 0.12 * s), body, seg=14, rings=9, scale=(1.0, 0.95, 1.08))
    wo.torus("Hachimaki", R * 0.99, 0.045 * s, (x, y, cz + 0.24 * s), M("Hachimaki", (0.98, 0.95, 0.88)), seg=16, minor_seg=6, rot=(0.12, 0, 0))
    k.box("HachimakiKnot", (0.12 * s, 0.08 * s, 0.1 * s), (x + R * 0.7, y + R * 0.55, cz + 0.28 * s), M("Hachimaki", (0.98, 0.95, 0.88)), bevel=0.02, rot=(0, 0.6, 0.6))
    eye = M("TakoEye", (0.24, 0.16, 0.16))
    fy = y - R * 0.93
    for sx in (-1, 1):
        sphere("TakoEye", 0.055 * s, (x + sx * 0.15 * s, fy + 0.02 * s, cz + 0.08 * s), eye, seg=8, rings=5, scale=(0.9, 0.5, 1.2))
        sphere("TakoShine", 0.016 * s, (x + sx * 0.15 * s - 0.015 * s, fy - 0.008 * s, cz + 0.11 * s), M("Shine", (1.0, 0.98, 0.94)), seg=6, rings=4)
        sphere("TakoCheek", 0.07 * s, (x + sx * 0.25 * s, fy + 0.09 * s, cz - 0.04 * s), M("TakoBlush", (0.98, 0.62, 0.58)), seg=8, rings=4, scale=(1.0, 0.35, 0.6))
    wo.torus("TakoMouth", 0.045 * s, 0.02 * s, (x, fy - 0.0 * s, cz - 0.06 * s), M("TakoLip", (0.84, 0.30, 0.26)), rot=(PI / 2, 0, 0), seg=10, minor_seg=5)
    for i in range(6):
        a = yaw - PI / 2 + (i - 2.5) * 0.62
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((x, y, cz - 0.18 * s))
        pts = [base + d * 0.15 * s, base + d * 0.32 * s + Vector((0, 0, -0.2 * s)), base + d * 0.52 * s + Vector((0, 0, -0.24 * s)),
               base + d * 0.68 * s + Vector((0, 0, -0.16 * s)), base + d * 0.74 * s + Vector((0, 0, -0.04 * s)), base + d * 0.68 * s + Vector((0, 0, 0.04 * s))]
        tube("TakoLeg", pts, [0.12 * s, 0.1 * s, 0.08 * s, 0.06 * s, 0.045 * s, 0.03 * s], body, sides=7)


def stall_takoyaki_lv1():
    """Takoyaki lv1: a yatai under an orange-and-cream striped awning, one griddle of golden balls, the octopus
    emblem on its front, boat trays, a lantern."""
    k.reset()
    kt = wo.Kit(201)
    cz, top, fy = yatai(kt, w=1.6, d=0.9, roof=(ORANGE, CREAM))
    griddle(kt, (-0.2, fy + 0.3, cz), 5, 3)
    boats_stack(kt, (0.45, fy + 0.25, cz))
    k.box("SauceJar", (0.1, 0.1, 0.14), (0.62, fy + 0.45, cz + 0.07), M("Lacquer", (0.62, 0.22, 0.18)), bevel=0.012, segments=1)
    card_front("Emblem", "emblem_octopus", (0.46, 0.46), (0, fy - 0.04, 0.62), back=False)
    chochin(kt, "Lantern", (0.86, fy - 0.15, top - 0.6), s=0.85, paper=M("LanternOrange", (0.98, 0.62, 0.30), glow=True), cord=0.2)
    k.box("LanternArm", (0.26, 0.05, 0.05), (0.78, fy - 0.12, top - 0.02), kt.dark, bevel=0, segments=1)
    stool(kt, (-0.4, fy - 0.55, 0))
    k.box("Crate", (0.42, 0.32, 0.26), (-1.1, 0.2, 0.13), kt.pale[1], bevel=0.02, segments=1)
    return "stall_takoyaki_lv1"


def stall_takoyaki_lv2():
    """Takoyaki lv2: a stall under the striped awning, two griddles, a big octopus plaque over the front, orange
    lanterns on a string, a banner and benches."""
    k.reset()
    kt = wo.Kit(202)
    top, counter, hd = frame(kt, 2.8, 1.8, roof=(ORANGE, CREAM), rise=0.42)
    griddle(kt, (-0.6, -hd + 0.28, counter + 0.035), 6, 3)
    griddle(kt, (0.35, -hd + 0.28, counter + 0.035), 6, 3)
    boats_stack(kt, (1.05, -hd + 0.3, counter + 0.035), 5)
    k.box("PlaqueBoard", (0.06, 0.06, 0.5), (0, -hd - 0.02, top + 0.2), kt.dark, bevel=0, segments=1)
    k.cyl("PlaqueDisc", 0.42, 0.06, (0, -hd - 0.1, top + 0.5), M("PlaqueRim", ORANGE), verts=20, rot=(PI / 2, 0, 0))
    card_front("Emblem", "emblem_octopus", (0.8, 0.8), (0, -hd - 0.135, top + 0.5), back=0.07)
    lantern_string(kt, (-1.4, -hd - 0.3, top - 0.05), (1.4, -hd - 0.3, top - 0.05), 5, s=0.9, paper=M("LanternOrange", (0.98, 0.62, 0.30), glow=True))
    nobori(kt, (1.72, -0.8, 0), 2.3, M("BannerOrange", ORANGE), "emblem_octopus")
    wo.felt_bench(kt, (-1.0, -hd - 0.85, 0), length=1.1)
    k.box("Crate", (0.42, 0.32, 0.26), (-1.7, 0.3, 0.13), kt.pale[1], bevel=0.02, segments=1)
    return "stall_takoyaki_lv2"


def stall_takoyaki_lv3():
    """Takoyaki lv3: a grand stall under a wide striped awning with three griddles, a giant octopus sitting on the
    roof, strings of orange lanterns, two big lanterns, banners and benches."""
    k.reset()
    kt = wo.Kit(203)
    w, d = 3.8, 2.6
    top, counter, hd = frame(kt, w, d, top=2.15, roof=(ORANGE, CREAM), rise=0.5)
    for i, x in enumerate((-1.15, -0.05, 1.05)):
        griddle(kt, (x, -hd + 0.28, counter + 0.035), 6, 3)
    shelf_wall(kt, w - 0.6, hd - 0.25, (1.3,))
    for i in range(6):
        boats_stack(kt, (-1.25 + i * 0.5, hd - 0.25, 1.32), 3)
    octopus3d(kt, (0, 0.0, top + 0.06 + 0.5 - 0.06), s=1.35)
    orange = M("LanternOrange", (0.98, 0.62, 0.30), glow=True)
    lantern_string(kt, (-w / 2 - 0.2, -hd - 0.42, top - 0.04), (w / 2 + 0.2, -hd - 0.42, top - 0.04), 7, s=0.9, paper=[orange, kt.paper_white])
    for sx in (-1, 1):
        chochin(kt, "BigLantern", (sx * (w / 2 - 0.05), -hd - 0.3, top - 1.1), s=1.3, paper=orange, cord=0.35, tall=1.2)
        nobori(kt, (sx * (w / 2 + 0.2) - 0.2, -hd - 0.55, 0), 2.5, M("BannerOrange", ORANGE), "emblem_octopus")
    card_front("Emblem", "emblem_octopus", (0.6, 0.6), (0, -hd - 0.08, 0.58), back=False)
    for x in (-1.0, 1.0):
        wo.felt_bench(kt, (x, -hd - 1.05, 0), length=1.2)
    return "stall_takoyaki_lv3"


# === 3. sushi: a counter with a fish display, a wave noren; lv3 a big carved wooden fish ===========================

def fish(kt, loc, length, colour, yaw=0.0):
    """A whole fish lying on its side (on ice): a long body, a diamond tail, a dark eye."""
    x, y, z = loc
    ca, sa = math.cos(yaw), math.sin(yaw)
    m = M("Fish" + str(colour[0])[:4], colour)
    sphere("FishBody", length * 0.5, (x, y, z + length * 0.05), m, seg=8, rings=5, scale=(1.0, 0.26, 0.11))
    obj = bpy.context.active_object
    obj.rotation_euler = (0, 0, yaw)
    tx, ty = x + ca * length * 0.55, y + sa * length * 0.55
    k.box("FishTail", (length * 0.2, length * 0.2, 0.012), (tx, ty, z + length * 0.05), m, bevel=0, rot=(0, 0, yaw + PI / 4))
    ex, ey = x - ca * length * 0.36, y - sa * length * 0.36
    k.cyl("FishEye", length * 0.03, 0.01, (ex, ey, z + length * 0.1), M("FishEye", (0.16, 0.14, 0.16)), verts=6)


def fish_tray(kt, loc, w, d, n=3):
    """A shallow wooden tray of crushed ice with whole fish, a block of tuna and a few nigiri."""
    x, y, z = loc
    k.box("FishTray", (w, d, 0.06), (x, y, z + 0.03), kt.pale[0], bevel=0.012, segments=1)
    k.box("Ice", (w - 0.06, d - 0.06, 0.03), (x, y, z + 0.06), M("Ice", (0.86, 0.94, 0.96)), bevel=0.01, segments=1)
    cols = ((0.66, 0.74, 0.82), (0.94, 0.58, 0.54), (0.62, 0.70, 0.76))
    for i in range(n):
        fish(kt, (x - w / 2 + (i + 0.5) * w / n, y + 0.02 * (i % 2), z + 0.075), min(0.38, d * 0.9), cols[i % 3], yaw=PI / 2 + 0.15 * (i - 1))


def nigiri_row(kt, loc, n=4):
    x, y, z = loc
    k.box("Geta", (0.08 * n + 0.08, 0.16, 0.04), (x, y, z + 0.02), kt.light, bevel=0.008, segments=1)
    tops = (M("Salmon", (0.96, 0.56, 0.38)), M("Tuna", (0.82, 0.24, 0.26)), M("Tamago", (0.98, 0.84, 0.40)), M("Ebi", (0.98, 0.66, 0.52)))
    rice = M("Rice", (0.98, 0.96, 0.92))
    for i in range(n):
        xx = x - 0.04 * n + 0.04 + i * 0.08
        k.box("Rice", (0.045, 0.08, 0.035), (xx, y, z + 0.058), rice, bevel=0.012, segments=1)
        k.box("Topping", (0.055, 0.095, 0.014), (xx, y, z + 0.082), tops[i % 4], bevel=0.005, segments=1)


def wooden_fish(kt, loc, length):
    """The sushi shop's big carved wooden fish sign: a sea bream cut out of thick pale wood, carved scales, a dark
    eye, fins and a red-painted tail edge."""
    x, y, z = loc
    L = length
    outline = [(-0.5, 0.0), (-0.44, 0.1), (-0.3, 0.18), (-0.1, 0.22), (0.1, 0.2), (0.28, 0.12), (0.36, 0.04), (0.5, 0.18), (0.47, 0.0),
               (0.5, -0.17), (0.36, -0.04), (0.28, -0.1), (0.1, -0.16), (-0.1, -0.16), (-0.3, -0.12), (-0.44, -0.06)]
    wood = M("CarvedWood", (0.92, 0.76, 0.52), grain=True)
    plate("WoodFish", [(u * L, v * L) for u, v in outline], 0.12 * L / 1.6, (x, y, z), wood, bevel=0.02)
    fin = M("CarvedWoodDark", (0.76, 0.56, 0.36), grain=True)
    plate("WoodFin", [(u * L, v * L) for u, v in ((-0.16, 0.2), (0.0, 0.3), (0.16, 0.28), (0.12, 0.18))], 0.04, (x, y, z), fin, bevel=0.01)
    plate("WoodTailEdge", [(u * L, v * L) for u, v in ((0.43, 0.12), (0.5, 0.18), (0.47, 0.0), (0.5, -0.17), (0.43, -0.1))], 0.12 * L / 1.6 + 0.012, (x, y, z),
          M("TailRed", (0.80, 0.30, 0.24)), bevel=0.005)
    for side in (-1, 1):
        fy = y + side * (0.06 * L / 1.6 + 0.006)
        k.cyl("WoodFishEye", 0.035 * L, 0.012, (x - 0.38 * L, fy, z + 0.05 * L), M("FishEye", (0.16, 0.14, 0.16)), verts=10, rot=(PI / 2, 0, 0))
        k.cyl("WoodFishEyeRing", 0.05 * L, 0.008, (x - 0.38 * L, fy, z + 0.05 * L), M("Gold", GOLD), verts=10, rot=(PI / 2, 0, 0))
        k.box("WoodGill", (0.014 * L, 0.012, 0.26 * L), (x - 0.28 * L, fy, z + 0.02 * L), fin, bevel=0, rot=(0, 0.2, 0))
        for i in range(3):
            for j in range(2):
                k.box("WoodScale", (0.012 * L, 0.012, 0.06 * L), (x - 0.15 * L + i * 0.12 * L, fy, z + (j - 0.5) * 0.12 * L), fin, bevel=0, rot=(0, 0.5, 0))


def sushi_kit(seed):
    kt = wo.Kit(seed)
    kt.planks = k.tones("Hinoki", CYPRESS, spread=0.08, grain=True)
    kt.wood = M("HinokiWood", (0.90, 0.76, 0.56), grain=True)
    return kt


def stall_sushi_lv1():
    """Sushi lv1: a hand cart with a tray of fish on ice under an indigo cloth canopy, the wave noren across its
    front, a white lantern and a water bucket."""
    k.reset()
    kt = sushi_kit(301)
    top = wo.cart(kt, length=1.4, depth=0.75)
    fish_tray(kt, (-0.15, 0.0, top), 0.9, 0.5, 3)
    nigiri_row(kt, (0.48, -0.15, top), 3)
    wo.canopy(kt, 1.8, 1.2, 1.9, [(-0.72, -0.46), (-0.72, 0.46), (0.62, -0.46), (0.62, 0.46)], cloth_colour=INDIGO)
    wo.noren(kt, (-0.05, -0.62, 1.86), 1.5, 0.3, "noren_wave")
    chochin(kt, "Lantern", (0.62, -0.52, 1.2), s=0.8, paper=kt.paper_white, cord=0.42)
    k.cyl("Bucket", 0.17, 0.3, (-1.0, -0.35, 0.15), kt.pale[1], verts=10, r2=0.19)
    k.cyl("BucketWater", 0.17, 0.02, (-1.0, -0.35, 0.305), M("Water", WATER), verts=10)
    k.cyl("BucketHoop", 0.185, 0.03, (-1.0, -0.35, 0.22), kt.dark, verts=10)
    return "stall_sushi_lv1"


def stall_sushi_lv2():
    """Sushi lv2: a pale cypress stall with a counter-long fish display on ice, nigiri on wooden boards, the wave noren,
    three white lanterns and an indigo banner with the fish sign."""
    k.reset()
    kt = sushi_kit(302)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("HinokiRoof", (0.80, 0.66, 0.48), grain=True), slab=kt.dark)
    fish_tray(kt, (-0.45, -hd + 0.28, counter + 0.035), 1.5, 0.46, 4)
    nigiri_row(kt, (0.8, -hd + 0.22, counter + 0.035), 4)
    nigiri_row(kt, (0.8, -hd + 0.42, counter + 0.035), 3)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.4, 0.46, "noren_wave")
    for x in (-1.0, 0.0, 1.0):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=kt.paper_white, cord=0.26)
    k.box("FishBeam", (0.07, 0.5, 0.07), (0.95, -hd - 0.22, top - 0.17), kt.dark, bevel=0, segments=1)
    wooden_fish(kt, (0.95, -hd - 0.42, top - 0.52), 1.0)
    wo.rope("FishCord", (0.95, -hd - 0.42, top - 0.2), (0.95, -hd - 0.42, top - 0.3), r=0.012)
    nobori(kt, (-1.75, -0.75, 0), 2.3, M("BannerIndigo", INDIGO), "stall_sign_sushi")
    for x in (1.65, 1.85):
        k.cyl("Bucket", 0.17, 0.3, (x, 0.3 + (x - 1.65), 0.15), kt.pale[1], verts=10, r2=0.19)
        k.cyl("BucketHoop", 0.185, 0.03, (x, 0.3 + (x - 1.65), 0.22), kt.dark, verts=10)
    return "stall_sushi_lv2"


def stall_sushi_lv3():
    """Sushi lv3: a pale cypress shop with a blue-grey tiled roof, a long counter with fish on ice and nigiri, the wave
    noren, white lanterns, and a big carved wooden fish sign hanging over the front."""
    k.reset()
    kt = sushi_kit(303)
    w, d = 3.6, 2.8
    top = wo.shop_box(kt, w, d, 2.05)
    tile_roof(kt, w, d, top, mat=M("TileBlue", (0.40, 0.50, 0.62)), rise=0.72)
    hd = d / 2 - 0.06
    cz = shop_counter(kt, w, hd)
    fish_tray(kt, (-0.6, -hd + 0.42, cz), 1.6, 0.5, 4)
    nigiri_row(kt, (0.85, -hd + 0.32, cz), 5)
    nigiri_row(kt, (0.85, -hd + 0.55, cz), 4)
    wo.noren(kt, (0, -d / 2, top - 0.12), 2.6, 0.46, "noren_wave")
    k.box("FishBeam", (2.4, 0.08, 0.08), (0, -d / 2 - 0.42, top + 0.25), kt.dark, bevel=0, segments=1)
    for x in (-1.1, 1.1):
        k.box("FishBracket", (0.07, 0.46, 0.07), (x, -d / 2 - 0.2, top + 0.25), kt.dark, bevel=0, segments=1)
    wooden_fish(kt, (0, -d / 2 - 0.42, top - 0.32), 1.9)
    for x in (-0.6, 0.6):
        wo.rope("FishCord", (x, -d / 2 - 0.42, top + 0.22), (x, -d / 2 - 0.42, top - 0.14), r=0.012)
    for x in (-w / 2 + 0.15, w / 2 - 0.15):
        chochin(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.7), s=0.95, paper=kt.paper_white, cord=0.25)
    shelf_wall(kt, w - 0.6, hd - 0.2, (1.3,))
    for i in range(5):
        k.lathe("Plate", [(0, 0), (0.12, 0), (0.14, 0.03), (0, 0.03)], (-1.1 + i * 0.55, hd - 0.2, 1.32), M("PlateBlue", (0.42, 0.54, 0.74)), verts=10)
    nobori(kt, (-w / 2 - 0.45, -d / 2 - 0.3, 0), 2.5, M("BannerIndigo", INDIGO), "stall_sign_sushi")
    for x in (w / 2 + 0.3, w / 2 + 0.55):
        k.cyl("Bucket", 0.17, 0.3, (x, -0.2 + (x - w / 2) * 0.8, 0.15), kt.pale[1], verts=10, r2=0.19)
        k.cyl("BucketHoop", 0.185, 0.03, (x, -0.2 + (x - w / 2) * 0.8, 0.22), kt.dark, verts=10)
    wo.felt_bench(kt, (0, -d / 2 - 1.0, 0), length=1.4)
    return "stall_sushi_lv3"


# === 4. oden: a steaming square pot, a red lantern; lv3 a covered counter with a curtain of noren ===================

def oden_pot(kt, loc, size, sections=2):
    """A square copper oden pot in sections of golden broth: triangles of konnyaku, eggs, daikon rounds, fish cakes,
    skewers, steam rising."""
    x, y, z = loc
    k.box("OdenStove", (size + 0.04, size + 0.04, 0.1), (x, y, z + 0.05), kt.iron, bevel=0.012, segments=1)
    k.box("OdenPot", (size, size, 0.16), (x, y, z + 0.18), M("Copper", (0.78, 0.46, 0.30)), bevel=0.015, segments=1)
    k.box("Broth", (size - 0.04, size - 0.04, 0.02), (x, y, z + 0.25), M("Broth", (0.88, 0.66, 0.34)), bevel=0)
    for i in range(1, sections):
        f = -size / 2 + size * i / sections
        k.box("Divider", (0.015, size - 0.03, 0.03), (x + f, y, z + 0.255), M("Copper", (0.78, 0.46, 0.30)), bevel=0)
        k.box("Divider", (size - 0.03, 0.015, 0.03), (x, y + f, z + 0.255), M("Copper", (0.78, 0.46, 0.30)), bevel=0)
    egg, daikon = M("Egg", (0.92, 0.80, 0.60)), M("Daikon", (0.94, 0.86, 0.66))
    konnyaku, cake = M("Konnyaku", (0.56, 0.52, 0.52)), M("FishCake", (0.86, 0.68, 0.48))
    cell = size / sections
    for i in range(sections):
        for j in range(sections):
            cx, cy = x - size / 2 + cell * (i + 0.5), y - size / 2 + cell * (j + 0.5)
            kind = (i + j * 2) % 4
            for n in range(2):
                ox, oy = (n - 0.5) * cell * 0.4, (n - 0.5) * cell * 0.2
                if kind == 0:
                    sphere("Egg", 0.035, (cx + ox, cy + oy, z + 0.27), egg, seg=6, rings=4, scale=(1, 1, 1.2))
                elif kind == 1:
                    k.cyl("Daikon", 0.045, 0.035, (cx + ox, cy + oy, z + 0.27), daikon, verts=8)
                elif kind == 2:
                    k.prism("Konnyaku", [(-0.04, 0), (0.04, 0), (0, 0.06)], 0.025, (cx + ox, cy + oy, z + 0.25), konnyaku, bevel=0)
                else:
                    k.cyl("Chikuwa", 0.025, 0.1, (cx + ox, cy + oy, z + 0.27), cake, verts=6, rot=(0, PI / 2, 0.3))
            k.cyl("OdenSkewer", 0.005, 0.24, (cx + cell * 0.25, cy, z + 0.34), kt.light, verts=4, rot=(0.3, 0, 0))
    smoke("OdenSteam", (x, y, z + 0.27), (size * 1.2, 0.9))


def steam_vent(kt, loc, w):
    """A little raised vent on the ridge (a kemuridashi) with the pot's steam rising out of it, seen from afar."""
    x, y, z = loc
    for sx in (-1, 1):
        k.box("VentPost", (0.06, 0.06, 0.26), (x + sx * w / 2, y, z + 0.13), kt.dark, bevel=0, segments=1)
    k.box("VentCap", (w + 0.2, 0.5, 0.06), (x, y, z + 0.28), kt.straw[0], bevel=0.02, segments=1, rot=(0, 0, 0))
    k.box("VentRidge", (w + 0.24, 0.12, 0.08), (x, y, z + 0.34), M("StrawDark", wo.STRAW_DARK), bevel=0.02, segments=1)
    smoke("VentSteam", (x - w * 0.2, y, z + 0.36), (0.7, 1.0))
    smoke("VentSteam2", (x + w * 0.25, y, z + 0.36), (0.6, 0.8))


def oden_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_oden_lv1():
    """Oden lv1: a little yatai with a thick straw roof, a square steaming pot, one long red lantern, a short white
    noren and stools."""
    k.reset()
    kt = oden_kit(401)
    cz, top, fy = yatai(kt, w=1.6, d=0.95, roof="straw")
    oden_pot(kt, (-0.1, fy + 0.4, cz), 0.5)
    wo.noren(kt, (0, fy - 0.02, top - 0.04), 1.4, 0.3, "noren_white")
    red_lantern(kt, "BigRed", (-0.95, fy - 0.08, top - 0.85), s=1.15, cord=0.3)
    k.box("LanternArm", (0.3, 0.05, 0.05), (-0.85, fy - 0.06, top - 0.03), kt.dark, bevel=0, segments=1)
    k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.025, 0.15), (0.02, 0.2), (0, 0.2)], (0.5, fy + 0.25, cz), M("Tokkuri", (0.94, 0.92, 0.86)), verts=8)
    for x in (-0.5, 0.35):
        stool(kt, (x, fy - 0.55, 0))
    return "stall_oden_lv1"


def stall_oden_lv2():
    """Oden lv2: a straw-roofed stall, a big sectioned pot and a small one steaming on the counter, two long red
    lanterns at the front corners, the white noren and a bench of stools."""
    k.reset()
    kt = oden_kit(402)
    top, counter, hd = frame(kt, 2.8, 1.9, roof="straw", rise=0.5)
    oden_pot(kt, (-0.35, -hd + 0.32, counter + 0.035), 0.62, sections=2)
    oden_pot(kt, (0.65, -hd + 0.3, counter + 0.035), 0.42, sections=1)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.4, 0.5, "noren_white")
    for sx in (-1, 1):
        red_lantern(kt, "BigRed", (sx * 1.45, -hd - 0.3, top - 0.95), s=1.2, cord=0.3)
    for x in (-0.9, 0.0, 0.9):
        stool(kt, (x, -hd - 0.6, 0))
    for i in range(4):
        k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.025, 0.15), (0.02, 0.2), (0, 0.2)], (-1.1 + i * 0.12, -hd + 0.5, counter + 0.035),
                M("Tokkuri", (0.94, 0.92, 0.86)), verts=8)
    k.cyl("Barrel", 0.22, 0.5, (1.7, 0.2, 0.25), kt.wood, verts=12)
    steam_vent(kt, (0, 0, top + 0.04 + 0.5 + 0.06), 0.6)
    return "stall_oden_lv2"


def stall_oden_lv3():
    """Oden lv3: a cozy covered counter, a deep straw roof over a U of counters around the cook's steaming pots, a
    curtain of white noren hanging all round the eaves, long red lanterns at every corner, stools on three sides."""
    k.reset()
    kt = oden_kit(403)
    w, d, top, counter = 3.6, 2.8, 2.15, 0.92
    wo.footing_and_deck(kt, w, d)
    hw, hd = w / 2 - 0.1, d / 2 - 0.1
    for x in (-hw, 0, hw):
        for y in (-hd, hd):
            if x == 0 and y == hd:
                continue
            wo.post(kt, x, y, 0.19, top, size=0.13)
    for y in (-hd, hd):
        k.box("Beam", (w, 0.14, 0.15), (0, y, top - 0.04), kt.dark, bevel=0.025, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.14, d, 0.15), (x, 0, top - 0.04), kt.dark, bevel=0.025, segments=1)
    wo.straw_roof(kt, "Roof", w, d, 0.7, (0, 0, top + 0.04), overhang=0.42, thickness=0.26)
    # the U of counters: front and both sides, the cook's island inside
    ci = 0.55
    k.box("CounterFront", (w - 0.5, 0.5, counter - 0.2), (0, -hd + ci, (counter + 0.2) / 2), kt.wood, bevel=0)
    k.box("CounterFrontTop", (w - 0.36, 0.6, 0.07), (0, -hd + ci, counter), kt.light, bevel=0.02, segments=1)
    k.slats("Slat", -hw + 0.3, hw - 0.3, 0.22, counter - 0.05, -hd + ci - 0.25, kt.planks, kt.rnd)
    for sx in (-1, 1):
        k.box("CounterSide", (0.5, d - 1.2, counter - 0.2), (sx * (hw - ci + 0.1), 0.15, (counter + 0.2) / 2), kt.wood, bevel=0)
        k.box("CounterSideTop", (0.6, d - 1.1, 0.07), (sx * (hw - ci + 0.1), 0.15, counter), kt.light, bevel=0.02, segments=1)
        k.slats("Slat", -d / 2 + 0.75, d / 2 - 0.45, 0.22, counter - 0.05, sx * (hw - ci + 0.1 + sx * 0.25), kt.planks, kt.rnd, face=sx, axis="Y")
    oden_pot(kt, (-0.45, -hd + ci, counter + 0.035), 0.66, sections=2)
    oden_pot(kt, (0.55, -hd + ci, counter + 0.035), 0.5, sections=2)
    shelf_wall(kt, w - 0.8, hd - 0.15, (1.2, 1.6))
    for i in range(7):
        k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.025, 0.15), (0.02, 0.2), (0, 0.2)], (-1.2 + i * 0.4, hd - 0.15, 1.62),
                M("Tokkuri", (0.94, 0.92, 0.86)), verts=8)
    k.slats("Slat", -hw + 0.06, hw - 0.06, 0.22, 1.0, hd, kt.planks, kt.rnd, face=1)
    # the curtain of noren all round, hung out under the deep eaves
    rz = top - 0.3
    k.box("NorenRod", (w + 0.5, 0.04, 0.04), (0, -hd - 0.4, rz), kt.dark, bevel=0, segments=1)
    for x in (-1.3, 0.0, 1.3):
        wo.noren(kt, (x, -hd - 0.4, rz), 1.25, 0.6, "noren_white", rod=False)
    for sx in (-1, 1):
        k.box("NorenRodSide", (0.04, d - 0.1, 0.04), (sx * (hw + 0.32), 0, top - 0.08), kt.dark, bevel=0, segments=1)
        for y in (-0.62, 0.62):
            k.card("NorenSide", "noren_white", (1.15, 0.6), (sx * (hw + 0.32), y, top - 0.1 - 0.32), (PI / 2, 0, PI / 2))
        for y in (-hd - 0.4, hd + 0.1):
            red_lantern(kt, "CornerRed", (sx * (hw + 0.34), y, rz - 0.72), s=1.15, cord=0.05)
    k.box("NorenRodBack", (w + 0.5, 0.04, 0.04), (0, hd + 0.1, rz), kt.dark, bevel=0, segments=1)
    steam_vent(kt, (0, 0, top + 0.04 + 0.7 + 0.1), 0.9)
    for x in (-1.1, -0.35, 0.35, 1.1):
        stool(kt, (x, -hd - 0.45, 0))
    for sx in (-1, 1):
        for y in (-0.4, 0.4):
            stool(kt, (sx * (hw + 0.45), y, 0))
    return "stall_oden_lv3"


# === 5. taiyaki: fish-shaped cakes on the iron; lv3 a huge taiyaki-shaped sign ======================================

TAIYAKI_OUTLINE = [(0.04, 0.38), (0.1, 0.22), (0.24, 0.13), (0.42, 0.1), (0.52, 0.04), (0.6, 0.12), (0.72, 0.2), (0.78, 0.32),
                   (0.96, 0.12 + 0.17), (0.92, 0.36 + 0.17), (0.98, 0.62 + 0.17), (0.74, 0.5 + 0.17), (0.6, 0.62 + 0.17),
                   (0.42, 0.66 + 0.17), (0.2, 0.6 + 0.17), (0.08, 0.5 + 0.17)]


def taiyaki_iron(kt, loc, n=4, w=0.6):
    """The taiyaki iron: a dark iron plate on a burner with a row of golden fish cakes and a few half-filled molds."""
    x, y, z = loc
    k.box("IronBurner", (w, 0.3, 0.1), (x, y, z + 0.05), kt.iron, bevel=0.01, segments=1)
    k.box("IronGlow", (w - 0.06, 0.01, 0.04), (x, y - 0.15, z + 0.04), M("Coals", (0.98, 0.46, 0.22), glow=True), bevel=0)
    k.box("IronPlate", (w + 0.04, 0.34, 0.04), (x, y, z + 0.12), M("IronPlate", (0.24, 0.22, 0.22)), bevel=0.008, segments=1)
    cake = M("Taiyaki", TAIYAKI)
    for i in range(n):
        cx = x - w / 2 + (i + 0.5) * w / n
        for j, cy in enumerate((y - 0.07, y + 0.07)):
            sphere("TaiyakiBody", 0.06, (cx - 0.01, cy, z + 0.15), cake, seg=6, rings=4, scale=(1.0, 0.62, 0.3))
            k.box("TaiyakiTail", (0.045, 0.045, 0.014), (cx + 0.06, cy, z + 0.15), cake, bevel=0, rot=(0, 0, PI / 4))
    k.box("IronHandle", (0.03, 0.42, 0.03), (x + w / 2 + 0.03, y - 0.1, z + 0.16), kt.dark, bevel=0, rot=(0, 0, 0.3))


def taiyaki_rack(kt, loc, n=5, s=0.22):
    """A little slanted wire rack of finished taiyaki standing up (painted cards), facing the street."""
    x, y, z = loc
    k.box("RackBase", (n * s * 0.8 + 0.06, 0.2, 0.03), (x, y, z + 0.015), kt.light, bevel=0.006, segments=1)
    k.box("RackBack", (n * s * 0.8 + 0.06, 0.02, 0.16), (x, y + 0.09, z + 0.09), kt.dark, bevel=0, segments=1)
    for i in range(n):
        k.card("TaiyakiCard", "taiyaki_side", (s, s), (x - n * s * 0.4 + (i + 0.5) * s * 0.8, y - 0.02 + (i % 2) * 0.03, z + s * 0.32),
               (PI / 2 - 0.25, 0, 0))


def bag_stack(kt, loc, n=4):
    x, y, z = loc
    for i in range(n):
        k.box("PaperBag", (0.16, 0.1, 0.22), (x + (i % 2) * 0.02, y + i * 0.11, z + 0.11), M("PaperBag", (0.92, 0.84, 0.66)), bevel=0.01, segments=1)


def taiyaki_sign(kt, loc, size, thick=0.12):
    """The taiyaki cut out of thick board, the painted taiyaki on both faces."""
    x, y, z = loc
    outline = [((u - 0.5) * size, (0.5 - v) * size) for u, v in TAIYAKI_OUTLINE]
    plate("TaiyakiBoard", outline, thick, (x, y, z), M("TaiyakiWood", (0.76, 0.52, 0.28)), bevel=0.015)
    k.card("TaiyakiFace", "taiyaki_side", (size, size), (x, y - thick / 2 - 0.006, z), (PI / 2, 0, 0))
    k.card("TaiyakiFaceBack", "taiyaki_side", (size, size), (x, y + thick / 2 + 0.006, z), (PI / 2, 0, PI))


def stall_taiyaki_lv1():
    """Taiyaki lv1: a cloth-covered table under an ochre canopy, the iron with a row of fish cakes, a rack of finished
    taiyaki, paper bags, the taiyaki emblem on a post and a lantern."""
    k.reset()
    kt = wo.Kit(501)
    tz = table(kt, (0, -0.1, 0), 1.4, 0.6, h=0.8, cloth=M("ClothOchre", OCHRE))
    taiyaki_iron(kt, (-0.25, -0.12, tz), n=4, w=0.6)
    taiyaki_rack(kt, (0.42, -0.2, tz), n=3)
    bag_stack(kt, (0.55, 0.05, tz), 2)
    wo.canopy(kt, 1.9, 1.3, 1.9, [(-0.8, -0.55), (-0.8, 0.55), (0.8, -0.55), (0.8, 0.55)], cloth_colour=OCHRE)
    k.box("EmblemPost", (0.06, 0.06, 1.5), (-1.08, -0.5, 0.75), kt.dark, bevel=0, segments=1)
    k.cyl("EmblemDisc", 0.26, 0.05, (-1.08, -0.53, 1.45), kt.dark, verts=16, rot=(PI / 2, 0, 0))
    card_front("Emblem", "emblem_taiyaki", (0.48, 0.48), (-1.08, -0.56, 1.45), back=0.06)
    chochin(kt, "Lantern", (0.8, -0.6, 1.2), s=0.8, paper=kt.paper_white, cord=0.48)
    k.box("Crate", (0.42, 0.32, 0.26), (1.05, 0.25, 0.13), kt.pale[1], bevel=0.02, segments=1)
    return "stall_taiyaki_lv1"


def stall_taiyaki_lv2():
    """Taiyaki lv2: a stall with a red-brown board roof, two irons, racks of taiyaki, a big round taiyaki plaque over
    the front, the ochre noren and three lanterns."""
    k.reset()
    kt = wo.Kit(502)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("Bengara", BENGARA, grain=True), slab=kt.dark)
    taiyaki_iron(kt, (-0.75, -hd + 0.36, counter + 0.035), n=4, w=0.6)
    taiyaki_iron(kt, (0.15, -hd + 0.36, counter + 0.035), n=4, w=0.6)
    taiyaki_rack(kt, (0.85, -hd + 0.12, counter + 0.035), n=4)
    bag_stack(kt, (1.15, -hd + 0.45, counter + 0.035), 3)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.4, 0.42, "noren_ochre")
    k.box("PlaqueStand", (0.06, 0.06, 0.5), (0, -hd - 0.02, top + 0.2), kt.dark, bevel=0, segments=1)
    k.cyl("PlaqueDisc", 0.4, 0.06, (0, -hd - 0.1, top + 0.5), M("PlaqueRim", (0.48, 0.32, 0.22)), verts=20, rot=(PI / 2, 0, 0))
    card_front("Emblem", "emblem_taiyaki", (0.76, 0.76), (0, -hd - 0.135, top + 0.5), back=0.07)
    for x in (-1.1, 0.0, 1.1):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=M("LanternOchre", (0.98, 0.78, 0.44), glow=True), cord=0.26)
    nobori(kt, (1.75, -0.75, 0), 2.3, M("BannerOchre", OCHRE), "emblem_taiyaki")
    stool(kt, (-1.7, -0.6, 0))
    return "stall_taiyaki_lv2"


def stall_taiyaki_lv3():
    """Taiyaki lv3: a red-brown tiled shop with three irons along its counter, racks of taiyaki, and a huge taiyaki
    sign standing on the ridge; lanterns, a banner and a bench."""
    k.reset()
    kt = wo.Kit(503)
    w, d = 3.6, 2.8
    top = wo.shop_box(kt, w, d, 2.05)
    ridge = tile_roof(kt, w, d, top, mat=M("TileBengara", (0.66, 0.36, 0.28)), rise=0.72)
    hd = d / 2 - 0.06
    cz = shop_counter(kt, w, hd)
    for x in (-1.05, -0.05, 0.95):
        taiyaki_iron(kt, (x, -hd + 0.5, cz), n=4, w=0.55)
    taiyaki_rack(kt, (-0.55, -hd + 0.18, cz), n=4)
    taiyaki_rack(kt, (0.55, -hd + 0.18, cz), n=4)
    wo.noren(kt, (0, -d / 2, top - 0.12), 2.6, 0.42, "noren_ochre")
    for x in (-0.5, 0.5):
        k.box("SignLeg", (0.08, 0.08, 0.5), (x, 0, ridge - 0.05), kt.dark, bevel=0, segments=1)
    taiyaki_sign(kt, (0, 0, ridge + 0.75), 2.0, thick=0.14)
    for x in (-w / 2 + 0.15, -0.6, 0.6, w / 2 - 0.15):
        chochin(kt, "Lantern", (x, -d / 2 - 0.32, top - 0.7), s=0.9, paper=M("LanternOchre", (0.98, 0.78, 0.44), glow=True), cord=0.25)
    nobori(kt, (w / 2 + 0.45, -d / 2 - 0.3, 0), 2.5, M("BannerOchre", OCHRE), "emblem_taiyaki")
    bag_stack(kt, (-w / 2 - 0.35, -0.6, 0.0), 3)
    wo.felt_bench(kt, (-0.7, -d / 2 - 1.0, 0), length=1.3)
    return "stall_taiyaki_lv3"


# === 6. sake: tied barrels with painted crests, a sugidama; lv3 a pyramid of barrels and a giant sugidama =========

def komodaru(kt, loc, s=1.0, wrap="sake_wrap_red", yaw=0.0):
    """A straw-wrapped sake barrel (komodaru): the printed cover facing out, rope ties, a wooden lid."""
    x, y, z = loc
    r, h = 0.25 * s, 0.56 * s
    k.cyl("Komodaru", r, h, (x, y, z + h / 2), M("StrawWrap", (0.90, 0.82, 0.62)), verts=10)
    k.cyl("KomoLid", r * 0.92, 0.03 * s, (x, y, z + h + 0.01), kt.light, verts=10)
    rope = M("Rope", wo.ROPE_DARK)
    for zz in (0.1, 0.5):
        k.cyl("KomoRope", r + 0.012, 0.03 * s, (x, y, z + h * zz + 0.02), rope, verts=10)
    d = Vector((math.sin(yaw), -math.cos(yaw), 0))
    c = Vector((x, y, z + h * 0.55)) + d * (r + 0.004)
    k.card("KomoWrap", wrap, (r * 1.25, h * 0.62), tuple(c), (PI / 2, 0, yaw), shadow=False)


def barrel_pyramid(kt, loc, rows, s=1.0):
    """Barrels stacked in a wall that narrows to the top, boards between the rows."""
    x, y, z = loc
    wraps = ("sake_wrap_red", "sake_wrap_indigo", "sake_wrap_green")
    zz = z
    i = 0
    for r, n in enumerate(rows):
        if r:
            k.box("StackBoard", (n * 0.52 * s + 0.08, 0.5 * s, 0.03), (x, y, zz + 0.015), kt.pale[r % 3], bevel=0, segments=1)
            zz += 0.03
        for j in range(n):
            komodaru(kt, (x - (n - 1) * 0.26 * s + j * 0.52 * s, y, zz), s, wraps[i % 3])
            i += 1
        zz += 0.58 * s
    return zz


def sugidama(kt, loc, r, cord=0.2):
    """The cedar ball (sugidama) of a sake brewer: a round green bush ball hung from a cord; its leaves painted cards."""
    x, y, z = loc
    green = M("Sugi", (0.40, 0.52, 0.30))
    sphere("Sugidama", r, (x, y, z), green, seg=10, rings=7)
    n = max(6, min(12, int(r * 24)))
    for i, p in enumerate(k.ellipsoid_points(n, (r * 0.85, r * 0.85, r * 0.85), kt.rnd)):
        c = Vector((x, y, z)) + p
        a = math.atan2(p.y, p.x)
        k.card("SugiLeaf", "pine_a", (r * 0.9, r * 0.9), tuple(c), (PI / 2 - 0.3, 0, a + PI / 2), normal_from=(x, y, z), shadow=False)
    if cord:
        k.cyl("SugiCord", 0.012, cord, (x, y, z + r + cord / 2 - 0.02), kt.dark, verts=4)
    k.cyl("SugiCollar", r * 0.25, 0.06, (x, y, z + r * 0.95), M("Rope", wo.ROPE_DARK), verts=8)


def masu_tray(kt, loc, n=3):
    x, y, z = loc
    k.box("SakeTray", (0.1 * n + 0.1, 0.2, 0.025), (x, y, z + 0.012), M("TrayLacquer", (0.30, 0.20, 0.18)), bevel=0.006, segments=1)
    for i in range(n):
        k.box("Masu", (0.075, 0.075, 0.06), (x - 0.1 * (n - 1) / 2 + i * 0.1, y, z + 0.055), kt.pale[0], bevel=0)


def stall_sake_lv1():
    """Sake lv1: a hand cart with three tied barrels, a small sugidama hanging from a bamboo frame, a tray of
    wooden cups and a white lantern."""
    k.reset()
    kt = wo.Kit(601)
    top = wo.cart(kt, length=1.4, depth=0.75)
    for i, x in enumerate((-0.42, 0.12)):
        komodaru(kt, (x, 0.06, top), 0.9, ("sake_wrap_red", "sake_wrap_indigo")[i])
    komodaru(kt, (-0.15, 0.06, top + 0.52), 0.8, "sake_wrap_green")
    masu_tray(kt, (0.45, -0.15, top))
    for x in (-0.75, 0.75):
        k.cyl("FramePole", 0.03, 2.0, (x - 0.1, 0.5, 1.0), kt.bamboo, verts=6)
    k.cyl("FrameBar", 0.03, 1.62, (-0.1, 0.5, 1.96), kt.bamboo, verts=6, rot=(0, PI / 2, 0))
    sugidama(kt, (-0.1, 0.5, 1.6), 0.2, cord=0.18)
    chochin(kt, "Lantern", (0.65, 0.5, 1.3), s=0.8, paper=kt.paper_white, cord=0.42)
    return "stall_sake_lv1"


def stall_sake_lv2():
    """Sake lv2: a dark-tiled stall with tied barrels stacked by its side, a sugidama hanging from the eave, sake
    bottles and cups on the counter, the indigo noren and white lanterns."""
    k.reset()
    kt = wo.Kit(602)
    top, counter, hd = frame(kt, 2.3, 1.6, roof="tiles", slab=M("TileDark", (0.32, 0.34, 0.38)), rise=0.46, gable=kt.plaster)
    masu_tray(kt, (-0.5, -hd + 0.25, counter + 0.035), 4)
    for i in range(3):
        k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.025, 0.15), (0.02, 0.2), (0, 0.2)], (0.15 + i * 0.14, -hd + 0.4, counter + 0.035),
                M("Tokkuri", (0.94, 0.92, 0.86)), verts=8)
    komodaru(kt, (0.8, -hd + 0.45, counter + 0.035), 0.6, "sake_wrap_indigo")
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.0, 0.44, "noren_indigo")
    sugidama(kt, (0.75, -hd - 0.45, top - 0.5), 0.3, cord=0.25)
    k.box("SugiArm", (0.06, 0.4, 0.06), (0.75, -hd - 0.25, top - 0.02), kt.dark, bevel=0, segments=1)
    for x in (-0.9, -0.1):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=kt.paper_white, cord=0.26)
    barrel_pyramid(kt, (-1.7, -0.25, 0), (2, 1), s=0.95)
    return "stall_sake_lv2"


def stall_sake_lv3():
    """Sake lv3: a white-plastered sake shop with a dark tiled roof, a pyramid of tied barrels by its front, a giant
    sugidama hanging over the door, the indigo noren, white lanterns and a bench."""
    k.reset()
    kt = wo.Kit(603)
    w, d = 3.4, 2.7
    top = wo.shop_box(kt, w, d, 2.05)
    hw, hd = w / 2 - 0.06, d / 2 - 0.06
    for sx in (-1, 1):  # plaster upper walls (a kura's white) over the boards
        k.box("PlasterSide", (0.04, d - 0.2, 0.7), (sx * (hw + 0.035), 0, top - 0.4), kt.plaster, bevel=0, segments=1)
    k.box("PlasterBack", (w - 0.2, 0.04, 0.7), (0, hd + 0.035, top - 0.4), kt.plaster, bevel=0, segments=1)
    tile_roof(kt, w, d, top, mat=M("TileDark", (0.32, 0.34, 0.38)), rise=0.72)
    cz = shop_counter(kt, w, hd)
    masu_tray(kt, (-0.7, -hd + 0.36, cz), 4)
    for i in range(5):
        k.lathe("Tokkuri", [(0, 0), (0.05, 0), (0.06, 0.08), (0.025, 0.15), (0.02, 0.2), (0, 0.2)], (0.1 + i * 0.16, -hd + 0.5, cz),
                M("Tokkuri", (0.94, 0.92, 0.86)), verts=8)
    shelf_wall(kt, w - 0.6, hd - 0.25, (0.9, 1.45))
    for i in range(3):
        komodaru(kt, (-0.9 + i * 0.9, hd - 0.25, 0.92), 0.7, ("sake_wrap_red", "sake_wrap_indigo", "sake_wrap_green")[i % 3])
    wo.noren(kt, (0, -d / 2, top - 0.12), 2.4, 0.46, "noren_indigo")
    sugidama(kt, (0.0, -d / 2 - 0.55, top - 0.1), 0.52, cord=0.0)
    k.box("SugiArm", (0.08, 0.6, 0.08), (0, -d / 2 - 0.3, top + 0.45), kt.dark, bevel=0, segments=1)
    k.cyl("SugiCord", 0.014, 0.12, (0, -d / 2 - 0.55, top + 0.43), kt.dark, verts=4)
    for x in (-w / 2 + 0.15, w / 2 - 0.15):
        chochin(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.7), s=0.95, paper=kt.paper_white, cord=0.25)
    barrel_pyramid(kt, (-w / 2 - 0.05, -d / 2 - 0.62, 0), (4, 3, 2, 1), s=0.82)
    wo.felt_bench(kt, (1.1, -d / 2 - 0.85, 0), length=1.2)
    lantern_string(kt, (w / 2 - 0.1, -d / 2 - 0.3, top + 0.0), (w / 2 + 0.6, -d / 2 - 1.2, 1.9), 3, s=0.7, paper=kt.paper_white, sag=0.1)
    k.cyl("StringPole", 0.03, 2.0, (w / 2 + 0.62, -d / 2 - 1.22, 1.0), kt.bamboo, verts=6)
    return "stall_sake_lv3"


# === 7. goldfish: scooping tubs of water with orange fish; lv3 a big round tank and goldfish lanterns ==============

def tub(kt, loc, r=0.5, h=0.24, scoops=2):
    """A shallow sky-blue scooping tub (kingyo-sukui) of water with goldfish, paper scoops resting on the rim."""
    x, y, z = loc
    k.cyl("Tub", r, h, (x, y, z + h / 2), M("TubBlue", (0.46, 0.66, 0.82)), verts=16, r2=r * 1.06)
    wo.torus("TubRim", r * 1.06, 0.025, (x, y, z + h), M("TubRim", (0.96, 0.94, 0.90)), seg=16, minor_seg=4)
    k.cyl("TubWater", r * 1.02, 0.02, (x, y, z + h - 0.004), M("Water", WATER), verts=16)
    k.card("Goldfish", "goldfish_school", (r * 1.5, r * 1.5), (x, y, z + h + 0.01), (0, 0, kt.rnd.uniform(0, 6.28)), shadow=False)
    for i in range(scoops):
        a = 0.6 + i * 1.3
        sx, sy = x + math.cos(a) * r * 0.95, y + math.sin(a) * r * 0.95
        wo.torus("Poi", 0.05, 0.008, (sx, sy, z + h + 0.03), M("PoiRim", (0.94, 0.40, 0.46)), seg=8, minor_seg=3)
        k.cyl("PoiPaper", 0.045, 0.004, (sx, sy, z + h + 0.03), M("PoiPaper", (0.99, 0.97, 0.92)), verts=10)
        k.box("PoiHandle", (0.12, 0.018, 0.012), (sx + math.cos(a) * 0.1, sy + math.sin(a) * 0.1, z + h + 0.03),
              M("PoiRim", (0.94, 0.40, 0.46)), bevel=0, rot=(0, 0, a))


def fish_bags(kt, loc, n=3):
    """Little water bags with a goldfish each, hung on a rail (or set on a shelf)."""
    x, y, z = loc
    bag = M("WaterBag", (0.80, 0.92, 0.96))
    fishm = M("GoldfishOrange", (0.96, 0.46, 0.22))
    for i in range(n):
        bx = x + (i - (n - 1) / 2) * 0.16
        sphere("WaterBag", 0.065, (bx, y, z + 0.07), bag, seg=6, rings=4, scale=(1, 1, 1.15))
        k.cyl("BagTie", 0.015, 0.08, (bx, y, z + 0.17), M("BagTie", (0.94, 0.40, 0.46)), verts=4)
        sphere("BagFish", 0.025, (bx, y - 0.04, z + 0.07), fishm, seg=6, rings=4, scale=(1.4, 0.6, 0.8))


def kingyo_lantern(kt, loc, s=1.0, yaw=0.0):
    """A goldfish lantern (kingyo-chōchin): a round red paper fish, white belly, a split tail and fins, lit at night;
    loc is its centre, hung from a cord above."""
    x, y, z = loc
    red = M("KingyoPaper", (0.96, 0.36, 0.22), glow=True)
    white = M("LanternPaperWhite", wo.PAPER_WHITE, glow=True)
    ca, sa = math.cos(yaw), math.sin(yaw)
    sphere("KingyoBody", 0.17 * s, (x, y, z), red, seg=8, rings=6, scale=(1.25, 0.95, 1.0))
    sphere("KingyoBelly", 0.12 * s, (x, y, z - 0.07 * s), white, seg=8, rings=4, scale=(1.3, 0.85, 0.6))
    tx, ty = x + ca * 0.24 * s, y + sa * 0.24 * s
    for t in (-1, 1):
        k.box("KingyoTail", (0.2 * s, 0.015, 0.11 * s), (tx + ca * 0.04 * s, ty + sa * 0.04 * s, z + t * 0.05 * s), red, bevel=0,
              rot=(0, -t * 0.6, yaw))
    k.box("KingyoFin", (0.12 * s, 0.015, 0.08 * s), (x, y, z + 0.17 * s), red, bevel=0, rot=(0, 0.3, yaw))
    for side in (-1, 1):
        ex, ey = x - ca * 0.15 * s - sa * side * 0.09 * s, y - sa * 0.15 * s + ca * side * 0.09 * s
        sphere("KingyoEye", 0.03 * s, (ex, ey, z + 0.04 * s), M("KingyoEye", (0.18, 0.14, 0.14)), seg=6, rings=4)
    k.cyl("KingyoCord", 0.008, 0.2, (x, y, z + 0.27 * s), kt.dark, verts=4)


def goldfish_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_goldfish_lv1():
    """Goldfish lv1: two scooping tubs on low stands under a sky-blue canopy, paper scoops, bags of fish on a little
    shelf, a stool and one goldfish lantern."""
    k.reset()
    kt = goldfish_kit(701)
    for x in (-0.5, 0.55):
        k.box("TubStand", (1.0, 1.0, 0.16), (x, -0.05, 0.08), kt.pale[1], bevel=0.02, segments=1)
        tub(kt, (x, -0.05, 0.16), r=0.44)
    wo.canopy(kt, 2.3, 1.5, 1.95, [(-1.05, -0.68), (-1.05, 0.62), (1.05, -0.68), (1.05, 0.62)], cloth_colour=SKY)
    table(kt, (0.0, 0.62, 0), 0.8, 0.3, h=0.6)
    fish_bags(kt, (0.0, 0.62, 0.6), 4)
    kingyo_lantern(kt, (0.95, -0.6, 1.5), s=1.0)
    stool(kt, (-1.2, -0.3, 0))
    return "stall_goldfish_lv1"


def awning_frame(kt, w, d, top, colours, rise=0.42, posts=2):
    """Posts on a low deck with a striped awning and no counter (a stall people gather round)."""
    wo.footing_and_deck(kt, w, d, h=0.1)
    hw, hd = w / 2 - 0.08, d / 2 - 0.08
    xs = [-hw + i * 2 * hw / (posts - 1) for i in range(posts)]
    for x in xs:
        for y in (-hd, hd):
            wo.post(kt, x, y, 0.12, top)
    for y in (-hd, hd):
        k.box("Beam", (w - 0.02, 0.12, 0.13), (0, y, top - 0.04), kt.dark, bevel=0.025, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.12, d - 0.02, 0.12), (x, 0, top - 0.04), kt.dark, bevel=0.025, segments=1)
    k.slats("Slat", -hw + 0.06, hw - 0.06, 0.14, 1.0, hd, kt.planks, kt.rnd, face=1)
    return awning_roof(kt, w, d, top, colours, rise=rise), hd


def stall_goldfish_lv2():
    """Goldfish lv2: a deck under a sky-and-white striped awning with three tubs, a rail of fish bags, a row of
    goldfish lanterns along the eave and stools around."""
    k.reset()
    kt = goldfish_kit(702)
    ridge, hd = awning_frame(kt, 3.0, 2.1, 2.05, (SKY, CREAM))
    for x, y, r in ((-0.75, -0.25, 0.48), (0.55, -0.35, 0.44), (0.0, 0.45, 0.4)):
        tub(kt, (x, y, 0.13), r=r)
    k.box("BagRail", (1.4, 0.04, 0.04), (0.6, hd - 0.05, 1.55), kt.dark, bevel=0, segments=1)
    fish_bags(kt, (0.6, hd - 0.1, 1.27), 5)
    for x in (-1.0, 0.0, 1.0):
        kingyo_lantern(kt, (x, -hd - 0.3, 1.55), s=0.95, yaw=0.3 * x)
    for x in (-1.25, 1.3):
        stool(kt, (x, -hd - 0.45, 0))
    wo.sign(kt, (-1.42, -hd - 0.02, 1.45), "stall_sign_goldfish", (0.38, 0.38))
    return "stall_goldfish_lv2"


def stall_goldfish_lv3():
    """Goldfish lv3: a striped awning over scooping tubs and a rail of fish bags, and out in front, open to the sky, a
    big round wooden tank of goldfish under a bamboo frame hung with goldfish lanterns, a giant one in the middle;
    more lanterns along the eave, a banner and stools."""
    k.reset()
    kt = goldfish_kit(703)
    w, d = 3.6, 2.2
    yo = 0.75  # the awning sits back, the tank stands in front of it
    import bpy as _b
    before = set(_b.data.objects)
    ridge, hd = awning_frame(kt, w, d, 2.2, (SKY, CREAM), rise=0.45, posts=2)
    for x, y in ((-1.0, -0.1), (0.0, 0.2), (1.0, -0.1)):
        tub(kt, (x, y, 0.13), r=0.4)
    k.box("BagRail", (1.8, 0.04, 0.04), (0, hd - 0.05, 1.6), kt.dark, bevel=0, segments=1)
    fish_bags(kt, (0, hd - 0.1, 1.32), 6)
    eave = -d / 2 - 0.32
    for i, x in enumerate((-1.25, -0.42, 0.42, 1.25)):
        kingyo_lantern(kt, (x, eave, 1.62), s=0.85, yaw=0.5 * (i % 2) - 0.25)
    for o in set(_b.data.objects) - before:
        o.location.y += yo
    # the big round tank: wooden staves, hoops, water, many goldfish
    tx, ty, tr = 0.0, -1.25, 0.8
    k.cyl("Tank", tr, 0.62, (tx, ty, 0.31), k.mat("TankWood", (0.82, 0.62, 0.40), grain=True), verts=20)
    for z in (0.12, 0.48):
        k.cyl("TankHoop", tr + 0.02, 0.05, (tx, ty, z), kt.charred, verts=20)
    wo.torus("TankRim", tr + 0.01, 0.04, (tx, ty, 0.62), kt.light, seg=20, minor_seg=4)
    k.cyl("TankWater", tr - 0.01, 0.02, (tx, ty, 0.62), M("Water", WATER), verts=20)
    for i, a in enumerate((0.3, 2.4, 4.4)):
        k.card("Goldfish", "goldfish_school", (0.8, 0.8), (tx + math.cos(a) * 0.36, ty + math.sin(a) * 0.36, 0.64 + i * 0.002), (0, 0, a), shadow=False)
    # the bamboo lantern frame over it
    for sx in (-1, 1):
        k.cyl("FramePole", 0.04, 2.55, (sx * 1.15, ty, 1.275), kt.bamboo, verts=6)
        k.box("PoleFoot", (0.22, 0.22, 0.1), (sx * 1.15, ty, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    k.cyl("FrameBar", 0.035, 2.5, (0, ty, 2.48), kt.bamboo, verts=6, rot=(0, PI / 2, 0))
    kingyo_lantern(kt, (0, ty, 1.95), s=1.7)
    for x in (-0.75, 0.75):
        kingyo_lantern(kt, (x, ty, 2.1), s=0.95, yaw=0.3 * x)
    for x in (-1.6, 1.6):
        stool(kt, (x, ty + 0.2, 0))
    nobori(kt, (w / 2 + 0.1, -d / 2 + yo - 0.4, 0), 2.6, M("BannerSky", SKY), "stall_sign_goldfish")
    return "stall_goldfish_lv3"


# === 8. masks: a wall of festival masks, pinwheels; lv3 a giant fox mask over the entrance =========================

MASKS = ("mask_fox", "mask_tengu", "mask_okame", "mask_cat")
FOX_OUTLINE = [(0.16, 0.02), (0.38, 0.26), (0.62, 0.26), (0.84, 0.02), (0.9, 0.4), (0.74, 0.7), (0.5, 0.98), (0.26, 0.7), (0.1, 0.4)]


def mask_grid(kt, x0, x1, z0, z1, y, cols, rows, size=0.26, face=-1, axis="X", offset=0):
    """Masks hung in a grid on a board face (cards), the tengu with its long red nose modelled."""
    nose = M("TenguRed", (0.82, 0.28, 0.22))
    for r in range(rows):
        for c in range(cols):
            u = x0 + (x1 - x0) * (c + 0.5) / cols
            z = z0 + (z1 - z0) * (r + 0.5) / rows
            tex = MASKS[(r * cols + c + offset) % 4]
            if axis == "X":
                loc, rot = (u, y + face * 0.012, z), (PI / 2, 0, 0 if face < 0 else PI)
                nose_loc, nrot = (u, y + face * 0.07, z - size * 0.06), (PI / 2 * -face, 0, 0)
            else:
                loc, rot = (y + face * 0.012, u, z), (PI / 2, 0, -PI / 2 if face > 0 else PI / 2)
                nose_loc, nrot = (y + face * 0.07, u, z - size * 0.06), (0, PI / 2 * face, 0)
            k.card("Mask", tex, (size, size), loc, rot)
            if tex == "mask_tengu":
                k.cyl("TenguNose", size * 0.09, 0.12, nose_loc, nose, verts=6, r2=size * 0.03, rot=nrot)


def mask_row(kt, x0, x1, y, z, n, size):
    """Masks hung in a row on cords from the front beam, facing the street."""
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        zz = z - 0.08 - (i % 2) * 0.06
        k.cyl("MaskCord", 0.006, 0.1 + (i % 2) * 0.06, (x, y + 0.01, z - (0.1 + (i % 2) * 0.06) / 2 + 0.02), kt.dark, verts=4)
        mask_grid(kt, x - size / 2, x + size / 2, zz - size, zz, y + 0.012, 1, 1, size=size, offset=i)


def pinwheel_bale(kt, loc, n=8, h=1.5):
    """A straw bundle on a pole bristling with paper pinwheels on sticks (the toy seller's display)."""
    x, y, z = loc
    k.cyl("BalePole", 0.03, h, (x, y, z + h / 2), kt.bamboo, verts=6)
    k.cyl("Bale", 0.13, 0.45, (x, y, z + h - 0.15), kt.straw[1], verts=8, r2=0.1)
    k.cyl("BaleTie", 0.14, 0.04, (x, y, z + h - 0.3), M("Rope", wo.ROPE_DARK), verts=8)
    for i in range(n):
        a = -PI / 2 + (i - (n - 1) / 2) * (PI * 1.4 / n)
        zz = z + h - 0.3 + (i % 3) * 0.14
        d = Vector((math.cos(a), math.sin(a), 0.4)).normalized()
        tip = Vector((x, y, zz)) + d * 0.32
        k.cyl("PinStick", 0.006, 0.34, tuple(Vector((x, y, zz)) + d * 0.16), kt.bamboo, verts=4,
              rot=(0, math.acos(d.z), math.atan2(d.y, d.x)))
        k.card("Pinwheel", "pinwheel", (0.2, 0.2), tuple(tip), (PI / 2 - 0.2, 0, a + PI / 2), shadow=False)


def daruma(kt, loc, s=1.0):
    x, y, z = loc
    sphere("Daruma", 0.09 * s, (x, y, z + 0.09 * s), M("DarumaRed", (0.86, 0.24, 0.20)), seg=8, rings=6, scale=(1, 0.95, 1.1))
    sphere("DarumaFace", 0.05 * s, (x, y - 0.06 * s, z + 0.11 * s), M("DarumaFace", (0.98, 0.94, 0.86)), seg=8, rings=4, scale=(1, 0.5, 0.9))


def mask_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_masks_lv1():
    """Masks lv1: a standing lattice board hung with six festival masks, a straw bale of pinwheels, a pink-clothed
    table of little daruma and a lantern."""
    k.reset()
    kt = mask_kit(801)
    for x in (-0.7, 0.7):
        wo.post(kt, x, 0.3, 0, 1.95, size=0.09)
    k.box("MaskBoard", (1.4, 0.05, 1.0), (0, 0.32, 1.25), kt.pale[1], bevel=0.015, segments=1)
    k.box("MaskBoardCap", (1.6, 0.16, 0.08), (0, 0.3, 1.8), kt.dark, bevel=0.02, segments=1)
    mask_grid(kt, -0.62, 0.62, 0.8, 1.7, 0.295, 3, 2, size=0.36)
    tz = table(kt, (0, -0.25, 0), 1.1, 0.5, h=0.7, cloth=M("ClothPink", (0.94, 0.66, 0.70)))
    for i in range(4):
        daruma(kt, (-0.36 + i * 0.24, -0.27, tz), 1.0 - 0.1 * (i % 2))
    pinwheel_bale(kt, (1.05, -0.3, 0), n=7)
    chochin(kt, "Lantern", (-0.75, 0.05, 1.25), s=0.75, paper=kt.paper_white, cord=0.55)
    k.box("LanternArm", (0.06, 0.3, 0.05), (-0.72, 0.16, 1.92), kt.dark, bevel=0, segments=1)
    return "stall_masks_lv1"


def stall_masks_lv2():
    """Masks lv2: a stall whose back wall and side boards are covered in masks, two pinwheel bales, a pink noren and a
    string of lanterns."""
    k.reset()
    kt = mask_kit(802)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("PlankRose", (0.78, 0.52, 0.44), grain=True))
    mask_grid(kt, -1.1, 1.1, 1.05, 1.95, hd - 0.03, 5, 2, size=0.34)
    for sx in (-1, 1):
        mask_grid(kt, -0.6, 0.6, 1.0, 1.85, sx * (1.4 - 0.08), 2, 2, size=0.32, face=sx, axis="Y", offset=1 + sx)
        k.box("SideBoard", (0.04, 1.4, 0.95), (sx * (1.4 - 0.06), 0, 1.42), kt.pale[1], bevel=0, segments=1)
    for i in range(6):
        daruma(kt, (-1.0 + i * 0.4, -hd + 0.26, counter + 0.035), 0.9 + 0.2 * (i % 2))
    mask_row(kt, -1.1, 1.1, -hd - 0.1, top - 0.1, 6, 0.3)
    lantern_string(kt, (-1.45, -hd - 0.38, top - 0.05), (1.45, -hd - 0.38, top - 0.05), 4, s=0.85, paper=[kt.paper_white, kt.paper])
    pinwheel_bale(kt, (1.85, -0.6, 0), n=8)
    # a standing mask board out front (the lv1 board, grown)
    for x in (-2.25, -1.55):
        wo.post(kt, x, -0.75, 0, 1.95, size=0.08)
    k.box("MaskBoard", (0.74, 0.05, 1.0), (-1.9, -0.73, 1.25), kt.pale[1], bevel=0.015, segments=1)
    k.box("MaskBoardCap", (0.86, 0.14, 0.07), (-1.9, -0.75, 1.8), kt.dark, bevel=0.02, segments=1)
    mask_grid(kt, -2.22, -1.58, 0.8, 1.7, -0.755, 2, 3, size=0.3)
    return "stall_masks_lv2"


def giant_fox(kt, loc, size):
    """The giant fox mask: a thick white board cut to the mask's shape, the painted fox face on it, a red cord."""
    x, y, z = loc
    outline = [((u - 0.5) * size, (0.5 - v) * size) for u, v in FOX_OUTLINE]
    plate("FoxBoard", outline, 0.12, (x, y, z), M("FoxWhite", (0.98, 0.96, 0.92)), bevel=0.02)
    k.card("FoxFace", "mask_fox", (size, size), (x, y - 0.066, z), (PI / 2, 0, 0))
    sphere("FoxNose", 0.06 * size, (x, y - 0.1, z - 0.4 * size), M("FoxNose", (0.24, 0.18, 0.18)), seg=8, rings=5, scale=(1.2, 1, 0.8))
    k.card("FoxFaceBack", "mask_fox", (size, size), (x, y + 0.066, z), (PI / 2, 0, PI))
    tube("FoxCord", [(x - 0.42 * size, y, z + 0.2 * size), (x - 0.3 * size, y, z + 0.5 * size), (x, y, z + 0.62 * size),
                     (x + 0.3 * size, y, z + 0.5 * size), (x + 0.42 * size, y, z + 0.2 * size)], [0.025] * 5, M("FoxCord", (0.86, 0.26, 0.22)))


def stall_masks_lv3():
    """Masks lv3: a grand mask stall with walls of masks inside and out, a giant fox mask over its entrance, pinwheel
    bales either side, red and white lanterns on strings and fox-red banners."""
    k.reset()
    kt = mask_kit(803)
    w, d = 3.6, 2.4
    top, counter, hd = frame(kt, w, d, top=2.15, roof="boards", roof_mats=k.tones("PlankRose", (0.78, 0.52, 0.44), grain=True), rise=0.5)
    mask_grid(kt, -1.5, 1.5, 1.05, 2.0, hd - 0.03, 7, 2, size=0.34)
    for sx in (-1, 1):
        mask_grid(kt, -0.9, 0.9, 0.9, 1.95, sx * (w / 2 - 0.08), 3, 3, size=0.3, face=sx, axis="Y", offset=sx + 1)
        k.box("SideBoard", (0.04, d - 0.4, 1.15), (sx * (w / 2 - 0.06), 0, 1.42), kt.pale[1], bevel=0, segments=1)
        pinwheel_bale(kt, (sx * (w / 2 + 0.22), -hd - 0.1, 0), n=9, h=1.7)
        nobori(kt, (sx * (w / 2 + 0.25), -hd - 0.75, 0), 2.6, M("BannerRed", (0.80, 0.24, 0.20)), "stall_sign_masks")
    for i in range(7):
        daruma(kt, (-1.3 + i * 0.43, -hd + 0.26, counter + 0.035), 0.9 + 0.25 * (i % 2))
    mask_row(kt, -1.45, 1.45, -hd - 0.1, top - 0.1, 8, 0.3)
    # the entrance gate in front, the giant fox mask over it
    gy = -hd - 1.0
    for sx in (-1, 1):
        wo.post(kt, sx * 0.95, gy, 0.0, 2.45, size=0.13)
        k.box("GateFoot", (0.24, 0.24, 0.12), (sx * 0.95, gy, 0.06), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    k.box("GateBeam", (2.3, 0.16, 0.16), (0, gy, 2.4), kt.dark, bevel=0.03, segments=1)
    k.box("GateTie", (2.0, 0.12, 0.1), (0, gy, 2.0), kt.dark, bevel=0.02, segments=1)
    wo.noren(kt, (0, gy - 0.02, 1.96), 1.7, 0.34, "noren_pink", rod=False)
    giant_fox(kt, (0, gy - 0.02, 2.48 + 0.62), 1.4)
    red = M("LanternRed", (0.90, 0.30, 0.24), glow=True)
    lantern_string(kt, (-w / 2 - 0.2, -hd - 0.45, top - 0.02), (-0.55, -hd - 0.45, top - 0.02), 3, s=0.85, paper=[red, kt.paper_white])
    lantern_string(kt, (0.55, -hd - 0.45, top - 0.02), (w / 2 + 0.2, -hd - 0.45, top - 0.02), 3, s=0.85, paper=[kt.paper_white, red])
    return "stall_masks_lv3"


# === 9. flowers: buckets and racks of flowers; lv3 a flower arch ===================================================

FLOWERS = ("flower_iris", "flower_kiku", "flower_asagao")


def bucket(kt, loc, tex, r=0.14, h=0.28, card=0.5):
    """A wooden flower pail with a bunch standing in it (crossed painted cards)."""
    x, y, z = loc
    k.cyl("Pail", r, h, (x, y, z + h / 2), kt.rnd.choice(kt.pale), verts=10, r2=r * 1.12)
    k.cyl("PailHoop", r * 1.1, 0.03, (x, y, z + h * 0.7), kt.charred, verts=10)
    k.crossed_card("Flowers", tex, (card * 0.9, card), (x, y, z + h - 0.06), yaw=kt.rnd.uniform(0, 1.5), normal_up=0.3)


def flower_steps(kt, w, y_front, z0, rows=2, step_d=0.36, step_h=0.22, gap=0.36, offset=0):
    """Stepped racks rising toward the back with a row of pails on each step."""
    for r in range(rows):
        y = y_front + step_d * (r + 0.5)
        z = z0 + step_h * (r + 1)
        k.box("Step", (w, step_d + 0.02, z - z0), (0, y, (z + z0) / 2), kt.rnd.choice(kt.pale), bevel=0.015, segments=1)
        n = int(w / gap)
        for j in range(n):
            bucket(kt, (-w / 2 + gap * (j + 0.5) + (w - n * gap) / 2, y, z), FLOWERS[(j + r + offset) % 3], card=0.5 + 0.06 * r)


def hanging_pot(kt, loc, tex="flower_asagao"):
    x, y, z = loc
    k.cyl("HangCord", 0.006, 0.3, (x, y, z + 0.15), kt.dark, verts=4)
    k.cyl("HangPot", 0.1, 0.12, (x, y, z - 0.06), wo.k.mat("Basket", wo.BASKET, grain=True), verts=8, r2=0.13)
    k.crossed_card("HangFlowers", tex, (0.34, 0.3), (x, y, z - 0.08), normal_up=0.2)


def flower_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_flowers_lv1():
    """Flowers lv1: a hand cart of pails of iris, chrysanthemums and morning glories under a soft green canopy, more
    pails on the ground and a lantern."""
    k.reset()
    kt = flower_kit(901)
    top = wo.cart(kt, length=1.4, depth=0.75)
    for i, x in enumerate((-0.45, 0.0, 0.45)):
        bucket(kt, (x, 0.0, top), FLOWERS[i], card=0.55)
    wo.canopy(kt, 1.8, 1.25, 2.0, [(-0.72, -0.48), (-0.72, 0.48), (0.62, -0.48), (0.62, 0.48)], cloth_colour=(0.52, 0.70, 0.50))
    for i, (x, y) in enumerate(((-1.0, -0.45), (-1.05, 0.05), (-0.7, -0.75))):
        bucket(kt, (x, y, 0), FLOWERS[(i + 1) % 3], card=0.5)
    chochin(kt, "Lantern", (0.62, -0.52, 1.25), s=0.8, paper=kt.paper_white, cord=0.45)
    return "stall_flowers_lv1"


def stall_flowers_lv2():
    """Flowers lv2: a stall with a moss-green board roof, stepped racks of pails inside, pails along the counter,
    pots of morning glories hanging from the front beam, rows of pails on the street and two lanterns."""
    k.reset()
    kt = flower_kit(902)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("Moss", (0.56, 0.66, 0.44), grain=True), slab=kt.dark)
    flower_steps(kt, 2.3, -hd + 0.62, 0.19, rows=2)
    for i in range(5):
        bucket(kt, (-1.0 + i * 0.5, -hd + 0.22, counter + 0.035), FLOWERS[i % 3], r=0.12, h=0.22, card=0.45)
    for i, x in enumerate((-0.9, 0.0, 0.9)):
        hanging_pot(kt, (x, -hd - 0.08, top - 0.42), FLOWERS[(i + 2) % 3])
    for sx in (-1, 1):
        for j in range(3):
            bucket(kt, (sx * (1.62 + (j % 2) * 0.28), -0.65 + j * 0.34, 0), FLOWERS[(j + (sx > 0)) % 3], card=0.55)
    for x in (-1.3, 1.3):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=kt.paper_white, cord=0.26)
    return "stall_flowers_lv2"


def flower_arch(kt, y, half, h, rise):
    """A bamboo arch over the way in, thick with bunches of flowers and blossom, lanterns hanging from it."""
    pts = []
    for i in range(13):
        t = i / 12
        a = PI * t
        pts.append((-half * math.cos(a), y, h + rise * math.sin(a) if 0 < t < 1 else h))
    full = [(-half, y, 0.0)] + pts + [(half, y, 0.0)]
    tube("Arch", full, [0.075] * len(full), kt.bamboo, sides=6)
    for sx in (-1, 1):
        k.box("ArchFoot", (0.22, 0.22, 0.14), (sx * half, y, 0.07), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    blossom = [M("BlossomPink", (0.96, 0.70, 0.76)), M("BlossomWhite", (0.98, 0.95, 0.90)), M("BlossomYellow", (0.98, 0.82, 0.40))]
    texs = FLOWERS + ("sakura_a",)
    for i, p in enumerate(full[1:-1] + [(-half, y, h * 0.55), (half, y, h * 0.55), (-half, y, h * 0.25), (half, y, h * 0.25)]):
        k.crossed_card("ArchFlowers", texs[i % 4], (0.62, 0.56), (p[0], p[1], p[2] - 0.24), yaw=0.4 * i, normal_up=0.3)
        sphere("ArchBloom", 0.11, (p[0] + 0.05, p[1] - 0.06, p[2] + 0.02), blossom[i % 3], seg=6, rings=4)
    for x in (-half * 0.55, half * 0.55):
        z = h + rise * math.sqrt(max(0.0, 1 - (x / half) ** 2))
        chochin(kt, "ArchLantern", (x, y, z - 0.62), s=0.8, paper=kt.paper_white, cord=0.3)


def stall_flowers_lv3():
    """Flowers lv3: a grand flower stall with a moss-green roof, stepped racks inside, rows of pails, hanging pots, and
    a flower arch over the way in hung with lanterns."""
    k.reset()
    kt = flower_kit(903)
    w, d = 3.6, 2.4
    top, counter, hd = frame(kt, w, d, top=2.15, roof="boards", roof_mats=k.tones("Moss", (0.56, 0.66, 0.44), grain=True), slab=kt.dark, rise=0.5)
    flower_steps(kt, w - 0.5, -hd + 0.62, 0.19, rows=3, step_d=0.38)
    for i in range(7):
        bucket(kt, (-1.4 + i * 0.47, -hd + 0.22, counter + 0.035), FLOWERS[i % 3], r=0.12, h=0.22, card=0.45)
    for i, x in enumerate((-1.3, -0.45, 0.45, 1.3)):
        hanging_pot(kt, (x, -hd - 0.08, top - 0.42), FLOWERS[(i + 2) % 3])
    flower_arch(kt, -hd - 0.95, 1.05, 2.0, 0.6)
    for sx in (-1, 1):
        for j in range(4):
            bucket(kt, (sx * (1.35 + (j % 2) * 0.3), -hd - 0.45 - (j // 2) * 0.32, 0), FLOWERS[(j + (sx > 0)) % 3], card=0.55)
    for x in (-w / 2 + 0.1, w / 2 - 0.1):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.7), s=0.9, paper=kt.paper_white, cord=0.28)
    return "stall_flowers_lv3"


# === 10. pottery: shelves of bowls, cups, jars; lv3 a kiln chimney and a big blue-glazed jar =======================

GLAZES = ((0.56, 0.72, 0.62), (0.30, 0.42, 0.64), (0.46, 0.28, 0.22), (0.92, 0.86, 0.72), (0.80, 0.48, 0.30), (0.70, 0.66, 0.60))
POT_PROFILES = {
    "bowl": [(0, 0), (0.05, 0), (0.09, 0.05), (0.1, 0.075), (0.085, 0.075), (0, 0.06)],
    "cup": [(0, 0), (0.03, 0), (0.042, 0.09), (0.034, 0.09), (0, 0.08)],
    "jar": [(0, 0), (0.07, 0), (0.12, 0.1), (0.11, 0.2), (0.06, 0.25), (0.065, 0.28), (0, 0.28)],
    "vase": [(0, 0), (0.05, 0), (0.08, 0.08), (0.04, 0.2), (0.03, 0.3), (0.05, 0.33), (0, 0.33)],
}


def pot(kt, kind, loc, s=1.0, glaze=0, verts=7):
    prof = POT_PROFILES[kind]
    k.lathe("Pot" + kind, [(r * s, z * s) for r, z in prof], loc, M(f"Glaze{glaze}", GLAZES[glaze % len(GLAZES)]), verts=verts)


def pot_row(kt, x0, x1, y, z, n, kinds=("bowl", "jar", "cup", "vase"), start=0):
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        kind = kinds[(i + start) % len(kinds)]
        pot(kt, kind, (x, y, z), 1.0 + 0.15 * ((i + start) % 2), glaze=(i * 2 + start) % 6)


def plate_stack(kt, loc, n=5, r=0.13, glaze=1):
    x, y, z = loc
    for i in range(n):
        k.cyl("Plate", r, 0.022, (x, y, z + 0.011 + i * 0.024), M(f"Glaze{glaze}", GLAZES[glaze]), verts=8)


def blue_jar(kt, loc, h):
    """The big blue-glazed jar (a tsubo): a round shoulder, a short neck, a paler glaze run at the shoulder."""
    p = [(0, 0), (0.24, 0), (0.36, 0.2), (0.42, 0.45), (0.38, 0.68), (0.22, 0.86), (0.17, 0.92), (0.2, 1.0), (0, 1.0)]
    k.lathe("BlueJar", [(r * h, z * h) for r, z in p], loc, M("BlueGlaze", (0.22, 0.40, 0.70)), verts=18)
    x, y, z = loc
    wo.torus("JarRun", 0.385 * h, 0.03 * h, (x, y, z + 0.68 * h), M("BlueGlazePale", (0.56, 0.72, 0.88)), seg=18, minor_seg=4)


def pottery_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_pottery_lv1():
    """Pottery lv1: a straw mat laid on the ground with bowls, jars and cups set out, a low two-step shelf, stacks of
    plates, a red parasol and a stool."""
    k.reset()
    kt = pottery_kit(1001)
    k.box("Goza", (1.8, 1.1, 0.03), (0, -0.1, 0.015), kt.straw[1], bevel=0.01, segments=1)
    k.box("GozaEdge", (1.84, 0.06, 0.035), (0, -0.65, 0.018), kt.charred, bevel=0.005, segments=1)
    for zz, (y, n, st) in ((0.03, (-0.45, 6, 0)), (0.03, (-0.15, 5, 2))):
        pot_row(kt, -0.75, 0.75, y, zz, n, start=st)
    for step, z in enumerate((0.28, 0.54)):
        k.box("LowShelf", (1.6, 0.3, 0.04), (0, 0.25 + step * 0.1, z), kt.light, bevel=0.01, segments=1)
        pot_row(kt, -0.7, 0.7, 0.25 + step * 0.1, z + 0.02, 5, kinds=("jar", "vase", "bowl"), start=step)
    for x in (-0.78, 0.78):
        k.box("ShelfLeg", (0.05, 0.4, 0.54), (x, 0.3, 0.27), kt.dark, bevel=0, segments=1)
    plate_stack(kt, (0.95, -0.4, 0.0), 6, glaze=0)
    wo.parasol(kt, (-0.9, 0.3, 0.0), tilt=(-0.08, 0.12, 0))
    stool(kt, (1.0, 0.25, 0))
    return "stall_pottery_lv1"


def stall_pottery_lv2():
    """Pottery lv2: a stall with a brown board roof, three shelves of glazed pots along its back, bowls on the counter,
    a display table and a medium blue jar out front, the brown noren and two lanterns."""
    k.reset()
    kt = pottery_kit(1002)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("Umber", (0.60, 0.44, 0.32), grain=True), slab=kt.charred)
    shelf_wall(kt, 2.4, hd - 0.22, (1.2, 1.62), depth=0.28)
    for r, z in enumerate((1.22, 1.64)):
        pot_row(kt, -1.1, 1.1, hd - 0.22, z, 5, start=r)
    pot_row(kt, -1.1, 1.1, -hd + 0.25, counter + 0.035, 6, kinds=("bowl", "cup"), start=1)
    wo.noren(kt, (0, -hd - 0.08, top - 0.08), 2.4, 0.4, "noren_brown")
    tz = table(kt, (-1.75, -0.4, 0), 0.6, 0.9, h=0.6)
    for i in range(3):
        pot(kt, ("jar", "vase", "jar")[i], (-1.75, -0.75 + i * 0.32, tz), 1.3, glaze=i + 1)
    blue_jar(kt, (1.75, -0.5, 0), 0.62)
    plate_stack(kt, (1.7, 0.2, 0.0), 6, glaze=3)
    for x in (-1.0, 1.0):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=kt.paper_white, cord=0.26)
    return "stall_pottery_lv2"


def kiln(kt, loc, length=1.6, chimney_h=3.6):
    """A little climbing kiln beside the shop: a long clay hump with fire holes glowing, and its brick chimney."""
    x, y, z = loc
    side = 1 if x > 0 else -1  # the fire holes face away from the shop
    clay = M("KilnClay", (0.74, 0.52, 0.40))
    k.blob("Kiln", (0.95, length, 0.9), (x, y, z + 0.44), clay, subdiv=2)
    for i in range(3):
        k.box("FireHole", (0.04, 0.14, 0.12), (x + 0.45 * side, y - length / 2 + 0.35 + i * 0.45, z + 0.4), M("Coals", (0.98, 0.46, 0.22), glow=True), bevel=0)
    brick = M("Brick", (0.66, 0.36, 0.28))
    cy = y + length / 2 - 0.05
    k.cyl("Chimney", 0.3, chimney_h, (x, cy, z + chimney_h / 2), brick, verts=4, r2=0.2, rot=(0, 0, PI / 4))
    for f in (0.35, 0.7, 0.98):
        k.cyl("ChimneyBand", 0.31 - 0.1 * f, 0.06, (x, cy, z + chimney_h * f), kt.charred, verts=4, rot=(0, 0, PI / 4))
    smoke("KilnSmoke", (x, cy, z + chimney_h), (0.7, 1.1))
    for i in range(4):
        k.box("Firewood", (0.8, 0.09, 0.09), (x - 0.1 + (i % 2) * 0.1, y + length / 2 + 0.35, z + 0.05 + i * 0.09), kt.wood, bevel=0, rot=(0, 0, 0.05 * i))


def stall_pottery_lv3():
    """Pottery lv3: a potter's shop with a brown tiled roof, shelves and a counter of glazed ware, a big blue-glazed jar
    at the door, and its own little kiln with a brick chimney smoking beside it."""
    k.reset()
    kt = pottery_kit(1003)
    w, d = 3.2, 2.7
    top = wo.shop_box(kt, w, d, 2.05)
    tile_roof(kt, w, d, top, mat=M("TileUmber", (0.58, 0.40, 0.30)), rise=0.72)
    hd = d / 2 - 0.06
    cz = shop_counter(kt, w, hd)
    pot_row(kt, -1.2, 1.2, -hd + 0.38, cz, 8, kinds=("bowl", "cup", "bowl", "jar"))
    shelf_wall(kt, w - 0.5, hd - 0.22, (0.9, 1.3, 1.7), depth=0.28)
    for r, z in enumerate((0.92, 1.32, 1.72)):
        pot_row(kt, -1.2, 1.2, hd - 0.22, z, 6, start=r + 1)
    wo.noren(kt, (0, -d / 2, top - 0.12), 2.2, 0.42, "noren_brown")
    blue_jar(kt, (w / 2 + 0.05, -d / 2 - 0.5, 0), 1.1)
    kiln(kt, (-w / 2 - 0.55, 0.25, 0), length=1.9, chimney_h=3.7)
    tz = table(kt, (-0.75, -d / 2 - 0.6, 0), 1.0, 0.5, h=0.55)
    for i in range(3):
        pot(kt, ("jar", "vase", "jar")[i], (-1.05 + i * 0.3, -d / 2 - 0.6, tz), 1.25, glaze=i + 2)
    plate_stack(kt, (0.45, -d / 2 - 0.55, 0.0), 7, glaze=1)
    for x in (-w / 2 + 0.15, w / 2 - 0.15):
        chochin(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.7), s=0.95, paper=kt.paper_white, cord=0.25)
    for x in (-0.55, 0.55):
        chochin(kt, "Lantern", (x, -d / 2 - 0.3, top - 0.62), s=0.75, paper=kt.paper, cord=0.2)
    return "stall_pottery_lv3"


# === 11. fans and kites: folding and round fans, painted kites; lv3 a giant kite on the roof =======================

FANS = ("uchiwa_red", "uchiwa_blue", "uchiwa_white", "sensu_sky")
PLUM = (0.58, 0.40, 0.56)


def fan_grid(kt, x0, x1, z0, z1, y, cols, rows, size=0.3, face=-1, axis="X", offset=0):
    for r in range(rows):
        for c in range(cols):
            u = x0 + (x1 - x0) * (c + 0.5) / cols
            z = z0 + (z1 - z0) * (r + 0.5) / rows
            tex = FANS[(r * cols + c + offset) % 4]
            rot_extra = 0.15 * ((c + r) % 3 - 1)
            if axis == "X":
                k.card("Fan", tex, (size, size), (u, y + face * 0.012, z), (PI / 2, rot_extra, 0 if face < 0 else PI))
            else:
                k.card("Fan", tex, (size, size), (y + face * 0.012, u, z), (PI / 2, rot_extra, -PI / 2 if face > 0 else PI / 2))


def kite(kt, loc, size, tex, tilt=0.0, yaw=0.0, tails=True, frame_mat=None):
    """A painted kite on its bamboo frame (cards for the picture), with two long paper tails."""
    x, y, z = loc
    from mathutils import Matrix
    R = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(PI / 2 - tilt, 3, "X")
    k.card("Kite", tex, (size, size), (x, y, z), (PI / 2 - tilt, 0, yaw))
    back = R @ Vector((0, 0, 0.012))
    bam = frame_mat or kt.bamboo
    for dx in (-0.35, 0.35):
        p = R @ Vector((dx * size, -0.5 * size, 0.015))
        start = Vector((x, y, z)) + p
        pts = [start + Vector((0.03 * i * (1 if dx > 0 else -1), 0.0, -0.18 * i * size)) for i in range(5)]
        if tails:
            wo.sweep("KiteTail", [tuple(q) for q in pts], 0.06 * size, 0.008, M("KiteTail" + ("R" if dx > 0 else "B"), (0.86, 0.30, 0.24) if dx > 0 else (0.30, 0.42, 0.70)),
                     upright=True)
    for a in (PI / 4, -PI / 4):  # the crossed spars behind the paper
        d = R @ Vector((math.cos(a), math.sin(a), 0))
        c = Vector((x, y, z)) + back
        wo.beam("KiteSpar", tuple(c - d * size * 0.68), tuple(c + d * size * 0.68), 0.018, 0.018, bam)


def fans_kit(seed):
    kt = wo.Kit(seed)
    return kt


def stall_fans_kites_lv1():
    """Fans and kites lv1: a bamboo rack hung with round and folding fans and a kite on top, a plum-clothed table of
    open fans, a lantern."""
    k.reset()
    kt = fans_kit(1101)
    for x in (-0.7, 0.7):
        k.cyl("RackPole", 0.035, 2.0, (x, 0.3, 1.0), kt.bamboo, verts=6)
    for z in (0.95, 1.4, 1.85):
        k.cyl("RackBar", 0.025, 1.5, (0, 0.3, z), kt.bamboo, verts=6, rot=(0, PI / 2, 0))
    fan_grid(kt, -0.65, 0.65, 0.75, 1.8, 0.3, 4, 2, size=0.34)
    kite(kt, (0, 0.28, 2.35), 0.6, "kite_crane", tilt=0.0)
    tz = table(kt, (0, -0.3, 0), 1.2, 0.5, h=0.7, cloth=M("ClothPlum", PLUM))
    for i in range(4):
        k.card("TableFan", FANS[i], (0.3, 0.3), (-0.42 + i * 0.28, -0.3, tz + 0.01), (0.15, 0, 0.2 * (i - 1.5)), shadow=False)
    chochin(kt, "Lantern", (0.72, -0.05, 1.2), s=0.75, paper=kt.paper_white, cord=0.55)
    k.box("LanternArm", (0.06, 0.34, 0.05), (0.72, 0.12, 1.93), kt.dark, bevel=0, segments=1)
    return "stall_fans_kites_lv1"


def stall_fans_kites_lv2():
    """Fans and kites lv2: a stall with a plum board roof, fans hung along its front and its side boards, kites flying
    from poles at both front corners, fans on the counter and a string of lanterns."""
    k.reset()
    kt = fans_kit(1102)
    top, counter, hd = frame(kt, 2.8, 1.8, roof="boards", roof_mats=k.tones("Plum", PLUM, grain=True), slab=kt.dark)
    fan_grid(kt, -1.2, 1.2, top - 0.45, top - 0.12, -hd - 0.08, 7, 1, size=0.3)
    k.box("FanRail", (2.6, 0.04, 0.04), (0, -hd - 0.08, top - 0.1), kt.dark, bevel=0, segments=1)
    fan_grid(kt, -1.1, 1.1, 1.1, 1.9, hd - 0.03, 6, 2, size=0.32)
    for sx in (-1, 1):
        k.box("SideBoard", (0.04, 1.4, 0.95), (sx * (1.4 - 0.06), 0, 1.42), kt.pale[1], bevel=0, segments=1)
        fan_grid(kt, -0.6, 0.6, 1.0, 1.85, sx * (1.4 - 0.04), 2, 2, size=0.34, face=sx, axis="Y", offset=sx + 1)
        k.cyl("KitePole", 0.03, 2.9, (sx * 1.75, -hd - 0.1, 1.45), kt.bamboo, verts=6)
        k.box("PoleFoot", (0.2, 0.2, 0.1), (sx * 1.75, -hd - 0.1, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
        kite(kt, (sx * 1.75, -hd - 0.14, 2.6), 0.62, ("kite_crane", "kite_carp")[sx > 0], tilt=0.15)
    for i in range(5):
        k.card("TableFan", FANS[i % 4], (0.3, 0.3), (-1.0 + i * 0.5, -hd + 0.25, counter + 0.05), (0.2, 0, 0.2 * (i - 2)), shadow=False)
    lantern_string(kt, (-1.45, -hd - 0.36, top + 0.0), (1.45, -hd - 0.36, top + 0.0), 4, s=0.8, paper=[kt.paper_white, M("LanternPlum", (0.86, 0.66, 0.84), glow=True)])
    return "stall_fans_kites_lv2"


def stall_fans_kites_lv3():
    """Fans and kites lv3: a grand stall with a plum roof and a giant painted kite mounted on its ridge with long tails,
    fans along the front and sides, kites on poles, banners and strings of lanterns."""
    k.reset()
    kt = fans_kit(1103)
    w, d = 3.6, 2.4
    top, counter, hd = frame(kt, w, d, top=2.15, roof="boards", roof_mats=k.tones("Plum", PLUM, grain=True), slab=kt.dark, rise=0.5)
    fan_grid(kt, -1.6, 1.6, top - 0.45, top - 0.12, -hd - 0.08, 9, 1, size=0.3)
    k.box("FanRail", (w - 0.2, 0.04, 0.04), (0, -hd - 0.08, top - 0.1), kt.dark, bevel=0, segments=1)
    fan_grid(kt, -1.5, 1.5, 1.1, 2.0, hd - 0.03, 8, 2, size=0.32)
    for sx in (-1, 1):
        k.box("SideBoard", (0.04, d - 0.4, 1.0), (sx * (w / 2 - 0.06), 0, 1.45), kt.pale[1], bevel=0, segments=1)
        fan_grid(kt, -0.9, 0.9, 1.0, 1.9, sx * (w / 2 - 0.04), 3, 2, size=0.34, face=sx, axis="Y", offset=sx + 1)
        k.cyl("KitePole", 0.03, 3.0, (sx * (w / 2 + 0.12), -hd - 0.45, 1.5), kt.bamboo, verts=6)
        k.box("PoleFoot", (0.2, 0.2, 0.1), (sx * (w / 2 + 0.12), -hd - 0.45, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
        kite(kt, (sx * (w / 2 + 0.12), -hd - 0.49, 2.7), 0.62, ("kite_carp", "kite_crane")[sx > 0], tilt=0.15)
    for i in range(7):
        k.card("TableFan", FANS[i % 4], (0.3, 0.3), (-1.4 + i * 0.47, -hd + 0.25, counter + 0.05), (0.2, 0, 0.2 * (i - 3)), shadow=False)
    ridge_z = top + 0.06 + 0.5
    for x in (-0.55, 0.55):
        k.box("KiteStand", (0.08, 0.08, 0.9), (x, 0.0, ridge_z + 0.4), kt.dark, bevel=0, segments=1, rot=(-0.2, 0, 0))
    kite(kt, (0, -0.12, ridge_z + 1.0), 1.75, "kite_carp", tilt=0.2, frame_mat=kt.dark)
    plum = M("LanternPlum", (0.86, 0.66, 0.84), glow=True)
    lantern_string(kt, (-w / 2 - 0.2, -hd - 0.4, top - 0.02), (w / 2 + 0.2, -hd - 0.4, top - 0.02), 6, s=0.8, paper=[kt.paper_white, plum])
    return "stall_fans_kites_lv3"


# === 12. fortune: an omikuji booth, tied paper fortunes, a little bell; lv3 a mini shrine booth ====================

VERMILION = wo.VERMILION


def omikuji_box(kt, loc, s=1.0):
    """The hexagonal fortune box you shake: red lacquer, a gold band, a dark lid."""
    x, y, z = loc
    k.cyl("Omikuji", 0.1 * s, 0.32 * s, (x, y, z + 0.16 * s), M("RedLacquer", (0.76, 0.22, 0.18)), verts=6)
    k.cyl("OmikujiBand", 0.103 * s, 0.04 * s, (x, y, z + 0.22 * s), M("Gold", GOLD), verts=6)
    k.cyl("OmikujiLid", 0.104 * s, 0.03 * s, (x, y, z + 0.33 * s), kt.charred, verts=6)


def fortune_rack(kt, x0, x1, y, z0, rows=3, step=0.22, posts=True, axis="X"):
    """A rack of cords tied thick with folded paper fortunes (the white knots people leave behind)."""
    paper = M("FortunePaper", (0.99, 0.97, 0.92))
    length = abs(x1 - x0)
    mid = (x0 + x1) / 2
    if posts:
        for u in (x0, x1):
            loc = (u, y) if axis == "X" else (y, u)
            k.box("RackPost", (0.07, 0.07, z0 + rows * step + 0.1), (loc[0], loc[1], (z0 + rows * step + 0.1) / 2), kt.dark, bevel=0.01, segments=1)
    for r in range(rows):
        z = z0 + r * step + 0.1
        size = (length, 0.025, 0.025) if axis == "X" else (0.025, length, 0.025)
        k.box("RackCord", size, (mid, y, z) if axis == "X" else (y, mid, z), M("Rope", wo.ROPE_DARK), bevel=0, segments=1)
        n = int(length / 0.055)
        for i in range(n):
            u = min(x0, x1) + (i + 0.5) * length / n
            loc = (u, y, z - 0.03) if axis == "X" else (y, u, z - 0.03)
            k.box("Fortune", (0.03, 0.02, 0.07) if axis == "X" else (0.02, 0.03, 0.07), loc, paper, bevel=0,
                  rot=(kt.rnd.uniform(-0.2, 0.2), kt.rnd.uniform(-0.3, 0.3), 0))


def shrine_bell(kt, loc, s=1.0, rope=1.0):
    """A shrine bell (suzu) with its long red-and-white rope (the bell sits at loc, the rope hangs below)."""
    x, y, z = loc
    sphere("Suzu", 0.09 * s, (x, y, z), M("Gold", GOLD), seg=10, rings=6)
    k.box("SuzuSlot", (0.1 * s, 0.02, 0.012 * s), (x, y - 0.08 * s, z - 0.03 * s), kt.charred, bevel=0)
    k.cyl("SuzuCord", 0.01, 0.2, (x, y, z + 0.18 * s), kt.dark, verts=4)
    for dx, m in ((-0.018, M("RopeRed", (0.86, 0.26, 0.22))), (0.018, M("RopeWhite", (0.98, 0.96, 0.92)))):
        k.cyl("BellRope", 0.02 * s, rope, (x + dx * s, y, z - 0.09 * s - rope / 2), m, verts=6)


def shimenawa(kt, x0, x1, y, z, thick=0.07, sag=0.12, shide=3):
    """A thick twisted straw rope with zigzag paper streamers (shide)."""
    pts = [(x0 + (x1 - x0) * i / 8, y, z - sag * math.sin(PI * i / 8)) for i in range(9)]
    tube("Shimenawa", pts, [thick * (0.7 + 0.3 * math.sin(PI * i / 8)) for i in range(9)], kt.straw[0], sides=6)
    paper = M("Shide", (0.99, 0.98, 0.95))
    for j in range(shide):
        t = (j + 0.5) / shide
        x = x0 + (x1 - x0) * t
        zz = z - sag * math.sin(PI * t) - thick
        for i in range(4):
            k.box("Shide", (0.07, 0.008, 0.07), (x + (0.03 if i % 2 else -0.03), y, zz - 0.04 - i * 0.065), paper, bevel=0)


def andon(kt, loc, h=1.1):
    """A standing paper lantern (andon) on a wooden post, lit at night."""
    x, y, z = loc
    k.box("AndonPost", (0.08, 0.08, h - 0.3), (x, y, z + (h - 0.3) / 2), kt.dark, bevel=0.01, segments=1)
    k.box("AndonPaper", (0.26, 0.26, 0.34), (x, y, z + h - 0.12), kt.shoji, bevel=0.01, segments=1)
    for zz in (h - 0.3, h + 0.06):
        k.box("AndonFrame", (0.3, 0.3, 0.04), (x, y, z + zz), kt.dark, bevel=0.008, segments=1)


def fortune_kit(seed, vermilion_trim=True):
    kt = wo.Kit(seed)
    if vermilion_trim:
        kt.dark = M("Vermilion", VERMILION)
    return kt


def stall_fortune_lv1():
    """Fortune lv1: a small red-clothed table with the hexagonal fortune box, a little rack of tied paper fortunes, a
    shrine bell on a post with its rope, and a red-banded lantern."""
    k.reset()
    kt = fortune_kit(1201, vermilion_trim=False)
    tz = table(kt, (-0.25, -0.15, 0), 1.0, 0.55, h=0.75, cloth=M("ClothRed", (0.80, 0.24, 0.20)))
    omikuji_box(kt, (-0.45, -0.15, tz), 1.0)
    k.box("FortuneTray", (0.3, 0.2, 0.03), (-0.05, -0.18, tz + 0.015), kt.light, bevel=0.006, segments=1)
    card_front("Emblem", "emblem_fortune", (0.32, 0.32), (-0.25, -0.45, 0.55), back=False)
    fortune_rack(kt, 0.45, 1.15, 0.05, 0.6, rows=3, step=0.25)
    vermilion = M("Vermilion", VERMILION)
    k.box("BellPost", (0.09, 0.09, 2.0), (-0.95, 0.25, 1.0), vermilion, bevel=0.015, segments=1)
    k.box("BellArm", (0.07, 0.4, 0.07), (-0.95, 0.07, 1.95), vermilion, bevel=0.01, segments=1)
    shrine_bell(kt, (-0.95, -0.1, 1.65), 1.0, rope=0.9)
    chochin(kt, "Lantern", (0.8, 0.05, 1.4), s=0.75, paper=kt.paper_white, band=M("LanternBandRed", (0.80, 0.24, 0.20)), cord=0.12)
    k.box("LanternArm", (0.6, 0.05, 0.05), (0.8, 0.05, 1.86), kt.dark, bevel=0, segments=1)
    return "stall_fortune_lv1"


def stall_fortune_lv2():
    """Fortune lv2: a stall with vermilion posts and a dark board roof, two fortune boxes on the counter, a straw rope
    with paper streamers across the front, a bell, racks of tied fortunes at both sides and red-banded lanterns."""
    k.reset()
    kt = fortune_kit(1202)
    top, counter, hd = frame(kt, 2.6, 1.7, roof="boards", roof_mats=k.tones("Bark", (0.50, 0.36, 0.30), grain=True), slab=kt.charred,
                             gable=kt.light)
    for x in (-0.6, 0.6):
        omikuji_box(kt, (x, -hd + 0.28, counter + 0.035), 1.1)
    shimenawa(kt, -1.25, 1.25, -hd - 0.1, top - 0.08, thick=0.06, sag=0.1, shide=4)
    shrine_bell(kt, (0.0, -hd - 0.1, top - 0.32), 1.1, rope=0.8)
    fortune_rack(kt, -0.75, 0.55, 1.75, 0.45, rows=3, step=0.28, axis="Y")
    fortune_rack(kt, -2.05, -1.35, -0.95, 0.35, rows=3, step=0.28)  # the fortune tree out front
    band = M("LanternBandRed", (0.80, 0.24, 0.20))
    for x in (-1.0, 1.0):
        chochin(kt, "Lantern", (x, -hd - 0.34, top - 0.66), s=0.85, paper=kt.paper_white, band=band, cord=0.26)
    return "stall_fortune_lv2"


def stall_fortune_lv3():
    """Fortune lv3: a mini shrine-style booth: vermilion posts on a stone base with steps, a vermilion roof with crossed
    chigi and katsuogi on the ridge, a straw rope with streamers and a big bell, an offering box, fortune boxes, long
    racks of tied fortunes either side, hanging and standing lanterns."""
    k.reset()
    kt = fortune_kit(1203)
    w, d, top = 3.0, 2.2, 2.25
    k.stone_band("Base", (w + 0.3, d + 0.3, 0.3), (0, 0, 0), kt.stones, kt.rnd)
    for i in range(2):
        k.box("Step", (1.2, 0.3, 0.1 + i * 0.1), (0, -(d + 0.3) / 2 - 0.3 + i * 0.15, 0.05 + i * 0.05), kt.stones[i], bevel=0.02, segments=1)
    n = int(w / 0.25)
    for i in range(n):
        k.box("Deck", ((w - 0.1) / n - 0.012, d - 0.1, 0.035), (-w / 2 + 0.05 + (i + 0.5) * (w - 0.1) / n, 0, 0.32), kt.rnd.choice(kt.pale), bevel=0)
    hw, hd = w / 2 - 0.08, d / 2 - 0.08
    for x in (-hw, hw):
        for y in (-hd, hd):
            wo.post(kt, x, y, 0.32, top, size=0.14)
    for y in (-hd, hd):
        k.box("Beam", (w + 0.1, 0.14, 0.16), (0, y, top - 0.05), kt.dark, bevel=0.025, segments=1)
        k.box("Nuki", (w + 0.3, 0.1, 0.1), (0, y, top - 0.45), kt.dark, bevel=0.02, segments=1)
    for x in (-hw, hw):
        k.box("BeamSide", (0.14, d + 0.1, 0.15), (x, 0, top - 0.05), kt.dark, bevel=0.025, segments=1)
    k.slats("Slat", -hw + 0.08, hw - 0.08, 0.36, top - 0.5, hd, kt.planks, kt.rnd, face=1)
    vermilion_tones = k.tones("VermilionRoof", (0.86, 0.34, 0.24), spread=0.06)
    rise = 0.75
    k.board_roof("Roof", w + 0.1, d, rise, (0, 0, top + 0.04), M("RoofEdge", (0.30, 0.24, 0.22)), vermilion_tones, kt.rnd, overhang=0.42, thickness=0.14)
    for x in (-(w + 0.1) / 2, (w + 0.1) / 2):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, rise - 0.02)], 0.06, (x, 0, top + 0.04), kt.light, bevel=0.012)
    ridge = top + 0.04 + rise + 0.1
    for sx in (-1, 1):  # chigi: crossed boards at the ridge ends
        for t in (-1, 1):
            k.box("Chigi", (0.08, 0.06, 0.75), (sx * ((w + 0.1) / 2 + 0.38), t * 0.12, ridge + 0.2), kt.dark, bevel=0.01, segments=1, rot=(t * 0.55, 0, 0))
    for x in (-0.7, 0.0, 0.7):  # katsuogi logs across the ridge, gold-capped
        k.cyl("Katsuogi", 0.09, 0.5, (x, 0, ridge + 0.12), M("Bark", (0.40, 0.30, 0.26)), verts=8, rot=(PI / 2, 0, 0))
        for t in (-1, 1):
            k.cyl("KatsuogiCap", 0.092, 0.03, (x, t * 0.25, ridge + 0.12), M("Gold", GOLD), verts=8, rot=(PI / 2, 0, 0))
    shimenawa(kt, -hw - 0.05, hw + 0.05, -hd - 0.12, top - 0.18, thick=0.1, sag=0.16, shide=5)
    shrine_bell(kt, (0.0, -hd - 0.12, top - 0.45), 1.5, rope=1.1)
    # the counter: fortune boxes on a low lacquered table, the offering box below the steps
    k.box("FortuneCounter", (1.8, 0.5, 0.06), (0, -hd + 0.5, 1.0), kt.light, bevel=0.015, segments=1)
    k.box("FortuneCounterFront", (1.7, 0.04, 0.6), (0, -hd + 0.27, 0.68), M("RedLacquer", (0.76, 0.22, 0.18)), bevel=0, segments=1)
    for x in (-0.55, 0.0, 0.55):
        omikuji_box(kt, (x, -hd + 0.5, 1.03), 1.1)
    k.box("Saisen", (0.8, 0.45, 0.4), (0, -d / 2 - 0.15, 0.5), kt.charred, bevel=0.02, segments=1)
    k.box("SaisenTop", (0.84, 0.49, 0.04), (0, -d / 2 - 0.15, 0.72), kt.light, bevel=0.01, segments=1)
    for i in range(6):
        k.box("SaisenSlat", (0.76, 0.04, 0.02), (0, -d / 2 - 0.33 + i * 0.07, 0.745), kt.dark, bevel=0)
    for sx in (-1, 1):
        fortune_rack(kt, -0.95, 0.65, sx * (w / 2 + 0.45), 0.0, rows=5, step=0.24, axis="Y")
        andon(kt, (sx * 1.2, -d / 2 - 0.75, 0.0), h=1.15)
    band = M("LanternBandRed", (0.80, 0.24, 0.20))
    for x in (-1.1, -0.45, 0.45, 1.1):
        chochin(kt, "Lantern", (x, -hd - 0.45, top - 0.8), s=0.75, paper=kt.paper_white, band=band, cord=0.35)
    k.box("LanternBar", (w + 0.2, 0.05, 0.05), (0, -hd - 0.45, top - 0.13), kt.dark, bevel=0, segments=1)
    for sx in (-1, 1):
        k.box("LanternBarArm", (0.05, 0.4, 0.05), (sx * (w / 2 + 0.05), -hd - 0.27, top - 0.13), kt.dark, bevel=0, segments=1)
    return "stall_fortune_lv3"


# === build =========================================================================================================

# --- D918 (the owner: "the animals and bugs in storage: a bug seller's stall, cages to display") -----------------------

def mushikago(kt, loc, s=1.0, firefly=False, hang=0.0):
    """An insect cage (mushikago): a little bamboo box of thin bars under a peaked lid, a cricket or two inside, or a
    cloud of fireflies glowing green-gold at night; `hang` > 0 hangs it from a cord that long."""
    x, y, z = loc
    w, h = 0.26 * s, 0.24 * s
    bamboo = kt.bamboo
    k.box("CageBase", (w, w, 0.025 * s), (x, y, z + 0.0125 * s), kt.light, bevel=0.005, segments=1)
    for cx in (-1, 1):
        for cy in (-1, 1):
            k.cyl("CagePost", 0.012 * s, h, (x + cx * w / 2, y + cy * w / 2, z + h / 2), bamboo, verts=5)
    for i in range(1, 6):  # (thin bars on the front and the back, the sides)
        t = -w / 2 + i * w / 6
        for side in (-1, 1):
            k.cyl("CageBar", 0.004 * s, h, (x + t, y + side * w / 2, z + h / 2), bamboo, verts=4)
            k.cyl("CageBar", 0.004 * s, h, (x + side * w / 2, y + t, z + h / 2), bamboo, verts=4)
    k.cyl("CageLid", w * 0.78, 0.09 * s, (x, y, z + h + 0.045 * s), kt.light, verts=4, r2=0.02 * s, rot=(0, 0, PI / 4))
    if hang > 0.0:
        k.cyl("CageCord", 0.006, hang, (x, y, z + h + 0.09 * s + hang / 2), k.mat("Cord", (0.3, 0.2, 0.12)), verts=4)
    if firefly:
        glow = M("FireflyGlow", (0.86, 1.0, 0.42), glow=True)
        for i, (dx, dy, dz) in enumerate(((-0.05, 0.03, 0.08), (0.06, -0.04, 0.13), (0.0, 0.05, 0.17), (0.04, 0.04, 0.06), (-0.06, -0.05, 0.15))):
            sphere(f"Firefly{i}", 0.018 * s, (x + dx * s, y + dy * s, z + dz * s), glow, seg=6, rings=4)
    else:
        bug = M("Cricket", (0.32, 0.24, 0.14))
        sphere("Cricket", 0.03 * s, (x, y, z + 0.04 * s), bug, seg=6, rings=4, scale=(1.6, 0.8, 0.7))
        k.box("CageLeaf", (0.1 * s, 0.06 * s, 0.006), (x + 0.03 * s, y - 0.03 * s, z + 0.03 * s), M("Leaf", (0.42, 0.62, 0.30)), bevel=0)


def stall_bugs_lv1():
    """D918 Bug seller (mushi-uri) lv1: an Edo cricket seller's stand: a carrying frame hung with insect cages, a low
    table of cages, a firefly cage glowing, under a small leaf-green canopy."""
    k.reset()
    kt = wo.Kit(811)
    wo.canopy(kt, 2.2, 1.4, 1.9, [(-1.0, -0.62), (-1.0, 0.58), (1.0, -0.62), (1.0, 0.58)], cloth_colour=(0.52, 0.66, 0.40))
    table(kt, (0.0, 0.1, 0), 1.3, 0.55, h=0.62)
    for i, x in enumerate((-0.45, -0.15, 0.15, 0.45)):
        mushikago(kt, (x, 0.1, 0.62), s=0.95, firefly=(i == 2))
    k.cyl("HangBar", 0.025, 1.9, (0, 0.55, 1.55), kt.bamboo, verts=6, rot=(0, PI / 2, 0))
    for i, x in enumerate((-0.65, -0.2, 0.25, 0.7)):
        mushikago(kt, (x, 0.55, 1.08), s=0.8, firefly=(i % 2 == 0), hang=0.3)
    stool(kt, (-1.15, -0.25, 0))
    return "stall_bugs_lv1"


def stall_bugs_lv2():
    """D918 lv2: a deck under a green-and-cream awning, rails of hanging cages (fireflies lit at night), shelves of
    cages and a beetle box on the counter, a sign."""
    k.reset()
    kt = wo.Kit(812)
    ridge, hd = awning_frame(kt, 3.0, 2.1, 2.05, ((0.52, 0.66, 0.40), CREAM))
    table(kt, (0.0, 0.3, 0), 2.0, 0.6, h=0.75)
    for i, x in enumerate((-0.75, -0.4, -0.05, 0.3, 0.65)):
        mushikago(kt, (x, 0.3, 0.75), s=1.0, firefly=(i in (1, 3)))
    k.box("BeetleBox", (0.4, 0.28, 0.12), (0.95, 0.3, 0.81), kt.wood, bevel=0.02, segments=1)
    for i, x in enumerate((-1.1, -0.55, 0.0, 0.55, 1.1)):
        mushikago(kt, (x, -hd - 0.15, 1.2), s=0.85, firefly=(i % 2 == 0), hang=0.32)
    for x in (-1.25, 1.3):
        stool(kt, (x, -hd - 0.45, 0))
    return "stall_bugs_lv2"


def stall_bugs_lv3():
    """D918 lv3: the lv2 stall and, in front, a tall bamboo frame of tiers of glowing firefly cages (a firefly tower,
    lovely at night), more cages along the eave."""
    k.reset()
    kt = wo.Kit(813)
    import bpy as _b
    before = set(_b.data.objects)
    ridge, hd = awning_frame(kt, 3.6, 2.2, 2.2, ((0.52, 0.66, 0.40), CREAM), rise=0.45, posts=2)
    table(kt, (0.0, 0.3, 0), 2.4, 0.6, h=0.75)
    for i, x in enumerate((-0.95, -0.55, -0.15, 0.25, 0.65, 1.05)):
        mushikago(kt, (x, 0.3, 0.75), s=1.0, firefly=(i % 2 == 1))
    for i, x in enumerate((-1.4, -0.7, 0.0, 0.7, 1.4)):
        mushikago(kt, (x, -1.42, 1.3), s=0.85, firefly=True, hang=0.3)
    for o in set(_b.data.objects) - before:
        o.location.y += 0.7
    tx, ty = 0.0, -1.35
    for sx in (-1, 1):
        k.cyl("TowerPole", 0.04, 2.5, (tx + sx * 0.55, ty, 1.25), kt.bamboo, verts=6)
        k.box("PoleFoot", (0.2, 0.2, 0.1), (tx + sx * 0.55, ty, 0.05), k.mat("StoneDark", wo.STONE_DARK), bevel=0.02, segments=1)
    for tier, z in enumerate((0.55, 1.15, 1.75)):
        k.box("TowerShelf", (1.2, 0.36, 0.04), (tx, ty, z), kt.light, bevel=0.01, segments=1)
        for j in range(3 - (tier == 2)):
            mushikago(kt, (tx - 0.35 + j * 0.35 + (0.17 if tier == 2 else 0.0), ty, z + 0.02), s=0.9, firefly=True)
    k.cyl("TowerTop", 0.035, 1.3, (tx, ty, 2.45), kt.bamboo, verts=6, rot=(0, PI / 2, 0))
    return "stall_bugs_lv3"


def firefly_cage_a():
    """D918 decoration: a firefly cage on a little lacquered stand, its fireflies lit at night."""
    k.reset()
    kt = wo.Kit(821)
    k.box("Stand", (0.42, 0.42, 0.5), (0, 0, 0.25), k.mat("Lacquer", (0.42, 0.14, 0.10)), bevel=0.03)
    mushikago(kt, (0, 0, 0.5), s=1.4, firefly=True)
    return "firefly_cage_a"


def cricket_cage_a():
    """D918 decoration: a cricket cage on a low bamboo stand, a second hung from a little post (their song on the
    evening breeze)."""
    k.reset()
    kt = wo.Kit(822)
    k.box("Stand", (0.5, 0.36, 0.35), (0, 0, 0.175), kt.wood, bevel=0.03)
    mushikago(kt, (-0.08, 0, 0.35), s=1.3)
    k.cyl("Post", 0.025, 1.3, (0.22, 0.05, 0.65), kt.bamboo, verts=6)
    k.cyl("Arm", 0.02, 0.35, (0.22, -0.12, 1.28), kt.bamboo, verts=6, rot=(PI / 2, 0, 0))
    mushikago(kt, (0.22, -0.28, 0.88), s=1.0, hang=0.3)
    return "cricket_cage_a"


def hare_pen_a():
    """D918 decoration: a little round pen of woven bamboo for a wild hare, straw inside, a carrot and a water bowl."""
    k.reset()
    kt = wo.Kit(823)
    r = 0.75
    for i in range(18):
        a = i / 18 * 2 * PI
        k.cyl("PenStake", 0.025, 0.45, (math.cos(a) * r, math.sin(a) * r, 0.225), kt.bamboo, verts=5)
    for z in (0.18, 0.38):
        wo.torus("PenRing", r, 0.02, (0, 0, z), kt.bamboo, seg=24, minor_seg=4)
    k.cyl("Straw", r - 0.04, 0.06, (0, 0, 0.03), M("Straw", (0.88, 0.76, 0.44)), verts=20)
    hare = M("HareFur", (0.62, 0.48, 0.34))
    sphere("HareBody", 0.17, (0.05, 0.05, 0.17), hare, seg=10, rings=6, scale=(1.35, 0.95, 0.9))
    sphere("HareHead", 0.1, (-0.17, 0.05, 0.27), hare, seg=8, rings=6)
    for e in (-1, 1):
        k.box("HareEar", (0.035, 0.02, 0.16), (-0.19, 0.05 + e * 0.035, 0.41), hare, bevel=0.01, segments=1, rot=(e * 0.15, 0.2, 0))
    k.cyl("Carrot", 0.025, 0.16, (0.3, -0.25, 0.08), M("Carrot", (0.94, 0.50, 0.18)), verts=6, r2=0.005, rot=(0, PI / 2, 0.4))
    k.cyl("Bowl", 0.09, 0.05, (0.3, 0.3, 0.085), kt.light, verts=12)
    return "hare_pen_a"


TYPES = ("yakitori", "takoyaki", "sushi", "oden", "taiyaki", "sake", "goldfish", "masks", "flowers", "pottery", "fans_kites", "fortune", "bugs")
OBJECTS = {f"stall_{t}_lv{lv}": globals()[f"stall_{t}_lv{lv}"] for t in TYPES for lv in (1, 2, 3) if f"stall_{t}_lv{lv}" in globals()}
OBJECTS.update({f.__name__: f for f in (firefly_cage_a, cricket_cage_a, hare_pen_a)})  # (D918)


def triangles():
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH":
            m = o.evaluated_get(dg).to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
    return tris


def bounds():
    pts = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    return lo, hi


def build(name):
    out_id = OBJECTS[name]()
    wo.chunky_tile_ends()
    shop_dress.dress(out_id)  # (D540: half open, its signature on top)
    tris = triangles()
    lo, hi = bounds()
    k.export(os.path.join(OUT, out_id + ".glb"))
    print(f"OBJECT {out_id} triangles {tris} size {hi[0] - lo[0]:.2f} x {hi[1] - lo[1]:.2f} x {hi[2]:.2f} "
          f"(x {lo[0]:.2f}..{hi[0]:.2f}, y {lo[1]:.2f}..{hi[1]:.2f}, z {lo[2]:.2f})")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(OBJECTS):
        build(name)
