"""The bare body, built like Hibi Town's chibi characters (the owner, 6 Dec: "the body shape needs to look similar to
HIBI Town's characters"; "build the empty body first, then the clothes").

  blender -b --factory-startup --python tools/blender/hibi_body.py --

Ported from Hibi Town's chibi kit (kayba/hibi-town/tools/art_pass_3/chibi_body.py, read only): its skeleton and
the sizes of its parts, in its own units (1x pixels of a 48 px frame: the figure is about 36.6 px tall). A round head
about 37% of the height with soft full cheeks and little ears, a small soft body with a round little tummy,
slightly longer legs, short arms and small round hands. Built in a T-pose on KayKit's Rig_Medium, its bones moved to
these joints; its walk and idle are Hibi Town's own (its 4 walk drawings at 8 fps, keyed from its joints). Its face is Hibi Town's small painted face (face_hibi). The whole body is one metaball mass, so every join
(neck, shoulders, hips, wrists, ankles) melts into a soft rounded fillet. No hair, no clothes, no face yet: the base everything is
built on. Hibi Town's hairstyles (hibi_hair.py) ride along as one mesh each ("Hair_<style>"); a character shows
one. Exported to assets/models/char_body_base.glb.
"""
import glob
import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402
import hibi_hair  # noqa: E402
import hibi_clothes  # noqa: E402

CACHE = os.path.expanduser("~/.cache/hibi-market-assets")
OUT = os.path.abspath("assets/models")
U = 2.3 / 36.6  # Blender units per Hibi Town pixel: the figure ends about 2.3 units tall (1.15 m at 0.5 in Godot)
SKIN = (0.99, 0.86, 0.76)


def v(r, up, f):
    """Hibi Town's (own right, up, forward) in pixels -> Blender (x, y, z): the figure faces -Y, its right is -X."""
    return Vector((-r * U, -f * U, up * U))


# Hibi Town's standing skeleton (chibi_body.pose(0)); arms laid out in a T for the rig
# The owner's reference (6 Dec, assets/models/anime boy 3d model, measured by slicing it): a young boy about 4.5
# heads tall: chin at 74% of the height, shoulders 68%, elbows 50%, wrists 38%, hips 40%, knees 18%, ankles 5.5%.
# The body below the head follows it (in Hibi Town's pixels, the figure still 36.6 tall); the head is the approved
# one, built where it always was (HEAD) and then shrunk onto the new neck (place_head).
PELVIS, CHEST, NECK, HEAD = v(0, 14.6, 0), v(0, 22.0, 0.1), v(0, 25.4, 0), v(0, 30.9, 0.2)
HIP_UP = 14.8
# (the head sits 1.3 px higher than Hibi Town's so a short neck shows under the chin: the owner's request)
HEAD_R = (7.6, 7.05, 6.95)       # its head ellipsoid (r, up, f)
# the owner (6 Dec): "make the head smaller, it is too big for the body", then the reference's proportions: the whole
# head (skull, cheeks, ears, face, every hairstyle) is scaled as one from its chin (HEAD_PIVOT, where it was built)
# onto the new chin (HEAD_CHIN), so the approved look stays the same: chin at 74%, crown at 96% of the height
HEAD_SCALE = 0.58
HEAD_PIVOT = (0.0, 23.95, 1.25)
HEAD_CHIN = (0.0, 27.1, 0.75)
JAW_C, JAW_R = (0, -2.15, 1.05), (6.1, 4.8, 5.75)   # the soft full cheeks
SHOULDER = (3.0, 24.3)
UPPER_ARM, FORE_ARM = 5.4, 4.3   # the arm's lengths
HIP_R, KNEE_UP, ANKLE_UP, LEG_R = 1.45, 6.8, 2.0, 1.55
# the old chibi's joints, which Hibi Town's poses are written in (they're turned into directions: _set_pose)
OLD_SHOULDER, OLD_HIP_R, OLD_HIP_UP = (3.5, 20.3), 1.85, 12.2


# --- one smooth mass: metaballs melt every part into the next (soft rounded joins, no seams) -----

META_RES = 0.03
META_THRESHOLD = 0.6
META_STIFFNESS = 2.0


