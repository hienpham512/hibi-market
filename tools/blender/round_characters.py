"""Round, cute characters from the owner's references (D39; art_source/characters/*/ref):

  blender -b --factory-startup --python tools/blender/round_characters.py -- [male] [female] [kitsune]

- male: a chubby, friendly villager: big round head, topknot, big ears, thick brows, round nose, wide smile; a round
  belly under an open yellow haori with a red collar; a navy wrap skirt with gold flowers, a rope belt with a
  yellow knot; short bare legs, straw sandals.
- female: a big round head with black hair in a top bun; large warm-brown eyes, rosy cheeks, small red lips; a
  white kimono with pink sakura, a crossed collar, an obi.
- kitsune: a fox spirit in human form (the legend's half-human, half-fox), on the female body: white hair, fox ears,
  a big fluffy tail, a white kimono over a red hakama, the fox face. Its animal form is spirit_kitsune_fox_placeholder.

Bodies are smooth, round forms grown from a stick figure (Blender's skin modifier + subdivision), fitted to KayKit's
Rig_Medium (CC0, its idle and walk apply as they are) and weighted automatically. Heads are soft round forms with
ears and a small nose; eyes, brows and mouth are a painted face plane (expression atlas, asset-pipeline 6.3).
Clothes are smooth shells with painted fabric patterns (`__pattern_<name>` materials). No outline shells (D38).
Built at KayKit's scale (about 2.3 units tall); the world size is set in Godot.
"""
import glob
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402

CACHE = os.path.expanduser("~/.cache/hibi-market-assets")
OUT = os.path.abspath("assets/models")
FACES = os.path.abspath("assets/textures/faces")

SKIN = (0.99, 0.84, 0.72)
HAIR_BLACK = (0.17, 0.16, 0.22)
HAIR_WHITE = (0.96, 0.95, 0.92)
HAORI = (0.98, 0.80, 0.34)
COLLAR_RED = (0.86, 0.36, 0.28)
SKIRT_NAVY = (0.20, 0.25, 0.42)
ROPE = (0.86, 0.74, 0.54)
KNOT = (0.98, 0.76, 0.24)
KIMONO = (0.98, 0.94, 0.95)
UNDER_COLLAR = (1.0, 0.99, 0.97)
OBI_PINK = (0.80, 0.56, 0.74)
HAKAMA_RED = (0.84, 0.26, 0.22)
STRAW = (0.86, 0.72, 0.48)
TABI = (0.98, 0.96, 0.92)
FUR = (0.98, 0.95, 0.90)
FUR_TIP = (0.97, 0.87, 0.74)
VERMILION = (0.85, 0.30, 0.20)


# --- building blocks -----------------------------------------------------------------

