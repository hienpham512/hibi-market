"""The market events' two giants that are not two-legged (D1109, docs/events.md, docs/cast.md section 10): the owner's
own Tripo models made game characters on rigs of their own, their painted faces kept (spirits: no face card).

  blender -b --factory-startup --python tools/blender/event_creatures.py -- [e09_umibozu] [e12_bakekujira]

  - e09_umibozu, the sea giant: no legs, a body rising from a breaking wave. Bones: root (not deforming), base (the
    wave), spine.1, spine.2, chest, head, and each arm (upperarm, lowerarm, hand). Clips: idle (a slow sway), walk
    (wading: the body leaning side to side, the wave rolling), rise (out of the water), sink (back into it), reach (an
    arm out to a stall), catch_eat, pushed_back, wave, look, plus sit / buy / special under the shared names.
  - e12_bakekujira, the ghost whale: swims in the air. Bones: root (not deforming), hips (the middle of the body),
    head (forward), tail.1-3 (back to the fluke), fin.l / fin.r. Clips: idle and walk (swimming: a wave down the tail,
    the fins rowing), look_down, catch_eat, happy_spin (a roll round its length), plus wave / look / buy / sit /
    special under the shared names.
Each is cleaned like the cast (seams welded, the colour texture only at 1024 px, repainted, reduced), weighted
automatically (bone heat) and exported to assets/models/characters/<id>/char_event_<id>.glb with
data/characters/<id>.tres (CastCharacterData, the model's own face kept). The giants' size in the game is their
event data's (they are built a person's size, like the two-legged giants). Front: -Y in Blender (+Z in Godot).
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402
import hibi_body as hb  # noqa: E402
import cast_character as cc  # noqa: E402

S = 2.0  # model units for the creature's height (the whale: its length); scaled to its game size on export
CREATURES = {
    # turn: degrees about the up axis that bring its face to -Y (both raw models face +X); size: metres in the game
    # (height; the whale's length), before the event's own scale
    "e09_umibozu": {"turn": -90.0, "size": 1.45, "triangles": 7000, "kind": "sea"},
    "e12_bakekujira": {"turn": -90.0, "size": 1.8, "triangles": 7000, "kind": "whale"},  # (D1121: under 2 m, the tests' object range; ×2 in the game)
}


def load(cid, cfg, rep):
    k.reset()
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(cc.RAW.format(id=cid)))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    rep["raw"] = {"triangles": sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)}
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
    obj.rotation_mode = "XYZ"
    obj.rotation_euler = (0.0, 0.0, math.radians(cfg["turn"]))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    co = np.array([vv.co for vv in obj.data.vertices])
    lo, hi = co.min(0), co.max(0)
    length = (hi[1] - lo[1]) if cfg["kind"] == "whale" else (hi[2] - lo[2])
    centre = np.array([(hi[0] + lo[0]) / 2, (hi[1] + lo[1]) / 2, lo[2]])
    for vv, c in zip(obj.data.vertices, co):
        vv.co = Vector((c - centre) / length * S)
    obj.data.update()
    obj.name = obj.data.name = "Body"
    return obj


def paint(cid, obj, cfg, rep):
    """The colour texture only (1024 px), repainted like the cast, one plain material; reduced to the budget."""
    work = cc.WORK.format(id=cid)
    os.makedirs(work, exist_ok=True)
    img = cc.colour_texture(obj)
    img.scale(cc.TEXTURE_SIZE, cc.TEXTURE_SIZE)
    img.filepath_raw = os.path.abspath(os.path.join(work, f"{cid}_colour.png"))
    img.file_format = "PNG"
    img.save()
    img = bpy.data.images.load(img.filepath_raw)
    img, rep["palette"] = cc.repaint(img, os.path.abspath(os.path.join(work, f"{cid}_colour_flat.png")))
    img.name = f"{cid}_colour"
    cc.simple_material(obj, img, f"Cast_{cid}__character")
    rep["triangles"] = cc.reduce(obj, cfg["triangles"])


def make_rig(bones):
    """bones: [(name, head, tail, parent or None, deforms)], in model units."""
    arm = bpy.data.armatures.new("Rig")
    rig = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent, _ in bones:
        b = arm.edit_bones.new(name)
        b.head, b.tail = Vector(head), Vector(tail)
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for name, _, _, _, deforms in bones:
        arm.bones[name].use_deform = deforms
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return rig


def skin(rig, body, rep):
    """Automatic weights (bone heat); envelopes if bone heat finds no solution for some of the mesh."""
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    unweighted = sum(1 for vv in body.data.vertices if not any(g.weight > 0.001 for g in vv.groups))
    rep["unweighted_after_heat"] = unweighted
    if unweighted > len(body.data.vertices) * 0.02:  # (bone heat failed: weight the rest to the nearest bone)
        deform = [b for b in rig.data.bones if b.use_deform]
        for vv in body.data.vertices:
            if any(g.weight > 0.001 for g in vv.groups):
                continue
            p = vv.co
            near = min(deform, key=lambda b: _seg_dist(p, b.head_local, b.tail_local))
            body.vertex_groups[near.name].add([vv.index], 1.0, "REPLACE")
        rep["weighted_by_nearest"] = unweighted


def _seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length


def world_turn(rig, bone, axis, deg):
    """A turn about a world axis (the rig unrotated), as the bone's own local rotation."""
    rest = rig.data.bones[bone].matrix_local.to_quaternion()
    return rest.inverted() @ Quaternion(Vector(axis), math.radians(deg)) @ rest


