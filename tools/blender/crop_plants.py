"""The crops in 3D (D139, the owner on D138's painted plants: "it looks 2D, make it 3D"). One plant per model, in the
four stages of Hibi Town's crop paintings (tools/paint/crops: 0 sprout, 1 young, 2 growing, 3 ripe) and their look:
chubby rounded leaves (real curved, thick leaves, a raised midrib), round fruit with a soft shine, Hibi Town's warm
greens, a soft soil mound. Each part is painted into vertex colours with the light from above (the top brighter, the
foot darker, the undersides in shade) and the whole plant is ONE mesh with ONE material ("Crop__vcol__plant"): a field
of 200 plants is 200 draw calls, about 1,000 triangles each.

  blender -b --factory-startup --python tools/blender/crop_plants.py -- [crop ids]     # nothing: all

Writes assets/models/crops3d/<crop>_<0..3>.glb. Base centre at z 0 (the plot's soil), metres, front -Y.
"""
import math
import os
import random
import sys
import zlib

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import market_kit as k  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models/crops3d")


def rgb(r, g, b):
    return (r / 255.0, g / 255.0, b / 255.0)


# Hibi Town's crop palette (tools/paint/crops/crops.py)
# D141 (the owner's reference: stylized low-poly crops): bright yellow-greens, each leaf greener at its stem and
# yellower at its tip
G_BACK = rgb(52, 138, 66)     # (D144: fresher, more saturated greens, a little cool in the shade)
G_MID = rgb(86, 170, 64)
G_FRONT = rgb(128, 196, 70)
TIP_YELLOW = rgb(184, 222, 92)
GREENS = (G_BACK, G_MID, G_FRONT)
STEM = rgb(92, 156, 70)
EARTH = rgb(176, 122, 82)  # (the plot's own soil: the mound reads as earth heaped round the plant, not a hole)
WHITE = rgb(255, 253, 246)

PARTS = []  # (object, colour) of the plant being built
CHUBBY_LEAF = 1.3
CHUBBY_STEM = 2.2


def part(obj, colour):
    PARTS.append((obj, colour))
    return obj


def _mat():
    return k.mat("Crop__vcol__plant", (1.0, 1.0, 1.0))


def _new(name):
    me = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# --- the pieces -------------------------------------------------------------------------------------------------------

def _axis(base, yaw, tilt, length, bend, t):
    """A point along a leaf's axis: leaving `base` at `tilt` from upright toward `yaw`, bending further out (and
    down) by `bend` along its length."""
    a = tilt + bend * t
    x = y = z = 0.0
    n = 12
    for i in range(int(t * n)):
        ai = tilt + bend * (i / n)
        x += math.sin(ai) * length / n
        z += math.cos(ai) * length / n
    d = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    return Vector(base) + d * x + Vector((0, 0, z)), a


def leaf(name, base, yaw, tilt, length, width, colour, bend=0.5, thick=0.012, fold=0.25, round_tip=0.22, prof=None):
    """D141, the reference's leaf: a simple pointed leaf (wide middle, a point at its tip), folded into a V along its
    midrib, few polygons and flat-shaded so its facets catch the light; a thin double-sided blade; coloured from the
    plant's green at its stem to yellow-green at its tip. (`round_tip` > 0.3 keeps a rounder end.)"""
    tip_w = 0.07 if round_tip <= 0.3 else round_tip * 0.6  # (D146: a softer, slightly rounded point)
    prof = prof or ((0.0, 0.08), (0.28, 0.44), (0.58, 0.5), (0.84, 0.3), (1.0, tip_w))
    width *= CHUBBY_LEAF
    length *= 0.92
    thick = max(thick, 0.008)
    obj = _new(name)
    bm = bmesh.new()
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    top, bot, ts = [], [], []
    for t, hw in prof:
        p, a = _axis(base, yaw, tilt, length, bend, t)
        up = Vector((math.cos(yaw) * -math.cos(a), math.sin(yaw) * -math.cos(a), math.sin(a)))
        lift = fold * width * hw * 1.4  # (the V: the midrib low, the edges raised)
        row_t, row_b = [], []
        for u in (-1.0, 0.0, 1.0):
            q = p + side * u * width * hw + up * (lift * abs(u))
            row_t.append(bm.verts.new(q + up * thick))
            row_b.append(bm.verts.new(q - up * thick))
        top.append(row_t)
        bot.append(row_b)
        ts.append(t)
    for i in range(len(prof) - 1):
        for j in range(2):
            bm.faces.new([top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j]])
            bm.faces.new([bot[i][j], bot[i + 1][j], bot[i + 1][j + 1], bot[i][j + 1]])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True  # (D146, the owner: "a bit softer": smooth shading, the folded shape kept)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(_mat())
    obj["gradient_from"] = tuple(base)
    obj["gradient_len"] = length
    return part(obj, colour)


