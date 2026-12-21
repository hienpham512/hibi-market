"""D1276 (the owner: "make it look more realistic, it still looks AI generated"): goods' pictures rendered straight from
Blender with real surface: every material gets a procedural surface of its kind (colour drifting across it, speckles,
fibres, weave, scales, pores, grain) and a matching bump, a roughness of its own; lit like the game's icons (a warm key
from above-left, a cool fill, a rim light), soft contact shadows, filmic contrast. No flat single-colour surface left.

  import icon_render; icon_render.render(out_png, size=512)
"""
import math

import bpy
from mathutils import Vector

# keyword in the material's name -> (pattern, scale, colour spread, bump strength, roughness, second colour factor)
KINDS = [
    (("ShellGlass", "Pearl", "Lacquer", "Metal"), ("speckle", 30.0, 0.05, 0.05, 0.18)),  # (D1378: glass, pearls, lacquer: glossy)
    (("Sack", "Jute", "Weave", "Cloth", "Fold", "Roll"), ("weave", 90.0, 0.18, 0.45, 0.95)),
    (("Husk", "Fibre"), ("fibre", 60.0, 0.30, 0.6, 0.95)),
    (("Peel", "Gland", "Shikwasa", "Calyx", "Rind"), ("pores", 160.0, 0.12, 0.25, 0.45)),
    (("Pod", "PodRib"), ("pores", 70.0, 0.22, 0.3, 0.5)),
    (("Bean", "Coffee", "Pepper", "Kokuto"), ("speckle", 120.0, 0.22, 0.35, 0.35)),
    (("Fruitlet", "Crown", "Pineapple"), ("speckle", 90.0, 0.25, 0.4, 0.55)),
    (("Goya", "Wart"), ("pores", 120.0, 0.18, 0.3, 0.4)),
    (("Scale", "Body", "Fin", "Tail", "Beak"), ("scales", 45.0, 0.20, 0.3, 0.3)),
    (("Chilli", "Heap", "Grain"), ("speckle", 220.0, 0.30, 0.5, 0.9)),
    (("Cinnamon", "Quill", "Anise", "Twig", "Stem", "Scoop"), ("grain", 40.0, 0.25, 0.45, 0.75)),
    (("Cover", "Pages", "Slip", "Thread", "Cord", "Tie", "Knot", "Stitch"), ("paper", 120.0, 0.12, 0.2, 0.85)),
    (("Leaf", "Midrib"), ("veins", 40.0, 0.18, 0.3, 0.5)),
    (("Shell", "Flesh"), ("speckle", 80.0, 0.12, 0.2, 0.5)),
    (("Stone", "Rock", "Rim", "Plinth", "Base", "Boulder", "PondBed", "Lantern", "Fox"), ("pores", 60.0, 0.18, 0.5, 0.9)),
    (("Wood", "Plank", "Board", "Post", "Rail", "Lintel", "Tie", "Bridge", "Strake", "Gunwale", "Drum"), ("grain", 30.0, 0.2, 0.35, 0.7)),
    (("Tile", "Roof", "Bark", "Ridge"), ("speckle", 70.0, 0.15, 0.3, 0.8)),
    (("Water", "PondWater"), ("speckle", 20.0, 0.06, 0.05, 0.08)),
    (("Straw", "Mino", "Cushion", "Rope"), ("fibre", 80.0, 0.25, 0.5, 0.95)),
    (("Moss", "Fern", "Frond", "Lotus", "Petal"), ("veins", 60.0, 0.2, 0.3, 0.6)),
    (("Canopy", "Streamer", "Noren", "Shide"), ("weave", 120.0, 0.12, 0.2, 0.85)),
    (("Washi", "Paper", "Kite", "Goldfish", "Fringe", "Bow"), ("fibre", 140.0, 0.10, 0.25, 0.9)),  # (D1312: lantern and kite paper)
    (("Feather", "Covert", "Primary", "Secondary", "Down"), ("fibre", 220.0, 0.16, 0.2, 0.75)),
    (("Bamboo", "Hoop", "Spar", "Batten", "Float"), ("grain", 40.0, 0.2, 0.35, 0.6)),
]
DEFAULT = ("speckle", 80.0, 0.15, 0.25, 0.6)


