"""Frames of an animal's actions side by side (its skinned body posed), to check them while drawing:

  blender -b --factory-startup --python tools/blender/preview_actions.py -- <model.glb> <out.png> [action:frame ...]
"""
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
glb, out, picks = args[0], args[1], args[2:] or ["idle:1", "walk:1", "walk:7", "walk:13", "walk:19", "eat:12", "sleep:12"]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
roots = [o for o in bpy.data.objects if o.parent is None]
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "FLAT"
scene.display.shading.color_type = "VERTEX"
scene.display.shading.show_shadows = True
scene.display.render_aa = "16"
scene.view_settings.view_transform = "Standard"
pts = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
size = max(max(p.y for p in pts) - min(p.y for p in pts), max(p.z for p in pts))
cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = size * 1.45
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
target = Vector((0, 0, size * 0.42))
az = float(os.environ.get("PREVIEW_AZ", "1.0"))
cam.location = target + Vector((math.sin(az) * 10, -math.cos(az) * 10, 3.2))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam
bpy.ops.mesh.primitive_plane_add(size=50)
scene.render.resolution_x = 700
scene.render.resolution_y = 600
files = []
for i, pick in enumerate(picks):
    name, frame = pick.split(":")
    act = bpy.data.actions.get(name) or next((a for a in bpy.data.actions if a.name.startswith(name)), None)
    rig.animation_data_create()
    rig.animation_data.action = act
    if hasattr(rig.animation_data, "action_slot") and act is not None and len(act.slots):
        rig.animation_data.action_slot = act.slots[0]
    scene.frame_set(int(frame))
    f = out.replace(".png", f"_{i}.png")
    scene.render.filepath = f
    bpy.ops.render.render(write_still=True)
    files.append(f)
print("FRAMES", " ".join(files))
