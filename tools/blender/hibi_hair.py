"""Hibi Town's hairstyles in 3D (the owner, 6 Dec: "characters can have multiple hairstyles, check HIBI Town").

Ported from Hibi Town's chibi kit (kayba/hibi-town/tools/art_pass_3/paint_characters_chibi.py, read only): its hair
building blocks (cap, lock, fringe, frame, buns, curtain, hanging locks, braids; curls, spikes, flared ends) and its
21 hairstyles with their colours, in its own head coordinates, so every style sits on our head as it does there.
"Ghibli hair: smooth clean masses, a fringe of soft rounded locks, gentle clumps; the hair frames the face."

Used by hibi_body.py: build_all(rig, head_c, head_r, v, U) adds one mesh per style ("Hair_<style>"), each following
the head bone; the game shows the one a character wears.
"""
import math
import random

import bpy
import bmesh
from mathutils import Vector

import market_kit as k

HS = 0.8  # Hibi Town's hair sizes are in "the first head's units" (its HS)
HAIR_TRIANGLES = 2120  # each style's share of a dressed character's 6,000
VOLUME = 1.9   # the hair mass stands this much further off the scalp than in Hibi Town's flat drawings (owner: bigger, in proportion to the head)
LOCK_W = 1.4  # clumps this much wider
LOCK_OUT = 0.3  # and this much further out (pixels)

# Hibi Town's colour per hairstyle (sRGB 0-255)
COLOURS = {
    "afro": (78, 54, 44), "bob": (112, 74, 54), "braid": (96, 64, 46), "bun": (136, 66, 36), "curly_short": (206, 122, 58),
    "high_ponytail": (62, 64, 106), "long": (140, 72, 38), "long_curly": (70, 52, 52), "long_wavy": (210, 120, 62),
    "pigtails": (226, 172, 90), "pixie": (238, 202, 124), "ponytail": (134, 84, 56), "shag": (164, 146, 134),
    "short": (120, 56, 28), "side_swept": (236, 228, 214), "space_buns": (242, 162, 196), "spiky": (196, 88, 46),
    "twin_braids": (242, 212, 150), "undercut": (62, 52, 64), "wavy": (150, 98, 64),
}
COLOURS["half_up"] = (176, 116, 66)  # a trial (6 Dec): flat pointed strand clumps, from the owner's reference picture
STYLES = sorted(COLOURS)
STYLE_TRIANGLES: dict = {}  # a style that needs its own budget


class Head:
    """Hibi Town's head frame: centre and radii in its pixels (own right, up, forward); to_blender maps a point."""

    def __init__(self, centre, radii, to_blender, unit):
        self.c, self.r, self.to, self.u = centre, radii, to_blender, unit

    def point(self, lat, lon, out=0.0):
        """chibi_body.Frame.head_point: lat/lon radians (lon 0 the face's centre, + toward its own right)."""
        d = (math.cos(lat) * math.sin(lon), math.sin(lat), math.cos(lat) * math.cos(lon))
        return tuple(self.c[i] + d[i] * (self.r[i] + out) for i in range(3))

    def near(self, k, sg=1):
        """A point near the head, k = (r, v, f) from its centre in the first head's units (r mirrored by sg)."""
        return (self.c[0] + k[0] * sg * HS, self.c[1] + k[1] * HS, self.c[2] + k[2] * HS)


# --- surface shaping (Hibi Town's bumps) -----------------------------------------------------

def curls(amount=0.07, n=9):
    return lambda lat, lon: amount * (0.5 + 0.5 * math.sin(n * lon) * math.cos(n * lat))


def flare_bottom(amount=0.12, start=0.1):
    return lambda lat, lon: amount * max(0.0, min(1.0, (start - lat) / 0.8)) ** 1.2


def spikes(n=7, amount=0.22):
    return lambda lat, lon: amount * max(0.0, min(1.0, math.cos(n * lon / 2) ** 2)) ** 3 * max(0.0, min(1.0, (lat + 0.1) / 1.2))


def combine(*bs):
    return lambda lat, lon: sum(b(lat, lon) for b in bs)


def _wave(lon, n):
    return abs(math.sin(n * lon / 2))


# --- mesh building -----------------------------------------------------------------------------

def _mesh(name, bm, material, smooth=True):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for p in obj.data.polygons:
        p.use_smooth = smooth
    obj.data.materials.append(material)
    return obj


