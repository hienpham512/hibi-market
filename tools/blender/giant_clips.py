"""D1137 (docs/requests/market-event-01.md Phase 5, the giants' animations): the clips the four two-legged giants still
lacked, posed on each one's own rig and written into its model in place (as add_run_clip.py does: the mesh, the
weights, every other clip and the Character Studio's fixes stay as they are).

  blender -b --factory-startup --python tools/blender/giant_clips.py -- e10_ogama [e11_yuki_nyudo ...]

  Daidarabotchi   bow
  Mikoshi-nyūdō   bow (drink_tea is kept but unused: raising the forearm folded the sleeve)
  Ōgama           hop (crouch, spring, arms up, land), croak (the throat puffing three times, the head up)
  Yuki-nyūdō      freeze_breath (leaning in, the chest pumping out the cold), flinch (arms up before the face,
                  leaning away, a shiver), bow
  D1376: smash (fists over the head, slammed down) and stagger (thrown back by the bell) for the four two-legged
  giants; smash for Umibōzu too.

The characters face -Y in Blender; a turn about +X leans the body forward; an arm hanging down turns to the front
about −X. Every clip loops (the game holds an action until the character moves on).
"""
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FPS = 24


def model_path(cid):
    folder = os.path.join(ROOT, "assets", "models", "characters", cid)
    for name in os.listdir(folder):
        if name.startswith("char_") and name.endswith(".glb"):
            return os.path.join(folder, name)
    raise FileNotFoundError(cid)


def turn(rig, bone, axis, deg):
    """A turn about a world axis at rest, as the bone's own rotation."""
    rest = rig.data.bones[bone].matrix_local.to_quaternion()
    return rest.inverted() @ Quaternion(Vector(axis), math.radians(deg)) @ rest


def local_offset(rig, bone, world):
    return rig.data.bones[bone].matrix_local.to_3x3().inverted() @ Vector(world)


BASE = {}  # (a clip built on another's first frame: bone -> (rotation, location))


def sample(rig, action_name):
    act = bpy.data.actions.get(action_name)
    if act is None:
        return {}
    rig.animation_data.action = act
    if hasattr(rig.animation_data, "action_slot") and len(act.slots):
        rig.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(int(act.frame_range[0]))
    got = {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in rig.pose.bones}
    rig.animation_data.action = None
    return got


def pose_of(rig, spec, hip_h):
    """spec: {bone: [(axis, deg), ...], "_drop": fraction of hip height down, "_scale": {bone: s}} -> per bone
    (rotation, location, scale), on BASE when a clip has one."""
    out = {}
    for pb in rig.pose.bones:
        base_q, base_loc = BASE.get(pb.name, (Quaternion(), Vector()))
        q = Quaternion()
        for axis, deg in spec.get(pb.name, []):
            q = turn(rig, pb.name, axis, deg) @ q
        q = q @ base_q
        loc = base_loc.copy()
        if pb.name == "hips" and spec.get("_drop", 0.0) != 0.0:
            loc += local_offset(rig, "hips", (0, 0, -spec["_drop"] * hip_h))
        s = spec.get("_scale", {}).get(pb.name, 1.0)
        out[pb.name] = (q, loc, Vector((s, s, s)))
    return out


def add_clip(rig, name, keys, hip_h):
    """keys: [(frame, spec)]; the last frame equals the first for a clean loop."""
    old = bpy.data.actions.get(name)
    if old is not None:
        bpy.data.actions.remove(old)
    for t in list(rig.animation_data.nla_tracks):
        if t.name == name:
            rig.animation_data.nla_tracks.remove(t)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    for frame, spec in keys:
        pose = pose_of(rig, spec, hip_h)
        for pb in rig.pose.bones:
            q, loc, s = pose[pb.name]
            pb.rotation_quaternion, pb.location, pb.scale = q, loc, s
            pb.keyframe_insert("rotation_quaternion", frame=frame)
            pb.keyframe_insert("location", frame=frame)
            pb.keyframe_insert("scale", frame=frame)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, act)
    if hasattr(strip, "action_slot") and len(act.slots):
        strip.action_slot = act.slots[0]
    track.mute = True
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location, pb.scale = Quaternion(), Vector(), Vector((1, 1, 1))


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
REST = {}