def key_action(rig, name, frames):
    """frames: [(frame, {bone: [(axis, deg), ...] or ("loc", (x, y, z)) / ("scale", (x, y, z))})]; every bone named in
    any frame is keyed in every frame (rest where not given), so each clip loops cleanly."""
    act = hb._new_action(rig, name)
    bones = sorted({b for _, pose in frames for b in pose})
    for f, pose in frames:
        for b in bones:
            pb = rig.pose.bones[b]
            q = Quaternion()
            loc, scale = Vector((0, 0, 0)), Vector((1, 1, 1))
            for item in pose.get(b, []):
                if item[0] == "loc":
                    loc = Vector(item[1])
                elif item[0] == "scale":
                    scale = Vector(item[1])
                else:
                    q = world_turn(rig, b, item[0], item[1]) @ q
            pb.rotation_quaternion, pb.location, pb.scale = q, loc, scale
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
            pb.keyframe_insert("scale", frame=f)
    hb._to_track(rig, act)
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location, pb.scale = Quaternion(), Vector((0, 0, 0)), Vector((1, 1, 1))


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def loop(n, step, fn):
    """n keys `step` frames apart, the last equal to the first: fn(phase 0..1) -> pose."""
    return [(i * step, fn((i % n) / n)) for i in range(n + 1)]


# --- Umibōzu ------------------------------------------------------------------------------------------------------

def sea_rig(body, rep):
    co = np.array([vv.co for vv in body.data.vertices])
    top = float(co[:, 2].max())
    tip = float(np.abs(co[:, 0]).max())
    arms = co[np.abs(co[:, 0]) > tip * 0.6]  # (the arms: the widest parts, T-pose)
    za = float(arms[:, 2].mean())
    ya = float(arms[:, 1].mean())
    base = 0.22 * top  # (the wave at its foot)
    rep["joints"] = {"top": round(top, 3), "arm_z": round(za, 3), "arm_tip": round(tip, 3), "base": round(base, 3)}
    neck = za + 0.07 * top
    bones = [("root", (0, 0, 0), (0, 0, 0.1 * S), None, False),
             ("base", (0, 0, 0), (0, 0, base), "root", True),
             ("spine.1", (0, 0, base), (0, 0, (base + za) / 2), "base", True),
             ("spine.2", (0, 0, (base + za) / 2), (0, 0, za - 0.03 * top), "spine.1", True),
             ("chest", (0, 0, za - 0.03 * top), (0, 0, neck), "spine.2", True),
             ("head", (0, 0, neck), (0, 0, top), "chest", True)]
    for sg, s in ((1, "l"), (-1, "r")):  # (the model's own left is +X: it faces -Y)
        sh, el, wr = sg * 0.3 * tip, sg * 0.62 * tip, sg * 0.86 * tip
        bones += [(f"upperarm.{s}", (sh, ya, za), (el, ya, za), "chest", True),
                  (f"lowerarm.{s}", (el, ya, za), (wr, ya, za), f"upperarm.{s}", True),
                  (f"hand.{s}", (wr, ya, za), (sg * tip, ya, za), f"lowerarm.{s}", True)]
    return make_rig(bones)


