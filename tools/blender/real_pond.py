"""D181, the owner: "redraw the fish pond, make it look like a real fish pond, with water, lotus, plants under the water,
fish swimming around; don't worry about triangles, make it look the most realistic possible".

The static pond (the fish are separate models, swum by src/world/water/pond_life.gd):
  - a sloping pebble bed under the water, pebbles of mixed sizes scattered on it, waterweed fronds rising from it;
  - the water surface ("PondWater": the game gives it the clear pond water shader);
  - a rim of lumpy stones of mixed sizes, half in the water, moss on their tops;
  - lotus: round notched veined pads floating, a few big cupped leaves standing on stalks, flowers of layered pink
    cupped petals round a yellow seed pod held above the water, closed buds;
  - a reed clump with cattails at the back, the little deck with its basket and feed pail at the front;
  - "PondArea": an empty marking the water (its scale the half sizes) where the koi swim.
And the koi: koi_a (kohaku: white with red patches), koi_b (ogon: gold), koi_c (showa: black, red, white), their
heads to +X, ~0.45 m long, fins and forked tails, painted in vertex colours.

  blender -b --factory-startup --python tools/blender/real_pond.py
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
import world_objects as wo  # noqa: E402

OUT = os.path.abspath("assets/models/world")
CARDS = os.path.abspath("assets/textures/cards")
RX, RY, CY = 3.4, 2.7, 0.15  # (D181, the owner: "the fish pond is too small": half as big again)
WATER_Z = 0.06


def rgb(r, g, b):
    return (r / 255.0, g / 255.0, b / 255.0)


def vmat(name):
    return k.mat("Real" + name + "__vcol__plant", (1.0, 1.0, 1.0))  # ("Real": its true colours, no mossy grade)


def tex_mat(name, tex):
    full = f"Real{name}__vcol__plant"
    if full in bpy.data.materials:
        return bpy.data.materials[full]
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(CARDS, tex + ".png"))
    m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
    return m


def mesh_obj(name, verts, faces, mat, colours=None, uvs=None, smooth=True):
    """A mesh from vertex and face lists; colours: one (r, g, b) per vertex; uvs: one (u, v) per vertex."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for p in me.polygons:
        p.use_smooth = smooth
    if uvs is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for li, loop in enumerate(me.loops):
            uvl.data[li].uv = uvs[loop.vertex_index]
    if colours is not None:
        attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        for li, loop in enumerate(me.loops):
            c = colours[loop.vertex_index]
            attr.data[li].color_srgb = (min(1, c[0]), min(1, c[1]), min(1, c[2]), 1.0)
        me.color_attributes.active_color = attr
    me.materials.append(mat)
    return obj


def double_sided(verts, faces, colours=None, uvs=None, normal_push=None):
    """Both sides of a sheet: the faces again, reversed, on copies of the vertices (nudged along `normal_push`)."""
    n = len(verts)
    v2 = list(verts) + [Vector(v) + (normal_push or Vector((0, 0, -0.003))) for v in verts]
    f2 = list(faces) + [tuple(i + n for i in reversed(f)) for f in faces]
    c2 = (list(colours) + list(colours)) if colours else None
    u2 = (list(uvs) + list(uvs)) if uvs else None
    return v2, f2, c2, u2


# --- the bed, the water ------------------------------------------------------------------------------------------------

def bed(rnd):
    """A bowl sloping down to ~0.45 m deep, rising past the water's edge into the bank, its colour going from sandy
    olive in the shallows to a dark silty green in the deep."""
    rings, seg = 14, 56
    verts, faces, cols = [Vector((0, CY, -0.45))], [], [rgb(56, 64, 46)]
    for i in range(1, rings + 1):
        t = i / rings * 1.12
        for j in range(seg):
            a = j * math.tau / seg
            wob = 1 + 0.04 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 3.0)))
            x, y = math.cos(a) * RX * t * wob, CY + math.sin(a) * RY * t * wob
            depth = -0.45 * max(0.0, 1 - min(1.0, t) ** 2) ** 0.7 + (-0.03 if t > 1.0 else 0.0)  # (its rim under the ground)
            depth += 0.02 * noise.noise(Vector((x * 2.5, y * 2.5, 0.5)))
            verts.append(Vector((x, y, depth)))
            sh = min(1.0, t)
            cols.append(tuple(Vector(rgb(56, 64, 46)).lerp(Vector(rgb(150, 136, 98)), sh ** 1.6)))
    for j in range(seg):
        faces.append((0, 1 + j, 1 + (j + 1) % seg))
    for i in range(rings - 1):
        a0, a1 = 1 + i * seg, 1 + (i + 1) * seg
        for j in range(seg):
            faces.append((a0 + j, a1 + j, a1 + (j + 1) % seg, a0 + (j + 1) % seg))
    mesh_obj("PebbleBed", verts, faces, vmat("PebbleBed"), cols)
    stones = [rgb(118, 112, 98), rgb(96, 92, 82), rgb(140, 132, 114), rgb(84, 80, 72)]
    for i in range(130):  # (pebbles of mixed sizes on the bed)
        a = rnd.uniform(0, math.tau)
        r = math.sqrt(rnd.random()) * 0.95
        x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
        z = -0.45 * max(0.0, 1 - r * r) ** 0.7
        s = rnd.uniform(0.03, 0.11)
        o = k.blob("Pebble", (s * 1.3, s, s * 0.6), (x, y, z + s * 0.2), k.mat(f"PebbleStone{i % 4}", stones[i % 4]), rot=(0, 0, a), subdiv=1)  # (D215: lighter)


