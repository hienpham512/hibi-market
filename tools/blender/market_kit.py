"""HIBI Market's Blender kit (docs/art-bible.md): stylised 3D "way A" for real time.

Adapted from Hibi Town's art pass 3 kit (tools/art_pass_3/blender/toon_kit.py in its
repo): bevelled boxes, planks and tapered roofs; round only where it matters, never
plain spheres; leaves and crops as painted cards; no outline shells (the owner, D56:
no stroke outlines anywhere). Hibi Town rendered these to pictures;
here they are exported to glTF and shaded in Godot by the toon shader
(src/world/toon/), which reads each material's name:

  <Name>               plain toon material, base colour = the painted colour
  <Name>__grain        wood grain painted in
  <Name>__glow         lit at night (lantern paper, window panes)
  Card__<texture>      a painted card (assets/textures/cards/<texture>.png), alpha-cut
  <Name>__noshadow     casts no shadow (small cards: crops, tufts, pot leaves)

Units are metres, Z up in Blender (Y up in Godot after export), pivot at the base centre.
"""
import contextlib
import math
import os
import random

import bpy
import bmesh
from mathutils import Vector, Matrix

CARDS_DIR = os.path.abspath("assets/textures/cards")
TILE_VERTS = 10  # sides of a round roof tile (gable_roof); the world objects use fewer
# The chunky pass (the owner, 7 Dec: "the art looks thin and sticky; make it thicker and rounder so it looks cute"):
# thin parts (posts, poles, rails, bars) are thickened, and bevels are wider and rounder. Applied to every model
# built with the kit.
THICKEN = 1.65        # how much thinner-than-0.14 m parts grow across (posts, rails, bars)  (D156: chunkier)
THICKEN_MAX = 0.085   # at most this much added
POLE_THICKEN = 1.7    # thin cylinders (poles, rods, cords stay thin under 0.012)
ROUND = 2.1           # bevel width multiplier (D156: slightly rounder edges, the same segments)
ROUND_MIN_SEGMENTS = 2
SMALL_KEEP_SEGMENTS = 0.0  # builder-side switch (off by default): bevelled parts whose longest side is under this
                           # keep the segments they ask for (the extra roundness is invisible on tiny pieces)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


# --- materials ------------------------------------------------------------------

def lin(c):
    """An sRGB colour (as painted) to Blender's linear colour."""
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)


_mats = {}


def mat(name, colour, grain=False, glow=False, pattern=None, soft=None):
    """A toon material: `colour` is sRGB 0..1 as painted; `pattern` names a fabric pattern
    (assets/textures/patterns/<pattern>.png) laid over it in Godot; `soft` = "skin", "cloth" or "hair" gives a
    character part its soft painted light (D40)."""
    full = name + ("__grain" if grain else "") + ("__glow" if glow else "") + (f"__pattern_{pattern}" if pattern else "") \
        + (f"__{soft}" if soft else "")
    key = (full, tuple(colour))
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*lin(colour), 1)
    bsdf.inputs["Roughness"].default_value = 1.0
    _mats[key] = m
    return m


def card_mat(texture, shadow=True, glow=False):
    name = "Card__" + texture + ("" if shadow else "__noshadow") + ("__glow" if glow else "")
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(CARDS_DIR, texture + ".png"))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 1.0
    try:
        m.surface_render_method = "DITHERED"
    except AttributeError:
        pass
    return m


# --- shapes ---------------------------------------------------------------------

def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _finish(obj, material, bevel=0.0, smooth=True, segments=3):
    obj.data.materials.append(material)
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        small = SMALL_KEEP_SEGMENTS > 0 and _longest(obj) < SMALL_KEEP_SEGMENTS
        b.width, b.segments, b.limit_method = bevel * ROUND, segments if small else max(segments, ROUND_MIN_SEGMENTS), "ANGLE"
        b.use_clamp_overlap = True
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
        try:
            obj.data.set_sharp_from_angle(angle=math.radians(40))
        except Exception:
            pass
    return obj


def _longest(obj):
    vs = [v.co for v in obj.data.vertices]
    return max(max(v[i] for v in vs) - min(v[i] for v in vs) for i in range(3)) if vs else 0.0


