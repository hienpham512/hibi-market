"""D1122 (the owner: "the running animation does not look like running, update it"): adds a "run" clip to finished
two-legged characters, made from each one's own walk (so it fits its rig and proportions): the legs and arms swing
further, the body leans forward and bobs more, the beat is quicker. Everything else in the model stays as it is (its
mesh, face card, weights and every other clip; the Character Studio's fixes too): the model is opened and written
back like rerig_character.py does.

  blender -b --factory-startup --python tools/blender/add_run_clip.py -- e01_guard_a [e02_guard_b ...]

The game plays "run" when a character moves at RUN_PACE or faster (MarketCharacter), else "walk".
"""
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TIME = 0.7          # the run's beat, against the walk's
SWING = {"upperleg": 2.3, "lowerleg": 2.6, "foot": 1.6, "upperarm": 1.8, "lowerarm": 1.3}
LEAN_DEG = {"spine": 10.0, "chest": 6.0, "head": -10.0}   # forward lean (the head looks up again)
ELBOW_DEG = 70.0    # the forearms bent up in front, pumping (a runner's arms)
BOB = 1.7           # the hips' up-and-down, against the walk's
FORWARD = Vector((0, -1, 0))  # (the characters face -Y in Blender)


def model_path(cid):
    folder = os.path.join(ROOT, "assets", "models", "characters", cid)
    for name in os.listdir(folder):
        if name.startswith("char_") and name.endswith(".glb"):
            return os.path.join(folder, name)
    raise FileNotFoundError(cid)


def swing_of(name):
    base = name.split(".")[0]
    return SWING.get(base, 1.0)


def amplified(q, k):
    """The same turn, k times as far (about the same axis)."""
    if k == 1.0:
        return q.copy()
    axis, angle = q.to_axis_angle()
    if angle > math.pi:
        angle -= 2 * math.pi
    return Quaternion(axis, angle * k)


def world_turn(rig, bone, axis, deg):
    rest = rig.data.bones[bone].matrix_local.to_quaternion()
    return rest.inverted() @ Quaternion(Vector(axis), math.radians(deg)) @ rest


def add_run(cid):
    path = model_path(cid)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path, bone_heuristic="FORTUNE")  # (each bone keeps its own axes: rerig's way)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    walk = bpy.data.actions.get("walk")
    if walk is None:
        print("NO WALK", cid)
        return
    old = bpy.data.actions.get("run")
    if old is not None:
        bpy.data.actions.remove(old)
    scene = bpy.context.scene
    scene.render.fps = 24
    rig.animation_data_create()
    start, end = int(walk.frame_range[0]), int(walk.frame_range[1])
    # the walk, frame by frame: each bone's own rotation and the hips' position
    rig.animation_data.action = walk
    if hasattr(rig.animation_data, "action_slot") and len(walk.slots):
        rig.animation_data.action_slot = walk.slots[0]
    frames = []
    for f in range(start, end + 1):
        scene.frame_set(f)
        frames.append({pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in rig.pose.bones})
    rest_loc = {pb.name: sum((fr[pb.name][1] for fr in frames), Vector()) / len(frames) for pb in rig.pose.bones}
    run = bpy.data.actions.new("run")
    run.use_fake_user = True
    rig.animation_data.action = run
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    lean = {b: world_turn(rig, b, (1, 0, 0), d) for b, d in LEAN_DEG.items() if b in rig.data.bones}
    for i, fr in enumerate(frames):
        f = round(i * TIME)
        for pb in rig.pose.bones:
            q, loc = fr[pb.name]
            q2 = amplified(q, swing_of(pb.name))
            if pb.name in lean:
                q2 = lean[pb.name] @ q2
            pb.rotation_quaternion = q2
            if pb.name == "hips":
                pb.location = rest_loc[pb.name] + (loc - rest_loc[pb.name]) * BOB
            else:
                pb.location = loc
        # the elbows: each forearm turned up toward the front about the axis across it (worked out on this frame's
        # pose, whatever the arm's angle)
        bpy.context.view_layer.update()
        for side in ("l", "r"):
            name = "lowerarm." + side
            if name not in rig.pose.bones:
                continue
            pb = rig.pose.bones[name]
            w = (rig.matrix_world @ pb.matrix).to_quaternion()
            along = (rig.matrix_world.to_3x3() @ pb.matrix.to_3x3() @ Vector((0, 1, 0))).normalized()
            axis = along.cross(FORWARD)
            if axis.length < 1e-4:
                continue
            bend = Quaternion(axis.normalized(), math.radians(ELBOW_DEG))
            pb.rotation_quaternion = pb.rotation_quaternion @ (w.inverted() @ bend @ w)
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
    # (as the pipeline keeps its clips: on a muted track, nothing playing)
    track = rig.animation_data.nla_tracks.new()
    track.name = "run"
    strip = track.strips.new("run", 0, run)
    if hasattr(strip, "action_slot") and len(run.slots):
        strip.action_slot = run.slots[0]
    track.mute = True
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location = Quaternion(), Vector()
    k.export(path)
    print("RUN", cid, "frames", len(frames), "->", round((len(frames) - 1) * TIME) + 1)


for a in sys.argv[sys.argv.index("--") + 1:]:
    add_run(a)