def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def _apply_all(obj):
    _activate(obj)
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def skin_form(name, points, edges, radii, material, subdiv=2, squash=1.0, keep=0.58):
    """A smooth round form grown from a stick figure: points, edges between them, a radius per point (the first
    point is the root). squash < 1 flattens it front to back."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, edges, [])
    obj = _link(bpy.data.objects.new(name, mesh))
    obj.modifiers.new("Skin", "SKIN")
    for i, r in enumerate(radii):
        sv = obj.data.skin_vertices[0].data[i]
        sv.radius = (r, r * squash)
    obj.data.skin_vertices[0].data[0].use_root = True
    sub = obj.modifiers.new("Smooth", "SUBSURF")
    sub.levels = sub.render_levels = subdiv
    dec = obj.modifiers.new("Lighter", "DECIMATE")
    dec.ratio = keep  # keeps the round silhouette, within the character budget
    _apply_all(obj)
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.materials.append(material)
    return obj


def soft(name, size, loc, material, rot=(0, 0, 0), subdiv=2):
    """A soft round form (a subdivided box: rounder than k.blob, never a perfect sphere)."""
    return k.blob(name, size, loc, material, rot=rot, subdiv=subdiv)


def _rigid(obj, rig, bone):
    """Follows one bone (rigid)."""
    _apply_all(obj)
    _activate(obj)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.vertex_groups.clear()
    obj.vertex_groups.new(name=bone).add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    return obj


def _weighted(obj, rig, hips_below=None):
    """Weighted to the skeleton automatically (bone heat), envelopes if that fails. hips_below: everything lower
    than this height follows the hips only (a robe's skirt must not be pulled by the legs)."""
    _apply_all(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    try:
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    except RuntimeError:
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
    if not obj.vertex_groups:
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
    if hips_below is not None:
        hips = obj.vertex_groups.get("hips") or obj.vertex_groups.new(name="hips")
        mw = obj.matrix_world
        for v in obj.data.vertices:
            z = (mw @ v.co).z
            if z < hips_below + 0.1:
                t = 1.0 if z < hips_below else (hips_below + 0.1 - z) / 0.1  # blend over 10 cm
                for g in v.groups:
                    if g.group != hips.index:
                        g.weight *= 1.0 - t
                hips.add([v.index], t, "ADD")
    return obj


def _face_material(atlas):
    m = bpy.data.materials.new("Face__" + atlas)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(FACES, atlas + ".png"))
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def _kaykit_rig():
    """KayKit's Rig_Medium (from its Rogue), without the Rogue's meshes."""
    path = glob.glob(os.path.join(CACHE, "kaykit", "**", "Characters", "gltf", "Rogue.glb"), recursive=True)
    if not path:
        sys.exit("KayKit missing: see tools/blender/placeholder_characters.py for the download")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path[0])
    objs = [o for o in bpy.data.objects if o not in before]
    rig = next(o for o in objs if o.type == "ARMATURE")
    for o in objs:
        if o is not rig:
            bpy.data.objects.remove(o, do_unlink=True)
    return rig


def _animations(rig):
    anims = glob.glob(os.path.join(CACHE, "kaykit", "**", "Animations", "gltf", "Rig_Medium"), recursive=True)[0]
    for f in ("Rig_Medium_General.glb", "Rig_Medium_MovementBasic.glb"):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(anims, f))
        for o in [o for o in bpy.data.objects if o not in before]:
            bpy.data.objects.remove(o, do_unlink=True)
    wanted = {"Idle_A": "idle", "Walking_A": "walk"}
    rig.animation_data_create()
    keep = []
    for act in list(bpy.data.actions):
        if act.name in wanted:
            act.name = wanted[act.name]
            track = rig.animation_data.nla_tracks.new()
            track.name = act.name
            strip = track.strips.new(act.name, 0, act)
            if hasattr(strip, "action_slot") and len(act.slots):
                strip.action_slot = act.slots[0]
            track.mute = True
            keep.append(act)
    rig.animation_data.action = None
    for act in list(bpy.data.actions):
        if act not in keep:
            bpy.data.actions.remove(act)
    if len(keep) != 2:
        sys.exit("KayKit idle/walk animations missing")


# --- hair: chunky clumps, never one smooth cap (art bible "Hair as chunky painted clumps") ---------

HEAD_C = Vector((0.0, -0.02, 1.63))
HEAD_R = Vector((0.46, 0.415, 0.43))


def scalp_point(azimuth, elevation, lift=0.0):
    """A point over the head: azimuth in degrees (0 = the front, 90 = the left side), elevation in degrees above
    the head's middle, `lift` = how far out from the scalp (a fraction of the head)."""
    a, e = math.radians(azimuth), math.radians(elevation)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    return HEAD_C + Vector((d.x * HEAD_R.x, d.y * HEAD_R.y, d.z * HEAD_R.z)) * (1.0 + lift)


