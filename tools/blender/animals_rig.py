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


def leaf(base, tip, width, thick, cup=0.3, segs=20, round_tip=0.0, side_dir=None):
    """An ear: a leaf from base to tip, thin, cupped (its front hollow)."""
    base, tip = Vector(base), Vector(tip)
    d = tip - base
    L = d.length
    fwd = d.normalized()
    if side_dir is not None:  # (its width along a given direction: a feather lying flat on the body)
        sd = Vector(side_dir)
        side = sd - fwd * sd.dot(fwd)
    else:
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
        if round_tip:  # (a rounded leaf: an ear, a soft petal; its tip a curve, not a point)
            w = width * max(0.0, math.sin(math.pi * min(1.0, t * 0.9 + 0.1))) ** (1.0 - round_tip * 0.6) * (1.0 - 0.15 * t)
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
    """Smoothstep from a to b; a > b runs the other way (1 below b, 0 above a)."""
    if b < a:
        return 1.0 - _smooth(b, a, x)
    t = max(0.0, min(1.0, (x - a) / max(1e-6, b - a)))
    return t * t * (3 - 2 * t)


def paint(ob, colour_at, height, strand=260.0, seed=0.0, grain=0.0):
    """Vertex colours like the owner's references (12 Dec: smooth soft vinyl figures): the animal's own clean colour
    at each point (colour_at(p, n) -> rgb), a whisper of surface grain (`grain`, 0 = none), soft occlusion low down
    and underneath, a gentle warm-to-cool turn; the game's light does the rest."""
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
        if grain:
            c = c * (1.0 + grain * noise.noise(p * strand + sv))
        h = max(0.0, min(1.0, p.z / max(0.05, height)))
        occl = 0.82 + 0.18 * _smooth(0.0, 0.45, h) * (0.55 + 0.45 * max(0.0, n.z + 0.4))
        c = c * occl
        c = c.lerp(c * Vector((1.03, 1.0, 0.96)), max(0.0, n.dot(SUN)) * 0.5)  # (a warm side, a cooler one)
        attr.data[li].color_srgb = (min(1.0, max(0.0, c.x)), min(1.0, max(0.0, c.y)), min(1.0, max(0.0, c.z)), 1.0)
    me.color_attributes.active_color = attr


def front_of(body, q, back=0.15):
    """The body's front surface (facing -y) straight in front of point q (its x and z)."""
    q = Vector(q)
    return surface(body, Vector((q.x, q.y + back, q.z)), (0, -1, 0))


def line_on(body, inside, points, r):
    """A thin smooth line lying on the body (a smile): each point projected onto the front surface straight ahead
    (from behind it, along -y), a round tube along them (a bevelled curve), a little sunk in."""
    cu = bpy.data.curves.new("Line", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = 4
    sp = cu.splines.new("NURBS")
    sp.points.add(len(points) - 1)
    for i, q in enumerate(points):
        at = front_of(body, q) + Vector((0, r * 0.4, 0))
        sp.points[i].co = (at.x, at.y, at.z, 1.0)
    sp.use_endpoint_u = True
    sp.order_u = 3
    ob = bpy.data.objects.new("Line", cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    return bpy.context.view_layer.objects.active


def ring(centre, radius, tube_r, axis=(0, 0, 1), segs=48, tsegs=16):
    """A torus (a collar) round `axis` through `centre`."""
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=tube_r, major_segments=segs, minor_segments=tsegs, location=centre)
    ob = bpy.context.active_object
    ob.rotation_euler = Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized()).to_euler()
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return ob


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
        d = (b.tail - b.head).normalized()
        # (flat bones: z up; steep ones: z toward the front when pointing down (legs), toward the back when pointing up
        # (a tall neck, ears): every x axis then points the same way, so a positive turn round x always nods forward)
        b.align_roll(Vector((0, 0, 1)) if abs(d.z) < 0.8 else (Vector((0, -1, 0)) if d.z < 0 else Vector((0, 1, 0))))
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
    # (a vertex the automatic weights left with none would collapse to the origin when skinned: a stray spike. It
    # follows its nearest bone instead)
    heads = [(b.name, (b.head_local + b.tail_local) * 0.5) for b in rig.data.bones]
    groups = {g.name: g for g in body.vertex_groups}
    for vtx in body.data.vertices:
        if sum(g.weight for g in vtx.groups) < 1e-4:
            near = min(heads, key=lambda h: (h[1] - vtx.co).length)[0]
            g = groups.get(near) or body.vertex_groups.new(name=near)
            groups[near] = g
            g.add([vtx.index], 1.0, "REPLACE")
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
        if bone not in self.rig.pose.bones:  # (a skeleton without that bone (an upright animal has no wing bones))
            return
        pb = self.rig.pose.bones[bone]
        pb.rotation_euler = e
        pb.keyframe_insert("rotation_euler", frame=f)

    def loc(self, f, bone, v):
        if bone not in self.rig.pose.bones:
            return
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
        eat.rot(f + 1, "Head", (-(spec.get("eat_head", 0.25) + bite), 0, 0))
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
        nod = spec.get("sleep_nod", 1.0)  # (a big head on a short neck nods less, or its face meets the ground)
        sleep.rot(f + 1, "Neck", (-0.35 * nod, 0, 0.45))  # (the head low, turned along the body)
        sleep.rot(f + 1, "Head", (-0.25 * nod, 0, 0.25))
        for k, (up, lo, ft) in legs.items():  # (+x swings a foot back, -x forward)
            fold = spec.get("sleep_fold", 1.0)  # (a short-legged block of a body folds its legs less)
            if k[0] == "F":  # (forelegs folded under the chest at the knee)
                sleep.rot(f + 1, up, (-0.25 * fold, 0, 0))
                sleep.rot(f + 1, lo, (2.5 * fold, 0, 0))
                sleep.rot(f + 1, ft, (0.3 * fold, 0, 0))
            else:  # (hind legs folded: the thigh forward, the cannon along the ground)
                sleep.rot(f + 1, up, (-0.9 * fold, 0, 0))
                sleep.rot(f + 1, lo, (2.0 * fold, 0, 0))
                sleep.rot(f + 1, ft, (-0.9 * fold, 0, 0))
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

# --- the farm animals, chibi like the owner's references (12 Dec) ----------------------------------------------------

def blob_mask(p, ctr, r, warp=0.08, f=3.0, seed=0.0):
    """1 inside a soft organic patch (an ellipsoid at ctr, half-sizes r, its edge gently wavy, crisp), 0 outside."""
    d = Vector(((p.x - ctr[0]) / r[0], (p.y - ctr[1]) / r[1], (p.z - ctr[2]) / r[2])).length
    d += warp * noise.noise(Vector(p) * f + Vector((seed, seed * 0.7, seed * 1.3)))
    return 1.0 - _smooth(0.97, 1.0, d)


def hooves(feet, r, h, colour, groove):
    """Split hooves the leg's own width: a short block a touch wider at the ground, its top edge soft, a cleft down
    its front and its back (two toes), a little darker at the sole."""
    out = []
    for x, y, bone in feet:
        bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=r * 1.04, radius2=r * 0.97, depth=h, location=(x, y, h * 0.5))
        ob = bpy.context.active_object
        bev = ob.modifiers.new("Round", "BEVEL")
        bev.width = r * 0.12
        bev.segments = 3
        sub = ob.modifiers.new("Fine", "SUBSURF")
        sub.levels = 1
        bpy.ops.object.modifier_apply(modifier=bev.name)
        bpy.ops.object.modifier_apply(modifier=sub.name)
        solid(f"Hoof{bone}", ob, bone, None)

        def hc(p, n, x=x):
            cleft = abs(p.x - x) < r * 0.06 and abs(n.y) > 0.4
            col = groove if cleft else colour
            return col * (0.85 if p.z < h * 0.15 else 1.0)
        paint(ob, hc, 1.0)
        out.append(ob)
    return out


class C:
    """What a colour function knows about its animal: K (size), Z (the barrel's middle), HEAD, MUZ, mf (the
    muzzle's front), fur and the spec."""
    pass