def ball(name, centre, radii, colour, subdiv=2):
    """D141: a faceted round body (a low-poly sphere, flat-shaded), like the reference's fruit."""
    small = max(radii) < 0.045
    bpy.ops.mesh.primitive_uv_sphere_add(segments=9 if small else 14, ring_count=6 if small else 9, radius=1.0, location=centre)
    o = bpy.context.active_object
    o.name = name
    o.scale = radii
    bpy.ops.object.transform_apply(scale=True)
    for poly in o.data.polygons:
        poly.use_smooth = True  # (D146: soft round fruit)
    o.data.materials.append(_mat())
    return part(o, colour)


def stem(name, a, b, r0, r1, colour=STEM, verts=6, curve=True):
    r0, r1 = max(r0 * CHUBBY_STEM, 0.012), max(r1 * CHUBBY_STEM, 0.009)  # (chunky stems, D139b)
    verts = max(verts, 7)
    a, b = Vector(a), Vector(b)
    if curve and (b - a).length > 0.08:  # (D141: a gentle curve, two segments)
        d = b - a
        sideways = d.cross(Vector((0, 0, 1)))
        if sideways.length < 1e-4:
            sideways = Vector((1, 0, 0))
        mid = a + d * 0.5 + sideways.normalized() * d.length * 0.08
        rm = (r0 + r1) / 2 / CHUBBY_STEM
        stem(name + "A", a, mid, r0 / CHUBBY_STEM, rm, colour, verts, False)
        return stem(name + "B", mid, b, rm, r1 / CHUBBY_STEM, colour, verts, False)
    d = b - a
    o = k.cyl(name, r0, d.length, tuple((a + b) / 2), _mat(), verts=verts, r2=r1)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return part(o, colour)


def mound(w=0.22):
    """D141: no mound (the reference's plants stand straight in the plot's soil)."""
    return


def rosette(name, rnd, n, length, width, tilt, bend=0.5, base=(0, 0, 0.03), colours=GREENS, round_tip=0.22):
    for i in range(n):
        yaw = i * math.tau / n + rnd.uniform(-0.25, 0.25)
        leaf(f"{name}{i}", base, yaw, tilt + rnd.uniform(-0.12, 0.12), length * rnd.uniform(0.85, 1.05), width,
             colours[i % len(colours)], bend=bend, round_tip=round_tip)


def sprout(rnd, tint=G_FRONT):
    mound(0.12)
    stem("SproutStem", (0, 0, 0.02), (0, 0, 0.08), 0.008, 0.007)
    yaw = rnd.uniform(0, math.pi)
    for i, c in enumerate((G_MID, tint)):
        leaf(f"Seedleaf{i}", (0, 0, 0.08), yaw + i * math.pi, 1.15, 0.075, 0.08, c, bend=0.2, round_tip=0.4)


def trefoil(name, at, yaw, r, colour, tilt=1.2):
    for j, o in enumerate((-0.8, 0.0, 0.8)):
        leaf(f"{name}_{j}", at, yaw + o, tilt, r, r * 0.95, colour, bend=0.25, round_tip=0.45,
             prof=((0.0, 0.1), (0.3, 0.45), (0.6, 0.52), (0.85, 0.4), (1.0, 0.0)))


def flower(name, at, r, petal=WHITE, middle=rgb(250, 200, 70), n=5):
    r *= 1.5  # (chunky, D139b)
    for i in range(n):
        a = i * math.tau / n
        ball(f"{name}P{i}", (at[0] + math.cos(a) * r * 0.6, at[1] + math.sin(a) * r * 0.6, at[2]), (r * 0.55, r * 0.55, r * 0.2), petal, 1)
    ball(f"{name}M", (at[0], at[1], at[2] + r * 0.1), (r * 0.35, r * 0.35, r * 0.25), middle, 1)


