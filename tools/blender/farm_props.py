"""Japanese countryside props for the farm (D106, the owner 8 Dec: "make it look really like a Japanese countryside
farm, every detail, cozy like Hibi Town"): a scarecrow (kakashi), a rice-drying rack (hazakake) hung with golden
sheaves, a little roadside shrine (hokora) with a red torii and two foxes, firewood stacked under a small roof, and a
patch of cosmos. Chunky and soft, the market kit's look; each joined by material.

  blender -b --factory-startup --python tools/blender/farm_props.py -- [names]     # nothing: all

Writes assets/models/world/farm_<name>.glb (front -Y, base at z 0).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402

OUT = os.path.abspath("assets/models/world")
WOOD = (0.62, 0.44, 0.28)
WOOD_DARK = (0.44, 0.30, 0.20)
STRAW = (0.90, 0.78, 0.46)
STRAW_DARK = (0.78, 0.64, 0.34)
VERMILION = (0.86, 0.30, 0.22)
STONE = (0.76, 0.74, 0.68)
WHITE = (0.97, 0.95, 0.90)
INDIGO = (0.26, 0.34, 0.56)


def m(name, c):
    return k.mat(name, c)


def join_by_material():
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        return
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
        bpy.context.view_layer.objects.active.name = name.split("__")[0]


def scarecrow():
    """A kakashi: a pole, a cross bar for arms in an indigo jacket, a round straw head, a wide straw hat."""
    k.cyl("Pole", 0.04, 1.6, (0, 0, 0.8), m("Wood", WOOD), verts=8)
    k.box("Arms", (1.1, 0.06, 0.06), (0, 0, 1.15), m("Wood", WOOD), bevel=0.01, segments=1)
    k.blob("Jacket", (0.5, 0.26, 0.55), (0, 0, 1.0), m("Jacket", INDIGO), subdiv=2)
    for s in (-1, 1):
        k.blob("Sleeve", (0.34, 0.2, 0.2), (s * 0.36, 0, 1.13), m("Jacket", INDIGO), subdiv=2)
        k.blob("StrawHand", (0.1, 0.1, 0.12), (s * 0.56, 0, 1.12), m("Straw", STRAW), subdiv=1)
    k.box("Obi", (0.52, 0.28, 0.07), (0, 0, 0.86), m("Obi", (0.86, 0.66, 0.30)), bevel=0.02, segments=1)
    k.blob("Head", (0.3, 0.28, 0.3), (0, 0, 1.45), m("Cloth", WHITE), subdiv=2)
    k.blob("Eye", (0.04, 0.02, 0.05), (-0.06, -0.14, 1.48), m("Ink", (0.12, 0.10, 0.10)), subdiv=1)
    k.blob("Eye2", (0.04, 0.02, 0.05), (0.06, -0.14, 1.48), m("Ink", (0.12, 0.10, 0.10)), subdiv=1)
    k.blob("Smile", (0.1, 0.02, 0.02), (0, -0.14, 1.4), m("Ink", (0.12, 0.10, 0.10)), subdiv=1)
    k.lathe("Hat", [(0.0, 0.0), (0.42, 0.0), (0.4, 0.03), (0.14, 0.16), (0.0, 0.2)], (0, 0, 1.56), m("Straw", STRAW), verts=20)
    k.cyl("HatBand", 0.15, 0.04, (0, 0, 1.63), m("Obi", VERMILION), verts=16)


def hazakake():
    """A rice-drying rack: poles and two rails hung with golden sheaves, a few on the ground."""
    for x in (-1.2, 0.0, 1.2):
        for y in (-0.12, 0.12):
            k.cyl("RackPole", 0.035, 1.3, (x, y, 0.65), m("Wood", WOOD_DARK), verts=6, rot=(0.12 * (1 if y > 0 else -1), 0, 0))
    for z in (0.75, 1.15):
        k.cyl("Rail", 0.03, 2.6, (0, 0, z), m("Bamboo", (0.70, 0.66, 0.40)), verts=8, rot=(0, math.pi / 2, 0))
        for i in range(11):
            x = -1.15 + i * 0.23
            for side in (-1, 1):  # (a sheaf folded over the rail: grain hanging down each side)
                k.blob("Sheaf", (0.16, 0.08, 0.34), (x, side * 0.07, z - 0.16), m("Sheaf", STRAW if i % 3 else STRAW_DARK),
                       rot=(side * 0.15, 0, 0), subdiv=1)
            k.cyl("Tie", 0.05, 0.03, (x, 0, z + 0.02), m("Tie", (0.62, 0.50, 0.30)), verts=6, rot=(math.pi / 2, 0, 0))
    for i in range(3):
        k.blob("GroundSheaf", (0.16, 0.16, 0.42), (-0.6 + i * 0.5, -0.55, 0.2), m("Sheaf", STRAW), rot=(0.2, 0.1 * i, 0), subdiv=1)


def hokora():
    """A tiny roadside shrine: a stone base, a little wooden house with a gable roof, a red torii, two foxes."""
    k.box("Base", (0.9, 0.7, 0.3), (0, 0.15, 0.15), m("Stone", STONE), bevel=0.04)
    k.box("House", (0.5, 0.42, 0.42), (0, 0.18, 0.51), m("Wood", WOOD), bevel=0.02)
    k.box("Door", (0.26, 0.02, 0.28), (0, -0.04, 0.5), m("WoodDark", WOOD_DARK), bevel=0.01, segments=1)
    k.prism("ShrineRoof", [(-0.36, 0.0), (0.36, 0.0), (0.0, 0.26)], 0.7, (0, 0.18, 0.72), m("RoofCopper", (0.36, 0.56, 0.50)))
    k.box("RoofRidge", (0.74, 0.06, 0.05), (0, 0.18, 0.98), m("WoodDark", WOOD_DARK), bevel=0.01, segments=1)
    for x in (-0.36, 0.36):  # the torii in front
        k.cyl("ToriiPost", 0.04, 0.9, (x, -0.7, 0.45), m("Torii", VERMILION), verts=10)
    k.box("Kasagi", (0.98, 0.09, 0.07), (0, -0.7, 0.92), m("ToriiTop", (0.16, 0.12, 0.12)), bevel=0.02, segments=1)
    k.box("Nuki", (0.84, 0.06, 0.05), (0, -0.7, 0.76), m("Torii", VERMILION), bevel=0.01, segments=1)
    for s in (-1, 1):  # the foxes, white with red bibs
        x = s * 0.3
        k.box("FoxPlinth", (0.18, 0.18, 0.12), (x, -0.25, 0.36), m("Stone", STONE), bevel=0.02, segments=1)
        k.blob("FoxBody", (0.12, 0.14, 0.18), (x, -0.25, 0.5), m("Fox", WHITE), subdiv=2)
        k.blob("FoxHead", (0.1, 0.1, 0.1), (x, -0.28, 0.63), m("Fox", WHITE), subdiv=2)
        for e in (-1, 1):
            k.cyl("FoxEar", 0.022, 0.06, (x + e * 0.03, -0.28, 0.7), m("Fox", WHITE), verts=6, r2=0.0)
        k.box("FoxBib", (0.12, 0.02, 0.05), (x, -0.33, 0.55), m("Torii", VERMILION), bevel=0.01, segments=1)
    k.cyl("Offering", 0.05, 0.05, (0, -0.12, 0.33), m("Cup", WHITE), verts=10)


def firewood():
    """Firewood stacked under a little board roof, an axe in the chopping block."""
    for row in range(4):
        for i in range(7):
            k.cyl("Log", 0.07, 0.6, (-0.48 + i * 0.16 + (0.08 if row % 2 else 0), 0, 0.08 + row * 0.13),
                  m("Log", (0.66, 0.48, 0.30) if (i + row) % 3 else (0.56, 0.40, 0.26)), verts=8, rot=(math.pi / 2, 0, 0))
    for x in (-0.6, 0.6):
        k.box("Post", (0.07, 0.07, 0.8), (x, 0.32, 0.4), m("WoodDark", WOOD_DARK), bevel=0.01, segments=1)
    k.box("ShedRoof", (1.4, 0.8, 0.05), (0, 0.02, 0.82), m("Board", WOOD), bevel=0.01, rot=(-0.2, 0, 0), segments=1)
    k.cyl("Block", 0.17, 0.26, (0.85, -0.35, 0.13), m("Log", (0.66, 0.48, 0.30)), verts=12)
    k.box("AxeHandle", (0.04, 0.04, 0.42), (0.85, -0.38, 0.42), m("Wood", WOOD), bevel=0.01, rot=(0.3, 0, 0), segments=1)
    k.box("AxeHead", (0.14, 0.03, 0.08), (0.85, -0.32, 0.29), m("Iron", (0.44, 0.44, 0.46)), bevel=0.01, segments=1)


def cosmos():
    """A patch of cosmos: thin stems with pink, magenta and white daisies, feathery leaves at the foot."""
    rnd = random.Random(5)
    petals = [(0.98, 0.70, 0.82), (0.90, 0.36, 0.62), WHITE]
    for i in range(22):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.75)
        x, y = math.cos(a) * d, math.sin(a) * d * 0.7
        h = rnd.uniform(0.45, 0.75)
        k.cyl("Stem", 0.008, h, (x, y, h / 2), m("Stem", (0.40, 0.60, 0.30)), verts=4)
        col = petals[i % 3]
        k.blob("Flower", (0.14, 0.14, 0.03), (x, y, h), m("Petal%d" % (i % 3), col), rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 0), subdiv=1)
        k.blob("FlowerHeart", (0.04, 0.04, 0.03), (x, y, h + 0.015), m("Heart", (0.98, 0.80, 0.30)), subdiv=1)
    for i in range(9):
        a = i * 0.7
        k.blob("Leaves", (0.3, 0.2, 0.14), (math.cos(a) * 0.45, math.sin(a) * 0.3, 0.07), m("CosmosLeaf", (0.46, 0.66, 0.32)), subdiv=1)


PROPS = {"scarecrow": scarecrow, "hazakake": hazakake, "hokora": hokora, "firewood": firewood}  # (D202: the cosmos patch is decor_objects.farm_cosmos, realistic)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(PROPS):
        k.reset()
        PROPS[name]()
        join_by_material()
        k.export(os.path.join(OUT, f"farm_{name}.glb"))
