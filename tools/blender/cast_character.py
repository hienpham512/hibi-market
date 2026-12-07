"""The fixed cast's Tripo models (docs/cast.md) made into test characters: the cast pipeline test (docs/npc-prompts.md
section 8, asset-pipeline Part A). Not final art: the generated texture is kept, nothing is repainted.

  blender -b --factory-startup --python tools/blender/cast_character.py -- c01_hana [c02_kenta ...]

For each id it reads art_source/characters/<id>/raw/<id>_raw.glb and:
  1. reports what came out of Tripo (triangles, height, heads tall, pose, materials, texture sizes, islands, holes);
  2. cleans it up: merges the split seams, keeps the colour texture only (1024 px), reduces it to the budget, flattens
     painted features off the face (where CAST says so), feet on the ground at the origin, facing -Y;
  3. measures its joints (slicing the mesh: shoulders, wrists, neck, hips, feet) and lays our shared skeleton (KayKit's
     Rig_Medium, the one every character uses) along them (built where the skeleton's poses are written, its hips at
     the skeleton's hips); weights it automatically (bone heat) and gives it our animations (idle, walk, sit, wave,
     and the cast test's look at the stall and buy); then the whole character goes back to the size Tripo made it;
  4. lays the layered painted face (FaceLayers__face_layers_cast) on the bare skin of the face, found by colour;
  5. checks the weights: how far any edge stretches in each pose, where the feet go while walking (sliding, sinking),
     and the walking speed that keeps them planted;
then exports assets/models/characters/<id>/char_customer_<id>.glb and writes the numbers to
docs/screenshots/cast_test/data/<id>.json (read by the cast test scene) with a picture of the fitted skeleton.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402
import hibi_body as hb  # noqa: E402

U = hb.U
RAW = "art_source/characters/{id}/raw/{id}_raw.glb"
OUT = "assets/models/characters/{id}/char_customer_{id}.glb"
DATA = "docs/screenshots/cast_test/data"
WORK = "art_source/characters/{id}/work"  # cleaned texture and the fitted-skeleton pictures (outside Godot: .gdignore)
FACE_ATLAS = "face_{id}"  # each character its own painted face (tools/paint/paint_cards.py CAST_FACES)
FACE_PNG = "assets/models/characters/{id}/face_{id}.png"  # (docs/faces.md: next to the model)
CHARACTER_DATA = "data/characters/{id}.tres"  # CastCharacterData, read by the game
TEXTURE_SIZE = 1024

# Proportion classes (docs/cast.md): heads tall and the height in the game (the owner, 7 Dec: scale each character to
# its class height; on 6 Dec it was "keep the original size").
CLASSES = {"small_child": (3.5, 0.85), "child": (3.8, 1.0), "teen": (4.0, 1.2), "adult": (4.25, 1.35),
           "big_adult": (4.25, 1.45), "tall": (4.5, 1.5), "elder": (4.0, 1.2), "tall_elder": (4.25, 1.3)}
HEAD_LIMIT = 0.15  # the head bone may scale the head by at most this much either way (D43)


def cast_md():
    """Each character's name, role and proportion class from docs/cast.md."""
    import re
    out, cid = {}, None
    roles = {}
    for line in open("docs/cast.md", encoding="utf-8"):
        m = re.match(r"\| `([a-z]\d\d_[a-z_]+)` \| ([^|]+) \| ([^|]+) \|", line)
        if m:
            roles[m.group(1)] = m.group(3).strip()
        m = re.match(r"### ([a-z]\d\d_[a-z_]+) — ([^(]+?)\s*(?:\((.+)\))?\s*$", line)
        if m:
            cid = m.group(1)
            out[cid] = {"name": m.group(2).strip(), "name_ja": (m.group(3) or "").strip()}
        m = re.search(r"Character: ([^.]*)", line)
        if m and cid and "female" not in out[cid] and "{who}" not in m.group(1):
            out[cid]["female"] = bool(re.search(r"\b(girl|schoolgirl|woman|maiden)\b", m.group(1)))
        m = re.search(r"Proportion class: \*\*([a-z_]+)\*\*", line)
        if m and cid:
            out[cid]["class"] = m.group(1)
    for cid, v in out.items():
        v["role"] = roles.get(cid, "")
    return out


# Per character, where the measurement needs help or the model needs care:
#   narrow: the feet this share of the model's own stance apart (the owner, 6 Dec: "for the female, the legs should be
#     closer together"; Tripo stands them legs apart). 1 = as modelled.
#   triangles: the budget (asset-pipeline 6.2: customer 3-6k, child 2.5-5k).
#   flatten: paint the skin colour over eyes Tripo painted on the face ("eyes": only the dark lines in the band of
#     the eyes, so white hair, brows and a beard stay; False, the default: the face is left as Tripo made it, which
#     keeps a fringe its hair colour; the owner, 7 Dec: hair in front of the face had turned skin-coloured).
#   chin / crown: where to look for the chin (refined to the jaw step; with "beard", used as given: the step is the
#     beard's) and the top of the head (a hat or topknot left out), fractions of the model's height, read off
#     docs/screenshots/cast_test/import_sheet.jpg.
#   arms_below: the arms are measured only below this height (fraction of the model): a hat's brim wider than the
#     arms was taken for them (Kaito, 7 Dec).
#   no_face: no painted face card; the model keeps the face Tripo painted (the owner, 7 Dec: Tetsu).
#   face: the face card's size and height on the bare face (fractions of the face's width; 1, 0 = as measured).
TUNE = {
    "c01_hana": {"narrow": 0.55, "face": (0.82, -0.01)},  # (the owner, 7 Dec: her face was too big for her head)
    "c02_kenta": {"triangles": 4500},
    "c03_mio": {"narrow": 0.55, "triangles": 4500},
    "c04_fumi": {"narrow": 0.55},
    "c05_genzo": {"chin": 0.63, "beard": True, "face": (0.8, 0.04), "face_on_front": True},  # (on his glasses, the eyes inside the rims)
    "c06_yui": {"narrow": 0.55, "chin": 0.68},  # (a hint: her hair parting reads as the face)
    "c07_sota": {"crown": 0.95},
    "c08_tetsu": {"chin": 0.62, "beard": True, "no_face": True},
    "c09_kaito": {"chin": 0.58, "crown": 0.92, "arms_below": 0.68},  # (a hint below the hat's brim)
    "c10_sakura": {"narrow": 0.55, "crown": 0.93},
    "c12_daichi": {},
    "c13_akane": {"narrow": 0.55},
    "c14_shun": {"chin": 0.72},  # (a hint: his bald scalp is skin too)
    "c15_chiyo": {"narrow": 0.55},
    "c16_haru": {"crown": 0.87},
    "c17_kotaro": {"crown": 0.92},
    "c19_midori": {"narrow": 0.55},
    "c20_riku": {"crown": 0.92},
    "c21_emi": {"narrow": 0.55},
    "c22_goro": {"flatten": "eyes", "chin": 0.62, "beard": True},
    "c23_asa": {"narrow": 0.55, "triangles": 4500, "face": (0.95, -0.05)},  # (the owner, 7 Dec: lower, cuter)
}
CAST = {cid: dict({"narrow": 1.0, "triangles": 5000, "flatten": False, "face": (1.0, 0.0)}, **v, **TUNE.get(cid, {}))
        for cid, v in cast_md().items() if cid[0] == "c"}

# poses for the cast test (Hibi Town's pixels, like hibi_body.hibi_action): looking over the stall, and buying
LOOK_SECONDS, BUY_SECONDS = 0.9, 0.3


def cast_action(name):
    j = hb.hibi_pose(0)

    def arm(side, elbow, hand):
        j[side + "_elbow"], j[side + "_hand"] = elbow, hand
    if name in ("look_a", "look_b"):  # hands held together in front, the head bent over the goods, turning a little
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 4.4, 16.0, 2.0), (sg * 1.9, 14.6, 4.6))
        j["head"] = (0.35 if name == "look_a" else -0.35, -0.3, 1.1)
    elif name in ("buy_a", "buy_b"):  # both hands out to take the goods, then a happy little hop holding them
        hop = 1.0 if name == "buy_b" else 0.0
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 4.4, 17.4 + hop * 1.6, 3.4), (sg * 2.8, 18.6 + hop * 2.4, 6.6 - hop * 1.2))
        if hop:
            j["shift"] = (0.0, 0.9, 0.0)
            j["head"] = (0.0, 0.3, -0.4)
    else:
        return ORIGINAL_ACTION(name)
    return j


# The walk with bent knees and elbows (the owner, 6 Dec: "the walking is too straight, there are no knees or
# elbows"): Hibi Town's four keys (right foot down in front, passing, left foot down, passing), in its pixels. A leg
# goes: down in front nearly straight, bending a little as the body passes over it, pushing off behind, then swinging
# through with the knee up and the foot tucked under. The arms swing against the legs with the elbows bent, the
# forearm forward. (The hips' height at each key is set afterwards so the lowest foot is on the ground.)
LEG_PHASES = [((6.9, 2.0), (1.3, 2.9)),    # down in front
              ((6.6, 0.9), (1.3, 0.2)),    # under the body
              ((6.9, -1.3), (1.9, -2.6)),  # pushing off behind, the heel up
              ((7.7, 1.7), (3.5, -0.2))]   # swinging through: knee up, foot tucked under
