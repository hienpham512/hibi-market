"""Every crop's three stages of growing (D106, the owner 8 Dec: "the crops need to have a state of growing, each its
own art, cozy like Hibi Town"): 1 sprouts, 2 the young plant (its own leaves), 3 ripe (what it gives shows: white
daikon shoulders, round cabbages, golden rice and wheat, red strawberries, kabocha on their vines...). Each model is a
whole field's planting laid on field_plot_a's ridges (4 ridges of 6, or fewer bigger plants), or a paddy's 5 x 8 rice
clumps; the parts are joined by material so a field is a handful of meshes. Chunky, soft, the market kit's look.

  blender -b --factory-startup --python tools/blender/crop_stages.py -- [crop ids]     # nothing: all

Writes assets/models/crops/<crop>_s<1..3>.glb (and rice_paddy_s<1..3>.glb). Base at the bed's top (z 0.2).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402

OUT = os.path.abspath("assets/models/crops")
TOP = 0.2  # the field bed's ridges (field_plot_a)
RIDGES = [-0.66 + r * 0.44 for r in range(4)]
COLS = [-1.1 + c * 0.44 for c in range(6)]

SPROUT = (0.58, 0.82, 0.38)
LEAF = (0.36, 0.64, 0.28)
LEAF_DARK = (0.24, 0.48, 0.22)
LEAF_LIGHT = (0.60, 0.80, 0.40)
STEM = (0.46, 0.62, 0.30)
WHITE = (0.97, 0.96, 0.90)
GOLD = (0.93, 0.78, 0.38)
GOLD_DARK = (0.80, 0.62, 0.26)


def m(name, c):
    return k.mat(name, c)


def leaf(name, at, length, width, yaw, tilt, colour, thick=0.03):
    """A soft leaf: a flattened blob leaning out from `at` (z up) by `tilt` radians toward `yaw`."""
    cx = at[0] + math.cos(yaw) * math.sin(tilt) * length * 0.5
    cy = at[1] + math.sin(yaw) * math.sin(tilt) * length * 0.5
    cz = at[2] + math.cos(tilt) * length * 0.5
    if thick <= 0.015:  # (a grass blade: a thin plain box, few triangles)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(cx, cy, cz), rotation=(0, tilt, yaw))
        o = bpy.context.active_object
        o.name = name
        o.scale = (width, thick, length)
        bpy.ops.object.transform_apply(scale=True)
        o.data.materials.append(m("Leaf_" + name.split("_")[0], colour))
        return
    k.blob(name, (width, thick, length), (cx, cy, cz), m("Leaf_" + name.split("_")[0], colour),
           rot=(0, tilt, yaw), subdiv=1)


def sprout(name, x, y, rnd, scale=1.0, grassy=False):
    """Stage 1: two round seed leaves on a short stem (or a few grass shoots for rice and wheat)."""
    if grassy:
        for i in range(3):
            a = rnd.uniform(0, math.tau)
            leaf(f"Sprout_{name}{i}", (x, y, TOP), 0.16 * scale, 0.025, a, 0.25, SPROUT, 0.015)
        return
    k.cyl(f"SproutStem_{name}", 0.012, 0.07 * scale, (x, y, TOP + 0.035 * scale), m("Stem", STEM), verts=5)
    yaw = rnd.uniform(0, math.pi)
    for side in (-1, 1):
        a = yaw + (0 if side > 0 else math.pi)
        k.blob(f"Sprout_{name}{side}", (0.07 * scale, 0.045 * scale, 0.015), (x + math.cos(a) * 0.04 * scale,
               y + math.sin(a) * 0.04 * scale, TOP + 0.075 * scale), m("Sprout", SPROUT), rot=(0, 0.35 * side, a), subdiv=1)


def rosette(name, x, y, rnd, n, length, width, colour, tilt=0.9):
    for i in range(n):
        a = i * math.tau / n + rnd.uniform(-0.3, 0.3)
        leaf(f"{name}_{i}", (x, y, TOP), length * rnd.uniform(0.85, 1.1), width, a, tilt + rnd.uniform(-0.15, 0.15), colour)


def grid(step=1):
    for r in RIDGES:
        for c in COLS[::step]:
            yield c, r


# --- the crops ----------------------------------------------------------------------------------------------------

def daikon(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        x += rnd.uniform(-0.03, 0.03)
        if stage == 1:
            sprout(f"d{i}", x, y, rnd)
        elif stage == 2:
            rosette(f"DaikonLeaf{i}", x, y, rnd, 4, 0.2, 0.07, LEAF)
        else:
            k.cyl(f"DaikonRoot{i}", 0.06, 0.12, (x, y, TOP + 0.04), m("Daikon", WHITE), verts=10, r2=0.05)
            k.cyl(f"DaikonShoulder{i}", 0.052, 0.03, (x, y, TOP + 0.11), m("DaikonShoulder", (0.78, 0.88, 0.62)), verts=10)
            rosette(f"DaikonLeaf{i}", x, y + 0.0, rnd, 6, 0.34, 0.09, LEAF, tilt=0.6)


def cabbage(stage, rnd):
    for i, (x, y) in enumerate(grid(2)):
        x += 0.22 + rnd.uniform(-0.03, 0.03)
        if stage == 1:
            sprout(f"c{i}", x, y, rnd, 1.2)
        elif stage == 2:
            rosette(f"CabbageLeaf{i}", x, y, rnd, 5, 0.2, 0.14, LEAF_LIGHT, tilt=1.1)
        else:
            rosette(f"CabbageOuter{i}", x, y, rnd, 6, 0.24, 0.2, (0.46, 0.68, 0.34), tilt=1.25)
            k.blob(f"CabbageHead{i}", (0.26, 0.26, 0.22), (x, y, TOP + 0.12), m("CabbageHead", (0.72, 0.88, 0.52)), subdiv=2)


def soybeans(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        if stage == 1:
            sprout(f"s{i}", x, y, rnd)
            continue
        h = 0.18 if stage == 2 else 0.3
        k.cyl(f"SoyStem{i}", 0.014, h, (x, y, TOP + h / 2), m("Stem", STEM), verts=5)
        k.blob(f"SoyBush{i}", (0.24, 0.24, h * 0.7), (x, y, TOP + h * 0.8), m("SoyLeaf", LEAF if stage == 2 else (0.52, 0.66, 0.32)), subdiv=2)
        if stage == 3:
            for p in range(4):
                a = p * 1.7 + rnd.uniform(0, 0.5)
                k.blob(f"SoyPod{i}_{p}", (0.035, 0.035, 0.1), (x + math.cos(a) * 0.11, y + math.sin(a) * 0.11, TOP + h * 0.55),
                       m("SoyPod", (0.78, 0.82, 0.48)), rot=(0.3, 0, a), subdiv=1)


def tea_leaves(stage, rnd):
    for i, r in enumerate(RIDGES):
        if stage == 1:
            for c in COLS:
                sprout(f"t{i}{c}", c, r, rnd)
            continue
        h = 0.2 if stage == 2 else 0.34
        k.blob(f"TeaRow{i}", (2.5, 0.34, h), (0, r, TOP + h / 2), m("TeaBush", LEAF_DARK), subdiv=2)
        if stage == 3:  # (a flush of bright new leaves on the clipped top)
            k.blob(f"TeaFlush{i}", (2.4, 0.3, 0.05), (0, r, TOP + h - 0.01), m("TeaFlush", (0.62, 0.84, 0.36)), subdiv=2)


def azuki(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        if stage == 1:
            sprout(f"a{i}", x, y, rnd)
            continue
        h = 0.16 if stage == 2 else 0.26
        k.blob(f"AzukiBush{i}", (0.22, 0.22, h * 0.8), (x, y, TOP + h * 0.6), m("AzukiLeaf", LEAF), subdiv=2)
        if stage == 3:
            for p in range(3):
                a = p * 2.1 + rnd.uniform(0, 0.4)
                k.blob(f"AzukiPod{i}_{p}", (0.025, 0.025, 0.11), (x + math.cos(a) * 0.1, y + math.sin(a) * 0.1, TOP + h * 0.75),
                       m("AzukiPod", (0.62, 0.26, 0.24)), rot=(0.5, 0, a), subdiv=1)


def grain(stage, rnd, name, ripe, ear, rows=5):
    """Rice (in a field) and wheat: tufts of stalks, green, then golden with nodding ears."""
    for ri, r in enumerate(RIDGES):
        for c in range(rows + 3):
            x = -1.15 + c * (2.3 / (rows + 2)) + rnd.uniform(-0.04, 0.04)
            y = r + rnd.uniform(-0.04, 0.04)
            if stage == 1:
                sprout(f"{name}{ri}_{c}", x, y, rnd, grassy=True)
                continue
            h = 0.3 if stage == 2 else 0.5
            colour = LEAF_LIGHT if stage == 2 else ripe
            for b in range(5):
                a = b * math.tau / 5 + rnd.uniform(-0.3, 0.3)
                leaf(f"{name}Blade{ri}_{c}_{b}", (x, y, TOP), h * rnd.uniform(0.8, 1.05), 0.022, a, 0.22, colour, 0.012)
            if stage == 3:
                for b in range(3):
                    a = b * 2.0 + rnd.uniform(0, 0.6)
                    k.blob(f"{name}Ear{ri}_{c}_{b}", (0.035, 0.035, 0.13), (x + math.cos(a) * 0.06, y + math.sin(a) * 0.06, TOP + h * 0.9),
                           m(name + "Ear", ear), rot=(0.7, 0, a), subdiv=1)


def rice(stage, rnd):
    grain(stage, rnd, "Rice", (0.86, 0.80, 0.42), GOLD_DARK)


def wheat(stage, rnd):
    grain(stage, rnd, "Wheat", (0.90, 0.76, 0.40), (0.86, 0.62, 0.26))


def sweet_potato(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        if stage == 1:
            sprout(f"p{i}", x, y, rnd)
            continue
        n = 4 if stage == 2 else 6
        for j in range(n):  # (heart-shaped leaves sprawling low)
            a = j * math.tau / n + rnd.uniform(-0.3, 0.3)
            d = 0.08 if stage == 2 else 0.13
            k.blob(f"PotatoLeaf{i}_{j}", (0.11, 0.1, 0.02), (x + math.cos(a) * d, y + math.sin(a) * d, TOP + 0.05),
                   m("PotatoLeaf", (0.44, 0.56, 0.30) if j % 2 else (0.52, 0.42, 0.40)), rot=(0.25, 0, a), subdiv=1)
        if stage == 3:
            k.blob(f"Potato{i}", (0.14, 0.08, 0.06), (x + 0.04, y - 0.02, TOP + 0.02), m("Potato", (0.72, 0.34, 0.48)), subdiv=2)


def sesame(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        if stage == 1:
            sprout(f"e{i}", x, y, rnd)
            continue
        h = 0.26 if stage == 2 else 0.46
        k.cyl(f"SesameStem{i}", 0.014, h, (x, y, TOP + h / 2), m("Stem", STEM), verts=5)
        for j in range(3):
            leaf(f"SesameLeaf{i}_{j}", (x, y, TOP + h * (0.3 + j * 0.2)), 0.12, 0.05, j * 2.1, 1.0, LEAF)
        if stage == 3:
            for j in range(3):
                k.blob(f"SesameFlower{i}_{j}", (0.045, 0.045, 0.06), (x + 0.03 * math.cos(j * 2.1), y + 0.03 * math.sin(j * 2.1), TOP + h - 0.05 * j),
                       m("SesameFlower", (0.98, 0.92, 0.94)), subdiv=1)


def kabocha(stage, rnd):
    spots = [(-0.8, -0.44), (0.0, -0.44), (0.8, -0.44), (-0.4, 0.44), (0.4, 0.44)]
    for i, (x, y) in enumerate(spots):
        if stage == 1:
            sprout(f"k{i}", x, y, rnd, 1.3)
            continue
        n = 4 if stage == 2 else 7
        for j in range(n):  # (big round leaves over the vines)
            a = j * math.tau / n + rnd.uniform(-0.2, 0.2)
            d = 0.12 if stage == 2 else 0.26
            k.blob(f"KabochaLeaf{i}_{j}", (0.22, 0.2, 0.03), (x + math.cos(a) * d, y + math.sin(a) * d, TOP + 0.1 + 0.03 * (j % 2)),
                   m("KabochaLeaf", LEAF if j % 2 else LEAF_DARK), rot=(0.3, 0, a), subdiv=1)
        if stage == 3:
            k.blob(f"Kabocha{i}", (0.24, 0.24, 0.17), (x + 0.12, y - 0.1, TOP + 0.08), m("Kabocha", (0.30, 0.44, 0.28)), subdiv=2)
            k.cyl(f"KabochaStem{i}", 0.018, 0.05, (x + 0.12, y - 0.1, TOP + 0.18), m("KabochaStem", (0.62, 0.52, 0.32)), verts=6)


def strawberry(stage, rnd):
    for i, (x, y) in enumerate(grid()):
        if stage == 1:
            sprout(f"b{i}", x, y, rnd)
            continue
        rosette(f"BerryLeaf{i}", x, y, rnd, 4 if stage == 2 else 6, 0.12 if stage == 2 else 0.16, 0.08, LEAF_DARK, tilt=1.15)
        if stage == 3:
            for j in range(3):
                a = j * 2.1 + rnd.uniform(0, 0.5)
                k.blob(f"Berry{i}_{j}", (0.05, 0.05, 0.06), (x + math.cos(a) * 0.1, y + math.sin(a) * 0.1, TOP + 0.03),
                       m("Berry", (0.90, 0.22, 0.24)), subdiv=1)
            k.blob(f"BerryFlower{i}", (0.035, 0.035, 0.015), (x - 0.03, y + 0.05, TOP + 0.12), m("BerryFlower", WHITE), subdiv=1)


def rice_paddy(stage, rnd):
    """Rice in a paddy (farm_paddy_a: 3 x 2 m, water at z 0.07): 5 rows of 8 clumps."""
    for r in range(5):
        for c in range(8):
            x = -1.15 + c * 0.33 + rnd.uniform(-0.03, 0.03)
            y = -0.62 + r * 0.31 + rnd.uniform(-0.03, 0.03)
            base = 0.07
            h = (0.14, 0.36, 0.5)[stage - 1]
            colour = (LEAF_LIGHT, LEAF, (0.86, 0.80, 0.42))[stage - 1]
            for b in range(4 if stage == 1 else 6):
                a = b * math.tau / 6 + rnd.uniform(-0.3, 0.3)
                leaf(f"PaddyBlade{r}_{c}_{b}", (x, y, base), h * rnd.uniform(0.8, 1.05), 0.02, a, 0.2, colour, 0.012)
            if stage == 3:
                for b in range(3):
                    a = b * 2.1 + rnd.uniform(0, 0.6)
                    k.blob(f"PaddyEar{r}_{c}_{b}", (0.03, 0.03, 0.12), (x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, base + h * 0.9),
                           m("RiceEar", GOLD_DARK), rot=(0.75, 0, a), subdiv=1)


CROPS = {"daikon": daikon, "cabbage": cabbage, "soybeans": soybeans, "tea_leaves": tea_leaves, "azuki": azuki,
         "rice": rice, "wheat": wheat, "sweet_potato": sweet_potato, "sesame": sesame, "kabocha": kabocha,
         "strawberry": strawberry, "rice_paddy": rice_paddy}


def join_by_material():
    """Modifiers applied, then every part with the same material joined: a field is a few meshes, not hundreds."""
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.convert(target="MESH")
    groups = {}
    for o in bpy.data.objects:
        if o.type == "MESH" and o.data.materials:
            groups.setdefault(o.data.materials[0].name, []).append(o)
    for name, objs in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        bpy.context.view_layer.objects.active.name = "Crop_" + name.split("__")[0]


def build(crop, stage):
    k.reset()
    rnd = random.Random(hash((crop, stage)) & 0xFFFF)
    CROPS[crop](stage, rnd)
    join_by_material()
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    k.export(os.path.join(OUT, f"{crop}_s{stage}.glb"))
    print("CROP", crop, stage, "triangles", tris)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for crop in args or list(CROPS):
        for stage in (1, 2, 3):
            build(crop, stage)