def chibi_quad(name, S):
    """A chibi four-legged animal like the owner's references (12 Dec): one smooth body (metaballs), a big round head,
    a compact barrel, short sturdy legs; its eyes, ears, horns, hair, hooves or paws, tail and extras as small shapes
    on its real surface; a skeleton and keyed actions. All in cow units times S["k"]. See the animals below."""
    reset()
    K = S.get("k", 1.0)

    def v(x, y, z):
        return Vector((x * K, y * K, z * K))

    bl, bw, bh = S.get("bl", 1.0), S.get("bw", 1.0), S.get("bh", 1.0)
    leg, lr, hs = S.get("leg", 1.0), S.get("lr", 1.0), S.get("hs", 1.0)
    sit = bool(S.get("sit"))
    m = Meta(name + "Meta", resolution=0.011 * K)
    Z = 0.14 + 0.3 * leg + (0.29 * bh - 0.29)
    R = 0.29 * bh
    m.ball(tuple(v(0, -0.1 * bl, Z)), R * K, 2.4, (0.86 * bw / bh, bl / bh, 0.96))
    m.ball(tuple(v(0, 0.17 * bl, Z + 0.01)), R * K * (1.08 if sit else 1.0), 2.4, (0.86 * bw / bh, bl / bh, 0.96))
    m.ball(tuple(v(0, 0.03 * bl, Z - 0.07 * bh)), 0.25 * bh * K, 1.6, (0.9 * bw / bh, 1.25 * bl / bh, 0.7))
    FY, BY, LX = -0.15 * bl, 0.19 * bl, 0.125 * bw
    foot_z = 0.075 if S.get("feet", "hoof") == "hoof" else 0.05
    for sx in (-1, 1):
        if sit:  # (sitting: big round haunches, long hind feet flat on the ground; short front paws under the chest)
            m.ball(tuple(v(sx * (LX + 0.03), BY, Z - 0.06)), 0.19 * K, 2.0, (0.75, 1.0, 1.0))
            m.limb(tuple(v(sx * (LX + 0.04), BY - 0.08, 0.05)), tuple(v(sx * (LX + 0.04), BY + 0.08, 0.05)), 0.06 * lr * K, 2.0)
            m.limb(tuple(v(sx * (LX + 0.035), BY, Z - 0.12)), tuple(v(sx * (LX + 0.04), BY, 0.06)), 0.075 * lr * K, 2.0)  # (the haunch down to the foot)
            m.limb(tuple(v(sx * LX * 0.8, FY, Z - 0.05)), tuple(v(sx * LX * 0.8, FY - 0.02, foot_z)), 0.07 * lr * K, 2.0)
        else:  # (thick sturdy legs, a little narrower at the foot, flowing up into the shoulder and the haunch)
            for ly, r_top in ((FY, 0.1), (BY, 0.104)):
                m.limb(tuple(v(sx * LX, ly, Z - 0.04)), tuple(v(sx * LX, ly, (Z + foot_z) * 0.5)), r_top * lr * K, 2.0)
                m.limb(tuple(v(sx * LX, ly, (Z + foot_z) * 0.5)), tuple(v(sx * LX, ly, foot_z + 0.01)), r_top * 0.9 * lr * K, 2.0)
            m.ball(tuple(v(sx * (LX + 0.01), BY - 0.01, Z - 0.02)), 0.16 * bh * K, 1.6, (0.8, 1.0, 1.1))
            m.ball(tuple(v(sx * LX, FY + 0.01, Z - 0.03)), 0.13 * bh * K, 1.4, (0.8, 1.0, 1.1))
    neck_top = v(0, -0.27 * bl - S.get("neck", 0.0), Z + 0.26 + S.get("neck", 0.0) * 0.6)
    m.limb(tuple(v(0, -0.2 * bl, Z + 0.12)), tuple(neck_top), 0.15 * S.get("neck_r", 1.0) * K, 2.0)
    HEAD = v(0, -0.2 * bl - 0.1 - S.get("hy", 0.0), Z + 0.1 + 0.32 * hs + S.get("hz", 0.0))
    m.ball(tuple(HEAD), 0.32 * hs * K, 2.6, S.get("head_size", (1.0, 0.92, 0.95)))
    mk = S.get("muzzle", "cow")
    ms = S.get("ms", 1.0)
    if mk == "cow":  # (full cheeks; a big soft muzzle filling the lower face)
        for sx in (-1, 1):
            m.ball(tuple(HEAD + v(sx * 0.14 * hs, -0.06 * hs, -0.12 * hs)), 0.17 * hs * K, 2.0)
        MUZ = HEAD + v(0, -0.2 * hs, -0.17 * hs)
        m.ball(tuple(MUZ), 0.27 * ms * K, 2.6, (1.14, 0.74, 0.86))

    elif mk in ("snout", "goat"):
        MUZ = HEAD + v(0, S.get("muz_y", -0.25) * hs, S.get("muz_z", -0.12) * hs)
        m.ball(tuple(MUZ), 0.16 * ms * K, 2.4, (0.9 if mk == "snout" else 0.75, 1.0 * S.get("snout_len", 1.0), 0.72))
    elif mk == "pig":
        MUZ = HEAD + v(0, -0.25 * hs, -0.06 * hs)
    else:  # (flat: a rabbit's, a squirrel's, a monkey's: a small round bump)
        MUZ = HEAD + v(0, -0.22 * hs, -0.12 * hs)
        m.ball(tuple(MUZ), 0.13 * ms * K, 2.2, (1.15, 0.6, 0.7))
    if S.get("udder"):
        m.ball(tuple(v(0, 0.12 * bl, Z - 0.17)), 0.1 * K, 2.0, (1.0, 1.0, 0.8))
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.ball(tuple(v(sx * 0.04, 0.12 * bl + sy * 0.04, Z - 0.225)), 0.03 * K, 1.6, (0.75, 0.75, 1.25))  # (fused into the udder)
    for b in S.get("balls", []):  # (an animal's own extra shapes: wool, cheeks)
        m.ball(tuple(v(*b[0])), b[1] * K, b[2] if len(b) > 2 else 2.0, b[3] if len(b) > 3 else (1, 1, 1))
    if callable(S.get("more")):
        S["more"](m, v, Z, HEAD)
    tail_path = []
    if S.get("tail") == "tuft":  # (the owner, 12 Dec: "why is the tail not joined to the body?": it grows from the rump,
        # melted into it like a leg, thinning out, its tuft melted onto its end)
        t0 = v(0, 0.3 * bl, Z + 0.1)
        tail_path = [t0, t0 + v(0.01, 0.1, 0.03), t0 + v(0.025, 0.2, -0.02), t0 + v(0.035, 0.27, -0.13), t0 + v(0.04, 0.29, -0.22)]
        radii = [0.05, 0.034, 0.028, 0.025, 0.024]
        for i in range(len(tail_path) - 1):
            m.limb(tuple(tail_path[i]), tuple(tail_path[i + 1]), (radii[i] + radii[i + 1]) * 0.5 * K, 2.0)
        m.ball(tuple(tail_path[-1] + v(0, 0.005, -0.045)), 0.075 * K, 2.2, (0.85, 0.85, 1.4))
    curl_c = None
    if S.get("tail") == "curl":  # (a shiba's: a thick round curl grown from the rump, up and forward over the back, its tip
        # resting on the back; melted into the body like the cow's tail)
        cs = S.get("curl_size", 1.0)
        r_ = 0.1 * cs
        curl_c = v(0, 0.26 * bl - 0.02, Z + 0.17 + 0.04 * cs)
        angles = [-80 + 295 * i / 18.0 for i in range(19)]  # (many short pieces: a smooth curl, no beads)
        tail_path = [curl_c + v(0, r_ * math.cos(math.radians(d)), r_ * math.sin(math.radians(d))) for d in angles]
        radii = [(0.07 - 0.032 * i / 18.0) * cs for i in range(19)]
        for i in range(len(tail_path) - 1):
            m.limb(tuple(tail_path[i]), tuple(tail_path[i + 1]), (radii[i] + radii[i + 1]) * 0.5 * K, 2.0)
    body = m.mesh(smooth=6)

    c = C()
    c.K, c.Z, c.HEAD, c.MUZ, c.S, c.fur = K, Z, HEAD, MUZ, S, S["fur"]
    c.mf = surface(body, MUZ, (0, -1, 0.05)) if mk != "pig" else surface(body, HEAD, (0, -1, -0.1))
    height = (Z + 0.1 + 0.64 * hs) * K
    cheeks = []
    if S.get("blush"):  # (soft round blush on each cheek, below and outside the eye)
        for sx in (-1, 1):
            cheeks.append(surface(body, HEAD, (sx * 0.85, -0.6, -0.22)))

    def colour_at(p, n):
        col = S["colour"](p, n, c)
        if curl_c is not None and S.get("tail_under"):  # (the curl's inside and underside paler)
            rel = p - curl_c
            if rel.length < 0.2 * S.get("curl_size", 1.0) * K and p.z > c.Z * K + 0.08 * K and abs(p.x) < 0.1 * K:
                col = col.lerp(S["tail_under"], _smooth(0.1, -0.4, n.dot(rel.normalized())))
        elif tail_path:  # (the dark tuft, its edge soft where the hair begins)
            tuft = tail_path[-1] + v(0, 0.005, -0.04)
            col = col.lerp(S.get("tuft_c", rgb(70, 52, 46)), 1.0 - _smooth(0.065 * K, 0.085 * K, (p - tuft).length))
        for ch in cheeks:
            col = col.lerp(S["blush"], (1.0 - _smooth(0.0, 0.07 * K, (p - ch).length)) * 0.75)
        return col
    paint(body, colour_at, height, seed=2.0)
    extras = []
    # feet: split hooves, or soft paws (the leg's own colour, a little darker underneath)
    if S.get("feet", "hoof") == "hoof":
        foot_at = v(LX, FY, foot_z + 0.03)
        leg_r = (surface(body, foot_at, (1, 0, 0)) - foot_at).length  # (the leg's real width at the foot: the hoof matches it)
        extras += hooves([(sx * LX * K, y * K, bn) for sx in (-1, 1) for y, bn in ((FY, "HoofF"), (BY, "HoofB"))], leg_r * 1.03, 0.075 * K,
                         S.get("hoof", rgb(122, 114, 112)), S.get("hoof_groove", rgb(70, 64, 64)))
        for o in extras:
            o.vertex_groups[0].name = o.vertex_groups[0].name + ("L" if o.location.x < 0 else "R")
    # eyes
    ek = S.get("eyes", "black")
    er = S.get("eye_r", 0.054) * K
    for sx in (-1, 1):
        at = surface(body, HEAD, (sx * S.get("eye_side", 0.62), -0.72, S.get("eye_up", 0.22)), sink=S.get("eye_sink", 0.012) * K)
        if ek == "brown":  # (a white round the iris, a brown iris, a dark pupil)
            w = uv_ball(tuple(at + Vector((0, 0.004 * K, 0))), er * 1.08, (0.85, 0.55, 1.05))
            solid(f"EyeWhite{sx}", w, "Head", None)
            paint(w, lambda p, n: rgb(250, 248, 244), height)
            e = uv_ball(tuple(at + Vector((0, -0.006 * K, 0))), er * 0.82, (0.85, 0.55, 1.05))
            paint(e, lambda p, n, at=at: rgb(30, 18, 14).lerp(rgb(120, 66, 32), _smooth(er * 0.25, er * 0.7, (p - at).length)), height)
            extras.append(w)
        else:
            e = uv_ball(tuple(at), er, (0.8, 0.6, 1.05))
            paint(e, lambda p, n: rgb(18, 16, 18), height)
        solid(f"Eye{sx}", e, "Head", None)
        g = uv_ball(tuple(at + Vector((sx * er * 0.3, -er * 0.56, er * 0.46))), er * 0.24)
        solid(f"Glint{sx}", g, "Head", None)
        paint(g, lambda p, n: rgb(255, 255, 255) * 1.3, height)
        extras += [e, g]
        if S.get("glint2"):  # (a second, smaller sparkle low on the eye: a softer, cuter look)
            g2 = uv_ball(tuple(at + Vector((-sx * er * 0.25, -er * 0.6, -er * 0.35))), er * 0.11)
            solid(f"Glint2{sx}", g2, "Head", None)
            paint(g2, lambda p, n: rgb(255, 255, 255) * 1.2, height)
            extras.append(g2)
    # nose for snouts: a dark round nose at the tip, a small mouth painted
    if mk in ("snout", "goat", "flat"):
        nt = surface(body, MUZ, (0, -1, 0.5), sink=0.01 * K)
        nr = S.get("nose_r", 0.04 if mk != "flat" else 0.026) * K
        nose = uv_ball(tuple(nt), nr, (1.25, 0.8, 0.85))
        solid("Nose", nose, "Head", None)
        paint(nose, lambda p, n: S.get("nose_c", rgb(40, 30, 30)), height)
        ng = uv_ball(tuple(nt + Vector((0.3 * nr, -0.6 * nr, 0.45 * nr))), nr * 0.22)
        solid("NoseGlint", ng, "Head", None)
        paint(ng, lambda p, n: rgb(255, 255, 255) * 1.2, height)
        extras += [nose, ng]
    if mk == "pig":  # (a pig's flat disc snout, its two nostrils)
        sp = c.mf
        disc = cone(tuple(sp + Vector((0, 0.05 * K, 0))), tuple(sp + Vector((0, -0.05 * K, 0))), 0.11 * ms * K, 0.105 * ms * K, segs=40)
        solid("Snout", disc, "Head", None)
        nc = S.get("snout_c", rgb(240, 176, 170))
        paint(disc, lambda p, n, sp=sp: (rgb(150, 86, 90) if (n.y < -0.5 and min(Vector((p.x - s_ * 0.04 * K, 0, p.z - sp.z)).length for s_ in (-1, 1)) < 0.022 * K) else nc), height)
        extras.append(disc)
    # ears
    ek2 = S.get("ears", "cup")
    el, ew = S.get("ear_l", 1.0), S.get("ear_w", 1.0)
    ear_bases = {}
    inner = S.get("ear_inner", rgb(248, 196, 196))
    outer = S.get("ear_c", S["fur"])
    for sx in (-1, 1):
        if ek2 == "cup":
            eb = surface(body, HEAD, (sx * 1.0, 0.1, 0.35), sink=0.03 * K)
            tip = eb + v(sx * 0.17 * el, -0.02, -0.02 - S.get("ear_droop", 0.0))
            ear = leaf(tuple(eb), tuple(tip), 0.15 * ew * K, 0.042 * K, cup=0.55, round_tip=1.0)
        elif ek2 == "point":
            eb = surface(body, HEAD, (sx * 0.62, 0.15, 0.85), sink=0.03 * K)
            tip = eb + v(sx * 0.07 * el, 0.0, 0.2 * el)
            ear = leaf(tuple(eb), tuple(tip), 0.16 * ew * K, 0.035 * K, cup=0.35, round_tip=0.25)
        elif ek2 == "long":
            eb = surface(body, HEAD, (sx * 0.4, 0.15, 1.0), sink=0.03 * K)
            tip = eb + v(sx * 0.08 * el, 0.04, 0.42 * el)
            ear = leaf(tuple(eb), tuple(tip), 0.14 * ew * K, 0.035 * K, cup=0.4, round_tip=1.0)
        else:  # round
            eb = surface(body, HEAD, (sx * 0.9, 0.15, 0.6), sink=0.03 * K)
            tip = eb + v(sx * 0.08 * el, 0.0, 0.07 * el)
            ear = leaf(tuple(eb), tuple(tip), 0.14 * ew * K, 0.035 * K, cup=0.4, round_tip=1.0)
        ear_bases[sx] = (eb, tip)
        solid(f"Ear{sx}", ear, "EarL" if sx < 0 else "EarR", None)

        def ear_c(p, n, eb=eb, tip=tip):
            d = tip - eb
            along = (p - eb).dot(d.normalized()) / max(1e-6, d.length)
            off = (p - eb - d.normalized() * (p - eb).dot(d.normalized())).length
            inside = n.y < -0.2 and 0.16 < along < 0.88 and off < 0.05 * ew * K * math.sin(math.pi * min(1.0, max(0.0, along)))
            col = inner if inside else outer
            if S.get("ear_tip") and along > 0.8:
                col = S["ear_tip"]
            return col
        paint(ear, ear_c, height)
        extras.append(ear)
    # horns
    hk = S.get("horns")
    for sx in (-1, 1):
        if hk == "cow":
            hb = surface(body, HEAD, (sx * 0.55, 0.05, 1.0), sink=0.02 * K)
            h = cone(tuple(hb), tuple(hb + v(sx * 0.035, 0.0, 0.075)), 0.034 * K, 0.016 * K, bend=(sx * 0.01 * K, 0, 0))
        elif hk == "goat":
            hb = surface(body, HEAD, (sx * 0.35, 0.1, 1.0), sink=0.02 * K)
            h = cone(tuple(hb), tuple(hb + v(sx * 0.04, 0.16, 0.1)), 0.036 * K, 0.01 * K, bend=(0, 0.0, 0.08 * K))
        elif hk == "nubs":
            hb = surface(body, HEAD, (sx * 0.35, 0.15, 1.0), sink=0.02 * K)
            h = cone(tuple(hb), tuple(hb + v(0, 0.03, 0.09)), 0.028 * K, 0.006 * K)
        elif hk == "antler":
            hb = surface(body, HEAD, (sx * 0.4, 0.1, 1.0), sink=0.02 * K)
            h = cone(tuple(hb), tuple(hb + v(sx * 0.06, 0.03, 0.2)), 0.022 * K, 0.012 * K, bend=(sx * 0.02 * K, 0, 0))
        else:
            continue
        solid(f"Horn{sx}", h, "Head", None)
        paint(h, lambda p, n: S.get("horn_c", rgb(238, 216, 172)), height)
        extras.append(h)
        if hk == "antler":  # (a tine forward on each)
            t0 = hb + v(sx * 0.03, 0.015, 0.1)
            t = cone(tuple(t0), tuple(t0 + v(sx * 0.02, -0.05, 0.05)), 0.014 * K, 0.006 * K)
            solid(f"Tine{sx}", t, "Head", None)
            paint(t, lambda p, n: S.get("horn_c", rgb(238, 216, 172)), height)
            extras.append(t)
    # a forelock (the cow's) or a fluffy cap (the sheep's)
    if S.get("forelock"):  # (a crest of thick soft locks, fanned like petals: up, a little forward, the outer ones out)
        locks = [(-0.5, 0.17, 0.0), (-0.26, 0.22, -0.04), (0.0, 0.25, -0.06), (0.26, 0.22, -0.04), (0.5, 0.17, 0.0), (-0.12, 0.19, 0.07), (0.12, 0.19, 0.07)]
        for k_, (a, h, dy) in enumerate(locks):
            hb = surface(body, HEAD, (math.sin(a) * 0.5, -0.3 + dy, 1.0), sink=0.035 * K)
            tip = hb + v(math.sin(a) * h * 0.55, -0.06 + dy * 0.5, h * math.cos(a))
            lock = leaf(tuple(hb), tuple(tip), 0.115 * K, 0.05 * K, cup=0.25, round_tip=0.35)
            solid(f"Lock{k_}", lock, "Head", None)
            base_c = S["forelock"]
            paint(lock, lambda p, n, hb=hb, tip=tip, base_c=base_c: base_c.lerp(base_c * 1.08, _smooth(0.0, 1.0, (p - hb).length / max(1e-6, (tip - hb).length))), height)
            extras.append(lock)
    if S.get("nose_pads"):  # (a teardrop nostril set into each pad, tilted out, dark inside)
        for sx in (-1, 1):
            at = front_of(body, c.mf + v(sx * 0.05, 0.0, 0.035)) + v(0, 0.012, 0)
            nos = uv_ball(tuple(at), 0.033 * K, (0.62, 0.42, 1.0), segs=40)
            for vv in nos.data.vertices:  # (a teardrop: wider at the bottom, narrowing up and outward; local to the ball)
                rel = vv.co.copy()
                up = max(0.0, rel.z) / (0.033 * K)
                rel.x *= 1.0 - 0.45 * up
                rel.x += sx * 0.35 * rel.z
                vv.co = rel
            solid(f"Nostril{sx}", nos, "Head", None)
            paint(nos, lambda p, n: S.get("nostril_c", rgb(150, 82, 92)), height)
            extras.append(nos)
    if S.get("smile"):  # (a smooth modelled smile: a soft U, its corners curling up into little dimples)
        w_, d_, l_ = S["smile"]
        pts = []
        for k_ in range(13):
            t = -1.0 + k_ / 6.0
            curl = 0.35 * d_ * max(0.0, abs(t) - 0.75) / 0.25  # (the corners lift)
            pts.append(c.mf + v(t * w_, 0.0, l_ - d_ * (1.0 - t * t) + curl))
        sm = line_on(body, MUZ, pts, 0.0075 * K)
        solid("Smile", sm, "Head", None)
        paint(sm, lambda p, n: S.get("smile_c", DP), height)
        extras.append(sm)
        for sx in (-1, 1):  # (the dimples: a short crease up and out at each corner)
            end = c.mf + v(sx * w_, 0.0, l_ + 0.35 * d_)
            dim = line_on(body, MUZ, [end, end + v(sx * 0.012, 0.0, 0.016), end + v(sx * 0.016, 0.0, 0.03)], 0.006 * K)
            solid(f"Dimple{sx}", dim, "Head", None)
            paint(dim, lambda p, n: S.get("smile_c", DP), height)
            extras.append(dim)
    if S.get("beard"):
        bt = surface(body, MUZ, (0, -0.4, -1.0), sink=0.01 * K)
        beard = cone(tuple(bt), tuple(bt + v(0, -0.02, -0.09)), 0.03 * K, 0.006 * K)
        solid("Beard", beard, "Head", None)
        paint(beard, lambda p, n: S["beard"], height)
        extras.append(beard)
    if S.get("bell"):  # (a red collar hugging the neck, a gold bell at its front)
        collar_at = v(0, -0.235 * bl, Z + 0.19) + v(*S.get("collar_off", (0, 0, 0)))
        neck_r = (surface(body, collar_at, (1, 0, 0)) - collar_at).length
        col = ring(tuple(collar_at), neck_r + 0.006 * K, 0.016 * K, axis=(0, -0.45, 1.0))
        solid("Collar", col, "Chest", None)
        paint(col, lambda p, n: rgb(214, 44, 40), height)
        bell_at = surface(body, collar_at, (0, -1, -0.45)) + v(0, -0.02, -0.03)
        if S["bell"] == "suzu":  # (a round Japanese bell: a gold ball, its slot painted dark)
            bell = uv_ball(tuple(bell_at + v(0, -0.01, -0.01)), 0.04 * K, segs=32)
        else:
            bell = cone(tuple(bell_at + v(0, 0, 0.025)), tuple(bell_at + v(0, 0, -0.05)), 0.022 * K, 0.045 * K)
        solid("Bell", bell, "Chest", None)
        paint(bell, lambda p, n, b=bell_at: rgb(90, 60, 30) if (S["bell"] == "suzu" and n.y < -0.3 and n.z < -0.1 and abs(p.x - b.x) < 0.008 * K) else rgb(238, 196, 60), height)
        extras += [col, bell]
    # tail
    tk = S.get("tail", "short")
    tc = S.get("tail_c", S["fur"])
    root = surface(body, v(0, 0.1 * bl, Z + 0.06), (0, 1.0, 0.35), sink=0.02 * K)  # (on the rump itself)
    if tk in ("tuft", "curl"):  # (melted into the body above: its bones follow its path)
        t = None
    elif tk == "curl":  # (a shiba's: up and curled over the back)
        cs = S.get("curl_size", 1.0)
        t = cone(tuple(root), tuple(root + v(0, -0.1 * cs, 0.2 * cs)), 0.075 * cs * K, 0.04 * cs * K, segs=32, bend=(0, 0.2 * cs * K, 0.08 * cs * K))
    elif tk == "bushy":  # (a fox's, a tanuki's: big, soft, low)
        t = cone(tuple(root), tuple(root + v(0, 0.34, -0.06)), 0.07 * K, 0.03 * K, segs=28, bend=(0, 0.0, 0.18 * K))
        for vv in t.data.vertices:  # (fat in its middle)
            d = (vv.co - root).length / (0.34 * K)
            vv.co = root + (vv.co - root) * 1.0 + (vv.co - (root + (v(0, 0.34, -0.06) - root) * d)) * (0.8 * math.sin(math.pi * min(1.0, d)))
    elif tk == "pom":  # (a rabbit's: a round white pom)
        t = uv_ball(tuple(root + v(0, 0.02, -0.02)), 0.07 * K)
    elif tk == "long":  # (a cat's: long, curving up)
        t = cone(tuple(root), tuple(root + v(0, 0.12, 0.34)), 0.035 * K, 0.028 * K, segs=24, bend=(0, 0.16 * K, -0.04 * K))
    elif tk == "squirrel":
        t = cone(tuple(root + v(0, -0.02, -0.04)), tuple(root + v(0, 0.02, 0.58)), 0.09 * K, 0.07 * K, segs=32, bend=(0, 0.26 * K, 0.0))
        for vv in t.data.vertices:
            d = max(0.0, min(1.0, (vv.co.z - root.z + 0.04 * K) / (0.62 * K)))
            ax = root + v(0, 0.26 * math.sin(math.pi * d) * 0.5, 0.0)
            vv.co.x *= 1.0 + 0.9 * math.sin(math.pi * d)
            vv.co.y = ax.y + (vv.co.y - ax.y) * (1.0 + 0.9 * math.sin(math.pi * d))
    elif tk == "curly":  # (a pig's corkscrew)
        t = cone(tuple(root), tuple(root + v(0, 0.08, 0.06)), 0.014 * K, 0.012 * K, bend=(0.05 * K, 0.0, 0.04 * K))
    else:  # short: a little upturned tuft (a goat's, a deer's)
        t = cone(tuple(root), tuple(root + v(0, 0.05, 0.1)), 0.05 * K, 0.02 * K, segs=24)
    if t is not None:
        solid("Tail", t, "Tail1", None)
        paint(t, lambda p, n: S.get("tail_colour", lambda p_, n_, root_: tc)(p, n, root) if callable(S.get("tail_colour")) else tc, height)
        extras.append(t)

    legs = {"FL": ("ArmL", "ForeL", "HoofFL"), "FR": ("ArmR", "ForeR", "HoofFR"), "BL": ("ThighL", "ShinL", "HoofBL"), "BR": ("ThighR", "ShinR", "HoofBR")}
    bones = [("Hips", tuple(v(0, 0.22 * bl, Z + 0.02)), tuple(v(0, -0.02 * bl, Z + 0.02)), None),
             ("Chest", tuple(v(0, -0.02 * bl, Z + 0.02)), tuple(v(0, -0.2 * bl, Z + 0.12)), "Hips"),
             ("Neck", tuple(v(0, -0.2 * bl, Z + 0.12)), tuple(HEAD + v(0, 0.06, -0.18 * hs)), "Chest"),
             ("Head", tuple(HEAD + v(0, 0.06, -0.18 * hs)), tuple(HEAD + v(0, -0.26 * hs, -0.12 * hs)), "Neck"),
             ("EarL", tuple(ear_bases[-1][0]), tuple(ear_bases[-1][1]), "Head"), ("EarR", tuple(ear_bases[1][0]), tuple(ear_bases[1][1]), "Head"),
             ("Tail1", tuple(tail_path[1] if tail_path else root), tuple(tail_path[2] if tail_path else root + v(0, 0.12, -0.05)), "Hips"),
             ("Tail2", tuple(tail_path[2] if tail_path else root + v(0, 0.12, -0.05)), tuple(tail_path[-1] + v(0, 0.0, -0.08) if tail_path else root + v(0, 0.2, -0.25)), "Tail1")]
    for sx, sd in ((-1, "L"), (1, "R")):
        x = sx * LX
        fx = x * (0.8 if sit else 1.0)
        bones += [(f"Arm{sd}", tuple(v(fx, FY, Z - 0.04)), tuple(v(fx, FY, (Z + foot_z) * 0.5)), "Chest"),
                  (f"Fore{sd}", tuple(v(fx, FY, (Z + foot_z) * 0.5)), tuple(v(fx, FY, foot_z)), f"Arm{sd}"),
                  (f"HoofF{sd}", tuple(v(fx, FY, foot_z)), tuple(v(fx, FY - 0.02, 0.0)), f"Fore{sd}"),
                  (f"Thigh{sd}", tuple(v(x, BY, Z - 0.02)), tuple(v(x, BY, (Z + foot_z) * 0.5)), "Hips"),
                  (f"Shin{sd}", tuple(v(x, BY, (Z + foot_z) * 0.5)), tuple(v(x, BY, foot_z)), f"Thigh{sd}"),
                  (f"HoofB{sd}", tuple(v(x, BY, foot_z)), tuple(v(x, BY - 0.02, 0.0)), f"Shin{sd}")]
    rig = armature(bones)
    ob = bind(body, extras, rig)
    ob.data.materials.clear()
    ob.data.materials.append(material())
    act = dict(swing=0.38, lift=0.7, bob=0.012 * K, nod=0.05, eat_drop=0.75, lie=0.26 * K * leg)
    act.update(S.get("act", {}))
    quad_actions(rig, legs, act)
    export(name)


