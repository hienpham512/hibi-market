"""CC0 placeholder characters for the look-dev (docs/asset-pipeline.md, route A; D22, D36).

  blender -b --factory-startup --python tools/blender/placeholder_characters.py -- [fox]

Now only the kitsune's animal form (the round customers and the kitsune's human form are built by
tools/blender/round_characters.py, D39):
- fox: Quaternius' animated Fox (CC0), recoloured white: the kitsune's real form.
Every model gets flat palette colours (the source textures are read only to find which part is skin, cloth, hair
or leather), the outline shell (no rim faces), and humans a flattened face under a painted face plane whose material
is the expression atlas (assets/textures/faces/face_<id>.png, asset-pipeline 6.3). Size in the world is set in Godot.

Sources are downloaded to ~/.cache/hibi-market-assets (tools/assets/fetch_itch.py, Poly Pizza); licences in
LICENSES.md. Placeholders only: never shipped without a decision.
"""
import colorsys
import glob
import os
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
HAIR_BROWN = (0.40, 0.27, 0.20)
HAIR_WHITE = (0.96, 0.95, 0.92)
YUKATA = (0.93, 0.62, 0.58)
OBI = (0.34, 0.42, 0.62)
TABI = (0.98, 0.94, 0.86)
GETA = (0.86, 0.68, 0.46)
KIMONO_WHITE = (0.97, 0.95, 0.90)
HAKAMA_RED = (0.84, 0.26, 0.22)
FUR = (0.98, 0.95, 0.90)
FUR_CREAM = (0.97, 0.87, 0.74)
FUR_GREY = (0.86, 0.80, 0.76)
FUR_DARK = (0.42, 0.28, 0.26)
VERMILION = (0.85, 0.30, 0.20)


# --- sources ---------------------------------------------------------------------

def _kaykit():
    folder = os.path.join(CACHE, "kaykit")
    if not glob.glob(os.path.join(folder, "**", "Rogue.glb"), recursive=True):
        for archive in glob.glob(os.path.join(CACHE, "kaykit-*.zip")):
            with zipfile.ZipFile(archive) as z:
                z.extractall(folder)
    if not glob.glob(os.path.join(folder, "**", "Rogue.glb"), recursive=True):
        sys.exit("KayKit missing: python3 tools/assets/fetch_itch.py https://kaylousberg.itch.io/kaykit-adventurers 15363167 "
                 "and https://kaylousberg.itch.io/kaykit-character-animations 15799903")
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


def _remove(objs):
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)


def _outline(obj, thickness):
    """The outline shell (market_kit's inside-out solidify) on a skinned mesh: world metres, no rim faces, every
    offset slot the Outline material (its colour, a darker tone of the part, is set in Godot: D30)."""
    slots = len(obj.data.materials)
    for _ in range(slots):
        obj.data.materials.append(k.outline_mat())
    shell = obj.modifiers.new("Outline", "SOLIDIFY")
    shell.thickness = -thickness / obj.matrix_world.to_scale().x
    shell.use_flip_normals = True
    shell.material_offset = slots
    shell.use_rim = False
    shell.offset = 1.0


def _apply_modifiers(obj):
    _activate(obj)
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def _skin_to(obj, rig, bone):
    """Makes `obj` follow one bone of `rig` (rigid), as a skinned mesh."""
    _apply_modifiers(obj)
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = world
    _activate(obj)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.vertex_groups.clear()
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    return obj


def _face_material(atlas):
    """"Face__<atlas>": the toon face material in Godot; the atlas is embedded."""
    m = bpy.data.materials.new("Face__" + atlas)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(FACES, atlas + ".png"))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def _texture_kinds(obj):
    """What each face of a KayKit part is painted as, from its texture: "skin", "cloth", "brown" (hair, leather),
    "grey" (metal) or "dark" (eyes, lines)."""
    image = None
    for m in obj.data.materials:
        if m and m.use_nodes:
            for node in m.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image:
                    image = node.image
    if image is None:
        return ["cloth"] * len(obj.data.polygons)
    w, h = image.size
    px = image.pixels[:]
    uv = obj.data.uv_layers.active.data
    kinds = []
    for p in obj.data.polygons:
        u = sum(uv[i].uv[0] for i in p.loop_indices) / p.loop_total
        v = sum(uv[i].uv[1] for i in p.loop_indices) / p.loop_total
        x, y = min(w - 1, int(u % 1 * w)), min(h - 1, int(v % 1 * h))
        r, g, b = (px[(y * w + x) * 4 + c] ** (1 / 2.2) for c in range(3))
        hue, sat, val = colorsys.rgb_to_hsv(r, g, b)
        if val < 0.3:
            kinds.append("dark")
        elif sat < 0.12:
            kinds.append("grey")
        elif r > 0.9 and g > 0.78:
            kinds.append("skin")
        elif 0.02 < hue < 0.12 and r > g > b:
            kinds.append("brown")
        else:
            kinds.append("cloth")
    return kinds