ARM_PHASES = [((4.3, 16.9, -1.5), (4.5, 14.0, -0.3)),  # back
              ((4.4, 16.7, -0.2), (4.5, 13.9, 1.7)),   # down
              ((4.2, 16.9, 1.3), (3.9, 14.7, 3.7)),    # forward
              ((4.4, 16.7, -0.2), (4.5, 13.9, 1.7))]


def cast_pose(col):
    if not 1 <= col <= 4:
        return ORIGINAL_POSE(col)
    i = col - 1
    j = {"shift": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0)}
    for side, sg, offset in (("r", 1, 0), ("l", -1, 2)):
        (ky, kf), (ay, af) = LEG_PHASES[(i + offset) % 4]
        j[side + "_knee"], j[side + "_ankle"] = (sg * 1.95, ky, kf), (sg * 1.95, ay, af)
        (ex, ey, ef), (hx, hy, hf) = ARM_PHASES[(i + offset) % 4]  # the right arm back while the right foot is in front
        j[side + "_elbow"], j[side + "_hand"] = (sg * ex, ey, ef), (sg * hx, hy, hf)
    return j


STANCE_NARROW = [1.0]  # the character being built's "narrow" (CAST)


def leg_ik(rig, side, ankle):
    """Aims a leg's thigh and shin so its ankle reaches `ankle` (armature space), the knee bending forward."""
    from mathutils import Matrix  # noqa: F401
    bones = rig.data.bones
    hip = rig.pose.bones[f"upperleg.{side}"].head.copy()
    a, b = bones[f"upperleg.{side}"].length, bones[f"lowerleg.{side}"].length
    d_vec = ankle - hip
    d = min(d_vec.length, (a + b) * 0.999)
    along = d_vec.normalized()
    x = (a * a - b * b + d * d) / (2 * d)
    fwd = Vector((0, -1, 0))
    perp = (fwd - along * fwd.dot(along)).normalized()
    knee = hip + along * x + perp * math.sqrt(max(a * a - x * x, 0.0))
    hb._aim(rig, f"upperleg.{side}", knee)
    hb._aim(rig, f"lowerleg.{side}", hip + along * d)


def cast_set_pose(rig, j):
    """Hibi Town's poses, then (standing, for a narrow stance) the feet brought in toward the middle, each foot
    keeping the way it pointed."""
    ORIGINAL_SET_POSE(rig, j)
    k = STANCE_NARROW[0]
    if k >= 1.0 or j["shift"][1] < -2.0:
        return
    for side in "lr":
        foot = rig.pose.bones[f"foot.{side}"]
        bpy.context.view_layer.update()
        ankle, toe = foot.head.copy(), foot.tail - foot.head
        leg_ik(rig, side, Vector((ankle.x * k, ankle.y, ankle.z)))
        bpy.context.view_layer.update()
        hb._aim(rig, f"foot.{side}", rig.pose.bones[f"foot.{side}"].head + toe)


ORIGINAL_SET_POSE = hb._set_pose
hb._set_pose = cast_set_pose
ORIGINAL_POSE = hb.hibi_pose
hb.hibi_pose = cast_pose
ORIGINAL_ACTION = hb.hibi_action
hb.hibi_action = cast_action
hb.ACTIONS = {"wave": hb.ACTIONS["wave"], "look": (["look_a", "look_b"], LOOK_SECONDS),
              "buy": (["buy_a", "buy_b"], BUY_SECONDS)}


# --- 1 and 2: load, report, clean -------------------------------------------------------------------------------

def islands(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for start in bm.verts:
        if start.index in seen:
            continue
        stack, comp = [start], []
        seen.add(start.index)
        while stack:
            a = stack.pop()
            comp.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        out.append(comp)
    holes = sum(1 for e in bm.edges if e.is_boundary)
    bm.free()
    return sorted(out, key=len, reverse=True), holes


def load(cid, rep):
    k.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(RAW.format(id=cid)))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    rep["raw"] = {"objects": len(bpy.data.objects), "meshes": len(meshes),
                  "armature": any(o.type == "ARMATURE" for o in bpy.data.objects),
                  "animations": len(bpy.data.actions),
                  "triangles": sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes),
                  "materials": [m.name for m in bpy.data.materials],
                  "textures": {i.name.replace(cid + "_raw_", ""): list(i.size) for i in bpy.data.images if i.size[0]}}
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    rep["raw"]["facing"] = face_front(obj)
    if skin_behind(obj):  # the face is on the back: the feet were fooled (Chiyo's umbrella)
        obj.rotation_mode = "XYZ"
        obj.rotation_euler = (0.0, 0.0, math.pi)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        rep["raw"]["facing"] += " (turned round: the face was on the back)"
    zs = [vv.co.z for vv in obj.data.vertices]
    rep["raw"]["height"] = round(max(zs) - min(zs), 4)
    rep["raw"]["vertices_split"] = len(obj.data.vertices)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)  # the UV seams' split vertices welded
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    parts, holes = islands(obj)
    co = np.array([vv.co for vv in obj.data.vertices])
    h = co[:, 2].max() - co[:, 2].min()
    rep["raw"]["vertices"] = len(co)
    rep["raw"]["islands"] = len(parts)
    rep["raw"]["small_islands"] = [{"vertices": len(p), "at": [round(float(x), 2) for x in (co[p].mean(0) - co[:, 2].min() * np.array([0, 0, 1])) / h],
                                    "size": round(float((co[p].max(0) - co[p].min(0)).max() / h), 3)} for p in parts[1:12]]
    rep["raw"]["open_edges"] = holes
    rep["raw"]["base"] = base_check(co)
    return obj


def face_front(obj):
    """Turns the model to face -Y (Tripo's second batch faces +X). The arms (T-pose) lie along the wider horizontal
    axis; the feet point forward of the legs. Returns the way it faced."""
    co = np.array([vv.co for vv in obj.data.vertices])
    z0, h = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    along_y = np.ptp(co[:, 1]) > np.ptp(co[:, 0])
    axis = 0 if along_y else 1
    near = np.abs(co[:, 1 - axis] - np.median(co[:, 1 - axis])) < 0.15 * h  # not a carried umbrella or a sleeve
    feet = co[near & (co[:, 2] < z0 + 0.03 * h)]
    legs = co[near & (co[:, 2] > z0 + 0.08 * h) & (co[:, 2] < z0 + 0.25 * h)]
    ahead = float(feet[:, axis].mean() - legs[:, axis].mean())
    facing = ("+X" if ahead > 0 else "-X") if along_y else ("+Y" if ahead > 0 else "-Y")
    turn = {"+X": -90.0, "-X": 90.0, "+Y": 180.0, "-Y": 0.0}[facing]
    if turn:
        obj.rotation_mode = "XYZ"  # (glTF objects come in quaternion mode, which ignores rotation_euler)
        obj.rotation_euler = (0.0, 0.0, math.radians(turn))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return facing


def skin_behind(obj):
    """True when rays at face height meet more skin from behind (+Y) than from the front (-Y)."""
    img = colour_texture(obj)
    if img is None:
        return False
    tex = Texels(obj, img)
    co = np.array([vv.co for vv in obj.data.vertices])
    z0, h = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    cx = (co[:, 0].max() + co[:, 0].min()) / 2
    count = {1: 0, -1: 0}
    for d in (1, -1):
        for zz in np.linspace(z0 + 0.6 * h, z0 + 0.85 * h, 10):
            for xx in np.linspace(cx - 0.05 * h, cx + 0.05 * h, 5):
                hs = tex.hits(Vector((xx, -3.0 * d * h, zz)), Vector((0, d, 0)), most=1)
                if hs and is_skin(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))):
                    count[d] += 1
    return count[-1] > count[1] + 3


def base_check(co):
    """A base or ground plate shows as a wide flat layer under the feet."""
    h = co[:, 2].max() - co[:, 2].min()
    low = co[co[:, 2] < co[:, 2].min() + 0.01 * h]
    w = (low[:, 0].max() - low[:, 0].min()) / h
    d = (low[:, 1].max() - low[:, 1].min()) / h
    return {"bottom_width": round(float(w), 3), "bottom_depth": round(float(d), 3), "looks_like_base": bool(w > 0.5 and d > 0.3)}


def colour_texture(obj):
    """The base colour image (Tripo also sends roughness-metal and normal maps: dropped, the toon shader paints light)."""
    m = obj.data.materials[0]
    img = None
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and any(l.to_socket.name == "Base Color" for l in n.outputs[0].links):
            img = n.image
    return img


