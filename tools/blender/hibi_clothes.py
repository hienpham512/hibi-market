"""Clothes for the base body: old Japanese (Edo-period townsfolk) dress in soft fabric (the owner, 6 Dec: "move on to
the clothes, make it soft materials, and use the ancient Japanese cloth").

The body is split into parts ("Body_head", "Body_torso", "Body_upperarms", "Body_forearms", "Body_hands", "Body_legs",
"Body_feet"); each outfit is one mesh, "Outfit_<name>__<hidden parts>", that follows the same bones and hides the body
parts it covers (so covered skin costs nothing). The game shows one outfit (MarketCharacter.outfit).

Outfits:
  kimono  a wrapped kimono (left over right), white under-collar, wide hanging sleeves, a wide obi with a drum bow
          (taiko) and a cord, cherry-blossom pattern; tabi and zori
  hakama  a wrapped kosode with sleeves, wide pleated hakama trousers, a narrow obi; tabi and zori
  happi   a short happi coat with collar bands and a sash, close momohiki trousers; tabi and zori
Coordinates are Hibi Town's body pixels (own right r, up, forward f), as in hibi_body.py.
"""
import math

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

import market_kit as k
import hibi_hair

# the collar's V (pixels): the right panel's edge (under) and the left panel's edge (on top): left over right
UNDER_EDGE = ((2.0, 21.2), (-0.3, 15.4))
TOP_EDGE = ((-2.0, 21.2), (0.9, 14.7))
PARTS = ("head", "scalp", "torso", "upperarms", "forearms", "hands", "legs", "feet")


def _line_r(edge, up):
    (r0, u0), (r1, u1) = edge
    return r0 + (r1 - r0) * (up - u0) / (u1 - u0)


def in_opening(r, up, f, margin=0.0):
    """Is a point (pixels) in the collar's opening at the front (bare skin)?"""
    if f <= 0 or up < min(UNDER_EDGE[1][1], TOP_EDGE[1][1]) - margin:
        return False
    return _line_r(TOP_EDGE, up) - margin < r < _line_r(UNDER_EDGE, up) + margin


class Body:
    """The bare body and its measurements, in pixels."""

    def __init__(self, obj, rig, v, unit, head_c, head_r):
        self.obj, self.rig, self.v, self.u = obj, rig, v, unit
        self.head = hibi_hair.Head(head_c, head_r, v, unit)
        self.groups = {g.index: g.name for g in obj.vertex_groups}
        self.left_sign = 1.0 if rig.data.bones["upperarm.l"].head_local.x > 0 else -1.0
        mw = obj.matrix_world
        self.px = [self.to_px(mw @ vv.co) for vv in obj.data.vertices]
        self.dom = [self._dominant(vv) for vv in obj.data.vertices]

    def to_px(self, co):
        return (-co.x / self.u, co.z / self.u, -co.y / self.u)

    def _dominant(self, vert):
        best, name = -1.0, ""
        for g in vert.groups:
            if g.weight > best:
                best, name = g.weight, self.groups.get(g.group, "")
        return name

    def side(self, r):
        """The bone suffix for a point at own-right r (pixels)."""
        x = -r
        return "l" if x * self.left_sign > 0 else "r"

    def slab(self, up, kinds=("torso", "legs"), thick=0.6, rmax=None):
        """Half-width, half-depth and centre depth of the body's torso/legs at a height (pixels); with `rmax`,
        every vertex within rmax of the middle counts, whatever bone moves it."""
        pts = [p for p, d in zip(self.px, self.dom)
               if abs(p[1] - up) < thick and (_kind(d) in kinds or (rmax is not None and abs(p[0]) < rmax))]
        if not pts:
            return 1.0, 1.0, 0.0
        rs = [abs(p[0]) for p in pts]
        fs = [p[2] for p in pts]
        return max(rs), (max(fs) - min(fs)) / 2, (max(fs) + min(fs)) / 2

    def front_f(self, r, up, reach=0.7):
        fs = [p[2] for p, d in zip(self.px, self.dom) if abs(p[0] - r) < reach and abs(p[1] - up) < reach and _kind(d) != "arms"]
        return max(fs) if fs else 2.0


def _kind(group):
    if group.startswith(("upperarm", "lowerarm")):
        return "arms"
    if group.startswith(("hand", "wrist")):
        return "hands"
    if group.startswith(("upperleg", "lowerleg")):
        return "legs"
    if group.startswith(("foot", "toes")):
        return "feet"
    if group == "head":
        return "head"
    return "torso"


def under_every_hairstyle(head, c, margin=0.12):
    """Is a point (pixels) on the scalp that every hairstyle's cap covers (hibi_hair: hairlines at most 0.62 at the
    front, the sides down to -0.3, the back to -0.5)? Hidden whenever a hairstyle is worn."""
    d = [(c[i] - head.c[i]) / head.r[i] for i in range(3)]
    n = math.sqrt(sum(x * x for x in d)) or 1.0
    lat = math.asin(max(-1.0, min(1.0, d[1] / n)))
    lon = abs(math.atan2(d[0], d[2]))
    if lon < 0.9:
        low = 0.62
    elif lon < 1.6:
        low = 0.62 + (-0.3 - 0.62) * (lon - 0.9) / 0.7
    else:
        low = -0.3 + (-0.5 + 0.3) * (lon - 1.6) / (math.pi - 1.6)
    return lat > low + margin


def part_of(body, poly):
    """Which body part a face belongs to."""
    ps = [body.px[i] for i in poly.vertices]
    c = tuple(sum(p[a] for p in ps) / len(ps) for a in range(3))
    weights = {}
    for i in poly.vertices:
        weights[body.dom[i]] = weights.get(body.dom[i], 0) + 1
    group = max(weights, key=weights.get)
    kind = _kind(group)
    if kind == "head":
        return "scalp" if under_every_hairstyle(body.head, c) else "head"
    if kind == "torso":
        if in_opening(*c, margin=0.6):
            return "head"
        return "head" if c[1] > 24.3 and abs(c[0]) < 1.3 else "torso"  # the neck; the shoulders are covered body
    if kind == "arms":
        return "upperarms" if group.startswith("upperarm") else "forearms"
    if kind == "hands":
        return "hands"
    if kind == "legs":
        return "feet" if c[1] < 2.6 else "legs"
    return "feet"


