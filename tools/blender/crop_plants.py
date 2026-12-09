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
from mathutils import Vector, noise  # noqa: E402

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


VEIN = os.path.abspath("assets/textures/cards/leafvein_a.png")
CARDS = os.path.abspath("assets/textures/cards")


def _tex_mat(name, tex):
    """A crop material: painted vertex colours times a detail texture (D170)."""
    full = f"{name}__vcol__plant"
    if full in bpy.data.materials:
        return bpy.data.materials[full]
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    nt = m.node_tree
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(CARDS, tex + ".png"))
    nt.links.new(t.outputs["Color"], nt.nodes.get("Principled BSDF").inputs["Base Color"])
    return m


def rleaf(name, base, yaw, tilt, length, width, colour, bend=0.3, cup=0.35, wave=0.12, pucker=0.012, rows=8, cols=7,
          prof=None, tex="cabbageleaf_a", seed=0, tip_mix=0.45, grad=None):
    """D170, a realistic crop leaf: a fine grid along a curving axis, cupped (its edges raised), its rim waving, its
    face puckered between the veins, both sides; mapped to a painted detail texture (u across, v base to tip)."""
    prof = prof or (lambda t: 0.12 + 0.88 * math.sin(math.pi * min(1.0, t * 0.92 + 0.04)) ** 0.7)
    obj = _new(name)
    bm = bmesh.new()
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    uvl = bm.loops.layers.uv.new("UVMap")
    grid, uvs = [], []
    sd = Vector((seed * 1.7, seed * 0.3, seed * 2.1))
    for i in range(rows + 1):
        t = i / rows
        p, a = _axis(base, yaw, tilt, length, bend, t)
        up = Vector((math.cos(yaw) * -math.cos(a), math.sin(yaw) * -math.cos(a), math.sin(a)))
        hw = prof(t) * width / 2
        row, rowuv = [], []
        for j in range(cols + 1):
            u = -1.0 + 2.0 * j / cols
            q = p + side * u * hw + up * (cup * hw * u * u)
            q += up * wave * hw * math.sin(t * 9.0 + u * 2.0 + seed) * abs(u) ** 1.5
            q += up * pucker * noise.noise(q * 28.0 + sd) * (0.3 + 0.7 * abs(u))
            row.append(q)
            rowuv.append(((u + 1) / 2, t))
        grid.append(row)
        uvs.append(rowuv)
    for off, flip in ((0.0, False), (-0.003, True)):
        vs = [[bm.verts.new(q + Vector((0, 0, off))) for q in row] for row in grid]
        for i in range(rows):
            for j in range(cols):
                quad = [vs[i][j], vs[i][j + 1], vs[i + 1][j + 1], vs[i + 1][j]]
                quv = [uvs[i][j], uvs[i][j + 1], uvs[i + 1][j + 1], uvs[i + 1][j]]
                if flip:
                    quad, quv = quad[::-1], quv[::-1]
                f = bm.faces.new(quad)
                f.smooth = True
                for lp, uv in zip(f.loops, quv):
                    lp[uvl].uv = uv
    bm.normal_update()
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(_tex_mat("CropLeaf_" + tex, tex))
    obj["gradient_from"] = tuple(base)
    obj["gradient_len"] = length
    obj["tip_mix"] = tip_mix
    if grad:
        obj["grad_dark"], obj["grad_light"] = grad
    return part(obj, colour)


def _round_leaf(t):
    """A round leaf's width along it (a narrow stalk end, round all the way to a round tip)."""
    return max(0.0, 0.18 + 0.82 * math.sqrt(max(0.0, 1.0 - (2.0 * t - 1.0) ** 2))) * (0.5 + 0.5 * min(1.0, t * 4)) if t < 1.0 else 0.05