def clump(name, points, radii, material, flat=0.55):
    """A tapered lock of hair along `points` (radius per point), slightly flattened like a painted lock."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = 1.0
    curve.bevel_resolution = 1
    curve.resolution_u = 3
    curve.use_fill_caps = True
    spline = curve.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for p, co, r in zip(spline.points, points, radii):
        p.co = (co.x, co.y, co.z, 1.0)
        p.radius = r
    spline.use_endpoint_u = True
    spline.order_u = min(4, len(points))
    obj = _link(bpy.data.objects.new(name, curve))
    _activate(obj)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.view_layer.objects.active
    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.data.materials.clear()
    obj.data.materials.append(material)
    return obj


def hairline(azimuth):
    """Where the hair starts (elevation, degrees) at an azimuth: high at the centre parting so the forehead shows,
    lower toward the ears, low at the nape."""
    a = abs(azimuth)
    if a < 60:
        return 52 - a * 0.45
    if a < 110:
        return 25 - (a - 60) * 0.3
    return 10 - (a - 110) * 0.6  # down to the nape at the back (the hair is swept up from it)


def bun_hair(hair, scalp):
    """The female hairstyle from the reference: a centre parting, locks sweeping back over the scalp into a big top
    bun wrapped from locks, side locks over the ears, two loose wisps by the cheeks."""
    parts = []
    cap = head_shape(0.985, (HEAD_C.x, HEAD_C.y + 0.03, HEAD_C.z + 0.02), cheeks=0.0, chin=0.0)  # dark scalp under the locks
    cap.name = "Scalp"
    cap.data.materials.clear()
    cap.data.materials.append(scalp)
    bm = bmesh.new()
    bm.from_mesh(cap.data)
    def hidden_by_hair(f):  # keep the scalp only above the hairline the locks start from
        d = f.calc_center_median() - HEAD_C
        d = Vector((d.x / HEAD_R.x, d.y / HEAD_R.y, d.z / HEAD_R.z))
        el = math.degrees(math.asin(max(-1.0, min(1.0, d.z / max(d.length, 1e-6)))))
        az = abs(math.degrees(math.atan2(d.x, -d.y)))
        return el > hairline(az) + 2  # its edge tucked under the locks' roots
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not hidden_by_hair(f)], context="FACES")
    bm.to_mesh(cap.data)
    bm.free()
    parts.append(cap)
    bun_c = Vector((0.0, 0.1, 2.1))  # sits on the crown, toward the back
    for i, az in enumerate([3, 11, 20, 31, 44, 58, 74, 92, 112, 134, 158]):
        for side in (1, -1):
            start_el = hairline(az)
            pts = [scalp_point(side * (az + 4), start_el - 4, 0.0), scalp_point(side * (az + 14), start_el + 3, 0.06),
                   scalp_point(side * (az * 0.6 + 50), 50, 0.08), bun_c + Vector((side * 0.05, -0.03, -0.1))]
            parts.append(clump(f"Lock{i}{side}", pts, [0.025, 0.08, 0.085, 0.05], hair))
    for side in (1, -1):  # side locks over the ears
        pts = [scalp_point(side * 70, 26, 0.06), scalp_point(side * 86, 8, 0.1), scalp_point(side * 92, -14, 0.1), scalp_point(side * 88, -26, 0.06)]
        parts.append(clump(f"SideLock{side}", pts, [0.08, 0.1, 0.08, 0.03], hair))
    ring = []
    for i in range(10):  # the bun: locks wrapped round, then a top knot
        a0 = i * math.tau / 10
        pts = [bun_c + Vector((math.cos(a0 + t) * 0.19, math.sin(a0 + t) * 0.19, 0.0 + 0.1 * math.sin(t * 1.4))) for t in (0.0, 0.6, 1.2, 1.8)]
        ring.append(clump(f"Bun{i}", pts, [0.06, 0.1, 0.1, 0.05], hair))
    parts += ring
    parts.append(soft("BunTop", (0.32, 0.32, 0.24), bun_c + Vector((0, 0, 0.1)), hair))
    parts.append(soft("BunBase", (0.38, 0.36, 0.16), bun_c + Vector((0, 0, -0.04)), hair))
    for side in (1, -1):  # two loose wisps by the cheeks
        pts = [scalp_point(side * 40, 20, 0.04), scalp_point(side * 52, -8, 0.08), scalp_point(side * 58, -40, 0.1) + Vector((0, -0.04, 0))]
        parts.append(clump(f"Wisp{side}", pts, [0.025, 0.018, 0.006], hair))
    return parts


# --- bodies (fitted to Rig_Medium: hips 0.41-0.6, chest to 1.22, arms along X at 1.11, legs at x 0.17) ---

def body(name, chubby):
    """The body: a round torso (a big belly when chubby), short arms out in a T, short legs. Skin coloured."""
    b = 1.0 if chubby else 0.0
    pts = [(0, 0, 0.5), (0, -0.04 * b, 0.8), (0, 0, 1.04), (0, 0, 1.22),             # hips, belly, chest, neck
           (0.24, 0, 1.11), (0.47, 0, 1.11), (0.72, 0, 1.11),                        # left arm
           (-0.24, 0, 1.11), (-0.47, 0, 1.11), (-0.72, 0, 1.11),                     # right arm
           (0.17, 0, 0.47), (0.17, 0, 0.29), (0.17, 0.0, 0.11), (0.17, -0.12, 0.05),  # left leg
           (-0.17, 0, 0.47), (-0.17, 0, 0.29), (-0.17, 0.0, 0.11), (-0.17, -0.12, 0.05)]
    edges = [(0, 1), (1, 2), (2, 3), (2, 4), (4, 5), (5, 6), (2, 7), (7, 8), (8, 9),
             (0, 10), (10, 11), (11, 12), (12, 13), (0, 14), (14, 15), (15, 16), (16, 17)]
    torso = (0.38 + 0.06 * b, 0.36 + 0.14 * b, 0.32 + 0.06 * b, 0.13 + 0.03 * b)
    arm = (0.12 + 0.03 * b, 0.11 + 0.02 * b, 0.085 + 0.015 * b)
    leg = (0.14 + 0.03 * b, 0.12 + 0.02 * b, 0.09 + 0.01 * b, 0.075)
    radii = list(torso) + list(arm) + list(arm) + list(leg) + list(leg)
    return skin_form(name, pts, edges, radii, k.mat("Skin", SKIN), squash=0.92)


def hands(rig):
    out = []
    for side, bone in ((1, "hand.l"), (-1, "hand.r")):
        out.append(_rigid(soft("Hand", (0.17, 0.12, 0.15), (side * 0.8, -0.01, 1.1), k.mat("Skin", SKIN), subdiv=2), rig, bone))
    return out


def head_shape(width, centre, cheeks=0.12, chin=0.08):
    """A sculpted head, not a ball: a soft rounded forehead, full cheeks (wider and a little forward in the lower
    half of the face), a softly pointed chin, a flatter back; smooth."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=0.5, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = "Head"
    rx, ry, rz = width / 2, width * 0.45, width * 0.465
    for v in obj.data.vertices:
        x, y, z = v.co.x * 2, v.co.y * 2, v.co.z * 2  # unit sphere
        front = max(0.0, -y)
        low = max(0.0, -z)
        # cheeks: the lower front swells out sideways and forward (round, baby-faced)
        cheek = cheeks * front * (1.0 - abs(z + 0.35) * 1.6 if abs(z + 0.35) < 0.62 else 0.0)
        x *= 1.0 + cheek
        y -= cheek * 0.35 * front
        # chin: the bottom front narrows and comes forward a little
        if z < -0.55:
            t = (-0.55 - z) / 0.45
            x *= 1.0 - chin * t * 1.4
            y -= chin * t * front * 0.6
        # the back of the head is a little flatter, the crown a little fuller
        if y > 0.4:
            y = 0.4 + (y - 0.4) * 0.8
        if z > 0.5:
            x *= 1.0 + 0.04 * (z - 0.5)
        v.co = Vector((x * rx + centre[0], y * ry + centre[1], z * rz + centre[2]))
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.materials.append(k.mat("Skin", SKIN))
    return obj