def fruit(name, at, r, colour, squash=1.0):
    return ball(name, at, (r, r, r * squash), colour)


# --- the crops (the paintings' stages, in 3D) -------------------------------------------------------------------------

def daikon(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.2)
    if st >= 2:  # the white shoulder out of the soil, pale green at its top
        w, h = (0.08, 0.09) if st == 2 else (0.12, 0.18)
        o = k.lathe("DaikonRoot", [(0.0, -0.02), (w, -0.02), (w * 1.02, h * 0.6), (w * 0.85, h * 0.95), (w * 0.4, h * 1.08), (0.0, h * 1.1)],
                    (0, 0, 0), _mat(), verts=14)
        part(o, WHITE)
        part(k.lathe("DaikonTop", [(0.0, h * 0.85), (w * 0.9, h * 0.85), (w * 0.5, h * 1.08), (0.0, h * 1.12)], (0, 0, 0.002), _mat(), verts=14),
             rgb(196, 222, 150))
    n, ln = (4, 0.2) if st == 1 else ((6, 0.3) if st == 2 else (7, 0.36))
    z = 0.04 if st == 1 else (0.08 if st == 2 else 0.15)
    rosette("DaikonLeaf", rnd, n, ln, 0.1, 0.45, bend=0.7, base=(0, 0, z))


def cabbage(st, rnd):
    if st == 0:
        return sprout(rnd, rgb(176, 214, 120))
    mound(0.24)
    outer = (5, 7, 8)[st - 1]
    size = (0.17, 0.24, 0.27)[st - 1]
    rosette("CabbageOuter", rnd, outer, size, size * 0.85, 1.05, bend=0.55, round_tip=0.42, colours=(G_BACK, G_MID))
    if st >= 2:  # the round head, pale, wrapped in its inner leaves
        hr = 0.08 if st == 2 else 0.13
        pale = rgb(196, 226, 150)
        ball("CabbageHead", (0, 0, hr * 0.95), (hr, hr, hr * 0.92), pale)
        for i in range(4 if st == 3 else 3):
            yaw = i * math.tau / (4 if st == 3 else 3) + rnd.uniform(-0.2, 0.2)
            leaf(f"CabbageWrap{i}", (math.cos(yaw) * hr * 0.4, math.sin(yaw) * hr * 0.4, 0.02), yaw, 0.35, hr * 2.0, hr * 1.5,
                 rgb(176, 214, 128), bend=-1.4, fold=0.1, round_tip=0.5)


def soybeans(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.18)
    h = (0.16, 0.28, 0.33)[st - 1]
    stem("SoyStem", (0, 0, 0.02), (0.01, 0, h), 0.012, 0.008)
    n = 2 + st * 2
    for j in range(n):
        z = 0.06 + j * (h - 0.06) / n
        yaw = j * 2.4 + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(yaw), math.sin(yaw), 0)) * 0.05
        stem(f"SoyStalk{j}", (0, 0, z), (out.x, out.y, z + 0.05), 0.005, 0.004)
        trefoil(f"SoyLeaf{j}", (out.x, out.y, z + 0.05), yaw, 0.075 + st * 0.008, GREENS[(j + 1) % 3])
    if st == 2:
        for j, (x, y) in enumerate(((-0.04, 0.03), (0.05, -0.02))):
            flower(f"SoyFlower{j}", (x, y, h * 0.6), 0.018, rgb(232, 190, 236), rgb(250, 230, 120), 4)
    if st == 3:  # fuzzy pods hanging round the stem
        for j in range(6):
            yaw = j * 1.1
            z = h * (0.3 + 0.1 * (j % 4))
            o = k.blob(f"SoyPod{j}", (0.035, 0.03, 0.09), (math.cos(yaw) * 0.04, math.sin(yaw) * 0.04, z), _mat(), rot=(0.5, 0, yaw), subdiv=2)
            part(o, rgb(168, 196, 104))


