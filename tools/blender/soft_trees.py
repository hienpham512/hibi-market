"""Painted-look trees (the owner, 8 Dec, with a painted reference: "make it like it, like Hay Day's decoration art";
D95, replacing D88's smooth puffs). Each tree:

  - a crown of soft leaf clumps: each clump a small lumpy body under a shell of painted leaf-cluster cards that always
    face the camera (tools/paint/leaf_cards.py), so the crown's edge is all leaf tips from every side;
  - the colour from the crown's vertex colours: sunny yellow-green on top of each clump, deep blue-green underneath,
    the whole crown lighter towards its top (the reference's light); the cards carry the leaf shapes in light greys;
  - a chunky trunk swept along a curve, twisting, flaring at its foot into roots that grip a mossy mound;
  - Japanese shapes: the pine's cloud-pruned pads (niwaki), the keyaki's broom crown, the willow's falling strands
    (by a ring of water), blossoms on the cherry and the plum, fruit on the persimmon and the mikan.

  blender -b --factory-startup --python tools/blender/soft_trees.py -- [ids]     # nothing: all

Writes the same files as before (assets/models/world/tree_*_a.glb, assets/models/tree_keyaki_a.glb,
assets/models/nature_willow_a.glb). Pivot at the base centre, metres, ground z = 0, front -Y in Blender.
Materials: "Card__<tex>__vcol__bill__plant" (leaf cards), "<Name>__vcol__plant" (crown bodies, the mound): see
src/world/toon/toon_materials.gd.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402
import market_kit as k  # noqa: E402

WORLD = os.path.abspath("assets/models/world")
MODELS = os.path.abspath("assets/models")
CARDS = os.path.abspath("assets/textures/cards")

BARK = (0.50, 0.36, 0.28)
BARK_DARK = (0.38, 0.27, 0.23)
PEBBLE = (0.74, 0.71, 0.66)

# Crown palettes, sRGB: (deep shade underneath, leaf, light, sun on top).
GREEN = ((0.08, 0.22, 0.17), (0.17, 0.40, 0.20), (0.36, 0.62, 0.20), (0.84, 0.90, 0.34))  # (D157: deeper; the yellow only on the lit tops)
DEEP_GREEN = ((0.10, 0.27, 0.27), (0.17, 0.42, 0.25), (0.37, 0.61, 0.28), (0.72, 0.85, 0.40))
PINE = ((0.12, 0.30, 0.30), (0.22, 0.46, 0.30), (0.42, 0.64, 0.32), (0.70, 0.84, 0.42))
SAKURA = ((0.80, 0.52, 0.64), (0.93, 0.64, 0.76), (0.99, 0.81, 0.87), (1.0, 0.95, 0.95))
PLUM = ((0.74, 0.40, 0.52), (0.90, 0.52, 0.64), (0.98, 0.74, 0.80), (1.0, 0.93, 0.92))
MAPLE = ((0.62, 0.22, 0.10), (0.94, 0.42, 0.12), (0.99, 0.62, 0.18), (1.0, 0.86, 0.36))
GINKGO = ((0.58, 0.44, 0.14), (0.92, 0.72, 0.22), (0.98, 0.86, 0.36), (1.0, 0.96, 0.62))
WILLOW = ((0.18, 0.34, 0.26), (0.43, 0.63, 0.32), (0.65, 0.80, 0.40), (0.88, 0.94, 0.56))
MOSS = ((0.26, 0.38, 0.20), (0.36, 0.52, 0.25), (0.47, 0.63, 0.30), (0.60, 0.73, 0.36))
SOIL = ((0.40, 0.29, 0.22), (0.50, 0.37, 0.27), (0.56, 0.42, 0.31), (0.62, 0.48, 0.35))
POND = ((0.18, 0.46, 0.48), (0.30, 0.62, 0.60), (0.48, 0.76, 0.70), (0.70, 0.88, 0.80))


def ramp(pal, v):
    v = max(0.0, min(1.0, v))
    stops = (0.0, 0.38, 0.72, 1.0)
    for i in range(3):
        if v <= stops[i + 1]:
            t = (v - stops[i]) / (stops[i + 1] - stops[i])
            t = t * t * (3 - 2 * t)
            return tuple(pal[i][j] * (1 - t) + pal[i + 1][j] * t for j in range(3))
    return pal[3]


# --- materials and colours ----------------------------------------------------------------------------------------------

def leaf_card_mat(tex):
    name = f"Card__{tex}__vcol__bill__plant__noshadow"  # (the bodies cast the crown's shadow: card shadows streaked)
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(CARDS, tex + ".png"))
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 1.0
    return m


def vcol_mat(name):
    return k.mat(name + "__vcol__plant", (1.0, 1.0, 1.0))


def paint(obj, colour_of):
    """Vertex colours (sRGB) from colour_of(world position, world normal) per face corner."""
    me = obj.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    mw = obj.matrix_world
    nm = mw.to_3x3()
    normals = [Vector(n.vector) for n in me.corner_normals]
    for li, loop in enumerate(me.loops):
        p = mw @ me.vertices[loop.vertex_index].co
        n = (nm @ normals[li]).normalized()
        c = colour_of(p, n)
        attr.data[li].color_srgb = (c[0], c[1], c[2], 1.0)
    me.color_attributes.active_color = attr


def _new(name):
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def billboard_mesh(name, cards, mat, colour_of):
    """Camera-facing cards: each (centre, half width, half height, roll, normal). A tiny quad at its centre (both
    windings), the corners' offsets in the second UV map (the shader turns them to the camera), normals as given."""
    obj = _new(name)
    me = obj.data
    verts, faces, uv0, uv1, normals, centres = [], [], [], [], [], []
    for (pos, hw, hh, roll, nrm) in cards:
        cr, sr = math.cos(roll), math.sin(roll)
        for wind in (0, 1):
            base = len(verts)
            for (sx, sy) in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
                ox, oy = sx * hw * cr - sy * hh * sr, sx * hw * sr + sy * hh * cr
                verts.append(tuple(pos + Vector((ox, 0, oy)) * 0.01))
                uv0.append(((sx + 1) / 2, (sy + 1) / 2))
                uv1.append((ox, 1.0 - oy))  # (glTF flips V: Godot then reads UV2.y = oy)
                normals.append(nrm)
                centres.append(pos)
            idx = [base, base + 1, base + 2, base + 3]
            faces.append(idx if wind == 0 else list(reversed(idx)))
    me.from_pydata(verts, [], faces)
    l0, l1 = me.uv_layers.new(name="UVMap"), me.uv_layers.new(name="Offsets")
    ln = []
    for poly in me.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            l0.data[li].uv, l1.data[li].uv = uv0[vi], uv1[vi]
            ln.append(normals[vi])
    me.normals_split_custom_set(ln)
    me.materials.append(mat)
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for li, loop in enumerate(me.loops):
        vi = loop.vertex_index
        col = colour_of(centres[vi], normals[vi])
        attr.data[li].color_srgb = (col[0], col[1], col[2], 1.0)
    me.color_attributes.active_color = attr
    return obj


# --- the crown --------------------------------------------------------------------------------------------------------