def sea_actions(rig):
    # (turns about world axes: +X tips a bone that points up forward, -Y; arms are lowered about Y and swung forward
    # about Z, each side its own sign)
    def arms(l_down, r_down, l_fwd=0.0, r_fwd=0.0):
        return {"upperarm.l": [(Y, l_down), (Z, -l_fwd)], "upperarm.r": [(Y, -r_down), (Z, r_fwd)]}

    rest_arms = arms(55, 55)  # (hanging a little out from the body, like the others' idle)
    key_action(rig, "idle", loop(2, 24, lambda p: dict(rest_arms, **{
        "spine.1": [(Y, 3 * math.cos(p * 2 * math.pi))], "chest": [(Y, -2 * math.cos(p * 2 * math.pi))],
        "head": [(X, 2 * math.sin(p * 2 * math.pi))]})))
    key_action(rig, "walk", loop(4, 6, lambda p: dict(arms(50 + 8 * math.sin(p * 2 * math.pi), 50 - 8 * math.sin(p * 2 * math.pi)), **{
        "base": [(Y, 6 * math.sin(p * 2 * math.pi)), ("scale", (1.0, 1.0 + 0.05 * math.cos(p * 4 * math.pi), 1.0))],
        "spine.1": [(Y, -6 * math.sin(p * 2 * math.pi)), (X, 6)], "spine.2": [(Y, -3 * math.sin(p * 2 * math.pi))],
        "head": [(Y, 3 * math.sin(p * 2 * math.pi))]})))
    rise = [(0, dict(rest_arms, root=[("loc", (0, -0.95 * S, 0)), ("scale", (0.8, 0.6, 0.8))])),
            (30, dict(rest_arms, root=[("loc", (0, -0.2 * S, 0)), ("scale", (0.95, 0.95, 0.95))])),
            (48, dict(arms(20, 20), root=[("loc", (0, 0, 0))], head=[(X, -10)]))]
    key_action(rig, "rise", rise)
    key_action(rig, "sink", [(f, pose) for f, pose in zip((0, 18, 48), [p for _, p in reversed(rise)])])
    key_action(rig, "reach", [(0, rest_arms), (10, dict(arms(55, -5, 0, 60), **{"spine.2": [(X, 12)], "head": [(X, 8)]})),
                              (20, dict(arms(55, 0, 0, 70), **{"spine.2": [(X, 15)], "head": [(X, 10)]})),
                              (36, rest_arms)])
    catch = {"head": [(X, -15)], **arms(-20, -20, 40, 40)}
    eat = {"head": [(X, 8)], **arms(30, 30, 70, 70)}
    key_action(rig, "catch_eat", [(0, rest_arms), (6, catch), (12, eat), (16, dict(eat, head=[(X, 14)])), (20, eat), (30, rest_arms)])
    pushed = {"spine.1": [(X, -12)], "spine.2": [(X, -10)], "head": [(X, -10)], **arms(-30, -30, -30, -30)}
    key_action(rig, "pushed_back", [(0, rest_arms), (5, pushed), (10, dict(pushed, head=[(X, -16)])), (20, rest_arms)])
    key_action(rig, "wave", loop(2, 7, lambda p: dict(arms(55, -60 + 25 * math.sin(p * 2 * math.pi)), head=[(Y, 6)])))
    key_action(rig, "look", loop(2, 22, lambda p: dict(rest_arms, head=[(X, 12), (Z, 12 * math.cos(p * 2 * math.pi))],
                                                         chest=[(X, 6)])))
    for alias, of in (("sit", "idle"), ("buy", "catch_eat"), ("special", "rise")):
        bpy.data.actions[of].copy().name = alias
        hb._to_track(rig, bpy.data.actions[alias])


# --- Bakekujira -----------------------------------------------------------------------------------------------------

def whale_rig(body, rep):
    co = np.array([vv.co for vv in body.data.vertices])
    ymin, ymax = float(co[:, 1].min()), float(co[:, 1].max())  # head at -Y, the fluke at +Y
    zc = float(np.median(co[:, 2]))
    half = float(np.abs(co[:, 0]).max())
    fins = co[np.abs(co[:, 0]) > half * 0.55]
    fy, fz = float(fins[:, 1].mean()), float(fins[:, 2].mean())
    tipl = fins[fins[:, 0] > 0]
    tip = tipl[np.argmax(tipl[:, 0])] if len(tipl) else np.array([half, fy, fz])
    rep["joints"] = {"y": [round(ymin, 3), round(ymax, 3)], "z": round(zc, 3), "fin_y": round(fy, 3), "fin_tip": [round(float(v), 3) for v in tip]}
    L = ymax - ymin
    at = lambda f: ymin + f * L  # (0 the snout, 1 the end of the fluke)
    bones = [("root", (0, at(0.45), zc), (0, at(0.45), zc + 0.1 * S), None, False),
             ("hips", (0, at(0.45), zc), (0, at(0.25), zc), "root", True),
             ("head", (0, at(0.25), zc), (0, at(0.0), zc), "hips", True),
             ("tail.1", (0, at(0.45), zc), (0, at(0.65), zc), "hips", True),
             ("tail.2", (0, at(0.65), zc), (0, at(0.83), zc), "tail.1", True),
             ("tail.3", (0, at(0.83), zc), (0, at(1.0), zc), "tail.2", True)]
    root_x = half * 0.25
    for sg, s in ((1, "l"), (-1, "r")):
        bones.append((f"fin.{s}", (sg * root_x, fy, fz), (sg * abs(float(tip[0])), float(tip[1]), float(tip[2])), "hips", True))
    return make_rig(bones)