def _meta_extent(kind):
    """How big a metaball element of size 1 comes out, so parts can be sized exactly: for "ellipsoid" one element,
    for "chain" a row of balls (their fields add up)."""
    mball = bpy.data.metaballs.new("Probe")
    mball.resolution, mball.threshold = 0.02, META_THRESHOLD
    obj = bpy.data.objects.new("Probe", mball)
    bpy.context.scene.collection.objects.link(obj)
    if kind == "ellipsoid":
        e = mball.elements.new(type="ELLIPSOID")
        e.radius, e.stiffness = 1.0, META_STIFFNESS
        e.size_x = e.size_y = e.size_z = 1.0
    else:
        for i in range(-12, 13):
            e = mball.elements.new(type="BALL")
            e.co, e.radius, e.stiffness = (i * CHAIN_STEP, 0, 0), 1.0, META_STIFFNESS
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    probe = bpy.context.view_layer.objects.active
    if kind == "ellipsoid":
        size = max(abs(vv.co.z) for vv in probe.data.vertices)
    else:
        size = max(abs(vv.co.z) for vv in probe.data.vertices if abs(vv.co.x) < 0.5)
    bpy.data.objects.remove(probe, do_unlink=True)
    return size


CHAIN_STEP = 0.45  # balls along a limb, spaced by this fraction of their radius


