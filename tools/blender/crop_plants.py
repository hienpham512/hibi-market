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
KEEPOUT = []  # (D176: centre, radii) solid volumes of the plant being built: leaves made after them drape round them
CHUBBY_LEAF = 1.3
RADIUS = [0.2]  # (the plant being built: its reach, for the shade inside it)
CHUBBY_STEM = 1.15  # (D174, realistic: natural stems; 2.2 made chunky hexagonal pillars)


def keepout(centre, radii, margin=1.06):
    """D176, the owner: "layers go through other layers": a solid volume (an ellipsoid) the leaves built after it
    must stay outside of: their points are pushed out to its surface, so they drape over it instead of cutting in."""
    KEEPOUT.append((Vector(centre), Vector(radii) * margin))


def _keep_out(q):
    for c, r in KEEPOUT:
        d = q - c
        n = Vector((d.x / r.x, d.y / r.y, d.z / r.z))
        ln = n.length
        if 1e-6 < ln < 1.0:
            n = n / ln
            q = c + Vector((n.x * r.x, n.y * r.y, n.z * r.z))
    if q.z < 0.004:  # (and never under the soil)
        q = Vector((q.x, q.y, 0.004))
    return q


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
          prof=None, tex="cabbageleaf_a", seed=0, tip_mix=0.45, grad=None, teeth=0, teeth_amt=0.18):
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
        if teeth and 0.1 < t < 0.97:  # (D177: a toothed rim: the width saw-toothed along the leaf)
            hw *= 1.0 + teeth_amt * (((t * teeth) % 1.0) - 0.5)
        row, rowuv = [], []
        for j in range(cols + 1):
            u = -1.0 + 2.0 * j / cols
            q = p + side * u * hw + up * (cup * hw * u * u)
            q += up * wave * hw * math.sin(t * 9.0 + u * 2.0 + seed) * abs(u) ** 1.5
            q += up * pucker * noise.noise(q * 28.0 + sd) * (0.3 + 0.7 * abs(u))
            row.append(_keep_out(q))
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
    """D141's leaf shape (wide middle, a point or a round tip, folded along its midrib), D174 realistic: built by
    `rleaf` as a fine grid, gently cupped, its rim a little wavy and its face puckered, both sides, with the vein
    texture; its tip only a touch lighter (the owner: real colours)."""
    tip_w = 0.07 if round_tip <= 0.3 else round_tip * 0.6
    prof = prof or ((0.0, 0.08), (0.28, 0.44), (0.58, 0.5), (0.84, 0.3), (1.0, tip_w))

    def width_at(t):
        for (t0, w0), (t1, w1) in zip(prof, prof[1:]):
            if t <= t1:
                f = (t - t0) / max(1e-6, t1 - t0)
                f = f * f * (3 - 2 * f)
                return 2.0 * (w0 + (w1 - w0) * f)
        return 2.0 * prof[-1][1]
    small = length < 0.075
    return rleaf(name, base, yaw, tilt, length * 0.92, width * CHUBBY_LEAF, colour, bend=bend, cup=fold * 1.6,
                 wave=0.05 if small else 0.08, pucker=0.002 if small else 0.004, rows=5 if small else 8,
                 cols=4 if small or width < 0.03 else 6, prof=width_at, tex="leafvein_a", seed=hash(name) % 97, tip_mix=0.18)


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
    keepout(centre, radii)
    return part(o, colour)


def stem(name, a, b, r0, r1, colour=STEM, verts=10, curve=True):
    r0, r1 = max(r0 * CHUBBY_STEM, 0.005), max(r1 * CHUBBY_STEM, 0.004)  # (D174: natural, no longer chunky)
    verts = max(verts, 5)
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


def _ellipse_leaf(t):
    """An elliptic leaf narrowing to a pointed tip (tea, sesame, soy leaflets)."""
    return max(0.04, math.sin(math.pi * min(1.0, t * 0.96 + 0.02)) ** 0.75 * (1.0 - 0.25 * t))


def lobed(name, at, yaw, size, colour, tilt=1.35, rnd=None):
    """D175: a big palmate leaf (kabocha): five lobes fanning from the stalk's tip, the middle one longest, overlapping
    into one leaf with a wavy rim and pale veins."""
    for j, (off, f) in enumerate(((-1.05, 0.68), (-0.52, 0.9), (0.0, 1.0), (0.52, 0.9), (1.05, 0.68))):
        rleaf(f"{name}_{j}", at, yaw + off, tilt + (rnd.uniform(-0.08, 0.08) if rnd else 0), size * f, size * 0.62 * f, colour,
              bend=0.15, cup=0.28, wave=0.18, pucker=0.006, rows=7, cols=5, prof=_round_leaf, tex="cabbageleaf_a", seed=j + 7,
              tip_mix=0.06)


def trefoil_real(name, at, yaw, r, colour, tilt=1.2):
    """D175: three elliptic leaflets (soy, azuki), a little fuzzy-matt, veined."""
    for j, o in enumerate((-0.85, 0.0, 0.85)):
        rleaf(f"{name}_{j}", at, yaw + o, tilt + 0.1 * abs(o), r * (1.0 if j == 1 else 0.85), r * 0.6, colour, bend=0.3, cup=0.25,
              wave=0.05, pucker=0.003, rows=6, cols=4, prof=_ellipse_leaf, tex="leafvein_a", seed=j + 3, tip_mix=0.08)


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


def grain(name, at, direction, length, width, colour, sides=6):
    """D174: one small grain / glume: a slim six-sided spindle along `direction` (12 triangles)."""
    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 0.01:
        side = Vector((1, 0, 0))
    side.normalize()
    up = side.cross(d).normalized()
    obj = _new(name)
    bm = bmesh.new()
    a = bm.verts.new(Vector(at))
    b = bm.verts.new(Vector(at) + d * length)
    ring = []
    for q in range(sides):
        ang = q * math.tau / sides
        ring.append(bm.verts.new(Vector(at) + d * length * 0.45 + (side * math.cos(ang) + up * math.sin(ang) * 0.7) * width))
    for q in range(sides):
        bm.faces.new([a, ring[(q + 1) % sides], ring[q]])
        bm.faces.new([b, ring[q], ring[(q + 1) % sides]])
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(_mat())
    return part(obj, colour)


def pinnate(name, base, yaw, tilt, length, colour, bend=0.6, pairs=5, rnd=None):
    """D174: a daikon leaf: a curving midrib with pairs of lobed leaflets growing larger toward a big round end
    leaflet."""
    pts = [(_axis(base, yaw, tilt, length, bend, t)[0]) for t in (0.0, 0.35, 0.7, 1.0)]
    stem(name + "Rib", tuple(pts[0]), tuple(pts[-1]), 0.006, 0.003, rgb(150, 190, 110))
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    for j in range(pairs):
        t = 0.3 + 0.62 * j / max(1, pairs - 1)
        at, a = _axis(base, yaw, tilt, length, bend, t)
        ln = length * (0.16 + 0.16 * t)
        for sd in (-1, 1):
            ly = yaw + sd * 1.1 + (rnd.uniform(-0.15, 0.15) if rnd else 0)
            rleaf(f"{name}L{j}_{sd}", tuple(at), ly, a + 0.3, ln, ln * 0.75, colour, bend=0.4, cup=0.35, wave=0.14, pucker=0.003,
                  rows=5, cols=4, prof=_round_leaf, tex="leafvein_a", seed=j * 3 + (sd > 0), tip_mix=0.1)
    at, a = _axis(base, yaw, tilt, length, bend, 0.92)
    rleaf(name + "End", tuple(at), yaw, a, length * 0.32, length * 0.24, colour, bend=0.5, cup=0.4, wave=0.16, pucker=0.004,
          rows=6, cols=5, prof=_round_leaf, tex="leafvein_a", seed=11, tip_mix=0.12)


