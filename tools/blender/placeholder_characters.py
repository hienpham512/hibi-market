"""CC0 placeholder characters for the look-dev (docs/asset-pipeline.md, route A; D22).

  blender -b --factory-startup --python tools/blender/placeholder_characters.py -- [customer] [kitsune]

- customer: Quaternius' Universal Base Character (female) + the Universal Animation Library's idle
  and walk (same skeleton, so the actions apply as they are).
- kitsune: Quaternius' animated Fox (idle, walk), recoloured as a white fox spirit.

Both get the project's look: flat palette colours (the base character's realistic texture is
dropped; its body is coloured by region into a robe, an obi, skin and tabi), the warm-brown
outline shell, a flattened face area under a painted face plane whose material is the
expression atlas (assets/textures/faces/face_<id>.png, docs/asset-pipeline.md 6.3), and the
mesh reduced toward the budget. Chibi proportions (bigger head, shorter legs) and the size in
the world are applied in Godot (src/world/characters/chibi_proportions.gd), so they stay tunable.

Sources are downloaded to ~/.cache/hibi-market-assets (tools/assets/fetch_itch.py and the fox's
Poly Pizza file); licences in LICENSES.md. Placeholders only: never shipped without a decision.
"""
import glob
import math
import os
import subprocess
import sys
import urllib.request
import zipfile

import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402

CACHE = os.path.expanduser("~/.cache/hibi-market-assets")
OUT = os.path.abspath("assets/models")
FACES = os.path.abspath("assets/textures/faces")
FOX_URL = "https://static.poly.pizza/e18e86df-1692-48d8-ac6e-1e25ab4ad574.glb"  # Quaternius "Fox", CC0

SKIN = (0.99, 0.86, 0.74)
HAIR = (0.40, 0.27, 0.20)
ROBE = (0.93, 0.62, 0.58)
OBI = (0.34, 0.42, 0.62)
TABI = (0.98, 0.92, 0.78)
FUR = (0.98, 0.95, 0.90)
FUR_CREAM = (0.97, 0.87, 0.74)
FUR_GREY = (0.86, 0.80, 0.76)
FUR_DARK = (0.42, 0.28, 0.26)
# Which body region a bone colours (its strongest-weighted faces); the rest is the robe.
SKIN_BONES = ("Head", "neck_01", "lowerarm_", "hand_", "index_", "middle_", "pinky_", "ring_", "thumb_")
TABI_BONES = ("foot_", "ball_")
OBI_BONES = ("spine_01",)


# --- sources -----------------------------------------------------------------------

def _unpacked(name, url_page):
    folder = os.path.join(CACHE, name)
    if not glob.glob(os.path.join(folder, "**", "*.gl*"), recursive=True):
        archives = glob.glob(os.path.join(CACHE, f"*{'Base Characters' if name == 'ubc' else 'Animation Library'}*Standard*.zip"))
        if not archives:
            subprocess.check_call([sys.executable if "python" in sys.executable else "python3",
                                   os.path.join(os.path.dirname(__file__), "..", "assets", "fetch_itch.py"), url_page, "Standard"])
            archives = glob.glob(os.path.join(CACHE, f"*{'Base Characters' if name == 'ubc' else 'Animation Library'}*Standard*.zip"))
        with zipfile.ZipFile(archives[0]) as z:
            z.extractall(folder)
    return folder


def _one(pattern):
    found = glob.glob(pattern, recursive=True)
    if not found:
        sys.exit(f"missing source: {pattern}")
    return found[0]


def _fox_source():
    path = os.path.join(CACHE, "quaternius-fox", "Fox.glb")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        urllib.request.urlretrieve(FOX_URL, path)
    return path


# --- helpers -----------------------------------------------------------------------

