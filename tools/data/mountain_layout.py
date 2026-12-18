#!/usr/bin/env python3
"""Writes the Mountain's first floor, the Foothills (polish-03 #39, docs/mountain.md): data/mountain/mountain_base.tres
(its layout), data/terrain/mountain_world.tres (its land) and data/camera/mountain_camera.tres.

A terrace on the mountainside among steep peaks: a stone path up from the woods (south) to a small mountain shrine
(north), boulders and ore veins (the pickaxe), herb clumps (the sickle), mulberry bushes and chestnut trees (the
basket), serows on the rocks (calmed with goat feed). Pines and rocks close the terrace in. What each spot gives is
drawn by the rules from data/mountain/finds (MarketRules.forest_find; the group is the model's: MarketRules.group_of).
Godot metres (x across, z south). Run again after editing the tables:

  python3 tools/data/mountain_layout.py
"""
import os
import sys
import random

W = "res://assets/models/world/"
KINDS = {"DECORATION": 0, "TREE": 5, "GATHER": 10}
R = random.Random(39)
TERRACE = (-50.0, -40.0, 100.0, 78.0)  # x, z, width, depth (the camera's bounds)
PATH = (-1.4, -38.0, 2.8, 76.0)
PATH_ROOM = 2.6
SPOT_ROOM = 5.0

GROUPS = [  # models a group's things use, how many
    ([W + "nature_rocks_a.glb"], 12),           # rocks: the pickaxe (stone)
    ([W + "mountain_ore_vein_a.glb"], 10),      # ore veins: the pickaxe (iron ore, clay)
    ([W + "fern_clump_a.glb"], 9),              # herbs: the sickle (yomogi)
    ([W + "bush_kuwa_a.glb", W + "tree_chestnut_a.glb"], 10),  # mulberries and chestnuts: the basket
    ([W + "serow_a.glb"], 5),                   # serows: calmed with goat feed (wool)
]
DECOR = [
    (W + "farm_signpost.glb", "DECORATION", 2.2, 36.0, 0.0),        # the way back down to the woods
    (W + "farm_hokora.glb", "DECORATION", 0.0, -38.0, 0.0),        # the mountain shrine
    (W + "stone_lantern_small_a.glb", "DECORATION", -2.4, -36.0, 0.0),
    (W + "stone_lantern_small_a.glb", "DECORATION", 2.4, -36.0, 0.0),
    (W + "jizo_statue_a.glb", "DECORATION", 3.5, 8.0, -20.0),
]
TREES = [W + m for m in ("tree_pine_a.glb", "tree_pine_a.glb", "tree_pine_a.glb", "tree_small_round_a.glb", "tree_maple_a.glb")]
UNDER = [W + m for m in ("lawn_stone_a.glb", "lawn_stone_a.glb", "nature_rocks_a.glb", "nature_rocks_a.glb", "weed_clump_a.glb",
                         "grass_tall_a.glb", "lawn_stone_a.glb", "nature_rocks_a.glb")]  # (a stony mountainside: boulders everywhere)


def _free(x, z, taken, room):
    if abs(x) < PATH_ROOM + 0.6 and -38.0 < z < 38.0:
        return False
    return all((x - a) ** 2 + (z - b) ** 2 > room * room for a, b in taken)


def gather_spots():
    rnd = random.Random(41)
    x0, z0, w, d = TERRACE
    taken, out = [], []
    for models, n in GROUPS:
        placed = 0
        for _ in range(4000):
            if placed >= n:
                break
            x, z = rnd.uniform(x0 + 4, x0 + w - 4), rnd.uniform(z0 + 5, z0 + d - 5)
            if not _free(x, z, taken, SPOT_ROOM):
                continue
            taken.append((x, z))
            out.append((models[placed % len(models)], round(x, 2), round(z, 2), round(rnd.uniform(0, 360), 1)))
            placed += 1
    return out