def tube_body(name, base, direction, length, radius_at, colour, ring=8, segs=10, flat=1.0, curve=0.0, ribs=0, rib_amt=0.0,
              bumps=0, bump_amt=0.0, droop=None):
    """D174: a body swept along a gently curving axis: radius_at(t) its profile, flattened sideways by `flat`, ribbed
    (`ribs` round it) or bumpy along it (`bumps`: a pod's beans), closed at both ends."""
    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 0.01:
        side = Vector((1, 0, 0))
    side.normalize()
    up = side.cross(d).normalized()
    bend_dir = Vector(droop) if droop is not None else -up
    obj = _new(name)
    bm = bmesh.new()
    rows = []
    for i in range(segs + 1):
        t = i / segs
        c = Vector(base) + d * length * t + bend_dir * curve * length * t * t
        r = radius_at(t)
        if bumps:
            r *= 1.0 + bump_amt * (0.5 + 0.5 * math.cos(t * bumps * math.tau - math.pi))
        row = []
        for q in range(ring):
            a = q * math.tau / ring
            rr = r * (1.0 + rib_amt * math.cos(a * ribs)) if ribs else r
            row.append(bm.verts.new(c + side * math.cos(a) * rr * flat + up * math.sin(a) * rr))
        rows.append(row)
    for i in range(segs):
        for q in range(ring):
            bm.faces.new([rows[i][q], rows[i][(q + 1) % ring], rows[i + 1][(q + 1) % ring], rows[i + 1][q]])
    a = bm.verts.new(Vector(base) - d * 0.001)
    b = bm.verts.new(Vector(base) + d * length + bend_dir * curve * length + d * 0.001)
    for q in range(ring):
        bm.faces.new([a, rows[0][(q + 1) % ring], rows[0][q]])
        bm.faces.new([b, rows[-1][q], rows[-1][(q + 1) % ring]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(_mat())
    for i in range(1, segs, 2):  # (D176: its body keeps the leaves out)
        t = i / segs
        c = Vector(base) + d * length * t + bend_dir * curve * length * t * t
        r = radius_at(t)
        if r > 0.006:
            keepout(c, (r, r, r))
    return part(obj, colour)


def vine(name, pts, r0, r1, colour, per=4, verts=10):
    """D176: a bending vine or branch: a smooth curve (Catmull-Rom) through the points, as a chain of short stems."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for j in range(per):
            t = j / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    n = len(out) - 1
    for i in range(n):
        ra = r0 + (r1 - r0) * i / n
        rb = r0 + (r1 - r0) * (i + 1) / n
        stem(f"{name}{i}", tuple(out[i]), tuple(out[i + 1]), ra, rb, colour, verts=verts, curve=False)
    return out


def spindle(t):
    return math.sin(math.pi * max(0.02, min(0.98, t))) ** 0.6


def bell_flower(name, at, size, colour, facing=(0, 0, -1)):
    """A small trumpet flower (sesame, soy, azuki): a flared bell along `facing`."""
    return tube_body(name, at, facing, size * 1.4, lambda t: size * (0.25 + 0.75 * t ** 1.8), colour, ring=8, segs=4)


def fruit(name, at, r, colour, squash=1.0):
    return ball(name, at, (r, r, r * squash), colour)


# --- the crops (the paintings' stages, in 3D) -------------------------------------------------------------------------

def daikon(st, rnd):
    """D174, realistic: a smooth tapering white root, its shoulder out of the soil going pale green at the top; a
    rosette of long deeply-lobed leaves (pairs of leaflets along a midrib), fresh green."""
    if st == 0:
        return sprout(rnd)
    if st >= 2:
        w, h = (0.07, 0.09) if st == 2 else (0.1, 0.17)
        prof = [(0.0, -0.03), (w * 0.7, -0.03), (w * 0.95, h * 0.2), (w, h * 0.55), (w * 0.96, h * 0.85), (w * 0.8, h * 1.0),
                (w * 0.45, h * 1.08), (0.0, h * 1.1)]
        o = k.lathe("DaikonRoot", prof, (0, 0, 0), _mat(), verts=20)
        o["vgrad"] = [*rgb(246, 244, 232), *rgb(170, 204, 130), h * 0.45, h * 1.05]
        part(o, WHITE)
        keepout((0, 0, h * 0.5), (w, w, h * 0.6))
    n, ln = (4, 0.2) if st == 1 else ((7, 0.3) if st == 2 else (10, 0.36))
    z = 0.04 if st == 1 else (0.08 if st == 2 else 0.15)
    greens = (rgb(72, 136, 66), rgb(84, 148, 70), rgb(64, 126, 62))
    for i in range(n):
        yaw = i * math.tau / n * 1.4 + rnd.uniform(-0.2, 0.2)
        pinnate(f"DaikonLeaf{i}", (0, 0, z), yaw, 0.4 + rnd.uniform(-0.12, 0.15), ln * rnd.uniform(0.85, 1.05), greens[i % 3],
                bend=0.8, pairs=4 if st == 1 else 5, rnd=rnd)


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
    if st >= 2:  # (D176: built from the inside out, each finished layer a shell the next one wraps round)
        hr = 0.09 if st == 2 else 0.13
        core = ball("CabbageCore", (0, 0, hr * 0.85), (hr * 0.78, hr * 0.78, hr * 0.74), rgb(170, 204, 130))
        core["grad_dark"], core["grad_light"] = grad
        layers = ((5, 2.5, 0.75, rgb(128, 176, 108)), (5, 2.25, 0.6, rgb(150, 192, 118)), (4, 2.0, 0.42, rgb(172, 206, 132)),
                  (3, 1.7, 0.25, rgb(192, 218, 148)))
        for L in (3, 2, 1, 0):
            n, ln, tilt, col = layers[L]
            for i in range(n):
                yaw = i * math.tau / n + L * 0.6 + rnd.uniform(-0.15, 0.15)
                r0 = hr * (0.55 - L * 0.1)
                rleaf(f"CabbageHead{L}_{i}", (math.cos(yaw) * r0, math.sin(yaw) * r0, 0.02), yaw, tilt, hr * ln, hr * (1.9 - L * 0.2),
                      col, bend=-2.3 + L * 0.15, cup=1.1, wave=0.05, pucker=0.005, rows=8, cols=6, prof=_round_leaf,
                      seed=40 + L * 7 + i, tip_mix=0.04, grad=grad)
            rs = hr * (0.84 + 0.1 * (3 - L))
            keepout((0, 0, hr * 0.85), (rs, rs, rs * 0.92), margin=1.0)
        mid = outer - 3
        for i in range(mid):
            yaw = (i + 0.5) * math.tau / mid + rnd.uniform(-0.15, 0.15)
            rleaf(f"CabbageRing{i}", (0, 0, 0.035), yaw, 0.95, size * 0.75, size * 0.95, (rgb(84, 134, 92), rgb(96, 146, 98))[i % 2],
                  bend=-0.35, cup=0.75, wave=0.16, pucker=0.01, rows=10, cols=9, prof=_round_leaf, seed=20 + i, tip_mix=0.08, grad=grad)
    for i in range(outer):
        yaw = i * math.tau / outer + rnd.uniform(-0.2, 0.2)
        rleaf(f"CabbageOuter{i}", (0, 0, 0.03), yaw, 1.32 + rnd.uniform(-0.12, 0.1), size * rnd.uniform(1.0, 1.15), size * 1.15,
              dark[i % 4], bend=0.2, cup=0.5, wave=0.2, pucker=0.012, rows=10, cols=9, prof=_round_leaf, seed=i, tip_mix=0.05, grad=grad)


def soybeans(st, rnd):
    """D176, a real soybean plant with branches: an upright stem, side branches curving out and up from its joints,
    leaves in threes on stalks along them, lilac flowers in the joints; ripe, clusters of fuzzy curved pods, bumpy
    with their beans, at the joints of the stem and branches."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.2, 0.22)[st - 1]
    stem("SoyStem", (0, 0, 0.0), (0.0, 0.0, h), 0.006, 0.004)
    trefoil_real("SoyTop", (0, 0, h + 0.01), rnd.uniform(0, math.tau), 0.06, rgb(88, 146, 70), tilt=0.9)
    nodes = []
    nb = (2, 3, 3)[st - 1]
    for j in range(nb):
        yaw = j * math.tau / nb + 0.4
        z = h * (0.3 + 0.2 * j)
        out = Vector((math.cos(yaw), math.sin(yaw), 0.0))
        pts = [Vector((0, 0, z)), Vector((0, 0, z)) + out * 0.035 + Vector((0, 0, 0.03)), Vector((0, 0, z)) + out * 0.065 + Vector((0, 0, 0.075))]
        path = vine(f"SoyBranch{j}", pts, 0.0045, 0.003, STEM, per=3)
        for q, t in enumerate((0.5, 1.0)):
            at = path[int(t * (len(path) - 1))]
            ly = yaw + (0.9 if q == 0 else 0.0)
            tip = at + Vector((math.cos(ly) * 0.035, math.sin(ly) * 0.035, 0.03))
            stem(f"SoyStalk{j}_{q}", tuple(at), tuple(tip), 0.0025, 0.002)
            trefoil_real(f"SoyLeaf{j}_{q}", tuple(tip), ly, (0.045, 0.06, 0.06)[st - 1], (rgb(76, 134, 66), rgb(88, 146, 70))[(j + q) % 2],
                         tilt=1.15)
            nodes.append((at, yaw + 1.6))
        nodes.append((Vector((0, 0, z)), yaw - 1.2))
    if st == 2:
        for j, (at, ya) in enumerate(nodes[:5]):
            flower(f"SoyFlower{j}", tuple(at + Vector((math.cos(ya) * 0.01, math.sin(ya) * 0.01, 0))), 0.012, rgb(206, 168, 226),
                   rgb(240, 220, 120), 5)
    if st == 3:
        for j, (at, ya) in enumerate(nodes):
            for q in range(3):
                yq = ya + (q - 1) * 0.6
                d = Vector((math.cos(yq) * 0.5, math.sin(yq) * 0.5, -0.85))
                sz = rnd.uniform(0.72, 1.2)  # (D177: each pod its own size)
                tube_body(f"SoyPod{j}_{q}", tuple(at + Vector((math.cos(yq) * 0.01, math.sin(yq) * 0.01, -0.004))), tuple(d), 0.055 * sz,
                          lambda t, sz=sz: 0.012 * sz ** 0.6 * spindle(t), (rgb(176, 184, 108), rgb(168, 178, 100), rgb(186, 188, 116))[q], flat=0.6,
                          curve=0.2, bumps=2 if sz < 0.85 else 3, bump_amt=0.3,
                          droop=(math.cos(yq), math.sin(yq), 0))

def tea_leaves(st, rnd):
    """D176, the owner: "tea leaves should be like the trees, with branches": a clipped Japanese tea bush grown like a
    tree: woody stems from the ground branching into twigs that end on the clipped dome, glossy elliptic leaves
    alternating along every twig (lying flatter on the top), deep green low down to fresh green on top; grown, the
    pale new flush at the top twig tips (two leaves and a bud)."""
    if st == 0:
        return sprout(rnd, rgb(120, 176, 84))
    w, h = ((0.1, 0.12), (0.17, 0.2), (0.21, 0.25))[st - 1]
    bark = rgb(104, 82, 64)
    n_main = 3 + st
    mains = []
    for b in range(n_main):
        a = b * math.tau / n_main + rnd.uniform(-0.25, 0.25)
        base = Vector((math.cos(a) * 0.012, math.sin(a) * 0.012, 0.0))
        top = Vector((math.cos(a) * w * 0.38, math.sin(a) * w * 0.38, h * 0.42))
        path = vine(f"TeaStem{b}", [base, base.lerp(top, 0.5) + Vector((0, 0, 0.01)), top], 0.0075, 0.005, bark, per=3)
        mains.append(top)
        for j in range(4):  # (D177: no ball inside: leaves deeper in, along the main stems, fill the bush)
            at = path[min(len(path) - 1, 2 + j)]
            rleaf(f"TeaInner{b}_{j}", tuple(at), a + (j % 2 - 0.5) * 2.2 + rnd.uniform(-0.3, 0.3), 1.1, 0.055, 0.024,
                  rgb(36, 80, 46), bend=0.25, cup=0.3, wave=0.04, pucker=0.002, rows=4, cols=3, prof=_ellipse_leaf, tex="leafvein_a",
                  seed=b + j, tip_mix=0.0)
    low, high = Vector(rgb(38, 86, 50)), Vector(rgb(84, 140, 70))
    n_tips = (16, 36, 50)[st - 1]
    golden = math.pi * (3 - math.sqrt(5))
    flush_tips = []
    for q in range(n_tips):
        z = 1 - (q + 0.5) / n_tips * 1.25
        rad = math.sqrt(max(0.0, 1 - z * z))
        th = golden * q + rnd.uniform(-0.1, 0.1)
        d = Vector((math.cos(th) * rad, math.sin(th) * rad, z))
        tip = Vector((d.x * w, d.y * w, h * 0.6 + d.z * h * 0.4 * (0.8 if z > 0.6 else 1.0)))
        root = min(mains, key=lambda m: (m - tip).length)
        mid = root.lerp(tip, 0.5) + Vector((0, 0, 0.015))
        path = vine(f"TeaTwig{q}", [root, mid, tip], 0.0035, 0.0018, bark, per=3, verts=5)
        twig_dir = (tip - root).normalized()
        top_side = z > 0.55
        for j in range(5):  # (leaves alternating along the twig's outer part)
            t = 0.35 + 0.65 * j / 4
            at = path[min(len(path) - 1, int(t * (len(path) - 1)))]
            yaw = math.atan2(twig_dir.y, twig_dir.x) + (1.0 if j % 2 else -1.0) * rnd.uniform(0.6, 1.2)
            if top_side:
                yaw = rnd.uniform(0, math.tau)
            tilt = (1.35 if top_side else 1.15) + rnd.uniform(-0.15, 0.15)
            col = tuple(low.lerp(high, max(0.0, min(1.0, (z + 0.3) / 1.3))) * rnd.uniform(0.9, 1.08))
            rleaf(f"TeaLeaf{q}_{j}", tuple(at), yaw, tilt, rnd.uniform(0.048, 0.064), 0.025, col, bend=0.25, cup=0.3, wave=0.04,
                  pucker=0.002, rows=4, cols=3, prof=_ellipse_leaf, tex="leafvein_a", seed=(q + j) % 13, tip_mix=0.05)
        if top_side:
            flush_tips.append((tip, th))
    if st == 3:
        for f, (at, a) in enumerate(flush_tips[:12]):
            stem(f"Shoot{f}", tuple(at), tuple(at + Vector((0, 0, 0.04))), 0.002, 0.0018, rgb(150, 196, 90), curve=False)
            for side in (0, math.pi):
                rleaf(f"Flush{f}_{int(side)}", tuple(at + Vector((0, 0, 0.022))), a + side, 0.7, 0.04, 0.018, rgb(168, 212, 96),
                      bend=0.3, cup=0.35, wave=0.03, pucker=0.0, rows=4, cols=3, prof=_ellipse_leaf, tex="leafvein_a", seed=f, tip_mix=0.0)
            grain(f"Bud{f}", tuple(at + Vector((0, 0, 0.036))), (0, 0, 1), 0.02, 0.005, rgb(190, 222, 118))

def azuki(st, rnd):
    """D176, a real azuki plant with branches: a stem, side branches curving out from it, leaves in threes on long
    stalks, yellow flowers; ripe, clusters of long slender straw-brown pods (the beans as bumps) hanging from the
    joints, and a little heap of oval red beans at its foot (the crop showing, D152)."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.2, 0.2)[st - 1]
    stem("AzukiStem", (0, 0, 0.0), (0.0, 0.0, h), 0.006, 0.004)
    trefoil_real("AzTop", (0, 0, h + 0.01), rnd.uniform(0, math.tau), 0.065, rgb(84, 142, 68), tilt=0.95)
    nodes = []
    nb = (2, 3, 3)[st - 1]
    for j in range(nb):
        yaw = j * math.tau / nb + 1.0
        z = h * (0.3 + 0.22 * j)
        out = Vector((math.cos(yaw), math.sin(yaw), 0.0))
        pts = [Vector((0, 0, z)), Vector((0, 0, z)) + out * 0.04 + Vector((0, 0, 0.025)), Vector((0, 0, z)) + out * 0.075 + Vector((0, 0, 0.06))]
        path = vine(f"AzBranch{j}", pts, 0.0045, 0.003, STEM, per=3)
        tip = path[-1] + Vector((math.cos(yaw) * 0.04, math.sin(yaw) * 0.04, 0.035))
        stem(f"AzStalk{j}", tuple(path[-1]), tuple(tip), 0.0025, 0.002)
        trefoil_real(f"AzukiLeaf{j}", tuple(tip), yaw, 0.065, (rgb(70, 130, 62), rgb(84, 142, 68))[j % 2], tilt=1.2)
        nodes.append((path[len(path) // 2], yaw + 1.5))
    if st == 2:
        for j, (at, ya) in enumerate(nodes):
            flower(f"AzukiFlower{j}", tuple(at + Vector((math.cos(ya) * 0.012, math.sin(ya) * 0.012, 0))), 0.013, rgb(246, 222, 96),
                   rgb(232, 182, 60), 5)
    if st == 3:
        brown = rgb(186, 150, 96)
        for j, (at, ya) in enumerate(nodes):
            for q in range(3):
                yq = ya + (q - 1) * 0.5
                d = Vector((math.cos(yq) * 0.55, math.sin(yq) * 0.55, -0.8))
                sz = rnd.uniform(0.7, 1.2)
                tube_body(f"AzukiPod{j}_{q}", tuple(at), tuple(d), 0.1 * sz, lambda t: 0.006 * spindle(t), brown, ring=6, segs=10,
                          bumps=max(4, int(7 * sz)),
                          bump_amt=0.25, curve=0.18, droop=(math.cos(yq), math.sin(yq), 0))
        red = rgb(150, 30, 40)
        for b in range(18):
            a = b * 2.4
            rr = 0.012 * math.sqrt(b)
            bx, by = 0.11 + math.cos(a) * rr, -0.07 + math.sin(a) * rr
            sz = rnd.uniform(0.75, 1.2)
            tube_body(f"AzukiBean{b}", (bx - 0.007, by, 0.008 + 0.008 * (b < 6)), (1, 0.3 * math.sin(b), 0.1 * math.cos(b)), 0.016 * sz,
                      lambda t, sz=sz: 0.0065 * sz * spindle(t) ** 0.5, (red, rgb(136, 26, 36), rgb(162, 40, 46))[b % 3], ring=8, segs=5, flat=0.8)

def wheat(st, rnd):
    """D174, realistic: several straw stalks, long ribbon leaves curving from them, each topped by a flat ear of small
    grains in two alternating rows up the stem (no whiskers: the owner's reference, D151); green, then golden tan."""
    if st == 0:
        return sprout(rnd)
    h = (0.2, 0.36, 0.44)[st - 1]
    gold = st == 3
    stalk = rgb(200, 164, 86) if gold else rgb(128, 176, 84)
    head = rgb(210, 158, 64) if gold else rgb(150, 192, 98)
    blade = rgb(190, 156, 82) if gold else rgb(90, 150, 70)
    count = (3, 6, 7)[st - 1]
    for i in range(count):
        a = i * math.tau / count + rnd.uniform(-0.25, 0.25)
        rr = 0.0 if i == 0 else rnd.uniform(0.02, 0.045)
        foot = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.0))
        hh = h * rnd.uniform(0.86, 1.04)
        top = foot + Vector((math.cos(a) * hh * 0.12, math.sin(a) * hh * 0.12, hh))
        stem(f"WheatStalk{i}", foot, top, 0.007, 0.005, stalk)
        for b in range(2):
            z = hh * (0.2 + 0.28 * b)
            at = foot + (top - foot) * (z / hh)
            leaf(f"WheatBlade{i}_{b}", tuple(at), a + (0.9 if b else -0.9) + rnd.uniform(-0.3, 0.3), 0.55, h * 0.6, 0.02, blade,
                 bend=1.0, fold=0.15, round_tip=0.1)
        if st >= 2:
            lean = (top - foot).normalized()
            flat = Vector((-math.sin(a), math.cos(a), 0.0))
            n = 10
            ear_len = hh * 0.3
            for g in range(n):
                t = g / (n - 1)
                taper = 1.0 - 0.45 * t ** 1.4
                at = top + lean * (ear_len * t)
                for sd in (-1, 1):
                    off = flat * sd * 0.016 * taper
                    d = (lean * 1.0 + flat * sd * 0.55).normalized()
                    for q, (fw, lift) in enumerate(((0.0, 0.0), (0.006, 0.004))):
                        grain(f"Grain{i}_{g}_{sd}_{q}", tuple(at + off + lean * (lift + (0.006 if sd > 0 else 0))),
                              tuple(d), 0.038 * taper, 0.012 * taper, head)
            grain(f"EarTip{i}", tuple(top + lean * ear_len), tuple(lean), 0.022, 0.006, head)


def strawberry(st, rnd):
    """D178, a real strawberry plant (the owner: "still doesn't look like a real strawberry, and the sizes look the
    same"): a low leafy mound of round toothed leaflets in threes on arching stalks, filling the plot; white flowers;
    ripe, smaller cone-shaped berries (widest at the shoulder under the cap, pointed tip) hanging out over the edges on
    thin arching stems, tips down, glossy deep red with bright yellow seeds, clearly different sizes, a couple still
    pale and unripe."""
    if st == 0:
        return sprout(rnd)
    n = (6, 10, 12)[st - 1]
    for i in range(n):
        yaw = i * math.tau / n * 1.6 + rnd.uniform(-0.25, 0.25)
        ln = (0.08, 0.11, 0.12)[st - 1] * rnd.uniform(0.75, 1.05)
        tip = Vector((math.cos(yaw) * ln * 0.75, math.sin(yaw) * ln * 0.75, ln * 0.6 + 0.012 * (i % 3)))
        arch = tip * 0.5 + Vector((0, 0, ln * 0.25))
        vine(f"StrawStalk{i}", [Vector((0, 0, 0.0)), arch, tip], 0.0028, 0.002, rgb(110, 150, 70), per=3, verts=5)
        for side in (-0.6, 0.0, 0.6):
            lf = (0.055, 0.065, 0.07)[st - 1] * rnd.uniform(0.85, 1.12) * (1.0 if side == 0 else 0.9)
            rleaf(f"StrawLeaf{i}_{side}", tuple(tip), yaw + side, 1.3, lf, lf * 0.8, (rgb(58, 118, 56), rgb(70, 130, 60), rgb(52, 108, 52))[i % 3],
                  bend=0.2, cup=0.45, wave=0.04, pucker=0.004, rows=12, cols=5, prof=_round_leaf, tex="leafvein_a",
                  seed=i * 3 + int(side * 2), tip_mix=0.04, teeth=7, teeth_amt=0.22)
    if st == 2:
        for j, a in enumerate((0.6, 2.5, 4.4)):
            flower(f"StrawFlower{j}", (math.cos(a) * 0.09, math.sin(a) * 0.09, 0.06), 0.016)
    if st != 3:
        return
    sizes = [1.3, 1.15, 1.0, 0.9, 0.8, 0.7, 0.62, 1.05, 0.55]
    rnd.shuffle(sizes)
    for j, sc in enumerate(sizes):
        a = j * math.tau / len(sizes) + rnd.uniform(-0.2, 0.2)
        unripe = j in (2, 6)
        rr = rnd.uniform(0.1, 0.14)
        hang = Vector((math.cos(a) * rr, math.sin(a) * rr, rnd.uniform(0.03, 0.06)))  # (the cap: out over the edge, low)
        arch = Vector((math.cos(a) * rr * 0.5, math.sin(a) * rr * 0.5, 0.075))
        vine(f"Pedicel{j}", [Vector((0, 0, 0.01)), arch, hang], 0.0022, 0.0018, rgb(120, 150, 72), per=3, verts=4)
        R, L = 0.028 * sc, 0.04 * sc  # (big enough to show the harvest, D152)
        prof = [(0.0, 0.0), (R * 0.32, L * 0.12), (R * 0.62, L * 0.34), (R * 0.88, L * 0.6), (R, L * 0.8), (R * 0.86, L * 0.93), (R * 0.4, L * 1.0),
                (0.0, L * 1.01)]
        o = k.lathe(f"Berry{j}", prof, (0, 0, 0), _mat(), verts=16)
        sd = Vector((j * 3.1, j * 1.7, 0.5))
        for v in o.data.vertices:  # (uneven, the seeds' dimples)
            n = Vector((v.co.x, v.co.y, 0))
            if n.length > 1e-5:
                dent = 0.05 * noise.noise(v.co * (60.0 / sc) + sd) - 0.04 * abs(noise.noise(v.co * (150.0 / sc) + sd))
                v.co.x *= 1.0 + dent
                v.co.y *= 1.0 + dent
        down = Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, -0.9)).normalized()  # (hanging: tip down and out)
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = Vector((0, 0, -1)).rotation_difference(down)  # (lathe tip at z 0 points along `down`)
        tipp = hang + down * L * 1.01
        o.location = tipp
        bpy.context.view_layer.update()
        axis = -down
        if unripe:
            o["vgrad"] = [*rgb(232, 238, 196), *rgb(196, 220, 150), tipp.z - 0.005, hang.z]
            part(o, rgb(230, 236, 200))
        else:
            o["vgrad"] = [*rgb(176, 14, 34), *rgb(222, 50, 56), tipp.z - 0.005, hang.z]
            part(o, rgb(200, 30, 44))
        keepout(tipp + axis * L * 0.6, (R * 0.9, R * 0.9, R * 0.9))
        side = axis.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
        up = side.cross(axis).normalized()
        for q in range(int(28 * min(1.2, sc))):  # (bright yellow seeds over the skin)
            t = rnd.uniform(0.08, 0.86)
            ang = rnd.uniform(0, math.tau)
            pr = [x for x, _ in prof]
            rad = R * min(1.0, max(0.25, t ** 0.7 * 1.05)) if t < 0.8 else R * (1.0 - (t - 0.8) * 2.0)
            c = tipp + axis * (L * t) + (side * math.cos(ang) + up * math.sin(ang)) * rad * 1.0
            grain(f"Seed{j}_{q}", tuple(c), tuple(axis), 0.0045 * sc, 0.0016 * sc,
                  rgb(240, 214, 96) if not unripe else rgb(200, 210, 150))
        for c in range(8):  # (the leafy green cap, spreading back over the shoulders)
            rleaf(f"BerryCap{j}_{c}", tuple(hang), c * math.tau / 8 + rnd.uniform(-0.2, 0.2), 1.75, 0.02 * sc, 0.009 * sc,
                  rgb(80, 138, 64), bend=0.6, cup=0.2, wave=0.0, pucker=0.0, rows=3, cols=2, prof=_ellipse_leaf, tex="leafvein_a",
                  seed=c, tip_mix=0.0)