def ellipsoid(head, name, centre, radii, material, region=None, bump=None, nlat=30, nlon=60, shell=0.0):
    """chibi_body.Ellipsoid: radii along (r, v, f), optionally keeping only `region(lat, lon)` (a hair cap) and
    pushed out by `bump(lat, lon)`. A cut cap gets a thin inner wall (`shell`, pixels) so it is never see-through."""
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    grid = {}
    coords = {}
    for i in range(nlat + 1):
        lat = -math.pi / 2 + math.pi * i / nlat
        for j in range(nlon):
            lon = -math.pi + 2 * math.pi * j / nlon
            b = bump(lat, lon) if bump else 0.0
            d = (math.cos(lat) * math.sin(lon), math.sin(lat), math.cos(lat) * math.cos(lon))
            grid[i, j] = bm.verts.new(head.to(*(centre[a] + d[a] * radii[a] * (1.0 + b) for a in range(3))))
            coords[i, j] = (j / nlon, i / nlat)
    for i in range(nlat):
        for j in range(nlon):
            lat = -math.pi / 2 + math.pi * (i + 0.5) / nlat
            lon = -math.pi + 2 * math.pi * (j + 0.5) / nlon
            if region and not region(lat, lon):
                continue
            keys = [(i, j), (i, (j + 1) % nlon), (i + 1, (j + 1) % nlon), (i + 1, j)]
            q = [grid[key] for key in keys]
            if len({id(x) for x in q}) == 4:
                f = bm.faces.new(q)
                for loop, key in zip(f.loops, keys):
                    u, vv = coords[key]
                    loop[uv_layer].uv = (u if key[1] != 0 or j < nlon - 1 else 1.0, vv)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.delete(bm, geom=[vv for vv in bm.verts if not vv.link_faces], context="VERTS")
    middle = Vector(head.to(*centre))
    for f in bm.faces:  # an open cap: every face out, away from its centre (recalc can turn an open cap inside out)
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - middle) < 0:
            f.normal_flip()
    obj = _mesh(name, bm, material)
    if shell > 0:
        mod = obj.modifiers.new("Shell", "SOLIDIFY")
        mod.thickness = shell * head.u
        mod.offset = -1.0
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier="Shell")
    return obj


def _spline(points, per=6):
    """A smooth (Catmull-Rom) path through points."""
    pts = [Vector(p) for p in points]
    if len(pts) < 3:
        return [pts[0].lerp(pts[-1], t / per) for t in range(per + 1)]
    out = []
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for s in range(per):
            t = s / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


def tube(head, name, points_px, radii_px, material, sides=8, per=4):
    """chibi_body.Tube: a smooth round tube through points (pixels), a radius per point (pixels), capped."""
    pts = _spline([head.to(*p) for p in points_px], per)
    rads = []
    for n in range(len(pts)):
        t = n / max(1, len(pts) - 1) * (len(radii_px) - 1)
        a = int(min(t, len(radii_px) - 2))
        f = t - a
        rads.append((radii_px[a] * (1 - f) + radii_px[a + 1] * f) * head.u)
    bm = bmesh.new()
    rings = []
    for i, (p, r) in enumerate(zip(pts, rads)):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a_ = d.orthogonal().normalized()
        b_ = d.cross(a_).normalized()
        rings.append([bm.verts.new(p + (a_ * math.cos(2 * math.pi * j / sides) + b_ * math.sin(2 * math.pi * j / sides)) * max(r, 1e-4))
                      for j in range(sides)])
    uv_layer = bm.loops.layers.uv.new("UVMap")
    n = len(rings)
    for a_i, (r0, r1) in enumerate(zip(rings, rings[1:])):
        for j in range(sides):
            f = bm.faces.new([r0[j], r0[(j + 1) % sides], r1[(j + 1) % sides], r1[j]])
            for loop, (u, vv) in zip(f.loops, ((j, a_i), (j + 1, a_i), (j + 1, a_i + 1), (j, a_i + 1))):
                loop[uv_layer].uv = (u / sides * 0.35, vv / max(1, n - 1))
    for ring, end in ((rings[0], pts[0]), (rings[-1], pts[-1])):
        c = bm.verts.new(end)
        for j in range(sides):
            bm.faces.new([ring[j], ring[(j + 1) % sides], c])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _mesh(name, bm, material)


def loft(head, name, rings_px, material, sides=16):
    """chibi_body.Loft: rings (centre, half-width, half-depth) in pixels, capped (long hair down the back)."""
    bm = bmesh.new()
    loops = []
    for (c, a, b) in rings_px:
        centre = Vector(head.to(*c))
        loops.append([bm.verts.new(centre + Vector((math.cos(2 * math.pi * j / sides) * a * head.u,
                                                    math.sin(2 * math.pi * j / sides) * b * head.u, 0))) for j in range(sides)])
    for r0, r1 in zip(loops, loops[1:]):
        for j in range(sides):
            bm.faces.new([r0[j], r0[(j + 1) % sides], r1[(j + 1) % sides], r1[j]])
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = _mesh(name, bm, material)
    sub = obj.modifiers.new("Smooth", "SUBSURF")
    sub.levels = 1
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="Smooth")
    return obj


# --- Hibi Town's hair pieces ----------------------------------------------------------------------

def cap(head, mat, hairline=0.56, side=-0.4, back=-0.6, t=0.9, fw=0.95, bump=None, scale=(1.0, 1.0, 1.0), lift=0.0,
        jag=0.0, njag=12):
    """The hair's mass over the head: at the front it stops at the hairline (the fringe covers it), from the
    temples it reaches `side`, at the back `back`; `jag` cuts the ends into soft clumps."""
    def region(lat, lon):
        a = abs(lon)
        hl = hairline - 0.22 * min(1.0, a / fw) ** 2
        low_sides = side if a < math.pi / 2 else side + (back - side) * min(1.0, (a - math.pi / 2) / (math.pi / 2))
        low_sides += jag * _wave(lon, njag) ** 0.9
        t_side = max(0.0, min(1.0, (a - fw * 0.82) / (fw * 0.18)))
        return lat > hl * (1 - t_side) + low_sides * t_side
    centre = (head.c[0], head.c[1] + lift * HS, head.c[2] - 0.12)
    radii = tuple((head.r[i] + max(t * VOLUME, 1.0) * HS) * scale[i] for i in range(3))
    cap_mesh = ellipsoid(head, "Cap", centre, radii, mat, region=region, bump=bump, nlat=18, nlon=36)
    return cap_mesh