def _leaf_mat():
    """D170, realistic crops: the leaves' material: their painted vertex colours times the leaf-detail texture
    (midrib, side veins, the fold's darker half, a soft rim: tools/paint/leaf_cards.py --vein)."""
    name = "CropLeaf__vcol__plant"
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(VEIN)
    nt.links.new(t.outputs["Color"], nt.nodes.get("Principled BSDF").inputs["Base Color"])
    return m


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
    uv_of = {}
    for t, hw in prof:
        p, a = _axis(base, yaw, tilt, length, bend, t)
        up = Vector((math.cos(yaw) * -math.cos(a), math.sin(yaw) * -math.cos(a), math.sin(a)))
        lift = fold * width * hw * 1.4  # (the V: the midrib low, the edges raised)
        row_t, row_b = [], []
        for u in (-1.0, 0.0, 1.0):
            q = p + side * u * width * hw + up * (lift * abs(u))
            row_t.append(bm.verts.new(q + up * thick))
            row_b.append(bm.verts.new(q - up * thick))
            uv_of[row_t[-1]] = uv_of[row_b[-1]] = ((u + 1) / 2, t)  # (D170: across, and base to tip)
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
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uvl].uv = uv_of.get(lp.vert, (0.5, 0.5))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True  # (D146, the owner: "a bit softer": smooth shading, the folded shape kept)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(_leaf_mat())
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
    """D171, the owner: "why a round ball in the middle? the leaves don't look real; a real cabbage is darker
    outside": big round dark blue-green outer leaves spreading, wavy, puckered, with pale veins; a medium-green ring
    half-upright round the head; the head itself all leaves: four layers of cupped leaves rising and curling over its
    top, each smaller and paler, overlapping (only a small hidden core under them)."""
    if st == 0:
        return sprout(rnd, rgb(120, 170, 110))
    mound(0.24)
    outer = (6, 9, 11)[st - 1]
    size = (0.17, 0.26, 0.3)[st - 1]
    dark = (rgb(48, 92, 70), rgb(58, 104, 78), rgb(44, 86, 72), rgb(54, 98, 84))
    grad = (rgb(112, 158, 112), rgb(218, 234, 174))  # (D173: a real cabbage's sage green outside, cream-green heart; D172: the owner: "lighter green from the outside to the inside")
    for i in range(outer):
        yaw = i * math.tau / outer + rnd.uniform(-0.2, 0.2)
        rleaf(f"CabbageOuter{i}", (0, 0, 0.03), yaw, 1.32 + rnd.uniform(-0.12, 0.1), size * rnd.uniform(1.0, 1.15), size * 1.15,
              dark[i % 4], bend=0.2, cup=0.5, wave=0.2, pucker=0.012, rows=10, cols=9, prof=_round_leaf, seed=i, tip_mix=0.05, grad=grad)
    if st == 1:
        return
    mid = outer - 3
    for i in range(mid):
        yaw = (i + 0.5) * math.tau / mid + rnd.uniform(-0.15, 0.15)
        rleaf(f"CabbageRing{i}", (0, 0, 0.035), yaw, 0.95, size * 0.75, size * 0.95, (rgb(84, 134, 92), rgb(96, 146, 98))[i % 2],
              bend=-0.35, cup=0.75, wave=0.16, pucker=0.01, rows=10, cols=9, prof=_round_leaf, seed=20 + i, tip_mix=0.08, grad=grad)
    hr = 0.09 if st == 2 else 0.13
    core = ball("CabbageCore", (0, 0, hr * 0.85), (hr * 0.78, hr * 0.78, hr * 0.74), rgb(170, 204, 130))
    core["grad_dark"], core["grad_light"] = grad
    layers = ((5, 2.5, 0.75, rgb(128, 176, 108)), (5, 2.25, 0.6, rgb(150, 192, 118)), (4, 2.0, 0.42, rgb(172, 206, 132)),
              (3, 1.7, 0.25, rgb(192, 218, 148)))
    for L, (n, ln, tilt, col) in enumerate(layers):
        for i in range(n):
            yaw = i * math.tau / n + L * 0.6 + rnd.uniform(-0.15, 0.15)
            r0 = hr * (0.55 - L * 0.1)
            rleaf(f"CabbageHead{L}_{i}", (math.cos(yaw) * r0, math.sin(yaw) * r0, 0.02), yaw, tilt, hr * ln, hr * (1.9 - L * 0.2),
                  col, bend=-2.3 + L * 0.15, cup=1.1, wave=0.05, pucker=0.005, rows=8, cols=6, prof=_round_leaf, seed=40 + L * 7 + i,
                  tip_mix=0.04, grad=grad)