def water():
    """The water surface: a fine elliptical grid (rings of vertices) so the game's little waves can move it."""
    rings, seg = 24, 72
    verts, faces = [Vector((0, CY, WATER_Z))], []
    for i in range(1, rings + 1):
        t = i / rings * 1.03
        for j in range(seg):
            a = j * math.tau / seg
            verts.append(Vector((math.cos(a) * RX * t, CY + math.sin(a) * RY * t, WATER_Z)))
    for j in range(seg):
        faces.append((0, 1 + j, 1 + (j + 1) % seg))
    for i in range(rings - 1):
        a0, a1 = 1 + i * seg, 1 + (i + 1) * seg
        for j in range(seg):
            faces.append((a0 + j, a1 + j, a1 + (j + 1) % seg, a0 + (j + 1) % seg))
    mesh_obj("PondWater", verts, faces, k.mat("PondWater", (0.30, 0.42, 0.36)))
    area = bpy.data.objects.new("PondArea", None)  # (where the koi swim: its scale the half sizes)
    bpy.context.scene.collection.objects.link(area)
    area.location = (0, CY, WATER_Z)
    area.scale = (RX * 0.82, RY * 0.82, 1.0)


# --- the rim -----------------------------------------------------------------------------------------------------------

def rim(rnd):
    """Lumpy stones of mixed sizes round the edge, half in the water, the odd smaller one between, moss on their tops."""
    tones = [rgb(138, 132, 118), rgb(118, 114, 102), rgb(156, 148, 130), rgb(104, 100, 92)]
    a = 0.0
    i = 0
    while a < math.tau - 0.05:
        s = rnd.uniform(0.75, 1.35)
        x, y = math.cos(a) * (RX + 0.1), CY + math.sin(a) * (RY + 0.1)
        o = k.blob(f"RimStone{i}", (0.42 * s, 0.34 * s, 0.24 * s), (x, y, 0.04 + 0.04 * s), k.mat(f"RimStoneRock{i % 4}", tones[i % 4]),
                   rot=(rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), a + rnd.uniform(-0.4, 0.4)), subdiv=2)  # (D215: was 3, 3,000 triangles a stone)
        wo.lumpy(o, 0.05 * s, 0.25, levels=1)
        if rnd.random() < 0.3:  # (a little moss, sunk into the stone's top)
            o2 = k.blob(f"Moss{i}", (0.24 * s, 0.18 * s, 0.07), (x, y, 0.04 + 0.04 * s + 0.17 * s), k.mat("MossPatch", rgb(70, 96, 52)),
                        rot=(0, 0, a + 0.7), subdiv=2)
            wo.lumpy(o2, 0.03, 0.15, levels=1)
        if rnd.random() < 0.4:
            k.blob(f"SmallStone{i}", (0.14, 0.12, 0.08), (x * 1.06, y * 1.06 - CY * 0.06, 0.03), k.mat(f"RimStoneRock{(i + 1) % 4}", tones[(i + 1) % 4]),
                   rot=(0, 0, a), subdiv=2)
        step = (0.36 * s) / ((RX + RY) / 2)
        a += step
        i += 1


# --- lotus -------------------------------------------------------------------------------------------------------------

PAD_GREENS = (  # (D181/D184: each leaf its own green: (middle, rim); a real lotus leaf's light, fresh, waxy greens)
    (rgb(162, 190, 104), rgb(118, 156, 78)),   # fresh
    (rgb(150, 180, 132), rgb(110, 150, 104)),  # bluish bloom
    (rgb(178, 198, 108), rgb(136, 170, 82)),   # young yellow-green
    (rgb(136, 170, 92), rgb(96, 136, 70)),     # deeper
)


def lotus_pad(name, centre, radius, yaw, rnd, z=None, cup=0.0, age=0.0, curl=0.0, greens=None, ruffle=0.0, tilt=(0.0, 0.0)):
    """D181, a detailed lotus pad: a fine round sheet with its notch, raised veins radiating from its pale navel, its
    rim wavy and a little turned up, a waxy face; its own green (lighter in the middle, deeper at the rim), an old one
    yellowing and browning from its rim."""
    rings, seg = 12, 48
    notch = 0.0  # (D183: a lotus leaf is round, its stalk under its middle: no notch, that is a water lily's)
    cz = centre[2] if z is None else z
    mid, rim_c = greens or rnd.choice(PAD_GREENS)
    verts, faces, cols, uvs = [Vector((centre[0], centre[1], cz + 0.006))], [], [tuple(Vector(mid) * 1.12)], [(0.5, 0.5)]
    for i in range(1, rings + 1):
        t = i / rings
        for j in range(seg + 1):
            a = yaw + notch / 2 + (math.tau - notch) * j / seg
            r = radius * t * (1 + 0.04 * math.sin(a * 9 + yaw) * t)
            vein = 0.005 * max(0.0, math.cos((a - yaw) * 11)) ** 6 * t  # (the veins standing up from the face)
            lift = (0.025 * t ** 3 + cup * t * t + curl * max(0.0, t - 0.75) * 4.0 * (0.5 + 0.5 * math.sin(a * 3 + yaw))) * radius / 0.25
            lift += vein + 0.004 * math.sin(a * 17 + t * 9) * t ** 2  # (a little rippling of the rim)
            lift += ruffle * radius * t ** 3 * math.sin(a * 7 + yaw * 3) + ruffle * 0.5 * radius * t ** 4 * math.sin(a * 13 + 1.7)  # (D183: a ruffled rim)
            off = Vector((math.cos(a) * r, math.sin(a) * r, lift))
            off.rotate(__import__("mathutils").Euler((tilt[0], tilt[1], 0.0)))
            verts.append(Vector((centre[0], centre[1], cz)) + off)
            c = Vector(mid).lerp(Vector(rim_c), t ** 1.3) * (1.06 if vein > 0.002 else 1.0)
            if age > 0:
                c = c.lerp(Vector(rgb(176, 156, 70)), age * t ** 2).lerp(Vector(rgb(120, 90, 50)), age * max(0.0, t - 0.85) * 4)
            cols.append(tuple(c))
            uvs.append((0.5 + math.cos(a) * 0.5 * t, 0.5 + math.sin(a) * 0.5 * t))
    for j in range(seg):
        faces.append((0, 1 + j, 1 + j + 1))
    row = seg + 1
    for i in range(rings - 1):
        a0, a1 = 1 + i * row, 1 + (i + 1) * row
        for j in range(seg):
            faces.append((a0 + j, a1 + j, a1 + j + 1, a0 + j + 1))
    v2, f2, c2, u2 = double_sided(verts, faces, cols, uvs, Vector((0, 0, -0.004)))
    mesh_obj(name, v2, f2, tex_mat("LotusPad", "lotuspad_a"), c2, u2)