def tea_leaves(st, rnd):
    if st == 0:
        return sprout(rnd, rgb(120, 176, 84))
    mound(0.26)
    w, h = (0.14, 0.13) if st == 1 else ((0.22, 0.2) if st == 2 else (0.25, 0.24))
    ball("TeaBush", (0, 0, h * 0.55), (w, w * 0.9, h * 0.6), rgb(70, 128, 70))  # (the clipped round bush)
    n = 12 + st * 8
    for i in range(n):  # glossy small leaves over it, lighter near the top
        a = rnd.uniform(0, math.tau)
        el = rnd.uniform(0.0, 1.2)
        p = Vector((math.cos(a) * math.cos(el) * w, math.sin(a) * math.cos(el) * w * 0.9, h * 0.55 + math.sin(el) * h * 0.6))
        col = G_FRONT if p.z > h * 0.85 else (G_MID if p.z > h * 0.5 else G_BACK)
        leaf(f"TeaLeaf{i}", tuple(p * 0.96), a, 0.6 + (1.2 - el) * 0.5, 0.045, 0.03, col, bend=0.3, round_tip=0.35)
    if st == 3:  # the fresh first flush on top, bright
        for i in range(8):
            a = i * math.tau / 8
            leaf(f"TeaFlush{i}", (math.cos(a) * w * 0.5, math.sin(a) * w * 0.45, h * 1.08), a, 0.35, 0.05, 0.03, rgb(188, 226, 108), bend=0.2)


def azuki(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.18)
    h = (0.15, 0.24, 0.27)[st - 1]
    for s in (-1, 1):
        stem(f"AzukiStem{s}", (0, 0, 0.02), (s * 0.04, 0, h), 0.009, 0.006)
    n = 2 + st * 2
    for j in range(n):
        z = 0.06 + j * (h - 0.04) / n
        s = 1 if j % 2 else -1
        leaf(f"AzukiLeaf{j}", (s * 0.03, 0, z), (0 if s > 0 else math.pi) + rnd.uniform(-0.6, 0.6), 1.0, 0.11, 0.08, GREENS[(j + 2) % 3],
             bend=0.4, round_tip=0.4)
    if st == 2:
        for j, (x, y) in enumerate(((-0.06, 0.02), (0.06, -0.03))):
            flower(f"AzukiFlower{j}", (x, y, h * 0.75), 0.016, rgb(250, 226, 90), rgb(240, 190, 60), 4)
    if st == 3:  # long thin ripe pods, red beans spilled at the foot
        for j in range(5):
            yaw = j * 1.3
            o = k.blob(f"AzukiPod{j}", (0.024, 0.024, 0.11), (math.cos(yaw) * 0.05, math.sin(yaw) * 0.05, h * 0.5), _mat(), rot=(0.7, 0, yaw), subdiv=1)
            part(o, rgb(196, 160, 104))
        for j in range(6):
            a = j * 1.05 + rnd.uniform(-0.2, 0.2)
            fruit(f"AzukiBean{j}", (math.cos(a) * 0.13, math.sin(a) * 0.11 - 0.05, 0.025), 0.024, rgb(168, 44, 48), 0.8)


def wheat(st, rnd):
    """A chunky sheaf (D139b): a few thick stalks bunched together, fat round grains stacked into plump heads, golden
    when ripe."""
    if st == 0:
        return sprout(rnd)
    mound(0.16)
    h = (0.2, 0.34, 0.42)[st - 1]
    stalk = rgb(140, 190, 92) if st < 3 else rgb(228, 194, 108)
    head = rgb(160, 204, 104) if st < 3 else rgb(250, 212, 112)
    blade = G_MID if st < 3 else rgb(214, 192, 106)
    for i in range(5):  # blades at the foot
        leaf(f"WheatBlade{i}", (0, 0, 0.02), i * math.tau / 5 + 0.3, 0.55, h * 0.5, 0.035, blade, bend=0.6, round_tip=0.15)
    count = 4 + st
    for i in range(count):
        a = i * math.tau / count + rnd.uniform(-0.2, 0.2)
        rr = 0.025 if i else 0.0
        foot = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.02))
        hh = h * rnd.uniform(0.88, 1.04)
        top = foot + Vector((math.cos(a) * hh * 0.22, math.sin(a) * hh * 0.22, hh))  # (leaning out: a sheaf)
        stem(f"WheatStalk{i}", foot, top, 0.009, 0.007, stalk)
        if st >= 2:  # a plump head of stacked round grains
            lean = (top - foot).normalized()
            for g in range(3):
                for s2 in (-1, 1):
                    side = Vector((-math.sin(a), math.cos(a), 0)) * s2 * 0.022
                    fruit(f"Grain{i}_{g}_{s2}", tuple(top + side + lean * (0.026 + g * 0.042)), 0.03, head, 1.2)
            fruit(f"HeadTip{i}", tuple(top + lean * 0.16), 0.026, head, 1.3)