def simple_material(obj, img, name):
    """One plain material with the colour texture (ToonMaterials turns it into the toon look with its texture)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 1.0
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    obj.data.materials.clear()
    obj.data.materials.append(m)


def reduce(obj, triangles):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    dec = obj.modifiers.new("Budget", "DECIMATE")
    dec.ratio = min(1.0, triangles / tris)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="Budget")
    for p in obj.data.polygons:
        p.use_smooth = True
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


# --- texture lookups (where the bare skin is) -------------------------------------------------------------------

class Texels:
    def __init__(self, obj, img):
        self.obj, self.img = obj, img
        self.w, self.h = img.size
        self.px = np.array(img.pixels[:]).reshape(self.h, self.w, 4)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        self.uv = bm.loops.layers.uv.active
        bm.faces.ensure_lookup_table()
        self.bm = bm
        self.tree = BVHTree.FromBMesh(bm)

    def uv_at(self, face_index, where):
        f = self.bm.faces[face_index]
        a, b, c = (l.vert.co for l in f.loops)
        ua, ub, uc = (l[self.uv].uv for l in f.loops)
        from mathutils.geometry import barycentric_transform
        p = barycentric_transform(where, a, b, c, Vector((ua.x, ua.y, 0)), Vector((ub.x, ub.y, 0)), Vector((uc.x, uc.y, 0)))
        return p.x, p.y

    def colour(self, u, v):
        x = min(self.w - 1, max(0, int(u * self.w)))
        y = min(self.h - 1, max(0, int(v * self.h)))  # Blender pixels start at the bottom row, like UV v
        return self.px[y, x, :3]

    def hits(self, start, direction, most=4):
        out, at = [], Vector(start)
        for _ in range(most):
            loc, _n, idx, dist = self.tree.ray_cast(at, direction)
            if loc is None:
                break
            out.append((loc, idx))
            at = loc + direction * 1e-4
        return out


def is_skin(c):
    """Warm light skin (as Tripo paints it): reddish, lighter than hair, not grey."""
    r, g, b = c
    return r > 0.55 and r > g > b and 0.12 < r - b < 0.55 and g > 0.35


# --- 3: joints ---------------------------------------------------------------------------------------------------

def measure(co, tree, arms_below=None):
    """Joints of a T-posed figure (height 1, feet at 0, facing -Y, its right at -X), by slicing the mesh. The arms
    are looked for below `arms_below` when given (a hat's brim is wider than them)."""
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    if arms_below is not None:  # (a hat's brim moved out of the arms' way for their measures: far off to the side)
        x = np.where(z > arms_below, x * 0.05, x)
    tip = np.abs(x).max()
    arm = np.abs(x) > 0.62 * tip
    arm_z = float(np.median(z[arm & (np.abs(x) < 0.85 * tip)]))
    sl = lambda x0, x1: (np.abs(x) >= x0) & (np.abs(x) < x1) & (np.abs(z - arm_z) < 0.2)
    thick = lambda m: (z[m].max() - z[m].min()) if m.any() else 0.0
    t_arm = np.median([thick(sl(a, a + 0.01)) for a in np.linspace(0.62 * tip, 0.8 * tip, 6)])
    # the shoulder: rays from the front just under the armpit, stepping outward; the torso ends where a ray misses
    # or lands well behind the chest (on hair hanging down the back, or nothing)
    shoulder_x = 0.25 * tip
    under = arm_z - 1.2 * t_arm
    front0 = None
    for a in np.arange(0.0, 0.6 * tip, 0.004):
        hit = [tree.ray_cast(Vector((sg * a, -2.0, under)), Vector((0, 1, 0)))[0] for sg in (1, -1)]
        ys = [h.y for h in hit if h is not None]
        if front0 is None and ys:
            front0 = min(ys)
        if len(ys) < 2 or max(ys) - front0 > 0.06:
            shoulder_x = max(0.08 * tip, a - 0.01)
            break
    # the wrist: where a sleeve ends (the slice thins sharply toward the tip), else a fifth of the arm from the tip
    wrist_x = tip - 0.2 * (tip - shoulder_x)
    prof = [(a, thick(sl(a, a + 0.008))) for a in np.arange(tip - 0.012, shoulder_x + 0.4 * (tip - shoulder_x), -0.004)]
    hand_t = np.median([t for a, t in prof[:3]]) if prof else t_arm
    for a, t in prof:
        if t > 1.7 * hand_t:
            wrist_x = a + 0.004
            break
    # the neck: the face's front comes furthest forward (nose, cheeks); below it, the front of the figure sinks in
    # most under the chin (above a collar or the chest): rays straight down the middle, from the front
    def front(zz):
        ys = [h.y for h in (tree.ray_cast(Vector((xx, -2.0, zz)), Vector((0, 1, 0)))[0] for xx in (-0.012, 0.0, 0.012)) if h is not None]
        return min(ys) if ys else None
    zs_ = np.arange(arm_z + 0.01, 0.95, 0.004)
    fr = [(zz, front(zz)) for zz in zs_]
    fr = [(zz, f) for zz, f in fr if f is not None]
    face_z = min((f, zz) for zz, f in fr if zz > arm_z + 0.06)[1]
    below = [(f, zz) for zz, f in fr if zz < face_z - 0.02]
    neck_z = float(max(below)[1]) if below else arm_z + 0.06
    # the hips: just above the crotch for trousers; for a robe, about 0.55 of the shoulders
    crotch = None
    for zz in np.arange(0.12, arm_z * 0.75, 0.005):
        m = (np.abs(z - zz) < 0.004) & (np.abs(x) < 0.012)
        if m.any():
            crotch = float(zz)
            break
    hip_z = max(0.52 * arm_z, (crotch + 0.04) if crotch and crotch < 0.62 * arm_z else 0.0)
    root = (np.abs(x) > 0.62 * tip) & (np.abs(x) < 0.7 * tip)
    end = np.abs(x) > 0.92 * tip
    root = (np.abs(x) > 0.72 * tip) & (np.abs(x) < 0.78 * tip)
    drop = math.degrees(math.atan2(float(z[root].max() - z[end].max()), 0.17 * tip))  # the arms' top line
    feet = z < 0.035
    foot_x = float(np.median(np.abs(x[feet])))
    toe_y = float(y[feet].min())
    return {"tip": float(tip), "arm_z": arm_z, "arm_thick": float(t_arm), "shoulder_x": float(shoulder_x), "wrist_x": float(wrist_x),
            "neck_z": neck_z, "hip_z": hip_z, "crotch": crotch, "foot_x": foot_x, "toe_y": toe_y,
            "top": float(z.max()), "arm_drop_deg": round(drop, 1)}


def fit_rig(rig, j, s):
    """Lays the shared skeleton's bones on the measured joints (`s`: model units per measured unit)."""
    V = lambda xx, yy, zz: Vector((xx * s, yy * s, zz * s))
    hip_x = j["foot_x"] * 0.85
    ank, knee_z = 0.06, (j["hip_z"] + 0.06) * 0.5
    chest_z = j["hip_z"] + 0.62 * (j["arm_z"] - j["hip_z"])
    bones = {"hips": (V(0, 0, j["hip_z"] - 0.02), V(0, 0, j["hip_z"] + 0.05)),
             "spine": (V(0, 0, j["hip_z"] + 0.05), V(0, 0, chest_z)),
             "chest": (V(0, 0, chest_z), V(0, 0, j["neck_z"])),
             "head": (V(0, 0, j["neck_z"]), V(0, 0, j["neck_z"] + 0.6 * (j["top"] - j["neck_z"])))}
    for sg, side in ((-1, "r"), (1, "l")):  # its right at -X
        sh, wr, tip = j["shoulder_x"], j["wrist_x"], j["tip"]
        el = sh + 0.5 * (wr - sh)
        az = j["arm_z"]
        bones.update({f"upperarm.{side}": (V(sg * sh, 0, az), V(sg * el, 0, az)),
                      f"lowerarm.{side}": (V(sg * el, 0, az), V(sg * wr, 0, az)),
                      f"wrist.{side}": (V(sg * wr, 0, az), V(sg * (wr + 0.3 * (tip - wr)), 0, az)),
                      f"hand.{side}": (V(sg * (wr + 0.3 * (tip - wr)), 0, az), V(sg * tip, 0, az)),
                      f"upperleg.{side}": (V(sg * hip_x, 0, j["hip_z"]), V(sg * j["foot_x"], -0.005, knee_z)),
                      f"lowerleg.{side}": (V(sg * j["foot_x"], -0.005, knee_z), V(sg * j["foot_x"], 0, ank)),
                      f"foot.{side}": (V(sg * j["foot_x"], 0, ank), V(sg * j["foot_x"], j["toe_y"] * 0.6, 0.02)),
                      f"toes.{side}": (V(sg * j["foot_x"], j["toe_y"] * 0.6, 0.02), V(sg * j["foot_x"], j["toe_y"], 0.02))})
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for name, (head, tail) in bones.items():
        eb[name].head, eb[name].tail = head, tail
        eb[name].roll = 0.0
    eb["root"].head, eb["root"].tail = Vector((0, 0, 0)), bones["hips"][0]
    for name in ("handslot.l", "handslot.r"):
        if name in eb:
            eb.remove(eb[name])
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in rig.data.bones:
        b.use_deform = b.name != "root"


# --- 4: the face ------------------------------------------------------------------------------------------------

def jaw_step(tex, near, s):
    """The chin's underside: going down the middle from the front, where the surface steps back from the face to
    the neck (the first step of more than 2.5% of the height, from just above `near` to 6.5% below it: the jaw's curve
    is a few percent above the chin). None if there is none (a beard)."""
    zs = np.arange(near + 0.03 * s, near - 0.065 * s, -0.005 * s)
    ys = []
    for zz in zs:
        hit = tex.tree.ray_cast(Vector((0.0, -3.0 * s, zz)), Vector((0, 1, 0)))[0]
        ys.append(hit.y if hit is not None else 9.0 * s)
    for i in range(len(ys) - 1):
        if ys[i + 1] - ys[i] > 0.025 * s:
            return float(zs[i])
    return None


def face_region(tex, j, s, chin_at=None):
    """The bare skin of the face seen from the front (rays, coloured by the texture): its width, its chin and its
    centre (model units). The chin is the lowest row joined to the cheeks that is still most of their width (a bare
    neck below it is narrow, a collar or beard is not skin). Sets j["neck_z"] at the chin."""
    # the face's own skin colour: the first skin-coloured point straight down the middle from the top
    # the face's own skin colour: the most common skin-like colour straight down the middle (not the first: white
    # hair and straw hats pass for skin, but cover fewer rows than the face)
    start = (j.get("crown_at") or j["top"]) * s
    seen = []
    for zz in np.arange(start, j["arm_z"] * s, -0.005 * s):
        hs = tex.hits(Vector((0.0, -3.0 * s, zz)), Vector((0, 1, 0)), most=1)
        if hs:
            c = tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))
            if is_skin(c) and c[0] - c[1] > 0.1:
                seen.append(np.array(c))
    ref = max(seen, key=lambda c: sum(float(np.abs(o - c).max()) < 0.07 for o in seen)) if seen else None
    if ref is None:
        return None
    j["skin"] = [round(float(x), 3) for x in ref]
    near = lambda c: float(np.abs(c - ref).max()) < 0.07 and c[0] - c[1] > 0.12  # not cream cloth, not white hair
    rows = []
    xs_all = np.linspace(-0.22 * s, 0.22 * s, 67)
    mid = len(xs_all) // 2
    step = 0.006 * s
    for zz in np.arange((j["arm_z"] - 0.02) * s, j["top"] * s, step):
        ok = []
        for xx in xs_all:
            hs = tex.hits(Vector((xx, -3.0 * s, zz)), Vector((0, 1, 0)), most=1)
            ok.append(bool(hs) and near(tex.colour(*tex.uv_at(hs[0][1], hs[0][0]))))
        # the skin around the middle, bridging small gaps (a nose, a moustache, the bridge of glasses)
        idx = [i for i, o in enumerate(ok) if o]
        if not idx:
            continue
        runs, cur = [], [idx[0]]
        for i in idx[1:]:
            if i - cur[-1] <= 4:
                cur.append(i)
            else:
                runs.append(cur)
                cur = [i]
        runs.append(cur)
        run = min(runs, key=lambda r: 0 if r[0] <= mid <= r[-1] else min(abs(r[0] - mid), abs(r[-1] - mid)))
        if not (run[0] - 4 <= mid <= run[-1] + 4) or len(run) < 2:
            continue
        rows.append((float(zz), float(xs_all[run[0]]), float(xs_all[run[-1]])))
    rows = [r for r in rows if r[0] > j["arm_z"] * s]  # above the shoulders (a V-neck's skin is below them)
    if chin_at is not None:  # the chin given (CAST): the face is the skin from there up
        rows = [r for r in rows if r[0] >= chin_at * s - step]
    if not rows:
        return None
    # the face: the widest skin row (the cheeks) and the rows joined to it; the chin is where the skin narrows into
    # the neck (or stops at a collar or beard) going down from the cheeks
    widths = [r[2] - r[1] for r in rows]
    near = [i for i, r in enumerate(rows) if chin_at is None or r[0] <= (chin_at + 0.2) * s]
    ci = max(near or [0], key=lambda i: widths[i])
    width = widths[ci]
    lo = ci
    while lo > 0 and rows[lo - 1][0] > rows[lo][0] - 2.5 * step and widths[lo - 1] >= 0.6 * width:
        lo -= 1
    hi = ci
    while hi < len(rows) - 1 and rows[hi + 1][0] < rows[hi][0] + 2.5 * step:
        hi += 1
    if chin_at is not None:
        lo = 0
    face = [r for r in rows[lo:hi + 1] if r[2] - r[1] >= 0.5 * width]
    chin = rows[lo][0] if chin_at is None else chin_at * s
    if not j.get("beard"):  # the skin narrows at the jaw's curve; the chin's underside is the step back to the neck
        chin = jaw_step(tex, chin, s) or chin
    j["neck_z"] = chin / s
    cx = float(np.median([(r[1] + r[2]) / 2 for r in face])) if face else 0.0
    return {"width": width, "chin": chin, "cx": cx, "top": max(r[0] for r in face) if face else chin + width}


