"""The owner, 12 Dec, after animals_cute.py: "the animals look too round, not detailed enough, not the realistic style
of the crops and trees; make the joins of the body smoother; the actions need to look real; right now it looks ugly
and AI generated". So an animal is no longer parts pushed into each other, turned like sticks:
- one body: metaballs melted into a single smooth surface (chest, barrel, hips, withers and hook bones, neck,
  skull, muzzle and jaw, every leg in its real segments: forearm, knee, cannon, fetlock; thigh, stifle, hock), so a
  shoulder or a hip flows into the body; ears, horns and eyes their own small shapes fixed to the head;
- painted like the crops and trees: its markings by where they are on the body (patches, a muzzle, hooves, a
  tail's tuft), fine fur strands along the body, darker along the back and paler below, the crops' light baked in;
- a skeleton (spine, neck, head, ears, tail, each leg in three bones) and automatic weights, so it bends where an
  animal bends;
- real actions keyframed here: idle (breathing, ear flicks, the tail swishing, the head looking about), walk (the
  legs in a lateral walk's order, each bending at the knee and the hock, the body rising and swaying, the head
  nodding), eat (the head down to the grass, biting and chewing), sleep (lying down, legs folded, the head resting).
The game plays them (AnimalMotion with an AnimationPlayer); bugs keep their moving parts (animals_cute.py).

  ICON_OUT=assets/models/animals blender -b --factory-startup --python tools/blender/animals_rig.py -- [ids]

Front -Y in Blender (+Z in Godot), standing on z = 0, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Quaternion, Vector, noise  # noqa: E402

OUT = os.path.abspath(os.path.expanduser(os.environ.get("ICON_OUT", "~/.cache/hibi-market-test-copy/assets/models/animals")))
FPS = 24


def rgb(r, g, b):
    return Vector((r / 255.0, g / 255.0, b / 255.0))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS


# --- the body: metaballs melted into one surface ---------------------------------------------------------------------

class Meta:
    """A metaball body built from soft shapes; `mesh()` melts them into one smooth mesh."""

    def __init__(self, name, resolution=0.018):
        self.mb = bpy.data.metaballs.new(name)
        self.mb.resolution = resolution
        self.mb.render_resolution = resolution
        self.mb.threshold = 0.6
        self.ob = bpy.data.objects.new(name, self.mb)
        bpy.context.scene.collection.objects.link(self.ob)

    def ball(self, at, r, stiff=2.0, size=(1.0, 1.0, 1.0), rot=None):
        e = self.mb.elements.new(type="ELLIPSOID")
        e.co = Vector(at)
        e.radius = r
        e.size_x, e.size_y, e.size_z = size
        e.stiffness = stiff
        if rot is not None:
            e.rotation = rot
        return e

    def limb(self, a, b, r, stiff=2.0):
        """A capsule from a to b (radius r)."""
        a, b = Vector(a), Vector(b)
        d = b - a
        e = self.mb.elements.new(type="CAPSULE")
        e.co = (a + b) * 0.5
        e.radius = r
        e.size_x = d.length * 0.5
        e.stiffness = stiff
        e.rotation = Vector((1, 0, 0)).rotation_difference(d.normalized())
        return e

    def chain(self, pts, radii, stiff=2.0, knobs=()):
        """Capsules joint to joint (smooth, no lumps); `knobs`: the joints that show (a knee, a hock), slightly."""
        for i in range(len(pts) - 1):
            self.limb(pts[i], pts[i + 1], (radii[i] + radii[i + 1]) * 0.5, stiff)
        for i in knobs:
            self.ball(pts[i], radii[i] * 0.95, stiff * 0.8)

    def mesh(self, smooth=6):
        bpy.context.view_layer.objects.active = self.ob
        self.ob.select_set(True)
        bpy.ops.object.convert(target="MESH")
        ob = bpy.context.view_layer.objects.active
        md = ob.modifiers.new("Smooth", "CORRECTIVE_SMOOTH")  # (melted shapes: no ridges where they meet)
        md.iterations = smooth
        md.smooth_type = "LENGTH_WEIGHTED"
        md.use_only_smooth = False
        bpy.ops.object.modifier_apply(modifier=md.name)
        for p in ob.data.polygons:
            p.use_smooth = True
        return ob


def surface(body, inside, direction, sink=0.0):
    """Where a ray from `inside` (a point within the body) along `direction` leaves the body's real surface (the melted
    metaballs are smaller than their radii): there, `sink` metres back in. Eyes, ears and horns are set on it."""
    inside = Vector(inside)
    d = Vector(direction).normalized()
    mw = body.matrix_world
    inv = mw.inverted()
    far = inside + d * 3.0  # (cast from outside back in: the first face met is the outer surface)
    ok, loc, nrm, _ = body.ray_cast(inv @ far, (inv.to_3x3() @ -d).normalized())
    if not ok:
        return inside
    return (mw @ loc) - d * sink


def solid(name, ob, group, colour_fn):
    """A small separate part (an eye, a horn, an ear) bound to one bone (its vertex group) and painted by colour_fn."""
    ob.name = name
    vg = ob.vertex_groups.new(name=group)
    vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def uv_ball(at, r, sc=(1, 1, 1), segs=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, radius=r, location=at)
    ob = bpy.context.active_object
    for v in ob.data.vertices:
        v.co = Vector((v.co.x * sc[0], v.co.y * sc[1], v.co.z * sc[2]))
    return ob


def cone(a, b, r0, r1, segs=24, bend=None):
    """A tapered horn from a to b (bent towards `bend` at its middle)."""
    bm = bmesh.new()
    a, b = Vector(a), Vector(b)
    rings = []
    n = 10
    for i in range(n + 1):
        t = i / n
        p = a.lerp(b, t)
        if bend is not None:
            p = p + Vector(bend) * math.sin(t * math.pi) * 0.5 * t
        d = (b - a).normalized()
        side = d.cross(Vector((0, 0, 1)))
        if side.length < 0.2:
            side = d.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(d)
        r = r0 + (r1 - r0) * t
        rings.append([bm.verts.new(p + (side * math.cos(j / segs * math.tau) + up * math.sin(j / segs * math.tau)) * r) for j in range(segs)])
    for i in range(n):
        for j in range(segs):
            bm.faces.new((rings[i][j], rings[i][(j + 1) % segs], rings[i + 1][(j + 1) % segs], rings[i + 1][j]))
    tip = bm.verts.new(b)
    for j in range(segs):
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % segs], tip))
    me = bpy.data.meshes.new("cone")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("cone", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def leaf(base, tip, width, thick, cup=0.3, segs=20):
    """An ear: a leaf from base to tip, thin, cupped (its front hollow)."""
    base, tip = Vector(base), Vector(tip)
    d = tip - base
    L = d.length
    fwd = d.normalized()
    side = fwd.cross(Vector((0, 1, 0)))
    if side.length < 0.2:
        side = fwd.cross(Vector((1, 0, 0)))
    side.normalize()
    nrm = side.cross(fwd).normalized()
    bm = bmesh.new()
    rows = 12
    grid = []
    for i in range(rows + 1):
        t = i / rows
        w = width * math.sin(math.pi * min(1.0, t * 0.92 + 0.08)) * (1.0 - 0.25 * t)
        row = []
        for j in range(segs + 1):
            s = -1.0 + 2.0 * j / segs
            for face in (1, -1):
                pass
            p = base + fwd * (t * L) + side * (s * w * 0.5) + nrm * (cup * w * (s * s - 0.5) * 0.5)
            row.append(p)
        grid.append(row)
    top = [[bm.verts.new(p + nrm * thick * 0.5) for p in row] for row in grid]
    bot = [[bm.verts.new(p - nrm * thick * 0.5) for p in row] for row in grid]
    for i in range(rows):
        for j in range(segs):
            bm.faces.new((top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j]))
            bm.faces.new((bot[i][j], bot[i + 1][j], bot[i + 1][j + 1], bot[i][j + 1]))
    for i in range(rows):
        for edge in ((0, 0), (segs, segs)):
            j = edge[0]
            bm.faces.new((top[i][j], top[i + 1][j], bot[i + 1][j], bot[i][j]) if j == 0 else (top[i][j], bot[i][j], bot[i + 1][j], top[i + 1][j]))
    for j in range(segs):
        bm.faces.new((top[0][j], bot[0][j], bot[0][j + 1], top[0][j + 1]))
        bm.faces.new((top[rows][j], top[rows][j + 1], bot[rows][j + 1], bot[rows][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("ear")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("ear", me)
    bpy.context.scene.collection.objects.link(ob)
    ob["ear_nrm"] = tuple(nrm)
    return ob


# --- painting: like the crops and trees -------------------------------------------------------------------------------

SUN = Vector((-0.4, -0.5, 0.77)).normalized()


def _smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / max(1e-6, b - a)))
    return t * t * (3 - 2 * t)


def paint(ob, colour_at, height, strand=260.0, seed=0.0):
    """Vertex colours: the animal's own colour at each point (colour_at(p, n) -> rgb), fine fur strands along the
    body, a gentle darker back and paler belly, soft occlusion low down and in creases, the crops' light (sun side
    warm and bright, the far side cooler) baked in."""
    me = ob.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    mw = ob.matrix_world
    nm = mw.to_3x3()
    normals = [Vector(n.vector) for n in me.corner_normals]
    sv = Vector((seed, seed * 1.3, seed * 0.7))
    for li, loop in enumerate(me.loops):
        p = mw @ me.vertices[loop.vertex_index].co
        n = (nm @ normals[li]).normalized()
        c = Vector(colour_at(p, n))
        strands = noise.noise(Vector((p.x * strand, p.y * strand * 0.22, p.z * strand)) + sv)  # (hair lies along the body)
        fine = noise.noise(p * strand * 2.3 + sv)
        clump = noise.noise(p * strand * 0.08 + sv)
        c = c * (1.0 + 0.05 * strands + 0.03 * fine + 0.04 * clump)
        h = max(0.0, min(1.0, p.z / max(0.05, height)))
        occl = 0.72 + 0.28 * _smooth(0.0, 0.55, h) * (0.6 + 0.4 * max(0.0, n.z + 0.3))
        d = n.dot(SUN)
        light = occl * (0.8 + 0.32 * max(0.0, min(1.0, d * 1.3 + 0.3)))
        c = c * light
        c = c.lerp(c * Vector((0.94, 0.97, 1.06)), 0.5 * max(0.0, -d))  # (cool shade)
        attr.data[li].color_srgb = (min(1.0, max(0.0, c.x)), min(1.0, max(0.0, c.y)), min(1.0, max(0.0, c.z)), 1.0)
    me.color_attributes.active_color = attr


def material():
    m = bpy.data.materials.get("Animal__vcol__fur")  # (ToonMaterials: its colour times the painted vertex colours)
    if m is None:
        m = bpy.data.materials.new("Animal__vcol__fur")
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.85
    return m


# --- the skeleton ------------------------------------------------------------------------------------------------------

def armature(bones):
    """bones: [(name, head, tail, parent)]. Returns the armature object."""
    arm = bpy.data.armatures.new("Rig")
    ob = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}
    for name, head, tail, parent in bones:
        b = arm.edit_bones.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = 0.0
        if parent:
            b.parent = made[parent]
            b.use_connect = False
        made[name] = b
    # (every bone's x axis sideways, so a bend forward or back is a turn round x)
    for b in arm.edit_bones:
        b.align_roll(Vector((0, 0, 1)) if abs((b.tail - b.head).normalized().z) < 0.8 else Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ob.pose.bones:
        pb.rotation_mode = "XYZ"
    return ob


def bind(body, extras, rig):
    """The body bound with automatic weights; the extras (eyes, ears, horns) already in their bone's group."""
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    bpy.ops.object.select_all(action="DESELECT")
    for e in extras:
        e.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = "Body"
    return ob