def strawberry(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.22)
    n = (4, 6, 7)[st - 1]
    for i in range(n):  # round trefoils on little stalks
        yaw = i * math.tau / n + rnd.uniform(-0.2, 0.2)
        ln = (0.08, 0.11, 0.12)[st - 1]
        tip = Vector((math.cos(yaw) * ln * 0.7, math.sin(yaw) * ln * 0.7, ln))
        stem(f"StrawStalk{i}", (0, 0, 0.02), tuple(tip), 0.005, 0.004)
        trefoil(f"StrawLeaf{i}", tuple(tip), yaw, (0.05, 0.06, 0.065)[st - 1], GREENS[[0, 2, 1][i % 3]])
    if st == 2:
        for j, a in enumerate((0.6, 2.8, 4.6)):
            flower(f"StrawFlower{j}", (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.1), 0.02)
    if st == 3:
        flower("StrawFlower", (0.02, 0.05, 0.13), 0.018)
        for j, a in enumerate((0.3, 1.9, 3.3, 4.8, 5.8)):  # red berries lying out on the soil
            p = (math.cos(a) * 0.15, math.sin(a) * 0.12, 0.035)
            o = k.lathe(f"Berry{j}", [(0.0, 0.0), (0.03, 0.01), (0.05, 0.045), (0.045, 0.075), (0.0, 0.085)], p, _mat(), verts=12)
            o.rotation_euler = (math.pi, 0, 0)
            o.location = (p[0], p[1], 0.09)
            part(o, rgb(240, 64, 78))
            for c in range(3):
                leaf(f"BerryCap{j}_{c}", (p[0], p[1], 0.092), c * 2.1, 1.2, 0.03, 0.016, G_MID, bend=0.3)


def sweet_potato(st, rnd):
    """A soft mound of big round heart leaves, overlapping (D139b); purple tubers peeking out when ripe."""
    if st == 0:
        return sprout(rnd)
    mound(0.24)
    n = (5, 8, 10)[st - 1]
    heart = ((0.0, 0.1), (0.15, 0.6), (0.4, 0.7), (0.7, 0.55), (0.92, 0.25), (1.0, 0.0))
    for i in range(n):
        yaw = i * math.tau / n * 1.6 + rnd.uniform(-0.2, 0.2)  # (two turns round: leaves over leaves)
        ring = 0.03 + 0.05 * (i % 2)
        at = (math.cos(yaw) * ring, math.sin(yaw) * ring, 0.03 + 0.03 * (i % 3))
        ln = (0.11, 0.14, 0.16)[st - 1]
        leaf(f"Heart{i}", at, yaw, 0.95 - 0.25 * (i % 2), ln, ln * 0.85, GREENS[[0, 2, 1][i % 3]], bend=0.35, round_tip=0.3, prof=heart)
    if st == 3:  # purple-red tubers peeking out of the soil
        for j, a in enumerate((0.4, 2.5, 4.4)):
            o = k.blob(f"Tuber{j}", (0.08, 0.05, 0.05), (math.cos(a) * 0.15, math.sin(a) * 0.12, 0.025), _mat(), rot=(0, 0.2, a), subdiv=2)
            part(o, rgb(176, 70, 96))


def sesame(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.16)
    h = (0.22, 0.5, 0.62)[st - 1]
    stem("SesameStem", (0, 0, 0.02), (0.01, 0, h), 0.012, 0.007)
    n = 2 + st * 2
    for j in range(n):  # long soft leaves in pairs
        z = 0.05 + j * (h - 0.08) / n
        yaw = j * 1.6
        for s in (0, math.pi):
            leaf(f"SesameLeaf{j}_{int(s)}", (0, 0, z), yaw + s, 1.2, 0.13 - j * 0.006, 0.045, GREENS[(j + (s > 0)) % 3], bend=0.5)
    if st >= 2:  # pale bell flowers, then upright pods
        for j in range(4 if st == 2 else 5):
            z = h * (0.55 + 0.09 * j)
            a = j * 2.2
            p = (math.cos(a) * 0.025, math.sin(a) * 0.025, z)
            if st == 2:
                fruit(f"Bell{j}", p, 0.026, rgb(250, 232, 240), 1.3)
            else:
                o = k.blob(f"Pod{j}", (0.022, 0.022, 0.06), p, _mat(), rot=(0.15, 0, a), subdiv=2)
                part(o, rgb(150, 186, 96))


