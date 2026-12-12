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

# --- the land (compact: the owner, 7 Dec: "the market map that big is not needed") --------------------------------
RING_C = (0.0, -26.6)        # the ring canal: a rounded rectangle round the town
RING_H = (39.0, 35.85)       # half sizes (its south side is the river street's canal at z = 9.25)
RING_R = 9.0
CANAL_W = 5.2                # half width of the cut (polish-02 #37: wider)
# polish-02 #37: where the canal stays straight (the bridges' crossings and the stone quay by the river street)
PINS = [(-39.0, -26.0), (-40.0, -10.0), (18.0, -63.0), (22.0, 10.0), (0.0, 9.25)]
PIN_R = [10.0, 10.0, 10.0, 9.0, 14.0]
# polish-03 #3 (the owner: "the bridge must cross the river fully, bank to bank"): at the four crossings the canal's
# line runs through the bridge's middle (PINS[:4], on the market grid's lines: an odd-length bridge's middle cell, an
# even one's middle edge) and it narrows to NARROW_W, so a 4- or 5-cell bridge stands with both ends on the banks
BRIDGE_PINS = 4
NARROW_W = 3.0              # (its carve half width there: about 4.6 m of open water)
NARROW_R = 9.0
MEANDER = 5.0               # how far it bends out between them (m)
LAKE = (0.0, -27.5, 13.0, 10.0)
SEA = (0.6, 0.8, 62.0, 10.0)
YAW_SEA = math.degrees(math.atan2(SEA[0], SEA[1]))  # facing the sea
# polish-04 #25 (the market about 2×: the old town and five plots in the lake's valley, west and east): their flats,
# and the mountains moved out of their way (the north ones where they were)
FLATS = [(-37, -58, 74, 61), (-22, -98, 56, 32), (44, -40, 24, 26), (44, 12, 32, 28), (-40, 13.5, 80, 6),
         (-102, -90, 58, 42), (-102, -44, 58, 48), (-102, 8, 56, 30), (78, -86, 48, 42), (78, -40, 48, 40)]
MOUNTAINS = [(-30, -150, 55, 55), (30, -165, 60, 70), (150, -150, 45, 46), (-160, -125, 45, 42), (-165, -20, 45, 34),
             (-150, 70, 35, 20), (172, -62, 45, 40), (178, 0, 40, 28), (-50, 62, 30, 10), (-12, -110, 22, 8)]


def ring_points():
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


def meander(pts):
    """The ring resampled every 2 m and bent outward in long natural curves (never into the town), straight where a
    bridge crosses or the quay stands."""
    cx, cz = RING_C
    out, s = [], 0.0
    for i in range(len(pts) - 1):
        (ax, az), (bx, bz) = pts[i], pts[i + 1]
        seg = math.hypot(bx - ax, bz - az)
        n = max(1, int(seg / 2.0))
        tx, tz = (bx - ax) / max(seg, 1e-6), (bz - az) / max(seg, 1e-6)
        for k in range(n):
            u = k / n
            x, z = ax + (bx - ax) * u, az + (bz - az) * u
            nx, nz = tz, -tx
            if (x - cx) * nx + (z - cz) * nz < 0:
                nx, nz = -nx, -nz
            pin = 1.0
            pinned = 1.0  # (where a pinned stretch runs: through its bridge's middle, else 1 m out)
            for k_, ((px, pz), r) in enumerate(zip(PINS, PIN_R)):
                d = math.hypot(x - px, z - pz)
                w_ = max(0.0, min(1.0, (d - r) / 8.0))
                if w_ < pin:
                    pin = w_
                    pinned = ((px - x) * nx + (pz - z) * nz) if k_ < BRIDGE_PINS else 1.0
            pin = pin * pin * (3 - 2 * pin)
            b = 0.5 + 0.5 * math.sin((s + seg * u) / 9.0 + 0.7) * math.sin((s + seg * u) / 23.0 + 2.1)
            off = pinned + (1.0 + MEANDER * b - pinned) * pin  # (1 m out everywhere: wider, the town's edge where it was)
            out.append((x + nx * off, z + nz * off))
        s += seg
    out.append(out[0])
    return out


