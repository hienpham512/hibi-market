"""Polish-05 §14 (D1274): the milestones' unique decorations in the soft realistic style (the owner, 21 Dec: smooth,
cute round, detailed): every part soft-edged and shaded smooth, every repeated piece its own size and shade.
- decor_farm_monument     a stone farmer spirit with a rice sheaf on a carved plinth, offerings, moss, flowers
- decor_golden_koi_pond   a round pond of stones, see-through water, golden koi, lotus pads and buds, a little bridge
- decor_market_gate_arch  a timber gate hung with rows of red and white chochin, a tiled cap, a blank name board
- decor_festival_boat     a small boat dressed for a festival: lanterns, streamers, a drum, a red canopy
- decor_mountain_shrine   a hokora on a stone base, a torii, a stone lantern, a bell rope, a mossy boulder, ferns
- decor_mountain_pet      the game's white hare (assets/models/animals/white_hare_a.glb) on a straw cushion

  blender -b --factory-startup --python tools/blender/milestone_decor.py -- [names]     # nothing: all

Writes assets/models/world/<name>.glb (front -Y, base at z 0, metres).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402,F401
import market_kit as k  # noqa: E402
import real_props as rp  # noqa: E402
import sea_ships as ss  # noqa: E402
import island_p5 as ip  # noqa: E402

OUT = os.path.abspath("assets/models/world")
STONE = (0.68, 0.66, 0.61)


def shades(name, base, rnd, n=4, a=0.06):
    return ip.shades(name, base, rnd, n, a)


def flowers(rnd, centre, r, n, z=0.0):
    leaf = shades("Leaf", (0.36, 0.56, 0.26), rnd, 3, 0.05)
    petals = [k.mat("Petal", c) for c in ((0.96, 0.82, 0.30), (0.96, 0.70, 0.76), (0.95, 0.95, 0.92), (0.78, 0.62, 0.90))]
    cx, cy = centre
    for i in range(n):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        for f in range(4):
            b = f / 4 * math.tau + rnd.uniform(-0.3, 0.3)
            ip.rod("Leaf", [(x, y, z), (x + 0.07 * math.cos(b), y + 0.07 * math.sin(b), z + 0.1)], 0.015, rnd.choice(leaf))
        m = rnd.choice(petals)
        for p in range(5):  # a flower of five round petals and a yellow heart
            b = p / 5 * math.tau
            ss.stud("Petal", (x + 0.025 * math.cos(b), y + 0.025 * math.sin(b), z + 0.16), 0.022, m)
        ss.stud("FlowerHeart", (x, y, z + 0.17), 0.014, k.mat("Heart", (0.98, 0.78, 0.25)))


def lichen(rnd, objs_centre, r, h, n=10):
    """Pale lichen and dark weathering stains on old stone: thin irregular patches."""
    cx, cy, cz = objs_centre
    pale = k.mat("Lichen", (0.78, 0.80, 0.64))
    dark = k.mat("Stain", (0.38, 0.37, 0.33))
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        z = cz + rnd.uniform(0.0, h)
        m = pale if i % 3 else dark
        o = ss.stud("Lichen", (cx + math.cos(a) * r, cy + math.sin(a) * r, z), rnd.uniform(0.03, 0.07), m, facing=(math.pi / 2, 0, a + math.pi / 2))
        o.scale = (1.0, rnd.uniform(0.5, 1.4), 0.15)


def decor_farm_monument():
    """A roadside stone farmer deity (ta-no-kami, as the old ones in rice country are carved): one rough field stone set
    upright on a flat natural slab, the figure carved shallowly into its face (a round head under a kasa, hands holding
    a rice paddle and a rice-ball bowl), a faded red cloth bib and cap tied on by the farmers, a stone offering cup with
    rice, a bamboo vase of wild flowers, lichen, moss in its cracks, a rice sheaf leaning beside it."""
    k.reset()
    rnd = random.Random(1311)
    stone = shades("Stone", (0.58, 0.56, 0.51), rnd, 4, 0.05)
    moss = k.mat("Moss", (0.38, 0.50, 0.24))
    slab = ip.srock("SlabStone", (0.95, 0.75, 0.16), (0.0, 0.0, 0.0), stone[0], rnd, sink=0.1, detail=3)
    body = ip.srock("FigureStone", (0.62, 0.48, 1.25), (0.0, 0.05, 0.1), stone[1], rnd, sink=0.0, detail=4)
    # the carving on its front face: shallow relief, the same stone a shade darker in its cuts
    cut = k.mat("StoneCut", (0.46, 0.44, 0.40))
    fz = 0.18
    fy = -0.17
    ip.soft(k.lathe("CarvedHead", [(0.0, -0.1), (0.09, -0.08), (0.11, 0.0), (0.09, 0.08), (0.0, 0.1)], (0, fy, fz + 0.95), stone[2], verts=20)).scale = (1.0, 0.45, 1.0)
    ip.soft(k.lathe("CarvedKasa", [(0.0, 0.0), (0.19, 0.0), (0.18, 0.02), (0.06, 0.09), (0.0, 0.1)], (0, fy + 0.01, fz + 1.02), stone[2], verts=20)).scale = (1.0, 0.5, 1.0)
    for sd in (-1, 1):
        ip.rod("Eye", [(sd * 0.05, fy - 0.05, fz + 0.96), (sd * 0.03, fy - 0.052, fz + 0.955), (sd * 0.012, fy - 0.05, fz + 0.96)], 0.006, cut)
    ip.rod("Mouth", [(-0.025, fy - 0.05, fz + 0.9), (0.0, fy - 0.053, fz + 0.893), (0.025, fy - 0.05, fz + 0.9)], 0.006, cut)
    ip.rod("RobeLine", [(-0.18, fy - 0.02, fz + 0.3), (-0.13, fy - 0.04, fz + 0.62), (-0.05, fy - 0.05, fz + 0.83)], 0.012, cut)
    ip.rod("RobeLine", [(0.18, fy - 0.02, fz + 0.3), (0.13, fy - 0.04, fz + 0.62), (0.05, fy - 0.05, fz + 0.83)], 0.012, cut)
    ip.soft(k.lathe("Bowl", [(0.0, 0.0), (0.06, 0.0), (0.08, 0.04), (0.0, 0.04)], (-0.07, fy - 0.03, fz + 0.58), stone[3], verts=16))
    ip.rod("Paddle", [(0.08, fy - 0.04, fz + 0.45), (0.1, fy - 0.05, fz + 0.75)], 0.018, stone[3])
    ip.soft(k.lathe("PaddleBlade", [(0.0, 0.0), (0.045, 0.02), (0.04, 0.09), (0.0, 0.11)], (0.1, fy - 0.05, fz + 0.73), stone[3], verts=12)).scale = (1.0, 0.3, 1.0)
    # the faded red cloth the farmers tied on: a bib in soft folds and a cap
    red = [k.mat("Cloth", c) for c in ((0.72, 0.24, 0.20), (0.62, 0.22, 0.20))]
    rings = []
    for q in range(6):
        t = q / 5
        w2 = 0.12 + 0.06 * t
        rings.append([(x, fy - 0.035 + 0.6 * x * x - 0.006 * math.sin(x * 50), fz + 0.86 - 0.2 * t) for x in [-w2 + 2 * w2 * j / 10 for j in range(11)]])
    ss.loft("Bib", rings, red, solid=0.008, face_mat=lambda i, j: (j // 3) % 2)
    ip.rod("BibTie", [(-0.12, fy - 0.025, fz + 0.86), (0.0, fy - 0.04, fz + 0.865), (0.12, fy - 0.025, fz + 0.86)], 0.009, red[1])
    # the offering: a stone cup of rice, a bamboo vase of wild flowers, the sheaf
    ip.soft(k.lathe("Cup", [(0.0, 0.0), (0.07, 0.0), (0.08, 0.06), (0.07, 0.07), (0.0, 0.05)], (0.22, -0.42, 0.12), stone[0], verts=16))
    rice = k.mat("Rice", (0.96, 0.95, 0.90))
    for i in range(30):
        a2, d2 = rnd.uniform(0, math.tau), 0.06 * math.sqrt(rnd.random())
        g = ss.stud("RiceGrain", (0.22 + math.cos(a2) * d2, -0.42 + math.sin(a2) * d2, 0.185), 0.008, rice)
        g.scale = (1.0, 1.8, 0.7)
        g.rotation_euler.z = rnd.uniform(0, math.tau)
    bam = k.mat("Bamboo", (0.62, 0.60, 0.36))
    ss.cyl("Vase", 0.04, 0.26, (-0.28, -0.38, 0.25), bam, verts=14)
    ss.cyl("VaseNode", 0.043, 0.015, (-0.28, -0.38, 0.2), bam, verts=14)
    stem = k.mat("FlowerStem", (0.34, 0.50, 0.24))
    pet = [k.mat("Petal", c) for c in ((0.98, 0.88, 0.30), (0.92, 0.92, 0.96), (0.86, 0.56, 0.74))]
    for i in range(6):
        a2 = rnd.uniform(-0.6, 0.6)
        top = (-0.28 + 0.12 * math.sin(a2), -0.38 + 0.06 * math.cos(a2 * 3), 0.6 + rnd.uniform(0, 0.12))
        ip.rod("Stem", [(-0.28, -0.38, 0.36), top], 0.005, stem)
        m = rnd.choice(pet)
        for p in range(6):
            b = p / 6 * math.tau
            pt = ss.stud("Petal", (top[0] + 0.022 * math.cos(b), top[1] + 0.022 * math.sin(b), top[2]), 0.016, m)
            pt.scale = (1.6, 0.8, 0.4)
            pt.rotation_euler.z = b
        ss.stud("Heart", top, 0.01, k.mat("Heart", (0.96, 0.74, 0.22)))
    gold = shades("RiceGold", (0.80, 0.66, 0.34), rnd, 3, 0.06)
    for i in range(40):  # the sheaf leaning on the stone's side
        a2 = rnd.uniform(0, math.tau)
        r2 = rnd.uniform(0.0, 0.06)
        bx, by = 0.42 + math.cos(a2) * r2, 0.05 + math.sin(a2) * r2
        tip = (bx - 0.2 + rnd.uniform(-0.05, 0.05), by + rnd.uniform(-0.08, 0.08), 0.95 + rnd.uniform(-0.05, 0.05))
        ip.rod("Stalk", [(bx, by, 0.12), (bx - 0.12, by, 0.75), tip], 0.006, rnd.choice(gold))
        for g in range(5):
            gg = ss.stud("Grain", (tip[0] + 0.02 * g, tip[1], tip[2] - 0.04 * g), 0.011, rnd.choice(gold))
            gg.scale = (0.8, 0.8, 1.6)
    rp.rope_ring("SheafTie", (0.34, 0.05, 0), 0.07, 0.016, k.mat("Rope", (0.70, 0.60, 0.40), grain=True), z=0.62)
    lichen(rnd, (0.0, 0.05, 0.25), 0.3, 1.0, n=16)
    rp.moss_on(rnd, (0.0, 0.0, 0.0), 0.6, 0.25, moss, n=8)
    flowers(rnd, (0.0, 0.0), 0.9, 8)
    return "decor_farm_monument"


def decor_golden_koi_pond():
    """A garden koi pond: an irregular shore of natural stones of many sizes (some big and flat, set as seats, some small
    pebbles between), moss and low ferns in the gaps, clear green water over a dark bed with pebbles, golden and orange
    koi of real length, water lilies with notched pads and an open flower, irises at one edge, and a weathered plank
    bridge of two boards on stone posts across the narrow end."""
    k.reset()
    rnd = random.Random(1312)
    stones = shades("Stone", (0.56, 0.55, 0.50), rnd, 6, 0.08)
    moss = k.mat("Moss", (0.36, 0.50, 0.22))

    def shore(a):
        return 1.25 + 0.25 * math.sin(a * 2 + 0.6) + 0.12 * math.sin(a * 5 + 1.3)
    a = 0.0
    while a < math.tau:  # the shore: big and small stones alternating, never even
        big = rnd.random() < 0.45
        sz = (rnd.uniform(0.5, 0.8), rnd.uniform(0.4, 0.6), rnd.uniform(0.22, 0.38)) if big else (rnd.uniform(0.2, 0.32), rnd.uniform(0.18, 0.28), rnd.uniform(0.1, 0.18))
        r = shore(a) + rnd.uniform(-0.05, 0.08)
        st = ip.srock("ShoreStone", sz, (math.cos(a) * r, math.sin(a) * r * 0.8, 0.0), rnd.choice(stones), rnd, sink=0.35)
        if big and rnd.random() < 0.6:
            rp.moss_on(rnd, (math.cos(a) * r, math.sin(a) * r * 0.8, 0.0), sz[0] * 0.5, sz[2], moss, n=3)
        a += (0.42 if big else 0.22) / max(1.0, r) * 1.6
    bed = k.mat("PondBed", (0.22, 0.26, 0.20))
    bedo = ip.soft(k.lathe("PondBed", [(0.0, -0.4), (1.05, -0.4), (1.12, -0.05), (0.0, -0.05)], (0, 0, 0), bed, verts=40))
    bedo.scale = (1.05, 0.85, 1.0)
    for i in range(40):  # pebbles on the bed
        a2, d2 = rnd.uniform(0, math.tau), 1.1 * math.sqrt(rnd.random())
        ip.srock("Pebble", (0.06, 0.05, 0.03), (math.cos(a2) * d2, math.sin(a2) * d2 * 0.8, -0.38), rnd.choice(stones), rnd, sink=0.3, detail=1)
    koi = [k.mat("Koi", c) for c in ((0.96, 0.66, 0.14), (0.98, 0.78, 0.26), (0.94, 0.44, 0.12))]
    white = k.mat("KoiWhite", (0.97, 0.95, 0.9))
    for i in range(6):  # the koi, each its own length and curve, swimming just under the surface
        a2, d2 = rnd.uniform(0, math.tau), rnd.uniform(0.15, 0.9)
        x, y, yaw = math.cos(a2) * d2, math.sin(a2) * d2 * 0.75, rnd.uniform(0, math.tau)
        L = rnd.uniform(0.28, 0.4)
        bend = rnd.uniform(-0.25, 0.25)
        pts, widths = [], []
        for q in range(17):
            t = q / 16
            ang = yaw + bend * (t - 0.5) * 2
            pts.append((x + math.cos(ang) * (t - 0.5) * L, y + math.sin(ang) * (t - 0.5) * L, -0.03 + 0.01 * math.sin(t * math.pi)))
        m = rnd.choice(koi)
        for q in range(16):
            t = (q + 0.5) / 16
            w = 0.05 * math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) + 0.008
            ip.rod("KoiBody", [pts[q], pts[q + 1]], w * L / 0.35, m)
        tail = pts[0]
        ang = yaw - bend
        for sd in (-1, 1):
            ip.rod("KoiTail", [tail, (tail[0] - math.cos(ang + sd * 0.5) * 0.08, tail[1] - math.sin(ang + sd * 0.5) * 0.08, tail[2])], 0.012, m)
        if i % 2:
            p2 = pts[10]
            ss.stud("KoiPatch", (p2[0], p2[1], p2[2] + 0.02), 0.035, white).scale = (1.4, 0.8, 0.4)
    water = k.mat("PondWater", (0.30, 0.48, 0.42))
    wo = ip.soft(k.cyl("PondWater", 1.12, 0.01, (0, 0, 0.0), water, verts=48))
    wo.scale = (1.05, 0.85, 1.0)
    pad = shades("LilyPad", (0.30, 0.48, 0.22), rnd, 4, 0.06)
    for i in range(9):  # lily pads: round with their notch, each its size and tilt, some edges turned brown
        a2, d2 = rnd.uniform(0, math.tau), rnd.uniform(0.3, 1.05)
        r = rnd.uniform(0.08, 0.17)
        cxp, cyp = math.cos(a2) * d2, math.sin(a2) * d2 * 0.8
        notch = rnd.uniform(0, math.tau)
        ring = [(cxp + math.cos(notch + 0.35 + t * (math.tau - 0.7)) * r, cyp + math.sin(notch + 0.35 + t * (math.tau - 0.7)) * r, 0.015) for t in [j / 16 for j in range(17)]]
        ss.loft("LilyPad", [[(cxp, cyp, 0.016)] * 17, ring], [rnd.choice(pad)], solid=0.005)
    pink = [k.mat("LilyPetal", c) for c in ((0.98, 0.80, 0.86), (0.99, 0.90, 0.93))]
    for layer, (n, r, tilt) in enumerate(((8, 0.07, 0.9), (8, 0.055, 0.5), (6, 0.035, 0.2))):
        for j in range(n):
            b = j / n * math.tau + layer * 0.3
            pt = ss.stud("LilyPetal", (0.55 + math.cos(b) * r, -0.25 + math.sin(b) * r, 0.04 + 0.02 * layer), 0.035, pink[layer % 2])
            pt.scale = (1.6, 0.7, 0.35)
            pt.rotation_euler = (0, -tilt, b)
    ss.stud("LilyHeart", (0.55, -0.25, 0.09), 0.02, k.mat("Stamens", (0.98, 0.80, 0.30)))
    iris_leaf = shades("IrisLeaf", (0.30, 0.50, 0.26), rnd, 3, 0.05)
    iris = k.mat("IrisPetal", (0.42, 0.34, 0.70))
    for i in range(5):  # irises at the far edge: sword leaves and purple flowers
        x0, y0 = -1.1 + 0.15 * i, 0.75 + rnd.uniform(-0.05, 0.05)
        for l in range(5):
            ip.rod("IrisLeaf", [(x0, y0, 0.0), (x0 + rnd.uniform(-0.08, 0.08), y0 + rnd.uniform(-0.05, 0.05), rnd.uniform(0.45, 0.7))], 0.012, rnd.choice(iris_leaf))
        if i % 2 == 0:
            top = (x0, y0, 0.72)
            for p in range(3):
                b = p / 3 * math.tau
                pt = ss.stud("IrisPetal", (top[0] + 0.03 * math.cos(b), top[1] + 0.03 * math.sin(b), top[2] - 0.02), 0.03, iris)
                pt.scale = (1.8, 0.8, 0.4)
                pt.rotation_euler = (0, 0.6, b)
    # the plank bridge: two weathered boards on four squat stone posts across the narrow end
    planks = shades("WoodPlank", (0.50, 0.44, 0.36), rnd, 3, 0.05)
    for sd in (-1, 1):
        ip.sbox("BridgePlank", (0.16, 1.1, 0.06), (1.3 + sd * 0.085, 0.0, 0.26), rnd.choice(planks), r=0.015, rot=(rnd.uniform(-0.02, 0.02), 0, 0.03 * sd))
    for sy in (-0.5, 0.5):
        ip.srock("BridgeStone", (0.36, 0.3, 0.3), (1.3, sy, 0.0), rnd.choice(stones), rnd, sink=0.1)
    flowers(rnd, (-1.4, -0.9), 0.3, 4)
    return "decor_golden_koi_pond"


def decor_market_gate_arch():
    k.reset()
    rnd = random.Random(1303)
    wood = shades("WoodPost", (0.40, 0.28, 0.20), rnd, 3, 0.04)
    stone = shades("Stone", STONE, rnd, 3, 0.05)
    W, H = 3.6, 3.4
    for sd in (-1, 1):
        ip.soft(k.lathe("PostBase", [(0.0, 0.0), (0.28, 0.0), (0.3, 0.08), (0.24, 0.35), (0.0, 0.35)], (sd * W / 2, 0, 0), stone[0], verts=20))
        ss.cyl("Post", 0.14, H, (sd * W / 2, 0, H / 2 + 0.3), rnd.choice(wood), verts=20)
    ip.sbox("Lintel", (W + 0.8, 0.26, 0.28), (0, 0, H + 0.35), rnd.choice(wood), r=0.06)
    ip.sbox("TieBeam", (W + 0.3, 0.18, 0.18), (0, 0, H - 0.6), rnd.choice(wood), r=0.05)
    tiles = shades("Tile", (0.34, 0.36, 0.40), rnd, 3, 0.04)
    ss.tile_roof_soft(rnd, W + 0.6, 0.5, 0.35, (0, 0, H + 0.5), tiles, tiles[0], overhang=0.25)
    ip.sbox("NameBoard", (1.4, 0.1, 0.5), (0, -0.14, H - 0.15), rnd.choice(wood), r=0.03)
    ip.sbox("NameBoardFace", (1.25, 0.11, 0.38), (0, -0.145, H - 0.15), k.mat("BoardWood", (0.88, 0.74, 0.52), grain=True), r=0.02)
    red = k.mat("ChochinRed", (0.92, 0.32, 0.24), glow=True)
    white = k.mat("ChochinWhite", (0.99, 0.95, 0.86), glow=True)
    cap = k.mat("ChochinCap", (0.12, 0.10, 0.09))
    rope = k.mat("Rope", (0.30, 0.24, 0.2))
    for row, zz in enumerate((H - 0.45, H - 1.15)):  # two rows of lanterns, red and white by turns, hanging from cords
        n = 6 if row == 0 else 5
        for i in range(n):
            x = -W / 2 + 0.35 + (W - 0.7) * (i + (0.5 if row else 0.0)) / (n - 1 + (1 if row else 0))
            if row:
                x = -W / 2 + 0.35 + (W - 0.7) * (i + 0.5) / n
            ip.rod("Cord", [(x, -0.02, H - 0.55 if row == 0 else H - 0.65), (x, -0.02, zz + 0.38)], 0.006, rope)
            rp.chochin(rnd, (x, -0.02, zz), 0.14, 0.34, red if (i + row) % 2 == 0 else white, cap)
    ip.rod("LanternLine", [(-W / 2, -0.02, H - 0.62), (0, -0.02, H - 0.72), (W / 2, -0.02, H - 0.62)], 0.012, rope)
    for sd in (-1, 1):  # paper streamers down the posts
        for f in range(5):
            ip.sbox("Streamer", (0.05, 0.015, 0.22), (sd * (W / 2 + 0.16), -0.05, H - 0.4 - 0.2 * f), k.mat("Shide", (0.98, 0.97, 0.93)), r=0.006,
                    rot=(0, 0.1 * (f % 2), 0))
    flowers(rnd, (-W / 2, -0.5), 0.35, 5)
    flowers(rnd, (W / 2, -0.5), 0.35, 5)
    return "decor_market_gate_arch"


def decor_festival_boat():
    k.reset()
    rnd = random.Random(1304)
    strakes = shades("WoodStrake", (0.62, 0.44, 0.28), rnd, 4, 0.05)
    L, B = 2.2, 0.8

    def hw(x):
        return max(0.08, B * (1 - (abs(x) / L) ** 2.4))
    stations = [-L + 2 * L * i / 20 for i in range(21)]
    for sd in (-1, 1):
        for s in range(5):
            f0, f1 = s / 5, (s + 1) / 5
            ss.loft("Strake", [[(x, sd * hw(x) * (0.55 + 0.45 * f0), -0.2 + 0.6 * f0 + 0.15 * (abs(x) / L) ** 2),
                                (x, sd * hw(x) * (0.55 + 0.45 * f1), -0.2 + 0.6 * f1 + 0.15 * (abs(x) / L) ** 2)] for x in stations], [rnd.choice(strakes)], solid=0.03)
        ss.sweep("Gunwale", [(x, sd * (hw(x) + 0.02), 0.42 + 0.15 * (abs(x) / L) ** 2) for x in stations[1:-1]], 0.07, 0.07, k.mat("Vermilion", (0.84, 0.28, 0.18)))
    for i in range(10):
        ip.sbox("Plank", (0.2, 1.2, 0.03), (-1.0 + 0.22 * i, 0, 0.1), rnd.choice(strakes), r=0.01)
    # the red canopy on four posts, its tasselled edge
    red = k.mat("Canopy", (0.84, 0.24, 0.20))
    for x in (-0.55, 0.55):
        for y in (-0.45, 0.45):
            ss.cyl("CanopyPost", 0.03, 1.1, (x, y, 0.65), k.mat("Lacquer", (0.12, 0.10, 0.09)), verts=10)
    rings = [[(x, y, 1.2 + 0.18 * (1 - abs(y) / 0.55) ** 0.6) for y in [j / 8 * 1.1 - 0.55 for j in range(9)]] for x in [-0.7, -0.35, 0.0, 0.35, 0.7]]
    ss.loft("Canopy", rings, [red], solid=0.03)
    gold = k.mat("Tassel", (0.94, 0.76, 0.30))
    for x in [-0.65 + i * 0.13 for i in range(11)]:
        for sd in (-1, 1):
            ip.rod("Fringe", [(x, sd * 0.56, 1.2), (x, sd * 0.58, 1.08)], 0.012, gold)
    # the drum on its stand; lanterns at bow and stern; streamers in five colours
    ip.soft(k.lathe("Drum", [(0.0, 0.0), (0.2, 0.0), (0.24, 0.15), (0.2, 0.3), (0.0, 0.3)], (0, 0, 0.32), k.mat("DrumBody", (0.62, 0.30, 0.18), grain=True), verts=20)).rotation_euler = (math.pi / 2, 0, 0)
    for sd in (-1, 1):
        ss.cyl("DrumHead", 0.2, 0.015, (0, sd * 0.15, 0.47), k.mat("Hide", (0.95, 0.90, 0.80)), verts=20, rot=(math.pi / 2, 0, 0))
        for i in range(12):
            a = i / 12 * math.tau
            ss.stud("DrumTack", (0.21 * math.cos(a), sd * 0.16, 0.47 + 0.21 * math.sin(a)), 0.012, gold, facing=(math.pi / 2, 0, 0))
    paper = k.mat("ChochinPaper", (0.98, 0.62, 0.30), glow=True)
    cap = k.mat("ChochinCap", (0.12, 0.10, 0.09))
    for x in (-L + 0.25, L - 0.25):
        ss.cyl("LanternPole", 0.025, 0.9, (x, 0, 0.75), k.mat("Bamboo", (0.70, 0.66, 0.40)), verts=10)
        rp.chochin(rnd, (x, 0, 1.0), 0.13, 0.32, paper, cap)
    colours = [k.mat("Streamer", c) for c in ((0.84, 0.24, 0.20), (0.98, 0.82, 0.30), (0.30, 0.56, 0.36), (0.28, 0.40, 0.66), (0.97, 0.96, 0.92))]
    for i in range(10):
        x = -0.65 + i * 0.145
        ip.sbox("Streamer", (0.05, 0.01, 0.3), (x, -0.57, 1.0), colours[i % 5], r=0.004, rot=(0.12, 0, 0))
    return "decor_festival_boat"


def decor_mountain_shrine():
    k.reset()
    rnd = random.Random(1305)
    stones = shades("Stone", STONE, rnd, 4, 0.06)
    moss = k.mat("Moss", (0.40, 0.54, 0.26))
    wood = shades("WoodShrine", (0.56, 0.40, 0.26), rnd, 3, 0.04)
    ip.srock("Boulder", (1.6, 1.2, 1.0), (0.6, 0.9, 0.0), stones[0], rnd, sink=0.2)
    rp.moss_on(rnd, (0.6, 0.9, 0.0), 0.8, 0.9, moss, n=8)
    for i in range(3):  # a stone base in two courses
        ip.sbox("BaseStone", (1.1 - 0.15 * i, 0.9 - 0.15 * i, 0.18), (0, 0, 0.09 + 0.18 * i), rnd.choice(stones), r=0.05)
    z = 0.54
    ip.sbox("HokoraBody", (0.6, 0.5, 0.5), (0, 0, z + 0.25), rnd.choice(wood), r=0.03)
    for sd in (-1, 1):
        ss.cyl("HokoraPost", 0.035, 0.55, (sd * 0.3, -0.25, z + 0.27), rnd.choice(wood), verts=10)
    ip.sbox("HokoraDoor", (0.36, 0.02, 0.34), (0, -0.255, z + 0.22), k.mat("Dark", (0.12, 0.10, 0.09)), r=0.01)
    for f in (-0.09, 0.0, 0.09):
        ip.sbox("DoorBar", (0.02, 0.03, 0.34), (f, -0.27, z + 0.22), rnd.choice(wood), r=0.008)
    roof = shades("Bark", (0.38, 0.26, 0.20), rnd, 3, 0.04)  # a hinoki-bark roof: one curved surface with rolled edges
    rings = []
    for q in range(9):
        t = q / 8 * 2 - 1
        rings.append([(x, t * 0.48, z + 0.55 + 0.28 * (1 - abs(t)) ** 0.8 - 0.06 * abs(t) ** 4) for x in [-0.45 + 0.9 * j / 8 for j in range(9)]])
    ss.loft("HokoraRoof", rings, roof, solid=0.06, face_mat=lambda i, j: (i // 3) % 3)
    for sd in (-1, 1):
        ip.rod("RoofEdge", [(x, sd * 0.49, z + 0.49) for x in [-0.46 + 0.92 * j / 8 for j in range(9)]], 0.035, roof[0])
    ip.rod("RoofRidge", [(-0.48, 0, z + 0.84), (0.48, 0, z + 0.84)], 0.045, roof[1])
    for sd in (-1, 1):
        ip.rod("Chigi", [(sd * 0.4, 0, z + 0.8), (sd * 0.5, 0, z + 1.0)], 0.02, roof[1])
    # the bell over the door, its red-white rope
    ip.soft(k.lathe("Bell", [(0.0, 0.0), (0.06, 0.0), (0.065, 0.04), (0.04, 0.09), (0.0, 0.1)], (0, -0.33, z + 0.45), k.mat("Brass", (0.82, 0.66, 0.32)), verts=14))
    for st in range(3):
        m = k.mat("BellRope", (0.84, 0.24, 0.2) if st % 2 == 0 else (0.97, 0.96, 0.92))
        ip.rod("BellRope", [(0.01 * st - 0.01, -0.33, z + 0.45), (0.01 * st - 0.01 + 0.005, -0.34, 0.25)], 0.012, m)
    red = k.mat("ToriiRed", (0.86, 0.30, 0.20))
    black = k.mat("ToriiBlack", (0.14, 0.12, 0.11))
    before = set(bpy.data.objects)
    ip.torii(rnd, (0, 0, 0.0), 2.0, 2.4, red, black)  # (built full size, so its posts and beam keep a real torii's thickness, then scaled)
    for o in set(bpy.data.objects) - before:
        o.scale = tuple(v * 0.5 for v in o.scale)
        o.location = (o.location[0] * 0.5, o.location[1] * 0.5 - 1.6, o.location[2] * 0.5)
    ls = shades("LanternStone", STONE, rnd, 3, 0.04)
    ip.stone_lantern_small(rnd, (-0.75, -0.6, 0.0), ls, True, moss)
    fern = shades("Fern", (0.36, 0.56, 0.26), rnd, 3, 0.05)
    for i in range(7):
        a = rnd.uniform(0, math.tau)
        x, y = math.cos(a) * rnd.uniform(0.8, 1.3), math.sin(a) * rnd.uniform(0.8, 1.3)
        for f in range(6):
            b = f / 6 * math.tau
            ip.rod("Frond", [(x, y, 0.02), (x + 0.15 * math.cos(b), y + 0.15 * math.sin(b), 0.24), (x + 0.3 * math.cos(b), y + 0.3 * math.sin(b), 0.12)], 0.02, rnd.choice(fern))
    return "decor_mountain_shrine"


def decor_mountain_pet():
    k.reset()
    rnd = random.Random(1306)
    straw = shades("Straw", (0.86, 0.74, 0.46), rnd, 3, 0.05)
    ip.soft(k.lathe("Cushion", [(0.0, 0.0), (0.34, 0.0), (0.4, 0.05), (0.38, 0.12), (0.3, 0.15), (0.0, 0.14)], (0, 0, 0), straw[0], verts=24))
    for ring in range(4):  # coiled straw rope round its rim
        rp.rope_ring("CushionCoil", (0, 0, 0), 0.39 - 0.07 * ring, 0.025, rnd.choice(straw), z=0.1 + 0.01 * ring, n=28)
    hare = ss.place_model("res://../assets/models/animals/white_hare_a.glb", (0, 0, 0.13), 0.45, yaw=-math.pi / 2)
    if hare is None:
        print("no white hare model")
    flowers(rnd, (0.0, 0.0), 0.6, 0)
    for i in range(5):  # a few mountain berries and a leaf beside it, a gift
        ss.stud("Berry", (0.32 + 0.04 * (i % 3), -0.22 + 0.04 * (i // 3), 0.02), 0.03, k.mat("Berry", (0.62, 0.12, 0.24)))
    return "decor_mountain_pet"


MODELS = {f.__name__: f for f in (decor_farm_monument, decor_golden_koi_pond, decor_market_gate_arch, decor_festival_boat, decor_mountain_shrine,
                                   decor_mountain_pet)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        out = MODELS[name]()
        if os.environ.get("RENDER_TO"):  # (D1276's realistic icon render)
            import icon_render
            icon_render.render(os.path.join(os.environ["RENDER_TO"], "catalog_" + out + ".png"))
            continue
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("MODEL", out, "objects", len(bpy.data.objects), "triangles", tris)
