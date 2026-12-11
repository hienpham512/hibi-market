#!/usr/bin/env python3
"""Writes the farm (docs/game-flow.md section 3: "the farm too small: make it like Hibi Town's farm", the owner, 7 Dec):
data/farm/farm_base.tres (its layout), data/terrain/farm_world.tres (its land) and data/camera/farm_base_camera.tres.

A wide meadow in the hills, the stream coming down the waterfall at the back and running through it to the lake:
- west of the stream: the farmhouse, the well and the kura along the top, the orchard, one big field of 24 plots
  (12 open; 12 more bought as land in three blocks of 4, GameState.farm_land), the rice paddies by the stream;
- the south row: the three workshops;
- east of the stream (over the bridge): the chicken coop and the cow barn with their fenced paddocks (built at
  levels 2 and 4), the tea terrace;
- the paths (walk network) that the farm hands follow; the lane south-east toward the market.
Godot metres (x across, z toward the lake); everything faces +Z. Run again after editing the tables.

  python3 tools/data/farm_base_layout.py
"""
import math
import os

W = "res://assets/models/world/"
M = "res://assets/models/"
STREAM_X = 12.0

WORKSHOPS = [  # id, name, x, z, yaw, start level, models
    ("sweets_kitchen", "Sweets kitchen", -28.0, 11.0, 0.0, 1, [f"{W}ws_sweets_kitchen_lv{n}.glb" for n in (1, 2, 3)]),
    ("tea_roaster", "Tea roaster", -19.0, 11.0, 0.0, 1, [f"{W}ws_tea_roaster_lv{n}.glb" for n in (1, 2, 3)]),
    ("tofu_press", "Tofu press", -10.0, 11.0, 0.0, 1, [f"{W}ws_tofu_press_lv{n}.glb" for n in (1, 2, 3)]),
    ("grill", "Charcoal grill", -37.0, 11.0, 0.0, 1, [f"{W}ws_grill_lv{n}.glb" for n in (1, 2, 3)]),  # (built at level 3: D98)
    ("sushi_bench", "Sushi bench", 5.6, 11.0, 0.0, 1, [f"{W}ws_sushi_bench_lv{n}.glb" for n in (1, 2, 3)]),  # (level 6: D99)
    ("feed_mill", "Feed mill", -0.5, 11.0, 0.0, 1, [f"{W}ws_feed_mill_lv{n}.glb" for n in (1, 2, 3)]),  # (built at level 4: D97)
    ("noodle_stall", "Noodle stall", -22.0, 24.0, 180.0, 1, [f"{W}ws_noodle_stall_lv{n}.glb" for n in (1, 2, 3)]),  # (level 7: D101,
    ("smokehouse", "Smokehouse", -12.0, 24.0, 180.0, 1, [f"{W}ws_smokehouse_lv{n}.glb" for n in (1, 2, 3)]),  # level 9; facing the lane)
    ("chicken_coop", "Chicken coop", 22.0, -15.0, 0.0, 1, [W + "farm_chicken_coop.glb"]),
    ("cow_barn", "Cow barn", 25.0, 3.0, 0.0, 1, [W + "farm_cow_barn.glb"]),
    ("farm_store", "Farm store", 27.0, 15.6, 0.0, 1, [W + "store_vegetable_lv1.glb"]),  # Tama's (game-flow v3 section 7)
    ("fish_pond", "Fish pond", 3.0, 25.0, 0.0, 1, [W + "farm_fish_pond.glb"]),  # (D127: Hibi Town's fish pond, south-east of the field)
]
# D135, like Hibi Town's field: 10 columns x 5 rows of small plots (50), opened column by column from the west (13 at
# first, then land in pieces of 6, 6, 5, 10, 10). The first 24 keep their old places in the piece list (saves use them),
# the other 26 come last.
FIELD_COLS = [round(-30.5 + c * 1.42, 2) for c in range(10)]  # (D154: small 1.2 m plots, one plant filling each)
FIELD_ROWS = [round(-7.6 + r * 1.42, 2) for r in range(5)]
PLOT = M + "field_plot_small.glb"
FIELD_CELLS = [(cx, rz) for cx in FIELD_COLS for rz in FIELD_ROWS]  # (column by column: the opening order)
PADDIES = [(5.05, -4.15), (7.95, -4.15), (5.05, -2.25), (7.95, -2.25)]
MORE_PADDIES = [(5.05, -6.05), (7.95, -6.05), (5.05, -7.95), (7.95, -7.95)]
LAST_PADDIES = [(2.25, -2.25), (2.25, -4.15), (2.25, -6.05), (2.25, -7.95)]  # (polish-01 item 20: up to 12 in fixed places)  # (D228: bought two at a time)  # (D155: one block, bank to bank, not a column with gaps)
# D214 (the owner: "the ground of the cow and chicken is too large, make it close"): snug pens right in front of the
# coop and the barn, fenced with 1 m segments. The number of fence pieces is the same as the old big pens' (12 and 16)
# so every later piece keeps its index (saves use them). The old sizes still keep the countryside's greenery where it
# was (OLD_*), so those pieces stay the same too.
COOP_PEN = (20.0, -13.0, 4.0, 3.0)    # x, z, width, depth (the paddock in front of the coop)
BARN_PEN = (22.0, 5.5, 6.0, 3.0)
OLD_COOP_PEN = (17.5, -12.5, 9.0, 6.0)
OLD_BARN_PEN = (19.0, 6.5, 12.0, 7.0)

