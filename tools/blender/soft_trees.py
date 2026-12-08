"""Soft, cute trees (the owner, 8 Dec: "redraw the tree art... the footprint, the ground, the leaf, everything; a
better, cuter, softer version", in the spirit of Hay Day mixed with old Japan; D88). Each tree:

  - a round grassy patch at its foot (a soft-edged disc, a few tufts and pebbles): it sits on the world like a piece;
  - a chunky, gently curved trunk with root flares, a couple of short branches;
  - a crown of soft, lumpy puffs in three tones (a darker core, the leaf colour, lighter puffs on top), smooth shaded
    so the toon light rolls over them; seasonal accents (blossom dots, fruit, autumn colours);
  - Japanese shapes: the pine's cloud-pruned pads (niwaki), the keyaki's broom crown, the willow's falling strands.

  blender -b --factory-startup --python tools/blender/soft_trees.py -- [ids]     # nothing: all

Writes the same files as before (assets/models/world/tree_*_a.glb, assets/models/tree_keyaki_a.glb,
assets/models/nature_willow_a.glb), so every place that uses them gets the new look. Pivot at the base centre,
metres, ground z = 0, front -Y in Blender. Polygons: about 3-6k triangles a tree.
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

GRASS = (0.50, 0.66, 0.34)       # (a shade deeper than the world's grass: the patch reads, its edge stays soft)
GRASS_DARK = (0.40, 0.56, 0.27)
SOIL = (0.58, 0.44, 0.32)
PEBBLE = (0.76, 0.72, 0.66)
BARK = (0.52, 0.38, 0.30)
BARK_DARK = (0.40, 0.29, 0.25)


def shade(colour, f):
    return tuple(min(1.0, c * f) for c in colour)


def puff(name, centre, size, mat, rnd, lumps=0.16, freq=1.6, flat=0.82, subdiv=None):
    """A soft lumpy puff: an icosphere pushed out by noise (rounded bumps like clustered leaves), its bottom a little
    flatter, smooth shaded."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    if subdiv is None:  # (big puffs smoother: no facets at game zoom)
        subdiv = 3 if max(size) > 0.45 else 2
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    seed = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), rnd.uniform(0, 50)))
    for v in bm.verts:
        n = v.co.normalized()
        bump = noise.noise(n * freq + seed) * 0.5 + 0.5
        r = 1.0 + lumps * (bump - 0.5) * 2.0
        p = n * r
        if p.z < 0:
            p.z *= flat
        v.co = Vector((p.x * size[0], p.y * size[1], p.z * size[2]))
    bm.to_mesh(mesh)
    bm.free()
    obj.location = centre
    mesh.materials.append(mat)
    for p in mesh.polygons:
        p.use_smooth = True
    return obj


def crown(prefix, puffs, tones, rnd, lumps=0.16):
    """Puffs as (centre, size, layer): layer 0 the core (dark), 1 the leaf colour, 2 the light tops."""
    for i, (c, s, layer) in enumerate(puffs):
        puff(f"{prefix}{i}", Vector(c), s, tones[layer], rnd, lumps=lumps, freq=rnd.uniform(1.3, 2.0))