def whale_actions(rig):
    def swim(p, amp=1.0, fin=1.0):
        w = 2 * math.pi * p
        return {"head": [(X, -3 * amp * math.sin(w))],
                "tail.1": [(X, 7 * amp * math.sin(w - 0.6))], "tail.2": [(X, 10 * amp * math.sin(w - 1.2))],
                "tail.3": [(X, 14 * amp * math.sin(w - 1.8))],
                "fin.l": [(Y, 14 * fin * math.sin(w))], "fin.r": [(Y, -14 * fin * math.sin(w))],
                "root": [("loc", (0, 0.03 * S * amp * math.sin(w), 0))]}
    key_action(rig, "idle", loop(4, 12, lambda p: swim(p, 0.6, 0.6)))
    key_action(rig, "walk", loop(4, 8, lambda p: swim(p, 1.0, 1.0)))
    down = {"hips": [(X, 8)], "head": [(X, 14)], "fin.l": [(Y, 10)], "fin.r": [(Y, -10)]}
    key_action(rig, "look_down", [(0, swim(0, 0.5)), (16, down), (40, dict(down, head=[(X, 18)])), (56, swim(0, 0.5))])
    up = {"head": [(X, -18)], "hips": [(X, -6)], "tail.1": [(X, 8)], "fin.l": [(Y, -20)], "fin.r": [(Y, 20)]}
    gulp = {"head": [(X, 6)], "hips": [(X, 2)], "tail.2": [(X, -10)], "fin.l": [(Y, 16)], "fin.r": [(Y, -16)]}
    key_action(rig, "catch_eat", [(0, swim(0, 0.5)), (8, up), (14, gulp), (18, dict(gulp, head=[(X, 2)])), (22, gulp), (34, swim(0, 0.5))])
    key_action(rig, "happy_spin", [(f, dict(swim(f / 36.0, 0.6), root=[(Y, -360.0 * f / 36.0 if f < 36 else -359.9)]))
                                   for f in (0, 9, 18, 27, 36)])
    for alias, of in (("look", "look_down"), ("buy", "catch_eat"), ("special", "happy_spin"), ("wave", "happy_spin"),
                      ("sit", "idle")):
        bpy.data.actions[of].copy().name = alias
        hb._to_track(rig, bpy.data.actions[alias])


def build(cid):
    cfg = CREATURES[cid]
    rep = {"id": cid}
    body = load(cid, cfg, rep)
    paint(cid, body, cfg, rep)
    rig = sea_rig(body, rep) if cfg["kind"] == "sea" else whale_rig(body, rep)
    skin(rig, body, rep)
    bpy.context.scene.render.fps = 24
    (sea_actions if cfg["kind"] == "sea" else whale_actions)(rig)
    world = cfg["size"] / S
    rig.scale = (world, world, world)
    bpy.context.view_layer.update()
    out = os.path.abspath(cc.out_path(cid))
    k.export(out)
    info = cc.cast_md()[cid]
    rep.update({"height_m": cfg["size"], "class": "object", "head": {"scale": 1.0}, "name": info["name"],
                "role": info["role"], "checks": {"walk_feet": {"speed_m_s": 0.35}, "seat_m": 0.0},
                "clips": sorted(a.name for a in bpy.data.actions)})
    os.makedirs(cc.DATA, exist_ok=True)
    with open(os.path.join(cc.DATA, cid + ".json"), "w") as f:
        json.dump(rep, f, indent=1)
    cc.write_character_data(cid, dict(info, **{"class": "object", "no_face": True}), rep)
    print("CREATURE", cid, json.dumps({k_: rep.get(k_) for k_ in ("triangles", "joints", "unweighted_after_heat", "weighted_by_nearest", "clips")}))


if __name__ == "__main__":
    args = [a for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else []
    for cid in args or list(CREATURES):
        build(cid)
