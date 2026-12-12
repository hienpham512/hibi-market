"""A line-up picture of animal models (their painted vertex colours), to compare with a reference while drawing them.

  blender -b --factory-startup --python tools/blender/preview_animals.py -- <glb folder> <out.png> id1 id2 ...

Each model is set side by side (scaled to one height when PREVIEW_SAME=1), seen from the front-left a little above,
on a pale ground, in Workbench (studio light, vertex colours)."""
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
folder, out, ids = args[0], args[1], args[2:]
same = os.environ.get("PREVIEW_SAME", "1") == "1"
bpy.ops.wm.read_factory_settings(use_empty=True)
cols = int(os.environ.get("PREVIEW_COLS", "3"))
cell = 1.9
tops = []
for i, name in enumerate(ids):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(folder, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in new if o.type == "MESH" for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    s = 1.0 / max(1e-4, max(hi.z - lo.z, (hi.y - lo.y) * 0.75)) if same else 1.0
    root.scale = (s, s, s)
    cx, cy = (i % cols) * cell, -(i // cols) * cell * 1.1
    root.location = (cx - (lo.x + hi.x) * 0.5 * s, cy - (lo.y + hi.y) * 0.5 * s, -lo.z * s)
    tops.append(hi.z * s)
rows = (len(ids) + cols - 1) // cols
x = cols * cell
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
ground = bpy.context.active_object
mat = bpy.data.materials.new("Ground")
mat.diffuse_color = (0.95, 0.95, 0.94, 1)
ground.data.materials.append(mat)
h = max(tops) if tops else 1.0
cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = cols * cell * 1.05
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
target = Vector(((cols - 1) * cell * 0.5, -(rows - 1) * cell * 0.55, 0.45))
az = float(os.environ.get("PREVIEW_AZ", "0.6"))  # (from the front-right: the animals face left, as in the reference)
cam.location = target + Vector((math.sin(az) * 20, -math.cos(az) * 20, 6.0))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
bpy.context.scene.camera = cam
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = os.environ.get("PREVIEW_LIGHT", "FLAT")
scene.display.shading.color_type = "VERTEX"
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = False
scene.display.render_aa = "16"
scene.render.resolution_x = 2000
scene.render.resolution_y = int(2000 * (rows * cell * 1.1 * 0.62 + 0.4) / (cols * cell * 1.05))
scene.render.filepath = out
scene.view_settings.view_transform = "Standard"
bpy.ops.render.render(write_still=True)
print("PREVIEW", out)