class Crown:
    """Clumps (centre, radii) and their cards, coloured by one palette over the whole crown's height."""

    def __init__(self, pal, tex="leafclump_a", card=1.0, density=1.0, light_from_top=0.35, bodies=True, body_dark=0.38):
        self.pal, self.tex, self.card, self.density, self.top, self.bodies = pal, tex, card, density, light_from_top, bodies
        self.body_dark = body_dark
        self.clumps = []

    def add(self, centre, radii, flat_bottom=0.75, up=0.0):
        self.clumps.append((Vector(centre), Vector(radii) * 0.94, flat_bottom, up))  # (D142: clumps apart, gaps show the limbs)
        return self

    def value(self, p, n, zmin, zmax, jitter):
        h = (p.z - zmin) / max(0.01, zmax - zmin)
        # (D142, the owner's tree reference: each clump lit hard from the sun's side, a sunny yellow-green cap and a
        # clear darker green shade, nearly two tones with a soft edge between)
        sun = Vector((-0.45, -0.55, 0.7)).normalized()
        lit = max(0.0, min(1.0, n.dot(sun) * 0.9 + 0.42))
        lit = lit * 0.25 + 0.75 * (lit * lit * (3 - 2 * lit)) ** 1.6
        cel = max(0.0, min(1.0, (lit - 0.38) / 0.3))
        side = 0.22 + 0.78 * cel
        return (1 - self.top) * side + self.top * h + jitter

    def build(self, name, rnd):
        zmin = min(c.z - r.z for c, r, _, _ in self.clumps)
        zmax = max(c.z + r.z for c, r, _, _ in self.clumps)
        body_mat = vcol_mat(name + "Body")
        card_mat = leaf_card_mat(self.tex)
        if TRUNK:
            self._limbs(rnd)
            self._fan(rnd)
        self._split(rnd)  # (D157: each big clump a cluster of smaller ones, after the limbs grew into the big ones)
        for i, (c, r, flat, up) in enumerate(self.clumps):
            jitter = rnd.uniform(-0.06, 0.06)
            if self.bodies:
                self._body(f"{name}Body{i}", c, r, flat, body_mat, rnd, zmin, zmax, jitter)
            self._cards(f"{name}Cards{i}", c, r, flat, up, card_mat, rnd, zmin, zmax, jitter)

    def _fan(self, rnd):
        """D160, the owner's autumn tree reference: a fan of branches spreading from the trunk's top, out and up to the
        crown's underside, each forking in two at its end, so the wood shows under the leaves."""
        pts, radii, bark = TRUNK["pts"], TRUNK["radii"], TRUNK["bark"]
        if len(pts) < 3 or self.tex == "needleclump_a":
            return  # (a pine's tiers hold their own limbs)
        top, j = pts[-1], len(pts) - 2
        base = pts[j]
        cx = sum(c.x for c, _, _, _ in self.clumps) / len(self.clumps)
        cy = sum(c.y for c, _, _, _ in self.clumps) / len(self.clumps)
        spread = max(max(abs(c.x - cx) + r.x, abs(c.y - cy) + r.y) for c, r, _, _ in self.clumps)
        bottom = min(c.z - r.z * 0.6 for c, r, _, _ in self.clumps)
        n = 6 if spread > 1.0 else 5
        r0 = max(0.03, radii[j] * 0.42)
        for k in range(n):
            a = k * math.tau / n + rnd.uniform(-0.3, 0.3)
            reach = spread * rnd.uniform(0.48, 0.65)
            start = base.lerp(top, rnd.uniform(0.2, 0.8))
            end = Vector((cx + math.cos(a) * reach, cy + math.sin(a) * reach, max(start.z + 0.25, bottom + rnd.uniform(0.15, 0.4))))
            mid = start.lerp(end, 0.45) + Vector((0, 0, 0.18))
            tube(f"Fan{k}", [tuple(start), tuple(mid), tuple(end)], [r0, r0 * 0.72, r0 * 0.45], bark, ring=5, per=2, seed=k + 20)
            for f in (-1, 1):  # (it forks in two)
                fa = a + f * rnd.uniform(0.35, 0.6)
                tip = end + Vector((math.cos(fa) * reach * 0.22, math.sin(fa) * reach * 0.22, rnd.uniform(0.15, 0.35)))
                tube(f"Fork{k}_{f}", [tuple(end), tuple(end.lerp(tip, 0.5) + Vector((0, 0, 0.05))), tuple(tip)], [r0 * 0.45, r0 * 0.32, 0.014], bark, ring=4, per=2, seed=k)

    def _split(self, rnd):
        """D157, the owner's tree reference: a crown is a cluster of many small rounded clumps with little gaps (the
        branches showing between), not a few big ones. Each big clump becomes a smaller centre and three or four
        satellites round its upper half."""
        out = []
        for (c, r, flat, up) in self.clumps:
            if min(r.x, r.y) < 0.42:
                out.append((c, r, flat, up))
                continue
            out.append((c, r * 0.6, flat, up))
            n = 4 if min(r.x, r.y) > 0.65 else 3
            for q in range(n):
                a = q * math.tau / n + rnd.uniform(-0.4, 0.4)
                el = rnd.uniform(-0.15, 0.55)
                off = Vector((math.cos(a) * math.cos(el) * r.x, math.sin(a) * math.cos(el) * r.y, math.sin(el) * r.z)) * 0.7
                out.append((c + off, r * rnd.uniform(0.5, 0.58), flat, up))
        self.clumps = out

    def _limbs(self, rnd):
        """D126 (the owner: "the leaves need a link to the branches; it looks separate"): every clump is held by a limb
        grown from the trunk (from the trunk point just under it), bending up into the clump, and the limb's end
        splits into twigs that reach out under the leaves to the clump's edge, so the leaves sit on wood."""
        pts, radii, bark = TRUNK["pts"], TRUNK["radii"], TRUNK["bark"]
        top = pts[-1]
        for i, (c, r, flat, up) in enumerate(self.clumps):
            if (Vector((c.x, c.y)) - Vector((top.x, top.y))).length < 0.25 and c.z - top.z < r.z:
                continue  # (sitting right on the trunk's top: the trunk holds it)
            want = c.z - r.z * 0.9
            j = max(1, min(len(pts) - 1, min(range(len(pts)), key=lambda n: abs(pts[n].z - want))))
            start = pts[j] + (pts[j - 1] - pts[j]) * 0.25
            r0 = max(0.035, radii[j] * 0.55)
            end = c - Vector((0, 0, r.z * 0.25))
            mid = start.lerp(end, 0.5) + Vector((0, 0, 0.12)) + Vector((rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), 0))
            tube(f"Limb{i}", [tuple(start), tuple(mid), tuple(end)], [r0, r0 * 0.7, r0 * 0.45], bark, ring=7, per=3, seed=i)
            for t in range(2):  # (D160: two twigs; the fan's forks do the rest)
                a = rnd.uniform(0, 2 * math.pi)
                tip = c + Vector((math.cos(a) * r.x * 0.85, math.sin(a) * r.y * 0.85, -r.z * rnd.uniform(0.1, 0.45)))
                bend = end.lerp(tip, 0.5) + Vector((0, 0, 0.06))
                tube(f"Twig{i}_{t}", [tuple(end), tuple(bend), tuple(tip)], [r0 * 0.4, r0 * 0.28, 0.012], bark, ring=4, per=2, seed=t)

    def _body(self, name, c, r, flat, mat, rnd, zmin, zmax, jitter):
        obj = _new(name)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2 if min(r.x, r.y) > 0.5 else 1, radius=1.0)  # (small clumps: a lighter core, D157)
        seed = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), rnd.uniform(0, 50)))
        for v in bm.verts:
            d = v.co.normalized()
            q = d * (1.0 + 0.14 * noise.noise(d * 2.2 + seed)) * 0.74
            if q.z < 0:
                q.z *= flat
            v.co = Vector((q.x * r.x, q.y * r.y, q.z * r.z))
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(obj.data)
        bm.free()
        obj.location = c
        obj.data.materials.append(mat)
        bpy.context.view_layer.update()
        paint(obj, lambda p, n: ramp(self.pal, self.value(p, n, zmin, zmax, jitter) - self.body_dark))

    def _cards(self, name, c, r, flat, up, mat, rnd, zmin, zmax, jitter):
        """Leaf cards over the clump: a Fibonacci spread (thinner underneath), normals out from the clump."""
        area = (r.x * r.y + r.y * r.z + r.x * r.z) / 3.0
        n_cards = max(7, int(19 * area * self.density * LEAFY))  # (D159, the owner: "more leaf")
        golden = math.pi * (3 - math.sqrt(5))
        cards = []
        for j in range(n_cards):
            z = 1 - 2 * (j + 0.5) / n_cards
            if z < -0.75 and rnd.random() < 0.6:
                continue
            rad = math.sqrt(max(0.0, 1 - z * z))
            th = golden * j + rnd.uniform(-0.2, 0.2)
            d = Vector((math.cos(th) * rad, math.sin(th) * rad, z))
            q = Vector((d.x * r.x, d.y * r.y, d.z * r.z * (flat if d.z < 0 else 1.0))) * rnd.uniform(0.78, 0.92)
            hs = self.card * min(r.x, r.y) * rnd.uniform(0.78, 0.92) * 1.12
            cards.append((c + q, hs * rnd.choice((-1, 1)), hs, rnd.uniform(-math.pi, math.pi), (d + Vector((0, 0, up + 0.15))).normalized()))
        def colour_of(p, n):  # (D157: each leaf card its own little brightness: the lit side sparkles, like the reference)
            speck = ((hash((round(p.x, 2), round(p.y, 2), round(p.z, 2))) % 1000) / 1000.0 - 0.5) * 0.36  # (D160: a mix of the palette's colours, leaf by leaf)
            return ramp(self.pal, self.value(p, n, zmin, zmax, jitter) + speck)
        billboard_mesh(name, cards, mat, colour_of)


# --- the trunk --------------------------------------------------------------------------------------------------------

