"""The owner, 12 Dec (a reference picture of six chunky farm animals: cow, pig, mallard, sheep, goat, hen): "redraw all
animals in this style, plus realistic like the crops and trees; don't worry about the triangle cost; make it as
accurate as possible". Every animal and bug as a soft, chunky figure: a barrel body, a big round head (as tall as the
body), short sturdy legs with dark hooves, big dark eyes with a glint, a small smile, a soft pink muzzle and inner
ears, clean colour blocks (a cow's patches, a mallard's green head and white collar). On top, the crops' and trees'
realism: fine meshes (painting has resolution), a plush fur surface (fine strands, soft clumps), the crops' light baked
in (lit top, shaded underside, soft occlusion), every surface gently varied.

Same files and moving parts as animals_real.py (D373: AnimHead from the neck's base, AnimLegFL/FR/BL/BR or
AnimLegL/R from the hip, AnimTail from its root, AnimWingL/R from the shoulder), the same sizes on the ground, so the
pens, the woods and AnimalMotion take them as they are.

  ICON_OUT=assets/models/animals blender -b --factory-startup --python tools/blender/animals_cute.py -- [ids]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector, noise  # noqa: E402
import item_icons_real as ir  # noqa: E402

_DENSIFY_REAL = ir._densify
import animals_real as ar  # noqa: E402  (its finish() joins the moving parts; it turns densify off on import)

rgb = ir.rgb
pat = ir.pat
ball = ir.ball
tube = ir._tube
piv = ar.piv
finish = ar.finish


def _densify_fine(o, target=0.006):
    """Fine meshes for the painting (the owner: no triangle limit): up to 3 simple subdivisions, ~60k vertices a part."""
    me = o.data
    if len(me.polygons) == 0 or len(me.vertices) > 20000:
        return
    size = max(o.dimensions) if o.dimensions else 0.0
    cap = 60000 if size > 0.3 else (16000 if size > 0.12 else 5000)  # (a big body fine; small parts, eyes, tufts, less)
    if o.name.startswith("Wool") or "tuft" in o.name:
        cap = 3000  # (a big body fine; small parts, eyes, tufts, much less)
    edges = [(me.vertices[e.vertices[0]].co - me.vertices[e.vertices[1]].co).length for e in me.edges[:200]]
    longest = max(edges) * max(o.scale) if edges else 0.0
    levels = 0
    while longest > target and levels < 2 and len(me.vertices) * (4 ** (levels + 1)) < cap:
        longest /= 2.0
        levels += 1
    if levels:
        md = o.modifiers.new("Fine", "SUBSURF")
        md.subdivision_type = "SIMPLE"
        md.levels = md.render_levels = levels


ir._densify = _densify_fine

# --- the plush surface ----------------------------------------------------------------------------------------------

_PATTERN = ir._pattern


def _smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / max(1e-6, b - a)))
    return t * t * (3 - 2 * t)


def _pattern(c, pl, kw, nrm):
    """'fur': fine short strands and soft clumps (a plush, felted coat); 'blots': colour blocks placed by hand (a cow's
    patches, a fox's socks, a fawn's spots), their edges a little wavy; 'feather': soft scalloped rows."""
    kind = kw.get("kind", "")
    if kind not in ("fur", "feather"):
        return _PATTERN(c, pl, kw, nrm)
    seed = float(kw.get("seed", 0.0))
    sv = Vector((seed, seed * 1.37, seed * 0.71))
    f = float(kw.get("f", 220.0))
    for b in kw.get("blots", []):  # [x, y, z, rx, ry, rz, r, g, b]
        d = Vector(((pl.x - b[0]) / b[3], (pl.y - b[1]) / b[4], (pl.z - b[2]) / b[5])).length
        wob = 0.12 * noise.noise(pl * float(kw.get("wf", 9.0)) + sv)
        c = c.lerp(Vector(b[6:9]), 1.0 - _smooth(0.92, 1.04, d + wob))
    if kind == "fur":
        strands = noise.noise(Vector((pl.x * f, pl.y * f, pl.z * f * 0.3)) + sv)
        fine = noise.noise(pl * f * 2.6 + sv * 2.0)
        clump = noise.noise(pl * f * 0.09 + sv * 0.5)
        c = c * (1.0 + 0.045 * strands + 0.03 * fine + 0.05 * clump)
    else:
        u = pl.y * f * 0.35
        v = pl.z * f * 0.35 + 0.5 * math.floor(u)
        fu, fv = u - math.floor(u), v - math.floor(v)
        edge = min(fv, 1 - fv)
        c = c * (0.9 + 0.1 * min(1.0, edge * 4.0)) * (1.0 + 0.04 * noise.noise(pl * f + sv))
    return c


ir._pattern = _pattern


def fur(o, f=220.0, blots=None, kind="fur"):
    kw = {"f": f}
    if blots:
        kw["blots"] = blots
    return pat(o, kind, **kw)


# --- shapes -----------------------------------------------------------------------------------------------------------

def blob(name, size, loc, c, n=2.6, tilt=0.0):
    """A soft rounded box (a superellipsoid): half-sizes from `size` (full sizes, metres); n 2 = an egg, 3 = chunkier.
    `tilt`: a turn round x (radians; nose up or down)."""
    o = ball(name, 0.5, loc, c, sc=size, segs=48)
    hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    for v in o.data.vertices:
        d = Vector((v.co.x / hx, v.co.y / hy, v.co.z / hz))  # (on the unit sphere)
        s = (abs(d.x) ** n + abs(d.y) ** n + abs(d.z) ** n) ** (1.0 / n)
        if s > 1e-6:
            d = d / s  # (onto the superellipsoid |x|^n + |y|^n + |z|^n = 1)
        co = Vector((d.x * hx, d.y * hy, d.z * hz))
        if tilt:
            co = Vector((co.x, co.y * math.cos(tilt) - co.z * math.sin(tilt), co.y * math.sin(tilt) + co.z * math.cos(tilt)))
        v.co = co
    return o


def on(centre, half, d):
    """The point on an ellipsoid's surface (centre, half-sizes) in direction d (a little inside: parts sink in)."""
    d = Vector(d).normalized()
    t = 1.0 / math.sqrt((d.x / half[0]) ** 2 + (d.y / half[1]) ** 2 + (d.z / half[2]) ** 2)
    return Vector(centre) + d * t


def eyes(prefix, head, half, r, side=0.3, up=0.12, colour=rgb(22, 16, 14), white=False):
    """Big glossy eyes on the head's front: each a dark ball, a white glint up and to the side, a smaller one below."""
    for sgn in (-1, 1):
        p = on(head, half, (sgn * side, -1.0, up)) + Vector((0, r * 0.42, 0))  # (set into the head, not stuck on)
        if white:
            ball(f"{prefix}__eyewhite{sgn}", r * 1.12, tuple(p + Vector((0, r * 0.1, 0))), rgb(250, 246, 238))
        ball(f"{prefix}__eye{sgn}", r, tuple(p), colour, sc=(1.0, 0.75, 1.08))
        ball(f"{prefix}__glint{sgn}", r * 0.27, tuple(p + Vector((sgn * r * 0.3, -r * 0.66, r * 0.4))), rgb(255, 255, 252))
        ball(f"{prefix}__glint2{sgn}", r * 0.11, tuple(p + Vector((-sgn * r * 0.26, -r * 0.7, -r * 0.3))), rgb(250, 250, 248))


def smile(name, centre, width, depth, colour=rgb(60, 34, 30), r=None):
    """A small curved smile on a front surface: a thin dark line dipping in its middle."""
    r = r or width * 0.07
    pts = []
    for k_ in range(9):
        t = -1.0 + k_ * 0.25
        pts.append((centre[0] + t * width * 0.5, centre[1], centre[2] - (1.0 - t * t) * depth))
    tube(name, pts, [r] * len(pts), colour, ring=8)


def leg(name, top, foot_z, r, c, hoof=None, hoof_h=0.0, taper=0.88, bend=0.0):
    """A sturdy leg from inside the body (its joint, `top`) to the ground, a little narrower at the foot, a dark hoof."""
    top = Vector(top)
    foot = Vector((top.x, top.y + bend, foot_z))
    mid = top.lerp(foot, 0.55)
    o = tube(f"{name}__leg", [tuple(top + Vector((0, 0, r))), tuple(top), tuple(mid), tuple(foot + Vector((0, 0, r * 0.5)))],
             [r * 1.05, r * 1.02, r * 0.96, r * taper], c, ring=28)
    piv(o, top)
    if hoof is not None:
        tube(f"{name}__hoof", [(foot.x, foot.y, hoof_h), (foot.x, foot.y, 0.004)], [r * taper * 1.04, r * taper * 1.06], hoof, ring=28)
    return o