def write_terrain():
    ring = meander(ring_points())
    rivers = [ring, [(-170, -135), (-95, -92), (-52, -62), (-39, -50)], [(37, 1), (50, 0), (64, 2), (84, 8), (102, 10)]]
    widths = [CANAL_W, 4.8, 6.0]
    pv = lambda pts: "PackedVector2Array(" + ", ".join(f"{x:.2f}, {z:.2f}" for x, z in pts) + ")"
    text = f'''[gd_resource type="Resource" script_class="WorldTerrain" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/world/terrain/world_terrain.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
size = Vector2(380, 340)
centre = Vector2(10, -25)
step = 2.0
flats = Array[Rect2]([{", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in FLATS)}])
flat_margin = 8.0
hills = 2.4
mountains = Array[Vector4]([{", ".join(f"Vector4({a}, {b}, {c}, {d})" for a, b, c, d in MOUNTAINS)}])
lakes = Array[Vector4]([Vector4({LAKE[0]}, {LAKE[1]}, {LAKE[2]}, {LAKE[3]})])
lake_depth = -3.5
rivers = Array[PackedVector2Array]([{", ".join(pv(r) for r in rivers)}])
river_widths = PackedFloat32Array({", ".join(str(w) for w in widths)})
river_depth = -2.4
river_bank_noise = 0.34
river_width_noise = 0.3
narrows = Array[Vector4]([{", ".join(f"Vector4({x}, {z}, {NARROW_W}, {NARROW_R})" for x, z in PINS[:BRIDGE_PINS])}])
sea = Vector4({SEA[0]}, {SEA[1]}, {SEA[2]}, {SEA[3]})
sea_depth = -10.0
seed = 7
'''
    open(os.path.join(ROOT, "data/terrain/market_world.tres"), "w").write(text)


# --- the town ------------------------------------------------------------------------------------------------------
MVP = [("vegetable", "Vegetable store", -6.5, 0.0, 2), ("sweets", "Sweets store", 0.0, 0.0, 3), ("tea", "Tea store", 6.5, 0.0, 4)]
STREETS = [(-33, -56, 66, 61), (-30, 1.8, 60, 4.2), (-36, -57, 3.6, 60), (32.4, -57, 3.6, 60), (-34, -57.5, 68, 3.6), (-40, 14.5, 80, 3.5),
           (-2, -8, 4, 8), (14, -62, 4, 8), (34, -29, 12, 4), (-46, -29, 12, 4), (46, -29, 18, 4), (14, -96, 4, 34),
           (40, 16, 36, 20)]
# their paving: 0 earth, 1 stone flagstones, 2 brick, 3 cobbles (the river street and the temple path in stone, the
# canal walkways in brick, the lanes in cobbles, the port in stone; the town's ground earth)
STREET_KINDS = [0, 1, 2, 2, 2, 0, 3, 3, 3, 3, 0, 1, 1]
PLAZA_KIND = 1
PLAZA = (0.0, -27.5, 17.0, 14.0)
HOUSES = ["town_machiya_a", "town_machiya_b", "town_machiya_c", "town_machiya_d"]
# businesses: the lake side (food, restaurants: where people sit and eat by the water) and the canal side (shops, crafts)
LAKE_SIDE = ["town_noodle_shop", "stall_yakitori", "town_dango_shop", "stall_takoyaki", "town_izakaya", "stall_sushi",
             "stall_taiyaki", "stall_oden", "stall_goldfish", "stall_sake"]
CANAL_SIDE = ["store_umbrella", "stall_masks", "store_lantern", "stall_flowers", "store_charm", "stall_pottery",
              "store_fishmonger", "stall_fans_kites", "store_tofu", "stall_fortune"]
NAMES = {}
pieces = []
slots = []


def exists(path):
    return os.path.exists(os.path.join(ROOT, path.replace("res://", "")))


def put(model, kind, x, z, yaw, y=0.0):
    path = model if model.startswith("res://") else W + model + ".glb"
    if exists(path):
        pieces.append((path, kind, round(x, 2), round(z, 2), round(yaw, 1), y))
        return True
    return False


def levels_of(base):
    """A business's level models (lv1..lv3, or its one model), the ones built so far."""
    found = [W + f"{base}_lv{n}.glb" for n in (1, 2, 3, 4) if exists(W + f"{base}_lv{n}.glb")]
    if not found and exists(W + base + ".glb"):
        found = [W + base + ".glb"]
    return found


