"""SUPERSEDED (polish-01 item 29, D301): the goods' models are now made the world's way by
tools/blender/item_icons_real.py; this toy kit is kept for its history only (running it would bring the old look back).

Small models for the interface's icons (game-flow.md section 4: "icons, not words"): every crop and product, the two
currencies, and the HUD's tools. Built with the market kit (its chunky, rounded look) so the icons match the world;
rendered to pictures in Godot by src/ui/icons/icon_capture.gd. The item models can also stand on shop shelves.

  blender -b --factory-startup --python tools/blender/item_icons.py -- [ids]     # nothing: all

Writes assets/models/items/<id>.glb: about 0.4 m across, base at z=0, front -Y (Godot +Z).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402

OUT = os.path.abspath("assets/models/items")
R = random.Random(7)

WOOD = (0.62, 0.42, 0.24)
WOOD_DARK = (0.42, 0.27, 0.16)
CREAM = (0.97, 0.94, 0.86)
WHITE = (0.98, 0.97, 0.94)
LEAF = (0.40, 0.66, 0.30)
LEAF_DARK = (0.27, 0.48, 0.24)
GOLD = (0.96, 0.76, 0.26)
STRAW = (0.88, 0.76, 0.46)
CERAMIC = (0.36, 0.48, 0.58)
RED = (0.84, 0.26, 0.24)


def m(name, c, glow=False):
    return k.mat(name, c, glow=glow)


def ball(name, r, loc, c, squash=1.0):
    return k.blob(name, (r * 2, r * 2, r * 2 * squash), loc, m(name, c), subdiv=2)


def bowl(c=CERAMIC, inside=None, r=0.17):
    k.lathe("Bowl", [(r * 0.55, 0.0), (r * 0.6, 0.02), (r * 0.9, 0.06), (r, 0.12), (r * 0.96, 0.125),
                     (r * 0.86, 0.07), (r * 0.5, 0.035)], (0, 0, 0), m("Bowl", c))
    if inside:
        k.cyl("Filling", r * 0.88, 0.02, (0, 0, 0.1), m("Filling", inside), verts=28)


def cup(liquid, c=CERAMIC):
    k.lathe("Cup", [(0.08, 0.0), (0.09, 0.01), (0.11, 0.05), (0.12, 0.17), (0.11, 0.175), (0.10, 0.04),
                    (0.06, 0.02)], (0, 0, 0), m("Cup", c))
    k.cyl("Tea", 0.105, 0.01, (0, 0, 0.15), m("Tea", liquid), verts=28)


def plate(r=0.2, c=CREAM):
    k.cyl("Plate", r, 0.03, (0, 0, 0.015), m("Plate", c), verts=32, bevel=0.01)


def leaves(n, at, c=LEAF, size=0.12, up=0.6):
    for i in range(n):
        a = 2 * math.pi * i / n + R.uniform(-0.2, 0.2)
        k.blob(f"Leaf{i}", (size * 0.45, size, 0.03), (at[0] + math.cos(a) * size * 0.5, at[1] + math.sin(a) * size * 0.5,
                                                       at[2] + size * 0.3), m("Leaf", c),
               rot=(up * math.cos(a + math.pi / 2), up * math.sin(a + math.pi / 2), a + math.pi / 2), subdiv=2)


def beans(n, c, r=0.03, spread=0.12, z=0.11):
    for i in range(n):
        a, d = R.uniform(0, 2 * math.pi), spread * math.sqrt(R.random())
        ball(f"Bean{i}", r, (math.cos(a) * d, math.sin(a) * d, z + R.uniform(0, 0.02)), c, 0.8)


# --- crops ---------------------------------------------------------------------------------------------------------

def rice():
    k.blob("Sack", (0.3, 0.26, 0.3), (0, 0, 0.15), m("Sack", STRAW))
    k.cyl("Tie", 0.07, 0.04, (0, 0, 0.31), m("Tie", WOOD_DARK), verts=16)
    k.blob("Top", (0.16, 0.14, 0.08), (0, 0, 0.36), m("Sack", STRAW))
    beans(9, WHITE, 0.022, 0.08, 0.38)


def daikon():
    k.lathe("Root", [(0.0, 0.0), (0.03, 0.04), (0.07, 0.14), (0.085, 0.26), (0.08, 0.32), (0.0, 0.34)],
            (0, 0, 0), m("Root", WHITE))
    leaves(5, (0, 0, 0.32), LEAF, 0.14, 0.35)


def cabbage():
    ball("Core", 0.14, (0, 0, 0.14), (0.70, 0.86, 0.50))
    for i in range(6):
        a = 2 * math.pi * i / 6
        k.blob(f"Outer{i}", (0.2, 0.06, 0.2), (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.13), m("Outer", (0.52, 0.76, 0.40)),
               rot=(0.3 * math.cos(a + 1.57), 0.3 * math.sin(a + 1.57), a + 1.57))


def soybeans():
    bowl(WOOD, None)
    beans(14, (0.88, 0.80, 0.52))


def tea_leaves():
    for i, (x, y, r) in enumerate(((-0.06, 0, -0.4), (0.06, 0.02, 0.4), (0, -0.04, 0))):
        k.blob(f"TeaLeaf{i}", (0.1, 0.24, 0.04), (x, y, 0.06 + i * 0.03), m("TeaLeaf", (0.36, 0.62, 0.30)), rot=(0.3, 0, r))
    k.cyl("Stem", 0.012, 0.12, (0, 0.12, 0.08), m("Stem", LEAF_DARK), rot=(1.2, 0, 0))


def azuki():
    bowl(WOOD, None)
    beans(16, (0.55, 0.16, 0.18), 0.026)


def wheat():
    for i in range(7):
        a = 2 * math.pi * i / 7
        x, y = math.cos(a) * 0.035, math.sin(a) * 0.035
        k.cyl(f"Stalk{i}", 0.01, 0.34, (x, y, 0.17), m("Stalk", STRAW), rot=(math.sin(a) * 0.15, -math.cos(a) * 0.15, 0))
        k.blob(f"Ear{i}", (0.045, 0.045, 0.12), (x * 2.2, y * 2.2, 0.37), m("Ear", GOLD), rot=(math.sin(a) * 0.3, -math.cos(a) * 0.3, 0))
    k.cyl("Band", 0.055, 0.04, (0, 0, 0.14), m("Band", RED), verts=16)


def sweet_potato():
    for i, (x, r) in enumerate(((-0.06, 0.4), (0.07, -0.3))):
        k.blob(f"Potato{i}", (0.12, 0.3, 0.12), (x, 0, 0.07 + i * 0.05), m("Potato", (0.66, 0.30, 0.42)), rot=(0, 0.2, r))


def sesame():
    bowl((0.20, 0.20, 0.22), None)
    beans(30, (0.97, 0.93, 0.82), 0.012, 0.13, 0.115)


def kabocha():
    for i in range(8):
        a = 2 * math.pi * i / 8
        k.blob(f"Rib{i}", (0.18, 0.12, 0.2), (math.cos(a) * 0.09, math.sin(a) * 0.09, 0.11), m("Kabocha", (0.92, 0.50, 0.17)),
               rot=(0, 0, a))
    k.cyl("Stem", 0.025, 0.07, (0, 0, 0.24), m("Stem", (0.56, 0.48, 0.30)), r2=0.018)


def strawberry_one(name, at, s=1.0):
    k.lathe(name, [(0.0, 0.0), (0.04 * s, 0.02 * s), (0.075 * s, 0.08 * s), (0.08 * s, 0.12 * s), (0.05 * s, 0.15 * s),
                   (0.0, 0.155 * s)], at, m("Berry", RED))
    leaves(5, (at[0], at[1], at[2] + 0.14 * s), LEAF, 0.06 * s, 1.2)


def strawberry():
    strawberry_one("BerryA", (-0.07, 0.02, 0), 1.1)
    strawberry_one("BerryB", (0.08, 0.0, 0), 1.0)
    strawberry_one("BerryC", (0.0, -0.08, 0), 0.9)


# --- products ------------------------------------------------------------------------------------------------------

def mochi():
    plate()
    for i, x in enumerate((-0.07, 0.07)):
        ball(f"Mochi{i}", 0.08, (x, 0, 0.08), WHITE, 0.7)
    ball("MochiTop", 0.075, (0, 0.03, 0.17), (0.96, 0.86, 0.88), 0.7)


def dango():
    k.cyl("Skewer", 0.01, 0.46, (0, 0, 0.2), m("Skewer", STRAW), rot=(0, 0.5, 0))
    for i, c in enumerate(((0.95, 0.66, 0.74), WHITE, (0.62, 0.80, 0.48))):
        t = (i - 1) * 0.11
        ball(f"Dango{i}", 0.065, (t * math.sin(0.5) + 0.02, 0, 0.22 + t * math.cos(0.5)), c)


def green_tea():
    cup((0.56, 0.74, 0.40))


def matcha():
    bowl((0.32, 0.26, 0.24), (0.42, 0.72, 0.28))
    k.cyl("Whisk", 0.03, 0.14, (0.14, 0.05, 0.16), m("Whisk", STRAW), r2=0.012, rot=(0, 0.7, 0))


def tofu():
    k.box("Board", (0.34, 0.26, 0.04), (0, 0, 0.02), m("Board", WOOD), bevel=0.01)
    k.box("Tofu", (0.24, 0.18, 0.14), (0, 0, 0.11), m("Tofu", WHITE), bevel=0.025)


def senbei():
    for i in range(3):
        k.cyl(f"Senbei{i}", 0.12, 0.035, (0.02 * i, 0.01 * i, 0.02 + 0.04 * i), m("Senbei", (0.78, 0.54, 0.28)), verts=28,
              bevel=0.012)
    k.box("Nori", (0.08, 0.14, 0.006), (0.04, 0.02, 0.122), m("Nori", (0.14, 0.18, 0.14)), bevel=0.0)


def hojicha():
    cup((0.52, 0.32, 0.18), (0.80, 0.72, 0.58))


def imo_yokan():
    plate(0.2, (0.34, 0.30, 0.30))
    for i in range(3):
        k.box(f"Yokan{i}", (0.07, 0.18, 0.12), (-0.08 + i * 0.08, 0, 0.09), m("Yokan", (0.94, 0.74, 0.32)), bevel=0.012)


def aburaage():
    k.box("Board", (0.34, 0.26, 0.04), (0, 0, 0.02), m("Board", WOOD), bevel=0.01)
    k.blob("Age", (0.26, 0.18, 0.08), (0, 0, 0.08), m("Age", (0.88, 0.64, 0.30)))


def taiyaki():
    """A plump fish-shaped cake lying on its paper: a golden body, a two-lobed tail, a fin, scales pressed in, a
    darker baked rim, a little eye and smile."""
    gold, edge = m("Taiyaki", (0.88, 0.60, 0.30)), m("TaiyakiEdge", (0.72, 0.44, 0.20))
    k.box("Paper", (0.5, 0.36, 0.012), (0.03, 0, 0.006), m("Paper", CREAM), bevel=0.004)
    k.blob("Rim", (0.38, 0.25, 0.07), (0, 0, 0.045), edge, subdiv=2)
    k.blob("Body", (0.34, 0.22, 0.1), (0, 0, 0.065), gold, subdiv=2)
    for sy in (-1, 1):  # (the tail: two round lobes fanning out)
        k.blob("Tail", (0.12, 0.08, 0.07), (0.21, sy * 0.05, 0.055), gold, rot=(0, 0, sy * 0.6), subdiv=2)
    k.blob("Fin", (0.1, 0.05, 0.05), (0.02, 0.12, 0.06), gold, rot=(0, 0, 0.3), subdiv=2)
    for i in range(3):  # (scales pressed into its top)
        for j in range(2):
            k.blob("Scale", (0.04, 0.035, 0.012), (0.0 + i * 0.05, -0.03 + j * 0.06, 0.115), edge, subdiv=1)
    ball("Eye", 0.017, (-0.11, -0.03, 0.11), (0.30, 0.18, 0.10))
    k.blob("Mouth", (0.035, 0.012, 0.01), (-0.165, 0.01, 0.085), edge, rot=(0, 0, 0.4), subdiv=1)


def sesame_tea():
    k.lathe("Glass", [(0.07, 0.0), (0.075, 0.01), (0.09, 0.22), (0.085, 0.225), (0.065, 0.02)], (0, 0, 0),
            m("Glass", (0.86, 0.90, 0.88)))
    k.cyl("Tea", 0.083, 0.16, (0, 0, 0.1), m("Tea", (0.72, 0.54, 0.34)), verts=24)


def ichigo_daifuku():
    plate(0.17)
    ball("Daifuku", 0.11, (0, 0, 0.1), (0.99, 0.95, 0.95), 0.85)
    strawberry_one("Top", (0, 0, 0.14), 0.75)


def egg():
    k.lathe("Basket", [(0.12, 0.0), (0.14, 0.02), (0.18, 0.1), (0.185, 0.12), (0.17, 0.12), (0.12, 0.03)], (0, 0, 0),
            m("Basket", STRAW))
    for i, (x, y) in enumerate(((-0.06, 0.0), (0.06, 0.02), (0.0, -0.06), (0.01, 0.06))):
        k.blob(f"Egg{i}", (0.09, 0.09, 0.12), (x, y, 0.13 + (i % 2) * 0.02), m("Egg", (0.98, 0.92, 0.80)))


def milk():
    k.lathe("Bottle", [(0.0, 0.0), (0.08, 0.0), (0.09, 0.02), (0.09, 0.2), (0.05, 0.27), (0.045, 0.32), (0.0, 0.32)],
            (0, 0, 0), m("Milk", (0.98, 0.98, 0.96)))
    k.cyl("Cap", 0.05, 0.03, (0, 0, 0.33), m("Cap", (0.36, 0.56, 0.78)))
    k.box("Label", (0.12, 0.01, 0.07), (0, -0.09, 0.12), m("Label", (0.36, 0.56, 0.78)), bevel=0.0)


def purin():
    plate(0.16)
    k.lathe("Purin", [(0.0, 0.03), (0.1, 0.03), (0.085, 0.15), (0.0, 0.15)], (0, 0, 0), m("Custard", (0.98, 0.84, 0.44)))
    k.cyl("Caramel", 0.087, 0.03, (0, 0, 0.155), m("Caramel", (0.58, 0.30, 0.12)), verts=24)


def matcha_latte():
    k.lathe("Glass", [(0.07, 0.0), (0.075, 0.01), (0.09, 0.22), (0.085, 0.225), (0.065, 0.02)], (0, 0, 0),
            m("Glass", (0.86, 0.90, 0.88)))
    k.cyl("Milk", 0.083, 0.09, (0, 0, 0.055), m("Milk", (0.98, 0.97, 0.92)), verts=24)
    k.cyl("Matcha", 0.086, 0.08, (0, 0, 0.14), m("Matcha", (0.52, 0.76, 0.36)), verts=24)


def castella():
    plate(0.2)
    for i in range(2):
        k.box(f"Cake{i}", (0.1, 0.22, 0.13), (-0.06 + i * 0.12, 0, 0.1), m("Cake", (0.98, 0.82, 0.40)), bevel=0.01)
        k.box(f"Crust{i}", (0.1, 0.22, 0.025), (-0.06 + i * 0.12, 0, 0.175), m("Crust", (0.56, 0.30, 0.14)), bevel=0.005)


# --- currencies and tools ------------------------------------------------------------------------------------------

def coin():
    k.cyl("Coin", 0.17, 0.05, (0, 0, 0.17), m("Coin", GOLD), verts=36, rot=(math.pi / 2, 0, 0), bevel=0.015)
    k.box("Hole", (0.08, 0.06, 0.08), (0, 0, 0.17), m("Hole", (0.62, 0.42, 0.12)), bevel=0.0)


def kitsunebi():
    glow = (0.56, 0.84, 1.0)
    pale = (0.86, 0.96, 1.0)
    ball("Flame", 0.11, (0, 0, 0.11), glow, 1.0)
    k.cyl("Tip", 0.095, 0.24, (0.0, 0, 0.29), k.mat("Flame", glow, glow=True), r2=0.0, verts=20, rot=(0, 0.25, 0))
    for side, lean in ((-1, -0.7), (1, 0.6)):
        k.cyl(f"Tongue{side}", 0.05, 0.16, (side * 0.08, 0, 0.2), k.mat("Flame", glow, glow=True), r2=0.0, verts=14,
              rot=(0, lean, 0))
    ball("Core", 0.06, (0, -0.06, 0.12), pale)
    k.cyl("CoreTip", 0.05, 0.12, (0.0, -0.06, 0.2), m("CoreTip", pale), r2=0.0, verts=14)


def storehouse():
    k.box("Walls", (0.34, 0.26, 0.24), (0, 0, 0.13), m("Wall", WHITE), bevel=0.02)
    k.box("Base", (0.36, 0.28, 0.07), (0, 0, 0.035), m("Base", (0.30, 0.30, 0.32)), bevel=0.01)
    k.prism("Roof", [(-0.24, 0.0), (0.24, 0.0), (0.0, 0.12)], 0.36, (0, 0, 0.25), m("Roof", (0.26, 0.26, 0.30)))
    k.box("Door", (0.09, 0.02, 0.13), (0, -0.135, 0.1), m("Door", WOOD_DARK), bevel=0.005)


def shop():
    k.box("Counter", (0.36, 0.22, 0.14), (0, 0, 0.07), m("Counter", WOOD), bevel=0.015)
    for x in (-0.16, 0.16):
        k.cyl(f"Post{x}", 0.015, 0.3, (x, -0.09, 0.29), m("Post", WOOD_DARK))
    k.box("Awning", (0.42, 0.28, 0.035), (0, -0.04, 0.44), m("Awning", RED), bevel=0.01, rot=(0.25, 0, 0))
    k.box("Noren", (0.34, 0.01, 0.08), (0, -0.16, 0.38), m("Noren", (0.24, 0.32, 0.52)), bevel=0.0)
    for i, c in enumerate(((0.95, 0.66, 0.74), WHITE, (0.62, 0.80, 0.48))):
        ball(f"Goods{i}", 0.04, (-0.1 + i * 0.1, 0, 0.17), c)


def build():
    k.box("Handle", (0.04, 0.04, 0.34), (0, 0, 0.17), m("Handle", WOOD), bevel=0.01, rot=(0, 0.5, 0))
    k.box("Head", (0.18, 0.08, 0.08), (0.08, 0, 0.32), m("Head", (0.50, 0.52, 0.56)), bevel=0.015, rot=(0, 0.5, 0))


def book():
    k.box("Cover", (0.26, 0.34, 0.07), (0, 0, 0.035), m("Cover", (0.72, 0.30, 0.26)), bevel=0.012)
    k.box("Pages", (0.24, 0.32, 0.05), (0.01, 0, 0.04), m("Pages", CREAM), bevel=0.004)
    k.box("Label", (0.12, 0.18, 0.005), (0, 0, 0.073), m("Label", CREAM), bevel=0.0)


def goals():
    k.cyl("Paper", 0.05, 0.3, (0, 0, 0.06), m("Paper", CREAM), rot=(0, math.pi / 2, 0), verts=20)
    for x in (-0.17, 0.17):
        k.cyl(f"Rod{x}", 0.03, 0.04, (x, 0, 0.06), m("Rod", WOOD_DARK), rot=(0, math.pi / 2, 0))
    k.box("Sheet", (0.28, 0.2, 0.006), (0, -0.1, 0.012), m("Paper", CREAM), bevel=0.0)
    k.box("Seal", (0.05, 0.05, 0.006), (0.07, -0.13, 0.018), m("Seal", RED), bevel=0.0)


def orders():
    hull = k.lathe("Hull", [(0.0, 0.0), (0.06, 0.01), (0.1, 0.06), (0.11, 0.09)], (0, 0, 0), m("Hull", WOOD))
    hull.scale = (2.0, 0.9, 1.0)
    k.cyl("Mast", 0.012, 0.3, (0, 0, 0.24), m("Mast", WOOD_DARK))
    k.box("Sail", (0.02, 0.18, 0.2), (0, 0, 0.27), m("Sail", CREAM), bevel=0.0)


def settings():
    k.cyl("Gear", 0.12, 0.05, (0, 0, 0.17), m("Gear", (0.60, 0.62, 0.66)), verts=24, rot=(math.pi / 2, 0, 0))
    for i in range(8):
        a = 2 * math.pi * i / 8
        k.box(f"Tooth{i}", (0.05, 0.05, 0.05), (math.cos(a) * 0.13, 0, 0.17 + math.sin(a) * 0.13), m("Gear", (0.60, 0.62, 0.66)),
              bevel=0.008, rot=(0, -a, 0))
    k.cyl("Hub", 0.04, 0.06, (0, 0, 0.17), m("Hub", (0.40, 0.42, 0.46)), rot=(math.pi / 2, 0, 0))


def lantern():
    red = (0.88, 0.30, 0.22)
    k.lathe("Lantern", [(0.06, 0.0), (0.12, 0.03), (0.15, 0.1), (0.155, 0.16), (0.15, 0.22), (0.12, 0.29), (0.06, 0.32)],
            (0, 0, 0.04), k.mat("Paper", red, glow=True))
    for z in (0.09, 0.15, 0.21, 0.27):  # (the bamboo ribs)
        r = 0.155 - abs(z - 0.17) * 0.5
        k.cyl(f"Rib{z}", r + 0.006, 0.008, (0, 0, 0.04 + z), m("Rib", (0.62, 0.20, 0.16)), verts=28)
    k.box("Mark", (0.1, 0.01, 0.08), (0, -0.152, 0.2), m("Mark", (0.98, 0.92, 0.80)), bevel=0.0)
    k.cyl("Cap", 0.07, 0.035, (0, 0, 0.37), m("Cap", (0.18, 0.14, 0.12)))
    k.cyl("Foot", 0.07, 0.035, (0, 0, 0.045), m("Cap", (0.18, 0.14, 0.12)))


def home():
    k.box("Walls", (0.3, 0.26, 0.2), (0, 0, 0.1), m("Wall", (0.92, 0.88, 0.78)), bevel=0.015)
    k.prism("Roof", [(-0.22, 0.0), (0.22, 0.0), (0.0, 0.13)], 0.32, (0, 0, 0.2), m("Roof", (0.26, 0.42, 0.46)))
    k.box("Door", (0.08, 0.02, 0.12), (0, -0.135, 0.06), m("Door", WOOD_DARK), bevel=0.005)


def person():
    ball("Head", 0.1, (0, 0, 0.3), (0.98, 0.86, 0.74))
    k.blob("Hair", (0.21, 0.21, 0.12), (0, 0.01, 0.36), m("Hair", (0.24, 0.18, 0.16)))
    k.lathe("Body", [(0.06, 0.0), (0.12, 0.02), (0.1, 0.18), (0.05, 0.22)], (0, 0, 0), m("Kimono", (0.42, 0.56, 0.72)))


def heart():
    for x in (-0.06, 0.06):
        ball(f"Lobe{x}", 0.09, (x, 0, 0.24), (0.92, 0.40, 0.46))
    k.cyl("Point", 0.13, 0.18, (0, 0, 0.12), m("Heart", (0.92, 0.40, 0.46)), r2=0.0, verts=24, rot=(math.pi, 0, 0))


def star():
    pts = []
    for i in range(10):
        r = 0.17 if i % 2 == 0 else 0.075
        a = math.pi / 2 + 2 * math.pi * i / 10
        pts.append((math.cos(a) * r, math.sin(a) * r))
    shape = k.prism("Star", pts, 0.07, (0, 0, 0.18), m("Star", GOLD), bevel=0.012)
    shape.rotation_euler = (0, 0, math.pi / 2)


def clock():
    k.cyl("Face", 0.15, 0.04, (0, 0, 0.17), m("Face", CREAM), verts=32, rot=(math.pi / 2, 0, 0), bevel=0.01)
    k.cyl("Rim", 0.16, 0.03, (0, 0.012, 0.17), m("Rim", WOOD), verts=32, rot=(math.pi / 2, 0, 0))
    k.box("HandA", (0.016, 0.01, 0.1), (0, -0.025, 0.21), m("Hand", WOOD_DARK), bevel=0.0)
    k.box("HandB", (0.07, 0.01, 0.016), (0.035, -0.025, 0.17), m("Hand", WOOD_DARK), bevel=0.0)


def sickle():
    k.box("Handle", (0.04, 0.04, 0.22), (0, 0, 0.11), m("Handle", WOOD), bevel=0.01)
    for i in range(8):  # (a curved blade from the handle's top, round to the left)
        a = i * math.pi * 0.11
        x, z = -0.1 + 0.1 * math.cos(a), 0.22 + 0.1 * math.sin(a)
        k.box(f"Blade{i}", (0.05, 0.02, 0.028), (x, 0, z), m("Blade", (0.72, 0.74, 0.78)), bevel=0.004, rot=(0, -a - math.pi / 2, 0))


def seed_bag():
    k.blob("Bag", (0.24, 0.12, 0.3), (0, 0, 0.15), m("Bag", (0.80, 0.66, 0.44)))
    k.box("Label", (0.12, 0.01, 0.1), (0, -0.065, 0.16), m("Label", LEAF), bevel=0.0)
    beans(5, (0.62, 0.50, 0.30), 0.02, 0.05, 0.3)


# --- the orchard and the gathering edge (phase 4b, D89) ---------------------------------------------------------------

def _fruit(name, r, c, leaf=True, squash=0.9, dimple=None):
    ball(name, r, (0, 0, r * squash), c, squash)
    k.cyl(name + "Stem", 0.012, 0.05, (0, 0, r * 2 * squash + 0.015), m("Stem", WOOD_DARK), verts=6)
    if dimple:
        k.cyl(name + "Calyx", r * 0.38, 0.02, (0, 0, r * 2 * squash - 0.005), m("Calyx", dimple), verts=5)
    if leaf:
        k.blob(name + "Leaf", (0.12, 0.05, 0.015), (0.06, 0, r * 2 * squash + 0.03), m("Leaf", LEAF), rot=(0, -0.4, 0.3), subdiv=1)


def persimmon():
    _fruit("Kaki", 0.15, (0.98, 0.55, 0.20), leaf=False, squash=0.8, dimple=(0.36, 0.44, 0.22))


def mikan():
    _fruit("Mikan", 0.14, (1.0, 0.64, 0.18), squash=0.85)
    ball("Mikan2", 0.1, (0.16, 0.06, 0.085), (1.0, 0.66, 0.2), 0.85)


def yusura():
    for i, (x, y) in enumerate(((-0.06, 0.0), (0.06, 0.02), (0.0, -0.07), (0.02, 0.08))):
        ball(f"Yusura{i}", 0.06, (x, y, 0.06), (0.90, 0.16, 0.18), 0.95)
        k.cyl(f"YusuraStem{i}", 0.006, 0.08, (x * 0.6, y * 0.6, 0.15), m("Stem", WOOD_DARK), verts=5, rot=(0.3, 0.2, 0))
    k.blob("YusuraLeaf", (0.13, 0.05, 0.015), (0.0, 0.03, 0.2), m("Leaf", LEAF), rot=(0, -0.3, 0.6), subdiv=1)


def kuwa():
    """Mulberries: three plump oval berries studded with little drupelets, on a big leaf."""
    import random as _r
    rnd = _r.Random(7)
    k.blob("KuwaLeaf", (0.3, 0.17, 0.015), (0.0, 0.04, 0.03), m("Leaf", LEAF), rot=(0, 0, 0.5), subdiv=1)
    dark, light = m("Mulberry", (0.30, 0.10, 0.22)), m("MulberryHi", (0.50, 0.18, 0.36))
    for i, (x, y, tilt) in enumerate(((-0.07, -0.01, 0.5), (0.06, 0.03, -0.4), (0.0, -0.08, 0.1))):
        cz = 0.11
        k.blob(f"Kuwa{i}", (0.075, 0.075, 0.12), (x, y, cz), dark, rot=(tilt, 0, 0), subdiv=2)
        for j in range(14):
            a = rnd.uniform(0, 2 * math.pi)
            h = rnd.uniform(-0.05, 0.05)
            px = x + math.cos(a) * 0.036
            py = y + math.sin(a) * 0.036 * math.cos(tilt) - h * math.sin(tilt)
            pz = cz + h * math.cos(tilt) + math.sin(a) * 0.036 * math.sin(tilt)
            k.blob(f"Drupe{i}_{j}", (0.026, 0.026, 0.026), (px, py, pz), light if j % 3 == 0 else dark, subdiv=1)
        k.cyl(f"KuwaStem{i}", 0.007, 0.05, (x, y + 0.04 * math.sin(tilt), cz + 0.075), m("Stem", (0.40, 0.56, 0.26)), verts=5, rot=(tilt, 0, 0))


def ume():
    for i, (x, y) in enumerate(((-0.07, 0), (0.08, 0.03), (0.0, -0.08))):
        ball(f"Ume{i}", 0.08, (x, y, 0.075), (0.74, 0.84, 0.36), 0.95)
    k.blob("UmeLeaf", (0.14, 0.06, 0.015), (0.02, 0.02, 0.17), m("Leaf", LEAF), rot=(0, -0.3, 0.6), subdiv=1)


def wood():
    for i, (y, z) in enumerate(((-0.07, 0.06), (0.07, 0.06), (0.0, 0.17))):
        k.cyl(f"Log{i}", 0.065, 0.34, (0, y, z), m("Bark", (0.52, 0.36, 0.24)), verts=12, rot=(0, math.pi / 2, 0))
        for side in (-1, 1):
            k.cyl(f"Ring{i}", 0.058, 0.01, (side * 0.17, y, z), m("Ring", (0.88, 0.72, 0.48)), verts=12, rot=(0, math.pi / 2, 0))


def bamboo():
    for i, x in enumerate((-0.08, 0.0, 0.08)):
        h = 0.36 - abs(x) * 0.8
        k.cyl(f"Pole{i}", 0.032, h, (x, 0, h / 2), m("Bamboo", (0.62, 0.74, 0.40)), verts=10)
        for j in range(1, 3):
            k.cyl(f"Node{i}{j}", 0.036, 0.016, (x, 0, h * j / 3), m("Node", (0.50, 0.62, 0.32)), verts=10)
    k.cyl("Tie", 0.13, 0.03, (0, 0, 0.12), m("Rope", STRAW), verts=14)


def stone():
    k.blob("Stone1", (0.26, 0.2, 0.15), (0, 0, 0.07), m("Stone", (0.70, 0.68, 0.64)), rot=(0, 0, 0.4))
    k.blob("Stone2", (0.16, 0.13, 0.11), (0.1, 0.08, 0.17), m("StoneLight", (0.80, 0.78, 0.74)), rot=(0, 0, 1.0))


def sapling():
    k.lathe("Pot", [(0.0, 0.0), (0.09, 0.0), (0.12, 0.13), (0.13, 0.15), (0.0, 0.15)], (0, 0, 0), m("Pot", (0.80, 0.46, 0.32)))
    k.cyl("Soil", 0.115, 0.02, (0, 0, 0.145), m("Soil", (0.42, 0.30, 0.22)), verts=16)
    k.cyl("Stem", 0.014, 0.16, (0, 0, 0.23), m("Stem", WOOD_DARK), verts=6)
    ball("Crown", 0.1, (0, 0, 0.36), LEAF, 0.9)
    ball("Crown2", 0.07, (0.07, 0.02, 0.31), LEAF_DARK, 0.9)


def fertilizer():
    k.blob("Bag", (0.26, 0.14, 0.32), (0, 0, 0.16), m("Bag", (0.86, 0.80, 0.62)))
    k.box("Label", (0.14, 0.01, 0.12), (0, -0.075, 0.17), m("Label", (0.52, 0.36, 0.24)), bevel=0.0)
    k.cyl("Sprout", 0.012, 0.08, (0, 0, 0.36), m("Stem", LEAF_DARK), verts=6)
    k.blob("SproutLeaf", (0.08, 0.04, 0.015), (0.03, 0, 0.4), m("Leaf", LEAF), rot=(0, -0.4, 0), subdiv=1)
    k.blob("SproutLeaf2", (0.08, 0.04, 0.015), (-0.03, 0, 0.39), m("Leaf", LEAF), rot=(0, 0.4, 0), subdiv=1)


def cow_feed():
    """The feed mill's cow feed (D97): a tied burlap sack, its mouth open on golden meal, a little spilled."""
    k.blob("Sack", (0.26, 0.22, 0.3), (0, 0, 0.15), m("Sack", (0.82, 0.70, 0.48)))
    k.cyl("Mouth", 0.1, 0.04, (0, 0, 0.31), m("SackDark", (0.66, 0.54, 0.36)), verts=14)
    k.blob("Meal", (0.17, 0.17, 0.06), (0, 0, 0.33), m("Meal", (0.92, 0.78, 0.40)), subdiv=2)
    k.blob("Spill", (0.16, 0.1, 0.03), (0.13, -0.08, 0.015), m("Meal", (0.92, 0.78, 0.40)), subdiv=1)
    k.cyl("Tie", 0.12, 0.025, (0, 0, 0.26), m("Rope", STRAW), verts=14)