def layers(head, mat, low=-0.4, t=0.9, n=11, w=1.9, skip_front=0.75, seed=1, skip_back=False):
    """Locks over the whole cap, from the crown down to its lower edge, so the hair's outline is clumpy everywhere
    (animated hair is drawn as locks, not a helmet); the front stays to the fringe."""
    rnd = random.Random(seed)
    parts = []
    for i in range(n):
        lon = -math.pi + 2 * math.pi * (i + 0.5) / n + rnd.uniform(-0.08, 0.08)
        if abs(lon) < skip_front or (skip_back and abs(lon) > 2.1):
            continue
        end = low - 0.12 + rnd.uniform(-0.06, 0.06) if abs(lon) > 1.2 else max(low, 0.05) - 0.05
        start = lon * 0.4 if abs(lon) < 1.6 else lon  # side clumps sweep back from the crown, back ones fall straight
        parts.append(lock(head, mat, start, lon * 1.04 if abs(lon) < 1.6 else lon, end, w,
                          lat0=1.35, out=max(t * VOLUME, 1.0) + 0.25, curve=0.0))
    return parts


def cowlick(head, mat):
    """A little curled tuft on the crown (ahoge), a cute touch."""
    base = head.point(1.25, 0.25, 1.6 * HS)
    pts = [base, (base[0] + 0.4, base[1] + 2.6 * HS, base[2] + 0.6), (base[0] + 1.4, base[1] + 3.6 * HS, base[2] + 1.8),
           (base[0] + 2.4, base[1] + 2.9 * HS, base[2] + 2.4)]
    return tube(head, "Cowlick", pts, [0.9 * HS, 0.75 * HS, 0.45 * HS, 0.1], mat)


def lock(head, mat, lon0, lon1, lat1, w, lat0=0.78, out=0.9, curve=0.0):
    """One flat pointed clump lying on the head from near the crown down to its tip, swept from lon0 to lon1
    (the owner's chosen hair texture, 6 Dec)."""
    pts = []
    for n in range(7):
        t = n / 6
        lat = lat0 + (lat1 - lat0) * t
        lon = lon0 + (lon1 - lon0) * t ** 1.3 + curve * math.sin(t * math.pi)
        pts.append(head.point(lat, lon, (out + LOCK_OUT + 0.55 * math.sin(t * math.pi * 0.9) - 0.35 * t) * HS))
    w *= HS * LOCK_W
    return flat_lock(head, "Lock", pts, [w * 0.85, w, w * 0.95, w * 0.65, w * 0.3], mat)


FRINGE_DROP = 0.1  # the owner: the hair covers the face a bit more (fringe tips lower, toward the brows)
FRAME_FORWARD = 0.12  # and the side locks further forward over the cheeks


def fringe(head, mat, locks, out=0.8):
    return [lock(head, mat, a, b, c - FRINGE_DROP, w, out=out) for (a, b, c, w) in locks]


def full_fringe(n=6, spread=0.8, tip=0.2, w=1.75, sweep=0.06, var=0.04, seed=0):
    """n soft locks side by side across the forehead, the tips just above the brows."""
    rnd = random.Random(seed)
    return [((-spread + 2 * spread * i / max(1, n - 1)) * 0.55, (-spread + 2 * spread * i / max(1, n - 1)) + sweep,
             tip + rnd.uniform(-var, var), w) for i in range(n)]


def frame(head, mat, lat1=-0.6, lon=0.98, w=1.7, out=0.55):
    """The locks that frame the face: from the temples, forward and down past the cheeks."""
    lon -= 0.13 + FRAME_FORWARD
    lat1 -= 0.06
    parts = []
    for sg in (-1, 1):
        parts.append(lock(head, mat, sg * (lon + 0.32), sg * lon, lat1, w, lat0=0.66, out=out, curve=-sg * 0.05))
        parts.append(lock(head, mat, sg * (lon + 0.6), sg * (lon + 0.3), lat1 + 0.08, w * 0.95, lat0=0.6, out=out + 0.1))
    return parts


def blob(head, mat, k_, radii, sg=1, bump=None, name="Bun"):
    """A round hair shape (a bun, a tie) near the head, in the first head's units."""
    return ellipsoid(head, name, head.near(k_, sg), tuple(r * HS for r in radii), mat, bump=bump, nlat=10, nlon=18)