def scenery(gather):
    spots = [(x, z) for _m, x, z, _y in gather] + [(x, z) for _m, _k, x, z, _y in DECOR]
    trees, under = [], []
    x0, z0, w, d = TERRACE
    for _ in range(12000):  # (sparser than the woods: an open mountainside, thicker toward its edge)
        if len(trees) >= 140:
            break
        x, z = R.uniform(x0 - 2, x0 + w + 2), R.uniform(z0 - 2, z0 + d + 2)
        edge = min(x - x0, x0 + w - x, z - z0, z0 + d - z)
        if R.random() > (1.0 if edge < 6 else 0.22):
            continue
        if not _free(x, z, spots, 1.8) or not _free(x, z, [(a, b) for _m, _k, a, b, _y in trees], 3.0):
            continue
        trees.append((R.choice(TREES), "TREE", round(x, 2), round(z, 2), round(R.uniform(0, 360), 1)))
    for _ in range(10000):
        if len(under) >= 240:
            break
        x, z = R.uniform(x0, x0 + w), R.uniform(z0, z0 + d)
        if not _free(x, z, spots, 1.6) or not _free(x, z, [(a, b) for _m, _k, a, b, _y in under], 1.4):
            continue
        under.append((R.choice(UNDER), "DECORATION", round(x, 2), round(z, 2), round(R.uniform(0, 360), 1)))
    return trees + under


def write_terrain():
    open("data/terrain/mountain_world.tres", "w").write('''[gd_resource type="Resource" script_class="WorldTerrain" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/world/terrain/world_terrain.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
size = Vector2(320, 300)
centre = Vector2(0, -10)
step = 2.0
flats = Array[Rect2]([Rect2(-52.0, -42.0, 104.0, 82.0)])
flat_margin = 4.0
hills = 6.0
mountains = Array[Vector4]([Vector4(-40, -110, 60, 70), Vector4(40, -130, 70, 90), Vector4(-110, -50, 50, 48), Vector4(110, -40, 50, 52), Vector4(-100, 40, 40, 30), Vector4(100, 50, 40, 28), Vector4(0, -80, 30, 24)])
cliffs = Array[Vector4]([Vector4(0, -44, 60, 9)])
lakes = Array[Vector4]([Vector4(-30.0, 22.0, 4.0, 3.0)])
lake_depth = -2.0
seed = 39
''')
    open("data/camera/mountain_camera.tres", "w").write('''[gd_resource type="Resource" script_class="CameraLimits" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/core/resources/camera_limits.gd" id="1_cl"]

[resource]
script = ExtResource("1_cl")
max_distance = 70.0
fov = 30.0
pitch_far = 42.0
pitch_near = 30.0
bounds = Rect2(-50, -40, 100, 78)
''')


def main():
    gather = gather_spots()
    pieces = [(m, "GATHER", x, z, y) for m, x, z, y in gather] + DECOR + scenery(gather)
    # D1178 (the owner: "more caves in the mountain; the animals appear near the caves, run and escape into them"):
    # three caves, three wild-animal spots (the trap: boars, white hares, macaques) by each; added last, so every older
    # piece keeps its number
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from cave_spots import pick_caves, spots_by
    keep = lambda x, z: abs(x) < PATH_ROOM + 2.0 or (x + 14.0) ** 2 + (z - 6.0) ** 2 < 8.0 ** 2  # (the path; the old cave)
    caves = pick_caves(pieces, TERRACE, 3, keep)
    taken, near = [], []
    for c, cave in enumerate(caves):
        near += spots_by(cave, 3, pieces, taken, keep, 90 + c)
    pieces += [(W + "cave_a.glb", "DECORATION", x, z, y) for x, z, y in caves]
    pieces += [(W + "hare_a.glb", "GATHER", x, z, y) for x, z, y in near]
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
              "street = Rect2(%s, %s, %s, %s)" % PATH, "walk_z = 0.0", "gate_point = Vector3(0, 0, 38.0)",
              "camera_start = Vector3(0.0, 0, 4.0)", "no_grass = Array[Rect2]([])", ""]
    os.makedirs("data/mountain", exist_ok=True)
    open("data/mountain/mountain_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    write_terrain()
    print(len(gather), "gathering spots,", len(pieces), "pieces")


if __name__ == "__main__":
    main()
