"""D1311–D1313 art: the market touches' pieces, built from what the real ones are made of (the owner, 21 Dec: "looks AI
generated, make it realistic and cute"): washi paper that is a little crumpled, its fibres and seams showing, lit from
within; bamboo with nodes and thread bindings; painted designs with brushed edges; birds of single feathers in layers.
Cute by big painted eyes, round heads, warm colours; no part a plain primitive, every repeated piece its own size and
shade.
- sky_lantern_a       a sky lantern: four washi sheets glued at overlapping seams, a domed top, a bamboo hoop bound
                      with thread, cross wires, a wax-paper fuel cake and its flame; brighter near the flame
- goldfish_lantern_a  a kingyo-chochin (as made in Yanai): a ribbed paper body painted red over a white belly with a
                      brushed edge, big painted eyes, a little mouth; tail ("Tail", swung by the game), dorsal and side
                      fins of cut paper strips
- river_lantern_a     a toro-nagashi: a float of three boards on battens, a frame, crumpled washi walls with a painted
                      lotus, a candle
- kite_a              an Edo-dako: a bowed washi sheet over bamboo spars, a brushed sun crest and ink bands, a bridle,
                      tails of paper bows
- hawk_a              a black kite (tobi): a round head, layered coverts, secondaries, six fingered primaries, a
                      forked tail; brown, each feather its own shade, a pale patch under the hand
- gull_a              a black-tailed gull: white, a grey mantle, black wingtips with white spots, a yellow beak with a
                      red tip

  blender -b --factory-startup --python tools/blender/market_touches.py -- [names]   # nothing: all
  RENDER_TO=<dir> [YAW= PITCH=] ... renders <dir>/touch_<name>.png instead of exporting
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402
import market_kit as k  # noqa: E402
import real_props as rp  # noqa: E402
import sea_ships as ss  # noqa: E402
import island_p5 as ip  # noqa: E402

OUT = os.path.abspath("assets/models/world")


def jit(c, rnd, a=0.05):
    return rp.jit(c, rnd, a)


def crumple(obj, strength=0.006, size=0.05, seed=0):
    """Washi is never perfectly smooth: a soft noise pushed into the surface (applied on export)."""
    tex = bpy.data.textures.new("Crumple%d" % seed, type="CLOUDS")
    tex.noise_scale = size
    tex.noise_depth = 2
    m = obj.modifiers.new("Crumple", "DISPLACE")
    m.texture = tex
    m.strength = strength
    m.mid_level = 0.5
    return obj


def turned(name, prof, mats, pick=None, verts=32, loc=(0, 0, 0)):
    """A turned surface (radius, z) with a material per face: `pick(angle, z)` -> index into `mats`."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for m in mats:
        mesh.materials.append(m)
    bm = bmesh.new()
    rings = [[bm.verts.new((r * math.cos(math.tau * i / verts), r * math.sin(math.tau * i / verts), z)) for i in range(verts)] for r, z in prof]
    for a, b in zip(rings, rings[1:]):
        for i in range(verts):
            f = bm.faces.new([a[i], a[(i + 1) % verts], b[(i + 1) % verts], b[i]])
            if pick:
                c = f.calc_center_median()
                f.material_index = pick(math.atan2(c.y, c.x), c.z)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj.location = loc
    return obj


