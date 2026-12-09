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
        o = k.blob("Pebble", (s * 1.3, s, s * 0.6), (x, y, z + s * 0.2), k.mat(f"PebbleStone{i % 4}", stones[i % 4]), rot=(0, 0, a), subdiv=2)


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
                   rot=(rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), a + rnd.uniform(-0.4, 0.4)), subdiv=3)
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

PAD_GREENS = (  # (D181: each pad its own green: (middle, rim))
    (rgb(116, 156, 74), rgb(66, 108, 54)),   # fresh
    (rgb(104, 150, 98), rgb(56, 100, 76)),   # blue-green
    (rgb(138, 170, 76), rgb(86, 128, 52)),   # young yellow-green
    (rgb(92, 130, 62), rgb(48, 86, 44)),     # deep
)


def lotus_pad(name, centre, radius, yaw, rnd, z=None, cup=0.0, age=0.0, curl=0.0, greens=None):
    """D181, a detailed lotus pad: a fine round sheet with its notch, raised veins radiating from its pale navel, its
    rim wavy and a little turned up, a waxy face; its own green (lighter in the middle, deeper at the rim), an old one
    yellowing and browning from its rim."""
    rings, seg = 12, 48
    notch = rnd.uniform(0.22, 0.4)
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
            verts.append(Vector((centre[0] + math.cos(a) * r, centre[1] + math.sin(a) * r, cz + lift)))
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

def petal(name, base, yaw, tilt, length, width, cup, base_col, tip_col, rows=10, cols=8):
    """D181, a detailed lotus petal: broad, boat-shaped and cupped, its tip curling a little outward, white at its base
    flushing pink to its tip, fine darker veins running along it."""
    side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    out = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    verts, faces, colours = [], [], []
    vein_col = Vector(tip_col) * 0.82
    for i in range(rows + 1):
        t = i / rows
        a = tilt * (0.4 + 0.6 * t) + 0.25 * max(0.0, t - 0.75) * 4  # (the tip curling outward)
        axis = Vector(base) + out * math.sin(a) * length * t + Vector((0, 0, math.cos(a) * length * t))
        normal = (out * math.cos(a) - Vector((0, 0, math.sin(a)))).normalized()
        hw = width / 2 * math.sin(math.pi * min(1.0, t * 0.82 + 0.1)) ** 0.55
        for j in range(cols + 1):
            u = -1 + 2 * j / cols
            verts.append(axis + side * u * hw - normal * cup * hw * (1 - u * u) * -1)
            c = Vector(base_col).lerp(Vector(tip_col), min(1.0, t ** 0.85 * 1.15))
            if abs(math.sin(u * math.pi * 3.5)) < 0.25 and t > 0.2:  # (the veins)
                c = c.lerp(vein_col, 0.35 * t)
            colours.append(tuple(c * (0.92 + 0.08 * (1 - abs(u)))))
    for i in range(rows):
        for j in range(cols):
            a0 = i * (cols + 1) + j
            faces.append((a0, a0 + 1, a0 + cols + 2, a0 + cols + 1))
    v2, f2, c2, _ = double_sided(verts, faces, colours, None, Vector((0, 0, 0.0)) + out * 0.002)
    mesh_obj(name, v2, f2, vmat("LotusPetal"), c2)

def lotus_flower(name, at, size, rnd, state="open"):
    """A lotus flower in its stage: "opening" (petals still cupped up round the pod), "half", "open" (three rings of
    broad pink-tipped petals spread round the yellow seed pod and its ring of stamens), "fading" (half its petals gone,
    the rest drooping, the pod big and green-brown, a few fallen petals floating)."""
    top = Vector(at)
    k.cyl(name + "Stalk", 0.012 * size, top.z - WATER_Z + 0.5, (at[0], at[1], (top.z + WATER_Z - 0.5) / 2), k.mat("RealLotusStalk", rgb(96, 128, 64)), verts=8)
    white, pink, deep = rgb(252, 240, 244), rgb(236, 128, 170), rgb(218, 92, 146)
    open_ = {"opening": 0.32, "half": 0.6, "open": 1.0, "fading": 1.35}[state]
    keep = 0.5 if state == "fading" else 1.0
    for ring, (n, tilt, ln, w) in enumerate(((8, 1.15, 0.2, 0.15), (8, 0.8, 0.18, 0.14), (6, 0.45, 0.15, 0.12))):
        for j in range(n):
            if rnd.random() > keep:
                continue
            yaw = j * math.tau / n + ring * 0.4 + rnd.uniform(-0.12, 0.12)
            sz = rnd.uniform(0.9, 1.1)
            petal(f"{name}P{ring}_{j}", top + Vector((0, 0, 0.01)), yaw, tilt * open_ * rnd.uniform(0.9, 1.1), ln * size * sz, w * size * sz,
                  0.5, white, deep if ring == 0 else pink)
    pod_r = (0.06 if state == "fading" else 0.045) * size
    pod_col = rgb(150, 150, 70) if state == "fading" else rgb(220, 200, 80)
    k.cyl(name + "Pod", pod_r, 0.05 * size, (at[0], at[1], top.z + 0.05 * size), k.mat("RealSeedPod__vcol", pod_col), verts=14, r2=pod_r * 1.35)
    for j in range(9):  # (the seeds set in the pod's flat top)
        a = j * math.tau / 8
        rr = 0.0 if j == 8 else pod_r * 0.85
        k.cyl(name + "Seed", pod_r * 0.18, 0.008, (at[0] + math.cos(a) * rr, at[1] + math.sin(a) * rr, top.z + 0.076 * size),
              k.mat("RealPodSeed", rgb(150, 140, 60) if state != "fading" else rgb(70, 60, 40)), verts=6)
    if state != "fading":
        for j in range(32):
            a = j * math.tau / 32
            k.cyl(name + "Stamen", 0.0035, 0.04 * size, (at[0] + math.cos(a) * 0.06 * size, at[1] + math.sin(a) * 0.06 * size, top.z + 0.04 * size),
                  k.mat("RealStamen__vcol", rgb(246, 214, 96)), verts=4)
    else:
        for j in range(3):  # (fallen petals floating)
            a = rnd.uniform(0, math.tau)
            p = Vector((at[0] + math.cos(a) * rnd.uniform(0.2, 0.45), at[1] + math.sin(a) * rnd.uniform(0.2, 0.45), WATER_Z + 0.012))
            petal(f"{name}Fallen{j}", p, a, 1.5, 0.16 * size, 0.13 * size, 0.3, white, pink)

