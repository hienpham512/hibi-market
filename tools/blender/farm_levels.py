"""D568 (the owner: "a lot of the farm's buildings have no new look when upgraded"): a level 2 and a level 3 made from
each farm building that has one model, so every upgrade shows. The building itself is kept; round it, each level adds
more, in the farm's warm style:
  lv2  paper lanterns on posts either side of the front, flower planters, a stack of crates and sacks, a cloth banner
  lv3  lv2's, and a lantern string across the front, a signboard on the roof, barrels, stepping stones to the door
Fronts face -Y (as imported), ground at z=0. Writes assets/models/world/<model>_lv2.glb and _lv3.glb.

  blender -b --factory-startup --python tools/blender/farm_levels.py -- [model names]   # nothing: all single ones
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models/world")
SINGLE = ["ws_candle_workshop", "pen_bee_hives", "farm_chicken_coop", "ws_charcoal_kiln", "ws_craft_table", "ws_dye_house",
          "pen_duck_house", "farm_cow_barn", "farm_fish_pond", "pen_goat_shed", "ws_loom", "ws_honey_press",
          "ws_pickle_house", "pen_rabbit_hutch", "ws_soap_workshop", "ws_jam_kitchen", "pen_sheep_fold"]
PI = math.pi


def bounds():
    """The building's own body: flat picture cards (its bushes and grass) left out, or the pieces stand far off."""
    pts = []
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
        dims = [max(p[i] for p in cs) - min(p[i] for p in cs) for i in range(3)]
        if min(dims) < 0.03 or o.name.startswith(("Bush", "Grass", "Flower", "Tree", "Leaf", "Real", "Moss", "Weed")):
            continue  # (greenery round it: not the building)
        pts += cs
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), 0.0))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def mats():
    return {
        "post": k.mat("LvPost", (0.36, 0.24, 0.18)),
        "wood": k.mat("LvWood", (0.68, 0.5, 0.32), grain=True),
        "paper": k.mat("LvPaper", (0.98, 0.93, 0.8), glow=True),
        "red": k.mat("LvRed", (0.84, 0.26, 0.22), glow=True),
        "cap": k.mat("LvCap", (0.16, 0.12, 0.1)),
        "cloth": k.mat("LvCloth", (0.24, 0.32, 0.56)),
        "cloth2": k.mat("LvCloth2", (0.86, 0.36, 0.28)),
        "soil": k.mat("LvSoil", (0.36, 0.26, 0.18)),
        "leaf": k.mat("LvLeaf", (0.36, 0.58, 0.3)),
        "flower": k.mat("LvFlower", (0.96, 0.62, 0.7)),
        "flower2": k.mat("LvFlower2", (0.98, 0.84, 0.36)),
        "sack": k.mat("LvSack", (0.86, 0.76, 0.56)),
        "stone": k.mat("LvStone", (0.62, 0.6, 0.56)),
        "rope": k.mat("LvRope", (0.6, 0.46, 0.3)),
    }


def lantern(m, at, red=False, s=1.0):
    x, y, z = at
    k.cyl("LvLantern", 0.13 * s, 0.3 * s, (x, y, z), m["red"] if red else m["paper"], verts=12)
    for dz in (-0.16, 0.16):
        k.cyl("LvLanternCap", 0.1 * s, 0.04 * s, (x, y, z + dz * s), m["cap"], verts=10)


def post_lantern(m, x, y, h=1.7, red=False):
    k.box("LvPost", (0.1, 0.1, h), (x, y, h / 2), m["post"], bevel=0.02, segments=1)
    k.box("LvArm", (0.36, 0.06, 0.06), (x, y - 0.14, h - 0.06), m["post"], bevel=0.01, segments=1, rot=(0, 0, PI / 2))
    lantern(m, (x, y - 0.3, h - 0.32), red)


def planter(m, x, y):
    k.box("LvPlanter", (0.7, 0.3, 0.3), (x, y, 0.15), m["wood"], bevel=0.03, segments=1)
    k.box("LvSoil", (0.62, 0.24, 0.04), (x, y, 0.29), m["soil"], bevel=0)
    for i in range(4):
        k.blob("LvBush", (0.2, 0.18, 0.18), (x - 0.24 + i * 0.16, y, 0.38), m["leaf"], subdiv=1)
        k.blob("LvBloom", (0.08, 0.08, 0.07), (x - 0.24 + i * 0.16, y - 0.06, 0.47), m["flower" if i % 2 else "flower2"], subdiv=1)