def curtain(head, mat, end_v, width=7.4, depth=3.0, wavy=0.0, f=-3.4):
    """Long hair falling down the back as layered pointed clumps from the crown, of staggered lengths."""
    c = head.c
    rnd = random.Random(int(width * 10))
    spread = 1.25 * width / 7.4
    parts = []
    n = 7
    for i in range(n):
        lon = math.pi + (-spread + 2 * spread * i / (n - 1))
        drop = (c[1] - end_v) / HS + rnd.uniform(-1.2, 1.2) + (1.6 if i % 2 else 0.0)
        hang_x = math.sin(lon) * (head.r[0] - 0.3)
        wig = wavy * 0.9 * HS
        pts = [head.point(1.0, math.pi + (lon - math.pi) * 0.3, 0.9 * HS), head.point(0.2, lon, 1.6 * HS),
               head.point(-0.55, lon, 2.0 * HS),
               (c[0] + hang_x * 0.95 + wig, c[1] - 0.55 * drop * HS, c[2] + math.cos(lon) * (head.r[2] + 0.5) * 0.85),
               (c[0] + hang_x * 0.8 - wig, c[1] - drop * HS, c[2] + math.cos(lon) * head.r[2] * 0.7)]
        w = 2.9 * HS * width / 7.4
        parts.append(flat_lock(head, "Fall", pts, [w * 0.8, w, w, w * 0.75, w * 0.22], mat, per=2))
    return parts


def hanging(head, mat, start, end, r, bend=(0.0, 0.0, 0.0), wav=0.0):
    """A lock hanging with gravity (a pigtail, a strand before the shoulder), tapering to a soft point."""
    pts = []
    for n in range(6):
        t = n / 5
        pts.append(tuple(start[a] + (end[a] - start[a]) * t + bend[a] * HS * math.sin(t * math.pi) +
                         ((math.sin(t * 8) * 0.45 * wav * HS) if a == 0 else 0.0) for a in range(3)))
    widths = [r * 1.25 * HS * (1.0 + (0.18 * wav if i % 2 else 0.0)) * (1 - 0.12 * i) for i in range(5)] + [r * 0.35 * HS]
    return flat_lock(head, "Hang", pts, widths, mat)


def braid(head, mat, path, r0, tie_mat=None):
    """A thick braid: plump knots overlapping along a path, alternating side to side, on a solid core so they
    read as one braid (the owner: thicker and connected), a tie and a pointed tuft at the end."""
    r0 *= HS * 1.45
    pts = _spline([Vector(p) for p in path], 10)
    length = sum((b - a).length for a, b in zip(pts, pts[1:]))
    n = max(3, int(length / (r0 * 0.95)))
    parts = []
    acc = [0.0]
    for a, b in zip(pts, pts[1:]):
        acc.append(acc[-1] + (b - a).length)
    for i in range(n):
        s = i / max(1, n - 1) * length
        j = max(0, min(len(acc) - 2, next((x for x in range(len(acc) - 1) if acc[x + 1] >= s), len(acc) - 2)))
        q = pts[j].lerp(pts[j + 1], (s - acc[j]) / max(1e-6, acc[j + 1] - acc[j]))
        r = r0 * (1 - 0.25 * i / max(1, n - 1))
        q = (q.x + 0.28 * r * (1 if i % 2 else -1), q.y, q.z)
        parts.append(ellipsoid(head, "Knot", q, (r * 1.05, r * 1.15, r * 0.95), mat, nlat=6, nlon=10))
    core = [pts[int(x * (len(pts) - 1) / 4)] for x in range(5)]
    parts.append(tube(head, "Core", [tuple(c) for c in core], [r0 * 0.75, r0 * 0.72, r0 * 0.66, r0 * 0.6, r0 * 0.55], mat, per=2))
    if tie_mat is not None:
        end = pts[-1]
        parts.append(ellipsoid(head, "Tie", (end.x, end.y - 0.5 * HS, end.z), (r0 * 0.65, 0.4, r0 * 0.65), tie_mat, nlat=8, nlon=12))
        parts.append(flat_lock(head, "Tuft", [(end.x, end.y - 0.8 * HS, end.z), (end.x + 0.1, end.y - 2.0 * HS, end.z + 0.1),
                                              (end.x + 0.2, end.y - 3.2 * HS, end.z + 0.1)], [r0 * 0.6, r0 * 0.55, r0 * 0.2], mat, flat=0.7, per=2))
    return parts


# --- the 21 hairstyles (paint_characters_chibi.hair_prims) ----------------------------------------------

CAP_SIDES = {  # (lower edge at the sides, thickness) of each style's cap, for its layered locks
    "afro": None, "bob": (-0.9, 1.0), "short": (-0.38, 0.9), "pixie": (-0.35, 0.95), "side_swept": (-0.7, 1.05),
    "shag": (-0.8, 1.15), "wavy": (-0.95, 1.15), "long": (-0.6, 1.1), "long_wavy": (-0.6, 1.1), "long_curly": (-0.6, 1.1),
    "bun": (-0.3, 0.75), "space_buns": (-0.45, 0.85), "ponytail": (-0.38, 0.85), "high_ponytail": (-0.38, 0.85),
    "pigtails": (-0.45, 0.9), "twin_braids": (-0.5, 0.9), "braid": (-0.5, 0.95), "curly_short": None, "spiky": (-0.38, 1.0),
    "undercut": None,
}