FACE_CARD_WIDTH = 0.85  # of the head's widest
EYE_LINE = 0.27         # the eyes' height above the chin, in head heights (the owner, 7 Dec: "lower on the head, anime look")


def head_size(body, region, j, s, crown):
    """The head's height (chin to crown, a hat or bun left out: at most 1.3 x its width) and its width (the
    silhouette, hair included), model units; added to `region`."""
    co = np.array([vv.co for vv in body.data.vertices])
    chin = region["chin"]
    top = (crown if crown is not None else j["top"]) * s
    height = top - chin
    # the widest the head gets between a fifth and three fifths of the way up (temples, cheeks, hair at the sides),
    # within its own span (T-posed arms level with a short neck are not the head)
    upto = 0.45 if crown is not None else 0.6  # (under a hat's brim)
    band = co[(co[:, 2] > chin + 0.2 * height) & (co[:, 2] < chin + upto * height)
              & (np.abs(co[:, 0] - region["cx"]) < 0.62 * height)]
    width = float(np.ptp(band[:, 0])) if len(band) else region["width"]
    height = min(height, 1.3 * width)  # a bun, bow or topknot left out
    region["head_height"], region["head_width"] = float(height), float(width)
    return region


def lay_face(cid, body, rig, tex, region, size_k, lift_k, on_front=False):
    """The face card: a grid projected onto the face from the front, on the bare skin where a ray meets skin behind
    hair (a fringe stays in front of the brows), slightly in front of it; bound to the head bone."""
    # fitted to the head, not to the bare skin (bald scalps and ears made it too wide, hair over the cheeks too
    # narrow): the card is as wide as the head at eye level, the eyes (the card's middle) a little over a third of
    # the way up the head from the chin, as big low anime eyes sit; the mouth then lands just under them
    w = region["head_width"] * FACE_CARD_WIDTH * size_k
    cx, cz = region["cx"], region["chin"] + region["head_height"] * (EYE_LINE + lift_k)
    seg = 10
    mesh = bpy.data.meshes.new("Face")
    obj = bpy.data.objects.new("Face", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    grid = []
    depth = np.zeros((seg + 1, seg + 1))
    for jj in range(seg + 1):
        for ii in range(seg + 1):
            xx, zz = cx + (ii / seg - 0.5) * w, cz + (jj / seg - 0.5) * w
            hs = tex.hits(Vector((xx, -2.0, zz)), Vector((0, 1, 0)))
            pick = hs[0][0] if hs else None
            skin = next((loc for loc, idx in hs if is_skin(tex.colour(*tex.uv_at(idx, loc)))), None)
            # behind a fringe only (a skin hit deeper than a fringe is the inside of the head or the neck), and on
            # the first surface where CAST says so (Genzo's modelled glasses)
            if skin is not None and pick is not None and skin.y - pick.y < 0.12 * w and not on_front:
                pick = skin
            depth[jj, ii] = pick.y if pick is not None else np.nan
    # below the chin a ray meets the chest, far behind the face: those rows keep the chin row's depth, so smoothing
    # never pulls the mouth behind the chin
    chin_row = int(np.clip(np.ceil((region["chin"] - (cz - w / 2)) / w * seg), 0, seg))
    for jj in range(chin_row):
        depth[jj] = depth[chin_row]
    fill = np.nanmax(depth) if np.isfinite(depth).any() else 0.0
    depth = np.where(np.isfinite(depth), depth, fill)
    for _ in range(2):  # soften the steps where the card goes from skin onto a fringe
        d = depth.copy()
        d[1:-1, 1:-1] = (depth[1:-1, 1:-1] * 4 + depth[:-2, 1:-1] + depth[2:, 1:-1] + depth[1:-1, :-2] + depth[1:-1, 2:]) / 8
        depth = d
    gap = 0.006 * w / 0.3
    for jj in range(seg + 1):
        row = []
        for ii in range(seg + 1):
            xx, zz = cx + (ii / seg - 0.5) * w, cz + (jj / seg - 0.5) * w
            row.append((bm.verts.new((xx, depth[jj, ii] - gap, zz)), (ii / seg, jj / seg)))
        grid.append(row)
    for jj in range(seg):
        for ii in range(seg):
            quad = [grid[jj][ii], grid[jj][ii + 1], grid[jj + 1][ii + 1], grid[jj + 1][ii]]
            f = bm.faces.new([q[0] for q in quad])
            f.smooth = True
            for loop, q in zip(f.loops, quad):
                loop[uvl].uv = q[1]
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(face_material(cid))
    obj.parent = rig
    obj.vertex_groups.new(name="head").add(range(len(mesh.vertices)), 1.0, "REPLACE")
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    return obj, {"width_m": w, "centre": [cx, cz]}


def face_material(cid):
    """"FaceLayers__<atlas>": the layered painted face (ToonMaterials -> face_layers.gdshader), embedded in the model."""
    atlas = FACE_ATLAS.format(id=cid)
    m = bpy.data.materials.new("FaceLayers__" + atlas)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.abspath(FACE_PNG.format(id=cid)))
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def flatten_face(body, tex, region, path, mode="face"):
    """Paints the face's skin colour over painted eyes, brows and mouth (the faces in an ellipse over the middle of
    the face, filled in texture space), so only the layered face shows; saves the texture to `path`."""
    w = region["width"]
    cx, cz = region["cx"], region["chin"] + 0.5 * w
    rx, rz = 0.42 * w, 0.4 * w
    if mode == "eyes":  # only the band of the eyes and brows (a painted beard or moustache stays)
        cz, rx, rz = region["chin"] + 0.62 * w, 0.46 * w, 0.2 * w
    elif mode == "cheeks":  # the cheeks and the lower face, under the eyes (no fringe comes this low)
        hh = region["head_height"]
        cz, rx, rz = region["chin"] + 0.12 * hh, 0.48 * region["head_width"], 0.17 * hh
    elif mode == "skin":  # the whole head, front and sides: only texels close to the skin colour (dust, grain)
        hh = region["head_height"]
        cz, rx, rz = region["chin"] + 0.45 * hh, 0.62 * region["head_width"], 0.62 * hh
    hs = tex.hits(Vector((cx + 0.3 * rx, -9.0, region["chin"] + 0.25 * w)), Vector((0, 1, 0)), most=1)
    skin = tex.colour(*tex.uv_at(hs[0][1], hs[0][0])) if hs else np.array([0.95, 0.8, 0.7])
    px = tex.px.copy()
    picks = []  # (a view into px, the texels to paint)
    for f in tex.bm.faces:
        c = f.calc_center_median()
        if ((c.x - cx) / rx) ** 2 + ((c.z - cz) / rz) ** 2 > 1.0 or f.normal.y > (0.5 if mode == "skin" else -0.2):
            continue
        uv = np.array([(l[tex.uv].uv.x * tex.w, l[tex.uv].uv.y * tex.h) for l in f.loops])
        x0, y0 = np.floor(uv.min(0)).astype(int) - 1
        x1, y1 = np.ceil(uv.max(0)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, tex.w - 1), min(y1, tex.h - 1)
        if x1 < x0 or y1 < y0:
            continue
        gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1] + 0.5
        (ax, ay), (bx, by), (qx, qy) = uv
        den = (by - qy) * (ax - qx) + (qx - bx) * (ay - qy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - qy) * (gx - qx) + (qx - bx) * (gy - qy)) / den
        l2 = ((qy - ay) * (gx - qx) + (ax - qx) * (gy - qy)) / den
        inside = (l1 > -0.08) & (l2 > -0.08) & (1 - l1 - l2 > -0.08)  # a texel of margin: no seams of old paint
        sub = px[y0:y1 + 1, x0:x1 + 1]
        if mode == "eyes":  # only the painted lines (dark), never hair, brows or a beard (light)
            inside &= sub[..., :3].mean(-1) < 0.42
        elif mode == "cheeks":  # only warm skin-like shades (blotches the repaint grouped with brown cloth, painted
            # lines): never dark hair, a white or grey beard, or red hair
            r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
            inside &= (r > g) & (g > b) & (r - b > 0.1) & (sub[..., :3].mean(-1) > 0.35) & (g > 0.3)
        if mode == "skin":  # within a step of the face's skin (no hair, lips or cloth is this close)
            inside &= np.abs(sub[..., :3] - np.asarray(region["skin_flat"])).max(-1) < 0.16
        picks.append((sub, inside))
    if mode == "cheeks" and picks:  # the skin: the commonest of those shades (most of a cheek is clean skin)
        cols = np.concatenate([sub[inside, :3] for sub, inside in picks])
        if len(cols):
            keys, counts = np.unique(np.round(cols / 0.03).astype(int), axis=0, return_counts=True)
            best = keys[np.argmax(counts)]
            skin = cols[np.all(np.round(cols / 0.03).astype(int) == best, axis=1)].mean(0)
    for sub, inside in picks:
        sub[inside, :3] = skin
    region["skin_flat"] = [float(v) for v in skin]
    img = bpy.data.images.new("flat", tex.w, tex.h, alpha=True)
    img.pixels = px.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def use_action(rig, name):
    ad = rig.animation_data
    act = bpy.data.actions[name]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    return act