def heart_leaf(name, at, yaw, size, colour, tilt=1.05, seed=0):
    """D177: a real sweet-potato leaf: heart-shaped, two rounded lobes at its base either side of the stalk and a
    pointed tip, gently cupped, veined."""
    rleaf(name + "M", at, yaw, tilt, size, size * 0.62, colour, bend=0.25, cup=0.3, wave=0.05, pucker=0.003, rows=7, cols=5,
          prof=_ellipse_leaf, tex="leafvein_a", seed=seed, tip_mix=0.05)
    for sd in (-1, 1):
        rleaf(f"{name}L{sd}", at, yaw + sd * 1.25, tilt + 0.05, size * 0.5, size * 0.46, colour, bend=0.2, cup=0.25, wave=0.04,
              pucker=0.003, rows=5, cols=4, prof=_round_leaf, tex="leafvein_a", seed=seed + 2 + sd, tip_mix=0.03)


def sweet_potato(st, rnd):
    """D177, a real sweet potato (the owner: "the leaves don't look real; shouldn't it have branches?"): purplish vines
    trailing out from its crown in gentle curves, branching as they go, heart-shaped leaves (two round lobes at the
    base, a pointed tip) held up on long stalks at the joints; ripe, tapering purple-red tubers, each its own size,
    lying half out of the soil (D152)."""
    if st == 0:
        return sprout(rnd)
    if st == 3:
        for j, a in enumerate((0.5, 2.6, 4.6, 1.6)):
            sz = (1.15, 0.85, 1.0, 0.62)[j] * rnd.uniform(0.9, 1.1)
            cx, cy = math.cos(a) * 0.06, math.sin(a) * 0.05
            o = tube_body(f"Tuber{j}", (cx, cy, 0.02 * sz), (math.cos(a), math.sin(a), -0.08), 0.2 * sz,
                          lambda t, sz=sz: 0.042 * sz ** 0.8 * spindle(t) ** 0.8, rgb(168, 60, 92), ring=10, segs=12, flat=0.9,
                          bumps=2, bump_amt=0.14, curve=0.1 + 0.06 * j)
            o["vgrad"] = [*rgb(150, 48, 82), *rgb(196, 92, 118), -0.01, 0.07 * sz]
    nv = (2, 3, 4)[st - 1]
    vcol = rgb(112, 96, 84)
    greens = (rgb(70, 128, 60), rgb(82, 140, 66), rgb(64, 118, 58))
    n = 0
    for v in range(nv):
        yaw = v * math.tau / nv + 1.55 + rnd.uniform(-0.3, 0.3)
        L = (0.1, 0.15, 0.17)[st - 1]
        pts = []
        for q in range(4):
            t = q / 3
            sway = math.sin(t * 2.6 + v) * 0.03 * t
            pts.append(Vector((math.cos(yaw) * L * t - math.sin(yaw) * sway, math.sin(yaw) * L * t + math.cos(yaw) * sway,
                               0.008 + 0.01 * math.sin(t * math.pi))))
        path = vine(f"Vine{v}", pts, 0.004, 0.0028, vcol, per=3, verts=6)
        branches = [(path, yaw)]
        if st >= 2:  # (a side branch off the vine)
            at = path[len(path) // 2]
            by = yaw + rnd.choice((-0.9, 0.9))
            e = at + Vector((math.cos(by) * L * 0.5, math.sin(by) * L * 0.5, 0.0))
            bp = vine(f"Branch{v}", [at, at.lerp(e, 0.5) + Vector((0, 0, 0.012)), e], 0.003, 0.0022, vcol, per=3, verts=6)
            branches.append((bp, by))
        for bi, (pp, py) in enumerate(branches):
            for q, t in enumerate((0.35, 0.7, 1.0) if bi == 0 else (0.6, 1.0)):
                at = pp[int(t * (len(pp) - 1))]
                ly = py + (0.7 if (q + bi) % 2 else -0.7) + rnd.uniform(-0.3, 0.3)
                top = at + Vector((math.cos(ly) * 0.015, math.sin(ly) * 0.015, rnd.uniform(0.04, 0.065)))
                vine(f"Stalk{v}_{bi}_{q}", [at, at.lerp(top, 0.5) + Vector((0, 0, 0.01)), top], 0.0022, 0.0018, vcol, per=2, verts=5)
                size = (0.06, 0.075, 0.08)[st - 1] * rnd.uniform(0.8, 1.15)
                heart_leaf(f"Heart{v}_{bi}_{q}", tuple(top), ly, size, greens[n % 3], seed=n)
                n += 1

def sesame(st, rnd):
    """D177, real sesame (the owner: "the sesame looks weird"): two or three tall upright stems; big leaves low down
    hanging on stalks, getting smaller and narrower up the stem; white-pink tubular flowers hanging in the leaf joints;
    ripe, oblong four-ribbed capsules standing upright, pressed close round the upper stem in clusters, each its own
    size."""
    if st == 0:
        return sprout(rnd)
    h = (0.2, 0.38, 0.44)[st - 1]
    ns = 2 if st == 1 else 3
    for si in range(ns):
        a = si * math.tau / ns + 0.5
        foot = Vector((math.cos(a) * 0.025, math.sin(a) * 0.025, 0.0))
        top = Vector((math.cos(a) * 0.035, math.sin(a) * 0.035, h * (1.0 - 0.1 * si)))
        path = vine(f"SesameStem{si}", [foot, foot.lerp(top, 0.5) + Vector((0.005, 0, 0)), top], 0.0055, 0.0035, rgb(108, 150, 74), per=3)
        nodes = 6
        for j in range(nodes):
            t = 0.12 + 0.8 * j / (nodes - 1)
            at = foot.lerp(top, t)
            yaw = a + j * 2.4
            big = max(0.0, 1.0 - 1.1 * t)
            if t < 0.75:  # (leaves: big and broad below, small and narrow up the stem, hanging)
                stalk = at + Vector((math.cos(yaw) * 0.02, math.sin(yaw) * 0.02, -0.005))
                stem(f"SesStalk{si}_{j}", tuple(at), tuple(stalk), 0.0018, 0.0015, rgb(108, 150, 74), verts=5, curve=False)
                rleaf(f"SesLeaf{si}_{j}", tuple(stalk), yaw, 1.45, 0.05 + 0.08 * big, 0.018 + 0.03 * big,
                      (rgb(70, 130, 64), rgb(82, 140, 70))[j % 2], bend=0.6, cup=0.3, wave=0.06, pucker=0.003, rows=7, cols=4,
                      prof=_ellipse_leaf, tex="leafvein_a", seed=j + si * 7, tip_mix=0.05)
            if st >= 2 and t > 0.35:
                for q in range(3 if st == 3 else 2):
                    ang = yaw + q * math.tau / 3 + 0.4
                    out = at + Vector((math.cos(ang) * 0.007, math.sin(ang) * 0.007, 0.0))
                    if st == 2:
                        bell_flower(f"Bell{si}_{j}_{q}", tuple(out), 0.014, rgb(248, 230, 236), (math.cos(ang) * 0.5, math.sin(ang) * 0.5, -0.7))
                    else:
                        sz = rnd.uniform(0.75, 1.2)
                        tube_body(f"Pod{si}_{j}_{q}", tuple(out), (math.cos(ang) * 0.12, math.sin(ang) * 0.12, 1), 0.04 * sz,
                                  lambda t, sz=sz: 0.0085 * sz * spindle(t) ** 0.45, (rgb(146, 172, 90), rgb(156, 178, 96))[q % 2],
                                  ring=8, segs=5, ribs=4, rib_amt=0.25)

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
    keepout((0, 0, r * 0.58), (r * 0.92, r * 0.92, r * 0.6))  # (D176: the leaves and vine drape over it)
    o["ribs"] = [float(ribs), r]  # (D177: shade painted into the grooves, light on the lobes' crests)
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
    for v in range(2):  # (D176: vines winding over the soil in smooth curves, leaves on stalks at their joints)
        yaw = v * math.pi + 0.6 + rnd.uniform(-0.3, 0.3)
        length = (0.14, 0.24, 0.28)[st - 1]  # (inside its plot)
        pts = []
        for q in range(5):
            t = q / 4
            sway = math.sin(t * 3.0 + v * 1.7) * 0.05 * t
            pts.append(Vector((math.cos(yaw) * length * t - math.sin(yaw) * sway, math.sin(yaw) * length * t + math.cos(yaw) * sway, 0.015)))
        path = vine(f"Vine{v}", pts, 0.0065, 0.004, vine_col, per=3)
        for q, t in enumerate((0.45, 0.95)):
            at = path[int(t * (len(path) - 1))]
            top = at + Vector((0, 0, 0.06))
            stem(f"VineStalk{v}_{q}", tuple(at), tuple(top), 0.004, 0.0035, vine_col)
            ln = (0.09, 0.12, 0.13)[st - 1]
            lobed(f"VineLeaf{v}_{q}", tuple(top), yaw + rnd.uniform(-0.6, 0.6), ln * 1.25,
                  (rgb(62, 120, 60), rgb(72, 130, 62))[(v + q) % 2], rnd=rnd)
            if q == 0:
                tendril(f"VCurl{v}", tuple(at + Vector((0, 0, 0.01))), 0.016, 2.0, vine_col)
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
        lobed(f"ArchLeaf{q}", tuple(stalk), yaw + side * 1.2, ln * 1.3, rgb(70, 128, 62), rnd=rnd)
        if q in (0, 2):
            tendril(f"Curl{q}", tuple(pnt + Vector((0.0, 0.0, 0.01))), 0.018, 2.0, vine_col)
        prev = pnt


def rice(st, rnd):
    """D177, a real rice clump (the owner: "the rice doesn't look realistic and is too small"): many stems (tillers)
    from one root, about 80 % taller than before, each with long narrow blades arching out; grown, a head (panicle) on
    every stem: a curving axis with fine branches of small grains, heavy and bowed right over when ripe, golden, the
    blades turning straw-yellow."""
    if st == 0:
        for i in range(6):
            leaf(f"RiceShoot{i}", (0, 0, 0.0), i * math.tau / 6, 0.3, 0.1, 0.014, rgb(110, 170, 80), bend=0.4, round_tip=0.1)
        return
    h = (0.24, 0.46, 0.54)[st - 1]
    ripe = st == 3
    blade_c = (rgb(196, 176, 92), rgb(176, 168, 86)) if ripe else ((rgb(84, 146, 66), rgb(98, 156, 70)) if st == 2 else (rgb(104, 164, 76), rgb(116, 172, 80)))
    stalk_c = rgb(188, 168, 90) if ripe else rgb(110, 160, 76)
    head_c = (rgb(214, 172, 84), rgb(200, 158, 74)) if ripe else (rgb(170, 200, 110), rgb(158, 192, 100))
    tillers = (8, 14, 14)[st - 1]  # (D178, the owner: "make the rice thicker")
    for i in range(tillers):
        a = i * math.tau / tillers + rnd.uniform(-0.2, 0.2)
        lean = rnd.uniform(0.12, 0.3)
        foot = Vector((math.cos(a) * 0.012, math.sin(a) * 0.012, 0.0))
        hh = h * rnd.uniform(0.85, 1.05)
        top = foot + Vector((math.cos(a) * hh * lean, math.sin(a) * hh * lean, hh))
        stem(f"RiceStem{i}", tuple(foot), tuple(top), 0.0045, 0.0032, stalk_c, verts=5, curve=False)
        for b in range(2):  # (long narrow blades arching out from the stem)
            z = hh * (0.15 + 0.3 * b)
            at = foot.lerp(top, z / hh)
            leaf(f"RiceBlade{i}_{b}", tuple(at), a + rnd.uniform(-0.6, 0.6), 0.35 + 0.2 * b, hh * rnd.uniform(0.6, 0.8), 0.022,
                 blade_c[(i + b) % 2], bend=1.1, fold=0.15, round_tip=0.1)
        if st >= 2:
            droop = 1.9 if ripe else 0.5
            n_br = 7
            axis_len = hh * 0.4
            prev = top
            for g in range(n_br):  # (the panicle: an axis bowing over, fine branches of grains)
                t = (g + 1) / n_br
                ang_t = droop * t
                d = Vector((math.cos(a) * math.sin(ang_t), math.sin(a) * math.sin(ang_t), math.cos(ang_t)))
                nxt = prev + d * axis_len / n_br
                stem(f"RiceAxis{i}_{g}", tuple(prev), tuple(nxt), 0.0018, 0.0014, stalk_c, verts=4, curve=False)
                side = Vector((-math.sin(a), math.cos(a), 0.0)) * (1 if g % 2 else -1)
                bdir = (d * 0.7 + side * 0.5 + Vector((0, 0, -0.35 if ripe else 0.1))).normalized()
                blen = axis_len * (0.45 - 0.25 * t)
                for q in range(5):  # (D178: plumper grains, two rows a branch: a full, heavy head)
                    gt = (q + 1) / 5
                    for sd2 in (-1, 1):
                        at = nxt + bdir * blen * gt + side * sd2 * 0.004
                        sz = rnd.uniform(0.85, 1.15)
                        grain(f"RiceGrain{i}_{g}_{q}_{sd2}", tuple(at), tuple((bdir + Vector((0, 0, -0.4 if ripe else 0.3))).normalized()),
                              0.019 * sz, 0.0065 * sz, head_c[(g + q + sd2) % 2], sides=4)
                prev = nxt

# --- D254: the seasonal crops (overnight list 2.3) ---------------------------------------------------------------------

def _recolour(prefix, colour):
    """Parts whose name starts with `prefix` take another colour (a plant built like another, its own fruit)."""
    for i, (o, c) in enumerate(PARTS):
        if o.name.startswith(prefix):
            PARTS[i] = (o, colour)


def _recolour_plain(prefix, colour):
    """As _recolour, and drops any painted gradient on those parts (their colour is the new one, lit as usual)."""
    for i, (o, c) in enumerate(PARTS):
        if o.name.startswith(prefix):
            for key in ("vgrad", "grad_dark", "grad_light", "gradient_from"):
                if key in o:
                    del o[key]
            PARTS[i] = (o, colour)


# D254: rare seeds (they drop from orders and customers): another crop's plant in its own colours
def golden_rice(st, rnd):
    rice(st, rnd)
    if st >= 2:
        _recolour_plain("RiceGrain", rgb(250, 206, 60))


def black_soybean(st, rnd):
    soybeans(st, rnd)
    _recolour_plain("SoyPod", rgb(70, 60, 56))


def white_strawberry(st, rnd):
    strawberry(st, rnd)
    _recolour_plain("Berry", rgb(250, 240, 226))
    _recolour_plain("Seed", rgb(230, 120, 120))


def purple_carrot(st, rnd):
    daikon(st, rnd)
    for o, c in PARTS:
        if o.name.startswith("DaikonRoot"):
            o["vgrad"] = [*rgb(120, 52, 120), *rgb(170, 90, 160), 0.0, 0.2]


def ancient_tea(st, rnd):
    """D981 (the owner: "ancient tea and tea leaves look identical, redraw the ancient tea"): not a clipped bush but an
    old wild tea TREE: a thick, gnarled, leaning trunk with grey-green lichen patches and moss at its foot, a few
    crooked limbs forking out, an open umbrella crown of large, dark, leathery leaves in clusters at the limbs' ends
    (no flat clipped top), and, ripe, white tea flowers with golden centres and a few round green seed pods."""
    if st == 0:
        return sprout(rnd, rgb(70, 120, 70))
    bark, old_bark = rgb(92, 74, 60), rgb(74, 62, 54)
    lichen, moss = rgb(150, 164, 128), rgb(96, 128, 62)
    h = (0.15, 0.27, 0.34)[st - 1]  # (a tall trunk under an umbrella crown: its gnarled trunk in view)
    lean = rnd.uniform(0, math.tau)
    ld = Vector((math.cos(lean), math.sin(lean), 0.0))
    # the trunk: thick at the foot, twisting and leaning as it rises
    trunk_pts = [Vector((0, 0, 0.0)), ld * 0.012 + Vector((0.006, -0.004, h * 0.3)), ld * 0.03 + Vector((-0.008, 0.006, h * 0.58)),
                 ld * 0.024 + Vector((0, 0, h * 0.78))]
    trunk = vine("AncientTrunk", trunk_pts, (0.014, 0.022, 0.026)[st - 1], 0.009, old_bark, per=4, verts=9)
    for i in range(3 + st):  # (knots and burls on the old trunk)
        at = trunk[rnd.randrange(1, len(trunk) - 2)]
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.006, 0.011)
        ball(f"AncientKnot{i}", tuple(at + Vector((math.cos(a), math.sin(a), 0)) * r * 1.2), (r, r, r * 0.8), bark, subdiv=1)
    for i in range(4 + 2 * st):  # (lichen patches on the bark, flat discs hugging it)
        at = trunk[rnd.randrange(0, len(trunk) - 1)]
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.005, 0.009)
        ball(f"AncientLichen{i}", tuple(at + Vector((math.cos(a), math.sin(a), 0)) * 0.013), (r, r, r * 0.35), lichen, subdiv=1)
    for i in range(5 + st):  # (moss round its foot, over the roots)
        a = i * math.tau / (5 + st) + rnd.uniform(-0.3, 0.3)
        rr = rnd.uniform(0.02, 0.04)
        ball(f"AncientMoss{i}", (math.cos(a) * rr, math.sin(a) * rr, 0.004), (0.014, 0.014, 0.006), moss, subdiv=1)
    for i in range(4):  # (roots spreading over the soil)
        a = i * math.tau / 4 + rnd.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        vine(f"AncientRoot{i}", [Vector((0, 0, 0.012)), d * 0.03 + Vector((0, 0, 0.004)), d * 0.05 + Vector((0, 0, -0.004))], 0.007, 0.003,
             old_bark, per=2, verts=6)
    # crooked limbs forking out from the top of the trunk, each ending in a cluster of big dark leaves
    top = trunk[-1]
    n_limbs = 2 + st
    crown_w = (0.09, 0.17, 0.22)[st - 1]
    ends = []
    for b in range(n_limbs):
        a = b * math.tau / n_limbs + rnd.uniform(-0.35, 0.35)
        d = Vector((math.cos(a), math.sin(a), 0))
        kink = d * crown_w * 0.45 + Vector((0, 0, h * 0.12)) + Vector((-d.y, d.x, 0)) * rnd.uniform(-0.02, 0.02)
        end = d * crown_w * rnd.uniform(0.8, 1.0) + Vector((0, 0, h * rnd.uniform(0.0, 0.1)))
        path = vine(f"AncientLimb{b}", [top, top + kink, top + end], 0.0085, 0.0035, bark, per=3, verts=7)
        ends.append((path[-1], a))
        for t in (0.4, 0.7):  # (side twigs from each limb)
            at = path[int(t * (len(path) - 1))]
            sa = a + rnd.choice((-1, 1)) * rnd.uniform(0.7, 1.1)
            sd = Vector((math.cos(sa), math.sin(sa), 0))
            tip = at + sd * crown_w * 0.4 + Vector((0, 0, h * 0.14))
            vine(f"AncientTwig{b}_{int(t * 10)}", [at, at.lerp(tip, 0.5) + Vector((0, 0, 0.01)), tip], 0.004, 0.002, bark, per=2, verts=5)
            ends.append((tip, sa))
    dark, glossy = Vector(rgb(30, 70, 44)), Vector(rgb(56, 104, 58))
    for e, (at, a) in enumerate(ends):  # (a loose rosette of large leathery leaves at each end: an open, layered crown)
        n = (6, 9, 11)[st - 1]
        for j in range(n):
            yaw = a + j * math.tau / n + rnd.uniform(-0.25, 0.25)
            col = tuple(dark.lerp(glossy, rnd.uniform(0.0, 1.0)))
            lift = Vector((math.cos(yaw), math.sin(yaw), 0)) * rnd.uniform(0.0, 0.02) + Vector((0, 0, rnd.uniform(-0.01, 0.012)))
            rleaf(f"AncientLeaf{e}_{j}", tuple(at + lift), yaw, rnd.uniform(1.05, 1.5), rnd.uniform(0.085, 0.11), 0.042, col, bend=0.35,
                  cup=0.22, wave=0.06, pucker=0.003, rows=5, cols=4, prof=_ellipse_leaf, tex="leafvein_a", seed=(e * 3 + j) % 13,
                  tip_mix=0.02, teeth=9, teeth_amt=0.12)
    if st >= 2:  # (buds; ripe, open white flowers with a golden heart, and round seed pods)
        for f, (at, a) in enumerate(ends[: (3 if st == 2 else 7)]):
            off = Vector((math.cos(a + 0.8), math.sin(a + 0.8), 0)) * 0.018 + Vector((0, 0, 0.012))
            if st == 2:
                ball(f"AncientBud{f}", tuple(at + off), (0.006, 0.006, 0.007), rgb(206, 220, 170), subdiv=1)
            else:
                flower(f"AncientFlower{f}", tuple(at + off), 0.016, rgb(252, 248, 236), rgb(240, 196, 70), 6)
        if st == 3:
            for f, (at, a) in enumerate(ends[1::2][:4]):
                off = Vector((math.cos(a - 0.9), math.sin(a - 0.9), 0)) * 0.016 - Vector((0, 0, 0.008))
                ball(f"AncientPod{f}", tuple(at + off), (0.009, 0.009, 0.008), rgb(96, 132, 72), subdiv=2)