def soybeans(st, rnd):
    """Soybeans (D152, the owner: "too much leaf: the crop can't show"): a short plant, only a few trefoils, and when
    ripe big fat fuzzy pods in clusters all round it, the beans showing as bumps."""
    if st == 0:
        return sprout(rnd)
    h = (0.1, 0.16, 0.18)[st - 1]
    stem("SoyStem", (0, 0, 0.0), (0.0, 0.0, h), 0.012, 0.009)
    n = (3, 4, 3)[st - 1]
    for j in range(n):
        yaw = j * math.tau / n + 0.4
        tip = (math.cos(yaw) * 0.05, math.sin(yaw) * 0.05, h + 0.02)
        stem(f"SoyStalk{j}", (0, 0, h * 0.8), tip, 0.006, 0.005)
        trefoil(f"SoyLeaf{j}", tip, yaw, (0.055, 0.07, 0.06)[st - 1], GREENS[(j + 1) % 3], tilt=1.1)
    if st == 2:
        for j, a in enumerate((0.5, 2.6, 4.4)):
            flower(f"SoyFlower{j}", (math.cos(a) * 0.05, math.sin(a) * 0.05, h * 0.8), 0.016, rgb(214, 170, 230), rgb(250, 230, 120), 4)
    if st == 3:
        pod = rgb(186, 204, 110)
        for c in range(4):  # clusters of fat pods, each bumpy with its beans
            a = c * math.tau / 4 + 0.2
            for q in range(3):
                yaw = a + (q - 1) * 0.35
                at = Vector((math.cos(yaw) * 0.085, math.sin(yaw) * 0.085, h * 0.55 + 0.01 * q))
                o = k.blob(f"SoyPod{c}_{q}", (0.05, 0.036, 0.12), tuple(at), _mat(), rot=(0.75, 0, yaw + math.pi / 2), subdiv=2)
                part(o, pod)
                for b in range(3):
                    off = (b - 1) * 0.03
                    fruit(f"SoyBean{c}_{q}_{b}", tuple(at + Vector((math.cos(yaw) * 0.012, math.sin(yaw) * 0.012, off))), 0.02, rgb(196, 214, 120))