# --- the charcoal grill's dishes (D98) ---------------------------------------------------------------------------------

def tamagoyaki():
    plate()
    for i in range(3):  # (the rolled omelette in slices, the spiral of layers on the cut faces)
        x = -0.1 + i * 0.1
        k.box(f"Slice{i}", (0.085, 0.16, 0.1), (x, 0, 0.08), m("Egg", (0.98, 0.84, 0.40)), bevel=0.025, segments=3)
        k.box(f"Layer{i}", (0.088, 0.12, 0.012), (x, 0, 0.09), m("EggDark", (0.92, 0.70, 0.30)), bevel=0.004, segments=1)
    k.blob("Daikon", (0.07, 0.06, 0.04), (0.14, 0.08, 0.05), m("Daikon", WHITE), subdiv=1)


def yaki_onigiri():
    plate()
    for i, x in enumerate((-0.07, 0.08)):
        k.blob(f"Rice{i}", (0.16, 0.12, 0.15), (x, 0, 0.1), m("GrilledRice", (0.84, 0.62, 0.36)), rot=(0, 0, 0.3 * (i - 0.5)), subdiv=2)
        k.blob(f"Char{i}", (0.1, 0.08, 0.03), (x, -0.03, 0.17), m("Char", (0.58, 0.36, 0.20)), subdiv=1)