# --- actions -----------------------------------------------------------------------------------------------------------

class Act:
    """Keys for one action: key(frame, bone, euler xyz radians) and key_loc(frame, bone, offset); cyclic: last = first."""

    def __init__(self, rig, name, frames):
        self.rig = rig
        self.frames = frames
        self.action = bpy.data.actions.new(name)
        self.action.use_fake_user = True
        rig.animation_data_create()
        rig.animation_data.action = self.action
        for pb in rig.pose.bones:
            pb.rotation_euler = (0, 0, 0)
            pb.location = (0, 0, 0)

    def rot(self, f, bone, e):
        pb = self.rig.pose.bones[bone]
        pb.rotation_euler = e
        pb.keyframe_insert("rotation_euler", frame=f)

    def loc(self, f, bone, v):
        pb = self.rig.pose.bones[bone]
        pb.location = v
        pb.keyframe_insert("location", frame=f)

    def done(self):
        track = self.rig.animation_data.nla_tracks.new()
        track.name = self.action.name
        track.strips.new(self.action.name, 1, self.action)
        self.rig.animation_data.action = None


def quad_actions(rig, legs, spec):
    """The four-legged actions. legs: {"FL": (upper, lower, foot), ...}; spec: swing, lift, nod, eat_drop."""
    sw = spec.get("swing", 0.32)
    walk = Act(rig, "walk", 24)
    order = {"BL": 0.0, "FL": 0.25, "BR": 0.5, "FR": 0.75}  # (a lateral walk: hind, fore on the same side, then the other)
    for f in range(0, 25, 2):
        t = f / 24.0
        for k, (up, lo, ft) in legs.items():
            ph = (t + order[k]) % 1.0
            stance = ph < 0.62
            a = math.cos(ph / 0.62 * math.pi) * sw if stance else -math.cos((ph - 0.62) / 0.38 * math.pi) * sw
            hind = k[0] == "B"
            lift = 0.0 if stance else math.sin((ph - 0.62) / 0.38 * math.pi)
            if hind:  # (the hock bends back as the leg lifts)
                walk.rot(f + 1, up, (a, 0, 0))
                walk.rot(f + 1, lo, (-lift * 0.9 * spec.get("lift", 1.0), 0, 0))
                walk.rot(f + 1, ft, (lift * 0.7, 0, 0))
            else:  # (the knee folds forward as the foreleg lifts)
                walk.rot(f + 1, up, (a, 0, 0))
                walk.rot(f + 1, lo, (lift * 1.0 * spec.get("lift", 1.0), 0, 0))
                walk.rot(f + 1, ft, (-lift * 0.6, 0, 0))
        bob = math.sin(t * math.tau * 2) * spec.get("bob", 0.012)
        walk.loc(f + 1, "Hips", (0, 0, bob))  # (the bone's own z is up)
        walk.rot(f + 1, "Hips", (0, 0, math.sin(t * math.tau) * 0.04))
        walk.rot(f + 1, "Chest", (0, 0, -math.sin(t * math.tau) * 0.04))
        walk.rot(f + 1, "Neck", (math.sin(t * math.tau * 2 + 0.6) * spec.get("nod", 0.05), 0, 0))
        walk.rot(f + 1, "Tail1", (0, 0, math.sin(t * math.tau) * 0.18))
    walk.done()

    idle = Act(rig, "idle", 96)
    for f in range(0, 97, 4):
        t = f / 96.0
        breath = math.sin(t * math.tau * 2) * 0.015
        idle.rot(f + 1, "Chest", (breath, 0, 0))
        idle.rot(f + 1, "Neck", (0.04 * math.sin(t * math.tau), 0, 0.3 * math.sin(t * math.tau) * _smooth(0.2, 0.45, t) * (1 - _smooth(0.7, 0.95, t))))
        idle.rot(f + 1, "Head", (0.06 * math.sin(t * math.tau * 2), 0, 0.08 * math.sin(t * math.tau)))
        flick = 0.5 * math.exp(-((t - 0.55) * 30) ** 2)
        idle.rot(f + 1, "EarL", (0, 0, flick))
        idle.rot(f + 1, "EarR", (0, 0, -0.5 * math.exp(-((t - 0.2) * 30) ** 2)))
        idle.rot(f + 1, "Tail1", (0, 0, 0.35 * math.sin(t * math.tau * 2)))
        idle.rot(f + 1, "Tail2", (0, 0, 0.4 * math.sin(t * math.tau * 2 - 0.8)))
    idle.done()

    eat = Act(rig, "eat", 72)
    drop = spec.get("eat_drop", 0.9)
    for f in range(0, 73, 3):
        t = f / 72.0
        bite = 0.12 * max(0.0, math.sin(t * math.tau * 4))
        eat.rot(f + 1, "Neck", (-(drop + 0.05 * math.sin(t * math.tau * 2)), 0, 0.08 * math.sin(t * math.tau)))  # (down to the grass)
        eat.rot(f + 1, "Head", (-(0.25 + bite), 0, 0))
        eat.rot(f + 1, "Chest", (0.04, 0, 0))
        eat.rot(f + 1, "Tail1", (0, 0, 0.3 * math.sin(t * math.tau * 2)))
        for k, (up, lo, ft) in legs.items():
            if k[0] == "F":
                eat.rot(f + 1, up, (0.08, 0, 0))
    eat.done()

    sleep = Act(rig, "sleep", 48)
    lie = spec.get("lie", 0.5)
    for f in range(0, 49, 4):
        t = f / 48.0
        breath = math.sin(t * math.tau) * 0.02
        sleep.loc(f + 1, "Hips", (0, 0, -lie))
        sleep.rot(f + 1, "Chest", (breath, 0, 0))
        sleep.rot(f + 1, "Neck", (-0.35, 0, 0.45))  # (the head low, turned along the body)
        sleep.rot(f + 1, "Head", (-0.25, 0, 0.25))
        for k, (up, lo, ft) in legs.items():  # (+x swings a foot back, -x forward)
            if k[0] == "F":  # (forelegs folded under the chest at the knee)
                sleep.rot(f + 1, up, (-0.25, 0, 0))
                sleep.rot(f + 1, lo, (2.5, 0, 0))
                sleep.rot(f + 1, ft, (0.3, 0, 0))
            else:  # (hind legs folded: the thigh forward, the cannon along the ground)
                sleep.rot(f + 1, up, (-0.9, 0, 0))
                sleep.rot(f + 1, lo, (2.0, 0, 0))
                sleep.rot(f + 1, ft, (-0.9, 0, 0))
        sleep.rot(f + 1, "Tail1", (0.6, 0, 0.4))
    sleep.done()