def _spline(pts, per=6):
    """Catmull-Rom through the points."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for s in range(per):
            t = s / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


def tube(name, pts, radii, mat, ring=10, flare=0.0, lobes=5, twist=1.6, per=6, seed=0.0):
    """A limb swept along a smooth curve: its radius from `radii` (one per point), a gentle twist of bulges along it,
    and at its foot (flare > 0) root lobes that spread onto the ground."""
    path = _spline(pts, per)
    rs = []
    for i in range(len(path)):
        t = i / (len(path) - 1) * (len(radii) - 1)
        a = int(min(t, len(radii) - 2))
        f = t - a
        rs.append(radii[a] * (1 - f) + radii[a + 1] * f)
    obj = _new(name)
    bm = bmesh.new()
    rings = []
    normal = Vector((1, 0, 0))
    for i, p in enumerate(path):
        tan = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        normal = normal - tan * normal.dot(tan)
        if normal.length < 0.3:
            normal = tan.orthogonal()
        normal.normalize()
        bi = tan.cross(normal)
        row = []
        for j in range(ring):
            a = 2 * math.pi * j / ring
            r = rs[i] * (1 + 0.08 * math.sin(3 * a + twist * i / per + seed))
            if flare > 0:
                lobe = (0.5 + 0.5 * math.cos(lobes * a + seed)) ** 2
                r *= 1 + flare * math.exp(-max(p.z, 0) / 0.22) * (0.35 + 0.65 * lobe)
            v = p + normal * math.cos(a) * r + bi * math.sin(a) * r
            if flare > 0 and i == 0:
                v.z = -0.05
            row.append(bm.verts.new(v))
        rings.append(row)
    for a_row, b_row in zip(rings, rings[1:]):
        for j in range(ring):
            bm.faces.new([a_row[j], a_row[(j + 1) % ring], b_row[(j + 1) % ring], b_row[j]])
    bm.faces.new(rings[-1])
    for f in bm.faces:
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(mat)
    return obj


CANOPY = 2.0  # (D163, the owner: "all the trees with a canopy twice the size")
LEAF_SCALE = 1.5  # (bigger leaves and more of them, so the bigger crowns stay full)
TRUNK_SCALE = 1.3  # (a stouter trunk to carry them)
LEAFY = 1.0  # (D159 more leaf cards a clump; D160 fewer again: the leaves on them are big now)
TRUNK = {}  # (the last trunk built: its points, radii and bark, so the crown can grow its limbs from it: D126)


def trunk(pts, radii, bark, rnd, roots=5, flare=0.9):
    radii = [r * TRUNK_SCALE for r in radii]
    TRUNK.clear()
    TRUNK.update({"pts": [Vector(p) for p in pts], "radii": list(radii), "bark": bark})
    tube("Trunk", pts, radii, bark, ring=12, flare=flare, lobes=roots, seed=rnd.uniform(0, 6))
    for i in range(roots):  # (roots gripping the mound: short tapering limbs out from the foot, into the moss)
        a = i * 2 * math.pi / roots + rnd.uniform(-0.25, 0.25)
        r0 = radii[0]
        b = a + rnd.uniform(-0.3, 0.3)
        tube("Root", [(math.cos(a) * r0 * 0.7, math.sin(a) * r0 * 0.7, 0.24), (math.cos(a) * r0 * 1.7, math.sin(a) * r0 * 1.7, 0.14),
                      (math.cos(b) * r0 * 2.8, math.sin(b) * r0 * 2.8, 0.02)], [r0 * 0.38, r0 * 0.24, r0 * 0.08], bark, ring=7, per=4)
    return [Vector(p) for p in pts]


def branch(pts, r0, r1, bark):
    return tube("Branch", pts, [r0, (r0 + r1) / 2, r1] if len(pts) == 3 else [r0, r1], bark, ring=8, per=4)


# --- the foot ---------------------------------------------------------------------------------------------------------

def mound_height(rr, radius):
    t = min(1.0, rr / radius)
    return 0.17 * (1 - t ** 2.2) + 0.02 - 0.06 * t ** 6


def foot(rnd, radius=1.0, water=False, flowers=None, ferns=2, soil=False):
    """A soft mossy mound (the reference's island), its rim darker; grass tufts and ferns; a pebble; for the willow a
    ring of still water round it."""
    obj = _new("Mound")
    bm = bmesh.new()
    rings, seg = 7, 36
    seed = Vector((rnd.uniform(0, 9), rnd.uniform(0, 9), 0))
    centre = bm.verts.new((0, 0, mound_height(0, radius)))
    prev = None
    for i in range(1, rings + 1):
        t = i / rings
        row = []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            wob = 1 + 0.06 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 0)) + seed)
            rr = radius * t * wob
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, mound_height(radius * t, radius))))
        if prev is None:
            for j in range(seg):
                bm.faces.new([centre, row[j], row[(j + 1) % seg]])
        else:
            for j in range(seg):
                bm.faces.new([prev[j], row[j], row[(j + 1) % seg], prev[(j + 1) % seg]])
        prev = row
    for f in bm.faces:
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(vcol_mat("FootSoil" if soil else "FootMoss"))
    bpy.context.view_layer.update()
    pal = SOIL if soil else MOSS
    paint(obj, lambda p, n: ramp(pal, 0.85 - 0.75 * (math.hypot(p.x, p.y) / radius) ** 2 + 0.08 * noise.noise(p * 3)))
    if water:  # (a ring of still water just under the mound's rim, like the reference's island)
        w = _new("Water")
        bm = bmesh.new()
        inner, outer = [], []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            wob = 1 + 0.05 * math.sin(3 * a + 1)
            inner.append(bm.verts.new((math.cos(a) * radius * 0.92, math.sin(a) * radius * 0.92, 0.035)))
            outer.append(bm.verts.new((math.cos(a) * radius * 1.32 * wob, math.sin(a) * radius * 1.32 * wob, 0.035)))
        for j in range(seg):
            bm.faces.new([inner[j], outer[j], outer[(j + 1) % seg], inner[(j + 1) % seg]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(w.data)
        bm.free()
        w.data.materials.append(vcol_mat("PondWater"))
        bpy.context.view_layer.update()
        paint(w, lambda p, n: ramp(POND, 1.0 - (math.hypot(p.x, p.y) - radius * 0.92) / (radius * 0.45)))
    for i in range(rnd.randint(4, 6)):  # (grass tufts round the rim)
        a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.55, radius * 0.92)
        k.crossed_card("Tuft", "grass_tuft", (0.36, 0.3), (math.cos(a) * r, math.sin(a) * r, mound_height(r, radius) - 0.02), yaw=rnd.uniform(0, 3))
    for i in range(ferns):  # (ferns, like the reference's)
        a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.5, radius * 0.8)
        k.crossed_card("Fern", "fern_a", (0.55, 0.45), (math.cos(a) * r, math.sin(a) * r, mound_height(r, radius) - 0.02), yaw=rnd.uniform(0, 3))
    a, r = rnd.uniform(0, 2 * math.pi), radius * 0.8
    k.blob("Pebble", (0.17, 0.13, 0.09), (math.cos(a) * r, math.sin(a) * r, mound_height(r, radius)), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    if flowers:
        fm = k.mat("FootFlower", flowers)
        for i in range(6):
            a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.4, radius * 0.9)
            k.blob("Flower", (0.07, 0.07, 0.04), (math.cos(a) * r, math.sin(a) * r, mound_height(r, radius) + 0.01), fm, subdiv=1)


def fallen(rnd, colour, n, radius, size=(0.09, 0.07, 0.02)):
    m = k.mat("Fallen", colour)
    for i in range(n):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.3, 0.92) * radius
        k.blob("Fallen", size, (math.cos(a) * r, math.sin(a) * r, mound_height(r, radius) + 0.005), m, rot=(0, 0, a), subdiv=1)


def fruits(crown, mat, rnd, n, size=0.14, calyx=None):
    """Round fruit hung on the clumps' sides and fronts (persimmon, mikan)."""
    for i in range(n):
        c, r, _, _ = crown.clumps[i % len(crown.clumps)]
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(-0.45, 0.35)
        q = c + Vector((math.cos(a) * math.cos(el) * r.x, math.sin(a) * math.cos(el) * r.y, math.sin(el) * r.z)) * 1.45
        k.blob("Fruit", (size, size, size * 0.88), tuple(q), mat, subdiv=2)
        if calyx is not None:
            k.cyl("Calyx", size * 0.35, 0.025, (q.x, q.y, q.z + size * 0.45), calyx, verts=5)


def finish(name, folder):
    """Join each material's parts (fewer draw calls), then hand the file name back."""
    by_mat = {}
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o.data.materials:
            by_mat.setdefault(o.data.materials[0].name, []).append(o)
    for objs in by_mat.values():
        if len(objs) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.convert(target="MESH")  # (modifiers applied before joining)
        bpy.ops.object.join()
    return name, folder


# --- the trees --------------------------------------------------------------------------------------------------------

def orchard_plot_a():
    """An orchard plot: a round soft mound of dark soil in a ring of stones (D89)."""
    k.reset()
    rnd = random.Random(211)
    foot(rnd, 0.92, soil=True, ferns=0)
    for i in range(12):
        a = i * 2 * math.pi / 12 + rnd.uniform(-0.08, 0.08)
        k.blob("Ring", (0.2, 0.15, 0.11), (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.04), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    return finish("orchard_plot_a", WORLD)


# --- D161/D162: trees modelled branch by branch and leaf by leaf ----------------------------------------------------
# (D161 the owner: "a tree with the most detail, realistic" — the test maple; D162 "look so much better, do the same
# for other trees". Each tree: a trunk, limbs, side branches and twigs as tubes; single painted leaves (or blossom
# clusters, needle tufts) along the twigs, each turned its own way, coloured by where it sits in the crown.)

def real_leaf_mat(atlas="leafatlas_a"):
    name = f"Card__{atlas}__vcol__plant"  # (fixed leaves, cut out, both sides, swaying; they cast dappled shade)
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(CARDS, atlas + ".png"))
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 1.0
    return m


def _grow(pts_out, start, direction, length, r0, depth, rnd, twigs, sub=(3, 4), spread=(0.7, 1.1), rise=0.25):
    """One branch: a gently curving limb from `start` along `direction`, its side branches (depth > 0) along it, and
    at the last depth its twigs handed to `twigs` (where leaves grow)."""
    d = direction.normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 0.01:
        side = Vector((1, 0, 0))
    side.normalize()
    bend = Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 0.18))
    p1 = start + d * length * 0.5 + bend * length * 0.3
    p2 = start + (d + bend * 0.6).normalized() * length
    pts_out.append(([tuple(start), tuple(p1), tuple(p2)], [r0, r0 * 0.7, r0 * 0.42], depth))
    if depth == 0:
        twigs.append((start, p1, p2))
        return
    n = rnd.randint(*sub)
    for i in range(n):
        t = 0.35 + 0.55 * i / max(1, n - 1) + rnd.uniform(-0.05, 0.05)
        at = start.lerp(p1, min(1, t * 2)) if t < 0.5 else p1.lerp(p2, (t - 0.5) * 2)
        a = rnd.uniform(0, 2 * math.pi)
        out = (d + (side * math.cos(a) + d.cross(side) * math.sin(a)) * rnd.uniform(*spread) + Vector((0, 0, rise))).normalized()
        _grow(pts_out, at, out, length * rnd.uniform(0.45, 0.6), r0 * 0.55, depth - 1, rnd, twigs, sub, spread, rise)
    _grow(pts_out, p2, (p2 - p1).normalized() + Vector((0, 0, 0.2)), length * 0.45, r0 * 0.45, depth - 1, rnd, twigs, sub, spread, rise)


