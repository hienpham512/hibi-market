"""The Lighthouse Island's layout (D832, D833): data/island/island_base.tres. Gather spots (kind 10) round the shore and
inland, scenery (trees kind 5, decorations 0, lanterns 3) kept off the restoration spots (IslandView.SPOTS) and the
path up the middle.  python3 tools/data/island_layout.py"""
import math
import random

rnd = random.Random(1261)
M = {}
pieces = []
W = 'res://assets/models/world/'
SPOTS = [(0, 58), (-26, 30), (-12, 36), (-52, -6), (34, 64), (6, 6), (20, -14), (36, -36)]


def add(model, kind, x, z, yaw=None):
    if model not in M:
        M[model] = len(M) + 1
    pieces.append((model, kind, x, z, rnd.uniform(0, 360) if yaw is None else yaw))


def clear(x, z, r=7.0):
    return all(math.hypot(x - a, z - b) > r for a, b in SPOTS) and not (abs(x) < 3 and z > -10)


def on_island(x, z, margin=0.0):
    a = math.atan2(z, x)
    wav = 1 + 0.10 * math.sin(a * 3 + 0.7) + 0.06 * math.sin(a * 7 + 2.1)
    return math.hypot(x / 78, z / 64) / wav < 1.0 - margin


def ring(n, inner, outer, model, kind=10):
    k = 0
    while k < n:
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(inner, outer)
        x, z = math.cos(a) * 78 * d, math.sin(a) * 64 * d
        if on_island(x, z, 0.02) and clear(x, z):
            add(model if model.startswith('res://') else W + model, kind, round(x, 2), round(z, 2))
            k += 1


ring(7, 0.86, 0.93, 'beach_driftwood_a.glb')
ring(6, 0.9, 0.97, 'tide_pool_a.glb')
ring(6, 0.92, 0.98, 'seaweed_rocks_a.glb')
ring(5, 0.4, 0.8, 'nature_rocks_a.glb')
ring(5, 0.3, 0.75, 'fern_clump_a.glb')
ring(6, 0.93, 0.98, 'fishing_rock_a.glb')
ring(4, 0.35, 0.8, 'res://assets/models/animals/amami_hare_a.glb')  # (D840: the island's wild animals, caught with the trap)  # (D833: the island's fish, with the rod)
ring(46, 0.45, 0.85, 'tree_pine_a.glb', 5)
ring(14, 0.2, 0.7, 'tree_small_round_a.glb', 5)
ring(6, 0.25, 0.7, 'tree_biwa_a.glb', 5)  # (D837: the island's own trees)
ring(8, 0.3, 0.8, 'bush_tsubaki_a.glb', 5)
ring(30, 0.2, 0.88, 'grass_tall_a.glb', 0)
ring(14, 0.3, 0.85, 'weed_clump_a.glb', 0)
for (x, z) in [(-3, 20), (3, 0), (-3, -12), (8, -24)]:
    add(W + 'stone_lantern_small_a.glb', 3, x, z, 0)
add(W + 'farm_signpost.glb', 0, 4, 46, 20)
ext = "\n".join('[ext_resource type="PackedScene" path="%s" id="%d_m"]' % (m, i) for m, i in M.items())
subs = []
for n, (m, k, x, z, y) in enumerate(pieces):
    subs.append('[sub_resource type="Resource" id="piece_%d"]\nscript = ExtResource("s_piece")\nmodel = ExtResource("%d_m")\nkind = %d\n'
                'position = Vector3(%s, 0, %s)\nyaw_degrees = %.1f\n' % (n, M[m], k, x, z, y))
ids = ", ".join('SubResource("piece_%d")' % n for n in range(len(pieces)))
s = ('[gd_resource type="Resource" script_class="PlaceLayout" load_steps=%d format=3]\n\n'
     '[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]\n'
     '[ext_resource type="Script" path="res://src/features/places/place_piece.gd" id="s_piece"]\n%s\n\n%s\n[resource]\n'
     'script = ExtResource("s_layout")\npieces = Array[ExtResource("s_piece")]([%s])\nstreet = Rect2(-1.4, -30.0, 2.8, 82.0)\n'
     'walk_z = 0.0\ngate_point = Vector3(0, 0, 52.0)\ncamera_start = Vector3(0.0, 0, 20.0)\nno_grass = Array[Rect2]([])\n'
     % (len(M) + 3 + len(pieces), ext, "\n".join(subs), ids))
open('data/island/island_base.tres', 'w').write(s)
print(len(pieces), 'pieces', sum(1 for p in pieces if p[1] == 10), 'gather')