PIECES = [  # model, kind, x, z, yaw (degrees)
    (W + "farm_farmhouse.glb", "DECORATION", -17.0, -20.5, 0.0),
    (W + "farm_well.glb", "DECORATION", -10.5, -17.5, 0.0),
    (W + "farm_kura_storehouse.glb", "DECORATION", -4.0, -20.5, 0.0),
    (W + "farm_water_wheel.glb", "WHEEL", STREAM_X - 1.45, -13.0, 0.0),
    (W + "town_stone_bridge.glb", "DECORATION", STREAM_X, 4.0, 0.0),  # (the model is long along X: across the stream)
    (W + "farm_signpost.glb", "DECORATION", 30.0, 21.0, 20.0),
    (W + "bench_wood_a.glb", "BENCH", -12.0, -15.6, 180.0),
    (M + "prop_toro_a.glb", "LANTERN", -13.5, -16.5, 0.0),
    (W + "prop_andon_a.glb", "LANTERN", -6.0, 15.0, 0.0),
    (W + "farm_hay_bale.glb", "DECORATION", 23.0, 7.3, 20.0),    # (D214: inside the snug pens)
    (W + "farm_trough.glb", "DECORATION", 26.6, 7.4, 0.0),
    (W + "farm_trough.glb", "DECORATION", 20.8, -11.6, 90.0),
    (W + "farm_hay_bale.glb", "DECORATION", 31.5, -4.0, 70.0),
    (W + "pier_straight_a.glb", "DECORATION", STREAM_X + 2.2, -6.0, 90.0),   # (D127: the farm's fish come from its pond now;
    (W + "pier_straight_a.glb", "DECORATION", -6.0, 46.5, 0.0),              # the piers stay, as decoration, and keep their
    (W + "pier_straight_a.glb", "DECORATION", 9.0, 47.0, 0.0),               # places in the list: saves use the indices)
    (W + "farm_debris_a.glb", "GATHER", -36.0, 6.0, 30.0),      # gathering spots (D89): fallen wood, rocks, bamboo
    (W + "farm_debris_a.glb", "GATHER", 35.0, -20.0, 200.0),
    (W + "nature_rocks_a.glb", "GATHER", 16.0, -22.0, 0.0),
    (W + "nature_rocks_a.glb", "GATHER", -36.0, -10.0, 140.0),
    (W + "jizo_statue_a.glb", "DECORATION", 26.0, 20.5, 0.0),
    (W + "stone_lantern_small_a.glb", "LANTERN", 33.5, 20.5, 0.0),
    (W + "flowerbed_a.glb", "DECORATION", -20.5, -16.0, 0.0),
    (W + "flowerbed_b.glb", "DECORATION", -7.5, -16.0, 0.0),
    (W + "pot_cluster_a.glb", "DECORATION", -14.0, -17.0, 0.0),
    (W + "rain_barrel_a.glb", "DECORATION", -22.0, -19.5, 0.0),
    (W + "handcart_a.glb", "DECORATION", 3.5, 13.5, 0.0),
    (W + "hydrangea_bush_a.glb", "DECORATION", 9.0, -15.5, 0.0),
    (W + "crate_pile_a.glb", "DECORATION", -33.2, 14.2, 0.0),
    (W + "barrel_pile_a.glb", "DECORATION", -4.6, 13.2, 0.0),
]
# the orchard (west), trees round the edges, the bamboo grove at the back
for x, z in ((-35.0, -24.0), (-30.5, -24.5), (-26.0, -24.0), (-35.0, -18.5), (-30.5, -18.5), (-26.0, -18.8)):
    PIECES.append((W + "orchard_plot_a.glb", "ORCHARD", x, z, 0.0))  # the orchard terrace's plots (D89)