def style(head, name, mat, tie):
    """Every piece of one hairstyle: Hibi Town's pieces, plus layered locks and a cowlick for an animated look."""
    p = extras(head, name, mat)
    H = head.near
    if name == "afro":
        p.append(cap(head, mat, hairline=0.5, side=-0.35, back=-0.6, t=1.6, bump=curls(0.12, 6), scale=(1.06, 1.04, 1.05), lift=0.6))
        p += fringe(head, mat, full_fringe(6, 0.8, 0.26, w=1.9, sweep=0.05, seed=12), out=1.6)  # a soft fringe, no bare forehead
        p += frame(head, mat, lat1=-0.42, lon=1.0, w=2.0, out=1.4)
    elif name == "bob":
        p.append(cap(head, mat, side=-0.9, back=-0.95, t=1.0, bump=flare_bottom(0.12, 0.0), jag=0.07, njag=11))
        p += fringe(head, mat, full_fringe(6, 0.8, 0.2, w=1.75, seed=2), out=0.7)
        p += frame(head, mat, lat1=-0.78, lon=0.96, w=1.8)
    elif name == "short":
        p.append(cap(head, mat, side=-0.38, back=-0.62, t=0.9, bump=spikes(9, 0.05), jag=0.14, njag=12))
        p += fringe(head, mat, full_fringe(5, 0.75, 0.24, w=1.65, sweep=0.18, var=0.05, seed=3))
        p += frame(head, mat, lat1=-0.4, lon=1.0, w=1.45)
    elif name == "pixie":
        p.append(cap(head, mat, side=-0.35, back=-0.52, t=0.95, bump=spikes(8, 0.06), jag=0.12, njag=11))
        p += fringe(head, mat, [(-0.55, 0.0, 0.22, 1.6), (-0.3, 0.28, 0.18, 1.6), (-0.02, 0.55, 0.2, 1.55), (0.3, 0.85, 0.24, 1.45)])
        p += frame(head, mat, lat1=-0.42, lon=1.0, w=1.45)
    elif name == "side_swept":
        p.append(cap(head, mat, side=-0.7, back=-0.82, t=1.05, bump=flare_bottom(0.08), jag=0.08))
        p += fringe(head, mat, [(-0.6, -0.15, 0.2, 1.6), (-0.4, 0.15, 0.08, 1.7), (-0.15, 0.45, 0.02, 1.7), (0.15, 0.8, 0.08, 1.6)])
        p += frame(head, mat, lat1=-0.68, lon=0.98, w=1.65)
    elif name == "shag":
        p.append(cap(head, mat, side=-0.8, back=-0.92, t=1.15, bump=combine(spikes(11, 0.06), flare_bottom(0.14, -0.1)), jag=0.3, njag=13))
        p += fringe(head, mat, full_fringe(7, 0.82, 0.16, w=1.5, sweep=0.05, var=0.1, seed=5))
        p += frame(head, mat, lat1=-0.8, lon=0.98, w=1.6)
    elif name == "wavy":
        p.append(cap(head, mat, side=-0.95, back=-1.0, t=1.15, bump=combine(curls(0.04, 6), flare_bottom(0.1)), jag=0.1))
        p += fringe(head, mat, full_fringe(6, 0.8, 0.2, w=1.7, sweep=0.08, seed=6))
        p += frame(head, mat, lat1=-0.75, lon=0.98, w=1.75)
        for sg in (-1, 1):
            p.append(hanging(head, mat, H((8.5, -3.0, 0.8), sg), H((8.4, -12.0, 0.6), sg), 1.9, (sg * 0.7, 0, 0), 0.6))
    elif name in ("long", "long_wavy", "long_curly"):
        wav = {"long": 0.0, "long_wavy": 0.6, "long_curly": 1.0}[name]
        p.append(cap(head, mat, side=-0.6, back=-0.9, t=1.1, bump=None if name == "long" else curls(0.03 + 0.07 * wav, 7), jag=0.06))
        p += fringe(head, mat, [(-0.12, -0.8, 0.14, 1.75), (-0.1, -0.42, 0.2, 1.6), (-0.05, -0.1, 0.24, 1.4), (0.05, 0.1, 0.24, 1.4),
                                (0.1, 0.42, 0.2, 1.6), (0.12, 0.8, 0.14, 1.75)])
        p += frame(head, mat, lat1=-0.72, lon=0.98, w=1.75)
        p += (curtain(head, mat, head.c[1] - 15.5, width=7.2 + wav * 0.6, wavy=wav))
        for sg in (-1, 1):
            p.append(hanging(head, mat, H((8.2, -2.0, 1.0), sg), H((6.6 + wav * 0.5, -13.0, 1.5), sg), 1.8, (sg * (0.4 + wav * 0.3), 0, 0), wav))
    elif name == "bun":
        p.append(cap(head, mat, hairline=0.6, side=-0.3, back=-0.55, t=0.75))
        p += fringe(head, mat, full_fringe(5, 0.72, 0.24, w=1.55, sweep=0.1, seed=8))
        p += frame(head, mat, lat1=-0.6, lon=1.0, w=1.35)
        p.append(blob(head, mat, (0, 8.2, -3.0), (3.5, 3.1, 3.3), bump=curls(0.05, 5)))
    elif name == "space_buns":
        p.append(cap(head, mat, hairline=0.58, side=-0.45, back=-0.6, t=0.85))
        p += fringe(head, mat, full_fringe(6, 0.78, 0.2, w=1.6, sweep=0.08, seed=7))
        p += frame(head, mat, lat1=-0.6, lon=1.0, w=1.4)
        for sg in (-1, 1):
            p.append(blob(head, mat, (5.4, 8.4, -1.0), (3.3, 3.2, 3.3), sg=sg, bump=curls(0.05, 5)))
    elif name in ("ponytail", "high_ponytail"):
        high = name == "high_ponytail"
        p.append(cap(head, mat, hairline=0.6, side=-0.38, back=-0.65, t=0.85))
        p += fringe(head, mat, full_fringe(5, 0.78, 0.22, w=1.65, sweep=0.12, seed=10))
        p += frame(head, mat, lat1=-0.6, lon=1.0, w=1.4)
        t_ = H((0, 6.6, -6.9)) if high else H((0, -2.2, -8.9))
        p.append(ellipsoid(head, "Tie", t_, (1.3 * HS, 1.3 * HS, 1.1 * HS), tie, nlat=8, nlon=12))
        if high:
            path = [(t_[0], t_[1] + 0.2 * HS, t_[2] - 0.6 * HS), (t_[0], t_[1] + 0.3 * HS, t_[2] - 4.0 * HS),
                    (t_[0], t_[1] - 7.0 * HS, t_[2] - 6.2 * HS), (t_[0], t_[1] - 16.5 * HS, t_[2] - 5.2 * HS)]
            radii = [1.9 * HS, 2.7 * HS, 2.4 * HS, 0.16]
        else:
            path = [(t_[0], t_[1], t_[2] - 0.6 * HS), (t_[0], t_[1] - 3.0 * HS, t_[2] - 2.2 * HS), (t_[0], t_[1] - 11.0 * HS, t_[2] - 1.8 * HS)]
            radii = [1.9 * HS, 2.4 * HS, 0.16]
        for off, scale_ in ((-0.9, 0.85), (0.0, 1.0), (0.9, 0.85)):  # a bundle of three pointed clumps
            pts = [(q[0] + off * HS * (0.4 if n_ == 0 else 1.0), q[1] - (1.0 - scale_) * 6 * HS * (n_ == len(path) - 1), q[2])
                   for n_, q in enumerate(path)]
            p.append(flat_lock(head, "Tail", pts, [r_ * 0.8 * scale_ for r_ in radii[:-1]] + [0.4 * HS], mat, per=2))
    elif name == "pigtails":
        p.append(cap(head, mat, hairline=0.58, side=-0.45, back=-0.65, t=0.9))
        p += fringe(head, mat, full_fringe(6, 0.78, 0.2, w=1.6, sweep=0.06, seed=9))
        p += frame(head, mat, lat1=-0.58, lon=1.0, w=1.4)
        for sg in (-1, 1):
            t_ = H((8.0, -3.0, -2.2), sg)
            p.append(ellipsoid(head, "Tie", t_, (1.2 * HS,) * 3, tie, nlat=8, nlon=12))
            p.append(hanging(head, mat, (t_[0] + sg * 0.6 * HS, t_[1] - 0.5 * HS, t_[2]),
                             (t_[0] + sg * 1.3 * HS, t_[1] - 9.5 * HS, t_[2] - 0.2 * HS), 1.75, (sg * 0.9, 0, 0), 0.3))
    elif name == "twin_braids":
        p.append(cap(head, mat, hairline=0.58, side=-0.5, back=-0.7, t=0.9))
        p += fringe(head, mat, full_fringe(6, 0.78, 0.2, w=1.6, sweep=0.06, seed=11))
        p += frame(head, mat, lat1=-0.55, lon=1.02, w=1.35)
        for sg in (-1, 1):
            p += braid(head, mat, [H((8.0, -3.0, -1.8), sg), H((6.8, -9.0, 1.4), sg), H((6.2, -15.0, 2.4), sg)], 1.4, tie)
    elif name == "braid":
        p.append(cap(head, mat, hairline=0.58, side=-0.5, back=-0.75, t=0.95))
        p += fringe(head, mat, [(-0.55, -0.05, 0.2, 1.65), (-0.3, 0.22, 0.14, 1.7), (-0.02, 0.5, 0.16, 1.7), (0.28, 0.82, 0.22, 1.6)])
        p += frame(head, mat, lat1=-0.6, lon=1.0, w=1.45)
        p += braid(head, mat, [H((7.6, -3.4, -2.6), -1), H((7.0, -9.0, 1.2), -1), H((5.6, -17.0, 2.4), -1)], 1.55, tie)
    elif name == "curly_short":
        p.append(cap(head, mat, hairline=0.5, side=-0.45, back=-0.62, t=1.5, bump=curls(0.13, 8), lift=0.3))
        p += fringe(head, mat, [(-0.55, -0.75, 0.24, 1.7), (-0.2, -0.25, 0.28, 1.7), (0.2, 0.25, 0.28, 1.7), (0.55, 0.75, 0.24, 1.7)], out=1.3)
        p += frame(head, mat, lat1=-0.45, lon=1.0, w=1.7, out=1.0)
    elif name == "spiky":
        p.append(cap(head, mat, side=-0.38, back=-0.6, t=1.0, bump=spikes(7, 0.34), lift=0.3, jag=0.24, njag=9))
        p += fringe(head, mat, full_fringe(5, 0.75, 0.24, w=1.35, sweep=0.32, var=0.12, seed=13))
        p += frame(head, mat, lat1=-0.32, lon=1.02, w=1.4)
    elif name == "undercut":
        p.append(cap(head, k.mat("HairShaved", tuple(c * 0.55 / 255 + 0.45 * s for c, s in zip(COLOURS["undercut"], (0.9, 0.7, 0.62))), soft="hair"),
                     hairline=0.45, side=-0.25, back=-0.5, t=0.3))
        p.append(cap(head, mat, hairline=0.62, side=0.45, back=0.32, t=1.5, fw=1.4, scale=(1.0, 1.06, 1.04), lift=0.5, jag=0.12, njag=10))
        p += fringe(head, mat, [(-0.4, 0.3, 0.3, 1.8), (-0.1, 0.6, 0.26, 1.8), (0.2, 0.9, 0.3, 1.6)], out=1.5)
        p += frame(head, mat, lat1=-0.22, lon=1.05, w=1.2, out=0.4)
    return p