def lotus_scroll(name, at, height, width, rnd, unroll=0.0):
    """D181, a young lotus leaf rising from the water still rolled up (a scroll, its two halves curled in to the
    midrib), or half unrolled (`unroll` 0..1): a fresh pale yellow-green, on its stalk."""
    x, y = at[0], at[1]
    k.cyl(name + "Stalk", 0.009, height + 0.45, (x, y, WATER_Z + height / 2 - 0.22), k.mat("RealLotusStalk", rgb(110, 140, 70)), verts=8)
    rows, cols = 10, 12
    verts, faces, colours = [], [], []
    base = Vector((x, y, WATER_Z + height))
    for i in range(rows + 1):
        t = i / rows  # (along the leaf, upward)
        hw = width * math.sin(math.pi * min(1.0, t * 0.9 + 0.1)) ** 0.7
        for j in range(cols + 1):
            u = -1 + 2 * j / cols
            turns = (1.0 - unroll) * 1.6 + 0.15
            ang = u * turns * math.pi
            rad = hw * (0.18 + 0.82 * (1 - abs(u) * (1 - unroll) * 0.7)) * (0.35 + 0.65 * unroll)
            p = base + Vector((math.sin(ang) * rad, (1 - math.cos(ang)) * rad * 0.6, t * width * 2.2 * (1 - 0.4 * unroll)))
            verts.append(p)
            colours.append(tuple(Vector(rgb(150, 182, 86)).lerp(Vector(rgb(110, 150, 70)), abs(u)) * (0.9 + 0.12 * t)))
    for i in range(rows):
        for j in range(cols):
            a0 = i * (cols + 1) + j
            faces.append((a0, a0 + 1, a0 + cols + 2, a0 + cols + 1))
    v2, f2, c2, _ = double_sided(verts, faces, colours, None, Vector((0.0, 0.0, 0.0)) + Vector((0.002, 0, 0)))
    mesh_obj(name, v2, f2, vmat("LotusYoungLeaf"), c2)

def petal(name, base, up, out, tilt, length, width, cup, cols3, rows=12, cols=9):
    """D183, a real lotus petal: broad and spoon-shaped (widest two-thirds up, a rounded tip with the faintest point),
    deeply concave towards the flower's heart, rising at `tilt` from the flower's axis `up` toward `out`; cream at its
    base flushing pale pink then deep pink at its tip, fine darker veins running up it."""
    up = Vector(up).normalized()
    out = (Vector(out) - up * Vector(out).dot(up)).normalized()
    side = up.cross(out).normalized()
    base_c, mid_c, tip_c = (Vector(c) for c in cols3)
    verts, faces, colours = [], [], []
    for i in range(rows + 1):
        t = i / rows
        a = tilt * (0.75 + 0.25 * t) + 0.18 * max(0.0, t - 0.8) * 5  # (rising, the tip turning out a little)
        d = (up * math.cos(a) + out * math.sin(a)).normalized()
        n = (out * math.cos(a) - up * math.sin(a)).normalized()  # (the petal's back)
        if i == 0:
            axis = Vector(base)
        else:
            axis = prev + d * (length / rows)
        prev = axis
        hw = width / 2 * max(0.06, math.sin(math.pi * min(1.0, t ** 0.8 * 0.92 + 0.05))) ** 0.6
        if t > 0.68:  # (D183: drawing to a point, like a real lotus petal)
            hw *= max(0.0, 1.0 - ((t - 0.68) / 0.32) ** 1.5)
        for j in range(cols + 1):
            u = -1 + 2 * j / cols
            verts.append(axis + side * u * hw + n * cup * hw * (1 - u * u))
            c = base_c.lerp(mid_c, min(1.0, t / 0.55)) if t < 0.55 else mid_c.lerp(tip_c, min(1.0, (t - 0.55) / 0.45) ** 0.9)
            if abs(math.sin(u * math.pi * 4.0)) < 0.22 and t > 0.15:
                c = c.lerp(tip_c * 0.85, 0.28 * t)
            colours.append(tuple(c * (0.94 + 0.06 * (1 - abs(u)))))
    for i in range(rows):
        for j in range(cols):
            a0 = i * (cols + 1) + j
            faces.append((a0, a0 + 1, a0 + cols + 2, a0 + cols + 1))
    v2, f2, c2, _ = double_sided(verts, faces, colours, None, out * 0.0015)
    mesh_obj(name, v2, f2, vmat("LotusPetal"), c2)