def _skewered(name, body, belly, fin):
    plate(0.22)
    _fish(name, 0.34, body, belly, fin, z=0.07)
    k.cyl("Skewer", 0.008, 0.46, (0, 0, 0.09), m("Skewer", STRAW), verts=6, rot=(0, math.pi / 2, 0))


def grilled_ayu():
    _skewered("GAyu", (0.66, 0.60, 0.48), (0.90, 0.86, 0.74), (0.58, 0.46, 0.30))
    for i in range(4):
        k.blob(f"Salt{i}", (0.015, 0.015, 0.01), (-0.08 + i * 0.05, -0.03, 0.135), m("Salt", WHITE), subdiv=1)


def carp_kabayaki():
    plate()
    for i in range(2):
        k.box(f"Fillet{i}", (0.3, 0.1, 0.04), (0, -0.06 + i * 0.12, 0.05), m("Kabayaki", (0.62, 0.36, 0.20)), bevel=0.02, segments=2)
        for j in range(3):
            k.box(f"Mark{i}{j}", (0.02, 0.1, 0.005), (-0.08 + j * 0.08, -0.06 + i * 0.12, 0.072), m("Grill", (0.36, 0.20, 0.12)), bevel=0.002, segments=1)
        k.cyl(f"Skewer{i}", 0.006, 0.4, (0, -0.06 + i * 0.12, 0.05), m("Skewer", STRAW), verts=6, rot=(0, math.pi / 2, 0))