def real_branches(rnd, base, limbs, reach, tilt=(0.6, 0.9), sub=(3, 4), leader=True, r0=None, spread=(0.7, 1.1), rise=0.25):
    """Limbs from the trunk's top (`limbs` round it, `tilt` from upright), side branches, twigs. Returns the twigs."""
    branches, twigs = [], []
    reach *= CANOPY
    r0 = (r0 * TRUNK_SCALE if r0 else None) or TRUNK["radii"][-1] * 0.8
    for i in range(limbs):
        a = i * math.tau / limbs + rnd.uniform(-0.25, 0.25)
        tl = rnd.uniform(*tilt)
        d = Vector((math.cos(a) * math.sin(tl), math.sin(a) * math.sin(tl), math.cos(tl)))
        start = base + Vector((0, 0, rnd.uniform(-0.35, 0.0)))
        _grow(branches, start, d, reach * rnd.uniform(0.9, 1.0), r0, 2, rnd, twigs, sub, spread, rise)
    if leader:
        _grow(branches, base, Vector((0.05, 0, 1)), reach * 0.8, r0, 2, rnd, twigs, sub, spread, rise)
    tubes(branches)
    return twigs


def tubes(branches):
    bark = TRUNK["bark"]
    for j, (pts, radii, depth) in enumerate(branches):
        tube(f"RBranch{j}", pts, radii, bark, ring=(3, 4, 6)[depth], per=2 if depth < 2 else 3, seed=j)


def crown_frame(twigs):
    tips = [t[2] for t in twigs]
    centre = sum(tips, Vector()) / len(tips)
    return centre, max((p - centre).length for p in tips)


def leaves(name, twigs, pal, rnd, per_twig, leaf, atlas="leafatlas_a", cells=(0, 0, 1, 1, 2, 3), droop=0.25, frame=None,
           lift=0.0, shade=1.0, along=(0.25, 1.0)):
    """Single leaves along the twigs: each a quad folded along its midrib (6 verts, 4 triangles) mapped to one cell
    of the 2x2 atlas, turned its own way, tips hanging by `droop` (negative: pointing up). Coloured by where it sits:
    the sunny outer upper side light, deep inside dark, plus its own shift along the palette."""
    centre, size = frame or crown_frame(twigs)
    sun = Vector((-0.45, -0.55, 0.7)).normalized()
    verts, faces, uvs, cols = [], [], [], []
    leaf *= LEAF_SCALE
    per_twig = int(round(per_twig * 1.5))
    for (s0, s1, s2) in twigs:
        for q in range(per_twig):
            t = rnd.uniform(*along)
            at = s0.lerp(s1, t * 2) if t < 0.5 else s1.lerp(s2, (t - 0.5) * 2)
            at = at + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * leaf * 0.35
            out = at - centre
            out = out.normalized() if out.length > 0.01 else Vector((0, 0, 1))
            dirv = (out * 0.6 + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 0.4)))).normalized()
            dirv.z -= droop
            dirv.normalize()
            w = dirv.cross(Vector((0, 0, 1)))
            if w.length < 0.05:
                w = Vector((1, 0, 0))
            w.normalize()
            roll = rnd.uniform(-0.7, 0.7)
            nrm = w.cross(dirv).normalized()
            w = (w * math.cos(roll) + nrm * math.sin(roll)).normalized()
            nrm = w.cross(dirv).normalized()
            if nrm.z < 0:
                nrm = -nrm
            L = leaf * rnd.uniform(0.8, 1.2)
            hw = L * 0.5
            fold = nrm * L * 0.1  # (the midrib raised: the leaf cupped)
            tipv = dirv * L - nrm * L * 0.08
            b0, b2 = at - w * hw - fold * 0.3, at + w * hw - fold * 0.3
            b1 = at + fold * 0.2
            t0, t2 = at + tipv - w * hw - fold * 0.3, at + tipv + w * hw - fold * 0.3
            t1 = at + tipv + fold * 0.2
            cell = rnd.choice(cells)
            u0, v0 = (cell % 2) * 0.5, 0.5 - (cell // 2) * 0.5
            b = len(verts)
            verts += [tuple(b0), tuple(b1), tuple(b2), tuple(t0), tuple(t1), tuple(t2)]
            uvs += [(u0, v0), (u0 + 0.25, v0), (u0 + 0.5, v0), (u0, v0 + 0.5), (u0 + 0.25, v0 + 0.5), (u0 + 0.5, v0 + 0.5)]
            faces += [(b, b + 1, b + 4), (b, b + 4, b + 3), (b + 1, b + 2, b + 5), (b + 1, b + 5, b + 4)]
            rel = (at - centre) / max(0.01, size)
            lit = max(0.0, min(1.0, rel.normalized().dot(sun) * 0.5 + 0.5)) if rel.length > 0.01 else 0.5
            depth = max(0.0, min(1.0, rel.length))  # (0 deep inside .. 1 at the edge)
            v = 0.1 + 0.62 * lit * (0.3 + 0.7 * depth) + 0.3 * depth ** 1.5 + 0.12 * max(0.0, rel.z) + lift
            v = v * shade + (1 - shade) * 0.6 + rnd.uniform(-0.28, 0.28) * shade
            cols += [ramp(pal, v)] * 6
    obj = _new(name)
    me = obj.data
    me.from_pydata(verts, [], faces)
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for li, loop in enumerate(me.loops):
        c = cols[loop.vertex_index]
        attr.data[li].color_srgb = (c[0], c[1], c[2], 1.0)
    me.color_attributes.active_color = attr
    me.materials.append(real_leaf_mat(atlas))
    print(name, len(verts) // 6, "leaves,", len(faces), "triangles;", len(twigs), "twigs")


def real_fruits(twigs, mat, rnd, n, size=0.14, calyx=None):
    """Fruit hung under the outer twig tips (named Fruit*: shown when the tree bears)."""
    centre, _ = crown_frame(twigs)
    tips = sorted((t[2] for t in twigs), key=lambda p: -((p - centre).length + 0.3 * (p.z - centre.z)))
    pick = rnd.sample(tips[: max(n, len(tips) // 2)], min(n, len(tips)))
    size *= 1.6  # (D164: fruit sized to the doubled crowns)
    push = 0.62 * 0.21 * LEAF_SCALE  # (D164: out past the leaves round the tip, so the fruit shows on the crown)
    for p in pick:
        out = (p - centre)
        out.z *= 0.5
        out = out.normalized() if out.length > 0.01 else Vector((1, 0, 0))
        q = p + out * (push + size * 0.5) - Vector((0, 0, size * 0.4))
        k.blob("Fruit", (size, size, size * 0.88), tuple(q), mat, subdiv=2)
        if calyx is not None:
            k.cyl("Calyx", size * 0.35, 0.025, (q.x, q.y, q.z + size * 0.45), calyx, verts=5)


MAPLE_REAL = ((0.42, 0.08, 0.14), (0.84, 0.26, 0.34), (0.97, 0.50, 0.16), (1.0, 0.82, 0.30))  # (crimson, pink-red, orange, yellow: the reference)


def tree_maple_a():
    """A momiji in autumn (D161, the owner's autumn tree reference): seven limbs and a leader, single toothed and
    three-pointed leaves mixing crimson, pink-red, orange and yellow; leaves fallen on the moss."""
    k.reset()
    rnd = random.Random(303)
    foot(rnd, 1.1)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.06, 0, 0.6), (-0.02, 0.03, 1.15), (0.03, 0, 1.55)], [0.2, 0.15, 0.13, 0.11], bark, rnd)
    tw = real_branches(rnd, Vector((0.03, 0, 1.5)), limbs=7, reach=1.15)
    leaves("MapleLeaves", tw, MAPLE_REAL, rnd, 26, 0.22)
    fallen(rnd, (0.90, 0.36, 0.24), 12, 1.1)
    return finish("tree_maple_a", WORLD)


def tree_sakura_a():
    """A cherry in bloom: a dark twisting trunk opening into wide low arms, clusters of pale pink blossom."""
    k.reset()
    rnd = random.Random(201)
    foot(rnd, 1.15, flowers=(0.98, 0.80, 0.86))
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.18, 0.02, 0.7), (0.0, 0.05, 1.25), (0.1, 0, 1.5)], [0.25, 0.18, 0.15, 0.12], bark, rnd)
    tw = real_branches(rnd, Vector((0.1, 0, 1.45)), limbs=7, reach=1.25, tilt=(0.65, 1.05), rise=0.15)
    leaves("Blossom", tw, SAKURA, rnd, 20, 0.22, "leafatlas_blossom", (0, 0, 1, 1, 2, 3), droop=0.0, shade=0.8)
    fallen(rnd, (0.98, 0.82, 0.88), 10, 1.15, (0.06, 0.06, 0.015))
    return finish("tree_sakura_a", WORLD)


def tree_plum_a():
    """An ume in bloom: a low gnarled trunk with crooked arms, small bunches of pink blossom along bare twigs."""
    k.reset()
    rnd = random.Random(206)
    foot(rnd, 0.95, flowers=(1.0, 0.92, 0.94))
    bark = k.mat("BarkDark", (0.36, 0.27, 0.24), grain=True)
    trunk([(0, 0, 0), (0.25, 0, 0.5), (0.0, 0.08, 0.95), (0.18, 0, 1.2)], [0.19, 0.14, 0.11, 0.09], bark, rnd)
    tw = real_branches(rnd, Vector((0.18, 0, 1.15)), limbs=6, reach=1.0, tilt=(0.7, 1.1), spread=(0.9, 1.4), rise=0.1)
    leaves("Plum", tw, PLUM, rnd, 13, 0.18, "leafatlas_blossom", (0, 1, 2, 3, 3), droop=0.0, shade=0.8)
    return finish("tree_plum_a", WORLD)


