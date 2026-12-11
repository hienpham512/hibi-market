"""Polish-03 #29 (the owner: "every farmhouse decoration needs its icon art; add many more decorations: normal ones,
ones with glowing lights, and animated ones"), and the realistic rule for all art: the farmhouse's furniture rebuilt
from real parts with the goods' painted surfaces (tools/blender/item_icons_real.py: wood grain, glaze, paper fibre,
metal), at its real size; the 13 first pieces redrawn and 14 new ones. Parts named Anim* move in the game
(FarmhouseInterior._animate: AnimSwing, AnimWave, AnimSpin, AnimTail, AnimFlicker); lamps glow (their light is the
game's). The pictures (furniture_<id>) are taken from these models by tools/capture_icons.sh.

  ICON_OUT=<dir> blender -b --factory-startup --python tools/blender/furniture_real.py -- [ids]

Writes <ICON_OUT>/<id>.glb (copied to assets/models/furniture). Base at z=0, front -Y (Godot +Z), metres.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import item_icons_real as ir  # noqa: E402
from mathutils import Vector  # noqa: E402

rgb = ir.rgb
WOOD = rgb(150, 104, 62)
WOOD_DARK = rgb(92, 60, 38)
WOOD_LIGHT = rgb(206, 170, 120)
HINOKI = rgb(222, 196, 150)
PAPER = rgb(246, 238, 216)
IRON = rgb(52, 48, 46)
LACQUER = rgb(150, 36, 30)


_DENSIFY = ir._densify
ir._densify = lambda o, target=0.006: None if o.name.startswith(("Book", "Grid", "Hour", "Kasuri", "Line")) else _DENSIFY(o, 0.04)
# (furniture is metres, not a 10 cm good: 4 cm is fine enough; the many small flat parts not at all)


def finish(name):
    """item_icons_real's finish, but the moving parts (Anim*) painted on their own and kept apart, each turning round
    its pivot: a swinging part from its top, a waving paw from its shoulder, a fish round the bowl's axis, a tail from
    where it leaves the body (o["pivot"]); a flickering firefly from its middle."""
    parts = list(ir.cp.PARTS)
    height = max((o.location.z + o.dimensions.z / 2) for o, _ in parts)
    ir.cp.RADIUS[0] = max(0.08, max(max(abs(o.location.x) + o.dimensions.x / 2, abs(o.location.y) + o.dimensions.y / 2) for o, _ in parts))
    moving = [pc for pc in parts if pc[0].name.startswith("Anim")]
    for o, c in moving:
        nm = o.name
        pivot = tuple(o["pivot"]) if "pivot" in o else None
        ir.cp.PARTS[:] = [(o, c)]
        ir.dfinish(height)
        ob = bpy.context.view_layer.objects.active
        ob.name = nm
        pts = [ob.matrix_world @ Vector(b) for b in ob.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        mid = (lo + hi) / 2
        if pivot is None:
            if nm.startswith("AnimSwing"):
                pivot = (mid.x, mid.y, hi.z)
            elif nm.startswith("AnimWave"):
                pivot = (mid.x, mid.y, lo.z)
            elif nm.startswith("AnimSpin"):
                pivot = (0.0, 0.0, mid.z)
            else:
                pivot = tuple(mid)
        bpy.context.scene.cursor.location = pivot
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ir.cp.PARTS[:] = [pc for pc in parts if not pc[0].name.startswith("Anim")]
    ir.dfinish(height)
    ir._export(name)


def board(name, size, loc, c=WOOD, rot=(0, 0, 0), axis="x"):
    return ir.pat(ir.box(name, size, loc, c, bevel=0.006, rot=rot), "grain", axis=axis)


def kotatsu():
    rnd = ir._plant_start(601)
    ir.pat(ir.box("Quilt", (0.98, 0.98, 0.3), (0, 0, 0.16), rgb(196, 86, 72), bevel=0.06), "fibre", weave=True)
    for i in range(6):  # (the quilt's pattern: indigo kasuri squares)
        ir.box(f"Kasuri{i}", (0.08, 0.005, 0.08), (-0.3 + i * 0.12, -0.492, 0.18), rgb(52, 64, 110), bevel=0.002)
    board("Top", (0.92, 0.92, 0.035), (0, 0, 0.34), WOOD)
    ir.pat(ir.lath("Basket", [(0, 0), (0.12, 0), (0.14, 0.05), (0, 0.05)], (0.08, 0.04, 0.36), rgb(196, 160, 96)), "fibre", weave=True)
    for k_ in range(4):
        ir.pat(ir.ball(f"Mikan{k_}", 0.042, (0.05 + (k_ % 2) * 0.07, 0.0 + (k_ // 2) * 0.07, 0.42), rgb(250, 150, 40), bump=0.02, seed=k_), "speckle")
    finish("kotatsu")


def futon():
    ir._plant_start(602)
    ir.pat(ir.box("Mattress", (1.0, 2.0, 0.1), (0, 0, 0.05), rgb(244, 236, 218), bevel=0.04), "fibre", weave=True)
    ir.pat(ir.box("Quilt", (1.02, 1.35, 0.11), (0, 0.28, 0.13), rgb(58, 78, 124), bevel=0.05), "fibre", weave=True)
    for i in range(5):  # (white asanoha lines on the quilt)
        ir.box(f"Line{i}", (0.95, 0.006, 0.004), (0, -0.3 + i * 0.28, 0.187), rgb(232, 232, 236), bevel=0.001)
    ir.pat(ir.box("Pillow", (0.5, 0.26, 0.11), (0, -0.74, 0.15), rgb(232, 214, 170), bevel=0.05), "fibre")
    finish("futon")


def tansu():
    ir._plant_start(603)
    board("Body", (1.0, 0.45, 1.1), (0, 0, 0.55), WOOD_DARK, axis="z")
    for i in range(4):
        z = 0.16 + i * 0.25
        board(f"Drawer{i}", (0.92, 0.02, 0.21), (0, -0.23, z), WOOD)
        ir.pat(ir.box(f"Pull{i}", (0.14, 0.02, 0.03), (0, -0.25, z), IRON, bevel=0.004), "metal", rust=True)
        for sx in (-1, 1):
            ir.pat(ir.box(f"Corner{i}{sx}", (0.06, 0.01, 0.06), (sx * 0.43, -0.245, z + 0.07), IRON, bevel=0.002), "metal")
    finish("tansu")


def chabudai():
    ir._plant_start(604)
    ir.pat(ir.cyl("Top", 0.45, 0.04, (0, 0, 0.32), WOOD, verts=48), "grain", axis="x")
    for a in range(4):
        r = math.radians(45 + a * 90)
        board(f"Leg{a}", (0.05, 0.05, 0.3), (math.cos(r) * 0.3, math.sin(r) * 0.3, 0.15), WOOD_DARK, axis="z")
    ir.pat(ir.lath("Teapot", [(0, 0), (0.07, 0), (0.08, 0.05), (0.05, 0.09), (0, 0.1)], (0.12, 0.0, 0.34), rgb(70, 82, 74)), "glaze")
    for x in (-0.1, -0.02):
        ir.pat(ir.lath(f"Cup{x}", [(0, 0), (0.03, 0), (0.038, 0.05), (0, 0.05)], (x, 0.1, 0.34), rgb(232, 226, 210)), "glaze")
    finish("chabudai")


def zabuton():
    ir._plant_start(605)
    for i, (x, c) in enumerate(((-0.33, rgb(170, 66, 84)), (0.33, rgb(78, 112, 92)))):
        ir.pat(ir.box(f"Cushion{i}", (0.55, 0.55, 0.08), (x, 0, 0.04), c, bevel=0.035), "fibre", weave=True)
        for cx in (-1, 1):
            ir.cyl(f"Tuft{i}{cx}", 0.01, 0.02, (x + cx * 0.0, 0.0, 0.085), rgb(240, 220, 180), verts=8)
    finish("zabuton")


def kamado():
    ir._plant_start(606)
    ir.pat(ir.box("Stove", (1.2, 0.7, 0.68), (0, 0, 0.34), rgb(214, 198, 172), bevel=0.06), "pores")
    for x in (-0.3, 0.3):
        ir.pat(ir.lath(f"Pot{x}", [(0, 0), (0.2, 0), (0.22, 0.14), (0.18, 0.2), (0, 0.2)], (x, 0, 0.68), IRON), "metal")
        ir.pat(ir.cyl(f"Lid{x}", 0.19, 0.035, (x, 0, 0.9), WOOD, verts=32), "grain")
        ir.box(f"Mouth{x}", (0.22, 0.02, 0.18), (x, -0.36, 0.22), rgb(250, 140, 50), bevel=0.02)
        ir.box(f"Ember{x}", (0.16, 0.02, 0.05), (x, -0.365, 0.16), rgb(255, 200, 90), bevel=0.01)
    finish("kamado")


def ofuro():
    ir._plant_start(607)
    ir.pat(ir.lath("Tub", [(0, 0), (0.6, 0), (0.6, 0.6), (0.56, 0.6), (0.56, 0.06), (0, 0.06)], (0, 0, 0), HINOKI, verts=48), "grain", axis="z")
    ir.pat(ir.cyl("Water", 0.555, 0.02, (0, 0, 0.52), rgb(84, 146, 168), verts=48), "mottle", amp=0.08)
    for z in (0.1, 0.5):
        ir.pat(ir.cyl(f"Hoop{z}", 0.61, 0.035, (0, 0, z), rgb(160, 100, 56), verts=48), "metal")
    ir.pat(ir.lath("Bucket", [(0, 0), (0.12, 0), (0.13, 0.18), (0, 0.18)], (0.78, -0.2, 0), HINOKI), "grain", axis="z")
    finish("ofuro")


def kakejiku():
    ir._plant_start(608)
    ir.pat(ir.box("Mount", (0.6, 0.02, 1.45), (0, 0.01, 0.95), rgb(86, 104, 84), bevel=0.004), "fibre", weave=True)
    ir.pat(ir.box("Scroll", (0.48, 0.025, 1.1), (0, 0.0, 1.0), PAPER, bevel=0.003), "fibre")
    for i in range(7):  # (an ink plum branch with its blossoms)
        ir._tube(f"Branch{i}", [(-0.15 + i * 0.04, -0.016, 0.7 + i * 0.07), (-0.1 + i * 0.045, -0.016, 0.76 + i * 0.07)], [0.006, 0.003],
                 rgb(30, 28, 30), ring=5, cap=False)
        ir.ball(f"Blossom{i}", 0.014, (-0.08 + i * 0.045, -0.018, 0.77 + i * 0.07), rgb(220, 90, 110), sc=(1, 0.3, 1))
    ir.pat(ir.cyl("Rod", 0.022, 0.66, (0, -0.01, 0.24), WOOD_DARK, verts=12, rot=(0, math.pi / 2, 0)), "grain")
    finish("kakejiku")


def ikebana():
    rnd = ir._plant_start(609)
    ir.pat(ir.cyl("Board", 0.2, 0.04, (0, 0, 0.02), WOOD_DARK, verts=6), "grain")
    ir.pat(ir.lath("Vase", [(0, 0), (0.09, 0), (0.12, 0.08), (0.06, 0.22), (0.07, 0.3), (0, 0.3)], (0, 0, 0.04), rgb(60, 76, 110)), "glaze")
    for i, (a, h, c) in enumerate(((0.25, 0.55, rgb(240, 160, 176)), (-0.45, 0.42, rgb(250, 236, 214)), (0.9, 0.34, LACQUER))):
        tip = (math.sin(a) * h * 0.5, 0, 0.34 + h)
        ir._tube(f"Stem{i}", [(0, 0, 0.32), (math.sin(a) * h * 0.25, 0, 0.34 + h * 0.6), tip], [0.008, 0.006, 0.004], rgb(80, 110, 60), ring=6)
        for p_ in range(5):
            ang = p_ / 5 * math.tau
            ir.ball(f"Petal{i}_{p_}", 0.03, (tip[0] + math.cos(ang) * 0.03, math.sin(ang) * 0.03, tip[2]), c, sc=(1, 1, 0.4))
        ir.pat(ir.ball(f"Leaf{i}", 0.05, (math.sin(a) * h * 0.2 + 0.03, 0, 0.4 + h * 0.4), rgb(80, 120, 60), sc=(1.0, 0.25, 0.4)), "ridges", f=40.0)
    finish("ikebana")


def tea_set():
    ir._plant_start(610)
    board("Tray", (0.5, 0.35, 0.025), (0, 0, 0.012), WOOD_DARK)
    ir.pat(ir.lath("Pot", [(0, 0), (0.07, 0), (0.085, 0.05), (0.06, 0.1), (0, 0.11)], (-0.1, 0, 0.025), rgb(130, 72, 52)), "glaze")
    ir._tube("Spout", [(-0.03, 0, 0.07), (0.0, 0, 0.1)], [0.012, 0.007], rgb(130, 72, 52), ring=8)
    for x in (0.08, 0.18):
        ir.pat(ir.lath(f"Cup{x}", [(0, 0), (0.035, 0), (0.042, 0.06), (0, 0.06)], (x, 0.05, 0.025), rgb(238, 232, 218)), "glaze", rim=0.5, rimc=(0.5, 0.6, 0.5))
    finish("tea_set")


def byobu():
    ir._plant_start(611)
    for i in range(4):
        a = 0.35 * (1 if i % 2 else -1)
        x = -0.68 + i * 0.45
        ir.pat(ir.box(f"Panel{i}", (0.44, 0.03, 1.4), (x, 0, 0.72), rgb(236, 206, 132), bevel=0.006, rot=(0, 0, a)), "fibre")
        ir.pat(ir.box(f"Frame{i}", (0.46, 0.035, 0.04), (x, 0, 1.43), rgb(30, 26, 24), bevel=0.004, rot=(0, 0, a)), "grain")
        for k_ in range(3):  # (gold clouds and a wave painted across the panels)
            ir.ball(f"Cloud{i}_{k_}", 0.08, (x - 0.1 + k_ * 0.1, -0.02, 1.15), rgb(250, 230, 150), sc=(1.6, 0.1, 0.5))
        ir.ball(f"Wave{i}", 0.12, (x, -0.02, 0.45), rgb(60, 92, 140), sc=(1.6, 0.1, 0.6))
    finish("byobu")


def bookshelf():
    rnd = ir._plant_start(612)
    board("Back", (0.9, 0.03, 1.4), (0, 0.16, 0.7), WOOD_DARK, axis="z")
    for sx in (-1, 1):
        board(f"Side{sx}", (0.03, 0.35, 1.4), (sx * 0.435, 0, 0.7), WOOD, axis="z")
    for z in (0.02, 0.45, 0.9, 1.38):
        board(f"Shelf{z}", (0.9, 0.35, 0.03), (0, 0, z), WOOD)
    for z in (0.04, 0.47, 0.92):
        x = -0.4
        while x < 0.38:
            w = rnd.uniform(0.03, 0.06)
            h = rnd.uniform(0.25, 0.38)
            ir.pat(ir.box(f"Book{z}_{x:.2f}", (w, 0.24, h), (x + w / 2, 0.0, z + h / 2 + 0.015),
                          rgb(rnd.randint(70, 200), rnd.randint(40, 120), rnd.randint(30, 90)), bevel=0.003), "fibre")
            x += w + 0.004
    finish("bookshelf")


def cat_bed():
    ir._plant_start(613)
    ir.pat(ir.lath("Basket", [(0, 0), (0.28, 0), (0.31, 0.12), (0.27, 0.13), (0.25, 0.04), (0, 0.04)], (0, 0, 0), rgb(200, 164, 100)), "fibre", weave=True)
    ir.pat(ir.cyl("Cushion", 0.25, 0.05, (0, 0, 0.06), rgb(232, 180, 160), verts=32), "fibre")
    ir.pat(ir._tube("Cat", [(-0.12, 0, 0.12), (0.0, 0.02, 0.15), (0.12, 0, 0.12)], [0.08, 0.11, 0.07], rgb(240, 196, 130), ring=16, flat=0.7), "speckle")
    ir.pat(ir.ball("Head", 0.07, (0.15, -0.04, 0.13), rgb(240, 196, 130)), "speckle")
    for sx in (-1, 1):
        ir._tube(f"Ear{sx}", [(0.17, -0.04 + sx * 0.04, 0.17), (0.18, -0.04 + sx * 0.05, 0.22)], [0.025, 0.002], rgb(230, 170, 110), ring=6)
    tail = ir._tube("AnimTail", [(-0.17, 0, 0.11), (-0.2, -0.1, 0.1), (-0.1, -0.17, 0.1)], [0.025, 0.02, 0.012], rgb(220, 150, 90), ring=8)
    tail["pivot"] = (-0.17, 0.0, 0.11)
    finish("cat_bed")


# --- polish-03 #29: the new pieces -------------------------------------------------------------------------------------

def andon():
    """An andon floor lamp: a wooden stand, a paper-covered frame glowing warm, its lattice of thin bars."""
    ir._plant_start(620)
    for sx in (-1, 1):
        for sy in (-1, 1):
            board(f"Leg{sx}{sy}", (0.03, 0.03, 0.9), (sx * 0.16, sy * 0.16, 0.45), WOOD_DARK, axis="z")
    ir.box("Paper", (0.3, 0.3, 0.5), (0, 0, 0.6), rgb(255, 226, 170), bevel=0.004)
    for z in (0.36, 0.6, 0.84):
        board(f"Rail{z}", (0.34, 0.34, 0.02), (0, 0, z), WOOD_DARK)
    board("Handle", (0.36, 0.03, 0.03), (0, 0, 0.98), WOOD_DARK)
    finish("andon")


def chochin():
    """A paper lantern (chochin) on a stand: the ribbed white paper glowing, black lacquer caps, a red character."""
    ir._plant_start(621)
    board("Base", (0.4, 0.4, 0.04), (0, 0, 0.02), WOOD_DARK)
    board("Pole", (0.04, 0.04, 1.1), (0, 0.15, 0.57), WOOD_DARK, axis="z")
    board("Arm", (0.04, 0.3, 0.04), (0, 0.02, 1.1), WOOD_DARK, axis="y")
    ir.pat(ir.ball("Lantern", 0.17, (0, -0.1, 0.78), rgb(255, 232, 186), sc=(1, 1, 1.3)), "ridges", f=60.0)
    for z in (0.56, 1.0):
        ir.cyl(f"Cap{z}", 0.1, 0.04, (0, -0.1, z), rgb(30, 26, 24), verts=24)
    ir.ball("Mon", 0.06, (0, -0.265, 0.78), rgb(190, 40, 36), sc=(1, 0.2, 1))
    finish("chochin")


def shokudai():
    """A candle stand (shokudai): a black iron stem on three feet, a drip pan, a tall white candle with its flame."""
    ir._plant_start(622)
    for k_ in range(3):
        a = k_ / 3 * math.tau
        ir._tube(f"Foot{k_}", [(0, 0, 0.1), (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.01)], [0.012, 0.008], IRON, ring=8)
    ir.pat(ir.cyl("Stem", 0.012, 0.75, (0, 0, 0.45), IRON, verts=10), "metal")
    ir.pat(ir.cyl("Pan", 0.08, 0.015, (0, 0, 0.83), IRON, verts=24), "metal")
    ir.pat(ir.cyl("Candle", 0.025, 0.18, (0, 0, 0.93), rgb(248, 240, 222), verts=16), "pores")
    ir._tube("Flame", [(0, 0, 1.02), (0, 0, 1.08)], [0.013, 0.001], rgb(255, 200, 100), ring=10)
    finish("shokudai")


def hotaru_kago():
    """A firefly cage (hotaru-kago): a little bamboo cage with a gauze skin, fireflies glowing inside in turn."""
    rnd = ir._plant_start(623)
    for z in (0.02, 0.3):
        ir.pat(ir.box(f"Frame{z}", (0.3, 0.3, 0.025), (0, 0, z), ir.BAMBOO, bevel=0.004), "grain")
    for sx in (-1, 1):
        for sy in (-1, 1):
            ir.rod(f"Post{sx}{sy}", (sx * 0.14, sy * 0.14, 0.02), (sx * 0.14, sy * 0.14, 0.3), 0.008, ir.BAMBOO)
    ir._tube("Handle", [(-0.12, 0, 0.31), (0, 0, 0.42), (0.12, 0, 0.31)], [0.006] * 3, ir.BAMBOO, ring=6)
    for sx in (-1, 1):  # (thin bamboo bars on every side: the fireflies show between them)
        for k_ in range(5):
            t = -0.1 + k_ * 0.05
            ir.rod(f"BarX{sx}{k_}", (t, sx * 0.14, 0.03), (t, sx * 0.14, 0.29), 0.003, ir.BAMBOO)
            ir.rod(f"BarY{sx}{k_}", (sx * 0.14, t, 0.03), (sx * 0.14, t, 0.29), 0.003, ir.BAMBOO)
    ir.pat(ir.box("Leaves", (0.2, 0.2, 0.03), (0, 0, 0.05), rgb(90, 130, 60), bevel=0.01), "mottle")
    for i in range(6):
        ir.ball(f"AnimFlicker{i}", 0.02, (rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), rnd.uniform(0.06, 0.26)), rgb(230, 255, 120))
    finish("hotaru_kago")


def furin():
    """A wind chime stand: a bamboo arm, a glass furin bell painted with a goldfish, its paper tanzaku swinging."""
    ir._plant_start(624)
    board("Base", (0.36, 0.36, 0.04), (0, 0, 0.02), WOOD_DARK)
    ir.rod("Pole", (0, 0.12, 0.02), (0, 0.12, 0.95), 0.012, ir.BAMBOO, wood=True)
    ir.rod("Arm", (0, 0.12, 0.93), (0, -0.08, 0.93), 0.01, ir.BAMBOO, wood=True)
    ir.pat(ir.lath("Bell", [(0, 0.0), (0.05, 0.0), (0.045, 0.05), (0.02, 0.08), (0, 0.085)], (0, -0.08, 0.76), rgb(220, 236, 240)), "glaze",
           rim=0.6, rimc=(0.6, 0.8, 0.9))
    ir.ball("Fish", 0.012, (0, -0.13, 0.79), rgb(220, 60, 40), sc=(1.4, 0.3, 0.8))
    swing = ir.box("AnimSwingTanzaku", (0.05, 0.004, 0.16), (0, -0.08, 0.62), rgb(160, 200, 236), bevel=0.001)
    ir.rod("String", (0, -0.08, 0.76), (0, -0.08, 0.7), 0.0015, rgb(240, 240, 230))
    finish("furin")


def kingyo_bachi():
    """A goldfish bowl on a little lacquer stand: clear water, green weed, three goldfish swimming round."""
    rnd = ir._plant_start(625)
    ir.pat(ir.cyl("Stand", 0.16, 0.12, (0, 0, 0.06), LACQUER, verts=32), "glaze")
    ir.pat(ir.lath("Bowl", [(0, 0), (0.12, 0), (0.2, 0.1), (0.19, 0.2), (0.21, 0.23), (0.2, 0.235), (0.175, 0.2), (0.185, 0.1),
                            (0.11, 0.012), (0, 0.012)], (0, 0, 0.12), rgb(196, 222, 228), verts=48), "glaze")
    ir.pat(ir.cyl("Water", 0.18, 0.01, (0, 0, 0.3), rgb(110, 170, 186), verts=48), "mottle", amp=0.06)
    for k_ in range(4):
        ir._tube(f"Weed{k_}", [(rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), 0.13), (rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), 0.32)],
                 [0.006, 0.003], rgb(80, 150, 70), ring=5)
    for i in range(3):
        a = i / 3 * math.tau
        ir.pat(ir.ball(f"AnimSpinFish{i}", 0.03, (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.305), rgb(240, 90, 40), sc=(0.6, 1.6, 0.5)), "speckle")
    finish("kingyo_bachi")


def hashira_dokei():
    """A pendulum wall clock (hashira-dokei) on its stand: a dark wooden case, a white face with black numerals, the
    brass pendulum swinging behind its glass."""
    ir._plant_start(626)
    board("Stand", (0.5, 0.25, 0.04), (0, 0, 0.02), WOOD_DARK)
    board("Case", (0.4, 0.15, 0.9), (0, 0, 0.5), WOOD_DARK, axis="z")
    ir.pat(ir.cyl("Face", 0.14, 0.01, (0, -0.08, 0.78), rgb(244, 240, 228), verts=40, rot=(math.pi / 2, 0, 0)), "glaze")
    for h in range(12):
        a = h / 12 * math.tau
        ir.box(f"Hour{h}", (0.012, 0.004, 0.025), (math.cos(a) * 0.11, -0.087, 0.78 + math.sin(a) * 0.11), rgb(30, 30, 30), bevel=0.001)
    ir.box("HandA", (0.008, 0.004, 0.09), (0.02, -0.09, 0.8), rgb(20, 20, 20), bevel=0.001, rot=(0, 0.6, 0))
    pend = ir.rod("AnimSwingPendulum", (0, -0.06, 0.62), (0, -0.06, 0.3), 0.006, rgb(200, 160, 60))
    ir.pat(ir.cyl("Bob", 0.04, 0.01, (0, -0.06, 0.28), rgb(210, 170, 70), verts=24, rot=(math.pi / 2, 0, 0)), "metal")
    ir.box("Glass", (0.3, 0.004, 0.42), (0, -0.078, 0.42), rgb(220, 232, 236), bevel=0.002)
    finish("hashira_dokei")


def maneki_neko():
    """A beckoning cat (maneki-neko): white porcelain, red collar and bell, a gold koban coin, its raised paw waving."""
    ir._plant_start(627)
    ir.pat(ir.ball("Body", 0.1, (0, 0, 0.1), rgb(250, 248, 242), sc=(1.0, 0.9, 1.05)), "glaze")
    ir.pat(ir.ball("Head", 0.085, (0, 0, 0.25), rgb(250, 248, 242)), "glaze")
    for sx in (-1, 1):
        ir._tube(f"Ear{sx}", [(sx * 0.05, 0, 0.31), (sx * 0.06, 0, 0.36)], [0.025, 0.002], rgb(250, 248, 242), ring=6)
        ir.ball(f"Eye{sx}", 0.008, (sx * 0.03, -0.078, 0.26), rgb(30, 26, 24))
        ir.ball(f"Spot{sx}", 0.02, (sx * 0.07, 0.02, 0.15), rgb(220, 130, 60), sc=(1, 1, 0.5))
    ir.cyl("Collar", 0.075, 0.015, (0, 0, 0.185), rgb(200, 40, 40), verts=24)
    ir.ball("Bell", 0.016, (0, -0.075, 0.175), rgb(230, 190, 60))
    ir.pat(ir.cyl("Koban", 0.04, 0.008, (0.0, -0.09, 0.1), rgb(230, 190, 70), verts=24, rot=(math.pi / 2, 0, 0)), "metal")
    ir.pat(ir._tube("AnimWavePaw", [(0.08, -0.02, 0.18), (0.1, -0.04, 0.27), (0.1, -0.05, 0.31)], [0.022, 0.02, 0.018], rgb(250, 248, 242), ring=10), "glaze")
    finish("maneki_neko")


def bonsai():
    """A bonsai pine: a twisting trunk in a shallow glazed tray, moss and a stone at its foot, dense cloud pads of
    needles."""
    rnd = ir._plant_start(628)
    ir.pat(ir.box("Tray", (0.44, 0.3, 0.07), (0, 0, 0.035), rgb(70, 96, 120), bevel=0.012), "glaze")
    ir.pat(ir.box("Soil", (0.4, 0.26, 0.02), (0, 0, 0.07), rgb(90, 110, 60), bevel=0.01), "speckle")
    ir.pat(ir._tube("Trunk", [(-0.05, 0, 0.08), (0.03, 0, 0.18), (-0.04, 0.02, 0.28), (0.06, 0, 0.36)], [0.035, 0.028, 0.02, 0.012], rgb(96, 72, 54), ring=12), "grain", axis="z")
    for i, (x, z) in enumerate(((0.08, 0.36), (-0.1, 0.3), (0.12, 0.24), (0.0, 0.42))):
        for k_ in range(14):
            ir.ball(f"Pad{i}_{k_}", rnd.uniform(0.018, 0.03), (x + rnd.uniform(-0.06, 0.06), rnd.uniform(-0.05, 0.05), z + rnd.uniform(-0.01, 0.02)),
                    rgb(rnd.randint(50, 80), rnd.randint(90, 120), rnd.randint(50, 70)), sc=(1, 1, 0.5))
    ir.pat(ir.ball("Stone", 0.04, (0.12, 0.05, 0.08), rgb(140, 136, 130), sc=(1.3, 1, 0.6), bump=0.2), "speckle")
    finish("bonsai")


def go_ban():
    """A go board on its legs: thick kaya wood, the black grid, stones in play, the two lidded bowls beside it."""
    rnd = ir._plant_start(629)
    board("Board", (0.45, 0.45, 0.15), (0, 0, 0.18), rgb(226, 186, 120))
    for sx in (-1, 1):
        for sy in (-1, 1):
            ir.pat(ir.cyl(f"Leg{sx}{sy}", 0.03, 0.1, (sx * 0.16, sy * 0.16, 0.05), WOOD_DARK, verts=12), "grain")
    for i in range(9):
        t = -0.2 + i * 0.05
        ir.box(f"GridX{i}", (0.4, 0.002, 0.002), (0, t, 0.256), rgb(30, 26, 20), bevel=0.0)
        ir.box(f"GridY{i}", (0.002, 0.4, 0.002), (t, 0, 0.256), rgb(30, 26, 20), bevel=0.0)
    for i in range(14):
        x, y = -0.2 + rnd.randint(0, 8) * 0.05, -0.2 + rnd.randint(0, 8) * 0.05
        ir.ball(f"Stone{i}", 0.02, (x, y, 0.262), rgb(240, 238, 232) if i % 2 else rgb(30, 30, 32), sc=(1, 1, 0.45))
    for sx in (-1, 1):
        ir.pat(ir.lath(f"Bowl{sx}", [(0, 0), (0.07, 0), (0.08, 0.06), (0, 0.08)], (sx * 0.33, -0.1, 0), WOOD), "grain")
    finish("go_ban")


def fuzukue():
    """A low writing desk (fuzukue): brush, inkstone, paper and a little water dropper laid on it."""
    ir._plant_start(630)
    board("Top", (0.9, 0.45, 0.03), (0, 0, 0.32), WOOD)
    for sx in (-1, 1):
        board(f"Side{sx}", (0.03, 0.42, 0.3), (sx * 0.42, 0, 0.16), WOOD_DARK, axis="z")
    ir.pat(ir.box("Paper", (0.32, 0.22, 0.004), (-0.12, 0.0, 0.337), PAPER, bevel=0.001), "fibre")
    for i in range(3):
        ir.box(f"Kanji{i}", (0.04, 0.03, 0.001), (-0.12, -0.05 + i * 0.05, 0.34), rgb(20, 20, 24), bevel=0.0)
    ir.pat(ir.box("Inkstone", (0.12, 0.2, 0.025), (0.25, 0.02, 0.348), rgb(40, 40, 44), bevel=0.006), "speckle")
    ir.rod("Brush", (0.12, -0.12, 0.34), (0.32, -0.15, 0.34), 0.006, ir.BAMBOO, wood=True)
    finish("fuzukue")


def shamisen():
    """A shamisen on its stand: the square drum skinned in white, the long dark neck, three silk strings, the bachi."""
    ir._plant_start(631)
    board("Stand", (0.5, 0.3, 0.04), (0, 0, 0.02), WOOD_DARK)
    ir.rod("Prop", (0, 0.1, 0.02), (0, 0.06, 0.6), 0.012, WOOD_DARK, wood=True)
    ir.pat(ir.box("Drum", (0.2, 0.08, 0.2), (0, 0, 0.18), rgb(110, 70, 44), bevel=0.01), "grain")
    ir.pat(ir.box("Skin", (0.18, 0.002, 0.18), (0, -0.041, 0.18), rgb(246, 240, 226), bevel=0.001), "pores")
    ir.pat(ir.box("Neck", (0.03, 0.025, 0.7), (0, 0, 0.62), rgb(60, 34, 24), bevel=0.004), "grain", axis="z")
    for s_ in range(3):
        ir.rod(f"String{s_}", (-0.008 + s_ * 0.008, -0.03, 0.1), (-0.008 + s_ * 0.008, -0.02, 0.95), 0.0008, rgb(250, 246, 230))
    ir.blade("Bachi", [(-0.05, 0.0), (0.05, 0.0), (0.012, 0.12), (-0.012, 0.12)], 0.008, rgb(236, 226, 200), loc=(0.15, -0.08, 0.05), kind="grain")
    finish("shamisen")


def kimono_rack():
    """A kimono rack (iko): two black lacquer uprights and a crossbar, a kimono hung across it showing its pattern."""
    rnd = ir._plant_start(632)
    for sx in (-1, 1):
        board(f"Foot{sx}", (0.06, 0.35, 0.05), (sx * 0.75, 0, 0.025), rgb(30, 24, 22))
        board(f"Post{sx}", (0.05, 0.05, 1.5), (sx * 0.75, 0, 0.77), rgb(30, 24, 22), axis="z")
    board("Bar", (1.7, 0.05, 0.05), (0, 0, 1.45), rgb(30, 24, 22))
    ir.pat(ir.box("Kimono", (1.5, 0.03, 1.15), (0, -0.03, 0.85), rgb(150, 40, 70), bevel=0.01), "fibre", weave=True)
    for i in range(14):  # (white and gold cranes and clouds on it)
        ir.ball(f"Motif{i}", rnd.uniform(0.03, 0.06), (rnd.uniform(-0.65, 0.65), -0.048, rnd.uniform(0.4, 1.3)),
                rgb(244, 240, 230) if i % 2 else rgb(230, 190, 80), sc=(1.4, 0.1, 1))
    ir.pat(ir.box("Obi", (1.52, 0.035, 0.14), (0, -0.04, 0.7), rgb(230, 190, 80), bevel=0.006), "fibre")
    finish("kimono_rack")


def kome_bitsu():
    """A rice chest (kome-bitsu): a hinoki box with its lid half open, white rice inside, the wooden measure on top."""
    rnd = ir._plant_start(633)
    board("Box", (0.7, 0.5, 0.45), (0, 0, 0.225), HINOKI, axis="z")
    ir.pat(ir.box("Rice", (0.62, 0.42, 0.02), (0, 0, 0.44), rgb(248, 246, 238), bevel=0.01), "pores")
    board("Lid", (0.7, 0.26, 0.03), (0, 0.13, 0.47), HINOKI)
    ir.pat(ir.box("Masu", (0.14, 0.14, 0.09), (-0.15, -0.1, 0.5), HINOKI, bevel=0.006), "grain")
    for k_ in range(3):
        ir.pat(ir.box(f"Band{k_}", (0.72, 0.52, 0.02), (0, 0, 0.08 + k_ * 0.15), rgb(70, 60, 50), bevel=0.003), "metal")
    finish("kome_bitsu")


ITEMS = {f.__name__: f for f in (kotatsu, futon, tansu, chabudai, zabuton, kamado, ofuro, kakejiku, ikebana, tea_set, byobu, bookshelf,
                                   cat_bed, andon, chochin, shokudai, hotaru_kago, furin, kingyo_bachi, hashira_dokei, maneki_neko, bonsai,
                                   go_ban, fuzukue, shamisen, kimono_rack, kome_bitsu)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:  # (one broken piece never stops the rest: it is reported)
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
