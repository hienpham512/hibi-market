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
import sys
import random

W = "res://assets/models/world/"
KINDS = {"DECORATION": 0, "TREE": 5, "GATHER": 10}
R = random.Random(26)

# polish-02 #31 (the owner: "make the forest much bigger; no collect points: tools"): spots by group, scattered through
# a clearing twice as wide; what each holds is drawn by the rules from data/forest/finds (MarketRules.forest_find).
# polish-03 #16 (the owner: "remove every remaining pick-up spot; the trees, rocks, plants and animals themselves"): no
# more fallen branches and logs lying about, and no glade cleared round each: what is gathered is what grows and lives
# in the wood, among the other trees. The group is the thing's kind (MarketRules.group_of reads it from the model).
GROUPS = [  # models a group's things use, how many
    ([W + "tree_pine_a.glb", W + "tree_small_round_a.glb"], 16),  # trees: the saw (wood)
    ([W + "nature_bamboo_a.glb"], 8),                             # bamboo groves: the saw
    ([W + "nature_rocks_a.glb"], 12),                             # rocks: the pickaxe (stone, moss, iron ore)
    ([W + "fern_clump_a.glb"], 10),                               # herbs: the sickle (yomogi)
    ([W + "bush_kuwa_a.glb", W + "lawn_mushrooms_a.glb"], 10),    # forage: the basket (mulberries, matsutake)
    ([W + "forest_shoots_a.glb"], 8),                             # shoots and clay: the shovel
    ([W + "tree_maple_a.glb", W + "tree_ginkgo_a.glb"], 12),      # old trees: the bug net (crickets .. the emperor butterfly)
    ([W + "hare_a.glb"], 6),                                      # wild hares: the trap
    # D515 (the owner: "in the woods, trees, flowers, bushes, bees with fruit as well, to harvest"): added last, so
    # every spot before keeps its number (and its saved cooldown)
    ([W + "tree_persimmon_a.glb", W + "tree_plum_a.glb", W + "tree_yuzu_a.glb", W + "tree_peach_a.glb"], 8),  # wild fruit: the basket
    ([W + "bush_blueberry_a.glb", W + "bush_yusura_a.glb"], 6),   # wild berries: the basket
    ([W + "hydrangea_bush_a.glb", W + "flowers_kiku_a.glb"], 6),  # wild flowers: the sickle
    ([W + "wild_bee_nest_a.glb"], 2),                             # wild bees: the basket (honey, honeycomb; D518: a wild nest)
]
LAKE = (-44.0, -4.0, 8.0)
NESTS = []  # (D514: the lake and its traps: kept clear)
SPOT_ROOM = 5.0


def gather_spots():
    rnd = random.Random(31)
    x0, z0, w, d = CLEARING
    taken, out = [], []
    for g, (models, n) in enumerate(GROUPS):
        placed = 0
        for _ in range(4000):
            if placed >= n:
                break
            x, z = rnd.uniform(x0 + 4, x0 + w - 4), rnd.uniform(z0 + 5, z0 + d - 5)
            if abs(x) < PATH_ROOM + 2.0:
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < SPOT_ROOM * SPOT_ROOM for a, b in taken):
                continue
            if (x - LAKE[0]) ** 2 + (z - LAKE[1]) ** 2 < LAKE[2] ** 2:
                continue
            # (D518: the kinds added in D515 also keep clear of the tool shop and the path's things: the first eight
            # groups stay exactly where they were)
            if g >= 8 and any((x - a) ** 2 + (z - b) ** 2 < 8.0 ** 2 for _m, _k, a, b, _y in DECOR + [STORE]):
                continue
            taken.append((x, z))
            out.append((models[placed % len(models)], round(x, 2), round(z, 2), round(rnd.uniform(0, 360), 1)))
            placed += 1
    return out


DECOR = [  # the path's things: the way back to the farm, a small shrine at the top, firewood, stepping stones
    (W + "farm_signpost.glb", "DECORATION", 2.2, 43.0, 0.0),
    (W + "farm_hokora.glb", "DECORATION", 0.0, -45.0, 0.0),
    (W + "stone_lantern_small_a.glb", "DECORATION", -2.4, -43.0, 0.0),
    (W + "stone_lantern_small_a.glb", "DECORATION", 2.4, -43.0, 0.0),
    (W + "farm_firewood.glb", "DECORATION", -4.5, 38.0, 90.0),
    (W + "jizo_statue_a.glb", "DECORATION", 3.5, 10.0, -20.0),
    (W + "weed_clump_a.glb", "DECORATION", -6.0, 3.0, 0.0), (W + "weed_clump_b.glb", "DECORATION", 9.5, -2.0, 0.0),
    (W + "weed_clump_a.glb", "DECORATION", -14.0, 15.0, 40.0), (W + "weed_clump_b.glb", "DECORATION", 16.0, -10.0, 0.0),
]
STORE = (W + "store_warehouse_tonya.glb", "DECORATION", 7.5, 34.0, -90.0)
CLEARING = (-60.0, -48.0, 120.0, 92.0)  # x, z, width, depth (the camera's bounds; polish-02 #31: twice as big)
PATH = (-1.4, -44.0, 2.8, 88.0)
TREES = [W + m for m in ("tree_pine_a.glb", "tree_maple_a.glb", "tree_ginkgo_a.glb", "tree_small_round_a.glb", "tree_pine_a.glb",
                         "tree_pine_a.glb")]
UNDER = [W + m for m in ("fern_clump_a.glb", "weed_clump_a.glb", "weed_clump_b.glb", "fern_clump_a.glb", "lawn_flowers_a.glb",
                         "grass_tall_a.glb", "lawn_stone_a.glb")]