def goods(m, x, y):
    for i, (dx, dz) in enumerate(((0, 0), (0.42, 0), (0.21, 0.36))):
        k.box("LvCrate", (0.4, 0.4, 0.34), (x + dx, y, 0.17 + dz), m["wood"], bevel=0.03, segments=1)
    for i in range(2):
        k.blob("LvSack", (0.34, 0.3, 0.42), (x - 0.4, y + 0.1 - i * 0.32, 0.21), m["sack"], subdiv=1)


def banner(m, x, y, h=2.2, cloth="cloth"):
    k.cyl("LvBannerPole", 0.03, h, (x, y, h / 2), m["post"], verts=8)
    k.box("LvBanner", (0.04, 0.38, 1.1), (x + 0.04, y, h - 0.75), m[cloth], bevel=0.005, segments=1)
    k.cyl("LvBannerTop", 0.05, 0.08, (x, y, h + 0.03), m["cap"], verts=8)


def lantern_string(m, x0, x1, y, z, n):
    k.cyl("LvString", 0.008, x1 - x0, ((x0 + x1) / 2, y, z), m["rope"], verts=4, rot=(0, PI / 2, 0))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        lantern(m, (x, y, z - 0.2), red=i % 2 == 0, s=0.7)


def roof_sign(m, top, y):
    k.box("LvSignBoard", (1.1, 0.08, 0.5), (0, y, top + 0.38), m["wood"], bevel=0.02, segments=1)
    k.box("LvSignFrame", (1.2, 0.06, 0.06), (0, y - 0.02, top + 0.65), m["red"], bevel=0.01, segments=1)
    k.box("LvSignFrame", (1.2, 0.06, 0.06), (0, y - 0.02, top + 0.11), m["red"], bevel=0.01, segments=1)
    for sx in (-1, 1):
        k.box("LvSignLeg", (0.06, 0.06, 0.5), (sx * 0.45, y + 0.04, top + 0.12), m["post"], bevel=0.01, segments=1)


def barrels(m, x, y):
    for i in range(2):
        k.cyl("LvBarrel", 0.24, 0.5, (x + i * 0.5, y, 0.25), m["wood"], verts=14)
        k.cyl("LvHoop", 0.25, 0.04, (x + i * 0.5, y, 0.4), m["cap"], verts=14)


def steps(m, y0):
    for i in range(3):
        k.cyl("LvStep", 0.22, 0.06, (0.1 * (i % 2), y0 - 0.45 - i * 0.5, 0.03), m["stone"], verts=10)


def build(name):
    k.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, name + ".glb"))
    lo, hi = bounds()
    m = mats()
    fy = lo.y - 0.25  # (just in front)
    half = (hi.x - lo.x) / 2
    cx = (lo.x + hi.x) / 2
    for lvl in (2, 3):
        if lvl == 3:  # (lv3 = lv2 and more: built over lv2's pieces)
            lantern_string(m, cx - half * 0.8, cx + half * 0.8, fy + 0.05, min(hi.z * 0.62, 2.4), 5)
            roof_sign(m, hi.z - 0.35, (lo.y + hi.y) / 2)  # (its legs on the ridge)
            barrels(m, hi.x + 0.35, (lo.y + hi.y) / 2 + 0.6)
            steps(m, lo.y)
        else:
            post_lantern(m, cx - half - 0.3, fy)
            post_lantern(m, cx + half + 0.3, fy, red=True)
            planter(m, cx - half * 0.5, fy - 0.15)
            goods(m, hi.x + 0.5, (lo.y + hi.y) / 2 - 0.4)
            banner(m, lo.x - 0.4, (lo.y + hi.y) / 2, cloth="cloth2" if "pen" in name else "cloth")
        k.export(os.path.join(OUT, "%s_lv%d.glb" % (name, lvl)))
        print("FARMLV", name, lvl)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or SINGLE:
        build(n)