def tai_shioyaki():
    _skewered("GTai", (0.92, 0.58, 0.50), (0.98, 0.86, 0.80), (0.82, 0.36, 0.34))
    k.blob("Lemon", (0.06, 0.06, 0.03), (0.14, 0.1, 0.04), m("Sudachi", (0.62, 0.80, 0.30)), subdiv=1)


# --- the sushi bench's dishes and the fish trap (D99) ------------------------------------------------------------------

def _geta():
    k.box("Geta", (0.42, 0.24, 0.04), (0, 0, 0.04), m("Geta", (0.86, 0.72, 0.50)), bevel=0.01, segments=2)
    for x in (-0.14, 0.14):
        k.box("GetaFoot", (0.04, 0.22, 0.03), (x, 0, 0.012), m("GetaDark", (0.62, 0.48, 0.32)), bevel=0.005, segments=1)


def _nigiri(name, x, neta):
    k.blob(name + "Rice", (0.12, 0.07, 0.06), (x, 0, 0.09), m("Rice", WHITE), subdiv=2)
    k.blob(name + "Neta", (0.14, 0.08, 0.03), (x, 0, 0.13), m(name + "Neta", neta), subdiv=2)


def inari():
    _geta()
    for i, x in enumerate((-0.09, 0.09)):
        k.blob(f"Pouch{i}", (0.15, 0.1, 0.1), (x, 0, 0.11), m("Aburaage", (0.86, 0.60, 0.30)), subdiv=2)
        k.blob(f"Top{i}", (0.1, 0.07, 0.02), (x + 0.03, 0, 0.16), m("Rice", WHITE), subdiv=1)


def ayu_zushi():
    _geta()
    _nigiri("Ayu1", -0.09, (0.70, 0.76, 0.74))
    _nigiri("Ayu2", 0.09, (0.70, 0.76, 0.74))


def tai_nigiri():
    _geta()
    _nigiri("Tai1", -0.09, (0.98, 0.72, 0.64))
    _nigiri("Tai2", 0.09, (0.98, 0.72, 0.64))
    k.blob("Gari", (0.06, 0.05, 0.02), (0.17, 0.08, 0.07), m("Gari", (0.98, 0.78, 0.76)), subdiv=1)


def norimaki():
    plate()
    for i, (x, y) in enumerate(((-0.08, -0.05), (0.08, -0.05), (0.0, 0.08))):
        k.cyl(f"Roll{i}", 0.06, 0.07, (x, y, 0.065), m("Nori", (0.18, 0.28, 0.20)), verts=16)
        k.cyl(f"RollRice{i}", 0.048, 0.072, (x, y, 0.066), m("Rice", WHITE), verts=14)
        k.cyl(f"RollCore{i}", 0.017, 0.074, (x, y, 0.067), m("Takuan", (0.98, 0.86, 0.36)), verts=8)


def fish_trap():
    """A woven bamboo fish trap (a cone basket), a rope tied to its neck."""
    k.lathe("Trap", [(0.0, 0.0), (0.12, 0.0), (0.15, 0.08), (0.13, 0.24), (0.07, 0.34), (0.05, 0.38), (0.0, 0.38)], (0, 0, 0),
            m("Bamboo", (0.78, 0.66, 0.40)), verts=14)
    for z in (0.08, 0.18, 0.28):
        k.cyl(f"Band{z}", 0.15 - z * 0.25, 0.015, (0, 0, z), m("Weave", (0.58, 0.46, 0.26)), verts=14)
    k.cyl("Rope", 0.012, 0.3, (0.12, 0, 0.36), m("Rope", STRAW), verts=6, rot=(0, 1.0, 0))


# --- the noodle stall's and the smokehouse's (D101) --------------------------------------------------------------------

def _noodle_bowl(broth):
    bowl((0.62, 0.24, 0.22), broth, r=0.19)
    udon_c = m("Udon", (0.98, 0.95, 0.86))
    k.blob("NoodleNest", (0.24, 0.2, 0.04), (0, 0.01, 0.118), udon_c, subdiv=2)
    for i in range(7):  # (thick udon strands lying side by side over the nest, gently curved)
        y = -0.075 + i * 0.025
        k.blob(f"Noodle{i}", (0.24 - abs(i - 3) * 0.03, 0.022, 0.022), (0.01 * ((i % 2) * 2 - 1), y + 0.01, 0.134), udon_c,
               rot=(0, 0, 0.18 * math.sin(i)), subdiv=1)
    k.blob("Negi", (0.04, 0.04, 0.012), (-0.08, 0.06, 0.145), m("Negi", LEAF), subdiv=1)


def udon():
    _noodle_bowl((0.82, 0.62, 0.38))
    k.blob("Kamaboko", (0.07, 0.05, 0.02), (0.08, -0.05, 0.145), m("Kamaboko", (0.98, 0.78, 0.82)), subdiv=1)


def tsukimi_udon():
    _noodle_bowl((0.82, 0.62, 0.38))
    k.blob("EggWhite", (0.13, 0.12, 0.025), (0.02, -0.02, 0.145), m("EggWhite", WHITE), subdiv=2)
    ball("Yolk", 0.035, (0.02, -0.02, 0.16), (0.98, 0.70, 0.18), squash=0.6)


def kitsune_udon():
    _noodle_bowl((0.82, 0.62, 0.38))
    k.box("Aburaage", (0.15, 0.12, 0.025), (0.03, -0.02, 0.15), m("Aburaage", (0.86, 0.60, 0.30)), bevel=0.02, segments=2, rot=(0, 0, 0.3))


def houtou():
    _noodle_bowl((0.70, 0.50, 0.30))
    for i, (x, y) in enumerate(((0.07, -0.05), (-0.06, -0.06))):
        k.blob(f"Kabocha{i}", (0.07, 0.05, 0.04), (x, y, 0.15), m("Kabocha", (0.96, 0.66, 0.24)), subdiv=1)
        k.blob(f"Rind{i}", (0.07, 0.015, 0.03), (x, y + 0.025, 0.15), m("Rind", (0.30, 0.46, 0.26)), subdiv=1)


def iburigakko():
    plate()
    for i in range(4):  # (smoked pickled daikon in slices, a dark smoky rind)
        x = -0.12 + i * 0.08
        k.cyl(f"Slice{i}", 0.05, 0.025, (x, 0, 0.05 + i * 0.004), m("Iburi", (0.92, 0.80, 0.56)), verts=14, rot=(0, 0.5, 0))
        k.cyl(f"Rind{i}", 0.052, 0.022, (x - 0.004, 0, 0.05 + i * 0.004), m("Smoked", (0.56, 0.36, 0.20)), verts=14, rot=(0, 0.5, 0))


def kunsei_tamago():
    plate()
    for i, (x, y) in enumerate(((-0.07, 0.0), (0.07, 0.02), (0.0, 0.08))):
        k.blob(f"Egg{i}", (0.1, 0.1, 0.12), (x, y, 0.08), m("SmokedEgg", (0.74, 0.50, 0.28)), subdiv=2)
    k.blob("Half", (0.1, 0.1, 0.04), (0.02, -0.08, 0.05), m("SmokedEgg", (0.74, 0.50, 0.28)), subdiv=2)
    ball("HalfYolk", 0.03, (0.02, -0.08, 0.07), (0.98, 0.70, 0.22), squash=0.5)


def smoked_ayu():
    _skewered("SAyu", (0.62, 0.42, 0.24), (0.80, 0.62, 0.40), (0.48, 0.30, 0.18))


def smoked_carp():
    plate()
    for i in range(2):
        k.box(f"Fillet{i}", (0.28, 0.11, 0.05), (0, -0.065 + i * 0.13, 0.055), m("SmokedCarp", (0.82, 0.48, 0.26)), bevel=0.025, segments=2)
        k.box(f"Skin{i}", (0.28, 0.11, 0.012), (0, -0.065 + i * 0.13, 0.03), m("Smoked", (0.50, 0.30, 0.18)), bevel=0.004, segments=1)