def body_mass(skin):
    """Hibi Town's whole bare body as one metaball mass: the skull and the full cheeks, little ears, the neck, the
    torso through its rings, arms and legs as chains of balls, small round hands and feet. Every join melts into a
    soft rounded fillet. Sized from Hibi Town's numbers, corrected by how big metaball shapes come out."""
    k_ell = _meta_extent("ellipsoid")
    k_chain = _meta_extent("chain")
    # two families that do not melt into each other: the head (skull, cheeks, ears) sits on a slim neck that
    # belongs to the body (metaballs only blend within one family)
    head_ball = bpy.data.metaballs.new("HeadMass")
    head_ball.resolution, head_ball.threshold = META_RES, META_THRESHOLD
    head_obj = bpy.data.objects.new("HeadMass", head_ball)
    bpy.context.scene.collection.objects.link(head_obj)
    mball = bpy.data.metaballs.new("BodyMass")
    mball.resolution, mball.threshold = META_RES, META_THRESHOLD
    obj = bpy.data.objects.new("BodyMass", mball)
    bpy.context.scene.collection.objects.link(obj)

    def blob(centre, radii, stiffness=META_STIFFNESS, into=None):  # radii in pixels (r, up, f)
        e = (into or mball).elements.new(type="ELLIPSOID")
        e.co, e.radius, e.stiffness = centre, 1.0, stiffness
        e.size_x, e.size_y, e.size_z = radii[0] * U / k_ell, radii[2] * U / k_ell, radii[1] * U / k_ell

    def limb(path, radii):  # a smooth chain of balls along points (Blender space), radius per point (pixels)
        for i in range(len(path) - 1):
            a, b = path[i], path[i + 1]
            ra, rb = radii[i] * U / k_chain, radii[i + 1] * U / k_chain
            n = max(2, int((b - a).length / (min(ra, rb) * CHAIN_STEP)))
            for s_ in range(n + (1 if i == len(path) - 2 else 0)):
                t = s_ / n
                e = mball.elements.new(type="BALL")
                e.co, e.radius, e.stiffness = a.lerp(b, t), ra * (1 - t) + rb * t, META_STIFFNESS

    blob(HEAD, HEAD_R, into=head_ball)
    blob(HEAD + v(*JAW_C), JAW_R, into=head_ball)
    limb([NECK + v(0, -1.0, 0), v(0, 28.6, -0.1)], [0.82, 0.78])  # a slim neck, up into the (placed) head
    # the reference boy's slim young torso (hips, waist, chest, the shoulders' top, the neck's base)
    rings = [((0, 13.0, 0), 2.6, 1.95), ((0, 14.8, 0), 2.95, 2.05), ((0, 17.6, 0.1), 2.6, 1.85),
             ((0, 21.0, 0.1), 2.9, 1.95), ((0, 23.5, 0.0), 2.8, 1.75), ((0, 24.9, 0.0), 1.05, 0.95)]
    # the torso: many close pieces following Hibi Town's rings (an even, soft little column: no waist, no chest)
    for (c0, w0, d0), (c1, w1, d1) in zip(rings, rings[1:]):
        steps = max(2, int((c1[1] - c0[1]) / 0.5))
        for i in range(steps):
            t = i / steps
            centre = v(0, c0[1] + (c1[1] - c0[1]) * t, c0[2] + (c1[2] - c0[2]) * t)
            w, d = w0 + (w1 - w0) * t, d0 + (d1 - d0) * t
            e = mball.elements.new(type="ELLIPSOID")
            e.co, e.radius, e.stiffness = centre, 1.0, META_STIFFNESS
            e.size_x, e.size_y, e.size_z = w * U / k_chain, d * U / k_chain, d * U / k_chain
    for sg in (1, -1):  # sg +1 = its right (-X)
        blob(HEAD + v(sg * 7.7, -1.1, -0.3), (1.2, 1.65, 1.3), stiffness=3.0, into=head_ball)
        shoulder = v(sg * SHOULDER[0], SHOULDER[1], 0)
        elbow = v(sg * (SHOULDER[0] + UPPER_ARM), SHOULDER[1], 0)
        hand = v(sg * (SHOULDER[0] + UPPER_ARM + FORE_ARM), SHOULDER[1], 0)
        limb([shoulder + v(-sg * 0.5, -0.3, 0), elbow, hand], [1.05, 0.86, 0.74])
        blob(hand + v(sg * 0.75, 0, 0), (1.05, 0.95, 0.72))
        hip, knee, ankle = v(sg * HIP_R, HIP_UP, 0), v(sg * LEG_R, KNEE_UP, 0), v(sg * LEG_R, ANKLE_UP, 0)
        limb([hip, knee, ankle], [1.55, 1.12, 0.86])
        blob(ankle + v(sg * 0.05, -1.05, 0.85), (1.0, 0.8, 1.75))
    meshes = []
    for o in (head_obj, obj):
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.convert(target="MESH")
        meshes.append(bpy.context.view_layer.objects.active)
    for vv in meshes[0].data.vertices:  # the head onto the new neck before anything is weighted or laid on it
        vv.co = place(meshes[0].matrix_world @ vv.co)
    for m, share in ((meshes[0], HEAD_TRIANGLES), (meshes[1], BODY_TRIANGLES - HEAD_TRIANGLES)):
        bpy.ops.object.select_all(action="DESELECT")  # each its own share (the head was built big, then shrunk)
        bpy.context.view_layer.objects.active = m
        m.select_set(True)
        dec = m.modifiers.new("Budget", "DECIMATE")
        dec.ratio = min(1.0, share / max(1, sum(len(p.vertices) - 2 for p in m.data.polygons)))
        bpy.ops.object.modifier_apply(modifier="Budget")
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[1]
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.name = "Body"
    for f in whole.data.polygons:
        f.use_smooth = True
    whole.data.materials.clear()
    whole.data.materials.append(skin)
    return whole


HEAD_TRIANGLES = 1250  # of the body's, for the head (skull, cheeks, ears)
BODY_TRIANGLES = 3300  # the bare body's share of a customer's 3-6k (clothes cover most of it; the hair has 2,550)


def face_material(atlas):
    """"Face__<atlas>": the painted face (expression atlas, asset-pipeline 6.3), embedded in the model."""
    m = bpy.data.materials.new("Face__" + atlas)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.abspath(os.path.join("assets/textures/faces", atlas + ".png")))
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return m


def face(body_obj, rig, atlas="face_hibi"):
    """The painted face laid on the front of the head (Hibi Town's small features sit low on the big round face),
    following the head bone."""
    width = 2 * HEAD_R[0] * U * 0.98 * HEAD_SCALE
    hc = place(HEAD)
    plane = k.face_plane("Face", face_material(atlas), (width, width), place(Vector((0.0, HEAD.y - 1.0, HEAD.z - 0.08))),
                         width * 1.3, hc, onto=body_obj, gap=0.012 * HEAD_SCALE)
    plane.parent = rig
    plane.vertex_groups.new(name="head").add(range(len(plane.data.vertices)), 1.0, "REPLACE")
    plane.modifiers.new("Rig", "ARMATURE").object = rig
    return plane


