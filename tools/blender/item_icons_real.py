"""Polish-01 item 29, the icon redraw's test sheet (D299): 8 goods' pictures made the world's way, for the owner's yes
before the rest of docs/requests/icon-redraw.md. Real parts and proportions with the realistic kits the world uses
(crop_plants.py's leaves and painted light, real_props.py's bark, rope and stone), the world's material families, no
toy smoothing; rendered with the world's materials (tools/capture_icons.sh --models).

  blender -b --factory-startup --python tools/blender/item_icons_real.py -- [ids]     # nothing: all

Writes assets/models/items_test/<id>.glb (a test folder: the game's icons are untouched until the owner says yes).
The storehouse's test picture is the world's own kura model (no new model).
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
import crop_plants as cp  # noqa: E402
import real_props as rp  # noqa: E402
import decor_objects as do  # noqa: E402

OUT = os.path.abspath(os.environ.get("ICON_OUT", "assets/models/items_real"))  # (staging until the set is checked)
rgb = cp.rgb


def _export(name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_apply=True,
                              export_yup=True, export_extras=True, export_materials="EXPORT", export_vertex_color="ACTIVE",
                              export_normals=True)
    print("TEST ICON", name)


def _plant_start(seed):
    k.reset()
    cp.PARTS.clear()
    cp.KEEPOUT.clear()
    return random.Random(seed)


def _plant_finish(name, tilt=0.0):
    height = max((o.location.z + o.dimensions.z / 2) for o, _ in cp.PARTS)
    cp.RADIUS[0] = max(0.08, max(max(abs(o.location.x) + o.dimensions.x / 2, abs(o.location.y) + o.dimensions.y / 2)
                                 for o, _ in cp.PARTS))
    cp.finish(height)
    if tilt:
        bpy.context.view_layer.objects.active.rotation_euler = (0, tilt, 0)
    _export(name)


def rice():
    """Harvested rice: a sheaf of ripe stalks tied with straw rope, the heavy golden heads bowed over at the top, the
    cut ends square at the bottom (as it hangs on the drying rack)."""
    rnd = _plant_start(29)
    stalk = rgb(196, 170, 96)
    head_c = (rgb(214, 172, 84), rgb(198, 156, 70))
    for i in range(26):
        a = i * math.tau / 26 + rnd.uniform(-0.1, 0.1)
        r = 0.018 + 0.012 * (i % 3)
        foot = Vector((math.cos(a) * r, math.sin(a) * r, 0.0))
        top = Vector((math.cos(a) * (r + 0.03), math.sin(a) * (r + 0.03), 0.36 + rnd.uniform(-0.03, 0.03)))
        cp.stem(f"Stalk{i}", tuple(foot), tuple(top), 0.0035, 0.003, stalk, verts=5, curve=False)
        bow = Vector((math.cos(a) * 0.09, math.sin(a) * 0.09, -0.02))
        tip = top + bow + Vector((0, 0, -0.05))
        cp.stem(f"Head{i}", tuple(top), tuple(tip), 0.004, 0.002, head_c[i % 2], verts=5)
        for g in range(5):  # (the grains along the bowed head)
            p = top.lerp(tip, 0.2 + g * 0.17)
            gr = cp.part(do.eball(f"Grain{i}_{g}", 0.008, tuple(p), cp._mat()) if hasattr(do, "eball") else
                         k.blob(f"Grain{i}_{g}", (0.012, 0.012, 0.018), tuple(p), cp._mat(), subdiv=1), head_c[(i + g) % 2])
    tie = rgb(170, 140, 80)
    for z in (0.12, 0.15):
        o = k.cyl(f"Tie{z}", 0.05, 0.014, (0, 0, z), cp._mat(), verts=14)
        cp.part(o, tie)
    _plant_finish("rice")


def daikon():
    """A pulled daikon: the long white root tapering to a fine tail, pale green at its shoulder, a few fine hair roots,
    the fresh lobed leaves fanning from its crown; lying at a slant."""
    rnd = _plant_start(31)
    prof = [(0.0, 0.0), (0.006, 0.03), (0.022, 0.1), (0.04, 0.2), (0.052, 0.3), (0.056, 0.38), (0.05, 0.42), (0.03, 0.44),
            (0.0, 0.445)]
    o = k.lathe("DaikonRoot", prof, (0, 0, 0), cp._mat(), verts=22)
    o["vgrad"] = [*rgb(246, 244, 234), *rgb(176, 206, 136), 0.3, 0.44]
    cp.part(o, cp.WHITE)
    for i in range(4):  # (hair roots)
        z = 0.08 + i * 0.07
        a = i * 2.1
        cp.stem(f"Hair{i}", (math.cos(a) * 0.03, math.sin(a) * 0.03, z), (math.cos(a) * 0.07, math.sin(a) * 0.07, z - 0.03),
                0.0015, 0.001, rgb(236, 230, 214), verts=5)
    greens = (rgb(72, 136, 66), rgb(84, 148, 70), rgb(64, 126, 62))
    for i in range(6):
        cp.pinnate(f"Leaf{i}", (0, 0, 0.44), i * math.tau / 6 + rnd.uniform(-0.2, 0.2), 0.35 + rnd.uniform(-0.1, 0.1),
                   0.2 * rnd.uniform(0.85, 1.05), greens[i % 3], bend=0.4, pairs=4, rnd=rnd)
    _plant_finish("daikon", tilt=1.0)


def dango():
    """Hanami dango: three soft rice dumplings (pink, white, green) on a split-bamboo skewer, each a little flattened
    where it presses its neighbour, a faint dusting of rice flour."""
    rnd = _plant_start(33)
    cp.stem("Skewer", (0, 0, -0.02), (0, 0, 0.42), 0.006, 0.005, rgb(214, 186, 132), verts=6, curve=False)
    for i, c in enumerate((rgb(238, 178, 186), rgb(246, 242, 230), rgb(160, 196, 120))):
        z = 0.07 + i * 0.105
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=16, radius=0.058, location=(0, 0, z))
        b = bpy.context.active_object
        b.name = f"Dango{i}"
        b.scale = (1.0, 1.0, 0.9)
        for v in b.data.vertices:  # (hand-rolled: not a perfect ball)
            v.co *= 1.0 + 0.03 * noise.noise(v.co * 18.0 + Vector((i, 0, 0)))
        for f in b.data.polygons:
            f.use_smooth = True
        b.data.materials.append(cp._mat())
        cp.part(b, c)
    _plant_finish("dango", tilt=0.5)


def ayu():
    """A sweetfish (ayu): a slim olive-brown back fading to a silver belly, the yellow mark behind the gill, the small
    fins and the forked tail, a dark eye; seen swimming (on its belly)."""
    _plant_start(35)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    for v in bm.verts:  # (a fish body: long, flat sided, the head blunt, thin toward the tail)
        x = v.co.x
        t = (x + 1.0) / 2.0  # 0 tail .. 1 head
        girth = math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.8
        v.co = Vector((x * 0.17, v.co.y * 0.03 * girth, v.co.z * 0.045 * girth + 0.06))
    me = bpy.data.meshes.new("Body")
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new("Body", me)
    bpy.context.scene.collection.objects.link(body)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(cp._mat())
    body["vgrad"] = [*rgb(222, 226, 222), *rgb(118, 112, 70), 0.035, 0.09]
    cp.part(body, rgb(200, 200, 190))
    fin = rgb(150, 140, 100)
    for name, pts in (("Tail", [(-0.165, 0, 0.06), (-0.23, 0, 0.1), (-0.205, 0, 0.06), (-0.23, 0, 0.02)]),
                      ("Dorsal", [(0.0, 0, 0.1), (0.05, 0, 0.13), (0.06, 0, 0.1)]),
                      ("Anal", [(-0.06, 0, 0.022), (-0.03, 0, 0.0), (-0.01, 0, 0.024)])):
        m2 = bpy.data.meshes.new(name)
        m2.from_pydata(pts, [], [list(range(len(pts)))])
        o = bpy.data.objects.new(name, m2)
        bpy.context.scene.collection.objects.link(o)
        m2.materials.append(cp._mat())
        sol = o.modifiers.new("T", "SOLIDIFY")
        sol.thickness = 0.004
        cp.part(o, fin)
    spot = k.blob("GillMark", (0.03, 0.062, 0.02), (0.09, 0, 0.065), cp._mat(), subdiv=1)
    cp.part(spot, rgb(224, 190, 80))
    for side in (-1, 1):
        eye = k.blob(f"Eye{side}", (0.016, 0.01, 0.016), (0.135, side * 0.019, 0.068), cp._mat(), subdiv=1)
        cp.part(eye, rgb(30, 28, 26))
    _plant_finish("ayu")


def wood():
    """Firewood: four split logs, each its own thickness, bark on, pale end grain with rings, tied with a straw rope."""
    k.reset()
    rnd = random.Random(37)
    barks = rp.shades("LogBark", rp.BARK, rnd, 3, 0.05)
    ends = rp.shades("LogEnd", rp.END_GRAIN, rnd, 3, 0.05)
    for i, (x, z) in enumerate(((-0.06, 0.055), (0.06, 0.055), (0.0, 0.15), (0.12, 0.15))):
        r = rnd.uniform(0.05, 0.062)
        rp.log("LogSplit", (x - 0.02, -0.2, z), (x + 0.02, 0.2, z), r, rnd.choice(barks), rnd.choice(ends), rnd)
    rope = k.mat("Rope", rgb(196, 168, 110))
    for y in (-0.1, 0.1):
        rp.rope_ring(f"Tie{y}", (0.03, y, 0.11), 0.115, 0.007, rope, axis="y")
    rp.st.finish("wood", OUT)  # (joins by material; no export there)
    _export("wood")


def fertilizer():
    """A sack of compost: a woven straw-coloured sack slumped a little, its top rolled open, dark crumbly compost
    heaped inside, a rope round its neck."""
    k.reset()
    rnd = random.Random(39)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
    for v in bm.verts:
        c = v.co
        c.z = c.z + 0.5
        h = c.z  # 0 bottom .. 1 top
        sag = 0.82 + 0.3 * math.sin(math.pi * min(1.0, h * 1.15)) - 0.22 * max(0.0, h - 0.75) * 4.0  # (full belly, gathered neck)
        c.x *= 0.26 * sag
        c.y *= 0.21 * sag
        c.z *= 0.36
        c += Vector((0, 0, 0)) + 0.012 * Vector((noise.noise(c * 14), noise.noise(c * 14 + Vector((5, 0, 0))), 0))
    me = bpy.data.meshes.new("Sack")
    bm.to_mesh(me)
    bm.free()
    sack = bpy.data.objects.new("Sack", me)
    bpy.context.scene.collection.objects.link(sack)
    sm = sack.modifiers.new("Soft", "SUBSURF")
    sm.levels = sm.render_levels = 2
    me.materials.append(k.mat("StrawSack", rgb(196, 168, 118)))
    k.blob("Compost", (0.16, 0.13, 0.07), (0, 0, 0.36), k.mat("SoilCompost", rgb(78, 58, 40)), subdiv=2)
    for i in range(14):  # (crumbs on top)
        k.blob("Crumb", (0.025, 0.02, 0.018), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.05, 0.05), 0.39 + rnd.uniform(0, 0.02)),
               k.mat("SoilCompost", rgb(70, 52, 36)), subdiv=1)
    rp.rope_ring("Neck", (0, 0, 0.31), 0.085, 0.008, k.mat("Rope", rgb(170, 140, 90)))
    _export("fertilizer")


def _ring(name, radius, r, z, mat, n=48):
    """A thin raised ring (a coin's rim) lying flat at height z."""
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=r, major_segments=n, minor_segments=6, location=(0, 0, z))
    o = bpy.context.active_object
    o.name = name
    o.scale = (1, 1, 0.6)
    o.data.materials.append(mat)
    return o


