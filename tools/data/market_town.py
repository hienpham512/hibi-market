#!/usr/bin/env python3
"""The market town (the owner, 7 Dec: "the market should be like a town where the lake is the centre and the river
runs around; many stalls, restaurants, places to rest; really crowded, like an ancient town; a temple"): writes
  data/terrain/market_world.tres  the land: the lake in the middle, the ring canal round the town, the river coming
                                  down from the mountains into it, the channel to the sea and the port, hills,
                                  mountains (WorldTerrain)
  data/market/market_base.tres    the town: the three MVP stores on the river street, rows of townhouses on every
                                  street, restaurants, shops and rest places round the lake promenade, the temple
                                  across the north bridge, the shrine across the east bridge, the port and beach,
                                  bridges, lanterns, benches, trees, and the townsfolk's walking network (PlaceLayout)
Godot metres: x east, z south (toward the river street's canal and the camera). Models not built yet are skipped.

  python3 tools/data/market_town.py
"""
import math
import os
import random

W = "res://assets/models/world/"
M = "res://assets/models/"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RNG = random.Random(17)

# --- the land ------------------------------------------------------------------------------------------------------
RING_C = (0.0, -48.0)        # the ring canal: a rounded rectangle round the town
RING_H = (62.0, 57.25)       # half sizes (its south side is the river street's canal at z = 9.25)
RING_R = 14.0
CANAL_W = 4.6                # half width of the cut
LAKE = (0.0, -50.0, 24.0, 19.0)
SEA = (0.6, 0.8, 100.0, 12.0)
YAW_SEA = math.degrees(math.atan2(SEA[0], SEA[1]))  # facing the sea
FLATS = [(-56, -99, 112, 104), (-26, -152, 52, 38), (72, -66, 28, 36), (66, 28, 56, 40), (-58, 13.5, 116, 7)]
MOUNTAINS = [(-40, -205, 60, 60), (30, -220, 70, 78), (105, -190, 55, 56), (-115, -170, 50, 46), (-155, -60, 50, 40),
             (-150, 40, 45, 28), (150, -95, 50, 46), (175, -25, 45, 36), (-62, 62, 34, 12), (5, 70, 30, 9),
             (-20, -132, 24, 8), (28, -150, 22, 10), (96, -78, 22, 9), (128, -48, 26, 14)]


def ring_points(step=6.0):
    cx, cz = RING_C
    hx, hz = RING_H
    pts = []
    corners = [(cx + hx - RING_R, cz + hz - RING_R, 0), (cx - hx + RING_R, cz + hz - RING_R, 90),
               (cx - hx + RING_R, cz - hz + RING_R, 180), (cx + hx - RING_R, cz - hz + RING_R, 270)]
    for (ox, oz, a0) in corners:
        for k in range(7):
            a = math.radians(a0 + k * 15)
            pts.append((ox + math.cos(a) * RING_R, oz + math.sin(a) * RING_R))
    pts.append(pts[0])
    return pts


def write_terrain():
    ring = ring_points()
    rivers = [ring, [(-210, -175), (-130, -132), (-82, -112), (-60, -100)], [(56, 9.25), (78, 24), (98, 40), (112, 54)]]
    widths = [CANAL_W, 5.0, 7.0]
    pv = lambda pts: "PackedVector2Array(" + ", ".join(f"{x:.2f}, {z:.2f}" for x, z in pts) + ")"
    text = f'''[gd_resource type="Resource" script_class="WorldTerrain" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/world/terrain/world_terrain.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
size = Vector2(560, 470)
centre = Vector2(20, -40)
step = 2.0
flats = Array[Rect2]([{", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in FLATS)}])
flat_margin = 9.0
hills = 2.4
mountains = Array[Vector4]([{", ".join(f"Vector4({a}, {b}, {c}, {d})" for a, b, c, d in MOUNTAINS)}])
lakes = Array[Vector4]([Vector4({LAKE[0]}, {LAKE[1]}, {LAKE[2]}, {LAKE[3]})])
lake_depth = -4.5
rivers = Array[PackedVector2Array]([{", ".join(pv(r) for r in rivers)}])
river_widths = PackedFloat32Array({", ".join(str(w) for w in widths)})
river_depth = -2.4
sea = Vector4({SEA[0]}, {SEA[1]}, {SEA[2]}, {SEA[3]})
sea_depth = -10.0
seed = 7
'''
    open(os.path.join(ROOT, "data/terrain/market_world.tres"), "w").write(text)