def head(rig, atlas, width=0.94, nose=0.11, ears=0.2, cheeks=0.12, chin=0.08):
    """A soft round head with ears and a small nose; the painted face plane on its front."""
    centre = (0.0, -0.02, 1.63)
    h = head_shape(width, centre, cheeks=cheeks, chin=chin)
    face_w = width * 0.68
    face = k.face_plane("Face", _face_material(atlas), (face_w, face_w), (0.0, -0.6, 1.6), 0.5, centre, onto=h, gap=0.006)
    front_y = min((h.matrix_world @ v.co).y for v in h.data.vertices if abs(v.co.x) < 0.05 and abs((h.matrix_world @ v.co).z - 1.55) < 0.1)
    parts = [h, face,
             soft("Nose", (nose * 1.2, nose, nose * 0.9), (0.0, front_y + nose * 0.25, 1.55), k.mat("Skin", SKIN), subdiv=2)]
    for side in (1, -1):
        parts.append(soft("Ear", (ears * 0.55, ears * 0.38, ears), (side * width * 0.46, 0.03, 1.6), k.mat("Skin", SKIN), subdiv=2))
    return [_rigid(p, rig, "head") for p in parts]


def sandals(rig, colour=STRAW, socks=False):
    out = []
    for side, bone in ((1, "foot.l"), (-1, "foot.r")):
        out.append(_rigid(k.box("Sandal", (0.17, 0.3, 0.04), (side * 0.17, -0.08, 0.02), k.mat("Straw", colour), bevel=0.02, segments=1), rig, bone))
        out.append(_rigid(k.box("Strap", (0.15, 0.03, 0.03), (side * 0.17, -0.14, 0.06), k.mat("Strap", COLLAR_RED), bevel=0.01, segments=1), rig, bone))
        if socks:
            out.append(_rigid(soft("Tabi", (0.17, 0.27, 0.12), (side * 0.17, -0.06, 0.08), k.mat("Tabi", TABI), subdiv=2), rig, bone))
    return out