def tea_leaves(st, rnd):
    """A tea bush (D151, the owner: "it doesn't look like tea"): a clipped dome of small glossy dark-green oval
    leaves with pointed tips, set densely over woody twigs that show at its foot; when grown, bright pale new shoots
    on top, each two leaves and a bud (ichishin niyō)."""
    if st == 0:
        return sprout(rnd, rgb(120, 176, 84))
    w, h = ((0.1, 0.12), (0.17, 0.18), (0.2, 0.22))[st - 1]
    bark = rgb(112, 84, 62)
    for b in range(3 + st):  # woody twigs fanning up from the foot
        a = b * math.tau / (3 + st) + rnd.uniform(-0.2, 0.2)
        stem(f"TeaTwig{b}", (0, 0, 0.0), (math.cos(a) * w * 0.55, math.sin(a) * w * 0.55, h * 0.6), 0.008, 0.005, bark)
    dark, mid, glossy = rgb(40, 98, 54), rgb(56, 120, 60), rgb(76, 140, 66)
    ball("TeaCore", (0, 0, h * 0.62), (w * 0.82, w * 0.82, h * 0.42), rgb(34, 84, 46))  # (the shade inside the dome)
    oval = ((0.0, 0.05), (0.25, 0.4), (0.55, 0.46), (0.82, 0.3), (1.0, 0.0))  # (an elliptic leaf, a pointed tip)
    n = (26, 48, 62)[st - 1]
    golden = math.pi * (3 - math.sqrt(5))
    for q in range(n):  # leaves over the dome, each pointing out from it
        z = 1 - (q + 0.5) / n * 1.15
        if z < -0.25:
            continue
        rad = math.sqrt(max(0.0, 1 - z * z))
        th = golden * q
        d = Vector((math.cos(th) * rad, math.sin(th) * rad, z))
        at = Vector((d.x * w, d.y * w, h * 0.62 + d.z * h * 0.42 * (0.85 if z > 0.6 else 1.0)))
        yaw = math.atan2(d.y, d.x) + rnd.uniform(-0.4, 0.4)
        tilt = 1.15 - 0.75 * max(0.0, z)
        col = (dark, mid, glossy)[q % 3] if z < 0.55 else (mid, glossy)[q % 2]
        leaf(f"TeaLeaf{q}", tuple(at), yaw, tilt, rnd.uniform(0.05, 0.065), 0.034, col, bend=0.25, fold=0.3, round_tip=0.2, prof=oval)
    if st == 3:  # the first flush: two pale leaves and a bud on short shoots over the top
        for f in range(9):
            a = f * golden * 2.0
            r = w * 0.65 * math.sqrt((f + 0.5) / 9)
            at = (math.cos(a) * r, math.sin(a) * r, h * 1.0)
            stem(f"Shoot{f}", at, (at[0], at[1], at[2] + 0.035), 0.003, 0.0025, rgb(150, 196, 90), curve=False)
            for side in (0, math.pi):
                leaf(f"Flush{f}_{int(side)}", (at[0], at[1], at[2] + 0.02), a + side, 0.6, 0.045, 0.026, rgb(170, 214, 92), bend=0.3,
                     fold=0.35, round_tip=0.2, prof=oval)
            fruit(f"Bud{f}", (at[0], at[1], at[2] + 0.05), 0.007, rgb(196, 226, 120), 2.2)


