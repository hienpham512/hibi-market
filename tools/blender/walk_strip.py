"""A strip of a character's walk (side and three-quarter views, every other frame) from its exported glb, to judge
the walk without opening Godot.

  blender -b --factory-startup --python tools/blender/walk_strip.py -- <model.glb> <out.png>
"""
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args[0]))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
act = bpy.data.actions["walk"]
rig.animation_data_create()
rig.animation_data.action = act
if hasattr(rig.animation_data, "action_slot") and len(act.slots):
    rig.animation_data.action_slot = act.slots[0]
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.view_settings.view_transform = "Standard"
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "TEXTURE"
sc.render.resolution_x, sc.render.resolution_y = 240, 300
sc.render.film_transparent = False
h = max((o.matrix_world @ Vector(c)).z for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box)
cd = bpy.data.cameras.new("c")
cd.type = "ORTHO"
cd.ortho_scale = h * 1.2
cam = bpy.data.objects.new("c", cd)
sc.collection.objects.link(cam)
sc.camera = cam
# a ground line
bpy.ops.mesh.primitive_plane_add(size=h * 3, location=(0, 0, 0))
frames = list(range(int(act.frame_range[0]), int(act.frame_range[1]), 2))
paths = []
for view, d in (("side", Vector((-1, 0, 0.08))), ("three", Vector((-0.6, -0.8, 0.15)))):
    d.normalize()
    cam.location = Vector((0, 0, h * 0.5)) + d * 4 * h
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    for f in frames:
        sc.frame_set(f)
        p = f"{args[1]}_{view}_{f:02d}.png"
        sc.render.filepath = os.path.abspath(p)
        bpy.ops.render.render(write_still=True)
        paths.append(p)
print("FRAMES", len(frames))