# --- colour helpers ----------------------------------------------------------------------------------------------------

WH, BK = rgb(248, 245, 242), rgb(34, 32, 34)
PK, DP = rgb(248, 200, 198), rgb(214, 140, 142)


def under(p, n, c, top, bottom_c, z0, z1):
    """`bottom_c` on the underside (between heights z0 and z1, facing down or low)."""
    return top.lerp(bottom_c, _smooth(z1, z0, p.z) * max(0.0, min(1.0, 0.5 - n.z)))


def mouth(p, c, col, w=0.1, depth=0.035, lift=-0.035, width_line=0.006):
    """A small painted smile under the nose (the muzzle's front c.mf)."""
    K = c.K
    if p.y < c.mf.y + 0.05 * K:
        u = p.x / (w * K)
        sz = c.mf.z + lift * K - depth * K * (1.0 - u * u)
        if abs(u) < 1.0:
            return 1.0 - _smooth(width_line * K, (width_line + 0.005) * K, abs(p.z - sz))
    return 0.0


def cow_colour(p, n, c):
    K, Z, MUZ, mf = c.K, c.Z, c.MUZ, c.mf
    col = WH
    patches = [((0.2, -0.52, Z + 0.47), (0.15, 0.22, 0.19)), ((-0.27, -0.37, Z + 0.5), (0.06, 0.1, 0.14)),
               ((0.2, 0.0, Z + 0.06), (0.16, 0.22, 0.2)), ((-0.2, 0.14, Z + 0.04), (0.15, 0.18, 0.17)),
               ((0.0, 0.32, Z + 0.24), (0.24, 0.14, 0.1)), ((0.2, 0.3, Z - 0.08), (0.12, 0.11, 0.13)), ((-0.2, -0.2, Z + 0.16), (0.12, 0.1, 0.11))]
    for i, (ctr, r) in enumerate(patches):
        col = col.lerp(BK, blob_mask(p / K, ctr, r, warp=0.1, f=2.0, seed=i * 3.1))
    # (the owner, 12 Dec: "the pink on the face is too large, like the reference": only the muzzle's own front oval)
    front = MUZ + Vector((0, -0.06 * K, -0.01 * K))
    dm = Vector(((p.x - front.x) / (0.235 * K), (p.y - front.y) / (0.17 * K), (p.z - front.z) / (0.165 * K))).length
    col = col.lerp(PK, (1.0 - _smooth(0.97, 1.0, dm)) * _smooth(-0.05, -0.35, n.y))
    if not c.S.get("nose_pads"):
        for sx in (-1, 1):
            dn = Vector(((p.x - sx * 0.075 * K) / (0.022 * K), (p.y - mf.y) / (0.05 * K), (p.z - mf.z - 0.06 * K) / (0.03 * K))).length
            col = col.lerp(DP, 1.0 - _smooth(0.8, 1.0, dn))
    dc = Vector((p.x / (0.15 * K), (p.y + 0.14 * K) / (0.15 * K), (p.z - (Z - 0.06) * K) / (0.15 * K))).length
    col = col.lerp(PK, (1.0 - _smooth(0.95, 1.0, dc)) * 0.85)
    if p.z < (Z - 0.12) * K and abs(p.y - 0.12 * K) < 0.13 * K and abs(p.x) < 0.13 * K:
        col = col.lerp(PK, 0.95)
    return col