def tree_persimmon_a():
    """A kaki tree in autumn: a round leafy crown of deep green going gold, hung with orange fruit."""
    k.reset()
    rnd = random.Random(204)
    foot(rnd, 1.0)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.08, 0.02, 0.65), (-0.03, 0, 1.15), (0.03, 0, 1.45)], [0.22, 0.17, 0.14, 0.11], bark, rnd)
    tw = real_branches(rnd, Vector((0.03, 0, 1.4)), limbs=6, reach=1.05)
    leaves("Leaf", tw, GREEN, rnd, 20, 0.21, cells=(0, 0, 1, 2, 2))
    real_fruits(tw, k.mat("Persimmon", (0.98, 0.55, 0.20)), rnd, 36, 0.17, k.mat("Calyx", (0.36, 0.44, 0.22)))
    return finish("tree_persimmon_a", WORLD)


def tree_ginkgo_a():
    """An icho in autumn gold: a tall straight trunk, upswept limbs, a crown taller than wide of golden fans."""
    k.reset()
    rnd = random.Random(205)
    foot(rnd, 1.0)
    bark = k.mat("Bark", (0.56, 0.46, 0.38), grain=True)
    trunk([(0, 0, 0), (0.05, 0, 1.0), (0, 0.03, 1.9), (0.02, 0, 2.5)], [0.22, 0.16, 0.13, 0.1], bark, rnd)
    tw = real_branches(rnd, Vector((0.02, 0, 1.2)), limbs=6, reach=1.0, tilt=(0.45, 0.75))
    tw += real_branches(rnd, Vector((0.02, 0, 2.3)), limbs=4, reach=0.9, tilt=(0.3, 0.6), leader=True)
    leaves("Ginkgo", tw, GINKGO, rnd, 15, 0.21, "leafatlas_ginkgo", (0, 0, 1, 2, 3))
    fallen(rnd, (0.98, 0.80, 0.30), 12, 1.0, (0.08, 0.08, 0.02))
    return finish("tree_ginkgo_a", WORLD)


def tree_small_round_a():
    """A small round tree in a bed of dark soil ringed with stones (a garden's young tree)."""
    k.reset()
    rnd = random.Random(207)
    foot(rnd, 0.78, soil=True, ferns=0)
    for i in range(11):
        a = i * 2 * math.pi / 11
        k.blob("Ring", (0.14, 0.11, 0.08), (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.06), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.04, 0, 0.7), (0, 0, 1.1)], [0.13, 0.1, 0.08], bark, rnd, roots=4, flare=0.7)
    tw = real_branches(rnd, Vector((0, 0, 1.05)), limbs=5, reach=0.75, sub=(3, 3))
    leaves("Leaf", tw, GREEN, rnd, 22, 0.17, cells=(0, 1, 1, 2))
    return finish("tree_small_round_a", WORLD)


def tree_keyaki_a():
    """A keyaki (zelkova): a short trunk opening into many upright limbs, a wide broom-shaped crown of fine leaves."""
    k.reset()
    rnd = random.Random(208)
    foot(rnd, 1.15)
    bark = k.mat("Bark", (0.58, 0.48, 0.40), grain=True)
    trunk([(0, 0, 0), (0.05, 0, 0.5), (0, 0, 0.95)], [0.26, 0.22, 0.19], bark, rnd)
    tw = real_branches(rnd, Vector((0, 0, 0.9)), limbs=8, reach=1.55, tilt=(0.5, 0.8), r0=0.1)
    leaves("Leaf", tw, GREEN, rnd, 18, 0.2, cells=(1, 1, 0, 2))
    return finish("tree_keyaki_a", MODELS)


def tree_mikan_a():
    """A mikan (satsuma) tree: low and round, dense dark glossy leaves hung with little orange fruit."""
    k.reset()
    rnd = random.Random(210)
    foot(rnd, 0.95)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.06, 0, 0.5), (0, 0, 0.85)], [0.16, 0.12, 0.09], bark, rnd, roots=4, flare=0.8)
    tw = real_branches(rnd, Vector((0, 0, 0.8)), limbs=6, reach=0.85, tilt=(0.7, 1.0))
    leaves("Leaf", tw, DEEP_GREEN, rnd, 20, 0.17, cells=(1, 1, 0))
    real_fruits(tw, k.mat("Mikan", (1.0, 0.62, 0.16)), rnd, 42, 0.15)
    return finish("tree_mikan_a", WORLD)


def tree_pine_a():
    """A garden pine (matsu) pruned into cloud pads (niwaki): a leaning, twisting trunk; each pad a limb opening into
    flat twigs crowded with upright needle tufts."""
    k.reset()
    rnd = random.Random(202)
    foot(rnd, 1.05, ferns=1)
    bark = k.mat("BarkPine", (0.46, 0.33, 0.29), grain=True)
    pts = trunk([(0, 0, 0), (0.32, 0, 0.7), (0.02, 0.05, 1.4), (0.36, 0, 2.1), (0.18, 0, 2.75)], [0.22, 0.16, 0.13, 0.1, 0.07], bark, rnd, flare=1.0)
    pads = [((-0.85, 0.1, 1.35), 0.68), ((0.98, -0.05, 1.75), 0.64), ((-0.6, -0.2, 2.25), 0.58), ((0.78, 0.15, 2.55), 0.54), ((0.18, 0.0, 3.05), 0.56)]
    branches, twigs = [], []
    for i, (pc, rad) in enumerate(pads):
        pc = Vector((pc[0] * 1.6, pc[1] * 1.6, pc[2]))
        rad *= 1.7
        p0 = pts[min(len(pts) - 1, 1 + i // 2)]
        branches.append(([tuple(p0), tuple(p0.lerp(pc, 0.5) + Vector((0, 0, 0.05))), tuple(pc)], [0.07, 0.05, 0.035], 1))
        for j in range(11):
            a = j * math.tau / 11 + rnd.uniform(-0.2, 0.2)
            e = pc + Vector((math.cos(a) * rad * rnd.uniform(0.75, 0.95), math.sin(a) * rad * rnd.uniform(0.75, 0.95), rnd.uniform(-0.04, 0.06)))
            twigs.append((pc, pc.lerp(e, 0.5) + Vector((0, 0, 0.03)), e))
            branches.append(([tuple(pc), tuple(pc.lerp(e, 0.5) + Vector((0, 0, 0.03))), tuple(e)], [0.03, 0.02, 0.01], 0))
    tubes(branches)
    leaves("Pine", twigs, PINE, rnd, 48, 0.27, "leafatlas_needle", (0, 1, 2, 3), droop=-0.9, along=(0.0, 1.0))
    return finish("tree_pine_a", WORLD)


def nature_willow_a():
    """A willow (yanagi) by the water (D163, the owner: "a big canopy, more branches and leaves, long and short
    strands falling down"): a leaning trunk on a mossy island in a ring of water, many arching limbs, and some 130
    strands of narrow leaves falling from the twig tips and along the branches, long and short, stopping above the
    ground."""
    k.reset()
    rnd = random.Random(209)
    foot(rnd, 1.0, water=True)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.22, 0, 0.85), (0.1, 0, 1.75), (0.25, 0, 2.5)], [0.25, 0.19, 0.15, 0.12], bark, rnd)
    tw = real_branches(rnd, Vector((0.25, 0, 2.45)), limbs=9, reach=1.1, tilt=(0.85, 1.3), sub=(3, 4), rise=0.05)
    centre, _ = crown_frame(tw)
    leaves("Dome", tw, WILLOW, rnd, 7, 0.18, "leafatlas_willow", (0, 1, 2, 3), droop=0.7)
    starts = [t[2] for t in tw] + [t[1] for t in rnd.sample(tw, min(len(tw), 50))]
    strands, sbr = [], []
    for p in starts:
        out = Vector((p.x - centre.x, p.y - centre.y, 0))
        out = out.normalized() if out.length > 0.01 else Vector((1, 0, 0))
        room = p.z - 0.35
        if room < 0.4:
            continue
        length = min(room, rnd.choice((rnd.uniform(0.5, 1.1), rnd.uniform(1.2, 2.0), rnd.uniform(2.0, 3.2))))
        e = p + out * rnd.uniform(0.1, 0.3) + Vector((0, 0, -length))
        m = p + out * rnd.uniform(0.15, 0.3) + Vector((0, 0, -length * 0.35))
        strands.append((p, m, e))
        sbr.append(([tuple(p), tuple(m), tuple(e)], [0.012, 0.009, 0.006], 0))
    tubes(sbr)
    leaves("Strands", strands, WILLOW, rnd, 9, 0.17, "leafatlas_willow", (0, 1, 2, 3), droop=1.6, along=(0.0, 1.0), lift=0.1)
    return finish("nature_willow_a", MODELS)


def bush_berries(name, rnd, berry, foot_r=0.75):
    """D137 (Hibi Town's berry bushes), D162 leaf by leaf: a low round bush, short stems branching into twigs of
    single leaves, berries (Fruit*: shown when it bears) under the outer twigs."""
    k.reset()
    foot(rnd, foot_r, ferns=1)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.04, 0, 0.2), (0, 0, 0.32)], [0.09, 0.07, 0.05], bark, rnd, roots=3, flare=0.5)
    tw = real_branches(rnd, Vector((0, 0, 0.28)), limbs=6, reach=0.6, tilt=(0.6, 1.1), sub=(2, 3), r0=0.04)
    leaves("Bush", tw, GREEN, rnd, 16, 0.13, cells=(0, 1, 1))
    real_fruits(tw, k.mat("Berry", berry), rnd, 48, 0.07)
    return finish(name, WORLD)


