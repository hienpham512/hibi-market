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
    wood, dark = k.mat("Wood", wo.WOOD), k.mat("WoodDark", wo.WOOD_DARK)
    for x in (-0.9, 0.9):
        for y in (-0.7, 0.7):
            k.box(f"Leg{x}{y}", (0.14, 0.14, 0.7), (x, y, 0.35), dark, bevel=0.03)
    k.box("Floor", (2.1, 1.7, 0.12), (0, 0, 0.72), wood, bevel=0.03)
    k.planks("WallBack", 2.0, 1.0, (0, 0.78, 1.28), wood, 7, axis="X")
    k.box("WallL", (0.1, 1.5, 1.0), (-0.98, 0, 1.28), wood, bevel=0.02)
    k.box("WallR", (0.1, 1.5, 1.0), (0.98, 0, 1.28), wood, bevel=0.02)
    k.box("WallFrontL", (0.6, 0.1, 1.0), (-0.7, -0.78, 1.28), wood, bevel=0.02)
    k.box("WallFrontR", (0.6, 0.1, 1.0), (0.7, -0.78, 1.28), wood, bevel=0.02)
    k.box("Lintel", (0.9, 0.1, 0.3), (0, -0.78, 1.65), wood, bevel=0.02)
    k.box("Door", (0.62, 0.04, 0.62), (0, -0.82, 1.08), k.mat("Dark", (0.30, 0.22, 0.18)), bevel=0.0, segments=1)
    k.box("Ramp", (0.5, 1.3, 0.06), (0, -1.35, 0.42), wood, bevel=0.02, rot=(-0.55, 0, 0))
    for i in range(5):
        k.box(f"Step{i}", (0.5, 0.05, 0.04), (0, -1.0 - i * 0.2, 0.64 - i * 0.12), dark, bevel=0.0, segments=1)
    k.gable_roof("Roof", 2.6, 2.2, 0.7, (0, 0, 1.78), k.mat("Thatch", wo.STRAW), rnd=R)
    for i, x in enumerate((-0.5, 0.5)):  # nest boxes on the side
        k.box(f"Nest{i}", (0.42, 0.4, 0.34), (1.22, -0.2 + i * 0.5, 1.0), wood, bevel=0.03)
        k.blob(f"Straw{i}", (0.34, 0.32, 0.12), (1.22, -0.2 + i * 0.5, 1.18), k.mat("Hay", HAY))
    k.export(os.path.join(OUT, "farm_chicken_coop.glb"))


def cow_barn():
    wall, trim = k.mat("Barn", RED_WOOD), k.mat("Trim", wo.CREAM)
    dark = k.mat("WoodDark", wo.WOOD_DARK)
    k.box("Base", (5.2, 4.0, 0.25), (0, 0, 0.12), k.mat("Stone", wo.STONE), bevel=0.04)
    k.planks("Front", 5.0, 2.6, (0, -1.9, 1.55), wall, 12, axis="X")
    k.planks("Back", 5.0, 2.6, (0, 1.9, 1.55), wall, 12, axis="X")
    k.box("SideL", (0.14, 3.8, 2.6), (-2.5, 0, 1.55), wall, bevel=0.03)
    k.box("SideR", (0.14, 3.8, 2.6), (2.5, 0, 1.55), wall, bevel=0.03)
    k.box("DoorFrame", (2.0, 0.12, 2.0), (0, -1.98, 1.25), trim, bevel=0.03)
    k.box("Door", (1.8, 0.1, 1.85), (0, -2.02, 1.2), k.mat("Dark", (0.28, 0.20, 0.16)), bevel=0.02)
    for s in (-1, 1):  # the door's white cross braces
        k.box(f"Brace{s}", (0.1, 0.06, 2.4), (0, -2.08, 1.2), trim, bevel=0.0, rot=(0, s * 0.75, 0))
    k.box("Loft", (1.0, 0.1, 0.7), (0, -1.98, 3.2), trim, bevel=0.02)
    k.box("LoftDoor", (0.8, 0.08, 0.55), (0, -2.02, 3.2), dark, bevel=0.0, segments=1)
    k.blob("LoftHay", (0.7, 0.3, 0.3), (0, -2.0, 2.95), k.mat("Hay", HAY))
    k.gable_roof("Roof", 5.8, 4.6, 1.6, (0, 0, 2.85), k.mat("Tile", wo.TILE_GREY), rnd=R)
    k.prism("GableF", [(-2.5, 0.0), (2.5, 0.0), (0.0, 1.55)], 0.12, (0, -1.92, 2.85), wall)
    k.prism("GableB", [(-2.5, 0.0), (2.5, 0.0), (0.0, 1.55)], 0.12, (0, 1.92, 2.85), wall)
    for x in (-2.0, 2.0):
        k.box(f"Window{x}", (0.7, 0.08, 0.6), (x * 0.9, -1.98, 1.9), trim, bevel=0.02)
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
