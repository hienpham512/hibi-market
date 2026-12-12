"""D422 (the owner 12 Dec: "when a customer's hearts are full they reset, and the player gets a gift from that customer:
a decoration, or a unique decoration linked to that character; generate these unique decorations and show them in the
character's card"). Each customer's keepsake: an ema (a wooden votive plaque, the shrine kind) on a small stand under
a little gabled roof, a red cord tied at its top, the customer's own portrait painted in a round frame on its face.
One model per customer (assets/models/decor/keepsake_<id>.glb), their portrait kept inside it.

  blender -b --factory-startup --python tools/blender/keepsakes.py -- [customer ids]   (all customers when none)

Front -Y, standing on z = 0, metres.
"""
import glob
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.environ.get("KEEP_OUT", os.path.join(ROOT, "assets/models/decor"))
WOOD = (0.62, 0.42, 0.26, 1.0)
WOOD_DARK = (0.36, 0.22, 0.14, 1.0)
ROOF = (0.20, 0.22, 0.26, 1.0)
RED = (0.78, 0.16, 0.12, 1.0)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, colour):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = colour
    bsdf.inputs["Roughness"].default_value = 0.8
    return m


def portrait_mat(path):
    m = bpy.data.materials.new("Keepsake__character")  # (ToonMaterials keeps a model's own painted picture)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    src = bpy.data.images.load(path)
    w, h = src.size
    px = list(src.pixels[:])
    cream = (0.97, 0.91, 0.78)
    for i in range(0, len(px), 4):  # (the portrait on a warm cream ground: no see-through corners)
        a = px[i + 3]
        for c in range(3):
            px[i + c] = px[i + c] * a + cream[c] * (1.0 - a)
        px[i + 3] = 1.0
    img = bpy.data.images.new("portrait", w, h, alpha=False)
    img.pixels.foreach_set(px)
    img.pack()
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return m


def box(name, size, at, m):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=at)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bev = o.modifiers.new("Soft", "BEVEL")
    bev.width = min(size) * 0.18
    bev.segments = 3
    bpy.ops.object.modifier_apply(modifier=bev.name)
    o.data.materials.append(m)
    return o


def ema_board(w, h, d, at, m):
    """The ema's house shape: a square board with a pointed top, its edges softened."""
    bm = bmesh.new()
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h * 0.72), (0, h), (-w / 2, h * 0.72)]
    top = [bm.verts.new((x + at[0], -d / 2 + at[1], z + at[2])) for x, z in pts]
    back = [bm.verts.new((x + at[0], d / 2 + at[1], z + at[2])) for x, z in pts]
    bm.faces.new(top)
    bm.faces.new(list(reversed(back)))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new([top[i], top[j], back[j], back[i]])
    me = bpy.data.meshes.new("Ema")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Ema", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bev = o.modifiers.new("Soft", "BEVEL")
    bev.width = d * 0.35
    bev.segments = 3
    bpy.ops.object.modifier_apply(modifier=bev.name)
    o.data.materials.append(m)
    return o


def portrait_disc(r, at, m):
    """The portrait in a round frame on the ema's face: a disc facing -Y, the picture mapped across it."""
    bpy.ops.mesh.primitive_circle_add(vertices=48, radius=r, fill_type="NGON", location=at, rotation=(math.pi / 2, 0, 0))
    o = bpy.context.active_object
    o.name = "Portrait"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    me = o.data
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (0.5 + (v.x - 0.0) / (2 * r), 0.5 + (v.z - at[2] + at[2] * 0) / (2 * r) - 0.0)
    # (the circle sits at `at`: its vertices are already moved there; map from its own middle)
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (0.5 + (v.x - at[0]) / (2 * r), 0.5 + (v.z - at[2]) / (2 * r))
    o.data.materials.append(m)
    return o


def ring(r, tube, at):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=tube, major_segments=48, minor_segments=10, location=at,
                                     rotation=(math.pi / 2, 0, 0))
    o = bpy.context.active_object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    o.data.materials.append(mat("Wood__grain", WOOD_DARK))
    return o


def make(cid, portrait):
    reset()
    wood = mat("Wood__grain", WOOD)
    dark = mat("Wood__dark", WOOD_DARK)
    for sx in (-1, 1):  # (two posts on a low base)
        box(f"Post{sx}", (0.07, 0.07, 1.15), (sx * 0.36, 0, 0.575), dark)
    box("Base", (0.9, 0.3, 0.08), (0, 0, 0.04), dark)
    box("Beam", (0.86, 0.08, 0.07), (0, 0, 1.08), wood)
    for sx in (-1, 1):  # (a little gabled roof)
        r = box(f"Roof{sx}", (0.56, 0.42, 0.04), (sx * 0.24, 0, 1.24), mat("Roof__tile", ROOF))
        r.rotation_euler = (0, sx * math.radians(28), 0)
        bpy.ops.object.select_all(action="DESELECT")
        r.select_set(True)
        bpy.context.view_layer.objects.active = r
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    ema_board(0.56, 0.5, 0.05, (0, 0, 0.5), wood)
    portrait_disc(0.17, (0, -0.032, 0.66), portrait_mat(portrait))
    ring(0.175, 0.014, (0, -0.034, 0.66))
    bpy.ops.mesh.primitive_cylinder_add(radius=0.012, depth=0.12, location=(0, 0, 1.0))  # (the red cord from the beam)
    cord = bpy.context.active_object
    cord.data.materials.append(mat("Cord__red", RED))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.03, location=(0, -0.01, 0.94))  # (its knot)
    knot = bpy.context.active_object
    knot.data.materials.append(mat("Cord__red", RED))
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            for p in o.data.polygons:
                p.use_smooth = True
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"keepsake_{cid}.glb"), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_image_format="AUTO")
    print("KEEPSAKE", cid)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = args or sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(ROOT, "data/customers/*.tres")))
    for cid in ids:
        pic = os.path.join(ROOT, "assets/textures/portraits", cid + ".png")
        if os.path.exists(pic):
            make(cid, pic)
        else:
            print("NO PORTRAIT", cid)