# --- the town ------------------------------------------------------------------------------------------------------
STORES = [("vegetable", "Vegetable store", -6.5, 0.0, 2), ("sweets", "Sweets store", 0.0, 0.0, 3), ("tea", "Tea store", 6.5, 0.0, 4)]
STREETS = [(-58, 1.8, 116, 4.2), (-58, -22, 116, 4), (-58, -90, 116, 4), (-46, -90, 4, 92), (42, -90, 4, 92),
           (-46, -52, 16, 4), (30, -52, 16, 4), (-2, -88, 4, 13), (-2, -104, 4, 16), (-2, -150, 4, 40),
           (46, -50, 14, 4), (66, -50, 22, 4), (-60, -50, 14, 4), (-100, -50, 34, 4), (-58, 14.5, 116, 3.5),
           (58, 14.5, 26, 4), (80, 30, 34, 22)]
PLAZA = (0.0, -50.0, 31.0, 26.0)
HOUSES = ["town_machiya_a", "town_machiya_b", "town_machiya_c", "town_machiya_d"]
SHOPS = ["town_noodle_shop", "town_izakaya", "town_dango_shop", "store_umbrella_lv2", "store_charm_lv2",
         "store_lantern_lv2", "store_fishmonger_lv2", "store_tofu_lv2"]
pieces = []


def exists(path):
    return os.path.exists(os.path.join(ROOT, path.replace("res://", "")))


def put(model, kind, x, z, yaw, y=0.0):
    path = model if model.startswith("res://") else W + model + ".glb"
    if exists(path):
        pieces.append((path, kind, round(x, 2), round(z, 2), round(yaw, 1), y))


def house(i):
    """A townhouse for a street, every few a shop or restaurant so the streets feel lived in."""
    return RNG.choice(SHOPS) if i % 4 == 3 else RNG.choice(HOUSES)


def row_x(x0, x1, z, yaw, skip, spacing=4.6):
    """Buildings side by side along x (their fronts to a street), skipping ranges."""
    x, i = x0, 0
    while x <= x1:
        if not any(a - 2.3 <= x <= b + 2.3 for a, b in skip):
            put(house(i), "DECORATION", x, z, yaw)
            i += 1
        x += spacing + RNG.uniform(-0.1, 0.3)


def row_z(z0, z1, x, yaw, skip, spacing=4.6):
    z, i = z0, 0
    while z <= z1:
        if not any(a - 2.3 <= z <= b + 2.3 for a, b in skip):
            put(house(i), "DECORATION", x, z, yaw)
            i += 1
        z += spacing + RNG.uniform(-0.1, 0.3)


def ellipse(cx, cz, rx, rz, n, a0=0.0):
    return [(cx + math.cos(a0 + 2 * math.pi * k / n) * rx, cz + math.sin(a0 + 2 * math.pi * k / n) * rz) for k in range(n)]


def facing(fx, fz, tx, tz):
    """The yaw that turns a model's front (+z) toward a point."""
    return math.degrees(math.atan2(tx - fx, tz - fz))