def _paint(obj, mapping, kinds, override=None):
    """Replaces a part's materials by flat palette colours: mapping {kind: (name, colour)};
    override(i, polygon, kind) may return another kind key."""
    names = sorted(set(mapping.values()))
    obj.data.materials.clear()
    index = {}
    for name, colour in names:
        index[name] = len(obj.data.materials)
        obj.data.materials.append(k.mat(name, colour))
    for i, poly in enumerate(obj.data.polygons):
        kind = kinds[i]
        if override:
            kind = override(i, poly, kind) or kind
        poly.material_index = index[mapping.get(kind, mapping["cloth"])[0]]


def _face_region(head, kinds):
    """The front of the face: skin faces in the front of the head, near the middle. Returns (lo, hi) in the
    world and the face indices inside it."""
    mw = head.matrix_world
    pts = [mw @ v.co for v in head.data.vertices]
    min_y = min(p.y for p in pts)
    width = max(p.x for p in pts) - min(p.x for p in pts)
    front = []
    for i, poly in enumerate(head.data.polygons):
        c = mw @ poly.center
        if kinds[i] == "skin" and c.y < min_y + 0.18 and abs(c.x) < width * 0.3:
            front.append(c)
    lo = Vector((min(c.x for c in front), min(c.y for c in front), min(c.z for c in front)))
    hi = Vector((max(c.x for c in front), max(c.y for c in front), max(c.z for c in front)))
    inside = []
    for i, poly in enumerate(head.data.polygons):
        c = mw @ poly.center
        if c.y < min_y + 0.2 and lo.x - 0.04 < c.x < hi.x + 0.04 and lo.z - 0.04 < c.z < hi.z + 0.02:
            inside.append(i)
    return lo, hi, inside


def _flatten(head, lo, hi):
    """asset-pipeline 5.3 step 4: flattens the face front (the sculpted nose and brows) into a smooth plane."""
    mw, inv = head.matrix_world, head.matrix_world.inverted()
    front = lo.y + 0.03
    for v in head.data.vertices:
        p = mw @ v.co
        if lo.x - 0.06 < p.x < hi.x + 0.06 and lo.z - 0.06 < p.z < hi.z + 0.03 and p.y < front:
            p.y = front
            v.co = inv @ p


def _keep_actions(rig, wanted):
    """Puts the wanted actions (source name -> exported name) on `rig` as NLA tracks and deletes the rest."""
    rig.animation_data_create()
    found = {a.name: a for a in bpy.data.actions if a.name in wanted}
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


def _report(name, meshes, rig):
    tris = sum(sum(len(p.vertices) - 2 for p in m.data.polygons) for m in meshes)
    print(f"{name}: {tris} tris before the outline shell, {len(rig.data.bones)} bones")


# --- the kitsune's real form: the fox -------------------------------------------------------

KITSUNE_LENGTH = 1.1  # metres, nose to tail tip (the source is about 5.6 m)


def fox():
    k.reset()
    objs = _import(_fox_source())
    rig = next(o for o in objs if o.type == "ARMATURE")
    body = next(o for o in objs if o.type == "MESH" and o.name == "Fox")
    root = rig.parent
    _remove([o for o in objs if o not in (rig, body, root)])
    pts = [body.matrix_world @ Vector(c) for c in body.bound_box]
    root.scale = [KITSUNE_LENGTH / (max(p.y for p in pts) - min(p.y for p in pts))] * 3
    bpy.context.view_layer.update()
    eye_slots = [i for i, m in enumerate(body.data.materials) if m and m.name.startswith("Eyes")]
    mw = body.matrix_world
    bm = bmesh.new()
    bm.from_mesh(body.data)
    eye_faces = [f for f in bm.faces if f.material_index in eye_slots]
    eye_pts = [mw @ v.co for f in eye_faces for v in f.verts]
    eyes_lo = Vector((min(p.x for p in eye_pts), min(p.y for p in eye_pts), min(p.z for p in eye_pts)))
    eyes_hi = Vector((max(p.x for p in eye_pts), max(p.y for p in eye_pts), max(p.z for p in eye_pts)))
    bmesh.ops.delete(bm, geom=eye_faces, context="FACES")
    bm.to_mesh(body.data)
    bm.free()
    colours = {"Main_Light": ("FurCream", FUR_CREAM), "Main": ("Fur", FUR), "Grey": ("FurGrey", FUR_GREY),
               "Black": ("FurDark", FUR_DARK), "Eyes": ("FurDark", FUR_DARK)}
    for i, m in enumerate(body.data.materials):
        body.data.materials[i] = k.mat(*colours[next(n for n in colours if m.name.startswith(n))])
    width = (eyes_hi.x - eyes_lo.x) * 0.8 / 0.5
    eye_z = (eyes_lo.z + eyes_hi.z) / 2
    face = k.face_plane("Face", _face_material("face_kitsune_placeholder"), (width, width), (0.0, eyes_lo.y, eye_z - 0.02 * width),
                        width * 0.35, (0.0, eyes_hi.y + width * 0.5, eye_z), onto=body, gap=0.003)
    _skin_to(face, rig, "Head")
    _outline(body, 0.012)
    _keep_actions(rig, {"Idle": "idle", "Walk": "walk"})
    _report("fox", [body, face], rig)
    k.export(os.path.join(OUT, "spirit_kitsune_fox_placeholder.glb"))


BUILDS = {"fox": fox}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(BUILDS):
        BUILDS[name]()