def _open_front(obj, half_width, z_lo, z_hi):
    """Opens a jacket down the front (removes the front faces between z_lo and z_hi)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    gone = [f for f in bm.faces if f.calc_center_median().y < -0.1 and abs(f.calc_center_median().x) < half_width
            and z_lo < f.calc_center_median().z < z_hi]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(obj.data)
    bm.free()


def _thicken(obj, amount=0.025):
    mod = obj.modifiers.new("Cloth", "SOLIDIFY")
    mod.thickness = amount
    mod.offset = 1.0
    _apply_all(obj)


def _paint_collar(robe, collar, under, z_top=1.22, z_meet=0.84, width=0.075):
    """Paints the kimono's crossed collar on the robe itself: two bands in a V from the neck to where they meet,
    the under-collar showing as a thin line inside them."""
    robe.data.materials.append(collar)
    robe.data.materials.append(under)
    ci, ui = len(robe.data.materials) - 2, len(robe.data.materials) - 1
    for p in robe.data.polygons:
        c = p.center
        if c.y > -0.05 or not (z_meet - 0.02 < c.z < z_top + 0.06):
            continue
        line_x = 0.13 * (c.z - z_meet) / (z_top - z_meet)  # the V: 0 where the bands meet, 0.13 at the neck
        d = abs(abs(c.x) - line_x)
        if d < width * 0.35 and abs(c.x) < line_x:
            p.material_index = ui
        elif d < width:
            p.material_index = ci


def _paint_opening(jacket, band, width=0.07):
    """Paints the band along a jacket's open front edges (the haori's red collar)."""
    jacket.data.materials.append(band)
    bi = len(jacket.data.materials) - 1
    bm = bmesh.new()
    bm.from_mesh(jacket.data)
    edge_verts = {v.index for e in bm.edges if e.is_boundary for v in e.verts}
    edge_pts = [bm.verts[i].co.copy() for i in edge_verts] if edge_verts else []
    bm.verts.ensure_lookup_table()
    bm.free()
    for p in jacket.data.polygons:
        c = p.center
        if c.y < 0.0 and c.z > 0.5 and edge_pts and min((c - q).length for q in edge_pts) < width:
            p.material_index = bi


def _tris(objs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")


def _soften_materials():
    """D40: every character material gets its soft painted light, by part: skin, hair, or cloth (the rest)."""
    for m in bpy.data.materials:
        if m.name.startswith(("Face__", "Outline")) or m.name.endswith(("__skin", "__hair", "__cloth")):
            continue
        base = m.name.split("__")[0]
        m.name = m.name + ("__skin" if base == "Skin" else "__hair" if base in ("Hair", "Scalp") else "__cloth")


def _finish(name, rig, meshes):
    _soften_materials()
    _animations(rig)
    print(f"{name}: {_tris(meshes)} triangles, {len(rig.data.bones)} bones")
    k.export(os.path.join(OUT, name + ".glb"))


# --- the three characters ----------------------------------------------------------------

def male():
    k.reset()
    rig = _kaykit_rig()
    meshes = [_weighted(body("Body", chubby=True), rig)] + hands(rig) + head(rig, "face_male", width=0.96, nose=0.13, ears=0.22)
    hair = k.mat("Hair", HAIR_BLACK)
    for part in (soft("HairCap", (0.98, 0.92, 0.5), (0, 0.07, 1.94), hair),
                 soft("HairBack", (0.9, 0.42, 0.58), (0, 0.26, 1.7), hair),
                 soft("Topknot", (0.34, 0.32, 0.3), (0, 0.1, 2.2), hair, subdiv=2),
                 k.cyl("TopknotBand", 0.1, 0.07, (0, 0.1, 2.07), k.mat("Band", COLLAR_RED), verts=12),
                 k.cyl("Hairpin", 0.016, 0.5, (0, 0.1, 2.16), k.mat("Pin", STRAW), verts=6, rot=(0, 1.45, 0))):
        meshes.append(_rigid(part, rig, "head"))
    haori = skin_form("Haori", [(0, 0, 0.56), (0, -0.03, 0.82), (0, 0, 1.06), (0.26, 0, 1.11), (0.56, 0, 1.11), (-0.26, 0, 1.11), (-0.56, 0, 1.11)],
                      [(0, 1), (1, 2), (2, 3), (3, 4), (2, 5), (5, 6)], [0.47, 0.54, 0.42, 0.2, 0.22, 0.2, 0.22],
                      k.mat("Haori", HAORI, pattern="kiku"), squash=0.92)
    _open_front(haori, 0.28, 0.45, 1.3)
    _thicken(haori)
    meshes.append(_weighted(haori, rig))
    _paint_opening(haori, k.mat("Collar", COLLAR_RED))
    skirt = k.lathe("Skirt", [(0.0, 0.64), (0.47, 0.64), (0.5, 0.5), (0.52, 0.34), (0.53, 0.24), (0.0, 0.24)], (0, 0, 0),
                    k.mat("Skirt", SKIRT_NAVY, pattern="gold"), verts=24)
    hem = k.cyl("SkirtHem", 0.535, 0.05, (0, 0, 0.26), k.mat("Hem", KNOT), verts=24)
    rope = k.cyl("Rope", 0.5, 0.07, (0, 0, 0.64), k.mat("Rope", ROPE), verts=24)
    knot = soft("Knot", (0.2, 0.12, 0.16), (0.08, -0.5, 0.6), k.mat("Knot", KNOT), subdiv=2)
    tail = k.box("KnotTail", (0.08, 0.04, 0.28), (0.1, -0.52, 0.44), k.mat("Rope", ROPE), bevel=0.02, segments=1)
    meshes += [_rigid(p, rig, "hips") for p in (skirt, hem, rope, knot, tail)]
    meshes += sandals(rig)
    _finish("char_customer_male", rig, meshes)


def _female_base(rig, atlas, hair_colour, robe_parts):
    meshes = [_weighted(body("Body", chubby=False), rig)] + hands(rig) + head(rig, atlas, width=0.92, nose=0.07, ears=0.16)
    meshes += [_rigid(p, rig, "head") for p in bun_hair(k.mat("Hair", hair_colour), k.mat("Scalp", tuple(c * 0.85 for c in hair_colour)))]
    meshes += robe_parts(rig)
    return meshes


def _kimono_shell(name, material):
    """The kimono's upper body and wide sleeves: a smooth shell from the waist up."""
    return skin_form(name, [(0, 0, 0.6), (0, 0, 0.82), (0, 0, 1.05), (0, 0, 1.2),
                            (0.26, 0, 1.11), (0.58, 0, 1.08), (-0.26, 0, 1.11), (-0.58, 0, 1.08)],
                     [(0, 1), (1, 2), (2, 3), (2, 4), (4, 5), (2, 6), (6, 7)],
                     [0.39, 0.37, 0.34, 0.16, 0.2, 0.27, 0.2, 0.27], material, squash=0.9, subdiv=1, keep=1.0)