def place(co):
    """Where a point of the head as built goes: scaled by HEAD_SCALE from its chin onto the new chin."""
    return v(*HEAD_CHIN) + (co - v(*HEAD_PIVOT)) * HEAD_SCALE


def shrink_head(others):
    """Places what was built on the head where it was (the hairstyles) onto the new head (place)."""
    for o in others:
        for vv in o.data.vertices:
            vv.co = place(vv.co)


def hair_over_ears(hair, room=0.7):
    """Hair near an ear is lifted over it (radially out of a slightly bigger ear), for any hairstyle: the ear's
    a little blob standing off the skull, and flat locks lying on the head would cut through it."""
    for sg in (1, -1):
        c = place(v(sg * 7.7, 29.8, -0.1))
        radii = Vector(((1.2 + room) * U, (1.3 + room) * U, (1.65 + room) * U)) * HEAD_SCALE  # Blender x, y, z
        for vv in hair.data.vertices:
            d = vv.co - c
            q = Vector((d.x / radii.x, d.y / radii.y, d.z / radii.z))
            if 1e-6 < q.length < 1.0:
                vv.co = c + d / q.length


def head_size():
    """The head's centre and radii (pixels) after shrinking."""
    c = tuple(HEAD_CHIN[i] + ((0.0, 30.9, 0.2)[i] - HEAD_PIVOT[i]) * HEAD_SCALE for i in range(3))
    return c, tuple(x * HEAD_SCALE for x in HEAD_R)