GLADE = 1.6   # (polish-03 #16: only room to reach it: it stands among the woods, not in a glade of its own)
PATH_ROOM = 2.6


def _free(x, z, taken, room):
    if abs(x) < PATH_ROOM + 0.6 and -45.0 < z < 47.0:
        return False
    if (x - LAKE[0]) ** 2 + (z - LAKE[1]) ** 2 < LAKE[2] ** 2:
        return False
    return all((x - a) ** 2 + (z - b) ** 2 > room * room for a, b in taken)


def woods():
    """The woods: trees everywhere in the clearing except the path and a glade round each spot, thicker toward the edge,
    and undergrowth (ferns, weeds, tall grass, flowers, stones) between them. Fixed seed: the same forest each run."""
    spots = [(x, z) for _m, x, z, _y in GATHER] + [(x, z) for _m, _k, x, z, _y in DECOR]  # noqa (GATHER set in main)
    global NESTS
    NESTS = [(x, z) for m, x, z, _y in GATHER if "bee_nest" in m]
    trees, under = [], []
    x0, z0, w, d = CLEARING
    for _ in range(16000):
        if len(trees) >= 280:
            break
        x, z = R.uniform(x0 - 2, x0 + w + 2), R.uniform(z0 - 2, z0 + d + 2)
        edge = min(x - x0, x0 + w - x, z - z0, z0 + d - z)
        if R.random() > (1.0 if edge < 6 else 0.45):  # (thinner in the middle)
            continue
        if not _free(x, z, [(a, b) for a, b in spots], GLADE) or not _free(x, z, [(a, b) for _m, _k, a, b, _y in trees], 2.6):
            continue
        if not _free(x, z, NESTS, 4.5):  # (D518: no tree's crown over a bees' nest: it must be seen)
            continue
        trees.append((R.choice(TREES), "TREE", round(x, 2), round(z, 2), round(R.uniform(0, 360), 1)))
    for _ in range(12000):
        if len(under) >= 240:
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
flats = Array[Rect2]([Rect2(-62.0, -50.0, 124.0, 96.0)])
flat_margin = 5.0
hills = 4.2
mountains = Array[Vector4]([Vector4(-90, -96, 40, 30), Vector4(10, -110, 46, 36), Vector4(110, -60, 34, 26), Vector4(-118, 4, 34, 22), Vector4(112, 30, 30, 20), Vector4(-70, 100, 28, 14), Vector4(80, 100, 28, 14)])
lakes = Array[Vector4]([Vector4(40.0, 30.0, 4.5, 3.0)])
lake_depth = -2.5
seed = 26
''')
    os.makedirs("data/camera", exist_ok=True)
    open("data/camera/forest_camera.tres", "w").write('''[gd_resource type="Resource" script_class="CameraLimits" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/core/resources/camera_limits.gd" id="1_cl"]

[resource]
script = ExtResource("1_cl")
max_distance = 72.0
fov = 30.0
pitch_far = 55.0
pitch_near = 40.0
bounds = Rect2(-60, -48, 120, 92)
''')


def main():
    global GATHER
    GATHER = gather_spots()
    # polish-04 #29: the forest store (Iwao's tools: clearing and gathering) by the way in; last, so every older index stays
    pieces = [(m, "GATHER", x, z, y) for m, x, z, y in GATHER] + DECOR + woods() + [STORE]
    # D1178 (the owner: "more caves so the animals can escape; the animals appear near the caves"): three caves at the
    # clearing's edges; the six hare spots (pieces 76–81, their numbers kept) moved to them and two more by each; added
    # last, so every older piece keeps its number
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from cave_spots import pick_caves, spots_by
    keep = lambda x, z: (abs(x) < PATH_ROOM + 2.0) or (x - LAKE[0]) ** 2 + (z - LAKE[1]) ** 2 < (LAKE[2] + 3.0) ** 2
    caves = pick_caves(pieces, CLEARING, 3, keep)
    hare_at = [i for i, p in enumerate(pieces) if p[0] == W + "hare_a.glb"]
    rest = [p for i, p in enumerate(pieces) if i not in hare_at]
    taken, near = [], []
    for c, cave in enumerate(caves):
        near += spots_by(cave, 4, rest, taken, keep, 70 + c)
    for k, i in enumerate(hare_at):
        x, z, y = near[k]
        pieces[i] = (W + "hare_a.glb", "GATHER", x, z, y)
    pieces += [(W + "cave_a.glb", "DECORATION", x, z, y) for x, z, y in caves]
    pieces += [(W + "hare_a.glb", "GATHER", x, z, y) for x, z, y in near[len(hare_at):]]
    # D1342 (the owner: "when the animal runs into a cave it got away: place more caves in the forest"): three more
    # caves, the next places the same pick finds (the first three stay where they were); added last, so every older
    # piece keeps its number
    more = [c for c in pick_caves(pieces, CLEARING, 12, keep, apart=20.0) if all((c[0] - a) ** 2 + (c[1] - b) ** 2 > 400.0 for a, b, _y in caves)][:3]
    pieces += [(W + "cave_a.glb", "DECORATION", x, z, y) for x, z, y in more]
    print("MORE CAVES", more, "first", caves)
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
              "street = Rect2(%s, %s, %s, %s)" % PATH, "walk_z = 0.0", "gate_point = Vector3(0, 0, 46.0)",
              "camera_start = Vector3(0.0, 0, 2.0)", "no_grass = Array[Rect2]([])", ""]
    os.makedirs("data/forest", exist_ok=True)
    open("data/forest/forest_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    write_terrain()
    print(len(GATHER), "gathering spots,", len(pieces), "pieces; caves", caves)


if __name__ == "__main__":
    main()
