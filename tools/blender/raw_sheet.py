"""Front and side pictures of raw Tripo models for the cast import report, loaded and turned to face -Y exactly as
tools/blender/cast_character.py does.

  blender -b --factory-startup --python tools/blender/raw_sheet.py -- OUT_DIR c01_hana [c02_kenta ...]
Writes OUT_DIR/<id>_front.png and <id>_side.png (orthographic, textured; the frame is 1.4 x the model's height,
centred on its middle, so a height fraction f sits at y = H/2 - (f - 0.5) / 1.4 * H).
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_character as cc  # noqa: E402


def shoot(cid, out):
    body = cc.load(cid, {"id": cid})
    xs, ys, zs = ([v.co[i] for v in body.data.vertices] for i in range(3))
    h = max(zs) - min(zs)
    mid = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, min(zs) + h / 2))
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 300, 420
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = h * 1.4
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    for name, d, rot in (("front", Vector((0, -1, 0)), (math.pi / 2, 0, 0)),
                         ("side", Vector((1, 0, 0)), (math.pi / 2, 0, math.pi / 2))):
        cam.location = mid + d * 3 * h
        cam.rotation_euler = rot
        sc.render.filepath = os.path.join(out, f"{cid}_{name}.png")
        bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index("--") + 1:]
sys.argv = sys.argv[:sys.argv.index("--") + 1]
for cid in args[1:]:
    shoot(cid, os.path.abspath(args[0]))
