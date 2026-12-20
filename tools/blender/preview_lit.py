"""A lit preview of an exported model (EEVEE, a warm sun and a soft sky, shadows): closer to the game's look than
preview.py's flat colours. Two views side by side are made by calling it twice with --angle.
  blender -b --factory-startup --python tools/blender/preview_lit.py -- <model.glb> <out.png> [yaw_degrees] [pitch]
"""
import math
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
yaw = float(args[2]) if len(args) > 2 else -35.0
pitch = float(args[3]) if len(args) > 3 else 28.0
zoom = float(args[4]) if len(args) > 4 else 1.6
focus = [float(v) for v in args[5].split(',')] if len(args) > 5 and ',' in args[5] else None  # x,y,z,distance: a close-up
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1400, 1000
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (0.78, 0.84, 0.92, 1)
bg.inputs[1].default_value = 0.9
scene.render.film_transparent = "--transparent" in sys.argv
scene.world = world
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.2
sun.data.color = (1.0, 0.94, 0.84)
sun.data.angle = math.radians(6)
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-40))
scene.collection.objects.link(sun)
pts = [o.matrix_world @ Vector(c) for o in scene.objects if o.type == "MESH" for c in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
centre = (lo + hi) / 2
size = (hi - lo).length
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 60
p, y = math.radians(pitch), math.radians(yaw)
d = Vector((math.cos(p) * math.sin(y), -math.cos(p) * math.cos(y), math.sin(p)))
cam.location = (Vector(focus[:3]) + d * focus[3]) if focus else (centre + d * size * zoom)
if focus:
    centre = Vector(focus[:3])
cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
