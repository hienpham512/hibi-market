"""Re-rig one cast character from the owner's fixes in the Character Studio (D196).

  blender -b --factory-startup --python tools/blender/rerig_character.py -- <id>

Reads art_source/characters/<id>/rig_fix.json (written by the Character Studio's Rig tab):
  {"joints": {bone: [x, y, z]},           where each bone starts, in the model's own space (glTF, Y up, metres)
   "weights": "auto" | "keep",             auto: the skin weights made again from the new joints; keep: the old ones
   "owners": [{"bone": name, "at": [x, y, z], "radius": r}, ...],   painted spheres: the skin inside belongs to bone
   "hair_locks": true}                     hair hanging over the chest (a braid, long locks) follows the chest, not
                                           the arms: hair-coloured skin below the neck over the torso, fading into
                                           the head where it starts
and rebuilds assets/models/characters/<id>/char_<kind>_<id>.glb from the exported model itself (not the raw Tripo
model): the mesh, its texture, the face card and every animation are kept; only the joints move and the weights
change. Each bone keeps its own axes, so the clips (and the studio's animation fixes) mean the same turns. The model
before is saved to art_source/characters/<id>/work/<file>.before_rerig_<time>.glb first.
"""
import json
import os
import shutil
import sys
import time

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
KINDS = {"c": "customer", "s": "seller", "f": "farmer", "x": "special", "y": "spirit", "h": "helper", "a": "animal"}
SMOOTH_RINGS = 2  # (an owner sphere's edge blends over this many rings of neighbours)


def gltf_to_blender(p):
    return Vector((p[0], -p[2], p[1]))


def model_path(cid):
    folder = os.path.join(ROOT, "assets", "models", "characters", cid)
    for name in os.listdir(folder):
        if name.startswith("char_") and name.endswith(".glb"):
            return os.path.join(folder, name)
    return os.path.join(folder, f"char_{KINDS[cid[0]]}_{cid}.glb")


def is_face(obj):
    return any(s.material and "face" in s.material.name.lower() for s in obj.material_slots)


def move_joints(rig, joints):
    """Each named bone starts where the owner put it; its tail moves with it (same axes, same length)."""
    inv = rig.matrix_world.inverted()
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for b in eb:
        b.use_connect = False
    moves = {}
    for name, at in joints.items():
        if name in eb:
            moves[name] = inv @ gltf_to_blender(at) - eb[name].head
    for name, d in moves.items():
        eb[name].head += d
        eb[name].tail += d
    bpy.ops.object.mode_set(mode="OBJECT")
    return len(moves)


def weld_seams(body):
    """The exported model is split along its UV seams; welded again, bone heat sees one skin (split pieces got weights
    of their own and opened up when moving). UVs live on the face corners, so nothing is lost."""
    bm = bmesh.new()
    bm.from_mesh(body.data)
    before = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(body.data)
    bm.free()
    return before - len(body.data.vertices)


def auto_weights(rig, bodies):
    """The skin weights made again from the new joints (Blender's bone heat, as the cast pipeline does)."""
    deform = {b.name for b in rig.data.bones if b.use_deform}
    for body in bodies:
        print("WELDED", body.name, weld_seams(body))
        for g in list(body.vertex_groups):
            if g.name in deform:
                body.vertex_groups.remove(g)
        for m in list(body.modifiers):
            if m.type == "ARMATURE":
                body.modifiers.remove(m)
        mw = body.matrix_world.copy()
        body.parent = None
        body.matrix_world = mw
    bpy.ops.object.select_all(action="DESELECT")
    for body in bodies:
        body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")


def apply_owners(rig, bodies, owners):
    """The skin inside each painted sphere belongs wholly to its bone; a soft edge blends into its neighbours."""
    done = 0
    for o in owners:
        bone = o.get("bone", "")
        if bone not in rig.data.bones:
            continue
        centre = gltf_to_blender(o["at"])
        radius = float(o.get("radius", 0.03))
        for body in bodies:
            inv = body.matrix_world.inverted()
            local_c = inv @ centre
            scale = max(body.matrix_world.to_scale())
            r = radius / max(scale, 1e-6)
            group = body.vertex_groups.get(bone) or body.vertex_groups.new(name=bone)
            deform = {g.index for g in body.vertex_groups if g.name in rig.data.bones}
            for v in body.data.vertices:
                dist = (v.co - local_c).length
                if dist > r:
                    continue
                w = 1.0 if dist < r * 0.7 else 1.0 - (dist - r * 0.7) / (r * 0.3)
                for g in list(v.groups):
                    if g.group in deform and g.group != group.index:
                        body.vertex_groups[g.group].add([v.index], g.weight * (1.0 - w), "REPLACE")
                old = next((g.weight for g in v.groups if g.group == group.index), 0.0)
                group.add([v.index], old + (1.0 - old) * w, "REPLACE")
                done += 1
    return done