def bush_yusura_a():
    """A yusura-ume (Nanking cherry) bush: bright red little cherries."""
    return bush_berries("bush_yusura_a", random.Random(209), (0.90, 0.16, 0.18))


def bush_kuwa_a():
    """A kuwa (mulberry) bush: dark purple berries."""
    return bush_berries("bush_kuwa_a", random.Random(210), (0.46, 0.14, 0.38))  # (D164: a little brighter, to show on the leaves)


BAMBOO_LEAF = ((0.16, 0.30, 0.12), (0.28, 0.46, 0.18), (0.44, 0.62, 0.24), (0.70, 0.80, 0.40))


def nature_bamboo_a():
    """D191, realistic bamboo (the owner: "redraw everything left, realistic, every piece its own"): a clump of tall
    culms, each its own height, thickness, lean and green (young ones fresh, old ones going yellow-olive), segmented by
    paler swollen nodes; from the nodes in their upper half, short twig sprays of narrow pointed leaves; a few young
    shoots (takenoko) and fallen leaves at the foot."""
    k.reset()
    rnd = random.Random(191)
    foot(rnd, 0.9, ferns=1)
    culm_tones = [k.mat(f"Culm{i}", c) for i, c in enumerate(((0.40, 0.58, 0.28), (0.46, 0.62, 0.30), (0.56, 0.62, 0.32), (0.62, 0.62, 0.36)))]
    node_mat = k.mat("CulmNode", (0.70, 0.74, 0.50))
    TRUNK.update({"pts": [Vector((0, 0, 0)), Vector((0, 0, 1))], "radii": [0.05, 0.04], "bark": culm_tones[0]})
    twigs = []
    for c in range(rnd.randint(10, 14)):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.0, 0.45)
        base = Vector((math.cos(a) * r, math.sin(a) * r, 0.0))
        h = rnd.uniform(2.8, 4.8)
        rad = rnd.uniform(0.032, 0.058)
        lean = Vector((math.cos(a) * rnd.uniform(0.05, 0.25), math.sin(a) * rnd.uniform(0.05, 0.25), 0.0))
        pts = [base + lean * (t * t) * h + Vector((0, 0, h * t)) for t in (0.0, 0.33, 0.66, 1.0)]
        mat = rnd.choice(culm_tones)
        tube(f"Culm{c}", [tuple(p) for p in pts], [rad, rad * 0.95, rad * 0.85, rad * 0.55], mat, ring=10, per=4)
        nodes = int(h / 0.38)
        for n in range(1, nodes):
            t = n / nodes
            p = base + lean * (t * t) * h + Vector((0, 0, h * t))
            k.cyl(f"CulmRing{c}_{n}", rad * (1.0 - 0.4 * t) * 1.12, 0.03, tuple(p), node_mat, verts=10)
            if t > 0.4 and rnd.random() < 0.92:  # (a twig spray from the node)
                for q in range(rnd.randint(2, 3)):
                    ya = rnd.uniform(0, math.tau)
                    d = Vector((math.cos(ya), math.sin(ya), rnd.uniform(-0.1, 0.35))).normalized()
                    ln = rnd.uniform(0.25, 0.55)
                    e = p + d * ln
                    m = p + d * ln * 0.5 + Vector((0, 0, 0.04))
                    twigs.append((p, m, e))
                    tube(f"BambooTwig{c}_{n}_{q}", [tuple(p), tuple(m), tuple(e)], [0.008, 0.006, 0.003], mat, ring=4, per=2)
    leaves("BambooLeaves", twigs, BAMBOO_LEAF, rnd, 13, 0.16, "leafatlas_willow", (0, 0, 1, 3), droop=0.5, along=(0.25, 1.0))
    for i in range(rnd.randint(2, 4)):  # (young shoots)
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.3, 0.7)
        hh = rnd.uniform(0.15, 0.35)
        k.lathe(f"Takenoko{i}", [(0, 0), (0.06, 0.0), (0.05, hh * 0.5), (0.02, hh * 0.9), (0, hh)], (math.cos(a) * r, math.sin(a) * r, 0.12),
                k.mat("TakenokoSheath", (0.52, 0.40, 0.26)), verts=10)
    fallen(rnd, (0.70, 0.64, 0.36), 10, 0.9, (0.1, 0.025, 0.01))
    return finish("nature_bamboo_a", WORLD)


# --- polish-03 #17: the new trees and plants, leaf by leaf like the others -------------------------------------------

def tree_chestnut_a():
    """A kuri (chestnut): a stout furrowed trunk, a broad crown of long serrated leaves, spiky green-gold burrs, a few
    split open on the ground showing their glossy brown nuts."""
    k.reset()
    rnd = random.Random(231)
    foot(rnd, 1.1)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.06, 0.02, 0.7), (-0.02, 0, 1.3), (0.02, 0, 1.6)], [0.27, 0.2, 0.16, 0.12], bark, rnd)
    tw = real_branches(rnd, Vector((0.02, 0, 1.5)), limbs=7, reach=1.2, tilt=(0.55, 0.95))
    leaves("Leaf", tw, GREEN, rnd, 18, 0.24, cells=(0, 1, 1, 2))
    real_fruits(tw, k.mat("Burr", (0.62, 0.66, 0.26)), rnd, 30, 0.14)
    fallen(rnd, (0.42, 0.26, 0.14), 8, 1.0, (0.05, 0.04, 0.03))
    return finish("tree_chestnut_a", WORLD)


def tree_yuzu_a():
    """A yuzu: a small thorny citrus, dense dark glossy leaves, knobbly lemon-yellow fruit hanging through it."""
    k.reset()
    rnd = random.Random(232)
    foot(rnd, 0.9)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.05, 0, 0.45), (0, 0, 0.8)], [0.15, 0.11, 0.08], bark, rnd, roots=4, flare=0.8)
    tw = real_branches(rnd, Vector((0, 0, 0.75)), limbs=6, reach=0.8, tilt=(0.7, 1.05))
    leaves("Leaf", tw, DEEP_GREEN, rnd, 20, 0.16, cells=(1, 1, 0))
    real_fruits(tw, k.mat("Yuzu", (0.96, 0.82, 0.22)), rnd, 34, 0.15)
    return finish("tree_yuzu_a", WORLD)


def tree_peach_a():
    """A momo (peach) tree: an open vase of limbs, long narrow leaves, round blushing peaches, pink petals fallen at
    its foot."""
    k.reset()
    rnd = random.Random(233)
    foot(rnd, 1.0, flowers=(0.98, 0.72, 0.78))
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.07, 0.02, 0.5), (0.0, 0, 0.95)], [0.19, 0.14, 0.11], bark, rnd)
    tw = real_branches(rnd, Vector((0, 0, 0.9)), limbs=6, reach=1.0, tilt=(0.8, 1.15))
    leaves("Leaf", tw, GREEN, rnd, 18, 0.2, cells=(0, 1, 2, 2), droop=0.35)
    real_fruits(tw, k.mat("Peach", (0.98, 0.62, 0.52)), rnd, 30, 0.17)
    fallen(rnd, (0.98, 0.76, 0.82), 12, 1.0, (0.05, 0.05, 0.012))
    return finish("tree_peach_a", WORLD)


def bush_tea_a():
    """A tea bush (chanoki) as in the hillside rows: a low dome clipped flat-topped, dense small glossy leaves with the
    fresh pale-green flush of new shoots on top."""
    k.reset()
    rnd = random.Random(234)
    foot(rnd, 0.85, ferns=0, soil=True)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.03, 0, 0.2), (0, 0, 0.32)], [0.08, 0.06, 0.05], bark, rnd, roots=3, flare=0.5)
    tw = real_branches(rnd, Vector((0, 0, 0.3)), limbs=9, reach=0.75, tilt=(0.75, 1.2), sub=(3, 3), r0=0.035)
    for t in tw:  # (clipped: nothing above the table)
        for i in range(len(t)):
            if t[i].z > 0.85:
                t[i].z = 0.85
    leaves("TeaLeaf", tw, ((0.10, 0.28, 0.14), (0.20, 0.44, 0.18), (0.42, 0.66, 0.24), (0.74, 0.88, 0.42)), rnd, 24, 0.12, cells=(1, 1, 0))
    return finish("bush_tea_a", WORLD)