def _import(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def _activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def _world_box(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def _decimate(obj, ratio):
    """Reduces the mesh toward the budget (weights are kept)."""
    _activate(obj)
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = ratio
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def _outline(obj, thickness):
    """The warm-brown outline shell (market_kit's inside-out solidify), on a skinned mesh.
    `thickness` is in world metres, whatever the object's own scale."""
    slots = len(obj.data.materials)
    for _ in range(slots):  # each slot's shell faces land on slot + offset: all of them the Outline
        obj.data.materials.append(k.outline_mat())
    shell = obj.modifiers.new("Outline", "SOLIDIFY")
    shell.thickness = -thickness / obj.matrix_world.to_scale().x
    shell.use_flip_normals = True
    shell.material_offset = slots
    shell.use_rim = False  # an inverted hull needs no rim faces (open edges would get coloured ones)
    shell.offset = 1.0


def _skin_to(obj, rig, bone):
    """Makes `obj` follow one bone of `rig` (rigid), as a skinned mesh."""
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = world
    _activate(obj)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.vertex_groups.clear()
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    mod = obj.modifiers.new("Rig", "ARMATURE")
    mod.object = rig


def _face_material(atlas):
    """"Face__<atlas>": the toon face material in Godot; the atlas is embedded."""
    name = "Face__" + atlas
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(FACES, atlas + ".png"))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def _dominant_groups(obj):
    """For each vertex, the name of its most-weighted vertex group."""
    names = {g.index: g.name for g in obj.vertex_groups}
    out = []
    for v in obj.data.vertices:
        best = max(v.groups, key=lambda g: g.weight, default=None)
        out.append(names.get(best.group, "") if best else "")
    return out


def _flatten_face(obj, eyes_lo, eyes_hi, head_group):
    """Character pipeline 5.3 step 4: flattens the face front (nose, lips, eye sockets)
    into a smooth plane just behind where the painted face plane goes."""
    front = eyes_lo.y - 0.002
    half = (eyes_hi.x - eyes_lo.x) * 0.75
    top, bottom = eyes_hi.z + 0.015, eyes_lo.z - (eyes_hi.z - eyes_lo.z) * 3.2
    groups = _dominant_groups(obj)
    mw, inv = obj.matrix_world, obj.matrix_world.inverted()
    moved = 0
    for v, g in zip(obj.data.vertices, groups):
        if g != head_group:
            continue
        p = mw @ v.co
        if abs(p.x) < half and bottom < p.z < top and p.y < front + 0.012:
            fade = min(1.0, (half - abs(p.x)) / (half * 0.3))  # ease into the cheeks
            p.y = p.y + (front - p.y) * fade if p.y < front else p.y + (front - p.y) * fade * 0.6
            v.co = inv @ p
            moved += 1
    return moved


def _keep_actions(rig, wanted):
    """Puts the wanted actions (source name -> exported name) on `rig` as NLA tracks
    and deletes every other action, so only those animations are exported."""
    rig.animation_data_create()
    found = {}
    for act in list(bpy.data.actions):
        if act.name in wanted:
            found[act.name] = act
    missing = set(wanted) - set(found)
    if missing:
        sys.exit(f"missing animations: {sorted(missing)}; have {sorted(a.name for a in bpy.data.actions)[:60]}")
    for source, act in found.items():
        act.name = wanted[source]
        track = rig.animation_data.nla_tracks.new()
        track.name = act.name
        strip = track.strips.new(act.name, 0, act)
        if hasattr(strip, "action_slot") and len(act.slots):
            strip.action_slot = act.slots[0]
        track.mute = True
    rig.animation_data.action = None
    for act in list(bpy.data.actions):
        if act not in found.values():
            bpy.data.actions.remove(act)


def _remove(objs):
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)


def _report(name, meshes, rig):
    tris = sum(sum(len(p.vertices) - 2 for p in m.data.polygons) for m in meshes)
    lo, hi = _world_box(meshes)
    print(f"{name}: {tris} tris before the outline shell, {len(rig.data.bones)} bones, "
          f"size {hi.x - lo.x:.2f} x {hi.y - lo.y:.2f} x {hi.z - lo.z:.2f} m")


# --- the customer --------------------------------------------------------------------