def vertex_colours(body):
    """Each vertex's colour in its texture (the mean over its corners)."""
    img = next((n.image for sl in body.material_slots if sl.material and sl.material.node_tree
                for n in sl.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image), None)
    if img is None:
        return {}
    w, h = img.size
    px = list(img.pixels[:])
    uv = body.data.uv_layers.active.data
    sums = {}
    for poly in body.data.polygons:
        for li, vi in zip(poly.loop_indices, poly.vertices):
            u, v = uv[li].uv
            i = (min(h - 1, max(0, int(v * h))) * w + min(w - 1, max(0, int(u * w)))) * 4
            c = sums.setdefault(vi, [0.0, 0.0, 0.0, 0])
            c[0] += px[i]; c[1] += px[i + 1]; c[2] += px[i + 2]; c[3] += 1
    return {vi: (c[0] / c[3], c[1] / c[3], c[2] / c[3]) for vi, c in sums.items()}


def hair_locks(rig, bodies):
    """Hair hanging over the chest follows the chest (the cast pipeline's hair_follows_chest, by colour: the hair's
    colour is read on the crown); within a few centimetres under the neck it fades into the head."""
    bones = rig.data.bones
    if not all(b in bones for b in ("head", "chest", "upperarm.l")):
        return 0
    m = rig.matrix_world
    neck = (m @ bones["head"].head_local).z
    shoulder = abs((m @ bones["upperarm.l"].head_local).x)
    fade = 0.05
    done = 0
    for body in bodies:
        col = vertex_colours(body)
        if not col:
            continue
        mw = body.matrix_world
        ws = {v.index: mw @ v.co for v in body.data.vertices}
        top = max(p.z for p in ws.values())
        crown = [col[i] for i, p in ws.items() if p.z > neck + (top - neck) * 0.75 and i in col]
        if not crown:
            continue
        hair = tuple(sorted(c[k] for c in crown)[len(crown) // 2] for k in range(3))
        head = body.vertex_groups.get("head") or body.vertex_groups.new(name="head")
        chest = body.vertex_groups.get("chest") or body.vertex_groups.new(name="chest")
        deform = {g.index for g in body.vertex_groups if g.name in bones}
        for v in body.data.vertices:
            p = ws[v.index]
            if p.z >= neck or abs(p.x) > shoulder * 1.7 or v.index not in col:
                continue
            c = col[v.index]
            if max(abs(c[k] - hair[k]) for k in range(3)) > 0.12:
                continue
            t = min(1.0, (neck - p.z) / fade)  # (0 at the neck: all head; 1 lower: all chest)
            for g in list(v.groups):
                if g.group in deform:
                    body.vertex_groups[g.group].remove([v.index])
            if t < 1.0:
                head.add([v.index], 1.0 - t, "REPLACE")
            chest.add([v.index], max(t, 0.0001), "REPLACE")
            done += 1
    return done


def normalise(rig, bodies):
    deform_names = {b.name for b in rig.data.bones if b.use_deform}
    for body in bodies:
        deform = {g.index for g in body.vertex_groups if g.name in deform_names}
        for v in body.data.vertices:
            gs = [g for g in v.groups if g.group in deform]
            total = sum(g.weight for g in gs)
            if total > 1e-6:
                for g in gs:
                    g.weight /= total


def rerig(cid):
    fix_path = os.path.join(ROOT, "art_source", "characters", cid, "rig_fix.json")
    with open(fix_path) as f:
        fix = json.load(f)
    path = model_path(cid)
    work = os.path.join(ROOT, "art_source", "characters", cid, "work")
    os.makedirs(work, exist_ok=True)
    backup = os.path.join(work, os.path.basename(path).replace(".glb", f".before_rerig_{time.strftime('%Y%m%d_%H%M%S')}.glb"))
    shutil.copy2(path, backup)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path, bone_heuristic="FORTUNE")  # (FORTUNE: each bone keeps its own axes)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    rig.data.pose_position = "REST"
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bodies = [o for o in meshes if not is_face(o) and len(o.data.vertices) > 50]
    moved = move_joints(rig, fix.get("joints", {}))
    if fix.get("weights", "auto") == "auto":
        auto_weights(rig, bodies)
    locks = hair_locks(rig, bodies) if fix.get("hair_locks") else 0
    owned = apply_owners(rig, bodies, fix.get("owners", []))
    normalise(rig, bodies)
    rig.data.pose_position = "POSE"
    k.export(path)
    print("RERIG", cid, json.dumps({"joints_moved": moved, "weights": fix.get("weights", "auto"), "owned_vertices": owned, "hair_lock_vertices": locks,
                                    "backup": os.path.relpath(backup, ROOT)}))


rerig(sys.argv[sys.argv.index("--") + 1])
