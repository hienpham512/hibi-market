"""Hoshimi-jima's layout (D832, D833; redrawn D1377): data/island/island_base.tres.

D1377 (the owner: "redraw the island, make it a beautiful place with decorations, old houses, Japanese, realistic,
detailed like what we have"): an old fishing village round its bay. A flagstone main street from the stone quay up to
the lodge and on to the shrine lane; across it the shopping street (shotengai) with its little square and well, the
island's shops on it (IslandTown: their spots in data/island/shops); old machiya and a thatched farmhouse along the
streets, stone lanterns down the main street, lamp posts on the quay, sakura and plum in the gaps, hydrangea along
the lanes, jizo at the corners, a torii at the foot of the shrine lane; on the beach nets drying, boats pulled up,
barrels and crates. Gather spots (kind 10) round the shore and inland, the pine woods kept off it all.

  python3 tools/data/island_layout.py
"""
import math
import random

rnd = random.Random(1261)
M = {}
pieces = []
W = 'res://assets/models/world/'
# the island projects' spots (IslandView.SPOTS) and the shops' (data/island/shops): kept clear
SPOTS = [(0, 58), (-26, 30), (-12, 36), (-52, -6), (34, 64), (6, 6), (20, -14), (36, -36),
         (8, 20.5), (15, 20.5), (9, 31.5), (-8, 20.5), (-8, 46)]
# the streets: (x, z, width, depth) and their paving (0 earth, 1 stone flagstones, 3 cobbles)
STREETS = [(-1.8, -30.0, 3.6, 78.0), (-22.0, 24.0, 46.0, 3.6), (-22.0, 47.0, 44.0, 4.0), (0.0, -15.5, 18.0, 3.0),
           (0.0, -31.5, 28.0, 3.0), (-13.5, 27.6, 3.0, 4.0), (-25.5, 26.0, 3.0, 4.0)]
STREET_KINDS = [1, 1, 1, 0, 0, 3, 3]
PLAZA = (0.0, 25.8, 7.0, 5.0)
taken = []  # footprints (x0, z0, x1, z1) of what is placed: the woods and the gather spots keep off them


def add(model, kind, x, z, yaw=None, foot=None):
    path = model if model.startswith('res://') else W + model
    if path not in M:
        M[path] = len(M) + 1
    pieces.append((path, kind, round(x, 2), round(z, 2), rnd.uniform(0, 360) if yaw is None else yaw))
    if foot:
        taken.append((x - foot[0] / 2, z - foot[1] / 2, x + foot[0] / 2, z + foot[1] / 2))


def free(x, z, r=2.0):
    for (x0, z0, x1, z1) in taken:
        if x0 - r < x < x1 + r and z0 - r < z < z1 + r:
            return False
    for (sx, sz, w, d) in STREETS:
        if sx - r < x < sx + w + r and sz - r < z < sz + d + r:
            return False
    return all(math.hypot(x - a, z - b) > 7.0 for a, b in SPOTS)


def on_island(x, z, margin=0.0):
    a = math.atan2(z, x)
    wav = 1 + 0.10 * math.sin(a * 3 + 0.7) + 0.06 * math.sin(a * 7 + 2.1)
    return math.hypot(x / 78, z / 64) / wav < 1.0 - margin


def house(model, x, z, yaw):
    """An old house (machiya, its front +z) at a spot, turned to face its street."""
    w, d = (4.2, 6.4) if model.startswith('town_machiya') else (7.6, 6.2)
    foot = (w, d) if yaw % 180 == 0 else (d, w)
    add(model + '.glb', 0, x, z, yaw, foot)
    side = 1 if rnd.random() < 0.5 else -1  # (a rain barrel or a pot of flowers by its side)
    if yaw % 180 == 0:
        bx, bz = x + side * (w / 2 + 0.7), z + (d / 2 - 1.0) * (1 if yaw == 0 else -1)
    else:
        bx, bz = x + (d / 2 - 1.0) * (1 if yaw == 90 else -1), z + side * (w / 2 + 0.7)
    add(rnd.choice(['rain_barrel_a.glb', 'flowerbed_a.glb', 'hydrangea_bush_a.glb']), 0, bx, bz, yaw)