@contextlib.contextmanager
def unchunked():
    """Parts built inside `with unchunked():` keep the sizes they are given (no chunky() growth, no pole
    thickening): for patterns of thin bars that thickening would close up or push through what they sit on."""
    global THICKEN, POLE_THICKEN
    saved = THICKEN, POLE_THICKEN
    THICKEN = POLE_THICKEN = 1.0
    try:
        yield
    finally:
        THICKEN, POLE_THICKEN = saved


def chunky(size):
    """A box's size after the chunky pass: a long thin part (a post, a rail, a bar: two sides under 0.14 m, the third
    over three times the second) grows across."""
    dims = sorted(range(3), key=lambda i: size[i])
    a, b, c = (size[i] for i in dims)
    if b < 0.14 and c > 3.0 * b:
        out = list(size)
        for i in dims[:2]:
            out[i] = size[i] + min(size[i] * (THICKEN - 1.0), THICKEN_MAX)
        return tuple(out)
    return tuple(size)


def box(name, size, loc, material, bevel=0.03, rot=(0, 0, 0), segments=3):
    """A bevelled box. Small detail pieces (planks, slats, stones): segments=1, as in Hibi Town's detail kit."""
    size = chunky(size)
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return _finish(obj, material, bevel, segments=segments)


def cyl(name, r, depth, loc, material, verts=20, r2=None, rot=(0, 0, 0), bevel=0.0):
    if 0.012 <= r < 0.07 and depth > 6.0 * r:  # (a pole or rod: thicker; cords stay thin)
        k_ = POLE_THICKEN
        r, r2 = r * k_, (r2 * k_ if r2 is not None else None)
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, material, bevel)


def blob(name, size, loc, material, rot=(0, 0, 0), subdiv=2):
    """A soft, slightly squared body (a rounded box, not a ball)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    m = obj.modifiers.new("Round", "SUBSURF")
    m.levels = m.render_levels = subdiv
    return _finish(obj, material, 0)


def lathe(name, profile, loc, material, verts=24):
    """A turned shape (barrel, lantern, pot) from (radius, z) points, bottom to top."""
    mesh = bpy.data.meshes.new(name)
    obj = _link(bpy.data.objects.new(name, mesh))
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / verts), r * math.sin(2 * math.pi * i / verts), z)) for i in range(verts)])
    for a, b in zip(rings, rings[1:]):
        for i in range(verts):
            bm.faces.new([a[i], a[(i + 1) % verts], b[(i + 1) % verts], b[i]])
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj.location = loc
    return _finish(obj, material, 0)


def card(name, texture, size, loc, rot, normal_from=None, normal_up=0.0, shadow=True, glow=False):
    """A painted card.
    normal_from: a point; the card's normals then point away from it (a soft mass).
    normal_up: blends the normals toward straight up (crops, grass).
    shadow: False for small cards, whose long thin shadows read as dark streaks."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(card_mat(texture, shadow, glow))
    if normal_from is not None or normal_up > 0:
        mw = obj.matrix_world
        rot_inv = mw.to_3x3().inverted()
        normals = []
        for v in obj.data.vertices:
            world = mw @ v.co
            n = (world - Vector(normal_from)).normalized() if normal_from is not None else (mw.to_3x3() @ Vector((0, 0, 1))).normalized()
            n = (n * (1 - normal_up) + Vector((0, 0, 1)) * normal_up).normalized()
            normals.append((rot_inv @ n).normalized())
        obj.data.normals_split_custom_set_from_vertices(normals)
    return obj


def crossed_card(name, texture, size, loc, yaw=0.0, normal_up=0.6, shadow=False):
    """Two cards crossed at 90° (crops, tufts): they read from every camera corner.
    No shadow by default: the soil and the ground's own shading are enough."""
    for i in range(2):
        card(f"{name}{i}", texture, size, (loc[0], loc[1], loc[2] + size[1] / 2), (math.pi / 2, 0, yaw + i * math.pi / 2), normal_up=normal_up, shadow=shadow)


