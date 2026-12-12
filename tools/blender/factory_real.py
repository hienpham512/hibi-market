"""Polish-04 #20 (the owner: "redraw the tea leaf factory in the realistic style used for crops and trees"): the tea
roaster (ws_tea_roaster_lv1..3) from real parts with the goods' painted surfaces (item_icons_real: wood grain, glaze,
fibre, metal, speckle): a timber shed on stone footings, plank walls, a roof of grey tiles row by row with its ridge,
open at the front onto the work: the long roasting table (hoiro) over its glowing charcoal, the iron pan on its clay
stove with steam, flat bamboo baskets heaped with fresh green leaves (each leaf its own), sacks of leaves, tea jars
roped at the neck, a green noren with a white tea-leaf sign; a few tea bushes round it. Level 2 adds the drying racks
of baskets; level 3 an annex with more jars and a lantern.

  ICON_OUT=assets/models/world blender -b --factory-startup --python tools/blender/factory_real.py -- [names]

Writes <name>.glb (front -Y in Blender, +Z in Godot; base at z 0; metres), the same size as the old roaster's.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
import item_icons_real as ir  # noqa: E402

rgb = ir.rgb
pat = ir.pat
ball = ir.ball
box = ir.box
tube = ir._tube
_D = ir._densify
ir._densify = lambda o, target=0.006: None  # (a building: its parts are fine as they are)
WOOD = rgb(150, 108, 70)
WOOD_DARK = rgb(96, 66, 44)
TILE = rgb(92, 96, 102)
STONE = rgb(150, 146, 138)
LEAF = (rgb(74, 120, 50), rgb(92, 140, 58), rgb(64, 108, 46), rgb(104, 150, 66))


def board(name, size, loc, c=WOOD, rot=(0, 0, 0), axis="x"):
    return pat(box(name, size, loc, c, bevel=0.01, rot=rot), "grain", axis=axis)


def roof(name, cx, cy, w, d, z, rise):
    """A gable roof of grey tiles: each slope one board deck, rounded tile runs laid close along it from eave to ridge
    (each run its own shade), the ridge with its end caps, the verge boards."""
    ang = math.atan2(rise, d / 2)
    slope = math.hypot(rise, d / 2)
    for sgn in (-1, 1):
        th = -sgn * ang
        mid = Vector((cx, cy + sgn * d / 4, z + rise / 2))
        pat(box(f"{name}Deck{sgn}", (w, slope + 0.1, 0.08), tuple(mid), rgb(70, 72, 76), bevel=0.01, rot=(th, 0, 0)), "speckle", f=30.0)
        normal = Vector((0, math.sin(-th) * -1.0 if False else -math.sin(th), math.cos(th)))
        for i in range(int(w / 0.2)):
            x = cx - w / 2 + 0.1 + i * 0.2
            eave = Vector((x, cy + sgn * (d / 2 + 0.03), z)) + normal * 0.06
            top = Vector((x, cy + sgn * 0.06, z + rise)) + normal * 0.06
            tube(f"{name}TileRun{sgn}{i}", [tuple(eave), tuple(top)], [0.085, 0.085],
                 rgb(80 + (i * 7) % 20, 84 + (i * 5) % 18, 90 + (i * 3) % 16), ring=7, cap=False, smooth=1, flat=0.6)
        tube(f"{name}Eave{sgn}", [(cx - w / 2, cy + sgn * (d / 2 + 0.06), z + 0.06), (cx + w / 2, cy + sgn * (d / 2 + 0.06), z + 0.06)],
             [0.08, 0.08], rgb(66, 68, 74), ring=8, smooth=1)
        for sx in (-1, 1):
            board(f"{name}Verge{sx}{sgn}", (0.06, slope + 0.12, 0.2), (cx + sx * (w / 2 + 0.03), cy + sgn * d / 4, z + rise / 2), WOOD_DARK,
                  rot=(th, 0, 0), axis="y")
    tube(f"{name}Ridge", [(cx - w / 2 - 0.05, cy, z + rise + 0.1), (cx + w / 2 + 0.05, cy, z + rise + 0.1)], [0.13, 0.13], rgb(66, 68, 74), ring=10, smooth=1)
    for sx in (-1, 1):
        ball(f"{name}RidgeEnd{sx}", 0.16, (cx + sx * (w / 2 + 0.05), cy, z + rise + 0.15), rgb(66, 68, 74), sc=(0.6, 1.0, 1.0))


def leaves_in(rnd, name, cx, cy, z, r, n):
    """A heap of fresh tea leaves: each leaf a small pointed blade, many shades of green."""
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = r * math.sqrt(rnd.random())
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        h = z + (r - d) * 0.35 + rnd.uniform(0, 0.02)
        b = rnd.uniform(0, math.tau)
        tube(f"{name}{i}", [(x, y, h), (x + math.cos(b) * 0.035, y + math.sin(b) * 0.035, h + 0.005)], [0.012, 0.002],
             LEAF[i % len(LEAF)], ring=4, flat=0.2, cap=False, smooth=1)


def basket(rnd, name, cx, cy, z, r=0.32, full=True):
    pat(ir.lath(name, [(0.0, 0.0), (r, 0.0), (r * 1.05, 0.05), (r * 0.98, 0.06), (0.0, 0.03)], (cx, cy, z), rgb(196, 166, 108)), "fibre", weave=True)
    if full:
        leaves_in(rnd, name + "Leaf", cx, cy, z + 0.05, r * 0.85, 30)


def jar(name, x, y, z, h=0.45, c=rgb(122, 84, 52)):
    pat(ir.lath(name, [(0.0, 0.0), (0.12, 0.0), (0.2, h * 0.35), (0.17, h * 0.8), (0.08, h * 0.92), (0.09, h), (0.0, h)], (x, y, z), c), "glaze")
    tube(name + "Rope", [(x + 0.09 * math.cos(a), y + 0.09 * math.sin(a), z + h * 0.93) for a in [i / 10 * math.tau for i in range(11)]],
         [0.012] * 11, rgb(188, 156, 100), ring=5, cap=False, smooth=1)


def tea_bush(rnd, name, x, y, s=1.0):
    for i in range(16):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.3 * s)
        ball(f"{name}{i}", rnd.uniform(0.12, 0.2) * s, (x + math.cos(a) * d, y + math.sin(a) * d, (0.2 + rnd.uniform(0, 0.2)) * s),
             LEAF[i % 4], sc=(1.0, 1.0, 0.75), bump=0.25, seed=i)


def tea_roaster(level):
    rnd = ir._plant_start(700 + level)
    W, D = 4.6, 3.2   # (the shed)
    H = 2.3
    for x in (-W / 2, 0, W / 2):  # stone footings and the floor
        for y in (-D / 2, D / 2):
            pat(ir.ball(f"Footing{x}{y}", 0.22, (x, y, 0.06), STONE, sc=(1.2, 1.2, 0.5), bump=0.1, seed=int(x * 10 + y)), "speckle")
    for i in range(int(W / 0.24)):
        board(f"Floor{i}", (0.22, D + 0.2, 0.06), (-W / 2 + 0.12 + i * 0.24, 0, 0.2), rgb(170 - (i % 3) * 8, 130 - (i % 3) * 6, 90), axis="y")
    for x in (-W / 2, -W / 6, W / 6, W / 2):  # the frame: posts, beams
        for y in (-D / 2, D / 2):
            pat(tube(f"Post{x}{y}", [(x, y, 0.2), (x, y, H)], [0.09, 0.085], WOOD_DARK, ring=8, smooth=1), "grain", axis="z")
    for y in (-D / 2, D / 2):
        board(f"Beam{y}", (W + 0.2, 0.16, 0.18), (0, y, H), WOOD_DARK)
    for x in (-W / 2, W / 2):
        board(f"Tie{x}", (0.16, D + 0.2, 0.18), (x, 0, H), WOOD_DARK, axis="y")
    for i in range(int(W / 0.2)):  # the back wall: upright planks, each its own shade
        tone = rnd.uniform(-10, 10)
        board(f"BackPlank{i}", (0.19, 0.04, H - 0.25), (-W / 2 + 0.1 + i * 0.2, D / 2 - 0.02, 0.2 + (H - 0.25) / 2),
              rgb(140 + tone, 100 + tone, 64 + tone * 0.5), axis="z")
    for sx in (-1, 1):  # the sides: planks below, a slatted window above
        for i in range(int(D / 0.2)):
            tone = rnd.uniform(-10, 10)
            board(f"Side{sx}{i}", (0.04, 0.19, 1.1), (sx * (W / 2 - 0.02), -D / 2 + 0.1 + i * 0.2, 0.75), rgb(140 + tone, 100 + tone, 64), axis="z")
        for i in range(8):
            board(f"Slat{sx}{i}", (0.03, 0.04, 0.8), (sx * (W / 2 - 0.02), -D / 2 + 0.5 + i * 0.3, 1.75), WOOD_DARK, axis="z")
    roof("Roof", 0, 0, W + 0.9, D + 1.0, H + 0.1, 1.05)
    # the work at the front: the roasting table over its charcoal glow
    board("HoiroBox", (2.0, 0.9, 0.55), (-0.6, -0.4, 0.48), rgb(120, 84, 56))
    pat(box("HoiroTop", (1.9, 0.8, 0.04), (-0.6, -0.4, 0.78), rgb(214, 200, 170), bevel=0.01), "fibre")
    for i in range(6):
        ball(f"Ember{i}", 0.05, (-1.3 + i * 0.28, -0.82, 0.32), rgb(255, 120 + i * 10, 40), sc=(1.4, 0.5, 0.6))
    leaves_in(rnd, "HoiroLeaf", -0.6, -0.4, 0.8, 0.5, 44)
    # the iron pan on its clay stove, steam over it
    pat(ir.lath("Kamado", [(0.0, 0.0), (0.42, 0.0), (0.44, 0.55), (0.34, 0.62), (0.0, 0.62)], (1.35, -0.6, 0.2), rgb(176, 132, 96)), "speckle")
    pat(ir.lath("Pan", [(0.0, 0.0), (0.36, 0.06), (0.42, 0.16), (0.4, 0.17), (0.0, 0.05)], (1.35, -0.6, 0.82), rgb(54, 50, 48)), "metal")
    leaves_in(rnd, "PanLeaf", 1.35, -0.6, 0.9, 0.28, 30)
    for i in range(3):
        ball(f"Steam{i}", 0.16 + i * 0.05, (1.35 + 0.05 * i, -0.6, 1.25 + i * 0.3), rgb(240, 240, 236), sc=(1.0, 1.0, 0.7))
    # baskets of fresh leaves, sacks, tea jars
    basket(rnd, "Basket0", -1.6, 0.6, 0.23)
    basket(rnd, "Basket1", -0.9, 0.75, 0.23)
    for i, (x, y) in enumerate(((0.3, 0.9), (0.8, 0.95))):
        pat(ball(f"Sack{i}", 0.26, (x, y, 0.45), rgb(170, 146, 104), sc=(1.0, 0.9, 1.2), bump=0.08, seed=i), "fibre", weave=True)
        ball(f"SackTie{i}", 0.06, (x, y, 0.75), rgb(150, 120, 80))
    for i, x in enumerate((1.5, 1.9)):
        jar(f"Jar{i}", x, 1.0, 0.23)
    # the green noren with a white tea-leaf sign across the front beam
    for i in range(3):
        cloth = pat(box(f"Noren{i}", (0.6, 0.02, 0.55), (-0.6 + i * 0.64, -D / 2 - 0.09, H - 0.3), rgb(72, 118, 74), bevel=0.005), "fibre", weave=True)
    ball("NorenLeaf", 0.14, (0.04, -D / 2 - 0.11, H - 0.3), rgb(240, 238, 226), sc=(0.5, 0.05, 1.0))
    tea_bush(rnd, "BushA", -W / 2 - 0.5, -D / 2 + 0.3)
    tea_bush(rnd, "BushB", W / 2 + 0.45, -D / 2 + 0.6, 0.9)
    if level >= 2:  # drying racks: shelves of baskets beside the shed
        for x in (W / 2 + 0.55, W / 2 + 1.35):
            for y in (0.2, 1.2):
                pat(tube(f"RackPost{x}{y}", [(x, y, 0.0), (x, y, 1.7)], [0.04, 0.04], WOOD, ring=6, smooth=1), "grain", axis="z")
        for k_ in range(3):
            board(f"RackShelf{k_}", (0.9, 1.1, 0.03), (W / 2 + 0.95, 0.7, 0.45 + k_ * 0.5), WOOD)
            basket(rnd, f"RackBasket{k_}", W / 2 + 0.95, 0.7, 0.47 + k_ * 0.5, r=0.36, full=True)
    if level >= 3:  # an annex: more jars, a lantern
        for i in range(int(1.6 / 0.2)):
            board(f"AnnexPlank{i}", (0.19, 0.04, 1.6), (-W / 2 - 0.9 + i * 0.2 - 0.6, D / 2 - 0.4, 0.8), WOOD, axis="z")
        roof("AnnexRoof", -W / 2 - 1.1, 0.3, 1.9, 1.7, 1.6, 0.6)
        for i in range(4):
            jar(f"AnnexJar{i}", -W / 2 - 1.6 + (i % 2) * 0.45, -0.1 + (i // 2) * 0.45, 0.0, h=0.5, c=rgb(96 + i * 10, 70, 50))
        pat(ir.lath("Lantern", [(0.0, -0.18), (0.11, -0.16), (0.14, -0.05), (0.14, 0.05), (0.11, 0.14), (0.0, 0.16)], (-W / 2 - 0.1, -D / 2 - 0.2, H - 0.5),
                    rgb(230, 70, 50)), "fibre")
    ir._plant_finish("ws_tea_roaster_lv%d" % level)


ITEMS = {"ws_tea_roaster_lv1": lambda: tea_roaster(1), "ws_tea_roaster_lv2": lambda: tea_roaster(2), "ws_tea_roaster_lv3": lambda: tea_roaster(3)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