# --- the village -----------------------------------------------------------------------------------------------------
HOUSES = ['town_machiya_a', 'town_machiya_b', 'town_machiya_c', 'town_machiya_d']
# the shopping street: north side faces it (+z), south side turned round (180)
for x in (-14.5, -19.5):
    house(rnd.choice(HOUSES), x, 20.5, 0)
house('town_machiya_b', 21.5, 20.5, 0)
for x in (-5.4, -19.0):
    house(rnd.choice(HOUSES), x, 31.6, 180)
for x in (16.0, 21.0):
    house(rnd.choice(HOUSES), x, 31.6, 180)
# the main street: west side turned to face it (+x: 90), east side (-x: -90)
for z in (14.0, 8.0, 2.0):
    house(rnd.choice(HOUSES), -5.4, z, 90)
house('farm_farmhouse', -7.2, -6.0, 90)
for z in (-4.0, -22.0):
    house(rnd.choice(HOUSES), 5.2, z, -90)
house('town_machiya_d', -5.4, -22.0, 90)
house('town_machiya_a', -5.4, 41.5, 90)
for z in (38.0, 43.0):
    house(rnd.choice(HOUSES), 5.2, z, -90)
# the square: its well, benches, sakura at its corners
add('town_well_plaza.glb', 0, -4.0, 21.6, 0, (3.4, 3.4))
add('bench_wood_a.glb', 1, 4.2, 28.4, 180, (2.0, 0.8))
add('bench_wood_a.glb', 1, -4.2, 28.4, 180, (2.0, 0.8))
for (x, z) in [(-26.0, 19.0), (26.5, 22.0), (25.0, 36.0), (-3.0, -12.0), (12.0, -24.0), (-12.0, -18.0), (-22.0, 40.0)]:
    add(rnd.choice(['tree_sakura_a.glb', 'tree_sakura_a.glb', 'tree_plum_a.glb']), 5, x, z, None, (4.0, 4.0))
# stone lanterns down the main street, both sides; lamp posts on the quay
for z in range(-26, 47, 9):
    if 19 < z < 32:
        continue
    for sx in (-2.6, 2.6):
        add('stone_lantern_tall_a.glb', 3, sx, z + 0.5, 90 if sx < 0 else -90)
for x in range(-20, 21, 8):
    add('town_lantern_post.glb', 3, x, 51.6, 0)
for x in (-12.0, 12.0, 19.0):
    add('town_lantern_post.glb', 3, x, 27.9, 0)
# hydrangea along the lanes, flowers before the shops
for x in range(3, 17, 4):
    add('hydrangea_bush_a.glb', 0, x, -12.0, None, (1.6, 1.4))
for x in (6.0, 10.6, 13.0, 17.6):
    add('flowerbed_a.glb', 0, x, 23.3, 0)
add('flowerbed_b.glb', 0, -5.6, 23.3, 0)
# jizo at the corners, the torii at the foot of the shrine lane
add('jizo_statue_a.glb', 0, 2.6, -28.4, 180, (0.9, 0.8))
add('jizo_statue_a.glb', 0, -10.2, 28.2, 90, (0.9, 0.8))
add('shrine_torii_path_a.glb', 0, 22.0, -30.0, 90, (6.5, 3.1))
add('stone_lantern_small_a.glb', 3, 18.0, -28.0, 0)
add('stone_lantern_small_a.glb', 3, 18.0, -32.4, 0)
# the quay and the beach: nets drying, boats pulled up, barrels and crates
for (x, z, y) in [(-16.0, 53.5, 0), (-11.5, 54.0, 10), (11.0, 53.5, -8), (15.5, 53.8, 4)]:
    add('net_rack_a.glb', 0, x, z, y, (2.7, 0.8))
for (m, x, z, y) in [('boat_rowboat_a.glb', -21.0, 56.5, 70), ('boat_rowboat_a.glb', 20.0, 56.0, 105),
                     ('boat_fishing_a.glb', 26.0, 57.5, 100), ('boat_fishing_a.glb', -27.0, 56.0, 75)]:
    add(m, 0, x, z, y, (3.0, 3.0))
