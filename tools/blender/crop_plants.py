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
G_BACK = rgb(46, 124, 62)     # (D148: deeper, fresher greens; the tips only a little lighter)
G_MID = rgb(74, 156, 62)
G_FRONT = rgb(112, 184, 68)
TIP_YELLOW = rgb(168, 212, 88)
GREENS = (G_BACK, G_MID, G_FRONT)
STEM = rgb(92, 156, 70)
EARTH = rgb(176, 122, 82)  # (the plot's own soil: the mound reads as earth heaped round the plant, not a hole)
WHITE = rgb(255, 253, 246)

PARTS = []  # (object, colour) of the plant being built
CHUBBY_LEAF = 1.3
RADIUS = [0.2]  # (the plant being built: its reach, for the shade inside it)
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
    crease = []  # (D150, the owner's reference: a crisp fold along the midrib, one half lit, one in shade)
    for rows in (top, bot):
        for i in range(len(rows) - 1):
            e = bm.edges.get([rows[i][1], rows[i + 1][1]])
            if e is not None:
                crease.append(e)
    for e in crease:
        e.smooth = False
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
    outer = (6, 9, 11)[st - 1]
    size = (0.17, 0.24, 0.28)[st - 1]
    for i in range(outer):  # (the outer leaves spread wide, cupped up at their edges, D150)
        yaw = i * math.tau / outer + rnd.uniform(-0.2, 0.2)
        leaf(f"CabbageOuter{i}", (0, 0, 0.03), yaw, 1.2 + rnd.uniform(-0.1, 0.1), size * rnd.uniform(0.9, 1.05), size * 0.95,
             (G_BACK, G_MID, G_FRONT)[i % 3], bend=0.12, fold=0.5, round_tip=0.45)
    if st >= 2:  # a second ring, more upright, round the head
        for i in range(outer - 4):
            yaw = (i + 0.5) * math.tau / (outer - 4)
            leaf(f"CabbageInner{i}", (0, 0, 0.04), yaw, 0.85, size * 0.62, size * 0.75, (G_MID, G_FRONT)[i % 2], bend=0.1, fold=0.55,
                 round_tip=0.5)
    if st >= 2:  # the round head, pale, wrapped in its inner leaves
        hr = 0.08 if st == 2 else 0.13
        pale = rgb(196, 226, 150)
        ball("CabbageHead", (0, 0, hr * 0.95), (hr, hr, hr * 0.92), pale)
        for i in range(4 if st == 3 else 3):
            yaw = i * math.tau / (4 if st == 3 else 3) + rnd.uniform(-0.2, 0.2)
            leaf(f"CabbageWrap{i}", (math.cos(yaw) * hr * 0.4, math.sin(yaw) * hr * 0.4, 0.02), yaw, 0.35, hr * 2.0, hr * 1.5,
                 rgb(176, 214, 128), bend=-1.4, fold=0.1, round_tip=0.5)


