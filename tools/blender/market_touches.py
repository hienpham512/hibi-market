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


# --- birds ----------------------------------------------------------------------------------------------------------

def bird(name, span, cols, rnd, fingers, forked):
    """A gliding bird of real parts: a round head (cute), a body, layered feathers on each wing (coverts over
    secondaries, primaries spread at the hand), a tail fan; each feather its own length and shade."""
    k.reset()
    L = span * 0.4
    b = ip.soft(k.lathe("Feather" + name + "Body", [(0.0, -L * 0.42), (L * 0.13, -L * 0.34), (L * 0.17, -L * 0.1), (L * 0.15, L * 0.15),
                                                   (L * 0.09, L * 0.36), (0.0, L * 0.45)], (0, 0, 0), k.mat("Feather" + name + "Body", cols["body"]), verts=20))
    b.rotation_euler = (-math.pi / 2, 0, 0)
    b.scale = (1.0, 1.0, 0.85)
    bl = ip.soft(k.lathe("Feather" + name + "Belly", [(0.0, -L * 0.3), (L * 0.15, -L * 0.12), (L * 0.13, L * 0.2), (0.0, L * 0.32)], (0, 0, -L * 0.035),
                         k.mat("Feather" + name + "Belly", cols["belly"]), verts=18))
    bl.rotation_euler = (-math.pi / 2, 0, 0)
    bl.scale = (0.96, 1.0, 0.7)
    hr = L * 0.17  # (a round head, a little big: the cute part)
    hc = Vector((0, -L * 0.46, L * 0.06))
    ip.soft(k.lathe("Feather" + name + "Head", [(0.0, -hr), (hr * 0.7, -hr * 0.75), (hr, -hr * 0.1), (hr * 0.9, hr * 0.45), (hr * 0.5, hr * 0.85), (0.0, hr)],
                    tuple(hc), k.mat("Feather" + name + "Head", cols["head"]), verts=20))
    beak = k.mat(name + "Beak", cols["beak"])
    bk = ip.soft(k.lathe(name + "Beak", [(0.0, 0.0), (hr * 0.3, 0.0), (hr * 0.22, hr * 0.5), (hr * 0.1, hr * 0.9), (0.0, hr * 1.0)], (0, hc.y - hr * 0.82, hc.z - hr * 0.08), beak, verts=12))
    bk.rotation_euler = (math.pi / 2 + 0.15, 0, 0)
    tipm = k.mat(name + "BeakTip", cols["beak_tip"])
    if cols.get("hook"):
        ip.rod(name + "BeakTip", [(0, hc.y - hr * 1.65, hc.z - hr * 0.2), (0, hc.y - hr * 1.78, hc.z - hr * 0.42)], hr * 0.08, tipm)
    else:
        ss.stud(name + "BeakTip", (0, hc.y - hr * 1.55, hc.z - hr * 0.3), hr * 0.1, tipm, facing=(math.pi / 2, 0, 0))
    eye = k.mat(name + "EyeGloss", (0.05, 0.04, 0.04))
    ring = k.mat(name + "EyeRing", cols["eye_ring"])
    for sd in (-1, 1):
        n = Vector((sd * 0.85, -0.38, 0.3)).normalized()
        c = hc + n * hr * 0.97
        painted(name + "EyeRing", c, n, hr * 0.3, ring, lift=0.001)
        painted(name + "EyeGloss", c, n, hr * 0.21, eye, lift=0.003)
        painted(name + "EyeShine", c + Vector((0, -hr * 0.06, hr * 0.07)), n, hr * 0.06, k.mat("Shine", (1, 1, 1)), lift=0.005)
    half = span / 2
    for sd in (-1, 1):
        side = Vector((sd, 0, 0))

        def edge(x):  # (the wing's leading edge: out from the shoulder, swept back a little, a gentle dihedral)
            return Vector((sd * x, -L * 0.12 + 0.12 * x * x / half, 0.05 * span * (x / half) ** 1.4))
        for i in range(11):  # (secondaries, back from the arm)
            x = L * 0.12 + (half * 0.5 - L * 0.12) * i / 10
            ln = L * (0.42 - 0.08 * i / 10) * rnd.uniform(0.94, 1.06)
            r0 = edge(x)
            strip("Secondary" + name, r0, r0 + Vector((sd * 0.01, ln, -0.01)), span * 0.06, k.mat("Secondary" + name, jit(cols["secondary"], rnd, 0.04)), curl=0.006, side=side)
        for i in range(fingers):  # (primaries at the hand, spread like fingers)
            f = i / max(1, fingers - 1)
            r0 = edge(half * (0.5 + 0.08 * f))
            ang = -0.15 + 1.0 * f + 0.4
            ln = half * (0.38 + 0.12 * f) * rnd.uniform(0.95, 1.05)
            d = Vector((sd * math.sin(ang), math.cos(ang) * 0.8, 0.0))
            strip("Primary" + name, r0, r0 + d * ln + Vector((0, 0, 0.02 * f)), span * 0.055, k.mat("Primary" + name, jit(cols["primary"], rnd, 0.04)), curl=0.012,
                  side=Vector((math.cos(ang), -sd * math.sin(ang), 0)))
            if cols.get("tips"):  # (the gull's white spot near each black tip)
                painted("Feather" + name + "Spot", r0 + d * ln * 0.82 + Vector((0, 0, 0.02 * f + 0.004)), (0, 0, 1), span * 0.011,
                        k.mat("Feather" + name + "Spot", (0.97, 0.97, 0.96)), lift=0.002)
        for row in range(2):  # (coverts over the arm, two rows, shorter, overlapping)
            for i in range(9):
                x = L * 0.1 + (half * 0.55) * i / 8
                ln = L * (0.2 - 0.05 * row) * rnd.uniform(0.9, 1.1)
                r0 = edge(x) + Vector((0, -0.005 + row * L * 0.05, 0.008 + 0.004 * row))
                strip("Covert" + name, r0, r0 + Vector((0, ln, -0.004)), span * 0.065, k.mat("Covert" + name, jit(cols["covert"], rnd, 0.05)), curl=0.003, side=side)
        if cols.get("bars"):  # (the kite's pale patch under the hand)
            painted("Feather" + name + "Window", edge(half * 0.55) + Vector((0, L * 0.12, -0.012)), (0, 0, -1), span * 0.04,
                    k.mat("Feather" + name + "Window", cols["bars"]), lift=0.002, squash=0.6)
    for i in range(10):  # (the tail fan)
        f = (i / 9) * 2 - 1
        ln = L * (0.5 + (0.08 * abs(f) if forked else -0.06 * abs(f))) * rnd.uniform(0.96, 1.04)
        root = Vector((0, L * 0.36, 0.005))
        strip("Feather" + name + "Tail", root, root + Vector((f * ln * 0.38, ln, 0.0)), span * 0.06, k.mat("Feather" + name + "Tail", jit(cols["tail"], rnd, 0.04)),
              curl=0.004, side=Vector((1, -f * 0.3, 0)))
    for sd in (-1, 1):  # (feet tucked under)
        ip.rod(name + "Foot", [(sd * L * 0.06, L * 0.12, -L * 0.1), (sd * L * 0.06, L * 0.24, -L * 0.11)], L * 0.018, k.mat(name + "Foot", cols["foot"]))
    return name.lower() + "_a"