def fcurves(act):
    """An action's F-curves (Blender 5 keeps them in layers, strips and channel bags)."""
    if hasattr(act, "layers") and len(act.layers):
        out = []
        for layer in act.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out.extend(bag.fcurves)
        return out
    return list(act.fcurves)


def tune_actions(body, rig):
    """The sitting poses lowered or raised until the lowest point touches the ground (Hibi Town's seat drop is in its
    own pixels; these legs are other lengths)."""
    out = {}
    for name in ("sit", "sit_ground"):
        act = use_action(rig, name)
        bpy.context.scene.frame_set(0)
        dg = bpy.context.evaluated_depsgraph_get()
        low = min(vv.co.z for vv in body.evaluated_get(dg).data.vertices)
        for fc in fcurves(act):
            if fc.data_path == 'pose.bones["hips"].location' and fc.array_index == 1:
                for kp in fc.keyframe_points:
                    kp.co.y -= low
                    kp.handle_left.y -= low
                    kp.handle_right.y -= low
        out[name] = round(-low, 4)
    rig.animation_data.action = None
    return out


def pose_pictures(body, rig, cid, h):
    """The model in each test pose, from three-quarters front, untextured light grey with its texture: a strip."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 300, 400
    cd = bpy.data.cameras.new("pcam")
    cd.type = "ORTHO"
    cd.ortho_scale = h * 1.25
    cam = bpy.data.objects.new("pcam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    d = Vector((0.55, -0.83, 0.12)).normalized()
    cam.location = Vector((0, 0, h * 0.5)) + d * 3 * h
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    shots = [("rest", None, 0), ("idle", "idle", 0), ("walk", "walk", 0), ("walk", "walk", 3), ("sit", "sit", 0),
             ("wave", "wave", 0), ("look", "look", 0), ("buy", "buy", 7)]
    paths = []
    for n, (label, act, frame) in enumerate(shots):
        if act:
            use_action(rig, act)
        else:
            rig.animation_data.action = None
            for pb in rig.pose.bones:
                pb.rotation_quaternion = (1, 0, 0, 0)
                pb.location = (0, 0, 0)
        sc.frame_set(frame)
        p = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_pose_{n}_{label}.png"))
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    sc.frame_set(0)
    bpy.data.objects.remove(cam, do_unlink=True)
    return paths


# --- the walk -----------------------------------------------------------------------------------------------

WALK_CYCLE = 24      # frames (24 fps) for two steps: 1.0 s (animation.md: walk cycles 0.8-1.0 s)
WALK_KEY_EVERY = 2   # a key every other frame, straight between them (the planted foot stays still)
STANCE = 0.6         # the share of the cycle a foot is on the ground (both feet down at each change)


def smooth(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


# The women's arms (the owner, 7 Dec: "female character arms need to look more gentle, not like male"): a small swing
# close to the body, the elbows softly bent with the hands in toward the front of the thighs, the shoulders turning
# less. (swing, elbow bend at rest, extra bend coming forward, upper arm out, forearm out, shoulder turn share)
ARMS_MALE = (24.0, 22.0, 28.0, 0.2, 0.12, 1.0)
ARMS_FEMALE = (10.0, 26.0, 30.0, 0.04, -0.1, 0.55)


def natural_walk(rig, female=False):
    """A walk worked out frame by frame from the character's own legs and arms (the owner, 6 Dec: "the walking still
    does not look natural"): each planted foot rolls from heel to toe and slides back under the body at an even pace
    (so it never slips on the ground), then swings through in a low arc with the knee bent (two-bone IK on the leg's
    own lengths); the hips dip at each footfall and rise over the standing leg, sway over it and turn with the
    forward leg, the shoulders turn against them, the head keeps looking ahead; the arms swing against the legs,
    the elbows bending more as the arm comes forward. Replaces Hibi Town's four-drawing walk."""
    from mathutils import Matrix
    ad = rig.animation_data
    for t in list(ad.nla_tracks):
        if t.name == "walk":
            ad.nla_tracks.remove(t)
    if "walk" in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions["walk"])
    bones = rig.data.bones
    hip_h = bones["upperleg.r"].head_local.z
    L = hip_h - bones["foot.r"].head_local.z          # the leg, hip to ankle
    stride = 1.4 * L                                   # the body's travel per cycle (two steps)
    reach = STANCE * stride / 2                        # a planted foot goes from +reach (front) to -reach (back)
    lift, bob, sway, turn = 0.12 * L, 0.035 * L, 0.025 * L, math.radians(7)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    act = hb._new_action(rig, "walk")
    fwd = Vector((0, -1, 0))
    arm_swing, arm_bend, arm_fwd_bend, arm_out, fore_out, shoulder_k = ARMS_FEMALE if female else ARMS_MALE
    for frame in range(0, WALK_CYCLE + 1, WALK_KEY_EVERY):
        t = (frame % WALK_CYCLE) / WALK_CYCLE          # 0: the right heel comes down in front
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        bpy.context.view_layer.update()
        # the body: lowest just after each footfall, highest over the standing leg; over the standing foot; turning
        up = -0.04 * L - bob * 0.5 * (1 + math.cos(4 * math.pi * (t - 0.05)))
        side = -sway * math.cos(2 * math.pi * (t - 0.3))   # toward -X (its right) while the right foot stands
        yaw = turn * math.cos(2 * math.pi * t)             # the right hip forward with the right foot
        hips = rig.pose.bones["hips"]
        hips.location = (side, up, 0.0)                    # (hips: local X = X, Y = up, Z = forward)
        hips.rotation_quaternion = Matrix.Rotation(yaw, 4, "Y").to_quaternion()
        for name, k in (("spine", -0.8 * shoulder_k), ("chest", -0.9 * shoulder_k), ("head", 0.7 + 0.2 * (1 - shoulder_k))):
            rig.pose.bones[name].rotation_quaternion = Matrix.Rotation(yaw * k, 4, "Y").to_quaternion()
        bpy.context.view_layer.update()
        for side_name, sg, phase in (("r", -1, 0.0), ("l", 1, 0.5)):
            p = (t - phase) % 1.0
            ankle0 = bones[f"foot.{side_name}"].head_local.copy()
            toe0 = bones[f"foot.{side_name}"].tail_local - ankle0
            if p < STANCE:                                 # planted: back at an even pace; heel strike, flat, push off
                y = reach - 2 * reach * p / STANCE
                h = 0.0
                pitch = math.radians(14) * (1 - smooth(p / 0.12)) - math.radians(32) * smooth((p - 0.42) / (STANCE - 0.42))
            else:                                          # swinging through in a low arc
                q = (p - STANCE) / (1 - STANCE)
                y = -reach + 2 * reach * smooth(q)
                h = lift * math.sin(math.pi * min(1.0, q / 0.85)) ** 1.2
                pitch = -math.radians(32) * (1 - smooth(q / 0.5)) + math.radians(10) * smooth((q - 0.5) / 0.5)
            raise_heel = toe0.length * math.sin(-pitch) * 0.85 if pitch < 0 else 0.0
            ankle = Vector((ankle0.x * STANCE_NARROW[0], ankle0.y - y, ankle0.z + h + raise_heel))
            hip = rig.pose.bones[f"upperleg.{side_name}"].head.copy()
            a, b = bones[f"upperleg.{side_name}"].length, bones[f"lowerleg.{side_name}"].length
            d_vec = ankle - hip
            d = min(d_vec.length, (a + b) * 0.999)
            along = d_vec.normalized()
            x = (a * a - b * b + d * d) / (2 * d)
            perp = (fwd - along * fwd.dot(along)).normalized()   # the knee bends forward
            knee = hip + along * x + perp * math.sqrt(max(a * a - x * x, 0.0))
            ankle = hip + along * d
            hb._aim(rig, f"upperleg.{side_name}", knee)
            hb._aim(rig, f"lowerleg.{side_name}", ankle)
            foot = rig.pose.bones[f"foot.{side_name}"]
            hb._aim(rig, f"foot.{side_name}", foot.head + Matrix.Rotation(-pitch, 3, "X") @ toe0)
            toes = rig.pose.bones[f"toes.{side_name}"]
            hb._aim(rig, f"toes.{side_name}", toes.head + Vector((0, -1, -0.05)) * toes.length)  # flat on the ground
            # the arm on this side swings against this leg: back while this foot is in front
            swing = -math.radians(arm_swing) * math.cos(2 * math.pi * p)
            bend = math.radians(arm_bend) + math.radians(arm_fwd_bend) * max(0.0, math.sin(swing))
            out = Vector((sg, 0, 0))
            sh = rig.pose.bones[f"upperarm.{side_name}"]
            ua, fa = sh.length, rig.pose.bones[f"lowerarm.{side_name}"].length
            up_dir = (Vector((0, 0, -math.cos(swing))) + fwd * math.sin(swing) + out * arm_out).normalized()
            elbow = sh.head + up_dir * ua
            hb._aim(rig, f"upperarm.{side_name}", elbow)
            fore = (Vector((0, 0, -math.cos(swing + bend))) + fwd * math.sin(swing + bend) + out * fore_out).normalized()
            hb._aim(rig, f"lowerarm.{side_name}", rig.pose.bones[f"lowerarm.{side_name}"].head + fore * fa)
        hb._key_all(rig, frame)
    for fc in fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    hb._to_track(rig, act)
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return stride / (WALK_CYCLE / 24.0)


