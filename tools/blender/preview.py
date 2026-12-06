"""Quick geometry preview of exported models (not the game look: flat colours, no toon).
  blender -b --factory-startup --python tools/blender/preview.py -- <model.glb> <out.png>
"""
import math
import sys

import bpy
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_cavity = True
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("W")
scene.world.color = (0.96, 0.9, 0.78)
scene.render.resolution_x, scene.render.resolution_y = 900, 700
pts = [o.matrix_world @ Vector(c) for o in scene.objects if o.type == "MESH" for c in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
centre = (lo + hi) / 2
size = (hi - lo).length
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 70
d = Vector((math.cos(math.radians(40)) * math.sin(math.radians(-35)), -math.cos(math.radians(40)) * math.cos(math.radians(-35)), math.sin(math.radians(40))))
cam.location = centre + d * size * 1.9
cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
