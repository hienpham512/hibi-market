"""D1228 (the owner, of Old Tetsu crossing the river: "make him swim when he reaches the water"; D1210 had him float
chest-deep in his walk): adds a "swim" clip to a finished two-legged character: a paddling stroke at the surface:
the body leaning into the water, the head up, the arms reaching forward in turn and pulling back (a dog paddle,
elbows soft), the legs kicking twice as fast in small flutters. Made in the character's own rig (each bone keeps its
axes); everything else in the model stays as it is (mesh, face card, weights, every other clip), written back as
add_run_clip.py does.

  blender -b --factory-startup --python tools/blender/add_swim_clip.py -- c08_tetsu [...]

The game plays "swim" while a character with the clip is in water (MarketCharacter._in_water, swims_at).
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FRAMES = 24          # one stroke of both arms: a second at 24 fps
LEAN_DEG = {"spine": 22.0, "chest": 10.0, "head": -26.0}  # into the water; the head up to see where he goes
ARM_FORWARD = 78.0   # the upper arms raised forward (about the body's side axis)...
ARM_SWEEP = 32.0     # ...and sweeping back and forth around that, in turn
ARM_IN = 14.0        # a little in toward the middle as they reach
ELBOW = 35.0         # the forearms soft, bending more on the pull
KICK = 18.0          # the legs' flutter (twice a stroke)
KNEE = 22.0


def model_path(cid):
    folder = os.path.join(ROOT, "assets", "models", "characters", cid)
    for name in os.listdir(folder):
        if name.startswith("char_") and name.endswith(".glb"):
            return os.path.join(folder, name)
    raise FileNotFoundError(cid)


def turn(rig, name, axis, deg):
    """Turns the posed bone `name` about a world axis (Blender: X across the body, -Y forward, Z up) round its own
    head, as it stands now (its parents' turns included); set through its posed matrix, whatever its own axes."""
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    a = (rig.matrix_world.inverted().to_3x3() @ Vector(axis)).normalized()  # (the axis in the armature's space)
    m = pb.matrix.copy()
    head = m.to_translation()
    q = Quaternion(a, math.radians(deg)).to_matrix().to_4x4()
    pb.matrix = Matrix.Translation(head) @ q @ Matrix.Translation(-head) @ m
    bpy.context.view_layer.update()


def add_swim(cid):
    path = model_path(cid)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path, bone_heuristic="FORTUNE")
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    old = bpy.data.actions.get("swim")
    if old is not None:
        bpy.data.actions.remove(old)
    idle = bpy.data.actions.get("idle")
    scene = bpy.context.scene
    scene.render.fps = 24
    rig.animation_data_create()
    # the standing pose to start from: the idle's first frame (the rig rests in a T-pose; the idle lowers the arms)
    base = {}
    if idle is not None:
        rig.animation_data.action = idle
        if hasattr(rig.animation_data, "action_slot") and len(idle.slots):
            rig.animation_data.action_slot = idle.slots[0]
        scene.frame_set(int(idle.frame_range[0]))
        base = {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in rig.pose.bones}
    swim = bpy.data.actions.new("swim")
    swim.use_fake_user = True
    rig.animation_data.action = swim
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    bones = rig.data.bones
    for f in range(FRAMES + 1):
        t = f / FRAMES
        for pb in rig.pose.bones:
            pb.rotation_quaternion, pb.location = base.get(pb.name, (Quaternion(), Vector()))
        # parents first: the lean, then the arms and legs from where the lean put them
        for b, d in LEAN_DEG.items():
            if b in bones:
                turn(rig, b, (1, 0, 0), d + (2.0 * math.sin(2 * math.pi * 2 * t) if b == "spine" else 0.0))
        for side, phase, out in (("l", 0.0, 1.0), ("r", math.pi, -1.0)):
            s = math.sin(2 * math.pi * t + phase)   # +1 reaching forward, -1 pulled back
            up = "upperarm." + side
            if up in bones:
                turn(rig, up, (1, 0, 0), -(ARM_FORWARD + ARM_SWEEP * s))  # (down to forward: about the side axis)
                turn(rig, up, (0, 0, 1), -out * ARM_IN * (0.5 + 0.5 * s))  # (a little in toward the middle)
            low = "lowerarm." + side
            if low in bones:
                turn(rig, low, (1, 0, 0), -ELBOW * (0.6 + 0.4 * (1 - s)))
            kick = math.sin(2 * math.pi * 2 * t + phase)
            leg = "upperleg." + side
            if leg in bones:
                turn(rig, leg, (1, 0, 0), -(KICK * kick + 12.0))
            knee = "lowerleg." + side
            if knee in bones:
                turn(rig, knee, (1, 0, 0), KNEE * (0.5 + 0.5 * kick))
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
    track = rig.animation_data.nla_tracks.new()  # (as the pipeline keeps its clips: a muted track, nothing playing)
    track.name = "swim"
    strip = track.strips.new("swim", 0, swim)
    if hasattr(strip, "action_slot") and len(swim.slots):
        strip.action_slot = swim.slots[0]
    track.mute = True
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location = Quaternion(), Vector()
    k.export(path)
    print("SWIM", cid, "frames", FRAMES + 1)


for a in sys.argv[sys.argv.index("--") + 1:]:
    add_swim(a)