def extras(head, name, mat):
    """Pointed clumps over the cap: off (the owner, 6 Dec: "too much layer, keep it simple")."""
    return []
    sides = CAP_SIDES.get(name)
    if not sides:
        return []
    return layers(head, mat, low=sides[0], t=sides[1], seed=len(name), skip_back=name.startswith("long"))


# --- flat strand clumps (the owner's reference: a half-up ponytail of pointed clumps) ---------------------

def flat_lock(head, name, points_px, widths_px, material, flat=0.55, groove=0.22, sides=8, per=1):
    """A flat clump of hair through points (pixels): wide across, thin off the head, a soft groove down its
    middle, tapering to a sharp tip (the last width). Its flat side faces away from the head (or, below the
    head, away from the head's axis), so it lies on the head and hangs on the back."""
    c = Vector(head.to(*head.c))
    pts = _spline([head.to(*p) for p in points_px], per)
    n = len(pts)
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        t = i / max(1, n - 1) * (len(widths_px) - 1)
        a = int(min(t, len(widths_px) - 2))
        w = (widths_px[a] * (1 - (t - a)) + widths_px[a + 1] * (t - a)) * head.u
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        out = p - c
        if p.z < c.z:  # below the head's centre: away from its axis
            out.z = 0.0
        out = (out - d * d.dot(out)).normalized()
        side = d.cross(out).normalized()
        ring = []
        for j in range(sides):
            th = 2 * math.pi * j / sides
            ca, sa = math.cos(th), math.sin(th)
            lift = sa * w * flat
            if sa > 0:
                lift *= 1.0 - groove * math.exp(-(ca / 0.35) ** 2)
            ring.append(bm.verts.new(p + side * ca * w + out * lift))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for j in range(sides):
            bm.faces.new([r0[j], r0[(j + 1) % sides], r1[(j + 1) % sides], r1[j]])
    for ring, end in ((rings[0], pts[0]), (rings[-1], pts[-1])):
        cv = bm.verts.new(end)
        for j in range(sides):
            bm.faces.new([ring[j], ring[(j + 1) % sides], cv])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _mesh(name, bm, material)