def ear(name, base, out, length, width, thick, c, inner=None, droop=0.0, up=0.0, fwd=0.0):
    """An ear as a soft leaf from its base on the head: pointing `out` (sign of x), drooping or up; its inner side
    paler/pinker."""
    sgn = 1.0 if out > 0 else -1.0
    tip = Vector(base) + Vector((sgn * length * math.cos(up) * math.cos(droop), -fwd * length, length * (math.sin(up) - math.sin(droop))))
    mid = Vector(base).lerp(tip, 0.45)
    pts = [tuple(base), tuple(mid), tuple(Vector(base).lerp(tip, 0.85)), tuple(tip)]
    # (a tube's ring: its radius across, front to back here, is the ear's thickness; times `flat` the other way, its
    # breadth: thin front to back, broad, its inside facing forward)
    prof = [0.8, 1.0, 0.75, 0.3]
    o = tube(name, pts, [thick * 0.5 * q for q in prof], c, ring=28, flat=width / max(thick, 1e-4))
    fur(o)
    if inner is not None:
        n = Vector((0, -thick * 0.4, 0))
        tube(name + "in", [tuple(Vector(p) + n) for p in pts[:3]] + [tuple(Vector(pts[3]) + n * 0.6)],
             [thick * 0.2 * q for q in prof], inner, ring=24, flat=1.6 * width / max(thick, 1e-4))
    return o


# --- four-legged animals ---------------------------------------------------------------------------------------------