def a02_cow():
    # (the owner, 12 Dec: "remove the hair, make it look cuter": no crest; a bigger head on shorter legs, bigger shiny
    # eyes, blush on the cheeks, a rounder smile)
    chibi_quad("a02_cow", dict(k=1.0, fur=WH, colour=cow_colour, muzzle="cow", ears="cup", horns="cow",
                               bell=True, udder=True, tail="tuft", ear_inner=PK, ear_c=WH, eye_side=0.8, eye_up=0.08, eye_r=0.07, eye_sink=0.018,
                               hs=1.14, leg=0.85, lr=1.08, hoof=rgb(130, 124, 124), hoof_groove=rgb(80, 74, 74),
                               glint2=True, smile=(0.085, 0.035, -0.035), smile_c=rgb(196, 112, 120), nose_pads=True,
                               nostril_c=rgb(166, 90, 102)))


def _face_front(p, n, c, r=0.22):
    """How much a point is on the front of the face (0..1)."""
    d = (p - c.HEAD).length / (r * c.K)
    return _smooth(-0.1, -0.5, n.y) * (1.0 - _smooth(0.9, 1.25, d))


def _below(p, z, soft=0.03, K=1.0):
    return _smooth(z + soft, z - soft, p.z / K)


def sheep_colour(p, n, c):
    K = c.K
    wool, face = rgb(252, 250, 246), rgb(232, 202, 166)
    col = wool
    # the face and the legs bare: soft tan
    head_d = (p - c.HEAD).length / K
    if head_d < 0.36 and p.y < c.HEAD.y + 0.02 * K and p.z < c.HEAD.z + 0.14 * K:
        col = face
    if (p - c.MUZ).length / K < 0.2:
        col = rgb(238, 212, 180)
    col = col.lerp(face, _below(p, c.Z - 0.22, 0.02, K))
    col = col.lerp(rgb(110, 76, 60), mouth(p, c, rgb(110, 76, 60), w=0.06, depth=0.02, lift=-0.05))
    return col