def both(spec, bone, turns):
    for side in ("l", "r"):
        spec[bone + "." + side] = turns(side)
    return spec


def bow():
    low = {"spine": [(X, 22)], "chest": [(X, 14)], "head": [(X, 12)]}
    both(low, "upperarm", lambda s: [(X, -8)])
    return [(0, REST), (14, low), (34, low), (48, REST)]


def drink_tea():
    # sitting is the model's own sit_ground; here only the upper body: the right hand lifts a cup to the mouth
    def sip(lift, head):
        # (the upper arm forward and in toward the middle, the forearm folded up to the mouth)
        return {"spine": [(X, 6)], "head": [(X, head)], "upperarm.r": [(X, -lift * 0.7), (Z, 18)],
                "lowerarm.r": [(X, -lift * 1.8), (Z, 25)]}
    return [(0, sip(30, 4)), (18, sip(70, -6)), (30, sip(72, -12)), (44, sip(70, -6)), (60, sip(30, 4))]


def hop():
    crouch = {"_drop": 0.28, "spine": [(X, 18)], "head": [(X, -10)]}
    both(crouch, "upperleg", lambda s: [(X, -45)])
    both(crouch, "lowerleg", lambda s: [(X, 70)])
    both(crouch, "upperarm", lambda s: [(X, 15)])
    spring = {"_drop": -0.12, "spine": [(X, -8)], "head": [(X, -14)]}
    both(spring, "upperleg", lambda s: [(X, 18)])
    both(spring, "lowerleg", lambda s: [(X, -4)])
    both(spring, "upperarm", lambda s: [(X, -70), (Y, 30 if s == "l" else -30)])
    land = {"_drop": 0.2, "spine": [(X, 12)]}
    both(land, "upperleg", lambda s: [(X, -32)])
    both(land, "lowerleg", lambda s: [(X, 52)])
    both(land, "upperarm", lambda s: [(X, 10)])
    # (the game's hop: 0.5 s crouched waiting, 0.7 s in the air: 29 frames)
    return [(0, REST), (8, crouch), (12, crouch), (18, spring), (24, land), (29, REST)]


def croak():
    def puff(s, head):
        return {"chest": [(X, -4)], "head": [(X, head)], "_scale": {"chest": s}}
    return [(0, puff(1.0, 0)), (6, puff(1.16, -12)), (12, puff(1.0, -6)), (18, puff(1.18, -14)), (24, puff(1.0, -6)),
            (30, puff(1.2, -16)), (40, puff(1.0, 0))]


def freeze_breath():
    def lean(pump, head):
        sp = {"spine": [(X, 16)], "chest": [(X, 8)], "head": [(X, head)], "_scale": {"chest": pump}}
        both(sp, "upperarm", lambda s: [(X, 10), (Y, -12 if s == "l" else 12)])
        return sp
    return [(0, REST), (10, lean(1.08, -4)), (22, lean(0.96, 6)), (34, lean(1.08, -4)), (46, lean(0.96, 6)), (56, REST)]


def flinch():
    def guard(shake):
        sp = {"spine": [(X, -14)], "chest": [(X, -6)], "head": [(X, 8), (Z, shake)]}
        both(sp, "upperarm", lambda s: [(X, -80), (Y, 22 if s == "l" else -22)])
        both(sp, "lowerarm", lambda s: [(X, -60)])
        return sp
    return [(0, REST), (5, guard(0)), (9, guard(6)), (13, guard(-6)), (17, guard(5)), (21, guard(-5)), (30, guard(0)), (40, REST)]


ARM = {"down": 0.0}  # (how far each model's upper arms hang below level at rest, degrees: T-pose 0, A-pose ~30)