def cute_quad(s):
    """A chunky four-legged animal. u: height to the top of the head (m). Fractions of u: bl, bh, bw the body's length,
    height, width; lh the legs below the body; lr leg radius; hw, hd, hh the head; hy, hz the head's centre (from the
    body's front top); muzzle (mw, md, mh, colour); colours fur, leg, hoof, face; ears, horns, tail, extras."""
    ir._plant_start(int(s.get("seed", 1)))
    u = s["u"]
    bl, bh, bw = s["bl"] * u, s["bh"] * u, s["bw"] * u
    lh = s["lh"] * u
    lr = s["lr"] * u
    furc = s["fur"]
    ff = float(s.get("ff", 220.0)) / max(0.3, u)  # (strand size follows the animal's size)
    bz = lh + bh * 0.5
    bodyc = Vector((0, 0, bz))
    blots = list(s.get("blots", []))
    for m in s.get("body_marks", []):  # (placed on the body: a fawn's spots, a piglet's stripes; fractions of its half-sizes)
        for sgn in ((-1, 1) if m.get("mirror", True) else (1,)):
            a = m["at"]
            p = on(bodyc, (bw * 0.5, bl * 0.5, bh * 0.5), (sgn * a[0], a[1], a[2]))
            r = m["r"]
            blots.append([p.x, p.y, p.z, r[0] * u, r[1] * u, r[2] * u, *m["c"]])
    s["blots"] = blots
    sit = bool(s.get("sit"))
    body = blob("Body", (bw, bl, bh), tuple(bodyc), furc, n=float(s.get("bn", 2.8)), tilt=-0.32 if sit else 0.0)
    fur(body, ff, blots)
    if s.get("belly"):
        fur(blob("Belly", (bw * 0.82, bl * 0.78, bh * 0.5), (0, 0, bz - bh * 0.22), s["belly"], n=2.2), ff, s.get("blots_belly"))
    if s.get("chest"):
        fur(blob("Chest", (bw * 0.7, bl * 0.32, bh * 0.7), (0, -bl * 0.36, bz - bh * 0.06), s["chest"], n=2.2), ff)
    # legs
    lx = bw * 0.5 - lr * float(s.get("lin", 1.7))  # (under the body, not at its corners: the reference's sturdy stance)
    ly = bl * 0.5 - lr * float(s.get("lfront", 2.6))
    if sit:  # (a rabbit, a hare, a squirrel sitting: big round haunches, long hind feet flat on the ground, short front paws)
        for nm, sx in (("BL", -1), ("BR", 1)):
            hip = Vector((sx * bw * 0.34, bl * 0.2, lh + bh * 0.28))
            fur(piv(blob(f"AnimLeg{nm}__haunch", (bw * 0.36, bl * 0.52, bh * 0.66), tuple(hip), furc, n=2.0, tilt=-0.2), hip), ff)
            fur(blob(f"AnimLeg{nm}__foot", (bw * 0.2, bl * 0.34, u * 0.07), (sx * bw * 0.3, bl * 0.08, u * 0.035), s.get("foot_c", furc), n=2.2), ff)
    for nm, sx, sy in (("FL", -1, -1), ("FR", 1, -1)) + ((() if sit else (("BL", -1, 1), ("BR", 1, 1)))):
        top = Vector((sx * lx, sy * ly, lh + bh * 0.22))
        if sit:  # (front paws under the chest)
            top = Vector((sx * bw * 0.2, -bl * 0.26, lh + bh * 0.3))
        o = leg(f"AnimLeg{nm}", top, 0.0, lr, s.get("leg", furc), hoof=s.get("hoof"), hoof_h=float(s.get("hoof_h", 0.07)) * u)
        fur(o, ff, s.get("leg_blots"))
    if s.get("udder"):
        ball("Udder", bw * 0.17, (0, bl * 0.2, lh + bh * 0.08), s["udder"], sc=(1.25, 1.0, 0.75))
        for sx in (-1, 1):
            for sy in (-1, 1):
                tube(f"Teat{sx}{sy}", [(sx * bw * 0.07, bl * 0.2 + sy * bw * 0.06, lh + bh * 0.02), (sx * bw * 0.07, bl * 0.2 + sy * bw * 0.06, lh - u * 0.03)],
                     [u * 0.018, u * 0.012], s["udder"], ring=12)
    # head (one moving part, from the neck's base inside the body's front top)
    hw, hd, hh = s["hw"] * u, s["hd"] * u, s["hh"] * u
    head = Vector((0, -bl * 0.5 - s.get("hy", 0.0) * u, u - hh * 0.5 - s.get("hz", 0.0) * u))
    neck0 = Vector((0, -bl * 0.32, bz + bh * 0.18))
    neck = tube("AnimHead__neck", [tuple(neck0), tuple(neck0.lerp(head, 0.55)), tuple(head)], [bh * 0.34, bh * 0.3, hh * 0.3], s.get("neck_c", furc), ring=28)
    fur(piv(neck, neck0), ff, s.get("blots"))
    half = (hw * 0.5, hd * 0.5, hh * 0.5)
    head_blots = list(s.get("head_blots", []))
    for m in s.get("face_marks", []):  # (placed on the head itself: a mask round the eyes, a pale cheek, a red face)
        for sgn in ((-1, 1) if m.get("mirror", True) else (1,)):
            d = m["dir"]
            p = on(head, half, (sgn * d[0], d[1], d[2]))
            r = m["r"]
            head_blots.append([p.x, p.y, p.z, r[0] * u, r[1] * u, r[2] * u, *m["c"]])
    hd_o = blob("AnimHead__head", (hw, hd, hh), tuple(head), s.get("face", furc), n=float(s.get("hn", 2.3)))
    fur(hd_o, ff, head_blots)
    if s.get("blaze"):  # (a goat's pale face stripe, a fox's white cheeks)
        fur(blob("AnimHead__blaze", (hw * s["blaze"][0], hd * 0.3, hh * s["blaze"][1]), tuple(on(head, half, (0, -1, s["blaze"][2])) + Vector((0, hd * 0.1, 0))),
                 s["blaze_c"], n=2.2), ff)
    # muzzle
    mw, md, mh = s.get("mw", 0.0) * u, s.get("md", 0.0) * u, s.get("mh", 0.0) * u
    front = on(head, half, (0, -1.0, -0.35))
    if mw > 0:
        mz = front + Vector((0, -md * 0.18, -mh * 0.12))
        mo = blob("AnimHead__muzzle", (mw, md, mh), tuple(mz), s.get("muzzle_c", s.get("face", furc)), n=float(s.get("mn", 2.4)))
        fur(mo, ff * 1.2)
        mhalf = (mw * 0.5, md * 0.5, mh * 0.5)
        nose_kind = s.get("nose", "nostrils")
        if nose_kind == "nostrils":  # (a cow's, a pig's: two dark ovals on the front)
            for sgn in (-1, 1):
                p = on(mz, mhalf, (sgn * 0.42, -1.0, 0.28)) + Vector((0, md * 0.06, 0))
                ball(f"AnimHead__nostril{sgn}", mw * 0.085, tuple(p), s.get("nostril_c", rgb(120, 60, 64)), sc=(0.75, 0.5, 1.15))
            smile("AnimHead__smile", tuple(on(mz, mhalf, (0, -1.0, -0.45)) + Vector((0, md * 0.05, 0))), mw * 0.32, mh * 0.08, s.get("smile_c", rgb(120, 60, 64)))
        else:  # (a dog's, a sheep's, a goat's: a small dark nose at the top, a Y line, a smile)
            tipn = on(mz, mhalf, (0, -1.0, 0.35))
            ball("AnimHead__nose", mw * 0.17, tuple(tipn + Vector((0, md * 0.05, 0))), s.get("nose_c", rgb(56, 38, 34)), sc=(1.25, 0.8, 0.85))
            low = on(mz, mhalf, (0, -1.0, -0.2)) + Vector((0, md * 0.04, 0))
            tube("AnimHead__philtrum", [tuple(tipn + Vector((0, md * 0.02, -mw * 0.12))), tuple(low)], [mw * 0.016, mw * 0.016], s.get("nose_c", rgb(56, 38, 34)), ring=6)
            smile("AnimHead__smile", tuple(low), mw * 0.42, mh * 0.1, s.get("nose_c", rgb(56, 38, 34)), r=mw * 0.016)
    if s.get("snout"):  # (a pig's: a flat round disc on its front)
        sw = s["snout"] * u
        sp = on(head, half, (0, -1.0, -0.12))
        tube("AnimHead__snout", [tuple(sp + Vector((0, sw * 0.15, 0))), tuple(sp + Vector((0, -sw * 0.38, 0)))], [sw * 0.5, sw * 0.52], s.get("snout_c", s.get("face", furc)), ring=40, flat=1.0)
        for sgn in (-1, 1):
            ball(f"AnimHead__nostril{sgn}", sw * 0.12, (sgn * sw * 0.18, sp.y - sw * 0.42, sp.z), rgb(170, 90, 96), sc=(0.8, 0.4, 1.2))
        smile("AnimHead__smile", tuple(on(head, half, (0, -1.0, -0.5)) + Vector((0, hd * 0.04, 0))), sw * 0.5, sw * 0.08, rgb(150, 80, 84), r=sw * 0.025)
    eyes("AnimHead", head, half, float(s.get("eye", 0.05)) * u, side=float(s.get("eye_side", 0.3)), up=float(s.get("eye_up", 0.12)),
         colour=s.get("eye_c", rgb(22, 16, 14)), white=bool(s.get("eye_white", False)))
    if s.get("cheeks"):
        for sgn in (-1, 1):
            ball(f"AnimHead__cheek{sgn}", u * 0.035, tuple(on(head, half, (sgn * 0.55, -1.0, -0.15)) + Vector((0, u * 0.012, 0))), s["cheeks"], sc=(1.0, 0.4, 0.7))
    # ears
    ears = s.get("ears")
    if ears:
        el, ew, et = ears["l"] * u, ears["w"] * u, ears.get("t", 0.05) * u
        for sgn in (-1, 1):
            base = on(head, half, (sgn * 1.0, ears.get("fwd", 0.1), ears.get("up", 0.45))) - Vector((sgn * et * 0.6, 0, 0))
            ear(f"AnimHead__ear{sgn}", tuple(base), sgn, el, ew, et, s.get("ear_c", s.get("face", furc)), inner=ears.get("inner"),
                droop=ears.get("droop", 0.0), up=ears.get("upa", 0.0), fwd=ears.get("fwda", 0.0))
    # horns
    horns = s.get("horns")
    if horns == "cow":
        for sgn in (-1, 1):
            b = on(head, half, (sgn * 0.45, 0.1, 1.0)) - Vector((0, 0, u * 0.01))
            tube(f"AnimHead__horn{sgn}", [tuple(b), tuple(b + Vector((sgn * u * 0.035, 0, u * 0.06))), tuple(b + Vector((sgn * u * 0.03, u * 0.01, u * 0.1)))],
                 [u * 0.03, u * 0.026, u * 0.012], s.get("horn_c", rgb(226, 196, 150)), ring=20)
    elif horns == "goat":
        for sgn in (-1, 1):
            b = on(head, half, (sgn * 0.35, 0.15, 1.0)) - Vector((0, 0, u * 0.01))
            pts = [b + Vector((sgn * u * 0.01 * a, u * 0.09 * math.sin(a * 1.1), u * 0.12 * math.sin(a * 1.6) - u * 0.02 * a * a)) for a in (0.0, 0.4, 0.8, 1.2, 1.5)]
            tube(f"AnimHead__horn{sgn}", [tuple(p) for p in pts], [u * 0.032, u * 0.028, u * 0.022, u * 0.016, u * 0.008], s.get("horn_c", rgb(110, 96, 84)), ring=20)
    elif horns == "nubs":  # (a serow's short black spikes)
        for sgn in (-1, 1):
            b = on(head, half, (sgn * 0.32, 0.2, 1.0))
            tube(f"AnimHead__horn{sgn}", [tuple(b), tuple(b + Vector((0, u * 0.03, u * 0.08)))], [u * 0.018, u * 0.005], rgb(36, 32, 30), ring=14)
    elif horns == "antler":
        for sgn in (-1, 1):
            b = on(head, half, (sgn * 0.35, 0.2, 1.0))
            top = b + Vector((sgn * u * 0.08, u * 0.05, u * 0.2))
            ac = rgb(176, 148, 110)
            tube(f"AnimHead__antler{sgn}", [tuple(b), tuple(b.lerp(top, 0.5) + Vector((0, 0, u * 0.01))), tuple(top)], [u * 0.016, u * 0.013, u * 0.007], ac, ring=12)
            for t in (0.45, 0.75):
                b0 = b.lerp(top, t)
                tube(f"AnimHead__tine{sgn}{t}", [tuple(b0), tuple(b0 + Vector((sgn * u * 0.01, -u * 0.04, u * 0.05)))], [u * 0.01, u * 0.004], ac, ring=10)
    if s.get("tuft"):  # (a sheep's wool cap, a goat's forelock)
        rnd = random.Random(31)
        top = on(head, half, (0, 0.05, 1.0))
        for k_ in range(14):
            a = rnd.uniform(0, math.tau)
            rr = rnd.uniform(0.0, hw * 0.28)
            fur(ball(f"AnimHead__tuft{k_}", u * rnd.uniform(0.05, 0.075), (math.cos(a) * rr, top.y + math.sin(a) * rr * 0.7 - hd * 0.05, top.z - u * 0.015 + rnd.uniform(0, u * 0.02)),
                     s["tuft"], bump=0.08, seed=k_), ff)
    if s.get("beard"):
        b0 = on(head, half, (0, -0.7, -1.0))
        tube("AnimHead__beard", [tuple(b0), tuple(b0 + Vector((0, u * 0.01, -u * 0.07)))], [u * 0.025, u * 0.008], s["beard"], ring=14)
    # tail
    tail = s.get("tail", "short")
    root = Vector((0, bl * 0.5 - u * 0.01, bz + bh * 0.22))
    tc = s.get("tail_c", furc)
    if tail == "rope":  # (a cow's: a thin tail curving up then down, a dark tuft)
        pts = [root, root + Vector((0, u * 0.08, u * 0.05)), root + Vector((0, u * 0.12, -u * 0.02)), root + Vector((0, u * 0.13, -u * 0.14))]
        piv(tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.02, u * 0.018, u * 0.016, u * 0.014], tc, ring=14), root)
        fur(blob("AnimTail__tuft", (u * 0.07, u * 0.06, u * 0.1), tuple(pts[-1] + Vector((0, 0, -u * 0.03))), s.get("tuft_c", rgb(30, 28, 28)), n=2.0), ff)
    elif tail == "curly":  # (a pig's: a little corkscrew)
        pts = [root + Vector((u * 0.02 * math.sin(a * 2.2), u * 0.03 + a * u * 0.012, u * 0.02 * math.cos(a * 2.2))) for a in [i * 0.4 for i in range(10)]]
        piv(tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.012] * len(pts), tc, ring=12), root)
    elif tail == "tuft":  # (a goat's, a rabbit's: a short up-turned tuft)
        fur(piv(blob("AnimTail__tail", (u * 0.06, u * 0.07, u * 0.11), tuple(root + Vector((0, u * 0.03, u * 0.04))), tc, n=2.0, tilt=-0.5), root), ff)
    elif tail == "bushy":  # (a fox's, a squirrel's, a tanuki's: big and soft, its tip pale)
        lift = float(s.get("tail_up", 0.15))
        pts = [root, root + Vector((0, u * 0.12, u * (0.02 + lift * 0.4))), root + Vector((0, u * 0.24, u * (0.03 + lift))), root + Vector((0, u * 0.3, u * (0.02 + lift * 1.6)))]
        o = tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.05, u * 0.1, u * 0.1, u * 0.04], tc, ring=28)
        fur(piv(o, root), ff, [[pts[-1].x, pts[-1].y, pts[-1].z, u * 0.09, u * 0.09, u * 0.09, *s["tail_tip"]]] if s.get("tail_tip") else None)
    elif tail == "curl":  # (a shiba's: up from the rump and curled forward over its back)
        pts = [root, root + Vector((0, u * 0.05, u * 0.1)), root + Vector((0, u * 0.01, u * 0.19)), root + Vector((0, -u * 0.07, u * 0.17)),
               root + Vector((0, -u * 0.09, u * 0.1))]
        fur(piv(tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.05, u * 0.06, u * 0.06, u * 0.05, u * 0.03], tc, ring=28), root), ff,
            [[pts[2].x, pts[2].y, pts[2].z + u * 0.02, u * 0.05, u * 0.08, u * 0.03, *s["tail_tip"]]] if s.get("tail_tip") else None)
    elif tail == "long":  # (a cat's: thin, long, curving up at its end)
        pts = [root, root + Vector((0, u * 0.12, -u * 0.03)), root + Vector((0, u * 0.26, u * 0.05)), root + Vector((0, u * 0.3, u * 0.25)), root + Vector((0, u * 0.24, u * 0.36))]
        fur(piv(tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.04, u * 0.04, u * 0.038, u * 0.035, u * 0.03], tc, ring=24), root), ff, s.get("tail_blots"))
    elif tail == "squirrel":  # (a squirrel's: huge and soft, up along its back, its tip curled over)
        pts = [root, root + Vector((0, u * 0.18, u * 0.12)), root + Vector((0, u * 0.2, u * 0.45)), root + Vector((0, u * 0.08, u * 0.7)), root + Vector((0, -u * 0.06, u * 0.66))]
        tail_o = tube("AnimTail__tail", [tuple(p) for p in pts], [u * 0.07, u * 0.14, u * 0.16, u * 0.13, u * 0.07], tc, ring=32)
        fur(piv(tail_o, root), ff)
        rnd = random.Random(15)
        for k_ in range(26):  # (its fluff: soft tufts all along it)
            t = rnd.uniform(0.08, 0.98)
            i = min(len(pts) - 2, int(t * (len(pts) - 1)))
            p = pts[i].lerp(pts[i + 1], t * (len(pts) - 1) - i)
            a = rnd.uniform(0, math.tau)
            r = u * (0.07 + 0.05 * math.sin(t * math.pi))
            fur(ball(f"AnimTail__fluff{k_}", u * rnd.uniform(0.06, 0.085), tuple(p + Vector((math.cos(a) * r, math.sin(a) * r * 0.6, math.sin(a) * r * 0.6))),
                     tc, bump=0.08, seed=k_), ff)
    else:  # short
        fur(piv(blob("AnimTail__tail", (u * 0.05, u * 0.07, u * 0.07), tuple(root + Vector((0, u * 0.03, 0))), tc, n=2.0), root), ff)
    if s.get("wool"):  # (a sheep's fleece: many soft round puffs over the whole body)
        rnd = random.Random(7)
        for k_ in range(int(s.get("puffs", 90))):
            a = rnd.uniform(-0.6, math.pi + 0.6)
            y = rnd.uniform(-bl * 0.47, bl * 0.47)
            p = on(bodyc, (bw * 0.5, bl * 0.5, bh * 0.5), (math.cos(a), y / (bl * 0.5) * 1.4, math.sin(a)))
            r = u * rnd.uniform(0.1, 0.135)
            c = s["wool"]
            fur(ball(f"Wool{k_}", r, tuple(p), rgb(int(c[0] * 255 * rnd.uniform(0.97, 1.01)), int(c[1] * 255 * rnd.uniform(0.97, 1.01)), int(c[2] * 255 * rnd.uniform(0.97, 1.0))),
                     bump=0.05, seed=k_), ff * 1.4)