def planks(name, width, height, loc, material, count, thickness=0.05, axis="X", rnd=None, gap=0.012, rot_z=0.0):
    """A wall or panel of separate planks in three tones (Hibi Town's detail kit)."""
    rnd = rnd or random.Random(1)
    base = material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    step = width / count
    for i in range(count):
        tone = rnd.choice((0.92, 1.0, 1.07))
        colour = tuple(min(1.0, ((c ** (1 / 2.2)) * tone)) for c in base[:3])
        m = mat(material.name.split("__")[0] + f"T{int(tone * 100)}", colour, grain=True)
        off = -width / 2 + step * (i + 0.5)
        if axis == "X":
            local = (off, 0, 0)
            size = (step - gap, thickness, height * rnd.uniform(0.985, 1.0))
        else:
            local = (0, off, 0)
            size = (thickness, step - gap, height * rnd.uniform(0.985, 1.0))
        c, s = math.cos(rot_z), math.sin(rot_z)
        world = (loc[0] + local[0] * c - local[1] * s, loc[1] + local[0] * s + local[1] * c, loc[2])
        box(f"{name}{i}", size, world, m, bevel=0.012, rot=(rnd.uniform(-0.01, 0.01), 0, rot_z))


def gable_roof(name, width, depth, rise, loc, material, rows=6, overhang=0.18, thickness=0.19, rnd=None):
    """A gabled roof over a box `width` (X) by `depth` (Y) whose top is at loc:
    two thick sloping slabs with overhang, covered in overlapping rows of tiles
    (kawara) that follow the slope from the eave to the ridge, and a ridge."""
    rnd = rnd or random.Random(2)
    s = math.atan2(rise, depth / 2)
    length = (depth / 2 + overhang) / math.cos(s)
    ridge_y, ridge_z = loc[1], loc[2] + rise
    base = material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))   # from the ridge toward the eave
        normal = Vector((0, side * math.sin(s), math.cos(s)))  # out of the roof
        tilt = -side * s
        centre = Vector((loc[0], ridge_y, ridge_z)) + down * (length / 2)
        box(f"{name}Slab", (width + overhang * 2, length, thickness), tuple(centre), material, bevel=0.03, rot=(tilt, 0, 0))
        # round tiles (marugawara) in columns running down the slope, a round end at the eave
        columns = max(4, int((width + overhang * 2) / 0.17))
        span = width + overhang * 2 - 0.1
        for c in range(columns):
            x = loc[0] - span / 2 + span * (c + 0.5) / columns
            tone = rnd.uniform(0.9, 1.06)
            colour = tuple(min(1.0, (ch ** (1 / 2.2)) * tone) for ch in base[:3])
            tile_mat = mat(material.name + f"C{c % 5}", colour)
            mid = Vector((x, ridge_y, ridge_z)) + down * (length / 2) + normal * (thickness * 0.5)
            cyl(f"{name}Tiles{c}", 0.045, length - 0.04, tuple(mid), tile_mat, verts=TILE_VERTS,
                rot=(tilt - math.pi / 2, 0, 0))
            eave = Vector((x, ridge_y, ridge_z)) + down * (length - 0.01) + normal * (thickness * 0.5)
            cyl(f"{name}TileEnd{c}", 0.055, 0.04, tuple(eave), tile_mat, verts=TILE_VERTS + 2, rot=(tilt - math.pi / 2, 0, 0))
    ridge = mat("Ridge", (0.36, 0.40, 0.44))
    top = ridge_z + thickness * 0.5 + 0.1
    box(f"{name}Ridge", (width + overhang * 2 + 0.06, 0.18, 0.13), (loc[0], ridge_y, top), ridge, bevel=0.05)
    for x in (-1, 1):  # round end tiles (onigawara, simplified)
        cyl(f"{name}RidgeEnd", 0.1, 0.08, (loc[0] + x * (width / 2 + overhang + 0.06), ridge_y, top), ridge, verts=16,
            rot=(0, math.pi / 2, 0))


# --- Hibi Town's detail kit, ported (tools/art_pass_3/blender/detail_kit.py, toon_kit.py) ---


def tones(name, colour, n=3, spread=0.09, grain=False):
    """A few materials around one colour, for pieces that vary (planks, slats, stones)."""
    out = []
    for i in range(n):
        f = 1.0 + spread * (i - (n - 1) / 2) / max(1, (n - 1) / 2)
        out.append(mat(f"{name}{i}", tuple(min(1.0, c * f) for c in colour), grain=grain))
    return out


