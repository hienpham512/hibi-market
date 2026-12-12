"""The owner, 12 Dec: "the bugs you should generate yourself and rig them, it is better". Every bug drawn here in the
style of the owner's chibi animals (a big round head with big shiny eyes, a sparkle, a blush, a small smile; a
chunky rounded body; short thick legs; clean soft colours) and given a skeleton: Body, Head, two antennae, the wings
(or wing cases), six legs of two bones. Every part is rigid on its own bone (a toy's parts), so nothing tears.
Keyed actions as the animals' (AnimalMotion plays them): idle (resting: wings slowly opening and closing, antennae
twitching), walk (flying: wings beating; a beetle or a cricket crawls), eat (nibbling: the head dips), sleep (wings
folded, legs tucked, antennae down).

  ICON_OUT=assets/models/animals blender -b --factory-startup --python tools/blender/bugs_rig.py -- [ids]

Front -Y, standing on z = 0, metres. Each bug is drawn in its own units (the head about 0.3) and sized by K.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
import animals_rig as ar  # noqa: E402

rgb = ar.rgb
_smooth = ar._smooth


class Bug:
    """One bug being drawn: its size K, its parts (each a mesh on one bone), its bones."""

    def __init__(self, name, size, span):
        ar.reset()
        self.name = name
        self.K = size / span  # (its drawing units to metres: `span` its longest side in drawing units)
        self.parts = []
        self.bones = []
        self.height = 0.8 * self.K

    def v(self, x, y, z):
        return Vector((x * self.K, y * self.K, z * self.K))

    def part(self, name, ob, bone, colour_at):
        ar.solid(name, ob, bone, None)
        ar.paint(ob, colour_at, self.height)
        self.parts.append(ob)
        return ob

    def bone(self, name, head, tail, parent):
        self.bones.append((name, tuple(self.v(*head)), tuple(self.v(*tail)), parent))

    # --- the shared parts -------------------------------------------------------------------------------------------

    def head(self, at, r, face, skin, sc=(1.0, 0.92, 0.95), face_dir=(0, -1, 0.1), eye_r=0.1, eye_gap=0.5, eye_up=0.12,
             blush=rgb(246, 150, 150), smile=True, eye_c=rgb(20, 18, 22)):
        """A big round head, its face a soft patch in front (`face`), the rest `skin`; big glossy eyes with two
        sparkles, a blush, a small smile."""
        H = self.v(*at)
        R = r * self.K
        fd = Vector(face_dir).normalized()
        ob = ar.uv_ball(tuple(H), R, sc, segs=48)

        def col(p, n):
            front = (p - H).normalized().dot(fd)
            c = skin.lerp(face, _smooth(0.15, 0.35, front))
            for sx in (-1, 1):  # (blush under each eye)
                ch = H + Vector((sx * 0.55, -0.75, -0.25)).normalized() * R
                c = c.lerp(blush, (1.0 - _smooth(0.0, 0.32 * R, (p - ch).length)) * 0.7)
            if smile:  # (a small soft smile below the eyes)
                m = H + Vector((0, -0.93, -0.32)).normalized() * R
                q = p - m
                y_ = q.z + 2.2 * (q.x * q.x) / R
                if abs(q.x) < 0.16 * R and abs(y_) < 0.035 * R and (p - H).normalized().dot(fd) > 0.5:
                    c = rgb(70, 40, 40)
            return c
        self.part("Head", ob, "Head", col)
        for sx in (-1, 1):  # (the eyes, set into the face)
            d = Vector((sx * eye_gap, -1.0, eye_up)).normalized()
            at_e = H + Vector((d.x * R * sc[0], d.y * R * sc[1], d.z * R * sc[2])) * 0.93
            e = ar.uv_ball(tuple(at_e), eye_r * self.K, (1.0, 0.7, 1.15), segs=32)
            self.part(f"Eye{sx}", e, "Head", lambda p, n: eye_c)
            g = ar.uv_ball(tuple(at_e + self.v(sx * 0.03, -0.06, 0.045)), eye_r * 0.32 * self.K, segs=16)
            self.part(f"Glint{sx}", g, "Head", lambda p, n: rgb(255, 255, 255) * 1.3)
            g2 = ar.uv_ball(tuple(at_e + self.v(-sx * 0.025, -0.065, -0.04)), eye_r * 0.15 * self.K, segs=12)
            self.part(f"Glint2{sx}", g2, "Head", lambda p, n: rgb(255, 255, 255) * 1.2)
        return H

    def antennae(self, root, tip, r, colour, knob=0.045, knob_c=None, bend=0.0):
        for sx, sd in ((-1, "L"), (1, "R")):
            a = self.v(sx * root[0], root[1], root[2])
            b = self.v(sx * tip[0], tip[1], tip[2])
            ob = ar.cone(tuple(a), tuple(b), r * self.K, r * 0.7 * self.K, segs=12, bend=(0, -bend * self.K, bend * self.K) if bend else None)
            self.part(f"Antenna{sd}", ob, f"Antenna{sd}", lambda p, n: colour)
            if knob:
                k = ar.uv_ball(tuple(b), knob * self.K, segs=16)
                self.part(f"Knob{sd}", k, f"Antenna{sd}", lambda p, n: knob_c or colour)
            self.bone(f"Antenna{sd}", (sx * root[0], root[1], root[2]), (sx * tip[0], tip[1], tip[2]), "Head")

    def legs(self, ys, hip_z, hip_x, reach, r, colour, foot_c=None, hind=1.0):
        """Six chunky legs: from the hip out and down to the knee, then down to a round foot on the ground.
        `hind`: the back pair's length (a cricket's big jumping legs)."""
        for i, y in enumerate(ys):
            L = hind if i == len(ys) - 1 else 1.0
            for sx, sd in ((-1, "L"), (1, "R")):
                hip = (sx * hip_x, y, hip_z)
                spread = (-0.07 if i == 0 else 0.0 if i == 1 else 0.08) * L  # (front legs forward, back legs back)
                knee = (sx * (hip_x + reach * 0.6 * L), y + spread * 0.6, hip_z + 0.07 * L)  # (the knee out and up)
                foot = (sx * (hip_x + reach * L), y + spread + (0.12 * (L - 1) if i == 2 else 0.0), r)
                up = ar.cone(tuple(self.v(*hip)), tuple(self.v(*knee)), r * 1.05 * self.K, r * 0.9 * self.K, segs=14)
                lo = ar.cone(tuple(self.v(*knee)), tuple(self.v(*foot)), r * 0.9 * self.K, r * 0.75 * self.K, segs=14)
                ft = ar.uv_ball(tuple(self.v(*foot)), r * 1.15 * self.K, segs=14)
                kn = ar.uv_ball(tuple(self.v(*knee)), r * 0.95 * self.K, segs=14)
                self.part(f"Leg{sd}{i}a", up, f"Leg{sd}{i}a", lambda p, n: colour)
                self.part(f"Knee{sd}{i}", kn, f"Leg{sd}{i}b", lambda p, n: colour)
                self.part(f"Leg{sd}{i}b", lo, f"Leg{sd}{i}b", lambda p, n: colour)
                self.part(f"Foot{sd}{i}", ft, f"Leg{sd}{i}b", lambda p, n: foot_c or colour)
                self.bone(f"Leg{sd}{i}a", hip, knee, "Body")
                self.bone(f"Leg{sd}{i}b", knee, foot, f"Leg{sd}{i}a")

    def wing(self, sd, centre, r, sc, colour_at, bone, tilt=0.0, turn=0.0):
        """A flat wing: a thin rounded plate (a squashed ball), tilted up `tilt` and swept back `turn` (radians)."""
        ob = ar.uv_ball((0, 0, 0), r * self.K, sc, segs=40)
        ob.rotation_euler = (0, (-1 if sd == "L" else 1) * -tilt, turn)
        ob.location = self.v(*centre)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=False)
        return self.part(f"Wing{sd}{len(self.parts)}", ob, bone, colour_at)

    def finish(self, actions):
        rig = ar.armature(self.bones)
        bpy.ops.object.select_all(action="DESELECT")
        for o in self.parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        body = bpy.context.view_layer.objects.active
        body.name = "Body"
        body.data.materials.clear()
        body.data.materials.append(ar.material())
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        rig.select_set(True)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.parent_set(type="ARMATURE")  # (each part already on its own bone: rigid, no automatic weights)
        actions(rig)
        ar.export(self.name)


# --- the actions -----------------------------------------------------------------------------------------------------

def _legs(act, f, swing, lift=0.0, tuck=0.0):
    """Six legs: a tripod gait (front and back of one side with the middle of the other) by `swing`; `tuck` folds them."""
    for i in range(3):
        for sd, sgn in (("L", 1.0), ("R", -1.0)):
            ph = sgn * (1.0 if i != 1 else -1.0)
            act.rot(f, f"Leg{sd}{i}a", (0, 0, swing * ph))
            act.rot(f, f"Leg{sd}{i}b", (lift * max(0.0, ph) + tuck, 0, 0))


def bug_actions(rig, s):
    """s: flyer (wings beat in walk), rest (wings' resting lift), flap (beat size), open_close (idle basking),
    fold (sleep: wings up together), crawl (walk is a crawl), drop (eat: head dip), bob (body bob, metres)."""
    wings = [b.name for b in rig.data.bones if b.name.startswith("Wing")]
    rest = s.get("rest", 0.0)
    walk = ar.Act(rig, "walk", 8 if s.get("flyer") else 16)
    n = walk.frames
    for f in range(0, n + 1, 1 if s.get("flyer") else 2):
        t = f / n
        if s.get("flyer"):  # (flying: wings beat, the body rises and falls with them, legs tucked)
            beat = math.sin(t * math.tau)
            for w in wings:
                walk.rot(f + 1, w, (rest + s.get("flap", 0.9) * beat, 0, 0))
            walk.loc(f + 1, "Body", (0, 0, s.get("bob", 0.0) * (0.5 + 0.5 * math.sin(t * math.tau + 1.2))))
            _legs(walk, f + 1, 0.0, tuck=0.5)
        else:  # (crawling: the tripod gait, the body swaying a little)
            _legs(walk, f + 1, 0.35 * math.sin(t * math.tau), lift=0.35)
            walk.rot(f + 1, "Body", (0, 0, 0.04 * math.sin(t * math.tau)))
            for w in wings:
                walk.rot(f + 1, w, (rest, 0, 0))
        walk.rot(f + 1, "AntennaL", (0.15 * math.sin(t * math.tau * 2), 0, 0))
        walk.rot(f + 1, "AntennaR", (0.15 * math.sin(t * math.tau * 2 + 0.7), 0, 0))
    walk.done()
    idle = ar.Act(rig, "idle", 96)
    for f in range(0, 97, 4):
        t = f / 96.0
        bask = s.get("open_close", 0.0) * (0.5 - 0.5 * math.cos(t * math.tau * 2))  # (wings slowly closing and opening)
        for w in wings:
            idle.rot(f + 1, w, (rest + bask, 0, 0))
        tw = math.exp(-((t - 0.3) * 18) ** 2) + math.exp(-((t - 0.75) * 18) ** 2)  # (two quick twitches)
        idle.rot(f + 1, "AntennaL", (0.3 * tw, 0, 0.1 * math.sin(t * math.tau)))
        idle.rot(f + 1, "AntennaR", (0.25 * tw, 0, -0.1 * math.sin(t * math.tau)))
        idle.rot(f + 1, "Head", (0.05 * math.sin(t * math.tau), 0, 0.12 * math.sin(t * math.tau) * _smooth(0.4, 0.5, t)))
        idle.loc(f + 1, "Body", (0, 0, 0.004 * s.get("size", 0.1) * math.sin(t * math.tau * 2)))
        _legs(idle, f + 1, 0.0)
    idle.done()
    eat = ar.Act(rig, "eat", 36)
    for f in range(0, 37, 2):
        t = f / 36.0
        nib = max(0.0, math.sin(t * math.tau * 3)) ** 2
        eat.rot(f + 1, "Head", (-s.get("drop", 0.25) - 0.15 * nib, 0, 0))
        eat.rot(f + 1, "Body", (-0.08, 0, 0))
        eat.rot(f + 1, "AntennaL", (-0.2 + 0.1 * nib, 0, 0))
        eat.rot(f + 1, "AntennaR", (-0.2 + 0.1 * nib, 0, 0))
        for w in wings:
            eat.rot(f + 1, w, (rest + 0.15 * s.get("open_close", 0.0) * math.sin(t * math.tau), 0, 0))
        _legs(eat, f + 1, 0.0)
    eat.done()
    sleep = ar.Act(rig, "sleep", 48)
    for f in range(0, 49, 4):
        t = f / 48.0
        for w in wings:
            sleep.rot(f + 1, w, (s.get("fold", rest), 0, 0))
        sleep.rot(f + 1, "Head", (-0.15, 0, 0.08))
        sleep.rot(f + 1, "AntennaL", (-0.6, 0, 0))
        sleep.rot(f + 1, "AntennaR", (-0.6, 0, 0))
        sleep.loc(f + 1, "Body", (0, 0, -s.get("sink", 0.0) + 0.002 * s.get("size", 0.1) * math.sin(t * math.tau)))
        _legs(sleep, f + 1, 0.0, tuck=0.45)
    sleep.done()


# --- the bugs (drawing units: the head about 0.3 across) ------------------------------------------------------------

def _body(b, parts, colour_at, res=0.02):
    """The body (thorax and abdomen) as one smooth metaball piece on the Body bone."""
    m = ar.Meta(b.name + "Meta", resolution=res * b.K)
    for at, r, st, sc in parts:
        m.ball(tuple(b.v(*at)), r * b.K, st, sc)
    ob = m.mesh(smooth=4)
    return b.part("Torso", ob, "Body", colour_at)


def butterfly(name, size, wing_c, edge_c, dots, body_c, face_c, swallow=False):
    b = Bug(name, size, 2.0)
    Z = 0.24
    _body(b, [((0, 0.02, Z), 0.2, 2.2, (0.9, 1.0, 0.95)), ((0, 0.3, Z - 0.03), 0.17, 2.0, (0.8, 1.4, 0.8))],
          lambda p, n: body_c.lerp(body_c * 0.82, 0.5 + 0.5 * math.sin(p.y / b.K * 40.0)) if swallow else body_c)
    b.bone("Body", (0, 0.35, Z), (0, -0.1, Z), None)
    b.head((0, -0.28, Z + 0.1), 0.24, face_c, body_c, eye_r=0.085)
    b.bone("Head", (0, -0.1, Z + 0.05), (0, -0.45, Z + 0.12), "Body")
    b.antennae((0.08, -0.3, Z + 0.32), (0.2, -0.45, Z + 0.62), 0.014, rgb(60, 44, 40), knob=0.04, knob_c=edge_c)
    for sd, sx in (("L", -1), ("R", 1)):  # (fore wing big and round; hind wing smaller, behind; the swallowtail's tail)
        def wcol(p, n, sx=sx, fore=True):
            q = p / b.K
            r = Vector((q.x - sx * 0.12, q.y, 0)).length
            c = wing_c.lerp(edge_c, _smooth(0.62, 0.74, r if fore else r * 1.15))
            if swallow:  # (black stripes from the body out, a black edge, blue and orange spots by the tail)
                if abs(math.sin((q.y * 0.9 - abs(q.x) * 0.5) * 9.0)) > 0.82 and r < 0.6:
                    c = edge_c
            for d in dots:
                if (Vector((abs(q.x), q.y)) - Vector(d[:2])).length < d[2]:
                    c = d[3]
            return c
        b.wing(sd, (sx * 0.5, -0.12, Z + 0.12), 0.44, (1.0, 0.8, 0.05), lambda p, n, f=wcol: f(p, n, fore=True), f"Wing{sd}", tilt=0.25, turn=sx * -0.25)
        b.wing(sd, (sx * 0.4, 0.28, Z + 0.06), 0.32, (1.0, 0.85, 0.05), lambda p, n, f=wcol: f(p, n, fore=False), f"Wing{sd}", tilt=0.25, turn=sx * 0.35)
        if swallow:
            t = ar.cone(tuple(b.v(sx * 0.42, 0.5, Z + 0.1)), tuple(b.v(sx * 0.5, 0.72, Z + 0.12)), 0.045 * b.K, 0.025 * b.K, segs=12)
            b.part(f"Tail{sd}", t, f"Wing{sd}", lambda p, n: edge_c)
        b.bone(f"Wing{sd}", (sx * 0.1, 0.0, Z + 0.1), (sx * 0.8, 0.0, Z + 0.1), "Body")
    b.legs((-0.08, 0.04, 0.16), Z - 0.1, 0.1, 0.26, 0.03, rgb(70, 50, 44))
    b.finish(lambda rig: bug_actions(rig, dict(flyer=True, rest=0.25, flap=0.9, open_close=0.5, fold=1.25, drop=0.25, size=size, bob=0.08 * size)))


def bug_butterfly_a():
    butterfly("bug_butterfly_a", 0.09, rgb(250, 196, 72), rgb(236, 140, 52),
              [(0.62, -0.25, 0.05, rgb(70, 50, 70)), (0.5, 0.36, 0.045, rgb(70, 50, 70))], rgb(248, 200, 76), rgb(253, 238, 205))


def bug_swallowtail_a():
    butterfly("bug_swallowtail_a", 0.1, rgb(250, 228, 116), rgb(38, 34, 40),
              [(0.42, 0.42, 0.045, rgb(70, 120, 220)), (0.3, 0.46, 0.04, rgb(240, 130, 60))], rgb(250, 214, 84), rgb(253, 240, 200), swallow=True)


def bug_dragonfly_a():
    b = Bug("bug_dragonfly_a", 0.1, 2.0)
    Z = 0.22
    red, deep = rgb(220, 64, 48), rgb(176, 44, 40)
    _body(b, [((0, 0.0, Z), 0.17, 2.2, (0.9, 1.1, 0.95)), ((0, 0.35, Z), 0.09, 1.8, (0.85, 2.2, 0.85)), ((0, 0.75, Z + 0.02), 0.07, 1.8, (0.85, 2.0, 0.85))],
          lambda p, n: red.lerp(deep, 0.5 + 0.5 * math.sin(p.y / b.K * 30.0)) if p.y > 0.2 * b.K else red)
    b.bone("Body", (0, 0.5, Z), (0, -0.1, Z), None)
    b.head((0, -0.27, Z + 0.06), 0.24, rgb(250, 214, 196), red, eye_r=0.11, eye_gap=0.6, eye_up=0.25)
    b.bone("Head", (0, -0.1, Z + 0.03), (0, -0.45, Z + 0.08), "Body")
    b.antennae((0.05, -0.38, Z + 0.24), (0.1, -0.5, Z + 0.36), 0.012, deep, knob=0.022)
    clear, amber = rgb(228, 242, 246), rgb(244, 192, 110)
    for sd, sx in (("L", -1), ("R", 1)):
        for k, (dy, ln) in enumerate(((-0.06, 0.62), (0.1, 0.58))):
            def wc(p, n, sx=sx):
                tip = abs(p.x / b.K)
                return clear.lerp(amber, _smooth(0.7, 0.85, tip))
            b.wing(sd, (sx * (0.12 + ln * 0.5), dy, Z + 0.08), ln * 0.5, (1.0, 0.24, 0.04), wc, f"Wing{sd}", tilt=0.05, turn=sx * (-0.12 if k == 0 else 0.15))
        b.bone(f"Wing{sd}", (sx * 0.1, 0.02, Z + 0.08), (sx * 0.8, 0.02, Z + 0.08), "Body")
    b.legs((-0.08, 0.0, 0.08), Z - 0.1, 0.08, 0.24, 0.026, deep)
    b.finish(lambda rig: bug_actions(rig, dict(flyer=True, rest=0.05, flap=0.55, open_close=0.1, fold=-0.15, drop=0.2, size=0.1, bob=0.06 * 0.1)))


def bug_firefly_a():
    b = Bug("bug_firefly_a", 0.045, 1.3)
    Z = 0.24
    black, orange, glow = rgb(44, 40, 46), rgb(232, 96, 56), rgb(255, 238, 140) * 1.35
    _body(b, [((0, 0.0, Z), 0.2, 2.2, (0.95, 1.0, 0.9)), ((0, 0.3, Z - 0.02), 0.2, 2.2, (0.9, 1.1, 0.85))],
          lambda p, n: glow if p.y > 0.38 * b.K and n.z < 0.6 else black)
    b.bone("Body", (0, 0.4, Z), (0, -0.1, Z), None)
    b.head((0, -0.28, Z + 0.08), 0.24, rgb(252, 214, 180), orange, eye_r=0.1)
    b.bone("Head", (0, -0.1, Z + 0.04), (0, -0.45, Z + 0.1), "Body")
    b.antennae((0.07, -0.36, Z + 0.26), (0.16, -0.5, Z + 0.5), 0.016, black, knob=0.035)
    for sd, sx in (("L", -1), ("R", 1)):  # (black wing cases over the back)
        b.wing(sd, (sx * 0.11, 0.18, Z + 0.15), 0.24, (0.55, 1.15, 0.28), lambda p, n: black.lerp(rgb(80, 76, 90), _smooth(0.6, 0.95, n.z)), f"Wing{sd}", tilt=0.1)
        b.bone(f"Wing{sd}", (sx * 0.05, 0.0, Z + 0.18), (sx * 0.4, 0.0, Z + 0.18), "Body")
    lamp = ar.uv_ball(tuple(b.v(0, 0.48, Z - 0.02)), 0.15 * b.K, (1.0, 0.9, 0.85), segs=32)  # (the lantern)
    b.part("Lantern", lamp, "Body", lambda p, n: glow)
    b.legs((-0.06, 0.06, 0.18), Z - 0.12, 0.12, 0.24, 0.032, black)
    b.finish(lambda rig: bug_actions(rig, dict(flyer=True, rest=0.0, flap=0.7, open_close=0.25, fold=0.0, drop=0.2, size=0.045, bob=0.08 * 0.045)))


def bug_beetle_a():
    b = Bug("bug_beetle_a", 0.08, 1.3)
    Z = 0.26
    shell, dark, face = rgb(104, 54, 32), rgb(62, 38, 30), rgb(246, 200, 120)
    _body(b, [((0, 0.08, Z), 0.3, 2.4, (0.95, 1.1, 0.8))], lambda p, n: dark)
    b.bone("Body", (0, 0.4, Z), (0, -0.1, Z), None)
    H = b.head((0, -0.28, Z + 0.02), 0.25, face, dark, eye_r=0.085, eye_gap=0.48, eye_up=0.15)
    horn = ar.cone(tuple(H + b.v(0, -0.1, 0.16)), tuple(H + b.v(0, -0.16, 0.55)), 0.07 * b.K, 0.03 * b.K, segs=20, bend=(0, 0.06 * b.K, 0))
    b.part("Horn", horn, "Head", lambda p, n: dark)
    for sx in (-1, 1):  # (the fork at its tip)
        fk = ar.cone(tuple(H + b.v(0, -0.15, 0.5)), tuple(H + b.v(sx * 0.07, -0.2, 0.62)), 0.03 * b.K, 0.018 * b.K, segs=12)
        b.part(f"Fork{sx}", fk, "Head", lambda p, n: dark)
    b.bone("Head", (0, -0.1, Z), (0, -0.45, Z + 0.05), "Body")
    b.antennae((0.12, -0.4, Z + 0.1), (0.22, -0.5, Z + 0.2), 0.014, dark, knob=0.03)
    for sd, sx in (("L", -1), ("R", 1)):  # (two shiny domed wing cases, the line between them)
        b.wing(sd, (sx * 0.14, 0.12, Z + 0.12), 0.33, (0.5, 1.05, 0.62), lambda p, n: shell.lerp(shell * 1.35, _smooth(0.55, 0.95, n.z)), f"Wing{sd}")
        b.bone(f"Wing{sd}", (sx * 0.03, -0.05, Z + 0.25), (sx * 0.3, -0.05, Z + 0.25), "Body")
    b.legs((-0.12, 0.06, 0.24), Z - 0.14, 0.18, 0.3, 0.038, dark)
    b.finish(lambda rig: bug_actions(rig, dict(flyer=False, rest=0.0, open_close=0.0, fold=0.0, drop=0.2, size=0.08)))


def bug_cricket_a():
    b = Bug("bug_cricket_a", 0.05, 1.4)
    Z = 0.22
    body_c, case_c = rgb(70, 52, 40), rgb(120, 96, 64)
    _body(b, [((0, 0.0, Z), 0.19, 2.2, (0.95, 1.0, 0.85)), ((0, 0.3, Z - 0.02), 0.18, 2.2, (0.9, 1.25, 0.8))], lambda p, n: body_c)
    b.bone("Body", (0, 0.4, Z), (0, -0.1, Z), None)
    b.head((0, -0.26, Z + 0.06), 0.24, rgb(240, 214, 176), body_c, eye_r=0.09)
    b.bone("Head", (0, -0.08, Z + 0.03), (0, -0.45, Z + 0.08), "Body")
    b.antennae((0.06, -0.38, Z + 0.22), (0.35, -0.75, Z + 0.55), 0.012, body_c, knob=0.0, bend=0.1)
    for sd, sx in (("L", -1), ("R", 1)):  # (flat wing cases over the back, lighter, with soft veins)
        b.wing(sd, (sx * 0.09, 0.22, Z + 0.16), 0.24, (0.5, 1.25, 0.14),
               lambda p, n: case_c.lerp(case_c * 0.75, 0.5 + 0.5 * math.sin(p.y / b.K * 50.0)), f"Wing{sd}")
        b.bone(f"Wing{sd}", (sx * 0.03, 0.0, Z + 0.18), (sx * 0.3, 0.0, Z + 0.18), "Body")
    b.legs((-0.08, 0.04, 0.2), Z - 0.1, 0.12, 0.26, 0.03, body_c, hind=1.5)
    b.finish(lambda rig: bug_actions(rig, dict(flyer=False, rest=0.0, open_close=0.0, fold=0.0, drop=0.2, size=0.05)))


ITEMS = {f.__name__: f for f in (bug_butterfly_a, bug_swallowtail_a, bug_dragonfly_a, bug_firefly_a, bug_beetle_a, bug_cricket_a)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
