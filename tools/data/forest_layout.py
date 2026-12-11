#!/usr/bin/env python3
"""Writes the Forest (polish-01 item 26, the owner: "a new Forest map like Hibi Town's Wildwood, where the player
gathers materials: wood, stone, herbs, small animals with a net… Reached from the farm"):
data/forest/forest_base.tres (its layout), data/terrain/forest_world.tres (its land) and data/camera/forest_camera.tres.

A clearing in the woods above the farm: a path up from the farm's side (south) to a small shrine (north), and along it
the gathering spots (PlacePiece GATHER; what each gives is its model's: GamePlay.gather_material):
fallen wood -> wood, rocks -> stone, bamboo -> bamboo, fern clumps -> yomogi herbs, mushrooms -> matsutake, the
beetle trees -> a rhinoceros beetle (only with the net). Many trees (TREE) close the clearing in.
Godot metres (x across, z south). Run again after editing the tables:

  python3 tools/data/forest_layout.py
"""
import math
import os
import random

W = "res://assets/models/world/"
KINDS = {"DECORATION": 0, "TREE": 5, "GATHER": 10}
R = random.Random(26)

GATHER = [  # model, x, z, yaw
    (W + "farm_debris_a.glb", -16.0, 6.0, 30.0), (W + "farm_debris_a.glb", 15.0, -4.0, 200.0),
    (W + "farm_debris_a.glb", -6.0, -14.0, 110.0), (W + "farm_debris_a.glb", 21.0, 10.0, 60.0),
    (W + "nature_rocks_a.glb", -22.0, -6.0, 0.0), (W + "nature_rocks_a.glb", 9.0, -15.0, 140.0),
    (W + "nature_rocks_a.glb", 24.0, -12.0, 80.0),
    (W + "nature_bamboo_a.glb", -25.0, 12.0, 0.0), (W + "nature_bamboo_a.glb", -27.0, -14.0, 90.0),
    (W + "nature_bamboo_a.glb", 27.0, 2.0, 45.0),
    (W + "fern_clump_a.glb", -9.0, 10.0, 0.0), (W + "fern_clump_a.glb", 7.0, 6.0, 70.0),
    (W + "fern_clump_a.glb", -12.0, -4.0, 150.0), (W + "fern_clump_a.glb", 13.0, 14.0, 20.0),
    (W + "lawn_mushrooms_a.glb", -18.0, -12.0, 0.0), (W + "lawn_mushrooms_a.glb", 18.0, 3.0, 90.0),
    (W + "lawn_mushrooms_a.glb", 3.0, -9.0, 200.0),
    (W + "tree_maple_a.glb", -20.0, 16.0, 0.0), (W + "tree_ginkgo_a.glb", 4.0, -18.0, 0.0),
    (W + "tree_maple_a.glb", 22.0, -3.0, 120.0),
]
DECOR = [  # the path's things: the way back to the farm, a small shrine at the top, firewood, stepping stones
    (W + "farm_signpost.glb", "DECORATION", 2.2, 19.0, 0.0),
    (W + "farm_hokora.glb", "DECORATION", 0.0, -21.0, 0.0),
    (W + "stone_lantern_small_a.glb", "DECORATION", -2.4, -19.0, 0.0),
    (W + "stone_lantern_small_a.glb", "DECORATION", 2.4, -19.0, 0.0),
    (W + "farm_firewood.glb", "DECORATION", -4.5, 15.0, 90.0),
    (W + "jizo_statue_a.glb", "DECORATION", 3.5, 8.0, -20.0),
    (W + "weed_clump_a.glb", "DECORATION", -6.0, 3.0, 0.0), (W + "weed_clump_b.glb", "DECORATION", 9.5, -2.0, 0.0),
    (W + "weed_clump_a.glb", "DECORATION", -14.0, 15.0, 40.0), (W + "weed_clump_b.glb", "DECORATION", 16.0, -10.0, 0.0),
]
CLEARING = (-30.0, -24.0, 60.0, 46.0)  # x, z, width, depth (the camera's bounds)
PATH = (-1.4, -20.0, 2.8, 42.0)
TREES = [W + m for m in ("tree_pine_a.glb", "tree_maple_a.glb", "tree_ginkgo_a.glb", "tree_small_round_a.glb", "tree_pine_a.glb",
                         "tree_pine_a.glb")]
UNDER = [W + m for m in ("fern_clump_a.glb", "weed_clump_a.glb", "weed_clump_b.glb", "fern_clump_a.glb", "lawn_flowers_a.glb",
                         "grass_tall_a.glb", "lawn_stone_a.glb")]