def edamame(st, rnd):
    """Summer: a soybean plant picked young, its fuzzy pods bright green."""
    soybeans(st, rnd)
    _recolour("SoyPod", rgb(120, 182, 76))


def napa_cabbage(st, rnd):
    """D981 (the owner: "cabbage and napa cabbage look identical, redraw the napa cabbage"): a real hakusai: a TALL
    upright head (twice as tall as wide) of long leaves wrapped tight round each other, each with a broad flat white
    midrib up its middle and a pale, crinkled yellow-green blade that frills open at the top; round its foot a few loose
    darker outer leaves leaning out (not the round cabbage's flat spreading rosette)."""
    if st == 0:
        return sprout(rnd, rgb(150, 196, 120))
    mound(0.2)
    hh = (0.13, 0.24, 0.32)[st - 1]   # the head's height
    hr = (0.04, 0.065, 0.08)[st - 1]  # its radius
    rib = rgb(246, 244, 226)
    if st >= 2:
        core = ball("NapaCore", (0, 0, hh * 0.45), (hr * 0.7, hr * 0.7, hh * 0.45), rgb(236, 238, 196))
        keepout((0, 0, hh * 0.45), (hr * 0.72, hr * 0.72, hh * 0.47), margin=1.0)
    # the head: three wraps of long upright leaves, inner ones paler and frillier, each rib white
    wraps = ((5, 0.92, 0.06, rgb(226, 234, 168), -0.18), (6, 0.98, 0.1, rgb(196, 220, 140), -0.12), (7, 1.0, 0.14, rgb(168, 204, 118), -0.06))
    for L, (n, ln, tilt, col, bend) in enumerate(wraps if st >= 2 else wraps[2:]):
        r0 = hr * (0.45 + 0.28 * L)
        for i in range(n):
            yaw = i * math.tau / n + L * 0.45 + rnd.uniform(-0.12, 0.12)
            base = (math.cos(yaw) * r0, math.sin(yaw) * r0, 0.012)
            length = hh * ln * rnd.uniform(0.94, 1.04)
            width = hr * (1.5 + 0.25 * L)
            o = rleaf(f"NapaHead{L}_{i}", base, yaw, tilt, length, width, col, bend=bend, cup=0.9, wave=0.3 + 0.08 * (2 - L),
                      pucker=0.018, rows=12, cols=8, prof=lambda t: 0.62 + 0.38 * math.sin(math.pi * min(1.0, 0.25 + t * 0.8)),
                      seed=60 + L * 9 + i, tip_mix=0.25)
            # (a hakusai's look: the leaf's thick white base and broad rib, fading up into its crinkled green top)
            o["vgrad"] = [*rib, *col, hh * 0.3, hh * (0.8 + 0.05 * L)]
        rs = r0 + hr * 0.25
        keepout((0, 0, hh * 0.45), (rs, rs, hh * 0.5), margin=1.0)
    # the loose outer leaves at the foot, darker, leaning out and curling back
    outer = (4, 5, 6)[st - 1]
    for i in range(outer):
        yaw = (i + 0.5) * math.tau / outer + rnd.uniform(-0.2, 0.2)
        o = rleaf(f"NapaOuter{i}", (0, 0, 0.02), yaw, rnd.uniform(0.6, 0.85), hh * 0.85, hr * 2.6, (rgb(70, 124, 72), rgb(86, 140, 80))[i % 2],
                  bend=0.75, cup=0.7, wave=0.3, pucker=0.016, rows=10, cols=8, prof=_round_leaf, seed=80 + i, tip_mix=0.2)
        o["vgrad"] = [*rgb(232, 236, 210), *((rgb(70, 124, 72), rgb(86, 140, 80))[i % 2]), 0.0, hh * 0.35]