def _wool(n_puffs, bl, bw, bh, seed=7):
    def more(m, v, Z, HEAD):
        rnd = random.Random(seed)
        for _ in range(n_puffs):  # (the fleece: soft round puffs all over the body, melting together)
            a = rnd.uniform(-0.5, math.pi + 0.5)
            y = rnd.uniform(-0.4, 0.4) * bl
            r_ = 0.27 * bh
            m.ball(tuple(v(math.cos(a) * r_ * 0.86 * bw, y + 0.03, Z + math.sin(a) * r_ * 0.9)), rnd.uniform(0.065, 0.08) * v(1, 0, 0).x, 2.4)
        for k_ in range(7):  # (a woolly cap on the head)
            a = k_ / 7.0 * math.tau
            m.ball(tuple(HEAD + v(math.cos(a) * 0.09, 0.02 + math.sin(a) * 0.06, 0.24)), 0.075 * v(1, 0, 0).x, 2.2)
    return more


def goat_colour(p, n, c):
    K = c.K
    tan, cream = rgb(214, 170, 116), rgb(246, 230, 196)
    col = tan
    if abs(p.x) < 0.05 * K and p.y < c.HEAD.y and p.z > c.MUZ.z:  # (the blaze down the face)
        col = cream
    if (p - c.MUZ).length / K < 0.17:
        col = cream
    dc = Vector((p.x / (0.16 * K), (p.y + 0.14 * K) / (0.15 * K), (p.z - (c.Z - 0.05) * K) / (0.17 * K))).length
    col = col.lerp(cream, 1.0 - _smooth(0.92, 1.0, dc))
    col = col.lerp(cream, _below(p, 0.16, 0.02, K))
    col = col.lerp(rgb(110, 76, 60), mouth(p, c, rgb(110, 76, 60), w=0.05, depth=0.015, lift=-0.04))
    return col


def shiba_colour(p, n, c):
    K = c.K
    org, cream = rgb(222, 140, 70), rgb(250, 238, 220)
    col = org
    if (p - c.MUZ).length / K < 0.2:
        col = cream
    for sx in (-1, 1):  # (the cream cheeks, the eyebrow dots)
        col = col.lerp(cream, blob_mask(p / K, (sx * 0.15, c.HEAD.y / K - 0.2, c.HEAD.z / K - 0.1), (0.1, 0.1, 0.09), warp=0.04))
        col = col.lerp(cream, blob_mask(p / K, (sx * 0.1, c.HEAD.y / K - 0.22, c.HEAD.z / K + 0.14), (0.03, 0.05, 0.022), warp=0.02))
    dc = Vector((p.x / (0.16 * K), (p.y + 0.12 * K) / (0.16 * K), (p.z - (c.Z - 0.04) * K) / (0.2 * K))).length
    col = col.lerp(cream, 1.0 - _smooth(0.92, 1.0, dc))
    col = col.lerp(cream, _smooth(-0.2, -0.6, n.z) * _below(p, c.Z, 0.05, K))
    col = col.lerp(cream, _below(p, 0.1, 0.015, K))
    col = col.lerp(rgb(60, 40, 34), mouth(p, c, rgb(60, 40, 34), w=0.05, depth=0.016, lift=-0.04))
    return col


def calico_colour(p, n, c):
    K, Z = c.K, c.Z
    col = rgb(250, 248, 244)
    org, blk = rgb(232, 150, 72), rgb(52, 44, 42)
    spots = [((0.15, 0.05, Z + 0.12), (0.12, 0.16, 0.13), org), ((-0.12, 0.2, Z + 0.1), (0.1, 0.12, 0.12), blk), ((0.0, 0.3, Z + 0.2), (0.14, 0.08, 0.08), org),
             ((0.14, c.HEAD.y / K + 0.02, c.HEAD.z / K + 0.12), (0.12, 0.12, 0.11), org), ((-0.15, c.HEAD.y / K + 0.03, c.HEAD.z / K + 0.12), (0.1, 0.1, 0.1), blk)]
    for i, (ctr, r, cc) in enumerate(spots):
        col = col.lerp(cc, blob_mask(p / K, ctr, r, warp=0.12, f=2.4, seed=i * 2.3))
    col = col.lerp(rgb(200, 120, 120), mouth(p, c, rgb(200, 120, 120), w=0.05, depth=0.014, lift=-0.035))
    return col


def plain_colour(fur, belly, muzzle=None, lips=rgb(70, 50, 44), socks=None, sock_z=0.12, chest=None, extra=None):
    def f(p, n, c):
        K = c.K
        col = fur
        col = col.lerp(belly, _smooth(-0.15, -0.55, n.z) * _below(p, c.Z + 0.02, 0.05, K))
        if chest is not None:
            dc = Vector((p.x / (0.15 * K), (p.y + 0.12 * K) / (0.16 * K), (p.z - (c.Z - 0.02) * K) / (0.2 * K))).length
            col = col.lerp(chest, 1.0 - _smooth(0.92, 1.0, dc))
        if muzzle is not None and (p - c.MUZ).length / K < 0.18:
            col = muzzle
        if socks is not None:
            col = col.lerp(socks, _below(p, sock_z, 0.02, K))
        if extra is not None:
            col = extra(p, n, c, col)
        col = col.lerp(lips, mouth(p, c, lips, w=0.05, depth=0.015, lift=-0.04))
        return col
    return f


def _tanuki_mask(p, n, c, col):
    K = c.K
    for sx in (-1, 1):
        col = col.lerp(rgb(58, 46, 40), blob_mask(p / K, (sx * 0.12, c.HEAD.y / K - 0.24, c.HEAD.z / K + 0.02), (0.1, 0.08, 0.075), warp=0.05))
    return col


def _hare_tips(p, n, c, col):
    return col


def _deer_spots(p, n, c, col):
    K, Z = c.K, c.Z
    for i, (x, y) in enumerate(((0.12, -0.12), (-0.12, -0.1), (0.14, 0.05), (-0.14, 0.06), (0.12, 0.2), (-0.12, 0.22), (0.05, -0.02), (-0.05, 0.12))):
        col = col.lerp(rgb(250, 244, 232), blob_mask(p / K, (x, y, Z + 0.22), (0.028, 0.028, 0.03), warp=0.02, seed=i))
    return col


def _macaque_face(p, n, c, col):
    K = c.K
    d = Vector(((p.x - c.HEAD.x) / (0.2 * K), (p.y - c.HEAD.y + 0.2 * K) / (0.14 * K), (p.z - c.HEAD.z + 0.02 * K) / (0.2 * K))).length
    return col.lerp(rgb(236, 140, 130), 1.0 - _smooth(0.9, 1.0, d))


def _piglet_stripes(p, n, c, col):
    K, Z = c.K, c.Z
    for x in (-0.13, -0.065, 0.0, 0.065, 0.13):
        if abs(p.x / K - x) < 0.016 and p.z / K > Z + 0.05 and abs(p.y / K) < 0.33:
            col = col.lerp(rgb(236, 214, 170), 0.9)
    return col


def a08_sheep():
    chibi_quad("a08_sheep", dict(k=0.85, fur=rgb(248, 244, 232), colour=sheep_colour, muzzle="flat", ms=1.0, ears="cup", ear_l=0.8, ear_droop=0.06,
                                 ear_c=rgb(232, 202, 166), ear_inner=rgb(240, 186, 176), nose_c=rgb(110, 76, 60), nose_r=0.03,
                                 more=_wool(130, 1.0, 1.05, 1.05), bw=1.05, bh=1.05, hoof=rgb(96, 72, 60), tail="short", tail_c=rgb(248, 244, 232)))


def a07_goat():
    chibi_quad("a07_goat", dict(k=0.85, fur=rgb(214, 170, 116), colour=goat_colour, muzzle="goat", ms=0.95, snout_len=1.2, ears="cup", ear_l=1.05,
                                ear_droop=0.04, ear_c=rgb(214, 170, 116), ear_inner=rgb(244, 200, 180), horns="goat", horn_c=rgb(120, 104, 92),
                                beard=rgb(246, 230, 196), nose_c=rgb(90, 64, 54), eyes="brown", leg=1.2, bl=0.92, bw=0.9, hoof=rgb(80, 70, 66),
                                tail="short", tail_c=rgb(246, 230, 196)))


def shiba_toy_colour(p, n, c):
    """The shiba in the new style (like the owner's cow and chicken models): clean soft-edged fields of warm orange and
    cream (urajiro): the muzzle and cheeks, two eyebrow dots, the chest bib, the belly, white socks."""
    K, hs = c.K, c.S.get("hs", 1.0)
    org, cream = rgb(226, 138, 62), rgb(252, 242, 226)
    col = org
    H = c.HEAD / K
    col = col.lerp(cream, blob_mask(p / K, tuple(c.MUZ / K + Vector((0, -0.02, -0.02))), (0.2 * hs, 0.2 * hs, 0.15 * hs), warp=0.02))
    for sx in (-1, 1):  # (cream cheeks under the eyes, two eyebrow dots above them)
        col = col.lerp(cream, blob_mask(p / K, (sx * 0.17 * hs, H.y - 0.17 * hs, H.z - 0.12 * hs), (0.12 * hs, 0.12 * hs, 0.1 * hs), warp=0.02))
        col = col.lerp(cream, blob_mask(p / K, (sx * 0.12 * hs, H.y - 0.25 * hs, H.z + 0.12 * hs), (0.035 * hs, 0.04, 0.028 * hs), warp=0.0))
    dc = Vector((p.x / (0.15 * K), (p.y + 0.14 * K) / (0.15 * K), (p.z - (c.Z - 0.02) * K) / (0.2 * K))).length
    col = col.lerp(cream, (1.0 - _smooth(0.9, 1.0, dc)) * _smooth(0.1, -0.35, n.y))  # (the bib: on the front only)
    col = col.lerp(cream, _smooth(-0.2, -0.6, n.z) * _below(p, c.Z, 0.05, K))
    col = col.lerp(cream, _below(p, 0.09, 0.012, K))
    return col