for (m, x, z) in [('barrel_pile_a.glb', -18.0, 45.8), ('crate_pile_a.glb', -15.5, 45.6), ('barrel_pile_a.glb', 14.0, 45.8),
                  ('crate_pile_a.glb', 12.5, 23.0), ('barrel_pile_a.glb', 18.6, 23.2), ('crate_pile_a.glb', -10.4, 23.0)]:
    add(m, 0, x, z, rnd.uniform(-10, 10), (1.5, 0.6))
add('farm_signpost.glb', 0, 3.0, 46.0, 20)

# --- the island's wild side (D833): gather spots round the shore and inland, its woods ----------------------------


def ring(n, inner, outer, model, kind=10, r=2.0):
    k = 0
    tries = 0
    while k < n and tries < 4000:
        tries += 1
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(inner, outer)
        x, z = math.cos(a) * 78 * d, math.sin(a) * 64 * d
        if on_island(x, z, 0.02) and free(x, z, r):
            add(model if model.startswith('res://') else W + model, kind, round(x, 2), round(z, 2))
            k += 1


ring(7, 0.86, 0.93, 'beach_driftwood_a.glb')
ring(6, 0.9, 0.97, 'tide_pool_a.glb')
ring(6, 0.92, 0.98, 'seaweed_rocks_a.glb')
ring(5, 0.4, 0.8, 'nature_rocks_a.glb')
ring(5, 0.3, 0.75, 'fern_clump_a.glb')
ring(6, 0.93, 0.98, 'fishing_rock_a.glb')
ring(4, 0.35, 0.8, 'res://assets/models/animals/amami_hare_a.glb')  # (D840: the island's wild animals, caught with the trap)
ring(46, 0.45, 0.85, 'tree_pine_a.glb', 5, 3.0)
ring(10, 0.2, 0.7, 'tree_small_round_a.glb', 5, 3.0)
ring(6, 0.25, 0.7, 'tree_biwa_a.glb', 5, 3.0)  # (D837: the island's own trees)
ring(10, 0.3, 0.8, 'bush_tsubaki_a.glb', 5, 2.5)
ring(30, 0.2, 0.88, 'grass_tall_a.glb', 0, 1.0)
ring(14, 0.3, 0.85, 'weed_clump_a.glb', 0, 1.0)
ring(12, 0.15, 0.6, 'flower_clump_a.glb', 0, 1.0)

ext = "\n".join('[ext_resource type="PackedScene" path="%s" id="%d_m"]' % (m, i) for m, i in M.items())
subs = []
for n, (m, k, x, z, y) in enumerate(pieces):
    subs.append('[sub_resource type="Resource" id="piece_%d"]\nscript = ExtResource("s_piece")\nmodel = ExtResource("%d_m")\nkind = %d\n'
                'position = Vector3(%s, 0, %s)\nyaw_degrees = %.1f\n' % (n, M[m], k, x, z, y))
ids = ", ".join('SubResource("piece_%d")' % n for n in range(len(pieces)))
streets = ", ".join("Rect2(%s, %s, %s, %s)" % s for s in STREETS)
s = ('[gd_resource type="Resource" script_class="PlaceLayout" load_steps=%d format=3]\n\n'
     '[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]\n'
     '[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]\n%s\n\n%s\n[resource]\n'
     'script = ExtResource("s_layout")\npieces = Array[ExtResource("s_piece")]([%s])\nstreet = Rect2(-1.8, -30.0, 3.6, 78.0)\n'
     'walk_z = 0.0\ngate_point = Vector3(0, 0, 52.0)\ncamera_start = Vector3(0.0, 0, 26.0)\nno_grass = Array[Rect2]([])\n'
     'streets = Array[Rect2]([%s])\nstreet_kinds = PackedInt32Array(%s)\nplaza_kind = 1\nplaza = Vector4(%s, %s, %s, %s)\n'
     % (len(M) + 3 + len(pieces), ext, "\n".join(subs), ids, streets, ", ".join(str(k) for k in STREET_KINDS), *PLAZA))
open('data/island/island_base.tres', 'w').write(s)
print(len(pieces), 'pieces', sum(1 for p in pieces if p[1] == 10), 'gather')