for x, z, m in ((-36, 18, "tree_sakura_a"),
                (-2, -25, "tree_maple_a"), (2, 18, "tree_small_round_a"), (36, -8, "tree_ginkgo_a"),
                (36, 14, "tree_pine_a"), (16, 18, "tree_sakura_a"), (8, -24, "tree_pine_a")):
    PIECES.append((W + m + ".glb", "TREE", float(x), float(z), x * 13.0))
for x in (-32.0, -26.0, -10.0, 4.0, 20.0, 28.0, 34.0):
    PIECES.append((W + "nature_bamboo_a.glb", "GATHER" if x in (-10.0, 20.0) else "TREE", x, -27.5, x * 10))
for x in (M + "tree_keyaki_a.glb",):
    PIECES += [(x, "TREE", -37.0, -4.0, 0.0), (x, "TREE", 37.0, 2.0, 120.0)]
for z in (-22.0, -19.6, -17.2):  # the tea terrace, east
    PIECES.append((W + "nature_tea_row_a.glb", "DECORATION", 31.0, z, 0.0))
# fences: bamboo round the big field; wooden paddocks round the animals
fx0, fx1 = FIELD_COLS[0] - 1.3, FIELD_COLS[-1] + 1.3
fz0, fz1 = FIELD_ROWS[0] - 1.2, FIELD_ROWS[-1] + 1.2
x = fx0 + 1.0
while x < fx1:
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", round(x, 2), fz0, 0.0))
    if abs(x - (fx0 + fx1) / 2) > 1.6:  # (a gap in the south fence: the way in)
        PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", round(x, 2), fz1, 0.0))
    x += 2.0
z = fz0 + 1.0
while z < fz1:
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", fx0, round(z, 2), 90.0))
    PIECES.append((W + "fence_bamboo_a.glb", "DECORATION", fx1, round(z, 2), 90.0))
    z += 2.0


def pen(x0, z0, w, d, seg=1.0):
    """A paddock of 1 m fence segments with a 2 m gate in the middle of its far side."""
    out = []
    fence = W + "fence_wood_short_a.glb"
    x = x0 + seg / 2
    while x < x0 + w:
        out.append((fence, "DECORATION", round(x, 2), z0, 0.0))
        if abs(x - (x0 + w / 2)) > seg:
            out.append((fence, "DECORATION", round(x, 2), z0 + d, 0.0))
        x += seg
    z = z0 + seg / 2
    while z < z0 + d:
        out.append((fence, "DECORATION", x0, round(z, 2), 90.0))
        out.append((fence, "DECORATION", x0 + w, round(z, 2), 90.0))
        z += seg
    return out