# --- 5: checks --------------------------------------------------------------------------------------------------

def stretch(body, rig, rest):
    """How far edges stretch or squash in the current pose (deformed length / rest length)."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg).data
    now = np.array([vv.co for vv in ev.vertices])
    e = np.array([ed.vertices for ed in body.data.edges])
    r = np.linalg.norm(rest[e[:, 0]] - rest[e[:, 1]], axis=1)
    d = np.linalg.norm(now[e[:, 0]] - now[e[:, 1]], axis=1)
    ratio = d / np.maximum(r, 1e-6)
    return ratio, e, now


def region_of(body, vi):
    groups = body.vertex_groups
    best = max(body.data.vertices[vi].groups, key=lambda g: g.weight, default=None)
    return groups[best.group].name if best else "?"


def checks(body, rig, scale_to_world):
    rest = np.array([vv.co for vv in body.data.vertices])
    out = {}
    ad = rig.animation_data
    tracks = {t.name: t for t in ad.nla_tracks}
    for name, frames in (("idle", (0, 24)), ("walk", (0, 4, 8, 12, 16, 20)), ("sit", (0,)), ("wave", (0, 7)),
                         ("look", (0, 22)), ("buy", (0, 7))):
        act = bpy.data.actions[name]
        ad.action = act
        if hasattr(ad, "action_slot") and len(act.slots):
            ad.action_slot = act.slots[0]
        worst = []
        lows = []
        for f in frames:
            bpy.context.scene.frame_set(f)
            ratio, e, now = stretch(body, rig, rest)
            i = int(np.argmax(np.abs(np.log(ratio))))
            worst.append((float(ratio[i]), region_of(body, int(e[i][0]))))
            lows.append(float(now[:, 2].min()))
            out.setdefault("_ratios", {}).setdefault(name, []).append(ratio)
        allr = np.concatenate(out["_ratios"].pop(name))
        out[name] = {"stretch_p99": round(float(np.percentile(allr, 99)), 3), "squash_p1": round(float(np.percentile(allr, 1)), 3),
                     "worst": [round(worst[int(np.argmax([abs(math.log(w[0])) for w in worst]))][0], 2),
                               worst[int(np.argmax([abs(math.log(w[0])) for w in worst]))][1]],
                     "lowest_point_m": round(min(lows) * scale_to_world, 4)}
    out.pop("_ratios", None)
    # the walk's feet: each foot's lowest vertex, frame by frame, to find the planted foot's backward speed
    act = bpy.data.actions["walk"]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    feet = {s: [i for i, vv in enumerate(body.data.vertices) if any(body.vertex_groups[g.group].name in (f"foot.{s}", f"toes.{s}") and g.weight > 0.5 for g in vv.groups)] for s in "lr"}
    track = {s: [] for s in "lr"}
    for f in range(0, WALK_CYCLE + 1):
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        ev = body.evaluated_get(dg).data
        for s in "lr":
            pts = np.array([ev.vertices[i].co for i in feet[s]]) if feet[s] else np.zeros((1, 3))
            track[s].append((float(pts[:, 1].mean()), float(pts[:, 2].min())))
    out["walk_track"] = {side: [(round(a * scale_to_world, 4), round(b * scale_to_world, 4)) for a, b in track[side]] for side in "lr"}
    speeds, slips, sinks = [], [], []
    for side in "lr":
        ys = np.array([t[0] for t in track[side]])
        zs = np.array([t[1] for t in track[side]])
        step = np.diff(ys) * 24.0  # model units per second, frame to frame (+Y = backward: the figure faces -Y)
        back = step[step > 0]      # the planted half: the foot moving back under the body
        if len(back) >= 2:
            speeds.append(float((ys.max() - ys.min()) / (len(back) / 24.0)))
            slips.append(float(back.max() - back.min()))
        sinks.append(float(zs.min()))
    speed = float(np.mean(speeds)) if speeds else 0.0
    out["walk_feet"] = {"speed_m_s": round(speed * scale_to_world, 3),
                        "slip_m_s": round(max(slips) * scale_to_world, 3) if slips else None,
                        "lift_m": round(max(max(t[1] for t in track[side]) - min(t[1] for t in track[side]) for side in "lr") * scale_to_world, 4),
                        "lowest_m": round(min(sinks) * scale_to_world, 4)}
    # the seat: the hips' height in the sitting pose
    act = bpy.data.actions["sit"]
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]
    bpy.context.scene.frame_set(0)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg).data
    now = np.array([vv.co for vv in ev.vertices])
    hips = rig.pose.bones["hips"].head  # the seat: the lowest skin around the hips (within the hips' reach)
    near = np.linalg.norm(now[:, :2] - np.array([hips.x, hips.y]), axis=1) < 0.25 * (hb.HIP_UP * U)
    band = near & (now[:, 2] < hips.z + 0.1) & (now[:, 2] > hips.z - 0.6 * hb.HIP_UP * U)
    out["seat_m"] = round(float(now[band, 2].min()) * scale_to_world, 3) if band.any() else None
    out["sit_hips_m"] = round(float(hips.z) * scale_to_world, 3)
    ad.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.context.scene.frame_set(0)
    return out


def overlay(body, rig, cid, j, s):
    """A front and a side picture of the model with its fitted bones drawn over it (docs/screenshots/cast_test)."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 520, 620
    rig.show_in_front = True
    rig.data.display_type = "STICK"
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    h = j["top"] * s
    cd.ortho_scale = h * 1.15
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    paths = []
    # workbench does not draw armatures: draw the bones as thin cylinders for the picture
    marks = []
    for b in rig.data.bones:
        if not b.use_deform:
            continue
        a, c = b.head_local, b.tail_local
        bpy.ops.mesh.primitive_cylinder_add(radius=0.006 * h, depth=(c - a).length, location=(a + c) / 2)
        cyl = bpy.context.active_object
        cyl.rotation_euler = (c - a).to_track_quat("Z", "Y").to_euler()
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.012 * h, location=a)
        marks += [cyl, bpy.context.active_object]
    m = bpy.data.materials.new("bone")
    m.diffuse_color = (0.1, 1.0, 0.3, 1)
    for o in marks:
        o.data.materials.append(m)
        o.show_in_front = True
    sc.display.shading.color_type = "MATERIAL"
    body_mat = body.data.materials[0]
    body.data.materials[0].diffuse_color = (0.9, 0.9, 0.9, 1)
    sc.display.shading.show_xray = True
    sc.display.shading.xray_alpha = 0.55
    for name, d in (("front", Vector((0, -1, 0))), ("side", Vector((1, 0, 0)))):
        cam.location = Vector((0, 0, h / 2)) + d * 3 * h
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        p = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_bones_{name}.png"))
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    sc.display.shading.show_xray = False
    for o in marks:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    return paths