# --- birds ------------------------------------------------------------------------------------------------------------

def cute_bird(s):
    """A plump bird: an egg body, a round head (a hen's joined into its body, a duck's on a neck with a collar), big
    eyes, a beak or bill, wings folded at the sides as soft feather lobes (each its own moving part), a tail of rounded
    feathers, short legs with toes (a duck's webbed)."""
    ir._plant_start(int(s.get("seed", 1)))
    u = s["u"]
    bl, bh, bw = s["bl"] * u, s["bh"] * u, s["bw"] * u
    lh = s["lh"] * u
    bz = lh + bh * 0.5
    ff = 260.0 / max(0.3, u)
    body = blob("Body", (bw, bl, bh), (0, 0, bz), s["body"], n=2.0, tilt=float(s.get("body_tilt", 0.0)))
    fur(body, ff, s.get("blots"), kind="feather" if s.get("feathered") else "fur")
    if s.get("breast"):
        fur(blob("Breast", (bw * 0.86, bl * 0.42, bh * 0.75), (0, -bl * 0.28, bz + bh * 0.04), s["breast"], n=2.0), ff)
    # legs
    for nm, sgn in (("L", -1), ("R", 1)):
        hip = Vector((sgn * bw * 0.18, bl * 0.02, lh + bh * 0.12))
        foot = Vector((sgn * bw * 0.18, -u * 0.01, 0.006))
        piv(tube(f"AnimLeg{nm}__leg", [tuple(hip), tuple(hip.lerp(foot, 0.5)), tuple(foot)], [u * 0.03, u * 0.024, u * 0.022], s["leg"], ring=16), hip)
        if s.get("webbed"):
            blob(f"AnimLeg{nm}__web", (u * 0.11, u * 0.12, u * 0.02), (foot.x, foot.y - u * 0.05, 0.01), s["leg"], n=2.0)
        for t in (-0.6, 0.0, 0.6):
            tube(f"AnimLeg{nm}__toe{t}", [tuple(foot), tuple(foot + Vector((t * u * 0.05, -u * 0.08, 0)))], [u * 0.016, u * 0.011], s["leg"], ring=10)
        tube(f"AnimLeg{nm}__toeb", [tuple(foot), tuple(foot + Vector((0, u * 0.035, 0)))], [u * 0.013, u * 0.009], s["leg"], ring=10)
    # wings: a folded wing on each side, its long feathers as rounded lobes towards the back
    for nm, sgn in (("L", -1), ("R", 1)):
        sh = Vector((sgn * bw * 0.42, -bl * 0.12, bz + bh * 0.2))
        w = blob(f"AnimWing{nm}__wing", (bw * 0.22, bl * 0.62, bh * 0.55), tuple(sh + Vector((sgn * bw * 0.02, bl * 0.2, -bh * 0.12))), s.get("wing", s["body"]), n=2.0, tilt=0.15)
        fur(piv(w, sh), ff, s.get("wing_blots"), kind="feather")
        for f in range(int(s.get("wing_lobes", 0))):
            fc = s.get("wing_tip", s.get("wing", s["body"]))
            fur(blob(f"AnimWing{nm}__lobe{f}", (bw * 0.1, bl * 0.2, bh * 0.16), tuple(sh + Vector((sgn * bw * 0.06, bl * (0.32 + f * 0.07), -bh * (0.05 + f * 0.07)))), fc, n=2.0, tilt=0.4), ff,
                kind="feather")
    # head
    hr = s["hr"] * u
    head = Vector((0, -bl * 0.5 + s.get("hy", 0.1) * u, u - hr))
    neck0 = Vector((0, -bl * 0.3, bz + bh * 0.25))
    hc = s.get("head_c", s["body"])
    if not s.get("no_neck"):
        fur(piv(tube("AnimHead__neck", [tuple(neck0), tuple(neck0.lerp(head, 0.5)), tuple(head)], [bw * 0.3, hr * 0.78, hr * 0.7], s.get("neck_c", hc), ring=28), neck0), ff,
            s.get("neck_blots"))
    half = (hr * float(s.get("hsx", 0.95)), hr, hr * float(s.get("hsz", 1.0)))
    hob = blob("AnimHead__head", (half[0] * 2, half[1] * 2, half[2] * 2), tuple(head), hc, n=2.0)
    fur(piv(hob, neck0) if s.get("no_neck") else hob, ff)  # (a hen's head grows from her body: no neck seen)
    if s.get("collar"):  # (a mallard's white ring)
        cz = neck0.lerp(head, 0.55)
        tube("AnimHead__collar", [tuple(cz + Vector((0, 0.003, -u * 0.012))), tuple(cz + Vector((0, 0, u * 0.012)))], [hr * 0.68, hr * 0.66], s["collar"], ring=36)
    eyes("AnimHead", head, half, hr * float(s.get("eye", 0.2)), side=float(s.get("eye_side", 0.5)), up=0.25)
    if s.get("bill"):  # (a duck's flat bill, a little upturned)
        bp = on(head, half, (0, -1.0, -0.15))
        blob("AnimHead__bill", (hr * 0.95, hr * 1.1, hr * 0.32), tuple(bp + Vector((0, -hr * 0.42, -hr * 0.05))), s["beak"], n=2.2, tilt=0.12)
        blob("AnimHead__billtip", (hr * 0.3, hr * 0.12, hr * 0.12), tuple(bp + Vector((0, -hr * 0.96, hr * 0.02))), rgb(60, 50, 40), n=2.0)
    else:  # (a hen's short pointed beak, straight out)
        bp = on(head, half, (0, -1.0, -0.12))
        tube("AnimHead__beak", [tuple(bp + Vector((0, hr * 0.12, 0))), tuple(bp + Vector((0, -hr * 0.14, -hr * 0.02))), tuple(bp + Vector((0, -hr * 0.34, -hr * 0.07)))],
             [hr * 0.2, hr * 0.13, hr * 0.02], s["beak"], ring=20, flat=0.85)
    if s.get("comb"):
        for c in range(3):
            p = on(head, half, (0, -0.3 + c * 0.38, 1.0))
            ball(f"AnimHead__comb{c}", hr * (0.26 + 0.06 * (c == 1)), tuple(p + Vector((0, 0, hr * 0.1))), s["comb"], sc=(0.55, 0.9, 1.15))
        for sgn in (-1, 1):  # (the wattles: two soft red drops under the beak)
            wp = on(head, half, (sgn * 0.1, -1.0, -0.55))
            ball(f"AnimHead__wattle{sgn}", hr * 0.16, tuple(wp + Vector((0, hr * 0.02, -hr * 0.1))), s["comb"], sc=(0.7, 0.6, 1.25))
    # tail
    root = Vector((0, bl * 0.42, bz + bh * 0.1))
    tc = s.get("tail_c", s["body"])
    if s.get("tail") == "fan":  # (a hen's: rounded feathers fanned up and back)
        for f in range(int(s.get("tail_n", 5))):
            a = -0.75 + f * (1.5 / max(1, int(s.get("tail_n", 5)) - 1))
            tip = root + Vector((math.sin(a) * u * 0.1, u * 0.12 - abs(math.sin(a)) * u * 0.03, u * 0.26 * math.cos(a * 0.7)))
            fur(piv(blob(f"AnimTail__f{f}", (u * 0.085, u * 0.09, u * 0.26), tuple(root.lerp(tip, 0.55)), tc, n=2.0, tilt=-0.5 - abs(a) * 0.2), root), ff, kind="feather")
    else:  # (a duck's: short, pointed and turned up)
        fur(piv(blob("AnimTail__tail", (bw * 0.36, u * 0.14, u * 0.08), tuple(root + Vector((0, u * 0.05, u * 0.06))), tc, n=2.0, tilt=-0.6), root), ff, kind="feather")
        if s.get("curl"):
            tube("AnimTail__curl", [tuple(root + Vector((0, u * 0.08, u * 0.1))), tuple(root + Vector((0, u * 0.06, u * 0.15))), tuple(root + Vector((0, u * 0.03, u * 0.15)))],
                 [u * 0.01, u * 0.009, u * 0.006], s["curl"], ring=10)