def _arm(spec, up, fwd=0.0, side_bend=0.0):
    """Both upper arms `up` degrees above level (whatever their rest), then `fwd` degrees toward the front: a turn
    about the forward axis (Y) raises an arm, about Z brings it forward (the characters face -Y)."""
    raise_by = up + ARM["down"]
    both(spec, "upperarm", lambda s: [(Y, -raise_by if s == "l" else raise_by)]
         + ([(Z, -fwd if s == "l" else fwd)] if fwd else []))
    if side_bend:
        both(spec, "lowerarm", lambda s: [(Y, -side_bend if s == "l" else side_bend)])
    return spec


def smash():
    """D1376 (the owner: "the giant needs a destroy animation"): both fists raised over the head (leaning back), then
    slammed down in front with a crouch, held a moment, back up. 40 frames (1.67 s); the blow lands at frame 18
    (0.75 s): the game's pound matches it (GiantEvent.SMASH_SECONDS, SMASH_HIT)."""
    wind = _arm({"spine": [(X, -10)], "chest": [(X, -6)], "head": [(X, -10)]}, 82, 22, 35)
    slam = _arm({"_drop": 0.14, "spine": [(X, 22)], "chest": [(X, 8)], "head": [(X, 4)]}, -25, 80)
    both(slam, "upperleg", lambda s: [(X, -24)])
    both(slam, "lowerleg", lambda s: [(X, 36)])
    rest = _arm({}, -55, 8)
    return [(0, rest), (12, wind), (15, wind), (18, slam), (27, slam), (40, rest)]


def smash_umibozu():
    """The sea monk (no legs): the same blow, its body bending from the base."""
    wind = _arm({"spine.1": [(X, -6)], "spine.2": [(X, -6)], "head": [(X, -10)]}, 82, 22, 35)
    slam = _arm({"spine.1": [(X, 12)], "spine.2": [(X, 14)], "chest": [(X, 8)], "head": [(X, 4)]}, -25, 80)
    rest = _arm({}, -55, 8)
    return [(0, rest), (12, wind), (15, wind), (18, slam), (27, slam), (40, rest)]


def stagger():
    """D1376: pushed back by the bell: thrown back, arms flung up and out, a stumble, upright again (32 frames)."""
    back = _arm({"spine": [(X, -22)], "chest": [(X, -10)], "head": [(X, -14)], "_drop": 0.05}, 45, -10)
    both(back, "upperleg", lambda s: [(X, 14 if s == "l" else -18)])
    both(back, "lowerleg", lambda s: [(X, 16)])
    sway = _arm({"spine": [(X, -8), (Y, 5)], "head": [(X, -5), (Z, 8)]}, 5)
    rest = _arm({}, -55, 8)
    return [(0, rest), (5, back), (12, back), (20, sway), (32, rest)]


CLIPS = {
    "e07_daidarabotchi": {"bow": bow, "smash": smash, "stagger": stagger},
    "e08_mikoshi_nyudo": {"bow": bow, "smash": smash, "stagger": stagger},  # (drink_tea bent the sleeve badly)
    "e09_umibozu": {"smash": smash_umibozu},
    "e10_ogama": {"hop": hop, "croak": croak, "smash": smash, "stagger": stagger},
    "e11_yuki_nyudo": {"freeze_breath": freeze_breath, "flinch": flinch, "bow": bow, "smash": smash, "stagger": stagger},
}


def build(cid):
    path = model_path(cid)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path, bone_heuristic="FORTUNE")  # (each bone keeps its own axes)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    bpy.context.scene.render.fps = FPS
    rig.animation_data_create()
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    hip_h = rig.data.bones["hips"].head_local.z if "hips" in rig.data.bones else 0.5
    ua = rig.data.bones["upperarm.l"]
    ARM["down"] = math.degrees(math.atan2(ua.head_local.z - ua.tail_local.z, ua.tail_local.x - ua.head_local.x))
    for name, fn in CLIPS[cid].items():
        BASE.clear()
        if name == "drink_tea":  # (sitting as its own sit_ground sits)
            BASE.update(sample(rig, "sit_ground"))
        add_clip(rig, name, fn(), hip_h)
        print("CLIP", cid, name)
    k.export(path)


for a in sys.argv[sys.argv.index("--") + 1:]:
    build(a)
