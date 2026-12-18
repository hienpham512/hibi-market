"""Re-rig one cast character from the owner's fixes in the Character Studio (D196).

  blender -b --factory-startup --python tools/blender/rerig_character.py -- <id>

Reads art_source/characters/<id>/rig_fix.json (written by the Character Studio's Rig tab):
  {"joints": {bone: [x, y, z]},           where each bone starts, in the model's own space (glTF, Y up, metres)
   "weights": "auto" | "keep",             auto: the skin weights made again from the new joints; keep: the old ones
   "owners": [{"bone": name, "at": [x, y, z], "radius": r}, ...],   painted spheres: the skin inside belongs to bone
   "face_card": {"scale": s, "up": m, "side": m},   the painted face card made `s` times as big and moved up and
                                           sideways (the model's own left +) by metres
                                           (laid on the head again, as far in front of it as before); used once:
                                           the file forgets it after the re-rig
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
KINDS = {"c": "customer", "s": "seller", "f": "farmer", "x": "special", "y": "spirit", "h": "helper", "a": "animal",
         "e": "event"}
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
    if "root" in rig.data.bones:  # (D574: the root stays on the ground: it moves nothing, or the legs lag behind it)
        rig.data.bones["root"].use_deform = False
    deform = {b.name for b in rig.data.bones if b.use_deform}
    for body in bodies:
        print("WELDED", body.name, weld_seams(body))
        for g in list(body.vertex_groups):
            if g.name in rig.data.bones:  # (every bone's old weights, the root's too: made again below)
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


def _seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length


def keep_body(rig, bodies, limbs=("arm", "leg")):
    """D1114 (the owner: "keep their fat body; check every character keeps its body original"): a point keeps its arm
    or leg weight only when it lies clearly nearer that limb's bones than the body's middle line (hips to neck); above
    the hip joint no point keeps leg weight. What comes off goes to the body bone at its height (hips, spine, chest),
    with a soft edge, so arms and legs move only themselves and a round belly or chest keeps its shape."""
    bones = rig.data.bones
    need = ("hips", "spine", "chest", "head", "upperarm.l", "upperleg.l")
    if any(n not in bones for n in need):
        return 0
    w = lambda name, end="head": rig.matrix_world @ (bones[name].head_local if end == "head" else bones[name].tail_local)
    hip_z, spine_z, chest_z, neck_z = (w(n).z for n in ("hips", "spine", "chest", "head"))
    axis = (Vector((0, 0, hip_z)), Vector((0, 0, neck_z)))
    chains = {}
    for side in ("l", "r"):
        arm = [n + "." + side for n in ("upperarm", "lowerarm", "wrist", "hand")]
        leg = [n + "." + side for n in ("upperleg", "lowerleg", "foot", "toes")]
        for kind, names in (("arm", arm), ("leg", leg)):
            names = [n for n in names if n in bones]
            pts = [w(n) for n in names] + [w(names[-1], "tail")]
            chains[(kind, side)] = (names, [(pts[i], pts[i + 1]) for i in range(len(pts) - 1)])
    upleg_z = w("upperleg.l").z
    scale = max(rig.matrix_world.to_scale())
    margin = 0.04 * (w("head").z / max(neck_z, 1e-6)) if neck_z > 0 else 0.04
    moved = 0
    for body in bodies:
        mw = body.matrix_world
        idx = {g.name: g.index for g in body.vertex_groups}
        for name in ("hips", "spine", "chest"):
            if name not in idx:
                idx[name] = body.vertex_groups.new(name=name).index
        for v in body.data.vertices:
            p = mw @ v.co
            d_body = _seg_dist(p, *axis)
            to = "hips" if p.z < spine_z else ("spine" if p.z < chest_z else "chest")
            taken = 0.0
            for (kind, side), (names, segs) in chains.items():
                if kind not in limbs:  # ("legs": wide sleeves hanging under the arms stay the arms')
                    continue
                gids = [idx[n] for n in names if n in idx]
                ws = [g for g in v.groups if g.group in gids and g.weight > 0.0]
                if not ws:
                    continue
                d_limb = min(_seg_dist(p, a, b) for a, b in segs)
                q = d_limb / max(d_body, 1e-6)
                keep = 1.0 if q < 0.55 else (0.0 if q > 0.85 else (0.85 - q) / 0.3)
                if kind == "leg":
                    above = p.z - upleg_z
                    keep = min(keep, 1.0 if above < -margin else (0.0 if above > margin else (margin - above) / (2 * margin)))
                if keep >= 0.999:
                    continue
                for g in ws:
                    cut = g.weight * (1.0 - keep)
                    body.vertex_groups[g.group].add([v.index], g.weight - cut, "REPLACE")
                    taken += cut
            if taken > 1e-4:
                old = next((g.weight for g in v.groups if g.group == idx[to]), 0.0)
                body.vertex_groups[idx[to]].add([v.index], old + taken, "REPLACE")
                moved += 1
    return moved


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


def head_above_neck(rig, bodies):
    """Everything above the neck across the head's width belongs to the head alone (the cast pipeline's
    head_owns_above_chin): bone heat shares a big chibi head's lower cheeks with the shoulders right under them, and
    the arms coming down from the T-pose dragged the face. A short fade under the neck joins it to the chest."""
    bones = rig.data.bones
    if "head" not in bones:
        return 0
    neck = (rig.matrix_world @ bones["head"].head_local).z
    fade = 0.02
    done = 0
    for body in bodies:
        mw = body.matrix_world
        head = body.vertex_groups.get("head") or body.vertex_groups.new(name="head")
        deform = {g.index for g in body.vertex_groups if g.name in bones}
        ws = {v.index: mw @ v.co for v in body.data.vertices}
        xs = sorted(abs(ws[v.index].x) for v in body.data.vertices if ws[v.index].z > neck + 0.05
                    and any(g.group == head.index and g.weight > 0.5 for g in v.groups))
        if not xs:
            continue
        half = xs[int(len(xs) * 0.97)] * 1.1  # (the head's half width: wings and raised arms lie further out)
        # only the head's own colours (its skin and its hair, read above the neck), never the clothes: a collar or a
        # sleeve top right under a wide head stays with the body
        col = vertex_colours(body)
        own = [col[i] for i, p in ws.items() if p.z > neck + 0.05 and i in col]
        palette = []
        for c in sorted(own, key=lambda c: sum(c)):
            if all(max(abs(c[k] - q[k]) for k in range(3)) > 0.1 for q in palette):
                palette.append(c)
        counts = [sum(1 for c in own if max(abs(c[k] - q[k]) for k in range(3)) <= 0.1) for q in palette]
        palette = [q for q, n in zip(palette, counts) if n >= len(own) * 0.06]  # (its main colours, not specks)
        for v in body.data.vertices:
            p = ws[v.index]
            if p.z <= neck - fade or abs(p.x) > half:
                continue
            c = col.get(v.index)
            if c is not None and palette and min(max(abs(c[k] - q[k]) for k in range(3)) for q in palette) > 0.12:
                continue  # (a clothes colour)
            t = min(1.0, (p.z - (neck - fade)) / fade)  # (1 above the neck: all head)
            others = [(g.group, g.weight) for g in v.groups if g.group in deform and g.group != head.index]
            old = next((g.weight for g in v.groups if g.group == head.index), 0.0)
            for gi, w in others:
                body.vertex_groups[gi].add([v.index], w * (1.0 - t), "REPLACE")
            head.add([v.index], old + (1.0 - old) * t, "REPLACE")
            done += 1
    return done


def smooth_neck(rig, bodies, below=0.1, above=0.08, repeat=10):
    """Blends the weights in a band round the neck (where the head, the hair, the chest and the shoulders meet), so
    the seams the rules above leave turn into soft folds, not torn edges."""
    bones = rig.data.bones
    if "head" not in bones:
        return 0
    neck = (rig.matrix_world @ bones["head"].head_local).z
    n = 0
    for body in bodies:
        mw = body.matrix_world
        for v in body.data.vertices:
            z = (mw @ v.co).z
            v.select = neck - below < z < neck + above
            n += v.select
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
        body.data.use_paint_mask_vertex = True
        bpy.ops.object.vertex_group_smooth(group_select_mode="BONE_DEFORM", factor=0.5, repeat=repeat)
        body.data.use_paint_mask_vertex = False
        bpy.ops.object.mode_set(mode="OBJECT")
    return n


def hair_locks(rig, bodies):
    """Hair hanging over the chest follows the chest (the cast pipeline's hair_follows_chest, by colour: the hair's
    colour is read on the crown); within a few centimetres under the neck it fades into the head."""
    bones = rig.data.bones
    if not all(b in bones for b in ("head", "chest", "upperarm.l")):
        return 0
    m = rig.matrix_world
    neck = (m @ bones["head"].head_local).z
    shoulder = abs((m @ bones["upperarm.l"].head_local).x)
    # (D574, the owner: "Hana's feet are sticky": her dark legs and shoes matched her hair's colour, so the legs and feet
    # were given to the chest (29% of the feet, 60% of the thighs) and stayed behind as she walked; hair hangs over
    # the chest, never down the legs: nothing below the top of the legs)
    legs_top = max((m @ bones[b].head_local).z for b in ("upperleg.l", "upperleg.r") if b in bones) \
        if any(b in bones for b in ("upperleg.l", "upperleg.r")) else -1.0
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
            if p.z >= neck or p.z <= legs_top or abs(p.x) > shoulder * 1.7 or v.index not in col:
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


def resize_face_card(faces, bodies, scale, up, side=0.0):
    """The face card bigger or smaller about its middle (seen from the front) and moved up, each point laid on the
    head again at the distance in front of it it had (the card stays wrapped on the face)."""
    from mathutils.bvhtree import BVHTree
    dg = bpy.context.evaluated_depsgraph_get()
    trees = [BVHTree.FromObject(b, dg) for b in bodies]
    mws = [b.matrix_world for b in bodies]
    invs = [m.inverted() for m in mws]

    def surface_y(x, z):
        best = None
        for tree, mw, inv in zip(trees, mws, invs):
            start = inv @ Vector((x, -10.0, z))
            d = (inv.to_3x3() @ Vector((0.0, 1.0, 0.0))).normalized()
            hit = tree.ray_cast(start, d)
            if hit[0] is not None:
                y = (mw @ hit[0]).y
                best = y if best is None else min(best, y)
        return best  # (the front is -Y: the nearest surface has the smallest y)

    moved = 0
    for face in faces:
        mw, inv = face.matrix_world, face.matrix_world.inverted()
        ws = [mw @ v.co for v in face.data.vertices]
        cx = sum(p.x for p in ws) / len(ws)
        cz = sum(p.z for p in ws) / len(ws)
        gaps = []
        for p in ws:
            sy = surface_y(p.x, p.z)
            gaps.append(sy - p.y if sy is not None else None)
        known = [g for g in gaps if g is not None]
        gap = sorted(known)[len(known) // 2] if known else 0.003
        for v, p, g in zip(face.data.vertices, ws, gaps):
            x = cx + (p.x - cx) * scale + side
            z = cz + (p.z - cz) * scale + up
            sy = surface_y(x, z)
            y = (sy - (g if g is not None else gap)) if sy is not None else p.y
            v.co = inv @ Vector((x, y, z))
            moved += 1
        face.data.update()
    return moved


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
    card = fix.get("face_card")
    card_points = 0
    if card:
        faces = [o for o in meshes if is_face(o)]
        card_points = resize_face_card(faces, bodies, float(card.get("scale", 1.0)), float(card.get("up", 0.0)),
                                       float(card.get("side", 0.0)))
    if fix.get("weights", "auto") == "auto":
        auto_weights(rig, bodies)
    above = head_above_neck(rig, bodies) if fix.get("weights", "auto") == "auto" and fix.get("head_above_neck", True) else 0
    locks = hair_locks(rig, bodies) if fix.get("hair_locks") else 0
    smoothed = smooth_neck(rig, bodies) if fix.get("weights", "auto") == "auto" and fix.get("smooth_neck", True) else 0
    kb = fix.get("keep_body")  # (D1114: true, or "legs" for a figure whose wide sleeves hang under the arms)
    kept = keep_body(rig, bodies, ("leg",) if kb == "legs" else ("arm", "leg")) if kb else 0
    owned = apply_owners(rig, bodies, fix.get("owners", []))
    normalise(rig, bodies)
    rig.data.pose_position = "POSE"
    k.export(path)
    if card:  # (used once: the card is now that size; the next re-rig starts from it)
        fix.pop("face_card", None)
        with open(fix_path, "w") as f:
            json.dump(fix, f, indent=1)
    print("RERIG", cid, json.dumps({"joints_moved": moved, "weights": fix.get("weights", "auto"), "owned_vertices": owned, "face_card_points": card_points, "hair_lock_vertices": locks, "head_above_neck_vertices": above, "smoothed_vertices": smoothed, "body_kept_vertices": kept,
                                    "backup": os.path.relpath(backup, ROOT)}))


rerig(sys.argv[sys.argv.index("--") + 1])