def soybeans(st, rnd):
    """A bushy soybean plant (D148): a round bush of trefoil leaves on short stalks from a low stem, lilac flowers,
    then fat fuzzy pods hanging under the leaves."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.2, 0.24)[st - 1]
    stem("SoyStem", (0, 0, 0.0), (0.0, 0.0, h * 0.6), 0.012, 0.009)
    n = (4, 7, 9)[st - 1]
    for j in range(n):
        yaw = j * 2.4 + rnd.uniform(-0.2, 0.2)
        z = h * (0.45 + 0.55 * (j % 3) / 2)
        reach = (0.05, 0.08, 0.09)[st - 1]
        tip = (math.cos(yaw) * reach, math.sin(yaw) * reach, z + 0.03)
        stem(f"SoyStalk{j}", (0, 0, h * 0.5), tip, 0.006, 0.005)
        trefoil(f"SoyLeaf{j}", tip, yaw, (0.06, 0.075, 0.08)[st - 1], GREENS[(j + 1) % 3], tilt=1.0)
    if st == 2:
        for j, a in enumerate((0.5, 2.6, 4.4)):
            flower(f"SoyFlower{j}", (math.cos(a) * 0.05, math.sin(a) * 0.05, h * 0.75), 0.014, rgb(214, 170, 230), rgb(250, 230, 120), 4)
    if st == 3:  # fat fuzzy pods hanging round, under the leaves
        for j in range(7):
            yaw = j * 0.9 + 0.3
            o = k.blob(f"SoyPod{j}", (0.04, 0.032, 0.1), (math.cos(yaw) * 0.08, math.sin(yaw) * 0.08, h * 0.5), _mat(), rot=(0.6, 0, yaw), subdiv=2)
            part(o, rgb(176, 198, 112))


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
            for g in range(5):  # (D150: a head of pointed kernels, alternating, each with its whisker)
                for s2 in (-1, 1):
                    side = Vector((-math.sin(a), math.cos(a), 0)) * s2 * 0.018
                    at = top + side + lean * (0.02 + g * 0.03 + (0.015 if s2 > 0 else 0.0))
                    o = k.blob(f"Kernel{i}_{g}_{s2}", (0.026, 0.02, 0.044), tuple(at), _mat(), rot=(0, s2 * 0.45, a), subdiv=1)
                    part(o, head)
                    if st == 3:
                        stem(f"Awn{i}_{g}_{s2}", tuple(at), tuple(at + lean * 0.06 + side * 1.6), 0.0015, 0.001, rgb(230, 196, 104), verts=3, curve=False)
            fruit(f"HeadTip{i}", tuple(top + lean * 0.18), 0.02, head, 1.4)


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
        leaf(f"Heart{i}", at, yaw, 1.15 - 0.2 * (i % 2), ln, ln * 0.85, GREENS[[0, 2, 1][i % 3]], bend=0.2, fold=0.12, round_tip=0.3, prof=heart)
    if st == 3:  # purple-red tubers peeking out of the soil
        for j, a in enumerate((0.4, 2.5, 4.4)):
            o = k.blob(f"Tuber{j}", (0.08, 0.05, 0.05), (math.cos(a) * 0.15, math.sin(a) * 0.12, 0.025), _mat(), rot=(0, 0.2, a), subdiv=2)
            part(o, rgb(176, 70, 96))


def sesame(st, rnd):
    """A sesame plant (D148): three leafy stems from the foot, soft long leaves all the way up, pale bell flowers,
    then fat upright pods."""
    if st == 0:
        return sprout(rnd)
    h = (0.18, 0.36, 0.44)[st - 1]
    for si in range(3):
        a = si * math.tau / 3 + 0.4
        top = (math.cos(a) * 0.06, math.sin(a) * 0.06, h * (1.0 - 0.12 * si))
        stem(f"SesameStem{si}", (0, 0, 0.0), top, 0.01, 0.007)
        n = 2 + st
        for j in range(n):
            t = 0.3 + 0.65 * j / max(1, n - 1)
            at = (top[0] * t, top[1] * t, top[2] * t)
            yaw = a + (j % 2) * math.pi * 0.8 - 0.4
            leaf(f"SesameLeaf{si}_{j}", at, yaw, 1.1, 0.11 - j * 0.008, 0.045, GREENS[(j + si) % 3], bend=0.45)
        if st >= 2:
            for j in range(2):
                p = (top[0] * (0.8 + 0.1 * j), top[1] * (0.8 + 0.1 * j), top[2] * (0.82 + 0.1 * j))
                if st == 2:
                    fruit(f"Bell{si}_{j}", p, 0.026, rgb(250, 232, 240), 1.3)
                else:
                    o = k.blob(f"Pod{si}_{j}", (0.026, 0.026, 0.07), p, _mat(), rot=(0.15, 0, a), subdiv=2)
                    part(o, rgb(160, 192, 100))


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


def tendril(name, at, r, turns, colour=rgb(140, 176, 80)):
    """A curling tendril: a little spiral of thin stem."""
    pts = []
    for q in range(10):
        t = q / 9
        a = t * turns * math.tau
        rr = r * (1 - 0.6 * t)
        pts.append(Vector((at[0] + math.cos(a) * rr, at[1] + math.sin(a) * rr, at[2] + t * r * 1.2)))
    for q in range(len(pts) - 1):
        stem(f"{name}{q}", tuple(pts[q]), tuple(pts[q + 1]), 0.0026, 0.0022, colour, verts=4, curve=False)


def kabocha(st, rnd):
    """A kabocha vine (D150, the owner's reference): three vines trailing over the soil, big round lobed leaves on
    stalks along them, curling tendrils; a squat ribbed squash with its stem when it grows."""
    if st == 0:
        return sprout(rnd)
    lobed = ((0.0, 0.1), (0.2, 0.55), (0.45, 0.7), (0.7, 0.6), (0.9, 0.3), (1.0, 0.0))
    vines = (2, 3, 3)[st - 1]
    length = (0.16, 0.3, 0.36)[st - 1]
    for v in range(vines):
        yaw = v * math.tau / vines + rnd.uniform(-0.3, 0.3)
        prev = Vector((0, 0, 0.02))
        for seg in range(3):
            t = (seg + 1) / 3
            nxt = Vector((math.cos(yaw + 0.25 * seg) * length * t, math.sin(yaw + 0.25 * seg) * length * t, 0.02))
            stem(f"Vine{v}_{seg}", tuple(prev), tuple(nxt), 0.006, 0.005, rgb(120, 160, 70), curve=False)
            ln = (0.1, 0.13, 0.15)[st - 1] * (1.1 - 0.15 * seg)
            stalk_top = nxt + Vector((0, 0, 0.06))
            stem(f"LeafStalk{v}_{seg}", tuple(nxt), tuple(stalk_top), 0.004, 0.004, rgb(120, 160, 70), curve=False)
            leaf(f"VineLeaf{v}_{seg}", tuple(stalk_top), yaw + rnd.uniform(-0.8, 0.8), 1.25, ln, ln * 0.95, GREENS[(v + seg) % 3],
                 bend=0.2, round_tip=0.32, prof=lobed)
            if seg == 1 and st >= 2:
                tendril(f"Tendril{v}", tuple(nxt + Vector((0.02, 0.02, 0.0))), 0.025, 2.2)
            prev = nxt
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
        vary = 0.92 + 0.16 * ((hash(o.name) % 97) / 97.0)  # (each leaf its own shade of the green, D148)
        for li, loop in enumerate(me.loops):
            p = mw @ me.vertices[loop.vertex_index].co
            n = (nm @ normals[li]).normalized()
            h = max(0.0, min(1.0, p.z / max(0.05, height)))
            out = min(1.0, math.hypot(p.x, p.y) / max(0.06, RADIUS[0]))
            # (D148, depth: the plant's inside and foot in its own shade, its outer and upper leaves in the light; the
            # sun from above-left catches the faces turned to it)
            occl = 0.58 + 0.42 * min(1.0, 0.45 * out + 0.75 * h)
            d = n.dot(Vector((-0.4, -0.5, 0.77)))
            sun = 0.74 + 0.42 * max(0.0, min(1.0, d * 1.4 + 0.25))  # (D150: a clearer lit side and shade side)
            light = occl * sun
            if "gradient_from" in o:  # (a leaf: its stem end the plant's green, its tip a lighter yellow-green, D141)
                f = Vector(o["gradient_from"])
                t = max(0.0, min(1.0, (p - f).length / max(0.01, float(o["gradient_len"]))))
                c = base.lerp(Vector(TIP_YELLOW), t ** 1.5 * 0.45) * light * vary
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
    RADIUS[0] = max(0.08, max(max(abs(o.location.x) + o.dimensions.x / 2, abs(o.location.y) + o.dimensions.y / 2) for o, _ in PARTS))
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