# --- the farm's animals ----------------------------------------------------------------------------------------------

WHITE = rgb(246, 243, 236)
CREAM = rgb(240, 226, 200)
PINK = rgb(240, 166, 162)
INNER_PINK = rgb(236, 158, 160)
HOOF = rgb(40, 34, 32)


def a02_cow():
    """The reference's cow: white with clean black patches (one over the right eye and ear), a big pink muzzle with
    nostrils and a smile, cream horns, pink-lined ears out to the sides, a rope tail with a black tuft, a pink udder,
    black hooves."""
    blk = (0.06, 0.055, 0.05)
    u = 1.25
    cute_quad(dict(seed=2, u=u, bl=1.08, bh=0.52, bw=0.58, lh=0.22, lr=0.092, fur=WHITE, hoof=HOOF, hoof_h=0.065,
                   blots=[[0.28, -0.12, 0.72, 0.2, 0.24, 0.2, *blk], [-0.29, 0.22, 0.66, 0.17, 0.22, 0.17, *blk],
                          [0.0, 0.5, 0.86, 0.25, 0.18, 0.13, *blk], [-0.2, -0.38, 0.9, 0.15, 0.17, 0.12, *blk],
                          [0.3, 0.42, 0.55, 0.14, 0.12, 0.14, *blk]],
                   head_blots=[[0.12, -0.95, 1.08, 0.16, 0.16, 0.13, *blk]],
                   hw=0.5, hd=0.44, hh=0.46, hy=0.04, hz=0.0, face=WHITE,
                   mw=0.42, md=0.24, mh=0.27, muzzle_c=PINK, nose="nostrils", nostril_c=rgb(150, 76, 82), smile_c=rgb(150, 76, 82),
                   eye=0.06, eye_side=0.32, eye_up=0.18,
                   ears=dict(l=0.17, w=0.12, t=0.05, up=0.3, fwd=0.15, droop=0.15, inner=INNER_PINK), ear_c=WHITE,
                   horns="cow", tail="rope", tuft_c=rgb(22, 20, 20), udder=PINK, ff=200))
    finish("a02_cow")


def a08_sheep():
    """The reference's sheep: a cloud of cream wool, a soft tan face with big eyes and a little smile, a wool cap, tan
    ears out to the sides, tan legs with brown hooves."""
    tan = rgb(226, 196, 156)
    cute_quad(dict(seed=8, u=0.9, bl=0.92, bh=0.56, bw=0.62, lh=0.2, lr=0.068, fur=rgb(244, 238, 222), wool=rgb(246, 240, 224), puffs=58,
                   leg=tan, hoof=rgb(110, 80, 60), hoof_h=0.06,
                   hw=0.44, hd=0.38, hh=0.42, hy=0.0, hz=0.05, face=tan, neck_c=rgb(244, 238, 222),
                   mw=0.26, md=0.14, mh=0.16, muzzle_c=rgb(236, 210, 172), nose="dog", nose_c=rgb(96, 62, 50),
                   eye=0.048, eye_side=0.3, eye_up=0.16,
                   ears=dict(l=0.16, w=0.11, t=0.045, up=0.25, fwd=0.1, droop=0.25, inner=rgb(232, 176, 160)), ear_c=tan,
                   tuft=rgb(246, 240, 224), tail="short", tail_c=rgb(246, 240, 224), ff=200))
    finish("a08_sheep")


def a07_goat():
    """The reference's goat: tan with a cream blaze down its face and a cream chest, curved dark horns swept back, big
    ears out to the sides, a little beard, cream socks above dark hooves, a short cream tail turned up."""
    tan = rgb(214, 168, 112)
    cream = rgb(244, 226, 190)
    cute_quad(dict(seed=7, u=1.0, bl=0.68, bh=0.4, bw=0.4, lh=0.33, lr=0.058, fur=tan, hoof=rgb(60, 52, 48), hoof_h=0.06,
                   leg_blots=[[x, y, 0.13, 0.1, 0.1, 0.09, *(0.95, 0.88, 0.75)] for x in (-0.17, 0.17) for y in (-0.33, 0.33)],
                   chest=cream, hw=0.4, hd=0.36, hh=0.38, hy=0.06, hz=0.06, face=tan, blaze=(0.32, 0.9, 0.3), blaze_c=cream,
                   mw=0.22, md=0.14, mh=0.15, muzzle_c=cream, nose="dog", nose_c=rgb(80, 56, 48),
                   eye=0.05, eye_side=0.33, eye_up=0.14, eye_c=rgb(70, 40, 24), eye_white=False,
                   ears=dict(l=0.2, w=0.12, t=0.04, up=0.25, fwd=0.1, droop=-0.1, upa=0.05, inner=rgb(240, 196, 170)), ear_c=tan,
                   horns="goat", horn_c=rgb(104, 92, 82), beard=cream, tail="tuft", tail_c=cream, ff=220))
    finish("a07_goat")