def _keep_faces(obj, keep):
    """Delete every face of obj whose index isn't in keep."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context="FACES")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.validate()


def _copy(obj, name):
    c = obj.copy()
    c.data = obj.data.copy()
    c.name = c.data.name = name
    bpy.context.scene.collection.objects.link(c)
    return c


def _arms_to_chest(obj):
    """The neck follows the chest, never an arm: else when the arms come down from the rest pose's T they drag
    the neck's edge into spikes."""
    names = {g.index: g.name for g in obj.vertex_groups}
    chest = obj.vertex_groups.get("chest") or obj.vertex_groups.new(name="chest")
    for vv in obj.data.vertices:
        moved = 0.0
        for gi, wt in [(g.group, g.weight) for g in vv.groups]:
            if names[gi].startswith(("upperarm", "lowerarm", "hand", "wrist")):
                moved += wt
                obj.vertex_groups[gi].remove([vv.index])
        if moved > 0:
            chest.add([vv.index], moved, "ADD")


def _calm_shoulders(body, low=22.6, inner=3.1):
    """The skin on top of the shoulders, beside the neck, follows the chest more than the arm (fading out toward
    the arm): else it bulges up when the arms come down from the rest pose's T and pokes through any collar."""
    obj = body.obj
    names = {g.index: g.name for g in obj.vertex_groups}
    chest = obj.vertex_groups.get("chest") or obj.vertex_groups.new(name="chest")
    for vv, (r, up, f) in zip(obj.data.vertices, body.px):
        t = max(0.0, min(1.0, (up - low) / 1.2)) * max(0.0, min(1.0, (inner - abs(r)) / 1.4))
        if t <= 0.0 or up > 26.0:
            continue
        moved = 0.0
        for gi, wt in [(g.group, g.weight) for g in vv.groups]:
            if names[gi].startswith(("upperarm", "lowerarm", "hand", "wrist")):
                moved += wt * t
                obj.vertex_groups[gi].add([vv.index], wt * (1 - t), "REPLACE")
        if moved > 0:
            chest.add([vv.index], moved, "ADD")


def split_body(body):
    """The body as parts ("Body_<part>"), each keeping the whole body's smooth normals (no seams)."""
    mesh = body.obj.data
    try:
        mesh.normals_split_custom_set_from_vertices([vv.normal[:] for vv in mesh.vertices])
    except (AttributeError, RuntimeError):
        pass
    _calm_shoulders(body)
    which = [part_of(body, p) for p in mesh.polygons]
    parts = {}
    for part in PARTS:
        keep = {i for i, w in enumerate(which) if w == part}
        if not keep:
            continue
        obj = _copy(body.obj, "Body_" + part)
        _keep_faces(obj, keep)
        if part == "head":
            _arms_to_chest(obj)
        parts[part] = obj
    return parts, which


# --- garment pieces (shared) -----------------------------------------------------------------------------------

def _finish(obj, rig, mat=None):
    obj.parent = rig
    if not any(m.type == "ARMATURE" for m in obj.modifiers):
        obj.modifiers.new("Rig", "ARMATURE").object = rig
    if mat is not None:
        obj.data.materials.clear()
        obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def shell(body, which, test, off, name, mat, smooth=2):
    """A layer of cloth over the body: the body's faces where test(part, centre) holds, pushed out by `off` pixels,
    smoothed; it keeps the body's skin weights so it moves with it."""
    keep = set()
    for i, p in enumerate(body.obj.data.polygons):
        ps = [body.px[j] for j in p.vertices]
        c = tuple(sum(q[a] for q in ps) / len(ps) for a in range(3))
        if test(which[i], c):
            keep.add(i)
    obj = _copy(body.obj, name)
    for mod in list(obj.modifiers):
        if mod.type != "ARMATURE":
            obj.modifiers.remove(mod)
    _keep_faces(obj, keep)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.normal_update()
    for vv in bm.verts:
        vv.co += vv.normal * off * body.u
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(obj.data)
    bm.free()
    try:
        obj.data.normals_split_custom_set([(0.0, 0.0, 0.0)] * len(obj.data.loops))
    except (AttributeError, RuntimeError):
        pass
    return _finish(obj, body.rig, mat)