def curved_stalk(name, base, top, bow, r=0.011, col=None):
    """D183: a lotus stalk curving gracefully from the water up to its leaf, flower or pod (a cubic curve bowed
    sideways by `bow`, a 2-vector), a little thicker at the water. Returns the direction at its top."""
    base, top = Vector(base), Vector(top)
    h = top.z - base.z
    side = Vector((bow[0], bow[1], 0.0))
    p1 = base + Vector((0, 0, h * 0.4)) + side
    p2 = top - Vector((0, 0, h * 0.35)) - side * 0.5
    pts = []
    for i in range(15):
        t = i / 14
        pts.append(base * (1 - t) ** 3 + p1 * 3 * (1 - t) ** 2 * t + p2 * 3 * (1 - t) * t * t + top * t ** 3)
    ring = 8
    verts, faces = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((1, 0, 0)))
        if a.length < 0.1:
            a = d.cross(Vector((0, 1, 0)))
        a.normalize()
        b = d.cross(a).normalized()
        rr = r * (1.25 - 0.35 * i / 14)
        for j in range(ring):
            ang = j * math.tau / ring
            verts.append(p + (a * math.cos(ang) + b * math.sin(ang)) * rr)
    for i in range(len(pts) - 1):
        for j in range(ring):
            faces.append((i * ring + j, i * ring + (j + 1) % ring, (i + 1) * ring + (j + 1) % ring, (i + 1) * ring + j))
    bottom = pts[0] - Vector((0, 0, 0.5))
    verts += [bottom + (verts[j] - pts[0]) for j in range(ring)]
    for j in range(ring):
        faces.append((len(verts) - ring + j, j, (j + 1) % ring, len(verts) - ring + (j + 1) % ring))
    mesh_obj(name, verts, faces, k.mat("RealLotusStalk", col or rgb(138, 170, 92)))
    return (pts[-1] - pts[-3]).normalized()


def lotus_flower(name, at, size, rnd, state="open", bow=(0.0, 0.0)):
    """D183, a real lotus blossom (the owner: "the lotus blossom doesn't look realistic"): a deep bowl of broad spoon
    petals in three overlapping whorls (the inner near upright, the outer opening wider), a flat-topped yellow-green
    seed head (an upturned cone, its seeds set in its top) ringed by a dense fluffy collar of stamens, held on its
    stalk and leaning a little. Stages: "opening" (a tall cup still closed round the heart), "half", "open",
    "fading" (most petals gone, the last ones splayed and drooping, the seed head grown big, green-brown, a few fallen
    petals floating). Each its own size."""
    top = Vector(at)
    tipdir = curved_stalk(name + "Stalk", (at[0] - bow[0] * 0.6, at[1] - bow[1] * 0.6, WATER_Z), at, bow, 0.01 * size)
    lean = (tipdir * 0.6 + Vector((0, 0, 0.4))).normalized()
    cream, pale, deep = rgb(250, 222, 232), rgb(240, 150, 186), rgb(222, 78, 136)  # (D183: a saturated pink, paler at the base)
    spread = {"opening": 0.45, "half": 0.75, "open": 1.0, "fading": 1.6}[state]
    keep = 0.35 if state == "fading" else 1.0
    s = 0.15 * size
    whorls = ((7, 1.0, 1.0, 0.8), (6, 0.66, 0.95, 0.76), (5, 0.36, 0.85, 0.66))  # (count, tilt, length, width: fewer, broader)
    for w, (n, tilt, ln, wd) in enumerate(whorls):
        for j in range(n):
            if rnd.random() > keep and w < 2:
                continue
            yaw = j * math.tau / n + w * 0.33 + rnd.uniform(-0.08, 0.08)
            out = Vector((math.cos(yaw), math.sin(yaw), 0.0))
            sz = rnd.uniform(0.9, 1.08)
            tl = min(1.55, tilt * spread * rnd.uniform(0.92, 1.08))
            petal(f"{name}P{w}_{j}", top + lean * 0.01 + out * 0.012 * (2 - w), lean, out, tl, s * ln * sz, s * wd * sz,
                  0.55 if state != "fading" else 0.35, (cream, pale, deep))
    head_r = (0.42 if state == "fading" else 0.3) * s
    head_col = rgb(150, 146, 74) if state == "fading" else rgb(206, 204, 96)
    k.cyl(name + "Pod", head_r * 0.55, 0.3 * s, tuple(top + lean * 0.16 * s), k.mat("RealSeedPod__vcol", head_col), verts=16, r2=head_r)  # (an upturned cone: wide flat top)
    for j in range(13):  # (the seeds set in its flat top)
        a = j * math.tau / 9 if j < 9 else (j - 9) * math.tau / 4 + 0.4
        rr = head_r * (0.72 if j < 9 else 0.32)
        k.cyl(name + "Seed", head_r * 0.14, 0.006, tuple(top + lean * 0.31 * s + Vector((math.cos(a) * rr, math.sin(a) * rr, 0))),
              k.mat("RealPodSeed", rgb(120, 118, 50) if state != "fading" else rgb(70, 60, 40)), verts=6)
    if state != "fading":
        for j in range(60):  # (the stamens: a dense fluffy collar round the seed head)
            a = j * math.tau / 60 + rnd.uniform(-0.05, 0.05)
            ln = s * rnd.uniform(0.22, 0.32)
            base = top + lean * 0.08 * s + Vector((math.cos(a), math.sin(a), 0)) * head_r * 0.9
            d = (Vector((math.cos(a), math.sin(a), 0)) * 0.55 + lean * 0.85).normalized()
            k.cyl(name + "Filament", 0.0016, ln, tuple(base + d * ln / 2), k.mat("RealFilament", rgb(246, 236, 190)), verts=4,
                  rot=(0, math.acos(max(-1, min(1, d.z))), math.atan2(d.y, d.x)))
            k.blob(name + "Anther", (0.006, 0.006, 0.012), tuple(base + d * ln), k.mat("RealAnther", rgb(244, 196, 60)), subdiv=1)
    else:
        for j in range(4):
            a = rnd.uniform(0, math.tau)
            p = Vector((at[0] + math.cos(a) * rnd.uniform(0.2, 0.5), at[1] + math.sin(a) * rnd.uniform(0.2, 0.5), WATER_Z + 0.012))
            petal(f"{name}Fallen{j}", p, Vector((0.0, 0.0, 1.0)), Vector((math.cos(a), math.sin(a), 0)), 1.52, s * 0.9, s * 0.7, 0.3,
                  (cream, pale, deep))

