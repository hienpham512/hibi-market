"""Polish-05 (D1275): the new goods' pictures in the soft realistic style: the trade partners' spices, coconut, cocoa,
coffee beans and books, and the island's shikwasa, pineapple, goya and reef fish. Real parts, every piece its own size,
shade and turn; soft edges, smooth shading. The models only make the pictures (assets/ui/art/items/<id>.png).

  ICON_OUT=<dir> blender -b --factory-startup --python tools/blender/new_goods.py -- [ids]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
import real_props as rp  # noqa: E402
import sea_ships as ss  # noqa: E402
import island_p5 as ip  # noqa: E402

OUT = os.environ.get("ICON_OUT", os.path.abspath("assets/models/items_src"))


def jit(c, rnd, a=0.06):
    return rp.jit(c, rnd, a)


def mats(name, c, rnd, n=4, a=0.06):
    return [k.mat(name, jit(c, rnd, a)) for _ in range(n)]


def bumpy(name, r, loc, mat, rnd, sc=(1, 1, 1), amp=0.08, detail=3):
    """A round fruit or bean with its own gentle unevenness (never a perfect ball), shaded smooth."""
    o = rp.rock(name, (2 * r * sc[0], 2 * r * sc[1], 2 * r * sc[2]), loc, mat, rnd, sink=0.0, detail=detail)
    from mathutils import noise, Vector
    seed = Vector((rnd.uniform(0, 40), rnd.uniform(0, 40), rnd.uniform(0, 40)))
    for v in o.data.vertices:
        v.co = v.co.normalized() * (1.0 + amp * noise.noise(v.co * 2.0 + seed))
    for p in o.data.polygons:
        p.use_smooth = True
    o.location.z = loc[2]
    return o


def spices():
    """A cloth sack of spice, its mouth rolled open: red chilli powder heaped, whole star anise, cinnamon quills and
    peppercorns spilled in front on a little wooden scoop."""
    k.reset()
    rnd = random.Random(1)
    sack = mats("Sack", (0.80, 0.68, 0.48), rnd, 3, 0.04)
    ip.soft(k.lathe("Sack", [(0.0, 0.0), (0.16, 0.0), (0.2, 0.06), (0.21, 0.2), (0.18, 0.28), (0.2, 0.31), (0.0, 0.31)], (0, 0, 0), sack[0], verts=28))
    for i in range(14):  # the cloth's folds
        a = i / 14 * math.tau
        ip.rod("SackFold", [(math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), (math.cos(a) * 0.212, math.sin(a) * 0.212, 0.2)], 0.008, sack[1 + i % 2])
    rp.rope_ring("SackRoll", (0, 0, 0), 0.19, 0.03, sack[1], z=0.3)
    red = mats("Chilli", (0.80, 0.22, 0.12), rnd, 3, 0.05)
    ip.soft(k.lathe("Heap", [(0.0, 0.0), (0.18, 0.0), (0.12, 0.06), (0.0, 0.1)], (0, 0, 0.28), red[0], verts=24))
    for i in range(40):  # grains on the heap
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0, 0.16)
        ss.stud("Grain", (math.cos(a) * d, math.sin(a) * d, 0.28 + 0.1 * (1 - d / 0.18)), 0.008, rnd.choice(red))
    brown = mats("Cinnamon", (0.56, 0.32, 0.18), rnd, 3, 0.05)
    for i in range(3):  # cinnamon quills: curled bark rolls
        y = 0.24 + 0.04 * i
        ss.cyl("Quill", 0.022, 0.2, (0.1 - 0.05 * i, -y, 0.025 + 0.02 * (i == 1)), rnd.choice(brown), verts=12, rot=(0, math.pi / 2, 0.3 * i))
    anise = mats("Anise", (0.42, 0.24, 0.16), rnd, 2, 0.04)
    for j, (x, y) in enumerate(((-0.12, -0.26), (-0.22, -0.18))):
        for p in range(8):
            a = p / 8 * math.tau
            ip.soft(k.lathe("AnisePod", [(0.0, 0.0), (0.012, 0.01), (0.0, 0.05)], (x, y, 0.012), rnd.choice(anise), verts=8)).rotation_euler = (math.pi / 2, 0, a)
        ss.stud("AniseSeed", (x, y, 0.018), 0.009, k.mat("Seed", (0.72, 0.52, 0.30)))
    pepper = mats("Pepper", (0.18, 0.14, 0.12), rnd, 3, 0.05)
    for i in range(18):
        bumpy("Peppercorn", rnd.uniform(0.008, 0.011), (rnd.uniform(-0.05, 0.12), rnd.uniform(-0.35, -0.18), 0.01), rnd.choice(pepper), rnd, amp=0.15, detail=2)
    return "spices"


def coconut():
    """A whole coconut in its brown fibrous husk and one split half: hard shell, white flesh, a clear rim."""
    k.reset()
    rnd = random.Random(2)
    husk = mats("Husk", (0.48, 0.32, 0.18), rnd, 3, 0.05)
    o = bumpy("Coconut", 0.15, (0.0, 0.08, 0.14), husk[0], rnd, sc=(1.0, 0.92, 1.05), amp=0.05)
    for i in range(70):  # husk fibres
        a, b = rnd.uniform(0, math.tau), rnd.uniform(-1.2, 1.2)
        p = (0.15 * math.cos(a) * math.cos(b), 0.08 + 0.14 * math.sin(a) * math.cos(b), 0.14 + 0.155 * math.sin(b))
        ip.rod("Fibre", [p, (p[0] * 1.06, 0.08 + (p[1] - 0.08) * 1.06, 0.14 + (p[2] - 0.14) * 1.06 - 0.02)], 0.004, rnd.choice(husk))
    for e in range(3):  # its three eyes at the top
        a = e / 3 * math.tau
        ss.stud("Eye", (0.03 * math.cos(a), 0.08 + 0.03 * math.sin(a), 0.29), 0.012, k.mat("EyeDark", (0.22, 0.14, 0.10)))
    shell = k.mat("Shell", (0.36, 0.22, 0.14))
    flesh = k.mat("Flesh", (0.98, 0.97, 0.94))
    half = ip.soft(k.lathe("ShellHalf", [(0.0, -0.12), (0.08, -0.11), (0.12, -0.06), (0.13, 0.0), (0.11, 0.0), (0.1, -0.05), (0.06, -0.09), (0.0, -0.1)],
                           (0.2, -0.15, 0.12), shell, verts=28))
    half.rotation_euler = (0.5, 0.3, 0)
    fl = ip.soft(k.lathe("FleshHalf", [(0.0, -0.095), (0.06, -0.085), (0.1, -0.045), (0.115, 0.0), (0.0, 0.0)], (0.2, -0.15, 0.12), flesh, verts=28))
    fl.rotation_euler = (0.5, 0.3, 0)
    return "coconut"


def cocoa():
    """A ripe cocoa pod (ribbed, orange to red), one opened showing its white pulp, and roasted beans in front."""
    k.reset()
    rnd = random.Random(3)
    pod = k.mat("Pod", (0.90, 0.52, 0.16))
    p = ip.soft(k.lathe("CocoaPod", [(0.0, -0.17), (0.04, -0.15), (0.08, -0.06), (0.09, 0.03), (0.07, 0.11), (0.03, 0.16), (0.0, 0.18)], (0, 0.05, 0.09), pod, verts=10))
    p.rotation_euler = (0, math.pi / 2 - 0.15, 0.4)
    for r in range(10):  # its ribs
        a = r / 10 * math.tau
        pts = []
        for t in range(9):
            u = t / 8 * 2 - 1
            rr = 0.092 * math.sqrt(max(0.0, 1 - u * u)) + 0.004
            pts.append((u * 0.17, math.cos(a) * rr, math.sin(a) * rr))
        o = ip.rod("PodRib", pts, 0.012, k.mat("PodRib", (0.84, 0.38, 0.14)))
        o.location = (0, 0.05, 0.09)
        o.rotation_euler = (0, -0.15, 0.4)
    bean = mats("Bean", (0.36, 0.20, 0.13), rnd, 4, 0.05)
    for i in range(14):
        b = bumpy("Bean", 0.025, (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.25, -0.1), 0.012), rnd.choice(bean), rnd, sc=(1.0, 0.65, 0.4), amp=0.06, detail=2)
        b.rotation_euler.z = rnd.uniform(0, math.tau)
    pulp = k.mat("Pulp", (0.96, 0.92, 0.84))
    for i in range(6):
        bumpy("PulpSeed", 0.024, (0.2 + 0.03 * (i % 3), 0.15 + 0.04 * (i // 3), 0.03), pulp, rnd, sc=(1.0, 0.7, 0.6), amp=0.05, detail=2)
    return "cocoa"


def coffee_beans():
    """A woven jute sack folded down, full of roasted coffee beans (each with its centre crease), a scoop of beans."""
    k.reset()
    rnd = random.Random(4)
    jute = mats("Jute", (0.70, 0.56, 0.36), rnd, 3, 0.04)
    ip.soft(k.lathe("Sack", [(0.0, 0.0), (0.17, 0.0), (0.2, 0.05), (0.2, 0.17), (0.23, 0.2), (0.0, 0.2)], (0, 0, 0), jute[0], verts=28))
    for z in range(7):  # the weave's rows
        ss.cyl("Weave", 0.201, 0.008, (0, 0, 0.03 + 0.02 * z), rnd.choice(jute), verts=28)
    bean = mats("Coffee", (0.32, 0.18, 0.11), rnd, 4, 0.06)
    crease = k.mat("Crease", (0.16, 0.09, 0.06))

    def one(x, y, z, yaw):
        b = bumpy("CoffeeBean", 0.02, (x, y, z), rnd.choice(bean), rnd, sc=(1.0, 0.75, 0.5), amp=0.04, detail=2)
        b.rotation_euler = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), yaw)
        c = ip.rod("Crease", [(x - 0.016 * math.cos(yaw), y - 0.016 * math.sin(yaw), z + 0.009), (x + 0.016 * math.cos(yaw), y + 0.016 * math.sin(yaw), z + 0.009)], 0.003, crease)
        return b, c
    for i in range(70):
        a, d = rnd.uniform(0, math.tau), 0.18 * math.sqrt(rnd.random())
        one(math.cos(a) * d, math.sin(a) * d, 0.2 + 0.03 * (1 - d / 0.18) + rnd.uniform(0, 0.01), rnd.uniform(0, math.tau))
    wood = k.mat("Scoop", (0.70, 0.52, 0.32), grain=True)
    ip.soft(k.lathe("Scoop", [(0.0, 0.0), (0.06, 0.0), (0.07, 0.04), (0.06, 0.05), (0.0, 0.02)], (0.18, -0.2, 0.0), wood, verts=20))
    ss.cyl("ScoopHandle", 0.012, 0.15, (0.28, -0.2, 0.03), wood, verts=10, rot=(0, math.pi / 2, 0))
    for i in range(8):
        one(0.18 + rnd.uniform(-0.04, 0.04), -0.2 + rnd.uniform(-0.04, 0.04), 0.045, rnd.uniform(0, math.tau))
    return "coffee_beans"


def books():
    """A stack of old bound books (fukuro-toji): soft covers in indigo, ochre and green, white pages, stitched spines
    with their thread, a title slip (blank), tied with a cord."""
    k.reset()
    rnd = random.Random(5)
    covers = [k.mat("Cover", c) for c in ((0.24, 0.32, 0.52), (0.78, 0.60, 0.30), (0.36, 0.50, 0.38), (0.56, 0.24, 0.20))]
    paper = mats("Pages", (0.96, 0.93, 0.84), rnd, 3, 0.03)
    thread = k.mat("Thread", (0.95, 0.92, 0.82))
    z = 0.0
    for i in range(4):
        w, d, h = 0.3 + rnd.uniform(-0.02, 0.02), 0.22, 0.04 + rnd.uniform(0, 0.015)
        yaw = rnd.uniform(-0.12, 0.12)
        ip.sbox("Pages", (w - 0.012, d - 0.01, h - 0.008), (0, 0, z + h / 2), rnd.choice(paper), r=0.006, rot=(0, 0, yaw))
        c = covers[i % 4]
        for sd in (-1, 1):
            ip.sbox("Cover", (w, d, 0.006), (0, 0, z + h / 2 + sd * (h / 2 - 0.003)), c, r=0.003, rot=(0, 0, yaw))
        for s in range(4):  # the spine's stitches
            x = -w / 2 + 0.005
            y = -d / 2 + 0.03 + s * (d - 0.06) / 3
            ip.rod("Stitch", [(x * math.cos(yaw) - y * math.sin(yaw), x * math.sin(yaw) + y * math.cos(yaw), z), (x * math.cos(yaw) - y * math.sin(yaw), x * math.sin(yaw) + y * math.cos(yaw), z + h)],
                   0.003, thread)
        ip.sbox("TitleSlip", (0.05, 0.14, 0.002), (-w / 2 + 0.06, 0, z + h + 0.001), k.mat("Slip", (0.97, 0.95, 0.9)), r=0.001, rot=(0, 0, yaw))
        z += h
    cord = k.mat("Cord", (0.72, 0.22, 0.18))
    ip.rod("Tie", [(0.06, -0.12, -0.0), (0.06, -0.12, z + 0.005), (0.06, 0.12, z + 0.005), (0.06, 0.12, 0.0)], 0.006, cord)
    ss.stud("Knot", (0.06, 0.0, z + 0.008), 0.014, cord)
    return "books"


def shikwasa():
    """Small green-yellow island citrus on a leafy twig: dimpled peel, a darker calyx, glossy pointed leaves with a
    midrib, one cut in half showing its segments."""
    k.reset()
    rnd = random.Random(6)
    peel = mats("Peel", (0.56, 0.74, 0.28), rnd, 3, 0.06)
    for i, (x, y) in enumerate(((0.0, 0.0), (0.09, 0.05), (-0.08, 0.07))):
        bumpy("Shikwasa", 0.05, (x, y, 0.05), rnd.choice(peel), rnd, sc=(1.0, 1.0, 0.92), amp=0.03)
        ss.stud("Calyx", (x, y, 0.097), 0.012, k.mat("Calyx", (0.30, 0.38, 0.18)))
    twig = k.mat("Twig", (0.36, 0.30, 0.20))
    ip.rod("Twig", [(0.0, 0.0, 0.1), (0.02, 0.06, 0.15), (0.06, 0.14, 0.18)], 0.008, twig)
    leaf = mats("Leaf", (0.24, 0.46, 0.22), rnd, 3, 0.05)
    for j in range(4):
        a = j * 1.5
        x0, y0, z0 = 0.02 + 0.02 * j, 0.06 + 0.03 * j, 0.15 + 0.01 * j
        lf = ip.soft(k.lathe("Leaf", [(0.0, 0.0), (0.025, 0.02), (0.03, 0.06), (0.012, 0.1), (0.0, 0.11)], (x0, y0, z0), rnd.choice(leaf), verts=12))
        lf.scale = (1.0, 0.2, 1.0)
        lf.rotation_euler = (1.2, 0, a)
        ip.rod("Midrib", [(x0, y0, z0), (x0 + 0.1 * math.sin(a) * 0.93, y0 - 0.1 * math.cos(a) * 0.93 * 0.0, z0 + 0.1 * math.cos(1.2))], 0.003, k.mat("Midrib", (0.50, 0.62, 0.30)))
    cut = k.mat("Segments", (0.94, 0.86, 0.40))
    ip.soft(k.cyl("CutFace", 0.048, 0.01, (0.17, -0.06, 0.05), cut, verts=24, rot=(0.6, 0, 0)))
    ip.soft(k.cyl("CutRind", 0.05, 0.04, (0.17, -0.045, 0.035), peel[0], verts=24, rot=(0.6, 0, 0)))
    for s in range(9):
        a = s / 9 * math.tau
        ip.rod("Membrane", [(0.17, -0.06 - 0.003, 0.05), (0.17 + 0.045 * math.cos(a), -0.06 - 0.003 - 0.026 * math.sin(a), 0.05 + 0.037 * math.sin(a))], 0.002,
               k.mat("Membrane", (0.99, 0.96, 0.84)))
    return "shikwasa"


def pineapple():
    """A pineapple: a body of diamond-shaped fruitlets (each a soft bump with its dark eye), gold to green, and a crown
    of long stiff spiky leaves."""
    k.reset()
    rnd = random.Random(7)
    gold = mats("Fruitlet", (0.86, 0.62, 0.22), rnd, 4, 0.06)
    green = k.mat("FruitletGreen", (0.58, 0.58, 0.24))
    ip.soft(k.lathe("Core", [(0.0, 0.0), (0.08, 0.0), (0.1, 0.06), (0.1, 0.18), (0.08, 0.25), (0.0, 0.27)], (0, 0, 0.0), gold[0], verts=24))
    for row in range(10):
        z = 0.02 + row * 0.025
        rr = 0.08 + 0.022 * math.sin(math.pi * min(1.0, (z + 0.01) / 0.27))
        for i in range(12):
            a = (i + 0.5 * (row % 2)) / 12 * math.tau
            m = green if row < 2 else rnd.choice(gold)
            b = ip.soft(k.lathe("Fruitlet", [(0.0, 0.0), (0.018, 0.0), (0.014, 0.01), (0.0, 0.014)], (math.cos(a) * rr, math.sin(a) * rr, z), m, verts=8))
            b.rotation_euler = (math.pi / 2, 0, a + math.pi / 2)
            ss.stud("Eye", (math.cos(a) * (rr + 0.013), math.sin(a) * (rr + 0.013), z + 0.002), 0.004, k.mat("FruitEye", (0.36, 0.24, 0.12)))
    leaf = mats("Crown", (0.30, 0.50, 0.30), rnd, 4, 0.06)
    for i in range(26):
        a = rnd.uniform(0, math.tau)
        lean = rnd.uniform(0.1, 0.7)
        ln = rnd.uniform(0.12, 0.24) * (1.2 - lean * 0.5)
        base = (0.01 * math.cos(a), 0.01 * math.sin(a), 0.26)
        ss.sweep("CrownLeaf", [base, (base[0] + math.cos(a) * ln * lean * 0.5, base[1] + math.sin(a) * ln * lean * 0.5, base[2] + ln * 0.6),
                               (base[0] + math.cos(a) * ln * lean, base[1] + math.sin(a) * ln * lean, base[2] + ln)], 0.024, 0.006, rnd.choice(leaf))
    return "pineapple"


def island_goya():
    """Two bitter gourds (goya): long, tapering, covered in knobbly warts, bright green, one with its yellow-orange
    ripe flesh and red seeds showing where it is cut."""
    k.reset()
    rnd = random.Random(8)
    green = mats("Goya", (0.40, 0.64, 0.28), rnd, 3, 0.05)
    for g, (y, yaw) in enumerate(((0.05, 0.2), (-0.08, -0.25))):
        L = 0.42 - 0.06 * g
        ip.soft(k.lathe("GoyaBody", [(0.0, -L / 2), (0.02, -L / 2 + 0.03), (0.05, -L / 4), (0.055, 0.0), (0.05, L / 4), (0.025, L / 2 - 0.02), (0.0, L / 2)],
                        (0, y, 0.05), green[g], verts=16)).rotation_euler = (0, math.pi / 2, yaw)
        for w in range(90):  # the warts: low ridges along it, each its own size
            t = rnd.uniform(-0.45, 0.45)
            rr = 0.055 * math.cos(t * math.pi * 0.95) + 0.004
            a = rnd.uniform(0, math.tau)
            x = t * L
            p = (x * math.cos(yaw) - math.cos(a) * rr * math.sin(yaw), y + x * math.sin(yaw) + math.cos(a) * rr * math.cos(yaw), 0.05 + math.sin(a) * rr)
            wt = ss.stud("Wart", p, rnd.uniform(0.006, 0.009), rnd.choice(green), facing=(a - math.pi / 2, 0, yaw))
            wt.scale = (1.0, 2.2, 0.6)
        ip.rod("Stem", [(-L / 2 * math.cos(yaw), y - L / 2 * math.sin(yaw), 0.05), (-L / 2 * math.cos(yaw) - 0.04, y - L / 2 * math.sin(yaw) - 0.01, 0.07)], 0.007,
               k.mat("Stem", (0.40, 0.50, 0.24)))
    flesh = k.mat("RipeFlesh", (0.98, 0.70, 0.30))
    pass  # (the cut end dropped: it floated)
    return "island_goya"


def reef_fish():
    """A parrotfish: a deep body of overlapping scales in turquoise and blue with pink-edged fins, a beak-like mouth,
    a big eye, a crescent tail."""
    k.reset()
    rnd = random.Random(9)
    teal = mats("Scale", (0.28, 0.72, 0.68), rnd, 4, 0.06)
    pink = k.mat("Fin", (0.92, 0.52, 0.64))
    body = ip.soft(k.lathe("Body", [(0.0, -0.2), (0.04, -0.16), (0.07, -0.06), (0.075, 0.03), (0.06, 0.12), (0.03, 0.18), (0.0, 0.2)], (0, 0, 0.1), teal[0], verts=20))
    body.rotation_euler = (0, math.pi / 2, 0)
    body.scale = (1.0, 0.55, 1.0)
    back = ip.soft(k.lathe("BodyBack", [(0.0, -0.18), (0.04, -0.15), (0.068, -0.06), (0.072, 0.03), (0.058, 0.12), (0.03, 0.17), (0.0, 0.19)], (0, 0, 0.102),
                           k.mat("ScaleBack", (0.16, 0.42, 0.62)), verts=20))
    back.rotation_euler = (0, math.pi / 2, 0)
    back.scale = (1.0, 0.5, 1.02)
    back.location.z = 0.108
    for sd in (-1, 1):
        ss.stud("Eye", (0.13, sd * 0.03, 0.12), 0.018, k.mat("EyeWhite", (0.98, 0.96, 0.85)), facing=(sd * math.pi / 2, 0, 0))
        ss.stud("Pupil", (0.132, sd * 0.038, 0.12), 0.01, k.mat("Pupil", (0.06, 0.06, 0.08)), facing=(sd * math.pi / 2, 0, 0))
        ss.loft("PectoralFin", [[(0.08, sd * 0.04, 0.095), (0.08, sd * 0.04, 0.075)], [(0.03, sd * 0.07, 0.1), (0.035, sd * 0.07, 0.065)]], [pink], solid=0.004)
    ip.soft(k.lathe("Beak", [(0.0, 0.0), (0.025, 0.0), (0.02, 0.02), (0.0, 0.03)], (0.19, 0, 0.1), k.mat("Beak", (0.90, 0.88, 0.80)), verts=12)).rotation_euler = (0, math.pi / 2, 0)
    # fins as thin membranes with darker rays (not sticks): dorsal along the back, the anal fin below, a crescent tail
    ray = k.mat("FinRay", (0.80, 0.36, 0.50))
    ss.loft("DorsalFin", [[(x, 0, 0.1 + 0.068 * math.sqrt(max(0.0, 1 - (x / 0.2) ** 2))), (x - 0.01, 0, 0.1 + 0.068 * math.sqrt(max(0.0, 1 - (x / 0.2) ** 2)) + 0.03 + 0.012 * math.sin(x * 40))]
                           for x in [-0.13 + 0.026 * i for i in range(11)]], [pink], solid=0.004)
    ss.loft("AnalFin", [[(x, 0, 0.1 - 0.06), (x - 0.01, 0, 0.1 - 0.085)] for x in [-0.12 + 0.02 * i for i in range(5)]], [pink], solid=0.004)
    for i in range(11):
        x = -0.13 + 0.026 * i
        zb = 0.1 + 0.068 * math.sqrt(max(0.0, 1 - (x / 0.2) ** 2))
        ip.rod("Ray", [(x, 0, zb), (x - 0.01, 0, zb + 0.03)], 0.0025, ray)
    rings = []
    for q in range(6):
        t = q / 5
        rings.append([(-0.19 - 0.08 * t - 0.03 * abs(v) ** 2 * t, 0, 0.1 + v * (0.03 + 0.06 * t)) for v in [j / 6 * 2 - 1 for j in range(7)]])
    ss.loft("TailFin", rings, [pink], solid=0.004)
    ip.rod("TailEdge", [(r[0], r[1], r[2]) for r in rings[-1]], 0.004, k.mat("TailBlue", (0.26, 0.44, 0.78)))
    return "reef_fish"


def matcha_gift():
    """D1318, a souvenir: a tall matcha tin wrapped in a band of green washi with a cream label and a red seal, its
    lid of brushed tin; beside it a bamboo scoop (chashaku) and a little heap of bright green powder."""
    k.reset()
    rnd = random.Random(1318)
    tin = k.mat("MetalTin", (0.70, 0.70, 0.66))
    ss.cyl("TinBody", 0.085, 0.22, (0, 0, 0.11), tin, verts=40)
    ss.cyl("PaperBand", 0.087, 0.16, (0, 0, 0.11), k.mat("PaperMatcha", (0.36, 0.52, 0.30)), verts=40)
    ip.sbox("PaperLabel", (0.07, 0.008, 0.11), (0, -0.085, 0.11), k.mat("PaperLabel", (0.96, 0.93, 0.84)), r=0.002)
    ss.cyl("Seal", 0.012, 0.004, (0.0, -0.09, 0.07), k.mat("PaperSeal", (0.78, 0.18, 0.14)), verts=16, rot=(math.pi / 2, 0, 0))
    for i in range(3):  # (brushed lines of the label's writing, left blank as strokes)
        ip.sbox("PaperInk", (0.006, 0.004, 0.05 - 0.01 * i), (-0.018 + 0.018 * i, -0.09, 0.13), k.mat("PaperInk", (0.18, 0.16, 0.15)), r=0.0015)
    ss.cyl("TinLid", 0.089, 0.03, (0, 0, 0.235), tin, verts=40)
    ss.cyl("TinLidTop", 0.08, 0.004, (0, 0, 0.251), k.mat("MetalTinLight", (0.80, 0.80, 0.76)), verts=40)
    powder = k.mat("Grain", (0.46, 0.68, 0.24))
    bumpy("Grain", 0.06, (0.17, -0.07, 0.0), powder, rnd, sc=(1.0, 0.9, 0.32), amp=0.06)
    scoop = k.mat("Bamboo", (0.82, 0.70, 0.46))
    ip.rod("Bamboo", [(0.08, -0.16, 0.006), (0.16, -0.12, 0.012), (0.24, -0.08, 0.016)], 0.007, scoop)
    ss.stud("Bamboo", (0.08, -0.16, 0.008), 0.012, scoop)
    return "matcha_gift"


def senbei_gift():
    """D1318, a souvenir: a pale paulownia box (kiribako) with its lid set aside, rows of round grilled rice crackers
    inside, each its own brown, tilted in its row; a red and white cord round the box."""
    k.reset()
    rnd = random.Random(1319)
    wood = k.mat("WoodKiri", (0.88, 0.78, 0.62))
    W, D, H = 0.36, 0.26, 0.07
    ip.sbox("WoodBox", (W, D, 0.012), (0, 0, 0.006), wood, r=0.003)
    for sd in (-1, 1):
        ip.sbox("WoodBox", (W, 0.012, H), (0, sd * (D / 2 - 0.006), H / 2), wood, r=0.003)
        ip.sbox("WoodBox", (0.012, D, H), (sd * (W / 2 - 0.006), 0, H / 2), wood, r=0.003)
    crack = mats("Grain", (0.78, 0.56, 0.30), rnd, 4, 0.07)
    for i in range(4):
        for j in range(3):
            x, y = -W / 2 + 0.05 + i * 0.087, -D / 2 + 0.05 + j * 0.08
            tilt = rnd.uniform(-0.25, 0.25)
            o = ss.cyl("Senbei", 0.038, 0.01, (x, y, H - 0.016), rnd.choice(crack), verts=28, rot=(tilt * 0.3, 0.55, 0))
    lid = ip.sbox("WoodLid", (W + 0.01, D + 0.01, 0.016), (0.0, D / 2 + 0.07, 0.07), wood, r=0.004, rot=(1.1, 0, 0.0))
    cord_r = k.mat("Cord", (0.80, 0.18, 0.16))
    cord_w = k.mat("CordWhite", (0.96, 0.94, 0.90))
    for n, c in enumerate((cord_r, cord_w)):  # (the red and white cord round the box's middle, as it was tied)
        ip.rod("Cord", [(-W / 2 - 0.004, -D / 2 - 0.004 - 0.0, 0.03 + 0.008 * n), (W / 2 + 0.004, -D / 2 - 0.004, 0.03 + 0.008 * n)], 0.0035, c)
    return "senbei_gift"


def honey_gift():
    """D1318, a souvenir: a round glass jar of amber honey, its lid covered with a square of checked cloth tied with
    twine and a little paper tag; a wooden honey dipper laid beside it."""
    k.reset()
    rnd = random.Random(1320)
    glass = k.mat("Glass", (0.90, 0.58, 0.16))
    honey = k.mat("Honey", (0.86, 0.54, 0.14))
    k.lathe("Honey", [(0.0, 0.004), (0.085, 0.006), (0.095, 0.05), (0.093, 0.15), (0.08, 0.17), (0.0, 0.17)], (0, 0, 0), honey, verts=36)
    ip.soft(k.lathe("Glass", [(0.0, 0.0), (0.092, 0.002), (0.1, 0.05), (0.098, 0.16), (0.082, 0.18), (0.08, 0.2), (0.0, 0.2)], (0, 0, 0), glass, verts=36))
    cloth = k.mat("ClothCheck", (0.86, 0.30, 0.26))
    o = ip.soft(k.lathe("ClothCap", [(0.0, 0.222), (0.075, 0.218), (0.088, 0.2), (0.095, 0.17), (0.1, 0.15)], (0, 0, 0), cloth, verts=10))
    o.rotation_euler = (0, 0, 0.2)
    ip.rod("Rope", [(0.09 * math.cos(a), 0.09 * math.sin(a), 0.185) for a in [i / 16 * math.tau for i in range(17)]], 0.004, k.mat("Rope", (0.80, 0.68, 0.46)))
    ip.rod("Rope", [(0.06, -0.06, 0.19), (0.07, -0.08, 0.15), (0.075, -0.085, 0.12)], 0.003, k.mat("Rope", (0.80, 0.68, 0.46)))
    ip.sbox("PaperTag", (0.04, 0.004, 0.028), (0.08, -0.09, 0.105), k.mat("PaperTag", (0.95, 0.92, 0.82)), r=0.002, rot=(0, 0, -0.7))
    dip = k.mat("WoodDipper", (0.66, 0.48, 0.30))
    ip.rod("WoodDipper", [(0.08, -0.18, 0.012), (0.24, -0.12, 0.012)], 0.007, dip)
    for i in range(5):
        ss.cyl("WoodDipper", 0.02 - 0.002 * abs(i - 2), 0.008, (0.07 - 0.012 * i * 0.94, -0.184 - 0.012 * i * 0.35, 0.02), dip, verts=20, rot=(0, math.pi / 2, -0.36))
    return "honey_gift"


def yokan_gift():
    """D1318, a souvenir: a long block of sweet potato yokan in its bamboo-leaf wrap, two slices cut on a paper, and a
    bundle wrapped in indigo furoshiki with white wave dots, knotted on top."""
    k.reset()
    rnd = random.Random(1321)
    yokan = k.mat("Grain", (0.88, 0.64, 0.24))
    leaf = k.mat("Leaf", (0.40, 0.48, 0.26))
    ip.sbox("Leaf", (0.24, 0.12, 0.01), (0.0, -0.14, 0.005), leaf, r=0.003, rot=(0, 0, 0.1))
    ip.sbox("Grain", (0.18, 0.06, 0.05), (-0.02, -0.14, 0.035), yokan, r=0.006, rot=(0, 0, 0.1))
    for i in range(2):
        ip.sbox("Grain", (0.025, 0.06, 0.05), (0.12 + 0.04 * i, -0.12 + 0.005 * i, 0.03 - 0.008 * i), yokan, r=0.005, rot=(0.35 * i, 0, 0.1))
    ip.sbox("PaperKaishi", (0.18, 0.14, 0.003), (0.13, -0.11, 0.002), k.mat("PaperKaishi", (0.97, 0.95, 0.9)), r=0.002, rot=(0, 0, -0.2))
    cloth = k.mat("ClothIndigo", (0.18, 0.24, 0.42))
    ip.sbox("ClothBundle", (0.22, 0.17, 0.1), (-0.02, 0.1, 0.05), cloth, r=0.03)
    for sd in (-1, 1):  # (the cloth's two corners knotted on top, their ears laid out flat and soft)
        ear = ip.sbox("ClothEar", (0.09, 0.05, 0.016), (-0.02 + sd * 0.05, 0.1, 0.11), cloth, r=0.008, rot=(0, -sd * 0.35, sd * 0.4))
    ss.stud("ClothKnot", (-0.02, 0.1, 0.105), 0.026, cloth)
    return "yokan_gift"


def _cup(name, liquid, rnd, clay=(0.86, 0.80, 0.70), r=0.075, h=0.1):
    """A hand-thrown cup (a little uneven) full to near its rim."""
    o = ip.soft(k.lathe("Stone" + name, [(0.0, 0.0), (r * 0.7, 0.0), (r * 0.8, 0.01), (r * 0.95, h * 0.5), (r, h), (r * 0.93, h), (r * 0.88, h * 0.5),
                                          (r * 0.6, 0.012), (0.0, 0.012)], (0, 0, 0), k.mat("Stone" + name, clay), verts=36))
    ss.cyl(name + "Liquid", r * 0.93, 0.004, (0, 0, h * 0.9), k.mat(name + "Liquid", liquid), verts=36)
    return o


def coffee_milk():
    """D1320: coffee milk in an old milk bottle (thick glass, paper cap with a band of string), three roasted beans."""
    k.reset()
    rnd = random.Random(1320)
    ip.soft(k.lathe("CoffeeMilk", [(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.12), (0.04, 0.17), (0.034, 0.2), (0.0, 0.2)], (0, 0, 0),
                    k.mat("CoffeeMilk", (0.72, 0.54, 0.38)), verts=32))
    ip.soft(k.lathe("Glass", [(0.036, 0.195), (0.04, 0.2), (0.04, 0.215), (0.0, 0.215)], (0, 0, 0), k.mat("Glass", (0.90, 0.92, 0.90)), verts=32))
    ss.cyl("PaperCap", 0.042, 0.006, (0, 0, 0.218), k.mat("PaperCap", (0.96, 0.92, 0.82)), verts=32)
    ss.cyl("PaperCapBand", 0.0425, 0.008, (0, 0, 0.21), k.mat("PaperCapBand", (0.36, 0.26, 0.6)), verts=32)
    for i in range(3):
        bumpy("Bean", 0.016, (0.09 + 0.03 * i, -0.04 + 0.025 * (i % 2), 0.012), k.mat("Coffee", (0.30, 0.18, 0.10)), rnd, sc=(1.3, 0.9, 0.7), amp=0.04)
    return "coffee_milk"


def hot_cocoa():
    """D1320: hot cocoa in a round clay cup on a wooden saucer, a curl of cream on top, two cocoa nibs beside."""
    k.reset()
    rnd = random.Random(1321)
    ss.cyl("WoodSaucer", 0.12, 0.014, (0, 0, 0.007), k.mat("WoodSaucer", (0.56, 0.40, 0.26)), verts=36)
    c = _cup("Cocoa", (0.40, 0.24, 0.16), rnd, clay=(0.92, 0.88, 0.80))
    c.location.z = 0.014
    bumpy("Cream", 0.035, (0.0, 0.0, 0.112), k.mat("Cream", (0.98, 0.95, 0.88)), rnd, sc=(1.0, 1.0, 0.45), amp=0.12)
    for i in range(2):
        bumpy("Bean", 0.014, (0.14 + 0.02 * i, 0.05 - 0.03 * i, 0.01), k.mat("Cocoa", (0.36, 0.20, 0.14)), rnd, sc=(1.2, 0.9, 0.7), amp=0.05)
    return "hot_cocoa"


def spiced_chai():
    """D1320: spiced milk tea in a clay cup, a cinnamon quill and a star anise across its top."""
    k.reset()
    rnd = random.Random(1322)
    _cup("Chai", (0.76, 0.58, 0.40), rnd, clay=(0.66, 0.42, 0.30))
    cin = k.mat("Cinnamon", (0.56, 0.32, 0.18))
    for d in (-0.006, 0.006):  # (a quill: two curls of bark side by side)
        ip.rod("Cinnamon", [(-0.1, -0.02 + d, 0.1), (0.06, 0.03 + d, 0.106)], 0.0065, cin)
    star = k.mat("Anise", (0.42, 0.24, 0.16))
    for i in range(8):
        a = math.tau * i / 8
        ip.rod("Anise", [(0.02, -0.03, 0.095), (0.02 + 0.022 * math.cos(a), -0.03 + 0.022 * math.sin(a), 0.095)], 0.005, star)
    ss.stud("Anise", (0.02, -0.03, 0.097), 0.007, star)
    return "spiced_chai"


def pineapple_jam():
    """D1320: a jar of golden pineapple jam with shikwasa peel, a green gingham cap tied with twine, a slice beside."""
    k.reset()
    rnd = random.Random(1323)
    ip.soft(k.lathe("Glass", [(0.0, 0.0), (0.075, 0.002), (0.082, 0.04), (0.08, 0.13), (0.066, 0.15), (0.0, 0.15)], (0, 0, 0),
                    k.mat("Glass", (0.96, 0.74, 0.20)), verts=32))
    ip.soft(k.lathe("ClothCap", [(0.0, 0.175), (0.07, 0.17), (0.078, 0.15), (0.084, 0.125)], (0, 0, 0), k.mat("ClothCheck", (0.44, 0.62, 0.36)), verts=12))
    ip.rod("Rope", [(0.07 * math.cos(a), 0.07 * math.sin(a), 0.143) for a in [i / 16 * math.tau for i in range(17)]], 0.003, k.mat("Rope", (0.80, 0.68, 0.46)))
    ss.cyl("Fruitlet", 0.05, 0.016, (0.13, -0.06, 0.008), k.mat("Fruitlet", (0.98, 0.82, 0.30)), verts=24)
    ss.cyl("Peel", 0.054, 0.012, (0.13, -0.06, 0.006), k.mat("Peel", (0.62, 0.48, 0.18)), verts=24)
    ss.cyl("FruitletCore", 0.012, 0.018, (0.13, -0.06, 0.009), k.mat("FruitletCore", (0.96, 0.90, 0.60)), verts=12)
    return "pineapple_jam"


def coconut_mochi():
    """D1320: three soft white mochi rolled in coconut flakes on a green leaf."""
    k.reset()
    rnd = random.Random(1324)
    ip.sbox("Leaf", (0.26, 0.14, 0.006), (0, 0, 0.003), k.mat("Leaf", (0.36, 0.54, 0.30)), r=0.003)
    for i in range(3):  # (the flakes are the coconut's speckled surface, fine as grain)
        x = -0.08 + 0.08 * i
        bumpy("Grain", 0.04, (x, 0.0, 0.032), k.mat("GrainCoconut", (0.97, 0.96, 0.92)), rnd, sc=(1.0, 1.0, 0.78), amp=0.06)
    return "coconut_mochi"


def smoked_parrotfish():
    """D1320: a parrotfish smoked golden brown, on a bamboo skewer, laid on a bamboo leaf."""
    reef_fish()
    browns = {"Scale": (0.66, 0.42, 0.20), "ScaleBack": (0.46, 0.28, 0.14), "Fin": (0.52, 0.32, 0.18), "FinRay": (0.36, 0.22, 0.12),
              "TailBlue": (0.40, 0.24, 0.12), "Beak": (0.74, 0.62, 0.46), "EyeWhite": (0.80, 0.72, 0.56)}
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        for slot in o.material_slots:
            base = slot.material.name.split("__")[0].rstrip("0123456789.") if slot.material else ""
            if base in browns:
                slot.material = k.mat(base + "Smoked", browns[base])
    ip.rod("Bamboo", [(-0.32, 0, 0.1), (0.3, 0, 0.1)], 0.006, k.mat("Bamboo", (0.82, 0.70, 0.46)))
    ip.sbox("Leaf", (0.5, 0.16, 0.006), (0, 0, 0.003), k.mat("Leaf", (0.40, 0.52, 0.28)), r=0.003)
    return "smoked_parrotfish"



# --- D1378: Hoshimi-jima's souvenirs, made in the island workshop from island goods --------------------------------

def ball(name, r, loc, mat, rnd, sc=(1, 1, 1), amp=0.02):
    return bumpy(name, r, loc, mat, rnd, sc=sc, amp=amp, detail=3)


def star_sand():
    """A little corked glass vial three parts full of pale star sand, a twine bow and a paper tag at its neck; a
    few of the tiny stars spilled before it on the sand-coloured cloth."""
    k.reset()
    rnd = random.Random(1378)
    glass = k.mat("ShellGlass", (0.78, 0.90, 0.94))
    ip.soft(k.lathe("ShellGlass", [(0.0, 0.0), (0.05, 0.0), (0.056, 0.01), (0.056, 0.15), (0.03, 0.18), (0.024, 0.2), (0.0, 0.2)], (0, 0, 0), glass, verts=32))
    sand = mats("Shell", (0.95, 0.88, 0.76), rnd, 4, 0.05)
    ip.soft(k.lathe("Shell", [(0.0, 0.004), (0.052, 0.004), (0.052, 0.1), (0.0, 0.11)], (0, 0, 0), sand[0], verts=32))
    for i in range(46):  # the stars' points showing at the glass
        a, z = rnd.uniform(0, math.tau), rnd.uniform(0.01, 0.105)
        ss.stud("Shell", (math.cos(a) * 0.054, math.sin(a) * 0.054, z), rnd.uniform(0.004, 0.006), rnd.choice(sand), facing=(math.pi / 2, 0, a + math.pi / 2))
    ss.cyl("WoodCork", 0.026, 0.04, (0, 0, 0.215), k.mat("WoodCork", (0.70, 0.54, 0.36)), verts=24, r2=0.022)
    rp.rope_ring("Cord", (0, 0, 0), 0.03, 0.003, k.mat("Cord", (0.78, 0.66, 0.46)), z=0.185)
    ip.rod("Cord", [(0.028, -0.01, 0.185), (0.06, -0.02, 0.15), (0.07, -0.03, 0.11)], 0.0025, k.mat("Cord", (0.78, 0.66, 0.46)))
    ip.sbox("PaperTag", (0.04, 0.003, 0.055), (0.075, -0.035, 0.085), k.mat("PaperTag", (0.96, 0.92, 0.82)), r=0.002, rot=(0, 0.2, -0.3))
    ip.sbox("PaperInk", (0.004, 0.002, 0.03), (0.075, -0.038, 0.085), k.mat("PaperInk", (0.20, 0.30, 0.50)), r=0.001, rot=(0, 0.2, -0.3))
    for i in range(9):  # spilled stars: five little points each
        cx, cy = rnd.uniform(-0.14, -0.06), rnd.uniform(-0.1, 0.02)
        c = rnd.choice(sand)
        for j in range(5):
            a = j / 5 * math.tau + rnd.uniform(0, 1)
            ip.rod("Shell", [(cx, cy, 0.004), (cx + math.cos(a) * 0.009, cy + math.sin(a) * 0.009, 0.003)], 0.0028, c)
    return "star_sand"


def shell_charm():
    """An island charm: a red and gold cord loop with a knot (awaji musubi), a turban shell hanging from it, two
    little cowries and a bead of sea glass on the cord."""
    k.reset()
    rnd = random.Random(1379)
    red = k.mat("Cord", (0.78, 0.16, 0.14))
    gold = k.mat("Cord", (0.86, 0.68, 0.30))
    pts = [(math.cos(a) * 0.1, math.sin(a) * 0.13 + 0.05, 0.008) for a in [i / 24 * math.tau for i in range(25)]]
    ip.rod("Cord", pts, 0.006, red)
    ip.rod("Cord", [(x + 0.006, y, z + 0.004) for x, y, z in pts[3:10]], 0.003, gold)
    for i in range(3):  # the knot: three loops
        a = i / 3 * math.tau
        ip.rod("Cord", [(0.0, -0.08, 0.014), (math.cos(a) * 0.03, -0.08 + math.sin(a) * 0.03, 0.02), (0.0, -0.08, 0.014)], 0.006, red)
    shell = mats("Shell", (0.80, 0.66, 0.52), rnd, 3, 0.07)
    sx0, sy0 = 0.02, -0.19
    prof = [(0.0, 0.0), (0.035, 0.003), (0.06, 0.02), (0.066, 0.05), (0.058, 0.075), (0.044, 0.1), (0.03, 0.125), (0.016, 0.15), (0.0, 0.165)]
    ip.soft(k.lathe("Shell", prof, (sx0, sy0, 0.0), shell[0], verts=32))

    def rad(z):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / max(1e-6, z1 - z0)
        return 0.0
    pts = []
    for t in range(80):  # the whorls' suture: a ridge spiralling up to the spire
        f = t / 79
        z = 0.02 + f * 0.135
        a2 = f * 4.5 * math.tau
        r = rad(z) + 0.003
        pts.append((sx0 + math.cos(a2) * r, sy0 + math.sin(a2) * r, z))
    ip.rod("Shell", pts, 0.0045, shell[1])
    for t in range(0, 80, 5):  # spines on the shoulders
        x, y, z = pts[t]
        dx, dy = x - sx0, y - sy0
        ip.rod("Shell", [(x, y, z), (x + dx * 0.25, y + dy * 0.25, z + 0.006)], 0.004 * (1 - t / 100), rnd.choice(shell))
    ss.cyl("ShellMouth", 0.03, 0.006, (sx0, sy0 - 0.055, 0.03), k.mat("ShellMouth", (0.97, 0.93, 0.85)), verts=24, rot=(math.pi / 2, 0, 0))
    ip.rod("Cord", [(0.0, -0.08, 0.014), (0.01, -0.12, 0.08), (sx0, sy0, 0.17)], 0.004, red)
    for sx in (-1, 1):
        ball("Shell", 0.018, (sx * 0.055, -0.1, 0.012), k.mat("Shell", (0.94, 0.86, 0.72)), rnd, sc=(1.3, 0.9, 0.6))
    ball("ShellGlass", 0.016, (0.0, -0.035, 0.014), k.mat("ShellGlass", (0.44, 0.74, 0.72)), rnd, sc=(1, 1, 0.9), amp=0.08)
    return "shell_charm"


def driftwood_owl():
    """A little owl carved from silver-grey driftwood, its grain showing, eyes of green sea glass, its feet on a
    piece of the same driftwood."""
    k.reset()
    rnd = random.Random(1380)
    wood = mats("Wood", (0.70, 0.64, 0.56), rnd, 3, 0.04)
    log_mat = k.mat("Wood", (0.62, 0.56, 0.48))
    rp.log("Wood", (-0.16, 0.02, 0.03), (0.16, -0.02, 0.03), 0.035, log_mat, log_mat, rnd)
    ball("Wood", 0.09, (0, 0, 0.15), wood[0], rnd, sc=(1.0, 0.86, 1.25), amp=0.04)
    ball("Wood", 0.075, (0, -0.005, 0.27), wood[1], rnd, sc=(1.1, 0.9, 0.9), amp=0.04)
    for sx in (-1, 1):
        ball("Wood", 0.04, (sx * 0.07, 0.0, 0.15), wood[2], rnd, sc=(0.5, 0.9, 1.3), amp=0.05)  # its folded wings
        ip.rod("Wood", [(sx * 0.04, -0.01, 0.32), (sx * 0.06, -0.01, 0.36)], 0.012, wood[1])  # ear tufts
        ss.cyl("WoodRing", 0.028, 0.01, (sx * 0.032, -0.07, 0.275), k.mat("WoodRing", (0.80, 0.74, 0.64)), verts=20, rot=(math.pi / 2, 0, 0))
        ball("ShellGlass", 0.017, (sx * 0.032, -0.078, 0.276), k.mat("ShellGlass", (0.36, 0.66, 0.54)), rnd, sc=(1, 0.6, 1), amp=0.05)
        for f in range(3):
            ip.rod("Wood", [(sx * 0.03 + (f - 1) * 0.012, -0.03, 0.065), (sx * 0.03 + (f - 1) * 0.014, -0.055, 0.06)], 0.005, wood[0])
    ip.rod("Wood", [(0, -0.075, 0.255), (0, -0.088, 0.238)], 0.008, k.mat("Wood", (0.50, 0.42, 0.34)))
    for i in range(10):  # carved breast feathers
        x, z = rnd.uniform(-0.05, 0.05), rnd.uniform(0.1, 0.2)
        ss.stud("Wood", (x, -0.074, z), 0.01, rnd.choice(wood), facing=(math.pi / 2, 0, 0))
    return "driftwood_owl"


def kombu_gift():
    """A paulownia gift box, its lid leant behind: knots of dark kombu in a row, and folded sheets of nori in a paper
    band with a printed wave."""
    k.reset()
    rnd = random.Random(1381)
    wood = k.mat("WoodKiri", (0.88, 0.78, 0.62))
    W, D, H = 0.34, 0.24, 0.06
    ip.sbox("WoodBox", (W, D, 0.012), (0, 0, 0.006), wood, r=0.003)
    for sd in (-1, 1):
        ip.sbox("WoodBox", (W, 0.012, H), (0, sd * (D / 2 - 0.006), H / 2), wood, r=0.003)
        ip.sbox("WoodBox", (0.012, D, H), (sd * (W / 2 - 0.006), 0, H / 2), wood, r=0.003)
    ip.sbox("WoodBox", (0.01, D, H * 0.8), (0.03, 0, H * 0.4), wood, r=0.002)
    kelp = mats("Leaf", (0.20, 0.25, 0.16), rnd, 4, 0.06)
    band = k.mat("Cord", (0.86, 0.78, 0.56))
    for i in range(3):  # kombu maki: rolls of kelp tied with a strip of kanpyo
        for j in range(2):
            x, y = -W / 2 + 0.045 + i * 0.062, -0.055 + j * 0.105
            c = rnd.choice(kelp)
            ss.cyl("Leaf", 0.027, 0.085, (x, y, 0.035), c, verts=20, rot=(math.pi / 2, 0, rnd.uniform(-0.08, 0.08)))
            ss.cyl("Leaf", 0.012, 0.087, (x + 0.004, y, 0.038), k.mat("Leaf", (0.14, 0.18, 0.12)), verts=12, rot=(math.pi / 2, 0, 0))
            ss.cyl("Cord", 0.029, 0.012, (x, y, 0.035), band, verts=20, rot=(math.pi / 2, 0, 0))
    nori = k.mat("Leaf", (0.12, 0.16, 0.12))
    for n in range(5):
        ip.sbox("Leaf", (0.1, 0.17, 0.006), (0.1, 0.0, 0.016 + n * 0.007), nori, r=0.002, rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    ip.sbox("PaperBand", (0.03, 0.18, 0.042), (0.1, 0.0, 0.032), k.mat("PaperBand", (0.94, 0.90, 0.80)), r=0.002)
    for w in range(3):
        ip.rod("PaperInk", [(0.087, -0.06 + w * 0.04, 0.055), (0.087, -0.04 + w * 0.04, 0.06), (0.087, -0.02 + w * 0.04, 0.055)], 0.002, k.mat("PaperInk", (0.20, 0.34, 0.58)))
    ip.sbox("WoodLid", (W + 0.01, D + 0.01, 0.014), (0.0, D / 2 + 0.07, 0.07), wood, r=0.004, rot=(1.1, 0, 0.0))
    return "kombu_gift"


def sea_glass_chime():
    """A furin of pale aqua glass hung from a little bamboo stand: its clapper a drop of green sea glass, and below
    it the paper strip that catches the wind, a wave brushed on it."""
    k.reset()
    rnd = random.Random(1382)
    bam = mats("Bamboo", (0.74, 0.66, 0.42), rnd, 3, 0.05)
    for sx in (-1, 1):
        rp.bamboo("Bamboo", (sx * 0.12, 0, 0.0), (sx * 0.12, 0, 0.5), 0.012, bam, rnd)
    rp.bamboo("Bamboo", (-0.135, 0, 0.49), (0.135, 0, 0.49), 0.011, bam, rnd)
    ip.sbox("WoodBase", (0.32, 0.1, 0.02), (0, 0, 0.01), k.mat("WoodBase", (0.50, 0.38, 0.26)), r=0.006)
    cord = k.mat("Cord", (0.84, 0.30, 0.24))
    ip.rod("Cord", [(0, 0, 0.48), (0, 0, 0.4)], 0.002, cord)
    glass = k.mat("ShellGlassBell", (0.70, 0.88, 0.90))
    ip.soft(k.lathe("ShellGlassBell", [(0.0, 0.4), (0.02, 0.4), (0.045, 0.385), (0.058, 0.35), (0.062, 0.31), (0.058, 0.3), (0.054, 0.31), (0.05, 0.345), (0.0, 0.37)], (0, 0, 0), glass, verts=32))
    for i in range(4):  # a painted goldfish and waves on the glass
        a = i / 4 * math.tau
        ip.rod("PaperInk", [(math.cos(a) * 0.058, math.sin(a) * 0.058, 0.33), (math.cos(a + 0.3) * 0.06, math.sin(a + 0.3) * 0.06, 0.335)], 0.003, k.mat("PaperInk", (0.20, 0.40, 0.70)))
    ip.rod("Cord", [(0, 0, 0.37), (0, 0, 0.26)], 0.0018, cord)
    ball("ShellGlass", 0.012, (0, 0, 0.29), k.mat("ShellGlass", (0.40, 0.70, 0.56)), rnd, sc=(1, 0.7, 1.3), amp=0.08)
    ip.sbox("PaperStrip", (0.04, 0.003, 0.13), (0, 0, 0.19), k.mat("PaperStrip", (0.96, 0.94, 0.88)), r=0.002, rot=(0.1, 0, 0.06))
    for w in range(3):
        ip.rod("PaperInk", [(-0.014, -0.004, 0.16 + w * 0.03), (0.0, -0.004, 0.17 + w * 0.03), (0.014, -0.004, 0.16 + w * 0.03)], 0.0018, k.mat("PaperInk", (0.20, 0.40, 0.70)))
    return "sea_glass_chime"


def kokuto_candy():
    """A squat glass jar of kokuto candy: rough dark-amber lumps of island brown sugar, each its own shape, a few out
    before it, and half a shikwasa for its sharp zest."""
    k.reset()
    rnd = random.Random(1383)
    glass = k.mat("ShellGlassJar", (0.86, 0.90, 0.90))
    ip.soft(k.lathe("ShellGlassJar", [(0.0, 0.0), (0.09, 0.0), (0.1, 0.02), (0.1, 0.15), (0.075, 0.17), (0.075, 0.185), (0.0, 0.185)], (0, 0, 0), glass, verts=32))
    ss.cyl("WoodLid", 0.08, 0.025, (0, 0, 0.2), k.mat("WoodLid", (0.56, 0.40, 0.26)), verts=32)
    sugar = mats("Kokuto", (0.42, 0.24, 0.12), rnd, 5, 0.08)
    for i in range(26):  # lumps seen through the glass
        a, z = rnd.uniform(0, math.tau), rnd.uniform(0.02, 0.14)
        o = rp.rock("Kokuto", (rnd.uniform(0.025, 0.04),) * 3, (math.cos(a) * 0.07, math.sin(a) * 0.07, z), rnd.choice(sugar), rnd, sink=0.0, detail=1)
    for i in range(5):
        o = rp.rock("Kokuto", (rnd.uniform(0.03, 0.045), rnd.uniform(0.03, 0.04), rnd.uniform(0.022, 0.03)), (rnd.uniform(0.1, 0.2), rnd.uniform(-0.16, -0.06), 0.012), rnd.choice(sugar), rnd, sink=0.0, detail=1)
    peel = k.mat("Shikwasa", (0.48, 0.62, 0.22))
    ball("Shikwasa", 0.04, (-0.15, -0.1, 0.0), peel, rnd, sc=(1, 1, 0.7), amp=0.03)
    ss.cyl("Flesh", 0.036, 0.004, (-0.15, -0.1, 0.028), k.mat("Flesh", (0.92, 0.86, 0.46)), verts=24)
    for j in range(8):
        a = j / 8 * math.tau
        ip.rod("Flesh", [(-0.15, -0.1, 0.031), (-0.15 + math.cos(a) * 0.032, -0.1 + math.sin(a) * 0.032, 0.031)], 0.0015, k.mat("Flesh", (0.98, 0.96, 0.80)))
    return "kokuto_candy"


def pearl_kanzashi():
    """A pearl kanzashi on a folded square of purple silk: two black-lacquer prongs, a cluster of island pearls at
    its head round a little silver plum flower, three short silver chains with pearl drops."""
    k.reset()
    rnd = random.Random(1384)
    silk = k.mat("Cloth", (0.46, 0.30, 0.54))
    ip.sbox("Cloth", (0.34, 0.3, 0.012), (0, 0, 0.006), silk, r=0.006, rot=(0, 0, 0.12))
    ip.sbox("Cloth", (0.34, 0.15, 0.01), (0.01, 0.07, 0.016), k.mat("Cloth", (0.52, 0.34, 0.60)), r=0.006, rot=(0, 0, 0.12))
    lac = k.mat("Lacquer", (0.08, 0.06, 0.06))
    for d in (-0.008, 0.008):
        ip.rod("Lacquer", [(-0.17, d - 0.02, 0.03), (0.06, d + 0.01, 0.03)], 0.005, lac)
    pearls = mats("Pearl", (0.96, 0.94, 0.90), rnd, 4, 0.03)
    for i in range(7):
        a = i / 7 * math.tau
        ball("Pearl", 0.017, (0.09 + math.cos(a) * 0.03, -0.005 + math.sin(a) * 0.03, 0.04), rnd.choice(pearls), rnd, amp=0.01)
    silver = k.mat("Metal", (0.82, 0.82, 0.86))
    for p in range(5):
        a = p / 5 * math.tau
        ball("Metal", 0.011, (0.09 + math.cos(a) * 0.012, -0.005 + math.sin(a) * 0.012, 0.055), silver, rnd, sc=(1, 1, 0.4), amp=0.02)
    ball("Pearl", 0.012, (0.09, -0.005, 0.062), pearls[0], rnd, amp=0.01)
    for c in range(3):
        y0 = -0.03 + c * 0.03
        ip.rod("Metal", [(0.12, y0, 0.03), (0.17, y0 * 1.3, 0.02)], 0.0015, silver)
        ball("Pearl", 0.011, (0.175, y0 * 1.3, 0.016), rnd.choice(pearls), rnd, amp=0.01)
    return "pearl_kanzashi"

GOODS = {f.__name__: f for f in (star_sand, shell_charm, driftwood_owl, kombu_gift, sea_glass_chime, kokuto_candy, pearl_kanzashi, spices, coconut, cocoa, coffee_beans, books, shikwasa, pineapple, island_goya, reef_fish, matcha_gift, senbei_gift, honey_gift, yokan_gift, coffee_milk, hot_cocoa, spiced_chai, pineapple_jam, coconut_mochi, smoked_parrotfish)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(OUT, exist_ok=True)
    render_to = os.environ.get("RENDER_TO", "")
    for name in args or list(GOODS):
        out = GOODS[name]()
        if render_to:  # (D1276: rendered here with real surfaces, not through a glb's flat colours)
            import icon_render
            icon_render.render(os.path.join(render_to, out + ".png"))
        else:
            k.export(os.path.join(OUT, out + ".glb"))
        print("GOOD", out)
