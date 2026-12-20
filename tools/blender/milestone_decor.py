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


def decor_farm_monument():
    k.reset()
    rnd = random.Random(1301)
    stone = shades("Stone", STONE, rnd, 4, 0.05)
    moss = k.mat("Moss", (0.40, 0.54, 0.26))
    ip.sbox("Plinth", (1.0, 1.0, 0.35), (0, 0, 0.175), stone[0], r=0.08)
    ip.sbox("PlinthMid", (0.82, 0.82, 0.45), (0, 0, 0.575), stone[1], r=0.07)
    ip.sbox("PlinthTop", (0.92, 0.92, 0.1), (0, 0, 0.85), stone[2], r=0.04)
    for sd in (-1, 1):  # carved rice ears on the plinth's front, in relief
        ip.rod("CarvedStem", [(sd * 0.25, -0.415, 0.4), (sd * 0.18, -0.42, 0.62), (sd * 0.05, -0.42, 0.72)], 0.018, stone[3])
        for g in range(6):
            t = g / 6
            ss.stud("CarvedGrain", (sd * (0.22 - 0.15 * t), -0.43, 0.48 + 0.22 * t), 0.022, stone[3], facing=(math.pi / 2, 0, 0))
    z = 0.9
    # the farmer spirit: a round seated body in a straw raincoat (layers of straw), a round head under a wide hat
    ip.soft(k.lathe("Body", [(0.0, 0.0), (0.3, 0.0), (0.32, 0.12), (0.27, 0.36), (0.18, 0.55), (0.0, 0.6)], (0, 0, z), stone[1], verts=24))
    straw = shades("StrawStone", (0.72, 0.68, 0.58), rnd, 3, 0.03)
    for row in range(6):  # the mino coat: rows of fine straw hanging down, layered like a real raincoat
        rr = 0.29 - 0.02 * row
        for i in range(40):
            a = i / 40 * math.tau + row * 0.07
            ln = rnd.uniform(0.14, 0.2)
            z0 = z + 0.52 - 0.08 * row
            ip.rod("Mino", [(math.cos(a) * rr * 0.92, math.sin(a) * rr * 0.92, z0), (math.cos(a) * rr * 1.06, math.sin(a) * rr * 1.06, z0 - ln)], 0.009, rnd.choice(straw))
    ip.soft(k.lathe("Head", [(0.0, -0.13), (0.11, -0.11), (0.14, 0.0), (0.11, 0.1), (0.0, 0.13)], (0, 0, z + 0.74), stone[2], verts=20))
    ip.soft(k.lathe("Hat", [(0.0, 0.0), (0.34, 0.0), (0.33, 0.03), (0.12, 0.14), (0.04, 0.2), (0.0, 0.21)], (0, 0, z + 0.8), stone[0], verts=24))
    ink = k.mat("Carving", (0.42, 0.40, 0.36))
    for sd in (-1, 1):  # a calm carved face: closed eyes, a smile
        ip.rod("Eye", [(sd * 0.07, -0.125, z + 0.77), (sd * 0.045, -0.135, z + 0.76), (sd * 0.02, -0.125, z + 0.77)], 0.008, ink)
    ip.rod("Smile", [(-0.035, -0.13, z + 0.7), (0.0, -0.138, z + 0.69), (0.035, -0.13, z + 0.7)], 0.008, ink)
    # the rice sheaf in its arms: many stalks tied in the middle, grain heads bowing
    gold = shades("RiceGold", (0.88, 0.74, 0.38), rnd, 3, 0.05)
    rope = k.mat("Rope", (0.78, 0.66, 0.42), grain=True)
    for i in range(28):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.0, 0.07)
        bx, by = 0.12 + math.cos(a) * r, -0.22 + math.sin(a) * r
        ip.rod("Stalk", [(bx, by, z + 0.2), (bx + 0.01, by - 0.02, z + 0.55), (bx + 0.1 * math.cos(a), by - 0.12, z + 0.72)], 0.008, rnd.choice(gold))
        for g in range(4):
            ss.stud("Grain", (bx + 0.1 * math.cos(a) + 0.02 * g, by - 0.12 - 0.02 * g, z + 0.7 - 0.03 * g), 0.012, rnd.choice(gold))
    rp.rope_ring("SheafTie", (0.12, -0.22, 0), 0.08, 0.018, rope, z=z + 0.4)
    # offerings: a little tray of rice balls, a sake jar; moss; flowers round the plinth
    tray = k.mat("Tray", (0.58, 0.36, 0.22), grain=True)
    ip.sbox("Tray", (0.36, 0.22, 0.04), (0, -0.7, 0.02), tray, r=0.015)
    for i in range(3):
        ip.soft(k.lathe("Onigiri", [(0.0, 0.0), (0.05, 0.0), (0.045, 0.04), (0.0, 0.07)], (-0.1 + 0.1 * i, -0.7, 0.04), k.mat("Rice", (0.97, 0.96, 0.93)), verts=3))
    ip.soft(k.lathe("Sake", [(0.0, 0.0), (0.06, 0.0), (0.07, 0.1), (0.03, 0.18), (0.035, 0.22), (0.0, 0.22)], (0.32, -0.65, 0.0), k.mat("Jar", (0.92, 0.9, 0.84)), verts=14))
    rp.moss_on(rnd, (0.0, 0.0, 0.0), 0.5, 0.35, moss, n=6)
    flowers(rnd, (0.0, 0.0), 1.0, 14)
    return "decor_farm_monument"