def lotus_bud(name, at, size, bow=(0.0, 0.0)):
    """A lotus bud: a plump pointed teardrop of closed pink petals on its curving stalk."""
    tipdir = curved_stalk(name + "Stalk", (at[0] - bow[0] * 0.6, at[1] - bow[1] * 0.6, WATER_Z), at, bow, 0.009)
    o = k.lathe(name, [(0, 0), (0.035 * size, 0.02 * size), (0.055 * size, 0.07 * size), (0.045 * size, 0.13 * size), (0.02 * size, 0.18 * size),
                       (0, 0.21 * size)], at, vmat("LotusBud"), verts=16)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((tipdir * 0.5 + Vector((0, 0, 0.5))).normalized())
    me = o.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for li, loop in enumerate(me.loops):
        z = me.vertices[loop.vertex_index].co.z / (0.21 * size)
        c = Vector(rgb(214, 224, 160)).lerp(Vector(rgb(240, 150, 186)), min(1.0, z * 1.6)).lerp(Vector(rgb(222, 80, 136)), max(0.0, z - 0.6) * 2.5)
        attr.data[li].color_srgb = (c.x, c.y, c.z, 1.0)
    me.color_attributes.active_color = attr

def lotus(rnd):
    """D183, after the owner's lotus reference (taken as a mood, never copied): round leaves without a notch, some
    floating flat on the water, many raised high on tall curving stalks, tilted every way, their rims ruffled, a fresh
    light green; flowers held up on curving stalks (each its own size and stage), pointed buds, green seed heads
    nodding on their stalks; young rolled leaves. Nothing standing is placed where its stalk would pass through a
    floating leaf (the owner: "the stalks grow through the leaves on the water")."""
    floating = []
    tries = 0
    while len(floating) < 16 and tries < 800:
        tries += 1
        a = rnd.uniform(-0.25, math.pi + 0.25)
        r = rnd.uniform(0.25, 0.92)
        x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
        rad = rnd.choice((rnd.uniform(0.12, 0.2), rnd.uniform(0.2, 0.3), rnd.uniform(0.3, 0.4)))
        if any((Vector((x, y)) - Vector((px, py))).length < (rad + pr) * 0.95 for px, py, pr in floating):
            continue
        floating.append((x, y, rad))
        lotus_pad(f"LotusPad{len(floating)}", (x, y, WATER_Z + 0.008), rad, rnd.uniform(0, math.tau), rnd,
                  age=rnd.choice((0.0, 0.0, 0.0, rnd.uniform(0.3, 0.8))), ruffle=rnd.uniform(0.0, 0.03))
    standing = []

    def free_spot(min_gap=0.2):
        for _ in range(300):
            a = rnd.uniform(-0.2, math.pi + 0.2)
            r = rnd.uniform(0.2, 0.88)
            x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
            if any((Vector((x, y)) - Vector((px, py))).length < pr + 0.06 for px, py, pr in floating):
                continue
            if any((Vector((x, y)) - Vector(q)).length < min_gap for q in standing):
                continue
            standing.append((x, y))
            return x, y
        return None

    def bow():
        a = rnd.uniform(0, math.tau)
        m = rnd.uniform(0.05, 0.18)
        return (math.cos(a) * m, math.sin(a) * m)

    for i in range(7):  # (big leaves raised high on curving stalks, tilted, ruffled)
        sp = free_spot(0.35)
        if sp is None:
            break
        h = rnd.uniform(0.35, 0.85)
        b = bow()
        top = (sp[0] + b[0] * 0.6, sp[1] + b[1] * 0.6, WATER_Z + h)
        curved_stalk(f"LeafStalk{i}", (sp[0], sp[1], WATER_Z), top, b, 0.012)
        lotus_pad(f"StandingLeaf{i}", top, rnd.uniform(0.22, 0.36), rnd.uniform(0, math.tau), rnd, cup=rnd.uniform(0.04, 0.14),
                  greens=rnd.choice(PAD_GREENS[:3]), ruffle=rnd.uniform(0.04, 0.09), tilt=(rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6)))
    states = ["open", "open", "half", "opening", "fading", "open", "half"]
    rnd.shuffle(states)
    for i, st in enumerate(states):
        sp = free_spot()
        if sp is None:
            break
        b = bow()
        h = rnd.uniform(0.18, 0.55) if i else 0.04  # (one floating low on the water)
        lotus_flower(f"Lotus{i}", (sp[0] + b[0] * 0.6, sp[1] + b[1] * 0.6, WATER_Z + h), rnd.uniform(1.0, 1.6), rnd, st, b)
    for i in range(4):
        sp = free_spot()
        if sp is None:
            break
        b = bow()
        lotus_bud(f"Bud{i}", (sp[0] + b[0] * 0.6, sp[1] + b[1] * 0.6, WATER_Z + rnd.uniform(0.25, 0.55)), rnd.uniform(0.9, 1.3), b)
    for i in range(2):  # (green seed heads nodding on their stalks)
        sp = free_spot()
        if sp is None:
            break
        b = (rnd.uniform(0.12, 0.2), 0.0)
        top = Vector((sp[0] + b[0], sp[1], WATER_Z + rnd.uniform(0.2, 0.35)))
        curved_stalk(f"SeedStalk{i}", (sp[0], sp[1], WATER_Z), top, b, 0.008)
        r = rnd.uniform(0.04, 0.06)
        k.cyl(f"SeedHead{i}", r * 0.55, r * 0.9, tuple(top + Vector((0.01, 0, 0.0))), k.mat("RealSeedHead", rgb(150, 182, 92)), verts=14, r2=r,
              rot=(0, 0.9, 0))
        for j in range(7):
            aa = j * math.tau / 6
            rr = 0.0 if j == 6 else r * 0.6
            k.cyl(f"SeedHole{i}", r * 0.13, 0.004, tuple(top + Vector((0.01 + 0.35 * r, math.cos(aa) * rr, math.sin(aa) * rr * 0.7 + 0.03 * r))),
                  k.mat("RealPodSeed", rgb(90, 104, 50)), verts=6, rot=(0, 0.9, 0))
    for i in range(4):  # (young leaves rising rolled up)
        sp = free_spot()
        if sp is None:
            break
        lotus_scroll(f"Scroll{i}", sp, rnd.uniform(0.12, 0.3), rnd.uniform(0.04, 0.06), rnd, unroll=rnd.uniform(0.0, 0.3))