def torus(head, name, centre_px, axis, r_ring, r_tube, material, seg=16, sides=8):
    """A scrunchie: a plump ring around `axis` (blender space), sizes in pixels, slightly bumpy."""
    c = Vector(head.to(*centre_px))
    ax = Vector(axis).normalized()
    a_ = ax.orthogonal().normalized()
    b_ = ax.cross(a_)
    bm = bmesh.new()
    grid = []
    for i in range(seg):
        u = 2 * math.pi * i / seg
        radial = a_ * math.cos(u) + b_ * math.sin(u)
        rt = r_tube * (1.0 + 0.15 * math.cos(u * 5))
        grid.append([bm.verts.new(c + radial * r_ring * head.u + (radial * math.cos(2 * math.pi * j / sides) + ax * math.sin(2 * math.pi * j / sides)) * rt * head.u)
                     for j in range(sides)])
    for i in range(seg):
        for j in range(sides):
            bm.faces.new([grid[i][j], grid[(i + 1) % seg][j], grid[(i + 1) % seg][(j + 1) % sides], grid[i][(j + 1) % sides]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _mesh(name, bm, material)


def half_up(head, mat, tie):
    """A half-up ponytail: a smooth cap, a fringe of pointed clumps above the brows, long side locks in front of
    the ears to below the chin, a fall of pointed clumps down the back to the shoulders, and a high tie at the
    back with a fanned tuft."""
    p = [cap(head, mat, hairline=0.6, side=-0.75, back=-0.85, t=0.9)]
    c = head.c
    rnd = random.Random(4)
    # fringe: pointed clumps from the crown, the tips above the brows, swept a little to one side
    for i in range(7):
        lon = -0.85 + 1.7 * i / 6
        tip = 0.2 + rnd.uniform(-0.05, 0.05) - (0.06 if i in (2, 4) else 0.0)
        pts = [head.point(1.15, lon * 0.35, 0.9 * HS), head.point(0.75, lon * 0.8, 1.4 * HS),
               head.point(0.45, lon * 0.98 + 0.05, 1.3 * HS), head.point(tip, lon * 1.02 + 0.08, 0.7 * HS)]
        p.append(flat_lock(head, "Fringe", pts, [2.3 * HS, 2.7 * HS, 2.3 * HS, 0.6 * HS], mat, per=2))
    # side locks: from the temples, in front of the ears, down past the chin
    for sg in (-1, 1):
        for k_, (lon, end, w) in enumerate(((1.05, -14.5, 2.0), (1.3, -12.0, 1.8))):
            top = head.point(0.75, sg * (lon - 0.25), 1.2 * HS)
            mid = head.point(0.0, sg * lon, 1.5 * HS)
            low = head.point(-0.6, sg * (lon + 0.05), 1.6 * HS)
            tipp = (c[0] + sg * (head.r[0] - 0.2 - 0.6 * k_), c[1] + end * HS, c[2] + (2.0 - 2.5 * k_) * HS)
            p.append(flat_lock(head, "Side", [top, mid, low, tipp], [1.9 * HS, w * 1.1 * HS, w * 0.95 * HS, 0.45 * HS], mat, per=2))
    # the fall down the back: clumps from the tie over the back of the head, hanging to the shoulders
    for i in range(7):
        lon = math.pi + (-1.35 + 2.7 * i / 6)
        drop = 17.0 + rnd.uniform(-1.5, 1.5) + (1.8 if i % 2 else 0.0)
        start = head.point(0.95, math.pi + (lon - math.pi) * 0.3, 1.0 * HS)
        over = head.point(0.2, lon, 1.6 * HS)
        low = head.point(-0.55, lon, 2.0 * HS)
        hang_x = c[0] + math.sin(lon) * (head.r[0] - 0.5)
        hang = (hang_x * 0.95, c[1] - 11.0 * HS, c[2] + math.cos(lon) * (head.r[2] + 0.5) * 0.85)
        tipp = (hang_x * 0.8, c[1] - drop * HS, c[2] + math.cos(lon) * head.r[2] * 0.7)
        p.append(flat_lock(head, "Fall", [start, over, low, hang, tipp], [2.6 * HS, 3.2 * HS, 3.2 * HS, 2.5 * HS, 0.6 * HS], mat))
    # the tie, high at the back, and the tuft fanning up and back from it
    tie_c = head.near((0, 7.4, -8.4))
    axis = Vector(head.to(*head.near((0, 8.6, -10.2)))) - Vector(head.to(*tie_c))
    p.append(torus(head, "Scrunchie", tie_c, axis, 1.5 * HS, 1.0 * HS, tie))
    for i in range(6):
        a = -0.9 + 1.8 * i / 5
        length = 7.0 + 1.5 * math.cos(a * 2)
        pts = [tie_c, (tie_c[0] + math.sin(a) * 1.2 * HS, tie_c[1] + 1.6 * HS, tie_c[2] - 1.4 * HS),
               (tie_c[0] + math.sin(a) * 3.0 * HS, tie_c[1] + (1.2 + length * 0.35 * math.cos(a)) * HS, tie_c[2] - length * 0.75 * HS),
               (tie_c[0] + math.sin(a) * 4.2 * HS, tie_c[1] + (-0.5 + length * 0.2 * math.cos(a)) * HS, tie_c[2] - length * HS)]
        p.append(flat_lock(head, "Tuft", pts, [1.4 * HS, 2.0 * HS, 1.5 * HS, 0.4 * HS], mat, flat=0.6, per=2))
    return p


def build_all(rig, head_c, head_r, to_blender, unit, styles=None):
    """One mesh per hairstyle ("Hair_<style>"), joined from its pieces, reduced to its budget, following the head."""
    head = Head(head_c, head_r, to_blender, unit)
    out = []
    for name in styles or STYLES:
        colour = tuple(c / 255 for c in COLOURS[name])
        mat = k.mat("Hair_" + name, colour, soft="hair")
        tie = k.mat("HairTie", (0.96, 0.52, 0.62), soft="cloth")
        if name == "half_up":
            tie = k.mat("HairTieNavy", (0.18, 0.22, 0.45), soft="cloth")
        parts = half_up(head, mat, tie) if name == "half_up" else style(head, name, mat, tie)
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        hair = bpy.context.view_layer.objects.active
        hair.name = "Hair_" + name
        tris = sum(len(p.vertices) - 2 for p in hair.data.polygons)
        print(f"{hair.name}: {tris} triangles before the budget")
        budget = STYLE_TRIANGLES.get(name, HAIR_TRIANGLES)
        if tris > budget:
            dec = hair.modifiers.new("Budget", "DECIMATE")
            dec.ratio = budget / tris
            bpy.ops.object.modifier_apply(modifier="Budget")
        hair.parent = rig
        hair.vertex_groups.new(name="head").add(range(len(hair.data.vertices)), 1.0, "REPLACE")
        hair.modifiers.new("Rig", "ARMATURE").object = rig
        out.append(hair)
    return out
