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

OUT = os.path.abspath("assets/models/items_test")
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

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or list(TESTS):
        TESTS[n]()