def trunk(pts, radii, bark, rnd, roots=4):
    from world_objects import limb
    pts = [Vector(p) for p in pts]
    for i in range(len(pts) - 1):
        limb(f"Trunk{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], bark)
    for i in range(roots):  # (round root flares)
        a = i * 2 * math.pi / roots + rnd.uniform(-0.3, 0.3)
        k.blob("Root", (radii[0] * 1.5, radii[0] * 0.7, radii[0] * 0.6),
               (math.cos(a) * radii[0] * 0.9, math.sin(a) * radii[0] * 0.9, 0.06), bark, rot=(0, 0, a), subdiv=2)
    return pts


def branch(start, end, r0, r1, bark):
    from world_objects import limb
    limb("Branch", Vector(start), Vector(end), r0, r1, bark)


def foot(rnd, radius=1.0, soil=False, flowers=None):
    """The round patch the tree stands on: a soft grass disc (a bevelled cylinder), tufts, a pebble or two."""
    g = k.mat("FootGrass", GRASS)
    gd = k.mat("FootGrassDark", GRASS_DARK)
    disc = k.cyl("Foot", radius, 0.06, (0, 0, 0.0), k.mat("FootSoil", SOIL) if soil else g, verts=28)
    bev = disc.modifiers.new("Soft", "BEVEL")
    bev.width, bev.segments = 0.03, 3
    for i in range(rnd.randint(4, 6)):  # (tufts: little cone clumps)
        a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.55, radius * 0.95)
        for j in range(3):
            o = Vector((math.cos(a) * r + rnd.uniform(-0.06, 0.06), math.sin(a) * r + rnd.uniform(-0.06, 0.06), 0.03))
            k.cyl("Tuft", 0.05, rnd.uniform(0.16, 0.26), (o.x, o.y, o.z + 0.1), gd if j % 2 else g, verts=5, r2=0.0,
                  rot=(rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 0))
    for i in range(rnd.randint(1, 2)):
        a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.6, radius * 0.9)
        k.blob("Pebble", (0.16, 0.12, 0.08), (math.cos(a) * r, math.sin(a) * r, 0.04), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    if flowers:
        fm = k.mat("FootFlower", flowers)
        for i in range(5):
            a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(radius * 0.4, radius * 0.92)
            k.blob("Flower", (0.07, 0.07, 0.04), (math.cos(a) * r, math.sin(a) * r, 0.07), fm, subdiv=1)


def dots(prefix, puffs, mat, rnd, n, size=0.09, top_only=False):
    """Little round accents on the puffs' surfaces (blossoms, fruit)."""
    for i in range(n):
        c, s, _ = puffs[rnd.randrange(len(puffs))]
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(0.0 if top_only else -0.4, 1.0)
        d = Vector((math.cos(a) * math.cos(el) * s[0], math.sin(a) * math.cos(el) * s[1], math.sin(el) * s[2])) * 1.02
        k.blob(f"{prefix}{i}", (size, size, size * 0.9), tuple(Vector(c) + d), mat, subdiv=1)


def tones(base, dark=0.72, light=1.18):
    return [k.mat("CrownCore", shade(base, dark)), k.mat("Crown", base), k.mat("CrownLight", shade(base, light))]


# --- the trees --------------------------------------------------------------------------------------------------------

def tree_sakura_a():
    k.reset()
    rnd = random.Random(201)
    foot(rnd, 1.15, flowers=(0.98, 0.80, 0.86))
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.12, 0, 0.8), (0.02, 0.04, 1.45), (0.18, 0, 1.9)], [0.22, 0.17, 0.14, 0.1], bark, rnd)
    branch((0.05, 0.03, 1.4), (-0.75, 0.15, 1.95), 0.09, 0.05, bark)
    branch((0.12, 0, 1.6), (0.85, -0.1, 2.0), 0.08, 0.045, bark)
    pink = (0.98, 0.76, 0.84)
    p = [((0, 0, 2.3), (1.0, 0.95, 0.7), 0), ((-0.85, 0.1, 2.15), (0.75, 0.7, 0.55), 1), ((0.9, -0.1, 2.2), (0.75, 0.7, 0.55), 1),
         ((0.1, 0.75, 2.25), (0.7, 0.65, 0.5), 1), ((0.05, -0.75, 2.3), (0.7, 0.65, 0.5), 1), ((-0.35, 0.2, 2.85), (0.65, 0.6, 0.45), 2),
         ((0.4, -0.15, 2.9), (0.6, 0.55, 0.42), 2), ((0.0, 0.35, 3.05), (0.5, 0.48, 0.38), 2)]
    crown("Blossom", p, tones(pink, 0.86, 1.06), rnd, lumps=0.2)
    dots("Petal", p, k.mat("BlossomWhite", (1.0, 0.95, 0.96)), rnd, 26, size=0.08)
    return "tree_sakura_a", WORLD