def _kimono_skirt(name, material):
    """The kimono below the obi: a clean turned skirt, a little wider at the hem."""
    return k.lathe(name, [(0.0, 0.7), (0.39, 0.7), (0.41, 0.5), (0.43, 0.3), (0.45, 0.12), (0.44, 0.08), (0.0, 0.08)],
                   (0, 0, 0), material, verts=28)


def female():
    k.reset()
    rig = _kaykit_rig()

    def robe(rig):
        cloth = k.mat("Kimono", KIMONO, pattern="sakura")
        kimono = _kimono_shell("Kimono", cloth)
        _paint_collar(kimono, k.mat("Collar", (0.94, 0.80, 0.86)), k.mat("UnderCollar", UNDER_COLLAR))
        parts = [_weighted(kimono, rig), _rigid(_kimono_skirt("KimonoSkirt", cloth), rig, "hips")]
        obi = k.cyl("Obi", 0.41, 0.2, (0, 0, 0.76), k.mat("Obi", OBI_PINK), verts=24)
        cord = k.cyl("ObiCord", 0.415, 0.025, (0, 0, 0.76), k.mat("Cord", VERMILION), verts=24)
        bow = soft("ObiBow", (0.46, 0.16, 0.24), (0, 0.4, 0.8), k.mat("Obi", OBI_PINK), subdiv=2)
        parts += [_rigid(p, rig, "spine") for p in (obi, cord, bow)]
        parts += sandals(rig, socks=True)
        return parts

    meshes = _female_base(rig, "face_female", HAIR_BLACK, robe)
    _finish("char_customer_female", rig, meshes)