def _mesh_from(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _weights_px(body, obj, fn):
    groups = {}
    for vv in obj.data.vertices:
        p = body.to_px(obj.matrix_world @ vv.co)
        for bone, wt in fn(p).items():
            if wt <= 0:
                continue
            if bone not in groups:
                groups[bone] = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            groups[bone].add([vv.index], wt, "REPLACE")


def skirt_weights(body, obj, leg_share=0.45, start=11.5, end=4.0):
    """Hips at the top; lower down, a share follows the leg on its side (so it sways with the walk)."""
    def fn(p):
        t = max(0.0, min(1.0, (start - p[1]) / (start - end))) * leg_share
        if abs(p[0]) < 0.4:
            return {"hips": 1 - t * 0.5, "upperleg.l": t * 0.25, "upperleg.r": t * 0.25}
        return {"hips": 1 - t, "upperleg." + body.side(p[0]): t}
    _weights_px(body, obj, fn)


def rigid(body, obj, bone):
    _weights_px(body, obj, lambda p: {bone: 1.0})


def pillow(body, name, centre, size, mat, squash=0.55, u=12, vs=8):
    """A soft squarish pillow (a drum bow): a sphere pushed toward a box."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=vs, radius=1.0)
    for vv in bm.verts:
        x, y, z = vv.co
        sq = lambda a: math.copysign(abs(a) ** squash, a)
        vv.co = body.v(centre[0] + sq(x) * size[0], centre[1] + sq(z) * size[1], centre[2] + sq(y) * size[2])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(_mesh_from(name, bm), body.rig, mat)


def tabi_zori(body, which, socks, sole, thong):
    """White split-toe socks (the feet and ankles in cloth) on straw sandals."""
    parts = [shell(body, which, lambda part, c: part == "feet", 0.12, "Tabi", socks, smooth=1)]
    for sg in (1, -1):
        sd = body.side(sg)
        pts = [p for p, d in zip(body.px, body.dom) if d.startswith(("foot." + sd, "toes." + sd))]
        if not pts:
            continue
        r0, r1 = min(p[0] for p in pts), max(p[0] for p in pts)
        f0, f1 = min(p[2] for p in pts), max(p[2] for p in pts)
        bottom = min(p[1] for p in pts)
        s = pillow(body, "Zori", ((r0 + r1) / 2, bottom - 0.05, (f0 + f1) / 2 + 0.15),
                   ((r1 - r0) / 2 + 0.25, 0.2, (f1 - f0) / 2 + 0.35), sole, squash=0.3, u=8, vs=5)
        rigid(body, s, "foot." + sd)
        parts.append(s)
        toe = ((r0 + r1) / 2, bottom + 0.15, f1 - 0.2)
        t = hibi_hair.tube(body.head, "Thong", [((r0 + r1) / 2 - 0.9, bottom + 0.3, (f0 + f1) / 2 - 0.3), (toe[0], bottom + 1.0, f1 - 0.5),
                                               ((r0 + r1) / 2 + 0.9, bottom + 0.3, (f0 + f1) / 2 - 0.3)], [0.18, 0.2, 0.18], thong, sides=5, per=2)
        _finish(t, body.rig)
        rigid(body, t, "foot." + sd)
        parts.append(t)
    return parts


def _join(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = obj.data.name = name
    return obj


def _feet_mats():
    return (k.mat("Tabi", (0.96, 0.95, 0.91), soft="cloth"), k.mat("Zori", (0.80, 0.68, 0.48), soft="cloth"),
            k.mat("ZoriThong", (0.78, 0.30, 0.30), soft="cloth"))



# --- Hibi Town's way (paint_clothes_outfits.py, read only): clothes are a few smooth, generous shapes, not a skin ----
# a bodice loft of rounded rings a little bigger than the body, round sleeves thicker than the arm (a robe's "bell"
# sleeve widening to the wrist), an A-line skirt easing out from the hips, raised bands, puffy bows.

P = (0.0, 12.0, 0.0)      # the pelvis (pixels)
CH = (0.0, 18.8, 0.15)    # the chest
GROW = 1.25               # Hibi Town dresses at 0.42 over its torso; ours plumper (the owner: "the body is too thin")


def _add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def torso_rings(g):
    """Hibi Town's torso rings (centre, half-width, half-depth), hips to neck (chibi_body.Frame.torso_rings)."""
    return [(_add(P, (0, -1.3, 0)), 3.0 + g, 2.3 + g), (_add(P, (0, 0.2, 0)), 3.55 + g, 2.6 + g),
            (_add(P, (0, 2.6, 0.3)), 3.35 + g, 2.6 + g), (_add(CH, (0, -0.6, 0)), 3.4 + g, 2.4 + g),
            (_add(CH, (0, 1.6, -0.1)), 3.35 + g, 2.15 + g), (_add(CH, (0, 2.7, -0.1)), 1.9 + g, 1.6 + g)]


def bodice_rings(bottom, g=GROW, neck="v"):
    """A soft gumdrop from `bottom` (above the pelvis) up to the neck: no shoulders, one smooth slope from the neck
    out over the round tummy (the owner: "why the shoulder look square... cuter, look at Oboro"); the sleeves grow
    out of the slope."""
    rings = [(_add(P, (0, bottom, 0.1)), 3.7 + g, 2.85 + g)]
    if bottom < 0:
        rings.append((_add(P, (0, 0.6, 0.15)), 3.75 + g, 2.95 + g))
    rings += [
        (_add(P, (0, 2.7, 0.3)), 3.8 + g, 2.95 + g),        # the round tummy, the widest
        (_add(CH, (0, -0.8, 0.05)), 3.6 + g, 2.75 + g),
        (_add(CH, (0, 0.7, -0.05)), 3.15 + g * 0.8, 2.45 + g * 0.8),
        (_add(CH, (0, 1.6, -0.1)), 2.75 + g * 0.6, 2.2 + g * 0.6),  # the slope where shoulders would be
        (_add(CH, (0, 2.2, -0.1)), 2.35 + g * 0.3, 1.95 + g * 0.3),
        (_add(CH, (0, 2.6, -0.1)), 2.05, 1.8),               # round the neck
    ]
    return rings


def _spline_rings(rings, per=3):
    """Smooth in-between rings (Catmull-Rom on centre and radii)."""
    pts = [Vector((*c, a, b)) for c, a, b in rings]
    out = []
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for s_ in range(per):
            t = s_ / per
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)
            out.append(((q[0], q[1], q[2]), q[3], q[4]))
    out.append(rings[-1])
    return out


def fit(body, rings, gap=0.3, kinds=("torso",), rmax=None):
    """Never inside the body: each ring at least `gap` pixels outside the body's own slab there."""
    out = []
    for c, a, b in rings:
        rx, ry, fc = body.slab(c[1], kinds=kinds, thick=0.45, rmax=rmax if c[1] > 19.5 else None)
        need_b = max(ry + abs(fc - c[2]), 0) + gap
        out.append((c, max(a, rx + gap), max(b, need_b)))
    return out


def loft(body, name, rings, mat, sides=16, per=2, cut=None, bump=None, keep_out=None):
    """A smooth loft through rings (centre px, half-width, half-depth), bottom to top, open at both ends;
    `cut(r, up, f)` removes faces (a neckline), `bump(theta, t)` pushes it out (pleats)."""
    rings = _spline_rings(rings, per)
    if keep_out:  # every in-between ring outside the body too
        rings = fit(body, rings, gap=keep_out, kinds=("torso", "head"), rmax=3.2)
    bm = bmesh.new()
    loops = []
    n = len(rings)
    ring_of = {}
    for i, (c, a, b) in enumerate(rings):
        t = i / max(1, n - 1)
        loop = []
        for j in range(sides):
            th = 2 * math.pi * j / sides  # 0 own right, pi/2 the front
            k_ = 1.0 + (bump(th, t) if bump else 0.0)
            loop.append(bm.verts.new(body.v(c[0] + math.cos(th) * a * k_, c[1], c[2] + math.sin(th) * b * k_)))
            ring_of[loop[-1]] = (i, math.sin(th))
        loops.append(loop)
    for i, (l0, l1) in enumerate(zip(loops, loops[1:])):
        for j in range(sides):
            q = [l0[j], l0[(j + 1) % sides], l1[(j + 1) % sides], l1[j]]
            if cut is not None:
                mid = body.to_px(sum((x.co for x in q), Vector()) / 4)
                if cut(*mid):
                    continue
            bm.faces.new(q)
    bmesh.ops.delete(bm, geom=[x for x in bm.verts if not x.link_faces], context="VERTS")
    if cut is neckline:  # a clean V: the stair-stepped edge left by the cut is laid onto the collar's lines
        for x in bm.verts:
            i, front = ring_of[x]
            r, up, f = body.to_px(x.co)
            if not x.is_boundary or i == 0 or front < 0.15 or up < 13.8:
                continue
            mid = (_line_r(TOP_EDGE, up) + _line_r(UNDER_EDGE, up)) / 2
            (r0, u0), (r1, u1) = UNDER_EDGE if r > mid else TOP_EDGE
            d = Vector((r1 - r0, u1 - u0)).normalized()
            q = Vector((r0, u0)) + d * (Vector((r - r0, up - u0)).dot(d))
            if (q - Vector((r, up))).length > 0.9 or q.y > u0 + 0.05:  # only the V's own stair-steps
                continue
            x.co = body.v(q.x, q.y, torso_point(rings, q.y, q.x)[2])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = _mesh_from(name, bm)
    return _finish(obj, body.rig, mat)