def _shiba_tail(p, n, root):  # (orange on top, cream underneath and on the inside of the curl)
    return rgb(226, 138, 62).lerp(rgb(252, 242, 226), _smooth(0.1, -0.4, n.z))


def a03_shiba():
    """The owner, 12 Dec: "redraw it like the cow and chicken new style": a big round head, a short round body on
    stubby legs, a short muzzle, small bead eyes, a blush, rounded triangle ears, a fat curl of a tail, a red collar
    with a round gold bell."""
    chibi_quad("a03_shiba", dict(k=0.5, fur=rgb(226, 138, 62), colour=shiba_toy_colour, muzzle="snout", ms=1.0, snout_len=0.7,
                                 hs=1.22, head_size=(1.05, 0.95, 0.94), leg=0.38, lr=1.25, bl=0.9, bh=1.05, muz_y=-0.17, muz_z=-0.13,
                                 eyes="black", eye_r=0.045, eye_side=0.5, eye_up=0.1, glint2=True, blush=rgb(246, 150, 140),
                                 ears="point", ear_l=0.85, ear_w=1.2, ear_inner=rgb(252, 236, 222), ear_c=rgb(226, 138, 62),
                                 feet="paw", nose_c=rgb(36, 28, 28), nose_r=0.036, smile=(0.035, 0.018, -0.045), smile_c=rgb(70, 46, 40),
                                 tail="curl", curl_size=1.0, tail_under=rgb(252, 242, 226), bell="suzu", collar_off=(0, 0.0, -0.03),
                                 act=dict(eat_drop=0.42, eat_head=0.12, sleep_nod=0.3)))


def a04_cat():
    chibi_quad("a04_cat", dict(k=0.4, fur=rgb(250, 248, 244), colour=calico_colour, muzzle="flat", ms=0.9, ears="point", ear_l=0.9, ear_w=1.05,
                               ear_inner=rgb(246, 196, 196), feet="paw", nose_c=rgb(232, 140, 150), nose_r=0.024, tail="long", tail_c=rgb(232, 150, 72),
                               eyes="brown", leg=0.95, bl=1.05, bw=0.92))


def a09_rabbit():
    chibi_quad("a09_rabbit", dict(k=0.36, fur=rgb(250, 248, 246), colour=plain_colour(rgb(250, 248, 246), rgb(252, 252, 252), lips=rgb(220, 150, 156)),
                                  muzzle="flat", ms=0.9, ears="long", ear_inner=rgb(248, 190, 196), feet="paw", sit=True, leg=0.6, bl=0.95, bh=1.08,
                                  nose_c=rgb(236, 150, 160), nose_r=0.022, tail="pom", tail_c=rgb(255, 255, 255)))


def hare_a():
    chibi_quad("hare_a", dict(k=0.34, fur=rgb(170, 136, 100), colour=plain_colour(rgb(170, 136, 100), rgb(236, 224, 204), muzzle=rgb(236, 224, 204)),
                              muzzle="flat", ms=0.9, ears="long", ear_l=1.15, ear_inner=rgb(226, 186, 170), ear_tip=rgb(48, 40, 36), feet="paw", sit=True,
                              leg=0.6, bl=0.98, bh=1.05, nose_c=rgb(150, 100, 96), nose_r=0.022, tail="pom", tail_c=rgb(246, 242, 236)))


def white_hare_a():
    chibi_quad("white_hare_a", dict(k=0.34, fur=rgb(252, 252, 250), colour=plain_colour(rgb(252, 252, 250), rgb(255, 255, 255)),
                                    muzzle="flat", ms=0.9, ears="long", ear_l=1.15, ear_inner=rgb(248, 200, 204), ear_tip=rgb(48, 44, 42), feet="paw",
                                    sit=True, leg=0.6, bl=0.98, bh=1.05, nose_c=rgb(230, 160, 166), nose_r=0.022, tail="pom", tail_c=rgb(255, 255, 255)))


def serow_a():
    chibi_quad("serow_a", dict(k=0.8, fur=rgb(92, 86, 80), colour=plain_colour(rgb(92, 86, 80), rgb(130, 122, 112), muzzle=rgb(226, 220, 210),
                                                                               chest=rgb(220, 214, 204), lips=rgb(60, 52, 48)),
                               muzzle="snout", ms=1.0, ears="point", ear_c=rgb(92, 86, 80), ear_inner=rgb(170, 152, 140), horns="nubs",
                               horn_c=rgb(40, 36, 34), hoof=rgb(46, 42, 40), nose_c=rgb(30, 28, 28), leg=1.15, tail="short", tail_c=rgb(92, 86, 80)))


def tanuki_a():
    chibi_quad("tanuki_a", dict(k=0.44, fur=rgb(168, 140, 106), colour=plain_colour(rgb(168, 140, 106), rgb(130, 108, 84), muzzle=rgb(238, 226, 206),
                                                                                    socks=rgb(70, 56, 46), sock_z=0.2, extra=_tanuki_mask),
                                muzzle="snout", ms=0.95, ears="round", ear_c=rgb(70, 56, 46), ear_inner=rgb(150, 124, 100), feet="paw",
                                nose_c=rgb(30, 26, 24), tail="bushy", tail_c=rgb(150, 124, 94), bw=1.08, bh=1.05))


def fox_a():
    def fox_tail(p, n, root):
        return rgb(222, 120, 50) if (p - root).length < 0.25 * 0.5 else rgb(250, 246, 240)
    chibi_quad("fox_a", dict(k=0.5, fur=rgb(226, 124, 52), colour=plain_colour(rgb(226, 124, 52), rgb(250, 244, 236), muzzle=rgb(250, 246, 240),
                                                                               chest=rgb(250, 246, 240), socks=rgb(48, 36, 32), sock_z=0.16),
                             muzzle="snout", ms=1.0, snout_len=1.25, ears="point", ear_l=1.15, ear_c=rgb(226, 124, 52), ear_inner=rgb(250, 240, 230),
                             ear_tip=rgb(48, 36, 32), feet="paw", nose_c=rgb(26, 22, 22), tail="bushy", tail_c=rgb(226, 124, 52), tail_colour=fox_tail))


def deer_a():
    chibi_quad("deer_a", dict(k=0.85, fur=rgb(184, 124, 74), colour=plain_colour(rgb(184, 124, 74), rgb(246, 236, 220), muzzle=rgb(150, 100, 64),
                                                                                  chest=rgb(246, 236, 220), extra=_deer_spots),
                              muzzle="snout", ms=0.95, snout_len=1.1, ears="point", ear_l=1.15, ear_w=1.15, ear_c=rgb(184, 124, 74),
                              ear_inner=rgb(246, 226, 210), horns="antler", horn_c=rgb(190, 160, 120), hoof=rgb(60, 48, 44), nose_c=rgb(30, 26, 24),
                              leg=1.45, lr=0.8, bl=0.95, bw=0.88, eyes="brown", tail="short", tail_c=rgb(250, 246, 240)))


def squirrel_a():
    chibi_quad("squirrel_a", dict(k=0.24, fur=rgb(186, 110, 62), colour=plain_colour(rgb(186, 110, 62), rgb(246, 234, 214), chest=rgb(246, 234, 214)),
                                  muzzle="flat", ms=0.9, ears="point", ear_l=0.9, ear_c=rgb(186, 110, 62), ear_inner=rgb(230, 170, 140),
                                  ear_tip=rgb(140, 80, 46), feet="paw", sit=True, leg=0.6, bh=1.05, nose_c=rgb(70, 46, 40), nose_r=0.024,
                                  tail="squirrel", tail_c=rgb(196, 120, 70)))


def macaque_a():
    chibi_quad("macaque_a", dict(k=0.5, fur=rgb(170, 150, 128), colour=plain_colour(rgb(170, 150, 128), rgb(196, 180, 158), extra=_macaque_face,
                                                                                     lips=rgb(170, 80, 80)),
                                 muzzle="flat", ms=1.0, ears="round", ear_l=0.8, ear_c=rgb(226, 150, 136), ear_inner=rgb(236, 168, 156), feet="paw",
                                 nose_c=rgb(160, 80, 76), nose_r=0.02, tail="short", tail_c=rgb(170, 150, 128), leg=1.05))


def boar_piglet_a():
    chibi_quad("boar_piglet_a", dict(k=0.38, fur=rgb(156, 112, 76), colour=plain_colour(rgb(156, 112, 76), rgb(140, 100, 70), extra=_piglet_stripes,
                                                                                         lips=rgb(110, 70, 60)),
                                     muzzle="pig", ms=0.9, snout_c=rgb(214, 156, 140), ears="point", ear_l=0.8, ear_c=rgb(140, 100, 70),
                                     ear_inner=rgb(214, 156, 140), hoof=rgb(70, 52, 44), tail="curly", tail_c=rgb(140, 100, 70), bw=1.1, bh=1.08, leg=0.85))


# --- birds -------------------------------------------------------------------------------------------------------------

