#!/usr/bin/env python3
"""Writes data/market/market_base.tres: the market base's layout (Phase C): the three MVP stores along the river
street, the gate at its west end, railings, lanterns, benches and trees. Positions are Godot metres (x along the
river, z toward it; the river's near bank is at z = 6). Edit the tables and run again, or move things in the
editor afterwards (this script then overwrites the file).

  python3 tools/data/market_base_layout.py
"""
import os

W = "res://assets/models/world/"
M = "res://assets/models/"

STORES = [  # id, name, x, z, yaw
    ("vegetable", "Vegetable store", -6.5, 0.0, 0.0),
    ("sweets", "Sweets store", 0.0, 0.0, 0.0),
    ("tea", "Tea store", 6.5, 0.0, 0.0),
]
START_LEVEL = {"vegetable": 2, "sweets": 3, "tea": 4}

PIECES = [  # model, kind, x, z, yaw (degrees)
    (W + "hero_market_gate.glb", "GATE", -12.5, 3.65, 90.0),
    (M + "prop_toro_a.glb", "LANTERN", -11.6, 1.2, 0.0),
    (M + "prop_toro_a.glb", "LANTERN", -13.4, 1.2, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", -9.0, 5.3, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", -2.4, 5.3, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", 2.4, 5.3, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", 9.5, 5.3, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", -3.25, 2.4, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", 3.25, 2.4, 0.0),
    (W + "bench_wood_a.glb", "BENCH", -4.2, 5.15, 0.0),
    (W + "bench_wood_a.glb", "BENCH", 4.4, 5.15, 0.0),
    (W + "bench_wood_a.glb", "BENCH", 11.2, 5.15, 0.0),
    (W + "bench_felt_a.glb", "BENCH", -10.0, 2.6, 90.0),
    (M + "tree_keyaki_a.glb", "TREE", -3.3, -3.6, 0.4),
    (M + "tree_keyaki_a.glb", "TREE", 3.4, -4.2, 2.1),
    (M + "tree_keyaki_a.glb", "TREE", 11.5, -1.5, 1.0),
    (M + "tree_keyaki_a.glb", "TREE", -10.5, -2.2, 3.0),
    (W + "tree_sakura_a.glb", "TREE", -9.4, 0.4, 20.0),
    (W + "tree_pine_a.glb", "TREE", 14.2, 2.2, 0.0),
    (W + "nature_bamboo_a.glb", "TREE", 9.8, -3.6, 0.0),
    (W + "nature_bamboo_a.glb", "TREE", -13.8, -3.2, 60.0),
    (W + "nature_rocks_a.glb", "DECORATION", 12.4, 3.1, 30.0),
    (W + "nature_rocks_a.glb", "DECORATION", -6.2, -3.4, 200.0),
    (W + "water_mooring_post_a.glb", "DECORATION", 1.7, 5.95, 0.0),
    (W + "boat_rowboat_a.glb", "DECORATION", 1.2, 7.1, 8.0, -0.73),
]
# railing modules (2 m) along the bank, leaving the steps down to the water open (x = -2..2)
for x in (-11.0, -9.0, -7.0, -5.0, -3.0, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0):
    PIECES.append((W + "river_railing_a.glb", "RAILING", x, 5.72, 0.0))

STREET = (-14.5, 2.9, 30.0, 3.0)  # x, z, width, depth
NO_GRASS = [(-10.5, -2.0, 21.0, 5.0), (-14.0, 0.2, 3.5, 6.0)]


def main():
    paths = []
    for sid, *_ in STORES:
        for lv in range(1, 5):
            paths.append(f"{W}store_{sid}_lv{lv}.glb")
    for p in PIECES:
        if p[0] not in paths:
            paths.append(p[0])
    ext = {p: f"{i + 1}_m" for i, p in enumerate(paths)}
    lines = [f'[gd_resource type="Resource" script_class="PlaceLayout" load_steps={len(paths) + 4 + len(STORES) + len(PIECES)} format=3]', ""]
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/building_slot.gd" id="s_store"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]')
    for p in paths:
        lines.append(f'[ext_resource type="PackedScene" path="{p}" id="{ext[p]}"]')
    lines.append("")
    kinds = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5}
    for i, (sid, name, x, z, yaw) in enumerate(STORES):
        levels = ", ".join(f'ExtResource("{ext[f"{W}store_{sid}_lv{lv}.glb"]}")' for lv in range(1, 5))
        lines += [f'[sub_resource type="Resource" id="store_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  f'display_name = "{name}"', f'levels = Array[PackedScene]([{levels}])', f"level = {START_LEVEL[sid]}",
                  f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}", ""]
    for i, (path, kind, x, z, yaw, *y) in enumerate(PIECES):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {kinds[kind]}", f"position = Vector3({x}, {y[0] if y else 0}, {z})", f"yaw_degrees = {yaw}", ""]
    stores = ", ".join(f'SubResource("store_{s[0]}")' for s in STORES)
    pieces = ", ".join(f'SubResource("piece_{i}")' for i in range(len(PIECES)))
    nog = ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in NO_GRASS)
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'buildings = Array[ExtResource("s_store")]([{stores}])',
              f'pieces = Array[ExtResource("s_piece")]([{pieces}])', "street = Rect2(%s, %s, %s, %s)" % STREET, "walk_z = 4.1",
              "gate_point = Vector3(-15.5, 0, 4.0)", "camera_start = Vector3(-1.0, 0, 2.4)", f"no_grass = Array[Rect2]([{nog}])", ""]
    os.makedirs("data/market", exist_ok=True)
    open("data/market/market_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    print(len(STORES), "stores,", len(PIECES), "pieces")


main()