def plan():
    avenues = [(-46, -42), (42, 46)]
    # the river street (MVP stores in the middle, the gate, townhouses along the rest)
    put("hero_market_gate", "GATE", -12.5, 3.65, 90)
    row_x(-56, 56, -2.4, 0, [(-11.5, 11.5)] + avenues)
    # the middle cross street, both sides (the lake's promenade keeps the middle of the north side open)
    row_x(-56, 56, -15.0, 180, avenues + [(-2, 2)])
    row_x(-56, 56, -25.2, 0, avenues + [(-36, 36)])
    # the north cross street, both sides
    row_x(-56, 56, -83.0, 180, avenues + [(-30, 30)])
    row_x(-56, 56, -93.2, 0, avenues + [(-3, 3)])
    # the two avenues: their outer sides all along, their lake sides beyond the lake
    for ax, yaw_out, yaw_in, x_out, x_in in ((-44, 90, -90, -49.2, -38.8), (44, -90, 90, 49.2, 38.8)):
        row_z(-80, -6, x_out, yaw_out, [(-24, -16), (-54, -46)])
        row_z(-80, -6, x_in, yaw_in, [(-24, -16), (-82, -28)])
    # round the lake: restaurants, shops, the inn, the bathhouse, rest pavilions, facing the water
    lake_ring = [("town_ryokan", -38.5, -36.0), ("town_izakaya", -37.0, -48.0), ("town_noodle_shop", -37.0, -57.5),
                 ("town_dango_shop", -37.0, -66.0), ("town_tea_pavilion", -34.0, -74.5),
                 ("town_sento", 38.0, -36.5), ("store_lantern_lv2", 36.5, -48.0), ("store_umbrella_lv2", 36.5, -57.0),
                 ("store_charm_lv2", 36.5, -65.5), ("town_tea_pavilion", 34.0, -74.5),
                 ("store_fishmonger_lv2", -20.0, -79.5), ("town_well_plaza", -10.0, -80.0), ("store_tofu_lv2", 19.0, -79.5),
                 ("town_notice_board", 9.0, -80.5)]
    for model, x, z in lake_ring:
        put(model, "DECORATION", x, z, facing(x, z, LAKE[0], LAKE[1]))
    # the promenade: lanterns all round, benches and trees by the water, food carts, a pier, the islet, the torii
    for k, (x, z) in enumerate(ellipse(0, -50, 29.0, 24.0, 28)):
        put("town_lantern_post", "LANTERN", x, z, 0)
    for k, (x, z) in enumerate(ellipse(0, -50, 27.0, 22.0, 14, 0.1)):
        if k % 2 == 0:
            put("bench_wood_a", "BENCH", x, z, facing(x, z, 0, -50))
        else:
            put(M + ("nature_willow_a.glb" if k % 4 == 1 else "tree_keyaki_a.glb") if k % 4 != 3 else "tree_sakura_a",
                "TREE", x, z, RNG.uniform(0, 360))
    put("town_yatai_noodle", "DECORATION", -16, -29.5, 160)
    put("town_yatai_grill", "DECORATION", 15, -29.0, 200)
    put("town_yatai_noodle", "DECORATION", 20, -71.0, 20)
    put("bench_felt_a", "BENCH", 12, -28.6, 180)
    put("pier_straight_a", "DECORATION", 10, -35.0, 0, -0.75)
    put("pier_straight_a", "DECORATION", 10, -43.0, 0, -0.75)
    put("pier_end_platform", "DECORATION", 10, -49.5, 0, -0.75)
    put("hero_islet_shrine", "DECORATION", -6, -56, 20, -0.75)
    put("hero_water_torii", "DECORATION", -4, -36.5, 0, -0.75)
    put("hero_tea_house_stilts", "DECORATION", 20, -58, -60, -0.75)
    for x in (-14, -10, -6, -2):
        put("boardwalk_a", "DECORATION", x, -73.0, 0, -0.75)
    # landmarks inside the town
    put("town_fire_tower", "DECORATION", -52.0, -20.0, 90)
    put("town_well_plaza", "DECORATION", -39.5, -16.5, 0)
    put("town_well_plaza", "DECORATION", 39.5, -86.5, 180)
    put("town_notice_board", "DECORATION", -40.5, 0.8, 0)
    # bridges over the ring canal (south: the red arched bridge; north, east and west: stone)
    put("hero_arched_bridge", "DECORATION", 20, 9.25, 90)
    put("town_stone_bridge", "DECORATION", 0, -105.25, 90)
    put("town_stone_bridge", "DECORATION", 62, -48, 0)
    put("town_stone_bridge", "DECORATION", -62, -48, 0)
    # the temple across the north bridge, on its hill terrace
    put("temple_gate", "DECORATION", 0, -117, 0)
    for z in (-122, -127, -132):
        put("shrine_stone_lanterns", "LANTERN", 0, z, 0)
    put("temple_main_hall", "DECORATION", 0, -141, 0)
    put("hero_pagoda_a", "DECORATION", 17, -134, 0)
    put("temple_bell_tower_a", "DECORATION", -15, -130, 0)
    for x, z in ((-22, -118), (22, -120), (-20, -146), (20, -148)):
        put("tree_pine_a", "TREE", x, z, RNG.uniform(0, 360))
    put("tree_sakura_a", "TREE", -9, -118, 0)
    put("tree_sakura_a", "TREE", 9, -119, 0)
    # the shrine across the east bridge
    put("shrine_torii_path_a", "DECORATION", 76, -48, -90)
    put("shrine_stone_lanterns", "LANTERN", 82, -48, -90)
    put("shrine_komainu_pair", "DECORATION", 85, -48, -90)
    put("shrine_haiden", "DECORATION", 92, -48, -90)
    for x, z in ((86, -40), (94, -58), (78, -58)):
        put("tree_pine_a", "TREE", x, z, RNG.uniform(0, 360))
    put("nature_bamboo_a", "TREE", 98, -38, 0)
    # the port on the coast (quay along the shore, warehouses, the lighthouse, a ship moored)
    n, t = (SEA[0], SEA[1]), (SEA[1], -SEA[0])
    at = lambda o, s: (n[0] * o + t[0] * s, n[1] * o + t[1] * s)
    for s in (26, 34, 42, 50):
        x, z = at(SEA[2] - 4.5, s)
        put("port_quay_a", "DECORATION", x, z, YAW_SEA, -0.75)
    for s in (30, 40, 50):
        x, z = at(SEA[2] - 13.0, s)
        put("store_warehouse_tonya", "DECORATION", x, z, YAW_SEA)
    x, z = at(SEA[2] - 7, 18)
    put("port_lighthouse_a", "LANTERN", x, z, YAW_SEA)
    x, z = at(SEA[2] + 4, 40)
    put("ship_sengoku_a", "DECORATION", x, z, YAW_SEA, -0.75)
    for s in (28, 36, 44):
        x, z = at(SEA[2] - 6.5, s)
        put("port_bollard_a", "DECORATION", x, z, YAW_SEA)
    # the beach beside the port
    for o, s, model in ((SEA[2] - 10, 2, "store_beach_stall_lv2"), (SEA[2] - 7, 6, "beach_parasol_a"),
                        (SEA[2] - 7.5, 10, "beach_parasol_a"), (SEA[2] - 6, 13, "beach_driftwood_a")):
        x, z = at(o, s)
        put(model, "DECORATION", x, z, YAW_SEA)
    # the river street's canal: railings, lanterns, benches, the moored rowboat (as before)
    for x in (-39.0, -37.0, -35.0, -33.0, -31.0, -29.0, -27.0, -25.0, -11.0, -9.0, -7.0, -5.0, -3.0, 3.0, 5.0, 7.0, 9.0, 11.0,
              13.0, 23.0, 25.0, 27.0, 29.0, 31.0, 33.0, 35.0, 37.0, 39.0):
        put("river_railing_a", "RAILING", x, 5.72, 0)
    for x in (-50, -30, -2.4, 2.4, 30, 50):
        put("prop_andon_a", "LANTERN", x, 5.3, 0)
    for x in (-20, 32, 46):
        put("bench_wood_a", "BENCH", x, 5.15, 0)
    put("water_mooring_post_a", "DECORATION", 1.7, 5.95, 0)
    put("boat_rowboat_a", "DECORATION", 1.2, 7.1, 8.0, -0.73)
    put(M + "prop_toro_a.glb", "LANTERN", -11.6, 1.2, 0)
    put(M + "prop_toro_a.glb", "LANTERN", -13.4, 1.2, 0)
    # street lanterns along the avenues and cross streets
    for z in range(-84, 0, 12):
        put("town_lantern_post", "LANTERN", -41.5, z, 0)
        put("town_lantern_post", "LANTERN", 41.5, z, 0)
    for x in range(-52, 56, 12):
        put("town_lantern_post", "LANTERN", x, -17.6, 0)
        put("town_lantern_post", "LANTERN", x, -85.6, 0)
    # gardens behind the river street's houses
    for x in range(-52, 54, 9):
        if -12 < x < 12:
            continue
        put(M + "tree_keyaki_a.glb" if x % 2 else "tree_sakura_a", "TREE", x + RNG.uniform(-1, 1), -8.8 + RNG.uniform(-0.6, 0.6),
            RNG.uniform(0, 360))
    # the far bank of the river street's canal: trees and a few houses facing the water
    row_x(-52, 52, 20.5, 180, [(17, 23)], spacing=7.5)