def bird_actions(rig, spec):
    """A bird's actions: a waddling walk, an idle (a tilt of the head, a wing flick, the tail), pecking, sleeping."""
    walk = Act(rig, "walk", 16)
    hop = spec.get("hop", 0.0)  # (a rabbit's, a hare's, a squirrel's: both feet together, a bounce, the body tipping forward)
    for f in range(0, 17, 2):
        t = f / 16.0
        sw = math.sin(t * math.tau)
        if hop:
            up = max(0.0, math.sin(t * math.tau))  # (in the air half the cycle)
            for side in ("L", "R"):
                walk.rot(f + 1, f"Thigh{side}", (-0.5 * up + 0.25 * (1 - up), 0, 0))
                walk.rot(f + 1, f"Shin{side}", (0.5 * (1 - up), 0, 0))
            walk.loc(f + 1, "Hips", (0, 0, up * hop))
            walk.rot(f + 1, "Hips", (-0.12 * up, 0, 0))
            walk.rot(f + 1, "WingL", (0, 0.2 * up, 0))
            walk.rot(f + 1, "WingR", (0, -0.2 * up, 0))
            walk.rot(f + 1, "Tail1", (0.2 * up, 0, 0))
            continue
        for side, sgn in (("L", 1.0), ("R", -1.0)):
            walk.rot(f + 1, f"Thigh{side}", (0.55 * sw * sgn, 0, 0))
            walk.rot(f + 1, f"Shin{side}", (-0.35 * max(0.0, -sw * sgn), 0, 0))
        walk.rot(f + 1, "Hips", (0, sw * 0.1, 0))  # (the body rolls side to side: a waddle)
        walk.loc(f + 1, "Hips", (0, 0, abs(math.cos(t * math.tau)) * spec.get("bob", 0.01)))
        walk.rot(f + 1, "Neck", (0.12 * math.sin(t * math.tau * 2), 0, 0))
        walk.rot(f + 1, "Tail1", (0, 0, 0.15 * sw))
        if spec.get("arms"):  # (an upright animal's arms swing against its legs)
            walk.rot(f + 1, "WingL", (-0.35 * sw, 0, 0))
            walk.rot(f + 1, "WingR", (0.35 * sw, 0, 0))
    walk.done()
    idle = Act(rig, "idle", 96)
    for f in range(0, 97, 4):
        t = f / 96.0
        idle.rot(f + 1, "Chest", (0.02 * math.sin(t * math.tau * 2), 0, 0))
        tilt = 0.3 * _smooth(0.3, 0.4, t) * (1 - _smooth(0.6, 0.7, t))
        idle.rot(f + 1, "Head", (0, tilt, 0.25 * math.sin(t * math.tau)))
        flick = 0.35 * math.exp(-((t - 0.8) * 25) ** 2)
        idle.rot(f + 1, "WingL", (0, flick, 0))
        idle.rot(f + 1, "WingR", (0, -flick, 0))
        idle.rot(f + 1, "Tail1", (0, 0, 0.25 * math.sin(t * math.tau * 3) * math.exp(-((t - 0.5) * 6) ** 2)))
    idle.done()
    eat = Act(rig, "eat", 36)
    for f in range(0, 37, 2):
        t = f / 36.0
        peck = max(0.0, math.sin(t * math.tau * 3)) ** 2
        k = spec.get("peck", 1.0)  # (an upright animal bows less: a nibble, not a bird's peck to the ground)
        eat.rot(f + 1, "Chest", ((-0.35 - 0.2 * peck) * k, 0, 0))
        eat.rot(f + 1, "Neck", ((-0.5 - 0.6 * peck) * k, 0, 0))
        eat.rot(f + 1, "Tail1", (0.3, 0, 0))
    eat.done()
    sleep = Act(rig, "sleep", 48)
    for f in range(0, 49, 4):
        t = f / 48.0
        if spec.get("upright"):  # (a plush-toy animal dozes standing: it settles, leans a little, its head nods to one side;
            # folding its stubby legs would tear its round body)
            sleep.loc(f + 1, "Hips", (0, 0, -spec.get("lie", 0.05) * 0.15))
            sleep.rot(f + 1, "Chest", (-0.1 + 0.03 * math.sin(t * math.tau), 0, 0))
            sleep.rot(f + 1, "Neck", (-0.2, 0, 0.15))
            sleep.rot(f + 1, "Head", (-0.2, 0, 0.25))
            continue
        sleep.loc(f + 1, "Hips", (0, 0, -spec.get("lie", 0.05)))
        sleep.rot(f + 1, "Chest", (0.03 * math.sin(t * math.tau), 0, 0))
        sleep.rot(f + 1, "Neck", (-0.35, 0, 0.5))
        sleep.rot(f + 1, "Head", (-0.3, 0, 0.4))
        for side in ("L", "R"):
            sleep.rot(f + 1, f"Thigh{side}", (-1.0, 0, 0))
            sleep.rot(f + 1, f"Shin{side}", (1.8, 0, 0))
    sleep.done()


def chibi_bird(name, S):
    """A chibi bird like the owner's reference chick: one smooth body (an egg with a big round head growing from it), a
    scalloped collar of feathers, layered wing feathers, a fan of rounded tail feathers, a comb and wattles (a hen),
    a bill (a duck), big eyes, blush cheeks, short scaly legs with toes. K: its size (the hen 1)."""
    reset()
    K = S.get("k", 1.0)

    def v(x, y, z):
        return Vector((x * K, y * K, z * K))

    m = Meta(name + "Meta", resolution=0.006 * K)
    lz = S.get("leg", 0.07)
    bl, bh = S.get("bl", 1.0), S.get("bh", 1.0)
    BODY = v(0, 0.02, lz + 0.13 * bh)
    m.ball(tuple(BODY), 0.16 * K, 2.4, (0.95, 1.05 * bl, 0.95 * bh))
    m.ball(tuple(BODY + v(0, -0.02, -0.03)), 0.14 * K, 2.0, (1.0, 1.1 * bl, 0.8))
    HEAD = v(0, -0.03 - S.get("hy", 0.0), lz + 0.13 * bh + S.get("neck", 0.15))
    hr = S.get("hr", 0.135)
    m.ball(tuple(HEAD), hr * K, 2.6, S.get("head_size", (0.96, 0.94, 1.0)))
    if S.get("neck", 0.15) > 0.18:  # (a longer neck: a heron's, a duck's)
        m.limb(tuple(BODY + v(0, -0.05, 0.05)), tuple(HEAD + v(0, 0.02, -0.06)), 0.07 * K, 2.0)
    body = m.mesh(smooth=6)
    c = C()
    c.K, c.HEAD, c.BODY, c.S = K, HEAD, BODY, S
    height = HEAD.z + hr * K
    paint(body, lambda p, n: S["colour"](p, n, c), height, seed=4.0)
    extras = []
    feather = S.get("feather_c", S["body_c"])
    edge = S.get("edge_c", feather * 0.9)

    def feather_paint(ob, base, tip_c, root, tip):
        def f(p, n):
            d = tip - root
            along = (p - root).dot(d.normalized()) / max(1e-6, d.length)
            return base.lerp(tip_c, _smooth(0.6, 1.0, along))
        paint(ob, f, height)

    # the scalloped collar where the head meets the body
    if S.get("collar_feathers", True):
        ring_z = HEAD.z - hr * K * 0.78
        for k_ in range(18):  # (soft overlapping scallops, rounded, bulging a little outward)
            a = k_ / 18.0 * math.tau
            d = Vector((math.cos(a), math.sin(a) * 0.92, 0))
            root = surface(body, Vector((HEAD.x, HEAD.y, ring_z + 0.02 * K)), d + Vector((0, 0, -0.1)), sink=0.006 * K)
            tip = root + d * 0.016 * K + Vector((0, 0, -0.045 * K))
            fe = leaf(tuple(root), tuple(tip), 0.072 * K, 0.016 * K, cup=0.3, round_tip=1.0, side_dir=(-d.y, d.x, 0))
            solid(f"Collar{k_}", fe, "Chest", None)
            feather_paint(fe, feather, edge, root, tip)
            extras.append(fe)
    if S.get("skirt", True):  # (a ring of little feathers above the legs: the chick's feathered "pants")
        ring_z = lz * K + 0.05 * K
        for k_ in range(16):
            a = k_ / 16.0 * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            root = surface(body, Vector((BODY.x, BODY.y, ring_z + 0.03 * K)), d + Vector((0, 0, -0.25)), sink=0.004 * K)
            tip = root + d * 0.012 * K + Vector((0, 0, -0.04 * K))
            fe = leaf(tuple(root), tuple(tip), 0.058 * K, 0.014 * K, cup=0.3, round_tip=1.0, side_dir=(-d.y, d.x, 0))
            solid(f"Skirt{k_}", fe, "Hips", None)
            feather_paint(fe, feather, edge, root, tip)
            extras.append(fe)
    # wings: rounded feathers lying flat on each side, layered from the shoulder down and back
    for sd, sx in (("L", -1), ("R", 1)):
        sh = surface(body, BODY + v(0, -0.02, 0.04), (sx, 0.0, 0.25), sink=0.006 * K)
        for k_ in range(4):
            root = surface(body, BODY + v(0, -0.02 + 0.022 * k_, 0.04 - 0.012 * k_), (sx, 0.05 + 0.1 * k_, 0.2), sink=0.004 * K)
            tip = root + v(sx * 0.008, 0.025 + 0.012 * k_, -0.11 + 0.01 * k_)
            fe = leaf(tuple(root), tuple(tip), (0.07 - 0.006 * k_) * K, 0.016 * K, cup=0.3, round_tip=1.0, side_dir=(0, 1, 0.3))
            solid(f"Wing{sd}{k_}", fe, f"Wing{sd}", None)
            feather_paint(fe, S.get("wing_c", feather), S.get("wing_tip", edge), root, tip)
            extras.append(fe)
    # tail feathers
    tail_root = surface(body, BODY, (0, 1.0, 0.35), sink=0.015 * K)
    for k_, a in enumerate(S.get("tail_fan", (-0.6, -0.3, 0.0, 0.3, 0.6))):  # (a fan of rounded feathers out the back)
        tip = tail_root + v(math.sin(a) * 0.06, 0.08, (0.04 + 0.02 * math.cos(a * 2)) * S.get("tail_up", 1.0))
        fe = leaf(tuple(tail_root), tuple(tip), 0.045 * K, 0.016 * K, cup=0.25, round_tip=1.0, side_dir=(math.cos(a), -math.sin(a), 0))
        solid(f"Tail{k_}", fe, "Tail1", None)
        feather_paint(fe, S.get("tail_c", feather), S.get("tail_tip", edge), tail_root, tip)
        extras.append(fe)
    # eyes
    er = S.get("eye_r", 0.034) * K
    for sx in (-1, 1):
        at = surface(body, HEAD, (sx * S.get("eye_side", 0.55), -0.8, 0.12), sink=0.008 * K)
        w = uv_ball(tuple(at), er * 1.04, (0.85, 0.5, 1.05))
        solid(f"EyeWhite{sx}", w, "Head", None)
        paint(w, lambda p, n: rgb(250, 248, 244), height)
        e = uv_ball(tuple(at + v(0, -0.011, 0)), er * 0.9, (0.85, 0.5, 1.05))  # (the iris in front, filling most of the eye)
        solid(f"Eye{sx}", e, "Head", None)
        paint(e, lambda p, n, at=at: rgb(26, 16, 12).lerp(S.get("iris", rgb(120, 66, 30)), _smooth(er * 0.3, er * 0.75, (p - at).length)), height)
        g = uv_ball(tuple(at + Vector((sx * er * 0.25, -er * 0.6, er * 0.4))), er * 0.24)
        solid(f"Glint{sx}", g, "Head", None)
        paint(g, lambda p, n: rgb(255, 255, 255) * 1.3, height)
        extras += [w, e, g]
    # beak or bill
    front = surface(body, HEAD, (0, -1.0, -0.15), sink=0.01 * K)
    if S.get("bill"):
        bill = uv_ball(tuple(front + v(0, -0.035, -0.005)), 0.055 * K, (0.9, 1.0, 0.32))
        solid("Bill", bill, "Head", None)
        paint(bill, lambda p, n: S["beak_c"], height)
        extras.append(bill)
    else:
        bl_ = S.get("beak_len", 0.06)
        beak = cone(tuple(front + v(0, 0.01, 0.0)), tuple(front + v(0, -bl_, -0.012)), 0.032 * K, 0.004 * K, segs=24)
        for vv in beak.data.vertices:
            vv.co.z = front.z + (vv.co.z - front.z) * 0.8
        solid("Beak", beak, "Head", None)
        paint(beak, lambda p, n: S["beak_c"].lerp(S["beak_c"] * 0.82, _smooth(0.0, -0.02 * K, p.z - front.z)), height)
        extras.append(beak)
    if S.get("comb"):  # (a chunky soft comb: round lobes, the middle one tallest, flattened side to side)
        for k_, (dy, r_, up) in enumerate(((-0.035, 0.03, 0.02), (0.0, 0.038, 0.035), (0.033, 0.03, 0.02))):
            root = surface(body, HEAD, (0, dy * 6.0 - 0.15, 1.0), sink=0.012 * K)
            co = uv_ball(tuple(root + v(0, 0, up)), r_ * K, (0.5, 0.95, 1.2), segs=32)
            solid(f"Comb{k_}", co, "Head", None)
            paint(co, lambda p, n: S["comb"], height)
            extras.append(co)
        for sx in (-1, 1):
            wt = front + v(sx * 0.012, 0.0, -0.04)
            wa = uv_ball(tuple(wt), 0.022 * K, (0.7, 0.6, 1.3))
            solid(f"Wattle{sx}", wa, "Head", None)
            paint(wa, lambda p, n: S["comb"], height)
            extras.append(wa)
    if S.get("crest"):
        root = surface(body, HEAD, (0, 0.6, 0.8), sink=0.01 * K)
        cr = cone(tuple(root), tuple(root + v(0, 0.12, 0.02)), 0.012 * K, 0.002 * K)
        solid("Crest", cr, "Head", None)
        paint(cr, lambda p, n: S["crest"], height)
        extras.append(cr)
    # legs and toes
    legs_c = S.get("leg_c", rgb(240, 150, 60))
    for sd, sx in (("L", -1), ("R", 1)):
        top = surface(body, BODY, (sx * 0.45, 0.05, -1.0), sink=0.02 * K)
        foot = Vector((top.x, top.y - 0.01 * K, 0.012 * K))
        lg = cone(tuple(top), tuple(foot), S.get("leg_r", 0.024) * K, S.get("leg_r", 0.024) * 0.85 * K, segs=24)
        solid(f"Leg{sd}", lg, f"Shin{sd}", None)
        paint(lg, lambda p, n: legs_c * (0.92 if (int(p.z / (0.012 * K)) % 2) else 1.0), height)  # (scaly bands)
        extras.append(lg)
        for k_, a in enumerate((-0.5, 0.0, 0.5, math.pi)):
            ln = 0.045 if a != math.pi else 0.025
            tip = foot + v(math.sin(a) * ln, -math.cos(a) * ln, -0.006)
            toe = cone(tuple(foot), tuple(tip), S.get("toe_r", 0.013) * K, S.get("toe_r", 0.013) * 0.55 * K, segs=16)
            solid(f"Toe{sd}{k_}", toe, f"Foot{sd}", None)
            paint(toe, lambda p, n: legs_c, height)
            extras.append(toe)
        if S.get("webbed"):
            web = leaf(tuple(foot), tuple(foot + v(0, -0.05, -0.004)), 0.07 * K, 0.006 * K, cup=0.0, round_tip=0.6)
            solid(f"Web{sd}", web, f"Foot{sd}", None)
            paint(web, lambda p, n: legs_c, height)
            extras.append(web)

    bones = [("Hips", tuple(BODY + v(0, 0.08, 0)), tuple(BODY + v(0, -0.02, 0)), None),
             ("Chest", tuple(BODY + v(0, -0.02, 0)), tuple(BODY + v(0, -0.06, 0.06)), "Hips"),
             ("Neck", tuple(BODY + v(0, -0.06, 0.06)), tuple(HEAD + v(0, 0.04, -0.05)), "Chest"),
             ("Head", tuple(HEAD + v(0, 0.04, -0.05)), tuple(HEAD + v(0, -0.12, -0.02)), "Neck"),
             ("Tail1", tuple(tail_root), tuple(tail_root + v(0, 0.06, 0.04)), "Hips"),
             ("WingL", tuple(BODY + v(-0.1, -0.04, 0.05)), tuple(BODY + v(-0.12, 0.06, -0.02)), "Chest"),
             ("WingR", tuple(BODY + v(0.1, -0.04, 0.05)), tuple(BODY + v(0.12, 0.06, -0.02)), "Chest")]
    for sd, sx in (("L", -1), ("R", 1)):
        top = BODY + v(sx * 0.06, 0.0, -0.06)
        bones += [(f"Thigh{sd}", tuple(top), tuple(Vector((top.x, top.y, (top.z + 0.012 * K) * 0.55))), "Hips"),
                  (f"Shin{sd}", tuple(Vector((top.x, top.y, (top.z + 0.012 * K) * 0.55))), tuple(Vector((top.x, top.y - 0.01 * K, 0.012 * K))), f"Thigh{sd}"),
                  (f"Foot{sd}", tuple(Vector((top.x, top.y - 0.01 * K, 0.012 * K))), tuple(Vector((top.x, top.y - 0.05 * K, 0.0))), f"Shin{sd}")]
    rig = armature(bones)
    ob = bind(body, extras, rig)
    ob.data.materials.clear()
    ob.data.materials.append(material())
    bird_actions(rig, dict(bob=0.008 * K, lie=lz * K * 0.8))
    export(name)