def slats(name, x0, x1, z0, z1, y, mats, rnd, face=-1, slat=0.17, depth=0.03, axis="X"):
    """Horizontal slats stacked up a wall face (the soba stall's lower panels):
    each its own tone, a little gap and a slight unevenness.
    axis "X": the wall runs along X at y (face -1: the front, -Y); "Y": along Y at x=y."""
    rows = max(1, int((z1 - z0) / slat))
    h = (z1 - z0) / rows
    for r in range(rows):
        z = z0 + h * (r + 0.5)
        trim = rnd.uniform(0, 0.015)
        length = (x1 - x0) - trim
        centre = (x0 + x1) / 2 + rnd.uniform(-trim, trim) / 2
        if axis == "X":
            box(name, (length, depth, h - 0.014), (centre, y + face * depth / 2, z), rnd.choice(mats), bevel=0, rot=(0, rnd.uniform(-0.006, 0.006), 0))
        else:
            box(name, (depth, length, h - 0.014), (y + face * depth / 2, centre, z), rnd.choice(mats), bevel=0, rot=(rnd.uniform(-0.006, 0.006), 0, 0))


def stone_band(name, size, loc, mats, rnd, course=0.14, block=0.42):
    """A low stone footing: a core box with stone blocks in offset courses on all
    four faces (Hibi Town's stone_courses, all around)."""
    sx, sy, sz = size
    box(name + "Core", (sx - 0.06, sy - 0.06, sz), (loc[0], loc[1], loc[2] + sz / 2), mats[0], bevel=0.03, segments=1)
    rows = max(1, int(sz / course))
    h = sz / rows
    for r in range(rows):
        z = loc[2] + h * (r + 0.5)
        for side, (length, along_x, offset) in enumerate(((sx, True, -sy / 2), (sx, True, sy / 2), (sy, False, -sx / 2), (sy, False, sx / 2))):
            t = -length / 2 - ((r + side) % 2) * block / 2
            while t < length / 2:
                a, b = max(t, -length / 2), min(t + block * rnd.uniform(0.8, 1.2), length / 2)
                if b - a > 0.06:
                    mid = (a + b) / 2
                    pos = (loc[0] + mid, loc[1] + offset, z) if along_x else (loc[0] + offset, loc[1] + mid, z)
                    size_b = (b - a - 0.02, 0.05, h - 0.02) if along_x else (0.05, b - a - 0.02, h - 0.02)
                    box(name, size_b, pos, rnd.choice(mats), bevel=0)
                t = b