# --- under the water, the reeds ----------------------------------------------------------------------------------------

def weeds(rnd):
    for i in range(48):  # (D181: fuller, so they show through the clear water)
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.15, 0.88)
        x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
        z = -0.45 * max(0.0, 1 - r * r) ** 0.7
        h = min(0.42, WATER_Z - z - 0.04)
        k.crossed_card(f"Weed{i}", "waterweed_a", (rnd.uniform(0.3, 0.5), h * rnd.uniform(0.7, 1.0)), (x, y, z), yaw=rnd.uniform(0, 3), normal_up=0.2)


def blade(name, base, yaw, lean, length, width, col_lo, col_hi):
    """A reed blade: a long thin tapering strip, bending out with its length."""
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    out = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    verts, faces, cols = [], [], []
    n = 6
    for i in range(n + 1):
        t = i / n
        p = Vector(base) + out * lean * length * t * t + Vector((0, 0, length * t))
        w = width * (1 - t) ** 0.8
        verts += [p - side * w / 2, p + side * w / 2]
        c = tuple(Vector(col_lo).lerp(Vector(col_hi), t))
        cols += [c, c]
    for i in range(n):
        faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    v2, f2, c2, _ = double_sided(verts, faces, cols, None, out * 0.002)
    mesh_obj(name, v2, f2, vmat("ReedBlade"), c2)


def reeds(rnd):
    for cl, ang in enumerate((0.55, 1.05, 1.45, 2.2, 2.65)):
        cx, cy = math.cos(ang) * (RX + 0.25), CY + math.sin(ang) * (RY + 0.25)
        for b in range(14):
            yaw = rnd.uniform(0, math.tau)
            blade(f"Reed{cl}_{b}", (cx + rnd.uniform(-0.12, 0.12), cy + rnd.uniform(-0.1, 0.1), 0.02), yaw, rnd.uniform(0.1, 0.35),
                  rnd.uniform(0.6, 1.1), 0.035, rgb(70, 110, 52), rgb(150, 170, 90))
        if cl % 2 == 0:
            for c in range(3):  # (cattails)
                x, y = cx + rnd.uniform(-0.1, 0.1), cy + rnd.uniform(-0.08, 0.08)
                h = rnd.uniform(0.8, 1.1)
                k.cyl(f"CattailStem{cl}_{c}", 0.008, h, (x, y, h / 2), k.mat("CattailStem", rgb(110, 132, 70)), verts=6)
                k.cyl(f"Cattail{cl}_{c}", 0.03, 0.16, (x, y, h - 0.06), k.mat("Cattail", rgb(110, 70, 44)), verts=10)


def deck(kt):
    ry = RY
    for i in range(5):
        k.box("DeckPlank", (0.24, 1.2, 0.08), (0.7 + i * 0.26, -ry + 0.25, 0.3), kt.rnd.choice(kt.planks), bevel=0.02, segments=2)
    for x in (0.62, 1.78):
        for y in (-ry - 0.25, -ry + 0.75):
            wo.post(kt, x, y, -0.25, 0.48, size=0.12)
    k.lathe("FishBasket", [(0, 0), (0.18, 0), (0.24, 0.16), (0.2, 0.3), (0.12, 0.34), (0, 0.34)], (1.0, -ry + 0.05, 0.34), kt.basket, verts=14)
    k.lathe("FeedPail", [(0, 0), (0.15, 0), (0.18, 0.24), (0, 0.24)], (1.55, -ry + 0.35, 0.34), kt.wood, verts=14)
    k.blob("Feed", (0.28, 0.28, 0.05), (1.55, -ry + 0.35, 0.58), k.mat("Soybeans", (0.92, 0.82, 0.52)), subdiv=1)


def farm_fish_pond():
    k.reset()
    kt = wo.Kit(85)
    rnd = random.Random(181)
    bed(rnd)
    water()
    rim(rnd)
    weeds(rnd)
    lotus(rnd)
    reeds(rnd)
    deck(kt)
    return "farm_fish_pond"


# --- the koi -----------------------------------------------------------------------------------------------------------