def tree_pine_a():
    """A garden pine (matsu) pruned into cloud pads (niwaki): a leaning, twisting trunk and flat round pads of dark
    green needles along its branches."""
    k.reset()
    rnd = random.Random(202)
    foot(rnd, 1.05)
    bark = k.mat("BarkPine", (0.46, 0.34, 0.30), grain=True)
    pts = trunk([(0, 0, 0), (0.3, 0, 0.7), (0.05, 0.05, 1.4), (0.35, 0, 2.1), (0.2, 0, 2.7)], [0.2, 0.16, 0.13, 0.1, 0.07], bark, rnd)
    green = (0.30, 0.50, 0.34)
    t = tones(green, 0.75, 1.22)
    pads = [((-0.8, 0.1, 1.35), (0.7, 0.62, 0.26)), ((0.95, -0.05, 1.75), (0.66, 0.6, 0.25)), ((-0.55, -0.2, 2.25), (0.6, 0.55, 0.24)),
            ((0.75, 0.15, 2.55), (0.55, 0.5, 0.22)), ((0.2, 0.0, 3.0), (0.55, 0.52, 0.28))]
    for i, (c, s) in enumerate(pads):
        branch(pts[min(len(pts) - 1, 1 + i // 2)], (c[0] * 0.8, c[1] * 0.8, c[2] - 0.1), 0.07, 0.04, bark)
        puff(f"PadCore{i}", Vector(c) - Vector((0, 0, 0.05)), (s[0] * 0.95, s[1] * 0.95, s[2] * 0.9), t[0], rnd, lumps=0.12, freq=2.2)
        puff(f"Pad{i}", Vector(c) + Vector((0, 0, 0.06)), s, t[1], rnd, lumps=0.14, freq=2.4)
        puff(f"PadTop{i}", Vector(c) + Vector((0.05, -0.05, s[2] * 0.75)), (s[0] * 0.6, s[1] * 0.6, s[2] * 0.6), t[2], rnd, lumps=0.14, freq=2.4)
    return "tree_pine_a", WORLD


def tree_maple_a():
    k.reset()
    rnd = random.Random(203)
    foot(rnd, 1.05)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.1, 0, 0.75), (-0.04, 0.05, 1.4), (0.08, 0, 1.85)], [0.2, 0.16, 0.13, 0.1], bark, rnd)
    branch((0.0, 0.03, 1.35), (-0.7, 0.1, 1.95), 0.08, 0.04, bark)
    branch((0.05, 0, 1.5), (0.75, -0.05, 2.0), 0.08, 0.04, bark)
    red, orange = (0.90, 0.36, 0.24), (0.97, 0.58, 0.26)
    p = [((0, 0, 2.3), (0.95, 0.9, 0.7), 0), ((-0.8, 0.1, 2.2), (0.68, 0.65, 0.52), 1), ((0.85, -0.05, 2.25), (0.68, 0.65, 0.52), 1),
         ((0.05, 0.7, 2.3), (0.62, 0.6, 0.5), 1), ((0, -0.7, 2.35), (0.62, 0.6, 0.5), 1), ((-0.3, 0.2, 2.85), (0.6, 0.55, 0.44), 2),
         ((0.35, -0.15, 2.9), (0.55, 0.52, 0.42), 2)]
    crown("Leaf", p, [k.mat("MapleCore", shade(red, 0.75)), k.mat("Maple", red), k.mat("MapleLight", orange)], rnd, lumps=0.2)
    leaf = k.mat("FallenMaple", red)
    for i in range(6):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.4, 0.95)
        k.blob("Fallen", (0.09, 0.07, 0.02), (math.cos(a) * r, math.sin(a) * r, 0.07), leaf, rot=(0, 0, a), subdiv=1)
    return "tree_maple_a", WORLD


def tree_persimmon_a():
    k.reset()
    rnd = random.Random(204)
    foot(rnd, 1.0)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.06, 0.02, 0.75), (-0.03, 0, 1.35), (0.03, 0, 1.75)], [0.2, 0.17, 0.14, 0.11], bark, rnd)
    green = (0.50, 0.62, 0.30)
    p = [((0, 0, 2.15), (0.95, 0.9, 0.72), 0), ((-0.75, 0.1, 2.05), (0.66, 0.62, 0.52), 1), ((0.8, -0.1, 2.1), (0.66, 0.62, 0.52), 1),
         ((0.05, 0.7, 2.15), (0.62, 0.58, 0.5), 1), ((0, -0.68, 2.2), (0.6, 0.58, 0.5), 1), ((0.05, 0.05, 2.75), (0.62, 0.58, 0.46), 2)]
    crown("Leaf", p, tones(green), rnd)
    fruit = k.mat("Persimmon", (0.98, 0.55, 0.20))
    calyx = k.mat("Calyx", (0.36, 0.44, 0.22))
    for i in range(12):
        c, s, _ = p[1 + i % 5]
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(-0.3, 0.5)
        q = Vector(c) + Vector((math.cos(a) * math.cos(el) * s[0], math.sin(a) * math.cos(el) * s[1], math.sin(el) * s[2])) * 1.03
        k.blob("Fruit", (0.15, 0.15, 0.13), tuple(q), fruit, subdiv=2)
        k.cyl("Calyx", 0.05, 0.025, (q.x, q.y, q.z + 0.07), calyx, verts=5)
    return "tree_persimmon_a", WORLD