def kind_of(name):
    for keys, spec in KINDS:
        if any(name.startswith(k) for k in keys):
            return spec
    return DEFAULT


def surface(mat):
    """Rebuild a material's nodes: its base colour varied by a pattern of its kind, a bump, its roughness."""
    if mat.use_nodes and any(n.type == "TEX_IMAGE" for n in mat.node_tree.nodes):
        return  # (a painted model, the game's animals: its own texture kept)
    pattern, scale, spread, bump, rough = kind_of(mat.name)
    base = (0.8, 0.8, 0.8, 1.0)
    if mat.use_nodes and mat.node_tree.nodes.get("Principled BSDF"):
        base = tuple(mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value)
    else:
        base = tuple(mat.diffuse_color)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    # a large soft drift of colour (no surface is one flat colour) and the kind's fine pattern on top
    drift = nt.nodes.new("ShaderNodeTexNoise")
    drift.inputs["Scale"].default_value = scale * 0.08
    drift.inputs["Detail"].default_value = 4.0
    nt.links.new(mapping.outputs["Vector"], drift.inputs["Vector"])
    if pattern == "scales":
        fine = nt.nodes.new("ShaderNodeTexVoronoi")
        fine.feature = "DISTANCE_TO_EDGE"
        fine.inputs["Scale"].default_value = scale
        fine_out = fine.outputs["Distance"]
    elif pattern in ("weave", "fibre", "grain", "veins"):
        fine = nt.nodes.new("ShaderNodeTexWave")
        fine.wave_type = "BANDS"
        fine.bands_direction = "X" if pattern != "fibre" else "Z"
        fine.inputs["Scale"].default_value = scale * (0.5 if pattern == "grain" else 1.0)
        fine.inputs["Distortion"].default_value = 6.0 if pattern in ("fibre", "grain") else 1.5
        fine.inputs["Detail"].default_value = 3.0
        fine_out = fine.outputs["Fac"]
        if pattern == "weave":  # (a second band across: the cloth's weave)
            fine2 = nt.nodes.new("ShaderNodeTexWave")
            fine2.bands_direction = "Y"
            fine2.inputs["Scale"].default_value = scale
            nt.links.new(mapping.outputs["Vector"], fine2.inputs["Vector"])
            mul = nt.nodes.new("ShaderNodeMath")
            mul.operation = "MULTIPLY"
            nt.links.new(fine.outputs["Fac"], mul.inputs[0])
            nt.links.new(fine2.outputs["Fac"], mul.inputs[1])
            fine_out = mul.outputs[0]
    elif pattern == "pores":
        fine = nt.nodes.new("ShaderNodeTexVoronoi")
        fine.inputs["Scale"].default_value = scale
        fine_out = fine.outputs["Distance"]
    else:  # speckle, paper
        fine = nt.nodes.new("ShaderNodeTexNoise")
        fine.inputs["Scale"].default_value = scale
        fine.inputs["Detail"].default_value = 8.0
        fine.inputs["Roughness"].default_value = 0.7
        fine_out = fine.outputs["Fac"]
    nt.links.new(mapping.outputs["Vector"], fine.inputs["Vector"])
    # colour: base darkened/lightened by the drift, then by the fine pattern (darker in its hollows)
    c = Vector(base[:3])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*(c * (1.0 - spread)), 1.0)
    ramp.color_ramp.elements[1].color = (*[min(1.0, v * (1.0 + spread * 0.6) + 0.02) for v in c], 1.0)
    nt.links.new(drift.outputs["Fac"], ramp.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = spread * 1.4
    nt.links.new(ramp.outputs["Color"], mix.inputs[6])
    shade = nt.nodes.new("ShaderNodeValToRGB")
    shade.color_ramp.elements[0].color = (0.55, 0.52, 0.5, 1)
    shade.color_ramp.elements[1].color = (1, 1, 1, 1)
    nt.links.new(fine_out, shade.inputs["Fac"])
    nt.links.new(shade.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    b = nt.nodes.new("ShaderNodeBump")
    b.inputs["Strength"].default_value = bump
    b.inputs["Distance"].default_value = 0.004
    nt.links.new(fine_out, b.inputs["Height"])
    nt.links.new(b.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    if "__glow" in mat.name and "Emission Color" in bsdf.inputs:  # (D1312: paper lit from within: it glows, its fibres show)
        nt.links.new(mix.outputs[2], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.55
        if "Transmission Weight" in bsdf.inputs:
            bsdf.inputs["Transmission Weight"].default_value = 0.15
    if mat.name.startswith("ShellGlass") and "Transmission Weight" in bsdf.inputs:  # (D1378: clear glass, what is inside seen)
        bsdf.inputs["Transmission Weight"].default_value = 0.92
        bsdf.inputs["Roughness"].default_value = 0.06
        bsdf.inputs["IOR"].default_value = 1.45
    if mat.name.startswith("Pearl") and "Coat Weight" in bsdf.inputs:  # (nacre: a soft sheen over it)
        bsdf.inputs["Coat Weight"].default_value = 0.6
    if "Sheen Weight" in bsdf.inputs and pattern in ("weave", "fibre", "paper"):
        bsdf.inputs["Sheen Weight"].default_value = 0.4
    if "Subsurface Weight" in bsdf.inputs and pattern in ("pores", "speckle") and rough < 0.6:
        bsdf.inputs["Subsurface Weight"].default_value = 0.15  # (fruit and flesh: light through the skin)
        bsdf.inputs["Subsurface Radius"].default_value = (0.02, 0.01, 0.006)


def render(out, size=512, yaw=-30.0, pitch=32.0, zoom=1.6):
    scene = bpy.context.scene
    for m in bpy.data.materials:
        surface(m)
    for o in scene.objects:
        if o.type == "MESH":
            for p in o.data.polygons:
                p.use_smooth = True
    try:
        scene.render.engine = "CYCLES"
    except Exception as e:
        print("ICON no cycles", e)
    print("ICON engine", scene.render.engine)
    if scene.render.engine == "CYCLES":
        scene.cycles.samples = 96
        scene.cycles.use_denoising = True
        try:
            scene.cycles.device = "GPU"
        except Exception:
            pass
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"  # (the game's icons: full colour, no film desaturation)
    scene.view_settings.look = "None"
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.68, 0.80, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    scene.world = world

    def light(kind, energy, colour, rot, size_=0.0):
        ld = bpy.data.lights.new(kind, kind)
        ld.energy = energy
        ld.color = colour
        if kind == "SUN":
            ld.angle = math.radians(size_ or 8)
        lo = bpy.data.objects.new(kind, ld)
        lo.rotation_euler = tuple(math.radians(v) for v in rot)
        scene.collection.objects.link(lo)
    light("SUN", 3.2, (1.0, 0.93, 0.82), (40, 15, -35))       # warm key, above left
    light("SUN", 1.0, (0.70, 0.80, 1.0), (60, -10, 140))      # cool fill
    light("SUN", 2.2, (1.0, 0.95, 0.90), (-30, 0, 160), 4)    # rim from behind
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in scene.objects if o.type == "MESH" for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre, extent = (lo + hi) / 2, (hi - lo).length
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 60
    cam.data.clip_start = 0.01
    scene.collection.objects.link(cam)
    scene.camera = cam
    p, y = math.radians(pitch), math.radians(yaw)
    d = Vector((math.cos(p) * math.sin(y), -math.cos(p) * math.cos(y), math.sin(p)))
    cam.location = centre + d * extent * zoom * 0.85
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