def prism(name, profile, length, loc, material, bevel=0.02, segments=1):
    """A shape pushed along X from a (y, z) outline (a gable end, a ridge board)."""
    mesh = bpy.data.meshes.new(name)
    obj = _link(bpy.data.objects.new(name, mesh))
    bm = bmesh.new()
    front = [bm.verts.new((-length / 2, y, z)) for y, z in profile]
    back = [bm.verts.new((length / 2, y, z)) for y, z in profile]
    bm.faces.new(list(reversed(front)))
    bm.faces.new(back)
    n = len(profile)
    for i in range(n):
        bm.faces.new([front[i], front[(i + 1) % n], back[(i + 1) % n], back[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj.location = loc
    return _finish(obj, material, bevel, segments=segments)


def board_roof(name, width, depth, rise, loc, slab_mat, board_mats, rnd, overhang=0.24, thickness=0.21):
    """A gabled roof of boards (itabuki, the soba stall reference) over a box
    `width` (X) by `depth` (Y) whose top is at loc: two thick slabs with deep
    overhang (Hibi Town's thick, tapered roofs), boards running down the slope
    with battens across them and a ridge board. (No tilt on the slabs: tilted
    slabs swallow the boards along one half; hand-made unevenness comes from
    the boards' lengths and the posts.)"""
    s = math.atan2(rise, depth / 2)
    length = (depth / 2 + overhang) / math.cos(s)
    ridge = Vector((loc[0], loc[1], loc[2] + rise))
    span = width + overhang * 2
    for side in (-1, 1):
        down = Vector((0, side * math.cos(s), -math.sin(s)))
        normal = Vector((0, side * math.sin(s), math.cos(s)))
        tilt = -side * s
        centre = ridge + down * (length / 2)
        box(name + "Slab", (span, length, thickness), tuple(centre), slab_mat, bevel=0.04, rot=(tilt, 0, 0), segments=1)
        boards = max(6, int(span / 0.3))
        for i in range(boards):
            x = loc[0] - span / 2 + span * (i + 0.5) / boards
            run = length - rnd.uniform(0.0, 0.05)
            mid = ridge + down * (run / 2 + 0.02) + normal * (thickness / 2 + 0.012)
            mid.x = x
            box(name + "Board", (span / boards - 0.014, run, 0.024), tuple(mid), rnd.choice(board_mats), bevel=0,
                rot=(tilt, 0, 0))  # flush: a tilt of a degree crosses a toon step and bands
        for f in (0.3, 0.75):  # battens across the boards
            at = ridge + down * (length * f) + normal * (thickness / 2 + 0.04)
            box(name + "Batten", (span + 0.02, 0.05, 0.035), tuple(at), slab_mat, bevel=0.01, rot=(tilt, 0, 0), segments=1)
    top = ridge.z + thickness * 0.5 + 0.03
    prism(name + "Ridge", [(-0.13, -0.02), (0.13, -0.02), (0.0, 0.1)], span + 0.08, (loc[0], loc[1], top), slab_mat, bevel=0.02)
    return ridge


def ellipsoid_points(count, radii, rnd):
    """Points spread over an ellipsoid (Fibonacci sphere, jittered), for a crown's cards."""
    pts = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(count):
        y = 1 - (i / (count - 1)) * 2
        r = math.sqrt(max(0.0, 1 - y * y))
        a = golden * i + rnd.uniform(-0.2, 0.2)
        p = Vector((math.cos(a) * r * radii[0], math.sin(a) * r * radii[1], y * radii[2]))
        pts.append(p * rnd.uniform(0.82, 1.0))
    return pts


# --- characters' face planes (docs/character-pipeline.md 6.3) ----------------------


def face_plane(name, material, size, centre, radius, head_centre, segments=8, onto=None, gap=0.004):
    """A painted face plane laid over the front of the head (front = -Y), with
    the material of its expression atlas (a "Face__<atlas>" material).
    onto: the head object; each point of the card is then projected onto its
    rounded surface, `gap` in front of it. Points
    that miss the head, or every point without `onto`, follow a sphere of
    `radius`. Normals point out from the head's centre (shaded with the head)."""
    depsgraph = None
    if onto is not None:
        depsgraph = bpy.context.evaluated_depsgraph_get()
        depsgraph.update()
        head_eval = onto.evaluated_get(depsgraph)
        inverse = onto.matrix_world.inverted()
    mesh = bpy.data.meshes.new(name)
    obj = _link(bpy.data.objects.new(name, mesh))
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(segments + 1):
        row = []
        for i in range(segments + 1):
            u, v = i / segments, j / segments
            dx, dz = (u - 0.5) * size[0], (v - 0.5) * size[1]
            y = centre[1] + (dx * dx + dz * dz) / (2 * radius)
            if depsgraph is not None:
                start = inverse @ Vector((centre[0] + dx, centre[1] - 1.0, centre[2] + dz))
                hit, where, _normal, _index = head_eval.ray_cast(start, inverse.to_3x3() @ Vector((0, 1, 0)))
                if hit:
                    y = (onto.matrix_world @ where).y - gap
            row.append((bm.verts.new((centre[0] + dx, y, centre[2] + dz)), (u, v)))
        grid.append(row)
    for j in range(segments):
        for i in range(segments):
            quad = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
            face = bm.faces.new([q[0] for q in quad])
            face.smooth = True
            for loop, q in zip(face.loops, quad):
                loop[uv].uv = q[1]
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    mesh.normals_split_custom_set_from_vertices([(v.co - Vector(head_centre)).normalized() for v in mesh.vertices])
    return obj


def export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True,
                              export_extras=True, export_materials="EXPORT", export_image_format="AUTO")
    print("EXPORTED", path)
