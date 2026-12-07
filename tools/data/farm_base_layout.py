#!/usr/bin/env python3
"""Writes data/farm/farm_base.tres: the farm base's layout (Phase C, world.md 4.1 and 13): the top terrace (farmhouse,
well, kura), the middle (six fields, two rice paddies, the stream and its water wheel), the lower terrace (the three
workshops: sweets kitchen, tea roaster, tofu press), the signpost on the lower path toward the market, debris on the
edges. Godot metres (x across, z toward the lower path); everything faces +Z. Run again after editing the tables.

  python3 tools/data/farm_base_layout.py
"""
import os

W = "res://assets/models/world/"
M = "res://assets/models/"

WORKSHOPS = [  # id, name, x, z, yaw, start level
    ("sweets_kitchen", "Sweets kitchen", -7.0, 8.2, 0.0, 1),
    ("tea_roaster", "Tea roaster", -2.4, 8.2, 0.0, 2),
    ("tofu_press", "Tofu press", 1.9, 8.2, 0.0, 3),
]

PIECES = [  # model, kind, x, z, yaw (degrees)
    (W + "farm_farmhouse.glb", "DECORATION", -5.5, -6.8, 0.0),
    (W + "farm_well.glb", "DECORATION", -1.3, -5.0, 0.0),
    (W + "farm_kura_storehouse.glb", "DECORATION", 1.9, -6.9, 0.0),
    (W + "farm_water_wheel.glb", "WHEEL", 2.75, -1.9, 0.0),
    (W + "farm_signpost.glb", "DECORATION", 1.4, 10.8, 20.0),
    (W + "farm_debris_a.glb", "DECORATION", -11.0, -1.5, 30.0),
    (W + "farm_debris_a.glb", "DECORATION", 10.6, -4.5, 200.0),
    (W + "farm_debris_a.glb", "DECORATION", -11.5, 6.5, 110.0),
    (W + "bench_wood_a.glb", "BENCH", -1.8, -3.6, 180.0),
    (M + "tree_keyaki_a.glb", "TREE", -11.0, -8.0, 0.0),
    (M + "tree_keyaki_a.glb", "TREE", 9.0, -8.5, 120.0),
    (M + "tree_keyaki_a.glb", "TREE", 11.5, 0.5, 40.0),
    (M + "nature_willow_a.glb", "TREE", 5.6, 7.0, 0.0),
    (M + "prop_toro_a.glb", "LANTERN", -3.0, -4.4, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", 3.2, 9.6, 0.0),
    (W + "tree_sakura_a.glb", "TREE", -9.9, -4.4, 0.0),
    (W + "tree_pine_a.glb", "TREE", 11.6, 7.6, 30.0),
    (W + "nature_rocks_a.glb", "DECORATION", 5.9, 8.6, 0.0),
    (W + "nature_rocks_a.glb", "DECORATION", -12.2, 3.0, 140.0),
]
for x, z in ((-12.6, -10.2), (-9.0, -11.2), (-5.2, -11.0), (6.4, -11.0), (10.2, -10.4)):  # the bamboo grove at the top
    PIECES.append((W + "nature_bamboo_a.glb", "TREE", x, z, x * 10))
for z in (-1.2, 0.9, 3.0):  # the tea terrace east of the stream
    PIECES.append((W + "nature_tea_row_a.glb", "DECORATION", 8.6, z, 0.0))
for x in (-8.6, -4.7):  # six fields in two columns
    for z in (-1.6, 1.0, 3.6):
        PIECES.append((M + "field_plot_a.glb", "FIELD", x, z, 0.0))
for z in (0.9, 3.5):  # two rice paddies by the stream
    PIECES.append((W + "farm_paddy_a.glb", "PADDY", 0.4, z, 0.0))
for x in (-8.0, -4.0, 0.0):  # low stone walls between the terraces
    PIECES.append((W + "farm_terrace_wall_a.glb", "DECORATION", x, -3.2, 0.0))
    PIECES.append((W + "farm_terrace_wall_a.glb", "DECORATION", x, 6.0, 0.0))

# the farm dressed (the owner, 7 Dec: "fences to separate the places, flowers, decorations"): bamboo fences round
# the fields, edging stones by the paddies, flowers and pots by the farmhouse, fruit trees, a jizō on the lower path
for x in (-11.6, -9.6, -7.6, -5.6, -3.6, -1.6):
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", x, 5.2, 0.0))
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", x, -3.0 + 0.4, 0.0)) if x < -2 else None
for z in (-1.6, 0.4, 2.4, 4.4):
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", -11.7, z, 90.0))
for x in (-1.0, 1.0, 3.0):
    PIECES.append((W + "border_stones_a.glb", "DECORATION", x - 0.6, 5.0, 0.0))
for x, z, m, kind in ((-8.0, -3.9, "flowerbed_a", "DECORATION"), (-3.0, -3.9, "pot_cluster_a", "DECORATION"),
                      (0.5, -4.0, "flowerbed_b", "DECORATION"), (-12.6, -6.0, "tree_persimmon_a", "TREE"),
                      (9.6, -6.5, "tree_plum_a", "TREE"), (-1.0, 10.9, "jizo_statue_a", "DECORATION"),
                      (5.2, 10.4, "stone_lantern_small_a", "LANTERN"), (-9.8, 10.6, "rain_barrel_a", "DECORATION"),
                      (-4.6, 10.6, "handcart_a", "DECORATION"), (7.2, -3.6, "hydrangea_bush_a", "DECORATION"),
                      (-13.0, 9.0, "tree_small_round_a", "TREE"), (12.5, 2.5, "tree_maple_a", "TREE")):
    PIECES.append((W + m + ".glb", kind, x, z, 0.0))
PIECES = [p for p in PIECES if os.path.exists(p[0].replace("res://", ""))]

KINDS = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5, "FIELD": 6, "PADDY": 7, "WHEEL": 8}
STREET = (-13.0, 10.0, 26.0, 1.8)  # the lower path toward the market
STREAM_X = 4.2