# --- the whole run ----------------------------------------------------------------------------------------------

ARM_BONES = ("upperarm", "lowerarm", "wrist", "hand")


def head_owns_above_chin(body, chin, j, s):
    """Everything above the chin (hair, a hat's brim) follows the head only, rigidly: bone heat gives a wide hat brim
    to the arms, and it folds over the face when they move (Kaito, 7 Dec). The arms themselves are left alone where
    the chin is lower than the top of the sleeves (a big-headed child: the sleeves' tops followed the head and stayed
    up as fins when the arms came down, the owner, 7 Dec: "take all the hand"): out past the shoulders and no higher
    than the arm's top, a vertex is the arm's. Returns how many vertices changed."""
    head = body.vertex_groups.get("head")
    arm_top = (j["arm_z"] + max(0.75 * j.get("arm_thick", 0.06), 0.075)) * s  # (a wide sleeve is thicker than the hand)
    shoulder = j["shoulder_x"] * s
    changed = 0
    for vv in body.data.vertices:
        if vv.co.z <= chin or head is None:
            continue
        if abs(vv.co.x) > shoulder and vv.co.z < arm_top:
            continue
        others = [g.group for g in vv.groups if g.group != head.index and g.weight > 0.0]
        for gi in others:
            body.vertex_groups[gi].remove([vv.index])
        head.add([vv.index], 1.0, "REPLACE")
        changed += 1
    return changed


def heads_tall(j, crown=None):
    """Heads tall to the crown (a hat or topknot left out when CAST gives the crown): the height without the hat over
    the head's height from the chin."""
    top = crown if crown is not None else j["top"]
    return round(top / max(1e-6, top - j["neck_z"]), 2)


def head_correction(j, crown, heads):
    """The head bone's scale (within HEAD_LIMIT) that brings the head to the class's heads tall: the head (chin to
    crown, H) scaled by k gives (chin + H k) / (H k) = heads, so k = chin / ((heads - 1) H)."""
    head = (crown if crown is not None else j["top"]) - j["neck_z"]
    want = j["neck_z"] / ((heads - 1.0) * head)
    return float(np.clip(want, 1.0 - HEAD_LIMIT, 1.0 + HEAD_LIMIT)), float(want)


def scale_head(rig, k):
    """Keys the head bone's scale in every animation (the head, its hair and the face card scale from the neck)."""
    pb = rig.pose.bones["head"]
    for act in list(bpy.data.actions):
        use_action(rig, act.name)
        start = int(act.frame_range[0])
        pb.scale = (k, k, k)
        pb.keyframe_insert("scale", frame=start)
        for fc in fcurves(act):
            if fc.data_path == 'pose.bones["head"].scale':
                for kp in fc.keyframe_points:
                    kp.co.y = k
                    kp.interpolation = "CONSTANT"
    rig.animation_data.action = None
    pb.scale = (k, k, k)


def repaint(img, path, colours=20, keep=0.3):
    """The generated texture repainted as flat fills (asset-pipeline 5.3 step 7): its colours grouped into a few flat
    ones (k-means), each nudged into the art bible's palette (no pure white or black, no full saturation), with a
    little of the original left in (`keep`) so it still looks hand-painted; Tripo's soft baked shading goes."""
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    rgb = px[..., :3].reshape(-1, 3)
    rnd = np.random.default_rng(7)
    sample = rgb[rnd.choice(len(rgb), 40000, replace=False)]
    centres = sample[rnd.choice(len(sample), colours, replace=False)]
    for _ in range(14):
        lab = np.argmin(((sample[:, None, :] - centres[None]) ** 2).sum(-1), 1)
        for c in range(colours):
            if (lab == c).any():
                centres[c] = sample[lab == c].mean(0)
    out = centres.copy()
    for c, col in enumerate(centres):
        hi, lo = col.max(), col.min()
        sat = (hi - lo) / max(hi, 1e-6)
        if sat > 0.75:  # never fully saturated
            grey = col.mean()
            col = grey + (col - grey) * (0.75 / sat)
        if hi > 0.94 and sat < 0.1:  # cream, not white
            col = np.array([0.96, 0.93, 0.86], dtype=np.float32)
        elif hi < 0.1:  # deep warm brown or navy, not black
            col = np.array([0.12, 0.13, 0.2] if col[2] > col[0] else [0.17, 0.11, 0.1], dtype=np.float32)
        out[c] = col
    lab = np.empty(len(rgb), dtype=np.int32)
    for i in range(0, len(rgb), 262144):
        part = rgb[i:i + 262144]
        lab[i:i + 262144] = np.argmin(((part[:, None, :] - centres[None]) ** 2).sum(-1), 1)
    flat = out[lab] + keep * (rgb - centres[lab])
    px[..., :3] = np.clip(flat, 0, 1).reshape(h, w, 3)
    new = bpy.data.images.new("repainted", w, h, alpha=True)
    new.pixels = px.ravel()
    new.filepath_raw = path
    new.file_format = "PNG"
    new.save()
    return bpy.data.images.load(path), [[round(float(v), 3) for v in col] for col in out]


def write_character_data(cid, cfg, rep):
    """data/characters/<id>.tres: the character for the game (CastCharacterData)."""
    os.makedirs(os.path.dirname(CHARACTER_DATA.format(id=cid)), exist_ok=True)
    esc = lambda t: t.replace("\\", "\\\\").replace('"', '\\"')
    painted = not cfg.get("no_face")
    face_ext = f'[ext_resource type="Texture2D" path="res://{FACE_PNG.format(id=cid)}" id="3_face"]\n' if painted else ""
    face_line = 'face_atlas = ExtResource("3_face")\n' if painted else "keeps_model_face = true\n"
    text = f'''[gd_resource type="Resource" script_class="CastCharacterData" load_steps={4 if painted else 3} format=3]

[ext_resource type="Script" path="res://src/world/characters/cast_character_data.gd" id="1_data"]
[ext_resource type="PackedScene" path="res://{OUT.format(id=cid)}" id="2_model"]
{face_ext}
[resource]
script = ExtResource("1_data")
id = &"{cid}"
display_name = "{esc(cfg["name"])}"
role = "{esc(cfg["role"])}"
proportion_class = &"{cfg["class"]}"
height_m = {rep["height_m"]}
model = ExtResource("2_model")
{face_line}walk_speed_m_s = {rep["checks"]["walk_feet"]["speed_m_s"]}
seat_height_m = {rep["checks"]["seat_m"]}
head_scale = {round(rep["head"]["scale"], 3)}
'''
    with open(CHARACTER_DATA.format(id=cid), "w", encoding="utf-8") as f:
        f.write(text)


