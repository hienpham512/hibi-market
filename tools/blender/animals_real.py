"""Polish-04 #22 (the owner: "redraw all animals and bugs in the realistic style used for crops and trees; they move
around on their own with real animations (idle, walk, eat, sleep; bugs flutter and hop); more wild animal kinds in the
forest and the mountain, with rarity ranks; animate only what is on screen"): every animal and bug from real parts with
the goods' painted surfaces (item_icons_real: speckled fur, chitin, glaze), at real size, and with its moving parts
kept apart, each turning round its own joint, for the game's AnimalMotion: AnimHead (neck base), AnimLegFL/FR/BL/BR
or AnimLegL/R (hip), AnimTail (its root), AnimWingL/R (shoulder). Sub-parts of one moving part are named
"<Part>__<what>" and joined into it.

  ICON_OUT=assets/models/animals blender -b --factory-startup --python tools/blender/animals_real.py -- [ids]

Writes <id>.glb (front -Y in Blender, +Z in Godot; standing on z = 0; metres).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
import item_icons_real as ir  # noqa: E402

rgb = ir.rgb
pat = ir.pat
ball = ir.ball
tube = ir._tube
_DENSIFY = ir._densify
ir._densify = lambda o, target=0.006: None  # (world animals: their smooth lofts are fine as they are)


def finish(name):
    """Each moving part (all its "<Part>__…" pieces) painted, joined into one object named <Part> whose origin is its
    joint (o["pivot"] on any of its pieces); the rest painted and joined as the body. Exported as <name>.glb."""
    parts = list(ir.cp.PARTS)
    height = max((o.location.z + o.dimensions.z / 2) for o, _ in parts)
    ir.cp.RADIUS[0] = max(0.08, max(max(abs(o.location.x) + o.dimensions.x / 2, abs(o.location.y) + o.dimensions.y / 2) for o, _ in parts))
    groups = {}
    still = []
    for pc in parts:
        key = pc[0].name.split("__")[0].split(".")[0]
        if key.startswith("Anim"):
            groups.setdefault(key, []).append(pc)
        else:
            still.append(pc)
    for key, members in groups.items():
        pivot = None
        for o, _ in members:
            if "pivot" in o:
                pivot = tuple(o["pivot"])
        ir.cp.PARTS[:] = members
        ir.dfinish(height)
        ob = bpy.context.view_layer.objects.active
        ob.name = key
        if pivot is None:
            pts = [ob.matrix_world @ Vector(b) for b in ob.bound_box]
            pivot = tuple(sum((p for p in pts), Vector()) / len(pts))
        bpy.context.scene.cursor.location = pivot
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ir.cp.PARTS[:] = still
    ir.dfinish(height)
    bpy.context.view_layer.objects.active.name = "Body"
    ir._export(name)


def piv(o, p):
    o["pivot"] = tuple(p)
    return o


def eye(prefix, at, r, colour=rgb(24, 18, 14)):
    ball(prefix + "Eye", r, tuple(at), colour)
    ball(prefix + "Glint", r * 0.32, tuple(Vector(at) + Vector((r * 0.35, -r * 0.6, r * 0.45))), rgb(250, 250, 248))


# --- four-legged animals ---------------------------------------------------------------------------------------------

def quad(s):
    """A four-legged animal from its numbers (s: dict): body length L, shoulder height H, body radius R, leg radius lr,
    neck length nl and lift nu, head radius hr, muzzle length ml; colours fur, belly, leg, face, nose; ears ("point",
    "round", "long", "droop"), tail ("brush", "curl", "short", "tuft", "bushy"), horns ("goat", "cow", "antler",
    "serow"), spots/patches, a mask (tanuki) and stripes (a piglet)."""
    ir._plant_start(int(s.get("seed", 1)))
    L, H, R, lr = s["L"], s["H"], s["R"], s["lr"]
    fur, belly, leg_c = s["fur"], s.get("belly", s["fur"]), s.get("leg", s["fur"])
    fur_pat = s.get("pat", "speckle")
    zb = H - R * 0.35  # (the body's middle line)
    body = tube("Body", [(0, L * 0.52, zb + R * 0.12), (0, L * 0.34, zb + R * 0.1), (0, L * 0.08, zb), (0, -L * 0.22, zb - R * 0.08),
                         (0, -L * 0.46, zb + R * 0.02)],
                [R * 0.5, R * 0.92, R * 0.86, R * 1.0, R * 0.74], fur, ring=26, flat=float(s.get("flat", 1.0)))
    pat(body, fur_pat)
    pat(ball("Rump", R * 0.62, (0, L * 0.36, zb + R * 0.25), fur, sc=(1.25, 1.0, 0.9)), fur_pat)  # (the hips and the withers)
    pat(ball("Withers", R * 0.6, (0, -L * 0.3, zb + R * 0.3), fur, sc=(1.2, 1.0, 0.85)), fur_pat)
    pat(ball("Belly", R * 0.8, (0, -L * 0.05, zb - R * 0.45), belly, sc=(0.85, 1.9, 0.5)), fur_pat)
    for k_, (x, y, z, r) in enumerate(s.get("patches", [])):  # (a cow's black patches, a calico's spots)
        pat(ball(f"Patch{k_}", r, (x, y, z), s.get("patch_c", rgb(30, 28, 26)), sc=(1.0, 1.4, 0.6)), fur_pat)
    for k_ in range(int(s.get("stripes", 0))):  # (a wild piglet's pale stripes)
        y = -L * 0.35 + k_ * L * 0.7 / max(1, int(s["stripes"]) - 1)
        for sgn in (-1, 1):
            pat(ball(f"Stripe{k_}{sgn}", R * 0.16, (sgn * R * 0.55, y, zb + R * 0.4), rgb(214, 190, 140), sc=(0.6, 2.4, 0.4)), fur_pat)
    for k_, (x, y, r) in enumerate(s.get("spots", [])):  # (a fawn's white spots)
        for sgn in (-1, 1):
            ball(f"Spot{k_}{sgn}", r, (sgn * x, y, zb + R * 0.7), rgb(240, 232, 214), sc=(1.0, 1.0, 0.4))
    # the legs: each from the hip (its joint) down to its foot
    for nm, sx, sy in (("FL", -1, -1), ("FR", 1, -1), ("BL", -1, 1), ("BR", 1, 1)):
        hind = sy > 0
        hip = Vector((sx * R * 0.58, sy * L * 0.33, zb - R * 0.1))
        top = hip + Vector((0, 0, R * 0.35))
        foot = Vector((hip.x, hip.y - 0.01 * H, lr * 0.6))
        if hind:  # (a hind leg: the thigh forward to the stifle, back to the hock, down to the foot)
            mid = Vector((hip.x, hip.y - 0.05 * H, H * 0.52))
            hock = Vector((hip.x, hip.y + 0.07 * H, H * 0.26))
            pts = [top, hip, mid, hock, foot]
            radii = [lr * 2.4, lr * 2.2, lr * 1.5, lr * 0.95, lr * 0.85]
        else:  # (a foreleg: the shoulder, the elbow, the knee, the foot: nearly straight)
            mid = Vector((hip.x, hip.y + 0.02 * H, H * 0.5))
            knee = Vector((hip.x, hip.y + 0.0, H * 0.26))
            pts = [top, hip, mid, knee, foot]
            radii = [lr * 2.0, lr * 1.8, lr * 1.25, lr * 0.95, lr * 0.85]
        o = tube(f"AnimLeg{nm}__leg", [tuple(p) for p in pts], radii, leg_c, ring=12)
        pat(piv(o, top), fur_pat)
        pat(ball(f"AnimLeg{nm}__muscle", R * (0.42 if hind else 0.34), tuple(hip + Vector((sx * R * 0.05, 0, R * 0.05))), fur,
                 sc=(0.6, 0.95, 1.25)), fur_pat)
        foot_c = s.get("hoof", rgb(52, 44, 38))
        ball(f"AnimLeg{nm}__foot", lr * (1.05 if s.get("hoof") else 1.2), tuple(foot + Vector((0, -lr * 0.3, -lr * 0.25))),
             foot_c if s.get("hoof") else leg_c, sc=(1.0, 1.3, 0.7))
    # the neck and head (one moving part from the neck's base)
    neck0 = Vector((0, -L * 0.42, zb + R * 0.2))
    head_c = Vector((0, neck0.y - s["nl"], zb + s["nu"]))
    hr, ml = s["hr"], s["ml"]
    o = tube("AnimHead__neck", [tuple(neck0 + Vector((0, 0.05, -R * 0.2))), tuple(neck0), tuple(neck0.lerp(head_c, 0.6)), tuple(head_c)],
             [R * 0.62, R * 0.58, hr * 0.85, hr * 0.8], fur, ring=18)
    pat(piv(o, neck0 + Vector((0, 0.05, -R * 0.2))), fur_pat)
    pat(ball("AnimHead__skull", hr, tuple(head_c), s.get("face", fur), sc=(0.92, 1.05, 0.95)), fur_pat)
    muz = head_c + Vector((0, -hr * 0.6 - ml * 0.5, -hr * 0.25))
    pat(ball("AnimHead__muzzle", hr * 0.55, tuple(muz), s.get("muzzle", s.get("face", fur)), sc=(0.85, 1.0 + ml / max(hr, 0.01), 0.75)), fur_pat)
    ball("AnimHead__nose", hr * 0.18, tuple(muz + Vector((0, -hr * 0.5 - ml * 0.45, hr * 0.12))), s.get("nose", rgb(40, 32, 30)), sc=(1.2, 0.7, 0.8))
    if s.get("mask"):  # (the tanuki's dark mask round the eyes)
        for sgn in (-1, 1):
            ball(f"AnimHead__mask{sgn}", hr * 0.34, tuple(head_c + Vector((sgn * hr * 0.42, -hr * 0.55, hr * 0.1))), rgb(40, 32, 28), sc=(1.1, 0.6, 0.8))
    for sgn in (-1, 1):
        e = head_c + Vector((sgn * hr * 0.55, -hr * 0.62, hr * 0.18))
        ball(f"AnimHead__eye{sgn}", hr * 0.15, tuple(e), rgb(24, 18, 14))
        ball(f"AnimHead__glint{sgn}", hr * 0.05, tuple(e + Vector((sgn * hr * 0.03, -hr * 0.1, hr * 0.06))), rgb(250, 250, 248))
        ears = s.get("ears", "point")
        base = head_c + Vector((sgn * hr * 0.5, hr * 0.1, hr * 0.7))
        if ears == "point":
            tip = base + Vector((sgn * hr * 0.25, hr * 0.1, hr * 0.85))
            pat(tube(f"AnimHead__ear{sgn}", [tuple(base), tuple(tip)], [hr * 0.3, hr * 0.03], fur, ring=10, flat=0.45), fur_pat)
            tube(f"AnimHead__earin{sgn}", [tuple(base + Vector((0, -hr * 0.06, 0))), tuple(base.lerp(tip, 0.7) + Vector((0, -hr * 0.05, 0)))],
                 [hr * 0.17, hr * 0.03], s.get("earin", rgb(60, 44, 36)), ring=8, flat=0.3)
        elif ears == "round":
            pat(ball(f"AnimHead__ear{sgn}", hr * 0.3, tuple(base + Vector((sgn * hr * 0.1, 0, hr * 0.1))), s.get("earc", fur), sc=(1.0, 0.45, 1.0)), fur_pat)
        elif ears == "long":
            tip = base + Vector((sgn * hr * 0.3, hr * 0.5, hr * 2.0))
            pat(tube(f"AnimHead__ear{sgn}", [tuple(base), tuple(base.lerp(tip, 0.5)), tuple(tip)], [hr * 0.28, hr * 0.32, hr * 0.08], fur, ring=12, flat=0.45), fur_pat)
            tube(f"AnimHead__eartip{sgn}", [tuple(base.lerp(tip, 0.85)), tuple(tip)], [hr * 0.12, hr * 0.05], s.get("eartip", fur), ring=8, flat=0.45)
        elif ears == "droop":
            tip = base + Vector((sgn * hr * 0.9, -hr * 0.1, -hr * 0.3))
            pat(tube(f"AnimHead__ear{sgn}", [tuple(base), tuple(tip)], [hr * 0.25, hr * 0.12], s.get("earc", fur), ring=10, flat=0.4), fur_pat)
        horns = s.get("horns")
        if horns == "goat":
            h0 = head_c + Vector((sgn * hr * 0.3, hr * 0.0, hr * 0.85))
            tube(f"AnimHead__horn{sgn}", [tuple(h0), tuple(h0 + Vector((sgn * hr * 0.15, hr * 0.5, hr * 0.5))), tuple(h0 + Vector((sgn * hr * 0.25, hr * 1.0, hr * 0.35)))],
                 [hr * 0.14, hr * 0.1, hr * 0.03], rgb(150, 132, 110), ring=10)
        elif horns == "serow":
            h0 = head_c + Vector((sgn * hr * 0.28, hr * 0.05, hr * 0.85))
            tube(f"AnimHead__horn{sgn}", [tuple(h0), tuple(h0 + Vector((0, hr * 0.35, hr * 0.55)))], [hr * 0.1, hr * 0.03], rgb(40, 36, 32), ring=8)
        elif horns == "cow":
            h0 = head_c + Vector((sgn * hr * 0.6, hr * 0.1, hr * 0.7))
            tube(f"AnimHead__horn{sgn}", [tuple(h0), tuple(h0 + Vector((sgn * hr * 0.4, -hr * 0.05, hr * 0.25)))], [hr * 0.12, hr * 0.04], rgb(220, 206, 180), ring=8)
        elif horns == "antler":
            h0 = head_c + Vector((sgn * hr * 0.3, hr * 0.1, hr * 0.8))
            top = h0 + Vector((sgn * hr * 0.6, hr * 0.5, hr * 2.0))
            tube(f"AnimHead__antler{sgn}", [tuple(h0), tuple(h0.lerp(top, 0.5)), tuple(top)], [hr * 0.1, hr * 0.08, hr * 0.04], rgb(150, 126, 96), ring=8)
            for t, dx in ((0.35, 0.5), (0.7, 0.4)):
                b0 = h0.lerp(top, t)
                tube(f"AnimHead__tine{sgn}{t}", [tuple(b0), tuple(b0 + Vector((sgn * hr * 0.1, -hr * dx, hr * 0.5)))], [hr * 0.06, hr * 0.02], rgb(150, 126, 96), ring=6)
    if s.get("beard"):
        tube("AnimHead__beard", [tuple(muz + Vector((0, 0, -hr * 0.3))), tuple(muz + Vector((0, hr * 0.1, -hr * 0.9)))], [hr * 0.12, hr * 0.03], belly, ring=8)
    # the tail (one moving part from its root)
    tail = s.get("tail", "short")
    root = Vector((0, L * 0.52, zb + R * 0.35))
    tc = s.get("tail_c", fur)
    if tail == "brush":  # (a cow's: a thin tail with a tuft)
        end = root + Vector((0, R * 0.25, -H * 0.55))
        piv(tube("AnimTail__tail", [tuple(root), tuple(root.lerp(end, 0.5) + Vector((0, R * 0.12, 0))), tuple(end)], [lr * 0.35, lr * 0.3, lr * 0.25], tc, ring=8), root)
        pat(ball("AnimTail__tuft", lr * 0.7, tuple(end), s.get("tuft_c", tc), sc=(1.0, 1.0, 1.8)), fur_pat)
    elif tail == "curl":  # (a shiba's: curled over the back)
        pts = [root] + [root + Vector((0, R * 0.25 * math.sin(a), R * 0.9 * (1 - math.cos(a)) * 0.6)) for a in (0.6, 1.4, 2.4, 3.2)]
        o = tube("AnimTail__tail", [tuple(p) for p in pts], [R * 0.28, R * 0.32, R * 0.3, R * 0.24, R * 0.16], tc, ring=12)
        pat(piv(o, root), fur_pat)
    elif tail == "bushy":  # (a fox's, a squirrel's: big and soft, its tip pale)
        end = root + Vector((0, L * 0.6, -H * 0.15 + float(s.get("tail_up", 0.0))))
        o = tube("AnimTail__tail", [tuple(root), tuple(root.lerp(end, 0.4) + Vector((0, 0, R * 0.2))), tuple(root.lerp(end, 0.8)), tuple(end)],
                 [R * 0.25, R * 0.55, R * 0.5, R * 0.18], tc, ring=14)
        pat(piv(o, root), fur_pat)
        if s.get("tail_tip"):
            pat(ball("AnimTail__tip", R * 0.26, tuple(root.lerp(end, 0.93)), s["tail_tip"], sc=(1.0, 1.4, 1.0)), fur_pat)
    elif tail == "tuft":  # (a hare's, a rabbit's, a deer's: a small round tuft)
        pat(piv(ball("AnimTail__tail", R * 0.28, tuple(root + Vector((0, R * 0.12, 0))), tc, bump=0.06), root), fur_pat)
    else:  # (short: a goat's, a sheep's, a serow's)
        o = tube("AnimTail__tail", [tuple(root), tuple(root + Vector((0, R * 0.3, -R * 0.2)))], [R * 0.18, R * 0.1], tc, ring=10)
        pat(piv(o, root), fur_pat)
    if s.get("wool"):  # (a sheep's fleece: many soft round tufts over the body)
        import random
        rnd = random.Random(7)
        for k_ in range(120):
            a = rnd.uniform(-0.35, math.pi + 0.35)
            y = rnd.uniform(-L * 0.42, L * 0.48)
            r = R * rnd.uniform(0.95, 1.08)
            pat(ball(f"Wool{k_}", R * rnd.uniform(0.18, 0.26), (math.cos(a) * r, y, zb + math.sin(a) * r * 0.95 - R * 0.05),
                     rgb(rnd.randint(232, 246), rnd.randint(226, 238), rnd.randint(208, 222)), bump=0.12, seed=k_), "speckle")


def a01_chicken():
    bird(dict(seed=1, L=0.34, H=0.42, body=rgb(238, 230, 214), wing=rgb(226, 214, 196), comb=True, beak=rgb(232, 168, 60),
              leg=rgb(230, 170, 70), tail="fan", tail_c=rgb(226, 214, 196)))
    finish("a01_chicken")


def a05_duck():
    bird(dict(seed=5, L=0.36, H=0.36, body=rgb(244, 242, 236), wing=rgb(232, 230, 224), beak=rgb(236, 150, 50), bill=True,
              leg=rgb(236, 140, 50), tail="duck", tail_c=rgb(236, 234, 228), neck=0.12))
    finish("a05_duck")


def a06_heron():
    bird(dict(seed=6, L=0.42, H=0.95, body=rgb(170, 176, 184), wing=rgb(140, 148, 160), beak=rgb(214, 180, 90), long_beak=True,
              leg=rgb(90, 84, 70), tail="short", tail_c=rgb(150, 156, 166), neck=0.38, leg_len=0.42, crest=True, head_c=rgb(236, 238, 240)))
    finish("a06_heron")


def bird(s):
    """A bird standing: an egg-shaped body, two legs from the hips (each its own part) with toes, wings folded at the
    sides (each its own part, from the shoulder), the head on its neck (one part from the neck's base) with its beak,
    eyes and a comb or crest, and the tail (its own part)."""
    ir._plant_start(int(s.get("seed", 1)))
    L, H = s["L"], s["H"]
    leg_len = float(s.get("leg_len", H * 0.28))
    zb = leg_len + L * 0.32
    pat(ball("Body", L * 0.5, (0, L * 0.05, zb), s["body"], sc=(0.75, 1.0, 0.72)), "speckle")
    pat(ball("Breast", L * 0.33, (0, -L * 0.22, zb + L * 0.05), s["body"], sc=(0.85, 0.8, 0.95)), "speckle")
    for nm, sgn in (("L", -1), ("R", 1)):
        hip = Vector((sgn * L * 0.13, L * 0.05, zb - L * 0.2))
        foot = Vector((sgn * L * 0.13, 0.0, 0.01))
        piv(tube(f"AnimLeg{nm}__leg", [tuple(hip), tuple(hip.lerp(foot, 0.5) + Vector((0, 0.015, 0))), tuple(foot)], [L * 0.05, L * 0.03, L * 0.025],
                 s["leg"], ring=8), hip)
        for t in (-0.5, 0.0, 0.5):
            tube(f"AnimLeg{nm}__toe{t}", [tuple(foot), tuple(foot + Vector((t * L * 0.12, -L * 0.17, 0)))], [L * 0.02, L * 0.012], s["leg"], ring=6)
        sh = Vector((sgn * L * 0.3, -L * 0.12, zb + L * 0.12))
        o = ball(f"AnimWing{nm}__wing", L * 0.36, tuple(sh + Vector((sgn * 0.01, L * 0.22, -L * 0.04))), s["wing"], sc=(0.25, 1.0, 0.55))
        pat(piv(o, sh), "speckle")
        for f in range(4):  # (the long flight feathers along the wing's back edge)
            tube(f"AnimWing{nm}__feather{f}", [tuple(sh + Vector((sgn * 0.02, L * (0.2 + f * 0.06), -L * 0.12))),
                                               tuple(sh + Vector((sgn * 0.03, L * (0.5 + f * 0.05), -L * 0.16 + f * 0.01)))],
                 [L * 0.05, L * 0.01], s["wing"], ring=6, flat=0.25)
    neck0 = Vector((0, -L * 0.3, zb + L * 0.15))
    nl = float(s.get("neck", L * 0.25))
    head = neck0 + Vector((0, -L * 0.08, nl + L * 0.1))
    hr = L * 0.17
    o = tube("AnimHead__neck", [tuple(neck0), tuple(neck0.lerp(head, 0.6) + Vector((0, 0.02, 0))), tuple(head)], [L * 0.16, hr * 0.75, hr * 0.7],
             s.get("head_c", s["body"]), ring=14)
    pat(piv(o, neck0), "speckle")
    pat(ball("AnimHead__head", hr, tuple(head), s.get("head_c", s["body"])), "speckle")
    if s.get("bill"):  # (a duck's flat bill)
        ball("AnimHead__bill", hr * 0.55, tuple(head + Vector((0, -hr * 1.05, -hr * 0.15))), s["beak"], sc=(0.9, 1.6, 0.35))
    elif s.get("long_beak"):
        tube("AnimHead__beak", [tuple(head + Vector((0, -hr * 0.8, 0))), tuple(head + Vector((0, -hr * 3.2, -hr * 0.3)))], [hr * 0.25, hr * 0.03],
             s["beak"], ring=8)
    else:
        tube("AnimHead__beak", [tuple(head + Vector((0, -hr * 0.85, -hr * 0.05))), tuple(head + Vector((0, -hr * 1.45, -hr * 0.3)))],
             [hr * 0.3, hr * 0.04], s["beak"], ring=8)
    if s.get("comb"):
        for c in range(4):
            ball(f"AnimHead__comb{c}", hr * 0.2, tuple(head + Vector((0, -hr * 0.6 + c * hr * 0.35, hr * (0.9 - abs(c - 1.5) * 0.12)))), rgb(206, 44, 40),
                 sc=(0.5, 1.0, 1.1))
        ball("AnimHead__wattle", hr * 0.22, tuple(head + Vector((0, -hr * 1.0, -hr * 0.6))), rgb(206, 44, 40), sc=(0.5, 0.8, 1.2))
    if s.get("crest"):
        tube("AnimHead__crest", [tuple(head + Vector((0, hr * 0.3, hr * 0.4))), tuple(head + Vector((0, hr * 2.2, hr * 0.2)))], [hr * 0.08, hr * 0.01],
             rgb(40, 40, 46), ring=6)
    for sgn in (-1, 1):
        e = head + Vector((sgn * hr * 0.7, -hr * 0.35, hr * 0.2))
        ball(f"AnimHead__eye{sgn}", hr * 0.18, tuple(e), rgb(24, 18, 14))
        ball(f"AnimHead__glint{sgn}", hr * 0.06, tuple(e + Vector((sgn * hr * 0.05, -hr * 0.08, hr * 0.08))), rgb(250, 250, 248))
    root = Vector((0, L * 0.45, zb + L * 0.1))
    if s.get("tail") == "fan":  # (a hen's: feathers fanned up)
        for f in range(5):
            a = -0.6 + f * 0.3
            piv(tube(f"AnimTail__f{f}", [tuple(root), tuple(root + Vector((math.sin(a) * L * 0.2, L * 0.15, L * 0.3)))], [L * 0.07, L * 0.02],
                     s["tail_c"], ring=6, flat=0.3), root)
    else:
        piv(tube("AnimTail__tail", [tuple(root), tuple(root + Vector((0, L * 0.25, L * (0.12 if s.get("tail") == "duck" else -0.05))))],
                 [L * 0.12, L * 0.03], s["tail_c"], ring=8, flat=0.4), root)


def a02_cow():
    quad(dict(seed=2, L=1.7, H=1.25, R=0.42, lr=0.07, nl=0.42, nu=0.15, hr=0.22, ml=0.14, fur=rgb(240, 238, 232), belly=rgb(244, 240, 234),
              face=rgb(240, 238, 232), muzzle=rgb(226, 176, 170), nose=rgb(200, 130, 126), ears="droop", horns="cow", tail="brush",
              tuft_c=rgb(40, 36, 32), hoof=rgb(44, 38, 34),
              patches=[(0.3, -0.2, 0.95, 0.24), (-0.32, 0.35, 0.9, 0.22), (0.2, 0.55, 1.05, 0.2), (-0.15, -0.45, 1.05, 0.18)]))
    finish("a02_cow")


def a03_shiba():
    quad(dict(seed=3, L=0.62, H=0.4, R=0.13, lr=0.035, nl=0.12, nu=0.14, hr=0.1, ml=0.06, fur=rgb(214, 140, 74), belly=rgb(246, 236, 216),
              muzzle=rgb(246, 236, 216), face=rgb(214, 140, 74), ears="point", earin=rgb(246, 226, 206), tail="curl", leg=rgb(230, 190, 140)))
    finish("a03_shiba")


def a04_cat():
    quad(dict(seed=4, L=0.5, H=0.3, R=0.1, lr=0.026, nl=0.07, nu=0.1, hr=0.085, ml=0.02, fur=rgb(246, 242, 234), belly=rgb(250, 248, 242),
              ears="point", earin=rgb(236, 180, 170), tail="bushy", tail_up=0.25, nose=rgb(214, 140, 140),
              patches=[(0.06, -0.05, 0.27, 0.08), (-0.05, 0.12, 0.26, 0.07)], patch_c=rgb(214, 130, 60)))
    finish("a04_cat")


def a07_goat():
    quad(dict(seed=7, L=1.0, H=0.75, R=0.22, lr=0.04, nl=0.22, nu=0.2, hr=0.12, ml=0.08, fur=rgb(240, 234, 222), face=rgb(240, 234, 222),
              ears="droop", horns="goat", beard=True, tail="short", hoof=rgb(60, 52, 44), nose=rgb(160, 120, 110)))
    finish("a07_goat")


def a08_sheep():
    quad(dict(seed=8, L=1.0, H=0.78, R=0.27, lr=0.04, nl=0.12, nu=0.12, hr=0.12, ml=0.06, fur=rgb(232, 226, 210), face=rgb(52, 46, 42),
              muzzle=rgb(60, 52, 48), leg=rgb(52, 46, 42), ears="droop", earc=rgb(52, 46, 42), tail="short", wool=True, hoof=rgb(40, 36, 32)))
    finish("a08_sheep")


def a09_rabbit():
    quad(dict(seed=9, L=0.36, H=0.2, R=0.1, lr=0.025, nl=0.04, nu=0.1, hr=0.075, ml=0.02, fur=rgb(246, 244, 240), belly=rgb(250, 250, 248),
              ears="long", eartip=rgb(236, 200, 196), tail="tuft", nose=rgb(220, 150, 150), flat=1.1))
    finish("a09_rabbit")


def hare_a():
    quad(dict(seed=10, L=0.48, H=0.26, R=0.12, lr=0.03, nl=0.05, nu=0.12, hr=0.085, ml=0.02, fur=rgb(150, 122, 92), belly=rgb(214, 200, 178),
              ears="long", eartip=rgb(50, 40, 32), tail="tuft", tail_c=rgb(244, 240, 232), nose=rgb(150, 96, 96)))
    finish("hare_a")


def serow_a():
    quad(dict(seed=11, L=1.15, H=0.85, R=0.27, lr=0.05, nl=0.2, nu=0.18, hr=0.13, ml=0.1, fur=rgb(78, 70, 62), belly=rgb(120, 110, 98),
              face=rgb(70, 62, 56), muzzle=rgb(196, 188, 176), ears="point", horns="serow", tail="short", hoof=rgb(34, 30, 28), leg=rgb(60, 54, 48)))
    finish("serow_a")


def tanuki_a():
    quad(dict(seed=12, L=0.6, H=0.36, R=0.15, lr=0.03, nl=0.08, nu=0.1, hr=0.1, ml=0.05, fur=rgb(150, 124, 92), belly=rgb(110, 92, 72),
              face=rgb(214, 200, 176), muzzle=rgb(220, 208, 186), mask=True, ears="round", earc=rgb(60, 48, 40), tail="bushy",
              tail_c=rgb(120, 98, 74), leg=rgb(46, 38, 32)))
    finish("tanuki_a")


def fox_a():
    quad(dict(seed=13, L=0.72, H=0.42, R=0.12, lr=0.028, nl=0.13, nu=0.14, hr=0.09, ml=0.1, fur=rgb(206, 112, 50), belly=rgb(246, 238, 226),
              muzzle=rgb(246, 238, 226), ears="point", earin=rgb(50, 36, 28), tail="bushy", tail_tip=rgb(250, 248, 244), leg=rgb(60, 40, 30)))
    finish("fox_a")


def deer_a():
    quad(dict(seed=14, L=1.25, H=1.05, R=0.24, lr=0.035, nl=0.36, nu=0.3, hr=0.11, ml=0.1, fur=rgb(150, 98, 60), belly=rgb(226, 210, 186),
              ears="point", earin=rgb(226, 210, 186), horns="antler", tail="tuft", tail_c=rgb(246, 242, 236), hoof=rgb(40, 34, 30),
              spots=[(0.14, -0.3, 0.03), (0.16, -0.1, 0.03), (0.15, 0.1, 0.03), (0.13, 0.3, 0.03), (0.08, -0.2, 0.025), (0.09, 0.2, 0.025)]))
    finish("deer_a")


def squirrel_a():
    quad(dict(seed=15, L=0.22, H=0.14, R=0.055, lr=0.014, nl=0.03, nu=0.06, hr=0.045, ml=0.015, fur=rgb(150, 100, 64), belly=rgb(236, 226, 206),
              ears="point", earin=rgb(150, 100, 64), tail="bushy", tail_up=0.22, tail_c=rgb(160, 110, 70)))
    finish("squirrel_a")


def macaque_a():
    quad(dict(seed=16, L=0.55, H=0.42, R=0.15, lr=0.035, nl=0.05, nu=0.14, hr=0.09, ml=0.01, fur=rgb(150, 132, 112), belly=rgb(170, 154, 134),
              face=rgb(214, 120, 110), muzzle=rgb(214, 120, 110), ears="round", earc=rgb(200, 130, 116), tail="short", nose=rgb(160, 80, 70)))
    finish("macaque_a")


def boar_piglet_a():
    quad(dict(seed=17, L=0.5, H=0.3, R=0.13, lr=0.03, nl=0.04, nu=0.04, hr=0.09, ml=0.09, fur=rgb(140, 100, 70), belly=rgb(120, 90, 64),
              ears="point", earin=rgb(90, 64, 46), tail="short", stripes=5, hoof=rgb(40, 32, 28), nose=rgb(90, 64, 54)))
    finish("boar_piglet_a")


def white_hare_a():
    quad(dict(seed=18, L=0.5, H=0.28, R=0.125, lr=0.03, nl=0.05, nu=0.12, hr=0.09, ml=0.02, fur=rgb(248, 248, 246), belly=rgb(250, 250, 250),
              ears="long", eartip=rgb(40, 36, 32), tail="tuft", nose=rgb(200, 150, 150)))
    finish("white_hare_a")


def amami_hare_a():
    """D840: the Amami rabbit, the island's rare wild rabbit: dark chocolate fur, short round ears, small eyes, stocky,
    short legs and long claws."""
    quad(dict(seed=840, L=0.46, H=0.24, R=0.13, lr=0.03, nl=0.04, nu=0.1, hr=0.09, ml=0.03, fur=rgb(62, 44, 32), belly=rgb(84, 62, 46),
              ears="long", eartip=rgb(40, 28, 20), tail="tuft", nose=rgb(120, 86, 70), leg=rgb(48, 34, 26)))
    finish("amami_hare_a")


def umineko_a():
    """D840: an umineko (black-tailed gull) on the island's shore: white head and breast, slate-grey back and wings, a
    yellow bill tipped red and black, yellow legs, a black band on the tail."""
    bird(dict(seed=841, L=0.38, H=0.36, body=rgb(244, 244, 242), wing=rgb(108, 116, 128), beak=rgb(236, 206, 70),
              leg=rgb(230, 196, 70), tail="short", tail_c=rgb(36, 36, 40), neck=0.1, head_c=rgb(248, 248, 246)))
    finish("umineko_a")


# --- bugs --------------------------------------------------------------------------------------------------------------

def bug(s):
    """A bug: its body in segments with chitin, six legs, antennae; wings as two moving parts from the shoulders
    (a butterfly's broad and patterned, a dragonfly's long and clear, a beetle's under its cases)."""
    ir._plant_start(int(s.get("seed", 1)))
    L = s["L"]
    z = L * 0.35
    c = s["c"]
    pat(ball("Thorax", L * 0.16, (0, -L * 0.15, z), c, sc=(0.9, 1.1, 0.85)), "chitin")
    pat(tube("Abdomen", [(0, -L * 0.05, z), (0, L * 0.2, z - L * 0.02), (0, L * 0.5, z - L * 0.05)], [L * 0.14, L * 0.15, L * 0.05], s.get("abd", c), ring=14),
        "chitin")
    pat(ball("Head", L * 0.1, (0, -L * 0.32, z), c), "chitin")
    for sgn in (-1, 1):
        ball(f"Eye{sgn}", L * 0.05, (sgn * L * 0.07, -L * 0.36, z + L * 0.03), rgb(30, 26, 24))
        tube(f"Antenna{sgn}", [(sgn * L * 0.03, -L * 0.38, z + L * 0.05), (sgn * L * 0.12, -L * 0.6, z + L * 0.25)], [L * 0.012, L * 0.006],
             rgb(40, 34, 30), ring=5)
        for k_ in range(3):
            y = -L * 0.2 + k_ * L * 0.1
            tube(f"Leg{sgn}{k_}", [(sgn * L * 0.08, y, z - L * 0.05), (sgn * L * 0.25, y + (k_ - 1) * L * 0.06, z + L * 0.02),
                                   (sgn * L * 0.32, y + (k_ - 1) * L * 0.1, 0.0)], [L * 0.02, L * 0.015, L * 0.01], rgb(40, 34, 30), ring=5)
    kind = s["kind"]
    for nm, sgn in (("L", -1), ("R", 1)):
        sh = Vector((sgn * L * 0.08, -L * 0.15, z + L * 0.08))
        if kind == "butterfly":
            o = ball(f"AnimWing{nm}__fore", L * 0.55, tuple(sh + Vector((sgn * L * 0.45, -L * 0.15, L * 0.05))), s["wing"], sc=(1.0, 0.85, 0.04))
            pat(piv(o, sh), "rays")
            pat(ball(f"AnimWing{nm}__hind", L * 0.4, tuple(sh + Vector((sgn * L * 0.35, L * 0.3, 0.0))), s.get("wing2", s["wing"]), sc=(1.0, 1.0, 0.04)), "rays")
            ball(f"AnimWing{nm}__eye", L * 0.12, tuple(sh + Vector((sgn * L * 0.55, -L * 0.1, L * 0.08))), s.get("dot", rgb(30, 30, 40)), sc=(1, 1, 0.05))
        elif kind == "dragonfly":
            for k_, dy in enumerate((-0.05, 0.12)):
                o = ball(f"AnimWing{nm}__w{k_}", L * 0.4, tuple(sh + Vector((sgn * L * 0.42, L * dy, L * 0.02))), rgb(220, 230, 236), sc=(1.0, 0.18, 0.02))
                piv(o, sh)
        else:  # (a beetle: two shiny wing cases over its back that open)
            o = ball(f"AnimWing{nm}__case", L * 0.3, tuple(sh + Vector((sgn * L * 0.08, L * 0.25, L * 0.06))), s.get("case", c), sc=(0.55, 1.2, 0.5))
            pat(piv(o, sh), "chitin")
    if s.get("horn"):
        tube("Horn", [(0, -L * 0.36, z + L * 0.05), (0, -L * 0.6, z + L * 0.3)], [L * 0.05, L * 0.02], c, ring=8)
    if s.get("glow"):
        ball("Lamp", L * 0.09, (0, L * 0.42, z - L * 0.04), rgb(230, 255, 120), sc=(1.0, 1.4, 0.9))


def bug_butterfly_a():
    bug(dict(seed=21, kind="butterfly", L=0.06, c=rgb(40, 34, 30), wing=rgb(240, 180, 60), wing2=rgb(230, 150, 50), dot=rgb(40, 40, 60)))
    finish("bug_butterfly_a")


def bug_swallowtail_a():
    bug(dict(seed=22, kind="butterfly", L=0.07, c=rgb(30, 28, 26), wing=rgb(250, 236, 170), wing2=rgb(240, 220, 150), dot=rgb(40, 90, 170)))
    finish("bug_swallowtail_a")


def bug_dragonfly_a():
    bug(dict(seed=23, kind="dragonfly", L=0.07, c=rgb(200, 70, 40), abd=rgb(210, 60, 40)))
    finish("bug_dragonfly_a")


def bug_beetle_a():
    bug(dict(seed=24, kind="beetle", L=0.06, c=rgb(60, 36, 24), case=rgb(80, 46, 28), horn=True))
    finish("bug_beetle_a")


def bug_cricket_a():
    bug(dict(seed=25, kind="beetle", L=0.04, c=rgb(60, 50, 36), case=rgb(80, 66, 44)))
    finish("bug_cricket_a")


def bug_firefly_a():
    bug(dict(seed=26, kind="beetle", L=0.025, c=rgb(40, 34, 30), case=rgb(60, 50, 40), glow=True))
    finish("bug_firefly_a")


ITEMS = {f.__name__: f for f in (a01_chicken, a02_cow, a03_shiba, a04_cat, a05_duck, a06_heron, a07_goat, a08_sheep, a09_rabbit,
                                   hare_a, serow_a, tanuki_a, amami_hare_a, umineko_a, fox_a, deer_a, squirrel_a, macaque_a, boar_piglet_a, white_hare_a,
                                   bug_butterfly_a, bug_swallowtail_a, bug_dragonfly_a, bug_beetle_a, bug_cricket_a, bug_firefly_a)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:  # (one broken animal never stops the rest: it is reported)
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