def tree_ginkgo_a():
    k.reset()
    rnd = random.Random(205)
    foot(rnd, 1.0)
    bark = k.mat("Bark", (0.56, 0.46, 0.38), grain=True)
    trunk([(0, 0, 0), (0.04, 0, 1.2), (0, 0.03, 2.3), (0.02, 0, 3.2)], [0.2, 0.16, 0.12, 0.07], bark, rnd)
    gold = (0.98, 0.80, 0.30)
    p = [((0, 0, 1.75), (0.95, 0.9, 0.6), 0), ((0.3, -0.25, 2.35), (0.75, 0.7, 0.55), 1), ((-0.3, 0.2, 2.5), (0.72, 0.68, 0.55), 1),
         ((0, 0, 3.05), (0.6, 0.56, 0.52), 1), ((0, 0, 3.6), (0.42, 0.4, 0.42), 2), ((0.25, 0.2, 2.9), (0.4, 0.38, 0.36), 2)]
    crown("Leaf", p, tones(gold, 0.82, 1.08), rnd)
    leaf = k.mat("FallenGinkgo", gold)
    for i in range(9):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.3, 0.92)
        k.blob("Fallen", (0.08, 0.08, 0.02), (math.cos(a) * r, math.sin(a) * r, 0.07), leaf, rot=(0, 0, a), subdiv=1)
    return "tree_ginkgo_a", WORLD


def tree_plum_a():
    k.reset()
    rnd = random.Random(206)
    foot(rnd, 0.95, flowers=(1.0, 0.92, 0.94))
    bark = k.mat("BarkDark", (0.38, 0.28, 0.25), grain=True)
    trunk([(0, 0, 0), (0.22, 0, 0.55), (0.0, 0.08, 1.05), (0.25, 0, 1.5)], [0.17, 0.14, 0.11, 0.08], bark, rnd)
    branch((0.0, 0.08, 1.0), (-0.7, 0.1, 1.6), 0.06, 0.035, bark)
    branch((0.2, 0, 1.3), (0.8, -0.1, 1.75), 0.06, 0.035, bark)
    pink = (0.97, 0.66, 0.74)
    p = [((-0.7, 0.1, 1.75), (0.5, 0.48, 0.4), 1), ((0.8, -0.1, 1.9), (0.5, 0.48, 0.4), 1), ((0.2, 0.0, 2.05), (0.62, 0.58, 0.46), 0),
         ((0.15, 0.5, 2.25), (0.45, 0.42, 0.36), 2), ((0.1, -0.5, 2.2), (0.45, 0.42, 0.36), 2)]
    crown("Blossom", p, tones(pink, 0.88, 1.08), rnd, lumps=0.24)
    dots("Bloom", p, k.mat("BloomWhite", (1.0, 0.96, 0.95)), rnd, 22, size=0.075)
    return "tree_plum_a", WORLD


def tree_small_round_a():
    k.reset()
    rnd = random.Random(207)
    foot(rnd, 0.75, soil=True)
    for i in range(10):  # (a ring of stones round its bed)
        a = i * 2 * math.pi / 10
        k.blob("Ring", (0.14, 0.11, 0.08), (math.cos(a) * 0.68, math.sin(a) * 0.68, 0.06), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.02, 0, 0.8), (0, 0, 1.3)], [0.12, 0.1, 0.08], bark, rnd, roots=3)
    green = (0.46, 0.66, 0.34)
    p = [((0, 0, 1.75), (0.7, 0.68, 0.6), 0), ((0.25, -0.2, 2.0), (0.5, 0.48, 0.42), 1), ((-0.25, 0.2, 2.05), (0.5, 0.48, 0.42), 1),
         ((0.0, 0.0, 2.25), (0.42, 0.4, 0.36), 2)]
    crown("Leaf", p, tones(green), rnd)
    return "tree_small_round_a", WORLD


def tree_keyaki_a():
    """A keyaki (zelkova): a short trunk opening into many upright limbs and a wide broom-shaped crown."""
    k.reset()
    rnd = random.Random(208)
    foot(rnd, 1.15)
    bark = k.mat("Bark", (0.58, 0.48, 0.40), grain=True)
    trunk([(0, 0, 0), (0, 0, 0.9)], [0.24, 0.2], bark, rnd)
    for i in range(5):
        a = i * 2 * math.pi / 5 + 0.3
        branch((0, 0, 0.85), (math.cos(a) * 0.6, math.sin(a) * 0.6, 1.9), 0.1, 0.05, bark)
    green = (0.42, 0.62, 0.32)
    p = [((0, 0, 2.4), (1.15, 1.1, 0.75), 0)]
    for i in range(6):
        a = i * 2 * math.pi / 6
        p.append(((math.cos(a) * 0.85, math.sin(a) * 0.85, 2.35), (0.62, 0.6, 0.5), 1))
    p += [((0.2, 0.1, 3.0), (0.7, 0.65, 0.48), 2), ((-0.35, -0.2, 2.85), (0.5, 0.48, 0.4), 2)]
    crown("Leaf", p, tones(green), rnd)
    return "tree_keyaki_a", MODELS