def kaykit_rig():
    """KayKit's Rig_Medium (from its Rogue, meshes removed), its bones moved onto Hibi Town's joints (T-pose)."""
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
    joints = {"hips": (PELVIS - v(0, 1.0, 0), PELVIS + v(0, 2.0, 0)), "spine": (PELVIS + v(0, 2.0, 0), CHEST),
              "chest": (CHEST, NECK), "head": (NECK, NECK + v(0, 3.0, 0))}
    for sg, s in ((1, "r"), (-1, "l")):
        sh = v(sg * SHOULDER[0], SHOULDER[1], 0)
        el = v(sg * (SHOULDER[0] + UPPER_ARM), SHOULDER[1], 0)
        wr = v(sg * (SHOULDER[0] + UPPER_ARM + FORE_ARM - 0.6), SHOULDER[1], 0)
        ha = v(sg * (SHOULDER[0] + UPPER_ARM + FORE_ARM), SHOULDER[1], 0)
        joints.update({f"upperarm.{s}": (sh, el), f"lowerarm.{s}": (el, wr), f"wrist.{s}": (wr, ha),
                       f"hand.{s}": (ha, ha + v(sg * 1.0, 0, 0))})
        hip, kn, an = v(sg * HIP_R, HIP_UP, 0), v(sg * LEG_R, KNEE_UP, 0), v(sg * LEG_R, ANKLE_UP, 0)
        toe = an + v(0, -0.6, 1.6)
        joints.update({f"upperleg.{s}": (hip, kn), f"lowerleg.{s}": (kn, an), f"foot.{s}": (an, toe), f"toes.{s}": (toe, toe + v(0, 0, 1.2))})
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for name, (head, tail) in joints.items():
        if name in eb:
            eb[name].head, eb[name].tail = head, tail
    root = eb.get("root")
    if root:
        root.head, root.tail = Vector((0, 0, 0)), PELVIS - v(0, 1.0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# --- Hibi Town's walk and idle (chibi_body.pose: 4 walk drawings at 8 fps; the game's character_rig.gd) -----

WALK_FRAMES = 3   # Blender frames (24 fps) between Hibi Town's walk drawings: 4 drawings x 3 = a 0.5 s step cycle


def hibi_pose(col):
    """Hibi Town's joints for one sheet column (0 standing, 1-4 walking, 5 on a seat, 6 cross-legged), in its
    pixels (own right, up, forward); "shift" moves the body (pelvis to head), "head" tilts or lifts the head."""
    walk = 1 <= col <= 4
    i = col - 1
    s_ = (1.0, 0.0, -1.0, 0.0)[i] if walk else 0.0       # + : the right leg forward
    bob = (0.0, 0.55, 0.0, 0.55)[i] if walk else 0.0
    drop = {5: 5.4, 6: 10.4}.get(col, 0.0)               # sitting: everything above the hips lower
    up = bob - drop
    j = {"shift": (0.0, up, 0.0), "head": (0.0, 0.15 if walk and i in (1, 3) else 0.0, 0.0)}
    for side, sg in (("l", -1), ("r", 1)):
        lift = 1.0 if walk and ((side == "l" and i == 1) or (side == "r" and i == 3)) else 0.0
        sw = -s_ * sg  # the arm swings against its leg
        j[side + "_elbow"] = (sg * 4.8, 16.4 + up, -0.35 + sw * 1.5)
        j[side + "_hand"] = (sg * 5.25, 13.0 + up, 0.7 + sw * 2.9)
        if col == 5:  # on a seat: thighs forward, shins down, hands on the knees
            j[side + "_knee"], j[side + "_ankle"] = (sg * 2.0, 6.5, 4.9), (sg * 2.0, 1.35, 5.2)
            j[side + "_hand"], j[side + "_elbow"] = (sg * 3.2, 8.0, 3.4), (sg * 4.5, 12.0, 1.1)
        elif col == 6:  # cross-legged on the ground
            j[side + "_knee"] = (sg * 5.0, 1.8, 2.8)
            j[side + "_ankle"] = (-sg * 1.4, 1.25, 4.3 + (0.5 if sg > 0 else 0.0))
            j[side + "_hand"], j[side + "_elbow"] = (sg * 4.6, 3.9, 3.0), (sg * 5.0, 7.6, 1.0)
        else:
            fwd = sg * s_ * 2.7
            j[side + "_knee"] = (sg * 1.95, 6.3 + up * 0.5 + lift * 0.9, fwd * 0.55 + lift * 1.0)
            j[side + "_ankle"] = (sg * 1.95, 1.3 + lift * 1.1, fwd + lift * 0.3)
    return j


def hibi_action(name):
    """One action pose (Hibi Town's chibi_body._action_pose, plus eating and drinking in the same manner: hands at
    the face come in front of it, where they show), from the standing pose."""
    j = hibi_pose(0)

    def arm(side, elbow, hand):
        j[side + "_elbow"], j[side + "_hand"] = elbow, hand
    if name in ("wave_a", "wave_b"):
        arm("r", (6.4, 22.4, 0.4), (8.0, 26.6, 0.6) if name == "wave_a" else (9.2, 25.0, 0.8))
    elif name in ("cheer_a", "cheer_b"):
        hop = 1.0 if name == "cheer_b" else 0.0
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 6.4, 22.6 + hop, 0.4), (sg * 8.8, 26.0 + hop, 0.6))
        if hop:
            j["shift"] = (0.0, 1.0, 0.0)
            for k in ("l_knee", "r_knee", "l_ankle", "r_ankle"):
                j[k] = (j[k][0], j[k][1] + 1.0, j[k][2])
    elif name == "pray":
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 3.8, 16.8, 3.2), (sg * 0.45, 19.8, 5.4))  # palms together before the chest
        j["head"] = (0.0, -0.6, 0.6)  # a gentle bow
    elif name in ("dance_a", "dance_b"):
        sg = 1 if name == "dance_a" else -1
        up_side, down_side = ("r", "l") if sg > 0 else ("l", "r")
        su = 1 if up_side == "r" else -1
        arm(up_side, (su * 6.4, 22.4, 0.4), (su * 8.8, 25.6, 0.6))
        arm(down_side, (-su * 5.6, 17.2, 1.2), (-su * 8.0, 15.4, 2.0))
        j["shift"] = (sg * 0.75, 0.0, 0.0)
        j["head"] = (sg * 0.3, 0.0, 0.0)
        kx, ky, kz = j[up_side + "_knee"]
        j[up_side + "_knee"] = (kx, ky + 1.2, kz + 1.4)
        ax, ay, az = j[up_side + "_ankle"]
        j[up_side + "_ankle"] = (ax, ay + 1.6, az + 0.6)
    elif name == "laugh":
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 5.0, 15.8, 2.8), (sg * 2.4, 14.6, 5.4))  # hands on the tummy
        j["head"] = (0.0, 0.5, -0.7)  # head tipped back
    elif name == "cry":
        for side, sg in (("l", -1), ("r", 1)):
            arm(side, (sg * 4.6, 20.4, 5.0), (sg * 2.4, 27.0, 8.4))  # hands to the eyes
        j["head"] = (0.0, -0.5, 0.4)
    elif name in ("eat_hold", "eat_bite"):  # a treat in the right hand, the left hand under it
        arm("l", (-4.2, 16.6, 3.0), (-1.4, 17.4, 5.8))
        if name == "eat_hold":
            arm("r", (4.6, 16.8, 3.0), (1.8, 18.2, 6.0))
        else:
            arm("r", (4.4, 19.8, 4.2), (0.9, 23.6, 7.6))  # up to the mouth, in front of the face
            j["head"] = (0.0, -0.2, 0.4)
    elif name in ("drink_low", "drink_sip"):  # a cup in both hands
        if name == "drink_low":
            for side, sg in (("l", -1), ("r", 1)):
                arm(side, (sg * 4.2, 16.8, 3.2), (sg * 1.0, 18.2, 6.0))
        else:
            for side, sg in (("l", -1), ("r", 1)):
                arm(side, (sg * 4.0, 20.2, 4.6), (sg * 0.9, 24.2, 7.4))
            j["head"] = (0.0, 0.4, -0.6)  # head tipped back a little to sip
    return j