def painted(name, at, normal, r, mat, lift=0.002, squash=1.0, verts=24, wobble=0.0, rnd=None, spin=0.0, up=None):
    """A painted mark on a surface: a thin disc lying on it (its edge a little brushed when `wobble`)."""
    n = Vector(normal).normalized()
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.materials.append(mat)
    bm = bmesh.new()
    centre = bm.verts.new((0.0, 0.0, 0.0))
    vs = []
    for i in range(verts):  # (a fan round its centre: clean triangles, its face up +Z)
        a = math.tau * i / verts
        rr = r * (1.0 + (rnd.uniform(-wobble, wobble) if rnd else 0.0))
        x, y = rr * math.cos(a), rr * math.sin(a) * squash
        vs.append(bm.verts.new((x * math.cos(spin) - y * math.sin(spin), x * math.sin(spin) + y * math.cos(spin), 0.0)))
    for i in range(verts):
        bm.faces.new([centre, vs[i], vs[(i + 1) % verts]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        if f.normal.z < 0:
            f.normal_flip()
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = False
    obj.location = Vector(at) + n * lift
    obj.rotation_mode = "QUATERNION"
    if up == "Z":  # (on an upright wall: the mark's own up is the world's up)
        from mathutils import Matrix
        zz = n
        yy = (Vector((0, 0, 1)) - n * n.z).normalized()
        xx = yy.cross(zz)
        obj.rotation_quaternion = Matrix((xx, yy, zz)).transposed().to_quaternion()
    else:
        obj.rotation_quaternion = n.to_track_quat("Z", "Y")
    return obj


def conform(obj, y_of, lift):
    """Lays a painted mark onto a bowed sheet: each point moved to the sheet's surface (its y from its x), `lift` in
    front."""
    bpy.context.view_layer.update()
    mw = obj.matrix_world.copy()
    inv = mw.inverted()
    for v in obj.data.vertices:
        w = mw @ v.co
        w.y = y_of(w.x) - lift
        v.co = inv @ w
    return obj


def strip(name, root, tip, w, mat, curl=0.0, side=Vector((1, 0, 0)), n=5):
    """A cut paper strip (or a feather blade) from root to tip, `w` wide, tapering, curling down by `curl`; a raised
    middle line (a feather's shaft, a strip's fold)."""
    root, tip = Vector(root), Vector(tip)
    side = Vector(side).normalized()
    rings = []
    for i in range(n + 1):
        t = i / n
        c = root.lerp(tip, t) + Vector((0, 0, -curl * t * t))
        hw = w * (1.0 - 0.55 * t) * 0.5
        rings.append([tuple(c - side * hw), tuple(c + Vector((0, 0, 0.0025))), tuple(c + side * hw)])
    return ss.loft(name, rings, [mat], solid=0.002)


def join(objs, name, origin=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    if origin is not None:
        bpy.context.scene.cursor.location = origin
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return o


def bamboo_ring(name, r, z, mat, rnd, binds=4, thread=None):
    """A bamboo hoop with its nodes, bound to the paper with thread at `binds` points."""
    ip.rod(name, [(r * math.cos(a / 32 * math.tau), r * math.sin(a / 32 * math.tau), z) for a in range(33)], 0.007, mat)
    for i in range(5):  # (the culm's nodes, a little thicker)
        a = rnd.uniform(0, math.tau)
        ss.cyl(name + "Node", 0.0095, 0.008, (r * math.cos(a), r * math.sin(a), z), mat, verts=12, rot=(math.pi / 2, 0, a))
    if thread:
        for i in range(binds):
            a = i / binds * math.tau + 0.4
            for j in range(3):
                ip.rod("ThreadBind", [(r * math.cos(a) * 0.99, r * math.sin(a) * 0.99, z - 0.012 + j * 0.009),
                                      (r * math.cos(a) * 1.02, r * math.sin(a) * 1.02, z - 0.008 + j * 0.009)], 0.0025, thread)


# --- the sky lantern ------------------------------------------------------------------------------------------------

def sky_lantern_a():
    k.reset()
    rnd = random.Random(1311)
    H, R = 0.95, 0.34
    bands = [k.mat("WashiSkyPaper%d" % i, (1.0, 0.64 + 0.04 * i, 0.30 + 0.06 * i), glow=True) for i in range(6)]  # (brighter, hotter near the flame)

    def r(t):  # (a tall soft bag: full shoulders, gently narrowing to the open hoop)
        return R * (0.78 + 0.22 * math.sin(math.pi * min(1.0, 0.15 + 0.9 * t))) * (1.0 - 0.12 * (1 - t) ** 2)
    prof = [(r(i / 28), -H / 2 + H * i / 28) for i in range(29)]
    prof += [(r(1.0) * math.cos(math.pi / 2 * j / 6), H / 2 + 0.12 * math.sin(math.pi / 2 * j / 6)) for j in range(1, 7)]
    body = turned("WashiSkyBody", prof, [bands[3]], verts=40)
    crumple(body, 0.008, 0.06, 1)
    seam = k.mat("WashiSeam", (0.98, 0.78, 0.50), glow=True)
    for i in range(4):  # (four sheets glued edge over edge: a slightly raised, darker seam where they overlap)
        a = i / 4 * math.tau + 0.3
        pts = [(r(t) * 1.006 * math.cos(a), r(t) * 1.006 * math.sin(a), -H / 2 + H * t) for t in [j / 12 for j in range(13)]]
        pts += [(r(1.0) * 1.006 * math.cos(math.pi / 2 * j / 4) * math.cos(a), r(1.0) * 1.006 * math.cos(math.pi / 2 * j / 4) * math.sin(a),
                 H / 2 + 0.12 * math.sin(math.pi / 2 * j / 4)) for j in range(1, 4)]
        ip.rod("WashiSeamGlue", pts, 0.004, seam)
    bamboo = k.mat("BambooHoop", (0.76, 0.66, 0.42))
    thread = k.mat("ThreadCotton", (0.90, 0.86, 0.78))
    bamboo_ring("BambooHoop", r(0) + 0.004, -H / 2, bamboo, rnd, 4, thread)
    wire = k.mat("WireIron", (0.30, 0.28, 0.26))
    for a in (0.3, 0.3 + math.pi / 2):
        ip.rod("WireIron", [(-math.cos(a) * r(0), -math.sin(a) * r(0), -H / 2), (0, 0, -H / 2 - 0.025), (math.cos(a) * r(0), math.sin(a) * r(0), -H / 2)], 0.0025, wire)
    wax = k.mat("PaperWax", (0.90, 0.80, 0.58))
    for j in range(3):  # (the fuel cake: wax-soaked paper folded in layers)
        ip.sbox("PaperWaxFold", (0.08 - j * 0.008, 0.08 - j * 0.01, 0.014), (0, 0, -H / 2 - 0.03 + j * 0.013), wax, r=0.005, rot=(0, 0, j * 0.3))
    ip.soft(k.lathe("Flame", [(0.0, 0.0), (0.035, 0.02), (0.03, 0.06), (0.012, 0.11), (0.0, 0.14)], (0, 0, -H / 2), k.mat("FlameGlow", (1.0, 0.74, 0.30), glow=True), verts=14))
    ip.soft(k.lathe("FlameCore", [(0.0, 0.0), (0.016, 0.012), (0.012, 0.04), (0.0, 0.07)], (0, 0, -H / 2 + 0.005), k.mat("FlameCoreGlow", (1.0, 0.94, 0.70), glow=True), verts=10))
    return "sky_lantern_a"


# --- the goldfish lantern -------------------------------------------------------------------------------------------

def goldfish_lantern_a():
    k.reset()
    rnd = random.Random(1312)
    reds = [k.mat("GoldfishPaperRed", jit((0.92, 0.24, 0.16), rnd, 0.03), glow=True) for _ in range(3)]
    white = k.mat("GoldfishPaperWhite", (1.0, 0.95, 0.88), glow=True)
    L, R = 0.72, 0.27

    def r(t):  # (round and plump: a full head at t 0, a gentle taper to the tail root)
        t = min(max(t, 0.0), 1.0)
        return R * (math.sin(math.pi * (0.03 + 0.94 * t)) ** 0.62) * (1.05 - 0.42 * t ** 2.2)
    prof = [(r(i / 30) * (1.0 if i % 4 else 0.985), -L / 2 + L * i / 30) for i in range(31)]  # (the bamboo ribs press in)

    def paint(a, z):  # (red over the back and sides, a white belly; the brush's edge wanders)
        up = -math.sin(a)  # (the turned shape is laid on its side: its -Y side ends up on top)
        edge = -0.2 + 0.08 * math.sin(z * 31.0 + 1.3) + 0.04 * math.sin(z * 77.0)
        return int((z * 97) % 3) if up > edge else 3
    body = turned("GoldfishBody", prof, reds + [white], pick=paint, verts=40)
    body.rotation_euler = (math.pi / 2, 0, 0)  # (the turned axis to -Y: z -> -y ... the head (low z) to the back? fixed below)
    body.rotation_euler = (-math.pi / 2, 0, 0)
    body.scale = (0.92, 1.0, 1.0)
    crumple(body, 0.004, 0.05, 2)
    rib = k.mat("GoldfishRibShadow", (0.90, 0.60, 0.52), glow=True)

    def on_body(t, ang):  # (a point on the surface and its normal; ang 0 = +X side, pi/2 = top; t 0 the head at -Y)
        y = -L / 2 + L * t
        rr = r(t)
        dr = (r(t + 0.01) - r(t - 0.01)) / (0.02 * L)
        return Vector((rr * 0.92 * math.cos(ang), y, rr * math.sin(ang))), Vector((math.cos(ang), -dr, math.sin(ang))).normalized()
    for i in range(2, 30, 4):  # (the ribs showing through as fine lines)
        t = i / 30
        ip.rod("GoldfishRib", [on_body(t, a / 32 * math.tau)[0] * 1.003 for a in range(33)], 0.0015, rib)
    ink = k.mat("GoldfishInk", (0.07, 0.05, 0.05))
    shine = k.mat("GoldfishShine", (1.0, 1.0, 1.0))
    for sd in (-1, 1):  # (big painted eyes: a white ring round a black pupil, two glints; a blush; the cute part)
        p, n = on_body(0.17, math.pi / 2 - sd * 0.95)
        painted("GoldfishEyeWhite", p, n, 0.085, white, lift=0.004, rnd=rnd, wobble=0.03)
        painted("GoldfishEyePupil", p, n, 0.058, ink, lift=0.006, rnd=rnd, wobble=0.02)
        painted("GoldfishEyeGlint", p + Vector((0, -0.02, 0.026)), n, 0.017, shine, lift=0.008)
        painted("GoldfishEyeGlint", p + Vector((0, 0.012, -0.016)), n, 0.008, shine, lift=0.008)
        q, m = on_body(0.3, math.pi / 2 - sd * 1.45)
        painted("GoldfishPaperBlush", q, m, 0.038, k.mat("GoldfishPaperBlush", (0.98, 0.58, 0.50), glow=True), lift=0.004, squash=0.7)
    p, n = on_body(0.0, -0.2)
    painted("GoldfishMouth", Vector((0, -L / 2 + 0.006, -0.03)), Vector((0, -1, 0.0)), 0.026, k.mat("GoldfishMouthRed", (0.70, 0.12, 0.10)), lift=0.004, squash=0.6)
    fin_reds = [k.mat("FringeRed", jit((0.90, 0.22, 0.15), rnd, 0.04), glow=True) for _ in range(3)]
    fin_white = k.mat("FringeWhite", (1.0, 0.93, 0.85), glow=True)
    for i in range(9):  # (the dorsal fin: a fan of cut strips standing on the back)
        t = 0.3 + 0.04 * i
        p, n = on_body(t, math.pi / 2)
        ln = 0.09 + 0.07 * math.sin(math.pi * (i + 0.5) / 9) + rnd.uniform(-0.01, 0.01)
        strip("FringeDorsal", p - Vector((0, 0, 0.01)), p + Vector((0, 0.06 + 0.005 * i, ln)), 0.03, rnd.choice(fin_reds), curl=-0.01, side=Vector((0, 1, 0)))
    for sd in (-1, 1):  # (side fins: small fans of strips)
        p, n = on_body(0.33, math.pi / 2 - sd * 2.0)
        for i in range(5):
            strip("FringeSide", p, p + Vector((sd * (0.05 + 0.01 * i), 0.03 + 0.025 * i, -0.06 - 0.01 * i)), 0.026, rnd.choice(fin_reds), curl=0.01, side=Vector((0, 1, 0)))
    # the tail: a wide fan of cut strips, each its own length and droop, a few white among the red
    root = Vector((0, L / 2 - 0.035, 0.0))
    parts = []
    for i in range(22):
        f = i / 21
        spread = (f - 0.5) * 2.2
        ln = 0.26 + 0.1 * math.sin(math.pi * abs(spread) / 1.1) + rnd.uniform(-0.03, 0.03)
        tip = root + Vector((math.sin(spread) * ln * 0.9, math.cos(spread * 0.7) * ln, -0.05 - 0.06 * abs(spread) + rnd.uniform(-0.02, 0.02)))
        m = fin_white if i in (4, 17) else rnd.choice(fin_reds)
        parts.append(strip("FringeTail", root + Vector((0.01 * (1 if spread > 0 else -1), 0, 0)), tip, 0.045, m, curl=0.03 + rnd.uniform(0, 0.03),
                           side=Vector((math.cos(spread), -math.sin(spread) * 0.5, 0))))
    join(parts, "Tail", tuple(root))
    rope = k.mat("CordRope", (0.36, 0.26, 0.18))
    p, n = on_body(0.35, math.pi / 2)
    ip.rod("CordLoop", [p + Vector((0, -0.05, -0.005)), p + Vector((0, -0.04, 0.1)), p + Vector((0, 0.04, 0.1)), p + Vector((0, 0.05, -0.005))], 0.004, rope)
    return "goldfish_lantern_a"


# --- the river lantern ----------------------------------------------------------------------------------------------

def river_lantern_a():
    k.reset()
    rnd = random.Random(1313)
    woods = [k.mat("WoodFloat", jit((0.55, 0.40, 0.26), rnd, 0.05), grain=True) for _ in range(3)]
    for i in range(3):
        ip.sbox("WoodFloatPlank", (0.44 + rnd.uniform(-0.01, 0.01), 0.145, 0.05 + 0.006 * i), (rnd.uniform(-0.006, 0.006), -0.145 + 0.145 * i, 0.025 + 0.003 * i),
                woods[i], r=0.012)
    for sd in (-1, 1):
        ip.sbox("WoodFloatBatten", (0.04, 0.44, 0.03), (sd * 0.16, 0, 0.06), woods[(sd + 1) // 2], r=0.008)
    H, W = 0.34, 0.30
    paper = k.mat("WashiWallGlow", (1.0, 0.88, 0.66), glow=True)
    for wall in range(4):
        ang = wall * math.pi / 2
        c = Vector((math.sin(ang) * W / 2, -math.cos(ang) * W / 2, 0.07 + H / 2))
        across = Vector((math.cos(ang), math.sin(ang), 0))
        rings = [[tuple(c + across * (W / 2 * (2 * i / 6 - 1)) + Vector((0, 0, H / 2 * (2 * j / 6 - 1)))) for j in range(7)] for i in range(7)]
        crumple(ss.loft("WashiWall", rings, [paper], solid=0.002), 0.004, 0.04, 10 + wall)
    batten = k.mat("WoodBatten", (0.36, 0.24, 0.15), grain=True)
    for x in (-1, 1):
        for y in (-1, 1):
            ip.sbox("WoodBatten", (0.02, 0.02, H + 0.02), (x * W / 2, y * W / 2, 0.07 + H / 2), batten, r=0.005)
    for z in (0.07, 0.07 + H):
        for sd in (-1, 1):
            ip.sbox("WoodBatten", (W + 0.02, 0.02, 0.02), (0, sd * W / 2, z), batten, r=0.005)
            ip.sbox("WoodBatten", (0.02, W + 0.02, 0.02), (sd * W / 2, 0, z), batten, r=0.005)
    petals = [k.mat("LotusPetal", jit((0.95, 0.60, 0.68), rnd, 0.04)) for _ in range(3)]
    leaf = k.mat("LotusLeaf", (0.42, 0.60, 0.36))
    gold = k.mat("LotusGold", (0.96, 0.78, 0.32))
    for wall in range(4):  # (a lotus brushed on each wall: petals each their own tilt and length, a gold heart, two leaves)
        ang = wall * math.pi / 2
        n = Vector((math.sin(ang), -math.cos(ang), 0))
        across = Vector((math.cos(ang), math.sin(ang), 0))
        c = n * (W / 2) + Vector((0, 0, 0.2))
        for j, tilt in enumerate((-1.0, -0.5, 0.0, 0.5, 1.0)):
            ln = (0.07 if j == 2 else 0.06 if abs(tilt) < 0.7 else 0.045) + rnd.uniform(-0.005, 0.005)
            at = c + across * math.sin(tilt) * ln * 0.5 + Vector((0, 0, math.cos(tilt) * ln * 0.5))
            painted("LotusPetal", at, n, ln * 0.5, rnd.choice(petals), lift=0.004 + 0.0008 * (2 - abs(j - 2)), squash=0.42, rnd=rnd, wobble=0.04,
                    spin=math.pi / 2 - tilt * (1 if wall % 2 == 0 else 1), up="Z")
        painted("LotusGold", c + Vector((0, 0, -0.012)), n, 0.013, gold, lift=0.008, up="Z")
        for sd in (-1, 1):
            painted("LotusLeaf", c + across * sd * 0.05 + Vector((0, 0, -0.035)), n, 0.035, leaf, lift=0.004, squash=0.45, rnd=rnd, wobble=0.05,
                    spin=sd * 0.35, up="Z")
    ss.cyl("WaxCandle", 0.025, 0.08, (0, 0, 0.11), k.mat("WaxCandle", (0.96, 0.93, 0.86)), verts=12)
    ip.soft(k.lathe("Flame", [(0.0, 0.0), (0.02, 0.015), (0.015, 0.04), (0.0, 0.07)], (0, 0, 0.15), k.mat("FlameGlow", (1.0, 0.70, 0.28), glow=True), verts=10))
    return "river_lantern_a"


# --- the kite -------------------------------------------------------------------------------------------------------

def kite_a():
    k.reset()
    rnd = random.Random(1314)
    W, H = 1.2, 1.5
    red = k.mat("KitePaperRed", (0.84, 0.24, 0.17))
    cream = k.mat("KitePaperCream", (0.97, 0.92, 0.80))
    ink = k.mat("KiteInk", (0.14, 0.10, 0.09))

    def bow(x):
        return 0.08 * (1 - (2 * x / W) ** 2)
    rings = [[(-W / 2 + W * i / 12, bow(-W / 2 + W * i / 12), -H / 2 + H * j / 14) for j in range(15)] for i in range(13)]
    crumple(ss.loft("KitePaperRed", rings, [red], solid=0.003), 0.005, 0.08, 20)

    def front(x, z, lift=0.004):
        return Vector((x, bow(x) - lift, z))
    conform(painted("KitePaperCreamDisc", front(0, 0.1, 0.005), (0, -1, 0), 0.36, cream, rnd=rnd, wobble=0.03, verts=48), bow, 0.004)
    conform(painted("KiteSun", front(0, 0.1, 0.008), (0, -1, 0), 0.2, k.mat("KiteSunRed", (0.86, 0.18, 0.12)), rnd=rnd, wobble=0.02, verts=40), bow, 0.012)
    for i in range(16):  # (an ink ring brushed in short strokes, each its own weight)
        a0, a1 = i / 16 * math.tau, (i + 0.8) / 16 * math.tau
        ip.rod("KiteInkStroke", [front(0.3 * math.cos(a0 + (a1 - a0) * s / 3), 0.1 + 0.3 * math.sin(a0 + (a1 - a0) * s / 3), 0.01) for s in range(4)],
               0.011 + rnd.uniform(-0.003, 0.003), ink)
    for z, w in ((-0.52, 0.02), (-0.6, 0.012)):
        ip.rod("KiteInkBand", [front(-W / 2 + 0.06 + (W - 0.12) * s / 8, z + rnd.uniform(-0.004, 0.004), 0.006) for s in range(9)], w, ink)
    # (D1331, the owner: "the kites are plain red squares": from the market's camera a kite shows its back; the crest
    # shows through the washi there too, as on a real kite against the sky, the spars lying over it)
    def back(x, z, lift):
        return Vector((x, bow(x) + lift, z))
    conform(painted("KitePaperCreamDiscBack", back(0, 0.1, 0.006), (0, 1, 0), 0.36, cream, rnd=rnd, wobble=0.03, verts=48), bow, -0.006)
    conform(painted("KiteSunBack", back(0, 0.1, 0.008), (0, 1, 0), 0.2, k.mat("KiteSunRed", (0.86, 0.18, 0.12)), rnd=rnd, wobble=0.02, verts=40), bow, -0.008)
    for i in range(16):
        a0, a1 = i / 16 * math.tau, (i + 0.8) / 16 * math.tau
        ip.rod("KiteInkStrokeBack", [back(0.3 * math.cos(a0 + (a1 - a0) * s2 / 3), 0.1 + 0.3 * math.sin(a0 + (a1 - a0) * s2 / 3), 0.009) for s2 in range(4)],
               0.011 + rnd.uniform(-0.003, 0.003), ink)
    for z, w in ((-0.52, 0.02), (-0.6, 0.012)):
        ip.rod("KiteInkBandBack", [back(-W / 2 + 0.06 + (W - 0.12) * s2 / 8, z + rnd.uniform(-0.004, 0.004), 0.007) for s2 in range(9)], w, ink)
    bamboo = k.mat("BambooSpar", (0.74, 0.64, 0.40))
    for x in (-W / 2 + 0.02, -W / 4, 0.0, W / 4, W / 2 - 0.02):  # (spars behind the paper)
        ip.rod("BambooSpar", [(x, bow(x) + 0.012, -H / 2), (x, bow(x) + 0.012, H / 2)], 0.007, bamboo)
    for z in (-H / 2 + 0.04, 0.1, H / 2 - 0.04):
        ip.rod("BambooSpar", [(-W / 2 + W * s / 8, bow(-W / 2 + W * s / 8) + 0.016, z) for s in range(9)], 0.007, bamboo)
    cord = k.mat("CordLine", (0.88, 0.86, 0.80))
    for x, z in ((-W / 2, H / 2), (W / 2, H / 2), (-W / 2, -H / 2), (W / 2, -H / 2), (0, 0.1)):
        ip.rod("CordBridle", [front(x * 0.95, z * 0.95, 0.0), (0, -0.5, -0.05)], 0.0028, cord)
    bows = [k.mat("BowPaper", c) for c in ((0.97, 0.92, 0.80), (0.98, 0.78, 0.28), (0.30, 0.50, 0.72), (0.84, 0.24, 0.17))]
    for side in (-1, 1):  # (two tails of paper bows from the lower corners, each its own)
        x0, z = side * (W / 2 - 0.08), -H / 2
        for i in range(7):
            ln = 0.16 + rnd.uniform(-0.02, 0.03)
            x1 = x0 + 0.03 * math.sin(i * 1.7 + side)
            ip.rod("CordTail", [(x0, 0.01, z), (x1, 0.01, z - ln)], 0.0025, cord)
            ip.sbox("BowPaper", (0.11 + rnd.uniform(-0.02, 0.02), 0.006, 0.05), (x1, 0.01, z - ln), rnd.choice(bows), r=0.004, rot=(0, rnd.uniform(-0.4, 0.4), 0))
            x0, z = x1, z - ln
    return "kite_a"


def _kite_tail(rnd, x0, z0, cols, cord, n=7):
    """A tail of paper bows on a cord, from (x0, z0) down."""
    bows = [k.mat("BowPaper", c) for c in cols]
    x, z = x0, z0
    for i in range(n):
        ln = 0.16 + rnd.uniform(-0.02, 0.03)
        x1 = x + 0.03 * math.sin(i * 1.7 + x0)
        ip.rod("CordTail", [(x, 0.01, z), (x1, 0.01, z - ln)], 0.0025, cord)
        ip.sbox("BowPaper", (0.11 + rnd.uniform(-0.02, 0.02), 0.006, 0.05), (x1, 0.01, z - ln), rnd.choice(bows), r=0.004, rot=(0, rnd.uniform(-0.4, 0.4), 0))
        x, z = x1, z - ln


def kite_b():
    """A rokkaku: a six-sided indigo kite, a white wave crest (seigaiha: rings of arcs) painted on both faces, two
    bowed cross spars and a spine, a three-leg bridle and a long tail of bows (D1334)."""
    k.reset()
    rnd = random.Random(1334)
    W, H = 1.15, 1.45

    def bow(x):
        return 0.07 * (1 - (2 * x / W) ** 2)
    indigo = k.mat("KitePaperIndigo", (0.16, 0.24, 0.46))
    white = k.mat("KitePaperWhite", (0.95, 0.93, 0.88))
    hexagon = [(0, H / 2), (W / 2, H / 4), (W / 2, -H / 4), (0, -H / 2), (-W / 2, -H / 4), (-W / 2, H / 4)]

    def inside(x, z):
        n = len(hexagon)
        hit = False
        for i in range(n):
            (x1, z1), (x2, z2) = hexagon[i], hexagon[(i + 1) % n]
            if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1:
                hit = not hit
        return hit
    rings = []
    for i in range(15):  # (the sheet: a grid, each point pulled inside the hexagon's edge)
        row = []
        for j in range(17):
            x = -W / 2 + W * i / 14
            z = -H / 2 + H * j / 16
            if not inside(x, z):
                best = min(((hx, hz) for hx, hz in [(hexagon[q][0] + (hexagon[(q + 1) % 6][0] - hexagon[q][0]) * t / 20, hexagon[q][1] + (hexagon[(q + 1) % 6][1] - hexagon[q][1]) * t / 20) for q in range(6) for t in range(21)]), key=lambda h: (h[0] - x) ** 2 + (h[1] - z) ** 2)
                x, z = best
            row.append((x, bow(x), z))
        rings.append(row)
    crumple(ss.loft("KitePaperIndigo", rings, [indigo], solid=0.003), 0.004, 0.08, 21)
    for side, sgn in (("", -1), ("Back", 1)):  # (the crest on both faces: a kite in the sky shows its back)
        # (seigaiha: rows of fanned scales, each lower row laid over the one above, so only their tops show)
        R0 = 0.11
        rows = [(0.2, (-0.11, 0.11)), (0.11, (-0.22, 0.0, 0.22)), (0.02, (-0.33, -0.11, 0.11, 0.33)),
                (-0.07, (-0.22, 0.0, 0.22)), (-0.16, (-0.11, 0.11))]
        for row, (cz, cx_list) in enumerate(rows):
            for cx in cx_list:
                for q, (rr, mat) in enumerate(((R0, white), (R0 * 0.78, indigo), (R0 * 0.58, white), (R0 * 0.38, indigo), (R0 * 0.2, white))):
                    lift = 0.005 + row * 0.0035 + q * 0.0006
                    conform(painted("KiteWave" + side, Vector((cx, bow(cx) + sgn * lift, cz)), (0, sgn, 0), rr, mat, rnd=rnd, wobble=0.008, verts=36),
                            bow, -sgn * lift)

    bamboo = k.mat("BambooSpar", (0.74, 0.64, 0.40))
    ip.rod("BambooSpar", [(0, bow(0) + 0.012, -H / 2), (0, bow(0) + 0.012, H / 2)], 0.007, bamboo)
    for z in (H / 4, -H / 4):
        ip.rod("BambooSpar", [(-W / 2 + W * s2 / 8, bow(-W / 2 + W * s2 / 8) + 0.016, z) for s2 in range(9)], 0.007, bamboo)
    cord = k.mat("CordLine", (0.88, 0.86, 0.80))
    for x, z in ((-W / 2, H / 4), (W / 2, H / 4), (0, -H / 4)):
        ip.rod("CordBridle", [(x * 0.95, bow(x) - 0.004, z), (0, -0.5, 0.0)], 0.0028, cord)
    _kite_tail(rnd, 0.0, -H / 2, ((0.95, 0.93, 0.88), (0.30, 0.50, 0.72), (0.98, 0.78, 0.28)), cord, 10)
    return "kite_b"


def kite_c():
    """A square-on-its-point kite in warm yellow washi, a black mitsudomoe (three swirling commas in a ring) painted on
    both faces, a red border band, a cross of bamboo and two tails (D1334)."""
    k.reset()
    rnd = random.Random(1335)
    S = 1.25

    def bow(x):
        return 0.06 * (1 - (2 * x / S) ** 2)
    yellow = k.mat("KitePaperYellow", (0.96, 0.78, 0.26))
    red = k.mat("KitePaperRed", (0.84, 0.24, 0.17))
    ink = k.mat("KiteInk", (0.14, 0.10, 0.09))
    rings = []
    for i in range(15):  # (a diamond: |x| + |z| <= S/2)
        row = []
        for j in range(15):
            u, v = -1 + 2 * i / 14, -1 + 2 * j / 14
            x, z = (u - v) * S / 4, (u + v) * S / 4
            row.append((x, bow(x), z))
        rings.append(row)
    crumple(ss.loft("KitePaperYellow", rings, [yellow], solid=0.003), 0.004, 0.08, 22)
    for side, sgn in (("", -1), ("Back", 1)):
        def at(x, z, lift):
            return Vector((x, bow(x) + sgn * lift, z))
        conform(painted("KiteRing" + side, at(0, 0, 0.005), (0, sgn, 0), 0.3, ink, rnd=rnd, wobble=0.015, verts=48), bow, -sgn * 0.005)
        conform(painted("KiteRingIn" + side, at(0, 0, 0.007), (0, sgn, 0), 0.26, yellow, rnd=rnd, wobble=0.01, verts=48), bow, -sgn * 0.007)
        for q in range(3):  # (the three commas: a round head and a tail sweeping round, in brushed dots)
            a0 = q * math.tau / 3
            hx, hz = 0.1 * math.cos(a0), 0.1 * math.sin(a0)
            conform(painted("KiteTomoe" + side, at(hx, hz, 0.009), (0, sgn, 0), 0.075, ink, rnd=rnd, wobble=0.02, verts=28), bow, -sgn * 0.009)
            for t in range(1, 7):
                a = a0 + t * 0.32
                rr = 0.1 + 0.012 * t
                conform(painted("KiteTomoe" + side, at(rr * math.cos(a), rr * math.sin(a), 0.009), (0, sgn, 0), 0.07 - t * 0.009, ink, rnd=rnd, wobble=0.02, verts=20), bow, -sgn * 0.009)
        for e in range(4):  # (a red band round the edge)
            a1, a2 = e * math.pi / 2, (e + 1) * math.pi / 2
            p1 = (S / 2 * 0.9 * math.cos(a1), S / 2 * 0.9 * math.sin(a1))
            p2 = (S / 2 * 0.9 * math.cos(a2), S / 2 * 0.9 * math.sin(a2))
            ip.rod("KiteBand" + side, [at(p1[0] + (p2[0] - p1[0]) * t / 8, p1[1] + (p2[1] - p1[1]) * t / 8, 0.006) for t in range(9)], 0.022, red)
    bamboo = k.mat("BambooSpar", (0.74, 0.64, 0.40))
    ip.rod("BambooSpar", [(0, bow(0) + 0.012, -S / 2), (0, bow(0) + 0.012, S / 2)], 0.007, bamboo)
    ip.rod("BambooSpar", [(-S / 2 + S * s2 / 8, bow(-S / 2 + S * s2 / 8) + 0.016, 0) for s2 in range(9)], 0.007, bamboo)
    cord = k.mat("CordLine", (0.88, 0.86, 0.80))
    for x, z in ((-S / 2, 0), (S / 2, 0), (0, S / 2), (0, -S / 2)):
        ip.rod("CordBridle", [(x * 0.95, bow(x) - 0.004, z * 0.95), (0, -0.5, 0.0)], 0.0028, cord)
    for x in (-0.06, 0.06):
        _kite_tail(rnd, x, -S / 2, ((0.84, 0.24, 0.17), (0.14, 0.10, 0.09), (0.97, 0.92, 0.80)), cord, 8)
    return "kite_c"


# --- birds ----------------------------------------------------------------------------------------------------------

def bird(name, span, cols, rnd, fingers, forked):
    """A gliding bird shaped like the real one: one smooth body from the forehead through the neck and chest to the
    tail's root (a round head, a touch big: cute); a wedge beak; wings with a real outline (broad arm, the wrist swept
    back, the hand tapering) and a thick rounded leading edge, their colours where the real bird has them; only the
    feathers' tips stand free along the trailing edge, the primaries spread at the hand when it is a soarer."""
    k.reset()
    L = span * 0.4
    M = {key: k.mat("Feather" + name + key.title().replace("_", ""), jit(col, rnd, 0.015)) for key, col in cols["m"].items()}

    # --- the body: elliptical sections along Y (the front is -Y), [t, half width, half height, centre z] in L
    st = [(0.00, 0.022, 0.026, 0.062), (0.03, 0.066, 0.068, 0.070), (0.08, 0.094, 0.090, 0.072), (0.14, 0.092, 0.084, 0.064),
          (0.21, 0.088, 0.080, 0.050), (0.30, 0.128, 0.110, 0.032), (0.45, 0.150, 0.120, 0.022), (0.62, 0.136, 0.100, 0.026),
          (0.78, 0.096, 0.066, 0.032), (0.92, 0.054, 0.034, 0.036), (1.00, 0.030, 0.018, 0.038)]
    n_a = 20
    rings = []
    for t, w, h, zc in st:
        ring = []
        for j in range(n_a):
            a = math.tau * j / n_a
            up = math.sin(a)
            ring.append((w * L * math.cos(a), -L * 0.45 + t * L, zc * L + h * L * up * (1.0 if up > 0 else 0.86)))
        rings.append(ring)

    def body_mat(i, j):
        up = math.sin(math.tau * (j + 0.5) / n_a)
        t = st[i][0]
        if t < 0.18:
            return 0 if up > -0.35 else 2  # (head; throat)
        return 1 if up > 0.1 else 2        # (back; belly)
    ss.loft("Feather" + name + "Body", rings, [M["head"], M["back"], M["belly"]], closed=True, caps=True, face_mat=body_mat)
    hc = Vector((0, -L * 0.45 + 0.08 * L, 0.072 * L))   # (the head's middle)
    hr = 0.09 * L
    # --- the beak: a wedge from the face, its ridge (culmen) arching; the soarer's hooked down at the tip
    blen = L * cols["beak_len"]
    brings = []
    for i in range(7):
        t = i / 6
        w = hr * 0.28 * (1 - t * 0.85)
        h = hr * 0.36 * (1 - t * 0.7)
        drop = (hr * 0.5 * t ** 3 if cols.get("hook") else hr * 0.08 * t)
        y = -L * 0.45 + 0.01 * L - blen * t
        zc = 0.058 * L - drop
        brings.append([(w * math.cos(math.tau * j / 10), y, zc + h * math.sin(math.tau * j / 10) * (1.0 if math.sin(math.tau * j / 10) > 0 else 0.7))
                       for j in range(10)])
    ss.loft(name + "Beak", brings, [M["beak"], M["beak_tip"]], closed=True, caps=True, face_mat=lambda i, j: 1 if i >= 4 else 0)
    # --- the eyes: a dark glossy eye with its ring and a glint, on the head's side, a little forward
    for sd in (-1, 1):
        n = Vector((sd * 0.9, -0.32, 0.28)).normalized()
        c = hc + Vector((n.x * hr * 1.0, n.y * hr * 0.95 - L * 0.005, n.z * hr * 0.9))
        painted(name + "EyeRing", c, n, hr * 0.26, M["eye_ring"], lift=0.002)
        painted(name + "EyeGloss", c, n, hr * 0.18, k.mat(name + "EyeGloss", (0.04, 0.03, 0.03)), lift=0.004)
        painted(name + "EyeShine", c + Vector((0, -hr * 0.05, hr * 0.06)), n, hr * 0.05, k.mat("Shine", (1, 1, 1)), lift=0.006)

    # --- the wings
    half = span / 2
    root_x = L * 0.07
    wrist = cols["wrist"]

    def table(tab, s):  # (a smooth curve through (s, value) points)
        for (s0, v0), (s1, v1) in zip(tab, tab[1:]):
            if s <= s1:
                f = (s - s0) / max(1e-6, s1 - s0)
                f = f * f * (3 - 2 * f)
                return v0 + (v1 - v0) * f
        return tab[-1][1]

    def le(s, sd):  # (the leading edge: the elbow a little forward, swept back from the wrist; up along the arm, the hand down)
        x = root_x + (half - root_x) * s
        y = L * table(cols["le"], s)
        z = 0.03 * L + span * (0.05 * min(s, wrist) / wrist - cols["droop"] * max(0.0, s - wrist))
        return Vector((sd * x, y, z))

    def chord(s):
        return L * table(cols["chords"], s)
    us = [1.0, 0.86, 0.72, 0.6, 0.5, 0.41, 0.32, 0.23, 0.15, 0.08, 0.03, 0.0, 0.05, 0.15, 0.32, 0.55, 0.8]  # (round the airfoil: top, then under)
    n_top = 11
    tip_end = cols["hand_end"]
    n_feathers = cols["feathers"]           # (flight feathers along the trailing edge)
    amp = L * cols["scallop"]

    def scallop(s):  # (each feather's rounded tip: the trailing edge a row of soft curves, not a straight cut)
        f = (s / tip_end * n_feathers) % 1.0
        return math.sqrt(max(0.0, 1.0 - (2 * f - 1) ** 2))

    def wing_point(s, u, top, sd):
        p0, c = le(s, sd), chord(s)
        th = min(c * 0.07, L * 0.035) * (1 - 0.6 * s)
        bulge = math.sin(math.pi * min(1.0, u * 1.25 + 0.05)) * (1.0 if top else -0.45)
        extra = amp * scallop(s) * max(0.0, (u - 0.7) / 0.3)
        return p0 + Vector((0, u * c + extra, th * bulge - u * c * 0.04))
    stations = [i / 64 * tip_end for i in range(65)]
    for sd in (-1, 1):
        rings = [[tuple(wing_point(st_, u, j <= n_top, sd)) for j, u in enumerate(us)] for st_ in stations]

        base = [M[n] for n in cols["wing_mats"]]
        tones = base + [k.mat(m.name.split("__")[0] + "Lit", jit(tuple(c * 1.035 for c in cols["m"][n]), rnd, 0.005)) for m, n in zip(base, cols["wing_mats"])] \
            + [k.mat(m.name.split("__")[0] + "Shade", jit(tuple(c * 0.965 for c in cols["m"][n]), rnd, 0.005)) for m, n in zip(base, cols["wing_mats"])]
        nb = len(base)

        def wing_mat(i, j, sd=sd):  # (its region's colour; over the feathers, each feather its own tone)
            s_ = (stations[i] + stations[i + 1]) / 2
            u = (us[j] + us[(j + 1) % len(us)]) / 2
            top = j < n_top
            m = cols["wing_paint"](s_, u, top)
            if u > 0.58:
                tone = int(s_ / tip_end * n_feathers) % 3
            else:
                tone = 0
            return m + nb * tone
        ss.loft("Feather" + name + "Wing", rings, tones, closed=True, caps=True, face_mat=wing_mat)
        # the hand of a soarer: its outer primaries as real feathers, tapered with round tips, spread, curling up
        for f in range(cols.get("fingers", 0)):
            g = f / max(1, cols["fingers"] - 1)
            s0 = tip_end - 0.08 + 0.07 * g
            root = wing_point(s0, 0.3 + 0.4 * (1 - g), True, sd) - Vector((0, 0, 0.004))
            ang = cols["finger_spread"] * (g - 0.55)
            ln = span * cols["finger_len"] * (0.85 + 0.25 * math.sin(math.pi * (0.25 + 0.6 * g))) * rnd.uniform(0.96, 1.04)
            d = Vector((sd * math.cos(ang), math.sin(ang) + 0.25, 0.0)).normalized()
            side = Vector((-d.y, d.x, 0)).normalized()
            frings = []
            for i in range(9):
                t = i / 8
                w = span * 0.022 * (0.9 + 0.25 * math.sin(math.pi * t * 0.8)) * (math.sqrt(max(0.0, 1 - ((t - 0.75) / 0.25) ** 2)) if t > 0.75 else 1.0)
                c = root + d * ln * t + Vector((0, 0, span * 0.03 * t ** 2))  # (curling up at the tip)
                frings.append([tuple(c + side * w * math.cos(math.tau * j / 8) + Vector((0, 0, w * 0.12 * math.sin(math.tau * j / 8)))) for j in range(8)])
            ss.loft("Primary" + name, frings, [M[cols["finger_mat"]]], closed=True, caps=True)
            ip.rod("Primary" + name + "Shaft", [root + d * ln * t + Vector((0, 0, span * 0.03 * t ** 2 + span * 0.003)) for t in (0.05, 0.4, 0.8)], span * 0.0018,
                   k.mat("Primary" + name + "Shaft", cols["line"]))
        for sp in cols.get("spots", []):  # (the gull's white mirror near the black tip)
            painted("Feather" + name + "Mirror", wing_point(sp, 0.5, True, sd), (0, 0, 1), span * 0.015, M["belly"], lift=0.004, squash=0.7)
    # --- the tail: a flat fan, its end scalloped by its feathers (forked for the kite, rounded for the gull)
    t_len = L * cols["tail_len"]
    trings = []
    n_tf = 10
    for i in range(9):
        t = i / 8
        w = L * (0.07 + 0.07 * t)
        ring = []
        for j in range(24):
            a = math.tau * j / 24
            x = w * math.cos(a)
            end = 0.0
            if i == 8:
                q = (x / w + 1) / 2
                f = (q * n_tf) % 1.0
                end = L * 0.025 * math.sqrt(max(0.0, 1 - (2 * f - 1) ** 2)) + (L * 0.07 * abs(x / w) if forked else -L * 0.03 * (x / w) ** 2)
            ring.append((x, L * 0.36 + t_len * t + end, 0.035 * L + w * 0.06 * math.sin(a)))
        trings.append(ring)
    ss.loft("Feather" + name + "Tail", trings, [M["tail"], M.get("tail_band", M["tail"])], closed=True, caps=False,
            face_mat=lambda i, j: 1 if i >= 6 else 0)
    # feet tucked under the tail's root
    for sd in (-1, 1):
        ip.rod(name + "Foot", [(sd * L * 0.04, L * 0.3, -L * 0.04), (sd * L * 0.035, L * 0.46, -L * 0.02)], L * 0.012, M["foot"])
    return name.lower() + "_a"


def hawk_a():
    def paint(s, u, top):
        if not top:
            if u > 0.6:
                return 1                                        # (the flight feathers dark under too, to their tips)
            return 4 if (0.62 < s < 0.85) else 3                # (a pale window under the hand; buff under the arm)
        if u > 0.6:
            return 1                                            # (dark flight feathers behind)
        bar = 0.3 + 0.25 * s                                    # (a black kite's pale bar, slanting across the arm's coverts)
        return 2 if (s < 0.6 and bar < u < bar + 0.14) else 0
    return bird("Hawk", 1.45, {"m": {"head": (0.58, 0.46, 0.34), "back": (0.36, 0.25, 0.17), "belly": (0.50, 0.36, 0.25),
                                     "beak": (0.30, 0.27, 0.25), "beak_tip": (0.12, 0.10, 0.10), "eye_ring": (0.92, 0.78, 0.30),
                                     "wing": (0.33, 0.23, 0.16), "flight": (0.18, 0.13, 0.10), "covert": (0.47, 0.35, 0.24),
                                     "under": (0.52, 0.40, 0.29), "window": (0.86, 0.80, 0.68), "tail": (0.42, 0.31, 0.21),
                                     "tail_band": (0.30, 0.22, 0.15), "foot": (0.86, 0.74, 0.32)},
                               "wing_mats": ["wing", "flight", "covert", "under", "window"], "wing_paint": paint,
                               "finger_mat": "flight", "fingers": 6, "finger_spread": 0.95, "finger_len": 0.15, "feathers": 22, "scallop": 0.014,
                               "line": (0.16, 0.11, 0.08),
                               "wrist": 0.5, "droop": 0.05, "hand_end": 0.86, "beak_len": 0.1, "hook": True, "tail_len": 0.42,
                               "chords": [(0.0, 0.46), (0.3, 0.52), (0.5, 0.48), (0.7, 0.42), (0.86, 0.32)],
                               "le": [(0.0, -0.14), (0.28, -0.19), (0.5, -0.16), (0.86, -0.02)]}, random.Random(1315), 6, True)


def gull_a():
    def paint(s, u, top):
        if s > 0.8:
            return 2                                            # (the black wingtip)
        if not top:
            return 3                                            # (white under)
        if u > 0.8:
            return 3                                            # (the white trailing edge)
        return 0 if u > 0.06 else 1                             # (the grey mantle; a pale leading edge)
    return bird("Gull", 1.1, {"m": {"head": (0.98, 0.98, 0.97), "back": (0.66, 0.69, 0.73), "belly": (0.98, 0.98, 0.97),
                                    "beak": (0.97, 0.82, 0.26), "beak_tip": (0.80, 0.16, 0.12), "eye_ring": (0.86, 0.22, 0.18),
                                    "grey": (0.66, 0.69, 0.73), "pale": (0.86, 0.88, 0.90), "black": (0.10, 0.10, 0.11), "white": (0.98, 0.98, 0.97),
                                    "tail": (0.98, 0.98, 0.97), "tail_band": (0.10, 0.10, 0.11), "foot": (0.95, 0.80, 0.30)},
                              "wing_mats": ["grey", "pale", "black", "white"], "wing_paint": paint,
                              "finger_mat": "black", "feathers": 24, "scallop": 0.012, "line": (0.55, 0.58, 0.62), "wrist": 0.42, "droop": 0.09, "hand_end": 0.97, "beak_len": 0.13, "spots": [0.9],
                              "tail_len": 0.3, "chords": [(0.0, 0.40), (0.25, 0.40), (0.42, 0.34), (0.75, 0.2), (0.97, 0.05)],
                              "le": [(0.0, -0.12), (0.25, -0.16), (0.42, -0.14), (0.97, 0.22)]}, random.Random(1316), 0, False)


def tourist_camera_a():
    """The liner's tourists' camera (D1317): an old rangefinder, its body wrapped in pebbled black leather between a
    brushed silver top and bottom plate; a lens barrel of silver and black rings with a deep blue-violet glass, the
    viewfinder's two little windows, a shutter button, a winding knob and a rewind crank; a brown leather wrist strap.
    The lens looks along -Y (the character's front in Godot)."""
    k.reset()
    rnd = random.Random(1317)
    W, D, H = 0.13, 0.042, 0.078
    leather = k.mat("LeatherCamera", (0.13, 0.12, 0.11))
    silver = k.mat("MetalSilver", (0.62, 0.62, 0.60))
    silver_dk = k.mat("MetalSilverDark", (0.42, 0.42, 0.41))
    black = k.mat("MetalBlack", (0.07, 0.07, 0.07))
    glass = k.mat("LensGlass", (0.16, 0.18, 0.34))
    shine = k.mat("Shine", (1, 1, 1))
    ip.sbox("CameraLeather", (W * 0.99, D, H * 0.7), (0, 0, H * 0.45), leather, r=0.006)
    ip.sbox("CameraTop", (W, D * 1.02, H * 0.2), (0, 0, H * 0.9), silver, r=0.004)
    ip.sbox("CameraBottom", (W, D * 1.02, H * 0.1), (0, 0, H * 0.05), silver, r=0.003)
    # the lens: rings out from the body, each a little smaller
    y = -D / 2
    for i, (r, ln, m) in enumerate(((0.026, 0.008, silver), (0.024, 0.012, black), (0.022, 0.004, silver), (0.021, 0.012, silver_dk),
                                    (0.020, 0.005, black))):
        ss.cyl("CameraLens", r, ln, (0.012, y - ln / 2, H * 0.46), m, verts=32, rot=(math.pi / 2, 0, 0))
        y -= ln
    painted("LensGlass", Vector((0.012, y - 0.0005, H * 0.46)), (0, -1, 0), 0.016, glass, lift=0.0, up="Z")
    painted("Shine", Vector((0.006, y - 0.0012, H * 0.475)), (0, -1, 0), 0.0025, shine, lift=0.0, up="Z")
    # the viewfinder's and rangefinder's windows on the top plate's front
    for x, w in ((-0.045, 0.014), (0.042, 0.011)):
        ip.sbox("CameraWindow", (w, 0.003, 0.009), (x, -D * 0.52, H * 0.88), glass, r=0.002)
    ss.cyl("CameraKnob", 0.009, 0.008, (0.042, 0.004, H + 0.003), silver_dk, verts=20)
    ss.cyl("CameraButton", 0.004, 0.006, (0.022, 0.0, H + 0.002), silver, verts=14)
    ss.cyl("CameraCrank", 0.008, 0.006, (-0.042, 0.004, H + 0.002), silver_dk, verts=20)
    ip.sbox("CameraCrankArm", (0.012, 0.003, 0.002), (-0.036, 0.004, H + 0.006), silver, r=0.001)
    strap = k.mat("ClothLeatherStrap", (0.42, 0.26, 0.15))
    ip.rod("CameraStrap", [(W / 2, 0, H * 0.75), (W / 2 + 0.012, 0, H * 0.6), (W / 2 + 0.018, 0, H * 0.25), (W / 2 + 0.01, 0, H * 0.02),
                           (W / 2 - 0.004, 0, H * 0.15)], 0.0035, strap)
    ss.cyl("CameraLug", 0.003, 0.006, (W / 2 + 0.002, 0, H * 0.75), silver, verts=12, rot=(0, math.pi / 2, 0))
    return "tourist_camera_a"


MODELS = {f.__name__: f for f in (sky_lantern_a, goldfish_lantern_a, river_lantern_a, kite_a, kite_b, kite_c, hawk_a, gull_a, tourist_camera_a)}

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