def hawk_a():
    return bird("Hawk", 1.4, {"body": (0.45, 0.31, 0.20), "belly": (0.62, 0.47, 0.32), "head": (0.52, 0.38, 0.26), "beak": (0.25, 0.22, 0.2),
                              "beak_tip": (0.12, 0.1, 0.1), "hook": True, "eye_ring": (0.92, 0.80, 0.36), "secondary": (0.36, 0.25, 0.17),
                              "primary": (0.22, 0.16, 0.12), "covert": (0.50, 0.36, 0.23), "tail": (0.40, 0.29, 0.20), "foot": (0.85, 0.74, 0.32),
                              "bars": (0.86, 0.80, 0.68)}, random.Random(1315), 6, True)


def gull_a():
    return bird("Gull", 1.05, {"body": (0.97, 0.97, 0.96), "belly": (0.99, 0.99, 0.98), "head": (0.98, 0.98, 0.97), "beak": (0.96, 0.80, 0.24),
                               "beak_tip": (0.82, 0.18, 0.14), "eye_ring": (0.86, 0.24, 0.20), "secondary": (0.70, 0.73, 0.77),
                               "primary": (0.14, 0.14, 0.15), "tips": True, "covert": (0.74, 0.77, 0.80), "tail": (0.97, 0.97, 0.96),
                               "foot": (0.94, 0.80, 0.30)}, random.Random(1316), 8, False)


MODELS = {f.__name__: f for f in (sky_lantern_a, goldfish_lantern_a, river_lantern_a, kite_a, hawk_a, gull_a)}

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