def walk_network():
    """Points along every street's middle and round the promenade, linked in order; near points merged."""
    lines = [
        [(x, 4.0) for x in range(-56, 57, 8)],
        [(x, -20.0) for x in range(-56, 57, 8)],
        [(x, -88.0) for x in range(-56, 57, 8)],
        [(-44.0, z) for z in range(4, -89, -8)] + [(-44.0, -88.0)],
        [(44.0, z) for z in range(4, -89, -8)] + [(44.0, -88.0)],
        [(-44.0, -50.0), (-36.0, -50.0), (-29.5, -50.0)],
        [(44.0, -50.0), (36.0, -50.0), (29.5, -50.0)],
        [(0.0, -20.0), (0.0, -25.5)],
        [(0.0, -74.5), (0.0, -81.0), (0.0, -88.0)],
        [(0.0, -88.0), (0.0, -96.0), (0.0, -105.0), (0.0, -113.0), (0.0, -124.0), (0.0, -134.0)],
        [(44.0, -48.0), (54.0, -48.0), (62.0, -48.0), (70.0, -48.0), (80.0, -48.0)],
        [(-44.0, -48.0), (-54.0, -48.0), (-62.0, -48.0), (-72.0, -48.0)],
        [(20.0, 4.0), (20.0, 16.0)],
        [(x, 16.0) for x in range(-48, 57, 8)],
    ]
    ring = ellipse(0, -50, 29.5, 24.5, 26)
    lines.append(ring + [ring[0]])
    points, links = [], []

    def index(p):
        for i, q in enumerate(points):
            if math.dist(p, q) < 1.5:
                return i
        points.append(p)
        return len(points) - 1
    for line in lines:
        prev = None
        for p in line:
            i = index(p)
            if prev is not None and prev != i:
                links.append((prev, i))
            prev = i
    return points, links