# --- the waters' catch (phase 7, D92) ----------------------------------------------------------------------------------

def _fish(name, length, body, belly, fin, z=0.08):
    k.blob(name + "Body", (length, length * 0.32, length * 0.38), (0, 0, z), m(name + "Body", body), subdiv=2)
    k.blob(name + "Belly", (length * 0.7, length * 0.26, length * 0.16), (0.01, 0, z - length * 0.1), m(name + "Belly", belly), subdiv=2)
    for side in (-1, 1):  # (a forked tail, joined to the body)
        k.blob(name + "Tail", (length * 0.22, 0.03, length * 0.1), (-length * 0.55, 0, z + side * length * 0.08), m(name + "Fin", fin),
               rot=(0, side * 0.6, 0), subdiv=1)
    k.blob(name + "Root", (length * 0.16, length * 0.14, length * 0.16), (-length * 0.44, 0, z), m(name + "Body", body), subdiv=2)
    k.blob(name + "Fin", (length * 0.22, 0.02, length * 0.12), (-0.02, 0, z + length * 0.2), m(name + "Fin", fin), subdiv=1)
    ball(name + "Eye", 0.018, (length * 0.38, -length * 0.13, z + length * 0.06), (0.1, 0.08, 0.08))


def ayu():
    _fish("Ayu", 0.36, (0.56, 0.66, 0.66), (0.92, 0.92, 0.86), (0.86, 0.78, 0.40))


def carp():
    _fish("Carp", 0.38, (0.92, 0.52, 0.24), (0.98, 0.92, 0.82), (0.96, 0.40, 0.22), z=0.09)
    k.blob("CarpSpot", (0.1, 0.12, 0.06), (0.02, -0.05, 0.14), m("CarpSpot", WHITE), subdiv=1)


def tai():
    _fish("Tai", 0.38, (0.94, 0.46, 0.44), (0.99, 0.86, 0.80), (0.86, 0.30, 0.32), z=0.1)


def shijimi():
    for i, (x, y) in enumerate(((-0.07, 0.0), (0.07, 0.03), (0.0, -0.07), (0.02, 0.08))):
        k.blob(f"Shell{i}", (0.12, 0.1, 0.06), (x, y, 0.035 + i * 0.012), m("Shell", (0.36, 0.30, 0.26) if i % 2 else (0.50, 0.42, 0.34)),
               rot=(0, 0, i * 0.8), subdiv=2)


def nori():
    k.box("Sheet", (0.3, 0.3, 0.02), (0, 0, 0.03), m("Nori", (0.18, 0.28, 0.20)), bevel=0.01, rot=(0, 0, 0.3))
    k.box("Sheet2", (0.28, 0.28, 0.02), (0.02, 0.02, 0.055), m("Nori2", (0.22, 0.34, 0.24)), bevel=0.01, rot=(0, 0, 0.1))
    k.box("Band", (0.06, 0.32, 0.03), (0.02, 0.02, 0.06), m("Band", (0.86, 0.32, 0.26)), bevel=0.005, rot=(0, 0, 0.1))


def onigiri():
    plate()
    for i, x in enumerate((-0.07, 0.08)):
        k.blob(f"Rice{i}", (0.16, 0.12, 0.15), (x, 0, 0.1), m("Rice", WHITE), rot=(0, 0, 0.3 * (i - 0.5)), subdiv=2)
        k.box(f"Nori{i}", (0.1, 0.13, 0.06), (x, 0, 0.05), m("Nori", (0.18, 0.28, 0.20)), bevel=0.01)


def clam_soup():
    bowl((0.44, 0.24, 0.20), (0.80, 0.62, 0.38))
    for i in range(3):
        a = i * 2.1
        k.blob(f"Clam{i}", (0.06, 0.05, 0.03), (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.17), m("Clam", (0.40, 0.33, 0.28)), subdiv=1)
    k.blob("Scallion", (0.03, 0.03, 0.01), (0.02, 0.03, 0.185), m("Scallion", LEAF), subdiv=1)


# --- D223: Hay Day-style materials and tools (drops; tools clear obstacles) -------------------------------------------
def plank():
    """Three sawn boards stacked crosswise, grain-coloured, one a shade lighter."""
    for i, (z, yaw, c) in enumerate(((0.035, 0.0, (0.72, 0.52, 0.32)), (0.1, 0.25, (0.80, 0.60, 0.38)), (0.165, -0.15, (0.68, 0.48, 0.28)))):
        k.box(f"Board{i}", (0.38, 0.11, 0.05), (0, 0, z), m(f"Board{i}", c), bevel=0.01, rot=(0, 0, yaw))
        k.box(f"Grain{i}", (0.3, 0.012, 0.004), (0, -0.02, z + 0.027), m("Grain", (0.55, 0.36, 0.20)), bevel=0.0, rot=(0, 0, yaw))


def nail():
    """Three big square-headed iron nails (wakugi), lying crossed."""
    iron = m("Iron", (0.42, 0.42, 0.44))
    for i, (yaw, y) in enumerate(((0.3, -0.05), (-0.25, 0.04), (0.9, 0.0))):
        k.cyl(f"Shank{i}", 0.018, 0.3, (0, y, 0.03 + i * 0.035), iron, verts=8, r2=0.006, rot=(0, math.pi / 2, yaw))
        k.box(f"Head{i}", (0.03, 0.06, 0.06), (-0.15 * math.cos(yaw), y - 0.15 * math.sin(yaw), 0.03 + i * 0.035), m("IronHead", (0.36, 0.36, 0.38)),
              bevel=0.006, rot=(0, 0, yaw))


def rope():
    """A coil of straw rope: three stacked turns and a loose end."""
    straw = m("Rope", STRAW)
    for i in range(3):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.12 - i * 0.012, minor_radius=0.03, location=(0, 0, 0.035 + i * 0.05),
                                         major_segments=24, minor_segments=8)
        o = bpy.context.active_object
        o.name = f"Coil{i}"
        o.data.materials.append(straw)
    k.cyl("RopeEnd", 0.028, 0.16, (0.16, -0.05, 0.03), straw, verts=8, rot=(0, math.pi / 2, -0.5))


def land_deed():
    """A land deed: a rolled paper scroll with a red seal and a cord."""
    k.cyl("Scroll", 0.06, 0.32, (0, 0, 0.06), m("Paper", CREAM), verts=16, rot=(0, math.pi / 2, 0))
    for side in (-1, 1):
        k.cyl(f"Rod{side}", 0.022, 0.04, (side * 0.18, 0, 0.06), m("RodWood", WOOD_DARK), verts=10, rot=(0, math.pi / 2, 0))
    k.box("Sheet", (0.26, 0.16, 0.008), (0, -0.1, 0.012), m("Paper", CREAM), bevel=0.002, rot=(0.0, 0, 0.05))
    k.cyl("Seal", 0.04, 0.012, (0.06, -0.12, 0.02), m("Seal", RED), verts=14)
    k.cyl("Cord", 0.064, 0.025, (-0.04, 0, 0.06), m("Cord", RED), verts=16, rot=(0, math.pi / 2, 0))


def axe():
    """A woodcutter's axe: a long wooden handle and a heavy steel head."""
    k.cyl("Handle", 0.022, 0.42, (0, 0, 0.03), m("Handle", WOOD), verts=10, rot=(0, math.pi / 2, 0.15))
    k.box("Head", (0.1, 0.18, 0.05), (0.17, 0.07, 0.04), m("Steel", (0.62, 0.64, 0.68)), bevel=0.012, rot=(0, 0.0, 0.15))
    k.box("Edge", (0.13, 0.04, 0.052), (0.17, 0.16, 0.04), m("SteelEdge", (0.84, 0.86, 0.90)), bevel=0.008, rot=(0, 0, 0.15))


def saw():
    """A Japanese pull saw (nokogiri): a cane-wrapped handle and a long thin blade with teeth."""
    k.cyl("Grip", 0.022, 0.16, (-0.14, 0, 0.025), m("Cane", (0.66, 0.48, 0.30)), verts=10, rot=(0, math.pi / 2, 0))
    k.box("Blade", (0.3, 0.07, 0.006), (0.08, 0, 0.012), m("Blade", (0.74, 0.76, 0.80)), bevel=0.002)
    for i in range(12):
        k.box(f"Tooth{i}", (0.014, 0.014, 0.006), (-0.05 + i * 0.024, -0.04, 0.012), m("Blade", (0.74, 0.76, 0.80)), bevel=0.0,
              rot=(0, 0, math.pi / 4))


def pickaxe():
    """A pickaxe: a wooden handle and a curved two-pointed iron head."""
    k.cyl("Handle", 0.022, 0.42, (0, 0, 0.03), m("Handle", WOOD), verts=10, rot=(0, math.pi / 2, -0.1))
    for side in (-1, 1):
        k.cyl(f"Pick{side}", 0.03, 0.15, (0.19, side * 0.075, 0.05), m("Iron", (0.50, 0.50, 0.54)), verts=8, r2=0.006,
              rot=(-side * math.pi / 2 + side * 0.25, 0, 0))
    k.box("Socket", (0.06, 0.06, 0.06), (0.19, 0, 0.05), m("Iron", (0.50, 0.50, 0.54)), bevel=0.01)


# --- D253: the farm's new ingredients and the new stalls' dishes ------------------------------------------------------

def miso():
    """A small wooden tub of miso, the paste heaped and smoothed with a wooden paddle."""
    k.lathe("Tub", [(0.15, 0.0), (0.16, 0.02), (0.17, 0.16), (0.155, 0.165), (0.15, 0.03)], (0, 0, 0), m("Tub", WOOD))
    for z in (0.04, 0.13):
        k.cyl(f"Hoop{z}", 0.172, 0.015, (0, 0, z), m("Hoop", WOOD_DARK), verts=28)
    k.blob("Miso", (0.27, 0.27, 0.08), (0, 0, 0.17), m("Miso", (0.72, 0.50, 0.28)), subdiv=2)
    k.box("Paddle", (0.04, 0.2, 0.012), (0.06, -0.04, 0.22), m("Paddle", (0.86, 0.72, 0.50)), bevel=0.005, rot=(0.5, 0, 0.4))


def soy_sauce():
    """A soy sauce bottle: dark glass, a red cap, a paper label."""
    k.lathe("Bottle", [(0.0, 0.0), (0.09, 0.0), (0.1, 0.02), (0.1, 0.2), (0.07, 0.26), (0.035, 0.3), (0.035, 0.33), (0.0, 0.33)],
            (0, 0, 0), m("Shoyu", (0.24, 0.13, 0.08)))
    k.cyl("Cap", 0.042, 0.04, (0, 0, 0.35), m("Cap", RED), verts=16)
    k.cyl("Label", 0.103, 0.09, (0, 0, 0.11), m("Label", CREAM), verts=24)