def _mesh_from(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def torso_point(rings, up, r, gap=0.0, sign=1):
    """The front (sign 1) or back of a loft's surface at height `up` and own-right r, `gap` pixels out."""
    rs = sorted(rings, key=lambda x: x[0][1])
    for x, y in zip(rs, rs[1:]):
        if x[0][1] <= up <= y[0][1]:
            t = (up - x[0][1]) / max(1e-6, y[0][1] - x[0][1])
            c = tuple(x[0][i] + (y[0][i] - x[0][i]) * t for i in range(3))
            a = x[1] + (y[1] - x[1]) * t
            b = x[2] + (y[2] - x[2]) * t
            break
    else:
        c, a, b = rs[-1] if up > rs[-1][0][1] else rs[0]
    return (r, up, c[2] + sign * ((b + gap) * math.sqrt(max(0.05, 1 - (r / (a + gap)) ** 2))))


def bodice_weights(body, obj):
    def fn(p):
        up = p[1]
        hips = max(0.0, min(1.0, (P[1] + 1.5 - up) / 2.0))
        chest = max(0.0, min(1.0, (up - (CH[1] - 1.5)) / 2.0))
        return {"hips": hips, "spine": max(0.0, 1 - hips - chest), "chest": chest}
    _weights_px(body, obj, fn)


def joints(body):
    """The rest pose's joints in pixels: (side, name) -> (r, up, f)."""
    mw = body.rig.matrix_world
    j = {}
    for sd in "lr":
        for key, bone in (("shoulder", "upperarm"), ("elbow", "lowerarm"), ("hand", "hand"), ("hip", "upperleg"),
                          ("knee", "lowerleg"), ("ankle", "foot")):
            b = body.rig.data.bones.get(bone + "." + sd)
            if b is not None:
                j[sd, key] = body.to_px(mw @ b.head_local)
    return j


def sleeve(body, sd, kind, mat, j):
    """Hibi Town's sleeves: round tubes from the shoulder (a little in and up) to the elbow and on toward the hand:
    "bell" a wide robe sleeve, "long" a plain one, "wide" a short wide one (to below the elbow)."""
    sh, el, ha = Vector(j[sd, "shoulder"]), Vector(j[sd, "elbow"]), Vector(j[sd, "hand"])
    sgn = 1 if sh.x > 0 else -1
    start = sh + Vector((-sgn * 1.0, -1.1, 0.0))  # inside the slope (below the neckline), so the sleeve grows out of it
    mid = sh + (el - sh) * 0.45 + Vector((0, -0.25, 0))
    if kind == "bell":  # a soft wing, widening to a round cuff
        path, radii = [start, mid, el, ha + (el - ha) * 0.25], [1.55, 2.25, 2.7, 3.1]
    elif kind == "long":
        path, radii = [start, mid, el, ha + (el - ha) * 0.28], [1.55, 2.15, 2.3, 2.45]
    else:  # wide, to below the elbow
        path, radii = [start, mid, el + (ha - el) * 0.3], [1.55, 2.3, 2.75]
    tube = hibi_hair.tube(body.head, "Sleeve", [tuple(p) for p in path], radii, mat, sides=11, per=2)
    _finish(tube, body.rig)
    elbow_r = abs(el.x)

    def w(p):
        lower = max(0.0, min(1.0, (abs(p[0]) - (elbow_r - 1.0)) / 2.0))
        return {"upperarm." + sd: 1 - lower, "lowerarm." + sd: lower}
    _weights_px(body, tube, w)
    return tube


def _bvh(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.transform(obj.matrix_world)
    tree = BVHTree.FromBMesh(bm)
    bm.free()
    return tree


def weld(body, base, extras, reach=1.6, weight_reach=2.6, iters=10):
    """Grows `extras` (closed sleeves) out of `base` as one piece of cloth: a boolean union, then the crease where
    they meet is smoothed into a soft curve and the bone weights blended across it, so a sleeve flows out of the
    body instead of being stuck on (the owner: "the parts of the clothes should join naturally")."""
    other = _join(extras, "Weld") if len(extras) > 1 else extras[0]
    for g in other.vertex_groups:  # the union keeps the weights of both when the groups exist on both
        if base.vertex_groups.get(g.name) is None:
            base.vertex_groups.new(name=g.name)
    t_base, t_other = _bvh(base), _bvh(other)
    src = []  # each piece's own weights, to give back to its vertices after the union
    for obj in (base, other):
        names = {g.index: g.name for g in obj.vertex_groups}
        kd_ = KDTree(len(obj.data.vertices))
        ws = []
        for vv in obj.data.vertices:
            kd_.insert(obj.matrix_world @ vv.co, vv.index)
            ws.append({names[g.group]: g.weight for g in vv.groups})
        kd_.balance()
        src.append((kd_, ws))
    # the union needs a closed piece: cap the hem, neck and collar openings for now, taken away after
    cap = bpy.data.materials.new("WeldCap")
    base.data.materials.append(cap)
    cap_i = len(base.data.materials) - 1
    bm = bmesh.new()
    bm.from_mesh(base.data)
    made = bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    for f_ in made["faces"]:
        f_.material_index = cap_i
    bm.to_mesh(base.data)
    bm.free()
    mod = base.modifiers.new("Weld", "BOOLEAN")
    mod.operation, mod.solver, mod.object = "UNION", "EXACT", other
    mod.use_hole_tolerant = True
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.modifier_move_to_index(modifier="Weld", index=0)
    bpy.ops.object.modifier_apply(modifier="Weld")
    bpy.data.objects.remove(other, do_unlink=True)
    bm = bmesh.new()
    bm.from_mesh(base.data)
    bmesh.ops.delete(bm, geom=[f_ for f_ in bm.faces if f_.material_index == cap_i], context="FACES")
    bm.to_mesh(base.data)
    bm.free()
    base.data.materials.pop(index=cap_i)
    bpy.data.materials.remove(cap)

    mesh = base.data
    mw = base.matrix_world
    eps = 0.04 * body.u
    seam = [vv.index for vv in mesh.vertices
            if t_base.find_nearest(mw @ vv.co)[3] < eps and t_other.find_nearest(mw @ vv.co)[3] < eps]
    if not seam:
        print("weld: no seam found for", base.name)
        return base
    kd = KDTree(len(seam))
    for i in seam:
        kd.insert(mesh.vertices[i].co, i)
    kd.balance()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    dist = {vv.index: kd.find(vv.co)[2] / body.u for vv in bm.verts}
    edge = {vv.index for vv in bm.verts if vv.is_boundary}
    for _ in range(iters):  # a soft fillet: Laplacian smoothing fading out from the seam
        new = {}
        for vv in bm.verts:
            d = dist[vv.index]
            if d >= reach or vv.index in edge or not vv.link_edges:
                continue
            if any(e.other_vert(vv).index in edge for e in vv.link_edges):  # the collar's rim stays as cut
                continue
            avg = sum((e.other_vert(vv).co for e in vv.link_edges), Vector()) / len(vv.link_edges)
            new[vv] = vv.co.lerp(avg, 0.55 * (1 - d / reach))
        for vv, co in new.items():
            vv.co = co
    bm.to_mesh(mesh)
    bm.free()

    for vv in mesh.vertices:  # weights back from whichever piece the vertex lies on
        co = mw @ vv.co
        kd_, ws = src[0] if t_base.find_nearest(co)[3] <= t_other.find_nearest(co)[3] else src[1]
        for gi in [g.group for g in vv.groups]:
            base.vertex_groups[gi].remove([vv.index])
        for name_, wt in ws[kd_.find(co)[1]].items():
            base.vertex_groups[name_].add([vv.index], wt, "REPLACE")
    groups = [g.index for g in base.vertex_groups]
    near = [vv for vv in mesh.vertices if dist[vv.index] < weight_reach]
    adj = {vv.index: set() for vv in near}
    for e in mesh.edges:
        a, b = e.vertices
        if a in adj:
            adj[a].add(b)
        if b in adj:
            adj[b].add(a)
    w = {vv.index: {g.group: g.weight for g in vv.groups} for vv in mesh.vertices}
    for _ in range(iters):  # the weights blend across the seam (the sleeve's root bends with the chest)
        new = {}
        for i, ns in adj.items():
            if not ns:
                continue
            f = 0.6 * (1 - dist[i] / weight_reach)
            avg = {g: sum(w[n].get(g, 0.0) for n in ns) / len(ns) for g in groups}
            new[i] = {g: w[i].get(g, 0.0) * (1 - f) + avg[g] * f for g in groups}
        w.update(new)
    for i in adj:
        tot = sum(w[i].values()) or 1.0
        for g in groups:
            vg = base.vertex_groups[g]
            if w[i].get(g, 0.0) / tot > 1e-3:
                vg.add([i], w[i][g] / tot, "REPLACE")
            else:
                vg.remove([i])
    for p_ in mesh.polygons:
        p_.use_smooth = True
    print(f"weld: {base.name} seam {len(seam)} verts")
    return base


def leg_extent(j, up, pad=0.45):
    """How far the legs reach (|r|, front, back) at a height (paint_clothes_outfits._leg_extent)."""
    rr, ff, bb = 0.0, -9.0, 9.0
    for sd in "lr":
        if (sd, "hip") not in j:
            continue
        pts = [Vector(j[sd, "hip"]) + Vector((0, 0.4, 0)), Vector(j[sd, "knee"]), Vector(j[sd, "ankle"])]
        rads = [1.85, 1.55, 1.32]
        for i in range(2):
            for s_ in range(12):
                t = s_ / 11
                q = pts[i].lerp(pts[i + 1], t)
                rad = rads[i] + (rads[i + 1] - rads[i]) * t
                if abs(q.y - up) < rad:
                    w = math.sqrt(max(0.0, rad * rad - (q.y - up) ** 2))
                    rr = max(rr, abs(q.x) + w + pad)
                    ff = max(ff, q.z + w + pad)
                    bb = min(bb, q.z - w - pad)
    return rr, ff, bb


def skirt_rings(j, hem_up, hem_a, hem_b=None, waist=2.3, bell=0.55, top_a=3.95, top_b=3.12, n=5):
    """Hibi Town's A-line skirt from the waist to the hem: it widens as it falls, fitted round the legs."""
    hem_b = hem_b or hem_a * 0.86
    hip = (_add(P, (0, 0.2, 0.05)), top_a + 0.05, top_b + 0.03)
    rings = []
    for i in range(n):
        t = i / (n - 1)  # 0 hem .. 1 hip
        up = hem_up + (hip[0][1] - hem_up) * t
        ease = 1 - (1 - t) ** (1 + bell) if t < 1 else 1.0
        a = hem_a + (hip[1] - hem_a) * ease
        b = hem_b + (hip[2] - hem_b) * ease
        cf = 0.2 + (0.05 - 0.2) * t
        rr, ff, bb = leg_extent(j, up)
        a = max(a, rr)
        if ff - cf > b or cf - bb > b:
            nb = max(b, (ff - bb) / 2)
            cf = (ff + bb) / 2 if (ff - bb) / 2 > b else cf
            b = nb
        rings.append(((0.0, up, cf), a, b))
    return rings + [(_add(P, (0, waist, 0.25)), top_a, top_b)]


def band(body, name, up, half, rings_of, mat, gap=0.25, sides=18):
    """A raised band round the body at a height (a sash, an obi), `gap` over the loft(s) it's tied on."""
    a = b = 0.0
    cf = 0.0
    for rings in rings_of:
        for u_ in (up - half, up, up + half):
            for c, ra, rb in _spline_rings(rings, 4):
                if abs(c[1] - u_) < 0.3:
                    a, b, cf = max(a, ra), max(b, rb), c[2]
    rr = [((0.0, up - half, cf), a + gap, b + gap), ((0.0, up - half * 0.2, cf), a + gap + 0.08, b + gap + 0.08),
          ((0.0, up + half * 0.2, cf), a + gap + 0.08, b + gap + 0.08), ((0.0, up + half, cf), a + gap, b + gap)]
    obj = loft(body, name, rr, mat, sides=sides, per=1)
    rigid(body, obj, "spine")
    return obj, (a + gap, b + gap, cf)


def ribbon(body, name, pts_px, widths, mat, thick=0.32, segs=18, axis_f=0.1, lift=0.0):
    """A soft band lying on the cloth: a smooth even path (Catmull-Rom, resampled by length) through the points,
    a flat lens cross-section that always faces away from the body's axis, so it never twists."""
    pts = [Vector(p) for p in pts_px]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    dense = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k_ in range(12):
            t = k_ / 12
            dense.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    dense.append(pts[-1])
    acc = [0.0]
    for a_, b_ in zip(dense, dense[1:]):
        acc.append(acc[-1] + (b_ - a_).length)
    total = acc[-1]
    samples, j_ = [], 0
    for n_ in range(segs + 1):
        d = total * n_ / segs
        while j_ < len(acc) - 2 and acc[j_ + 1] < d:
            j_ += 1
        f_ = (d - acc[j_]) / max(1e-6, acc[j_ + 1] - acc[j_])
        samples.append(dense[j_].lerp(dense[j_ + 1], min(1.0, f_)))
    prof = [(-1.0, 0.0), (0.0, 1.0), (1.0, 0.0), (0.0, -0.45)]  # across, off the cloth
    bm = bmesh.new()
    loops = []
    for i, q in enumerate(samples):
        tng = (samples[min(i + 1, segs)] - samples[max(i - 1, 0)]).normalized()
        out = Vector((q.x, 0.0, q.z - axis_f))
        out = (out - tng * out.dot(tng)).normalized()
        across = tng.cross(out).normalized()
        u_ = i / segs * (len(widths) - 1)
        a_ = int(min(u_, len(widths) - 2))
        w = (widths[a_] * (1 - (u_ - a_)) + widths[a_ + 1] * (u_ - a_)) / 2
        loops.append([bm.verts.new(body.v(*(q + across * (x * w) + out * (z * thick + lift)))) for x, z in prof])
    for l0, l1 in zip(loops, loops[1:]):
        for k_ in range(len(prof)):
            bm.faces.new([l0[k_], l0[(k_ + 1) % len(prof)], l1[(k_ + 1) % len(prof)], l1[k_]])
    for lp in (loops[0], loops[-1]):
        bm.faces.new(lp)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(_mesh_from(name, bm), body.rig, mat)


def collar(body, rings, edge_mat, under_mat, down_to=None):
    """The wrapped collar: a soft flat band round the back of the neck and down each side of the V (the left
    panel's over the right's), the white under-collar inside; `down_to` carries the edges on down (a happi)."""
    top_c, top_a, top_b = rings[-1]
    parts = []
    halves = []
    for edge, sg in ((UNDER_EDGE, 1), (TOP_EDGE, -1)):
        (ra, ua), (rb, ub) = edge
        a, b = top_a, top_b  # rolled over the cloth's rim, so the raw edge never shows
        pts = [(0.0, top_c[1] - 0.05, top_c[2] - b), (sg * a * 0.75, top_c[1] - 0.05, top_c[2] - b * 0.66),
               (sg * a * 0.98, top_c[1] - 0.1, top_c[2] - b * 0.1), torso_point(rings, ua - 0.1, ra, gap=0.05)]
        for t in (0.3, 0.55, 0.8, 1.0):
            r, up = ra + (rb - ra) * t, ua + (ub - ua) * t
            pts.append(torso_point(rings, up, r, gap=0.05 + (0.08 if sg < 0 else 0.0)))
        if down_to is not None:
            pts.append(torso_point(rings, down_to, rb + sg * 0.1, gap=0.1))
        n = len(pts)
        halves.append(pts)
        inner = [(p[0] - sg * 0.85, p[1] + 0.05, p[2] - 0.06) for p in pts[3:8]]
        parts.append(ribbon(body, "UnderCollar", inner, [0.8, 0.8], under_mat, thick=0.2, segs=8))
    path = list(reversed(halves[1])) + halves[0][1:]  # one band: down the left panel, round the back, down the right
    m = len(halves[0])
    widths = [1.35, 1.45, 1.6, 1.75, 1.8, 1.8, 1.75, 1.6, 1.45, 1.35]
    parts.append(ribbon(body, "Collar", path, widths, edge_mat, thick=0.3, segs=30 if down_to is None else 32, lift=0.12))
    for x in parts:
        _finish(x, body.rig)
        rigid(body, x, "chest")
    return parts


def neckline(r, up, f):
    return in_opening(r, up, f)


def bow_drum(body, centre, mat):
    """The drum bow (taiko musubi): a soft squarish pillow at the back of the obi, a little fold on top."""
    a = pillow(body, "Bow", centre, (3.0, 2.5, 1.05), mat, squash=0.5, u=10, vs=6)
    b = pillow(body, "BowFold", (centre[0], centre[1] + 2.3, centre[2] + 0.35), (2.6, 0.7, 0.85), mat, squash=0.6, u=10, vs=5)
    for x in (a, b):
        rigid(body, x, "spine")
    return [a, b]


# --- the outfits --------------------------------------------------------------------------------------

def robe_rings(j, br, hem_up, hem_a, bell):
    """One continuous piece of cloth from the hem up to the neck: the A-line skirt flowing into the gumdrop
    bodice, no seam (the owner: "the parts of the clothes should join naturally")."""
    tummy = next(r for r in br if r[0][1] > P[1] + 2.0)
    sk = skirt_rings(j, hem_up, hem_a, bell=bell, top_a=tummy[1] - 0.05, top_b=tummy[2] - 0.05)[:-1]
    return sk + [r for r in br if r[0][1] > P[1] + 2.0]


def robe_weights(body, obj, leg_share=0.45, skirt_end=4.0):
    """The skirt part follows the hips and legs, the top part the spine and chest, blended at the waist."""
    def fn(p):
        up = p[1]
        t = max(0.0, min(1.0, (up - (P[1] + 0.3)) / 2.4))  # 0 skirt .. 1 bodice
        out = {}
        lt = max(0.0, min(1.0, (11.5 - up) / (11.5 - skirt_end))) * leg_share
        if abs(p[0]) < 0.4:
            sk = {"hips": 1 - lt * 0.5, "upperleg.l": lt * 0.25, "upperleg.r": lt * 0.25}
        else:
            sk = {"hips": 1 - lt, "upperleg." + body.side(p[0]): lt}
        hips = max(0.0, min(1.0, (P[1] + 1.5 - up) / 2.0))
        chest = max(0.0, min(1.0, (up - (CH[1] - 1.5)) / 2.0))
        bd = {"hips": hips, "spine": max(0.0, 1 - hips - chest), "chest": chest}
        for d, w in ((sk, 1 - t), (bd, t)):
            for kk, vv in d.items():
                out[kk] = out.get(kk, 0.0) + vv * w
        return out
    _weights_px(body, obj, fn)


def _clear_groups(obj):
    for g in list(obj.vertex_groups):
        obj.vertex_groups.remove(g)


def trim(body, name, up, half, rings, mat, gap=0.07, skirt=False, sides=15):
    """A band of another colour lying on the cloth (a hem band, an obiage)."""
    obj, info = band(body, name, up, half, [rings], mat, gap=gap, sides=sides)
    if skirt:
        _clear_groups(obj)
        robe_weights(body, obj)
    return obj, info


def cuff(body, sd, kind, mat, j):
    """The lining showing at a sleeve's cuff."""
    sh, el, ha = Vector(j[sd, "shoulder"]), Vector(j[sd, "elbow"]), Vector(j[sd, "hand"])
    end = ha + (el - ha) * 0.25
    d = (end - el).normalized()
    t = hibi_hair.tube(body.head, "Cuff", [tuple(end - d * 0.45), tuple(end + d * 0.02)], [3.17, 3.17], mat, sides=10, per=1)
    _finish(t, body.rig)
    _weights_px(body, t, lambda p: {"lowerarm." + sd: 1.0})
    return t


def tied_bow(body, centre, mat, size=1.0):
    """A little tied bow (a knot and two loops), at the front of an obi."""
    c = centre
    parts = [pillow(body, "Knot", c, (0.55 * size, 0.5 * size, 0.4 * size), mat, squash=0.7, u=8, vs=5)]
    for sg in (1, -1):
        parts.append(pillow(body, "Loop", (c[0] + sg * 1.0 * size, c[1] + 0.15, c[2] - 0.1),
                            (0.9 * size, 0.55 * size, 0.32 * size), mat, squash=0.6, u=8, vs=5))
        parts.append(pillow(body, "Tail", (c[0] + sg * 0.45 * size, c[1] - 1.0 * size, c[2] - 0.05),
                            (0.3 * size, 0.85 * size, 0.22 * size), mat, squash=0.7, u=6, vs=5))
    for x in parts:
        rigid(body, x, "spine")
    return parts


def kimono(body, which):
    cloth = k.mat("Kimono", (0.46, 0.52, 0.70), pattern="sakura", soft="cloth")
    edge = k.mat("KimonoCollar", (0.38, 0.43, 0.60), soft="cloth")
    hem_c = k.mat("KimonoHem", (0.36, 0.41, 0.58), soft="cloth")
    white = k.mat("UnderCollar", (0.97, 0.95, 0.90), soft="cloth")
    obi = k.mat("Obi", (0.90, 0.72, 0.40), pattern="gold", soft="cloth")
    cord = k.mat("ObiCord", (0.84, 0.36, 0.38), soft="cloth")
    pink = k.mat("Obiage", (0.96, 0.74, 0.78), soft="cloth")
    j = joints(body)
    br = fit(body, bodice_rings(-0.4))
    robe = robe_rings(j, br, 1.75, 5.7, 0.25)
    body_cloth = loft(body, "Kimono", robe, cloth, sides=15, cut=neckline, keep_out=0.3)
    robe_weights(body, body_cloth)
    p = [body_cloth]
    p += collar(body, br, edge, white)
    p.append(trim(body, "HemBand", 2.15, 0.38, robe, hem_c, skirt=True)[0])
    weld(body, body_cloth, [sleeve(body, sd, "bell", cloth, j) for sd in "lr"])
    for sd in "lr":
        p.append(cuff(body, sd, "bell", pink, j))
    ob, (oa, ob_b, ocf) = band(body, "Obi", P[1] + 2.5, 1.35, [robe], obi)
    p.append(ob)
    p.append(band(body, "ObiCord", P[1] + 2.5, 0.2, [[((0, P[1] + 2.0, ocf), oa, ob_b), ((0, P[1] + 3.0, ocf), oa, ob_b)]], cord, gap=0.1, sides=12)[0])
    p += bow_drum(body, (0.0, P[1] + 2.0, ocf - ob_b - 0.7), obi)
    p += tabi_zori(body, which, *_feet_mats())
    return _join(p, "Outfit_kimono__torso-upperarms-forearms-legs-feet")


def hakama(body, which):
    cloth = k.mat("Kosode", (0.92, 0.88, 0.78), soft="cloth")
    edge = k.mat("KosodeCollar", (0.36, 0.42, 0.55), soft="cloth")
    white = k.mat("UnderCollar", (0.97, 0.95, 0.90), soft="cloth")
    pants = k.mat("Hakama", (0.30, 0.35, 0.46), soft="cloth")
    obi = k.mat("ObiMen", (0.52, 0.36, 0.26), soft="cloth")
    j = joints(body)
    br = fit(body, bodice_rings(0.6))
    p = [loft(body, "Bodice", br, cloth, cut=neckline, keep_out=0.3)]
    bodice_weights(body, p[0])
    p += collar(body, br, edge, white)
    weld(body, p[0], [sleeve(body, sd, "long", cloth, j) for sd in "lr"])

    def pleats(th, t):  # pleats down the front and back, deeper toward the hem
        return 0.07 * math.cos(th * 10) * (0.35 + 0.65 * (1 - t)) * (0.4 + 0.6 * abs(math.sin(th)))
    # the hakama's top hugs the kosode, which tucks into it under the obi
    hk_rings = skirt_rings(j, 1.25, 6.3, bell=0.4, waist=2.9, top_a=br[1][1] + 0.12, top_b=br[1][2] + 0.12, n=6)
    hk = loft(body, "Hakama", hk_rings, pants, sides=20, per=1, bump=pleats)
    skirt_weights(body, hk, leg_share=0.6)
    p.append(hk)
    ob, (oa, ob_b, ocf) = band(body, "Obi", P[1] + 2.75, 0.6, [hk_rings, br], obi, gap=0.15)
    p.append(ob)
    p += tied_bow(body, (0.0, P[1] + 2.7, ocf + ob_b + 0.25), pants, size=0.9)
    p += tabi_zori(body, which, *_feet_mats())
    return _join(p, "Outfit_hakama__torso-upperarms-forearms-legs-feet")


def happi(body, which):
    coat = k.mat("Happi", (0.24, 0.33, 0.55), soft="cloth")
    trim_c = k.mat("HappiCollar", (0.92, 0.88, 0.78), soft="cloth")
    white = k.mat("UnderCollar", (0.97, 0.95, 0.90), soft="cloth")
    sash = k.mat("Sash", (0.82, 0.36, 0.30), soft="cloth")
    pants = k.mat("Momohiki", (0.22, 0.24, 0.32), soft="cloth")
    j = joints(body)
    br = fit(body, bodice_rings(-0.4))
    robe = robe_rings(j, br, 8.2, 5.3, 0.2)
    coat_obj = loft(body, "Happi", robe, coat, cut=neckline, keep_out=0.3)
    robe_weights(body, coat_obj, leg_share=0.35, skirt_end=8.0)
    p = [coat_obj]
    p += collar(body, robe, trim_c, white, down_to=8.6)
    weld(body, coat_obj, [sleeve(body, sd, "wide", coat, j) for sd in "lr"])
    back = torso_point(robe, 17.2, 0.0, gap=0.05, sign=-1)
    crest = pillow(body, "Crest", (0.0, 17.2, back[2] - 0.12), (1.45, 1.45, 0.22), trim_c, squash=0.9, u=12, vs=6)
    rigid(body, crest, "chest")
    p.append(crest)
    for sd in "lr":  # close trousers: a round tube down each leg
        hip, knee, ankle = Vector(j[sd, "hip"]), Vector(j[sd, "knee"]), Vector(j[sd, "ankle"])
        leg = hibi_hair.tube(body.head, "Momohiki", [tuple(hip + Vector((0, 1.0, 0))), tuple(knee), tuple(ankle + Vector((0, 1.1, 0)))],
                             [2.5, 2.2, 1.85], pants, sides=12, per=2)
        _finish(leg, body.rig)
        kn = knee.y
        _weights_px(body, leg, lambda q, sd=sd, kn=kn: {"upperleg." + sd: max(0.0, min(1.0, (q[1] - kn + 0.8) / 1.6)),
                                                          "lowerleg." + sd: 1 - max(0.0, min(1.0, (q[1] - kn + 0.8) / 1.6))})
        p.append(leg)
    p.append(band(body, "Sash", P[1] + 1.9, 0.6, [robe], sash)[0])
    p += tabi_zori(body, which, *_feet_mats())
    return _join(p, "Outfit_happi__torso-upperarms-legs-feet")


def push_out(body, obj, margin=0.18, tree=None):
    """Nothing of `obj` inside the body: any vertex under the skin (or closer than `margin` pixels) is moved out
    along the skin's normal. Works for any outfit or hairstyle, whatever its shape."""
    tree = tree or _bvh(body.obj)
    mw, inv = obj.matrix_world, obj.matrix_world.inverted()
    moved = 0
    for vv in obj.data.vertices:
        co = mw @ vv.co
        loc, nrm, _i, _d = tree.find_nearest(co)
        if loc is None:
            continue
        depth = (co - loc).dot(nrm)
        # only what is really under the skin (and only a little: deeper "inside" readings are the nearest-face
        # normal fooled by a fold, like the armpit), so cloth already lying right isn't disturbed
        if -1.0 * body.u < depth < 0.0:
            vv.co = inv @ (loc + nrm * margin * body.u)
            moved += 1
    return moved


def follow_skin(body, obj, near=0.6, far=2.2, keep_below=None, tree=None, which=None):
    """Cloth close to the skin bends exactly as the skin under it does (its bone weights, blended from the nearest
    skin face), fading to the garment's own weights where it stands off the body (a loose sleeve, a skirt):
    so the body never pokes through when it moves, for any outfit. `keep_below` (pixels up): below it the
    garment keeps its own weights (skirts swing on their own)."""
    tree = tree or _bvh(body.obj)
    bmesh_ = body.obj.data
    mw = obj.matrix_world
    names = body.groups
    for vv in obj.data.vertices:
        co = mw @ vv.co
        loc, _n, fi, dist = tree.find_nearest(co)
        if loc is None:
            continue
        f = max(0.0, min(1.0, 1 - (dist / body.u - near) / (far - near)))
        if keep_below is not None:
            up = body.to_px(co)[1]
            f *= max(0.0, min(1.0, (up - keep_below) / 2.0))
        if f <= 0.0:
            continue
        poly = bmesh_.polygons[fi]
        neck = which is not None and which[fi] == "head"  # the neck follows the chest only (_arms_to_chest)
        skin = {}
        wsum = 0.0
        for vi in poly.vertices:
            bw = 1.0 / max(1e-5, (body.obj.matrix_world @ bmesh_.vertices[vi].co - loc).length)
            wsum += bw
            for g in bmesh_.vertices[vi].groups:
                nm = names[g.group]
                if neck and nm.startswith(("upperarm", "lowerarm", "hand", "wrist")):
                    nm = "chest"
                skin[nm] = skin.get(nm, 0.0) + g.weight * bw
        own = {obj.vertex_groups[g.group].name: g.weight for g in vv.groups}
        tot_own = sum(own.values()) or 1.0
        tot_skin = sum(skin.values()) or 1.0
        mix = {}
        for k_, w_ in own.items():
            mix[k_] = mix.get(k_, 0.0) + (1 - f) * w_ / tot_own
        for k_, w_ in skin.items():
            mix[k_] = mix.get(k_, 0.0) + f * w_ / tot_skin
        for gi in [g.group for g in vv.groups]:
            obj.vertex_groups[gi].remove([vv.index])
        for k_, w_ in mix.items():
            if w_ > 1e-3:
                (obj.vertex_groups.get(k_) or obj.vertex_groups.new(name=k_)).add([vv.index], w_, "REPLACE")


OUTFITS = (kimono, hakama, happi)


def build_all(body_obj, rig, v, unit, head_c, head_r):
    """Splits the body into parts and builds every outfit; returns (parts, outfits)."""
    body = Body(body_obj, rig, v, unit, head_c, head_r)
    parts, which = split_body(body)
    outfits = [make(body, which) for make in OUTFITS]
    tree = _bvh(body.obj)
    for o in outfits:  # worn over the whole body: never inside it, bending with it
        moved = push_out(body, o, tree=tree)
        follow_skin(body, o, keep_below=P[1] + 0.5, tree=tree, which=which)
        print(f"{o.name}: {moved} vertices pushed out of the body")
        ot = _bvh(o)
        from collections import Counter
        out_ = Counter()
        for vv, px_, part in zip(body.obj.data.vertices, body.px, [None] * len(body.px)):
            r, up, f = px_
            if not (14 < up < 22.5 and abs(r) < 6):
                continue
            co = body.obj.matrix_world @ vv.co
            loc, nrm, _i, d = ot.find_nearest(co)
            if loc is not None and (co - loc).dot(nrm) > 0 and d < 2 * body.u:
                out_[(round(r), round(up * 2) / 2)] += 1
        print("  skin outside:", sorted(out_.items())[:40])
    for o in outfits:
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        print(f"{o.name}: {tris} triangles")
    return parts, outfits