def main():
    paths = []
    for sid, *_ in WORKSHOPS:
        for lv in range(1, 4):
            paths.append(f"{W}ws_{sid}_lv{lv}.glb")
    for p in PIECES:
        if p[0] not in paths:
            paths.append(p[0])
    ext = {p: f"{i + 1}_m" for i, p in enumerate(paths)}
    lines = [f'[gd_resource type="Resource" script_class="PlaceLayout" load_steps={len(paths) + 4 + len(WORKSHOPS) + len(PIECES)} format=3]', ""]
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/building_slot.gd" id="s_store"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]')
    for p in paths:
        lines.append(f'[ext_resource type="PackedScene" path="{p}" id="{ext[p]}"]')
    lines.append("")
    for sid, name, x, z, yaw, lv in WORKSHOPS:
        levels = ", ".join(f'ExtResource("{ext[f"{W}ws_{sid}_lv{n}.glb"]}")' for n in range(1, 4))
        lines += [f'[sub_resource type="Resource" id="ws_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  f'display_name = "{name}"', f'levels = Array[PackedScene]([{levels}])', f"level = {lv}",
                  f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}",
                  "buy_distance = Array[float]([1.6, 1.8, 2.0])", "level_forward = Array[float]([0.0, 0.0, 0.0])", ""]
    for i, (path, kind, x, z, yaw) in enumerate(PIECES):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {KINDS[kind]}", f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}", ""]
    buildings = ", ".join(f'SubResource("ws_{w[0]}")' for w in WORKSHOPS)
    pieces = ", ".join(f'SubResource("piece_{i}")' for i in range(len(PIECES)))
    no_grass = [(-11.0, -9.0, 14.5, 4.6), (-10.4, -2.8, 7.6, 7.8), (-1.3, -3.0, 5.4, 8.0), (STREAM_X - 0.9, -14.0, 1.8, 28.0),
                (4.0, -3.4, 3.6, 3.2), (-9.2, 6.6, 10.0, 3.2), (-0.2, 6.6, 4.2, 3.2)]
    nog = ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in no_grass)
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'buildings = Array[ExtResource("s_store")]([{buildings}])',
              f'pieces = Array[ExtResource("s_piece")]([{pieces}])', "street = Rect2(%s, %s, %s, %s)" % STREET, "walk_z = 10.9",
              "gate_point = Vector3(13.5, 0, 10.9)", "camera_start = Vector3(-1.5, 0, 1.5)", f"no_grass = Array[Rect2]([{nog}])", ""]
    os.makedirs("data/farm", exist_ok=True)
    open("data/farm/farm_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    print(len(WORKSHOPS), "workshops,", len(PIECES), "pieces")


main()
