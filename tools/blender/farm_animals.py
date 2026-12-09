"""The farm's animal buildings (docs/game-flow.md section 3, like Hibi Town's farm): a chicken coop raised on posts
with a ramp and nest boxes under a thatched roof, and a cow barn with a wide door, a hay loft and a tiled roof; hay
bales and a feed trough for the paddocks. Built with the market kit (its chunky, rounded look) and the world's
palette (world_objects, imported as `wo`; not changed here).

  blender -b --factory-startup --python tools/blender/farm_animals.py -- [ids]

Writes assets/models/world/<id>.glb: base centre at z=0, front -Y (Godot +Z), metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402
import world_objects as wo  # noqa: E402

OUT = os.path.abspath("assets/models/world")
R = random.Random(11)
HAY = (0.92, 0.80, 0.46)
HAY_DARK = (0.80, 0.66, 0.36)
RED_WOOD = (0.70, 0.34, 0.24)


def chicken_coop():
    """D128 (the owner: "cozy and cute like Hibi Town, but old Japan"): a little thatched hen-house (toya) on chunky
    stilts, a bamboo-lattice front, round straw-basket nests at its side, a ramp, a sack of rice for the hens and
    flowers round its feet."""
    kt = wo.Kit(301)
    with wo.softened():
        for x in (-0.95, 0.95):
            for y in (-0.7, 0.7):
                wo.post(kt, x, y, 0.0, 0.8, size=0.16)
        k.box("Floor", (2.2, 1.8, 0.14), (0, 0, 0.82), kt.light, bevel=0.04)
        k.box("WallBack", (2.0, 0.12, 1.05), (0, 0.78, 1.42), kt.plaster, bevel=0.04)
        for sx in (-1, 1):
            k.box("WallSide", (0.12, 1.5, 1.05), (sx * 0.98, 0, 1.42), kt.wood, bevel=0.04)
            k.box("WallBeam", (0.16, 1.6, 0.14), (sx * 0.98, 0, 1.95), kt.dark, bevel=0.04)
        wo.lattice(kt, "Bamboo", -0.92, -0.2, 0.9, 1.9, -0.8, bar=0.06, gap=0.09)
        wo.lattice(kt, "Bamboo", 0.2, 0.92, 0.9, 1.9, -0.8, bar=0.06, gap=0.09)
        k.box("Door", (0.4, 0.06, 0.55), (0.0, -0.82, 1.18), k.mat("Dark", (0.30, 0.22, 0.18)), bevel=0.03)
        k.box("Ramp", (0.5, 1.15, 0.08), (0, -1.22, 0.43), kt.light, bevel=0.03, rot=(0.83, 0, 0))  # (ground to the door)
        for i in range(4):  # (cleats for little feet)
            k.box("Cleat", (0.5, 0.05, 0.05), (0, -1.5 + i * 0.2, 0.15 + i * 0.22), kt.dark, bevel=0.015, rot=(0.83, 0, 0))
        for i in range(2):  # (round straw-basket nests at the side, an egg in one)
            y = -0.3 + i * 0.6
            k.lathe("Nest", [(0, 0), (0.2, 0), (0.26, 0.14), (0.22, 0.24), (0, 0.18)], (1.3, y, 0.86), kt.basket, verts=12)
            k.blob("NestStraw", (0.36, 0.36, 0.1), (1.3, y, 1.08), k.mat("Hay", HAY), subdiv=1)
        k.blob("Egg", (0.1, 0.1, 0.12), (1.3, -0.3, 1.16), k.mat("Egg", (0.98, 0.95, 0.88)), subdiv=2)
        k.box("NestShelf", (0.6, 1.3, 0.08), (1.3, 0.0, 0.82), kt.light, bevel=0.03)
        k.blob("RiceSack", (0.42, 0.34, 0.5), (-1.45, -0.5, 0.25), k.mat("Burlap", (0.80, 0.70, 0.50)), subdiv=2)
    wo.straw_roof(kt, "Roof", 2.3, 1.9, 0.75, (0, 0, 2.0), overhang=0.32, thickness=0.26)
    wo.greenery(kt, "chicken_coop", 2, 3.2, 2.4)
    k.export(os.path.join(OUT, "farm_chicken_coop.glb"))


def cow_barn():
    """D128: a Japanese cow stable (ushi-goya) like a farmhouse's: a stone footing, a dark timber frame, plank lower
    walls and white plaster above, a big puffy thatched roof, the front open over a wooden rail with straw-mat
    curtains rolled up, a hay loft under the gable, a lantern, hay and a water tub."""
    kt = wo.Kit(302)
    w, d, top = 4.8, 3.6, 2.5
    with wo.softened():
        k.box("Footing", (w + 0.3, d + 0.3, 0.3), (0, 0, 0.15), k.mat("StoneFooting", wo.STONE_DARK), bevel=0.06)
        hw, hd = w / 2, d / 2
        for x in (-hw, -hw / 3, hw / 3, hw):
            wo.post(kt, x, -hd, 0.3, top, size=0.2, mat=kt.charred)
            wo.post(kt, x, hd, 0.3, top, size=0.2, mat=kt.charred)
        k.box("BeamFront", (w + 0.2, 0.2, 0.22), (0, -hd, top - 0.1), kt.charred, bevel=0.05)
        k.box("BeamBack", (w + 0.2, 0.2, 0.22), (0, hd, top - 0.1), kt.charred, bevel=0.05)
        k.box("WallBackLow", (w, 0.14, 1.0), (0, hd, 0.8), kt.wood, bevel=0.04)
        k.box("WallBackHigh", (w, 0.12, top - 1.4), (0, hd, 1.3 + (top - 1.4) / 2), kt.plaster, bevel=0.04)
        for sx in (-1, 1):
            k.box("WallSideLow", (0.14, d, 1.0), (sx * hw, 0, 0.8), kt.wood, bevel=0.04)
            k.box("WallSideHigh", (0.12, d, top - 1.4), (sx * hw, 0, 1.3 + (top - 1.4) / 2), kt.plaster, bevel=0.04)
        for z in (0.75, 1.15):  # (the open front's rail)
            k.box("Rail", (w - 0.2, 0.14, 0.14), (0, -hd - 0.05, z), kt.light, bevel=0.04)
        for x in (-1.4, 1.4):  # (straw-mat curtains rolled up under the beam)
            k.cyl("MatRoll", 0.14, 1.2, (x, -hd - 0.12, top - 0.35), k.mat("Mushiro", (0.82, 0.70, 0.46)), verts=12, rot=(0, math.pi / 2, 0))
        k.box("Interior", (w - 0.4, 0.04, 1.2), (0, hd - 0.12, 1.0), k.mat("Interior", (1.0, 0.86, 0.62), glow=True), bevel=0)
        k.box("Loft", (w - 0.3, d - 0.3, 0.12), (0, 0, top - 0.25), kt.light, bevel=0.04)
        for i in range(3):
            k.box("LoftHay", (0.9, 0.6, 0.45), (-1.3 + i * 1.3, 0.3, top + 0.06), k.mat("Hay", HAY), bevel=0.15)
        k.lathe("WaterTub", [(0, 0), (0.35, 0), (0.4, 0.38), (0, 0.38)], (hw + 0.55, -hd + 0.3, 0.0), kt.wood, verts=14)
        k.cyl("TubWater", 0.36, 0.02, (hw + 0.55, -hd + 0.3, 0.37), k.mat("ClearWater", (0.62, 0.78, 0.80)), verts=14)
        for i in range(2):
            k.box("Bale", (0.9, 0.55, 0.5), (-hw - 0.6, -0.6 + i * 0.7, 0.25 + 0.0 * i), k.mat("Hay", HAY), bevel=0.15, rot=(0, 0, 0.2 * i))
    wo.lantern(kt, "Lantern", (hw - 0.1, -hd - 0.3, top - 0.4), scale=0.9, cord=0.2)
    wo.straw_roof(kt, "Roof", w + 0.2, d + 0.2, 1.5, (0, 0, top + 0.05), overhang=0.5, thickness=0.34)
    for x in (-w / 2 - 0.12, w / 2 + 0.12):
        k.prism("Gable", [(-d / 2, 0.0), (d / 2, 0.0), (0.0, 1.45)], 0.08, (x, 0, top + 0.05), kt.charred, bevel=0.02)
    wo.greenery(kt, "cow_barn", 3, w + 0.9, d + 0.9)
    k.export(os.path.join(OUT, "farm_cow_barn.glb"))


def hay_bale():
    k.box("Bale", (1.1, 0.7, 0.6), (0, 0, 0.3), k.mat("Hay", HAY), bevel=0.12)
    for x in (-0.3, 0.3):
        k.box(f"Band{x}", (0.05, 0.74, 0.64), (x, 0, 0.3), k.mat("HayDark", HAY_DARK), bevel=0.02)
    k.box("Bale2", (1.1, 0.7, 0.6), (0.2, 0.15, 0.9), k.mat("Hay", HAY), bevel=0.12, rot=(0, 0, 0.4))
    k.export(os.path.join(OUT, "farm_hay_bale.glb"))


def trough():
    wood = k.mat("Wood", wo.WOOD_DARK)
    k.box("Trough", (1.6, 0.6, 0.4), (0, 0, 0.35), wood, bevel=0.05)
    k.box("Feed", (1.4, 0.45, 0.06), (0, 0, 0.52), k.mat("Hay", HAY), bevel=0.0)
    for x in (-0.65, 0.65):
        k.box(f"Leg{x}", (0.12, 0.6, 0.2), (x, 0, 0.1), wood, bevel=0.02)
    k.export(os.path.join(OUT, "farm_trough.glb"))


ITEMS = {"farm_chicken_coop": chicken_coop, "farm_cow_barn": cow_barn, "farm_hay_bale": hay_bale, "farm_trough": trough}

if __name__ == "__main__":
    ids = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name, make in ITEMS.items():
        if ids and name not in ids:
            continue
        k.reset()
        make()