def koi(name, pattern, seed):
    """A koi, its head to +X: a smooth body lofted through rounded sections (deepest a third back, the head blunt,
    narrowing to the tail's root), a forked tail fin, the dorsal ridge, two pectoral fins, eyes; painted by pattern."""
    k.reset()
    rnd = random.Random(seed)
    L = 0.45
    ring, segs = 12, 18
    verts, faces, cols = [], [], []
    sd = Vector((seed * 1.3, seed * 0.7, 2.0))

    def colour_at(p, t):
        n = noise.noise(p * 14.0 + sd)
        if pattern == "kohaku":
            base, patch = rgb(246, 242, 234), rgb(214, 52, 34)
            return patch if (n > 0.05 and p.z > -0.01 and 0.08 < t < 0.85) else base
        if pattern == "ogon":
            return tuple(Vector(rgb(236, 188, 70)).lerp(Vector(rgb(250, 224, 130)), 0.5 + 0.5 * noise.noise(p * 6.0 + sd)))
        base, red, black = rgb(244, 240, 232), rgb(206, 50, 34), rgb(30, 28, 30)
        if n > 0.25:
            return black
        if n < -0.15 and p.z > -0.01:
            return red
        return base if p.z > -0.015 else rgb(226, 222, 214)

    for i in range(segs + 1):
        t = i / segs  # (0 the head, 1 the tail's root)
        x = L / 2 - L * 0.82 * t
        r = 0.055 * (math.sin(math.pi * min(1.0, (t + 0.08) / 1.0)) ** 0.7) * (1 - 0.55 * t ** 2) + 0.006
        for j in range(ring):
            a = j * math.tau / ring
            p = Vector((x, math.cos(a) * r * 0.78, math.sin(a) * r))
            verts.append(p)
            c = colour_at(p, t)
            shade = 0.82 + 0.18 * max(0.0, math.sin(a))
            cols.append(tuple(Vector(c) * shade))
    for i in range(segs):
        for j in range(ring):
            a0 = i * ring + j
            faces.append((a0, a0 + ring, i * ring + ring + (j + 1) % ring, i * ring + (j + 1) % ring))
    nose = len(verts)
    verts.append(Vector((L / 2 + 0.012, 0, -0.004)))
    cols.append(colour_at(Vector((L / 2, 0, 0)), 0.0))
    for j in range(ring):
        faces.append((nose, (j + 1) % ring, j))
    tail = len(verts)
    verts.append(Vector((L / 2 - L * 0.82 - 0.004, 0, 0)))
    cols.append(cols[segs * ring])
    for j in range(ring):
        faces.append((tail, segs * ring + j, segs * ring + (j + 1) % ring))
    mesh_obj("KoiBody", verts, faces, vmat("KoiBody"), cols)
    fin_col = rgb(250, 236, 222) if pattern != "ogon" else rgb(246, 210, 110)

    def fin(fname, pts, col):
        vv = [Vector(p) for p in pts]
        ff = [tuple(range(len(vv)))]
        v2, f2, c2, _ = double_sided(vv, ff, [col] * len(vv), None, Vector((0, 0.002, 0)))
        mesh_obj(fname, v2, f2, vmat("KoiFin"), c2)

    tx = L / 2 - L * 0.82
    fin("KoiTail", [(tx + 0.01, 0, 0.01), (tx - 0.1, 0, 0.07), (tx - 0.07, 0, 0.0), (tx - 0.1, 0, -0.06), (tx + 0.01, 0, -0.01)], fin_col)
    fin("KoiDorsal", [(0.08, 0, 0.05), (0.02, 0, 0.085), (-0.12, 0, 0.05), (-0.1, 0, 0.035)], fin_col)
    for s in (-1, 1):
        fin(f"KoiPectoral{s}", [(0.11, s * 0.035, -0.03), (0.06, s * 0.1, -0.05), (0.04, s * 0.07, -0.04), (0.09, s * 0.035, -0.035)], fin_col)
        k.blob(f"KoiEye{s}", (0.008, 0.006, 0.008), (L / 2 - 0.045, s * 0.03, 0.012), k.mat("KoiEye", rgb(20, 18, 20)), subdiv=1)
    return name


# --- D186: life for the rivers and lakes (placed by src/world/water/river_life.gd) ----------------------------------

def lotus_cluster(name, seed):
    """A clump of lotus for a river's or lake's shallows, its centre at the water's surface (z 0): floating pads and
    raised leaves of every size, flowers at random stages, buds, a seed head; every piece its own."""
    global WATER_Z
    k.reset()
    rnd = random.Random(seed)
    old = WATER_Z
    WATER_Z = 0.0
    placed = []
    for i in range(rnd.randint(8, 14)):
        for _ in range(80):
            a, r = rnd.uniform(0, math.tau), rnd.uniform(0.0, 1.25)
            x, y = math.cos(a) * r, math.sin(a) * r
            rad = rnd.uniform(0.12, 0.36)
            if all((Vector((x, y)) - Vector((px, py))).length > (rad + pr) * 0.9 for px, py, pr in placed):
                placed.append((x, y, rad))
                lotus_pad(f"LotusPad{i}", (x, y, 0.008), rad, rnd.uniform(0, math.tau), rnd, age=rnd.choice((0.0, 0.0, rnd.uniform(0.3, 0.7))),
                          ruffle=rnd.uniform(0.0, 0.03))
                break
    spots = []
    for _ in range(200):
        a, r = rnd.uniform(0, math.tau), rnd.uniform(0.1, 1.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        if all((Vector((x, y)) - Vector((px, py))).length > pr + 0.05 for px, py, pr in placed) and all(
                (Vector((x, y)) - Vector(q)).length > 0.2 for q in spots):
            spots.append((x, y))
    rnd.shuffle(spots)
    n = 0

    def bow():
        a = rnd.uniform(0, math.tau)
        m = rnd.uniform(0.05, 0.16)
        return (math.cos(a) * m, math.sin(a) * m)

    for i in range(rnd.randint(1, 3)):
        if n >= len(spots):
            break
        x, y = spots[n]; n += 1
        b = bow()
        h = rnd.uniform(0.3, 0.75)
        top = (x + b[0] * 0.6, y + b[1] * 0.6, h)
        curved_stalk(f"LeafStalk{i}", (x, y, 0.0), top, b, 0.012)
        lotus_pad(f"StandingLeaf{i}", top, rnd.uniform(0.2, 0.34), rnd.uniform(0, math.tau), rnd, cup=rnd.uniform(0.04, 0.14),
                  greens=rnd.choice(PAD_GREENS[:3]), ruffle=rnd.uniform(0.04, 0.09), tilt=(rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6)))
    for i in range(rnd.randint(1, 3)):
        if n >= len(spots):
            break
        x, y = spots[n]; n += 1
        b = bow()
        lotus_flower(f"Lotus{i}", (x + b[0] * 0.6, y + b[1] * 0.6, rnd.uniform(0.18, 0.5)), rnd.uniform(1.0, 1.6), rnd,
                     rnd.choice(("open", "open", "half", "opening", "fading")), b)
    for i in range(rnd.randint(0, 2)):
        if n >= len(spots):
            break
        x, y = spots[n]; n += 1
        b = bow()
        lotus_bud(f"Bud{i}", (x + b[0] * 0.6, y + b[1] * 0.6, rnd.uniform(0.25, 0.5)), rnd.uniform(0.9, 1.3), b)
    WATER_Z = old
    return name