def build(cid):
    cfg = CAST[cid]
    rep = {"id": cid}
    os.makedirs(WORK.format(id=cid), exist_ok=True)
    body = load(cid, rep)
    img = colour_texture(body)
    co = np.array([vv.co for vv in body.data.vertices])
    co[:, 2] -= co[:, 2].min()
    hgt = co[:, 2].max()
    norm = co / hgt
    j = measure(norm, BVHTree.FromPolygons([Vector(c) for c in norm], [tuple(p.vertices) for p in body.data.polygons]),
                cfg.get("arms_below"))
    rep["raw"]["pose"] = pose_name(j)
    # normalise: hips where the shared skeleton's are (its poses are written for them), feet at 0, centred
    s = hb.HIP_UP * U / j["hip_z"]
    raw = np.array([vv.co for vv in body.data.vertices])
    centre = np.array([(raw[:, 0].max() + raw[:, 0].min()) / 2, (raw[:, 1].max() + raw[:, 1].min()) / 2, raw[:, 2].min()])
    for vv, c in zip(body.data.vertices, raw):
        vv.co = Vector((c - centre) / hgt * s)
    body.data.update()
    # texture: colour only, 1024 px, painted features off the face where needed
    img.scale(TEXTURE_SIZE, TEXTURE_SIZE)
    img.filepath_raw = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour.png"))
    img.file_format = "PNG"
    img.save()  # (a scaled packed image would export its old bytes, or none)
    img = bpy.data.images.load(img.filepath_raw)
    tex = Texels(body, img)
    j["crown_at"], j["beard"] = cfg.get("crown"), cfg.get("beard", False)
    region = face_region(tex, j, s, cfg.get("chin"))
    if region:
        head_size(body, region, j, s, cfg.get("crown"))
    rep["face_region"] = {key: round(val, 4) for key, val in region.items()} if region else None
    if region is None and cfg.get("chin"):
        j["neck_z"] = cfg["chin"]
    crown = cfg.get("crown")
    rep["raw"]["heads_tall"] = heads_tall(j, crown)
    rep["joints"] = {key: (round(val, 3) if isinstance(val, float) else val) for key, val in j.items()}
    # repaint in flat palette fills, then paint over what Tripo drew on the face
    path = os.path.abspath(os.path.join(WORK.format(id=cid), f"{cid}_colour_flat.png"))
    img, rep["palette"] = repaint(img, path)
    tex = Texels(body, img)
    if cfg["flatten"] and region:
        flatten_face(body, tex, region, path, cfg["flatten"])
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
    if region and not cfg.get("no_face"):  # the cheeks one even skin colour (the owner, 7 Dec: "something scratches
        # the cheeks and under them": brown blotches from the repaint and Tripo's painted lines)
        flatten_face(body, tex, region, path, "cheeks")
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
        # then the rest of the face and head skin one flat colour (the owner, 7 Dec: "the dust will be gone": the
        # repaint keeps 30% of Tripo's grain)
        flatten_face(body, tex, region, path, "skin")
        img = bpy.data.images.load(path)
        img.reload()
        tex = Texels(body, img)
    img.name = f"{cid}_colour"
    simple_material(body, img, f"Cast_{cid}__character")
    rep["triangles"] = reduce(body, cfg["triangles"])
    tex = Texels(body, img)
    body.name = body.data.name = "Body"
    # skeleton, weights, animations
    rig = hb.kaykit_rig()
    fit_rig(rig, j, s)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    rep["head_fixed_vertices"] = head_owns_above_chin(body, j["neck_z"] * s, j, s)
    rep["vertex_groups"] = len(body.vertex_groups)
    unweighted = sum(1 for vv in body.data.vertices if not any(g.weight > 0.01 for g in vv.groups))
    rep["unweighted_vertices"] = unweighted
    rep["bones"] = len([b for b in rig.data.bones if b.use_deform])
    face, finfo = (None, None)
    if region and not cfg.get("no_face"):
        face, finfo = lay_face(cid, body, rig, tex, region, *cfg["face"], on_front=cfg.get("face_on_front", False))
        rep["face_triangles"] = sum(len(p.vertices) - 2 for p in face.data.polygons)
    STANCE_NARROW[0] = cfg.get("narrow", 1.0)
    hb.hibi_actions(rig)
    rep["walk_planned_speed_units"] = round(natural_walk(rig, cfg.get("female", False)), 4)
    rep["female"] = cfg.get("female", False)
    rep["ground_fix_units"] = tune_actions(body, rig)
    # the head to its class's size (head bone, within +-15%), then the whole character to its class height
    heads, height = CLASSES[cfg["class"]]
    hk, want = head_correction(j, crown, heads)
    scale_head(rig, hk)
    top_after = j["neck_z"] + (j["top"] - j["neck_z"]) * hk  # (fractions of the raw height)
    crown_after = j["neck_z"] + ((crown if crown is not None else j["top"]) - j["neck_z"]) * hk
    rep["head"] = {"scale": round(hk, 3), "wanted": round(want, 3), "clamped": abs(want - hk) > 1e-3,
                   "heads_tall_after": round(crown_after / (crown_after - j["neck_z"]), 2), "class_heads": heads}
    rep["class"] = cfg["class"]
    rep["height_m"] = height  # its class height (the owner, 7 Dec), with any hat or topknot on top
    world = height / (crown_after * s)
    rep["height_with_hat_m"] = round(top_after * s * world, 3)
    rep["pose_pictures"] = pose_pictures(body, rig, cid, j["top"] * s)
    rep["checks"] = checks(body, rig, world)
    # the walking speed that keeps the planted foot still: the walk's own stride per cycle (the planted ankle moves
    # back at exactly this pace; the measured foot speed above also counts the heel-to-toe roll)
    rep["checks"]["walk_feet"]["speed_m_s"] = round(rep["walk_planned_speed_units"] * world, 3)
    rep["bone_pictures"] = overlay(body, rig, cid, j, s)
    rig.scale = (world, world, world)  # its height in the world (the poses' hip offsets scale with it)
    bpy.context.view_layer.update()
    out = os.path.abspath(OUT.format(id=cid))
    k.export(out)
    rep["glb"] = os.path.relpath(out)
    rep["texture"] = list(img.size)
    rep["face"] = {key: (round(val, 4) if isinstance(val, float) else [round(x, 4) for x in val]) for key, val in finfo.items()} if finfo else None
    rep["model_height_units"] = round(j["top"] * s, 4)
    rep["name"], rep["role"] = cfg["name"], cfg["role"]
    with open(os.path.join(DATA, cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    write_character_data(cid, cfg, rep)
    print("CAST", cid, json.dumps({"tris": rep["triangles"], "heads": rep["raw"]["heads_tall"], "head": rep["head"],
                                   "h": rep["height_m"], "walk": rep["checks"]["walk_feet"], "seat": rep["checks"]["seat_m"]}))


def pose_name(j):
    """From the arm span (hanging kimono sleeves fool the arms' angle): a T-pose spans most of the height."""
    span = 2 * j["tip"] / j["top"]
    return f"T-pose (arm span {span:.2f} of the height)" if span > 0.6 else (
        f"A-pose (arm span {span:.2f})" if span > 0.42 else f"arms down (span {span:.2f})")


def import_report(cid):
    """Step 1 only: what came out of Tripo (no cleanup, nothing exported)."""
    rep = {"id": cid}
    body = load(cid, rep)
    co = np.array([vv.co for vv in body.data.vertices])
    co[:, 2] -= co[:, 2].min()
    norm = co / co[:, 2].max()
    j = measure(norm, BVHTree.FromPolygons([Vector(c) for c in norm], [tuple(p.vertices) for p in body.data.polygons]),
                cfg.get("arms_below"))
    rep["raw"]["pose"] = pose_name(j)
    img = colour_texture(body)
    if img is not None:
        s = hb.HIP_UP * U / j["hip_z"]
        for vv, c in zip(body.data.vertices, norm):
            vv.co = Vector((c - np.array([(norm[:, 0].max() + norm[:, 0].min()) / 2, (norm[:, 1].max() + norm[:, 1].min()) / 2, 0])) * s)
        body.data.update()
        j["crown_at"], j["beard"] = CAST[cid].get("crown"), CAST[cid].get("beard", False)
        region = face_region(Texels(body, img), j, s, CAST[cid].get("chin"))
        rep["face_region_found"] = bool(region)
        if region is None and CAST[cid].get("chin"):
            j["neck_z"] = CAST[cid]["chin"]
    rep["raw"]["heads_tall"] = heads_tall(j, CAST[cid].get("crown"))
    rep["class"] = CAST[cid]["class"]
    rep["joints"] = {key: (round(val, 3) if isinstance(val, float) else val) for key, val in j.items()}
    os.makedirs(os.path.join(DATA, "import"), exist_ok=True)
    with open(os.path.join(DATA, "import", cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    r = rep["raw"]
    print("IMPORT", cid, json.dumps({"tris": r["triangles"], "h": r["height"], "heads": r["heads_tall"], "pose": r["pose"],
                                     "islands": r["islands"], "open": r["open_edges"], "base": r["base"]["looks_like_base"],
                                     "tex": r["textures"], "face": rep.get("face_region_found")}))


def main():
    os.makedirs(DATA, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1:]
    report = "--report" in args
    ids = [a for a in args if not a.startswith("--")] or list(CAST)
    for cid in ids:
        import_report(cid) if report else build(cid)


if __name__ == "__main__":
    main()