# Actions as Hibi Town plays them (body_animator.DRAWN: its poses in turn, seconds each), plus eat and drink.
ACTIONS = {
    "wave": (["wave_a", "wave_b"], 0.3), "clap": (["pray", "cheer_a"], 0.25), "pray": (["pray"], 1.0),
    "dance": (["dance_a", "dance_b"], 0.4), "cheer": (["cheer_a", "cheer_b"], 0.3), "laugh": (["laugh"], 0.5),
    "cry": (["cry"], 0.5), "eat": (["eat_hold", "eat_bite"], 0.5), "drink": (["drink_low", "drink_sip", "drink_sip"], 0.6),
}


def _aim(rig, bone, target):
    """Turns a posed bone (about its head) so its tail points at `target` (armature space)."""
    bpy.context.view_layer.update()
    pb = rig.pose.bones[bone]
    head, tail = pb.head.copy(), pb.tail.copy()
    turn = (tail - head).rotation_difference(target - head).to_matrix().to_4x4()
    pb.matrix = Matrix.Translation(head) @ turn @ Matrix.Translation(-head) @ pb.matrix
    bpy.context.view_layer.update()


def _set_pose(rig, j):
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.context.view_layer.update()
    r, up, f = j["shift"]
    if up < -2.0:  # sitting: the hips come down to the same seat as before (longer legs, the same seat height)
        up = OLD_HIP_UP + up - HIP_UP
    rig.pose.bones["hips"].location = (-r * U, up * U, f * U)  # hips bone: local X right->-r, Y up, Z forward
    hr, hup, hf = j["head"]
    head = rig.pose.bones["head"]
    head.location = (0, max(hup, 0.0) * U * 0.6, 0)
    # a nod (forward) or a tip back, and a little tilt to the side, as rotations about the neck
    head.rotation_quaternion = (Quaternion((1, 0, 0), math.atan2(hf, 5.0)) @ Quaternion((0, 0, 1), math.atan2(-hr, 5.0)))
    bpy.context.view_layer.update()
    # Hibi Town's poses are written for the old chibi's joints: each limb is aimed the same way from its own joint,
    # whatever its new length
    old_r, old_up, old_f = j["shift"]
    for side, sg in (("r", 1), ("l", -1)):
        sh = Vector((sg * OLD_SHOULDER[0] + old_r, OLD_SHOULDER[1] + old_up, old_f))
        hip = Vector((sg * OLD_HIP_R + old_r, OLD_HIP_UP + old_up, old_f))
        el, ha = Vector(j[side + "_elbow"]), Vector(j[side + "_hand"])
        kn, an = Vector(j[side + "_knee"]), Vector(j[side + "_ankle"])
        for bone, d in ((f"upperarm.{side}", el - sh), (f"lowerarm.{side}", ha - el),
                        (f"upperleg.{side}", kn - hip), (f"lowerleg.{side}", an - kn), (f"foot.{side}", Vector((0, -0.6, 1.6)))):
            bpy.context.view_layer.update()
            _aim(rig, bone, rig.pose.bones[bone].head + v(*d))