def write_layout():
    plan()
    points, links = walk_network()
    paths = []
    for sid, *_ in STORES:
        for lv in range(1, 5):
            paths.append(f"{W}store_{sid}_lv{lv}.glb")
    for p in pieces:
        if p[0] not in paths:
            paths.append(p[0])
    ext = {p: f"{i + 1}_m" for i, p in enumerate(paths)}
    kinds = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5}
    lines = [f'[gd_resource type="Resource" script_class="PlaceLayout" load_steps={len(paths) + 4 + len(STORES) + len(pieces)} format=3]', ""]
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/building_slot.gd" id="s_store"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]')
    for p in paths:
        lines.append(f'[ext_resource type="PackedScene" path="{p}" id="{ext[p]}"]')
    lines.append("")
    for sid, name, x, z, lv in STORES:
        levels = ", ".join(f'ExtResource("{ext[f"{W}store_{sid}_lv{n}.glb"]}")' for n in range(1, 5))
        lines += [f'[sub_resource type="Resource" id="store_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  f'display_name = "{name}"', f'levels = Array[PackedScene]([{levels}])', f"level = {lv}",
                  f"position = Vector3({x}, 0, {z})", "yaw_degrees = 0.0", ""]
    for i, (path, kind, x, z, yaw, y) in enumerate(pieces):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {kinds[kind]}", f"position = Vector3({x}, {y}, {z})", f"yaw_degrees = {yaw}", ""]
    stores = ", ".join(f'SubResource("store_{s[0]}")' for s in STORES)
    plist = ", ".join(f'SubResource("piece_{i}")' for i in range(len(pieces)))
    streets = ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in STREETS)
    pts = ", ".join(f"{x:.2f}, {z:.2f}" for x, z in points)
    lks = ", ".join(f"{a}, {b}" for a, b in links)
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'buildings = Array[ExtResource("s_store")]([{stores}])',
              f'pieces = Array[ExtResource("s_piece")]([{plist}])', "street = Rect2(-14.5, 2.9, 30, 3)", "walk_z = 4.1",
              "gate_point = Vector3(-15.5, 0, 4.0)", "camera_start = Vector3(-1.0, 0, 2.4)",
              "no_grass = Array[Rect2]([Rect2(-58, -100, 116, 106), Rect2(-26, -152, 52, 38), Rect2(70, -66, 32, 36)])",
              f"streets = Array[Rect2]([{streets}])", f"plaza = Vector4({PLAZA[0]}, {PLAZA[1]}, {PLAZA[2]}, {PLAZA[3]})",
              f"walk_points = PackedVector2Array({pts})", f"walk_links = PackedInt32Array({lks})", ""]
    open(os.path.join(ROOT, "data/market/market_base.tres"), "w").write("\n".join(lines))
    print(len(pieces), "pieces,", len(points), "walk points,", len(links), "links")


write_terrain()
write_layout()