def _vine_plant(st, rnd, name, fruit_at):
    """A trailing vine over the soil, round leaves on stalks, curling tendrils (kabocha's vines), and its fruit."""
    if st == 0:
        return sprout(rnd)
    vine_col = rgb(132, 176, 72)
    for v in range(3):
        yaw = v * math.tau / 3 + 0.4 + rnd.uniform(-0.3, 0.3)
        length = (0.14, 0.22, 0.26)[st - 1]
        pts = [Vector((math.cos(yaw) * length * t - math.sin(yaw) * math.sin(t * 3 + v) * 0.04 * t,
                       math.sin(yaw) * length * t + math.cos(yaw) * math.sin(t * 3 + v) * 0.04 * t, 0.015)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        path = vine(f"{name}Vine{v}", pts, 0.006, 0.004, vine_col, per=3)
        for q, t in enumerate((0.4, 0.9)):
            at = path[int(t * (len(path) - 1))]
            top = at + Vector((0, 0, 0.05))
            stem(f"{name}Stalk{v}_{q}", tuple(at), tuple(top), 0.0035, 0.003, vine_col)
            lobed(f"{name}Leaf{v}_{q}", tuple(top), yaw + rnd.uniform(-0.6, 0.6), (0.08, 0.11, 0.12)[st - 1] * 1.2,
                  (rgb(64, 122, 60), rgb(74, 132, 62))[(v + q) % 2], rnd=rnd)
            if q == 0:
                tendril(f"{name}Curl{v}", tuple(at + Vector((0, 0, 0.01))), 0.015, 2.0, vine_col)
    if st >= 2:
        fruit_at(st)


def cucumber(st, rnd):
    """Summer: cucumber vines, small yellow flowers, then long bumpy green cucumbers lying on the soil."""
    def fruits(st):
        if st == 2:
            for i in range(3):
                flower(f"CukeFlower{i}", (0.06 * math.cos(i * 2.1), 0.06 * math.sin(i * 2.1), 0.07), 0.016, rgb(248, 220, 80))
            return
        for i in range(3):
            yaw = i * 2.1 + 0.3
            tube_body(f"Cuke{i}", (math.cos(yaw) * 0.05, math.sin(yaw) * 0.05, 0.03), (math.cos(yaw), math.sin(yaw), -0.05), 0.15,
                      lambda t: 0.022 * spindle(t) ** 0.4, rgb(70, 128, 62), bumps=4, bump_amt=0.15)
    _vine_plant(st, rnd, "Cuke", fruits)


def watermelon(st, rnd):
    """Summer: watermelon vines and one big round striped melon."""
    def fruits(st):
        r = 0.07 if st == 2 else 0.15
        o = fruit("Melon", (0.02, 0.0, r * 0.95), r, rgb(52, 120, 62) if st == 3 else rgb(110, 170, 90), squash=0.92)
        keepout((0.02, 0, r), (r, r, r))
    _vine_plant(st, rnd, "Melon", fruits)


def eggplant(st, rnd):
    """Summer: an upright eggplant bush, big soft leaves, purple flowers, glossy deep-purple eggplants hanging."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.2, 0.24)[st - 1]
    stem("EggStem", (0, 0, 0), (0, 0, h), 0.008, 0.005, rgb(96, 80, 110))
    for i in range((4, 6, 7)[st - 1]):
        yaw = i * 2.3 + rnd.uniform(-0.2, 0.2)
        z = h * (0.35 + 0.1 * i % (h * 3 + 1))
        rleaf(f"EggLeaf{i}", (0, 0, min(h, 0.05 + i * h / 8)), yaw, 1.0 + rnd.uniform(-0.15, 0.15), 0.11, 0.08,
              (rgb(66, 118, 66), rgb(78, 130, 70))[i % 2], bend=0.4, cup=0.4, wave=0.15, prof=_round_leaf, seed=i)
    if st == 2:
        for i in range(2):
            flower(f"EggFlower{i}", (0.03 * (i * 2 - 1), 0.02, h * 0.7), 0.015, rgb(178, 132, 210), rgb(250, 210, 80))
    if st == 3:
        for i in range(3):
            yaw = i * 2.1 + 0.5
            tube_body(f"Eggplant{i}", (math.cos(yaw) * 0.05, math.sin(yaw) * 0.05, h * 0.65), (math.cos(yaw) * 0.3, math.sin(yaw) * 0.3, -1.0), 0.12,
                      lambda t: 0.028 * (0.4 + 0.6 * t) * spindle(t) ** 0.3, rgb(70, 36, 92))


def bamboo_shoot(st, rnd):
    """Spring: bamboo shoots pushing out of the soil, pointed and wrapped in brown husk, a green tip."""
    mound(0.2)
    n = (1, 2, 3, 3)[st]
    for i in range(n):
        yaw = i * 2.2 + 0.4
        at = (math.cos(yaw) * 0.05 * (i > 0), math.sin(yaw) * 0.05 * (i > 0), 0.0)
        hgt = (0.05, 0.1, 0.16, 0.22)[st] * (1.0 - 0.2 * i)
        tube_body(f"Shoot{i}", at, (0.05 * math.cos(yaw), 0.05 * math.sin(yaw), 1.0), hgt,
                  lambda t, hgt=hgt: hgt * 0.32 * (1.0 - t) ** 0.8, rgb(170, 128, 70), ribs=6, rib_amt=0.08)
        fruit(f"ShootTip{i}", (at[0], at[1], hgt * 0.95), 0.012, rgb(140, 170, 80))


def sakura_leaf(st, rnd):
    """Spring: a young sakura sapling grown for its leaves (to wrap sakura mochi), a few pink blossoms ripe."""
    if st == 0:
        return sprout(rnd, rgb(130, 170, 100))
    h = (0.14, 0.22, 0.28)[st - 1]
    stem("SakuraStem", (0, 0, 0), (0.01, 0, h), 0.008, 0.005, rgb(110, 70, 60))
    for i in range((4, 7, 9)[st - 1]):
        yaw = i * 2.4
        z = 0.05 + (h - 0.05) * i / 9
        rleaf(f"SakuraLeaf{i}", (0, 0, z), yaw, 1.1, 0.08, 0.05, (rgb(96, 150, 72), rgb(120, 160, 84))[i % 2], bend=0.35, cup=0.3,
              wave=0.1, seed=i)
    if st == 3:
        for i in range(4):
            flower(f"SakuraFlower{i}", (0.03 * math.cos(i * 1.6), 0.03 * math.sin(i * 1.6), h * 0.9), 0.016, rgb(250, 196, 210),
                   rgb(240, 150, 170))


def chestnut(st, rnd):
    """Autumn: a young chestnut bush, long toothed leaves, spiky green burrs splitting to show brown nuts."""
    if st == 0:
        return sprout(rnd)
    h = (0.12, 0.2, 0.24)[st - 1]
    stem("ChestStem", (0, 0, 0), (0, 0, h), 0.009, 0.006, rgb(110, 82, 60))
    rosette("ChestLeaf", rnd, (5, 8, 9)[st - 1], 0.13, 0.05, 0.9, base=(0, 0, h * 0.6))
    if st >= 2:
        for i in range(3 if st == 3 else 2):
            yaw = i * 2.1
            at = (math.cos(yaw) * 0.06, math.sin(yaw) * 0.06, h * 0.75)
            fruit(f"Burr{i}", at, 0.03, rgb(150, 176, 80) if st == 2 else rgb(170, 150, 80))
            if st == 3:
                fruit(f"Nut{i}", (at[0], at[1], at[2] + 0.022), 0.018, rgb(120, 70, 40), squash=0.8)


def matsutake(st, rnd):
    """Autumn: matsutake mushrooms rising from fallen pine needles, thick pale stems, brown caps."""
    mound(0.2)
    for i in range(10):  # (pine needles on the soil)
        yaw = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.02, 0.14)
        stem(f"Needle{i}", (math.cos(yaw) * d, math.sin(yaw) * d, 0.012), (math.cos(yaw) * d + 0.04, math.sin(yaw) * d + 0.01, 0.014),
             0.002, 0.002, rgb(150, 110, 60), verts=4, curve=False)
    n = (1, 2, 3, 3)[st]
    for i in range(n):
        yaw = i * 2.2 + 0.3
        at = (math.cos(yaw) * 0.05 * (i > 0), math.sin(yaw) * 0.05 * (i > 0), 0.0)
        hgt = (0.03, 0.07, 0.11, 0.14)[st] * (1.0 - 0.15 * i)
        stem(f"MStem{i}", at, (at[0], at[1], hgt), 0.016, 0.012, rgb(236, 224, 200), verts=10, curve=False)
        ball(f"MCap{i}", (at[0], at[1], hgt), (0.034, 0.034, 0.02 if st < 3 else 0.026), rgb(126, 84, 56))


def yuzu(st, rnd):
    """Winter: a small yuzu bush, glossy dark leaves and knobbly yellow fruit."""
    if st == 0:
        return sprout(rnd, rgb(80, 130, 70))
    h = (0.12, 0.2, 0.24)[st - 1]
    stem("YuzuStem", (0, 0, 0), (0, 0, h), 0.009, 0.006, rgb(110, 90, 60))
    rosette("YuzuLeaf", rnd, (5, 8, 10)[st - 1], 0.1, 0.05, 0.8, base=(0, 0, h * 0.55), colours=(rgb(46, 100, 56), rgb(58, 112, 60), rgb(52, 106, 58)))
    if st >= 2:
        for i in range(3 if st == 3 else 2):
            yaw = i * 2.1 + 0.4
            fruit(f"Yuzu{i}", (math.cos(yaw) * 0.07, math.sin(yaw) * 0.07, h * 0.8), 0.032,
                  rgb(130, 170, 70) if st == 2 else rgb(246, 206, 60), squash=0.9)


CROPS = {"golden_rice": golden_rice, "black_soybean": black_soybean, "white_strawberry": white_strawberry, "purple_carrot": purple_carrot,
         "ancient_tea": ancient_tea, "edamame": edamame, "napa_cabbage": napa_cabbage, "cucumber": cucumber, "watermelon": watermelon, "eggplant": eggplant,
         "bamboo_shoot": bamboo_shoot, "sakura_leaf": sakura_leaf, "chestnut": chestnut, "matsutake": matsutake, "yuzu": yuzu,
         "daikon": daikon, "cabbage": cabbage, "soybeans": soybeans, "tea_leaves": tea_leaves, "azuki": azuki,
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
            if "ribs" in o:  # (D177, the owner: "more shade on the pumpkin to show its shape")
                ribs, rr0 = list(o["ribs"])
                ang = math.atan2(p.y, p.x)
                groove = (0.5 + 0.5 * math.cos(ang * ribs)) ** 2
                hz = max(0.0, min(1.0, p.z / (rr0 * 1.16)))
                ends = 1.0 - 0.4 * max(0.0, 1.0 - min(hz, 1.0 - hz) * 4.0) ** 2  # (darker round its foot and its stem's dimple)
                c = base * light * (1.06 - 0.42 * groove) * ends
            elif "vgrad" in o:  # (D174: a smooth colour up a part: a daikon white below, pale green at its shoulder)
                vg = list(o["vgrad"])
                c0, c1, z0, z1 = vg[0:3], vg[3:6], vg[6], vg[7]
                f = max(0.0, min(1.0, (p.z - z0) / max(1e-4, z1 - z0)))
                c = Vector(c0).lerp(Vector(c1), f * f * (3 - 2 * f)) * (0.82 + 0.18 * light)
            elif "grad_dark" in o:  # (D172: one smooth gradient over the whole plant, dark outside to pale in the middle)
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
    KEEPOUT.clear()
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