def _key_all(rig, frame):
    for pb in rig.pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def _new_action(rig, name):
    rig.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    return act


def _to_track(rig, act):
    track = rig.animation_data.nla_tracks.new()
    track.name = act.name
    strip = track.strips.new(act.name, 0, act)
    if hasattr(strip, "action_slot") and len(act.slots):
        strip.action_slot = act.slots[0]
    track.mute = True
    rig.animation_data.action = None


def hibi_actions(rig):
    """The walk: Hibi Town's four walk drawings as keys, 3 frames apart (its 8 fps), looping in 0.5 s, the body
    bobbing on the passing steps. Idle, sit (on a seat), sit_ground (cross-legged): its poses with a slow, small
    breath. The actions (ACTIONS): its poses in turn at its timings."""
    bpy.context.scene.render.fps = 24
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    act = _new_action(rig, "walk")
    for n, col in enumerate((1, 2, 3, 4, 1)):
        _set_pose(rig, hibi_pose(col))
        _key_all(rig, n * WALK_FRAMES)
    _to_track(rig, act)
    for name, col in (("idle", 0), ("sit", 5), ("sit_ground", 6)):  # standing or sitting, with a slow, small breath
        act = _new_action(rig, name)
        for frame, breath in ((0, 0.0), (24, 0.12), (48, 0.0)):
            j = hibi_pose(col)
            j["shift"] = (j["shift"][0], j["shift"][1] + breath, j["shift"][2])
            _set_pose(rig, j)
            _key_all(rig, frame)
        _to_track(rig, act)
    for name, (poses, seconds) in ACTIONS.items():
        act = _new_action(rig, name)
        step = max(1, round(seconds * 24))
        frames = poses + [poses[0]]
        if len(poses) == 1:  # a held pose: settle into it and breathe
            frames = [poses[0], poses[0], poses[0]]
            step = 24
        for n, pose_name in enumerate(frames):
            j = hibi_action(pose_name)
            if len(poses) == 1 and n == 1:
                j["shift"] = (j["shift"][0], j["shift"][1] + 0.15, j["shift"][2])
            _set_pose(rig, j)
            _key_all(rig, n * step)
        _to_track(rig, act)
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")


def main():
    k.reset()
    rig = kaykit_rig()
    skin = k.mat("Skin", SKIN, soft="skin")
    whole = body_mass(skin)
    bpy.ops.object.select_all(action="DESELECT")
    whole.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    face_obj = face(whole, rig)
    hairs = hibi_hair.build_all(rig, (0.0, 30.9, 0.2), HEAD_R, v, U)
    print(f"hairstyles: {len(hairs)} ({', '.join(h.name for h in hairs)})")
    shrink_head(hairs)
    head_c, head_r = head_size()
    tris = sum(len(p.vertices) - 2 for p in whole.data.polygons)
    top = max((whole.matrix_world @ vv.co).z for vv in whole.data.vertices)
    parts, outfits = hibi_clothes.build_all(whole, rig, v, U, head_c, head_r)
    body_ = hibi_clothes.Body(whole, rig, v, U, head_c, head_r)
    for h in hairs:  # hair lies over the head and ears, never under the skin
        hibi_clothes.push_out(body_, h, margin=0.12)
        hair_over_ears(h)
    for name, part in parts.items():
        print(f"  Body_{name}: {sum(len(q.vertices) - 2 for q in part.data.polygons)} triangles")
    bpy.data.objects.remove(whole)  # the parts replace it
    hibi_actions(rig)
    print(f"char_body_base: {tris} triangles, {top:.2f} units tall")
    k.export(os.path.join(OUT, "char_body_base.glb"))


if __name__ == "__main__":
    main()