def _banana_leaf(name, base, d, length, width, lift, droop, rnd, tears, pal, mat, age=0.0, petiole=0.35):
    """One banana leaf (D1100): a petiole out of the crown, then a long oblong blade on a pale midrib that arches up and
    droops at its tip, its halves folded up a little from the rib, the wind's tears cutting it across into ribbons
    (`tears` per side), each ribbon hanging a little. Both faces built (seen from below too). `age` 0 green .. 1 dried
    brown. Vertex colours: `pal` (shade, leaf, light, sun) from below to the sunlit top, the rib pale, torn edges and old
    leaves yellowing."""
    d = Vector((d.x, d.y, 0.0)).normalized()
    side = Vector((-d.y, d.x, 0.0))
    up = Vector((0, 0, 1))

    rise = petiole * 1.1  # (the petiole climbs steeply out of the crown, as a banana's do)

    def rib(s):  # (the midrib's point at s 0..1 along the blade, after the petiole)
        return base + d * (petiole * 0.55 + length * s) + up * (rise + lift * math.sin(math.pi * min(1.0, s * 1.4) * 0.5) - droop * s * s)

    def width_at(s):
        return width * (math.sin(math.pi * min(1.0, s * 1.05)) ** 0.45) * (1.0 - 0.15 * s)

    # (the petiole: a thick channelled stalk from the crown to the blade)
    p_end = rib(0.0)
    stalk = tube(name + "Pet", [tuple(base), tuple(base + d * petiole * 0.15 + up * rise * 0.6), tuple(p_end)],
                 [0.045, 0.035, 0.026], mat, ring=6, per=4)
    obj = _new(name)
    bm = bmesh.new()
    n_s = 26
    cuts = {sgn: sorted(rnd.uniform(0.1, 0.92) for _ in range(tears)) for sgn in (-1, 1)}
    meta = {}
    for sgn in (-1, 1):
        edges = [0.0] + cuts[sgn] + [1.0]
        for k_i in range(len(edges) - 1):
            s0, s1 = edges[k_i], edges[k_i + 1]
            if s1 - s0 < 0.02:
                continue
            gap = 0.006 if k_i > 0 else 0.0
            hang = rnd.uniform(0.0, 0.09) * (1 if tears else 0)  # (a torn ribbon droops on its own)
            steps = max(2, int((s1 - s0) * n_s))
            rows = []
            for i in range(steps + 1):
                s_ = s0 + gap + (s1 - s0 - gap * 2) * i / steps
                m = rib(s_)
                row = []
                for j in range(5):  # (rib to edge)
                    u = j / 4
                    w = width_at(s_) * u
                    v = m + side * sgn * w + up * (0.10 * width * u - (0.16 + hang) * width * u * u)
                    v = v - d * (0.04 * width * u * u)  # (the edge swept back a touch, as the veins run)
                    vert = bm.verts.new(v)
                    meta[vert] = (s_, u, k_i > 0 or k_i < len(edges) - 2)
                    row.append(vert)
                rows.append(row)
            for r0, r1 in zip(rows, rows[1:]):
                for j in range(4):
                    q = [r0[j], r0[j + 1], r1[j + 1], r1[j]] if sgn > 0 else [r0[j], r1[j], r1[j + 1], r0[j + 1]]
                    bm.faces.new(q)
    top_faces = list(bm.faces)
    dup = bmesh.ops.duplicate(bm, geom=top_faces)  # (its underside: the same blade, its faces turned the other way)
    bmesh.ops.reverse_faces(bm, faces=[g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)])
    for old, new_v in dup["vert_map"].items():
        if old in meta:
            meta[new_v] = meta[old]
    for f in bm.faces:
        f.smooth = True
    bm.verts.index_update()
    vmeta = {v.index: meta[v] for v in bm.verts if v in meta}
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.materials.append(vcol_mat("BananaLeaf"))
    yellow = (0.80, 0.74, 0.30)
    brown = (0.52, 0.38, 0.20)
    me = obj.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    nrm = [Vector(n.vector) for n in me.corner_normals]
    tone = rnd.uniform(-0.06, 0.06)  # (each leaf its own shade)
    for li, loop in enumerate(me.loops):
        s_, u, torn = vmeta.get(loop.vertex_index, (0.5, 0.5, False))
        n = nrm[li]
        light = 0.5 + 0.5 * n.z
        vein = 0.04 * math.sin(s_ * 140.0 + u * 3.0)  # (the fine side veins, faint lines across)
        c = ramp(pal, 0.2 + 0.5 * light + 0.15 * (1 - u) + tone + vein)
        if u < 0.08:  # (the pale midrib)
            c = tuple(c[i] * 0.4 + (0.78, 0.84, 0.50)[i] * 0.6 for i in range(3))
        edge = max(0.0, u - 0.82) / 0.18
        tip = max(0.0, s_ - 0.85) / 0.15
        dry = max(age, 0.35 * edge * (0.5 if torn else 0.2) + 0.3 * tip * age + 0.12 * edge)
        if dry > 0:
            to = yellow if age < 0.6 else brown
            c = tuple(c[i] * (1 - min(1.0, dry)) + to[i] * min(1.0, dry) for i in range(3))
        attr.data[li].color_srgb = (c[0], c[1], c[2], 1.0)
    me.color_attributes.active_color = attr
    return obj, stalk


def plant_banana_a():
    """D1100 (the owner: "redraw the banana tree, it does not look like one: make it look real"): a bashō as it grows: a
    thick soft pseudostem of wrapped leaf sheaths (green, streaked and blotched brown, old sheaths peeling dry at its
    foot), a crown of great oblong paddle leaves on pale midribs, arching out and drooping, torn across into ribbons by
    the wind; a young leaf still rolled upright in the middle; old leaves yellowed and brown, hanging down the stem; the
    fruit stalk arching out of the crown and hanging, its hands of five-sided curved bananas turned up in tiers, the bare
    stalk below them and the purple heart (the flower bud) at its end; a sucker at its foot."""
    k.reset()
    rnd = random.Random(235)
    foot(rnd, 0.95, ferns=1)
    leaf_pal = ((0.10, 0.26, 0.10), (0.20, 0.44, 0.14), (0.34, 0.58, 0.18), (0.56, 0.76, 0.28))
    sheath = vcol_mat("BananaStem")
    top = Vector((0.06, 0.02, 2.05))
    stem = tube("Stem", [(0, 0, 0), (0.02, 0.0, 0.7), (0.05, 0.01, 1.4), tuple(top)], [0.21, 0.18, 0.15, 0.12], sheath,
                ring=16, per=6, flare=0.25, lobes=6, seed=1.3)

    def stem_colour(p, n):  # (green sheaths, brown streaks running up them, darker blotches, lighter towards the top)
        a = math.atan2(p.y, p.x)
        streak = 0.5 + 0.5 * math.sin(a * 9 + p.z * 1.7)
        blot = noise.noise(Vector((p.x * 9, p.y * 9, p.z * 3)))
        c = ramp(((0.24, 0.30, 0.14), (0.38, 0.48, 0.20), (0.52, 0.62, 0.28), (0.66, 0.74, 0.36)), 0.3 + 0.35 * (p.z / 2.0) + 0.2 * n.z)
        b = max(0.0, streak - 0.78) * 2.5 + max(0.0, blot - 0.25) * 1.2 + max(0.0, 0.5 - p.z) * 0.6
        b = min(0.75, b)
        return tuple(c[i] * (1 - b) + (0.36, 0.25, 0.16)[i] * b for i in range(3))
    paint(stem, stem_colour)
    dry_mat = k.mat("BananaDry", (0.55, 0.42, 0.26))
    for i in range(5):  # (old sheaths peeling off low on the stem, dry)
        a = rnd.uniform(0, math.tau)
        d = Vector((math.cos(a), math.sin(a), 0))
        z = rnd.uniform(0.15, 0.9)
        r = 0.19 - z * 0.03
        tube(f"Peel{i}", [tuple(d * r + Vector((0, 0, z + 0.35))), tuple(d * (r + 0.04) + Vector((0, 0, z + 0.12))),
                          tuple(d * (r + 0.1) + Vector((0, 0, z - 0.08)))], [0.05, 0.045, 0.02], dry_mat, ring=5, per=3)
    stalk_mat = vcol_mat("BananaStalk")
    stalks = []
    # (the crown: mature leaves all round, arching; the two newest steeper; the oldest hanging, dried)
    n = 9
    for i in range(n):  # (D1100)
        a = i * 2.39996 + rnd.uniform(-0.15, 0.15)  # (a spiral, as they unroll one after another)
        d = Vector((math.cos(a), math.sin(a), 0))
        if i < 2:  # (the newest: steep, short, untorn)
            o, s = _banana_leaf(f"Leaf{i}", top + Vector((0, 0, 0.05)), d, rnd.uniform(1.0, 1.2), 0.30, 1.0, 0.35, rnd, 0,
                                leaf_pal, stalk_mat, 0.0, petiole=0.15)
        elif i < 8:  # (the mature ones: long, rising then arching over, torn)
            o, s = _banana_leaf(f"Leaf{i}", top - Vector((0, 0, 0.04 * i)), d, rnd.uniform(1.6, 2.0), rnd.uniform(0.26, 0.3),
                                rnd.uniform(0.55, 0.8), rnd.uniform(1.0, 1.4), rnd, rnd.randint(2, 6), leaf_pal, stalk_mat,
                                0.15 if i == 7 else 0.0, petiole=rnd.uniform(0.35, 0.5))
        else:  # (the oldest: broken at its stalk, hanging close down the stem, dried brown)
            o, s = _banana_leaf(f"Leaf{i}", top - Vector((0, 0, 0.35)) + d * 0.12, d, 0.95, 0.16, -0.5, 0.4, rnd,
                                3, leaf_pal, stalk_mat, 0.9, petiole=0.02)
        stalks.append(s)
    # (the young leaf, still rolled: a slim cone up out of the crown)
    tube("Rolled", [tuple(top), tuple(top + Vector((0.02, 0.0, 0.35))), tuple(top + Vector((0.05, 0.02, 0.7)))],
         [0.05, 0.035, 0.008], stalk_mat, ring=8, per=4)
    stalks.append(bpy.data.objects["Rolled"])
    for o in stalks:
        paint(o, lambda p, nn: ramp(((0.26, 0.40, 0.16), (0.40, 0.56, 0.22), (0.56, 0.70, 0.30), (0.72, 0.82, 0.42)), 0.4 + 0.4 * nn.z))
    # (the fruit: the stalk arches out of the crown and hangs; hands of bananas up it, turned up; the bare stalk; the heart)
    out = Vector((math.cos(-1.9), math.sin(-1.9), 0))  # (towards the front, -Y, where the camera mostly is)
    hang = top + out * 0.6 + Vector((0, 0, -0.2))
    path = [tuple(top - Vector((0, 0, 0.1))), tuple(top + out * 0.42 + Vector((0, 0, 0.06))), tuple(hang),
            tuple(hang + out * 0.03 + Vector((0, 0, -0.7))), tuple(hang + out * 0.04 + Vector((0, 0, -1.15)))]
    tube("FruitStalk", path, [0.045, 0.04, 0.035, 0.028, 0.022], k.mat("BananaFruitStalk", (0.42, 0.50, 0.22)), ring=8, per=5)
    fruit = vcol_mat("Banana")
    hands = 6
    for h in range(hands):
        z = hang.z - 0.1 - h * 0.11
        c = Vector((hang.x + out.x * 0.01 * h, hang.y + out.y * 0.01 * h, z))
        fingers = 11 - h
        spread = 4.2 - h * 0.25  # (most of the way round the stalk, each hand turned on from the last: a spiral)
        start = h * 1.3
        for f in range(fingers):
            a = start + spread * (f / (fingers - 1) - 0.5)
            rd = Vector((math.cos(a), math.sin(a), 0))
            ln = 0.24 - h * 0.015 + rnd.uniform(-0.012, 0.012)
            pts = [tuple(c + rd * 0.03), tuple(c + rd * (0.03 + ln * 0.35) + Vector((0, 0, -0.01))),
                   tuple(c + rd * (0.03 + ln * 0.62) + Vector((0, 0, ln * 0.25))), tuple(c + rd * (0.03 + ln * 0.75) + Vector((0, 0, ln * 0.62)))]
            o = tube(f"Fruit{h}_{f}", pts, [0.016, 0.03, 0.029, 0.011], fruit, ring=5, per=4, twist=0.0)
            paint(o, lambda p, nn, h=h: ramp(((0.36, 0.44, 0.12), (0.56, 0.66, 0.20), (0.72, 0.78, 0.28), (0.86, 0.86, 0.40)),
                                               0.25 + 0.45 * (0.5 + 0.5 * nn.z) + 0.04 * (hands - h)))
            k.blob(f"FruitTip{h}_{f}", (0.008, 0.008, 0.01), pts[-1], k.mat("BananaTip", (0.20, 0.16, 0.10)), subdiv=1)
    heart_at = Vector(path[-1]) + Vector((0, 0, -0.12))
    k.blob("Heart", (0.09, 0.09, 0.2), tuple(heart_at), k.mat("BananaHeart", (0.42, 0.12, 0.22)), subdiv=2)
    for b in range(3):  # (its outer bracts, lifting)
        a = b * 2.1
        rd = Vector((math.cos(a), math.sin(a), 0))
        k.blob(f"Bract{b}", (0.05, 0.012, 0.09), tuple(heart_at + rd * 0.06 + Vector((0, 0, 0.06))),
               k.mat("BananaHeart", (0.42, 0.12, 0.22)), rot=(0.4 * rd.y, -0.4 * rd.x, a), subdiv=2)
    # (a sucker at its foot: a short stem and three small upright leaves)
    sb = Vector((0.42, -0.25, 0.0))
    tube("Sucker", [tuple(sb), tuple(sb + Vector((0, 0, 0.3))), tuple(sb + Vector((0.01, 0, 0.55)))], [0.07, 0.055, 0.04], sheath,
         ring=10, per=4)
    paint(bpy.data.objects["Sucker"], stem_colour)
    for i in range(3):
        a = i * 2.1 + 0.4
        d = Vector((math.cos(a), math.sin(a), 0))
        o, s = _banana_leaf(f"SuckerLeaf{i}", sb + Vector((0, 0, 0.5)), d, 0.45, 0.13, 0.5, 0.15, rnd, 0, leaf_pal, stalk_mat,
                            petiole=0.08)
        paint(s, lambda p, nn: (0.40, 0.56, 0.22))
    return finish("plant_banana_a", WORLD)