def a01_chicken():
    """The reference's hen: a round golden-orange body, a red comb and wattles, an orange beak, big dark eyes, soft
    wing lobes and a fan of rounded tail feathers, orange legs and toes."""
    gold = rgb(236, 160, 62)
    cute_bird(dict(seed=1, u=0.42, bl=0.66, bh=0.66, bw=0.56, lh=0.1, body=gold, breast=rgb(242, 172, 76), wing=rgb(226, 146, 52),
                   wing_tip=rgb(214, 132, 46), head_c=gold, hr=0.2, hy=0.2, comb=rgb(222, 52, 40), beak=rgb(240, 160, 50),
                   leg=rgb(240, 150, 50), tail="fan", tail_n=5, tail_c=rgb(224, 144, 52), eye=0.2, feathered=True, no_neck=True))
    finish("a01_chicken")


def a05_duck():
    """The reference's mallard: a glossy green head, a yellow bill, a white collar, a chestnut breast, a pale body, a
    dark wing patch with a white edge, a white tail with a black curl, orange webbed feet."""
    cute_bird(dict(seed=5, u=0.4, bl=0.82, bh=0.52, bw=0.52, lh=0.1, body=rgb(236, 232, 224), breast=rgb(120, 70, 46),
                   wing=rgb(214, 206, 196), wing_tip=rgb(58, 52, 50),
                   wing_blots=[[0.0, 0.1, 0.22, 0.2, 0.12, 0.05, 0.25, 0.32, 0.6]],
                   head_c=rgb(40, 112, 64), neck_c=rgb(40, 112, 64), hr=0.15, hy=0.12, hsz=1.05, collar=rgb(248, 248, 244),
                   bill=True, beak=rgb(240, 170, 50), leg=rgb(246, 140, 50), webbed=True, tail="duck", tail_c=rgb(246, 244, 240),
                   curl=rgb(30, 30, 30), eye=0.18, eye_side=0.55))
    finish("a05_duck")


def a06_heron():
    """A heron, chunky: a grey body, a long neck with a white face, a dark crest, a long yellow beak, long legs."""
    cute_bird(dict(seed=6, u=0.95, bl=0.45, bh=0.3, bw=0.3, lh=0.42, body=rgb(170, 178, 188), wing=rgb(150, 158, 170), wing_tip=rgb(90, 96, 108),
                   head_c=rgb(240, 242, 244), neck_c=rgb(226, 230, 234), hr=0.08, hy=0.02, beak=rgb(230, 190, 80), leg=rgb(110, 96, 70),
                   tail="duck", tail_c=rgb(150, 158, 170), eye=0.2))
    head = None  # (the long beak and crest: added on top of the bird)
    hr = 0.08 * 0.95
    hp = Vector((0, -0.45 * 0.95 * 0.5 + 0.02 * 0.95, 0.95 - hr))
    tube("AnimHead__longbeak", [tuple(hp + Vector((0, -hr * 0.7, -hr * 0.1))), tuple(hp + Vector((0, -hr * 3.0, -hr * 0.35)))], [hr * 0.28, hr * 0.03], rgb(230, 190, 80), ring=16)
    tube("AnimHead__crest", [tuple(hp + Vector((0, hr * 0.3, hr * 0.6))), tuple(hp + Vector((0, hr * 2.0, hr * 0.3)))], [hr * 0.12, hr * 0.02], rgb(40, 40, 46), ring=10)
    finish("a06_heron")


def a03_shiba():
    """A shiba: russet with a cream face mask, chest and belly, pointed ears lined cream, a curled tail, cream socks."""
    rus = rgb(214, 134, 66)
    cream = (0.97, 0.92, 0.82)
    cute_quad(dict(seed=3, u=0.5, bl=0.85, bh=0.42, bw=0.42, lh=0.3, lr=0.055, fur=rus, belly=rgb(246, 234, 210), chest=rgb(246, 234, 210),
                   leg_blots=[[x, y, 0.05, 0.08, 0.08, 0.07, *cream] for x in (-0.07, 0.07) for y in (-0.15, 0.15)],
                   hw=0.46, hd=0.42, hh=0.42, hy=0.04, hz=0.0, face=rus,
                   head_blots=[[0.0, -0.4, 0.3, 0.16, 0.12, 0.08, *cream]],
                   mw=0.24, md=0.16, mh=0.15, muzzle_c=rgb(246, 234, 210), nose="dog", nose_c=rgb(40, 30, 28),
                   eye=0.046, eye_side=0.3, eye_up=0.18, cheeks=rgb(246, 200, 180),
                   ears=dict(l=0.15, w=0.13, t=0.04, up=0.6, fwd=0.05, upa=1.1, inner=rgb(246, 226, 200)), ear_c=rus,
                   tail="curl", tail_c=rus, ff=240))
    finish("a03_shiba")


def a04_cat():
    """A calico cat: white with orange and black patches, pointed ears lined pink, a long tail, a pink nose."""
    org = (0.86, 0.5, 0.22)
    blk = (0.16, 0.13, 0.12)
    cute_quad(dict(seed=4, u=0.34, bl=0.9, bh=0.42, bw=0.4, lh=0.26, lr=0.06, fur=rgb(248, 244, 236),
                   blots=[[0.08, 0.08, 0.18, 0.08, 0.1, 0.08, *org], [-0.08, -0.05, 0.2, 0.07, 0.08, 0.07, *blk]],
                   hw=0.5, hd=0.44, hh=0.46, hy=0.02, hz=0.0, face=rgb(248, 244, 236),
                   head_blots=[[0.08, -0.36, 0.3, 0.07, 0.07, 0.06, *org], [-0.08, -0.32, 0.31, 0.06, 0.06, 0.05, *blk]],
                   mw=0.22, md=0.12, mh=0.13, muzzle_c=rgb(250, 246, 240), nose="dog", nose_c=rgb(220, 130, 130),
                   eye=0.05, eye_side=0.3, eye_up=0.15, cheeks=rgb(246, 200, 196),
                   ears=dict(l=0.16, w=0.15, t=0.035, up=0.7, fwd=0.0, upa=1.15, inner=INNER_PINK), ear_c=rgb(248, 244, 236),
                   tail="long", tail_c=rgb(246, 240, 230), tail_blots=None, ff=260))
    finish("a04_cat")


def a09_rabbit():
    """A rabbit: soft cream-white, long ears lined pink, a pink nose, a round tuft of a tail, little feet."""
    cute_quad(dict(seed=9, u=0.36, bl=0.85, bh=0.58, bw=0.58, lh=0.1, lr=0.06, sit=True, lfront=1.2, fur=rgb(246, 242, 234), belly=rgb(250, 248, 244),
                   hw=0.5, hd=0.46, hh=0.46, hy=-0.05, hz=0.18, face=rgb(246, 242, 234),
                   mw=0.22, md=0.12, mh=0.14, muzzle_c=rgb(250, 248, 244), nose="dog", nose_c=rgb(226, 140, 146),
                   eye=0.05, eye_side=0.32, eye_up=0.12, cheeks=rgb(246, 200, 200),
                   ears=dict(l=0.42, w=0.13, t=0.04, up=0.9, fwd=0.2, upa=1.3, inner=INNER_PINK), ear_c=rgb(246, 242, 234),
                   tail="tuft", tail_c=rgb(252, 250, 248), ff=260))
    finish("a09_rabbit")


# --- the wild ones ------------------------------------------------------------------------------------------------------

def hare_a():
    cute_quad(dict(seed=10, u=0.3, bl=0.95, bh=0.58, bw=0.52, lh=0.1, lr=0.055, sit=True, lfront=1.2, fur=rgb(156, 124, 90), belly=rgb(222, 206, 180),
                   hw=0.48, hd=0.46, hh=0.44, hy=-0.05, hz=0.2, face=rgb(156, 124, 90),
                   mw=0.22, md=0.12, mh=0.14, muzzle_c=rgb(226, 210, 186), nose="dog", nose_c=rgb(150, 96, 96), eye=0.05,
                   ears=dict(l=0.5, w=0.12, t=0.035, up=0.9, fwd=0.25, upa=1.25, inner=rgb(222, 180, 160)), ear_c=rgb(156, 124, 90),
                   tail="tuft", tail_c=rgb(246, 242, 236), ff=260))
    finish("hare_a")