def anko():
    """A bowl of sweet bean paste, a few whole beans on top."""
    bowl(CREAM, None, r=0.17)
    k.blob("Anko", (0.26, 0.26, 0.09), (0, 0, 0.11), m("Anko", (0.36, 0.14, 0.14)), subdiv=2)
    beans(4, (0.48, 0.16, 0.16), 0.022, 0.06, 0.155)


def noodle_dough():
    """A ball of noodle dough on a wooden board, a rolling pin beside it."""
    k.box("Board", (0.4, 0.3, 0.03), (0, 0, 0.015), m("Board", (0.80, 0.62, 0.40)), bevel=0.01)
    k.blob("Dough", (0.2, 0.18, 0.1), (-0.03, 0.01, 0.08), m("Dough", (0.97, 0.93, 0.82)), subdiv=2)
    k.cyl("Pin", 0.022, 0.36, (0.1, -0.08, 0.055), m("Pin", WOOD), verts=12, rot=(0, math.pi / 2, 0.3))


def umeboshi():
    """Three wrinkled red pickled plums on a small dish, a shiso leaf under them."""
    plate(0.17)
    k.blob("Shiso", (0.2, 0.12, 0.01), (0, 0.02, 0.035), m("Shiso", (0.46, 0.20, 0.30)), subdiv=1)
    for i, (x, y) in enumerate(((-0.06, -0.02), (0.06, -0.02), (0.0, 0.06))):
        ball(f"Ume{i}", 0.055, (x, y, 0.08), (0.80, 0.22, 0.24), squash=0.85)


def dashi():
    """A bowl of golden dashi stock, a strip of kombu and bonito flakes beside it."""
    bowl(CERAMIC, (0.90, 0.72, 0.40), r=0.17)
    k.blob("Kombu", (0.22, 0.06, 0.012), (0.02, 0.17, 0.02), m("Kombu", (0.20, 0.26, 0.18)), subdiv=1)
    for i in range(5):
        k.blob(f"Flake{i}", (0.04, 0.03, 0.006), (-0.14 + i * 0.02, -0.15, 0.02 + i * 0.004), m("Bonito", (0.86, 0.62, 0.48)), subdiv=1)


def tako():
    """An octopus, round head and curling legs, a soft red."""
    red = (0.84, 0.36, 0.34)
    ball("Head", 0.1, (0, 0.02, 0.2), red, squash=1.15)
    for i in range(6):
        a = 2 * math.pi * i / 6
        k.blob(f"Leg{i}", (0.05, 0.17, 0.04), (math.cos(a) * 0.075, math.sin(a) * 0.075, 0.07), m("Tako", red),
               rot=(-0.5 * math.sin(a), 0.5 * math.cos(a), a + math.pi / 2), subdiv=2)
    for x in (-0.035, 0.035):
        ball(f"Eye{x}", 0.016, (x, -0.075, 0.21), (0.16, 0.10, 0.08))