def old_pen(x0, z0, w, d):
    """The big paddocks before D214 (2 m segments): only so the countryside's greenery is laid out exactly as before."""
    out = []
    x = x0 + 1.0
    while x < x0 + w:
        out.append((W + "fence_wood_a.glb", "DECORATION", round(x, 2), z0, 0.0))
        if abs(x - (x0 + w / 2)) > 1.6:
            out.append((W + "fence_wood_a.glb", "DECORATION", round(x, 2), z0 + d, 0.0))
        x += 2.0
    z = z0 + 1.0
    while z < z0 + d:
        out.append((W + "fence_wood_a.glb", "DECORATION", x0, round(z, 2), 90.0))
        out.append((W + "fence_wood_a.glb", "DECORATION", x0 + w, round(z, 2), 90.0))
        z += 2.0
    return out


PEN_START = len(PIECES)
OLD_PENS = old_pen(*OLD_COOP_PEN) + old_pen(*OLD_BARN_PEN)
# the hay bale and troughs' places before D214 (by their index), for the greenery as before
OLD_AT = {i: (p[0], p[1], ox, oz, p[4]) for i, p in enumerate(PIECES) for (nx, nz, ox, oz) in
          ((23.0, 7.3, 22.5, 9.5), (26.6, 7.4, 27.0, 11.5), (20.8, -11.6, 20.0, -11.0)) if (p[2], p[3]) == (nx, nz)}
PIECES += pen(*COOP_PEN) + pen(*BARN_PEN)
assert len(pen(*COOP_PEN)) == 12 and len(pen(*BARN_PEN)) == 16, "the pens keep their piece counts (saves)"
# the fields and paddies last, in order: the first 24 plots of the field (column by column)
for cx, rz in FIELD_CELLS[:24]:
    PIECES.append((PLOT, "FIELD", cx, rz, 0.0))
for px, pz in PADDIES:
    PIECES.append((W + "farm_paddy_a.glb", "PADDY", px, pz, 0.0))
# the countryside's life (D106): a scarecrow among the fields, rice drying by the paddies, a roadside shrine by the
# bamboo, firewood by the house, cosmos along the lanes. (Last, after the fields: the fields' indices, which saves
# use, stay the same.)
PIECES += [
    (W + "farm_scarecrow.glb", "DECORATION", -21.5, -3.8, 15.0),
    (W + "farm_hazakake.glb", "DECORATION", 6.5, 2.6, 0.0),
    (W + "farm_hokora.glb", "DECORATION", 1.5, -22.5, 0.0),
    (W + "farm_firewood.glb", "DECORATION", -8.2, -22.2, 0.0),
    (W + "farm_cosmos.glb", "DECORATION", -35.6, -1.0, 0.0),
    (W + "farm_cosmos.glb", "DECORATION", -6.4, 6.2, 40.0),
    (W + "farm_cosmos.glb", "DECORATION", 15.2, -3.2, 80.0),
    (W + "farm_cosmos.glb", "DECORATION", 33.0, -13.5, 120.0),
    (W + "farm_cosmos.glb", "DECORATION", -26.0, 15.2, 200.0),
]
PIECES = [p for p in PIECES if os.path.exists(p[0].replace("res://", ""))]