def nature_willow_a():
    """A willow (yanagi) by the water: a leaning trunk, a soft dome and long falling strands of pale green."""
    k.reset()
    rnd = random.Random(209)
    foot(rnd, 1.1)
    bark = k.mat("BarkDark", BARK_DARK, grain=True)
    trunk([(0, 0, 0), (0.2, 0, 0.9), (0.1, 0, 1.8), (0.25, 0, 2.4)], [0.22, 0.17, 0.13, 0.1], bark, rnd)
    green = (0.62, 0.76, 0.40)
    t = tones(green, 0.8, 1.12)
    p = [((0.2, 0, 2.95), (0.85, 0.8, 0.45), 0), ((0.25, 0.0, 3.2), (0.62, 0.6, 0.38), 2)]
    crown("Dome", p, t, rnd, lumps=0.14)
    for i in range(26):  # (falling strands: long thin soft capsules hanging from the dome's rim, past it)
        a = i * 2 * math.pi / 26 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(0.85, 1.12)
        length = rnd.uniform(1.4, 2.1)
        top = Vector((0.2 + math.cos(a) * r, math.sin(a) * r, 2.95))
        k.blob("Strand", (0.09, 0.09, length / 2), (top.x, top.y, top.z - length / 2), t[1 if i % 3 else 2], subdiv=1)
    return "nature_willow_a", MODELS


def tree_mikan_a():
    """A mikan (satsuma) tree: low and round, glossy dark leaves hung with little orange fruit."""
    k.reset()
    rnd = random.Random(210)
    foot(rnd, 0.95)
    bark = k.mat("Bark", BARK, grain=True)
    trunk([(0, 0, 0), (0.05, 0, 0.6), (0, 0, 1.0)], [0.15, 0.12, 0.09], bark, rnd, roots=3)
    green = (0.30, 0.52, 0.30)
    p = [((0, 0, 1.45), (0.85, 0.82, 0.62), 0), ((-0.5, 0.1, 1.45), (0.55, 0.52, 0.45), 1), ((0.55, -0.05, 1.5), (0.55, 0.52, 0.45), 1),
         ((0.0, 0.5, 1.5), (0.5, 0.48, 0.42), 1), ((0.05, -0.5, 1.55), (0.5, 0.48, 0.42), 1), ((0.05, 0.0, 1.95), (0.55, 0.52, 0.4), 2)]
    crown("Leaf", p, tones(green, 0.75, 1.2), rnd)
    fruit = k.mat("Mikan", (1.0, 0.62, 0.16))
    for i in range(14):
        c, sz, _ = p[1 + i % 5]
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(-0.3, 0.55)
        q = Vector(c) + Vector((math.cos(a) * math.cos(el) * sz[0], math.sin(a) * math.cos(el) * sz[1], math.sin(el) * sz[2])) * 1.03
        k.blob("Fruit", (0.13, 0.13, 0.11), tuple(q), fruit, subdiv=2)
    return "tree_mikan_a", WORLD


def orchard_plot_a():
    """An orchard plot: a round soft mound of dark soil in a ring of stones, a tuft or two of grass (D89)."""
    k.reset()
    rnd = random.Random(211)
    soil = k.mat("OrchardSoil", (0.50, 0.37, 0.27))
    mound = puff("Mound", Vector((0, 0, 0.0)), (0.85, 0.85, 0.16), soil, rnd, lumps=0.08, freq=1.2)
    for i in range(12):
        a = i * 2 * math.pi / 12 + rnd.uniform(-0.08, 0.08)
        k.blob("Ring", (0.2, 0.15, 0.11), (math.cos(a) * 0.92, math.sin(a) * 0.92, 0.04), k.mat("Pebble", PEBBLE), rot=(0, 0, a), subdiv=2)
    g = k.mat("FootGrass", GRASS)
    for i in range(3):
        a = rnd.uniform(0, 2 * math.pi)
        k.cyl("Tuft", 0.05, 0.2, (math.cos(a) * 1.05, math.sin(a) * 1.05, 0.1), g, verts=5, r2=0.0)
    return "orchard_plot_a", WORLD


ALL = [tree_mikan_a, orchard_plot_a, tree_sakura_a, tree_pine_a, tree_maple_a, tree_persimmon_a, tree_ginkgo_a, tree_plum_a, tree_small_round_a,
       tree_keyaki_a, nature_willow_a]


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in ALL:
        if args and fn.__name__ not in args:
            continue
        name, folder = fn()
        k.export(os.path.join(folder, name + ".glb"))


main()
