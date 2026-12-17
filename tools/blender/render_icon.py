"""D907: a model's full-art picture rendered in Blender (when Godot's icon capture can't run: the owner's game open),
framed as src/ui/icons/icon_capture.gd frames them (FOV 24°, turned 24°, looking down 30°), 256 px, transparent.
  blender -b --python tools/blender/render_icon.py -- <model.glb> <out.png> [<model.glb> <out.png> ...]"""
import bpy, math, sys
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
FOV, YAW, PITCH = 24.0, 24.0, 30.0
for i in range(0, len(args), 2):
    path, out = args[i], args[i + 1]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    if "fishing_rod" in path:  # (a rod is a hair at this size: thickened for its picture, with its line and float)
        for o in bpy.data.objects:
            if o.type == "MESH" and o.parent is None:
                o.scale = (o.scale.x * 4.0, o.scale.y, o.scale.z * 4.0)
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.data.objects:
        if o.type == "MESH" and (o.name.startswith("Icosphere") or o.hide_render or not o.visible_get()):
            o.hide_render = True  # (D945: a rig's helper shape: never framed, never drawn)
            continue
        if o.type == "MESH":  # (D945: the mesh as posed: a rigged Tripo animal's bounds are its skinned vertices)
            ev = o.evaluated_get(dg)
            me = ev.to_mesh()
            pts += [ev.matrix_world @ v.co for v in me.vertices]
            ev.to_mesh_clear()
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre, radius = (lo + hi) / 2, (hi - lo).length / 2
    dist = radius / math.tan(math.radians(FOV / 2)) * 1.08
    y, p = math.radians(YAW), math.radians(PITCH)
    sc = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.data.angle = math.radians(FOV)
    cam.location = centre + Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p))) * dist
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(45), 0, math.radians(35))
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.72, 0.68, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = w
    names = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in names else "BLENDER_EEVEE"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