def hen_colour(p, n, c):
    K = c.K
    col = rgb(250, 232, 196)
    for sx in (-1, 1):  # (blush on the cheeks)
        d = Vector(((p.x - sx * 0.1 * K) / (0.04 * K), (p.y - c.HEAD.y + 0.09 * K) / (0.05 * K), (p.z - c.HEAD.z + 0.015 * K) / (0.03 * K))).length
        col = col.lerp(rgb(246, 178, 160), (1.0 - _smooth(0.6, 1.0, d)) * 0.8)
    return col


def a01_chicken():
    chibi_bird("a01_chicken", dict(k=1.25, body_c=rgb(250, 232, 196), colour=hen_colour, feather_c=rgb(250, 232, 196), edge_c=rgb(236, 210, 166),
                                   wing_c=rgb(248, 228, 190), wing_tip=rgb(232, 204, 160), tail_c=rgb(244, 166, 70), tail_tip=rgb(236, 150, 56),
                                   comb=rgb(214, 58, 48), beak_c=rgb(244, 168, 56), leg_c=rgb(244, 156, 60), leg=0.045, leg_r=0.034,
                                   toe_r=0.017))


def duck_colour(p, n, c):
    K = c.K
    col = rgb(236, 234, 228)
    if p.z > c.HEAD.z - 0.1 * K:  # (the green head)
        col = rgb(46, 118, 70).lerp(rgb(30, 90, 56), _smooth(0.0, -0.6, n.y) * 0.4)
    ring = abs(p.z - (c.HEAD.z - 0.105 * K))
    col = col.lerp(rgb(252, 252, 250), 1.0 - _smooth(0.008 * K, 0.014 * K, ring))
    dc = Vector((p.x / (0.13 * K), (p.y - c.BODY.y + 0.12 * K) / (0.1 * K), (p.z - c.BODY.z - 0.02 * K) / (0.1 * K))).length
    col = col.lerp(rgb(130, 76, 50), 1.0 - _smooth(0.95, 1.0, dc))
    return col


def a05_duck():
    chibi_bird("a05_duck", dict(k=1.1, body_c=rgb(236, 234, 228), colour=duck_colour, feather_c=rgb(236, 234, 228), edge_c=rgb(220, 218, 212),
                                wing_c=rgb(214, 208, 198), wing_tip=rgb(70, 96, 170), tail_c=rgb(246, 244, 240), tail_tip=rgb(40, 40, 40),
                                bill=True, beak_c=rgb(244, 192, 64), leg_c=rgb(246, 140, 50), webbed=True, bl=1.25, bh=0.85, neck=0.17, hr=0.115,
                                collar_feathers=False, skirt=False, tail_fan=(-0.25, 0.0, 0.25), tail_up=0.8, iris=rgb(40, 30, 26)))


def heron_colour(p, n, c):
    K = c.K
    col = rgb(184, 192, 202)
    if p.z > c.HEAD.z - 0.08 * K:
        col = rgb(244, 246, 248)
    return col


def a06_heron():
    chibi_bird("a06_heron", dict(k=1.6, body_c=rgb(184, 192, 202), colour=heron_colour, feather_c=rgb(184, 192, 202), edge_c=rgb(150, 158, 170),
                                 wing_c=rgb(166, 174, 186), wing_tip=rgb(80, 86, 98), tail_c=rgb(166, 174, 186), tail_tip=rgb(120, 128, 140),
                                 beak_c=rgb(236, 196, 80), beak_len=0.14, leg_c=rgb(150, 130, 90), leg=0.2, neck=0.24, hr=0.1, crest=rgb(40, 40, 46),
                                 collar_feathers=False, skirt=False, iris=rgb(200, 170, 60)))


# (the cow: the owner's own model, rigged by animals_tripo.py; a02_cow() here is the procedural one, kept for reference)
# (the shiba too, 12 Dec: the owner's own model; a03_shiba() here is the procedural one, D395, kept for reference)
ITEMS = {f.__name__: f for f in (a08_sheep, a07_goat, a04_cat, a09_rabbit, hare_a, white_hare_a, serow_a, tanuki_a,
                                   fox_a, deer_a, squirrel_a, macaque_a, boar_piglet_a, a05_duck, a06_heron)}  # (the hen too: animals_tripo.py)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
