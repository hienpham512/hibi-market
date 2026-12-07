"""Raw Tripo head next to the exported head (face card hidden), front view: checks the repaint keeps every colour
where it was (a fringe stays hair-coloured).

  blender -b --factory-startup --python tools/blender/head_compare.py -- OUT_DIR c01_hana [...]
Writes OUT_DIR/<id>_raw.png and <id>_final.png.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_character as cc  # noqa: E402


def world_points(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in objs:
        ev = o.evaluated_get(dg)
        pts += [o.matrix_world @ v.co for v in ev.data.vertices]
    return pts


def render(objs, out, chin, top):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = sc.render.resolution_y = 320
    xs = [p.x for p in world_points(objs)]
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = (top - chin) * 1.5
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.location = Vector(((max(xs) + min(xs)) / 2, -10, (chin + top) / 2))
    cam.rotation_euler = (math.pi / 2, 0, 0)
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index("--") + 1:]
sys.argv = sys.argv[:sys.argv.index("--") + 1]
out = os.path.abspath(args[0])
for cid in args[1:]:
    rep = json.load(open(f"docs/screenshots/cast_test/data/{cid}.json"))
    j = rep["joints"]
    body = cc.load(cid, {"id": cid})
    h = max(v.co.z for v in body.data.vertices) - min(v.co.z for v in body.data.vertices)
    render([body], os.path.join(out, f"{cid}_raw.png"), j["neck_z"] * h - 0.04 * h, h * 1.01)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(cc.OUT.format(id=cid)))
    bpy.context.scene.frame_set(0)
    for o in bpy.data.objects:
        if o.type == "ARMATURE" and o.animation_data:
            o.animation_data.action = None
            for pb in o.pose.bones:
                pb.scale = (1, 1, 1)
                pb.rotation_quaternion = (1, 0, 0, 0)
                pb.location = (0, 0, 0)
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and "Face" not in o.name]
    for o in bpy.data.objects:
        if o.type == "MESH" and "Face" in o.name:
            o.hide_render = True
    bpy.context.view_layer.update()
    zs = [p.z for p in world_points(meshes)]
    z0, H = min(zs), max(zs) - min(zs)
    render(meshes, os.path.join(out, f"{cid}_final.png"), z0 + j["neck_z"] * H - 0.04 * H, z0 + H * 1.01)