def customer():
    k.reset()
    ubc = _unpacked("ubc", "https://quaternius.itch.io/universal-base-characters")
    ual = _unpacked("ual", "https://quaternius.itch.io/universal-animation-library")
    objs = _import(_one(os.path.join(ubc, "**", "Godot - UE", "Superhero_Female_FullBody.gltf")))
    rig = next(o for o in objs if o.type == "ARMATURE")
    meshes = [o for o in objs if o.type == "MESH"]
    body = max(meshes, key=lambda o: len(o.data.polygons))
    eyes = next(o for o in meshes if "eye" in o.name.lower() and "brow" not in o.name.lower())
    eyes_lo, eyes_hi = _world_box([eyes])
    _remove([o for o in meshes if o is not body])  # her own eyes and brows: the face plane replaces them
    _flatten_face(body, eyes_lo, eyes_hi, "Head")
    _decimate(body, 0.34)
    # colour by region: robe, obi, skin, tabi (flat palette colours, no texture)
    body.data.materials.clear()
    for m in (k.mat("Robe", ROBE), k.mat("Skin", SKIN), k.mat("Obi", OBI), k.mat("Tabi", TABI)):
        body.data.materials.append(m)
    groups = _dominant_groups(body)
    for poly in body.data.polygons:
        names = [groups[i] for i in poly.vertices]
        g = max(set(names), key=names.count)
        poly.material_index = (1 if g.startswith(SKIN_BONES) else 3 if g.startswith(TABI_BONES)
                               else 2 if g.startswith(OBI_BONES) else 0)
    # hair: chunky buns, following the head
    hair_objs = _import(_one(os.path.join(ubc, "**", "glTF (Godot)", "Hair_Buns.gltf")))
    hair = next(o for o in hair_objs if o.type == "MESH")
    _remove([o for o in hair_objs if o is not hair])
    hair.data.materials.clear()
    hair.data.materials.append(k.mat("Hair", HAIR))
    _skin_to(hair, rig, "Head")
    _decimate(hair, 0.4)
    # the painted face plane over the flattened face
    spacing = (eyes_hi.x - eyes_lo.x) * 0.72  # between the eye centres
    width = spacing / 0.5  # the atlas paints the eyes at 25% either side of the middle
    eye_z = (eyes_lo.z + eyes_hi.z) / 2
    centre = (0.0, eyes_lo.y, eye_z - 0.08 * width)  # the atlas paints the eyes 42% down the cell
    head_c = (0.0, eyes_hi.y + width * 0.6, eye_z)
    face = k.face_plane("Face", _face_material("face_customer_placeholder"), (width, width), centre, width * 1.2, head_c,
                        onto=body, gap=0.002)
    _skin_to(face, rig, "Head")
    _outline(body, 0.016)
    _outline(hair, 0.014)
    # animations from the Universal Animation Library (same skeleton)
    ual_objs = _import(_one(os.path.join(ual, "**", "Unreal-Godot", "UAL1_Standard.glb")))
    _remove(ual_objs)
    _keep_actions(rig, {"Idle_Loop": "idle", "Walk_Loop": "walk"})
    _report("customer", [body, hair, face], rig)
    k.export(os.path.join(OUT, "char_customer_placeholder.glb"))


# --- the kitsune spirit ----------------------------------------------------------------

KITSUNE_LENGTH = 1.1  # metres, nose to tail tip (the source is about 5.6 m)


def kitsune():
    k.reset()
    objs = _import(_fox_source())
    rig = next(o for o in objs if o.type == "ARMATURE")
    fox = next(o for o in objs if o.type == "MESH" and o.name == "Fox")
    root = rig.parent  # the file's root node: scaling it keeps the animations right
    _remove([o for o in objs if o not in (rig, fox, root)])
    lo, hi = _world_box([fox])
    root.scale = [KITSUNE_LENGTH / (hi.y - lo.y)] * 3
    bpy.context.view_layer.update()
    # its modelled eyes go: the face plane carries the spirit's painted eyes
    eye_slots = [i for i, m in enumerate(fox.data.materials) if m and m.name.startswith("Eyes")]
    mw = fox.matrix_world
    bm = bmesh.new()
    bm.from_mesh(fox.data)
    eye_faces = [f for f in bm.faces if f.material_index in eye_slots]
    pts = [mw @ v.co for f in eye_faces for v in f.verts]
    eyes_lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    eyes_hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    bmesh.ops.delete(bm, geom=eye_faces, context="FACES")
    bm.to_mesh(fox.data)
    bm.free()
    colours = {"Main_Light": ("FurCream", FUR_CREAM), "Main": ("Fur", FUR), "Grey": ("FurGrey", FUR_GREY),
               "Black": ("FurDark", FUR_DARK), "Eyes": ("FurDark", FUR_DARK)}
    for i, m in enumerate(fox.data.materials):
        key = next(n for n in colours if m.name.startswith(n))
        fox.data.materials[i] = k.mat(*colours[key])
    spacing = (eyes_hi.x - eyes_lo.x) * 0.8
    width = spacing / 0.5
    eye_z = (eyes_lo.z + eyes_hi.z) / 2
    front = eyes_lo.y
    centre = (0.0, front, eye_z - 0.02 * width)  # the fox atlas paints the eyes 52% down the cell
    head_c = (0.0, eyes_hi.y + width * 0.5, eye_z)
    face = k.face_plane("Face", _face_material("face_kitsune_placeholder"), (width, width), centre, width * 0.35, head_c,
                        onto=fox, gap=0.003)
    _skin_to(face, rig, "Head")
    _outline(fox, 0.012)
    _keep_actions(rig, {"Idle": "idle", "Walk": "walk"})
    _report("kitsune", [fox, face], rig)
    k.export(os.path.join(OUT, "spirit_kitsune_placeholder.glb"))


BUILDS = {"customer": customer, "kitsune": kitsune}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(BUILDS):
        BUILDS[name]()
