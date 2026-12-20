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


GOODS = {f.__name__: f for f in (spices, coconut, cocoa, coffee_beans, books, shikwasa, pineapple, island_goya, reef_fish)}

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