def _squash(name, r, colour, ribs=8, stripe=None):
    """A squat lobed squash (kabocha), its ribs, a stem."""
    pts = []
    for i in range(9):
        t = i / 8
        a = -math.pi / 2 + math.pi * t
        pts.append((max(0.0, math.cos(a)) * r, (math.sin(a) + 1) * r * 0.62))
    o = k.lathe(name, pts, (0, 0, 0.0), _mat(), verts=24)
    me = o.data
    for v in me.vertices:  # (the ribs: dents between lobes)
        ang = math.atan2(v.co.y, v.co.x)
        f = 1.0 - 0.08 * (0.5 + 0.5 * math.cos(ang * ribs))
        v.co.x *= f
        v.co.y *= f
    part(o, colour)
    stem(name + "Stem", (0, 0, r * 1.2), (0.02, 0.01, r * 1.42), 0.022, 0.016, rgb(150, 128, 76))


def kabocha(st, rnd):
    if st == 0:
        return sprout(rnd)
    mound(0.28)
    n = (3, 5, 6)[st - 1]
    lobed = ((0.0, 0.1), (0.2, 0.55), (0.45, 0.7), (0.7, 0.6), (0.9, 0.3), (1.0, 0.0))
    for i in range(n):  # broad vine leaves
        yaw = i * math.tau / n + rnd.uniform(-0.2, 0.2)
        ln = (0.15, 0.2, 0.22)[st - 1]
        leaf(f"VineLeaf{i}", (0, 0, 0.03), yaw, 1.05, ln, ln * 0.95, GREENS[[0, 1, 2, 1, 0, 2][i % 6]], bend=0.4, round_tip=0.3, prof=lobed)
    if st >= 2:
        r = 0.07 if st == 2 else 0.15
        col = rgb(170, 206, 102) if st == 2 else rgb(58, 100, 62)
        _squash("Kabocha", r, col)


CROPS = {"daikon": daikon, "cabbage": cabbage, "soybeans": soybeans, "tea_leaves": tea_leaves, "azuki": azuki,
         "wheat": wheat, "strawberry": strawberry, "sweet_potato": sweet_potato, "sesame": sesame, "kabocha": kabocha}


# --- the light painted in, one mesh -----------------------------------------------------------------------------------

def finish(height):
    """Every part's colour into vertex colours, lit from above (the top brighter, the foot and undersides in shade),
    then all joined into one mesh."""
    bpy.ops.object.select_all(action="DESELECT")
    objs = [o for o, _ in PARTS]
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    for o, colour in PARTS:
        me = o.data
        attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        mw, nm = o.matrix_world, o.matrix_world.to_3x3()
        normals = [Vector(n.vector) for n in me.corner_normals]
        base = Vector(colour)
        for li, loop in enumerate(me.loops):
            p = mw @ me.vertices[loop.vertex_index].co
            n = (nm @ normals[li]).normalized()
            h = max(0.0, min(1.0, p.z / max(0.05, height)))
            light = (0.84 + 0.26 * h ** 0.8) * (0.86 + 0.2 * max(-0.5, n.z))
            if "gradient_from" in o:  # (a leaf: its stem end the plant's green, its tip yellow-green, D141)
                f = Vector(o["gradient_from"])
                t = max(0.0, min(1.0, (p - f).length / max(0.01, float(o["gradient_len"]))))
                c = base.lerp(Vector(TIP_YELLOW), t ** 1.3 * 0.75) * light
            else:
                c = base * light
            attr.data[li].color_srgb = (min(1.0, c.x), min(1.0, c.y), min(1.0, c.z), 1.0)
        me.color_attributes.active_color = attr
    bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = "Plant"


def build(crop, st):
    k.reset()
    PARTS.clear()
    rnd = random.Random(zlib.crc32(f"{crop}:{st}".encode()))
    CROPS[crop](st, rnd)
    height = max((o.location.z + o.dimensions.z / 2) for o, _ in PARTS) if PARTS else 0.3
    finish(height)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{crop}_{st}.glb"), export_format="GLB", export_apply=True, export_yup=True,
                              export_extras=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_normals=True)
    print("PLANT", crop, st, "triangles", tris)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for crop in args or list(CROPS):
        for st in range(4):
            build(crop, st)