def takoyaki():
    """Six takoyaki in a boat-shaped tray, sauce, mayonnaise and green nori on top, a toothpick."""
    k.box("Tray", (0.36, 0.22, 0.04), (0, 0, 0.02), m("Tray", (0.86, 0.72, 0.50)), bevel=0.01)
    for i in range(6):
        x, y = -0.11 + (i % 3) * 0.11, -0.05 + (i // 3) * 0.1
        ball(f"Ball{i}", 0.048, (x, y, 0.08), (0.78, 0.52, 0.26))
        k.blob(f"Sauce{i}", (0.07, 0.07, 0.015), (x, y, 0.118), m("Sauce", (0.36, 0.18, 0.10)), subdiv=1)
        k.blob(f"Aonori{i}", (0.02, 0.02, 0.006), (x + 0.01, y, 0.128), m("Aonori", LEAF), subdiv=1)
    k.cyl("Pick", 0.004, 0.16, (0.0, 0.05, 0.16), m("Pick", (0.86, 0.72, 0.50)), verts=6, rot=(0.4, 0, 0))


def oden():
    """A bowl of oden: a round of daikon, an egg, a triangle of konnyaku, and a skewer."""
    bowl((0.50, 0.30, 0.20), (0.86, 0.70, 0.44), r=0.18)
    k.cyl("Daikon", 0.06, 0.05, (-0.06, 0.02, 0.13), m("Daikon", (0.96, 0.86, 0.62)), verts=18)
    ball("Egg", 0.045, (0.06, 0.04, 0.13), (0.82, 0.62, 0.38), squash=1.2)
    k.box("Konnyaku", (0.07, 0.07, 0.03), (0.02, -0.07, 0.13), m("Konnyaku", (0.46, 0.42, 0.40)), bevel=0.008, rot=(0, 0, 0.6))
    k.cyl("Skewer", 0.005, 0.3, (0.0, 0.0, 0.22), m("Skewer", (0.86, 0.72, 0.50)), verts=6, rot=(0.6, 0.3, 0))


def gyoza():
    """Five pan-fried gyoza side by side on a plate, browned on one side, a little dish of sauce."""
    plate(0.2)
    for i in range(5):
        x = -0.12 + i * 0.06
        k.blob(f"Gyoza{i}", (0.06, 0.13, 0.05), (x, 0.0, 0.06), m("Gyoza", (0.96, 0.88, 0.70)), rot=(0, 0.25, 0), subdiv=2)
        k.blob(f"Crisp{i}", (0.055, 0.12, 0.012), (x - 0.006, 0.0, 0.035), m("Crisp", (0.74, 0.50, 0.26)), subdiv=1)
    k.cyl("Dish", 0.04, 0.02, (0.12, 0.12, 0.04), m("Dish", WHITE), verts=16)
    k.cyl("Tare", 0.032, 0.006, (0.12, 0.12, 0.05), m("Tare", (0.30, 0.16, 0.10)), verts=16)


def okonomiyaki():
    """An okonomiyaki on a plate: a thick round pancake, dark sauce, mayonnaise lines, bonito flakes."""
    plate(0.21)
    k.cyl("Pancake", 0.17, 0.05, (0, 0, 0.06), m("Pancake", (0.82, 0.58, 0.32)), verts=28, bevel=0.015)
    k.cyl("Sauce", 0.155, 0.01, (0, 0, 0.088), m("Sauce", (0.36, 0.18, 0.10)), verts=28)
    for i in range(4):
        k.box(f"Mayo{i}", (0.26 - abs(i - 1.5) * 0.06, 0.012, 0.008), (0, -0.07 + i * 0.045, 0.096), m("Mayo", (0.98, 0.94, 0.80)),
              bevel=0.003, rot=(0, 0, 0.5))
    for i in range(4):
        k.blob(f"Flake{i}", (0.035, 0.025, 0.006), (-0.05 + i * 0.03, 0.04 - i * 0.02, 0.102), m("Bonito", (0.86, 0.62, 0.48)), subdiv=1)


def tempura():
    """Tempura on a paper-lined plate: two prawns and a slice of sweet potato in golden batter."""
    plate(0.2)
    k.box("Paper", (0.26, 0.22, 0.005), (0, 0, 0.033), m("Paper", WHITE), bevel=0.002, rot=(0, 0, 0.3))
    for i, y in enumerate((-0.05, 0.04)):
        k.blob(f"Prawn{i}", (0.26, 0.06, 0.055), (0.0, y, 0.07), m("Batter", (0.96, 0.78, 0.40)), rot=(0, 0, 0.4), subdiv=2)
        k.blob(f"Tail{i}", (0.04, 0.04, 0.02), (0.12, y + 0.05, 0.08), m("Tail", (0.90, 0.36, 0.30)), rot=(0, 0, 0.4), subdiv=1)
    k.cyl("Imo", 0.05, 0.025, (-0.1, 0.1, 0.06), m("Imo", (0.96, 0.82, 0.40)), verts=16)


def kakigori():
    """A bowl of shaved ice heaped high, orange mikan syrup over it, a little spoon."""
    k.lathe("Glass", [(0.06, 0.0), (0.08, 0.02), (0.15, 0.12), (0.14, 0.125), (0.07, 0.03)], (0, 0, 0), m("Glass", (0.70, 0.84, 0.90)))
    k.blob("Ice", (0.26, 0.26, 0.2), (0, 0, 0.19), m("Ice", (0.97, 0.98, 1.0)), subdiv=2)
    k.blob("Syrup", (0.2, 0.2, 0.06), (0, 0, 0.27), m("Syrup", (0.98, 0.58, 0.24)), subdiv=2)
    k.cyl("Spoon", 0.008, 0.18, (0.08, -0.04, 0.25), m("Spoon", (0.80, 0.80, 0.82)), verts=6, rot=(0.5, 0.5, 0))


# --- D254: seasonal crops and rare seeds ------------------------------------------------------------------------------

def bamboo_shoot():
    for i, (x, y, h) in enumerate(((-0.06, 0.0, 0.3), (0.08, 0.03, 0.22))):
        k.lathe(f"Shoot{i}", [(0.0, 0.0), (0.07, 0.0), (0.075, 0.04), (0.06, h * 0.5), (0.03, h * 0.85), (0.0, h)], (x, y, 0),
                m("Husk", (0.66, 0.48, 0.28)), verts=12)
        ball(f"Tip{i}", 0.018, (x, y, h - 0.01), (0.56, 0.66, 0.30))


def sakura_leaf():
    plate(0.18)
    for i in range(3):
        k.blob(f"Leaf{i}", (0.12, 0.24, 0.02), (-0.06 + i * 0.06, 0.0, 0.05 + i * 0.01), m("SakuraLeaf", (0.46, 0.62, 0.34)), rot=(0, 0, -0.4 + i * 0.4), subdiv=2)
    ball("Blossom", 0.04, (0.08, -0.08, 0.09), (0.98, 0.78, 0.84), squash=0.6)


def edamame():
    bowl(CREAM, None, r=0.17)
    for i in range(7):
        a = i * 0.9
        k.blob(f"Pod{i}", (0.14, 0.05, 0.035), (math.cos(a) * 0.06, math.sin(a) * 0.06, 0.12 + (i % 2) * 0.02), m("Pod", (0.46, 0.70, 0.30)),
               rot=(0, 0, a + 0.8), subdiv=2)


def cucumber():
    for i, x in enumerate((-0.05, 0.06)):
        k.blob(f"Cuke{i}", (0.08, 0.36, 0.08), (x, 0.0, 0.05), m("Cuke", (0.26, 0.48, 0.24)), rot=(0, 0, 0.2 * (i * 2 - 1)), subdiv=2)
    leaves(2, (0.0, 0.16, 0.06), LEAF, 0.1)


def eggplant():
    for i, x in enumerate((-0.07, 0.07)):
        k.blob(f"Egg{i}", (0.13, 0.26, 0.13), (x, 0.0, 0.07), m("Nasu", (0.30, 0.16, 0.38)), rot=(0, 0, 0.3 * (i * 2 - 1)), subdiv=2)
        k.blob(f"Cap{i}", (0.08, 0.06, 0.06), (x + 0.03 * (i * 2 - 1), 0.12, 0.08), m("Calyx", (0.30, 0.42, 0.24)), subdiv=1)


def watermelon():
    ball("Melon", 0.17, (0.0, 0.03, 0.16), (0.22, 0.48, 0.24))
    k.box("Wedge", (0.16, 0.06, 0.1), (0.12, -0.13, 0.05), m("Flesh", (0.92, 0.30, 0.32)), bevel=0.02, rot=(0, 0, 0.4))


def chestnut():
    for i, (x, y) in enumerate(((-0.07, -0.02), (0.07, -0.02), (0.0, 0.08))):
        ball(f"Nut{i}", 0.07, (x, y, 0.06), (0.46, 0.26, 0.14), squash=0.8)
        k.blob(f"Base{i}", (0.08, 0.08, 0.03), (x, y, 0.025), m("NutBase", (0.82, 0.70, 0.52)), subdiv=1)


def matsutake():
    for i, (x, h) in enumerate(((-0.06, 0.26), (0.07, 0.2))):
        k.cyl(f"Stem{i}", 0.04, h, (x, 0, h / 2), m("MStem", (0.94, 0.90, 0.80)), verts=14)
        ball(f"Cap{i}", 0.07, (x, 0, h), (0.50, 0.34, 0.22), squash=0.55)
    leaves(3, (0.0, 0.0, 0.0), (0.42, 0.56, 0.30), 0.12)


def napa_cabbage():
    k.blob("Head", (0.2, 0.2, 0.36), (0, 0, 0.18), m("Napa", (0.86, 0.92, 0.66)), subdiv=2)
    for i in range(4):
        a = i * math.pi / 2
        k.blob(f"Outer{i}", (0.14, 0.05, 0.3), (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.17), m("NapaLeaf", (0.56, 0.74, 0.40)),
               rot=(0.15 * math.sin(a), -0.15 * math.cos(a), a + math.pi / 2), subdiv=2)


def yuzu():
    for i, (x, y) in enumerate(((-0.07, 0.0), (0.08, 0.02))):
        ball(f"Yuzu{i}", 0.09, (x, y, 0.09), (0.96, 0.80, 0.24), squash=0.9)
    leaves(2, (0.0, 0.0, 0.17), (0.30, 0.50, 0.28), 0.1)


def golden_rice():
    k.blob("Sack", (0.3, 0.26, 0.3), (0, 0, 0.15), m("Sack", STRAW))
    k.cyl("Tie", 0.07, 0.04, (0, 0, 0.31), m("Tie", RED), verts=16)
    k.blob("Top", (0.16, 0.14, 0.08), (0, 0, 0.36), m("Gold", GOLD))
    beans(9, GOLD, 0.022, 0.08, 0.38)


def black_soybean():
    bowl(CREAM, None, r=0.17)
    beans(16, (0.16, 0.14, 0.14), 0.03, 0.11, 0.11)


def white_strawberry():
    plate(0.18)
    for i, (x, y) in enumerate(((-0.06, -0.02), (0.06, -0.02), (0.0, 0.07))):
        strawberry_one(f"W{i}", (x, y, 0.05), 1.0)
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.startswith("W") and o.active_material and "Leaf" not in o.active_material.name:
            o.active_material = m("WhiteBerry", (0.98, 0.94, 0.90))


def purple_carrot():
    for i, x in enumerate((-0.05, 0.06)):
        k.cyl(f"Root{i}", 0.05, 0.3, (x, 0.0, 0.06), m("Purple", (0.46, 0.18, 0.44)), verts=14, r2=0.01, rot=(math.pi / 2 - 0.15, 0, 0.2 * (i * 2 - 1)))
    leaves(3, (0.0, 0.15, 0.05), LEAF, 0.1)


def ancient_tea():
    k.lathe("Jar", [(0.0, 0.0), (0.11, 0.0), (0.13, 0.08), (0.12, 0.22), (0.07, 0.26), (0.0, 0.26)], (0, 0, 0), m("Jar", (0.26, 0.20, 0.18)))
    k.cyl("Seal", 0.075, 0.03, (0, 0, 0.27), m("Seal", GOLD), verts=18)
    leaves(3, (0.0, -0.06, 0.2), (0.22, 0.38, 0.24), 0.1)


def lost_fan():
    """A lost folding fan, half open: cream paper ribs on a red lacquer frame, a tassel."""
    import math as _m
    for i in range(7):
        a = -0.7 + i * 0.233
        k.blob(f"Rib{i}", (0.06, 0.28, 0.012), (_m.sin(a) * 0.12, _m.cos(a) * 0.12 - 0.08, 0.05 + i * 0.002),
               m("FanPaper", (0.96, 0.90, 0.78) if i % 2 else (0.92, 0.48, 0.42)), rot=(0, 0, -a), subdiv=1)
    ball("Pivot", 0.03, (0, -0.08, 0.07), (0.62, 0.16, 0.14))
    k.blob("Tassel", (0.035, 0.1, 0.025), (0, -0.14, 0.06), m("Tassel", (0.88, 0.62, 0.20)), subdiv=1)


def lost_comb():
    """A lost hair comb: a rounded lacquered kushi, dark red with a gold flower."""
    k.blob("Back", (0.32, 0.1, 0.05), (0, 0.04, 0.06), m("Lacquer", (0.52, 0.14, 0.12)), subdiv=2)
    for i in range(9):
        k.box(f"Tooth{i}", (0.018, 0.1, 0.03), (-0.13 + i * 0.0325, -0.05, 0.05), m("Lacquer", (0.52, 0.14, 0.12)), bevel=0.006)
    ball("Flower", 0.03, (0.05, 0.05, 0.09), (0.95, 0.78, 0.30), squash=0.5)


def lost_pouch():
    """A lost coin pouch: a plump drawstring purse of indigo cloth with white dots, a coin peeking out."""
    ball("Bag", 0.13, (0, 0, 0.12), (0.22, 0.30, 0.55), squash=0.95)
    k.blob("Neck", (0.12, 0.12, 0.05), (0, 0, 0.23), m("Neck", (0.20, 0.27, 0.50)), subdiv=2)
    k.cyl("Cord", 0.075, 0.02, (0, 0, 0.215), m("Cord", (0.88, 0.62, 0.22)), verts=20)
    for i, (x, z) in enumerate(((-0.06, 0.1), (0.07, 0.14), (0.0, 0.06), (0.06, 0.07))):
        y = -math.sqrt(max(0.0, 0.13 ** 2 - x * x - (z - 0.12) ** 2)) + 0.004  # (on the bag's skin)
        ball(f"Dot{i}", 0.016, (x, y, z), (0.96, 0.94, 0.88), squash=0.6)
    k.cyl("Coin", 0.045, 0.012, (0.11, -0.06, 0.03), m("Coin", (0.92, 0.74, 0.30)), verts=24)


def lost_charm():
    """A lost shrine charm (omamori): a red brocade bag with a gold cord knot on top."""
    k.blob("Bag", (0.2, 0.07, 0.28), (0, 0, 0.15), m("Brocade", (0.82, 0.18, 0.18)), subdiv=2)
    k.blob("Panel", (0.12, 0.01, 0.15), (0, -0.036, 0.15), m("Gold", (0.94, 0.78, 0.36)), subdiv=1)
    ball("Knot", 0.035, (0, 0, 0.31), (0.96, 0.80, 0.32))
    k.blob("Loop", (0.06, 0.02, 0.07), (0, 0, 0.36), m("Gold", (0.94, 0.78, 0.36)), subdiv=1)


def lost_letter():
    """A lost letter: a folded cream envelope with a red seal and a pressed flower."""
    k.box("Envelope", (0.3, 0.2, 0.025), (0, 0, 0.02), m("Paper", (0.96, 0.92, 0.82)), bevel=0.008)
    k.blob("Flap", (0.3, 0.1, 0.01), (0, 0.05, 0.036), m("Flap", (0.92, 0.86, 0.74)), rot=(0, 0, 0), subdiv=1)
    k.cyl("Seal", 0.032, 0.012, (0, 0.0, 0.045), m("Seal", (0.78, 0.16, 0.14)), verts=20)
    ball("Petal", 0.022, (0.09, -0.05, 0.04), (0.96, 0.70, 0.78), squash=0.4)


def lost_pipe():
    """A lost pipe (kiseru): a long slim bamboo stem with brass ends."""
    k.cyl("Stem", 0.016, 0.34, (0, 0, 0.03), m("Bamboo", (0.62, 0.46, 0.28)), verts=16, rot=(0, 1.5708, 0))
    k.cyl("Mouth", 0.018, 0.06, (-0.19, 0, 0.03), m("Brass", (0.86, 0.68, 0.30)), verts=16, rot=(0, 1.5708, 0))
    k.cyl("Bowl", 0.03, 0.06, (0.2, 0, 0.055), m("Brass", (0.86, 0.68, 0.30)), verts=16)
    k.cyl("BowlNeck", 0.02, 0.05, (0.18, 0, 0.03), m("Brass", (0.86, 0.68, 0.30)), verts=16, rot=(0, 1.5708, 0))


def lost_bell():
    """A lost little bell (suzu): a round gold bell with a slit, on a red cord."""
    ball("Bell", 0.11, (0, 0, 0.13), (0.95, 0.78, 0.30))
    k.box("Slit", (0.12, 0.02, 0.012), (0, -0.105, 0.1), m("Slit", (0.32, 0.22, 0.10)), bevel=0.004)
    k.cyl("Top", 0.03, 0.04, (0, 0, 0.25), m("Gold", (0.90, 0.72, 0.28)), verts=16)
    k.blob("Cord", (0.05, 0.02, 0.1), (0, 0, 0.31), m("Cord", (0.82, 0.18, 0.18)), subdiv=1)


def lost_scarf():
    """A lost scarf (tenugui): a soft folded cloth in pale blue with a wave pattern stripe."""
    k.blob("Fold1", (0.34, 0.2, 0.04), (0, 0.02, 0.03), m("Cloth", (0.62, 0.78, 0.92)), subdiv=2)
    k.blob("Fold2", (0.3, 0.18, 0.04), (0.02, -0.01, 0.07), m("Cloth2", (0.70, 0.84, 0.95)), rot=(0, 0, 0.15), subdiv=2)
    k.blob("Stripe", (0.3, 0.04, 0.01), (0.02, -0.04, 0.095), m("Wave", (0.24, 0.40, 0.70)), rot=(0, 0, 0.15), subdiv=1)
    k.blob("Tail", (0.1, 0.18, 0.035), (0.13, -0.08, 0.035), m("Cloth", (0.62, 0.78, 0.92)), rot=(0, 0, 0.6), subdiv=2)


def kokorozuke():
    """Polish-01 item 40: 心付け, a tip as it is given: a small flat paper envelope (pochi-bukuro) standing up, cream,
    tied across with a red-and-white mizuhiki cord and its bow, a gold coin peeking out of its top."""
    k.cyl("Coin", 0.075, 0.02, (0.0, 0.012, 0.31), m("Coin", GOLD), verts=28, rot=(math.pi / 2, 0, 0), bevel=0.006)
    k.box("Envelope", (0.22, 0.03, 0.3), (0, 0, 0.16), m("Paper", (0.97, 0.93, 0.84)), bevel=0.012)
    k.box("Fold", (0.22, 0.034, 0.05), (0, -0.002, 0.285), m("PaperFold", (0.92, 0.85, 0.72)), bevel=0.008)
    k.box("CordRed", (0.226, 0.036, 0.018), (0, -0.001, 0.15), m("CordRed", (0.88, 0.18, 0.18)), bevel=0.004)
    k.box("CordWhite", (0.226, 0.036, 0.018), (0, -0.001, 0.128), m("CordWhite", (0.98, 0.97, 0.95)), bevel=0.004)
    for side in (-1, 1):  # (the bow's two loops)
        k.blob(f"Loop{side}", (0.06, 0.02, 0.04), (side * 0.038, -0.024, 0.14), m("CordRed", (0.88, 0.18, 0.18)),
               rot=(0, side * 0.6, 0), subdiv=1)
    ball("Knot", 0.016, (0, -0.03, 0.14), (0.95, 0.95, 0.93))


def yomogi():
    """Polish-01 item 26: yomogi (mugwort), the forest's herb: a small bunch of deep-lobed sage-green leaves with pale
    undersides, tied with a straw band."""
    for i in range(7):
        a = -0.9 + i * 0.3
        x, y = math.sin(a) * 0.05, math.cos(a) * 0.02
        k.blob(f"Leaf{i}", (0.06, 0.016, 0.2), (x * 2.2, y, 0.17 + 0.03 * math.cos(a * 2)), m("Yomogi", (0.42, 0.58, 0.40)),
               rot=(0, a * 0.7, 0), subdiv=2)
        k.blob(f"Under{i}", (0.05, 0.01, 0.16), (x * 2.2, y + 0.012, 0.16), m("YomogiPale", (0.72, 0.80, 0.68)),
               rot=(0, a * 0.7, 0), subdiv=1)
    k.cyl("Stems", 0.03, 0.12, (0, 0, 0.06), m("Stem", (0.48, 0.56, 0.34)), verts=12)
    k.cyl("Band", 0.034, 0.025, (0, 0, 0.07), m("Straw", STRAW), verts=14)


def _rod(name, a, b, r, material):
    """A rod from point a to point b (the parts meet: legs on the body, the pole on the rim)."""
    from mathutils import Vector
    va, vb = Vector(a), Vector(b)
    d = vb - va
    rot = d.to_track_quat("Z", "Y").to_euler()
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=r, depth=d.length, location=(va + vb) / 2, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def kabutomushi():
    """Polish-01 item 26: a rhinoceros beetle caught in the forest with the net: glossy dark-chestnut shell with its
    seam, the long forked horn, six legs."""
    k.blob("Shell", (0.3, 0.4, 0.17), (0, 0.06, 0.1), m("Shell", (0.36, 0.18, 0.08)), subdiv=2)
    k.box("Seam", (0.008, 0.26, 0.01), (0, 0.07, 0.165), m("Seam", (0.16, 0.08, 0.04)), bevel=0.002)
    k.blob("Thorax", (0.22, 0.17, 0.14), (0, -0.14, 0.1), m("Thorax", (0.24, 0.12, 0.06)), subdiv=2)
    k.blob("Head", (0.12, 0.1, 0.08), (0, -0.23, 0.08), m("Thorax", (0.24, 0.12, 0.06)), subdiv=2)
    horn = m("Horn", (0.30, 0.16, 0.08))
    _rod("Horn", (0, -0.24, 0.09), (0, -0.34, 0.24), 0.016, horn)
    for side in (-1, 1):
        _rod(f"Fork{side}", (0, -0.34, 0.24), (side * 0.03, -0.36, 0.29), 0.011, horn)
        for j, y in enumerate((-0.14, 0.0, 0.12)):
            _rod(f"Leg{side}{j}", (side * 0.07, y, 0.06), (side * 0.19, y + (j - 1) * 0.05, 0.0), 0.011, m("Leg", (0.14, 0.08, 0.04)))
    for side in (-1, 1):  # (the shine)
        k.blob(f"Shine{side}", (0.04, 0.14, 0.01), (side * 0.05, 0.04, 0.178), m("Shine", (0.70, 0.48, 0.32)), subdiv=1)


def _slab(name, a, b, width, thick, material):
    """A flat bar from point a to point b (a saw's blade, a mattock's head), its flat side to the front."""
    from mathutils import Vector
    va, vb = Vector(a), Vector(b)
    d = vb - va
    bpy.ops.mesh.primitive_cube_add(size=1, location=(va + vb) / 2, rotation=d.to_track_quat("Z", "Y").to_euler())
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (thick, width, d.length)  # (local Y lies in the picture: the width shows)
    bpy.ops.object.transform_apply(scale=True)
    bv = obj.modifiers.new("Soft", "BEVEL")
    bv.width = min(width, thick) * 0.3
    bv.segments = 2
    obj.data.materials.append(material)
    return obj


def cleaning_tool():
    """Polish-01 item 28: the cleaning tool that clears trees and rocks: a pruning saw and a mattock crossed, wooden
    handles, the saw's toothed steel blade, the mattock's iron head, a red cord binding them."""
    steel = m("Steel", (0.76, 0.78, 0.80))
    _rod("SawHandle", (-0.2, 0.02, 0.02), (-0.1, 0.02, 0.12), 0.024, m("Handle", WOOD))
    _slab("SawBlade", (-0.1, 0.02, 0.12), (0.12, 0.02, 0.34), 0.07, 0.012, steel)
    for i in range(7):  # (its teeth, along the lower edge)
        t = 0.1 + i * 0.12
        x, z = -0.1 + 0.22 * t, 0.12 + 0.22 * t
        _rod(f"Tooth{i}", (x + 0.022, 0.02, z - 0.022), (x + 0.04, 0.02, z - 0.04), 0.008, steel)
    _rod("PickHandle", (0.2, -0.02, 0.02), (-0.04, -0.02, 0.34), 0.022, m("HandleDark", WOOD_DARK))
    _slab("PickHead", (-0.13, -0.02, 0.27), (0.05, -0.02, 0.41), 0.05, 0.04, m("Iron", (0.40, 0.42, 0.46)))
    k.blob("Cord", (0.07, 0.07, 0.05), (0.06, -0.0, 0.18), m("Cord", (0.82, 0.18, 0.18)), subdiv=1)


def net():
    """Polish-01 item 28: an insect net (mushi-ami): a bamboo pole, a round rim and a soft white mesh bag behind it."""
    c, r = (0.08, 0.0, 0.27), 0.11
    rim = m("Rim", (0.58, 0.46, 0.28))
    pts = [(c[0] + r * math.cos(t * math.tau / 16), c[1], c[2] + r * math.sin(t * math.tau / 16)) for t in range(17)]
    for i in range(16):
        _rod(f"Rim{i}", pts[i], pts[i + 1], 0.009, rim)
    bottom = (c[0] - r * 0.7, 0.0, c[2] - r * 0.7)
    _rod("Pole", (-0.2, 0.0, 0.0), bottom, 0.016, m("Bamboo", (0.78, 0.66, 0.40)))
    for t in (0.3, 0.6):
        at = tuple(-0.2 + (bottom[0] + 0.2) * t if i == 0 else bottom[i] * t for i in range(3))
        k.blob(f"Node{t}", (0.04, 0.04, 0.04), at, m("Node", (0.62, 0.50, 0.30)), subdiv=1)
    k.blob("Mesh", (0.24, 0.22, 0.26), (c[0] + 0.01, 0.1, c[2] - 0.04), m("Mesh", (0.95, 0.95, 0.92)), subdiv=2)


ITEMS = {f.__name__: f for f in (yomogi, kabutomushi, cleaning_tool, net, kokorozuke, lost_fan, lost_comb, lost_pouch, lost_charm, lost_letter, lost_pipe, lost_bell, lost_scarf, bamboo_shoot, sakura_leaf, edamame, cucumber, eggplant, watermelon, chestnut, matsutake, napa_cabbage, yuzu,
                                 golden_rice, black_soybean, white_strawberry, purple_carrot, ancient_tea, miso, soy_sauce, anko, noodle_dough, umeboshi, dashi, tako, takoyaki, oden, gyoza, okonomiyaki, tempura, kakigori, plank, nail, rope, land_deed, axe, saw, pickaxe, udon, tsukimi_udon, kitsune_udon, houtou, iburigakko, kunsei_tamago, smoked_ayu, smoked_carp, inari, ayu_zushi, tai_nigiri, norimaki, fish_trap, tamagoyaki, yaki_onigiri, grilled_ayu, carp_kabayaki, tai_shioyaki, cow_feed, onigiri, clam_soup, ayu, carp, tai, shijimi, nori, persimmon, mikan, ume, yusura, kuwa, wood, bamboo, stone, sapling, fertilizer, rice, daikon, cabbage, soybeans, tea_leaves, azuki, wheat, sweet_potato, sesame, kabocha,
                                 strawberry, mochi, dango, green_tea, matcha, tofu, senbei, hojicha, imo_yokan,
                                 aburaage, taiyaki, sesame_tea, ichigo_daifuku, egg, milk, purin, matcha_latte,
                                 castella, coin, kitsunebi, storehouse, shop, build,
                                 book, goals, orders, settings, lantern, home, person, heart, star, clock, sickle,
                                 seed_bag)}


def toy_smooth():
    """D145, the owner's goods reference: every part rounded into a plump, smooth toy (one more level of
    subdivision, smooth shading). The goods' models only make their pictures, so they may be fine."""
    import bpy
    for o in bpy.data.objects:
        if o.type != "MESH" or len(o.data.polygons) < 2:
            continue
        # (D153: no sharp edges left from the kit's 40-degree rule: on a subdivided ball they showed as creases)
        if "sharp_edge" in o.data.attributes:
            o.data.attributes.remove(o.data.attributes["sharp_edge"])
        if "sharp_face" in o.data.attributes:
            o.data.attributes.remove(o.data.attributes["sharp_face"])
        for poly in o.data.polygons:
            poly.use_smooth = True
        if any(md.type == "SUBSURF" for md in o.modifiers):
            continue
        if not any(md.type == "BEVEL" for md in o.modifiers):  # (hold the outline: a soft bevel on every hard edge first)
            bv = o.modifiers.new("ToyEdge", "BEVEL")
            bv.width = max(0.002, min(d for d in o.dimensions if d > 0.0005) * 0.14) if any(d > 0.0005 for d in o.dimensions) else 0.002
            bv.segments = 2
            bv.limit_method = "ANGLE"
            bv.use_clamp_overlap = True
        md = o.modifiers.new("Toy", "SUBSURF")
        md.levels = md.render_levels = 1
        for poly in o.data.polygons:
            poly.use_smooth = True


def main(ids):
    for name, make in ITEMS.items():
        if ids and name not in ids:
            continue
        k.reset()
        with k.unchunked():
            make()
        toy_smooth()
        k.export(os.path.join(OUT, name + ".glb"))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
