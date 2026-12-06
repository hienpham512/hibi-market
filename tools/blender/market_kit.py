"""HIBI Market's Blender kit (docs/art-bible.md): stylised 3D "way A" for real time.

Adapted from Hibi Town's art pass 3 kit (tools/art_pass_3/blender/toon_kit.py in its
repo): bevelled boxes, planks and tapered roofs; round only where it matters, never
plain spheres; leaves and crops as painted cards; a thin warm-brown outline as an
inside-out shell (solidify, flipped normals). Hibi Town rendered these to pictures;
here they are exported to glTF and shaded in Godot by the toon shader
(src/world/toon/), which reads each material's name:

  <Name>               plain toon material, base colour = the painted colour
  <Name>__grain        wood grain painted in
  <Name>__glow         lit at night (lantern paper, window panes)
  Card__<texture>      a painted card (assets/textures/cards/<texture>.png), alpha-cut
  <Name>__noshadow     casts no shadow (small cards: crops, tufts, pot leaves)
  Outline              the warm-brown outline shell

Units are metres, Z up in Blender (Y up in Godot after export), pivot at the base centre.
"""
import math
import os
import random

import bpy
import bmesh
from mathutils import Vector, Matrix

OUTLINE = (0.20, 0.11, 0.07)  # a warm dark brown line, never black
CARDS_DIR = os.path.abspath("assets/textures/cards")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


# --- materials ------------------------------------------------------------------

def lin(c):
    """An sRGB colour (as painted) to Blender's linear colour."""
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)


_mats = {}


def mat(name, colour, grain=False, glow=False):
    """A toon material: `colour` is sRGB 0..1 as painted."""
    full = name + ("__grain" if grain else "") + ("__glow" if glow else "")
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


def outline_mat():
    if "Outline" in bpy.data.materials:
        return bpy.data.materials["Outline"]
    m = bpy.data.materials.new("Outline")
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*lin(OUTLINE), 1)
    m.use_backface_culling = True
    return m


def card_mat(texture, shadow=True):
    name = "Card__" + texture + ("" if shadow else "__noshadow")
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


def _finish(obj, material, bevel=0.0, outline=0.014, smooth=True):
    obj.data.materials.append(material)
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 3, "ANGLE"
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
        try:
            obj.data.set_sharp_from_angle(angle=math.radians(40))
        except Exception:
            pass
    if outline > 0:
        obj.data.materials.append(outline_mat())
        s = obj.modifiers.new("Outline", "SOLIDIFY")
        s.thickness = -outline
        s.use_flip_normals = True
        s.material_offset = 1
        s.offset = 1.0
    return obj


def box(name, size, loc, material, bevel=0.03, rot=(0, 0, 0), outline=0.014):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return _finish(obj, material, bevel, outline)


def cyl(name, r, depth, loc, material, verts=20, r2=None, rot=(0, 0, 0), bevel=0.0, outline=0.014):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, material, bevel, outline)


def blob(name, size, loc, material, rot=(0, 0, 0), outline=0.014, subdiv=2):
    """A soft, slightly squared body (a rounded box, not a ball)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    m = obj.modifiers.new("Round", "SUBSURF")
    m.levels = m.render_levels = subdiv
    return _finish(obj, material, 0, outline)


def lathe(name, profile, loc, material, verts=24, outline=0.014):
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
    return _finish(obj, material, 0, outline)


def card(name, texture, size, loc, rot, normal_from=None, normal_up=0.0, shadow=True):
    """A painted card (no outline: the painting carries its own).
    normal_from: a point; the card's normals then point away from it (a soft mass).
    normal_up: blends the normals toward straight up (crops, grass).
    shadow: False for small cards, whose long thin shadows read as dark streaks."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(card_mat(texture, shadow))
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


def planks(name, width, height, loc, material, count, thickness=0.05, axis="X", rnd=None, gap=0.012, rot_z=0.0, outline=0.012):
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
        box(f"{name}{i}", size, world, m, bevel=0.012, rot=(rnd.uniform(-0.01, 0.01), 0, rot_z), outline=outline)


def gable_roof(name, width, depth, rise, loc, material, rows=6, overhang=0.18, thickness=0.08, rnd=None):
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
        box(f"{name}Slab", (width + overhang * 2, length, thickness), tuple(centre), material, bevel=0.03, rot=(tilt, 0, 0), outline=0.016)
        # round tiles (marugawara) in columns running down the slope, a round end at the eave
        columns = max(4, int((width + overhang * 2) / 0.17))
        span = width + overhang * 2 - 0.1
        for c in range(columns):
            x = loc[0] - span / 2 + span * (c + 0.5) / columns
            tone = rnd.uniform(0.9, 1.06)
            colour = tuple(min(1.0, (ch ** (1 / 2.2)) * tone) for ch in base[:3])
            tile_mat = mat(material.name + f"C{c % 5}", colour)
            mid = Vector((x, ridge_y, ridge_z)) + down * (length / 2) + normal * (thickness * 0.5)
            cyl(f"{name}Tiles{c}", 0.045, length - 0.04, tuple(mid), tile_mat, verts=10,
                rot=(tilt - math.pi / 2, 0, 0), outline=0.01)
            eave = Vector((x, ridge_y, ridge_z)) + down * (length - 0.01) + normal * (thickness * 0.5)
            cyl(f"{name}TileEnd{c}", 0.055, 0.04, tuple(eave), tile_mat, verts=12, rot=(tilt - math.pi / 2, 0, 0), outline=0.01)
    ridge = mat("Ridge", (0.36, 0.40, 0.44))
    top = ridge_z + thickness * 0.5 + 0.1
    box(f"{name}Ridge", (width + overhang * 2 + 0.06, 0.18, 0.13), (loc[0], ridge_y, top), ridge, bevel=0.05, outline=0.016)
    for x in (-1, 1):  # round end tiles (onigawara, simplified)
        cyl(f"{name}RidgeEnd", 0.1, 0.08, (loc[0] + x * (width / 2 + overhang + 0.06), ridge_y, top), ridge, verts=16,
            rot=(0, math.pi / 2, 0), outline=0.012)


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


def export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True,
                              export_extras=True, export_materials="EXPORT", export_image_format="AUTO")
    print("EXPORTED", path)