def white_hare_a():
    cute_quad(dict(seed=18, u=0.31, bl=0.95, bh=0.58, bw=0.52, lh=0.1, lr=0.055, sit=True, lfront=1.2, fur=rgb(250, 250, 248), belly=rgb(252, 252, 250),
                   hw=0.48, hd=0.46, hh=0.44, hy=-0.05, hz=0.2, face=rgb(250, 250, 248),
                   mw=0.22, md=0.12, mh=0.14, muzzle_c=rgb(252, 252, 250), nose="dog", nose_c=rgb(220, 150, 150), eye=0.05, cheeks=rgb(246, 210, 210),
                   ears=dict(l=0.5, w=0.12, t=0.035, up=0.9, fwd=0.25, upa=1.25, inner=INNER_PINK), ear_c=rgb(250, 250, 248),
                   tail="tuft", tail_c=rgb(252, 252, 252), ff=260))
    finish("white_hare_a")


def serow_a():
    cute_quad(dict(seed=11, u=0.85, bl=0.9, bh=0.45, bw=0.42, lh=0.34, lr=0.055, fur=rgb(86, 78, 70), belly=rgb(126, 116, 104),
                   leg=rgb(66, 60, 54), hoof=rgb(30, 28, 26), hoof_h=0.05,
                   hw=0.38, hd=0.38, hh=0.38, hy=0.06, hz=0.04, face=rgb(78, 70, 64),
                   mw=0.24, md=0.15, mh=0.16, muzzle_c=rgb(206, 198, 186), nose="dog", nose_c=rgb(40, 34, 32), eye=0.045,
                   ears=dict(l=0.15, w=0.1, t=0.035, up=0.5, fwd=0.05, upa=0.5, inner=rgb(170, 150, 136)), ear_c=rgb(78, 70, 64),
                   horns="nubs", tail="short", ff=220))
    finish("serow_a")


def tanuki_a():
    mask = (0.17, 0.14, 0.12)
    cute_quad(dict(seed=12, u=0.38, bl=0.95, bh=0.52, bw=0.5, lh=0.2, lr=0.06, fur=rgb(160, 132, 98), belly=rgb(126, 104, 80),
                   leg=rgb(52, 42, 36), hw=0.5, hd=0.44, hh=0.44, hy=0.02, hz=0.02, face=rgb(226, 212, 188),
                   face_marks=[dict(dir=(0.3, -1.0, 0.12), r=(0.085, 0.06, 0.07), c=mask)],
                   mw=0.22, md=0.13, mh=0.13, muzzle_c=rgb(234, 222, 200), nose="dog", nose_c=rgb(36, 30, 28), eye=0.045,
                   ears=dict(l=0.09, w=0.12, t=0.04, up=0.55, fwd=0.05, upa=0.9, inner=rgb(80, 64, 54)), ear_c=rgb(66, 54, 46),
                   tail="bushy", tail_up=0.05, tail_c=rgb(130, 106, 80), tail_tip=(0.2, 0.17, 0.15), ff=240))
    finish("tanuki_a")


def fox_a():
    white = (0.97, 0.95, 0.92)
    blk = (0.16, 0.12, 0.1)
    cute_quad(dict(seed=13, u=0.45, bl=0.95, bh=0.42, bw=0.4, lh=0.3, lr=0.05, fur=rgb(222, 120, 50), belly=rgb(248, 240, 228), chest=rgb(248, 240, 228),
                   leg_blots=[[x, y, 0.06, 0.07, 0.07, 0.09, *blk] for x in (-0.07, 0.07) for y in (-0.16, 0.16)],
                   hw=0.46, hd=0.42, hh=0.4, hy=0.06, hz=0.02, face=rgb(222, 120, 50),
                   head_blots=[[s * 0.06, -0.47, 0.32, 0.07, 0.07, 0.05, *white] for s in (-1, 1)],
                   mw=0.2, md=0.2, mh=0.13, muzzle_c=rgb(248, 240, 228), nose="dog", nose_c=rgb(30, 24, 22), eye=0.044,
                   ears=dict(l=0.18, w=0.14, t=0.035, up=0.7, fwd=0.0, upa=1.15, inner=rgb(60, 40, 32)), ear_c=rgb(222, 120, 50),
                   tail="bushy", tail_up=0.12, tail_c=rgb(222, 120, 50), tail_tip=white, ff=240))
    finish("fox_a")


def deer_a():
    white = (0.97, 0.94, 0.88)
    spots = [[x, y, 0.62, 0.025, 0.025, 0.02, *white] for x, y in ((0.14, -0.2), (-0.14, -0.2), (0.15, 0.0), (-0.15, 0.0), (0.13, 0.2), (-0.13, 0.2), (0.06, -0.1), (-0.06, 0.1))]
    spots = [dict(at=(0.55, y, 0.75), r=(0.022, 0.022, 0.02), c=white) for y in (-0.5, -0.2, 0.1, 0.4)] + \
        [dict(at=(0.3, y, 0.9), r=(0.02, 0.02, 0.018), c=white) for y in (-0.35, 0.0, 0.3)]
    cute_quad(dict(seed=14, u=1.05, bl=0.8, bh=0.36, bw=0.34, lh=0.42, lr=0.04, fur=rgb(170, 112, 66), belly=rgb(240, 226, 204), body_marks=spots,
                   hoof=rgb(40, 34, 30), hoof_h=0.04, hw=0.32, hd=0.36, hh=0.32, hy=0.08, hz=0.04, face=rgb(170, 112, 66),
                   mw=0.18, md=0.16, mh=0.13, muzzle_c=rgb(240, 226, 204), nose="dog", nose_c=rgb(30, 26, 24), eye=0.05,
                   ears=dict(l=0.16, w=0.1, t=0.03, up=0.5, fwd=0.05, upa=0.6, inner=rgb(240, 222, 200)), ear_c=rgb(170, 112, 66),
                   horns="antler", tail="tuft", tail_c=rgb(248, 244, 236), ff=220))
    finish("deer_a")


def squirrel_a():
    cute_quad(dict(seed=15, u=0.18, bl=0.85, bh=0.58, bw=0.52, lh=0.1, lr=0.055, sit=True, lfront=1.2, fur=rgb(170, 108, 64), belly=rgb(240, 228, 206),
                   hw=0.5, hd=0.46, hh=0.46, hy=-0.05, hz=0.15, face=rgb(170, 108, 64),
                   mw=0.22, md=0.12, mh=0.13, muzzle_c=rgb(240, 228, 206), nose="dog", nose_c=rgb(60, 40, 34), eye=0.055,
                   ears=dict(l=0.14, w=0.1, t=0.03, up=0.8, fwd=0.0, upa=1.2, inner=rgb(214, 160, 130)), ear_c=rgb(170, 108, 64),
                   tail="squirrel", tail_c=rgb(178, 116, 70), ff=300))
    finish("squirrel_a")


def macaque_a():
    cute_quad(dict(seed=16, u=0.48, bl=0.8, bh=0.5, bw=0.48, lh=0.24, lr=0.06, fur=rgb(160, 140, 118), belly=rgb(184, 166, 144),
                   hw=0.44, hd=0.4, hh=0.42, hy=0.0, hz=0.05, face=rgb(160, 140, 118),
                   face_marks=[dict(dir=(0.0, -1.0, 0.05), r=(0.15, 0.07, 0.15), c=(0.9, 0.52, 0.48), mirror=False)],
                   mw=0.22, md=0.12, mh=0.16, muzzle_c=rgb(224, 130, 120), nose="dog", nose_c=rgb(150, 72, 66), eye=0.05,
                   ears=dict(l=0.07, w=0.09, t=0.03, up=0.1, fwd=0.0, inner=rgb(220, 140, 126)), ear_c=rgb(214, 140, 126),
                   tail="short", ff=220))
    finish("macaque_a")