def weed_clump(name, seed):
    """Waterweed for a river's or lake's bed: fronds of every height, crossed cards, rising from z 0."""
    k.reset()
    rnd = random.Random(seed)
    for i in range(rnd.randint(4, 7)):
        a, r = rnd.uniform(0, math.tau), rnd.uniform(0, 0.35)
        k.crossed_card(f"Weed{i}", "waterweed_a", (rnd.uniform(0.3, 0.55), rnd.uniform(0.3, 0.7)), (math.cos(a) * r, math.sin(a) * r, 0.0),
                       yaw=rnd.uniform(0, 3), normal_up=0.2)
    return name


def duck(name, seed):
    """A spot-billed duck (karugamo), its head to +X, floating with its waterline at z 0: a boat-shaped body of
    mottled browns, paler cheeks with a dark eye stripe, a black bill with a yellow tip, a blue wing patch, a short
    tail; painted in vertex colours."""
    k.reset()
    rnd = random.Random(seed)
    ring, segs = 14, 16
    L = 0.42
    verts, faces, cols = [], [], []
    sd = Vector((seed, seed * 0.5, 1.0))
    for i in range(segs + 1):
        t = i / segs
        x = L / 2 - L * t
        r = 0.11 * math.sin(math.pi * min(1.0, 0.12 + t * 0.85)) ** 0.6 + 0.01
        for j in range(ring):
            a = j * math.tau / ring
            y, z = math.cos(a) * r * 0.85, math.sin(a) * r * (0.7 if math.sin(a) > 0 else 0.55) + 0.02
            p = Vector((x, y, z))
            verts.append(p)
            n = noise.noise(p * 40.0 + sd)
            c = Vector(rgb(118, 96, 70)).lerp(Vector(rgb(70, 56, 44)), 0.5 + 0.5 * n)
            if abs(y) > r * 0.6 and 0.45 < t < 0.65 and z > 0.04:
                c = Vector(rgb(60, 80, 150))  # (the blue speculum)
            if z < 0.0:
                c = c * 0.8
            cols.append(tuple(c))
    for i in range(segs):
        for j in range(ring):
            a0 = i * ring + j
            faces.append((a0, a0 + ring, i * ring + ring + (j + 1) % ring, i * ring + (j + 1) % ring))
    mesh_obj("DuckBody", verts, faces, vmat("DuckBody"), cols)
    hx = L / 2 - 0.02
    k.blob("DuckNeck", (0.07, 0.06, 0.12), (hx, 0, 0.12), k.mat("RealDuckNeck", rgb(104, 86, 64)), subdiv=2)
    head = k.blob("DuckHead", (0.1, 0.075, 0.085), (hx + 0.03, 0, 0.2), k.mat("RealDuckHead", rgb(190, 176, 150)), subdiv=2)
    k.blob("DuckCap", (0.09, 0.06, 0.03), (hx + 0.02, 0, 0.235), k.mat("RealDuckCap", rgb(62, 50, 40)), subdiv=2)
    for s_ in (-1, 1):
        k.blob(f"DuckStripe{s_}", (0.06, 0.006, 0.012), (hx + 0.04, s_ * 0.037, 0.2), k.mat("RealDuckStripe", rgb(50, 40, 34)), subdiv=1)
        k.blob(f"DuckEye{s_}", (0.008, 0.005, 0.008), (hx + 0.05, s_ * 0.036, 0.205), k.mat("RealDuckEye", rgb(16, 14, 14)), subdiv=1)
    k.blob("DuckBill", (0.07, 0.03, 0.016), (hx + 0.1, 0, 0.19), k.mat("RealDuckBill", rgb(36, 34, 32)), subdiv=2)
    k.blob("DuckBillTip", (0.02, 0.024, 0.012), (hx + 0.135, 0, 0.19), k.mat("RealDuckBillTip", rgb(232, 196, 60)), subdiv=1)
    k.blob("DuckTail", (0.07, 0.05, 0.03), (-L / 2 - 0.02, 0, 0.08), k.mat("RealDuckTail", rgb(56, 46, 38)), rot=(0, -0.4, 0), subdiv=2)
    return name


def export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_extras=True,
                              export_materials="EXPORT", export_image_format="AUTO", export_vertex_color="ACTIVE",
                              export_texcoords=True, export_normals=True)
    print("EXPORTED", path)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args or "farm_fish_pond" in args:
        export(os.path.join(OUT, farm_fish_pond() + ".glb"))
    for name, pattern, seed in (("koi_a", "kohaku", 1), ("koi_b", "ogon", 2), ("koi_c", "showa", 3)):
        if not args or name in args:
            export(os.path.join(OUT, koi(name, pattern, seed) + ".glb"))
    for name, fn, seed in (("lotus_cluster_a", lotus_cluster, 11), ("lotus_cluster_b", lotus_cluster, 12), ("lotus_cluster_c", lotus_cluster, 13),
                           ("weed_clump_a", weed_clump, 21), ("weed_clump_b", weed_clump, 22), ("duck_a", duck, 31)):
        if not args or name in args:
            export(os.path.join(OUT, fn(name, seed) + ".glb"))
