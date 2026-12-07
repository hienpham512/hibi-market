"""Frames of each character's "special" act (its signature move) from its exported model, for a clip per character.

  blender -b --factory-startup --python tools/blender/special_clips.py -- OUT_DIR x01_kuroda [y01_kitsune_lady ...]
Writes OUT_DIR/<id>/<nn>.png (three-quarter front, textured, 12 frames over the act); tools/paint/special_clips.py
turns them into GIFs and a sheet.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_character as cc  # noqa: E402

FRAMES = 12


def clip(cid, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(cc.out_path(cid)))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    act = next((a for a in bpy.data.actions if a.name.split("_")[0] == "special" or a.name == "special"), None)
    if act is None:
        act = next((a for a in bpy.data.actions if "special" in a.name), None)
    if act is None:
        print("NO SPECIAL", cid)
        return
    rig.animation_data_create()
    for t in list(rig.animation_data.nla_tracks):
        rig.animation_data.nla_tracks.remove(t)
    rig.animation_data.action = act
    if hasattr(rig.animation_data, "action_slot") and len(act.slots):
        rig.animation_data.action_slot = act.slots[0]
    start, end = act.frame_range
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 240, 320
    sc.render.film_transparent = False
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    sc.frame_set(int(start))
    dg = bpy.context.evaluated_depsgraph_get()
    zs = [(o.matrix_world @ v.co).z for o in meshes for v in o.evaluated_get(dg).data.vertices]
    h = max(zs) - min(zs)
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = h * 1.5
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    d = Vector((0.55, -0.83, 0.15)).normalized()  # glTF import: the model faces -Y
    cam.location = Vector((0, 0, min(zs) + h * 0.55)) + d * 4 * h
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    os.makedirs(os.path.join(out, cid), exist_ok=True)
    for n in range(FRAMES):
        sc.frame_set(int(round(start + (end - start) * n / FRAMES)))
        sc.render.filepath = os.path.join(out, cid, f"{n:02d}.png")
        bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index("--") + 1:]
for cid in args[1:]:
    clip(cid, os.path.abspath(args[0]))
