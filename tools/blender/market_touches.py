"""D1311 art (the owner, 21 Dec: "you generate"): the market touches' pieces in the soft realistic style of the milestone
decorations: every part soft-edged and shaded smooth, real parts (bamboo ribs, paper, cords), colours varied.
- sky_lantern_a       a paper sky lantern (kongming): ribbed washi body narrowing to its open foot, a bamboo hoop and
                      cross wires holding a little fuel cake, its flame
- goldfish_lantern_a  a kingyo-chochin: a ribbed red-paper goldfish, white belly, black-ringed eyes, a split fan tail
                      (its own part, "Tail"), dorsal and side fins, a cord loop on its back
- river_lantern_a     a toro-nagashi: a wooden float, a frame of thin battens, washi walls, a candle glow inside
- kite_a              an Edo-dako: a bamboo cross frame, a painted paper sheet (red with a pale crest), a bridle, a tail
                      of paper bows
- hawk_a              a gliding hawk: a body, a hooked beak, wide fingered wings, a fanned tail; brown with pale bars
- gull_a              a gliding gull: white, grey wings with black tips, a yellow beak

  blender -b --factory-startup --python tools/blender/market_touches.py -- [names]   # nothing: all
  RENDER_TO=<dir> ... renders <dir>/touch_<name>.png instead of exporting

Writes assets/models/world/<name>.glb (metres; flying pieces centred on their origin, the river lantern's base at z 0).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import market_kit as k  # noqa: E402
import sea_ships as ss  # noqa: E402
import island_p5 as ip  # noqa: E402

OUT = os.path.abspath("assets/models/world")


def shades(name, base, rnd, n=4, a=0.06):
    return ip.shades(name, base, rnd, n, a)


def ribbed(name, radii, z0, z1, loc, mat, ribs=12, verts=20, dent=0.035):
    """A ribbed paper body turned round Z: `radii(t)` its radius from 0 (bottom) to 1, a bamboo rib every 1/ribs (the
    paper dips a little between them)."""
    prof = []
    n = ribs * 2
    for i in range(n + 1):
        t = i / n
        r = radii(t) * (1.0 if i % 2 == 0 else 1.0 - dent)
        prof.append((max(r, 0.0), z0 + (z1 - z0) * t))
    return ip.soft(k.lathe(name, prof, loc, mat, verts=verts))


# --- the sky lantern ------------------------------------------------------------------------------------------------

def sky_lantern_a():
    k.reset()
    rnd = random.Random(1311)
    paper = k.mat("WashiPaperGlow", (1.0, 0.80, 0.52), glow=True)
    H, R = 0.9, 0.36

    def r(t):  # (round shoulders, narrowing to an open foot)
        return R * (0.62 + 0.38 * math.sin(math.pi * min(1.0, 0.25 + t * 0.85))) * (1.0 - 0.15 * (1 - t) ** 3)
    ribbed("SkyLanternPaper", r, -H / 2, H / 2, (0, 0, 0), paper, ribs=6, verts=24, dent=0.02)
    ss.cyl("SkyLanternTop", R * 0.6, 0.03, (0, 0, H / 2), paper, verts=24)
    bamboo = k.mat("BambooHoop", (0.72, 0.62, 0.38))
    pts = [(r(0) * math.cos(a / 16 * math.tau), r(0) * math.sin(a / 16 * math.tau), -H / 2) for a in range(17)]
    ip.rod("Hoop", pts, 0.008, bamboo)
    wire = k.mat("WireCord", (0.32, 0.28, 0.24))
    for a in (0.0, math.pi / 2):
        ip.rod("CrossWire", [(-math.cos(a) * r(0), -math.sin(a) * r(0), -H / 2), (math.cos(a) * r(0), math.sin(a) * r(0), -H / 2)], 0.004, wire)
    ip.sbox("FuelCake", (0.07, 0.07, 0.04), (0, 0, -H / 2 + 0.01), k.mat("WaxCake", (0.88, 0.80, 0.62)), r=0.012)
    flame = k.mat("FlameGlow", (1.0, 0.72, 0.28), glow=True)
    ip.soft(k.lathe("Flame", [(0.0, 0.0), (0.03, 0.02), (0.025, 0.06), (0.0, 0.11)], (0, 0, -H / 2 + 0.03), flame, verts=10))
    for i in range(8):  # (the bamboo ribs inside, showing through as faint lines)
        a = i / 8 * math.tau + 0.2
        ip.rod("RibShadow", [(r(t) * 1.003 * math.cos(a), r(t) * 1.003 * math.sin(a), -H / 2 + H * t) for t in [j / 10 for j in range(11)]],
               0.0025, k.mat("RibPaper", (0.95, 0.70, 0.42), glow=True))
    for i in range(3):  # (the paper's seams, a darker line between sheets)
        a = i / 3 * math.tau + rnd.uniform(-0.1, 0.1)
        ip.rod("PaperSeam", [(r(t) * 1.004 * math.cos(a), r(t) * 1.004 * math.sin(a), -H / 2 + H * t) for t in [j / 8 for j in range(9)]],
               0.003, k.mat("SeamPaper", (0.90, 0.64, 0.36), glow=True))
    return "sky_lantern_a"


# --- the goldfish lantern -------------------------------------------------------------------------------------------

def goldfish_lantern_a():
    k.reset()
    rnd = random.Random(1312)
    red = k.mat("GoldfishPaperRed", (0.95, 0.33, 0.20), glow=True)
    red_deep = k.mat("GoldfishFinRed", (0.90, 0.26, 0.16), glow=True)
    white = k.mat("GoldfishPaperWhite", (1.0, 0.94, 0.86), glow=True)
    ray = k.mat("FinRay", (0.74, 0.18, 0.10), glow=True)
    L, R = 0.74, 0.25

    def r(t):  # (an egg: a full round head at t 0, tapering to a narrow tail root at t 1)
        return R * (math.sin(math.pi * (0.04 + 0.9 * t)) ** 0.7) * (1.08 - 0.5 * t ** 2)
    body = ribbed("GoldfishBody", r, -L / 2, L / 2, (0, 0, 0), red, ribs=8, verts=24, dent=0.025)
    body.rotation_euler = (-math.pi / 2, 0, 0)  # (t 0, the head, to -Y: the front)
    body.scale = (0.9, 1.0, 1.0)
    # the white belly: an under-shell, a little bigger than the body there
    belly = ip.soft(k.lathe("GoldfishBelly", [(0.0, -L * 0.36), (r(0.12) * 0.75, -L * 0.3), (r(0.35) * 0.82, -L * 0.1),
                                              (r(0.6) * 0.75, L * 0.1), (0.0, L * 0.24)], (0, 0, -0.085), white, verts=20))
    belly.rotation_euler = (-math.pi / 2, 0, 0)
    belly.scale = (0.85, 0.5, 1.0)
    # its bulging eyes on the head's sides, looking ahead: a white dome, a black pupil, a glint
    for sd in (-1, 1):
        x, y, z = sd * R * 0.56, -L * 0.3, 0.07
        e = ip.soft(k.lathe("EyeWhite", [(0.0, 0.0), (0.07, 0.0), (0.065, 0.03), (0.035, 0.055), (0.0, 0.062)], (x, y, z), white, verts=18))
        e.rotation_euler = (0, sd * math.radians(70), sd * math.radians(-25))
        p = ip.soft(k.lathe("EyePupil", [(0.0, 0.0), (0.045, 0.0), (0.04, 0.02), (0.0, 0.03)], (x + sd * 0.05, y - 0.02, z + 0.005),
                            k.mat("EyeInk", (0.06, 0.04, 0.04)), verts=16))
        p.rotation_euler = (0, sd * math.radians(70), sd * math.radians(-25))
        ss.stud("EyeGlint", (x + sd * 0.072, y - 0.035, z + 0.03), 0.011, k.mat("Glint", (1.0, 1.0, 1.0)), facing=(0, sd * math.pi / 2, 0))
    # a small round mouth, lips a deeper red
    ip.soft(k.lathe("Mouth", [(0.0, 0.0), (0.035, 0.0), (0.03, 0.015), (0.015, 0.02), (0.0, 0.012)], (0, -L / 2 - 0.0, -0.03), red_deep, verts=14)).rotation_euler = (math.pi / 2, 0, 0)
    # the dorsal fin: an arched sheet along the back, rays fanning back
    dorsal = []
    for j in range(9):
        t = j / 8
        y = -0.12 + 0.3 * t
        top = 0.13 * math.sin(math.pi * min(1.0, t * 1.15)) + 0.01
        dorsal.append([(0, y, r(0.3 + 0.4 * t) * 0.98), (0, y + 0.05 * t, r(0.3 + 0.4 * t) + top)])
    ss.loft("DorsalFin", dorsal, [red_deep], solid=0.008)
    for j in range(5):
        t = (j + 0.5) / 5
        y = -0.12 + 0.3 * t
        ip.rod("DorsalRay", [(0, y, r(0.3 + 0.4 * t) * 0.99), (0.0, y + 0.05 * t, r(0.3 + 0.4 * t) + 0.13 * math.sin(math.pi * min(1.0, t * 1.15)))], 0.0035, ray)
    # side fins, small paddles behind the eyes
    for sd in (-1, 1):
        ss.loft("SideFin", [[(sd * R * 0.82, -0.08 + 0.035 * j, -0.08), (sd * (R * 0.82 + 0.1 - 0.012 * j), -0.03 + 0.045 * j, -0.15 - 0.012 * j)] for j in range(5)],
                [red_deep], solid=0.006)
    # the tail: its own part (the game swings it): two wide lobes flowing back and out in a soft V, wavy edged,
    # with fine rays lying on them
    tail_parts = []
    root = L / 2 - 0.03
    for sd in (-1, 1):
        rings = []
        for j in range(9):
            t = j / 8
            ang = sd * (0.15 + 0.95 * t)  # (fanning out round the root)
            reach = 0.32 + 0.05 * math.sin(t * math.pi * 3)  # (a wavy trailing edge)
            rings.append([(math.sin(ang) * 0.03, root, 0.0),
                          (math.sin(ang) * reach * 0.75, root + math.cos(ang * 0.6) * reach, -0.04 - 0.12 * t + 0.04 * math.sin(t * math.pi))])
        tail_parts.append(ss.loft("TailLobe", rings, [red_deep], solid=0.006))
        for j in range(6):
            t = (j + 0.5) / 6
            ang = sd * (0.15 + 0.95 * t)
            reach = 0.3
            tail_parts.append(ip.rod("TailRay", [(math.sin(ang) * 0.03, root, 0.004),
                                                 (math.sin(ang) * reach * 0.75, root + math.cos(ang * 0.6) * reach, -0.036 - 0.12 * t + 0.04 * math.sin(t * math.pi))], 0.003, ray))
    bpy.ops.object.select_all(action="DESELECT")
    for o in tail_parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = tail_parts[0]
    bpy.ops.object.join()
    tail = bpy.context.active_object
    tail.name = "Tail"
    bpy.context.scene.cursor.location = (0, root, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    # the bamboo ribs showing through the paper as fine darker rings; the hanging cord on its back
    for i in range(1, 8):
        t = i / 8
        y = -L / 2 + L * t
        rr = r(t) * 1.004
        ip.rod("BambooRib", [(rr * 0.9 * math.cos(a / 24 * math.tau), y, rr * math.sin(a / 24 * math.tau)) for a in range(25)],
               0.0035, k.mat("RibShadow", (0.80, 0.24, 0.14), glow=True))
    rope = k.mat("CordRope", (0.30, 0.22, 0.16))
    top = r(0.3) + 0.005
    ip.rod("CordLoop", [(0, -0.12, top), (0, -0.1, top + 0.1), (0, -0.02, top + 0.12), (0, 0.0, top)], 0.005, rope)
    rnd.random()
    return "goldfish_lantern_a"


# --- the river lantern ----------------------------------------------------------------------------------------------

def river_lantern_a():
    k.reset()
    rnd = random.Random(1313)
    wood = shades("WoodFloat", (0.52, 0.38, 0.24), rnd, 3, 0.05)
    for i in range(3):  # (the float: three boards side by side, a little apart in height and shade)
        ip.sbox("FloatPlank", (0.44, 0.145, 0.05 + 0.006 * i), (0, -0.145 + 0.145 * i, 0.025 + 0.003 * i), wood[i % 3], r=0.012)
    for sd in (-1, 1):
        ip.sbox("FloatBatten", (0.04, 0.44, 0.03), (sd * 0.16, 0, 0.06), wood[(sd + 1) // 2], r=0.008)
    paper = k.mat("WashiWallGlow", (1.0, 0.88, 0.66), glow=True)
    H, W = 0.34, 0.30
    for sd in (-1, 1):
        ip.sbox("WashiWall", (W, 0.008, H), (0, sd * W / 2, 0.07 + H / 2), paper, r=0.003)
        ip.sbox("WashiWall", (0.008, W, H), (sd * W / 2, 0, 0.07 + H / 2), paper, r=0.003)
    batten = k.mat("WoodBatten", (0.36, 0.24, 0.15))
    for x in (-1, 1):
        for y in (-1, 1):
            ip.sbox("Batten", (0.02, 0.02, H + 0.02), (x * W / 2, y * W / 2, 0.07 + H / 2), batten, r=0.005)
    for z in (0.07, 0.07 + H):
        for sd in (-1, 1):
            ip.sbox("Batten", (W + 0.02, 0.02, 0.02), (0, sd * W / 2, z), batten, r=0.005)
            ip.sbox("Batten", (0.02, W + 0.02, 0.02), (sd * W / 2, 0, z), batten, r=0.005)
    # a lotus painted on each wall: five pink petals and a gold heart, two green leaves under it
    petal = k.mat("LotusPetal", (0.94, 0.58, 0.66))
    leafm = k.mat("LotusLeaf", (0.40, 0.58, 0.34))
    for wall in range(4):
        ang = wall * math.pi / 2
        cx, cy = math.sin(ang) * (W / 2 + 0.006), -math.cos(ang) * (W / 2 + 0.006)
        for j, tilt in enumerate((-0.9, -0.45, 0.0, 0.45, 0.9)):
            h = 0.1 if j == 2 else (0.085 if abs(tilt) < 0.6 else 0.065)
            o = ip.soft(k.lathe("LotusPetalPaint", [(0.0, 0.0), (0.022, h * 0.3), (0.018, h * 0.75), (0.0, h)], (0, 0, 0), petal, verts=10))
            o.scale = (1.0, 0.12, 1.0)
            o.rotation_euler = (0, tilt, ang)
            o.location = (cx + math.cos(ang) * math.sin(tilt) * 0.0, cy, 0.2)
            o.location = (cx, cy, 0.2)
        ss.stud("LotusHeart", (cx, cy, 0.205), 0.016, k.mat("LotusGold", (0.95, 0.76, 0.30)), facing=(math.pi / 2, 0, ang))
        for sd in (-1, 1):
            o = ip.soft(k.lathe("LotusLeafPaint", [(0.0, 0.0), (0.03, 0.02), (0.022, 0.06), (0.0, 0.075)], (0, 0, 0), leafm, verts=10))
            o.scale = (1.0, 0.12, 1.0)
            o.rotation_euler = (0, sd * 1.35, ang)
            o.location = (cx, cy, 0.18)
    ss.cyl("Candle", 0.025, 0.08, (0, 0, 0.11), k.mat("WaxCandle", (0.96, 0.93, 0.86)), verts=12)
    ip.soft(k.lathe("Flame", [(0.0, 0.0), (0.02, 0.015), (0.015, 0.04), (0.0, 0.07)], (0, 0, 0.15), k.mat("FlameGlow", (1.0, 0.70, 0.28), glow=True), verts=10))
    return "river_lantern_a"


# --- the kite -------------------------------------------------------------------------------------------------------

def kite_a():
    k.reset()
    rnd = random.Random(1314)
    W, H = 1.2, 1.5
    red = k.mat("KitePaperRed", (0.82, 0.22, 0.16))
    pale = k.mat("KitePaperCream", (0.97, 0.92, 0.80))
    ink = k.mat("KiteInk", (0.14, 0.10, 0.09))
    ip.sbox("KiteSheet", (W, 0.012, H), (0, 0, 0), red, r=0.004)
    ip.sbox("KiteBorder", (W + 0.04, 0.008, H + 0.04), (0, 0.004, 0), pale, r=0.004)
    ss.cyl("KiteCrest", 0.38, 0.014, (0, -0.006, 0.08), pale, verts=40, rot=(math.pi / 2, 0, 0))
    ss.cyl("KiteSun", 0.2, 0.016, (0, -0.01, 0.08), k.mat("KiteSunRed", (0.86, 0.20, 0.14)), verts=36, rot=(math.pi / 2, 0, 0))
    pts = [(0.3 * math.cos(a / 32 * math.tau), -0.016, 0.08 + 0.3 * math.sin(a / 32 * math.tau)) for a in range(33)]
    ip.rod("CrestRing", pts, 0.01, ink)
    for i in range(12):  # (the sun's rays, brushed)
        a = i / 12 * math.tau
        ip.rod("SunRay", [(0.23 * math.cos(a), -0.016, 0.08 + 0.23 * math.sin(a)), (0.27 * math.cos(a), -0.016, 0.08 + 0.27 * math.sin(a))], 0.012,
               k.mat("KiteSunRed", (0.86, 0.20, 0.14)))
    for z in (-0.5, -0.58):  # (two ink bands across its foot)
        ip.sbox("InkBand", (W - 0.1, 0.006, 0.035), (0, -0.01, z), ink, r=0.004)
    bamboo = k.mat("BambooFrame", (0.74, 0.64, 0.40))
    for x in (-W / 2 + 0.03, W / 2 - 0.03, 0.0):
        ip.rod("BambooSpar", [(x, 0.012, -H / 2), (x, 0.012, H / 2)], 0.008, bamboo)
    for z in (-H / 2 + 0.05, H / 2 - 0.05, 0.1):
        ip.rod("BambooSpar", [(-W / 2, 0.012, z), (W / 2, 0.012, z)], 0.008, bamboo)
    cord = k.mat("CordLine", (0.88, 0.86, 0.80))
    for x, z in ((-W / 2, H / 2), (W / 2, H / 2), (-W / 2, -H / 2), (W / 2, -H / 2)):  # (the bridle meeting in front)
        ip.rod("Bridle", [(x * 0.95, -0.01, z * 0.95), (0, -0.45, -0.1)], 0.003, cord)
    bows = [k.mat("BowPaper", c) for c in ((0.97, 0.92, 0.80), (0.98, 0.80, 0.30), (0.30, 0.50, 0.70))]
    for i in range(6):  # (its tail: a cord with paper bows)
        z = -H / 2 - 0.12 - 0.22 * i
        x = 0.06 * math.sin(i * 1.3)
        ip.rod("TailCord", [(x, 0, z + 0.22), (x, 0, z)], 0.003, cord)
        for sd in (-1, 1):
            ip.sbox("Bow", (0.09, 0.008, 0.05), (x + sd * 0.05, 0, z), bows[i % 3], r=0.004, rot=(0, sd * 0.3, 0))
    rnd.random()
    return "kite_a"


# --- birds ----------------------------------------------------------------------------------------------------------

def bird(name, span, body_col, wing_col, tip_col, belly_col, beak_col, hook, bars=None):
    k.reset()
    body = k.mat(name + "BodyFeathers", body_col)
    belly = k.mat(name + "BellyFeathers", belly_col)
    wing = k.mat(name + "WingFeathers", wing_col)
    tip = k.mat(name + "TipFeathers", tip_col)
    L = span * 0.42
    b = ip.soft(k.lathe(name + "Body", [(0.0, -L / 2), (L * 0.1, -L * 0.42), (L * 0.17, -L * 0.15), (L * 0.15, L * 0.15), (L * 0.07, L * 0.42), (0.0, L / 2)],
                        (0, 0, 0), body, verts=16))
    b.rotation_euler = (math.pi / 2, 0, 0)
    bl = ip.soft(k.lathe(name + "Belly", [(0.0, -L * 0.35), (L * 0.14, -L * 0.12), (L * 0.12, L * 0.2), (0.0, L * 0.32)], (0, 0, -L * 0.04), belly, verts=14))
    bl.rotation_euler = (math.pi / 2, 0, 0)
    bl.scale = (0.95, 1.0, 0.8)
    head = ip.soft(k.lathe(name + "Head", [(0.0, -L * 0.1), (L * 0.1, -L * 0.06), (L * 0.11, L * 0.03), (0.0, L * 0.1)], (0, -L * 0.48, L * 0.05), body, verts=14))
    beak = k.mat(name + "Beak", beak_col)
    ip.rod(name + "Beak", [(0, -L * 0.56, L * 0.06), (0, -L * 0.66, L * 0.04), (0, -L * 0.68, L * 0.0 - (0.02 * span if hook else 0.0))], 0.012 * span, beak)
    for sd in (-1, 1):
        ss.stud(name + "Eye", (sd * L * 0.085, -L * 0.53, L * 0.08), 0.008 * span, k.mat("EyeInk", (0.05, 0.04, 0.04)), facing=(0, sd * math.pi / 2, 0))
    # the wings: a soft sheet out to each side (a gentle dihedral), then the long primaries as separate feathers
    for sd in (-1, 1):
        rings = []
        for j in range(7):
            t = j / 6
            x = sd * (L * 0.12 + span * 0.42 * t)
            chord = L * (0.36 - 0.18 * t)
            z = 0.06 * span * t ** 1.5
            rings.append([(x, -L * 0.18 - 0.02 * t * span, z), (x, -L * 0.18 + chord, z - 0.01 * span)])
        ss.loft(name + "Wing", rings, [wing], solid=0.01 * span)
        for f in range(5):
            a = f / 4
            x0 = sd * span * 0.44
            ip.rod(name + "Primary", [(x0, -L * 0.15 + a * L * 0.14, 0.06 * span), (x0 + sd * span * (0.08 - 0.02 * a), -L * 0.14 + a * L * 0.2, 0.065 * span)],
                   0.012 * span, tip)
        if bars:
            for j in range(3):
                t = 0.3 + 0.2 * j
                ip.rod(name + "WingBar", [(sd * (L * 0.12 + span * 0.42 * t), -L * 0.16, 0.06 * span * t ** 1.5 + 0.004),
                                          (sd * (L * 0.12 + span * 0.42 * t), -L * 0.16 + L * (0.36 - 0.18 * t) * 0.8, 0.06 * span * t ** 1.5 - 0.002)],
                       0.006 * span, k.mat(name + "BarFeathers", bars))
    # the tail fan
    for f in range(5):
        a = (f - 2) / 2
        ip.rod(name + "TailFeather", [(0, L * 0.4, 0), (a * L * 0.14, L * 0.72, 0.01)], 0.022 * span, tip if not bars else wing)
    head.name = name + "Head"
    return name.lower() + "_a"


def hawk_a():
    return bird("Hawk", 1.3, (0.46, 0.32, 0.20), (0.42, 0.30, 0.20), (0.22, 0.16, 0.12), (0.86, 0.78, 0.62), (0.90, 0.76, 0.30), True,
                bars=(0.30, 0.20, 0.14))


def gull_a():
    return bird("Gull", 1.0, (0.97, 0.97, 0.96), (0.72, 0.75, 0.78), (0.12, 0.12, 0.13), (0.99, 0.99, 0.98), (0.96, 0.80, 0.22), False)


MODELS = {f.__name__: f for f in (sky_lantern_a, goldfish_lantern_a, river_lantern_a, kite_a, hawk_a, gull_a)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        out = MODELS[name]()
        if os.environ.get("RENDER_TO"):
            import icon_render
            icon_render.render(os.path.join(os.environ["RENDER_TO"], "touch_" + out + ".png"), yaw=float(os.environ.get("YAW", "-30")),
                               pitch=float(os.environ.get("PITCH", "32")))
            continue
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
        k.export(os.path.join(OUT, out + ".glb"))
        print("MODEL", out, "objects", len(bpy.data.objects), "triangles", tris)