def azuki(st, rnd):
    """Azuki (D152): a small plant of a few round leaves, yellow flowers, then a bunch of long brown pods, two split
    open, and a heap of shiny red beans at its foot."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.18, 0.18)[st - 1]
    stem("AzukiStem", (0, 0, 0.0), (0.0, 0.0, h), 0.01, 0.008)
    for j in range(3):
        yaw = j * math.tau / 3
        leaf(f"AzukiLeaf{j}", (0, 0, h * (0.6 + 0.2 * j)), yaw, 1.05, 0.085, 0.07, GREENS[(j + 2) % 3], bend=0.3, round_tip=0.45)
    if st == 2:
        for j, a in enumerate((0.5, 2.6, 4.4)):
            flower(f"AzukiFlower{j}", (math.cos(a) * 0.05, math.sin(a) * 0.05, h * 0.9), 0.016, rgb(250, 226, 90), rgb(240, 190, 60), 4)
    if st == 3:
        brown = rgb(176, 132, 82)
        for q in range(6):  # long pods hanging in a bunch
            yaw = q * math.tau / 6
            at = (math.cos(yaw) * 0.05, math.sin(yaw) * 0.05, h * 0.6)
            o = k.blob(f"AzukiPod{q}", (0.03, 0.026, 0.15), at, _mat(), rot=(0.55, 0, yaw + math.pi / 2), subdiv=2)
            part(o, brown)
        red = rgb(172, 38, 46)
        for b in range(16):  # the heap of red beans
            a = b * 2.4
            rr = 0.03 * math.sqrt(b)
            fruit(f"AzukiBean{b}", (0.12 + math.cos(a) * rr * 0.6, -0.06 + math.sin(a) * rr * 0.6, 0.02 + 0.016 * (b < 5)), 0.022, red, 0.75)


def wheat(st, rnd):
    """Wheat after the owner's reference (D151): a few thick stalks, each topped by a plump head of overlapping kernel
    scales (no whiskers), long ribbon leaves curving out from them; green, then all golden."""
    if st == 0:
        return sprout(rnd)
    h = (0.2, 0.34, 0.42)[st - 1]
    gold = st == 3
    stalk = rgb(206, 186, 74) if gold else rgb(132, 182, 80)
    head = rgb(244, 198, 64) if gold else rgb(160, 200, 96)
    blade = rgb(214, 190, 80) if gold else G_MID
    count = (3, 4, 5)[st - 1]
    for i in range(count):
        a = i * math.tau / count + rnd.uniform(-0.25, 0.25)
        rr = 0.0 if i == 0 else 0.03
        foot = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.0))
        hh = h * rnd.uniform(0.86, 1.04)
        top = foot + Vector((math.cos(a) * hh * 0.14, math.sin(a) * hh * 0.14, hh))
        stem(f"WheatStalk{i}", foot, top, 0.011, 0.009, stalk)
        for b in range(2):  # long ribbon leaves curving out from the stalk
            z = hh * (0.25 + 0.3 * b)
            at = foot + (top - foot) * (z / hh)
            leaf(f"WheatBlade{i}_{b}", tuple(at), a + (0.9 if b else -0.9) + rnd.uniform(-0.3, 0.3), 0.55, h * 0.55, 0.026, blade,
                 bend=0.9, fold=0.2, round_tip=0.1)
        if st >= 2:  # the plump head: rings of three overlapping kernel scales, the rings turning, tapering to its tip
            lean = (top - foot).normalized()
            rings = 5
            for g in range(rings):  # (D151b: a big plump head, a third of the stalk, like the reference's)
                taper = 1.0 - 0.4 * (g / (rings - 1)) ** 1.5
                for q in range(3):
                    ang = a + q * math.tau / 3 + g * 0.6
                    out = Vector((math.cos(ang), math.sin(ang), 0.0)) * 0.026 * taper
                    at = top + lean * (0.02 + g * 0.036) + out
                    o = k.blob(f"Kernel{i}_{g}_{q}", (0.048 * taper, 0.04 * taper, 0.062 * taper), tuple(at), _mat(), rot=(0.4, 0, ang + math.pi / 2), subdiv=1)
                    part(o, head)
            fruit(f"HeadTip{i}", tuple(top + lean * (0.02 + rings * 0.036)), 0.024, head, 1.4)


def strawberry(st, rnd):
    """A strawberry plant after the owner's reference (D151b): a low bush of many small oval leaves on thin stalks
    radiating from its crown, white flowers, then cone-shaped red berries with green caps tucked among the leaves."""
    if st == 0:
        return sprout(rnd)
    oval = ((0.0, 0.06), (0.3, 0.42), (0.6, 0.48), (0.85, 0.32), (1.0, 0.0))
    n = (5, 7, 7)[st - 1]  # (D152: fewer leaves, the berries show)
    for i in range(n):
        yaw = i * math.tau / n * 1.5 + rnd.uniform(-0.25, 0.25)
        ln = (0.08, 0.11, 0.13)[st - 1] * rnd.uniform(0.8, 1.05)
        tip = Vector((math.cos(yaw) * ln * 0.8, math.sin(yaw) * ln * 0.8, ln * 0.55 + 0.01 * (i % 3)))
        stem(f"StrawStalk{i}", (0, 0, 0.0), tuple(tip), 0.004, 0.003, rgb(110, 160, 70), curve=False)
        for side in (-0.55, 0.0, 0.55):  # (three small oval leaflets)
            leaf(f"StrawLeaf{i}_{side}", tuple(tip), yaw + side, 1.25, (0.06, 0.07, 0.08)[st - 1], 0.052, GREENS[[0, 2, 1][i % 3]],
                 bend=0.2, fold=0.35, round_tip=0.2, prof=oval)
    if st == 2:
        for j, a in enumerate((0.6, 2.5, 4.4)):
            flower(f"StrawFlower{j}", (math.cos(a) * 0.06, math.sin(a) * 0.06, 0.07), 0.018)
    if st == 3:
        for j in range(9):  # (cone berries hanging out from among the leaves)
            a = j * 0.9 + 0.2
            rr = 0.08 + 0.04 * (j % 2)
            p = (math.cos(a) * rr, math.sin(a) * rr, 0.035 + 0.015 * (j % 3))
            o = k.lathe(f"Berry{j}", [(0.0, 0.0), (0.03, 0.015), (0.044, 0.05), (0.038, 0.074), (0.0, 0.082)], (0, 0, 0), _mat(), verts=12)
            o.rotation_euler = (math.pi - 0.5, 0, a + math.pi / 2)
            o.location = (p[0], p[1], p[2] + 0.06)
            part(o, rgb(232, 52, 66))
            for c in range(4):
                leaf(f"BerryCap{j}_{c}", (p[0], p[1], p[2] + 0.062), c * math.tau / 4, 1.3, 0.02, 0.012, G_MID, bend=0.2)


def sweet_potato(st, rnd):
    """Sweet potato (D152): a few heart leaves on a short vine, and when ripe three big purple-red tubers lying out of
    the soil round it."""
    if st == 0:
        return sprout(rnd)
    heart = ((0.0, 0.1), (0.15, 0.6), (0.4, 0.7), (0.7, 0.55), (0.92, 0.25), (1.0, 0.0))
    n = (3, 5, 4)[st - 1]
    for i in range(n):
        yaw = i * math.tau / n + rnd.uniform(-0.2, 0.2)
        ln = (0.09, 0.12, 0.11)[st - 1]
        at = (math.cos(yaw) * 0.02, math.sin(yaw) * 0.02, 0.06)
        stem(f"Vine{i}", (0, 0, 0.0), at, 0.006, 0.005, rgb(130, 120, 84), curve=False)
        leaf(f"Heart{i}", at, yaw, 0.9, ln, ln * 0.85, GREENS[[0, 2, 1][i % 3]], bend=0.25, fold=0.25, round_tip=0.3, prof=heart)
    if st == 3:
        for j, a in enumerate((0.5, 2.6, 4.6)):
            o = k.blob(f"Tuber{j}", (0.13, 0.07, 0.07), (math.cos(a) * 0.12, math.sin(a) * 0.1, 0.03), _mat(), rot=(0, 0.25, a), subdiv=2)
            part(o, rgb(180, 66, 100))


def sesame(st, rnd):
    """Sesame (D153): three sturdy upright stems in a little clump, a few long leaves low down, pale pink-white bell
    flowers up the stems, then fat four-ribbed pods crowded along them, plump at the top."""
    if st == 0:
        return sprout(rnd)
    h = (0.18, 0.32, 0.36)[st - 1]
    for si in range(3):
        a = si * math.tau / 3 + 0.5
        foot = (math.cos(a) * 0.025, math.sin(a) * 0.025, 0.0)
        top = (math.cos(a) * 0.05, math.sin(a) * 0.05, h * (1.0 - 0.1 * si))
        stem(f"SesameStem{si}", foot, top, 0.014, 0.01, rgb(120, 164, 74))
        leaf(f"SesameLeaf{si}", (foot[0], foot[1], 0.05), a, 1.1, 0.11, 0.05, GREENS[si % 3], bend=0.5)
        if st >= 2:
            for j in range(4):
                t = 0.45 + 0.16 * j
                p = (foot[0] + (top[0] - foot[0]) * t, foot[1] + (top[1] - foot[1]) * t, top[2] * t)
                ang = a + j * 1.6
                out = (p[0] + math.cos(ang) * 0.02, p[1] + math.sin(ang) * 0.02, p[2])
                if st == 2:
                    fruit(f"Bell{si}_{j}", out, 0.03, rgb(252, 226, 236), 1.35)
                else:
                    o = k.blob(f"Pod{si}_{j}", (0.042, 0.042, 0.1), out, _mat(), rot=(0.2, 0, ang), subdiv=2)
                    part(o, rgb(184, 202, 110))


def _squash(name, r, colour, ribs=10):
    """A squat, deeply ribbed pumpkin, and its thick six-sided stem curving off its top (the owner's reference)."""
    pts = []
    for q in range(11):
        t = q / 10
        a = -math.pi / 2 + math.pi * t
        pts.append((max(0.0, math.cos(a)) * r, (math.sin(a) + 1) * r * 0.58))
    o = k.lathe(name, pts, (0, 0, 0.0), _mat(), verts=30)
    for v in o.data.vertices:  # (the ribs: deep dents between the lobes)
        ang = math.atan2(v.co.y, v.co.x)
        f = 1.0 - 0.11 * (0.5 + 0.5 * math.cos(ang * ribs))
        v.co.x *= f
        v.co.y *= f
    part(o, colour)
    top = r * 1.12
    stem(name + "Stem", (0, 0, top - 0.01), (0.012, 0.0, top + 0.05), 0.03, 0.026, rgb(150, 160, 70), verts=6, curve=False)
    stem(name + "StemTip", (0.012, 0.0, top + 0.05), (0.045, 0.01, top + 0.075), 0.026, 0.022, rgb(150, 160, 70), verts=6, curve=False)
    return top + 0.07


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
    """A pumpkin after the owner's reference (D151): a big orange ribbed pumpkin, its thick stem, a vine arching off
    the stem with round leaves on stalks and curling tendrils, two more vines trailing over the soil."""
    if st == 0:
        return sprout(rnd)
    roundish = ((0.0, 0.1), (0.25, 0.55), (0.55, 0.62), (0.82, 0.48), (1.0, 0.0))
    vine_col = rgb(156, 184, 70)
    for v in range(2):  # vines trailing over the soil
        yaw = v * math.pi + 0.6 + rnd.uniform(-0.3, 0.3)
        prev = Vector((0, 0, 0.015))
        length = (0.14, 0.26, 0.3)[st - 1]
        for seg in range(2):
            nxt = Vector((math.cos(yaw + 0.3 * seg) * length * (seg + 1) / 2, math.sin(yaw + 0.3 * seg) * length * (seg + 1) / 2, 0.015))
            stem(f"Vine{v}_{seg}", tuple(prev), tuple(nxt), 0.006, 0.005, vine_col, curve=False)
            ln = (0.09, 0.12, 0.13)[st - 1]
            leaf(f"VineLeaf{v}_{seg}", tuple(nxt + Vector((0, 0, 0.04))), yaw + rnd.uniform(-0.6, 0.6), 1.3, ln, ln, GREENS[(v + seg) % 3] if st < 3 else rgb(150, 190, 80),
                 bend=0.15, fold=0.25, round_tip=0.5, prof=roundish)
            prev = nxt
    if st == 1:
        return
    r = 0.08 if st == 2 else 0.17
    col = rgb(176, 206, 100) if st == 2 else rgb(236, 128, 42)
    stem_top = _squash("Pumpkin", r, col)
    # the vine arching off the stem, leaves on stalks along it, tendrils curling
    yaw = rnd.uniform(0, math.tau)
    p0 = Vector((0.04, 0.01, stem_top))
    pts = [p0 + Vector((math.cos(yaw) * r * 0.75 * t, math.sin(yaw) * r * 0.75 * t, 0.06 * math.sin(t * math.pi * 0.6) - 0.06 * t)) for t in (0.6, 1.2, 1.8, 2.4)]
    prev = p0
    for q, pnt in enumerate(pts):
        stem(f"Arch{q}", tuple(prev), tuple(pnt), 0.008, 0.007, vine_col, curve=False)
        ln = (0.06 + 0.012 * q) if st == 3 else 0.05
        side = 1 if q % 2 else -1
        stalk = pnt + Vector((-math.sin(yaw) * side * 0.04, math.cos(yaw) * side * 0.04, 0.03))
        stem(f"ArchStalk{q}", tuple(pnt), tuple(stalk), 0.004, 0.004, vine_col, curve=False)
        leaf(f"ArchLeaf{q}", tuple(stalk), yaw + side * 1.2, 1.25, ln, ln, rgb(160, 196, 82), bend=0.15, fold=0.25, round_tip=0.5, prof=roundish)
        if q in (0, 2):
            tendril(f"Curl{q}", tuple(pnt + Vector((0.0, 0.0, 0.01))), 0.018, 2.0, vine_col)
        prev = pnt


def rice(st, rnd):
    """A rice clump for the paddies (D153): a tuft of long thin blades from the water; ripe, golden with plump
    drooping grain heads."""
    if st == 0:
        for i in range(4):
            leaf(f"RiceShoot{i}", (0, 0, 0.0), i * math.tau / 4, 0.35, 0.08, 0.016, G_FRONT, bend=0.4, round_tip=0.1)
        return
    h = (0.16, 0.26, 0.3)[st - 1]
    ripe = st == 3
    blade = rgb(212, 188, 84) if ripe else (G_MID if st == 2 else G_FRONT)
    for i in range(7):
        a = i * math.tau / 7 + rnd.uniform(-0.2, 0.2)
        leaf(f"RiceBlade{i}", (0, 0, 0.0), a, 0.3 + 0.15 * (i % 2), h * rnd.uniform(0.85, 1.05), 0.022, blade, bend=0.7, fold=0.2, round_tip=0.1)
    if st >= 2:
        head = rgb(244, 204, 90) if ripe else rgb(176, 206, 110)
        for i in range(4):  # grain heads on stalks, drooping as they ripen
            a = i * math.tau / 4 + 0.3
            top = Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, h * 1.05))
            stem(f"RiceStalk{i}", (0, 0, 0.0), tuple(top), 0.005, 0.004, blade)
            droop = Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, -0.03 if ripe else 0.01))
            for g in range(4):
                t = (g + 1) / 4
                fruit(f"RiceGrain{i}_{g}", tuple(top + droop * t), 0.016, head, 1.3)


CROPS = {"daikon": daikon, "cabbage": cabbage, "soybeans": soybeans, "tea_leaves": tea_leaves, "azuki": azuki,
         "wheat": wheat, "strawberry": strawberry, "rice": rice, "sweet_potato": sweet_potato, "sesame": sesame, "kabocha": kabocha}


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
            if "grad_dark" in o:  # (D172: one smooth gradient over the whole plant, dark outside to pale in the middle)
                rr = min(1.0, math.hypot(p.x, p.y) / max(0.06, RADIUS[0]))
                g = Vector(o["grad_light"]).lerp(Vector(o["grad_dark"]), rr ** 1.6)
                c = g * light * (0.97 + 0.06 * (vary - 0.92) / 0.16)
            elif "gradient_from" in o:  # (a leaf: its stem end the plant's green, its tip a lighter yellow-green, D141)
                f = Vector(o["gradient_from"])
                t = max(0.0, min(1.0, (p - f).length / max(0.01, float(o["gradient_len"]))))
                c = base.lerp(Vector(TIP_YELLOW), t ** 1.5 * float(o.get("tip_mix", 0.45))) * light * vary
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