def export(name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_vertex_color="ACTIVE", export_normals=True,
                              export_skins=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_def_bones=False, export_apply=False)
    print("TEST ICON", name)


# --- the cow -----------------------------------------------------------------------------------------------------------

WHITE = rgb(244, 241, 234)
BLACK = rgb(28, 25, 24)
PINK = rgb(232, 160, 156)


def a02_cow():
    """A Holstein heifer, a little stylised like the owner's reference (a big friendly head, a deep barrel, short
    sturdy legs) but real in its anatomy: the withers, a level back, the hips and pin bones only hinted, the dewlap, the
    knees and hocks where a cow bends. White with black patches, a pink muzzle with nostrils, short cream horns, ears
    out to the sides lined pink, a pink udder, dark hooves, a tail with a black switch."""
    reset()
    m = Meta("CowMeta", resolution=0.018)
    Z = 0.74  # (the barrel's middle)
    # the body: chest, barrel, hindquarters, one smooth mass; the topline from the withers to the tail head
    m.ball((0, -0.4, Z + 0.02), 0.4, 2.2, (0.82, 1.0, 1.0))
    m.ball((0, -0.02, Z), 0.46, 2.0, (0.92, 1.22, 0.96))
    m.ball((0, 0.42, Z + 0.04), 0.4, 2.2, (0.88, 1.0, 0.98))
    m.ball((0, -0.02, Z + 0.2), 0.3, 1.2, (0.9, 1.9, 0.5))  # (the level back)
    m.ball((0, 0.66, Z + 0.1), 0.2, 1.4)  # (the rump's end)
    m.ball((0, -0.02, Z - 0.2), 0.32, 1.2, (0.9, 1.3, 0.55))  # (the belly's underline)
    # neck and head: short and deep; a big friendly skull, a broad muzzle melting into it; the dewlap soft beneath
    m.limb((0, -0.6, Z + 0.1), (0, -0.82, Z + 0.22), 0.27, 2.0)
    m.ball((0, -0.74, Z - 0.02), 0.17, 1.0, (0.7, 1.2, 1.1))  # (the dewlap)
    m.ball((0, -0.96, Z + 0.32), 0.28, 2.2, (0.9, 1.0, 0.98))  # (the skull)
    m.ball((0, -1.12, Z + 0.22), 0.24, 2.0, (0.84, 1.1, 0.9))  # (the face)
    m.ball((0, -1.25, Z + 0.1), 0.23, 2.2, (1.06, 0.8, 0.76))  # (the muzzle)
    m.ball((0, -1.08, Z + 0.08), 0.15, 1.3, (0.9, 1.2, 0.7))  # (the jaw)
    # legs: two smooth tapered segments each, a soft knee or hock, a hoof
    F = [(-0.46, Z - 0.02), (-0.44, 0.3), (-0.45, 0.04)]
    H = [(0.44, Z), (0.5, 0.32), (0.48, 0.04)]
    for sx in (-1, 1):
        x = sx * 0.22
        m.ball((x, -0.44, Z + 0.02), 0.22, 1.8, (0.7, 1.0, 1.2))  # (the shoulder)
        m.chain([(x, F[0][0], F[0][1]), (x, F[1][0], F[1][1]), (x, F[2][0], F[2][1])], [0.13, 0.092, 0.08], 2.0, knobs=(1,))
        m.ball((x * 1.02, 0.42, Z + 0.02), 0.25, 1.8, (0.75, 1.0, 1.15))  # (the thigh)
        m.chain([(x, H[0][0], H[0][1]), (x, H[1][0], H[1][1]), (x, H[2][0], H[2][1])], [0.15, 0.09, 0.08], 2.0, knobs=(1,))
    # the udder, blended into the belly; its teats
    m.ball((0, 0.3, Z - 0.26), 0.19, 1.3, (1.0, 1.05, 0.7))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.ball((sx * 0.065, 0.3 + sy * 0.065, Z - 0.35), 0.035, 1.6, (0.7, 0.7, 1.2))  # (short soft teats)
    # the tail: from the tail head down to the switch
    m.chain([(0, 0.8, Z + 0.14), (0, 0.87, Z), (0, 0.86, Z - 0.26), (0, 0.85, Z - 0.42)], [0.05, 0.035, 0.028, 0.045], 2.0)
    m.ball((0, 0.85, Z - 0.45), 0.065, 1.6, (1.0, 1.0, 1.6))
    body = m.mesh(smooth=20)

    muzzle_front = surface(body, (0, -1.15, Z + 0.1), (0, -1, 0))
    patches = [((0.32, -0.12, Z + 0.12), (0.22, 0.3, 0.24)), ((-0.3, 0.22, Z + 0.06), (0.2, 0.26, 0.22)), ((0.0, 0.55, Z + 0.26), (0.34, 0.2, 0.15)),
               ((-0.22, -0.5, Z + 0.16), (0.18, 0.2, 0.2)), ((0.3, 0.45, Z - 0.14), (0.15, 0.14, 0.15)), ((0.22, -1.0, Z + 0.4), (0.16, 0.16, 0.14)),
               ((-0.14, -0.78, Z + 0.24), (0.14, 0.16, 0.18))]

    def cow_colour(p, n):
        c = WHITE
        wob = 0.1 * noise.noise(p * 7.0)
        for ctr, r in patches:
            d = Vector(((p.x - ctr[0]) / r[0], (p.y - ctr[1]) / r[1], (p.z - ctr[2]) / r[2])).length
            c = c.lerp(BLACK, 1.0 - _smooth(0.9, 1.02, d + wob))
        front = p.y - muzzle_front.y  # (0 at the muzzle's very front)
        if front < 0.2 and abs(p.z - muzzle_front.z) < 0.22:
            c = c.lerp(PINK, _smooth(0.2, 0.1, front) * _smooth(0.22, 0.14, abs(p.z - muzzle_front.z)))
        for sx in (-1, 1):  # (the nostrils)
            dn = Vector(((p.x - sx * 0.08) / 0.034, (p.y - muzzle_front.y) / 0.05, (p.z - muzzle_front.z - 0.03) / 0.042)).length
            c = c.lerp(rgb(110, 58, 62), 1.0 - _smooth(0.7, 1.0, dn))
        if abs(p.y - 0.3) < 0.22 and abs(p.x) < 0.22 and p.z < Z - 0.18:  # (the udder: pink beneath, the teats)
            c = c.lerp(PINK, 0.85 * _smooth(Z - 0.18, Z - 0.26, p.z))
        if p.z < 0.08:  # (the hooves)
            c = rgb(46, 40, 38) * (0.9 + 0.1 * noise.noise(p * 80))
        elif p.z < 0.11:
            c = c.lerp(rgb(46, 40, 38), _smooth(0.11, 0.08, p.z))
        if p.y > 0.8 and p.z < Z - 0.3:  # (the switch)
            c = c.lerp(BLACK, _smooth(Z - 0.3, Z - 0.36, p.z))
        return c

    height = Z + 0.6
    paint(body, cow_colour, height, strand=320.0, seed=2.0)
    extras = []
    hc = (0, -0.98, Z + 0.3)
    for sx in (-1, 1):  # (eyes on the real surface of the head: dark, glossy, a glint)
        at = surface(body, hc, (sx * 0.85, -0.55, 0.3), sink=0.018)
        e = uv_ball(tuple(at), 0.055, (0.7, 0.85, 1.0))
        solid(f"Eye{sx}", e, "Head", None)
        paint(e, lambda p, n: rgb(22, 16, 14), height, seed=5.0)
        g = uv_ball(tuple(at + Vector((sx * 0.034, -0.03, 0.022))), 0.014)
        solid(f"Glint{sx}", g, "Head", None)
        paint(g, lambda p, n: rgb(255, 255, 255) * 1.3, height)
        extras += [e, g]
    for sx in (-1, 1):  # (horns: short, cream, curving up and out)
        hb = surface(body, hc, (sx * 0.5, 0.1, 1.0), sink=0.02)
        h = cone(tuple(hb), tuple(hb + Vector((sx * 0.1, 0.01, 0.1))), 0.038, 0.009, bend=(sx * 0.02, 0, 0.03))
        solid(f"Horn{sx}", h, "Head", None)
        top = hb.z + 0.1
        paint(h, lambda p, n, top=top: rgb(232, 214, 180).lerp(rgb(150, 130, 100), _smooth(top - 0.04, top, p.z)), height, strand=900.0)
        extras.append(h)
    ear_bases = {}
    for sx in (-1, 1):  # (ears out to the sides, a little down, lined pink)
        eb = surface(body, hc, (sx * 1.0, 0.05, 0.4), sink=0.03)
        ear_bases[sx] = eb
        ear = leaf(tuple(eb), tuple(eb + Vector((sx * 0.26, -0.03, -0.07))), 0.17, 0.02, cup=0.35)
        solid(f"Ear{sx}", ear, "EarL" if sx < 0 else "EarR", None)

        def ear_colour(p, n, sx=sx, eb=eb):
            front = n.dot(Vector((0, -1, 0))) > 0.2
            edge = abs(p.x) - abs(eb.x)
            c = BLACK if sx > 0 else WHITE
            if front and edge > 0.02:
                c = c.lerp(PINK, 0.85 * _smooth(0.02, 0.05, edge) * (1 - _smooth(0.17, 0.21, edge)))
            return c
        paint(ear, ear_colour, height, strand=500.0)
        extras.append(ear)

    legs = {"FL": ("ArmL", "ForeL", "HoofFL"), "FR": ("ArmR", "ForeR", "HoofFR"), "BL": ("ThighL", "ShinL", "HoofBL"), "BR": ("ThighR", "ShinR", "HoofBR")}
    bones = [("Hips", (0, 0.4, Z + 0.06), (0, 0.0, Z + 0.06), None), ("Chest", (0, 0.0, Z + 0.06), (0, -0.5, Z + 0.1), "Hips"),
             ("Neck", (0, -0.55, Z + 0.12), (0, -0.86, Z + 0.26), "Chest"), ("Head", (0, -0.86, Z + 0.26), (0, -1.36, Z + 0.1), "Neck"),
             ("EarL", tuple(ear_bases[-1]), tuple(ear_bases[-1] + Vector((-0.24, -0.03, -0.06))), "Head"),
             ("EarR", tuple(ear_bases[1]), tuple(ear_bases[1] + Vector((0.24, -0.03, -0.06))), "Head"),
             ("Tail1", (0, 0.78, Z + 0.14), (0, 0.87, Z - 0.12), "Hips"), ("Tail2", (0, 0.87, Z - 0.12), (0, 0.85, Z - 0.48), "Tail1")]
    for sx, sd in ((-1, "L"), (1, "R")):
        x = sx * 0.22
        bones += [(f"Arm{sd}", (x, F[0][0], F[0][1]), (x, F[1][0], F[1][1]), "Chest"), (f"Fore{sd}", (x, F[1][0], F[1][1]), (x, F[2][0], 0.1), f"Arm{sd}"),
                  (f"HoofF{sd}", (x, F[2][0], 0.1), (x, F[2][0] - 0.03, 0.0), f"Fore{sd}"),
                  (f"Thigh{sd}", (x, H[0][0], H[0][1]), (x, H[1][0], H[1][1]), "Hips"), (f"Shin{sd}", (x, H[1][0], H[1][1]), (x, H[2][0], 0.1), f"Thigh{sd}"),
                  (f"HoofB{sd}", (x, H[2][0], 0.1), (x, H[2][0] - 0.03, 0.0), f"Shin{sd}")]
    rig = armature(bones)
    ob = bind(body, extras, rig)
    ob.data.materials.clear()
    ob.data.materials.append(material())
    quad_actions(rig, legs, dict(swing=0.32, lift=0.9, bob=0.015, nod=0.06, eat_drop=0.85, lie=0.36))
    export("a02_cow")


ITEMS = {f.__name__: f for f in (a02_cow,)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