def greenery():
    """The soft style's countryside (D118, the owner: "the farm too: make it match the reference"): trees, bamboo,
    shrubs, flowers and rocks in clumps around the farm's edges and between its parts, never on a field, a path, the
    stream, a pen or a building. Last in the list, so every older piece keeps its index (saves use them)."""
    import random
    rnd = random.Random(118)
    busy = [(w[2], w[3], 5.2) for w in WORKSHOPS]
    before = [OLD_AT.get(i, p) for i, p in enumerate(PIECES)]  # (D214: as the layout stood before the snug pens)
    before[PEN_START:PEN_START + len(OLD_PENS)] = OLD_PENS
    for path, kind, x, z, _ in before:
        r = {"FIELD": 2.6, "PADDY": 2.6, "ORCHARD": 2.6, "TREE": 2.4, "FISHING": 2.0}.get(kind, 1.2 if "fence" in path else 2.0)
        if "farmhouse" in path or "kura" in path or "bridge" in path:
            r = 6.0
        busy.append((x, z, r))
    rects = [(fx0 - 0.8, fz0 - 0.8, fx1 + 0.8, fz1 + 0.8), (OLD_COOP_PEN[0] - 1, OLD_COOP_PEN[1] - 5, OLD_COOP_PEN[0] + OLD_COOP_PEN[2] + 1, OLD_COOP_PEN[1] + OLD_COOP_PEN[3] + 1),
             (OLD_BARN_PEN[0] - 1, OLD_BARN_PEN[1] - 5, OLD_BARN_PEN[0] + OLD_BARN_PEN[2] + 1, OLD_BARN_PEN[1] + OLD_BARN_PEN[3] + 1), (STREAM_X - 3.4, -32.0, STREAM_X + 3.4, 30.0),
             (STREET[0], STREET[1] - 1.8, STREET[0] + STREET[2], STREET[1] + STREET[3] + 1.8), (3.0, -11.0, 10.5, 3.5), (-38.0, -27.0, -23.0, -16.0)]
    points, links = walk_network()

    def near_path(x, z):
        for a, b in links:
            (ax, az), (bx, bz) = points[a], points[b]
            dx, dz = bx - ax, bz - az
            t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / max(dx * dx + dz * dz, 1e-6)))
            if math.dist((x, z), (ax + t * dx, az + t * dz)) < 2.0:
                return True
        return False
    # D216 (the owner: "the farm's default trees can't be fruit trees: those are planted by the player"): the
    # persimmon and plum places hold a ginkgo and a pine instead (same list length: the same layout)
    trees = ["tree_small_round_a", "tree_maple_a", "tree_ginkgo_a", "tree_pine_a", "tree_pine_a", "tree_ginkgo_a", "tree_sakura_a"]
    bushes = ["azalea_bush_a", "hydrangea_bush_a", "hedge_box_a", "azalea_bush_a", "hydrangea_bush_a"]
    out = []
    x0, z0, w, d = FLAT
    z = z0 + 1.0
    while z < z0 + d - 1.0:
        x = x0 + 1.0
        while x < x0 + w - 1.0:
            px, pz = x + rnd.uniform(-0.9, 0.9), z + rnd.uniform(-0.9, 0.9)
            x += 2.0
            edge = min(px - x0, x0 + w - px, pz - z0, z0 + d - pz)
            if any(a <= px <= c and b <= pz <= dd for a, b, c, dd in rects) or near_path(px, pz):
                continue
            if any(math.dist((px, pz), (bx, bz)) < br + 0.8 for bx, bz, br in busy + [(o[2], o[3], 0.9) for o in out]):
                continue
            clump = 0.5 + 0.5 * math.sin(px * 0.37 + 1.3) * math.cos(pz * 0.29 - 0.4)
            chance = (0.75 if edge < 8 else 0.4) * (0.5 + 0.7 * clump)  # (D120: lighter)
            if rnd.random() > chance:
                continue
            roll = rnd.random()
            if edge < 7:
                m = rnd.choice(trees) if roll < 0.42 else ("nature_bamboo_a" if roll < 0.55 else (rnd.choice(bushes) if roll < 0.85 else
                    ("nature_rocks_a" if roll < 0.93 else "azalea_bush_a")))
            else:
                m = rnd.choice(bushes) if roll < 0.68 else (rnd.choice(trees) if roll < 0.8 else
                    ("nature_rocks_a" if roll < 0.9 else "flowerbed_a"))
            out.append((W + m + ".glb", "DECORATION", round(px, 2), round(pz, 2), round(rnd.uniform(0, 360), 1)))
        z += 2.0
    return [o for o in out if os.path.exists(o[0].replace("res://", ""))]