def business(base, x, z, yaw):
    """An upgradable business at a spot (a BuildingSlot), or a townhouse if none of its models is built yet."""
    levels = levels_of(base)
    if not levels:
        put(RNG.choice(HOUSES), "DECORATION", x, z, yaw)
        return
    slots.append((f"{base}_{len(slots)}", base, levels, RNG.randint(1, len(levels)), round(x, 2), round(z, 2), round(yaw, 1)))


def facing(fx, fz, tx, tz):
    """The yaw that turns a model's front (+z) toward a point."""
    return math.degrees(math.atan2(tx - fx, tz - fz))


def ellipse_at(cx, cz, rx, rz, a):
    return cx + math.cos(a) * rx, cz + math.sin(a) * rz


def plan():
    lx, lz = LAKE[0], LAKE[1]
    # the river street: the gate, the MVP stores, shops and homes along it, facing the river
    put("hero_market_gate", "GATE", -12.5, 3.65, 90)
    i = 0
    for x in (-28, -23.3, -18.6, 11.5, 16.2, 20.9, 25.6):
        if i % 2 == 0:
            business(CANAL_SIDE[(i // 2) % len(CANAL_SIDE)], x, -2.0, 0)
        else:
            put(RNG.choice(HOUSES), "DECORATION", x, -2.4, 0)
        i += 1
    # round the lake: restaurants and food stalls facing the water; the town hall on the north shore looking across
    # it; gaps where the lanes come in (south, east, west)
    put("town_hall", "DECORATION", 0, -46.5, 0)
    n, k = 18, 0
    for j in range(n):
        a = 2 * math.pi * j / n
        deg = math.degrees(a) % 360
        if abs(deg - 90) < 14 or deg < 10 or deg > 350 or abs(deg - 180) < 10 or abs(deg - 270) < 36:
            continue  # (the south lane, the east and west lanes, the town hall)
        x, z = ellipse_at(lx, lz, 20.5, 17.0, a)
        if abs(deg - 225) < 8:
            put("temple_small_hall", "DECORATION", x, z, facing(x, z, lx, lz))
        elif abs(deg - 315) < 8:
            put("shrine_inari", "DECORATION", x, z, facing(x, z, lx, lz))
        else:
            business(LAKE_SIDE[k % len(LAKE_SIDE)], x, z, facing(x, z, lx, lz))
            k += 1
    # along the ring canal's west, east and north walkways: shops facing the water
    k = 0
    for z in (-7.0, -13.6, -20.2, -34.8, -41.4, -48.0):
        business(CANAL_SIDE[k % len(CANAL_SIDE)], -28.5, z, -90)
        business(CANAL_SIDE[(k + 5) % len(CANAL_SIDE)], 28.5, z, 90)
        k += 1
    for x in (-25.0, -18.4, 24.6):
        business((LAKE_SIDE + CANAL_SIDE)[k % 20], x, -52.6, 180)
        k += 1
    # the four corner squares between the alleys: the fire tower, wells, the notice board, a rest pavilion
    put("town_fire_tower", "DECORATION", -26.5, -54.0, 45)
    put("town_well_plaza", "DECORATION", -24.0, -7.5, 0)
    put("town_tea_pavilion", "DECORATION", 24.5, -8.0, -30)
    put("town_notice_board", "DECORATION", 25.0, -45.0, -135)
    put("town_well_plaza", "DECORATION", 9.0, -52.0, 180)
    # the promenade: lanterns, benches and trees by the water; food carts; the lake's own landmarks
    for j in range(18):
        x, z = ellipse_at(lx, lz, 15.2, 12.2, 2 * math.pi * j / 18 + 0.17)
        put("town_lantern_post", "LANTERN", x, z, 0)
    for j in range(10):
        a = 2 * math.pi * j / 10 + 0.4
        x, z = ellipse_at(lx, lz, 15.0, 12.0, a)
        if j % 2 == 0:  # (facing the promenade and the stalls: sitting down never steps toward the water)
            put("bench_wood_a", "BENCH", x, z, (facing(x, z, lx, lz) + 180) % 360)
        else:
            put(M + "nature_willow_a.glb" if j % 4 == 1 else "tree_sakura_a", "TREE", x, z, RNG.uniform(0, 360))
    put("town_yatai_noodle", "DECORATION", -9.5, -14.2, 160)
    put("town_yatai_grill", "DECORATION", 9.5, -14.6, 200)
    put("bench_felt_a", "BENCH", 4.0, -14.0, 180)
    put("hero_water_torii", "DECORATION", 4.5, -20.5, 0, -0.75)
    put("hero_islet_shrine", "DECORATION", -4.0, -31.0, 20, -0.75)
    put("hero_tea_house_stilts", "DECORATION", 9.0, -34.0, -60, -0.75)
    put("pier_straight_a", "DECORATION", -9.5, -21.5, 50, -0.75)
    # bridges over the ring canal: the red arched one to the south, stone ones east, west and north
    put("hero_arched_bridge", "DECORATION", 20, 9.25, 90)
    put("town_stone_bridge", "DECORATION", 39, -27, 0)
    put("town_stone_bridge", "DECORATION", -39, -27, 0)
    put("town_stone_bridge", "DECORATION", 16, -62.5, 90)
    # the temple across the north bridge (polish-04 #26: the gate, its lanterns and the hall on the bridge's middle line,
    # x 18: the bridge stands on cells 40–41)
    put("temple_gate", "DECORATION", 18, -71, 0)
    for z in (-75, -79):
        put("shrine_stone_lanterns", "LANTERN", 18, z, 0)
    put("temple_main_hall", "DECORATION", 18, -89, 0)
    put("hero_pagoda_a", "DECORATION", 31, -82, 0)
    put("temple_bell_tower_a", "DECORATION", 1, -79, 0)
    for x, z in ((-6, -72), (-10, -90), (36, -70), (30, -95)):
        put("tree_pine_a", "TREE", x, z, RNG.uniform(0, 360))
    put("tree_sakura_a", "TREE", 7, -70, 0)
    put("tree_sakura_a", "TREE", 25, -70, 0)
    # the shrine across the east bridge
    put("shrine_torii_path_a", "DECORATION", 49, -27, -90)
    put("shrine_stone_lanterns", "LANTERN", 54, -27, -90)
    put("shrine_komainu_pair", "DECORATION", 56.5, -27, -90)
    put("shrine_haiden", "DECORATION", 62, -27, -90)
    for x, z in ((57, -19), (63, -36), (50, -36)):
        put("tree_pine_a", "TREE", x, z, RNG.uniform(0, 360))
    put("nature_bamboo_a", "TREE", 66, -18, 0)
    # the port on the coast just south-east: quay, warehouses, the lighthouse, the ship
    nx_, nz_ = SEA[0], SEA[1]
    at = lambda o, s: (nx_ * o + nz_ * s, nz_ * o - nx_ * s)
    for s in (20, 28, 44):
        x, z = at(SEA[2] - 4.5, s)
        put("port_quay_a", "DECORATION", x, z, YAW_SEA, -0.75)
    for s in (22, 30, 40):
        x, z = at(SEA[2] - 13.0, s)
        put("store_warehouse_tonya", "DECORATION", x, z, YAW_SEA)
    x, z = at(SEA[2] - 6, 50)
    put("port_lighthouse_a", "LANTERN", x, z, YAW_SEA)
    x, z = at(SEA[2] + 5, 26)
    put("ship_sengoku_a", "DECORATION", x, z, YAW_SEA, -0.75)
    for s in (18, 26):
        x, z = at(SEA[2] - 6.5, s)
        put("port_bollard_a", "DECORATION", x, z, YAW_SEA)
    for o, s, model in ((SEA[2] - 9, 2, "store_beach_stall_lv2"), (SEA[2] - 6, 7, "beach_parasol_a"),
                        (SEA[2] - 6.5, 11, "beach_parasol_a"), (SEA[2] - 5, 14, "beach_driftwood_a")):
        x, z = at(o, s)
        put(model, "DECORATION", x, z, YAW_SEA)
    # the river street's canal: railings, lanterns, benches, the moored rowboat
    for x in (-27.0, -25.0, -23.0, -21.0, -11.0, -9.0, -7.0, -5.0, -3.0, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0, 25.0, 27.0):
        put("river_railing_a", "RAILING", x, 5.72, 0)
    for x in (-18, -2.4, 2.4, 16):
        put("prop_andon_a", "LANTERN", x, 5.3, 0)
    put("bench_wood_a", "BENCH", -15.5, 5.15, 0)
    put("water_mooring_post_a", "DECORATION", 1.7, 5.95, 0)
    put("boat_rowboat_a", "DECORATION", 1.2, 7.1, 8.0, -0.73)
    put(M + "prop_toro_a.glb", "LANTERN", -11.6, 1.2, 0)
    put(M + "prop_toro_a.glb", "LANTERN", -13.4, 1.2, 0)
    # lanterns along the canal walkways
    for z in range(-50, -4, 8):
        put("town_lantern_post", "LANTERN", -33.6, z, 0)
        put("town_lantern_post", "LANTERN", 33.6, z, 0)
    for x in range(-28, 30, 8):
        put("town_lantern_post", "LANTERN", x, -57.0, 0)
    # the far bank across the river street's canal: houses facing the water, trees
    x = -34.0
    while x <= 34:
        if not 15 < x < 25:
            put(RNG.choice(HOUSES), "DECORATION", x, 20.3, 180)
        x += 6.4
    for x in (-38, 38):
        put(M + "tree_keyaki_a.glb", "TREE", x, 18, RNG.uniform(0, 360))
    put("tree_pine_a", "TREE", 36, -60, 0)
    put("nature_bamboo_a", "TREE", -36, -60, 0)
    decorate()


def decorate():
    """The town dressed (the owner, 7 Dec: "decorations, fences to separate the places, more trees, flowers"):
    lantern strings over the river street and the lanes, banners by the shops, flower beds and pots at the corners,
    fences round the temple and the shrine, hedges along the promenade's back, new trees, a koi pond, jizō by the
    bridges, a roadside shrine, a wind-chime stand, carts and barrels where goods are."""
    lx, lz = LAKE[0], LAKE[1]
    # lantern strings across the river street and over the south lane
    for x in (-24, -15, 3.5, 13, 22):
        put("lantern_string_a", "LANTERN", x, 4.0, 0)
    put("lantern_string_a", "LANTERN", 0, -6.0, 90)
    # banners by the river street's shops, in turn red, indigo, white
    for i, x in enumerate((-26, -20.5, -9.6, 9.6, 14.2, 18.8, 27.6)):
        put("nobori_banner_" + "abc"[i % 3], "DECORATION", x, 1.2, 0)
    # flowers and pots at the corners of the alleys and by the promenade's lanes
    for x, z, m in ((-22.5, -10.5, "flowerbed_a"), (22.5, -10.5, "flowerbed_b"), (-23.5, -44.5, "flowerbed_b"),
                    (21.0, -41.0, "flowerbed_a"), (-3.5, -14.5, "pot_cluster_a"), (3.5, -14.2, "pot_cluster_a"),
                    (-16, -27.5, "planter_wood_a"), (16, -27.5, "planter_wood_a"), (-30.8, -24.0, "hydrangea_bush_a"),
                    (30.8, -24.0, "azalea_bush_a"), (-30.8, -31.0, "azalea_bush_a"), (30.8, -31.0, "hydrangea_bush_a")):
        put(m, "DECORATION", x, z, RNG.uniform(-20, 20))
    # new trees in the gaps: maples, ginkgo, plum, small round street trees
    for x, z, m in ((-30.5, -2.5, "tree_maple_a"), (30.5, -2.5, "tree_ginkgo_a"), (-31, -52, "tree_plum_a"),
                    (31, -52, "tree_maple_a"), (-9, -52, "tree_small_round_a"), (26, -36, "tree_small_round_a"),
                    (-26, -18, "tree_small_round_a"), (12, -55, "tree_persimmon_a")):
        put(m, "TREE", x, z, RNG.uniform(0, 360))
    # the koi pond and a stone basin in the north-east square, a wind-chime stand and benches
    put("koi_pond_a", "DECORATION", 22.5, -47.5, 0)
    put("tsukubai_a", "DECORATION", 26.0, -49.5, -30)
    put("wind_chime_stand_a", "DECORATION", -22.0, -45.5, 45)
    put("bench_stone_a", "BENCH", 20.0, -44.0, 200)
    put("bench_shogi_red_a", "BENCH", -14.5, -13.6, 170)
    # carts and goods by the canal shops and the port
    put("handcart_a", "DECORATION", -33.0, -30.5, 90)
    put("barrel_pile_a", "DECORATION", 33.0, -31.5, -90)
    put("crate_pile_a", "DECORATION", 33.0, -23.5, -90)
    put("rain_barrel_a", "DECORATION", -30.0, -9.5, 0)
    put("maneki_signboard_a", "DECORATION", -4.2, 1.4, 0)
    put("maneki_signboard_a", "DECORATION", 4.8, 1.4, 0)
    # jizō by the bridges, a roadside shrine, stone lanterns at the lanes
    put("jizo_statue_a", "DECORATION", 36.0, -31.0, -90)
    put("jizo_statue_a", "DECORATION", -36.0, -23.0, 90)
    put("jizo_statue_a", "DECORATION", 13.0, -58.0, 180)
    put("shrine_mini_a", "DECORATION", 24.0, 1.2, 0)
    for x, z in ((-2.5, -9.5), (2.5, -9.5), (13.5, -57.5), (18.5, -57.5)):
        put("stone_lantern_small_a", "LANTERN", x, z, 0)
    # fences: a stone wall round the temple's terrace, bamboo round the shrine, a plaster wall behind the town hall
    for x in range(-12, 13, 2):
        if not 13 <= x + 16 <= 19:
            pass
    for x in (-6, -4, -2, 0, 2, 4, 6, 8, 10):
        put("fence_stone_wall_a", "DECORATION", 16 + x * 1.0 - 2, -65.5, 0) if abs(x) > 1 else None
    for z in (-68, -72, -76, -80, -84, -88, -92):
        put("fence_stone_wall_a", "DECORATION", 1.0, z, 90)
        put("fence_stone_wall_a", "DECORATION", 38.0, z, 90)
    for x in (50, 54, 58, 62, 66):
        put("fence_bamboo_a", "DECORATION", x, -20.0, 0)
        put("fence_bamboo_a", "DECORATION", x, -34.0, 0)
    for x in (-6, -4, -2, 0, 2, 4, 6):
        put("fence_plaster_wall_a", "DECORATION", x, -53.8, 0)
    # hedges along the backs of the lake-side stalls' lanes
    for x in (-8, -6, 6, 8):
        put("hedge_box_a", "DECORATION", x, -8.6, 0)
    # the far bank: a few tiles of stone where the south bridge lands, flowers
    for x in (18.0, 20.0, 22.0):
        put("tile_stone_a", "DECORATION", x, 15.5, 0)
    put("flowerbed_a", "DECORATION", 25.5, 16.5, 0)
    put("grass_tall_a", "DECORATION", 14.5, 13.8, 0)
    put("lotus_patch_a", "DECORATION", -9.0, -33.5, 0, -0.75)
    put("lotus_patch_a", "DECORATION", 7.5, -21.8, 40, -0.75)


def walk_network():
    """Points along every walk (the river street, the promenade, the alley ring, the canal walkways, the lanes, the
    bridges and the paths beyond), linked in order; near points merged."""
    lx, lz = LAKE[0], LAKE[1]
    ring = lambda rx, rz, n: [ellipse_at(lx, lz, rx, rz, 2 * math.pi * j / n) for j in range(n)] + \
        [ellipse_at(lx, lz, rx, rz, 0.0)]
    lines = [
        [(x, 4.0) for x in range(-30, 31, 6)],
        ring(16.2, 13.2, 24),  # (on the dry promenade: the lake's shore slopes in from about 14 x 11)
        [(-30.0, 4.0)] + [(-34.2, z) for z in range(-4, -56, -8)] + [(-34.2, -55.6)],  # (inside the canal's corner)
        [(30.0, 4.0)] + [(34.2, z) for z in range(-4, -56, -8)] + [(34.2, -55.6)],
        [(x, -55.6) for x in range(-34, 35, 6)] + [(34.2, -55.6)],
        [(3.25, 4.0), (3.25, -3.5), (1.5, -8.0), (0.0, -12.0), (0.0, -15.6)],  # (between the sweets and tea stores)
        [(15.0, -27.5), (24.5, -27.5), (34.2, -27.5), (39.0, -27.5), (45.0, -27.5), (52.0, -27.5)],
        [(-15.0, -27.5), (-24.5, -27.5), (-34.2, -27.5), (-39.0, -27.5), (-46.0, -27.5)],
        [(16.0, -47.0), (16.0, -55.6), (16.0, -62.5), (16.0, -69.0), (16.0, -78.0)],
        [(20.0, 4.0), (20.0, 16.0)],
        [(x, 16.0) for x in range(-36, 37, 8)],
    ]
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
    for sid, *_ in MVP:
        for lv in range(1, 5):
            paths.append(f"{W}store_{sid}_lv{lv}.glb")
    for _, _, levels, *_ in slots:
        for p in levels:
            if p not in paths:
                paths.append(p)
    for p in pieces:
        if p[0] not in paths:
            paths.append(p[0])
    ext = {p: f"{i + 1}_m" for i, p in enumerate(paths)}
    kinds = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5}
    lines = [f'[gd_resource type="Resource" script_class="PlaceLayout" load_steps={len(paths) + 4 + len(MVP) + len(slots) + len(pieces)} format=3]', ""]
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/building_slot.gd" id="s_store"]')
    lines.append('[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]')
    for p in paths:
        lines.append(f'[ext_resource type="PackedScene" path="{p}" id="{ext[p]}"]')
    lines.append("")
    for sid, name, x, z, lv in MVP:
        levels = ", ".join(f'ExtResource("{ext[f"{W}store_{sid}_lv{n}.glb"]}")' for n in range(1, 5))
        lines += [f'[sub_resource type="Resource" id="store_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  f'display_name = "{name}"', f'levels = Array[PackedScene]([{levels}])', f"level = {lv}",
                  f"position = Vector3({x}, 0, {z})", "yaw_degrees = 0.0", ""]
    for sid, base, levels, lv, x, z, yaw in slots:
        lvs = ", ".join(f'ExtResource("{ext[p]}")' for p in levels)
        lines += [f'[sub_resource type="Resource" id="slot_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  'display_name = ""', f'levels = Array[PackedScene]([{lvs}])', f"level = {lv}",
                  f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}", "in_menu = false",
                  "buy_distance = Array[float]([1.5, 1.8, 2.1, 2.3])", "level_forward = Array[float]([0.0, 0.0, 0.0, 0.0])", ""]
    for i, (path, kind, x, z, yaw, y) in enumerate(pieces):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {kinds[kind]}", f"position = Vector3({x}, {y}, {z})", f"yaw_degrees = {yaw}", ""]
    stores = ", ".join([f'SubResource("store_{s[0]}")' for s in MVP] + [f'SubResource("slot_{s[0]}")' for s in slots])
    plist = ", ".join(f'SubResource("piece_{i}")' for i in range(len(pieces)))
    streets = ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in STREETS)
    pts = ", ".join(f"{x:.2f}, {z:.2f}" for x, z in points)
    lks = ", ".join(f"{a}, {b}" for a, b in links)
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'buildings = Array[ExtResource("s_store")]([{stores}])',
              f'pieces = Array[ExtResource("s_piece")]([{plist}])', "street = Rect2(-14.5, 2.9, 30, 3)", "walk_z = 4.1",
              "gate_point = Vector3(-15.5, 0, 4.0)", "camera_start = Vector3(-1.0, 0, 2.4)",
              "no_grass = Array[Rect2]([Rect2(-37, -58, 74, 61), Rect2(-22, -98, 56, 32), Rect2(44, -40, 24, 26)])",
              f"streets = Array[Rect2]([{streets}])", f"plaza = Vector4({PLAZA[0]}, {PLAZA[1]}, {PLAZA[2]}, {PLAZA[3]})",
              f"street_kinds = PackedInt32Array({', '.join(str(k_) for k_ in STREET_KINDS)})", f"plaza_kind = {PLAZA_KIND}",
              f"walk_points = PackedVector2Array({pts})", f"walk_links = PackedInt32Array({lks})", ""]
    open(os.path.join(ROOT, "data/market/market_base.tres"), "w").write("\n".join(lines))
    print(len(slots), "businesses,", len(pieces), "pieces,", len(points), "walk points,", len(links), "links")


write_terrain()
# (the layout is now tools/data/market_map.py: the market is built from scratch, D75; this script keeps the land)