GLADE = 3.4   # (room kept round each gathering spot: it stands in its own small glade)
PATH_ROOM = 2.6


def _free(x, z, taken, room):
    if abs(x) < PATH_ROOM + 0.6 and -21.0 < z < 23.0:
        return False
    return all((x - a) ** 2 + (z - b) ** 2 > room * room for a, b in taken)


def woods():
    """The woods: trees everywhere in the clearing except the path and a glade round each spot, thicker toward the edge,
    and undergrowth (ferns, weeds, tall grass, flowers, stones) between them. Fixed seed: the same forest each run."""
    spots = [(x, z) for _m, x, z, _y in GATHER] + [(x, z) for _m, _k, x, z, _y in DECOR]
    trees, under = [], []
    x0, z0, w, d = CLEARING
    for _ in range(4000):
        if len(trees) >= 150:
            break
        x, z = R.uniform(x0 - 2, x0 + w + 2), R.uniform(z0 - 2, z0 + d + 2)
        edge = min(x - x0, x0 + w - x, z - z0, z0 + d - z)
        if R.random() > (1.0 if edge < 6 else 0.45):  # (thinner in the middle)
            continue
        if not _free(x, z, [(a, b) for a, b in spots], GLADE) or not _free(x, z, [(a, b) for _m, _k, a, b, _y in trees], 2.6):
            continue
        trees.append((R.choice(TREES), "TREE", round(x, 2), round(z, 2), round(R.uniform(0, 360), 1)))
    for _ in range(4000):
        if len(under) >= 140:
            break
        x, z = R.uniform(x0, x0 + w), R.uniform(z0, z0 + d)
        if not _free(x, z, spots, 1.6) or not _free(x, z, [(a, b) for _m, _k, a, b, _y in under], 1.3):
            continue
        under.append((R.choice(UNDER), "DECORATION", round(x, 2), round(z, 2), round(R.uniform(0, 360), 1)))
    return trees + under


def write_terrain():
    os.makedirs("data/terrain", exist_ok=True)
    open("data/terrain/forest_world.tres", "w").write('''[gd_resource type="Resource" script_class="WorldTerrain" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/world/terrain/world_terrain.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
size = Vector2(320, 300)
centre = Vector2(0, 0)
step = 2.0
flats = Array[Rect2]([Rect2(-32.0, -26.0, 64.0, 50.0)])
flat_margin = 5.0
hills = 4.2
mountains = Array[Vector4]([Vector4(-50, -60, 40, 30), Vector4(10, -72, 46, 36), Vector4(64, -40, 34, 26), Vector4(-72, 4, 34, 22), Vector4(66, 18, 30, 20), Vector4(-40, 62, 28, 14), Vector4(48, 60, 28, 14)])
lakes = Array[Vector4]([Vector4(23.0, 17.0, 3.5, 2.5)])
lake_depth = -2.5
seed = 26
''')
    os.makedirs("data/camera", exist_ok=True)
    open("data/camera/forest_camera.tres", "w").write('''[gd_resource type="Resource" script_class="CameraLimits" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/core/resources/camera_limits.gd" id="1_cl"]

[resource]
script = ExtResource("1_cl")
max_distance = 60.0
fov = 30.0
pitch_far = 55.0
pitch_near = 40.0
bounds = Rect2(-30, -24, 60, 46)
''')


def main():
    pieces = [(m, "GATHER", x, z, y) for m, x, z, y in GATHER] + DECOR + woods()
    paths = []
    for p in pieces:
        if p[0] not in paths:
            paths.append(p[0])
    ext = {p: f"{i + 1}_m" for i, p in enumerate(paths)}
    lines = [f'[gd_resource type="Resource" script_class="PlaceLayout" load_steps={len(paths) + 3 + len(pieces)} format=3]', ""]
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]')
    for p in paths:
        lines.append(f'[ext_resource type="PackedScene" path="{p}" id="{ext[p]}"]')
    lines.append("")
    for i, (path, kind, x, z, yaw) in enumerate(pieces):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {KINDS[kind]}", f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}", ""]
    refs = ", ".join(f'SubResource("piece_{i}")' for i in range(len(pieces)))
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'pieces = Array[ExtResource("s_piece")]([{refs}])',
              "street = Rect2(%s, %s, %s, %s)" % PATH, "walk_z = 0.0", "gate_point = Vector3(0, 0, 22.0)",
              "camera_start = Vector3(0.0, 0, 2.0)", "no_grass = Array[Rect2]([])", ""]
    os.makedirs("data/forest", exist_ok=True)
    open("data/forest/forest_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    write_terrain()
    print(len(GATHER), "gathering spots,", len(pieces), "pieces")


if __name__ == "__main__":
    main()