def bush_blueberry_a():
    """A blueberry bush: dusky blue berries in clusters under small oval leaves going red at the tips."""
    return bush_berries("bush_blueberry_a", random.Random(236), (0.30, 0.38, 0.70))


def flowers_kiku_a():
    """A bed of chrysanthemums (kiku): many stems with lobed leaves, each flower head of many slender petals, golden,
    white and rust-red, in a low bamboo edging."""
    k.reset()
    rnd = random.Random(237)
    foot(rnd, 0.8, ferns=0, soil=True)
    stem = k.mat("KikuStem", (0.28, 0.44, 0.20))
    leaf_mat = k.mat("KikuLeaf", (0.24, 0.42, 0.20))
    cols = [k.mat("KikuGold", (0.98, 0.78, 0.20)), k.mat("KikuWhite", (0.97, 0.95, 0.90)), k.mat("KikuRust", (0.78, 0.32, 0.20))]
    for f in range(16):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.05, 0.6)
        base = Vector((math.cos(a) * r, math.sin(a) * r, 0.08))
        h = rnd.uniform(0.45, 0.7)
        top = base + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), h))
        tube(f"Stem{f}", [tuple(base), tuple(base.lerp(top, 0.5)), tuple(top)], [0.008, 0.007, 0.006], stem, ring=5, per=2)
        for l in range(3):  # (lobed leaves up the stem)
            p = base.lerp(top, 0.25 + l * 0.2)
            ya = rnd.uniform(0, math.tau)
            e = p + Vector((math.cos(ya) * 0.09, math.sin(ya) * 0.09, 0.02))
            tube(f"KLeaf{f}_{l}", [tuple(p), tuple(p.lerp(e, 0.5) + Vector((0, 0, 0.02))), tuple(e)], [0.012, 0.028, 0.008], leaf_mat, ring=4, per=2)
        mat = rnd.choice(cols)
        n = rnd.randint(14, 20)
        for q in range(n):  # (the head: slender petals in two rings)
            ya = q / n * math.tau
            for ring_ in range(2):
                l = 0.07 - ring_ * 0.025
                e = top + Vector((math.cos(ya + ring_ * 0.2) * l, math.sin(ya + ring_ * 0.2) * l, 0.02 + ring_ * 0.02))
                tube(f"KPetal{f}_{q}_{ring_}", [tuple(top + Vector((0, 0, ring_ * 0.015))), tuple(e)], [0.008, 0.004], mat, ring=4, per=1)
    for i in range(16):  # (the bamboo edging)
        a = i / 16 * math.tau
        k.cyl(f"Edge{i}", 0.025, 0.16, (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.08), k.mat("EdgeBamboo", (0.70, 0.64, 0.40)), verts=8)
    return finish("flowers_kiku_a", WORLD)


def tree_biwa_a():
    """A biwa (loquat) from the island: a rounded evergreen with long, stiff, deep-green leaves in rosettes at the twig
    ends, hung with clusters of small apricot-yellow fruit (D837)."""
    k.reset()
    rnd = random.Random(837)
    foot(rnd, 1.0)
    bark = k.mat("Bark", (0.50, 0.44, 0.38), grain=True)
    trunk([(0, 0, 0), (0.06, 0.02, 0.6), (0, 0, 1.05), (0.02, 0, 1.3)], [0.2, 0.15, 0.12, 0.1], bark, rnd)
    tw = real_branches(rnd, Vector((0.02, 0, 1.25)), limbs=6, reach=1.0, tilt=(0.55, 0.9))
    leaves("Leaf", tw, DEEP_GREEN, rnd, 14, 0.27, cells=(1, 1, 0, 2), droop=0.35)
    real_fruits(tw, k.mat("Biwa", (0.98, 0.70, 0.24)), rnd, 48, 0.11)
    return finish("tree_biwa_a", WORLD)


def bush_tsubaki_a():
    """A tsubaki (camellia) bush from the island: dense, glossy dark-green leaves, red five-petalled flowers with gold
    centres all over it, a few fallen whole on the ground (D837)."""
    k.reset()
    rnd = random.Random(838)
    foot(rnd, 0.85)
    bark = k.mat("Bark", (0.46, 0.42, 0.36), grain=True)
    trunk([(0, 0, 0), (0.03, 0, 0.35), (0, 0, 0.6)], [0.12, 0.1, 0.08], bark, rnd, roots=3, flare=0.6)
    tw = real_branches(rnd, Vector((0, 0, 0.55)), limbs=7, reach=0.75, tilt=(0.4, 0.8), sub=(3, 3))
    leaves("Leaf", tw, DEEP_GREEN, rnd, 22, 0.15, cells=(1, 1, 0))
    real_fruits(tw, k.mat("Tsubaki", (0.80, 0.08, 0.14)), rnd, 34, 0.1, k.mat("Stamens", (0.98, 0.82, 0.26)))
    fallen(rnd, (0.78, 0.10, 0.14), 7, 0.8, (0.09, 0.09, 0.04))
    return finish("bush_tsubaki_a", WORLD)


ALL = [tree_biwa_a, bush_tsubaki_a, tree_mikan_a, orchard_plot_a, tree_sakura_a, tree_pine_a, tree_maple_a, tree_persimmon_a, tree_ginkgo_a, tree_plum_a, tree_small_round_a,
       tree_keyaki_a, nature_willow_a, bush_yusura_a, bush_kuwa_a, nature_bamboo_a, tree_chestnut_a, tree_yuzu_a, tree_peach_a, bush_tea_a,
       plant_banana_a, bush_blueberry_a, flowers_kiku_a]


def export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_extras=True,
                              export_materials="EXPORT", export_image_format="AUTO", export_vertex_color="ACTIVE",
                              export_texcoords=True, export_normals=True)
    print("EXPORTED", path)


EXTRA = []  # (built only when named: tests)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in ALL + [f for f in EXTRA if f.__name__ in args]:
        if args and fn.__name__ not in args:
            continue
        name, folder = fn()
        export(os.path.join(folder, name + ".glb"))


if __name__ == "__main__":  # (D169: importable, its leaf-by-leaf helpers shared with decor_objects)
    main()