def coin():
    """A mon coin: a cast round brass coin with its square hole, a raised rim round the edge and the hole, four
    characters' worth of worn relief, darker in the hollows; standing a little tilted."""
    k.reset()
    brass = k.mat("MetalBrass", rgb(196, 156, 70))
    bm = bmesh.new()
    outer, hole, n = 0.15, 0.04, 48
    top, bot = [], []
    for z, lst in ((0.012, top), (-0.012, bot)):
        ring_o = [bm.verts.new((math.cos(i / n * math.tau) * outer, math.sin(i / n * math.tau) * outer, z)) for i in range(n)]
        ring_i = []
        for i in range(n):  # (the square hole: the inner ring follows a square)
            a = i / n * math.tau
            d = hole / max(abs(math.cos(a)), abs(math.sin(a)))
            ring_i.append(bm.verts.new((math.cos(a) * d, math.sin(a) * d, z)))
        lst.append((ring_o, ring_i))
    for (o, i_) in top + bot:
        for j in range(n):
            bm.faces.new((o[j], o[(j + 1) % n], i_[(j + 1) % n], i_[j]))
    (to, ti), (bo, bi) = top[0], bot[0]
    for j in range(n):
        bm.faces.new((to[j], bo[j], bo[(j + 1) % n], to[(j + 1) % n]))
        bm.faces.new((ti[(j + 1) % n], bi[(j + 1) % n], bi[j], ti[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("Coin")
    bm.to_mesh(me)
    bm.free()
    c = bpy.data.objects.new("Coin", me)
    bpy.context.scene.collection.objects.link(c)
    me.materials.append(brass)
    bv = c.modifiers.new("Edge", "BEVEL")
    bv.width = 0.004
    bv.segments = 2
    rim_mat = k.mat("MetalBrassDark", rgb(150, 112, 48))
    for r_ in (outer - 0.008, hole * 1.42 + 0.01):  # (the raised rims, slightly darker: rings)
        _ring("Rim", r_, 0.006, 0.014, rim_mat)
    for q in range(4):  # (the four characters' relief: worn blocks round the hole)
        a = q * math.pi / 2
        do.ebox(f"Glyph{q}", (0.036, 0.03, 0.006), (math.cos(a) * 0.09, math.sin(a) * 0.09, 0.014), rim_mat, rot=(0, 0, a))
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = c
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.rotation_euler = (math.radians(62), 0, math.radians(-20))  # (standing, a little turned)
    whole.location.z = 0.14
    _export("coin")


TESTS = {f.__name__: f for f in (rice, daikon, dango, ayu, wood, fertilizer, coin)}


# --- the shared builders (every part painted by crop_plants' light: one look for all the goods) ----------------------

def M():
    return cp._mat()


def P(o, c):
    cp.part(o, c)
    return o


def ball(name, r, loc, c, sc=(1.0, 1.0, 1.0), bump=0.0, seed=0, segs=24):
    """A round thing (fruit, an egg, a dumpling): a sphere scaled, a little uneven if `bump`."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=max(8, segs // 2), radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    for v in o.data.vertices:
        v.co = Vector((v.co.x * sc[0], v.co.y * sc[1], v.co.z * sc[2]))
        if bump:
            v.co *= 1.0 + bump * noise.noise(v.co * (6.0 / max(r, 0.01)) + Vector((seed, seed * 0.7, 0)))
    for f in o.data.polygons:
        f.use_smooth = True
    o.data.materials.append(M())
    return P(o, c)


def lath(name, prof, loc, c, verts=32):
    o = k.lathe(name, prof, loc, M(), verts=verts)
    for f in o.data.polygons:
        f.use_smooth = True
    return P(o, c)


def box(name, size, loc, c, bevel=0.01, rot=(0, 0, 0)):
    return P(k.box(name, size, loc, M(), bevel=bevel, rot=rot, segments=2), c)


def cyl(name, r, depth, loc, c, verts=24, r2=None, rot=(0, 0, 0)):
    return P(k.cyl(name, r, depth, loc, M(), verts=verts, r2=r2, rot=rot), c)


def rod(name, a, b, r, c, curve=False):
    cp.stem(name, a, b, r / cp.CHUBBY_STEM, r * 0.9 / cp.CHUBBY_STEM, c, verts=8, curve=curve)


def leaf(name, base, yaw, tilt, length, width, c, bend=0.4):
    cp.leaf(name, base, yaw, tilt, length, width, c, bend=bend)


GLAZE_WHITE = rgb(236, 232, 220)
GLAZE_INDIGO = rgb(58, 76, 120)
GLAZE_CELADON = rgb(150, 178, 150)
GLAZE_BROWN = rgb(122, 82, 54)
LACQUER_RED = rgb(150, 40, 34)
LACQUER_BLACK = rgb(34, 28, 26)
WOODC = rgb(168, 124, 80)
BAMBOO = rgb(206, 182, 120)
RICE = rgb(248, 246, 238)
NORI = rgb(34, 46, 34)
BROWN_GLAZE = rgb(150, 88, 40)


def bowl(r=0.15, h=0.1, glaze=GLAZE_INDIGO, inside=GLAZE_WHITE, z=0.0):
    """A glazed ceramic bowl on its foot ring (outside one glaze, inside pale). Returns the height of its contents."""
    lath("Bowl", [(0.0, 0.0), (r * 0.4, 0.0), (r * 0.42, 0.016), (r * 0.5, 0.018), (r * 0.82, h * 0.45), (r, h), (r * 0.985, h)],
         (0, 0, z), glaze)
    cyl("BowlIn", r * 0.96, 0.002, (0, 0, z + h + 0.001), inside, verts=32)  # (the bowl's mouth: its contents sit on it)
    return z + h + 0.003


def plate(r=0.17, c=GLAZE_WHITE, z=0.0, rim=0.028):
    lath("Plate", [(0.0, 0.0), (r * 0.55, 0.0), (r * 0.57, 0.008), (r * 0.9, rim * 0.7), (r, rim), (r * 0.96, rim + 0.004),
                   (r * 0.6, 0.014), (0.0, 0.014)], (0, 0, z), c)
    return z + 0.014


def tray(w=0.36, d=0.24, c=LACQUER_BLACK, z=0.0):
    box("Tray", (w, d, 0.02), (0, 0, z + 0.01), c, bevel=0.006)
    for sx in (-1, 1):
        box("TrayRim", (0.012, d, 0.03), (sx * (w / 2 - 0.006), 0, z + 0.025), c, bevel=0.004)
    for sy in (-1, 1):
        box("TrayRim", (w, 0.012, 0.03), (0, sy * (d / 2 - 0.006), z + 0.025), c, bevel=0.004)
    return z + 0.02


def cup(r=0.075, h=0.1, c=GLAZE_CELADON, liquid=None, z=0.0):
    """A yunomi tea cup, a little wider at the lip, its drink just below."""
    lath("Cup", [(0.0, 0.0), (r * 0.8, 0.0), (r * 0.82, 0.01), (r * 0.9, 0.012), (r, h), (r * 0.96, h)], (0, 0, z), c)
    if liquid:
        cyl("Drink", r * 0.93, 0.003, (0, 0, z + h + 0.002), liquid, verts=28)
    return z + h + 0.003


def broth(r, z, c):
    cyl("Broth", r, 0.006, (0, 0, z), c, verts=32)


def noodles(r, z, c, n=26, thick=0.007, rnd=None, flat=False):
    """A tangle of noodles over the broth: each one a curving strand."""
    rnd = rnd or random.Random(5)
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.0, r * 0.75)
        p0 = Vector((math.cos(a) * d, math.sin(a) * d, z + 0.004))
        b = a + rnd.uniform(1.2, 2.6)
        p2 = Vector((math.cos(b) * r * rnd.uniform(0.3, 0.85), math.sin(b) * r * rnd.uniform(0.3, 0.85), z + 0.004))
        mid = (p0 + p2) / 2 + Vector((0, 0, rnd.uniform(0.008, 0.02)))
        pts = [tuple(p0), tuple(mid), tuple(p2)]
        rr = thick * (1.6 if flat else 1.0)
        st_ = cp.stem(f"Noodle{i}", pts[0], pts[1], rr, rr, c, verts=6, curve=False)
        cp.stem(f"Noodle{i}b", pts[1], pts[2], rr, rr, c, verts=6, curve=False)


def scallions(z, r, rnd, n=9):
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, r)
        cyl("Negi", 0.01, 0.006, (math.cos(a) * d, math.sin(a) * d, z + 0.012), rgb(90, 150, 70), verts=10)


def skewer(a, b):
    rod("Skewer", a, b, 0.004, BAMBOO)


def fish(name, length=0.34, height=0.09, back=rgb(118, 112, 70), belly=rgb(222, 226, 222), fin=rgb(150, 140, 100),
         z=0.06, mark=None, flat=0.03, tail=1.0):
    """A fish seen swimming: a long flat-sided body, its back colour fading to the belly, the fins and forked tail, a
    dark eye; `mark` (colour) behind the gill."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    L = length / 2
    for v in bm.verts:
        x = v.co.x
        t = (x + 1.0) / 2.0
        girth = math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.8
        v.co = Vector((x * L, v.co.y * flat * girth, v.co.z * height / 2 * girth + z))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(body)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    body["vgrad"] = [*belly, *back, z - height * 0.2, z + height * 0.45]
    P(body, belly)
    tl = L * 0.4 * tail
    for nm, pts in (("Tail", [(-L * 0.95, 0, z), (-L - tl, 0, z + height * 0.55), (-L - tl * 0.7, 0, z), (-L - tl, 0, z - height * 0.55)]),
                    ("Dorsal", [(-L * 0.05, 0, z + height * 0.45), (L * 0.25, 0, z + height * 0.8), (L * 0.32, 0, z + height * 0.42)]),
                    ("Anal", [(-L * 0.4, 0, z - height * 0.42), (-L * 0.25, 0, z - height * 0.7), (-L * 0.1, 0, z - height * 0.42)])):
        m2 = bpy.data.meshes.new(nm)
        m2.from_pydata(pts, [], [list(range(len(pts)))])
        o = bpy.data.objects.new(nm, m2)
        bpy.context.scene.collection.objects.link(o)
        m2.materials.append(M())
        sol = o.modifiers.new("T", "SOLIDIFY")
        sol.thickness = 0.004
        P(o, fin)
    if mark:
        P(k.blob("Mark", (length * 0.09, flat * 2.1, height * 0.22), (L * 0.45, 0, z + height * 0.05), M(), subdiv=1), mark)
    for side in (-1, 1):
        P(k.blob(f"Eye{side}", (height * 0.18, 0.01, height * 0.18), (L * 0.78, side * flat * 0.62, z + height * 0.1), M(), subdiv=1),
          rgb(30, 28, 26))
    return body


def twig_with_fruit(rnd, fruit_r, colour, n=2, sc=(1.0, 1.0, 0.88), calyx=rgb(70, 90, 50), leaves=3, leaf_c=rgb(72, 120, 60),
                    shine_seed=0):
    """Fruit on a short twig with its leaves (as picked from the tree)."""
    tz = fruit_r * sc[2] * 2 + 0.035  # (the twig just above the fruit: short stalks)
    rod("Twig", (-0.14, 0.0, tz - 0.01), (0.12, 0.0, tz + 0.02), 0.008, rgb(104, 76, 52))
    step = min(0.13, fruit_r * 2.1)
    for i in range(n):
        x = -step * (n - 1) / 2 + i * step
        ball(f"Fruit{i}", fruit_r, (x, (i % 2) * 0.02, fruit_r * sc[2] + 0.005), colour, sc=sc, bump=0.015, seed=i + shine_seed)
        rod(f"Stalk{i}", (x, 0, fruit_r * sc[2] * 2), (x + 0.005, 0, tz), 0.004, rgb(96, 80, 50))
        if calyx:
            for c_ in range(4):
                leaf(f"Calyx{i}{c_}", (x, 0, fruit_r * sc[2] * 1.95), c_ * math.pi / 2 + 0.4, 0.1, fruit_r * 0.6, fruit_r * 0.35, calyx,
                     bend=0.2)
    for j in range(leaves):
        leaf(f"Leaf{j}", (0.02 + j * 0.05, 0, tz + 0.01), 0.3 + j * 1.9, 0.45, 0.15, 0.075, leaf_c, bend=0.5)


# --- fruit -------------------------------------------------------------------------------------------------------------

def persimmon():
    rnd = _plant_start(41)
    twig_with_fruit(rnd, 0.075, rgb(234, 112, 34), n=2, sc=(1.0, 1.0, 0.78), calyx=rgb(86, 96, 50))
    _plant_finish("persimmon")


def mikan():
    rnd = _plant_start(42)
    twig_with_fruit(rnd, 0.07, rgb(246, 140, 30), n=2, sc=(1.0, 1.0, 0.86), calyx=None)
    _plant_finish("mikan")


def ume():
    rnd = _plant_start(43)
    twig_with_fruit(rnd, 0.045, rgb(190, 204, 86), n=3, sc=(1.0, 1.0, 1.0), calyx=None, leaf_c=rgb(80, 126, 64))
    _plant_finish("ume")


def yusura():
    rnd = _plant_start(44)
    rod("Twig", (-0.14, 0.0, 0.14), (0.12, 0.0, 0.16), 0.007, rgb(104, 76, 52))
    for i in range(5):
        x = -0.1 + i * 0.05
        zz = 0.05 + (i % 2) * 0.03
        ball(f"Cherry{i}", 0.03, (x, (i % 2) * 0.02, zz), rgb(212, 28, 36), bump=0.01, seed=i)
        rod(f"Stalk{i}", (x, (i % 2) * 0.02, zz + 0.028), (x * 0.4, 0, 0.15), 0.0025, rgb(110, 120, 60))
    for j in range(3):
        leaf(f"Leaf{j}", (0.0 + j * 0.05, 0, 0.16), 0.3 + j * 2.0, 0.5, 0.15, 0.07, rgb(76, 124, 62))
    _plant_finish("yusura")


def kuwa():
    """Mulberries: a few long berries made of many tiny dark-purple drupelets, on a twig with a toothed leaf."""
    rnd = _plant_start(45)
    rod("Twig", (-0.14, 0.0, 0.17), (0.12, 0.0, 0.19), 0.007, rgb(104, 76, 52))
    for i in range(3):
        x = -0.07 + i * 0.07
        for d_ in range(16):
            zz = 0.04 + (d_ // 4) * 0.022
            a = (d_ % 4) * math.pi / 2 + (d_ // 4) * 0.6
            ball(f"Drupe{i}_{d_}", 0.012, (x + math.cos(a) * 0.012, math.sin(a) * 0.012, zz), rgb(72, 20, 52) if i else rgb(150, 30, 60),
                 segs=10)
        rod(f"Stalk{i}", (x, 0, 0.12), (x * 0.5, 0, 0.18), 0.003, rgb(110, 120, 60))
    leaf("Leaf", (0.03, 0, 0.19), 0.5, 0.45, 0.2, 0.12, rgb(74, 122, 60))
    _plant_finish("kuwa")


def cucumber():
    """Two fresh cucumbers, dark green with pale ribs and tiny bumps, a dried flower at one end, a curled tendril."""
    rnd = _plant_start(46)
    for i, (x, yaw) in enumerate(((-0.04, 0.2), (0.05, -0.15))):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1.0)
        for v in bm.verts:
            t = (v.co.x + 1) / 2
            g = 0.035 * (0.7 + 0.3 * math.sin(math.pi * t))
            v.co = Vector((v.co.x * 0.2, v.co.y * g, v.co.z * g + 0.04)) * (1.0 + 0.04 * noise.noise(v.co * 40))
        me = bpy.data.meshes.new("Cucumber")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("Cucumber", me)
        bpy.context.scene.collection.objects.link(o)
        o.location = (x, i * 0.05, i * 0.03)
        o.rotation_euler = (0, 0, yaw)
        for f in me.polygons:
            f.use_smooth = True
        me.materials.append(M())
        o["vgrad"] = [*rgb(40, 92, 40), *rgb(74, 128, 60), 0.0, 0.08]
        P(o, rgb(50, 100, 46))
        ball(f"Flower{i}", 0.01, (x + 0.2 * math.cos(yaw), i * 0.05 + 0.2 * math.sin(yaw), 0.04 + i * 0.03), rgb(232, 200, 80))
    leaf("Leaf", (-0.1, 0.08, 0.02), 2.4, 0.15, 0.2, 0.17, rgb(70, 124, 58), bend=0.3)
    _plant_finish("cucumber")


# --- the waters' catch ---------------------------------------------------------------------------------------------------

def carp():
    _plant_start(51)
    fish("Carp", length=0.36, height=0.12, back=rgb(150, 96, 46), belly=rgb(232, 196, 130), fin=rgb(190, 120, 60), flat=0.045)
    for side in (-1, 1):  # (barbels)
        rod(f"Barbel{side}", (0.17, side * 0.02, 0.05), (0.2, side * 0.03, 0.03), 0.002, rgb(170, 120, 70))
    _plant_finish("carp")


def tai():
    _plant_start(52)
    fish("Tai", length=0.32, height=0.15, back=rgb(214, 70, 72), belly=rgb(246, 200, 196), fin=rgb(220, 96, 90), z=0.09, flat=0.04)
    _plant_finish("tai")


def ayu_catch():
    _plant_start(53)
    fish("Ayu", mark=rgb(224, 190, 80))
    _plant_finish("ayu")


def tako():
    """An octopus: a soft rounded head, eight curling arms with pale suckers underneath, reddish brown."""
    rnd = _plant_start(54)
    ball("Head", 0.07, (0, 0.02, 0.13), rgb(176, 70, 60), sc=(1.0, 1.1, 1.25), bump=0.03)
    for i in range(8):
        a = i * math.tau / 8
        pts = [Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.07))]
        for s_ in range(1, 6):
            r_ = 0.03 + s_ * 0.03
            pts.append(Vector((math.cos(a + s_ * 0.25) * r_, math.sin(a + s_ * 0.25) * r_, 0.06 - s_ * 0.01 + (0.015 if s_ == 5 else 0))))
        for s_ in range(5):
            w = 0.018 * (1.0 - s_ / 6.0)
            cp.stem(f"Arm{i}_{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), w, w * 0.85, rgb(186, 82, 70), verts=8, curve=False)
            ball(f"Sucker{i}_{s_}", w * 0.4, tuple((pts[s_] + pts[s_ + 1]) / 2 - Vector((0, 0, w * 0.7))), rgb(236, 200, 186), segs=8)
    for side in (-1, 1):
        ball(f"Eye{side}", 0.012, (side * 0.035, -0.045, 0.12), rgb(40, 34, 30))
    _plant_finish("tako")


def shijimi():
    """Shijimi clams: a little heap of small dark shells, ridged, with their olive-gold sheen, two open."""
    rnd = _plant_start(55)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.08)
        zz = 0.02 + (0.025 if i > 5 else 0)
        o = ball(f"Shell{i}", 0.032, (math.cos(a) * d, math.sin(a) * d, zz), rgb(70, 62, 40), sc=(1.0, 0.45, 0.85), bump=0.02, seed=i)
        o.rotation_euler = (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), rnd.uniform(0, math.tau))
        o["vgrad"] = [*rgb(48, 42, 30), *rgb(132, 118, 64), zz - 0.02, zz + 0.03]
    _plant_finish("shijimi")


def nori():
    """Nori: a stack of dark green-black sheets, the top one a little lifted, with their fine paper texture."""
    rnd = _plant_start(56)
    for i in range(5):
        box(f"Sheet{i}", (0.3, 0.22, 0.004), (rnd.uniform(-0.006, 0.006), rnd.uniform(-0.006, 0.006), 0.004 + i * 0.006), NORI,
            bevel=0.001, rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    box("Top", (0.3, 0.22, 0.004), (0.02, 0.0, 0.05), rgb(46, 60, 42), bevel=0.001, rot=(0.25, 0, 0.1))
    _plant_finish("nori")


# --- materials and tools -----------------------------------------------------------------------------------------------

def stone():
    k.reset()
    rnd = random.Random(61)
    mats = rp.shades("Stone", rp.STONES, rnd, 3, 0.05)
    rp.rock("Rock", (0.26, 0.2, 0.18), (0.0, 0.0, 0.0), mats[0], rnd, sink=0.0)
    rp.rock("Rock", (0.16, 0.14, 0.12), (0.14, -0.08, 0.0), mats[1], rnd, sink=0.0)
    rp.rock("Rock", (0.12, 0.1, 0.09), (-0.12, -0.1, 0.0), mats[2], rnd, sink=0.0)
    _export("stone")


def bamboo_mat():
    k.reset()
    rnd = random.Random(62)
    mats = rp.shades("Bamboo", rgb(180, 170, 96), rnd, 3, 0.05)
    for i, (x, z) in enumerate(((-0.05, 0.03), (0.0, 0.03), (0.05, 0.03), (-0.025, 0.075), (0.025, 0.075))):
        rp.bamboo("Pole", (x - 0.03, -0.24, z), (x + 0.03, 0.24, z), 0.025, mats, rnd)
    rope = k.mat("Rope", rgb(186, 160, 106))
    for y in (-0.13, 0.13):
        rp.rope_ring(f"Tie{y}", (0.0, y, 0.055), 0.085, 0.006, rope, axis="y")
    rp.st.finish("bamboo", OUT)
    _export("bamboo")


def plank():
    k.reset()
    rnd = random.Random(63)
    mats = rp.shades("Plank", rgb(196, 150, 100), rnd, 4, 0.05)
    for i in range(4):
        rp.plank("Plank", (0.44, 0.1, 0.022), (rnd.uniform(-0.01, 0.01), -0.11 + (i % 2) * 0.115 if i < 2 else -0.05 + (i % 2) * 0.11,
                                                 0.012 + (i // 2) * 0.024), mats, rnd, rot=(0, 0, 0.0 if i < 2 else 0.12))
    _export("plank")


def nail():
    """Forged nails: square-shanked, tapering, flat-headed, dark iron with rust at the tips; a few lying, one standing."""
    _plant_start(64)
    iron = rgb(70, 68, 66)
    for i in range(5):  # (lying side by side, each a little turned)
        a = 0.45 + (i - 2) * 0.06
        d = Vector((math.cos(a), math.sin(a), 0.0))
        c = Vector((-0.02 + i * 0.012, -0.08 + i * 0.04, 0.008))
        box(f"Shank{i}", (0.17, 0.011, 0.011), tuple(c), iron, bevel=0.002, rot=(0, 0, a))
        box(f"Head{i}", (0.008, 0.03, 0.03), tuple(c + d * 0.088), rgb(84, 80, 76), bevel=0.003, rot=(0, 0, a))
        cyl(f"Tip{i}", 0.006, 0.02, tuple(c - d * 0.094), rgb(150, 90, 50), r2=0.001, rot=(0, math.pi / 2, a + math.pi))
    _plant_finish("nail")


def rope():
    """A coil of straw rope (two twisted strands), its loose end hanging out."""
    k.reset()
    m = k.mat("Rope", rgb(196, 168, 110))
    for ring in range(4):
        rp.rope_ring(f"Coil{ring}", (0, 0, 0.02 + ring * 0.022), 0.12 - ring * 0.004, 0.011, m, n=26)
    for ring in range(2):
        rp.rope_ring(f"CoilIn{ring}", (0, 0, 0.02 + ring * 0.022), 0.095, 0.011, m, n=24)
    rp.strand("End", (0.12, 0.0, 0.05), (0.2, -0.08, 0.01), 0.011, m)
    rp.st.finish("rope", OUT)
    _export("rope")


def land_deed():
    """A land deed: a rolled washi scroll on wooden rollers, half open, ink columns and a red seal showing."""
    _plant_start(65)
    box("Paper", (0.28, 0.2, 0.003), (0.02, 0.0, 0.03), rgb(240, 230, 206), bevel=0.001, rot=(0.12, 0, 0))
    cyl("Roll", 0.028, 0.24, (-0.13, 0.0, 0.03), rgb(234, 222, 196), rot=(math.pi / 2, 0, 0))
    for sy in (-1, 1):
        cyl("Knob", 0.012, 0.03, (-0.13, sy * 0.13, 0.03), rgb(110, 70, 40), rot=(math.pi / 2, 0, 0))
    for c_ in range(6):
        box("Ink", (0.006, 0.12, 0.001), (-0.06 + c_ * 0.035, 0.0, 0.04 + 0.008 * c_ * 0.12), rgb(40, 36, 34), bevel=0.0005, rot=(0.12, 0, 0))
    box("Seal", (0.04, 0.04, 0.001), (0.12, 0.05, 0.05), rgb(196, 40, 34), bevel=0.002, rot=(0.12, 0, 0))
    _plant_finish("land_deed")


def axe():
    _plant_start(66)
    rod("Handle", (-0.14, 0.0, 0.02), (0.1, 0.0, 0.34), 0.016, WOODC)
    box("Head", (0.05, 0.016, 0.12), (0.1, 0.0, 0.33), rgb(84, 86, 90), bevel=0.006, rot=(0, 0.65, 0))
    box("Edge", (0.012, 0.012, 0.12), (0.135, 0.0, 0.3), rgb(196, 198, 200), bevel=0.003, rot=(0, 0.65, 0))
    _plant_finish("axe")


def saw():
    _plant_start(67)
    rod("Handle", (-0.2, 0.0, 0.04), (-0.08, 0.0, 0.1), 0.016, rgb(150, 104, 66))
    box("Blade", (0.3, 0.004, 0.07), (0.08, 0.0, 0.16), rgb(186, 190, 194), bevel=0.002, rot=(0, -0.45, 0))
    for i in range(12):
        t = i / 11
        box("Tooth", (0.012, 0.004, 0.012), (-0.05 + 0.27 * t, 0.0, 0.12 + 0.12 * t - 0.03), rgb(160, 164, 168), bevel=0.001,
            rot=(0, 0.3, 0))
    _plant_finish("saw")


def pickaxe():
    _plant_start(68)
    rod("Handle", (0.0, 0.0, 0.0), (0.0, 0.0, 0.34), 0.016, WOODC)
    box("Head", (0.32, 0.03, 0.035), (0.0, 0.0, 0.33), rgb(80, 82, 86), bevel=0.008)
    for sx in (-1, 1):
        cyl("Point", 0.016, 0.06, (sx * 0.18, 0.0, 0.32), rgb(170, 172, 176), r2=0.002, rot=(0, sx * math.pi / 2 + sx * 0.25, 0))
    _plant_finish("pickaxe")


def cow_feed():
    """Cow feed: a wooden pail of rolled grain and pellets, a scoop of it heaped on top."""
    rnd = _plant_start(69)
    lath("Pail", [(0.0, 0.0), (0.12, 0.0), (0.135, 0.18), (0.125, 0.18)], (0, 0, 0), WOODC)
    for z in (0.04, 0.14):
        cyl("Hoop", 0.133 + z * 0.08, 0.012, (0, 0, z), rgb(70, 66, 60), verts=28)
    ball("Grain", 0.12, (0, 0, 0.17), rgb(206, 178, 110), sc=(1.0, 1.0, 0.4), bump=0.06)
    for i in range(18):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.09)
        cyl("Pellet", 0.008, 0.02, (math.cos(a) * d, math.sin(a) * d, 0.2 + rnd.uniform(0, 0.02)), rgb(140, 108, 60), verts=8,
            rot=(rnd.uniform(0, 3), rnd.uniform(0, 3), 0))
    _plant_finish("cow_feed")


def yomogi():
    rnd = _plant_start(70)
    for i in range(7):
        a = -0.9 + i * 0.3
        leaf(f"Yomogi{i}", (0, 0, 0.1), a + math.pi / 2, 1.0 - abs(a) * 0.3, 0.2, 0.09, rgb(96, 132, 86), bend=0.3)
    rod("Stems", (0, 0, 0.0), (0, 0, 0.11), 0.018, rgb(120, 140, 90))
    cyl("Band", 0.02, 0.02, (0, 0, 0.06), rgb(206, 182, 120), verts=16)
    _plant_finish("yomogi")


def kabutomushi():
    """A rhinoceros beetle: glossy dark-chestnut wing cases with their seam, the thorax and its short horn, the long
    forked head horn, six jointed legs."""
    _plant_start(71)
    ball("Wings", 0.1, (0, 0.06, 0.07), rgb(92, 46, 24), sc=(0.85, 1.25, 0.55))
    box("Seam", (0.004, 0.22, 0.004), (0, 0.07, 0.125), rgb(40, 20, 10), bevel=0.001)
    ball("Thorax", 0.07, (0, -0.1, 0.07), rgb(60, 30, 16), sc=(1.0, 0.8, 0.7))
    ball("Head", 0.035, (0, -0.17, 0.05), rgb(54, 28, 14))
    rod("Horn", (0, -0.19, 0.06), (0, -0.28, 0.17), 0.011, rgb(70, 36, 18), curve=True)
    for sx in (-1, 1):
        rod(f"Fork{sx}", (0, -0.28, 0.17), (sx * 0.02, -0.3, 0.2), 0.006, rgb(70, 36, 18))
        for j, y in enumerate((-0.11, -0.03, 0.06)):
            knee = (sx * 0.12, y + (j - 1) * 0.02, 0.06)
            rod(f"Leg{sx}{j}", (sx * 0.05, y, 0.05), knee, 0.006, rgb(40, 22, 12))
            rod(f"Shin{sx}{j}", knee, (sx * 0.17, y + (j - 1) * 0.05, 0.0), 0.004, rgb(40, 22, 12))
    _plant_finish("kabutomushi")


# --- the kitchens' goods -------------------------------------------------------------------------------------------------

def _onigiri_shape(name, loc, c, s=1.0):
    """A rice ball: a rounded triangle, thick, with a grainy surface."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1.0)
    for v in bm.verts:
        a = math.atan2(v.co.z, v.co.x)
        tri = 1.0 + 0.16 * math.cos(3 * (a - math.pi / 2))  # (three rounded corners, one at the top)
        v.co = Vector((v.co.x * 0.075 * tri, v.co.y * 0.04, v.co.z * 0.07 * tri)) * s
        v.co *= 1.0 + 0.03 * noise.noise(v.co * 160.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    return P(o, c)


def onigiri():
    _plant_start(81)
    z = plate(0.16, rgb(206, 190, 160))
    for i, x in enumerate((-0.05, 0.06)):
        _onigiri_shape(f"Onigiri{i}", (x, i * 0.03, z + 0.065), RICE)
        box(f"Nori{i}", (0.07, 0.084, 0.05), (x, i * 0.03, z + 0.025), NORI, bevel=0.01)
    _plant_finish("onigiri")


def yaki_onigiri():
    _plant_start(82)
    z = plate(0.16, GLAZE_CELADON)
    for i, x in enumerate((-0.05, 0.06)):
        _onigiri_shape(f"Onigiri{i}", (x, i * 0.03, z + 0.065), rgb(196, 132, 64))
    _plant_finish("yaki_onigiri")


def mochi():
    rnd = _plant_start(83)
    z = plate(0.15, LACQUER_RED)
    for i, (x, y) in enumerate(((-0.05, 0.0), (0.05, 0.02), (0.0, 0.07))):
        ball(f"Mochi{i}", 0.05, (x, y, z + 0.03), rgb(248, 244, 236), sc=(1.0, 1.0, 0.62), bump=0.01, seed=i)
        for d_ in range(6):  # (rice-flour dust)
            a = rnd.uniform(0, math.tau)
            ball("Flour", 0.004, (x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, z + 0.055), rgb(255, 255, 250), segs=6)
    _plant_finish("mochi")


def dango_skewer():
    rnd = _plant_start(84)
    z = plate(0.16, GLAZE_WHITE)
    skewer((-0.17, 0.0, z + 0.035), (0.17, 0.0, z + 0.035))
    for i, c in enumerate((rgb(238, 178, 186), rgb(246, 242, 230), rgb(160, 196, 120))):
        ball(f"Dango{i}", 0.045, (-0.09 + i * 0.085, 0.0, z + 0.04), c, sc=(0.92, 1.0, 0.95), bump=0.01, seed=i)
    _plant_finish("dango")


def tofu():
    _plant_start(85)
    z = plate(0.16, GLAZE_INDIGO)
    box("Tofu", (0.16, 0.12, 0.08), (0.0, 0.0, z + 0.04), rgb(246, 242, 226), bevel=0.008)
    for i in range(6):
        cyl("Negi", 0.008, 0.005, (-0.03 + i * 0.012, 0.01 * (i % 2), z + 0.083), rgb(90, 150, 70), verts=10)
    ball("Ginger", 0.014, (0.03, 0.0, z + 0.088), rgb(232, 196, 120), sc=(1, 1, 0.5))
    _plant_finish("tofu")


def aburaage():
    _plant_start(86)
    z = plate(0.16, GLAZE_WHITE)
    for i in range(2):
        o = ball(f"Age{i}", 0.08, (0.0, -0.03 + i * 0.06, z + 0.015 + i * 0.02), rgb(214, 158, 72), sc=(1.4, 0.8, 0.2), bump=0.05, seed=i)
        o.rotation_euler = (0, 0, 0.15 * i)
    _plant_finish("aburaage")


def inari():
    _plant_start(87)
    z = plate(0.16, LACQUER_BLACK)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Inari{i}", 0.05, (x, 0, z + 0.04), rgb(190, 126, 54), sc=(1.25, 0.85, 0.8), bump=0.05, seed=i)
        ball(f"Rice{i}", 0.035, (x + 0.05, 0, z + 0.045), RICE, sc=(0.6, 0.8, 0.8), bump=0.04)
    _plant_finish("inari")


def egg():
    _plant_start(88)
    for i, (x, y, rz) in enumerate(((-0.04, 0.0, 0.0), (0.05, 0.02, 0.5))):
        o = ball(f"Egg{i}", 0.05, (x, y, 0.05), rgb(222, 184, 140), sc=(1.0, 1.0, 1.3))
        o.rotation_euler = (0.3 * i, 0.8 if i else 0.0, rz)
    for i in range(14):  # (straw under them)
        a = i * 0.45
        rod(f"Straw{i}", (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.004), (math.cos(a + 1.5) * 0.12, math.sin(a + 1.5) * 0.12, 0.004),
            0.003, rgb(214, 186, 112))
    _plant_finish("egg")


def milk():
    _plant_start(89)
    lath("Bottle", [(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.15), (0.04, 0.2), (0.032, 0.24), (0.034, 0.25), (0.0, 0.25)],
         (0, 0, 0), rgb(248, 246, 238))
    cyl("Cap", 0.036, 0.012, (0, 0, 0.255), rgb(210, 70, 60), verts=20)
    box("Label", (0.06, 0.004, 0.05), (0, -0.054, 0.09), rgb(66, 110, 170), bevel=0.002)
    _plant_finish("milk")


def purin():
    _plant_start(90)
    z = plate(0.15, GLAZE_WHITE)
    lath("Purin", [(0.0, 0.0), (0.07, 0.0), (0.06, 0.06), (0.05, 0.085), (0.0, 0.088)], (0, 0, z), rgb(246, 214, 120))
    lath("Caramel", [(0.0, 0.0), (0.052, 0.0), (0.048, 0.008), (0.0, 0.012)], (0, 0, z + 0.082), rgb(140, 74, 24))
    _plant_finish("purin")


def castella():
    _plant_start(91)
    box("Paper", (0.26, 0.16, 0.003), (0, 0, 0.002), rgb(240, 232, 214), bevel=0.001)
    for i in range(2):
        x = -0.06 + i * 0.12
        box(f"Sponge{i}", (0.1, 0.12, 0.07), (x, 0, 0.04), rgb(246, 206, 110), bevel=0.004)
        box(f"Top{i}", (0.1, 0.12, 0.012), (x, 0, 0.078), rgb(140, 76, 34), bevel=0.003)
        box(f"Bottom{i}", (0.1, 0.12, 0.006), (x, 0, 0.006), rgb(180, 110, 50), bevel=0.002)
    _plant_finish("castella")


def imo_yokan():
    _plant_start(92)
    z = plate(0.15, GLAZE_CELADON)
    for i in range(3):
        box(f"Yokan{i}", (0.05, 0.12, 0.05), (-0.06 + i * 0.06, 0, z + 0.025), rgb(236, 196, 92), bevel=0.004, rot=(0, 0, 0.05 * i))
    _plant_finish("imo_yokan")


def senbei():
    rnd = _plant_start(93)
    for i in range(4):
        o = cyl(f"Senbei{i}", 0.08, 0.012, (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), 0.008 + i * 0.013), rgb(190, 130, 66),
                verts=28)
        o["vgrad"] = [*rgb(170, 108, 50), *rgb(206, 150, 80), 0.0, 0.06]
    o = cyl("SenbeiUp", 0.08, 0.012, (0.07, 0.0, 0.08), rgb(196, 136, 70), verts=28, rot=(0, 1.2, 0))
    box("Nori", (0.05, 0.004, 0.11), (0.09, -0.007, 0.08), NORI, bevel=0.002, rot=(0, 1.2, 0))
    _plant_finish("senbei")


def taiyaki():
    _plant_start(94)
    z = plate(0.17, GLAZE_WHITE)
    for i in range(2):
        b = fish(f"Taiyaki{i}", length=0.24, height=0.12, back=rgb(176, 108, 44), belly=rgb(222, 164, 84), fin=rgb(196, 128, 54),
                 z=0.0, flat=0.022, tail=0.8)
    for o, _ in cp.PARTS:
        if o.name.startswith(("Taiyaki", "Tail", "Dorsal", "Anal", "Eye")):
            o.rotation_euler = (math.pi / 2, 0, 0)
            o.location.z += z + 0.02
    _plant_finish("taiyaki")


def ichigo_daifuku():
    _plant_start(95)
    z = plate(0.15, LACQUER_RED)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Daifuku{i}", 0.05, (x, 0, z + 0.035), rgb(250, 246, 240), sc=(1, 1, 0.75), bump=0.01)
        ball(f"Berry{i}", 0.025, (x, 0, z + 0.075), rgb(214, 36, 44), sc=(1, 1, 1.2))
        for c_ in range(3):
            leaf(f"Calyx{i}{c_}", (x, 0, z + 0.1), c_ * 2.1, 0.2, 0.018, 0.012, rgb(80, 130, 60), bend=0.1)
    _plant_finish("ichigo_daifuku")


def _tea(name, liquid, cupc=GLAZE_CELADON, foam=False):
    _plant_start(hash(name) % 100)
    tray(0.26, 0.18, WOODC)
    zc = cup(0.07, 0.1, cupc, None, z=0.02)
    cyl("Tea", 0.066, 0.003, (0, 0, zc), liquid, verts=28)
    if foam:
        ball("Froth", 0.06, (0, 0, zc), rgb(150, 190, 90), sc=(1, 1, 0.08), bump=0.08)
    _plant_finish(name)


def green_tea():
    _tea("green_tea", rgb(150, 170, 60))


def hojicha():
    _tea("hojicha", rgb(130, 70, 34), GLAZE_BROWN)


def sesame_tea():
    _tea("sesame_tea", rgb(206, 180, 140), GLAZE_WHITE)


def matcha():
    _plant_start(96)
    z = bowl(0.1, 0.075, rgb(70, 56, 46), rgb(80, 64, 52))
    cyl("Matcha", 0.088, 0.005, (0, 0, z), rgb(110, 160, 60), verts=30)
    ball("Froth", 0.08, (0, 0, z + 0.003), rgb(150, 190, 90), sc=(1, 1, 0.06), bump=0.1)
    rod("Whisk", (0.13, 0.0, 0.0), (0.13, 0.0, 0.1), 0.014, BAMBOO)
    for i in range(10):
        a = i * math.tau / 10
        rod(f"Tine{i}", (0.13, 0.0, 0.1), (0.13 + math.cos(a) * 0.03, math.sin(a) * 0.03, 0.16), 0.002, BAMBOO)
    _plant_finish("matcha")


def matcha_latte():
    _plant_start(97)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.068, minor_radius=0.004, major_segments=32, minor_segments=5, location=(0, 0, 0.2))
    P(bpy.context.active_object, rgb(220, 232, 236))
    bpy.context.active_object.data.materials.append(M())
    lath("Milk", [(0.0, 0.006), (0.058, 0.006), (0.063, 0.1), (0.0, 0.1)], (0, 0, 0), rgb(246, 244, 236))
    lath("Green", [(0.0, 0.1), (0.063, 0.1), (0.067, 0.17), (0.0, 0.17)], (0, 0, 0), rgb(132, 176, 82))
    ball("Foam", 0.064, (0, 0, 0.17), rgb(236, 240, 222), sc=(1, 1, 0.15))
    _plant_finish("matcha_latte")


def kakigori():
    rnd = _plant_start(98)
    lath("Cup", [(0.0, 0.0), (0.04, 0.0), (0.045, 0.03), (0.1, 0.1), (0.096, 0.1)], (0, 0, 0), rgb(210, 226, 236))
    ball("Ice", 0.1, (0, 0, 0.12), rgb(246, 248, 250), sc=(1, 1, 0.85), bump=0.08)
    ball("Syrup", 0.08, (0.01, 0, 0.17), rgb(222, 40, 70), sc=(1, 1, 0.35), bump=0.1)
    _plant_finish("kakigori")


def _noodle_bowl(name, broth_c, noodle_c, toppings, flat=False):
    rnd = _plant_start(abs(hash(name)) % 1000)
    z = bowl(0.15, 0.1, LACQUER_RED if name != "houtou" else rgb(60, 50, 44), rgb(46, 30, 26))
    broth(0.135, z, broth_c)
    noodles(0.12, z, noodle_c, n=24, thick=0.008, rnd=rnd, flat=flat)
    toppings(z + 0.01, rnd)
    scallions(z + 0.01, 0.09, rnd)
    rod("Hashi", (-0.18, 0.12, z + 0.04), (0.16, 0.16, z + 0.05), 0.005, rgb(120, 80, 50))
    rod("Hashi2", (-0.18, 0.14, z + 0.045), (0.16, 0.19, z + 0.055), 0.005, rgb(120, 80, 50))
    _plant_finish(name)


def udon():
    _noodle_bowl("udon", rgb(196, 150, 90), rgb(246, 240, 222), lambda z, rnd: box("Kamaboko", (0.05, 0.02, 0.025), (0.05, -0.03, z + 0.01),
                 rgb(246, 236, 236), bevel=0.006))


def tsukimi_udon():
    def eggs(z, rnd):
        ball("White", 0.05, (0.02, 0.0, z), rgb(250, 248, 240), sc=(1.3, 1.1, 0.2))
        ball("Yolk", 0.026, (0.02, 0.0, z + 0.01), rgb(246, 170, 30), sc=(1, 1, 0.6))
    _noodle_bowl("tsukimi_udon", rgb(196, 150, 90), rgb(246, 240, 222), eggs)


def kitsune_udon():
    _noodle_bowl("kitsune_udon", rgb(196, 150, 90), rgb(246, 240, 222),
                 lambda z, rnd: ball("Age", 0.06, (0.02, 0.0, z + 0.01), rgb(206, 140, 56), sc=(1.4, 1.0, 0.18), bump=0.05))


def houtou():
    def veg(z, rnd):
        for i in range(3):
            box(f"Kabocha{i}", (0.04, 0.035, 0.03), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), z + 0.01), rgb(236, 150, 40),
                bevel=0.008)
        ball("Shiitake", 0.025, (0.05, 0.04, z + 0.012), rgb(110, 76, 50), sc=(1, 1, 0.4))
    _noodle_bowl("houtou", rgb(170, 120, 70), rgb(236, 222, 186), veg, flat=True)


def oden():
    rnd = _plant_start(99)
    lath("Pot", [(0.0, 0.0), (0.14, 0.0), (0.16, 0.08), (0.165, 0.1), (0.155, 0.1)], (0, 0, 0), rgb(70, 62, 56))
    broth(0.15, 0.102, rgb(196, 160, 100))
    cyl("Daikon", 0.04, 0.03, (-0.06, 0.0, 0.115), rgb(226, 210, 160), verts=20)
    ball("Egg", 0.03, (0.05, 0.04, 0.12), rgb(206, 170, 110), sc=(1, 1, 1.2))
    box("Konnyaku", (0.06, 0.05, 0.02), (0.04, -0.05, 0.112), rgb(110, 104, 100), bevel=0.006, rot=(0, 0, 0.4))
    skewer((0.0, 0.0, 0.08), (0.03, 0.08, 0.26))
    ball("Chikuwa", 0.022, (0.01, 0.03, 0.15), rgb(196, 140, 80), sc=(1, 1, 2.0))
    _plant_finish("oden")


def gyoza():
    _plant_start(100)
    z = plate(0.17, GLAZE_WHITE)
    for i in range(5):
        x = -0.1 + i * 0.05
        o = ball(f"Gyoza{i}", 0.045, (x, 0.0, z + 0.02), rgb(240, 228, 200), sc=(0.55, 1.15, 0.55))
        o["vgrad"] = [*rgb(176, 112, 50), *rgb(240, 228, 200), z, z + 0.03]
        o.rotation_euler = (0, 0, 0.15)
    _plant_finish("gyoza")


def okonomiyaki():
    rnd = _plant_start(101)
    z = plate(0.17, GLAZE_WHITE)
    ball("Cake", 0.13, (0, 0, z + 0.02), rgb(196, 140, 70), sc=(1, 1, 0.22), bump=0.04)
    ball("Sauce", 0.11, (0, 0, z + 0.035), rgb(80, 40, 20), sc=(1, 1, 0.1), bump=0.03)
    for i in range(4):
        rod(f"Mayo{i}", (-0.09, -0.06 + i * 0.04, z + 0.05), (0.09, -0.06 + i * 0.04 + 0.02, z + 0.05), 0.004, rgb(250, 244, 220))
    for i in range(10):
        box(f"Katsuobushi{i}", (0.02, 0.012, 0.002), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), z + 0.056), rgb(206, 150, 120),
            bevel=0.001, rot=(rnd.uniform(-0.6, 0.6), 0, rnd.uniform(0, 3)))
    _plant_finish("okonomiyaki")


def takoyaki():
    rnd = _plant_start(102)
    box("Boat", (0.26, 0.15, 0.02), (0, 0, 0.01), rgb(210, 180, 130), bevel=0.004)
    for i in range(6):
        x, y = -0.08 + (i % 3) * 0.08, -0.035 + (i // 3) * 0.07
        ball(f"Ball{i}", 0.034, (x, y, 0.05), rgb(198, 140, 70), bump=0.04, seed=i)
        ball(f"Sauce{i}", 0.03, (x, y, 0.07), rgb(80, 40, 20), sc=(1, 1, 0.4))
    for i in range(8):
        box(f"Aonori{i}", (0.006, 0.006, 0.002), (rnd.uniform(-0.1, 0.1), rnd.uniform(-0.05, 0.05), 0.085), rgb(80, 130, 50), bevel=0.001)
    skewer((0.08, 0.035, 0.06), (0.16, 0.1, 0.16))
    _plant_finish("takoyaki")


def tempura():
    rnd = _plant_start(103)
    z = plate(0.17, GLAZE_INDIGO)
    box("Paper", (0.2, 0.16, 0.002), (0, 0, z + 0.002), rgb(244, 240, 228), bevel=0.001, rot=(0, 0, 0.2))
    for i in range(2):
        pts = [Vector((-0.08 + 0.03 * t, -0.03 + i * 0.06, z + 0.03 + 0.03 * math.sin(t * 0.8))) for t in range(6)]
        for s_ in range(5):
            cp.stem(f"Shrimp{i}{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), 0.026 - s_ * 0.003, 0.024 - s_ * 0.003, rgb(226, 182, 96),
                    verts=10, curve=False)
        leaf(f"Tail{i}", tuple(pts[-1]), 0.0, 0.5, 0.03, 0.025, rgb(214, 70, 50), bend=0.2)
    ball("Kabocha", 0.05, (0.08, 0.0, z + 0.03), rgb(222, 176, 90), sc=(1.1, 0.5, 0.7), bump=0.06)
    _plant_finish("tempura")


def tamagoyaki():
    _plant_start(104)
    z = plate(0.16, GLAZE_CELADON)
    for i in range(3):
        o = box(f"Roll{i}", (0.045, 0.1, 0.055), (-0.05 + i * 0.05, 0, z + 0.03), rgb(248, 206, 80), bevel=0.012)
        o["vgrad"] = [*rgb(232, 186, 70), *rgb(250, 214, 100), z, z + 0.06]
    _plant_finish("tamagoyaki")


def kunsei_tamago():
    _plant_start(105)
    z = plate(0.15, GLAZE_BROWN)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Egg{i}", 0.045, (x, 0, z + 0.03), rgb(170, 110, 50), sc=(1.0, 1.0, 0.7))
        ball(f"Yolk{i}", 0.022, (x, 0, z + 0.055), rgb(236, 150, 40), sc=(1, 1, 0.3))
    _plant_finish("kunsei_tamago")


def iburigakko():
    _plant_start(106)
    z = plate(0.15, LACQUER_BLACK)
    for i in range(5):
        cyl(f"Slice{i}", 0.035, 0.012, (-0.08 + i * 0.04, 0.0, z + 0.025), rgb(214, 170, 96), verts=20, rot=(0, 1.2, 0))
    _plant_finish("iburigakko")


def umeboshi():
    _plant_start(107)
    z = bowl(0.09, 0.05, GLAZE_WHITE, GLAZE_WHITE)
    for i in range(4):
        a = i * math.tau / 4
        ball(f"Ume{i}", 0.026, (math.cos(a) * 0.03, math.sin(a) * 0.03, z), rgb(186, 36, 44), bump=0.12, seed=i)
    leaf("Shiso", (-0.06, 0.0, z), 0.4, 0.1, 0.07, 0.05, rgb(120, 40, 70), bend=0.2)
    _plant_finish("umeboshi")


def miso():
    _plant_start(108)
    lath("Tub", [(0.0, 0.0), (0.12, 0.0), (0.13, 0.13), (0.12, 0.13)], (0, 0, 0), WOODC)
    for z in (0.03, 0.1):
        cyl("Hoop", 0.128 + z * 0.06, 0.012, (0, 0, z), rgb(110, 90, 60), verts=28)
    ball("Miso", 0.115, (0, 0, 0.125), rgb(176, 116, 54), sc=(1, 1, 0.22), bump=0.05)
    rod("Paddle", (0.02, 0.0, 0.13), (0.1, 0.06, 0.28), 0.006, BAMBOO)
    _plant_finish("miso")


def soy_sauce():
    _plant_start(109)
    lath("Bottle", [(0.0, 0.0), (0.06, 0.0), (0.065, 0.16), (0.03, 0.2), (0.02, 0.24), (0.0, 0.25)], (0, 0, 0), rgb(60, 30, 20))
    box("Label", (0.07, 0.004, 0.08), (0, -0.064, 0.09), rgb(240, 228, 200), bevel=0.002)
    box("Kanji", (0.012, 0.004, 0.05), (0, -0.067, 0.09), rgb(170, 40, 34), bevel=0.001)
    cyl("Cork", 0.022, 0.02, (0, 0, 0.255), rgb(196, 160, 110), verts=14)
    _plant_finish("soy_sauce")


def anko():
    rnd = _plant_start(110)
    z = bowl(0.12, 0.07, GLAZE_WHITE, GLAZE_WHITE)
    ball("Anko", 0.1, (0, 0, z - 0.01), rgb(96, 36, 34), sc=(1, 1, 0.35), bump=0.06)
    for i in range(10):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.07)
        ball("Bean", 0.01, (math.cos(a) * d, math.sin(a) * d, z + 0.02), rgb(110, 40, 40), sc=(1.3, 1, 0.8), segs=10)
    _plant_finish("anko")


def dashi():
    _plant_start(111)
    z = bowl(0.13, 0.08, GLAZE_WHITE, GLAZE_WHITE)
    broth(0.12, z, rgb(214, 184, 120))
    box("Kombu", (0.12, 0.05, 0.004), (0.0, 0.03, z + 0.004), rgb(50, 66, 44), bevel=0.002, rot=(0, 0, 0.3))
    for i in range(6):
        box(f"Katsuo{i}", (0.03, 0.02, 0.002), (-0.05 + i * 0.02, -0.03, z + 0.006), rgb(206, 150, 120), bevel=0.001, rot=(0.3, 0, i))
    _plant_finish("dashi")


def noodle_dough():
    rnd = _plant_start(112)
    box("Board", (0.34, 0.24, 0.02), (0, 0, 0.01), rgb(196, 160, 116), bevel=0.004)
    ball("Dough", 0.08, (-0.03, 0, 0.05), rgb(244, 236, 214), sc=(1.1, 1, 0.5), bump=0.03)
    cyl("Pin", 0.018, 0.3, (0.08, 0.0, 0.04), rgb(184, 140, 90), rot=(math.pi / 2, 0, 0.4))
    for i in range(12):
        ball("Flour", 0.006, (rnd.uniform(-0.14, 0.14), rnd.uniform(-0.1, 0.1), 0.022), rgb(252, 252, 248), segs=6)
    _plant_finish("noodle_dough")


def clam_soup():
    rnd = _plant_start(113)
    z = bowl(0.13, 0.08, LACQUER_BLACK, LACQUER_RED)
    broth(0.12, z, rgb(222, 200, 150))
    for i in range(5):
        a = i * math.tau / 5
        o = ball(f"Clam{i}", 0.025, (math.cos(a) * 0.06, math.sin(a) * 0.06, z + 0.01), rgb(80, 70, 50), sc=(1, 0.5, 0.8))
        o.rotation_euler = (1.2, 0, a)
    scallions(z + 0.01, 0.06, rnd, 6)
    _plant_finish("clam_soup")


def grilled_ayu():
    _plant_start(114)
    plate(0.2, GLAZE_WHITE)
    fish("Ayu", back=rgb(120, 96, 60), belly=rgb(214, 196, 160), fin=rgb(110, 80, 50), mark=rgb(196, 150, 70), z=0.07)
    skewer((-0.22, 0.0, 0.12), (0.22, 0.0, 0.0))
    _plant_finish("grilled_ayu")


def smoked_ayu():
    _plant_start(115)
    fish("Ayu", back=rgb(120, 70, 30), belly=rgb(196, 140, 70), fin=rgb(110, 66, 30), z=0.07)
    rod("String", (-0.2, 0.0, 0.07), (-0.2, 0.0, 0.2), 0.003, rgb(196, 170, 120))
    _plant_finish("smoked_ayu")


def smoked_carp():
    _plant_start(116)
    fish("Carp", length=0.36, height=0.12, back=rgb(110, 60, 26), belly=rgb(190, 126, 60), fin=rgb(110, 64, 30), flat=0.045)
    _plant_finish("smoked_carp")


def carp_kabayaki():
    _plant_start(117)
    z = plate(0.18, LACQUER_BLACK)
    for i in range(2):
        o = box(f"Fillet{i}", (0.24, 0.07, 0.025), (0.0, -0.04 + i * 0.08, z + 0.015), rgb(150, 76, 30), bevel=0.012)
        o["vgrad"] = [*rgb(120, 56, 20), *rgb(176, 96, 40), z, z + 0.03]
    for i in range(3):
        skewer((-0.06 + i * 0.06, -0.12, z + 0.02), (-0.06 + i * 0.06, 0.12, z + 0.02))
    _plant_finish("carp_kabayaki")


def tai_shioyaki():
    _plant_start(118)
    plate(0.21, rgb(150, 178, 190))
    fish("Tai", length=0.3, height=0.13, back=rgb(196, 90, 70), belly=rgb(236, 206, 180), fin=rgb(200, 110, 80), z=0.08, flat=0.035)
    for i in range(8):
        ball("Salt", 0.005, (-0.1 + i * 0.03, 0.0, 0.15), rgb(255, 255, 255), segs=6)
    leaf("Haran", (0.0, 0.1, 0.02), 0.0, 0.05, 0.25, 0.08, rgb(60, 120, 60), bend=0.1)
    _plant_finish("tai_shioyaki")


def _nigiri(x, y, z, top):
    ball(f"Shari{x}", 0.04, (x, y, z + 0.02), RICE, sc=(1.3, 0.75, 0.55), bump=0.05)
    box(f"Neta{x}", (0.11, 0.05, 0.012), (x, y, z + 0.045), top, bevel=0.006, rot=(0, 0.05, 0))


def tai_nigiri():
    _plant_start(119)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.06, 0.07)):
        _nigiri(x, 0.0, z, rgb(246, 214, 206))
    ball("Wasabi", 0.012, (0.13, 0.05, z + 0.01), rgb(130, 170, 70))
    _plant_finish("tai_nigiri")


def ayu_zushi():
    _plant_start(120)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.07, 0.0, 0.07)):
        _nigiri(x, 0.0, z, rgb(170, 160, 120))
    leaf("Bamboo", (-0.14, 0.06, z), 0.0, 0.05, 0.28, 0.06, rgb(70, 130, 60), bend=0.1)
    _plant_finish("ayu_zushi")


def norimaki():
    _plant_start(121)
    z = plate(0.16, GLAZE_INDIGO)
    for i, (x, y) in enumerate(((-0.05, -0.03), (0.04, -0.03), (-0.005, 0.05), (0.08, 0.05))):
        cyl(f"Nori{i}", 0.035, 0.04, (x, y, z + 0.02), NORI, verts=24)
        cyl(f"Rice{i}", 0.03, 0.041, (x, y, z + 0.02), RICE, verts=24)
        cyl(f"Fill{i}", 0.01, 0.042, (x + 0.005, y, z + 0.02), rgb(240, 196, 70), verts=12)
        cyl(f"Fill2{i}", 0.008, 0.042, (x - 0.008, y + 0.005, z + 0.02), rgb(80, 140, 60), verts=10)
    _plant_finish("norimaki")


# --- farm items, currencies, lost things, the HUD's pictures ------------------------------------------------------------

def fish_trap():
    """A woven bamboo fish trap: a cone basket of split-bamboo strips bound by rings, its mouth open, a cord tied on."""
    _plant_start(131)
    for i in range(16):
        a = i * math.tau / 16
        rod(f"Strip{i}", (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.02), (math.cos(a) * 0.03, math.sin(a) * 0.03, 0.36), 0.005, BAMBOO)
    for j, z in enumerate((0.04, 0.12, 0.2, 0.28)):
        r_ = 0.13 - (z - 0.02) * 0.29
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.006, major_segments=24, minor_segments=5, location=(0, 0, z))
        o = bpy.context.active_object
        o.data.materials.append(M())
        P(o, rgb(150, 120, 70))
    rod("Cord", (0.03, 0.0, 0.36), (0.12, 0.0, 0.42), 0.004, rgb(196, 170, 120), curve=True)
    _plant_finish("fish_trap")


def net_tool():
    _plant_start(132)
    rod("Pole", (-0.2, 0.0, 0.0), (0.01, 0.0, 0.2), 0.012, BAMBOO)
    c = Vector((0.08, 0.0, 0.27))
    pts = [c + Vector((math.cos(t / 20 * math.tau) * 0.11, 0.0, math.sin(t / 20 * math.tau) * 0.11)) for t in range(21)]
    for i in range(20):
        rod(f"Rim{i}", tuple(pts[i]), tuple(pts[i + 1]), 0.005, rgb(150, 110, 60))
    ball("Mesh", 0.1, (0.09, 0.08, 0.24), rgb(240, 240, 232), sc=(1.0, 0.9, 1.1), bump=0.04)
    _plant_finish("net")


def cleaning_tool():
    _plant_start(133)
    rod("SawHandle", (-0.2, 0.02, 0.02), (-0.1, 0.02, 0.12), 0.016, WOODC)
    box("SawBlade", (0.25, 0.004, 0.07), (0.01, 0.02, 0.23), rgb(186, 190, 194), bevel=0.002, rot=(0, -0.785, 0))
    rod("PickHandle", (0.2, -0.02, 0.02), (-0.04, -0.02, 0.34), 0.016, rgb(120, 86, 56))
    box("PickHead", (0.2, 0.04, 0.045), (-0.04, -0.02, 0.34), rgb(80, 82, 86), bevel=0.008, rot=(0, 0.64, 0))
    cyl("Cord", 0.022, 0.03, (0.06, 0.0, 0.18), rgb(196, 40, 34), verts=14, rot=(0, -0.64, 0))
    _plant_finish("cleaning_tool")


def sapling():
    """A sapling ready to plant: a slim young tree with a few leaves, its roots in a ball of earth wrapped in burlap
    tied with twine."""
    rnd = _plant_start(134)
    ball("RootBall", 0.08, (0, 0, 0.06), rgb(170, 140, 96), sc=(1, 1, 0.8), bump=0.08)
    rod("Twine", (-0.08, 0.0, 0.09), (0.08, 0.0, 0.09), 0.004, rgb(206, 182, 120))
    rod("Trunk", (0, 0, 0.1), (0.01, 0.0, 0.36), 0.01, rgb(110, 80, 56), curve=True)
    for i in range(7):
        z = 0.22 + i * 0.022
        leaf(f"Leaf{i}", (0.005, 0, z), i * 2.2, 0.6, 0.09, 0.045, rgb(84, 140, 66), bend=0.3)
    _plant_finish("sapling")


def seed_bag():
    """A seed packet: a folded washi bag, its top rolled over, a painted sprout on its front, seeds spilling."""
    rnd = _plant_start(135)
    box("Bag", (0.16, 0.06, 0.22), (0, 0, 0.11), rgb(230, 214, 178), bevel=0.012)
    box("Fold", (0.165, 0.065, 0.03), (0, 0, 0.215), rgb(206, 186, 146), bevel=0.01)
    box("Label", (0.1, 0.004, 0.1), (0, -0.032, 0.11), rgb(246, 240, 226), bevel=0.003)
    rod("Sprout", (0, -0.036, 0.07), (0, -0.036, 0.13), 0.004, rgb(80, 140, 60))
    for sx in (-1, 1):
        leaf(f"SproutLeaf{sx}", (0, -0.04, 0.13), sx * 1.57, 0.3, 0.03, 0.02, rgb(80, 140, 60), bend=0.2)
    for i in range(7):
        ball("Seed", 0.007, (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, -0.04), 0.006), rgb(140, 100, 60), sc=(1.4, 1, 0.7), segs=8)
    _plant_finish("seed_bag")


def kokorozuke():
    """心付け: a small paper envelope standing, tied with red-and-white mizuhiki and its bow, a coin peeking out."""
    _plant_start(136)
    cyl("Coin", 0.06, 0.016, (0.0, 0.0, 0.3), rgb(214, 170, 74), verts=28, rot=(math.pi / 2, 0, 0))
    box("Envelope", (0.2, 0.025, 0.3), (0, 0, 0.15), rgb(246, 238, 220), bevel=0.006)
    box("CordR", (0.205, 0.03, 0.012), (0, 0, 0.14), rgb(214, 40, 40), bevel=0.003)
    box("CordW", (0.205, 0.03, 0.012), (0, 0, 0.125), rgb(250, 248, 244), bevel=0.003)
    for sx in (-1, 1):
        ball(f"Loop{sx}", 0.025, (sx * 0.03, -0.02, 0.14), rgb(214, 40, 40), sc=(1.2, 0.4, 0.8))
    _plant_finish("kokorozuke")


def kitsunebi():
    """Kitsunebi, the fox fire: a soft blue-white flame curling up from a little burning core, glowing."""
    k.reset()
    glow = k.mat("FoxFire", (0.62, 0.86, 1.0), glow=True)
    core = k.mat("FoxFireCore", (0.92, 0.98, 1.0), glow=True)
    outer = k.lathe("Flame", [(0.0, 0.0), (0.06, 0.015), (0.085, 0.06), (0.075, 0.12), (0.05, 0.19), (0.025, 0.26), (0.0, 0.32)],
                    (0, 0, 0), glow, verts=24)
    inner = k.lathe("Core", [(0.0, 0.01), (0.035, 0.025), (0.045, 0.06), (0.03, 0.11), (0.0, 0.15)], (0, -0.03, 0), core, verts=18)
    for o in (outer, inner):
        for f in o.data.polygons:
            f.use_smooth = True
        for v in o.data.vertices:  # (the tip bends over and the sides flicker)
            v.co.x += 0.05 * (v.co.z / 0.32) ** 2 + 0.008 * math.sin(v.co.z * 40 + v.co.y * 20)
    _export("kitsunebi")


def lost_fan():
    _plant_start(141)
    for i in range(9):
        a = -1.0 + i * 0.25
        box(f"Rib{i}", (0.012, 0.004, 0.2), (math.sin(a) * 0.1, 0.0, 0.03 + math.cos(a) * 0.1), rgb(150, 110, 70), bevel=0.001, rot=(0, a, 0))
    verts, faces = [], []
    for i in range(17):  # (the paper between the ribs: a band from 6 to 21 cm out, -1.0 to 1.0 rad)
        a = -1.0 + i * 2.0 / 16
        for r_ in (0.06, 0.21):
            verts.append((math.sin(a) * r_, 0.004, 0.03 + math.cos(a) * r_))
    for i in range(16):
        faces.append([i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
    me = bpy.data.meshes.new("Paper")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("Paper", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.003
    P(o, rgb(236, 220, 196))
    box("Pivot", (0.02, 0.012, 0.02), (0, 0, 0.03), rgb(60, 50, 40), bevel=0.004)
    _plant_finish("lost_fan")


def lost_comb():
    _plant_start(142)
    box("Spine", (0.2, 0.012, 0.05), (0, 0, 0.1), rgb(120, 64, 34), bevel=0.012)
    for i in range(16):
        box(f"Tooth{i}", (0.006, 0.01, 0.07), (-0.09 + i * 0.012, 0, 0.045), rgb(130, 72, 40), bevel=0.002)
    ball("Inlay", 0.012, (0.03, -0.007, 0.11), rgb(240, 200, 210), sc=(1, 0.3, 1))
    _plant_finish("lost_comb")


def lost_pouch():
    _plant_start(143)
    ball("Pouch", 0.09, (0, 0, 0.09), rgb(110, 60, 120), sc=(1, 0.8, 1.0), bump=0.05)
    ball("Neck", 0.04, (0, 0, 0.19), rgb(110, 60, 120), sc=(1, 0.8, 0.6), bump=0.05)
    rod("Tie", (-0.06, 0.0, 0.17), (0.06, 0.0, 0.17), 0.006, rgb(230, 190, 80))
    rod("Tassel", (0.06, 0.0, 0.17), (0.08, 0.0, 0.09), 0.005, rgb(230, 190, 80))
    _plant_finish("lost_pouch")


def lost_charm():
    _plant_start(144)
    box("Omamori", (0.12, 0.03, 0.18), (0, 0, 0.1), rgb(196, 44, 44), bevel=0.012)
    box("Band", (0.08, 0.034, 0.04), (0, 0, 0.12), rgb(236, 200, 90), bevel=0.004)
    rod("Cord", (0.0, 0.0, 0.19), (0.0, 0.0, 0.24), 0.004, rgb(236, 200, 90), curve=True)
    _plant_finish("lost_charm")


def lost_letter():
    _plant_start(145)
    box("Envelope", (0.26, 0.16, 0.012), (0, 0, 0.01), rgb(240, 232, 214), bevel=0.003, rot=(0, 0, 0.1))
    box("Line", (0.012, 0.1, 0.002), (0.06, 0.0, 0.018), rgb(50, 44, 40), bevel=0.001, rot=(0, 0, 0.1))
    ball("Seal", 0.022, (-0.06, 0.0, 0.018), rgb(180, 40, 40), sc=(1, 1, 0.25))
    _plant_finish("lost_letter")


def lost_pipe():
    _plant_start(146)
    rod("Stem", (-0.18, 0.0, 0.03), (0.16, 0.0, 0.03), 0.009, rgb(110, 80, 56))
    cyl("Mouth", 0.012, 0.05, (-0.18, 0.0, 0.03), rgb(196, 160, 80), rot=(0, math.pi / 2, 0))
    cyl("Bowl", 0.02, 0.045, (0.17, 0.0, 0.05), rgb(196, 160, 80), verts=16)
    _plant_finish("lost_pipe")


def lost_bell():
    _plant_start(147)
    ball("Bell", 0.08, (0, 0, 0.09), rgb(220, 178, 70), bump=0.01)
    box("Slit", (0.09, 0.02, 0.01), (0, -0.075, 0.07), rgb(80, 60, 30), bevel=0.003)
    rod("Cord", (0, 0, 0.17), (0.0, 0.0, 0.24), 0.007, rgb(200, 40, 40), curve=True)
    _plant_finish("lost_bell")


def lost_scarf():
    _plant_start(148)
    for i in range(3):
        o = box(f"Fold{i}", (0.28, 0.12, 0.02), (0.0, -0.03 + i * 0.03, 0.012 + i * 0.016), rgb(150, 190, 220), bevel=0.008,
                rot=(0, 0, 0.1 * i))
    box("Pattern", (0.28, 0.02, 0.004), (0.0, 0.03, 0.056), rgb(50, 80, 140), bevel=0.001, rot=(0, 0, 0.2))
    _plant_finish("lost_scarf")


def build():
    """Build: a carpenter's hammer (kanazuchi) on a plank with a few nails."""
    _plant_start(151)
    box("Plank", (0.3, 0.12, 0.025), (0, 0, 0.012), rgb(196, 150, 100), bevel=0.004)
    rod("Handle", (-0.12, -0.04, 0.04), (0.1, 0.05, 0.08), 0.012, WOODC)
    box("Head", (0.03, 0.12, 0.035), (0.11, 0.05, 0.09), rgb(70, 72, 76), bevel=0.008, rot=(0, 0, 0.4))
    for i in range(2):
        box(f"Nail{i}", (0.006, 0.006, 0.05), (-0.06 + i * 0.05, -0.02, 0.05), rgb(80, 78, 74), bevel=0.001)
    _plant_finish("build")


def book():
    _plant_start(152)
    box("Cover", (0.22, 0.28, 0.04), (0, 0, 0.02), rgb(70, 60, 110), bevel=0.006)
    box("Pages", (0.21, 0.27, 0.03), (0.004, 0, 0.02), rgb(240, 232, 214), bevel=0.003)
    for i in range(4):
        box(f"Bind{i}", (0.006, 0.004, 0.044), (-0.1, -0.09 + i * 0.06, 0.02), rgb(236, 220, 160), bevel=0.001)
    box("Title", (0.04, 0.16, 0.002), (0.06, 0, 0.042), rgb(240, 232, 214), bevel=0.001)
    _plant_finish("book")


def goals():
    _plant_start(153)
    cyl("Roll", 0.025, 0.26, (0, 0.0, 0.03), rgb(240, 228, 200), rot=(0, math.pi / 2, 0))
    box("Sheet", (0.24, 0.16, 0.003), (0, -0.09, 0.006), rgb(244, 236, 214), bevel=0.001)
    for i in range(3):
        box(f"Tick{i}", (0.02, 0.02, 0.002), (-0.08, -0.04 - i * 0.04, 0.009), rgb(196, 40, 34), bevel=0.003)
        box(f"Line{i}", (0.12, 0.006, 0.002), (0.02, -0.04 - i * 0.04, 0.009), rgb(50, 44, 40), bevel=0.001)
    _plant_finish("goals")


def orders():
    _plant_start(154)
    box("Board", (0.26, 0.03, 0.2), (0, 0, 0.12), rgb(150, 104, 66), bevel=0.006)
    for i, (x, z) in enumerate(((-0.06, 0.14), (0.06, 0.11))):
        box(f"Note{i}", (0.09, 0.004, 0.12), (x, -0.018, z), rgb(244, 236, 214), bevel=0.002, rot=(0, 0.06 * (i * 2 - 1), 0))
        ball(f"Pin{i}", 0.008, (x, -0.024, z + 0.05), rgb(196, 40, 34))
    for sx in (-1, 1):
        rod(f"Leg{sx}", (sx * 0.1, 0.0, 0.0), (sx * 0.1, 0.0, 0.05), 0.01, rgb(120, 86, 56))
    _plant_finish("orders")


def settings():
    """Settings: a wooden cog wheel (like the water wheel's gearing) on its axle."""
    _plant_start(155)
    cyl("Wheel", 0.11, 0.035, (0, 0, 0.12), WOODC, verts=32, rot=(math.pi / 2, 0, 0))
    for i in range(12):
        a = i * math.tau / 12
        box(f"Cog{i}", (0.035, 0.035, 0.03), (math.cos(a) * 0.125, 0, 0.12 + math.sin(a) * 0.125), rgb(150, 110, 70), bevel=0.006,
            rot=(0, -a, 0))
    cyl("Axle", 0.02, 0.06, (0, 0, 0.12), rgb(80, 70, 60), verts=16, rot=(math.pi / 2, 0, 0))
    _plant_finish("settings")


def person():
    """A person: a wooden kokeshi doll (painted kimono, black hair), the game's way of saying 'someone'."""
    _plant_start(156)
    lath("Body", [(0.0, 0.0), (0.06, 0.0), (0.062, 0.02), (0.05, 0.16), (0.04, 0.18), (0.0, 0.18)], (0, 0, 0), rgb(196, 60, 50))
    ball("Head", 0.055, (0, 0, 0.23), rgb(240, 222, 196))
    ball("Hair", 0.057, (0, 0.006, 0.245), rgb(36, 30, 28), sc=(1, 1, 0.75))
    for i in range(3):
        ball(f"Flower{i}", 0.012, (0.0 + (i - 1) * 0.03, -0.055, 0.08 + i * 0.02), rgb(240, 200, 80), sc=(1, 0.3, 1))
    _plant_finish("person")


def heart():
    """A heart: the classic outline, cut thick from red lacquered wood, its edges softened."""
    _plant_start(157)
    pts = []
    for i in range(48):
        t = i / 48 * math.tau
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * 0.009, 0.0, 0.17 + z * 0.009))
    me = bpy.data.meshes.new("Heart")
    me.from_pydata(pts, [], [list(range(48))])
    o = bpy.data.objects.new("Heart", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    sol = o.modifiers.new("T", "SOLIDIFY")
    sol.thickness = 0.06
    sol.offset = 0.0
    bv = o.modifiers.new("B", "BEVEL")
    bv.width = 0.02
    bv.segments = 4
    P(o, rgb(206, 52, 62))
    _plant_finish("heart")


def star():
    _plant_start(158)
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r_ = 0.15 if i % 2 == 0 else 0.065
        pts.append((math.cos(a) * r_, 0.0, 0.16 + math.sin(a) * r_))
    me = bpy.data.meshes.new("Star")
    me.from_pydata(pts + [(0, -0.03, 0.16), (0, 0.03, 0.16)], [],
                   [[i, (i + 1) % 10, 10] for i in range(10)] + [[(i + 1) % 10, i, 11] for i in range(10)])
    o = bpy.data.objects.new("Star", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    P(o, rgb(236, 186, 60))
    _plant_finish("star")


def clock():
    """A clock: a wooden-cased wall clock face with its hands at ten past ten."""
    _plant_start(159)
    cyl("Case", 0.13, 0.04, (0, 0, 0.14), rgb(120, 80, 50), verts=32, rot=(math.pi / 2, 0, 0))
    cyl("Face", 0.11, 0.004, (0, -0.021, 0.14), rgb(244, 236, 214), verts=32, rot=(math.pi / 2, 0, 0))
    for i in range(12):
        a = i * math.tau / 12
        box(f"Mark{i}", (0.006, 0.003, 0.016), (math.sin(a) * 0.09, -0.024, 0.14 + math.cos(a) * 0.09), rgb(50, 44, 40), bevel=0.001,
            rot=(0, a, 0))
    box("Hour", (0.008, 0.003, 0.055), (-0.02, -0.026, 0.155), rgb(40, 36, 34), bevel=0.001, rot=(0, -1.0, 0))
    box("Minute", (0.006, 0.003, 0.08), (0.025, -0.027, 0.165), rgb(40, 36, 34), bevel=0.001, rot=(0, 1.0, 0))
    _plant_finish("clock")


def sickle():
    _plant_start(160)
    rod("Handle", (-0.04, 0.0, 0.0), (-0.04, 0.0, 0.2), 0.014, WOODC)
    c = Vector((0.04, 0.0, 0.2))
    prev = Vector((-0.04, 0.0, 0.2))
    for i in range(1, 9):
        a = math.pi - i * math.pi / 8 * 0.9
        p = c + Vector((math.cos(a) * 0.09, 0.0, math.sin(a) * 0.09))
        box(f"Blade{i}", ((p - prev).length + 0.004, 0.004, 0.02 - i * 0.0015), (prev + p) / 2, rgb(190, 194, 198), bevel=0.001,
            rot=(0, -math.atan2(p.z - prev.z, p.x - prev.x), 0))
        prev = p
    _plant_finish("sickle")


def lantern():
    """A chōchin: a round red paper lantern on its bamboo ribs (fine rings), black lacquered caps top and bottom, a
    warm light inside, its hanging cord. (The HUD's atmosphere picture: it must read at 40 px.)"""
    _plant_start(161)
    prof = [(0.0, 0.03), (0.07, 0.035), (0.11, 0.07), (0.125, 0.13), (0.11, 0.19), (0.07, 0.225), (0.0, 0.23)]
    o = lath("Paper", prof, (0, 0, 0), rgb(214, 56, 44), verts=32)
    o["vgrad"] = [*rgb(196, 44, 36), *rgb(250, 150, 80), 0.03, 0.15]
    for i in range(7):  # (the ribs)
        z = 0.05 + i * 0.028
        rr = 0.125 * math.sin(math.pi * (z - 0.03) / 0.2) + 0.002
        bpy.ops.mesh.primitive_torus_add(major_radius=max(0.04, rr), minor_radius=0.002, major_segments=32, minor_segments=4,
                                         location=(0, 0, z))
        t = bpy.context.active_object
        t.data.materials.append(M())
        P(t, rgb(150, 36, 30))
    cyl("CapTop", 0.06, 0.02, (0, 0, 0.235), LACQUER_BLACK, verts=24)
    cyl("CapBottom", 0.06, 0.02, (0, 0, 0.025), LACQUER_BLACK, verts=24)
    box("Mark", (0.05, 0.004, 0.07), (0, -0.124, 0.13), rgb(30, 26, 24), bevel=0.002)
    rod("Cord", (0, 0, 0.245), (0, 0, 0.3), 0.004, rgb(40, 34, 30))
    _plant_finish("lantern")


ALL = {**TESTS, "ayu": ayu_catch, "dango": dango_skewer, "net": net_tool, "cleaning_tool": cleaning_tool,
       "bamboo": bamboo_mat}
for _f in (persimmon, mikan, ume, yusura, kuwa, cucumber, carp, tai, tako, shijimi, nori, stone, plank, nail, rope, land_deed,
           axe, saw, pickaxe, cow_feed, yomogi, kabutomushi, onigiri, yaki_onigiri, mochi, tofu, aburaage, inari, egg, milk, purin,
           castella, imo_yokan, senbei, taiyaki, ichigo_daifuku, green_tea, hojicha, sesame_tea, matcha, matcha_latte, kakigori,
           udon, tsukimi_udon, kitsune_udon, houtou, oden, gyoza, okonomiyaki, takoyaki, tempura, tamagoyaki, kunsei_tamago,
           iburigakko, umeboshi, miso, soy_sauce, anko, dashi, noodle_dough, clam_soup, grilled_ayu, smoked_ayu, smoked_carp,
           carp_kabayaki, tai_shioyaki, tai_nigiri, ayu_zushi, norimaki, fish_trap, sapling, seed_bag, kokorozuke, kitsunebi,
           lost_fan, lost_comb, lost_pouch, lost_charm, lost_letter, lost_pipe, lost_bell, lost_scarf, build, book, goals, orders,
           settings, person, heart, star, clock, sickle, lantern):
    ALL.setdefault(_f.__name__, _f)
ALL.pop("fertilizer", None)  # (the test's sack stays: below)
ALL["fertilizer"] = fertilizer
## The crops: their own ripe plants (crop_plants.py) except where a harvested good reads better (rice, daikon,
## cucumber above). The storehouse, shop and home are the world's own models (icon_capture.gd WORLD_ICONS).
PLANT_CROPS = ["ancient_tea", "azuki", "bamboo_shoot", "black_soybean", "cabbage", "chestnut", "edamame", "eggplant",
               "golden_rice", "kabocha", "matsutake", "napa_cabbage", "purple_carrot", "sakura_leaf", "sesame", "soybeans",
               "strawberry", "sweet_potato", "tea_leaves", "watermelon", "wheat", "white_strawberry", "yuzu"]


def plant_crop(crop):
    rnd = _plant_start(zlib_crc(crop))
    cp.CROPS[crop](3, rnd)
    _plant_finish(crop)


def zlib_crc(s):
    import zlib
    return zlib.crc32(s.encode())


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or (list(ALL) + PLANT_CROPS):
        try:
            ALL[n]() if n in ALL else plant_crop(n)
        except Exception as e:  # (one broken icon never stops the rest: it is reported)
            import traceback
            traceback.print_exc()
            print("FAILED", n, e)