def kitsune():
    k.reset()
    rig = _kaykit_rig()

    def robe(rig):
        kimono = _kimono_shell("Kimono", k.mat("Kimono", KIMONO))
        _paint_collar(kimono, k.mat("Collar", (0.92, 0.90, 0.88)), k.mat("UnderCollar", VERMILION))
        parts = [_weighted(kimono, rig), _rigid(_kimono_skirt("Hakama", k.mat("Hakama", HAKAMA_RED)), rig, "hips")]
        obi = k.cyl("Obi", 0.41, 0.14, (0, 0, 0.76), k.mat("Obi", HAKAMA_RED), verts=24)
        parts.append(_rigid(obi, rig, "spine"))
        fur = k.mat("Fur", FUR)
        for side in (1, -1):
            ear = k.cyl("Ear", 0.16, 0.38, (side * 0.3, 0.04, 2.08), fur, verts=12, r2=0.02, rot=(0, side * 0.32, 0))
            inner = k.cyl("EarInner", 0.095, 0.25, (side * 0.31, -0.04, 2.06), k.mat("EarInner", VERMILION), verts=10, r2=0.01,
                          rot=(0, side * 0.32, 0))
            parts += [_rigid(ear, rig, "head"), _rigid(inner, rig, "head")]
        for part in (soft("Tail1", (0.3, 0.5, 0.3), (0, 0.5, 0.6), fur, rot=(-0.9, 0, 0)),
                     soft("Tail2", (0.5, 0.52, 0.6), (0, 0.8, 0.98), fur, rot=(-0.35, 0, 0)),
                     soft("TailTip", (0.36, 0.34, 0.36), (0, 0.86, 1.34), k.mat("TailTip", FUR_TIP))):
            parts.append(_rigid(part, rig, "hips"))
        parts += sandals(rig, socks=True)
        return parts

    meshes = _female_base(rig, "face_kitsune_placeholder", HAIR_WHITE, robe)
    _finish("spirit_kitsune", rig, meshes)


BUILDS = {"male": male, "female": female, "kitsune": kitsune}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(BUILDS):
        BUILDS[name]()