KINDS = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5, "FIELD": 6, "PADDY": 7, "WHEEL": 8,
         "ORCHARD": 9, "GATHER": 10, "FISHING": 11}
STREET = (-38.0, 18.0, 76.0, 2.2)  # the lower lane toward the market
FLAT = (-40.0, -29.0, 80.0, 56.0)


def walk_network():
    """The farm's paths: the lower lane, the top lane by the house, lanes either side of the field and by the
    paddies, the bridge, the east lane past the coop and the barn."""
    lines = [
        [(x, 18.0) for x in range(-36, 37, 6)],
        [(x, -14.0) for x in range(-34, 9, 6)] + [(8.0, -14.0)],
        [(-35.0, z) for z in range(-14, 19, 8)] + [(-35.0, 18.0)],
        [(-8.5, z) for z in range(-14, 19, 8)] + [(-8.5, 18.0)],
        [(3.0, z) for z in range(-14, 19, 8)] + [(3.0, 18.0)],
        [(3.0, 4.0), (8.0, 4.0), (STREAM_X, 4.0), (16.0, 4.0), (17.0, 4.0)],
        [(17.0, z) for z in range(-20, 19, 6)] + [(17.0, 18.0)],
        [(17.0, -8.0), (22.0, -9.0), (27.0, -8.0)],
        [(-24.0, -14.0), (-24.0, -11.0)], [(-24.0, 3.0), (-24.0, 6.0), (-24.0, 12.0)],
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


def write_terrain():
    open("data/terrain/farm_world.tres", "w").write(f'''[gd_resource type="Resource" script_class="WorldTerrain" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/world/terrain/world_terrain.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
size = Vector2(420, 380)
centre = Vector2(0, 20)
step = 2.0
flats = Array[Rect2]([Rect2{FLAT}])
flat_margin = 6.0
hills = 2.4
mountains = Array[Vector4]([Vector4(-40, -78, 46, 46), Vector4(22, -86, 42, 56), Vector4(74, -60, 36, 36), Vector4(-86, -14, 40, 28), Vector4(84, 12, 32, 22), Vector4(-70, 56, 30, 14), Vector4(60, 90, 30, 16), Vector4(-52, 96, 28, 14), Vector4(-36, -48, 18, 9), Vector4(46, -46, 18, 10)])
lakes = Array[Vector4]([Vector4(0, 64, 44, 16), Vector4({STREAM_X}, -28.5, 4, 3)])
lake_depth = -4.0
rivers = Array[PackedVector2Array]([PackedVector2Array({STREAM_X}, -30, {STREAM_X}, 24, 9, 40, 4, 52)])
river_widths = PackedFloat32Array(2.6)
river_depth = -1.7
sea = Vector4(0, 1, 116, 14)
sea_depth = -10.0
cliffs = Array[Vector4]([Vector4({STREAM_X}, -31.5, 16, 11)])
seed = 21
''')
    open("data/camera/farm_base_camera.tres", "w").write('''[gd_resource type="Resource" script_class="CameraLimits" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/core/resources/camera_limits.gd" id="1_cl"]

[resource]
script = ExtResource("1_cl")
max_distance = 80.0
fov = 30.0
pitch_far = 55.0
pitch_near = 40.0
bounds = Rect2(-46, -36, 92, 70)
''')


def main():
    global PIECES
    PIECES = PIECES + greenery()  # (after every older piece: their indices stay)
    PIECES.append((W + "farm_order_board.glb", "DECORATION", -4.4, -11.6, 0.0))  # (D131: Hibi Town's order board, by the path)
    for cx, rz in FIELD_CELLS[24:]:  # (D135: the field's other 26 plots, last: every older index stays)
        PIECES.append((PLOT, "FIELD", cx, rz, 0.0))
    for px, pz in MORE_PADDIES:  # (D228: four more paddies to buy, below the first four; last: every older index stays)
        PIECES.append((W + "farm_paddy_a.glb", "PADDY", px, pz, 0.0))
    tail = []
    for px, pz in LAST_PADDIES:  # (polish-01 item 20: four more, a third column; at the very end: every older index stays)
        tail.append((W + "farm_paddy_a.glb", "PADDY", px, pz, 0.0))
    PIECES = PIECES + tail
    # polish-01 item 28: Iwao's tool shop, where the old fallen-wood spot was (north-east, by the woods' edge); last:
    # every older index stays
    PIECES.append((W + "store_warehouse_tonya.glb", "DECORATION", 29.5, -20.0, -15.0))
    paths = []
    for w in WORKSHOPS:
        for m in w[6]:
            paths.append(m)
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
    for sid, name, x, z, yaw, lv, models in WORKSHOPS:
        levels = ", ".join(f'ExtResource("{ext[m]}")' for m in models)
        lines += [f'[sub_resource type="Resource" id="ws_{sid}"]', 'script = ExtResource("s_store")', f'id = &"{sid}"',
                  f'display_name = "{name}"', f'levels = Array[PackedScene]([{levels}])', f"level = {lv}",
                  f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}",
                  "buy_distance = Array[float]([1.8, 2.0, 2.2])", "level_forward = Array[float]([0.0, 0.0, 0.0])", ""]
    for i, (path, kind, x, z, yaw) in enumerate(PIECES):
        lines += [f'[sub_resource type="Resource" id="piece_{i}"]', 'script = ExtResource("s_piece")', f'model = ExtResource("{ext[path]}")',
                  f"kind = {KINDS[kind]}", f"position = Vector3({x}, 0, {z})", f"yaw_degrees = {yaw}", ""]
    buildings = ", ".join(f'SubResource("ws_{w[0]}")' for w in WORKSHOPS)
    pieces = ", ".join(f'SubResource("piece_{i}")' for i in range(len(PIECES)))
    no_grass = [(STREAM_X - 4.3, 2.2, 8.6, 3.6), (STREAM_X - 1.5, -8.5, 7.5, 5.0), (-24.0, -24.0, 24.0, 7.0), (fx0, fz0, fx1 - fx0, fz1 - fz0), (3.5, -10.0, 6.0, 12.5), (STREAM_X - 1.6, -30.0, 3.2, 60.0),
                (-32.0, 8.0, 26.0, 5.5), (COOP_PEN[0], COOP_PEN[1] - 4.0, COOP_PEN[2], COOP_PEN[3] + 4.0),
                (BARN_PEN[0], BARN_PEN[1] - 4.0, BARN_PEN[2], BARN_PEN[3] + 4.0), (STREET[0], STREET[1] - 0.8, STREET[2], STREET[3] + 1.6), (-0.5, 21.5, 7.0, 7.0)]
    nog = ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in no_grass)
    points, links = walk_network()
    pts = ", ".join(f"{x}, {z}" for x, z in points)
    lks = ", ".join(f"{a}, {b}" for a, b in links)
    lines += ["[resource]", 'script = ExtResource("s_layout")', f'buildings = Array[ExtResource("s_store")]([{buildings}])',
              f'pieces = Array[ExtResource("s_piece")]([{pieces}])', "street = Rect2(%s, %s, %s, %s)" % STREET, "walk_z = 19.0",
              "gate_point = Vector3(36.0, 0, 19.0)", "camera_start = Vector3(-10.0, 0, -2.0)", f"no_grass = Array[Rect2]([{nog}])",
              f"walk_points = PackedVector2Array({pts})", f"walk_links = PackedInt32Array({lks})", ""]
    os.makedirs("data/farm", exist_ok=True)
    open("data/farm/farm_base.tres", "w", encoding="utf-8").write("\n".join(lines))
    write_terrain()
    print(len(WORKSHOPS), "farm buildings,", len(PIECES), "pieces,", len(points), "walk points")


main()