def decor_golden_koi_pond():
    k.reset()
    rnd = random.Random(1302)
    stones = shades("Stone", STONE, rnd, 5, 0.07)
    R = 1.3
    for i in range(20):  # the rim: smooth stones one by one
        a = i / 20 * math.tau
        ip.srock("RimStone", (rnd.uniform(0.42, 0.55), rnd.uniform(0.35, 0.45), rnd.uniform(0.22, 0.3)), (math.cos(a) * R, math.sin(a) * R, 0.0), rnd.choice(stones), rnd, sink=0.3)
    ip.soft(k.lathe("PondBed", [(0.0, -0.35), (R, -0.35), (R, -0.05), (0.0, -0.05)], (0, 0, 0), k.mat("PondBed", (0.38, 0.42, 0.34)), verts=32))
    water = k.mat("PondWater", (0.42, 0.66, 0.66))
    ip.soft(k.cyl("Water", R * 0.98, 0.02, (0, 0, 0.06), water, verts=40))
    gold = [k.mat("Koi", c) for c in ((0.98, 0.72, 0.18), (1.0, 0.82, 0.30), (0.96, 0.62, 0.16))]
    white = k.mat("KoiWhite", (0.98, 0.96, 0.9))
    for i in range(5):  # golden koi: a tapering body, a split tail, side fins, a white patch on some
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0.2, 0.85)
        x, y, yaw = math.cos(a) * d, math.sin(a) * d, rnd.uniform(0, math.tau)
        fx, fy = math.cos(yaw), math.sin(yaw)
        m = rnd.choice(gold)
        ip.soft(k.lathe("KoiBody", [(0.0, -0.16), (0.04, -0.1), (0.055, 0.02), (0.035, 0.12), (0.0, 0.17)], (x, y, 0.06), m, verts=12)).rotation_euler = (math.pi / 2, 0, yaw - math.pi / 2)
        for sd in (-1, 1):
            ip.rod("KoiTail", [(x - fx * 0.15, y - fy * 0.15, 0.07), (x - fx * 0.24 - fy * sd * 0.05, y - fy * 0.24 + fx * sd * 0.05, 0.075)], 0.022, m)
            ip.rod("KoiFin", [(x + fx * 0.03, y + fy * 0.03, 0.065), (x + fx * 0.0 - fy * sd * 0.08, y + fy * 0.0 + fx * sd * 0.08, 0.065)], 0.012, m)
        if i % 2:
            ss.stud("KoiPatch", (x + fx * 0.04, y + fy * 0.04, 0.105), 0.03, white)
    pad = shades("LotusPad", (0.36, 0.58, 0.30), rnd, 3, 0.05)
    for i in range(7):  # lotus pads, each its own size, a notch; buds and one open flower
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0.3, 1.0)
        r = rnd.uniform(0.1, 0.18)
        p = ip.soft(k.cyl("LotusPad", r, 0.012, (math.cos(a) * d, math.sin(a) * d, 0.08), rnd.choice(pad), verts=20))
        p.rotation_euler = (rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), rnd.uniform(0, math.tau))
    pink = [k.mat("Lotus", c) for c in ((0.97, 0.76, 0.82), (0.98, 0.88, 0.9))]
    for j in range(8):
        b = j / 8 * math.tau
        p = ip.soft(k.lathe("LotusPetal", [(0.0, 0.0), (0.04, 0.02), (0.035, 0.09), (0.0, 0.11)], (0.45 + 0.03 * math.cos(b), -0.3 + 0.03 * math.sin(b), 0.09), pink[j % 2], verts=8))
        p.rotation_euler = (0.6 * math.cos(b + math.pi / 2), 0.6 * math.sin(b - math.pi / 2), b)
    ss.stud("LotusHeart", (0.45, -0.3, 0.14), 0.03, k.mat("Seedpod", (0.96, 0.84, 0.36)))
    ip.soft(k.lathe("LotusBud", [(0.0, 0.0), (0.035, 0.03), (0.03, 0.09), (0.0, 0.13)], (-0.5, 0.4, 0.08), pink[0], verts=10))
    # the little arched bridge across one side
    wood = shades("WoodBridge", (0.80, 0.30, 0.20), rnd, 2, 0.03)
    deck = []
    for i in range(9):
        t = i / 8
        deck.append((-0.9 + 1.8 * t, -0.75, 0.25 + 0.25 * math.sin(math.pi * t)))
    for i, p in enumerate(deck):
        ip.sbox("BridgePlank", (0.18, 0.5, 0.04), p, rnd.choice(shades("WoodPlank", (0.62, 0.46, 0.30), rnd, 3, 0.05)), r=0.012,
                rot=(0, -math.atan2(0.25 * math.pi * math.cos(math.pi * i / 8), 1.8), 0))
    for sd in (-1, 1):
        ip.rod("BridgeRail", [(p[0], p[1] + sd * 0.24, p[2] + 0.28) for p in deck], 0.025, wood[0])
        for p in deck[::2]:
            ss.cyl("RailPost", 0.025, 0.28, (p[0], p[1] + sd * 0.24, p[2] + 0.14), wood[1], verts=10)
    flowers(rnd, (0.0, 1.6), 0.5, 6)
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
    ip.torii(rnd, (0, -2.2, 0.0), 0.8, 1.1, red, black)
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