def boar_piglet_a():
    """A wild boar piglet (uribou) as the reference's pig: a round body, a big snout disc, ears flopped forward, a
    curly tail, brown with pale stripes along its back."""
    stripes = [dict(at=(x, 0.0, 1.0), r=(0.02, 0.36, 0.05), c=(0.86, 0.74, 0.56), mirror=x > 0) for x in (0.0, 0.25, 0.5)]
    cute_quad(dict(seed=17, u=0.32, bl=1.0, bh=0.6, bw=0.62, lh=0.15, lr=0.075, bn=2.2, fur=rgb(150, 106, 72), body_marks=stripes, leg=rgb(130, 92, 64),
                   hoof=rgb(60, 44, 36), hoof_h=0.05, hw=0.52, hd=0.46, hh=0.48, hy=-0.02, hz=0.04, face=rgb(150, 106, 72),
                   snout=0.24, snout_c=rgb(196, 140, 120), eye=0.06, eye_side=0.32, eye_up=0.2,
                   ears=dict(l=0.12, w=0.12, t=0.035, up=0.75, fwd=0.2, upa=0.6, inner=rgb(196, 140, 120)), ear_c=rgb(130, 92, 64),
                   tail="curly", tail_c=rgb(130, 92, 64), ff=240))
    finish("boar_piglet_a")


# --- bugs ---------------------------------------------------------------------------------------------------------------

def cute_bug(s):
    """A bug, chunky and friendly: a round shiny body, a round head with big eyes, short legs, curled antennae; wings
    as two moving parts from the shoulders (a butterfly's broad and patterned, a dragonfly's long and clear, a beetle's
    shiny cases)."""
    ir._plant_start(int(s.get("seed", 1)))
    L = s["L"]
    kind = s["kind"]
    slim = kind in ("butterfly", "dragonfly")
    z = L * (0.3 if slim else 0.24)
    c = s["c"]
    if slim:  # (a butterfly's, a dragonfly's: a slim fuzzy body)
        pat(blob("Thorax", (L * 0.2, L * 0.26, L * 0.2), (0, -L * 0.08, z), c, n=2.0), "chitin")
        pat(tube("Body", [(0, L * 0.02, z), (0, L * 0.3, z - L * 0.02), (0, L * 0.55, z - L * 0.04)], [L * 0.08, L * 0.07, L * 0.03], s.get("abd", c), ring=18), "chitin")
    else:  # (a beetle's: round and shiny)
        pat(blob("Body", (L * 0.46, L * 0.6, L * 0.34), (0, L * 0.08, z), s.get("abd", c), n=2.0), "chitin")
    head = Vector((0, -L * (0.28 if slim else 0.3), z + L * 0.03))
    half = (L * 0.14, L * 0.13, L * 0.13) if slim else (L * 0.19, L * 0.17, L * 0.17)
    pat(blob("Head", (half[0] * 2, half[1] * 2, half[2] * 2), tuple(head), c, n=2.0), "chitin")
    eyes("Face", head, half, L * 0.07, side=0.45, up=0.2)
    for sgn in (-1, 1):
        b = on(head, half, (sgn * 0.3, -0.3, 1.0))
        pts = [b, b + Vector((sgn * L * 0.06, -L * 0.1, L * 0.18)), b + Vector((sgn * L * 0.14, -L * 0.14, L * 0.26)), b + Vector((sgn * L * 0.18, -L * 0.1, L * 0.24))]
        tube(f"Antenna{sgn}", [tuple(p) for p in pts], [L * 0.014, L * 0.012, L * 0.011, L * 0.01], rgb(40, 34, 30), ring=8)
        ball(f"AntennaTip{sgn}", L * 0.03, tuple(pts[-1]), rgb(40, 34, 30))
        for k_ in range(3):  # (short, bent at the knee, the feet a little out)
            y = -L * 0.1 + k_ * L * 0.12
            tube(f"Leg{sgn}{k_}", [(sgn * L * 0.08, y, z - L * 0.04), (sgn * L * 0.2, y + (k_ - 1) * L * 0.03, z + L * 0.04), (sgn * L * 0.27, y + (k_ - 1) * L * 0.06, 0.004)],
                 [L * 0.02, L * 0.017, L * 0.014], rgb(40, 34, 30), ring=8)
    for nm, sgn in (("L", -1), ("R", 1)):
        sh = Vector((sgn * L * 0.1, -L * 0.1, z + L * 0.16))
        if kind == "butterfly":
            o = blob(f"AnimWing{nm}__fore", (L * 0.85, L * 0.62, L * 0.03), tuple(sh + Vector((sgn * L * 0.42, -L * 0.1, L * 0.14))), s["wing"], n=2.4)
            pat(piv(o, sh), "rays")
            pat(blob(f"AnimWing{nm}__hind", (L * 0.65, L * 0.6, L * 0.03), tuple(sh + Vector((sgn * L * 0.34, L * 0.34, L * 0.04))), s.get("wing2", s["wing"]), n=2.0), "rays")
            ball(f"AnimWing{nm}__eye", L * 0.11, tuple(sh + Vector((sgn * L * 0.55, -L * 0.08, L * 0.15))), s.get("dot", rgb(30, 30, 40)), sc=(1, 1, 0.15))
            ball(f"AnimWing{nm}__edge", L * 0.06, tuple(sh + Vector((sgn * L * 0.8, -L * 0.2, L * 0.13))), rgb(40, 34, 30), sc=(1, 1, 0.15))
        elif kind == "dragonfly":
            for k_, dy in enumerate((-0.05, 0.14)):
                o = blob(f"AnimWing{nm}__w{k_}", (L * 0.9, L * 0.2, L * 0.015), tuple(sh + Vector((sgn * L * 0.46, L * dy, L * 0.04))), rgb(214, 232, 240), n=2.0)
                piv(o, sh)
        else:
            o = blob(f"AnimWing{nm}__case", (L * 0.24, L * 0.62, L * 0.32), tuple(sh + Vector((sgn * L * 0.1, L * 0.24, -L * 0.04))), s.get("case", c), n=2.0)
            pat(piv(o, sh), "chitin")
            if s.get("case_dots"):
                for d in range(3):
                    ball(f"AnimWing{nm}__dot{d}", L * 0.05, tuple(sh + Vector((sgn * L * 0.2, L * (0.1 + d * 0.13), L * 0.1))), s["case_dots"], sc=(0.4, 1.0, 1.0))
    if kind == "dragonfly":
        pat(tube("Tail", [(0, L * 0.5, z - L * 0.04), (0, L * 0.8, z - L * 0.03), (0, L * 1.1, z - L * 0.01)], [L * 0.045, L * 0.035, L * 0.025], s.get("abd", c), ring=16), "chitin")
    if s.get("horn"):
        tube("Horn", [tuple(head + Vector((0, -L * 0.12, L * 0.1))), tuple(head + Vector((0, -L * 0.26, L * 0.3))), tuple(head + Vector((0, -L * 0.2, L * 0.4)))],
             [L * 0.06, L * 0.04, L * 0.02], c, ring=14)
    if s.get("glow"):
        ball("Lamp", L * 0.16, (0, L * 0.36, z - L * 0.02), rgb(230, 255, 120), sc=(1.0, 1.0, 0.9))


def bug_butterfly_a():
    cute_bug(dict(seed=21, kind="butterfly", L=0.06, c=rgb(50, 40, 34), wing=rgb(246, 186, 66), wing2=rgb(236, 160, 56), dot=rgb(50, 50, 80)))
    finish("bug_butterfly_a")


def bug_swallowtail_a():
    cute_bug(dict(seed=22, kind="butterfly", L=0.07, c=rgb(40, 36, 32), wing=rgb(250, 238, 170), wing2=rgb(240, 222, 150), dot=rgb(50, 100, 180)))
    finish("bug_swallowtail_a")


def bug_dragonfly_a():
    cute_bug(dict(seed=23, kind="dragonfly", L=0.06, c=rgb(214, 80, 48), abd=rgb(220, 70, 46)))
    finish("bug_dragonfly_a")


def bug_beetle_a():
    cute_bug(dict(seed=24, kind="beetle", L=0.06, c=rgb(70, 42, 28), case=rgb(96, 56, 32), horn=True))
    finish("bug_beetle_a")


def bug_cricket_a():
    cute_bug(dict(seed=25, kind="beetle", L=0.04, c=rgb(84, 70, 46), case=rgb(110, 92, 58)))
    finish("bug_cricket_a")


def bug_firefly_a():
    cute_bug(dict(seed=26, kind="beetle", L=0.03, c=rgb(46, 40, 36), case=rgb(66, 56, 46), glow=True, case_dots=rgb(220, 90, 60)))
    finish("bug_firefly_a")


ITEMS = {f.__name__: f for f in (a01_chicken, a02_cow, a03_shiba, a04_cat, a05_duck, a06_heron, a07_goat, a08_sheep, a09_rabbit,
                                   hare_a, serow_a, tanuki_a, fox_a, deer_a, squirrel_a, macaque_a, boar_piglet_a, white_hare_a,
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