def lotus_bud(name, at, size):
    k.cyl(name + "Stalk", 0.01, at[2] - WATER_Z + 0.4, (at[0], at[1], (at[2] + WATER_Z - 0.4) / 2), k.mat("RealLotusStalk", rgb(96, 128, 64)), verts=8)
    o = k.lathe(name, [(0, 0), (0.05 * size, 0.04 * size), (0.07 * size, 0.1 * size), (0.05 * size, 0.17 * size), (0, 0.22 * size)], at,
                vmat("LotusBud"), verts=14)
    me = o.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for li, loop in enumerate(me.loops):
        z = me.vertices[loop.vertex_index].co.z / (0.22 * size)
        c = Vector(rgb(196, 214, 150)).lerp(Vector(rgb(232, 120, 164)), max(0.0, min(1.0, z)) ** 0.8)
        attr.data[li].color_srgb = (c.x, c.y, c.z, 1.0)
    me.color_attributes.active_color = attr


def lotus(rnd):
    """D181, the owner: "the lotus doesn't look realistic; every one its own size and state": pads scattered over the
    back of the pond (the deck's side kept clear), each its own size (small to big), some curling at the rim, some
    yellowing with age; a few big leaves standing on stalks; flowers at every stage, each its own size; closed buds."""
    placed = []
    tries = 0
    while len(placed) < 26 and tries < 600:
        tries += 1
        a = rnd.uniform(-0.25, math.pi + 0.25)  # (the far half and the sides)
        r = rnd.uniform(0.25, 0.92)
        x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
        rad = rnd.choice((rnd.uniform(0.12, 0.2), rnd.uniform(0.2, 0.3), rnd.uniform(0.3, 0.44)))
        if any((Vector((x, y)) - Vector((px, py))).length < (rad + pr) * 0.9 for px, py, pr in placed):
            continue
        placed.append((x, y, rad))
        age = rnd.choice((0.0, 0.0, 0.0, rnd.uniform(0.3, 0.8)))
        curl = rnd.choice((0.0, 0.0, rnd.uniform(0.02, 0.06)))
        lotus_pad(f"LotusPad{len(placed)}", (x, y, WATER_Z + 0.008), rad, rnd.uniform(0, math.tau), rnd, age=age, curl=curl)
    stand = [p for p in placed if p[2] > 0.25][:4]
    for i, (x, y, r) in enumerate(stand):  # (big leaves standing on stalks over their pads' spots)
        h = rnd.uniform(0.3, 0.6)
        ox, oy = x + rnd.uniform(-0.1, 0.1), y + rnd.uniform(-0.1, 0.1)
        k.cyl(f"LeafStalk{i}", 0.012, h + 0.5, (ox, oy, WATER_Z + h / 2 - 0.25), k.mat("RealLotusStalk", rgb(96, 128, 64)), verts=8)
        lotus_pad(f"StandingLeaf{i}", (ox, oy, WATER_Z + h), r * rnd.uniform(0.9, 1.2), rnd.uniform(0, math.tau), rnd, cup=rnd.uniform(0.08, 0.16))
    for i in range(5):  # (young leaves: rolled scrolls rising, and half-unrolled funnels)
        a = rnd.uniform(0.0, math.pi)
        r = rnd.uniform(0.3, 0.85)
        x, y = math.cos(a) * RX * r, CY + math.sin(a) * RY * r
        if i < 3:
            lotus_scroll(f"Scroll{i}", (x, y), rnd.uniform(0.12, 0.3), rnd.uniform(0.04, 0.06), rnd, unroll=rnd.uniform(0.0, 0.25))
        else:
            h = rnd.uniform(0.2, 0.4)
            k.cyl(f"FunnelStalk{i}", 0.01, h + 0.45, (x, y, WATER_Z + h / 2 - 0.22), k.mat("RealLotusStalk", rgb(100, 134, 66)), verts=8)
            lotus_pad(f"Funnel{i}", (x, y, WATER_Z + h), rnd.uniform(0.14, 0.22), rnd.uniform(0, math.tau), rnd, cup=0.42,
                      greens=PAD_GREENS[2])
    states = ["open", "open", "half", "opening", "fading", "open", "half"]
    rnd.shuffle(states)
    spots = [p for p in placed if p not in stand]
    rnd.shuffle(spots)
    for i, st in enumerate(states):
        if i >= len(spots):
            break
        x, y, r = spots[i]
        lotus_flower(f"Lotus{i}", (x + r * 0.5, y, WATER_Z + rnd.uniform(0.22, 0.42)), rnd.uniform(1.0, 1.7), rnd, st)
    for i in range(4):
        if len(states) + i >= len(spots):
            break
        x, y, r = spots[len(states) + i]
        lotus_bud(f"Bud{i}", (x - r * 0.4, y, WATER_Z + rnd.uniform(0.25, 0.45)), rnd.uniform(0.8, 1.3))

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
