"""Polish-01 item 29, the icon redraw's test sheet (D299): 8 goods' pictures made the world's way, for the owner's yes
before the rest of docs/requests/icon-redraw.md. Real parts and proportions with the realistic kits the world uses
(crop_plants.py's leaves and painted light, real_props.py's bark, rope and stone), the world's material families, no
toy smoothing; rendered with the world's materials (tools/capture_icons.sh --models).

  blender -b --factory-startup --python tools/blender/item_icons_real.py -- [ids]     # nothing: all

Writes assets/models/items_test/<id>.glb (a test folder: the game's icons are untouched until the owner says yes).
The storehouse's test picture is the world's own kura model (no new model).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402
import market_kit as k  # noqa: E402
import crop_plants as cp  # noqa: E402
import real_props as rp  # noqa: E402
import decor_objects as do  # noqa: E402

## D302: the models only make the pictures, so they are built in the synced test copy (never in the repository: they are
## big and the editor would import them); tools/capture_icons.sh builds and renders them there. Only the fish trap is
## also a world model (assets/models/items/fish_trap.glb).
OUT = os.path.abspath(os.path.expanduser(os.environ.get("ICON_OUT", "~/.cache/hibi-market-test-copy/assets/models/items_src")))
rgb = cp.rgb


def _export(name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_apply=True,
                              export_yup=True, export_extras=True, export_materials="EXPORT", export_vertex_color="ACTIVE",
                              export_normals=True)
    print("TEST ICON", name)


def _plant_start(seed):
    k.reset()
    cp.PARTS.clear()
    cp.KEEPOUT.clear()
    return random.Random(seed)


_REAL_NAMES = set()


## D679: which parts shine, per catch (name prefixes, gloss).
GLOSSY = {"tenagaebi": [(("Shell", "Fan", "Rostrum", "Scale"), 0.7), (("Eye",), 1.0)],
          "kurumaebi": [(("Shell", "Fan", "Rostrum", "Scale"), 0.7), (("Eye",), 1.0)],
          "kaeru": [(("Body", "Throat", "Stripe", "Hind", "Arm"), 0.75), (("EyeDome", "Iris", "Pupil"), 1.0)],
          "sanshouo": [(("Body",), 0.55), (("Eye",), 1.0)], "ika": [(("Mantle", "Head", "Fin", "Arm"), 0.7), (("Eye",), 1.0)],
          "tanishi": [(("Shell",), 0.3)], "sazae": [(("Shell", "Spine"), 0.25)], "ikechogai": [(("Valve",), 0.45), (("Nacre",), 0.9)],
          "pearl": [(("Valve",), 0.45), (("Nacre",), 0.9), (("Pearl",), 1.0)], "awabi": [(("Shell",), 0.25), (("Nacre",), 1.0)],
          "uni": [(("Test", "Spine"), 0.35)], "marimo": [(("Moss",), 0.25)], "kelp_tangle": [(("Kelp",), 0.65)],
          "ukidama": [(("Glass", "Seal"), 1.0)], "sawagani": [(("Shell", "Palm", "Claw", "Leg", "Arm", "Fixed", "Moving"), 0.5)],
          "suppon": [(("Carapace",), 0.45), (("Eye",), 1.0)], "ishigame": [(("Carapace",), 0.35), (("Eye",), 1.0)],
          "umigame": [(("Carapace",), 0.35), (("Eye",), 1.0)], "koban": [(("Coin", "Face", "Rim", "Seal"), 0.8)],
          "treasure_box": [(("Koban", "Coin", "Pearl"), 0.8)], "tako": [(("Head", "Arm"), 0.6)], "shijimi": [(("Shell",), 0.5)]}


def _plant_finish(name, tilt=0.0):
    REAL_LIGHT[0] = name in _REAL_NAMES
    for prefixes, g in GLOSSY.get(name, []):
        for o_, _ in cp.PARTS:
            if o_.name.startswith(prefixes):
                o_["gloss"] = g
    height = max((o.location.z + o.dimensions.z / 2) for o, _ in cp.PARTS)
    cp.RADIUS[0] = max(0.08, max(max(abs(o.location.x) + o.dimensions.x / 2, abs(o.location.y) + o.dimensions.y / 2)
                                 for o, _ in cp.PARTS))
    dfinish(height)
    if tilt:
        bpy.context.view_layer.objects.active.rotation_euler = (0, tilt, 0)
    _export(name)


# --- D302, the owner: "not detailed enough: respect the realistic style like crops and trees" -------------------------
# Every part is made finer (so painting has resolution), then painted: the crops' light (lit top, shaded foot and
# underside, sun side) times a real surface pattern of its own (o["pat"]): glaze, grain, scales, rays, speckle,
# fibre, char, pores, mottle; every surface at least gently mottled (never one flat colour).

import json as _json


def pat(o, kind, **kw):
    """Gives a part its surface pattern (see _pattern)."""
    kw["kind"] = kind
    o["pat"] = _json.dumps(kw)
    return o


def _n(p, f, seed=0.0):
    return noise.noise(p * f + Vector((seed, seed * 1.37, seed * 0.71)))


def _pattern(c, pl, kw, nrm):
    """Colour c at local point pl (metres) with pattern kw."""
    kind = kw.get("kind", "mottle")
    seed = float(kw.get("seed", 0.0))
    if kind == "glaze":  # (ceramic: soft variation, pooling darker low, a pale rim where the glaze runs thin)
        c = c * (1.0 + 0.07 * _n(pl, 30, seed) + 0.04 * _n(pl, 140, seed))
        rim = kw.get("rim")
        if rim is not None and pl.z > rim - 0.012:
            c = c.lerp(Vector(kw.get("rimc", (0.92, 0.88, 0.80))), min(1.0, (pl.z - (rim - 0.012)) / 0.012) * 0.6)
        foot = kw.get("foot")
        if foot is not None and pl.z < foot:
            c = Vector(kw.get("clay", (0.70, 0.56, 0.42))) * (1.0 + 0.1 * _n(pl, 90, seed))
        return c
    if kind == "grain":  # (wood: long fibres along an axis, rings, a few darker streaks)
        ax = kw.get("axis", "x")
        a = {"x": pl.y * 0.6 + pl.z, "y": pl.x * 0.6 + pl.z, "z": pl.x + pl.y * 0.6}[ax]
        along = {"x": pl.x, "y": pl.y, "z": pl.z}[ax]
        s_ = math.sin(a * 220.0 + 3.0 * _n(Vector((along * 6, a * 4, seed)), 1.0))
        return c * (0.9 + 0.08 * s_ + 0.06 * _n(pl, 60, seed))
    if kind == "scales":  # (fish: rows of overlapping scales, a darker lateral line, the gill cover's edge)
        f = float(kw.get("f", 90.0))
        u = pl.x * f
        v = pl.z * f + 0.5 * math.floor(u)
        fu, fv = u - math.floor(u), v - math.floor(v)
        edge = min(fu, 1 - fu, fv, 1 - fv)
        c = c * (0.86 + 0.14 * min(1.0, edge * 5.0)) * (1.0 + 0.05 * _n(pl, 200, seed))
        mid = float(kw.get("mid", 0.06))
        if abs(pl.z - mid) < 0.0025:
            c = c * 0.78
        gill = float(kw.get("gill", 1e9))
        if abs(pl.x - gill) < 0.003:
            c = c * 0.7
        return c
    if kind == "taiyaki":  # (D1106: a moulded cake seen from above: scale arcs, fin ridges, toasted edges)
        h = float(kw.get("h", 0.03))
        tail_x = float(kw.get("tail_x", -0.06))
        head_x = float(kw.get("head_x", 0.05))
        f = float(kw.get("f", 110.0))
        if pl.x < tail_x:  # (the tail: ridges fanning back)
            a = math.atan2(pl.y, pl.x - tail_x)
            c = c * (0.84 + 0.16 * abs(math.sin(a * 14.0)))
        elif pl.x > head_x:  # (the head: smooth, a gill arc)
            gx = head_x + 0.006 + 0.012 * (1.0 - min(1.0, abs(pl.y) / 0.05)) ** 2
            if abs(pl.x - gx) < 0.0028:
                c = c * 0.72
        else:  # (the body: rows of overlapping scale arcs)
            u = (pl.x - tail_x) * f
            v = pl.y * f + 0.5 * math.floor(u)
            fu, fv = u - math.floor(u), v - math.floor(v)
            r = math.hypot(fu - 0.0, fv - 0.5)
            if 0.42 < r < 0.56:
                c = c * 0.78
            if abs(pl.y) > 0.045 and abs(math.sin(pl.x * 260.0)) > 0.75:  # (the back and belly fins' ridges)
                c = c * 0.85
        t = max(0.0, min(1.0, pl.z / h))
        charc = Vector(kw.get("charc", (0.46, 0.24, 0.08)))
        c = c.lerp(charc, max(0.0, 0.7 - t) * 0.75)  # (the edges toasted darker than the puffed top)
        return c * (1.0 + 0.07 * _n(pl, 160, seed))
    if kind == "rays":  # (a fin: fine rays from its root, the edge paler)
        a = math.atan2(pl.z - float(kw.get("oz", 0.0)), pl.x - float(kw.get("ox", 0.0)))
        return c * (0.82 + 0.18 * abs(math.sin(a * float(kw.get("n", 40.0)))))
    if kind == "speckle":  # (skins: fine dots, a little lighter and darker)
        f = float(kw.get("f", 300.0))
        nn = _n(pl, f, seed)
        dark = Vector(kw.get("dark", tuple(c * 0.7)))
        if nn > 0.42:
            c = c.lerp(dark, min(1.0, (nn - 0.42) * 6.0))
        elif nn < -0.5:
            c = c * 1.1
        return c * (1.0 + 0.06 * _n(pl, 25, seed))
    if kind == "fibre":  # (paper, cloth, straw: long thin fibres one way, a weave if asked)
        nn = noise.noise(Vector((pl.x * 400, pl.y * 30, pl.z * 400)) + Vector((seed, 0, 0)))
        c = c * (0.93 + 0.1 * nn)
        if kw.get("weave"):
            w = math.sin(pl.x * 900) * math.sin((pl.y + pl.z) * 900)
            c = c * (0.94 + 0.06 * w)
        return c
    if kind == "char":  # (grilled: dark-brown patches and fine soot, the edges caramel)
        nn = _n(pl, float(kw.get("f", 45.0)), seed)
        charc = Vector(kw.get("charc", (0.22, 0.12, 0.06)))
        if nn > 0.15:
            c = c.lerp(charc, min(0.85, (nn - 0.15) * 2.5))
        return c * (1.0 + 0.08 * _n(pl, 220, seed))
    if kind == "pores":  # (tofu, sponge, mochi: tiny pores and a soft unevenness)
        nn = _n(pl, float(kw.get("f", 500.0)), seed)
        c = c * (0.97 + 0.04 * _n(pl, 40, seed))
        return c * (0.88 if nn > 0.5 else 1.0)
    if kind == "metal":  # (iron and brass: brushed streaks, patina in the hollows, rust spots)
        c = c * (0.92 + 0.08 * noise.noise(Vector((pl.x * 600, pl.y * 20, pl.z * 20))))
        rust = kw.get("rust")
        if rust and _n(pl, 70, seed) > 0.35:
            c = c.lerp(Vector((0.46, 0.24, 0.12)), 0.6)
        patina = kw.get("patina")
        if patina and _n(pl, 35, seed) > 0.2:
            c = c.lerp(Vector(patina), 0.35)
        return c
    if kind == "stripes":  # (watermelon: dark wavy stripes from stem to blossom end)
        a = math.atan2(pl.y - float(kw.get("cy", 0.0)), pl.x - float(kw.get("cx", 0.0)))
        w = math.sin(a * float(kw.get("n", 9.0)) + 2.2 * _n(pl, 18, seed))
        dark = Vector(kw.get("dark", (0.10, 0.26, 0.12)))
        return c.lerp(dark, 0.85 * max(0.0, min(1.0, (w - 0.1) * 3.0))) * (1.0 + 0.06 * _n(pl, 120, seed))
    if kind == "ridges":  # (shells: growth rings round the hinge, darker bands)
        r_ = (pl - Vector(kw.get("hinge", (0.0, 0.0, 0.0)))).length
        return c * (0.62 + 0.38 * abs(math.sin(r_ * float(kw.get("f", 600.0))))) * (1.0 + 0.1 * _n(pl, 90, seed))
    if kind == "wrinkle":  # (dried plums, pickles: deep creases)
        nn = abs(_n(pl, float(kw.get("f", 120.0)), seed))
        return c * (0.72 + 0.28 * min(1.0, nn * 3.0))
    if kind == "chitin":  # (an insect's shell: fine pits, a gloss along its top, colour drifting, bands, the seam)
        pit = _n(pl, float(kw.get("f", 520.0)), seed)
        c = c * (1.0 - 0.2 * max(0.0, pit) ** 1.5)
        cx, w = float(kw.get("cx", 0.0)), float(kw.get("w", 0.03))
        z0, h = float(kw.get("z0", 0.04)), float(kw.get("h", 0.05))
        top = max(0.0, min(1.0, (pl.z - z0) / h))
        for b in kw.get("bands", []):  # (x centre, half width, colour: long stripes down the shell)
            if abs(abs(pl.x) - b[0]) < b[1] * (1.0 + 0.25 * _n(pl, 60, seed + 5)):
                c = Vector(b[2:5]) * (0.85 + 0.3 * top)
        if kw.get("seam") and abs(pl.x - cx) < 0.0016 and pl.y > float(kw.get("seam_from", -1.0)):
            c = c * 0.45
        sheen = math.exp(-(((abs(pl.x - cx) - float(kw.get("off", 0.0))) / w) ** 2)) * top
        c = c.lerp(Vector(kw.get("hi", tuple(c * 2.2))), 0.55 * sheen)
        return c * (1.0 + 0.09 * _n(pl, 30, seed + 3)) * (0.7 + 0.3 * top)
    if kind == "flame":  # (fox fire: a white-blue heart, blue edges, darker at the tips)
        t = max(0.0, min(1.0, pl.z / float(kw.get("h", 0.3))))
        core = Vector((0.92, 0.98, 1.0))
        edge = Vector((0.30, 0.62, 0.98))
        return core.lerp(edge, min(1.0, t * 1.2 + 0.15 * _n(pl, 40, seed)))
    if kind == "fish":  # (D303: a real fish's skin, in the fish's own frame)
        L, x0, zc, H = float(kw["L"]), float(kw["x0"]), float(kw["zc"]), float(kw["H"])
        t = max(0.0, min(1.0, (pl.x - x0) / L + 0.5))  # (0 the tail's root .. 1 the snout)
        hh = fish_h(t, kw) * H
        top = zc + hh * float(kw.get("top", 0.55))
        bot = zc - hh * (1.0 - float(kw.get("top", 0.55)))
        v = max(0.0, min(1.0, (pl.z - bot) / max(1e-4, top - bot)))  # (0 the belly .. 1 the back)
        back, mid, belly = Vector(kw["back"]), Vector(kw["mid"]), Vector(kw["belly"])
        c = belly.lerp(mid, min(1.0, v * 1.8)) if v < 0.55 else mid.lerp(back, min(1.0, (v - 0.55) / 0.35))
        # crescent scales in offset rows (none on the head)
        f = float(kw.get("scale", 140.0))
        if t < float(kw.get("gill", 0.78)):
            u = pl.x * f
            row = math.floor(pl.z * f * 1.15)
            uu = u + (0.5 if row % 2 else 0.0)
            fu = uu - math.floor(uu)
            fv = pl.z * f * 1.15 - row
            d = math.hypot(fu - 0.25, (fv - 0.5) * 0.9)
            arc = max(0.0, 1.0 - abs(d - 0.48) * 9.0)
            c = c * (1.0 - 0.22 * arc * float(kw.get("scale_dark", 1.0))) * (1.0 + 0.08 * (1.0 - min(1.0, d * 1.6)))
        lat = zc + hh * float(kw.get("lat", 0.08))
        if abs(pl.z - lat) < 0.0018 and t < float(kw.get("gill", 0.78)):
            c = c * 0.75
        g = float(kw.get("gill", 0.78))  # (the gill cover's curved edge)
        gx = x0 + (g - 0.5) * L
        if abs((pl.x - gx) - 0.012 * (((pl.z - zc) / max(1e-4, hh)) ** 2)) < 0.0022:
            c = c * 0.62
        if t > g:  # (the head: smoother, a little darker on the nose)
            c = c * (1.0 - 0.15 * (t - g) / max(1e-4, 1.0 - g))
        mouth_z = zc - hh * 0.05
        if t > 0.94 and abs(pl.z - mouth_z) < 0.0016:
            c = c * 0.45
        mark = kw.get("mark")
        if mark and abs(t - mark[3]) < 0.05 and abs(v - 0.6) < 0.12:
            c = c.lerp(Vector(mark[0:3]), 0.75)
        spots = kw.get("spots")
        if spots and v > 0.35 and _n(pl, 160.0, seed) > 0.48:
            c = c.lerp(Vector(spots), 0.8)
        char = kw.get("char")
        if char:
            nn = _n(pl, 50.0, seed)
            c = c * (1.0 - 0.25 * float(char)) if nn < 0 else c.lerp(Vector((0.22, 0.12, 0.06)), min(0.8, nn * 2.0 * float(char)))
        return c * (1.0 + 0.05 * _n(pl, 220.0, seed))
    if kind == "frog":  # (D680: a tree frog's skin: fine dark flecks, and its dark stripe from the snout through the eye)
        nn = _n(pl, 420.0, seed)
        if nn > 0.45:
            c = c * 0.75
        x0, x1 = float(kw.get("x0", 0.08)), float(kw.get("x1", 0.02))
        if x1 < pl.x < x0 and abs(pl.y) > float(kw.get("y_min", 0.01)):
            t = (x0 - pl.x) / (x0 - x1)
            zl = float(kw.get("z0", 0.042)) + float(kw.get("dz", 0.012)) * math.sin(t * math.pi * 0.8)
            w = float(kw.get("w", 0.004)) * (0.6 + 0.8 * t) * (1.0 + 0.3 * _n(pl, 90.0, seed))
            if abs(pl.z - zl) < w:
                c = c.lerp(Vector(kw.get("stripe", (0.27, 0.22, 0.16))), 0.9)
            elif abs(pl.z - zl) < w * 1.6 and pl.z < zl:  # (a thin pale line under it, as tree frogs have)
                c = c.lerp(Vector((0.92, 0.9, 0.78)), 0.5)
        return c * (1.0 + 0.05 * _n(pl, 40.0, seed))
    if kind == "fin":  # (a fin: membranes paler and see-through-looking between darker rays, a pale edge)
        return c * (1.0 + 0.06 * _n(pl, 300.0, seed))
    if kind == "none":
        return c
    amp = float(kw.get("amp", 0.07))  # mottle
    return c * (1.0 + amp * _n(pl, float(kw.get("f", 35.0)), seed) + amp * 0.5 * _n(pl, 160.0, seed))


AUTO_PATTERNS = [  # (D302: a part without its own pattern gets one by its name)
    (("Handle", "Board", "Tray", "Pail", "Tub", "Plank", "Twig", "Pole", "Stick", "Skewer", "Hashi", "Paddle", "Case", "Spine",
      "Rib", "Cover", "Pin", "Wheel", "Cog", "Leg", "Roll", "Knob", "Boat", "Box", "Wedge", "Whisk", "Tine"), "grain"),
    (("Head", "Blade", "Edge", "Shank", "Nail", "Iron", "Hoop", "Point", "Coin", "Brass", "Bell", "Mouth", "Bowl_Pipe", "Tooth",
      "Pick", "Hand", "Hour", "Minute"), "metal"),
    (("Paper", "Sheet", "Envelope", "Label", "Bag", "Scarf", "Fold", "Sack", "Cloth", "Pouch", "Nori", "Omamori", "Band",
      "Fold", "Tie", "Cord", "Rope", "Strap", "Title"), "fibre"),
    (("Yaki", "Age", "Inari", "Senbei", "Taiyaki", "Fillet", "Gyoza", "Cake", "Ball", "Shrimp", "Tempura", "Roll", "Top"), "char"),
    (("Shell", "Egg", "Fruit", "Berry", "Cherry", "Ume", "Drupe", "Cucumber", "Root", "Clam"), "speckle"),
    (("Tofu", "Mochi", "Dango", "Sponge", "Daifuku", "Dough", "Purin", "Yokan", "Bun", "Rice", "Shari"), "pores"),
]


def _auto_pattern(o):
    if "pat" in o or "gradient_from" in o:
        return
    for words, kind in AUTO_PATTERNS:
        if o.name.startswith(words):
            kw = {"kind": kind}
            if kind == "grain":
                d = o.dimensions
                kw["axis"] = "xyz"[max(range(3), key=lambda i: d[i])]
            if kind == "metal" and o.name.startswith(("Head", "Nail", "Shank", "Hoop", "Point")):
                kw["rust"] = True
            if kind == "char":
                kw["f"] = 55.0
            o["pat"] = _json.dumps(kw)
            return


def _densify(o, target=0.006):
    """Finer mesh so the painting has resolution: simple subdivision until edges are about `target` long. Not for the
    crops' leaves (already fine, painted by their own textures)."""
    me = o.data
    if len(me.polygons) == 0 or len(me.vertices) > 5000 or "gradient_from" in o or "grad_dark" in o \
            or any(m_ is not None and "vcol" in m_.name and m_.name != "Crop__vcol__plant" for m_ in me.materials):
        return
    edges = [(me.vertices[e.vertices[0]].co - me.vertices[e.vertices[1]].co).length for e in me.edges[:200]]
    longest = max(edges) * max(o.scale) if edges else 0.0
    levels = 0
    while longest > target and levels < 3 and len(me.vertices) * (4 ** (levels + 1)) < 12000:
        longest /= 2.0
        levels += 1
    if levels:
        md = o.modifiers.new("Fine", "SUBSURF")
        md.subdivision_type = "SIMPLE"
        md.levels = md.render_levels = levels


DENSIFY = [True]  # (off for the crops' own plants: their leaves are fine already)
## D679: the icon camera's direction (icon_capture.gd: 24° round, 30° up; glTF's Y-up turned back to Blender's Z-up).
ICON_VIEW = Vector((math.sin(math.radians(24)) * math.cos(math.radians(30)), -math.cos(math.radians(24)) * math.cos(math.radians(30)),
                    math.sin(math.radians(30)))).normalized()
REAL_LIGHT = [False]


def _real_light(o):
    """D679 (the owner: "it still looks AI-made: more detail, look like the real one"): light as a photo has it, baked
    into the colours: ambient occlusion traced from every vertex (each darkened by how much of the sky it really sees:
    between legs, under a shell, in a seam), and cavity (creases darker, ridges and edges a little lighter, worn)."""
    from mathutils.bvhtree import BVHTree
    import bmesh as _bm
    me = o.data
    bm = _bm.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)
    mw = o.matrix_world
    nv = len(bm.verts)
    rays = 14 if nv < 60000 else (8 if nv < 160000 else 4)
    rnd = random.Random(7)
    dirs = []
    for i in range(rays):  # (cosine-weighted directions round the up axis, turned to each normal below)
        u, v = (i + 0.5) / rays, rnd.random()
        r_, th = math.sqrt(u), v * math.tau
        dirs.append(Vector((r_ * math.cos(th), r_ * math.sin(th), math.sqrt(max(0.0, 1.0 - u)))))
    size = max(o.dimensions) or 0.2
    reach = size * 0.35
    ao = [1.0] * nv
    cav = [0.0] * nv
    for v in bm.verts:
        n = v.normal
        if n.length < 0.5:
            continue
        t1 = n.orthogonal().normalized()
        t2 = n.cross(t1)
        hit = 0
        for d in dirs:
            w = t1 * d.x + t2 * d.y + n * d.z
            if tree.ray_cast(v.co + n * size * 0.002, w, reach)[0] is not None:
                hit += 1
        ao[v.index] = 1.0 - hit / rays
        if v.link_edges:  # (cavity: how far the neighbours sit above or below the surface here)
            avg = Vector((0.0, 0.0, 0.0))
            ln = 0.0
            for e in v.link_edges:
                ov = e.other_vert(v)
                avg += ov.co
                ln += e.calc_length()
            avg /= len(v.link_edges)
            ln /= len(v.link_edges)
            cav[v.index] = max(-1.0, min(1.0, (avg - v.co).dot(n) / max(1e-6, ln) * 3.0))
    attr = me.color_attributes.get("Col")
    if attr is None:
        bm.free()
        return
    for li, loop in enumerate(me.loops):
        vi = loop.vertex_index
        c = Vector(attr.data[li].color_srgb[0:3])
        k = (0.45 + 0.55 * ao[vi] ** 1.4) * (1.0 - 0.22 * max(0.0, cav[vi])) * (1.0 + 0.08 * max(0.0, -cav[vi]))
        c = c * k
        attr.data[li].color_srgb = (min(1.0, c.x), min(1.0, c.y), min(1.0, c.z), 1.0)
    bm.free()


def dfinish(height):
    """crop_plants.finish's light with D302's surface patterns; then all joined into one mesh."""
    bpy.ops.object.select_all(action="DESELECT")
    objs = [o for o, _ in cp.PARTS]
    for o in objs:
        _auto_pattern(o)
        if DENSIFY[0] and not any(m.type == "SUBSURF" for m in o.modifiers):
            _densify(o)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    sun_dir = Vector((-0.4, -0.5, 0.77))
    for o, colour in cp.PARTS:
        me = o.data
        attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        mw, nm = o.matrix_world, o.matrix_world.to_3x3()
        normals = [Vector(n.vector) for n in me.corner_normals]
        base = Vector(colour)
        kw = _json.loads(o["pat"]) if "pat" in o else {"kind": "mottle"}
        kw.setdefault("seed", (hash(o.name) % 97) * 0.37)
        for li, loop in enumerate(me.loops):
            pl = me.vertices[loop.vertex_index].co
            p = mw @ pl
            n = (nm @ normals[li]).normalized()
            h = max(0.0, min(1.0, p.z / max(0.05, height)))
            out = min(1.0, math.hypot(p.x, p.y) / max(0.06, cp.RADIUS[0]))
            occl = 0.62 + 0.38 * min(1.0, 0.45 * out + 0.75 * h)
            d = n.dot(sun_dir)
            light = occl * (0.74 + 0.42 * max(0.0, min(1.0, d * 1.4 + 0.25)))
            c = base
            if "vgrad" in o:
                vg = list(o["vgrad"])
                f = max(0.0, min(1.0, (p.z - vg[6]) / max(1e-4, vg[7] - vg[6])))
                c = Vector(vg[0:3]).lerp(Vector(vg[3:6]), f * f * (3 - 2 * f))
            elif "gradient_from" in o:
                fr = Vector(o["gradient_from"])
                t = max(0.0, min(1.0, (p - fr).length / max(0.01, float(o["gradient_len"]))))
                c = base.lerp(Vector(cp.TIP_YELLOW), t ** 1.5 * float(o.get("tip_mix", 0.45)))
            c = _pattern(Vector(c), p if kw.get("world") else (o.matrix_world @ pl), kw, n) * light
            gloss = float(o.get("gloss", 0.0))
            if gloss > 0.0:  # (D679: wet skin, shell, glass: a sharp highlight toward the icon's camera, a softer sheen)
                hv = (sun_dir + ICON_VIEW).normalized()
                nh = max(0.0, n.dot(hv))
                c = c + Vector((1.0, 1.0, 1.0)) * gloss * (0.55 * nh ** 60 + 0.12 * nh ** 8)
            attr.data[li].color_srgb = (min(1.0, max(0.0, c.x)), min(1.0, max(0.0, c.y)), min(1.0, max(0.0, c.z)), 1.0)
        me.color_attributes.active_color = attr
    bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = "Item"
    if REAL_LIGHT[0]:
        _real_light(bpy.context.view_layer.objects.active)


def rice():
    """Harvested rice: a sheaf of ripe stalks tied with straw rope, the heavy golden heads bowed over at the top, the
    cut ends square at the bottom (as it hangs on the drying rack)."""
    rnd = _plant_start(29)
    stalk = rgb(196, 170, 96)
    head_c = (rgb(214, 172, 84), rgb(198, 156, 70))
    for i in range(26):
        a = i * math.tau / 26 + rnd.uniform(-0.1, 0.1)
        r = 0.018 + 0.012 * (i % 3)
        foot = Vector((math.cos(a) * r, math.sin(a) * r, 0.0))
        top = Vector((math.cos(a) * (r + 0.03), math.sin(a) * (r + 0.03), 0.36 + rnd.uniform(-0.03, 0.03)))
        cp.stem(f"Stalk{i}", tuple(foot), tuple(top), 0.0035, 0.003, stalk, verts=5, curve=False)
        bow = Vector((math.cos(a) * 0.09, math.sin(a) * 0.09, -0.02))
        tip = top + bow + Vector((0, 0, -0.05))
        cp.stem(f"Head{i}", tuple(top), tuple(tip), 0.004, 0.002, head_c[i % 2], verts=5)
        for g in range(5):  # (the grains along the bowed head)
            p = top.lerp(tip, 0.2 + g * 0.17)
            gr = cp.part(do.eball(f"Grain{i}_{g}", 0.008, tuple(p), cp._mat()) if hasattr(do, "eball") else
                         k.blob(f"Grain{i}_{g}", (0.012, 0.012, 0.018), tuple(p), cp._mat(), subdiv=1), head_c[(i + g) % 2])
    tie = rgb(170, 140, 80)
    for z in (0.12, 0.15):
        o = k.cyl(f"Tie{z}", 0.05, 0.014, (0, 0, z), cp._mat(), verts=14)
        cp.part(o, tie)
    _plant_finish("rice")


def daikon():
    """A pulled daikon: the long white root tapering to a fine tail, pale green at its shoulder, a few fine hair roots,
    the fresh lobed leaves fanning from its crown; lying at a slant."""
    rnd = _plant_start(31)
    prof = [(0.0, 0.0), (0.006, 0.03), (0.022, 0.1), (0.04, 0.2), (0.052, 0.3), (0.056, 0.38), (0.05, 0.42), (0.03, 0.44),
            (0.0, 0.445)]
    o = k.lathe("DaikonRoot", prof, (0, 0, 0), cp._mat(), verts=22)
    o["vgrad"] = [*rgb(246, 244, 234), *rgb(176, 206, 136), 0.3, 0.44]
    cp.part(o, cp.WHITE)
    for i in range(4):  # (hair roots)
        z = 0.08 + i * 0.07
        a = i * 2.1
        cp.stem(f"Hair{i}", (math.cos(a) * 0.03, math.sin(a) * 0.03, z), (math.cos(a) * 0.07, math.sin(a) * 0.07, z - 0.03),
                0.0015, 0.001, rgb(236, 230, 214), verts=5)
    greens = (rgb(72, 136, 66), rgb(84, 148, 70), rgb(64, 126, 62))
    for i in range(6):
        cp.pinnate(f"Leaf{i}", (0, 0, 0.44), i * math.tau / 6 + rnd.uniform(-0.2, 0.2), 0.35 + rnd.uniform(-0.1, 0.1),
                   0.2 * rnd.uniform(0.85, 1.05), greens[i % 3], bend=0.4, pairs=4, rnd=rnd)
    _plant_finish("daikon", tilt=1.0)


def dango():
    """Hanami dango: three soft rice dumplings (pink, white, green) on a split-bamboo skewer, each a little flattened
    where it presses its neighbour, a faint dusting of rice flour."""
    rnd = _plant_start(33)
    cp.stem("Skewer", (0, 0, -0.02), (0, 0, 0.42), 0.006, 0.005, rgb(214, 186, 132), verts=6, curve=False)
    for i, c in enumerate((rgb(238, 178, 186), rgb(246, 242, 230), rgb(160, 196, 120))):
        z = 0.07 + i * 0.105
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=16, radius=0.058, location=(0, 0, z))
        b = bpy.context.active_object
        b.name = f"Dango{i}"
        b.scale = (1.0, 1.0, 0.9)
        for v in b.data.vertices:  # (hand-rolled: not a perfect ball)
            v.co *= 1.0 + 0.03 * noise.noise(v.co * 18.0 + Vector((i, 0, 0)))
        for f in b.data.polygons:
            f.use_smooth = True
        b.data.materials.append(cp._mat())
        cp.part(b, c)
    _plant_finish("dango", tilt=0.5)


def ayu():
    """A sweetfish (ayu): a slim olive-brown back fading to a silver belly, the yellow mark behind the gill, the small
    fins and the forked tail, a dark eye; seen swimming (on its belly)."""
    _plant_start(35)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    for v in bm.verts:  # (a fish body: long, flat sided, the head blunt, thin toward the tail)
        x = v.co.x
        t = (x + 1.0) / 2.0  # 0 tail .. 1 head
        girth = math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.8
        v.co = Vector((x * 0.17, v.co.y * 0.03 * girth, v.co.z * 0.045 * girth + 0.06))
    me = bpy.data.meshes.new("Body")
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new("Body", me)
    bpy.context.scene.collection.objects.link(body)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(cp._mat())
    body["vgrad"] = [*rgb(222, 226, 222), *rgb(118, 112, 70), 0.035, 0.09]
    cp.part(body, rgb(200, 200, 190))
    fin = rgb(150, 140, 100)
    for name, pts in (("Tail", [(-0.165, 0, 0.06), (-0.23, 0, 0.1), (-0.205, 0, 0.06), (-0.23, 0, 0.02)]),
                      ("Dorsal", [(0.0, 0, 0.1), (0.05, 0, 0.13), (0.06, 0, 0.1)]),
                      ("Anal", [(-0.06, 0, 0.022), (-0.03, 0, 0.0), (-0.01, 0, 0.024)])):
        m2 = bpy.data.meshes.new(name)
        m2.from_pydata(pts, [], [list(range(len(pts)))])
        o = bpy.data.objects.new(name, m2)
        bpy.context.scene.collection.objects.link(o)
        m2.materials.append(cp._mat())
        sol = o.modifiers.new("T", "SOLIDIFY")
        sol.thickness = 0.004
        cp.part(o, fin)
    spot = k.blob("GillMark", (0.03, 0.062, 0.02), (0.09, 0, 0.065), cp._mat(), subdiv=1)
    cp.part(spot, rgb(224, 190, 80))
    for side in (-1, 1):
        eye = k.blob(f"Eye{side}", (0.016, 0.01, 0.016), (0.135, side * 0.019, 0.068), cp._mat(), subdiv=1)
        cp.part(eye, rgb(30, 28, 26))
    _plant_finish("ayu")


def wood():
    """Firewood: four split logs, each its own thickness, bark on, pale end grain with rings, tied with a straw rope."""
    k.reset()
    rnd = random.Random(37)
    barks = rp.shades("LogBark", rp.BARK, rnd, 3, 0.05)
    ends = rp.shades("LogEnd", rp.END_GRAIN, rnd, 3, 0.05)
    for i, (x, z) in enumerate(((-0.06, 0.055), (0.06, 0.055), (0.0, 0.15), (0.12, 0.15))):
        r = rnd.uniform(0.05, 0.062)
        rp.log("LogSplit", (x - 0.02, -0.2, z), (x + 0.02, 0.2, z), r, rnd.choice(barks), rnd.choice(ends), rnd)
    rope = k.mat("Rope", rgb(196, 168, 110))
    for y in (-0.1, 0.1):
        rp.rope_ring(f"Tie{y}", (0.03, y, 0.11), 0.115, 0.007, rope, axis="y")
    rp.st.finish("wood", OUT)  # (joins by material; no export there)
    _export("wood")


def fertilizer():
    """A sack of compost: a woven straw-coloured sack slumped a little, its top rolled open, dark crumbly compost
    heaped inside, a rope round its neck."""
    k.reset()
    rnd = random.Random(39)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
    for v in bm.verts:
        c = v.co
        c.z = c.z + 0.5
        h = c.z  # 0 bottom .. 1 top
        sag = 0.82 + 0.3 * math.sin(math.pi * min(1.0, h * 1.15)) - 0.22 * max(0.0, h - 0.75) * 4.0  # (full belly, gathered neck)
        c.x *= 0.26 * sag
        c.y *= 0.21 * sag
        c.z *= 0.36
        c += Vector((0, 0, 0)) + 0.012 * Vector((noise.noise(c * 14), noise.noise(c * 14 + Vector((5, 0, 0))), 0))
    me = bpy.data.meshes.new("Sack")
    bm.to_mesh(me)
    bm.free()
    sack = bpy.data.objects.new("Sack", me)
    bpy.context.scene.collection.objects.link(sack)
    sm = sack.modifiers.new("Soft", "SUBSURF")
    sm.levels = sm.render_levels = 2
    me.materials.append(k.mat("StrawSack", rgb(196, 168, 118)))
    k.blob("Compost", (0.16, 0.13, 0.07), (0, 0, 0.36), k.mat("SoilCompost", rgb(78, 58, 40)), subdiv=2)
    for i in range(14):  # (crumbs on top)
        k.blob("Crumb", (0.025, 0.02, 0.018), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.05, 0.05), 0.39 + rnd.uniform(0, 0.02)),
               k.mat("SoilCompost", rgb(70, 52, 36)), subdiv=1)
    rp.rope_ring("Neck", (0, 0, 0.31), 0.085, 0.008, k.mat("Rope", rgb(170, 140, 90)))
    _export("fertilizer")


def _ring(name, radius, r, z, mat, n=48):
    """A thin raised ring (a coin's rim) lying flat at height z."""
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=r, major_segments=n, minor_segments=6, location=(0, 0, z))
    o = bpy.context.active_object
    o.name = name
    o.scale = (1, 1, 0.6)
    o.data.materials.append(mat)
    return o


def coin():
    """A mon coin: a cast round brass coin with its square hole, a raised rim round the edge and the hole, four
    characters' worth of worn relief, darker in the hollows; standing a little tilted."""
    k.reset()
    brass = k.mat("MetalBrass", rgb(196, 156, 70))
    bm = bmesh.new()
    outer, hole, n = 0.15, 0.04, 48
    top, bot = [], []
    for z, lst in ((0.012, top), (-0.012, bot)):
        ring_o = [bm.verts.new((math.cos(i / n * math.tau) * outer, math.sin(i / n * math.tau) * outer, z)) for i in range(n)]
        ring_i = []
        for i in range(n):  # (the square hole: the inner ring follows a square)
            a = i / n * math.tau
            d = hole / max(abs(math.cos(a)), abs(math.sin(a)))
            ring_i.append(bm.verts.new((math.cos(a) * d, math.sin(a) * d, z)))
        lst.append((ring_o, ring_i))
    for (o, i_) in top + bot:
        for j in range(n):
            bm.faces.new((o[j], o[(j + 1) % n], i_[(j + 1) % n], i_[j]))
    (to, ti), (bo, bi) = top[0], bot[0]
    for j in range(n):
        bm.faces.new((to[j], bo[j], bo[(j + 1) % n], to[(j + 1) % n]))
        bm.faces.new((ti[(j + 1) % n], bi[(j + 1) % n], bi[j], ti[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("Coin")
    bm.to_mesh(me)
    bm.free()
    c = bpy.data.objects.new("Coin", me)
    bpy.context.scene.collection.objects.link(c)
    me.materials.append(brass)
    bv = c.modifiers.new("Edge", "BEVEL")
    bv.width = 0.004
    bv.segments = 2
    rim_mat = k.mat("MetalBrassDark", rgb(150, 112, 48))
    for r_ in (outer - 0.008, hole * 1.42 + 0.01):  # (the raised rims, slightly darker: rings)
        _ring("Rim", r_, 0.006, 0.014, rim_mat)
    rnd_g = random.Random(3)
    for q in range(4):  # (the four characters in worn relief round the hole: a few strokes each)
        a = q * math.pi / 2
        cx, cy = math.cos(a) * 0.088, math.sin(a) * 0.088
        for st_ in range(4):
            horiz = rnd_g.random() < 0.5
            size = (rnd_g.uniform(0.018, 0.034), 0.005, 0.004) if horiz else (0.005, rnd_g.uniform(0.018, 0.034), 0.004)
            do.ebox(f"Stroke{q}{st_}", size, (cx + rnd_g.uniform(-0.01, 0.01), cy + rnd_g.uniform(-0.01, 0.01), 0.014), rim_mat,
                    rot=(0, 0, a))
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = c
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.rotation_euler = (math.radians(62), 0, math.radians(-20))  # (standing, a little turned)
    whole.location.z = 0.14
    _export("coin")


TESTS = {f.__name__: f for f in (rice, daikon, dango, ayu, wood, fertilizer, coin)}


# --- the shared builders (every part painted by crop_plants' light: one look for all the goods) ----------------------

def M():
    return cp._mat()


def P(o, c):
    cp.part(o, c)
    return o


def ball(name, r, loc, c, sc=(1.0, 1.0, 1.0), bump=0.0, seed=0, segs=24):
    """A round thing (fruit, an egg, a dumpling): a sphere scaled, a little uneven if `bump`."""
    segs = max(segs, min(64, int(r * max(sc) * 520)))  # (D302: big ones round, never faceted)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=max(8, segs // 2), radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    for v in o.data.vertices:
        v.co = Vector((v.co.x * sc[0], v.co.y * sc[1], v.co.z * sc[2]))
        if bump:
            v.co *= 1.0 + bump * noise.noise(v.co * (6.0 / max(r, 0.01)) + Vector((seed, seed * 0.7, 0)))
    for f in o.data.polygons:
        f.use_smooth = True
    o.data.materials.append(M())
    if bump:
        pat(o, "mottle", amp=0.06, f=40.0 / max(r, 0.02) * 0.1)
    return P(o, c)


def lath(name, prof, loc, c, verts=32):
    o = k.lathe(name, prof, loc, M(), verts=verts)
    for f in o.data.polygons:
        f.use_smooth = True
    return P(o, c)


def box(name, size, loc, c, bevel=0.01, rot=(0, 0, 0)):
    return P(k.box(name, size, loc, M(), bevel=bevel, rot=rot, segments=2), c)


def cyl(name, r, depth, loc, c, verts=24, r2=None, rot=(0, 0, 0)):
    return P(k.cyl(name, r, depth, loc, M(), verts=verts, r2=r2, rot=rot), c)


def rod(name, a, b, r, c, curve=False, wood=False):
    cp.stem(name, a, b, r / cp.CHUBBY_STEM, r * 0.9 / cp.CHUBBY_STEM, c, verts=8, curve=curve)
    o = cp.PARTS[-1][0]
    if wood:  # (D302: wood grain along it)
        d = Vector(b) - Vector(a)
        ax = "x" if abs(d.x) >= max(abs(d.y), abs(d.z)) else ("y" if abs(d.y) >= abs(d.z) else "z")
        pat(o, "grain", axis=ax)
    return o


def blade(name, outline, thick, c, loc=(0, 0, 0), rot=(0, 0, 0), kind="metal", bevel=0.002, **kw):
    """A flat cut shape (an axe head, a saw or sickle blade, a fan rib): its outline (x, z) in the XZ plane, thick
    along Y, edges softened; patterned (metal by default)."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x, 0.0, z) for x, z in outline], [], [list(range(len(outline)))])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = rot
    sol = o.modifiers.new("T", "SOLIDIFY")
    sol.thickness = thick
    sol.offset = 0.0
    if bevel:
        bv = o.modifiers.new("B", "BEVEL")
        bv.width = bevel
        bv.segments = 2
    me.materials.append(M())
    pat(o, kind, **kw)
    return P(o, c)


def grains(name, pts, size, c, rnd, jitter=0.12):
    """Many small grains in one mesh (rice on a rice ball, sesame, salt): each its own size, turn and shade."""
    bm = bmesh.new()
    cl = bm.loops.layers.color.new("Shade")
    from mathutils import Matrix, Euler
    for p_ in pts:
        s_ = size * rnd.uniform(0.8, 1.2)
        m_ = Matrix.Translation(p_) @ Euler((rnd.uniform(0, 3), rnd.uniform(0, 3), rnd.uniform(0, 3))).to_matrix().to_4x4() \
            @ Matrix.Diagonal((s_ * 1.7, s_, s_, 1.0))
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0, matrix=m_)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    pat(o, "mottle", amp=jitter, f=300.0)
    return P(o, c)


def surface_points(o, n, rnd, above=-1.0):
    """n points spread over a part's surface (its vertices, shuffled), optionally only above a height."""
    mw = o.matrix_world
    vs = [mw @ v.co for v in o.data.vertices if (mw @ v.co).z > above]
    rnd.shuffle(vs)
    return vs[:n]


def leaf(name, base, yaw, tilt, length, width, c, bend=0.4):
    cp.leaf(name, base, yaw, tilt, length, width, c, bend=bend)


GLAZE_WHITE = rgb(236, 232, 220)
GLAZE_INDIGO = rgb(58, 76, 120)
GLAZE_CELADON = rgb(150, 178, 150)
GLAZE_BROWN = rgb(122, 82, 54)
LACQUER_RED = rgb(150, 40, 34)
LACQUER_BLACK = rgb(34, 28, 26)
WOODC = rgb(168, 124, 80)
BAMBOO = rgb(206, 182, 120)
RICE = rgb(248, 246, 238)
NORI = rgb(34, 46, 34)
BROWN_GLAZE = rgb(150, 88, 40)


def bowl(r=0.15, h=0.1, glaze=GLAZE_INDIGO, inside=GLAZE_WHITE, z=0.0):
    """A glazed ceramic bowl on its foot ring (outside one glaze, inside pale). Returns the height of its contents."""
    o = lath("Bowl", [(0.0, 0.0), (r * 0.4, 0.0), (r * 0.42, 0.016), (r * 0.5, 0.018), (r * 0.82, h * 0.45), (r, h), (r * 0.985, h)],
             (0, 0, z), glaze, verts=48)
    pat(o, "glaze", rim=z + h, foot=z + 0.016, rimc=tuple(Vector(glaze).lerp(Vector((0.9, 0.86, 0.8)), 0.5)))
    pat(cyl("BowlIn", r * 0.96, 0.002, (0, 0, z + h + 0.001), inside, verts=48), "glaze")  # (its mouth: the contents sit on it)
    return z + h + 0.003


def plate(r=0.17, c=GLAZE_WHITE, z=0.0, rim=0.028):
    o = lath("Plate", [(0.0, 0.0), (r * 0.55, 0.0), (r * 0.57, 0.008), (r * 0.9, rim * 0.7), (r, rim), (r * 0.96, rim + 0.004),
                       (r * 0.6, 0.014), (0.0, 0.014)], (0, 0, z), c, verts=48)
    pat(o, "glaze", rim=z + rim + 0.004, foot=z + 0.008, rimc=tuple(Vector(c).lerp(Vector((0.9, 0.86, 0.8)), 0.4)))
    return z + 0.014


def tray(w=0.36, d=0.24, c=LACQUER_BLACK, z=0.0):
    k_ = "grain" if c == WOODC or c[0] > 0.5 else "glaze"
    pat(box("Tray", (w, d, 0.02), (0, 0, z + 0.01), c, bevel=0.006), k_, axis="x")
    for sx in (-1, 1):
        pat(box("TrayRim", (0.012, d, 0.03), (sx * (w / 2 - 0.006), 0, z + 0.025), c, bevel=0.004), k_, axis="y")
    for sy in (-1, 1):
        pat(box("TrayRim", (w, 0.012, 0.03), (0, sy * (d / 2 - 0.006), z + 0.025), c, bevel=0.004), k_, axis="x")
    return z + 0.02


def cup(r=0.075, h=0.1, c=GLAZE_CELADON, liquid=None, z=0.0):
    """A yunomi tea cup, a little wider at the lip, its drink just below."""
    pat(lath("Cup", [(0.0, 0.0), (r * 0.8, 0.0), (r * 0.82, 0.01), (r * 0.9, 0.012), (r, h), (r * 0.96, h)], (0, 0, z), c, verts=40),
        "glaze", rim=z + h, foot=z + 0.01)
    if liquid:
        cyl("Drink", r * 0.93, 0.003, (0, 0, z + h + 0.002), liquid, verts=28)
    return z + h + 0.003


def broth(r, z, c, rnd=None):
    """Broth: its colour deeper toward the middle, and little rounds of oil floating on it."""
    pat(cyl("Broth", r, 0.006, (0, 0, z), c, verts=48), "mottle", amp=0.08, f=25.0)
    rnd = rnd or random.Random(9)
    for i in range(14):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.0, r * 0.85)
        pat(cyl("Oil", rnd.uniform(0.003, 0.008), 0.001, (math.cos(a) * d, math.sin(a) * d, z + 0.0035),
                tuple(Vector(c) * 1.25), verts=12), "none")


def noodles(r, z, c, n=60, thick=0.0045, rnd=None, flat=False):
    """A tangle of noodles over the broth: each one a curving strand."""
    rnd = rnd or random.Random(5)
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.0, r * 0.75)
        p0 = Vector((math.cos(a) * d, math.sin(a) * d, z + 0.004))
        b = a + rnd.uniform(1.2, 2.6)
        p2 = Vector((math.cos(b) * r * rnd.uniform(0.3, 0.85), math.sin(b) * r * rnd.uniform(0.3, 0.85), z + 0.004))
        mid = (p0 + p2) / 2 + Vector((0, 0, rnd.uniform(0.008, 0.02)))
        pts = [tuple(p0), tuple(mid), tuple(p2)]
        rr = thick * (1.6 if flat else 1.0)
        st_ = cp.stem(f"Noodle{i}", pts[0], pts[1], rr, rr, c, verts=6, curve=False)
        cp.stem(f"Noodle{i}b", pts[1], pts[2], rr, rr, c, verts=6, curve=False)


def scallions(z, r, rnd, n=16):
    """Sliced green onion: small rings, green outside, pale inside, each a little tilted."""
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, r)
        rr = rnd.uniform(0.005, 0.008)
        bpy.ops.mesh.primitive_torus_add(major_radius=rr, minor_radius=rr * 0.35, major_segments=14, minor_segments=6,
                                         location=(math.cos(a) * d, math.sin(a) * d, z + 0.012),
                                         rotation=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 0))
        o = bpy.context.active_object
        o.data.materials.append(M())
        o["vgrad"] = [*rgb(206, 226, 170), *rgb(70, 140, 60), z + 0.012 - rr * 0.2, z + 0.012 + rr * 0.3]
        P(o, rgb(90, 150, 70))


def skewer(a, b):
    rod("Skewer", a, b, 0.004, BAMBOO, wood=True)


def skewer_part():
    return [o for o, _ in cp.PARTS if o.name.startswith("Skewer")][-1]


def fish(name, length=0.34, height=0.09, back=rgb(118, 112, 70), belly=rgb(222, 226, 222), fin=rgb(150, 140, 100),
         z=0.06, mark=None, flat=0.03, tail=1.0):
    """A fish seen swimming: a long flat-sided body, its back colour fading to the belly, the fins and forked tail, a
    dark eye; `mark` (colour) behind the gill."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    L = length / 2
    for v in bm.verts:
        x = v.co.x
        t = (x + 1.0) / 2.0
        girth = math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.8
        v.co = Vector((x * L, v.co.y * flat * girth, v.co.z * height / 2 * girth + z))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(body)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    body["vgrad"] = [*belly, *back, z - height * 0.2, z + height * 0.45]
    P(body, belly)
    pat(body, "scales", f=110.0 / max(0.5, length / 0.34), mid=z + height * 0.05, gill=L * 0.55)
    tl = L * 0.4 * tail
    for nm, pts in (("Tail", [(-L * 0.95, 0, z), (-L - tl, 0, z + height * 0.55), (-L - tl * 0.7, 0, z), (-L - tl, 0, z - height * 0.55)]),
                    ("Dorsal", [(-L * 0.05, 0, z + height * 0.45), (L * 0.25, 0, z + height * 0.8), (L * 0.32, 0, z + height * 0.42)]),
                    ("Anal", [(-L * 0.4, 0, z - height * 0.42), (-L * 0.25, 0, z - height * 0.7), (-L * 0.1, 0, z - height * 0.42)])):
        m2 = bpy.data.meshes.new(nm)
        m2.from_pydata(pts, [], [list(range(len(pts)))])
        o = bpy.data.objects.new(nm, m2)
        bpy.context.scene.collection.objects.link(o)
        m2.materials.append(M())
        sol = o.modifiers.new("T", "SOLIDIFY")
        sol.thickness = 0.004
        P(o, fin)
        root = pts[0] if nm != "Tail" else pts[0]
        pat(o, "rays", ox=root[0], oz=root[2], n=38.0)
    for side in (-1, 1):  # (the pectoral fins behind the gills)
        m3 = bpy.data.meshes.new("Pectoral")
        m3.from_pydata([(L * 0.5, side * flat * 0.8, z - height * 0.1), (L * 0.3, side * flat * 1.6, z - height * 0.3),
                        (L * 0.38, side * flat * 1.4, z - height * 0.05)], [], [[0, 1, 2]])
        o3 = bpy.data.objects.new("Pectoral", m3)
        bpy.context.scene.collection.objects.link(o3)
        m3.materials.append(M())
        o3.modifiers.new("T", "SOLIDIFY").thickness = 0.003
        pat(P(o3, fin), "rays", ox=L * 0.5, oz=z - height * 0.1, n=30.0)
    if mark:
        P(k.blob("Mark", (length * 0.09, flat * 2.1, height * 0.22), (L * 0.45, 0, z + height * 0.05), M(), subdiv=1), mark)
    for side in (-1, 1):  # (the eye: a pale ring round a dark pupil, and its glint)
        ex, ey, ez = L * 0.78, side * flat * 0.66, z + height * 0.1
        ball(f"Iris{side}", height * 0.11, (ex, ey, ez), rgb(214, 196, 150), sc=(1.0, 0.35, 1.0))
        ball(f"Pupil{side}", height * 0.065, (ex, ey + side * 0.003, ez), rgb(16, 14, 14), sc=(1.0, 0.4, 1.0))
        pat(ball(f"Glint{side}", height * 0.02, (ex + height * 0.03, ey + side * 0.005, ez + height * 0.03), rgb(250, 250, 250)), "none")
    return body


def twig_with_fruit(rnd, fruit_r, colour, n=2, sc=(1.0, 1.0, 0.88), calyx=rgb(70, 90, 50), leaves=3, leaf_c=rgb(72, 120, 60),
                    shine_seed=0):
    """Fruit on a short twig with its leaves (as picked from the tree)."""
    tz = fruit_r * sc[2] * 2 + 0.035  # (the twig just above the fruit: short stalks)
    rod("Twig", (-0.14, 0.0, tz - 0.01), (0.12, 0.0, tz + 0.02), 0.008, rgb(104, 76, 52))
    step = min(0.13, fruit_r * 2.1)
    for i in range(n):
        x = -step * (n - 1) / 2 + i * step
        fo = ball(f"Fruit{i}", fruit_r, (x, (i % 2) * 0.02, fruit_r * sc[2] + 0.005), colour, sc=sc, bump=0.015, seed=i + shine_seed)
        fo["vgrad"] = [*tuple(Vector(colour) * 0.82), *tuple(Vector(colour).lerp(Vector((1.0, 0.9, 0.6)), 0.18)), 0.0, fruit_r * 2]
        pat(fo, "speckle", f=380.0, dark=tuple(Vector(colour) * 0.72), seed=i)
        rod(f"Stalk{i}", (x, 0, fruit_r * sc[2] * 2), (x + 0.005, 0, tz), 0.004, rgb(96, 80, 50))
        if calyx:
            for c_ in range(4):
                leaf(f"Calyx{i}{c_}", (x, 0, fruit_r * sc[2] * 1.95), c_ * math.pi / 2 + 0.4, 0.1, fruit_r * 0.6, fruit_r * 0.35, calyx,
                     bend=0.2)
    for j in range(leaves):
        leaf(f"Leaf{j}", (0.02 + j * 0.05, 0, tz + 0.01), 0.3 + j * 1.9, 0.45, 0.15, 0.075, leaf_c, bend=0.5)


# --- fruit -------------------------------------------------------------------------------------------------------------

def persimmon():
    rnd = _plant_start(41)
    twig_with_fruit(rnd, 0.075, rgb(234, 112, 34), n=2, sc=(1.0, 1.0, 0.78), calyx=rgb(86, 96, 50))
    _plant_finish("persimmon")


def mikan():
    rnd = _plant_start(42)
    twig_with_fruit(rnd, 0.07, rgb(246, 140, 30), n=2, sc=(1.0, 1.0, 0.86), calyx=None)
    _plant_finish("mikan")


def ume():
    rnd = _plant_start(43)
    twig_with_fruit(rnd, 0.045, rgb(190, 204, 86), n=3, sc=(1.0, 1.0, 1.0), calyx=None, leaf_c=rgb(80, 126, 64))
    _plant_finish("ume")


def yusura():
    rnd = _plant_start(44)
    rod("Twig", (-0.14, 0.0, 0.14), (0.12, 0.0, 0.16), 0.007, rgb(104, 76, 52))
    for i in range(5):
        x = -0.1 + i * 0.05
        zz = 0.05 + (i % 2) * 0.03
        ball(f"Cherry{i}", 0.03, (x, (i % 2) * 0.02, zz), rgb(212, 28, 36), bump=0.01, seed=i)
        rod(f"Stalk{i}", (x, (i % 2) * 0.02, zz + 0.028), (x * 0.4, 0, 0.15), 0.0025, rgb(110, 120, 60))
    for j in range(3):
        leaf(f"Leaf{j}", (0.0 + j * 0.05, 0, 0.16), 0.3 + j * 2.0, 0.5, 0.15, 0.07, rgb(76, 124, 62))
    _plant_finish("yusura")


def kuwa():
    """Mulberries: a few long berries made of many tiny dark-purple drupelets, on a twig with a toothed leaf."""
    rnd = _plant_start(45)
    rod("Twig", (-0.14, 0.0, 0.17), (0.12, 0.0, 0.19), 0.007, rgb(104, 76, 52))
    for i in range(3):
        x = -0.07 + i * 0.07
        for d_ in range(16):
            zz = 0.04 + (d_ // 4) * 0.022
            a = (d_ % 4) * math.pi / 2 + (d_ // 4) * 0.6
            ball(f"Drupe{i}_{d_}", 0.012, (x + math.cos(a) * 0.012, math.sin(a) * 0.012, zz), rgb(72, 20, 52) if i else rgb(150, 30, 60),
                 segs=10)
        rod(f"Stalk{i}", (x, 0, 0.12), (x * 0.5, 0, 0.18), 0.003, rgb(110, 120, 60))
    leaf("Leaf", (0.03, 0, 0.19), 0.5, 0.45, 0.2, 0.12, rgb(74, 122, 60))
    _plant_finish("kuwa")


def cucumber():
    """Two fresh cucumbers, dark green with pale ribs and tiny bumps, a dried flower at one end, a curled tendril."""
    rnd = _plant_start(46)
    for i, (x, yaw) in enumerate(((-0.04, 0.2), (0.05, -0.15))):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1.0)
        for v in bm.verts:
            t = (v.co.x + 1) / 2
            g = 0.035 * (0.7 + 0.3 * math.sin(math.pi * t))
            v.co = Vector((v.co.x * 0.2, v.co.y * g, v.co.z * g + 0.04)) * (1.0 + 0.04 * noise.noise(v.co * 40))
        me = bpy.data.meshes.new("Cucumber")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("Cucumber", me)
        bpy.context.scene.collection.objects.link(o)
        o.location = (x, i * 0.05, i * 0.03)
        o.rotation_euler = (0, 0, yaw)
        for f in me.polygons:
            f.use_smooth = True
        me.materials.append(M())
        o["vgrad"] = [*rgb(40, 92, 40), *rgb(74, 128, 60), 0.0, 0.08]
        P(o, rgb(50, 100, 46))
        ball(f"Flower{i}", 0.01, (x + 0.2 * math.cos(yaw), i * 0.05 + 0.2 * math.sin(yaw), 0.04 + i * 0.03), rgb(232, 200, 80))
    leaf("Leaf", (-0.1, 0.08, 0.02), 2.4, 0.15, 0.2, 0.17, rgb(70, 124, 58), bend=0.3)
    _plant_finish("cucumber")


# --- the waters' catch ---------------------------------------------------------------------------------------------------

def carp():
    _plant_start(51)
    fish("Carp", length=0.36, height=0.12, back=rgb(150, 96, 46), belly=rgb(232, 196, 130), fin=rgb(190, 120, 60), flat=0.045)
    for side in (-1, 1):  # (barbels)
        rod(f"Barbel{side}", (0.17, side * 0.02, 0.05), (0.2, side * 0.03, 0.03), 0.002, rgb(170, 120, 70))
    _plant_finish("carp")


def tai():
    _plant_start(52)
    fish("Tai", length=0.32, height=0.15, back=rgb(214, 70, 72), belly=rgb(246, 200, 196), fin=rgb(220, 96, 90), z=0.09, flat=0.04)
    _plant_finish("tai")


def ayu_catch():
    _plant_start(53)
    fish("Ayu", mark=rgb(224, 190, 80))
    _plant_finish("ayu")


def tako():
    """An octopus: a soft rounded head, eight curling arms with pale suckers underneath, reddish brown."""
    rnd = _plant_start(54)
    ball("Head", 0.07, (0, 0.02, 0.13), rgb(176, 70, 60), sc=(1.0, 1.1, 1.25), bump=0.03)
    for i in range(8):
        a = i * math.tau / 8
        pts = [Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.07))]
        for s_ in range(1, 6):
            r_ = 0.03 + s_ * 0.03
            pts.append(Vector((math.cos(a + s_ * 0.25) * r_, math.sin(a + s_ * 0.25) * r_, 0.06 - s_ * 0.01 + (0.015 if s_ == 5 else 0))))
        for s_ in range(5):
            w = 0.018 * (1.0 - s_ / 6.0)
            cp.stem(f"Arm{i}_{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), w, w * 0.85, rgb(186, 82, 70), verts=8, curve=False)
            ball(f"Sucker{i}_{s_}", w * 0.4, tuple((pts[s_] + pts[s_ + 1]) / 2 - Vector((0, 0, w * 0.7))), rgb(236, 200, 186), segs=8)
    for side in (-1, 1):
        ball(f"Eye{side}", 0.012, (side * 0.035, -0.045, 0.12), rgb(40, 34, 30))
    _plant_finish("tako")


def shijimi():
    """Shijimi clams: a little heap of small dark shells, ridged, with their olive-gold sheen, two open."""
    rnd = _plant_start(55)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.08)
        zz = 0.02 + (0.025 if i > 5 else 0)
        o = ball(f"Shell{i}", 0.032, (math.cos(a) * d, math.sin(a) * d, zz), rgb(70, 62, 40), sc=(1.0, 0.45, 0.85), bump=0.02, seed=i)
        o.rotation_euler = (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), rnd.uniform(0, math.tau))
        o["vgrad"] = [*rgb(48, 42, 30), *rgb(132, 118, 64), zz - 0.02, zz + 0.03]
    _plant_finish("shijimi")


def nori():
    """Nori: a stack of dark green-black sheets, the top one a little lifted, with their fine paper texture."""
    rnd = _plant_start(56)
    for i in range(5):
        box(f"Sheet{i}", (0.3, 0.22, 0.004), (rnd.uniform(-0.006, 0.006), rnd.uniform(-0.006, 0.006), 0.004 + i * 0.006), NORI,
            bevel=0.001, rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    box("Top", (0.3, 0.22, 0.004), (0.02, 0.0, 0.05), rgb(46, 60, 42), bevel=0.001, rot=(0.25, 0, 0.1))
    _plant_finish("nori")


# --- materials and tools -----------------------------------------------------------------------------------------------

def stone():
    k.reset()
    rnd = random.Random(61)
    mats = rp.shades("Stone", rp.STONES, rnd, 3, 0.05)
    rp.rock("Rock", (0.26, 0.2, 0.18), (0.0, 0.0, 0.0), mats[0], rnd, sink=0.0)
    rp.rock("Rock", (0.16, 0.14, 0.12), (0.14, -0.08, 0.0), mats[1], rnd, sink=0.0)
    rp.rock("Rock", (0.12, 0.1, 0.09), (-0.12, -0.1, 0.0), mats[2], rnd, sink=0.0)
    _export("stone")


def bamboo_mat():
    k.reset()
    rnd = random.Random(62)
    mats = rp.shades("Bamboo", rgb(180, 170, 96), rnd, 3, 0.05)
    for i, (x, z) in enumerate(((-0.05, 0.03), (0.0, 0.03), (0.05, 0.03), (-0.025, 0.075), (0.025, 0.075))):
        rp.bamboo("Pole", (x - 0.03, -0.24, z), (x + 0.03, 0.24, z), 0.025, mats, rnd)
    rope = k.mat("Rope", rgb(186, 160, 106))
    for y in (-0.13, 0.13):
        rp.rope_ring(f"Tie{y}", (0.0, y, 0.055), 0.085, 0.006, rope, axis="y")
    rp.st.finish("bamboo", OUT)
    _export("bamboo")


def plank():
    k.reset()
    rnd = random.Random(63)
    mats = rp.shades("Plank", rgb(196, 150, 100), rnd, 4, 0.05)
    for i in range(4):
        rp.plank("Plank", (0.44, 0.1, 0.022), (rnd.uniform(-0.01, 0.01), -0.11 + (i % 2) * 0.115 if i < 2 else -0.05 + (i % 2) * 0.11,
                                                 0.012 + (i // 2) * 0.024), mats, rnd, rot=(0, 0, 0.0 if i < 2 else 0.12))
    _export("plank")


def nail():
    """Forged nails: square-shanked, tapering, flat-headed, dark iron with rust at the tips; a few lying, one standing."""
    _plant_start(64)
    iron = rgb(70, 68, 66)
    for i in range(5):  # (lying side by side, each a little turned)
        a = 0.45 + (i - 2) * 0.06
        d = Vector((math.cos(a), math.sin(a), 0.0))
        c = Vector((-0.02 + i * 0.012, -0.08 + i * 0.04, 0.008))
        box(f"Shank{i}", (0.17, 0.011, 0.011), tuple(c), iron, bevel=0.002, rot=(0, 0, a))
        box(f"Head{i}", (0.008, 0.03, 0.03), tuple(c + d * 0.088), rgb(84, 80, 76), bevel=0.003, rot=(0, 0, a))
        cyl(f"Tip{i}", 0.006, 0.02, tuple(c - d * 0.094), rgb(150, 90, 50), r2=0.001, rot=(0, math.pi / 2, a + math.pi))
    _plant_finish("nail")


def rope():
    """A coil of straw rope (two twisted strands), its loose end hanging out."""
    k.reset()
    m = k.mat("Rope", rgb(196, 168, 110))
    for ring in range(4):
        rp.rope_ring(f"Coil{ring}", (0, 0, 0.02 + ring * 0.022), 0.12 - ring * 0.004, 0.011, m, n=26)
    for ring in range(2):
        rp.rope_ring(f"CoilIn{ring}", (0, 0, 0.02 + ring * 0.022), 0.095, 0.011, m, n=24)
    rp.strand("End", (0.12, 0.0, 0.05), (0.2, -0.08, 0.01), 0.011, m)
    rp.st.finish("rope", OUT)
    _export("rope")


def land_deed():
    """A land deed: a rolled washi scroll on wooden rollers, half open, ink columns and a red seal showing."""
    _plant_start(65)
    box("Paper", (0.28, 0.2, 0.003), (0.02, 0.0, 0.03), rgb(240, 230, 206), bevel=0.001, rot=(0.12, 0, 0))
    cyl("Roll", 0.028, 0.24, (-0.13, 0.0, 0.03), rgb(234, 222, 196), rot=(math.pi / 2, 0, 0))
    for sy in (-1, 1):
        cyl("Knob", 0.012, 0.03, (-0.13, sy * 0.13, 0.03), rgb(110, 70, 40), rot=(math.pi / 2, 0, 0))
    for c_ in range(6):
        box("Ink", (0.006, 0.12, 0.001), (-0.06 + c_ * 0.035, 0.0, 0.04 + 0.008 * c_ * 0.12), rgb(40, 36, 34), bevel=0.0005, rot=(0.12, 0, 0))
    box("Seal", (0.04, 0.04, 0.001), (0.12, 0.05, 0.05), rgb(196, 40, 34), bevel=0.002, rot=(0.12, 0, 0))
    _plant_finish("land_deed")


def axe():
    _plant_start(66)
    rod("Handle", (-0.14, 0.0, 0.02), (0.1, 0.0, 0.34), 0.016, WOODC, wood=True)
    # (the head: an eye round the handle, the cheek widening to a curved bit, the edge ground bright)
    head = [(-0.025, -0.022), (0.02, -0.02), (0.06, -0.05), (0.085, -0.06), (0.095, -0.02), (0.095, 0.03), (0.085, 0.07),
            (0.06, 0.06), (0.02, 0.025), (-0.025, 0.025), (-0.035, 0.0)]
    blade("Head", head, 0.022, rgb(84, 86, 90), loc=(0.09, 0.0, 0.32), rot=(0, 0.65 - math.pi / 2, 0), rust=True, bevel=0.004)
    blade("Edge", [(0.085, -0.06), (0.098, -0.02), (0.098, 0.03), (0.088, 0.072), (0.08, 0.06), (0.088, 0.03), (0.088, -0.02),
                   (0.078, -0.05)], 0.012, rgb(200, 202, 206), loc=(0.09, 0.0, 0.32), rot=(0, 0.65 - math.pi / 2, 0), bevel=0.001)
    pat(box("Wedge", (0.012, 0.02, 0.03), (0.1, 0.0, 0.34), rgb(150, 110, 70), bevel=0.003, rot=(0, 0.65, 0)), "grain", axis="z")
    _plant_finish("axe")


def saw():
    _plant_start(67)
    rod("Handle", (-0.2, 0.0, 0.04), (-0.08, 0.0, 0.1), 0.016, rgb(150, 104, 66))
    box("Blade", (0.3, 0.004, 0.07), (0.08, 0.0, 0.16), rgb(186, 190, 194), bevel=0.002, rot=(0, -0.45, 0))
    for i in range(12):
        t = i / 11
        box("Tooth", (0.012, 0.004, 0.012), (-0.05 + 0.27 * t, 0.0, 0.12 + 0.12 * t - 0.03), rgb(160, 164, 168), bevel=0.001,
            rot=(0, 0.3, 0))
    _plant_finish("saw")


def pickaxe():
    _plant_start(68)
    rod("Handle", (0.0, 0.0, 0.0), (0.0, 0.0, 0.34), 0.016, WOODC)
    box("Head", (0.32, 0.03, 0.035), (0.0, 0.0, 0.33), rgb(80, 82, 86), bevel=0.008)
    for sx in (-1, 1):
        cyl("Point", 0.016, 0.06, (sx * 0.18, 0.0, 0.32), rgb(170, 172, 176), r2=0.002, rot=(0, sx * math.pi / 2 + sx * 0.25, 0))
    _plant_finish("pickaxe")


def cow_feed():
    """Cow feed: a wooden pail of rolled grain and pellets, a scoop of it heaped on top."""
    rnd = _plant_start(69)
    lath("Pail", [(0.0, 0.0), (0.12, 0.0), (0.135, 0.18), (0.125, 0.18)], (0, 0, 0), WOODC)
    for z in (0.04, 0.14):
        cyl("Hoop", 0.133 + z * 0.08, 0.012, (0, 0, z), rgb(70, 66, 60), verts=28)
    ball("Grain", 0.12, (0, 0, 0.17), rgb(206, 178, 110), sc=(1.0, 1.0, 0.4), bump=0.06)
    for i in range(18):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.09)
        cyl("Pellet", 0.008, 0.02, (math.cos(a) * d, math.sin(a) * d, 0.2 + rnd.uniform(0, 0.02)), rgb(140, 108, 60), verts=8,
            rot=(rnd.uniform(0, 3), rnd.uniform(0, 3), 0))
    _plant_finish("cow_feed")


def yomogi():
    rnd = _plant_start(70)
    for i in range(7):
        a = -0.9 + i * 0.3
        leaf(f"Yomogi{i}", (0, 0, 0.1), a + math.pi / 2, 1.0 - abs(a) * 0.3, 0.2, 0.09, rgb(96, 132, 86), bend=0.3)
    rod("Stems", (0, 0, 0.0), (0, 0, 0.11), 0.018, rgb(120, 140, 90))
    cyl("Band", 0.02, 0.02, (0, 0, 0.06), rgb(206, 182, 120), verts=16)
    _plant_finish("yomogi")


def kabutomushi():
    """A rhinoceros beetle: glossy dark-chestnut wing cases with their seam, the thorax and its short horn, the long
    forked head horn, six jointed legs."""
    _plant_start(71)
    ball("Wings", 0.1, (0, 0.06, 0.07), rgb(92, 46, 24), sc=(0.85, 1.25, 0.55))
    box("Seam", (0.004, 0.22, 0.004), (0, 0.07, 0.125), rgb(40, 20, 10), bevel=0.001)
    ball("Thorax", 0.07, (0, -0.1, 0.07), rgb(60, 30, 16), sc=(1.0, 0.8, 0.7))
    ball("Head", 0.035, (0, -0.17, 0.05), rgb(54, 28, 14))
    rod("Horn", (0, -0.19, 0.06), (0, -0.28, 0.17), 0.011, rgb(70, 36, 18), curve=True)
    for sx in (-1, 1):
        rod(f"Fork{sx}", (0, -0.28, 0.17), (sx * 0.02, -0.3, 0.2), 0.006, rgb(70, 36, 18))
        for j, y in enumerate((-0.11, -0.03, 0.06)):
            knee = (sx * 0.12, y + (j - 1) * 0.02, 0.06)
            rod(f"Leg{sx}{j}", (sx * 0.05, y, 0.05), knee, 0.006, rgb(40, 22, 12))
            rod(f"Shin{sx}{j}", knee, (sx * 0.17, y + (j - 1) * 0.05, 0.0), 0.004, rgb(40, 22, 12))
    _plant_finish("kabutomushi")


# --- the kitchens' goods -------------------------------------------------------------------------------------------------

def _onigiri_shape(name, loc, c, s=1.0):
    """A rice ball: a rounded triangle, thick, with a grainy surface."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1.0)
    for v in bm.verts:
        a = math.atan2(v.co.z, v.co.x)
        tri = 1.0 + 0.16 * math.cos(3 * (a - math.pi / 2))  # (three rounded corners, one at the top)
        v.co = Vector((v.co.x * 0.075 * tri, v.co.y * 0.04, v.co.z * 0.07 * tri)) * s
        v.co *= 1.0 + 0.03 * noise.noise(v.co * 160.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    return P(o, c)


def onigiri():
    rnd = _plant_start(81)
    z = plate(0.16, rgb(206, 190, 160))
    for i, x in enumerate((-0.05, 0.06)):
        o = _onigiri_shape(f"Onigiri{i}", (x, i * 0.03, z + 0.065), rgb(236, 232, 218))
        bpy.context.view_layer.update()
        grains(f"Grains{i}", surface_points(o, 420, rnd, above=z + 0.04), 0.0032, RICE, rnd)  # (single grains)
        pat(box(f"Nori{i}", (0.074, 0.088, 0.05), (x, i * 0.03, z + 0.025), NORI, bevel=0.01), "fibre", seed=i)
    _plant_finish("onigiri")


def yaki_onigiri():
    _plant_start(82)
    z = plate(0.16, GLAZE_CELADON)
    for i, x in enumerate((-0.05, 0.06)):
        _onigiri_shape(f"Onigiri{i}", (x, i * 0.03, z + 0.065), rgb(196, 132, 64))
    _plant_finish("yaki_onigiri")


def mochi():
    rnd = _plant_start(83)
    z = plate(0.15, LACQUER_RED)
    for i, (x, y) in enumerate(((-0.05, 0.0), (0.05, 0.02), (0.0, 0.07))):
        ball(f"Mochi{i}", 0.05, (x, y, z + 0.03), rgb(248, 244, 236), sc=(1.0, 1.0, 0.62), bump=0.01, seed=i)
        for d_ in range(6):  # (rice-flour dust)
            a = rnd.uniform(0, math.tau)
            ball("Flour", 0.004, (x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, z + 0.055), rgb(255, 255, 250), segs=6)
    _plant_finish("mochi")


def dango_skewer():
    rnd = _plant_start(84)
    z = plate(0.16, GLAZE_WHITE)
    skewer((-0.17, 0.0, z + 0.035), (0.17, 0.0, z + 0.035))
    for i, c in enumerate((rgb(238, 178, 186), rgb(246, 242, 230), rgb(160, 196, 120))):
        pat(ball(f"Dango{i}", 0.045, (-0.09 + i * 0.085, 0.0, z + 0.04), c, sc=(0.92, 1.0, 0.95), bump=0.01, seed=i), "pores", f=420.0,
            seed=i)
    pat(skewer_part(), "grain", axis="x")
    _plant_finish("dango")


def tofu():
    _plant_start(85)
    z = plate(0.16, GLAZE_INDIGO)
    pat(box("Tofu", (0.16, 0.12, 0.08), (0.0, 0.0, z + 0.04), rgb(246, 242, 226), bevel=0.008), "pores", f=650.0)
    for i in range(6):
        cyl("Negi", 0.008, 0.005, (-0.03 + i * 0.012, 0.01 * (i % 2), z + 0.083), rgb(90, 150, 70), verts=10)
    ball("Ginger", 0.014, (0.03, 0.0, z + 0.088), rgb(232, 196, 120), sc=(1, 1, 0.5))
    _plant_finish("tofu")


def aburaage():
    _plant_start(86)
    z = plate(0.16, GLAZE_WHITE)
    for i in range(2):
        o = ball(f"Age{i}", 0.08, (0.0, -0.03 + i * 0.06, z + 0.015 + i * 0.02), rgb(214, 158, 72), sc=(1.4, 0.8, 0.2), bump=0.05, seed=i)
        o.rotation_euler = (0, 0, 0.15 * i)
    _plant_finish("aburaage")


def inari():
    _plant_start(87)
    z = plate(0.16, LACQUER_BLACK)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Inari{i}", 0.05, (x, 0, z + 0.04), rgb(190, 126, 54), sc=(1.25, 0.85, 0.8), bump=0.05, seed=i)
        ball(f"Rice{i}", 0.035, (x + 0.05, 0, z + 0.045), RICE, sc=(0.6, 0.8, 0.8), bump=0.04)
    _plant_finish("inari")


def egg():
    _plant_start(88)
    for i, (x, y, rz) in enumerate(((-0.04, 0.0, 0.0), (0.05, 0.02, 0.5))):
        o = pat(ball(f"Egg{i}", 0.05, (x, y, 0.05), rgb(222, 184, 140), sc=(1.0, 1.0, 1.3)), "speckle", f=260.0,
                dark=(0.66, 0.50, 0.36), seed=i)
        o.rotation_euler = (0.3 * i, 0.8 if i else 0.0, rz)
    rnd_s = random.Random(5)
    for i in range(60):  # (a nest of straw under them, each strand its own length and shade)
        a = rnd_s.uniform(0, math.tau)
        r1, r2 = rnd_s.uniform(0.07, 0.13), rnd_s.uniform(0.07, 0.13)
        b = a + rnd_s.uniform(0.8, 1.8)
        rod(f"Straw{i}", (math.cos(a) * r1, math.sin(a) * r1, rnd_s.uniform(0.002, 0.02)),
            (math.cos(b) * r2, math.sin(b) * r2, rnd_s.uniform(0.002, 0.02)), 0.0022,
            tuple(Vector(rgb(214, 186, 112)) * rnd_s.uniform(0.8, 1.1)))
    _plant_finish("egg")


def milk():
    _plant_start(89)
    lath("Bottle", [(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.15), (0.04, 0.2), (0.032, 0.24), (0.034, 0.25), (0.0, 0.25)],
         (0, 0, 0), rgb(248, 246, 238))
    cyl("Cap", 0.036, 0.012, (0, 0, 0.255), rgb(210, 70, 60), verts=20)
    box("Label", (0.06, 0.004, 0.05), (0, -0.054, 0.09), rgb(66, 110, 170), bevel=0.002)
    _plant_finish("milk")


def purin():
    _plant_start(90)
    z = plate(0.15, GLAZE_WHITE)
    lath("Purin", [(0.0, 0.0), (0.07, 0.0), (0.06, 0.06), (0.05, 0.085), (0.0, 0.088)], (0, 0, z), rgb(246, 214, 120))
    lath("Caramel", [(0.0, 0.0), (0.052, 0.0), (0.048, 0.008), (0.0, 0.012)], (0, 0, z + 0.082), rgb(140, 74, 24))
    _plant_finish("purin")


def castella():
    _plant_start(91)
    box("Paper", (0.26, 0.16, 0.003), (0, 0, 0.002), rgb(240, 232, 214), bevel=0.001)
    for i in range(2):
        x = -0.06 + i * 0.12
        box(f"Sponge{i}", (0.1, 0.12, 0.07), (x, 0, 0.04), rgb(246, 206, 110), bevel=0.004)
        box(f"Top{i}", (0.1, 0.12, 0.012), (x, 0, 0.078), rgb(140, 76, 34), bevel=0.003)
        box(f"Bottom{i}", (0.1, 0.12, 0.006), (x, 0, 0.006), rgb(180, 110, 50), bevel=0.002)
    _plant_finish("castella")


def imo_yokan():
    _plant_start(92)
    z = plate(0.15, GLAZE_CELADON)
    for i in range(3):
        box(f"Yokan{i}", (0.05, 0.12, 0.05), (-0.06 + i * 0.06, 0, z + 0.025), rgb(236, 196, 92), bevel=0.004, rot=(0, 0, 0.05 * i))
    _plant_finish("imo_yokan")


def senbei():
    rnd = _plant_start(93)
    for i in range(4):
        o = cyl(f"Senbei{i}", 0.08, 0.012, (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), 0.008 + i * 0.013), rgb(190, 130, 66),
                verts=28)
        o["vgrad"] = [*rgb(170, 108, 50), *rgb(206, 150, 80), 0.0, 0.06]
    o = cyl("SenbeiUp", 0.08, 0.012, (0.07, 0.0, 0.08), rgb(196, 136, 70), verts=28, rot=(0, 1.2, 0))
    box("Nori", (0.05, 0.004, 0.11), (0.09, -0.007, 0.08), NORI, bevel=0.002, rot=(0, 1.2, 0))
    _plant_finish("senbei")


def taiyaki():
    _plant_start(94)
    z = plate(0.17, GLAZE_WHITE)
    for i in range(2):
        b = fish(f"Taiyaki{i}", length=0.24, height=0.12, back=rgb(176, 108, 44), belly=rgb(222, 164, 84), fin=rgb(196, 128, 54),
                 z=0.0, flat=0.022, tail=0.8)
    for o, _ in cp.PARTS:
        if o.name.startswith(("Taiyaki", "Tail", "Dorsal", "Anal", "Eye")):
            o.rotation_euler = (math.pi / 2, 0, 0)
            o.location.z += z + 0.02
    _plant_finish("taiyaki")


def ichigo_daifuku():
    _plant_start(95)
    z = plate(0.15, LACQUER_RED)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Daifuku{i}", 0.05, (x, 0, z + 0.035), rgb(250, 246, 240), sc=(1, 1, 0.75), bump=0.01)
        ball(f"Berry{i}", 0.025, (x, 0, z + 0.075), rgb(214, 36, 44), sc=(1, 1, 1.2))
        for c_ in range(3):
            leaf(f"Calyx{i}{c_}", (x, 0, z + 0.1), c_ * 2.1, 0.2, 0.018, 0.012, rgb(80, 130, 60), bend=0.1)
    _plant_finish("ichigo_daifuku")


def _tea(name, liquid, cupc=GLAZE_CELADON, foam=False):
    _plant_start(hash(name) % 100)
    tray(0.26, 0.18, WOODC)
    zc = cup(0.07, 0.1, cupc, None, z=0.02)
    cyl("Tea", 0.066, 0.003, (0, 0, zc), liquid, verts=28)
    if foam:
        ball("Froth", 0.06, (0, 0, zc), rgb(150, 190, 90), sc=(1, 1, 0.08), bump=0.08)
    _plant_finish(name)


def green_tea():
    _tea("green_tea", rgb(150, 170, 60))


def hojicha():
    _tea("hojicha", rgb(130, 70, 34), GLAZE_BROWN)


def sesame_tea():
    _tea("sesame_tea", rgb(206, 180, 140), GLAZE_WHITE)


def matcha():
    _plant_start(96)
    z = bowl(0.1, 0.075, rgb(70, 56, 46), rgb(80, 64, 52))
    cyl("Matcha", 0.088, 0.005, (0, 0, z), rgb(110, 160, 60), verts=30)
    ball("Froth", 0.08, (0, 0, z + 0.003), rgb(150, 190, 90), sc=(1, 1, 0.06), bump=0.1)
    rod("Whisk", (0.13, 0.0, 0.0), (0.13, 0.0, 0.1), 0.014, BAMBOO)
    for i in range(10):
        a = i * math.tau / 10
        rod(f"Tine{i}", (0.13, 0.0, 0.1), (0.13 + math.cos(a) * 0.03, math.sin(a) * 0.03, 0.16), 0.002, BAMBOO)
    _plant_finish("matcha")


def matcha_latte():
    _plant_start(97)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.068, minor_radius=0.004, major_segments=32, minor_segments=5, location=(0, 0, 0.2))
    P(bpy.context.active_object, rgb(220, 232, 236))
    bpy.context.active_object.data.materials.append(M())
    lath("Milk", [(0.0, 0.006), (0.058, 0.006), (0.063, 0.1), (0.0, 0.1)], (0, 0, 0), rgb(246, 244, 236))
    lath("Green", [(0.0, 0.1), (0.063, 0.1), (0.067, 0.17), (0.0, 0.17)], (0, 0, 0), rgb(132, 176, 82))
    ball("Foam", 0.064, (0, 0, 0.17), rgb(236, 240, 222), sc=(1, 1, 0.15))
    _plant_finish("matcha_latte")


def kakigori():
    rnd = _plant_start(98)
    lath("Cup", [(0.0, 0.0), (0.04, 0.0), (0.045, 0.03), (0.1, 0.1), (0.096, 0.1)], (0, 0, 0), rgb(210, 226, 236))
    ball("Ice", 0.1, (0, 0, 0.12), rgb(246, 248, 250), sc=(1, 1, 0.85), bump=0.08)
    ball("Syrup", 0.08, (0.01, 0, 0.17), rgb(222, 40, 70), sc=(1, 1, 0.35), bump=0.1)
    _plant_finish("kakigori")


def _noodle_bowl(name, broth_c, noodle_c, toppings, flat=False):
    rnd = _plant_start(abs(hash(name)) % 1000)
    z = bowl(0.15, 0.1, LACQUER_RED if name != "houtou" else rgb(60, 50, 44), rgb(46, 30, 26))
    broth(0.135, z, broth_c)
    noodles(0.12, z, noodle_c, n=24, thick=0.008, rnd=rnd, flat=flat)
    toppings(z + 0.01, rnd)
    scallions(z + 0.01, 0.09, rnd)
    rod("Hashi", (-0.18, 0.12, z + 0.04), (0.16, 0.16, z + 0.05), 0.005, rgb(120, 80, 50))
    rod("Hashi2", (-0.18, 0.14, z + 0.045), (0.16, 0.19, z + 0.055), 0.005, rgb(120, 80, 50))
    _plant_finish(name)


def udon():
    _noodle_bowl("udon", rgb(196, 150, 90), rgb(246, 240, 222), lambda z, rnd: box("Kamaboko", (0.05, 0.02, 0.025), (0.05, -0.03, z + 0.01),
                 rgb(246, 236, 236), bevel=0.006))


def tsukimi_udon():
    def eggs(z, rnd):
        ball("White", 0.05, (0.02, 0.0, z), rgb(250, 248, 240), sc=(1.3, 1.1, 0.2))
        ball("Yolk", 0.026, (0.02, 0.0, z + 0.01), rgb(246, 170, 30), sc=(1, 1, 0.6))
    _noodle_bowl("tsukimi_udon", rgb(196, 150, 90), rgb(246, 240, 222), eggs)


def kitsune_udon():
    _noodle_bowl("kitsune_udon", rgb(196, 150, 90), rgb(246, 240, 222),
                 lambda z, rnd: ball("Age", 0.06, (0.02, 0.0, z + 0.01), rgb(206, 140, 56), sc=(1.4, 1.0, 0.18), bump=0.05))


def houtou():
    def veg(z, rnd):
        for i in range(3):
            box(f"Kabocha{i}", (0.04, 0.035, 0.03), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), z + 0.01), rgb(236, 150, 40),
                bevel=0.008)
        ball("Shiitake", 0.025, (0.05, 0.04, z + 0.012), rgb(110, 76, 50), sc=(1, 1, 0.4))
    _noodle_bowl("houtou", rgb(170, 120, 70), rgb(236, 222, 186), veg, flat=True)


def oden():
    rnd = _plant_start(99)
    lath("Pot", [(0.0, 0.0), (0.14, 0.0), (0.16, 0.08), (0.165, 0.1), (0.155, 0.1)], (0, 0, 0), rgb(70, 62, 56))
    broth(0.15, 0.102, rgb(196, 160, 100))
    cyl("Daikon", 0.04, 0.03, (-0.06, 0.0, 0.115), rgb(226, 210, 160), verts=20)
    ball("Egg", 0.03, (0.05, 0.04, 0.12), rgb(206, 170, 110), sc=(1, 1, 1.2))
    box("Konnyaku", (0.06, 0.05, 0.02), (0.04, -0.05, 0.112), rgb(110, 104, 100), bevel=0.006, rot=(0, 0, 0.4))
    skewer((0.0, 0.0, 0.08), (0.03, 0.08, 0.26))
    ball("Chikuwa", 0.022, (0.01, 0.03, 0.15), rgb(196, 140, 80), sc=(1, 1, 2.0))
    _plant_finish("oden")


def gyoza():
    _plant_start(100)
    z = plate(0.17, GLAZE_WHITE)
    for i in range(5):
        x = -0.1 + i * 0.05
        o = ball(f"Gyoza{i}", 0.045, (x, 0.0, z + 0.02), rgb(240, 228, 200), sc=(0.55, 1.15, 0.55))
        o["vgrad"] = [*rgb(176, 112, 50), *rgb(240, 228, 200), z, z + 0.03]
        o.rotation_euler = (0, 0, 0.15)
    _plant_finish("gyoza")


def okonomiyaki():
    rnd = _plant_start(101)
    z = plate(0.17, GLAZE_WHITE)
    ball("Cake", 0.13, (0, 0, z + 0.02), rgb(196, 140, 70), sc=(1, 1, 0.22), bump=0.04)
    ball("Sauce", 0.11, (0, 0, z + 0.035), rgb(80, 40, 20), sc=(1, 1, 0.1), bump=0.03)
    for i in range(4):
        rod(f"Mayo{i}", (-0.09, -0.06 + i * 0.04, z + 0.05), (0.09, -0.06 + i * 0.04 + 0.02, z + 0.05), 0.004, rgb(250, 244, 220))
    for i in range(10):
        box(f"Katsuobushi{i}", (0.02, 0.012, 0.002), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), z + 0.056), rgb(206, 150, 120),
            bevel=0.001, rot=(rnd.uniform(-0.6, 0.6), 0, rnd.uniform(0, 3)))
    _plant_finish("okonomiyaki")


def takoyaki():
    rnd = _plant_start(102)
    box("Boat", (0.26, 0.15, 0.02), (0, 0, 0.01), rgb(210, 180, 130), bevel=0.004)
    for i in range(6):
        x, y = -0.08 + (i % 3) * 0.08, -0.035 + (i // 3) * 0.07
        ball(f"Ball{i}", 0.034, (x, y, 0.05), rgb(198, 140, 70), bump=0.04, seed=i)
        ball(f"Sauce{i}", 0.03, (x, y, 0.07), rgb(80, 40, 20), sc=(1, 1, 0.4))
    for i in range(8):
        box(f"Aonori{i}", (0.006, 0.006, 0.002), (rnd.uniform(-0.1, 0.1), rnd.uniform(-0.05, 0.05), 0.085), rgb(80, 130, 50), bevel=0.001)
    skewer((0.08, 0.035, 0.06), (0.16, 0.1, 0.16))
    _plant_finish("takoyaki")


def tempura():
    rnd = _plant_start(103)
    z = plate(0.17, GLAZE_INDIGO)
    box("Paper", (0.2, 0.16, 0.002), (0, 0, z + 0.002), rgb(244, 240, 228), bevel=0.001, rot=(0, 0, 0.2))
    for i in range(2):
        pts = [Vector((-0.08 + 0.03 * t, -0.03 + i * 0.06, z + 0.03 + 0.03 * math.sin(t * 0.8))) for t in range(6)]
        for s_ in range(5):
            cp.stem(f"Shrimp{i}{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), 0.026 - s_ * 0.003, 0.024 - s_ * 0.003, rgb(226, 182, 96),
                    verts=10, curve=False)
        leaf(f"Tail{i}", tuple(pts[-1]), 0.0, 0.5, 0.03, 0.025, rgb(214, 70, 50), bend=0.2)
    ball("Kabocha", 0.05, (0.08, 0.0, z + 0.03), rgb(222, 176, 90), sc=(1.1, 0.5, 0.7), bump=0.06)
    _plant_finish("tempura")


def tamagoyaki():
    _plant_start(104)
    z = plate(0.16, GLAZE_CELADON)
    for i in range(3):
        o = box(f"Roll{i}", (0.045, 0.1, 0.055), (-0.05 + i * 0.05, 0, z + 0.03), rgb(248, 206, 80), bevel=0.012)
        o["vgrad"] = [*rgb(232, 186, 70), *rgb(250, 214, 100), z, z + 0.06]
    _plant_finish("tamagoyaki")


def kunsei_tamago():
    _plant_start(105)
    z = plate(0.15, GLAZE_BROWN)
    for i, x in enumerate((-0.05, 0.05)):
        ball(f"Egg{i}", 0.045, (x, 0, z + 0.03), rgb(170, 110, 50), sc=(1.0, 1.0, 0.7))
        ball(f"Yolk{i}", 0.022, (x, 0, z + 0.055), rgb(236, 150, 40), sc=(1, 1, 0.3))
    _plant_finish("kunsei_tamago")


def iburigakko():
    _plant_start(106)
    z = plate(0.15, LACQUER_BLACK)
    for i in range(5):
        cyl(f"Slice{i}", 0.035, 0.012, (-0.08 + i * 0.04, 0.0, z + 0.025), rgb(214, 170, 96), verts=20, rot=(0, 1.2, 0))
    _plant_finish("iburigakko")


def umeboshi():
    _plant_start(107)
    z = bowl(0.09, 0.05, GLAZE_WHITE, GLAZE_WHITE)
    for i in range(4):
        a = i * math.tau / 4
        ball(f"Ume{i}", 0.026, (math.cos(a) * 0.03, math.sin(a) * 0.03, z), rgb(186, 36, 44), bump=0.12, seed=i)
    leaf("Shiso", (-0.06, 0.0, z), 0.4, 0.1, 0.07, 0.05, rgb(120, 40, 70), bend=0.2)
    _plant_finish("umeboshi")


def miso():
    _plant_start(108)
    lath("Tub", [(0.0, 0.0), (0.12, 0.0), (0.13, 0.13), (0.12, 0.13)], (0, 0, 0), WOODC)
    for z in (0.03, 0.1):
        cyl("Hoop", 0.128 + z * 0.06, 0.012, (0, 0, z), rgb(110, 90, 60), verts=28)
    ball("Miso", 0.115, (0, 0, 0.125), rgb(176, 116, 54), sc=(1, 1, 0.22), bump=0.05)
    rod("Paddle", (0.02, 0.0, 0.13), (0.1, 0.06, 0.28), 0.006, BAMBOO)
    _plant_finish("miso")


def soy_sauce():
    _plant_start(109)
    lath("Bottle", [(0.0, 0.0), (0.06, 0.0), (0.065, 0.16), (0.03, 0.2), (0.02, 0.24), (0.0, 0.25)], (0, 0, 0), rgb(60, 30, 20))
    box("Label", (0.07, 0.004, 0.08), (0, -0.064, 0.09), rgb(240, 228, 200), bevel=0.002)
    box("Kanji", (0.012, 0.004, 0.05), (0, -0.067, 0.09), rgb(170, 40, 34), bevel=0.001)
    cyl("Cork", 0.022, 0.02, (0, 0, 0.255), rgb(196, 160, 110), verts=14)
    _plant_finish("soy_sauce")


def anko():
    rnd = _plant_start(110)
    z = bowl(0.12, 0.07, GLAZE_WHITE, GLAZE_WHITE)
    ball("Anko", 0.1, (0, 0, z - 0.01), rgb(96, 36, 34), sc=(1, 1, 0.35), bump=0.06)
    for i in range(10):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.07)
        ball("Bean", 0.01, (math.cos(a) * d, math.sin(a) * d, z + 0.02), rgb(110, 40, 40), sc=(1.3, 1, 0.8), segs=10)
    _plant_finish("anko")


def dashi():
    _plant_start(111)
    z = bowl(0.13, 0.08, GLAZE_WHITE, GLAZE_WHITE)
    broth(0.12, z, rgb(214, 184, 120))
    box("Kombu", (0.12, 0.05, 0.004), (0.0, 0.03, z + 0.004), rgb(50, 66, 44), bevel=0.002, rot=(0, 0, 0.3))
    for i in range(6):
        box(f"Katsuo{i}", (0.03, 0.02, 0.002), (-0.05 + i * 0.02, -0.03, z + 0.006), rgb(206, 150, 120), bevel=0.001, rot=(0.3, 0, i))
    _plant_finish("dashi")


def noodle_dough():
    rnd = _plant_start(112)
    box("Board", (0.34, 0.24, 0.02), (0, 0, 0.01), rgb(196, 160, 116), bevel=0.004)
    ball("Dough", 0.08, (-0.03, 0, 0.05), rgb(244, 236, 214), sc=(1.1, 1, 0.5), bump=0.03)
    cyl("Pin", 0.018, 0.3, (0.08, 0.0, 0.04), rgb(184, 140, 90), rot=(math.pi / 2, 0, 0.4))
    for i in range(12):
        ball("Flour", 0.006, (rnd.uniform(-0.14, 0.14), rnd.uniform(-0.1, 0.1), 0.022), rgb(252, 252, 248), segs=6)
    _plant_finish("noodle_dough")


def clam_soup():
    rnd = _plant_start(113)
    z = bowl(0.13, 0.08, LACQUER_BLACK, LACQUER_RED)
    broth(0.12, z, rgb(222, 200, 150))
    for i in range(5):
        a = i * math.tau / 5
        o = ball(f"Clam{i}", 0.025, (math.cos(a) * 0.06, math.sin(a) * 0.06, z + 0.01), rgb(80, 70, 50), sc=(1, 0.5, 0.8))
        o.rotation_euler = (1.2, 0, a)
    scallions(z + 0.01, 0.06, rnd, 6)
    _plant_finish("clam_soup")


def grilled_ayu():
    _plant_start(114)
    plate(0.2, GLAZE_WHITE)
    fish("Ayu", back=rgb(120, 96, 60), belly=rgb(214, 196, 160), fin=rgb(110, 80, 50), mark=rgb(196, 150, 70), z=0.07)
    skewer((-0.22, 0.0, 0.12), (0.22, 0.0, 0.0))
    _plant_finish("grilled_ayu")


def smoked_ayu():
    _plant_start(115)
    fish("Ayu", back=rgb(120, 70, 30), belly=rgb(196, 140, 70), fin=rgb(110, 66, 30), z=0.07)
    rod("String", (-0.2, 0.0, 0.07), (-0.2, 0.0, 0.2), 0.003, rgb(196, 170, 120))
    _plant_finish("smoked_ayu")


def smoked_carp():
    _plant_start(116)
    fish("Carp", length=0.36, height=0.12, back=rgb(110, 60, 26), belly=rgb(190, 126, 60), fin=rgb(110, 64, 30), flat=0.045)
    _plant_finish("smoked_carp")


def carp_kabayaki():
    _plant_start(117)
    z = plate(0.18, LACQUER_BLACK)
    for i in range(2):
        o = box(f"Fillet{i}", (0.24, 0.07, 0.025), (0.0, -0.04 + i * 0.08, z + 0.015), rgb(150, 76, 30), bevel=0.012)
        o["vgrad"] = [*rgb(120, 56, 20), *rgb(176, 96, 40), z, z + 0.03]
    for i in range(3):
        skewer((-0.06 + i * 0.06, -0.12, z + 0.02), (-0.06 + i * 0.06, 0.12, z + 0.02))
    _plant_finish("carp_kabayaki")


def tai_shioyaki():
    _plant_start(118)
    plate(0.21, rgb(150, 178, 190))
    fish("Tai", length=0.3, height=0.13, back=rgb(196, 90, 70), belly=rgb(236, 206, 180), fin=rgb(200, 110, 80), z=0.08, flat=0.035)
    for i in range(8):
        ball("Salt", 0.005, (-0.1 + i * 0.03, 0.0, 0.15), rgb(255, 255, 255), segs=6)
    leaf("Haran", (0.0, 0.1, 0.02), 0.0, 0.05, 0.25, 0.08, rgb(60, 120, 60), bend=0.1)
    _plant_finish("tai_shioyaki")


def _nigiri(x, y, z, top):
    ball(f"Shari{x}", 0.04, (x, y, z + 0.02), RICE, sc=(1.3, 0.75, 0.55), bump=0.05)
    box(f"Neta{x}", (0.11, 0.05, 0.012), (x, y, z + 0.045), top, bevel=0.006, rot=(0, 0.05, 0))


def tai_nigiri():
    _plant_start(119)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.06, 0.07)):
        _nigiri(x, 0.0, z, rgb(246, 214, 206))
    ball("Wasabi", 0.012, (0.13, 0.05, z + 0.01), rgb(130, 170, 70))
    _plant_finish("tai_nigiri")


def ayu_zushi():
    _plant_start(120)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.07, 0.0, 0.07)):
        _nigiri(x, 0.0, z, rgb(170, 160, 120))
    leaf("Bamboo", (-0.14, 0.06, z), 0.0, 0.05, 0.28, 0.06, rgb(70, 130, 60), bend=0.1)
    _plant_finish("ayu_zushi")


def norimaki():
    _plant_start(121)
    z = plate(0.16, GLAZE_INDIGO)
    for i, (x, y) in enumerate(((-0.05, -0.03), (0.04, -0.03), (-0.005, 0.05), (0.08, 0.05))):
        cyl(f"Nori{i}", 0.035, 0.04, (x, y, z + 0.02), NORI, verts=24)
        cyl(f"Rice{i}", 0.03, 0.041, (x, y, z + 0.02), RICE, verts=24)
        cyl(f"Fill{i}", 0.01, 0.042, (x + 0.005, y, z + 0.02), rgb(240, 196, 70), verts=12)
        cyl(f"Fill2{i}", 0.008, 0.042, (x - 0.008, y + 0.005, z + 0.02), rgb(80, 140, 60), verts=10)
    _plant_finish("norimaki")


# --- farm items, currencies, lost things, the HUD's pictures ------------------------------------------------------------

def fish_trap():
    """A woven bamboo fish trap: a cone basket of split-bamboo strips bound by rings, its mouth open, a cord tied on."""
    _plant_start(131)
    for i in range(16):
        a = i * math.tau / 16
        rod(f"Strip{i}", (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.02), (math.cos(a) * 0.03, math.sin(a) * 0.03, 0.36), 0.005, BAMBOO)
    for j, z in enumerate((0.04, 0.12, 0.2, 0.28)):
        r_ = 0.13 - (z - 0.02) * 0.29
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.006, major_segments=24, minor_segments=5, location=(0, 0, z))
        o = bpy.context.active_object
        o.data.materials.append(M())
        P(o, rgb(150, 120, 70))
    rod("Cord", (0.03, 0.0, 0.36), (0.12, 0.0, 0.42), 0.004, rgb(196, 170, 120), curve=True)
    _plant_finish("fish_trap")


def net_tool():
    _plant_start(132)
    rod("Pole", (-0.2, 0.0, 0.0), (0.01, 0.0, 0.2), 0.012, BAMBOO)
    c = Vector((0.08, 0.0, 0.27))
    pts = [c + Vector((math.cos(t / 20 * math.tau) * 0.11, 0.0, math.sin(t / 20 * math.tau) * 0.11)) for t in range(21)]
    for i in range(20):
        rod(f"Rim{i}", tuple(pts[i]), tuple(pts[i + 1]), 0.005, rgb(150, 110, 60))
    ball("Mesh", 0.1, (0.09, 0.08, 0.24), rgb(240, 240, 232), sc=(1.0, 0.9, 1.1), bump=0.04)
    _plant_finish("net")


def cleaning_tool():
    _plant_start(133)
    rod("SawHandle", (-0.2, 0.02, 0.02), (-0.1, 0.02, 0.12), 0.016, WOODC)
    box("SawBlade", (0.25, 0.004, 0.07), (0.01, 0.02, 0.23), rgb(186, 190, 194), bevel=0.002, rot=(0, -0.785, 0))
    rod("PickHandle", (0.2, -0.02, 0.02), (-0.04, -0.02, 0.34), 0.016, rgb(120, 86, 56))
    box("PickHead", (0.2, 0.04, 0.045), (-0.04, -0.02, 0.34), rgb(80, 82, 86), bevel=0.008, rot=(0, 0.64, 0))
    cyl("Cord", 0.022, 0.03, (0.06, 0.0, 0.18), rgb(196, 40, 34), verts=14, rot=(0, -0.64, 0))
    _plant_finish("cleaning_tool")


def sapling():
    """A sapling ready to plant: a slim young tree with a few leaves, its roots in a ball of earth wrapped in burlap
    tied with twine."""
    rnd = _plant_start(134)
    ball("RootBall", 0.08, (0, 0, 0.06), rgb(170, 140, 96), sc=(1, 1, 0.8), bump=0.08)
    rod("Twine", (-0.08, 0.0, 0.09), (0.08, 0.0, 0.09), 0.004, rgb(206, 182, 120))
    rod("Trunk", (0, 0, 0.1), (0.01, 0.0, 0.36), 0.01, rgb(110, 80, 56), curve=True)
    for i in range(7):
        z = 0.22 + i * 0.022
        leaf(f"Leaf{i}", (0.005, 0, z), i * 2.2, 0.6, 0.09, 0.045, rgb(84, 140, 66), bend=0.3)
    _plant_finish("sapling")


def seed_bag():
    """A seed packet: a folded washi bag, its top rolled over, a painted sprout on its front, seeds spilling."""
    rnd = _plant_start(135)
    box("Bag", (0.16, 0.06, 0.22), (0, 0, 0.11), rgb(230, 214, 178), bevel=0.012)
    box("Fold", (0.165, 0.065, 0.03), (0, 0, 0.215), rgb(206, 186, 146), bevel=0.01)
    box("Label", (0.1, 0.004, 0.1), (0, -0.032, 0.11), rgb(246, 240, 226), bevel=0.003)
    rod("Sprout", (0, -0.036, 0.07), (0, -0.036, 0.13), 0.004, rgb(80, 140, 60))
    for sx in (-1, 1):
        leaf(f"SproutLeaf{sx}", (0, -0.04, 0.13), sx * 1.57, 0.3, 0.03, 0.02, rgb(80, 140, 60), bend=0.2)
    for i in range(7):
        ball("Seed", 0.007, (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, -0.04), 0.006), rgb(140, 100, 60), sc=(1.4, 1, 0.7), segs=8)
    _plant_finish("seed_bag")


def kokorozuke():
    """心付け: a small paper envelope standing, tied with red-and-white mizuhiki and its bow, a coin peeking out."""
    _plant_start(136)
    cyl("Coin", 0.06, 0.016, (0.0, 0.0, 0.3), rgb(214, 170, 74), verts=28, rot=(math.pi / 2, 0, 0))
    box("Envelope", (0.2, 0.025, 0.3), (0, 0, 0.15), rgb(246, 238, 220), bevel=0.006)
    box("CordR", (0.205, 0.03, 0.012), (0, 0, 0.14), rgb(214, 40, 40), bevel=0.003)
    box("CordW", (0.205, 0.03, 0.012), (0, 0, 0.125), rgb(250, 248, 244), bevel=0.003)
    for sx in (-1, 1):
        ball(f"Loop{sx}", 0.025, (sx * 0.03, -0.02, 0.14), rgb(214, 40, 40), sc=(1.2, 0.4, 0.8))
    _plant_finish("kokorozuke")


def kitsunebi():
    """Kitsunebi, the fox fire: a soft blue-white flame curling up from a little burning core, glowing."""
    k.reset()
    glow = k.mat("FoxFire", (0.62, 0.86, 1.0), glow=True)
    core = k.mat("FoxFireCore", (0.92, 0.98, 1.0), glow=True)
    outer = k.lathe("Flame", [(0.0, 0.0), (0.06, 0.015), (0.085, 0.06), (0.075, 0.12), (0.05, 0.19), (0.025, 0.26), (0.0, 0.32)],
                    (0, 0, 0), glow, verts=24)
    inner = k.lathe("Core", [(0.0, 0.01), (0.035, 0.025), (0.045, 0.06), (0.03, 0.11), (0.0, 0.15)], (0, -0.03, 0), core, verts=18)
    for o in (outer, inner):
        for f in o.data.polygons:
            f.use_smooth = True
        for v in o.data.vertices:  # (the tip bends over and the sides flicker)
            v.co.x += 0.05 * (v.co.z / 0.32) ** 2 + 0.008 * math.sin(v.co.z * 40 + v.co.y * 20)
    _export("kitsunebi")


def lost_fan():
    _plant_start(141)
    for i in range(9):
        a = -1.0 + i * 0.25
        box(f"Rib{i}", (0.012, 0.004, 0.2), (math.sin(a) * 0.1, 0.0, 0.03 + math.cos(a) * 0.1), rgb(150, 110, 70), bevel=0.001, rot=(0, a, 0))
    verts, faces = [], []
    for i in range(17):  # (the paper between the ribs: a band from 6 to 21 cm out, -1.0 to 1.0 rad)
        a = -1.0 + i * 2.0 / 16
        for r_ in (0.06, 0.21):
            verts.append((math.sin(a) * r_, 0.004, 0.03 + math.cos(a) * r_))
    for i in range(16):
        faces.append([i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
    me = bpy.data.meshes.new("Paper")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("Paper", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.003
    P(o, rgb(236, 220, 196))
    box("Pivot", (0.02, 0.012, 0.02), (0, 0, 0.03), rgb(60, 50, 40), bevel=0.004)
    _plant_finish("lost_fan")


def lost_comb():
    _plant_start(142)
    box("Spine", (0.2, 0.012, 0.05), (0, 0, 0.1), rgb(120, 64, 34), bevel=0.012)
    for i in range(16):
        box(f"Tooth{i}", (0.006, 0.01, 0.07), (-0.09 + i * 0.012, 0, 0.045), rgb(130, 72, 40), bevel=0.002)
    ball("Inlay", 0.012, (0.03, -0.007, 0.11), rgb(240, 200, 210), sc=(1, 0.3, 1))
    _plant_finish("lost_comb")


def lost_pouch():
    _plant_start(143)
    pat(ball("Pouch", 0.09, (0, 0, 0.09), rgb(110, 60, 120), sc=(1, 0.8, 1.0), bump=0.05), "fibre", weave=True)
    pat(ball("Neck", 0.04, (0, 0, 0.19), rgb(110, 60, 120), sc=(1, 0.8, 0.6), bump=0.05), "fibre", weave=True)
    for i in range(10):  # (the gathered folds under the tie)
        a = i * math.tau / 10
        rod(f"Fold{i}", (math.cos(a) * 0.05, math.sin(a) * 0.04, 0.16), (math.cos(a) * 0.035, math.sin(a) * 0.03, 0.2), 0.006,
            rgb(96, 50, 104))
    rod("Tie", (-0.06, 0.0, 0.17), (0.06, 0.0, 0.17), 0.006, rgb(230, 190, 80))
    rod("Tassel", (0.06, 0.0, 0.17), (0.08, 0.0, 0.09), 0.005, rgb(230, 190, 80))
    _plant_finish("lost_pouch")


def lost_charm():
    _plant_start(144)
    box("Omamori", (0.12, 0.03, 0.18), (0, 0, 0.1), rgb(196, 44, 44), bevel=0.012)
    box("Band", (0.08, 0.034, 0.04), (0, 0, 0.12), rgb(236, 200, 90), bevel=0.004)
    rod("Cord", (0.0, 0.0, 0.19), (0.0, 0.0, 0.24), 0.004, rgb(236, 200, 90), curve=True)
    _plant_finish("lost_charm")


def lost_letter():
    _plant_start(145)
    box("Envelope", (0.26, 0.16, 0.012), (0, 0, 0.01), rgb(240, 232, 214), bevel=0.003, rot=(0, 0, 0.1))
    box("Line", (0.012, 0.1, 0.002), (0.06, 0.0, 0.018), rgb(50, 44, 40), bevel=0.001, rot=(0, 0, 0.1))
    ball("Seal", 0.022, (-0.06, 0.0, 0.018), rgb(180, 40, 40), sc=(1, 1, 0.25))
    _plant_finish("lost_letter")


def lost_pipe():
    _plant_start(146)
    rod("Stem", (-0.18, 0.0, 0.03), (0.16, 0.0, 0.03), 0.009, rgb(110, 80, 56))
    cyl("Mouth", 0.012, 0.05, (-0.18, 0.0, 0.03), rgb(196, 160, 80), rot=(0, math.pi / 2, 0))
    cyl("Bowl", 0.02, 0.045, (0.17, 0.0, 0.05), rgb(196, 160, 80), verts=16)
    _plant_finish("lost_pipe")


def lost_bell():
    _plant_start(147)
    ball("Bell", 0.08, (0, 0, 0.09), rgb(220, 178, 70), bump=0.01)
    box("Slit", (0.09, 0.02, 0.01), (0, -0.075, 0.07), rgb(80, 60, 30), bevel=0.003)
    rod("Cord", (0, 0, 0.17), (0.0, 0.0, 0.24), 0.007, rgb(200, 40, 40), curve=True)
    _plant_finish("lost_bell")


def lost_scarf():
    _plant_start(148)
    for i in range(3):
        o = box(f"Fold{i}", (0.28, 0.12, 0.02), (0.0, -0.03 + i * 0.03, 0.012 + i * 0.016), rgb(150, 190, 220), bevel=0.008,
                rot=(0, 0, 0.1 * i))
    box("Pattern", (0.28, 0.02, 0.004), (0.0, 0.03, 0.056), rgb(50, 80, 140), bevel=0.001, rot=(0, 0, 0.2))
    _plant_finish("lost_scarf")


def build():
    """Build: a carpenter's hammer (kanazuchi) on a plank with a few nails."""
    _plant_start(151)
    box("Plank", (0.3, 0.12, 0.025), (0, 0, 0.012), rgb(196, 150, 100), bevel=0.004)
    rod("Handle", (-0.12, -0.04, 0.04), (0.1, 0.05, 0.08), 0.012, WOODC)
    box("Head", (0.03, 0.12, 0.035), (0.11, 0.05, 0.09), rgb(70, 72, 76), bevel=0.008, rot=(0, 0, 0.4))
    for i in range(2):
        box(f"Nail{i}", (0.006, 0.006, 0.05), (-0.06 + i * 0.05, -0.02, 0.05), rgb(80, 78, 74), bevel=0.001)
    _plant_finish("build")


def book():
    _plant_start(152)
    box("Cover", (0.22, 0.28, 0.04), (0, 0, 0.02), rgb(70, 60, 110), bevel=0.006)
    box("Pages", (0.21, 0.27, 0.03), (0.004, 0, 0.02), rgb(240, 232, 214), bevel=0.003)
    for i in range(4):
        box(f"Bind{i}", (0.006, 0.004, 0.044), (-0.1, -0.09 + i * 0.06, 0.02), rgb(236, 220, 160), bevel=0.001)
    box("Title", (0.04, 0.16, 0.002), (0.06, 0, 0.042), rgb(240, 232, 214), bevel=0.001)
    _plant_finish("book")


def goals():
    _plant_start(153)
    cyl("Roll", 0.025, 0.26, (0, 0.0, 0.03), rgb(240, 228, 200), rot=(0, math.pi / 2, 0))
    box("Sheet", (0.24, 0.16, 0.003), (0, -0.09, 0.006), rgb(244, 236, 214), bevel=0.001)
    for i in range(3):
        box(f"Tick{i}", (0.02, 0.02, 0.002), (-0.08, -0.04 - i * 0.04, 0.009), rgb(196, 40, 34), bevel=0.003)
        box(f"Line{i}", (0.12, 0.006, 0.002), (0.02, -0.04 - i * 0.04, 0.009), rgb(50, 44, 40), bevel=0.001)
    _plant_finish("goals")


def orders():
    _plant_start(154)
    box("Board", (0.26, 0.03, 0.2), (0, 0, 0.12), rgb(150, 104, 66), bevel=0.006)
    for i, (x, z) in enumerate(((-0.06, 0.14), (0.06, 0.11))):
        box(f"Note{i}", (0.09, 0.004, 0.12), (x, -0.018, z), rgb(244, 236, 214), bevel=0.002, rot=(0, 0.06 * (i * 2 - 1), 0))
        ball(f"Pin{i}", 0.008, (x, -0.024, z + 0.05), rgb(196, 40, 34))
    for sx in (-1, 1):
        rod(f"Leg{sx}", (sx * 0.1, 0.0, 0.0), (sx * 0.1, 0.0, 0.05), 0.01, rgb(120, 86, 56))
    _plant_finish("orders")


def settings():
    """Settings: a wooden cog wheel (like the water wheel's gearing) on its axle."""
    _plant_start(155)
    cyl("Wheel", 0.11, 0.035, (0, 0, 0.12), WOODC, verts=32, rot=(math.pi / 2, 0, 0))
    for i in range(12):
        a = i * math.tau / 12
        box(f"Cog{i}", (0.035, 0.035, 0.03), (math.cos(a) * 0.125, 0, 0.12 + math.sin(a) * 0.125), rgb(150, 110, 70), bevel=0.006,
            rot=(0, -a, 0))
    cyl("Axle", 0.02, 0.06, (0, 0, 0.12), rgb(80, 70, 60), verts=16, rot=(math.pi / 2, 0, 0))
    _plant_finish("settings")


def person():
    """A person: a wooden kokeshi doll (painted kimono, black hair), the game's way of saying 'someone'."""
    _plant_start(156)
    lath("Body", [(0.0, 0.0), (0.06, 0.0), (0.062, 0.02), (0.05, 0.16), (0.04, 0.18), (0.0, 0.18)], (0, 0, 0), rgb(196, 60, 50))
    ball("Head", 0.055, (0, 0, 0.23), rgb(240, 222, 196))
    ball("Hair", 0.057, (0, 0.006, 0.245), rgb(36, 30, 28), sc=(1, 1, 0.75))
    for i in range(3):
        ball(f"Flower{i}", 0.012, (0.0 + (i - 1) * 0.03, -0.055, 0.08 + i * 0.02), rgb(240, 200, 80), sc=(1, 0.3, 1))
    _plant_finish("person")


def heart():
    """A heart: the classic outline, cut thick from red lacquered wood, its edges softened."""
    _plant_start(157)
    pts = []
    for i in range(48):
        t = i / 48 * math.tau
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * 0.009, 0.0, 0.17 + z * 0.009))
    me = bpy.data.meshes.new("Heart")
    me.from_pydata(pts, [], [list(range(48))])
    o = bpy.data.objects.new("Heart", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    sol = o.modifiers.new("T", "SOLIDIFY")
    sol.thickness = 0.06
    sol.offset = 0.0
    bv = o.modifiers.new("B", "BEVEL")
    bv.width = 0.02
    bv.segments = 4
    P(o, rgb(206, 52, 62))
    _plant_finish("heart")


def star():
    _plant_start(158)
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r_ = 0.15 if i % 2 == 0 else 0.065
        pts.append((math.cos(a) * r_, 0.0, 0.16 + math.sin(a) * r_))
    me = bpy.data.meshes.new("Star")
    me.from_pydata(pts + [(0, -0.03, 0.16), (0, 0.03, 0.16)], [],
                   [[i, (i + 1) % 10, 10] for i in range(10)] + [[(i + 1) % 10, i, 11] for i in range(10)])
    o = bpy.data.objects.new("Star", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    P(o, rgb(236, 186, 60))
    _plant_finish("star")


def clock():
    """A clock: a wooden-cased wall clock face with its hands at ten past ten."""
    _plant_start(159)
    cyl("Case", 0.13, 0.04, (0, 0, 0.14), rgb(120, 80, 50), verts=32, rot=(math.pi / 2, 0, 0))
    cyl("Face", 0.11, 0.004, (0, -0.021, 0.14), rgb(244, 236, 214), verts=32, rot=(math.pi / 2, 0, 0))
    for i in range(12):
        a = i * math.tau / 12
        box(f"Mark{i}", (0.006, 0.003, 0.016), (math.sin(a) * 0.09, -0.024, 0.14 + math.cos(a) * 0.09), rgb(50, 44, 40), bevel=0.001,
            rot=(0, a, 0))
    box("Hour", (0.008, 0.003, 0.055), (-0.02, -0.026, 0.155), rgb(40, 36, 34), bevel=0.001, rot=(0, -1.0, 0))
    box("Minute", (0.006, 0.003, 0.08), (0.025, -0.027, 0.165), rgb(40, 36, 34), bevel=0.001, rot=(0, 1.0, 0))
    _plant_finish("clock")


def sickle():
    _plant_start(160)
    rod("Handle", (-0.04, 0.0, 0.0), (-0.04, 0.0, 0.2), 0.014, WOODC)
    c = Vector((0.04, 0.0, 0.2))
    prev = Vector((-0.04, 0.0, 0.2))
    for i in range(1, 9):
        a = math.pi - i * math.pi / 8 * 0.9
        p = c + Vector((math.cos(a) * 0.09, 0.0, math.sin(a) * 0.09))
        box(f"Blade{i}", ((p - prev).length + 0.004, 0.004, 0.02 - i * 0.0015), (prev + p) / 2, rgb(190, 194, 198), bevel=0.001,
            rot=(0, -math.atan2(p.z - prev.z, p.x - prev.x), 0))
        prev = p
    _plant_finish("sickle")


def lantern():
    """A chōchin: a round red paper lantern on its bamboo ribs (fine rings), black lacquered caps top and bottom, a
    warm light inside, its hanging cord. (The HUD's atmosphere picture: it must read at 40 px.)"""
    _plant_start(161)
    prof = [(0.0, 0.03), (0.07, 0.035), (0.11, 0.07), (0.125, 0.13), (0.11, 0.19), (0.07, 0.225), (0.0, 0.23)]
    o = lath("Paper", prof, (0, 0, 0), rgb(214, 56, 44), verts=32)
    o["vgrad"] = [*rgb(196, 44, 36), *rgb(250, 150, 80), 0.03, 0.15]
    for i in range(7):  # (the ribs)
        z = 0.05 + i * 0.028
        rr = 0.125 * math.sin(math.pi * (z - 0.03) / 0.2) + 0.002
        bpy.ops.mesh.primitive_torus_add(major_radius=max(0.04, rr), minor_radius=0.002, major_segments=32, minor_segments=4,
                                         location=(0, 0, z))
        t = bpy.context.active_object
        t.data.materials.append(M())
        P(t, rgb(150, 36, 30))
    cyl("CapTop", 0.06, 0.02, (0, 0, 0.235), LACQUER_BLACK, verts=24)
    cyl("CapBottom", 0.06, 0.02, (0, 0, 0.025), LACQUER_BLACK, verts=24)
    box("Mark", (0.05, 0.004, 0.07), (0, -0.124, 0.13), rgb(30, 26, 24), bevel=0.002)
    rod("Cord", (0, 0, 0.245), (0, 0, 0.3), 0.004, rgb(40, 34, 30))
    _plant_finish("lantern")


ALL = {**TESTS, "ayu": ayu_catch, "dango": dango_skewer, "net": net_tool, "cleaning_tool": cleaning_tool,
       "bamboo": bamboo_mat}
for _f in (persimmon, mikan, ume, yusura, kuwa, cucumber, carp, tai, tako, shijimi, nori, stone, plank, nail, rope, land_deed,
           axe, saw, pickaxe, cow_feed, yomogi, kabutomushi, onigiri, yaki_onigiri, mochi, tofu, aburaage, inari, egg, milk, purin,
           castella, imo_yokan, senbei, taiyaki, ichigo_daifuku, green_tea, hojicha, sesame_tea, matcha, matcha_latte, kakigori,
           udon, tsukimi_udon, kitsune_udon, houtou, oden, gyoza, okonomiyaki, takoyaki, tempura, tamagoyaki, kunsei_tamago,
           iburigakko, umeboshi, miso, soy_sauce, anko, dashi, noodle_dough, clam_soup, grilled_ayu, smoked_ayu, smoked_carp,
           carp_kabayaki, tai_shioyaki, tai_nigiri, ayu_zushi, norimaki, fish_trap, sapling, seed_bag, kokorozuke, kitsunebi,
           lost_fan, lost_comb, lost_pouch, lost_charm, lost_letter, lost_pipe, lost_bell, lost_scarf, build, book, goals, orders,
           settings, person, heart, star, clock, sickle, lantern):
    ALL.setdefault(_f.__name__, _f)
ALL.pop("fertilizer", None)  # (the test's sack stays: below)
ALL["fertilizer"] = fertilizer
## The crops: their own ripe plants (crop_plants.py) except where a harvested good reads better (rice, daikon,
## cucumber above). The storehouse, shop and home are the world's own models (icon_capture.gd WORLD_ICONS).
PLANT_CROPS = ["ancient_tea", "azuki", "bamboo_shoot", "black_soybean", "cabbage", "chestnut", "edamame", "eggplant",
               "golden_rice", "kabocha", "matsutake", "napa_cabbage", "purple_carrot", "sakura_leaf", "sesame", "soybeans",
               "strawberry", "sweet_potato", "tea_leaves", "watermelon", "wheat", "white_strawberry", "yuzu"]


def plant_crop(crop):
    rnd = _plant_start(zlib_crc(crop))
    cp.CROPS[crop](3, rnd)
    DENSIFY[0] = False
    try:
        _plant_finish(crop)
    finally:
        DENSIFY[0] = True


def zlib_crc(s):
    import zlib
    return zlib.crc32(s.encode())


# === D302: the detail pass (the owner: "not detailed enough") — new versions replace the first ones in ALL ============

def _rice_on(o, rnd, n=260, above=-1.0, size=0.003):
    bpy.context.view_layer.update()
    grains(o.name + "Grains", surface_points(o, n, rnd, above), size, RICE, rnd)


def _flakes(rnd, n, cx, cy, r, z, c=rgb(206, 150, 120)):
    """Katsuobushi: thin curled flakes, pink-brown, each its own size and curl."""
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, r)
        o = box(f"Flake{i}", (rnd.uniform(0.012, 0.026), rnd.uniform(0.008, 0.016), 0.0012), (cx + math.cos(a) * d, cy + math.sin(a) * d,
                z + rnd.uniform(0, 0.01)), tuple(Vector(c) * rnd.uniform(0.85, 1.1)), bevel=0.0004,
                rot=(rnd.uniform(-0.9, 0.9), rnd.uniform(-0.6, 0.6), rnd.uniform(0, 3)))
        pat(o, "fibre")


def _dots(rnd, n, cx, cy, r, z, c, size=0.0025):
    pts = []
    for i in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, r)
        pts.append(Vector((cx + math.cos(a) * d, cy + math.sin(a) * d, z)))
    o = grains("Dots", pts, size, c, rnd, jitter=0.15)
    return o


def yaki_onigiri2():
    rnd = _plant_start(82)
    z = plate(0.16, GLAZE_CELADON)
    for i, x in enumerate((-0.05, 0.06)):
        o = _onigiri_shape(f"YakiOnigiri{i}", (x, i * 0.03, z + 0.065), rgb(200, 140, 70))
        pat(o, "char", f=60.0, charc=(0.36, 0.18, 0.08))
        bpy.context.view_layer.update()
        grains(f"YakiGrains{i}", surface_points(o, 300, rnd, above=z + 0.03), 0.0031, rgb(206, 146, 74), rnd, jitter=0.25)
    _plant_finish("yaki_onigiri")


def mochi2():
    rnd = _plant_start(83)
    z = plate(0.15, LACQUER_RED)
    for i, (x, y) in enumerate(((-0.05, 0.0), (0.05, 0.02), (0.0, 0.07))):
        o = ball(f"Mochi{i}", 0.05, (x, y, z + 0.03), rgb(248, 244, 236), sc=(1.0, 1.0, 0.62), bump=0.03, seed=i)
        pat(o, "pores", f=520.0, seed=i)
        bpy.context.view_layer.update()
        grains(f"Flour{i}", surface_points(o, 90, rnd, above=z + 0.04), 0.0022, rgb(255, 255, 252), rnd, jitter=0.05)
    _plant_finish("mochi")


def aburaage2():
    rnd = _plant_start(86)
    z = plate(0.16, GLAZE_WHITE)
    for i in range(2):
        o = ball(f"Age{i}", 0.08, (0.0, -0.03 + i * 0.06, z + 0.015 + i * 0.02), rgb(214, 158, 72), sc=(1.4, 0.8, 0.22), bump=0.12, seed=i)
        o.rotation_euler = (0, 0, 0.15 * i)
        pat(o, "char", f=70.0, charc=(0.62, 0.38, 0.14))
    _plant_finish("aburaage")


def inari2():
    rnd = _plant_start(87)
    z = plate(0.16, LACQUER_BLACK)
    for i, x in enumerate((-0.05, 0.05)):
        o = ball(f"Inari{i}", 0.05, (x, 0, z + 0.04), rgb(190, 126, 54), sc=(1.25, 0.85, 0.8), bump=0.14, seed=i)
        pat(o, "char", f=80.0, charc=(0.5, 0.28, 0.1))
        r_ = ball(f"InariRice{i}", 0.032, (x + 0.05, 0, z + 0.05), RICE, sc=(0.5, 0.8, 0.75), bump=0.04)
        _rice_on(r_, rnd, 90, size=0.0028)
    for i in range(10):
        _dots(rnd, 1, -0.05 + (i % 2) * 0.1, 0.0, 0.04, z + 0.075, rgb(236, 220, 180), size=0.002)
    _plant_finish("inari")


def castella2():
    _plant_start(91)
    pat(box("Paper", (0.26, 0.16, 0.003), (0, 0, 0.002), rgb(240, 232, 214), bevel=0.001), "fibre")
    for i in range(2):
        x = -0.06 + i * 0.12
        pat(box(f"Sponge{i}", (0.1, 0.12, 0.07), (x, 0, 0.04), rgb(246, 206, 110), bevel=0.004), "pores", f=700.0, seed=i)
        pat(box(f"Crust{i}", (0.1, 0.12, 0.012), (x, 0, 0.078), rgb(140, 76, 34), bevel=0.003), "char", f=90.0, charc=(0.36, 0.18, 0.08))
        pat(box(f"Bottom{i}", (0.1, 0.12, 0.006), (x, 0, 0.006), rgb(180, 110, 50), bevel=0.002), "char", f=90.0)
        _dots(random.Random(i), 14, x, 0.0, 0.04, 0.0002, rgb(240, 200, 120), size=0.0025)  # (zarame sugar under it)
    _plant_finish("castella")


def senbei2():
    rnd = _plant_start(93)
    for i in range(4):
        o = cyl(f"Senbei{i}", 0.08, 0.012, (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), 0.008 + i * 0.013), rgb(196, 136, 70),
                verts=40)
        pat(o, "char", f=55.0, charc=(0.42, 0.22, 0.08))
    o = cyl("SenbeiUp", 0.08, 0.012, (0.07, 0.0, 0.08), rgb(200, 140, 72), verts=40, rot=(0, 1.2, 0))
    pat(o, "char", f=55.0, charc=(0.42, 0.22, 0.08))
    pat(box("Nori", (0.05, 0.004, 0.11), (0.09, -0.007, 0.08), NORI, bevel=0.002, rot=(0, 1.2, 0)), "fibre")
    _dots(rnd, 30, 0.0, 0.0, 0.07, 0.06, rgb(240, 230, 200), size=0.0022)  # (sesame on the top one)
    _plant_finish("senbei")


def taiyaki2():
    """D1106: a taiyaki, golden from its mould, on a white plate (taiyaki_cake: a fish cake, not a fish)."""
    _plant_start(94)
    z = plate(0.17, GLAZE_WHITE)
    taiyaki_cake("Taiyaki", rgb(222, 160, 78), (0.0, 0.0, z), rot=0.25)
    _plant_finish("taiyaki")


def ichigo_daifuku2():
    rnd = _plant_start(95)
    z = plate(0.15, LACQUER_RED)
    for i, x in enumerate((-0.05, 0.05)):
        pat(ball(f"Daifuku{i}", 0.05, (x, 0, z + 0.035), rgb(250, 246, 240), sc=(1, 1, 0.75), bump=0.02), "pores", f=520.0)
        b = ball(f"Berry{i}", 0.025, (x, 0, z + 0.075), rgb(214, 36, 44), sc=(1, 1, 1.2))
        pat(b, "speckle", f=600.0, dark=(0.95, 0.85, 0.4))  # (the seeds)
        for c_ in range(5):
            leaf(f"Calyx{i}{c_}", (x, 0, z + 0.1), c_ * 1.26, 0.25, 0.02, 0.01, rgb(80, 130, 60), bend=0.1)
    _plant_finish("ichigo_daifuku")


def kakigori2():
    rnd = _plant_start(98)
    pat(lath("Cup", [(0.0, 0.0), (0.04, 0.0), (0.045, 0.03), (0.1, 0.1), (0.096, 0.1)], (0, 0, 0), rgb(200, 220, 234), verts=48),
        "glaze", rim=0.1)
    ice = ball("Ice", 0.1, (0, 0, 0.12), rgb(240, 244, 248), sc=(1, 1, 0.85), bump=0.08)
    bpy.context.view_layer.update()
    grains("IceShavings", surface_points(ice, 500, rnd, above=0.1), 0.004, rgb(248, 250, 252), rnd, jitter=0.06)
    syr = ball("Syrup", 0.08, (0.01, 0, 0.17), rgb(222, 40, 70), sc=(1, 1, 0.35), bump=0.1)
    pat(syr, "mottle", amp=0.15, f=40.0)
    _plant_finish("kakigori")


def oden2():
    rnd = _plant_start(99)
    pat(lath("Pot", [(0.0, 0.0), (0.14, 0.0), (0.16, 0.08), (0.165, 0.1), (0.155, 0.1)], (0, 0, 0), rgb(70, 62, 56), verts=48), "metal",
        patina=(0.3, 0.28, 0.26))
    broth(0.15, 0.102, rgb(196, 160, 100), rnd)
    pat(cyl("Daikon", 0.04, 0.03, (-0.06, 0.0, 0.115), rgb(226, 210, 160), verts=24), "mottle", amp=0.12, f=60.0)
    pat(ball("Egg", 0.03, (0.05, 0.04, 0.12), rgb(206, 170, 110), sc=(1, 1, 1.2)), "mottle", amp=0.1)
    pat(box("Konnyaku", (0.06, 0.05, 0.02), (0.04, -0.05, 0.112), rgb(110, 104, 100), bevel=0.006, rot=(0, 0, 0.4)), "speckle", f=500.0,
        dark=(0.2, 0.2, 0.2))
    skewer((0.0, 0.0, 0.08), (0.03, 0.08, 0.26))
    pat(ball("Chikuwa", 0.022, (0.01, 0.03, 0.15), rgb(196, 140, 80), sc=(1, 1, 2.0)), "char", f=80.0)
    pat(box("Karashi", (0.02, 0.02, 0.008), (-0.1, 0.05, 0.11), rgb(226, 190, 40), bevel=0.004), "mottle")
    _plant_finish("oden")


def gyoza2():
    rnd = _plant_start(100)
    z = plate(0.17, GLAZE_WHITE)
    for i in range(5):
        x = -0.1 + i * 0.05
        o = ball(f"Gyoza{i}", 0.045, (x, 0.0, z + 0.02), rgb(240, 228, 200), sc=(0.55, 1.15, 0.55))
        o["vgrad"] = [*rgb(150, 92, 40), *rgb(240, 228, 200), z, z + 0.025]
        o.rotation_euler = (0, 0, 0.15)
        pat(o, "char", f=120.0, charc=(0.55, 0.32, 0.12))
        for k_ in range(6):  # (the pleats along its top)
            yy = -0.035 + k_ * 0.014
            rod(f"Pleat{i}{k_}", (x - 0.004 + yy * 0.15, yy, z + 0.043), (x + 0.012 + yy * 0.15, yy + 0.006, z + 0.036), 0.003,
                rgb(236, 224, 196))
    pat(cyl("Tare", 0.03, 0.01, (0.12, 0.1, z + 0.005), rgb(70, 36, 20), verts=24), "mottle")
    _plant_finish("gyoza")


def okonomiyaki2():
    rnd = _plant_start(101)
    z = plate(0.17, GLAZE_WHITE)
    pat(ball("Cake", 0.13, (0, 0, z + 0.02), rgb(196, 140, 70), sc=(1, 1, 0.22), bump=0.06), "char", f=40.0)
    pat(ball("Sauce", 0.11, (0, 0, z + 0.035), rgb(80, 40, 20), sc=(1, 1, 0.1), bump=0.03), "mottle", amp=0.15, f=60.0)
    for i in range(5):
        rod(f"Mayo{i}", (-0.09, -0.08 + i * 0.04, z + 0.05), (0.09, -0.06 + i * 0.04 + 0.02, z + 0.05), 0.0035, rgb(250, 244, 220))
    _flakes(rnd, 40, 0, 0, 0.08, z + 0.056)
    _dots(rnd, 50, 0, 0, 0.1, z + 0.055, rgb(80, 130, 50), size=0.002)
    _plant_finish("okonomiyaki")


def takoyaki2():
    rnd = _plant_start(102)
    pat(box("Boat", (0.26, 0.15, 0.02), (0, 0, 0.01), rgb(210, 180, 130), bevel=0.004), "grain", axis="x")
    for i in range(6):
        x, y = -0.08 + (i % 3) * 0.08, -0.035 + (i // 3) * 0.07
        pat(ball(f"Ball{i}", 0.034, (x, y, 0.05), rgb(198, 140, 70), bump=0.05, seed=i), "char", f=70.0)
        pat(ball(f"Sauce{i}", 0.03, (x, y, 0.07), rgb(80, 40, 20), sc=(1, 1, 0.4)), "mottle", amp=0.15)
    _flakes(rnd, 30, 0, 0, 0.1, 0.09)
    _dots(rnd, 40, 0, 0, 0.11, 0.088, rgb(80, 130, 50), size=0.0018)
    skewer((0.08, 0.035, 0.06), (0.16, 0.1, 0.16))
    _plant_finish("takoyaki")


def tempura2():
    rnd = _plant_start(103)
    z = plate(0.17, GLAZE_INDIGO)
    pat(box("Paper", (0.2, 0.16, 0.002), (0, 0, z + 0.002), rgb(244, 240, 228), bevel=0.001, rot=(0, 0, 0.2)), "fibre")
    for i in range(2):
        pts = [Vector((-0.08 + 0.03 * t, -0.03 + i * 0.06, z + 0.03 + 0.03 * math.sin(t * 0.8))) for t in range(6)]
        for s_ in range(5):
            cp.stem(f"Shrimp{i}{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), 0.026 - s_ * 0.003, 0.024 - s_ * 0.003, rgb(226, 182, 96),
                    verts=12, curve=False)
            sh = cp.PARTS[-1][0]
            pat(sh, "char", f=90.0, charc=(0.7, 0.48, 0.2))
            bpy.context.view_layer.update()
            grains(f"Batter{i}{s_}", surface_points(sh, 40, rnd, above=z + 0.03), 0.004, rgb(232, 196, 110), rnd, jitter=0.2)
        leaf(f"Tail{i}", tuple(pts[-1]), 0.0, 0.5, 0.03, 0.025, rgb(214, 70, 50), bend=0.2)
    kb = ball("Kabocha", 0.05, (0.08, 0.0, z + 0.03), rgb(222, 176, 90), sc=(1.1, 0.5, 0.7), bump=0.06)
    bpy.context.view_layer.update()
    grains("BatterK", surface_points(kb, 80, rnd, above=z + 0.03), 0.004, rgb(232, 196, 110), rnd, jitter=0.2)
    _plant_finish("tempura")


def tamagoyaki2():
    _plant_start(104)
    z = plate(0.16, GLAZE_CELADON)
    for i in range(3):
        o = box(f"Roll{i}", (0.045, 0.1, 0.055), (-0.05 + i * 0.05, 0, z + 0.03), rgb(248, 206, 80), bevel=0.012)
        pat(o, "grain", axis="y")  # (the rolled layers show as fine lines)
        for k_ in range(3):  # (a few browned spots)
            pat(ball(f"Brown{i}{k_}", 0.008, (-0.05 + i * 0.05 + (k_ - 1) * 0.012, -0.02 + k_ * 0.02, z + 0.058), rgb(220, 160, 60),
                     sc=(1, 1, 0.2)), "none")
    leaf("Shiso", (0.0, 0.07, z), 1.6, 0.05, 0.09, 0.06, rgb(70, 130, 60), bend=0.1)
    _plant_finish("tamagoyaki")


def miso2():
    rnd = _plant_start(108)
    pat(lath("Tub", [(0.0, 0.0), (0.12, 0.0), (0.13, 0.13), (0.12, 0.13)], (0, 0, 0), WOODC, verts=48), "grain", axis="z")
    for z in (0.03, 0.1):
        cyl("Hoop", 0.128 + z * 0.06, 0.012, (0, 0, z), rgb(110, 90, 60), verts=40)
    m_ = ball("Miso", 0.115, (0, 0, 0.125), rgb(176, 116, 54), sc=(1, 1, 0.22), bump=0.08)
    pat(m_, "mottle", amp=0.15, f=50.0)
    _dots(rnd, 40, 0, 0, 0.09, 0.146, rgb(206, 156, 90), size=0.004)  # (soybean bits)
    rod("Paddle", (0.02, 0.0, 0.13), (0.1, 0.06, 0.28), 0.006, BAMBOO, wood=True)
    _plant_finish("miso")


def noodle_dough2():
    rnd = _plant_start(112)
    pat(box("Board", (0.34, 0.24, 0.02), (0, 0, 0.01), rgb(196, 160, 116), bevel=0.004), "grain", axis="x")
    pat(ball("Dough", 0.08, (-0.03, 0, 0.05), rgb(244, 236, 214), sc=(1.1, 1, 0.5), bump=0.04), "pores", f=400.0)
    pat(cyl("Pin", 0.018, 0.3, (0.08, 0.0, 0.04), rgb(184, 140, 90), rot=(math.pi / 2, 0, 0.4)), "grain", axis="y")
    _dots(rnd, 90, 0, 0, 0.15, 0.021, rgb(252, 252, 248), size=0.0025)
    _plant_finish("noodle_dough")


def grilled_ayu2():
    rnd = _plant_start(114)
    plate(0.2, GLAZE_WHITE)
    b = fish("Ayu", back=rgb(120, 96, 60), belly=rgb(214, 196, 160), fin=rgb(110, 80, 50), mark=rgb(196, 150, 70), z=0.07)
    pat(b, "char", f=60.0, charc=(0.3, 0.18, 0.08))
    skewer((-0.22, 0.0, 0.12), (0.22, 0.0, 0.0))
    _dots(rnd, 60, -0.15, 0.0, 0.04, 0.09, rgb(250, 250, 250), size=0.002)  # (salt crusted on the tail)
    _plant_finish("grilled_ayu")


def tai_shioyaki2():
    rnd = _plant_start(118)
    plate(0.21, rgb(150, 178, 190))
    b = fish("Tai", length=0.3, height=0.13, back=rgb(196, 90, 70), belly=rgb(236, 206, 180), fin=rgb(200, 110, 80), z=0.08, flat=0.035)
    pat(b, "char", f=50.0, charc=(0.45, 0.22, 0.12))
    bpy.context.view_layer.update()
    grains("Salt", surface_points(b, 120, rnd, above=0.1), 0.0022, rgb(252, 252, 252), rnd, jitter=0.03)
    leaf("Haran", (0.0, 0.1, 0.02), 0.0, 0.05, 0.25, 0.08, rgb(60, 120, 60), bend=0.1)
    _plant_finish("tai_shioyaki")


def _nigiri2(x, y, z, top, rnd, stripes=True):
    sh = ball(f"Shari{x}", 0.04, (x, y, z + 0.02), RICE, sc=(1.3, 0.75, 0.55), bump=0.05)
    _rice_on(sh, rnd, 140, size=0.0028)
    n = box(f"Neta{x}", (0.11, 0.05, 0.012), (x, y, z + 0.045), top, bevel=0.006, rot=(0, 0.05, 0))
    pat(n, "grain", axis="y") if stripes else pat(n, "speckle", f=400.0)


def tai_nigiri2():
    rnd = _plant_start(119)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.06, 0.07)):
        _nigiri2(x, 0.0, z, rgb(246, 214, 206), rnd)
    pat(ball("Wasabi", 0.012, (0.13, 0.05, z + 0.01), rgb(130, 170, 70), bump=0.1), "mottle", amp=0.15)
    _plant_finish("tai_nigiri")


def ayu_zushi2():
    rnd = _plant_start(120)
    z = tray(0.3, 0.16, rgb(186, 150, 100))
    for i, x in enumerate((-0.07, 0.0, 0.07)):
        _nigiri2(x, 0.0, z, rgb(176, 166, 124), rnd, stripes=False)
    leaf("Bamboo", (-0.14, 0.06, z), 0.0, 0.05, 0.28, 0.06, rgb(70, 130, 60), bend=0.1)
    _plant_finish("ayu_zushi")


def norimaki2():
    rnd = _plant_start(121)
    z = plate(0.16, GLAZE_INDIGO)
    for i, (x, y) in enumerate(((-0.05, -0.03), (0.04, -0.03), (-0.005, 0.05), (0.08, 0.05))):
        pat(cyl(f"Nori{i}", 0.035, 0.04, (x, y, z + 0.02), NORI, verts=36), "fibre")
        cyl(f"Rice{i}", 0.03, 0.041, (x, y, z + 0.02), RICE, verts=36)
        grains(f"Cut{i}", [Vector((x + math.cos(a) * d, y + math.sin(a) * d, z + 0.0415)) for a, d in
                           [(rnd.uniform(0, 6.3), rnd.uniform(0.012, 0.028)) for _ in range(40)]], 0.0028, RICE, rnd)
        cyl(f"Fill{i}", 0.01, 0.042, (x + 0.005, y, z + 0.02), rgb(240, 196, 70), verts=16)
        cyl(f"Fill2{i}", 0.008, 0.042, (x - 0.008, y + 0.005, z + 0.02), rgb(80, 140, 60), verts=12)
    _plant_finish("norimaki")


ALL.update({"yaki_onigiri": yaki_onigiri2, "mochi": mochi2, "aburaage": aburaage2, "inari": inari2, "castella": castella2,
            "senbei": senbei2, "taiyaki": taiyaki2, "ichigo_daifuku": ichigo_daifuku2, "kakigori": kakigori2, "oden": oden2,
            "gyoza": gyoza2, "okonomiyaki": okonomiyaki2, "takoyaki": takoyaki2, "tempura": tempura2, "tamagoyaki": tamagoyaki2,
            "miso": miso2, "noodle_dough": noodle_dough2, "grilled_ayu": grilled_ayu2, "tai_shioyaki": tai_shioyaki2,
            "tai_nigiri": tai_nigiri2, "ayu_zushi": ayu_zushi2, "norimaki": norimaki2})


def saw2():
    _plant_start(67)
    rod("Handle", (-0.2, 0.0, 0.04), (-0.08, 0.0, 0.1), 0.016, rgb(150, 104, 66), wood=True)
    for k_ in range(3):  # (the handle's rattan wrap)
        t = 0.2 + k_ * 0.3
        a_ = Vector((-0.2, 0.0, 0.04)).lerp(Vector((-0.08, 0.0, 0.1)), t)
        rod(f"Wrap{k_}", tuple(a_ + Vector((0, -0.018, 0))), tuple(a_ + Vector((0, 0.018, 0))), 0.004, rgb(120, 80, 50))
    outline = [(0.0, 0.0), (0.3, -0.012), (0.3, 0.05), (0.0, 0.03)]
    teeth = []
    for t in range(24):  # (the teeth along its lower edge)
        x = 0.012 * t
        teeth += [(x, -0.0005 * t), (x + 0.006, -0.0005 * t - 0.008)]
    blade("Blade", [(0.0, 0.03), (0.3, 0.05), (0.3, -0.012)] + list(reversed(teeth)), 0.003, rgb(186, 190, 194),
          loc=(-0.08, 0.0, 0.1), rot=(0, 0.45, 0), bevel=0.0)
    _plant_finish("saw")


def pickaxe2():
    _plant_start(68)
    rod("Handle", (0.0, 0.0, 0.0), (0.0, 0.0, 0.34), 0.016, WOODC, wood=True)
    head = [(-0.17, -0.005), (-0.1, 0.012), (-0.03, 0.022), (0.0, 0.026), (0.03, 0.022), (0.1, 0.012), (0.17, -0.005),
            (0.1, -0.008), (0.03, -0.012), (0.0, -0.014), (-0.03, -0.012), (-0.1, -0.008)]
    blade("Head", head, 0.03, rgb(80, 82, 86), loc=(0.0, 0.0, 0.33), rust=True, bevel=0.004)
    pat(cyl("Collar", 0.022, 0.05, (0, 0, 0.33), rgb(70, 70, 72), verts=20), "metal")
    _plant_finish("pickaxe")


def sickle2():
    _plant_start(160)
    rod("Handle", (-0.04, 0.0, 0.0), (-0.04, 0.0, 0.2), 0.014, WOODC, wood=True)
    pts_o, pts_i = [], []
    for i in range(13):  # (a crescent: the back thick, the edge thin and bright)
        a = math.pi - i * math.pi / 12 * 0.92
        pts_o.append((0.04 + math.cos(a) * 0.1, 0.2 + math.sin(a) * 0.1))
        pts_i.append((0.045 + math.cos(a) * 0.082, 0.2 + math.sin(a) * 0.075))
    blade("Blade", pts_o + list(reversed(pts_i)), 0.004, rgb(176, 180, 186), bevel=0.0005)
    pat(cyl("Ferrule", 0.017, 0.02, (-0.04, 0.0, 0.195), rgb(90, 88, 86), verts=16), "metal", rust=True)
    _plant_finish("sickle")


def build2():
    rnd = _plant_start(151)
    pat(box("Plank", (0.3, 0.12, 0.025), (0, 0, 0.012), rgb(196, 150, 100), bevel=0.004), "grain", axis="x")
    rod("Handle", (-0.12, -0.04, 0.04), (0.08, 0.04, 0.075), 0.011, WOODC, wood=True)
    pat(cyl("HammerHead", 0.022, 0.11, (0.1, 0.05, 0.08), rgb(70, 72, 76), verts=24, rot=(math.pi / 2, 0, -0.4)), "metal", rust=True)
    for i in range(3):
        pat(box(f"Nail{i}", (0.005, 0.005, 0.05), (-0.07 + i * 0.04, -0.025, 0.05), rgb(80, 78, 74), bevel=0.001), "metal", rust=True)
        pat(cyl(f"NailHead{i}", 0.006, 0.003, (-0.07 + i * 0.04, -0.025, 0.076), rgb(90, 88, 84), verts=10), "metal")
    _dots(rnd, 20, 0.05, -0.02, 0.06, 0.026, rgb(220, 180, 130), size=0.003)  # (wood shavings)
    _plant_finish("build")


def net2():
    """An insect net: a bamboo pole with its nodes, a bent-cane hoop and a soft net bag woven of fine white thread."""
    _plant_start(132)
    rod("Pole", (-0.2, 0.0, 0.0), (0.01, 0.0, 0.2), 0.012, BAMBOO, wood=True)
    for t in (0.3, 0.6):
        pat(cyl(f"Node{t}", 0.014, 0.008, tuple(Vector((-0.2, 0, 0)).lerp(Vector((0.01, 0, 0.2)), t)), rgb(176, 150, 96),
                verts=14, rot=(0, -0.8, 0)), "grain")
    c = Vector((0.08, 0.0, 0.27))
    hoop = [c + Vector((math.cos(t / 24 * math.tau) * 0.11, 0.0, math.sin(t / 24 * math.tau) * 0.11)) for t in range(25)]
    for i in range(24):
        rod(f"Rim{i}", tuple(hoop[i]), tuple(hoop[i + 1]), 0.0045, rgb(150, 110, 60))
    thread = rgb(244, 244, 236)
    depth = Vector((0.0, 0.14, -0.04))  # (the bag hangs back from the hoop)
    for k_ in range(16):  # (the net's long threads from the hoop to the bag's end)
        h = hoop[k_ * 24 // 16]
        tip = c + depth + (h - c) * 0.25
        mid = h.lerp(tip, 0.5) + depth * 0.15 + Vector((0, 0, -0.02))
        rod(f"Warp{k_}", tuple(h), tuple(mid), 0.0012, thread)
        rod(f"WarpB{k_}", tuple(mid), tuple(tip), 0.0012, thread)
    for ring in range(1, 6):  # (the rings across them)
        f = ring / 6.0
        ring_pts = []
        for k_ in range(17):
            h = hoop[(k_ % 16) * 24 // 16]
            tip = c + depth + (h - c) * 0.25
            mid = h.lerp(tip, 0.5) + depth * 0.15 + Vector((0, 0, -0.02))
            ring_pts.append(h.lerp(mid, f * 2) if f < 0.5 else mid.lerp(tip, (f - 0.5) * 2))
        for k_ in range(16):
            rod(f"Weft{ring}_{k_}", tuple(ring_pts[k_]), tuple(ring_pts[k_ + 1]), 0.0011, thread)
    _plant_finish("net")


def fish_trap2():
    _plant_start(131)
    for i in range(32):
        a = i * math.tau / 32
        rod(f"Strip{i}", (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.02), (math.cos(a) * 0.03, math.sin(a) * 0.03, 0.36), 0.0035,
            tuple(Vector(BAMBOO) * (0.9 + 0.1 * math.sin(i * 2.3))), wood=True)
    for j, z in enumerate((0.04, 0.08, 0.12, 0.16, 0.2, 0.24, 0.28, 0.32)):
        r_ = 0.13 - (z - 0.02) * 0.29
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.0035, major_segments=40, minor_segments=5, location=(0, 0, z))
        o = bpy.context.active_object
        o.name = f"Hoop{j}"
        o.data.materials.append(M())
        pat(P(o, rgb(150, 120, 70)), "fibre")
    rod("Cord", (0.03, 0.0, 0.36), (0.12, 0.0, 0.42), 0.003, rgb(196, 170, 120), curve=True)
    _plant_finish("fish_trap")


def land_deed2():
    rnd = _plant_start(65)
    pat(box("Paper", (0.28, 0.2, 0.003), (0.02, 0.0, 0.03), rgb(240, 230, 206), bevel=0.001, rot=(0.12, 0, 0)), "fibre")
    pat(cyl("Roll", 0.028, 0.24, (-0.13, 0.0, 0.03), rgb(234, 222, 196), rot=(math.pi / 2, 0, 0)), "fibre")
    for sy in (-1, 1):
        cyl("Knob", 0.012, 0.03, (-0.13, sy * 0.13, 0.03), rgb(110, 70, 40), rot=(math.pi / 2, 0, 0))
    for c_ in range(7):  # (ink columns, each made of brush strokes of their own lengths)
        for k_ in range(6):
            if rnd.random() < 0.2:
                continue
            box("Ink", (0.004, rnd.uniform(0.008, 0.016), 0.0008), (-0.07 + c_ * 0.025, -0.07 + k_ * 0.025, 0.033 + 0.0003 * k_),
                rgb(40, 36, 34), bevel=0.0003, rot=(0.12, 0, rnd.uniform(-0.3, 0.3)))
    pat(box("Seal", (0.038, 0.038, 0.001), (0.12, 0.05, 0.048), rgb(196, 40, 34), bevel=0.002, rot=(0.12, 0, 0)), "speckle", f=600.0,
        dark=(0.95, 0.7, 0.6))
    _plant_finish("land_deed")


def lost_fan2():
    rnd = _plant_start(141)
    for i in range(11):
        a = -1.0 + i * 0.2
        o = box(f"Rib{i}", (0.01, 0.004, 0.2), (math.sin(a) * 0.1, 0.0, 0.03 + math.cos(a) * 0.1), rgb(150, 110, 70), bevel=0.001,
                rot=(0, a, 0))
        pat(o, "grain", axis="z")
    verts, faces = [], []
    for i in range(33):
        a = -1.0 + i * 2.0 / 32
        for r_ in (0.06, 0.21):
            verts.append((math.sin(a) * r_, 0.004 + 0.003 * (i % 2), 0.03 + math.cos(a) * r_))  # (pleated)
    for i in range(32):
        faces.append([i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
    me = bpy.data.meshes.new("Paper")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("Paper", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.002
    pat(P(o, rgb(236, 220, 196)), "fibre")
    pat(ball("Sun", 0.03, (0.05, 0.009, 0.18), rgb(206, 50, 44), sc=(1, 0.05, 1)), "fibre")  # (a painted red sun)
    for k_ in range(3):  # (and a few pine strokes)
        box(f"Pine{k_}", (0.04, 0.001, 0.006), (-0.07 + k_ * 0.02, 0.009, 0.15 + k_ * 0.015), rgb(60, 90, 60), bevel=0.0005,
            rot=(0, 0.3 * k_, 0))
    pat(box("Pivot", (0.02, 0.012, 0.02), (0, 0, 0.03), rgb(60, 50, 40), bevel=0.004), "metal")
    _plant_finish("lost_fan")


def lost_scarf2():
    _plant_start(148)
    for i in range(3):
        o = box(f"Fold{i}", (0.28, 0.12, 0.02), (0.0, -0.03 + i * 0.03, 0.012 + i * 0.016), rgb(150, 190, 220), bevel=0.008,
                rot=(0, 0, 0.1 * i))
        pat(o, "fibre", weave=True)
        for w in range(4):  # (its wave pattern, printed in indigo)
            pat(box(f"Wave{i}{w}", (0.03, 0.03, 0.001), (-0.1 + w * 0.06, -0.03 + i * 0.03, 0.023 + i * 0.016), rgb(50, 80, 140),
                    bevel=0.012, rot=(0, 0, 0.1 * i)), "fibre")
    _plant_finish("lost_scarf")


def book2():
    _plant_start(152)
    pat(box("Cover", (0.22, 0.28, 0.04), (0, 0, 0.02), rgb(70, 60, 110), bevel=0.006), "fibre", weave=True)
    pat(box("Pages", (0.21, 0.27, 0.03), (0.004, 0, 0.02), rgb(240, 232, 214), bevel=0.003), "grain", axis="y")
    for i in range(4):  # (the stab binding: thread through four holes)
        pat(box(f"Bind{i}", (0.03, 0.004, 0.044), (-0.095, -0.09 + i * 0.06, 0.02), rgb(236, 220, 160), bevel=0.001), "fibre")
        cyl(f"Hole{i}", 0.003, 0.045, (-0.085, -0.09 + i * 0.06, 0.02), rgb(30, 26, 24), verts=8)
    pat(box("Title", (0.04, 0.16, 0.002), (0.06, 0, 0.042), rgb(240, 232, 214), bevel=0.001), "fibre")
    for k_ in range(5):
        box(f"Kanji{k_}", (0.012, 0.016, 0.0008), (0.06, -0.06 + k_ * 0.03, 0.0435), rgb(40, 36, 34), bevel=0.0003)
    _plant_finish("book")


def settings2():
    _plant_start(155)
    pat(cyl("Wheel", 0.11, 0.035, (0, 0, 0.12), WOODC, verts=48, rot=(math.pi / 2, 0, 0)), "grain", axis="x")
    for i in range(12):
        a = i * math.tau / 12
        pat(box(f"Cog{i}", (0.035, 0.035, 0.03), (math.cos(a) * 0.125, 0, 0.12 + math.sin(a) * 0.125), rgb(150, 110, 70), bevel=0.006,
                rot=(0, -a, 0)), "grain", axis="z")
    for i in range(6):  # (spokes cut through the wheel show darker)
        a = i * math.tau / 6
        box(f"Spoke{i}", (0.07, 0.038, 0.014), (math.cos(a) * 0.05, 0, 0.12 + math.sin(a) * 0.05), rgb(130, 92, 58), bevel=0.003,
            rot=(0, -a, 0))
    pat(cyl("Axle", 0.02, 0.06, (0, 0, 0.12), rgb(80, 70, 60), verts=20, rot=(math.pi / 2, 0, 0)), "metal", rust=True)
    _plant_finish("settings")


def person2():
    _plant_start(156)
    pat(lath("Body", [(0.0, 0.0), (0.06, 0.0), (0.062, 0.02), (0.05, 0.16), (0.04, 0.18), (0.0, 0.18)], (0, 0, 0), rgb(196, 60, 50),
             verts=40), "grain", axis="z")
    pat(ball("Head", 0.055, (0, 0, 0.23), rgb(240, 222, 196)), "grain", axis="z")
    pat(ball("Hair", 0.057, (0, 0.006, 0.245), rgb(36, 30, 28), sc=(1, 1, 0.75)), "fibre")
    for i in range(5):  # (painted chrysanthemums on the kimono)
        x, z = (i % 2 - 0.5) * 0.05, 0.04 + i * 0.03
        for p_ in range(6):
            a = p_ * math.tau / 6
            ball(f"Petal{i}{p_}", 0.006, (x + math.cos(a) * 0.008, -0.056, z + math.sin(a) * 0.008), rgb(244, 206, 90), sc=(1, 0.3, 1))
        ball(f"Centre{i}", 0.004, (x, -0.058, z), rgb(200, 80, 40), sc=(1, 0.3, 1))
    for side in (-1, 1):
        ball(f"Eye{side}", 0.005, (side * 0.018, -0.052, 0.235), rgb(30, 26, 24), sc=(1.4, 0.4, 0.5))
    ball("Mouth", 0.004, (0, -0.054, 0.21), rgb(200, 60, 60), sc=(1, 0.4, 0.6))
    _plant_finish("person")


def goals2():
    rnd = _plant_start(153)
    pat(cyl("Roll", 0.025, 0.26, (0, 0.0, 0.03), rgb(240, 228, 200), rot=(0, math.pi / 2, 0)), "fibre")
    pat(box("Sheet", (0.24, 0.16, 0.003), (0, -0.09, 0.006), rgb(244, 236, 214), bevel=0.001), "fibre")
    for i in range(4):
        pat(box(f"Tick{i}", (0.018, 0.018, 0.002), (-0.08, -0.03 - i * 0.033, 0.009), rgb(196, 40, 34), bevel=0.003), "speckle")
        for w in range(4):
            box(f"Word{i}{w}", (rnd.uniform(0.012, 0.025), 0.005, 0.001), (-0.04 + w * 0.032, -0.03 - i * 0.033, 0.009), rgb(50, 44, 40),
                bevel=0.0004)
    for sy in (-1, 1):
        cyl("Knob", 0.01, 0.02, (sy * 0.14, 0.0, 0.03), rgb(110, 70, 40), rot=(0, math.pi / 2, 0))
    _plant_finish("goals")


ALL.update({"saw": saw2, "pickaxe": pickaxe2, "sickle": sickle2, "build": build2, "net": net2, "fish_trap": fish_trap2,
            "land_deed": land_deed2, "lost_fan": lost_fan2, "lost_scarf": lost_scarf2, "book": book2, "settings": settings2,
            "person": person2, "goals": goals2})


def _wrinkled(name, r, loc, c, seed, sc=(1, 1, 1), amt=0.18):
    o = ball(name, r, loc, c, sc=sc, bump=amt, seed=seed)
    return pat(o, "wrinkle", f=90.0 / max(r, 0.02) * 0.05, seed=seed)


def cucumber2():
    """Two fresh cucumbers: long, a little curved, dark green with pale stripes, covered in small prickly bumps, the
    dried flower at the tip, a young leaf and a curled tendril."""
    rnd = _plant_start(46)
    for i, (x, y, yaw) in enumerate(((-0.02, -0.03, 0.15), (0.03, 0.04, -0.2))):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=20, radius=1.0)
        for v in bm.verts:
            t = (v.co.x + 1) / 2
            g = 0.034 * (0.75 + 0.25 * math.sin(math.pi * t)) * (0.9 if t > 0.85 else 1.0)
            v.co = Vector((v.co.x * 0.17, v.co.y * g, v.co.z * g + 0.04 + 0.03 * (v.co.x ** 2)))
        me = bpy.data.meshes.new("Cucumber")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(f"Cucumber{i}", me)
        bpy.context.scene.collection.objects.link(o)
        o.location = (x, y, 0.0)
        o.rotation_euler = (0, 0, yaw)
        for f in me.polygons:
            f.use_smooth = True
        me.materials.append(M())
        P(o, rgb(46, 96, 44))
        pat(o, "stripes", n=10.0, dark=rgb(30, 70, 32), cx=x, cy=y)
        bpy.context.view_layer.update()
        grains(f"Prickles{i}", surface_points(o, 160, rnd, above=0.045), 0.0018, rgb(120, 160, 90), rnd, jitter=0.1)
        d = Vector((math.cos(yaw), math.sin(yaw), 0.0))
        tip = Vector((x, y, 0.07)) + d * 0.17
        ball(f"Flower{i}", 0.01, tuple(tip), rgb(222, 200, 90), bump=0.3)
        rod(f"Stem{i}", tuple(Vector((x, y, 0.07)) - d * 0.17), tuple(Vector((x, y, 0.08)) - d * 0.2), 0.005, rgb(100, 130, 70))
    leaf("Leaf", (-0.15, 0.06, 0.03), 2.6, 0.2, 0.16, 0.14, rgb(70, 124, 58), bend=0.3)
    pts = [Vector((-0.15 + 0.02 * math.cos(t * 0.9), 0.08 + 0.02 * math.sin(t * 0.9), 0.05 + t * 0.006)) for t in range(12)]
    for k_ in range(11):
        rod(f"Tendril{k_}", tuple(pts[k_]), tuple(pts[k_ + 1]), 0.0015, rgb(120, 160, 80))
    _plant_finish("cucumber")


def watermelon2():
    rnd = _plant_start(170)
    o = ball("Melon", 0.12, (0, 0, 0.11), rgb(70, 140, 70), sc=(1.12, 1.0, 0.92), bump=0.02)
    pat(o, "stripes", n=11.0, dark=rgb(22, 60, 30), cx=0.0, cy=0.0)
    o.rotation_euler = (math.pi / 2, 0, 0.3)
    pat(ball("Spot", 0.05, (0.02, 0.0, 0.012), rgb(220, 210, 130), sc=(1.2, 1.0, 0.15)), "mottle", amp=0.15)  # (where it lay)
    rod("Stalk", (0.0, -0.12, 0.13), (0.02, -0.16, 0.16), 0.006, rgb(110, 120, 60), curve=True)
    pts = [Vector((0.02 + 0.015 * math.cos(t * 1.1), -0.16 - t * 0.004, 0.17 + 0.015 * math.sin(t * 1.1))) for t in range(10)]
    for k_ in range(9):
        rod(f"Tendril{k_}", tuple(pts[k_]), tuple(pts[k_ + 1]), 0.0015, rgb(120, 160, 80))
    leaf("Leaf", (0.02, -0.16, 0.16), 4.0, 0.3, 0.12, 0.1, rgb(70, 124, 58), bend=0.3)
    _plant_finish("watermelon")


def bamboo_shoot2():
    """A dug bamboo shoot: a curved cone wrapped in overlapping brown sheaths, each with fine dark hairs and a pale edge,
    the tips green-yellow, the cut base cream with its rings."""
    rnd = _plant_start(171)
    for i in range(9):
        t = i / 9.0
        r0, h = 0.09 * (1.0 - t * 0.75), 0.36 * (1.0 - t * 0.55)
        z0 = t * 0.12
        prof = [(r0, 0.0), (r0 * 0.92, h * 0.4), (r0 * 0.55, h * 0.8), (0.004, h)]
        o = lath(f"Sheath{i}", prof, (0.006 * i, 0.0, z0), tuple(Vector(rgb(150, 100, 60)).lerp(Vector(rgb(196, 170, 96)), t)), verts=40)
        o.rotation_euler = (0, 0.06 * i, i * 1.3)
        pat(o, "speckle", f=420.0, dark=(0.25, 0.16, 0.1), seed=i)
    pat(cyl("Base", 0.088, 0.02, (0, 0, 0.0), rgb(236, 222, 180), verts=48), "ridges", hinge=(0, 0, 0), f=260.0)
    for k_ in range(14):
        a = rnd.uniform(0, math.tau)
        rod(f"Root{k_}", (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.01), (math.cos(a) * 0.1, math.sin(a) * 0.1, -0.005), 0.0025,
            rgb(170, 110, 140))
    _plant_finish("bamboo_shoot")


def matsutake2():
    """Matsutake: two thick firm stems, pale with brown fibrous scales, the caps still half closed, brown with darker
    fibres, a few pine needles."""
    rnd = _plant_start(172)
    for i, (x, h, tilt) in enumerate(((-0.04, 0.24, 0.1), (0.05, 0.18, -0.15))):
        st_ = lath(f"Stem{i}", [(0.0, 0.0), (0.03, 0.0), (0.034, h * 0.3), (0.028, h * 0.9), (0.0, h * 0.92)], (x, 0.0, 0.0),
                   rgb(232, 220, 196), verts=36)
        st_.rotation_euler = (0, tilt, 0)
        pat(st_, "speckle", f=200.0, dark=rgb(150, 110, 70), seed=i)
        cap = ball(f"Cap{i}", 0.05, (x + math.sin(tilt) * h, 0.0, h * 0.95), rgb(130, 86, 52), sc=(1.0, 1.0, 0.7), bump=0.04)
        pat(cap, "fibre", seed=i)
    for k_ in range(14):
        a = rnd.uniform(0, math.tau)
        x0, y0 = rnd.uniform(-0.12, 0.12), rnd.uniform(-0.1, 0.06)
        rod(f"Needle{k_}", (x0, y0, 0.003), (x0 + math.cos(a) * 0.09, y0 + math.sin(a) * 0.09, 0.004), 0.0012, rgb(170, 120, 70))
    _plant_finish("matsutake")


def fertilizer2():
    rnd = _plant_start(39)
    o = ball("Sack", 0.15, (0, 0, 0.15), rgb(196, 168, 118), sc=(1.15, 0.95, 1.0), bump=0.08)
    pat(o, "fibre", weave=True)
    neck = ball("SackNeck", 0.08, (0, 0, 0.29), rgb(190, 160, 110), sc=(1.0, 0.9, 0.6), bump=0.12)
    pat(neck, "fibre", weave=True)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.075, minor_radius=0.008, major_segments=32, minor_segments=6, location=(0, 0, 0.27))
    t = bpy.context.active_object
    t.name = "Rope"
    t.data.materials.append(M())
    pat(P(t, rgb(170, 140, 90)), "fibre")
    pat(ball("Compost", 0.065, (0, 0, 0.33), rgb(70, 52, 36), sc=(1, 1, 0.45), bump=0.2), "mottle", amp=0.2, f=80.0)
    _dots(rnd, 30, 0, 0, 0.055, 0.35, rgb(96, 72, 48), size=0.005)
    for k_ in range(6):  # (a seam stitched down its side)
        box(f"Stitch{k_}", (0.012, 0.003, 0.004), (0.17, 0.0, 0.06 + k_ * 0.035), rgb(120, 96, 60), bevel=0.001, rot=(0, 0, 1.3))
    _plant_finish("fertilizer")


def kokorozuke2():
    _plant_start(136)
    pat(cyl("Coin", 0.06, 0.016, (0.0, 0.0, 0.3), rgb(214, 170, 74), verts=40, rot=(math.pi / 2, 0, 0)), "metal",
        patina=(0.5, 0.45, 0.2))
    pat(box("Envelope", (0.2, 0.025, 0.3), (0, 0, 0.15), rgb(246, 238, 220), bevel=0.006), "fibre")
    pat(box("Flap", (0.2, 0.027, 0.06), (0, -0.001, 0.27), rgb(236, 226, 204), bevel=0.004), "fibre")
    for k_, (c, z) in enumerate(((rgb(214, 40, 40), 0.145), (rgb(250, 248, 244), 0.13), (rgb(214, 40, 40), 0.115))):
        pat(box(f"Cord{k_}", (0.205, 0.03, 0.009), (0, 0, z), c, bevel=0.003), "fibre")
    for side in (-1, 1):  # (awaji knot: two loops each side and the tails)
        for k_ in range(2):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.018 - k_ * 0.005, minor_radius=0.003, major_segments=20, minor_segments=5,
                                             location=(side * (0.022 + k_ * 0.006), -0.018, 0.13), rotation=(math.pi / 2, 0, 0))
            t = bpy.context.active_object
            t.data.materials.append(M())
            P(t, rgb(214, 40, 40) if k_ == 0 else rgb(250, 248, 244))
        rod(f"Tail{side}", (side * 0.01, -0.018, 0.12), (side * 0.03, -0.018, 0.08), 0.003, rgb(214, 40, 40))
    for k_ in range(3):
        box(f"Kanji{k_}", (0.016, 0.0008, 0.016), (0, -0.0135, 0.21 - k_ * 0.025), rgb(40, 36, 34), bevel=0.0003)
    _plant_finish("kokorozuke")


def kitsunebi2():
    _plant_start(137)
    outer = lath("Flame", [(0.0, 0.0), (0.06, 0.015), (0.085, 0.06), (0.075, 0.12), (0.05, 0.19), (0.025, 0.26), (0.0, 0.32)], (0, 0, 0),
                 rgb(140, 200, 250), verts=40)
    for v in outer.data.vertices:
        v.co.x += 0.05 * (v.co.z / 0.32) ** 2 + 0.01 * math.sin(v.co.z * 40 + v.co.y * 20)
    pat(outer, "flame", h=0.32)
    for k_ in range(3):  # (little licks of flame round it)
        a = k_ * 2.1
        l_ = lath(f"Lick{k_}", [(0.0, 0.0), (0.02, 0.01), (0.015, 0.05), (0.0, 0.09)], (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.08 + k_ * 0.03),
                  rgb(140, 200, 250), verts=16)
        pat(l_, "flame", h=0.4)
    for k_ in range(6):  # (sparks)
        a = k_ * 1.05
        pat(ball(f"Spark{k_}", 0.006, (math.cos(a) * 0.12, math.sin(a) * 0.1, 0.2 + 0.03 * k_), rgb(200, 230, 255)), "none")
    _plant_finish("kitsunebi")


def heart2():
    _plant_start(157)
    pts = []
    for i in range(64):
        t = i / 64 * math.tau
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * 0.009, z * 0.009))
    o = blade("Heart", pts, 0.05, rgb(206, 52, 62), loc=(0, 0, 0.17), kind="glaze", bevel=0.015)
    o.modifiers[-1].segments = 5
    for k_ in range(3):  # (a painted gold plum blossom on it: a lacquered ema-like heart)
        x, z = -0.04 + k_ * 0.04, 0.17 + (k_ % 2) * 0.03
        for p_ in range(5):
            a = p_ * math.tau / 5
            ball(f"Petal{k_}{p_}", 0.007, (x + math.cos(a) * 0.009, -0.027, z + math.sin(a) * 0.009), rgb(240, 200, 90), sc=(1, 0.3, 1))
    _plant_finish("heart")


def star2():
    _plant_start(158)
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r_ = 0.15 if i % 2 == 0 else 0.065
        pts.append((math.cos(a) * r_, math.sin(a) * r_))
    blade("Star", pts, 0.04, rgb(236, 186, 60), loc=(0, 0, 0.16), kind="metal", patina=(0.7, 0.5, 0.2), bevel=0.012)
    _plant_finish("star")


def lost_bell2():
    rnd = _plant_start(147)
    b = ball("Bell", 0.08, (0, 0, 0.09), rgb(214, 170, 64), bump=0.01)
    pat(b, "metal", patina=(0.45, 0.4, 0.2))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.08, minor_radius=0.004, major_segments=40, minor_segments=5, location=(0, 0, 0.09))
    t = bpy.context.active_object
    t.data.materials.append(M())
    pat(P(t, rgb(180, 140, 50)), "metal")
    cyl("Loop", 0.015, 0.02, (0, 0, 0.175), rgb(180, 140, 50), verts=16, rot=(math.pi / 2, 0, 0))
    for k_ in range(3):  # (the braided red cord)
        rod(f"Cord{k_}", (0.003 * k_, 0, 0.18), (0.01 * k_, 0.0, 0.26), 0.004, rgb(200, 40, 40), curve=True)
    _plant_finish("lost_bell")


def lost_charm2():
    _plant_start(144)
    pat(box("Omamori", (0.12, 0.03, 0.18), (0, 0, 0.1), rgb(196, 44, 44), bevel=0.012), "fibre", weave=True)
    for k_ in range(6):  # (gold brocade: a woven pattern of small flowers)
        for j in range(3):
            ball(f"Brocade{k_}{j}", 0.005, (-0.04 + j * 0.04, -0.016, 0.04 + k_ * 0.025), rgb(236, 196, 90), sc=(1, 0.3, 1))
    pat(box("Band", (0.08, 0.034, 0.05), (0, 0, 0.13), rgb(244, 236, 214), bevel=0.004), "fibre")
    for k_ in range(3):
        box(f"Kanji{k_}", (0.014, 0.001, 0.01), (0, -0.0175, 0.145 - k_ * 0.015), rgb(40, 36, 34), bevel=0.0003)
    for k_ in range(2):
        rod(f"Cord{k_}", (k_ * 0.006 - 0.003, 0.0, 0.19), (k_ * 0.01 - 0.005, 0.0, 0.25), 0.003, rgb(236, 200, 90), curve=True)
    _plant_finish("lost_charm")


def lost_pipe2():
    _plant_start(146)
    rod("Stem", (-0.16, 0.0, 0.03), (0.14, 0.0, 0.03), 0.009, rgb(110, 80, 56), wood=True)
    pat(cyl("Mouth", 0.011, 0.07, (-0.19, 0.0, 0.03), rgb(196, 160, 80), rot=(0, math.pi / 2, 0), r2=0.008), "metal",
        patina=(0.4, 0.35, 0.2))
    pat(cyl("Neck", 0.012, 0.05, (0.16, 0.0, 0.03), rgb(196, 160, 80), rot=(0, math.pi / 2, 0)), "metal", patina=(0.4, 0.35, 0.2))
    pat(lath("BowlPipe", [(0.0, 0.0), (0.012, 0.0), (0.018, 0.03), (0.016, 0.03), (0.0, 0.025)], (0.19, 0.0, 0.03), rgb(196, 160, 80),
             verts=24), "metal", patina=(0.4, 0.35, 0.2))
    for k_ in range(4):  # (bamboo nodes on the stem)
        cyl(f"Node{k_}", 0.0105, 0.006, (-0.1 + k_ * 0.07, 0.0, 0.03), rgb(90, 64, 44), verts=16, rot=(0, math.pi / 2, 0))
    _plant_finish("lost_pipe")


def lost_letter2():
    rnd = _plant_start(145)
    pat(box("Envelope", (0.26, 0.16, 0.008), (0, 0, 0.008), rgb(240, 232, 214), bevel=0.003, rot=(0, 0, 0.1)), "fibre")
    pat(box("Paper", (0.22, 0.13, 0.002), (0.03, 0.04, 0.02), rgb(246, 240, 226), bevel=0.001, rot=(0.15, 0, 0.25)), "fibre")
    for c_ in range(6):
        for k_ in range(4):
            if rnd.random() < 0.2:
                continue
            box("Ink", (0.004, rnd.uniform(0.008, 0.016), 0.0008), (-0.03 + c_ * 0.022, 0.02 + k_ * 0.022, 0.024 + 0.003 * k_), rgb(40, 36, 34),
                bevel=0.0003, rot=(0.15, 0, 0.25 + rnd.uniform(-0.2, 0.2)))
    pat(ball("Seal", 0.02, (-0.07, -0.03, 0.014), rgb(180, 40, 40), sc=(1, 1, 0.25), bump=0.1), "mottle", amp=0.15)
    _plant_finish("lost_letter")


def milk2():
    _plant_start(89)
    pat(lath("Bottle", [(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.15), (0.04, 0.2), (0.032, 0.24), (0.034, 0.25), (0.0, 0.25)],
             (0, 0, 0), rgb(248, 246, 238), verts=48), "glaze", rim=0.25, rimc=(0.86, 0.9, 0.92))
    pat(cyl("Cap", 0.036, 0.012, (0, 0, 0.255), rgb(232, 220, 196), verts=32), "fibre")
    pat(cyl("CapTop", 0.03, 0.002, (0, 0, 0.262), rgb(60, 110, 170), verts=32), "fibre")
    pat(box("Label", (0.06, 0.004, 0.06), (0, -0.054, 0.09), rgb(66, 110, 170), bevel=0.002), "fibre")
    pat(ball("Cow", 0.012, (0, -0.057, 0.095), rgb(250, 250, 250), sc=(1.4, 0.3, 1)), "speckle", f=200.0, dark=(0.1, 0.1, 0.1))
    _plant_finish("milk")


def soy_sauce2():
    _plant_start(109)
    o = lath("Bottle", [(0.0, 0.0), (0.06, 0.0), (0.065, 0.16), (0.03, 0.2), (0.02, 0.24), (0.0, 0.25)], (0, 0, 0), rgb(60, 30, 20), verts=48)
    pat(o, "glaze", rim=0.25, rimc=(0.4, 0.22, 0.14))
    pat(box("Label", (0.07, 0.004, 0.09), (0, -0.064, 0.09), rgb(240, 228, 200), bevel=0.002), "fibre")
    for k_ in range(3):
        box(f"Kanji{k_}", (0.02, 0.001, 0.016), (0, -0.0665, 0.115 - k_ * 0.025), rgb(170, 40, 34), bevel=0.0003)
    pat(cyl("Cork", 0.022, 0.025, (0, 0, 0.26), rgb(196, 160, 110), verts=24), "speckle", f=500.0, dark=(0.5, 0.38, 0.24))
    rod("Twine", (-0.02, -0.02, 0.24), (0.02, 0.02, 0.24), 0.003, rgb(220, 200, 150))
    _plant_finish("soy_sauce")


def seed_bag2():
    rnd = _plant_start(135)
    pat(box("Bag", (0.16, 0.06, 0.22), (0, 0, 0.11), rgb(230, 214, 178), bevel=0.012), "fibre")
    pat(box("Fold", (0.165, 0.065, 0.03), (0, 0, 0.215), rgb(206, 186, 146), bevel=0.01), "fibre")
    pat(box("Label", (0.11, 0.004, 0.12), (0, -0.032, 0.11), rgb(246, 240, 226), bevel=0.003), "fibre")
    rod("Sprout", (0, -0.036, 0.07), (0, -0.036, 0.13), 0.003, rgb(80, 140, 60))
    for sx in (-1, 1):
        leaf(f"SproutLeaf{sx}", (0, -0.04, 0.13), sx * 1.57, 0.3, 0.035, 0.022, rgb(80, 140, 60), bend=0.2)
    pat(ball("Soil", 0.03, (0, -0.036, 0.065), rgb(120, 86, 60), sc=(1.4, 0.2, 0.5)), "mottle", amp=0.2)
    pts = [Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, -0.04), 0.004)) for _ in range(20)]
    grains("Seeds", pts, 0.005, rgb(140, 100, 60), rnd, jitter=0.25)
    _plant_finish("seed_bag")


def shijimi2():
    rnd = _plant_start(55)
    for i in range(11):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.08)
        zz = 0.02 + (0.025 if i > 6 else 0)
        c = (math.cos(a) * d, math.sin(a) * d, zz)
        o = ball(f"Shell{i}", 0.032 * rnd.uniform(0.85, 1.1), c, rgb(70, 62, 40), sc=(1.0, 0.45, 0.85), bump=0.02, seed=i)
        o.rotation_euler = (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), rnd.uniform(0, math.tau))
        o["vgrad"] = [*rgb(40, 36, 26), *rgb(170, 150, 84), zz - 0.02, zz + 0.03]
        pat(o, "ridges", hinge=(c[0], c[1], zz + 0.027), f=520.0, seed=i)
    _plant_finish("shijimi")


def umeboshi2():
    rnd = _plant_start(107)
    z = bowl(0.09, 0.05, GLAZE_WHITE, GLAZE_WHITE)
    for i in range(5):
        a = i * math.tau / 5
        _wrinkled(f"Ume{i}", 0.026, (math.cos(a) * 0.035, math.sin(a) * 0.035, z + 0.01), rgb(186, 36, 44), seed=i)
    leaf("Shiso", (-0.06, 0.0, z), 0.4, 0.1, 0.08, 0.06, rgb(120, 40, 70), bend=0.2)
    _dots(rnd, 20, 0, 0, 0.07, z + 0.03, rgb(250, 250, 250), size=0.0018)  # (salt crystals)
    _plant_finish("umeboshi")


def kunsei_tamago2():
    rnd = _plant_start(105)
    z = plate(0.15, GLAZE_BROWN)
    for i, x in enumerate((-0.05, 0.05)):
        o = ball(f"Egg{i}", 0.045, (x, 0, z + 0.03), rgb(170, 110, 50), sc=(1.0, 1.0, 0.7))
        pat(o, "mottle", amp=0.18, f=40.0)
        pat(ball(f"White{i}", 0.04, (x, 0, z + 0.05), rgb(236, 214, 170), sc=(1, 1, 0.2)), "pores", f=400.0)
        pat(ball(f"Yolk{i}", 0.022, (x, 0, z + 0.058), rgb(236, 150, 40), sc=(1, 1, 0.35)), "mottle", amp=0.12)
    _plant_finish("kunsei_tamago")


def iburigakko2():
    rnd = _plant_start(106)
    z = plate(0.15, LACQUER_BLACK)
    for i in range(6):
        o = cyl(f"Slice{i}", 0.035, 0.012, (-0.09 + i * 0.036, 0.0, z + 0.025), rgb(214, 170, 96), verts=32, rot=(0, 1.2, 0))
        pat(o, "ridges", hinge=(-0.09 + i * 0.036, 0.0, z + 0.025), f=400.0, seed=i)
    _wrinkled("Whole", 0.03, (0.0, 0.06, z + 0.02), rgb(150, 96, 44), seed=7, sc=(4.0, 1.0, 1.0), amt=0.08)
    _plant_finish("iburigakko")


def purin2():
    _plant_start(90)
    z = plate(0.15, GLAZE_WHITE)
    pat(lath("Purin", [(0.0, 0.0), (0.07, 0.0), (0.06, 0.06), (0.05, 0.085), (0.0, 0.088)], (0, 0, z), rgb(246, 214, 120), verts=48),
        "pores", f=600.0)
    pat(lath("Caramel", [(0.0, 0.0), (0.052, 0.0), (0.048, 0.008), (0.0, 0.012)], (0, 0, z + 0.082), rgb(140, 74, 24), verts=48),
        "glaze")
    for k_ in range(5):  # (caramel running down its sides)
        a = k_ * 1.25
        rod(f"Drip{k_}", (math.cos(a) * 0.05, math.sin(a) * 0.05, z + 0.084), (math.cos(a) * 0.058, math.sin(a) * 0.058, z + 0.05),
            0.004, rgb(150, 80, 28))
    pat(ball("Pool", 0.09, (0, 0, z + 0.002), rgb(160, 90, 30), sc=(1, 1, 0.04)), "glaze")
    _plant_finish("purin")


def anko2():
    rnd = _plant_start(110)
    z = bowl(0.12, 0.07, GLAZE_WHITE, GLAZE_WHITE)
    pat(ball("Anko", 0.1, (0, 0, z - 0.01), rgb(96, 36, 34), sc=(1, 1, 0.35), bump=0.08), "mottle", amp=0.15, f=60.0)
    pts = [Vector((math.cos(a) * d, math.sin(a) * d, z + 0.022)) for a, d in
           [(rnd.uniform(0, 6.3), rnd.uniform(0, 0.08)) for _ in range(40)]]
    grains("Beans", pts, 0.008, rgb(110, 40, 40), rnd, jitter=0.2)
    _plant_finish("anko")


def tako2():
    rnd = _plant_start(54)
    pat(ball("Head", 0.07, (0, 0.02, 0.13), rgb(176, 70, 60), sc=(1.0, 1.1, 1.25), bump=0.04), "speckle", f=260.0, dark=(0.45, 0.16, 0.12))
    for i in range(8):
        a = i * math.tau / 8
        pts = [Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.07))]
        for s_ in range(1, 9):
            r_ = 0.03 + s_ * 0.02
            pts.append(Vector((math.cos(a + s_ * 0.2) * r_, math.sin(a + s_ * 0.2) * r_, 0.06 - s_ * 0.006 + (0.02 if s_ >= 7 else 0))))
        for s_ in range(8):
            w = 0.018 * (1.0 - s_ / 9.0)
            cp.stem(f"Arm{i}_{s_}", tuple(pts[s_]), tuple(pts[s_ + 1]), w, w * 0.88, rgb(186, 82, 70), verts=10, curve=False)
            pat(cp.PARTS[-1][0], "speckle", f=300.0, dark=(0.5, 0.18, 0.14), seed=s_)
            for k_ in (0.3, 0.7):  # (two rows of suckers under each arm)
                c = pts[s_].lerp(pts[s_ + 1], k_)
                pat(ball(f"Sucker{i}_{s_}_{k_}", w * 0.38, tuple(c - Vector((0, 0, w * 0.75))), rgb(240, 206, 192), segs=10), "none")
    for side in (-1, 1):
        ball(f"EyeRidge{side}", 0.018, (side * 0.035, -0.04, 0.125), rgb(176, 70, 60))
        ball(f"Eye{side}", 0.01, (side * 0.035, -0.055, 0.125), rgb(30, 26, 22))
    _plant_finish("tako")


def rope2():
    """A coil of straw rope: one long cord of two twisted strands, wound round and round, its end hanging out."""
    _plant_start(170)
    c = rgb(196, 168, 110)
    turn = 0
    prev = None
    for k_ in range(220):
        t = k_ / 22.0
        ring = int(t)
        r_ = 0.12 - (ring % 2) * 0.022
        z = 0.012 + (ring // 2) * 0.02
        a = t * math.tau
        p_ = Vector((math.cos(a) * r_, math.sin(a) * r_, z))
        if prev is not None:
            for sidx in (0, 1):  # (two strands twisted round each other)
                off = Vector((0, 0, 0.004 * math.sin(k_ * 1.6 + sidx * math.pi)))
                rod(f"Strand{k_}_{sidx}", tuple(prev + off), tuple(p_ + off), 0.0065, tuple(Vector(c) * (0.92 + 0.1 * sidx)))
        prev = p_
    rod("End", tuple(prev), tuple(prev + Vector((0.08, -0.06, -0.06))), 0.008, c)
    _plant_finish("rope")


def yomogi2():
    rnd = _plant_start(70)
    for i in range(9):  # (a bunch of mugwort sprigs: each a stem with deeply-cut grey-green leaves)
        a = -0.8 + i * 0.2
        top = Vector((math.sin(a) * 0.1, (i % 2) * 0.02, 0.22 + 0.04 * math.cos(a * 2)))
        rod(f"Sprig{i}", (0, 0, 0.0), tuple(top), 0.003, rgb(120, 140, 90))
        for j in range(4):
            p_ = Vector((0, 0, 0.06)).lerp(top, 0.3 + j * 0.22)
            cp.pinnate(f"Yomogi{i}{j}", tuple(p_), a * 1.5 + j * 2.1 + math.pi / 2, 0.6, 0.06, rgb(96, 132, 86), bend=0.3, pairs=3, rnd=rnd)
    pat(cyl("Band", 0.022, 0.025, (0, 0, 0.05), rgb(206, 182, 120), verts=24), "fibre")
    _plant_finish("yomogi")


ALL.update({"cucumber": cucumber2, "watermelon": watermelon2, "bamboo_shoot": bamboo_shoot2, "matsutake": matsutake2,
            "fertilizer": fertilizer2, "kokorozuke": kokorozuke2, "kitsunebi": kitsunebi2, "heart": heart2, "star": star2,
            "lost_bell": lost_bell2, "lost_charm": lost_charm2, "lost_pipe": lost_pipe2, "lost_letter": lost_letter2, "milk": milk2,
            "soy_sauce": soy_sauce2, "seed_bag": seed_bag2, "shijimi": shijimi2, "umeboshi": umeboshi2,
            "kunsei_tamago": kunsei_tamago2, "iburigakko": iburigakko2, "purin": purin2, "anko": anko2, "tako": tako2, "rope": rope2,
            "yomogi": yomogi2})
PLANT_CROPS = [c for c in PLANT_CROPS if c not in ("watermelon", "bamboo_shoot", "matsutake")]


# === D303: the fish, redrawn (the owner: "fishs, saw need to redraw") =================================================

def fish_h(t, sp):
    """The body's height along it (0 tail root .. 1 snout), from the species' profile: a narrow tail stalk, the deepest
    point, and a blunt rounded head."""
    deep = float(sp.get("deep", 0.5))
    stalk = float(sp.get("stalk", 0.22))
    if t < deep:
        a = t / deep
        h = stalk + (1.0 - stalk) * math.sin(a * math.pi / 2) ** float(sp.get("rear", 1.3))
    else:
        a = (t - deep) / (1.0 - deep)
        h = math.cos(a * math.pi / 2) ** float(sp.get("front", 0.55))
    return max(0.02, h)


SPECIES = {
    "ayu": dict(L=0.32, H=0.072, W=0.034, deep=0.55, stalk=0.2, front=0.5, top=0.55, back=rgb(92, 96, 62), mid=rgb(170, 168, 128),
                belly=rgb(232, 230, 222), fin=rgb(180, 170, 110), fin_tip=rgb(226, 196, 90), scale=170.0, gill=0.8,
                mark=(*rgb(232, 196, 70), 0.72), adipose=True, dorsal=(0.42, 0.6, 0.06), anal=(0.12, 0.3, 0.035)),
    "carp": dict(L=0.36, H=0.11, W=0.055, deep=0.5, stalk=0.26, front=0.6, top=0.6, back=rgb(96, 70, 36), mid=rgb(176, 130, 66),
                 belly=rgb(232, 206, 150), fin=rgb(150, 100, 56), fin_tip=rgb(110, 70, 40), scale=95.0, gill=0.8, scale_dark=1.6,
                 barbels=True, dorsal=(0.2, 0.62, 0.04), anal=(0.12, 0.26, 0.04)),
    "tai": dict(L=0.31, H=0.15, W=0.048, deep=0.55, stalk=0.18, front=0.42, top=0.62, back=rgb(206, 70, 74), mid=rgb(232, 128, 120),
                belly=rgb(248, 214, 206), fin=rgb(220, 100, 96), fin_tip=rgb(236, 150, 140), scale=130.0, gill=0.76,
                spots=rgb(90, 170, 220), spines=True, dorsal=(0.18, 0.74, 0.05), anal=(0.12, 0.34, 0.035)),
}


def _ring_point(sp, t, a, x0, zc):
    """A point on the body's surface at t (along) and a (round it; 0 the side facing -Y, pi/2 the back)."""
    L, H, W = sp["L"], sp["H"], sp["W"]
    hh = fish_h(t, sp) * H
    ww = fish_h(t, sp) ** 0.8 * W / 2
    top = float(sp.get("top", 0.55))
    up = math.sin(a)
    z = zc + (hh * top * up if up > 0 else hh * (1.0 - top) * up)
    y = -math.cos(a) * ww
    return Vector((x0 + (t - 0.5) * L, y, z))


def _membrane(name, root_pts, tip_pts, c, sp, spines=False):
    """A fin: a membrane between rays (each ray from a root point to its tip), the rays darker and raised, a pale edge."""
    verts = []
    for r_, t_ in zip(root_pts, tip_pts):
        verts += [tuple(r_), tuple(t_)]
    faces = [[k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2] for k in range(len(root_pts) - 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.0025
    sub = o.modifiers.new("S", "SUBSURF")
    sub.subdivision_type = "SIMPLE"
    sub.levels = sub.render_levels = 2
    o["vgrad"] = [*c, *sp["fin_tip"], min(p.z for p in root_pts + tip_pts), max(p.z for p in root_pts + tip_pts)] \
        if max(p.z for p in tip_pts) > max(p.z for p in root_pts) else [*sp["fin_tip"], *c, min(p.z for p in root_pts + tip_pts),
                                                                         max(p.z for p in root_pts + tip_pts)]
    pat(P(o, c), "fin")
    for k, (r_, t_) in enumerate(zip(root_pts, tip_pts)):  # (fine rays inside the membrane; the bream's spines a touch out)
        rod(f"{name}Ray{k}", tuple(r_), tuple(r_.lerp(t_, 1.06 if spines else 0.94)), 0.0012 if spines else 0.0007,
            tuple(Vector(c) * 0.82))
    return o


def fish2(kind, x0=0.0, zc=0.07, extra=None, name="Fish"):
    """D303: a real fish. A body lofted ring by ring (the species' profile: tail stalk, deepest point, blunt head), its
    skin painted in its own frame (gradient back to belly, crescent scales in rows, lateral line, gill cover, mouth,
    the species' marks), the eye set in the head, every fin a membrane on rays."""
    sp = dict(SPECIES[kind])
    if extra:
        sp.update(extra)
    L, H = sp["L"], sp["H"]
    N, R = 56, 36
    bm = bmesh.new()
    rings = []
    for i in range(N + 1):
        t = i / N
        ring = []
        for j in range(R):
            a = j / R * math.tau
            ring.append(bm.verts.new(_ring_point(sp, t, a, x0, zc)))
        rings.append(ring)
    for i in range(N):
        for j in range(R):
            bm.faces.new((rings[i][j], rings[i][(j + 1) % R], rings[i + 1][(j + 1) % R], rings[i + 1][j]))
    nose = bm.verts.new(Vector((x0 + L / 2 + 0.004, 0.0, zc - H * 0.02)))
    for j in range(R):
        bm.faces.new((rings[N][j], rings[N][(j + 1) % R], nose))
    tailc = bm.verts.new(Vector((x0 - L / 2 - 0.002, 0.0, zc)))
    for j in range(R):
        bm.faces.new((rings[0][(j + 1) % R], rings[0][j], tailc))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    body = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(body)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    kw = {k_: v_ for k_, v_ in sp.items() if k_ in ("L", "H", "deep", "stalk", "front", "rear", "top", "back", "mid", "belly", "scale",
                                                     "gill", "scale_dark", "mark", "spots", "char", "lat")}
    kw.update(x0=x0, zc=zc)
    pat(P(body, sp["mid"]), "fish", **kw)
    body["gloss"] = 0.55  # (D679: a fish fresh from the water shines)
    X = lambda t: x0 + (t - 0.5) * L
    top_at = lambda t: _ring_point(sp, t, math.pi / 2, x0, zc)
    bot_at = lambda t: _ring_point(sp, t, -math.pi / 2, x0, zc)
    fin = sp["fin"]
    # the tail: two lobes on rays from the stalk
    root = [Vector((X(0.0) + 0.004, 0.0, zc + H * 0.11 * (1 - 2 * k / 10))) for k in range(11)]
    tip = []
    for k in range(11):
        f_ = 1 - 2 * k / 10  # 1 top .. -1 bottom
        fork = 0.5 + 0.5 * abs(f_) ** 1.6  # (the middle rays shorter: a forked tail with curved lobes)
        tip.append(Vector((X(0.0) - L * 0.21 * fork, 0.0, zc + f_ * H * (0.55 + 0.1 * abs(f_)))))
    _membrane(name + "Tail", root, tip, fin, sp)
    d0, d1, dh = sp["dorsal"]
    rootd = [top_at(d0 + (d1 - d0) * k / 9) - Vector((0, 0, 0.002)) for k in range(10)]
    tipd = []
    for k in range(10):
        f_ = k / 9
        hgt = dh * (0.35 + 0.65 * math.sin(math.pi * min(1.0, 0.25 + f_ * 0.9))) * (1.25 if sp.get("spines") and f_ > 0.4 else 1.0)
        tipd.append(rootd[k] + Vector((-dh * (0.45 + 0.3 * f_), 0.0, hgt * (1.0 - 0.15 * f_))))
    _membrane(name + "Dorsal", rootd, tipd, fin, sp, spines=bool(sp.get("spines")))
    a0, a1, ah = sp["anal"]
    roota = [bot_at(a0 + (a1 - a0) * k / 6) + Vector((0, 0, 0.002)) for k in range(7)]
    tipa = [r_ + Vector((-ah * (0.6 + 0.3 * k / 6), 0.0, -ah * (0.35 + 0.65 * math.sin(math.pi * min(1.0, 0.2 + k / 7))) * (1.0 - 0.4 * k / 6)))
            for k, r_ in enumerate(roota)]
    _membrane(name + "Anal", roota, tipa, fin, sp)
    for side in (-1, 1):  # (pelvic fins under the belly, pectoral fins behind the gills)
        pv = [bot_at(0.5 + 0.015 * k) + Vector((0, side * 0.004, 0.004)) for k in range(5)]
        _membrane(name + f"Pelvic{side}", pv, [p_ + Vector((-0.028 - 0.004 * k, side * 0.006, -0.01 + 0.002 * k)) for k, p_ in enumerate(pv)],
                  fin, sp)
        g = sp["gill"] - 0.03
        pc = [_ring_point(sp, g - 0.012 * k, -0.25 - 0.05 * k, x0, zc) for k in range(5)]
        if side > 0:
            pc = [Vector((p_.x, -p_.y, p_.z)) for p_ in pc]
        _membrane(name + f"Pectoral{side}", pc, [p_ + Vector((-0.022 - 0.004 * k, side * 0.012, -0.02 - 0.003 * k))
                                                 for k, p_ in enumerate(pc)], fin, sp)
    if sp.get("adipose"):  # (ayu: the small fleshy fin before the tail)
        ad = [top_at(0.14 + 0.02 * k) for k in range(4)]
        _membrane(name + "Adipose", ad, [p_ + Vector((-0.012, 0, 0.012)) for p_ in ad], sp["mid"], sp)
    for side in (-1, 1):  # (the eye in the head: a gold ring round the dark pupil, its glint; slightly domed)
        e = _ring_point(sp, 0.9, 0.35, x0, zc)
        e = Vector((e.x, e.y * (1 if side < 0 else -1), e.z))
        r_e = H * 0.09
        out = Vector((0, -0.003 if side < 0 else 0.003, 0))
        ball(f"{name}Iris{side}", r_e, tuple(e + out * 0.3), rgb(214, 186, 110), sc=(1.0, 0.35, 1.0))
        ball(f"{name}Pupil{side}", r_e * 0.6, tuple(e + out), rgb(14, 12, 12), sc=(1.0, 0.4, 1.0))
        pat(ball(f"{name}Glint{side}", r_e * 0.18, tuple(e + out * 1.4 + Vector((r_e * 0.25, 0, r_e * 0.25))), rgb(255, 255, 255)), "none")
    if sp.get("barbels"):
        for side in (-1, 1):
            m_ = _ring_point(sp, 0.97, -0.2, x0, zc)
            m_ = Vector((m_.x, m_.y * (1 if side < 0 else -1), m_.z))
            rod(f"{name}Barbel{side}", tuple(m_), tuple(m_ + Vector((0.025, side * 0.008, -0.022))), 0.0016, rgb(170, 120, 70), curve=True)
    return body


def ayu3():
    _plant_start(53)
    fish2("ayu")
    _plant_finish("ayu")


def carp3():
    _plant_start(51)
    fish2("carp")
    _plant_finish("carp")


def tai3():
    _plant_start(52)
    fish2("tai", zc=0.1)
    _plant_finish("tai")


def smoked_ayu3():
    _plant_start(115)
    fish2("ayu", extra=dict(back=rgb(70, 40, 18), mid=rgb(140, 84, 34), belly=rgb(196, 140, 70), fin=rgb(96, 60, 28),
                            fin_tip=rgb(60, 36, 18), mark=None, char=0.6), zc=0.08)
    rod("String", (-0.19, 0.0, 0.08), (-0.19, 0.0, 0.22), 0.0025, rgb(196, 170, 120))
    _plant_finish("smoked_ayu")


def smoked_carp3():
    _plant_start(116)
    fish2("carp", extra=dict(back=rgb(70, 38, 16), mid=rgb(130, 72, 30), belly=rgb(190, 126, 60), fin=rgb(96, 56, 26),
                             fin_tip=rgb(60, 34, 16), char=0.6))
    _plant_finish("smoked_carp")


def grilled_ayu3():
    rnd = _plant_start(114)
    plate(0.2, GLAZE_WHITE)
    b = fish2("ayu", extra=dict(back=rgb(96, 82, 52), mid=rgb(170, 150, 110), belly=rgb(220, 206, 176), fin=rgb(110, 80, 50),
                                fin_tip=rgb(80, 56, 34), char=0.7), zc=0.08)
    skewer((-0.22, 0.0, 0.12), (0.22, 0.0, 0.04))
    bpy.context.view_layer.update()
    grains("Salt", [p_ for p_ in surface_points(b, 400, rnd, above=0.09) if p_.x < -0.06][:90], 0.0018, rgb(252, 252, 252), rnd,
           jitter=0.03)
    leaf("Haran", (0.05, 0.1, 0.02), 0.2, 0.05, 0.2, 0.06, rgb(60, 120, 60), bend=0.1)
    pat(ball("Sudachi", 0.025, (0.14, -0.08, 0.03), rgb(110, 160, 60), sc=(1, 1, 0.8)), "speckle", f=400.0)
    _plant_finish("grilled_ayu")


def tai_shioyaki3():
    rnd = _plant_start(118)
    plate(0.21, rgb(150, 178, 190))
    b = fish2("tai", extra=dict(back=rgb(190, 84, 66), mid=rgb(222, 140, 110), belly=rgb(240, 210, 186), char=0.5, spots=None), zc=0.11)
    bpy.context.view_layer.update()
    grains("Salt", surface_points(b, 160, rnd, above=0.13), 0.0022, rgb(252, 252, 252), rnd, jitter=0.03)
    for o, _ in cp.PARTS:  # (salt-crusted fins, white at their edges: the shioyaki way)
        if "Tail" in o.name or "Dorsal" in o.name:
            o["vgrad"] = [*rgb(226, 140, 120), *rgb(250, 246, 240), 0.08, 0.2]
    leaf("Haran", (0.0, 0.1, 0.02), 0.0, 0.05, 0.25, 0.08, rgb(60, 120, 60), bend=0.1)
    _plant_finish("tai_shioyaki")


ALL.update({"ayu": ayu3, "carp": carp3, "tai": tai3, "smoked_ayu": smoked_ayu3, "smoked_carp": smoked_carp3,
            "grilled_ayu": grilled_ayu3, "tai_shioyaki": tai_shioyaki3})


def saw3():
    """A Japanese pull saw (nokogiri): a long thin steel blade widening toward its square tip, fine sharp teeth along
    its lower edge (each set a little to one side, their points bright), a polished band above them, the dark forged
    body with the maker's stamp; a long straight handle bound in rattan, wound turn by turn, a wooden end."""
    rnd = _plant_start(67)
    ang = 0.42  # (lying at a slant, the handle low left)
    def at(x, z):  # (along the saw x, across it z) -> the world, turned
        return Vector((math.cos(ang) * x, 0.0, 0.03 + math.sin(ang) * x + z))
    blade_len = 0.27
    outline = [(0.0, 0.006), (0.0, 0.028)]
    outline += [(blade_len, 0.05), (blade_len + 0.003, 0.046), (blade_len + 0.003, -0.006)]
    n_t = 32
    for k in range(n_t, -1, -1):  # (the teeth: from the tip back to the neck, each a sharp triangle)
        x = blade_len * k / n_t
        base_z = -0.006 + 0.004 * (1 - k / n_t)
        outline.append((x + blade_len / n_t * 0.55, base_z))
        outline.append((x, base_z - 0.009))
    outline.append((0.0, 0.002))
    body = blade("SawBlade", outline, 0.0016, rgb(92, 94, 98), loc=(0.03, 0.0, 0.0), kind="metal", bevel=0.0)
    body.location = (0.0, 0.0, 0.03)
    body.rotation_euler = (0, -ang, 0)
    band = blade("SawBand", [(0.0, 0.0), (blade_len, 0.004), (blade_len, 0.014), (0.0, 0.009)], 0.0018, rgb(196, 200, 206),
                 kind="metal", bevel=0.0)
    band.location = body.location
    band.rotation_euler = body.rotation_euler
    for k in range(3):  # (the maker's stamp, three marks in a small frame)
        pat(box(f"Stamp{k}", (0.006, 0.0022, 0.004), tuple(at(0.05 + k * 0.008, 0.024) + Vector((0.0, -0.0015, 0.0))),
                rgb(40, 40, 44), bevel=0.0005, rot=(0, -ang, 0)), "none")
    rod("Tang", tuple(at(0.006, 0.014)), tuple(at(-0.032, 0.012)), 0.0055, rgb(70, 70, 74))
    h0, h1 = at(-0.03, 0.012), at(-0.2, 0.0)
    rod("Handle", tuple(h0), tuple(h1), 0.014, rgb(150, 104, 66), wood=True)
    d = (h1 - h0).normalized()
    for k in range(34):  # (rattan wound round it, turn by turn)
        p_ = h0.lerp(h1, 0.06 + 0.88 * k / 33)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.0185, minor_radius=0.0028, major_segments=16, minor_segments=5, location=p_,
                                         rotation=(0, math.pi / 2 - ang + 0.12 * (1 if k % 2 else -1) * 0.2, 0))
        t = bpy.context.active_object
        t.name = f"Rattan{k}"
        t.data.materials.append(M())
        pat(P(t, tuple(Vector(rgb(196, 160, 104)) * rnd.uniform(0.85, 1.05))), "fibre")
    pat(cyl("Cap", 0.021, 0.014, tuple(h1 - d * 0.004), rgb(110, 76, 48), verts=20, rot=(0, math.pi / 2 - ang, 0)), "grain", axis="z")
    pat(cyl("Ferrule", 0.021, 0.012, tuple(h0 + d * 0.003), rgb(150, 130, 90), verts=20, rot=(0, math.pi / 2 - ang, 0)), "metal",
        patina=(0.4, 0.35, 0.2))
    _plant_finish("saw")


ALL["saw"] = saw3


# --- polish-02 #31: the forest's new finds (D302's level of detail: real parts, surfaces, colour inside each part) -----

def _leg(name, root, knee, foot, r, c, spines=True):
    """A jointed insect leg: thigh, shin with fine spines, and a foot of three tiny tarsal beads with a claw."""
    root, knee, foot = Vector(root), Vector(knee), Vector(foot)
    rod(f"{name}Femur", tuple(root), tuple(knee), r, c)
    ball(f"{name}Knee", r * 1.15, tuple(knee), tuple(Vector(c) * 0.9))
    rod(f"{name}Tibia", tuple(knee), tuple(foot), r * 0.7, c)
    d = (foot - knee).normalized()
    if spines:
        for k in range(3):
            p = knee.lerp(foot, 0.3 + 0.2 * k)
            rod(f"{name}Spine{k}", tuple(p), tuple(p + Vector((0, 0, -1)).cross(d).normalized() * r * 1.6 + d * r), r * 0.25,
                tuple(Vector(c) * 0.8))
    for k in range(3):
        ball(f"{name}Tarsus{k}", r * (0.75 - 0.1 * k), tuple(foot + d * r * 1.6 * (k + 1)), c)
    rod(f"{name}Claw", tuple(foot + d * r * 4.8), tuple(foot + d * r * 6.0 + Vector((0, 0, -r * 1.2))), r * 0.25, tuple(Vector(c) * 0.7))


def _antenna(name, root, direction, n, step, r, c, club=0, bend=0.0):
    """An antenna of beads along a gentle curve; `club` last beads swell (a beetle's or a butterfly's knob)."""
    p, d = Vector(root), Vector(direction).normalized()
    for k in range(n):
        size = r * (1.0 + (1.6 * (k - (n - club) + 1) / max(1, club) if club and k >= n - club else 0.0))
        ball(f"{name}Seg{k}", size, tuple(p), c, sc=(1.0, 1.0, 1.25))
        d = (d + Vector((0, 0, bend))).normalized()
        p = p + d * step


def _wing(name, base, outline, c, z, edge=None, veins=(), spots=(), alpha_pat="mottle"):
    """A flat wing: its outline (x, y points round from the base), a thin membrane with its colour changing inside, its
    veins raised from the base, spots and an edge band painted on as thin discs."""
    pts = [Vector((base[0], base[1], z))] + [Vector((x, y, z + 0.002 * math.sin(i))) for i, (x, y) in enumerate(outline)]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in pts], [], [[0, i, i + 1] for i in range(1, len(pts) - 1)])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.002
    sub = o.modifiers.new("S", "SUBSURF")
    sub.subdivision_type = "SIMPLE"
    sub.levels = sub.render_levels = 3
    pat(P(o, c), alpha_pat, amp=0.18, f=70.0)
    for k, (x, y) in enumerate(veins):
        rod(f"{name}Vein{k}", (base[0], base[1], z + 0.0015), (x, y, z + 0.0015), 0.0011, tuple(Vector(c) * 0.55))
    for k, (x, y, rr, sc) in enumerate(spots):
        cyl(f"{name}Spot{k}", rr, 0.0006, (x, y, z + 0.0022), sc, verts=20)
    if edge:
        for k in range(len(outline) - 1):
            a, b = Vector((*outline[k], z + 0.0018)), Vector((*outline[k + 1], z + 0.0018))
            rod(f"{name}Edge{k}", tuple(a), tuple(b), 0.0035, edge)
    return o


def koke2():
    """Moss: a cushion of countless tiny sprigs on a stone, greens from olive to bright, a few stalks with brown capsules."""
    rnd = _plant_start(331)
    stone = ball("Stone", 0.16, (0, 0, 0.04), rgb(132, 128, 118), sc=(1.3, 1.0, 0.45), bump=0.12)
    pat(stone, "speckle", f=180.0, dark=rgb(90, 88, 80))
    pat(ball("Cushion", 0.15, (0, 0, 0.09), rgb(86, 116, 52), sc=(1.25, 0.95, 0.42), bump=0.18), "mottle", amp=0.25, f=60.0)
    greens = [rgb(78, 112, 44), rgb(104, 140, 58), rgb(122, 156, 70), rgb(66, 96, 40), rgb(140, 166, 84)]
    for k in range(170):
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0, 1.0) ** 0.6
        x, y = math.cos(a) * d * 0.18, math.sin(a) * d * 0.14
        z = 0.09 + 0.06 * (1.0 - d * d)
        h = rnd.uniform(0.012, 0.026)
        c = greens[k % len(greens)]
        rod(f"Sprig{k}", (x, y, z), (x + rnd.uniform(-0.004, 0.004), y + rnd.uniform(-0.004, 0.004), z + h), 0.0016, c)
        ball(f"Tip{k}", 0.0032, (x, y, z + h), tuple(Vector(c) * 1.1), sc=(1.0, 1.0, 1.6))
    for k in range(9):
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0.0, 0.12)
        x, y = math.cos(a) * d, math.sin(a) * d * 0.8
        top = (x + rnd.uniform(-0.01, 0.01), y, 0.2 + rnd.uniform(0.0, 0.05))
        rod(f"Seta{k}", (x, y, 0.14), top, 0.0012, rgb(150, 96, 50), curve=True)
        ball(f"Capsule{k}", 0.005, top, rgb(120, 76, 40), sc=(0.8, 0.8, 1.6))
    _plant_finish("koke")


def suzumushi2():
    """A bell cricket: a flat dark body, broad wing cases with their raised veins (the singing file), very long thread
    antennae, thick hind thighs, the two tail cerci."""
    rnd = _plant_start(332)
    dark, brown = rgb(64, 50, 34), rgb(120, 92, 60)
    pat(ball("Head", 0.03, (0, -0.1, 0.05), dark, sc=(1.0, 0.9, 0.85)), "glaze")
    for s in (-1, 1):
        ball(f"Eye{s}", 0.009, (s * 0.022, -0.115, 0.062), rgb(18, 14, 10))
    pat(ball("Pronotum", 0.035, (0, -0.06, 0.05), dark, sc=(1.1, 0.8, 0.6)), "speckle", f=260.0)
    pat(ball("Abdomen", 0.04, (0, 0.04, 0.04), rgb(40, 32, 24), sc=(1.0, 1.8, 0.55)), "speckle", f=220.0)
    for s in (-1, 1):  # (the wing cases: wide, flat, their veins in a wavy file)
        _wing(f"Tegmen{s}", (s * 0.004, -0.04), [(s * 0.05, -0.02), (s * 0.058, 0.05), (s * 0.03, 0.1), (s * 0.004, 0.1)],
              rgb(104, 84, 58), 0.068, veins=[(s * 0.05, 0.0), (s * 0.05, 0.05), (s * 0.03, 0.09), (s * 0.015, 0.095)])
        _antenna(f"Antenna{s}", (s * 0.012, -0.125, 0.06), (s * 0.35, -1.0, 0.15), 34, 0.0085, 0.0014, brown, bend=-0.01)
        for j, y in enumerate((-0.07, -0.04)):
            _leg(f"Leg{s}{j}", (s * 0.03, y, 0.04), (s * 0.07, y - 0.01, 0.05), (s * 0.1, y - 0.01 + j * 0.02, 0.0), 0.0045, brown)
        ball(f"Thigh{s}", 0.017, (s * 0.06, 0.04, 0.045), brown, sc=(0.6, 1.9, 0.7))  # (the jumping legs)
        _leg(f"Hind{s}", (s * 0.06, 0.07, 0.05), (s * 0.08, 0.11, 0.08), (s * 0.1, 0.17, 0.0), 0.004, brown)
        rod(f"Cercus{s}", (s * 0.006, 0.12, 0.04), (s * 0.03, 0.2, 0.05), 0.0018, brown)
    _plant_finish("suzumushi")


def kuwagata2():
    """A stag beetle: glossy near-black wing cases with their seam, a broad head with great curved jaws and the teeth
    along their inner edge, elbowed antennae ending in combs, six legs."""
    _plant_start(333)
    black, brown = rgb(26, 18, 14), rgb(58, 36, 22)
    pat(ball("Elytra", 0.07, (0, 0.06, 0.06), rgb(36, 22, 14), sc=(0.85, 1.3, 0.55)), "glaze")
    ball("Seam", 0.07, (0, 0.06, 0.062), rgb(14, 8, 6), sc=(0.04, 1.28, 0.56))  # (the seam: a dark line along the top)
    pat(ball("Pronotum", 0.055, (0, -0.05, 0.06), black, sc=(1.15, 0.75, 0.6)), "glaze")
    pat(ball("Head", 0.05, (0, -0.11, 0.055), black, sc=(1.35, 0.8, 0.55)), "speckle", f=200.0)
    for s in (-1, 1):
        ball(f"Eye{s}", 0.008, (s * 0.062, -0.12, 0.06), rgb(40, 30, 22))
        pts = [Vector((s * 0.03, -0.15, 0.055)), Vector((s * 0.05, -0.2, 0.06)), Vector((s * 0.035, -0.26, 0.065)), Vector((s * 0.008, -0.29, 0.065))]
        for k in range(3):  # (each jaw a curve of thick segments, thinning to the tip)
            rod(f"Jaw{s}{k}", tuple(pts[k]), tuple(pts[k + 1]), 0.009 - 0.002 * k, brown)
        for k in range(4):  # (the teeth on its inner edge)
            p = pts[1].lerp(pts[2], 0.25 * k)
            rod(f"Tooth{s}{k}", tuple(p), tuple(p + Vector((-s * 0.012, -0.002, 0.0))), 0.0028, rgb(70, 44, 26))
        _antenna(f"Antenna{s}", (s * 0.045, -0.135, 0.06), (s * 1.0, -0.4, 0.2), 7, 0.009, 0.0022, brown, club=3)
        for j, y in enumerate((-0.06, 0.0, 0.07)):
            _leg(f"Leg{s}{j}", (s * 0.04, y, 0.04), (s * 0.1, y + (j - 1) * 0.02, 0.05), (s * 0.14, y + (j - 1) * 0.05, 0.0), 0.005, black)
    _plant_finish("kuwagata")


def hotaru2():
    """A firefly: a slim soft black body, the red-orange shield with its dark mark, wing cases a little open over the
    thin hind wings, and the glowing yellow-green lantern at its tail."""
    _plant_start(334)
    black = rgb(30, 28, 30)
    pat(ball("Head", 0.018, (0, -0.1, 0.04), black), "speckle", f=300.0)
    pat(ball("Shield", 0.034, (0, -0.075, 0.045), rgb(214, 92, 52), sc=(1.1, 0.8, 0.45)), "mottle", amp=0.12, f=90.0)
    ball("ShieldMark", 0.012, (0, -0.08, 0.061), rgb(40, 20, 18), sc=(0.7, 1.2, 0.3))
    pat(ball("Abdomen", 0.03, (0, 0.03, 0.03), rgb(46, 42, 44), sc=(0.95, 2.0, 0.6)), "speckle", f=240.0)
    for k in range(3):  # (the lantern: the last segments, bright)
        pat(ball(f"Lantern{k}", 0.026 - 0.004 * k, (0, 0.07 + k * 0.016, 0.028), rgb(244, 236, 120), sc=(1.0, 0.7, 0.55)),
            "mottle", amp=0.08, f=60.0)
    for s in (-1, 1):  # (the wing cases closed over the back, the lantern showing past them)
        _wing(f"Elytron{s}", (s * 0.002, -0.05), [(s * 0.026, -0.045), (s * 0.03, 0.02), (s * 0.016, 0.05), (s * 0.002, 0.045)],
              rgb(58, 54, 56), 0.06, veins=[(s * 0.02, 0.04)], edge=rgb(150, 70, 50))
        _antenna(f"Antenna{s}", (s * 0.008, -0.112, 0.045), (s * 0.5, -1.0, 0.1), 11, 0.0075, 0.0022, black)
        for j, y in enumerate((-0.07, -0.04, -0.01)):
            _leg(f"Leg{s}{j}", (s * 0.02, y, 0.03), (s * 0.05, y, 0.035), (s * 0.075, y + (j - 1) * 0.02, 0.0), 0.0032, black, spines=False)
    _plant_finish("hotaru")


def tamamushi2():
    """A jewel beetle: long tapering wing cases of shining metallic green with two red-violet stripes down them, the
    shield the same, fine pits all over, short toothed antennae, six legs."""
    _plant_start(335)
    green = rgb(40, 150, 96)
    el = ball("Elytra", 0.05, (0, 0.04, 0.05), green, sc=(0.8, 1.9, 0.5))
    pat(el, "metal", patina=(0.2, 0.5, 0.45))
    ball("Seam", 0.05, (0, 0.04, 0.052), rgb(20, 70, 46), sc=(0.05, 1.88, 0.52))
    for s in (-1, 1):  # (the two stripes: thin raised bands of red-violet)
        for k in range(9):
            y = -0.035 + k * 0.019
            w = 0.03 * (1.0 - abs(y - 0.03) / 0.12)
            box(f"Stripe{s}{k}", (0.008, 0.02, 0.003), (s * max(0.008, w * 0.55), y, 0.073 - abs(y - 0.03) * 0.15), rgb(168, 52, 96),
                bevel=0.001)
    pat(ball("Pronotum", 0.04, (0, -0.075, 0.05), rgb(46, 158, 102), sc=(1.0, 0.7, 0.55)), "metal", patina=(0.5, 0.2, 0.4))
    ball("PronotumBand", 0.012, (0, -0.075, 0.07), rgb(168, 52, 96), sc=(0.5, 2.2, 0.25))
    pat(ball("Head", 0.028, (0, -0.115, 0.045), rgb(36, 120, 80)), "speckle", f=300.0)
    for s in (-1, 1):
        ball(f"Eye{s}", 0.01, (s * 0.022, -0.12, 0.052), rgb(80, 60, 40))
        _antenna(f"Antenna{s}", (s * 0.014, -0.135, 0.05), (s * 0.6, -1.0, 0.1), 10, 0.006, 0.0022, rgb(30, 90, 60))
        for j, y in enumerate((-0.07, -0.02, 0.04)):
            _leg(f"Leg{s}{j}", (s * 0.03, y, 0.035), (s * 0.07, y + (j - 1) * 0.015, 0.04), (s * 0.1, y + (j - 1) * 0.04, 0.0), 0.0038,
                 rgb(30, 110, 72))
    _plant_finish("tamamushi")


def oomurasaki2():
    """The emperor butterfly (Japan's national butterfly): its four wings open, dark brown with the shining violet-blue
    near the body, rows of cream spots, a red spot at each hind wing's corner, veins on every wing, the furry body and the
    clubbed antennae."""
    rnd = _plant_start(336)
    brown, violet, cream = rgb(62, 44, 32), rgb(104, 78, 196), rgb(240, 232, 196)
    for s in (-1, 1):
        fore = [(s * 0.1, -0.14), (s * 0.22, -0.16), (s * 0.26, -0.1), (s * 0.22, -0.02), (s * 0.12, 0.0), (s * 0.03, -0.01)]
        spots = [(s * (0.13 + 0.03 * k), -0.12 + 0.012 * k, 0.012, cream) for k in range(4)] + \
                [(s * 0.2, -0.06, 0.009, cream), (s * 0.17, -0.04, 0.008, cream)]
        _wing(f"Fore{s}", (s * 0.012, -0.03), fore, brown, 0.05, edge=rgb(40, 28, 20),
              veins=[(x, y) for x, y in fore[1:-1]], spots=spots + [(s * 0.07, -0.06, 0.032, violet)])
        hind = [(s * 0.04, 0.01), (s * 0.16, 0.02), (s * 0.2, 0.08), (s * 0.14, 0.15), (s * 0.07, 0.14), (s * 0.02, 0.06)]
        _wing(f"Hind{s}", (s * 0.01, -0.01), hind, brown, 0.048, edge=rgb(40, 28, 20),
              veins=[(x, y) for x, y in hind[1:-1]],
              spots=[(s * 0.06, 0.05, 0.03, violet), (s * 0.12, 0.12, 0.012, rgb(206, 64, 48))] +
                    [(s * (0.09 + 0.025 * k), 0.06 + 0.02 * k, 0.008, cream) for k in range(3)])
        _antenna(f"Antenna{s}", (s * 0.006, -0.065, 0.06), (s * 0.35, -1.0, 0.25), 16, 0.007, 0.0016, rgb(30, 24, 20), club=4)
        for j, y in enumerate((-0.04, -0.02, 0.0)):
            _leg(f"Leg{s}{j}", (s * 0.008, y, 0.04), (s * 0.03, y, 0.03), (s * 0.04, y + (j - 1) * 0.01, 0.0), 0.002, brown, spines=False)
    body = ball("Thorax", 0.022, (0, -0.03, 0.055), rgb(50, 40, 34), sc=(0.9, 1.4, 0.9))
    pat(body, "fibre")
    pat(ball("Abdomen", 0.016, (0, 0.04, 0.05), rgb(70, 58, 44), sc=(0.9, 2.4, 0.9)), "fibre")
    ball("Head", 0.015, (0, -0.065, 0.058), rgb(44, 36, 30))
    for k in range(24):  # (the fur round the thorax)
        a = rnd.uniform(0, math.tau)
        p = Vector((math.cos(a) * 0.02, -0.03 + math.sin(a) * 0.028, 0.055 + rnd.uniform(-0.01, 0.01)))
        rod(f"Fur{k}", tuple(p), tuple(p * 1.0 + Vector((math.cos(a) * 0.006, math.sin(a) * 0.006, 0.004))), 0.0011, rgb(96, 80, 60))
    _plant_finish("oomurasaki")


ALL.update({"koke": koke2})



# --- the owner, 11 Dec: "redraw all the bugs realistic like the crops and trees": every insect built from smooth lofted
# parts (head, shield, wing cases, segments), tapered jointed legs with spines and claws, beaded or clubbed antennae,
# a pitted glossy shell with its highlight and colour drifting, veined wings -------------------------------------------

def _tube(name, pts, radii, c, ring=20, flat=1.0, cap=True, smooth=4, grad=None):
    """A smooth part lofted along a curve (Catmull-Rom through `pts`), each ring an ellipse (width radius, height
    radius × flat), closed at both ends: a body segment, a leg, a horn, an antenna."""
    pts = [Vector(p_) for p_ in pts]
    path, rr = [], []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for s_ in range(smooth):
            t = s_ / smooth
            t2, t3 = t * t, t * t * t
            path.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
            rr.append(radii[i] + (radii[i + 1] - radii[i]) * (t * t * (3 - 2 * t)))
    path.append(pts[-1])
    rr.append(radii[-1])
    bm = bmesh.new()
    rings = []
    side = None
    for i, p_ in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if side is None:  # (the first ring's frame; then carried along the path, so the part never twists)
            side = d.cross(Vector((0, 0, 1)))
            if side.length < 0.3:
                side = d.cross(Vector((1, 0, 0)))
        else:
            side = side - d * side.dot(d)
        side.normalize()
        up = side.cross(d).normalized()
        r_ = max(rr[i], 0.0004)
        rings.append([bm.verts.new(p_ + side * math.cos(j / ring * math.tau) * r_ + up * math.sin(j / ring * math.tau) * r_ * flat)
                      for j in range(ring)])
    for i in range(len(rings) - 1):
        for j in range(ring):
            bm.faces.new((rings[i][j], rings[i][(j + 1) % ring], rings[i + 1][(j + 1) % ring], rings[i + 1][j]))
    if cap:
        for ends, rg in ((path[0], rings[0]), (path[-1], rings[-1])):
            cv = bm.verts.new(ends)
            for j in range(ring):
                bm.faces.new((rg[j], rg[(j + 1) % ring], cv))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(M())
    if grad:  # (darker underneath, the shell's own colour on top)
        zs = [v.co.z for v in me.vertices]
        o["vgrad"] = [*grad, *c, min(zs), max(zs)]
    return P(o, c)


def _segment(name, y0, y1, prof, z, c, flat=0.6, ring=40, under=None, **chitin):
    """A body part along y (head to tail): its half-width through it (knots (t, r), smooth between), an ellipse each
    ring, its shell patterned."""
    n = 30
    pts, rad = [], []
    for i in range(n + 1):
        t = i / n
        for k_ in range(len(prof) - 1):
            if prof[k_][0] <= t <= prof[k_ + 1][0]:
                u = (t - prof[k_][0]) / max(1e-6, prof[k_ + 1][0] - prof[k_][0])
                r_ = prof[k_][1] + (prof[k_ + 1][1] - prof[k_][1]) * (u * u * (3 - 2 * u))
                break
        pts.append((0.0, y0 + (y1 - y0) * t, z))
        rad.append(r_)
    o = _tube(name, pts, rad, c, ring=ring, flat=flat, smooth=1, grad=under or tuple(Vector(c) * 0.45))
    chitin.setdefault("z0", z - 0.01)
    chitin.setdefault("h", max(rad) * flat + 0.01)
    return pat(o, "chitin", **chitin)


def _leg2(name, pts, r0, c, spines=4, tarsi=4, claw=True):
    """A real insect leg: a thick thigh tapering through the knee to a thinner spined shin, then the foot's beaded
    segments and two hooked claws."""
    pts = [Vector(p_) for p_ in pts]
    _tube(name + "Leg", pts, [r0, r0 * 1.1, r0 * 0.7, r0 * 0.55][:len(pts)] + [r0 * 0.5] * max(0, len(pts) - 4), c, ring=10)
    pat(cp.PARTS[-1][0], "chitin", f=900.0, w=0.004, z0=0.0, h=0.06)
    knee, foot = pts[-2], pts[-1]
    d = (foot - knee).normalized()
    out = d.cross(Vector((0, 0, 1)))
    out = out.normalized() if out.length > 1e-4 else Vector((1, 0, 0))
    for k_ in range(spines):
        p_ = knee.lerp(foot, 0.25 + 0.7 * k_ / max(1, spines))
        rod(f"{name}Spine{k_}", tuple(p_), tuple(p_ + out * r0 * 1.4 + d * r0 * 0.8), r0 * 0.18, tuple(Vector(c) * 1.4))
    p_ = foot
    for k_ in range(tarsi):
        q = p_ + d * r0 * 1.7 + Vector((0, 0, -r0 * 0.25))
        _tube(f"{name}Tarsus{k_}", [p_, q], [r0 * 0.5, r0 * 0.42], c, ring=8)
        p_ = q
    if claw:
        for sgn in (-1, 1):
            _tube(f"{name}Claw{sgn}", [p_, p_ + d * r0 * 1.1 + out * sgn * r0 * 0.6, p_ + d * r0 * 1.5 + out * sgn * r0 * 0.7 + Vector((0, 0, -r0))],
                  [r0 * 0.22, r0 * 0.16, r0 * 0.04], tuple(Vector(c) * 0.7), ring=6)


def _antenna2(name, pts, r0, c, beads=0, club=None):
    """An antenna: a fine tapering thread through its points; `beads` ring-joints along it; `club`: (n, swell) the last
    joints swelling into a knob or the leaf-plates of a beetle's."""
    _tube(name, pts, [r0] + [r0 * 0.8] * (len(pts) - 2) + [r0 * 0.6], c, ring=8, smooth=6)
    pts = [Vector(p_) for p_ in pts]
    if beads:
        for k_ in range(beads):
            t = (k_ + 0.5) / beads
            i = min(int(t * (len(pts) - 1)), len(pts) - 2)
            u = t * (len(pts) - 1) - i
            ball(f"{name}Joint{k_}", r0 * 1.25, tuple(pts[i].lerp(pts[i + 1], u)), tuple(Vector(c) * 1.15), segs=10)
    if club:
        n, sw = club
        d = (pts[-1] - pts[-2]).normalized()
        for k_ in range(n):
            ball(f"{name}Club{k_}", r0 * sw, tuple(pts[-1] + d * r0 * sw * 1.2 * k_), c, sc=(1.0, 0.55, 1.0), segs=14)


def _wing2(name, root, outline, c, z, veins=(), spots=(), edge=None, tip=None, lift=0.0, pattern="mottle", levels=3):
    """A wing: a smooth membrane (its outline sampled into a curve), colour flowing from root to tip, tapered raised
    veins, painted spots, an edge band; `lift` bends it up toward its tip."""
    out = []
    for i in range(len(outline)):
        p0, p1, p2, p3 = (Vector(outline[max(i - 1, 0)]), Vector(outline[i]), Vector(outline[min(i + 1, len(outline) - 1)]),
                          Vector(outline[min(i + 2, len(outline) - 1)]))
        for s_ in range(4 if i < len(outline) - 1 else 1):
            t = s_ / 4
            out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t ** 3))
    rv = Vector(root)
    zf = lambda p_: z + lift * ((p_ - rv).length / 0.2) ** 2
    verts = [(rv.x, rv.y, z)] + [(p_.x, p_.y, zf(p_)) for p_ in out]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], [[0, i, i + 1] for i in range(1, len(verts) - 1)])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.0016
    sub = o.modifiers.new("S", "SUBSURF")
    sub.subdivision_type = "SIMPLE"
    sub.levels = sub.render_levels = levels
    if tip:
        ys = [v[1] for v in verts]
        o["vgrad"] = [*c, *tip, z - 0.001, z + 0.001 + lift]
    pat(P(o, c), pattern, amp=0.14, f=90.0)
    for k_, v_ in enumerate(veins):
        e = Vector(v_)
        mid = rv.lerp(e, 0.5)
        _tube(f"{name}Vein{k_}", [(rv.x, rv.y, z + 0.0012), (mid.x, mid.y, zf(mid) + 0.0012), (e.x, e.y, zf(e) + 0.0012)],
              [0.0016, 0.0011, 0.0005], tuple(Vector(c) * 0.5), ring=6)
    for k_, (x, y, r_, sc_) in enumerate(spots):
        sp_ = cyl(f"{name}Spot{k_}", r_, 0.0008, (x, y, zf(Vector((x, y))) + 0.0032), sc_, verts=24)  # (above either face)
        pat(sp_, "mottle", amp=0.15, f=120.0)
    if edge:
        _tube(f"{name}Edge", [(p_.x, p_.y, zf(p_) + 0.0014) for p_ in out[::2]], [0.0028] * len(out[::2]), edge, ring=6, cap=False, smooth=2)
    return o


def kabutomushi3():
    """Japan's rhinoceros beetle (kabutomushi): glossy red-brown wing cases with their seam and fine pits, a black
    shield with its short forked horn, the long head horn forking twice at its end, clubbed antennae, six spined legs."""
    _plant_start(341)
    brown, black = rgb(78, 34, 16), rgb(30, 20, 14)
    _segment("Elytra", -0.015, 0.17, [(0, 0.05), (0.12, 0.074), (0.55, 0.072), (0.85, 0.05), (1.0, 0.0)], 0.06, brown, flat=0.62,
             seam=True, seam_from=-0.01, w=0.022, off=0.03, hi=rgb(176, 104, 66))
    _segment("Shield", -0.09, -0.012, [(0, 0.03), (0.35, 0.064), (0.8, 0.066), (1.0, 0.05)], 0.066, black, flat=0.55,
             w=0.025, hi=rgb(120, 96, 80))
    _segment("Head", -0.135, -0.082, [(0, 0.012), (0.4, 0.028), (1.0, 0.024)], 0.052, black, flat=0.7, w=0.012, hi=rgb(110, 90, 80))
    horn = [(0, -0.125, 0.058), (0, -0.19, 0.075), (0, -0.25, 0.12), (0, -0.28, 0.18)]
    _tube("Horn", horn, [0.015, 0.013, 0.01, 0.008], rgb(48, 30, 20), ring=16)
    pat(cp.PARTS[-1][0], "chitin", f=700.0, w=0.01, z0=0.05, h=0.1, hi=rgb(140, 100, 80))
    for sgn in (-1, 1):  # (forking twice at its end)
        a = Vector(horn[-1])
        b = a + Vector((sgn * 0.018, -0.022, 0.018))
        _tube(f"Fork{sgn}", [a, b], [0.006, 0.004], black, ring=10)
        for sg2 in (-1, 1):
            _tube(f"Fork{sgn}{sg2}", [b, b + Vector((sgn * 0.006 + sg2 * 0.007, -0.012, 0.01 * (1 + sg2) * 0.5))], [0.0038, 0.0012], black, ring=8)
    th = [(0, -0.055, 0.095), (0, -0.085, 0.112), (0, -0.105, 0.118)]
    _tube("ShieldHorn", th, [0.008, 0.006, 0.004], black, ring=12)
    for sgn in (-1, 1):
        _tube(f"ShieldFork{sgn}", [th[-1], (sgn * 0.008, -0.118, 0.121)], [0.004, 0.0015], black, ring=8)
        _antenna2(f"Antenna{sgn}", [(sgn * 0.02, -0.12, 0.045), (sgn * 0.034, -0.135, 0.05), (sgn * 0.044, -0.142, 0.056)], 0.0017,
                  rgb(70, 40, 24), club=(3, 3.2))
        for j, (y, out, back) in enumerate(((-0.065, 0.11, -0.03), (0.0, 0.13, 0.0), (0.06, 0.12, 0.05))):
            _leg2(f"L{sgn}{j}", [(sgn * 0.035, y, 0.035), (sgn * 0.07, y + back * 0.3, 0.06), (sgn * out, y + back, 0.03),
                                 (sgn * (out + 0.03), y + back * 1.6, 0.0)], 0.0065, black)
    _plant_finish("kabutomushi")


def kuwagata3():
    """A stag beetle (kuwagata): a flat glossy near-black body, long parallel wing cases, a broad head carrying the great
    curved jaws with a row of teeth inside, elbowed antennae ending in little combs, long spined legs."""
    _plant_start(342)
    black, brown = rgb(30, 20, 16), rgb(64, 36, 22)
    _segment("Elytra", -0.005, 0.17, [(0, 0.045), (0.1, 0.06), (0.75, 0.06), (0.95, 0.035), (1.0, 0.0)], 0.05, rgb(42, 26, 18), flat=0.5,
             seam=True, w=0.026, off=0.026, hi=rgb(140, 110, 90))
    _segment("Shield", -0.075, -0.003, [(0, 0.04), (0.4, 0.062), (0.85, 0.064), (1.0, 0.05)], 0.055, black, flat=0.48, w=0.03,
             hi=rgb(120, 100, 90))
    _segment("Head", -0.13, -0.072, [(0, 0.04), (0.3, 0.066), (0.8, 0.07), (1.0, 0.05)], 0.05, black, flat=0.42, w=0.03,
             hi=rgb(110, 92, 80))
    for sgn in (-1, 1):
        jaw = [(sgn * 0.04, -0.128, 0.052), (sgn * 0.062, -0.17, 0.058), (sgn * 0.058, -0.22, 0.064), (sgn * 0.03, -0.258, 0.066),
               (sgn * 0.006, -0.27, 0.064)]
        _tube(f"Jaw{sgn}", jaw, [0.012, 0.011, 0.009, 0.006, 0.003], brown, ring=14, flat=0.7)
        pat(cp.PARTS[-1][0], "chitin", f=700.0, w=0.02, z0=0.045, h=0.03, hi=rgb(180, 120, 80))
        for k_ in range(5):  # (the teeth along the inner edge)
            p_ = Vector(jaw[1]).lerp(Vector(jaw[3]), k_ / 4.0)
            _tube(f"Tooth{sgn}{k_}", [p_, p_ + Vector((-sgn * (0.008 + 0.004 * (k_ == 2)), -0.003, 0.002))], [0.0035, 0.0006], brown, ring=8)
        _antenna2(f"Antenna{sgn}", [(sgn * 0.052, -0.11, 0.05), (sgn * 0.085, -0.115, 0.06), (sgn * 0.1, -0.14, 0.062)], 0.0018,
                  brown, club=(4, 2.4))
        ball(f"Eye{sgn}", 0.008, (sgn * 0.066, -0.098, 0.056), rgb(60, 44, 32), segs=16)
        for j, (y, out, back) in enumerate(((-0.05, 0.12, -0.035), (0.03, 0.14, 0.01), (0.1, 0.13, 0.06))):
            _leg2(f"L{sgn}{j}", [(sgn * 0.03, y, 0.03), (sgn * 0.07, y + back * 0.3, 0.05), (sgn * out, y + back, 0.025),
                                 (sgn * (out + 0.035), y + back * 1.7, 0.0)], 0.0058, black)
    _plant_finish("kuwagata")


def hotaru3():
    """A Genji firefly (hotaru): a slim soft dark body, the pink-red shield with its black cross mark, wing cases a
    little apart with fine ribs, and its belly's last segments the pale yellow-green lantern, glowing."""
    _plant_start(343)
    dark = rgb(44, 40, 42)
    _segment("Abdomen", -0.02, 0.15, [(0, 0.026), (0.3, 0.03), (0.85, 0.024), (1.0, 0.0)], 0.03, rgb(60, 54, 50), flat=0.55, w=0.02)
    for k_ in range(3):  # (the lantern: the last segments)
        _segment(f"Lantern{k_}", 0.1 + k_ * 0.018, 0.118 + k_ * 0.018, [(0, 0.022 - k_ * 0.005), (0.5, 0.025 - k_ * 0.006), (1.0, 0.02 - k_ * 0.006)],
                 0.028, rgb(236, 240, 140), flat=0.6, under=rgb(250, 250, 170), w=0.03, hi=rgb(255, 255, 210))
    _segment("Shield", -0.085, -0.025, [(0, 0.02), (0.4, 0.04), (1.0, 0.036)], 0.045, rgb(214, 88, 56), flat=0.4, w=0.02,
             hi=rgb(250, 160, 120), bands=[(0.0, 0.006, 0.16, 0.08, 0.08)])
    _segment("Head", -0.11, -0.08, [(0, 0.01), (0.5, 0.02), (1.0, 0.018)], 0.044, dark, flat=0.8, w=0.01)
    for sgn in (-1, 1):
        _tube(f"Elytron{sgn}", [(sgn * 0.014, -0.028, 0.044), (sgn * 0.02, 0.02, 0.044), (sgn * 0.022, 0.065, 0.04), (sgn * 0.016, 0.095, 0.034)],
              [0.016, 0.019, 0.017, 0.006], rgb(52, 48, 50), ring=24, flat=0.35)
        pat(cp.PARTS[-1][0], "chitin", f=300.0, w=0.01, off=0.02, z0=0.045, h=0.02, hi=rgb(120, 116, 118), bands=[(0.024, 0.002, 0.2, 0.19, 0.2)])
        ball(f"Eye{sgn}", 0.009, (sgn * 0.014, -0.105, 0.046), rgb(30, 26, 26), segs=16)
        _antenna2(f"Antenna{sgn}", [(sgn * 0.008, -0.115, 0.05), (sgn * 0.03, -0.15, 0.06), (sgn * 0.05, -0.18, 0.066)], 0.0016, dark, beads=10)
        for j, (y, out) in enumerate(((-0.07, 0.06), (-0.045, 0.07), (-0.015, 0.065))):
            _leg2(f"L{sgn}{j}", [(sgn * 0.015, y, 0.025), (sgn * 0.04, y, 0.035), (sgn * out, y + (j - 1) * 0.02, 0.015),
                                 (sgn * (out + 0.02), y + (j - 1) * 0.035, 0.0)], 0.0034, dark, spines=0)
    _plant_finish("hotaru")


def tamamushi3():
    """A jewel beetle (tamamushi): a long tapering body of shining metallic green with two violet-red stripes down the
    wing cases and the shield, pitted all over, short saw-toothed antennae and slim green legs."""
    _plant_start(344)
    green, stripe = rgb(36, 150, 92), (0.46, 0.12, 0.34)
    _segment("Elytra", -0.02, 0.18, [(0, 0.044), (0.15, 0.05), (0.6, 0.045), (0.9, 0.024), (1.0, 0.0)], 0.05, green, flat=0.6,
             seam=True, w=0.02, off=0.022, hi=rgb(150, 240, 170), bands=[(0.024, 0.006, *stripe)], f=900.0)
    _segment("Shield", -0.075, -0.016, [(0, 0.024), (0.5, 0.04), (1.0, 0.042)], 0.054, rgb(44, 160, 100), flat=0.55, w=0.02,
             hi=rgb(160, 240, 170), bands=[(0.024, 0.005, *stripe)], f=900.0)
    _segment("Head", -0.1, -0.07, [(0, 0.012), (0.5, 0.024), (1.0, 0.022)], 0.05, rgb(40, 130, 84), flat=0.75, w=0.012,
             hi=rgb(140, 220, 160))
    for sgn in (-1, 1):
        ball(f"Eye{sgn}", 0.01, (sgn * 0.02, -0.092, 0.052), rgb(90, 70, 50), segs=16)
        _antenna2(f"Antenna{sgn}", [(sgn * 0.012, -0.1, 0.055), (sgn * 0.028, -0.125, 0.06), (sgn * 0.04, -0.142, 0.063)], 0.0018,
                  rgb(30, 100, 70), beads=7)
        for j, (y, out, back) in enumerate(((-0.06, 0.07, -0.02), (-0.01, 0.085, 0.0), (0.05, 0.08, 0.04))):
            _leg2(f"L{sgn}{j}", [(sgn * 0.025, y, 0.03), (sgn * 0.05, y + back * 0.3, 0.04), (sgn * out, y + back, 0.018),
                                 (sgn * (out + 0.025), y + back * 1.6, 0.0)], 0.0042, rgb(34, 120, 80), spines=2)
    _plant_finish("tamamushi")


def suzumushi3():
    """A bell cricket (suzumushi): a black body, the male's broad see-through singing wings with their heavy dark veins,
    very long white-banded antennae, the thick hind thighs pale at the base, two long tail cerci."""
    _plant_start(345)
    black, pale = rgb(36, 30, 26), rgb(210, 196, 160)
    _segment("Abdomen", -0.03, 0.12, [(0, 0.03), (0.4, 0.036), (0.9, 0.024), (1.0, 0.0)], 0.03, rgb(46, 38, 30), flat=0.55, w=0.02)
    _segment("Shield", -0.075, -0.025, [(0, 0.024), (0.5, 0.032), (1.0, 0.034)], 0.042, black, flat=0.65, w=0.02, hi=rgb(110, 96, 84))
    _segment("Head", -0.11, -0.07, [(0, 0.016), (0.4, 0.028), (1.0, 0.026)], 0.04, black, flat=0.85, w=0.018, hi=rgb(120, 104, 90))
    for sgn in (-1, 1):
        _wing2(f"Wing{sgn}", (sgn * 0.004, -0.03), [(sgn * 0.004, -0.03), (sgn * 0.05, -0.02), (sgn * 0.066, 0.04), (sgn * 0.048, 0.1),
                                                   (sgn * 0.004, 0.1)], rgb(190, 180, 150), 0.064, tip=rgb(140, 126, 100),
               veins=[(sgn * 0.05, 0.0), (sgn * 0.062, 0.04), (sgn * 0.045, 0.085), (sgn * 0.02, 0.098), (sgn * 0.035, 0.03)],
               edge=rgb(70, 58, 44))
        pts = [(sgn * 0.012, -0.11, 0.045)]
        for k_ in range(1, 7):
            pts.append((sgn * (0.012 + 0.022 * k_), -0.11 - 0.026 * k_ + 0.0015 * k_ * k_, 0.05 + 0.01 * math.sin(k_ * 0.6)))
        _antenna2(f"Antenna{sgn}", pts, 0.0013, rgb(60, 52, 44), beads=14)
        for k_ in range(6):  # (the pale bands along them)
            i = 1 + k_
            ball(f"Band{sgn}{k_}", 0.0019, pts[i], pale, sc=(1.0, 1.0, 1.0), segs=10)
        for j, (y, out) in enumerate(((-0.07, 0.07), (-0.045, 0.08))):
            _leg2(f"L{sgn}{j}", [(sgn * 0.02, y, 0.03), (sgn * 0.045, y - 0.01, 0.04), (sgn * out, y - 0.005 + j * 0.02, 0.015),
                                 (sgn * (out + 0.02), y + j * 0.04, 0.0)], 0.0036, black, spines=2)
        _tube(f"Thigh{sgn}", [(sgn * 0.022, -0.02, 0.03), (sgn * 0.05, 0.03, 0.05), (sgn * 0.06, 0.08, 0.06)], [0.008, 0.012, 0.006], black, ring=16)
        pat(cp.PARTS[-1][0], "chitin", f=600.0, w=0.006, z0=0.02, h=0.04, bands=[(0.026, 0.006, 0.62, 0.56, 0.44)])
        _leg2(f"Hind{sgn}", [(sgn * 0.06, 0.08, 0.06), (sgn * 0.062, 0.082, 0.06), (sgn * 0.07, 0.13, 0.02), (sgn * 0.075, 0.17, 0.0)],
              0.0035, black, spines=5)
        _tube(f"Cercus{sgn}", [(sgn * 0.006, 0.115, 0.03), (sgn * 0.02, 0.16, 0.035), (sgn * 0.03, 0.2, 0.03)], [0.0025, 0.0016, 0.0006],
              rgb(70, 60, 50), ring=8)
    _plant_finish("suzumushi")


def oomurasaki3():
    """The great purple emperor (oomurasaki, Japan's butterfly), wings open: dark brown with the shining violet near the
    body, rows of cream spots, the red spot by each hind wing's corner, veins running out to a scalloped edge, the furry
    body and the clubbed antennae."""
    rnd = _plant_start(346)
    brown, violet, cream, red = rgb(58, 40, 30), rgb(118, 82, 214), rgb(244, 236, 200), rgb(212, 62, 46)
    for sgn in (-1, 1):
        fore = [(sgn * 0.01, -0.03), (sgn * 0.08, -0.13), (sgn * 0.2, -0.17), (sgn * 0.27, -0.14), (sgn * 0.25, -0.06),
                (sgn * 0.2, -0.01), (sgn * 0.12, 0.0), (sgn * 0.01, -0.01)]
        _wing2(f"Fore{sgn}", (sgn * 0.01, -0.025), fore, brown, 0.055, tip=rgb(70, 52, 40), lift=0.01, edge=rgb(36, 26, 20),
               veins=[(sgn * 0.12, -0.14), (sgn * 0.2, -0.16), (sgn * 0.25, -0.12), (sgn * 0.25, -0.07), (sgn * 0.2, -0.02), (sgn * 0.12, -0.005)],
               spots=[(sgn * 0.08, -0.05, 0.045, violet), (sgn * 0.11, -0.07, 0.03, violet)] +
                     [(sgn * (0.15 + 0.028 * k_), -0.13 + 0.012 * k_, 0.011 - 0.001 * k_, cream) for k_ in range(4)] +
                     [(sgn * 0.21, -0.07, 0.01, cream), (sgn * 0.18, -0.045, 0.009, cream), (sgn * 0.15, -0.03, 0.008, cream)])
        hind = [(sgn * 0.01, -0.005), (sgn * 0.1, 0.01), (sgn * 0.19, 0.05), (sgn * 0.2, 0.1), (sgn * 0.15, 0.16), (sgn * 0.08, 0.17),
                (sgn * 0.03, 0.12), (sgn * 0.01, 0.03)]
        _wing2(f"Hind{sgn}", (sgn * 0.008, -0.005), hind, brown, 0.052, tip=rgb(76, 58, 44), lift=0.008, edge=rgb(36, 26, 20),
               veins=[(sgn * 0.12, 0.02), (sgn * 0.18, 0.06), (sgn * 0.19, 0.11), (sgn * 0.14, 0.155), (sgn * 0.08, 0.16), (sgn * 0.04, 0.12)],
               spots=[(sgn * 0.07, 0.05, 0.045, violet), (sgn * 0.11, 0.14, 0.012, red)] +
                     [(sgn * (0.12 + 0.02 * k_), 0.05 + 0.025 * k_, 0.009, cream) for k_ in range(3)])
        _antenna2(f"Antenna{sgn}", [(sgn * 0.005, -0.065, 0.06), (sgn * 0.03, -0.11, 0.07), (sgn * 0.05, -0.15, 0.075)], 0.0015,
                  rgb(30, 24, 20), club=(3, 2.4))
        for j, y in enumerate((-0.045, -0.03, -0.015)):
            _leg2(f"L{sgn}{j}", [(sgn * 0.006, y, 0.045), (sgn * 0.02, y, 0.04), (sgn * 0.035, y + (j - 1) * 0.012, 0.015),
                                 (sgn * 0.045, y + (j - 1) * 0.02, 0.0)], 0.0022, brown, spines=0, tarsi=3)
    pat(_segment("Thorax", -0.06, 0.0, [(0, 0.012), (0.5, 0.02), (1.0, 0.016)], 0.055, rgb(54, 44, 36), flat=0.9), "fibre")
    pat(_segment("Abdomen", -0.002, 0.09, [(0, 0.014), (0.4, 0.015), (1.0, 0.004)], 0.05, rgb(80, 66, 50), flat=0.9), "fibre")
    _segment("Head", -0.075, -0.056, [(0, 0.008), (0.5, 0.014), (1.0, 0.012)], 0.058, rgb(44, 36, 30), flat=0.9)
    for k_ in range(40):  # (the fur round the thorax)
        a = rnd.uniform(0, math.tau)
        y = rnd.uniform(-0.055, -0.005)
        p_ = Vector((math.cos(a) * 0.018, y, 0.055 + math.sin(a) * 0.016))
        rod(f"Fur{k_}", tuple(p_), tuple(p_ + Vector((math.cos(a) * 0.006, rnd.uniform(-0.002, 0.002), math.sin(a) * 0.005))), 0.0009,
            rgb(110, 92, 70))
    _plant_finish("oomurasaki")


ALL.update({"kabutomushi": kabutomushi3, "kuwagata": kuwagata3, "hotaru": hotaru3, "tamamushi": tamamushi3,
            "suzumushi": suzumushi3, "oomurasaki": oomurasaki3})


# --- polish-02 #35: the sea's own life (world models, real metres; exported with ICON_OUT into the world's folder) ----

SPECIES["aji"] = dict(L=0.3, H=0.07, W=0.036, deep=0.5, stalk=0.16, front=0.5, top=0.58, back=rgb(70, 110, 110), mid=rgb(170, 190, 184),
                      belly=rgb(238, 240, 236), fin=rgb(180, 176, 130), fin_tip=rgb(220, 200, 110), scale=180.0, gill=0.8,
                      mark=(*rgb(214, 196, 90), 0.6), dorsal=(0.3, 0.7, 0.04), anal=(0.12, 0.36, 0.03))


def _world(name, build):
    """A world model: built without the icons' extra subdivision (it would be far too heavy in the world)."""
    DENSIFY[0] = False
    try:
        build()
    finally:
        DENSIFY[0] = True


def sea_kelp_a():
    """Kelp: a holdfast of tangled roots on a stone, long swaying stipes rising, each with its gas bladders and wide
    wavy olive-brown blades, darker at the foot, golden toward the light."""
    rnd = _plant_start(351)
    pat(ball("Stone", 0.18, (0, 0, 0.05), rgb(96, 96, 90), sc=(1.3, 1.1, 0.5), bump=0.15), "speckle", f=60.0)
    for k_ in range(9):
        a = rnd.uniform(0, math.tau)
        _tube(f"Holdfast{k_}", [(0, 0, 0.12), (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.1), (math.cos(a) * 0.17, math.sin(a) * 0.15, 0.04)],
              [0.012, 0.009, 0.004], rgb(70, 52, 30), ring=8)
    for k_ in range(6):
        a = k_ / 6 * math.tau + rnd.uniform(-0.3, 0.3)
        h = rnd.uniform(0.9, 1.5)
        lean = rnd.uniform(0.1, 0.35)
        pts = [(0, 0, 0.12)]
        for j in range(1, 6):
            t = j / 5
            pts.append((math.cos(a) * lean * t + 0.06 * math.sin(t * 5 + k_), math.sin(a) * lean * t + 0.05 * math.cos(t * 4 + k_),
                        0.12 + h * t))
        stipe = _tube(f"Stipe{k_}", pts, [0.012, 0.01, 0.009, 0.008, 0.007, 0.005], rgb(96, 76, 36), ring=8, grad=rgb(50, 40, 22))
        for j in range(2, 6):  # (a bladder and a blade at each joint)
            p_ = Vector(pts[j])
            ball(f"Bladder{k_}{j}", 0.018, tuple(p_), rgb(150, 120, 56), sc=(1.0, 1.0, 1.3), segs=14)
            side = 1 if j % 2 else -1
            base = (p_.x, p_.y)
            out = [(p_.x + side * 0.05 * math.cos(a + 1.5), p_.y + side * 0.05 * math.sin(a + 1.5)),
                   (p_.x + side * 0.22 * math.cos(a + 1.2), p_.y + side * 0.22 * math.sin(a + 1.2)),
                   (p_.x + side * 0.45 * math.cos(a + 1.0), p_.y + side * 0.45 * math.sin(a + 1.0)),
                   (p_.x + side * 0.3 * math.cos(a + 0.7), p_.y + side * 0.3 * math.sin(a + 0.7)), base]
            w_ = _wing2(f"Blade{k_}{j}", base, out, rgb(126, 106, 44), p_.z - 0.02, tip=rgb(178, 152, 70), lift=0.25,
                        veins=[out[2]], levels=1)
            w_.rotation_euler = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 0)
    _plant_finish("sea_kelp_a")


def sea_eelgrass_a():
    """Eelgrass: a meadow clump of long thin ribbon blades from a runner in the sand, arching and twisting, deep green
    at the foot, paler and yellowing at the tips."""
    rnd = _plant_start(352)
    pat(ball("Sand", 0.22, (0, 0, 0.0), rgb(200, 186, 150), sc=(1.4, 1.2, 0.18), bump=0.2), "speckle", f=120.0, dark=rgb(150, 136, 104))
    for k_ in range(34):
        x, y = rnd.uniform(-0.2, 0.2), rnd.uniform(-0.16, 0.16)
        h = rnd.uniform(0.35, 0.8)
        a = rnd.uniform(0, math.tau)
        bend = rnd.uniform(0.08, 0.3)
        pts = [(x, y, 0.02)] + [(x + math.cos(a) * bend * (t ** 2), y + math.sin(a) * bend * (t ** 2), 0.02 + h * t - bend * 0.3 * t ** 3)
                                for t in (0.3, 0.6, 0.85, 1.0)]
        g = [rgb(46, 92, 50), rgb(64, 118, 60), rgb(82, 130, 62)][k_ % 3]
        _tube(f"Blade{k_}", pts, [0.006, 0.006, 0.0055, 0.004, 0.0015], g, ring=6, flat=0.18, grad=rgb(30, 60, 34))
        cp.PARTS[-1][0]["vgrad"] = [*g, *rgb(170, 176, 96), 0.02, 0.02 + h]
    _plant_finish("sea_eelgrass_a")


def wakame_rack_a():
    """A wakame drying rack on the shore: two weathered posts, a crossbar and its braces lashed with rope, long dark-green
    wakame fronds hanging from it in a row (each its own length, a ruffled edge), a flat basket below."""
    rnd = _plant_start(353)
    wood = rgb(140, 116, 86)
    for sx in (-1, 1):
        rod(f"Post{sx}", (sx * 1.0, 0, 0), (sx * 1.0, 0, 1.6), 0.045, wood, wood=True)
        rod(f"Brace{sx}", (sx * 1.0, -0.35, 0), (sx * 1.0, 0, 1.0), 0.025, wood, wood=True)
        for k_ in range(5):
            cyl(f"Lash{sx}{k_}", 0.05, 0.012, (sx * 1.0, 0, 1.45 + k_ * 0.014), rgb(196, 170, 110), verts=12)
    rod("Bar", (-1.1, 0, 1.52), (1.1, 0, 1.52), 0.035, wood, wood=True)
    for k_ in range(11):
        x = -0.9 + k_ * 0.18 + rnd.uniform(-0.03, 0.03)
        L = rnd.uniform(0.6, 1.1)
        pts = [(x, 0.0, 1.5)] + [(x + 0.03 * math.sin(t * 7 + k_), 0.04 * math.sin(t * 5 + k_), 1.5 - L * t) for t in (0.3, 0.6, 1.0)]
        g = [rgb(40, 66, 34), rgb(54, 80, 40), rgb(34, 56, 30)][k_ % 3]
        _tube(f"Wakame{k_}", pts, [0.035, 0.05, 0.045, 0.02], g, ring=12, flat=0.16)
        pat(cp.PARTS[-1][0], "wrinkle", f=60.0)
    pat(lath("Basket", [(0.0, 0.0), (0.4, 0.0), (0.46, 0.08), (0.0, 0.06)], (0.2, 0.3, 0.0), rgb(186, 156, 100), verts=40), "fibre", weave=True)
    _plant_finish("wakame_rack_a")


def sea_tai_a():
    _plant_start(354)
    fish2("tai", name="Tai")
    _plant_finish("sea_tai_a")


def sea_aji_a():
    _plant_start(355)
    fish2("aji", name="Aji")
    _plant_finish("sea_aji_a")


ALL.update({n: (lambda f=f: _world(n, f)) for n, f in (("sea_kelp_a", sea_kelp_a), ("sea_eelgrass_a", sea_eelgrass_a),
                                                       ("wakame_rack_a", wakame_rack_a), ("sea_tai_a", sea_tai_a), ("sea_aji_a", sea_aji_a))})


# --- polish-02 #36: the big trade ship, a sengoku-bune (kitamae-bune), at real size (about 24 m) ------------------------

def _hull(name, L, B, D, c, sheer=1.2, stern=1.6):
    """A wooden hull lofted from cross-sections along x (bow +x): a deep U amidships narrowing to a sharp bow and a
    broad flat transom stern, its gunwale rising toward both ends (the sheer), higher still at the stern."""
    bm = bmesh.new()
    rings = []
    N, R = 40, 16
    for i in range(N + 1):
        t = i / N                       # 0 stern .. 1 bow
        x = (t - 0.5) * L
        half = B / 2 * (math.sin(math.pi * min(1.0, 0.12 + t * 0.95)) ** 0.55) * (0.9 if t < 0.1 else 1.0)
        top = D * 0.5 + sheer * ((2 * t - 1) ** 2) + (stern * (1 - t / 0.25) if t < 0.25 else 0.0)
        keel = -D * 0.5 + D * 0.35 * (t ** 6)
        ring = []
        for j in range(R + 1):
            a = math.pi * j / R             # 0 port gunwale .. pi starboard gunwale, round the bottom
            yy = -math.cos(a) * half
            zz = top - (top - keel) * (math.sin(a) ** 0.7)
            ring.append(bm.verts.new((x, yy, zz)))
        rings.append(ring)
    for i in range(N):
        for j in range(R):
            bm.faces.new((rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(M())
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.12
    for f in me.polygons:
        f.use_smooth = True
    return P(o, c)


def ship_sengoku2():
    """A sengoku-bune: a long wooden hull of dark weathered planks with its painted wale, the raised stern house and its
    great rudder, the bow's stem post; one tall mast with the huge square sail of white cloth strips sewn edge to edge
    (their seams and the black bands), yards, halyards and stays; straw-wrapped cargo bales and barrels on deck."""
    rnd = _plant_start(361)
    L, B, D = 22.0, 6.4, 3.0
    hull = _hull("Hull", L, B, D, rgb(110, 82, 56))
    pat(hull, "grain", axis="x")
    for k_ in range(7):  # (the planks' seams along the side)
        z = -0.9 + k_ * 0.36
        for sgn in (-1, 1):
            _tube(f"Plank{sgn}{k_}", [(-9.5, sgn * (B / 2 - 0.25 - 0.06 * abs(k_ - 3)), z + 0.6), (0, sgn * (B / 2 + 0.02), z + 0.1),
                                      (9.0, sgn * (B / 2 - 0.9 - 0.1 * k_), z + 0.7)], [0.03, 0.03, 0.03], rgb(70, 52, 36), ring=6, cap=False)
    for sgn in (-1, 1):  # (the wale: a broad band near the gunwale, black lacquered)
        _tube(f"Wale{sgn}", [(-10.5, sgn * (B / 2 - 0.4), 2.2), (-4, sgn * (B / 2 + 0.06), 1.55), (4, sgn * (B / 2 + 0.06), 1.55),
                             (10.6, sgn * 0.6, 2.4)], [0.16, 0.16, 0.16, 0.12], rgb(36, 30, 26), ring=8)
    pat(box("Deck", (17.0, B - 0.9, 0.12), (0.3, 0, 1.45), rgb(170, 140, 100), bevel=0.02), "grain", axis="x")
    _tube("Stem", [(10.6, 0, -0.6), (11.3, 0, 1.2), (11.6, 0, 3.0)], [0.22, 0.2, 0.16], rgb(96, 70, 46), ring=10)
    pat(box("SternHouse", (4.2, B - 1.2, 2.0), (-8.6, 0, 3.0), rgb(140, 104, 70), bevel=0.06), "grain", axis="y")
    pat(box("SternRoof", (4.8, B - 0.6, 0.18), (-8.6, 0, 4.1), rgb(60, 50, 44), bevel=0.05), "grain", axis="y")
    for k_ in range(5):  # (the house's shoji windows)
        box(f"Window{k_}", (0.05, 0.6, 0.7), (-6.48, -1.8 + k_ * 0.9, 3.0), rgb(238, 228, 200), bevel=0.01)
    pat(blade("Rudder", [(0.0, 0.0), (-1.2, -0.2), (-1.8, -2.4), (-0.6, -3.0), (0.1, -1.0)], 0.18, rgb(90, 66, 44),
              loc=(-11.0, 0, 1.4), kind="grain"), "grain", axis="z")
    _tube("Tiller", [(-10.6, 0, 2.2), (-8.0, 0, 2.9)], [0.08, 0.06], rgb(110, 82, 56), ring=8)
    # the mast, the yards, the sail
    _tube("Mast", [(1.0, 0, 1.4), (1.0, 0, 10.0), (1.0, 0, 18.5)], [0.32, 0.27, 0.18], rgb(150, 118, 80), ring=14)
    pat(cp.PARTS[-1][0], "grain", axis="z")
    _tube("YardTop", [(1.5, -7.2, 17.2), (1.5, 0, 17.6), (1.5, 7.2, 17.2)], [0.14, 0.18, 0.14], rgb(140, 108, 74), ring=10)
    _tube("YardFoot", [(1.6, -6.8, 5.2), (1.6, 0, 5.1), (1.6, 6.8, 5.2)], [0.1, 0.12, 0.1], rgb(140, 108, 74), ring=10)
    strips = 14
    for k_ in range(strips):  # (the sail: cloth strips sewn edge to edge, billowing forward, a black band on some)
        y0 = -6.8 + k_ * (13.6 / strips)
        y1 = y0 + 13.6 / strips
        pts = []
        for r_ in range(9):
            z = 17.0 - r_ * (11.8 / 8)
            belly = 1.1 * math.sin(math.pi * r_ / 8) * math.cos(math.pi * ((y0 + y1) / 2) / 15.0)
            pts.append((1.7 + belly, (y0 + y1) / 2, z))
        cloth = rgb(244, 238, 222) if k_ not in (3, 10) else rgb(40, 36, 34)
        _tube(f"Sail{k_}", pts, [(y1 - y0) / 2] * 9, cloth, ring=4, flat=0.04, cap=False, smooth=3)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
        _tube(f"Seam{k_}", [(p_[0] + 0.03, y0, p_[2]) for p_ in pts], [0.025] * 9, rgb(170, 160, 140), ring=5, cap=False, smooth=3)
    for sgn in (-1, 1):  # (the rigging: stays fore and aft, shrouds to the sides, the halyard)
        _tube(f"Shroud{sgn}", [(1.0, 0, 16.5), (1.0, sgn * (B / 2 - 0.2), 1.6)], [0.03, 0.03], rgb(120, 100, 70), ring=5, smooth=1)
        _tube(f"Brace{sgn}", [(1.5, sgn * 7.0, 17.0), (-7.0, sgn * 2.5, 4.2)], [0.025, 0.025], rgb(120, 100, 70), ring=5, smooth=1)
    _tube("Forestay", [(1.0, 0, 18.0), (11.4, 0, 2.9)], [0.035, 0.035], rgb(120, 100, 70), ring=5, smooth=1)
    _tube("Backstay", [(1.0, 0, 16.0), (-6.5, 0, 4.2)], [0.03, 0.03], rgb(120, 100, 70), ring=5, smooth=1)
    for k_ in range(10):  # (the cargo: straw-wrapped rice bales and barrels on the deck)
        x = -4.5 + (k_ % 5) * 1.8
        y = -1.2 if k_ < 5 else 1.2
        if k_ % 3 == 2:
            pat(lath(f"Barrel{k_}", [(0.0, 0.0), (0.42, 0.0), (0.48, 0.45), (0.42, 0.9), (0.0, 0.9)], (x, y, 1.5), rgb(150, 110, 70)),
                "grain", axis="z")
        else:
            bale = _tube(f"Bale{k_}", [(x - 0.6, y, 1.95), (x, y, 1.95), (x + 0.6, y, 1.95)], [0.4, 0.46, 0.4], rgb(206, 180, 120), ring=16)
            pat(bale, "fibre", weave=True)
            for b_ in range(3):
                _tube(f"BaleRope{k_}{b_}", [(x - 0.4 + b_ * 0.4, y - 0.47, 1.95), (x - 0.4 + b_ * 0.4, y, 2.43), (x - 0.4 + b_ * 0.4, y + 0.47, 1.95)],
                      [0.03, 0.03, 0.03], rgb(140, 110, 70), ring=5, cap=False)
    _plant_finish("ship_sengoku_b")


ALL.update({"ship_sengoku_b": lambda: _world("ship_sengoku_b", ship_sengoku2)})

def ship_gozabune():
    """Polish-04 #27 (the owner: "a luxury ship always sits in the sea, about 4× bigger than the current ship: a big
    beautiful landmark"): a lord's pleasure ship (gozabune), about 40 m: a long black-lacquered hull with a vermilion
    wale and gold trim along its sheer, rows of oars, a high carved stem with a gold finial; amidships a two-storey
    pavilion (yagura): vermilion posts, white shoji walls with dark lattice, a railed upper gallery, curved roofs of
    dark copper tiles with gold ridge ends; red paper lanterns along every eave; tall banners at the stern; one mast
    forward with a white sail of sewn strips and a vermilion crest; the great rudder."""
    rnd = _plant_start(427)
    L, B, D = 40.0, 9.6, 3.8
    lacquer, vermilion, gold = rgb(34, 30, 30), rgb(176, 50, 36), rgb(214, 170, 74)
    roof_tile = rgb(86, 94, 100)  # (dark copper tiles weathered grey-green: light enough to read their rows)
    hull = _hull("Hull", L, B, D, lacquer, sheer=1.6, stern=2.2)
    pat(hull, "grain", axis="x")
    for k_ in range(9):  # (the planks' seams along the side)
        z = -1.2 + k_ * 0.36
        for sgn in (-1, 1):
            _tube(f"Plank{sgn}{k_}", [(-17.5, sgn * (B / 2 - 0.35 - 0.06 * abs(k_ - 4)), z + 0.7), (0, sgn * (B / 2 + 0.02), z + 0.1),
                                      (16.5, sgn * (B / 2 - 1.3 - 0.12 * k_), z + 0.9)], [0.035] * 3, rgb(22, 20, 20), ring=6, cap=False)
    for sgn in (-1, 1):  # (the vermilion wale and the gold trim above it, following the sheer)
        _tube(f"Wale{sgn}", [(-19.5, sgn * (B / 2 - 0.6), 3.6), (-8, sgn * (B / 2 + 0.08), 2.2), (8, sgn * (B / 2 + 0.08), 2.2),
                             (19.6, sgn * 0.8, 3.4)], [0.26] * 4, vermilion, ring=8)
        _tube(f"GoldTrim{sgn}", [(-19.6, sgn * (B / 2 - 0.55), 4.0), (-8, sgn * (B / 2 + 0.12), 2.62), (8, sgn * (B / 2 + 0.12), 2.62),
                                 (19.8, sgn * 0.85, 3.85)], [0.07] * 4, gold, ring=6)
        for i in range(22):  # (the oars, a long row each side, blades in the water)
            x = -13.0 + i * 1.25
            a = (x, sgn * (B / 2 + 0.1), 2.3)
            b = (x - 0.9, sgn * (B / 2 + 4.2), -0.4)
            _tube(f"Oar{sgn}_{i}", [a, b], [0.05, 0.05], rgb(120, 92, 62), ring=5, cap=False, smooth=1)
            pat(box(f"OarBlade{sgn}_{i}", (0.5, 0.08, 0.9), (b[0] - 0.05, b[1], b[2] - 0.2), rgb(110, 84, 56), bevel=0.02,
                    rot=(sgn * 0.62, 0, 0)), "grain", axis="z")
    def half(t):  # (the hull's half width at t: 0 stern .. 1 bow, as _hull lofts it)
        return B / 2 * (math.sin(math.pi * min(1.0, 0.12 + t * 0.95)) ** 0.55) * (0.9 if t < 0.1 else 1.0)

    seg = 1.6
    n_seg = int(L * 0.82 / seg)
    for i in range(n_seg):  # (the deck in short pieces, each as wide as the hull is there: nothing sticks out)
        x = -L * 0.41 + (i + 0.5) * seg
        t = x / L + 0.5
        wd = 2 * half(t) - 0.7
        if wd < 0.8:
            continue
        pat(box(f"Deck{i}", (seg + 0.02, wd, 0.14), (x, 0, 2.05), rgb(168, 136, 98), bevel=0.01), "grain", axis="x")
        for k_ in range(int(wd / 0.72)):
            box(f"DeckSeam{i}_{k_}", (seg, 0.025, 0.02), (x, -wd / 2 + 0.36 + k_ * 0.72, 2.13), rgb(110, 88, 62), bevel=0)
    # the stem: a high carved post sweeping up, a gold finial; the stern: the great rudder
    _tube("Stem", [(19.4, 0, -0.8), (20.4, 0, 1.6), (20.9, 0, 4.4), (20.7, 0, 6.0)], [0.34, 0.3, 0.24, 0.18], lacquer, ring=12)
    ball("StemFinial", 0.42, (20.7, 0, 6.35), gold, sc=(1.0, 1.0, 1.4))
    _tube("StemCurl", [(20.7, 0, 6.0), (21.3, 0, 6.3), (21.4, 0, 5.8), (21.1, 0, 5.6)], [0.12, 0.1, 0.08, 0.06], gold, ring=8)
    pat(blade("Rudder", [(0.0, 0.0), (-1.8, -0.3), (-2.6, -3.4), (-0.9, -4.2), (0.15, -1.4)], 0.26, rgb(60, 46, 36),
              loc=(-19.6, 0, 2.2), kind="grain"), "grain", axis="z")
    _tube("Tiller", [(-19.2, 0, 3.4), (-15.8, 0, 4.4)], [0.1, 0.08], rgb(110, 82, 56), ring=8)
    # the pavilion (yagura): two storeys amidships-aft
    px, pw, pd = -3.0, 16.0, 7.0
    z0 = 2.12
    h1 = 2.9
    pat(box("Floor1", (pw, pd, 0.2), (px, 0, z0 + 0.1), rgb(120, 92, 66), bevel=0.03), "grain", axis="x")
    for i in range(9):  # (vermilion posts along each long side, and the ends)
        x = px - pw / 2 + 0.2 + i * (pw - 0.4) / 8
        for sgn in (-1, 1):
            pat(box(f"Post1_{sgn}_{i}", (0.24, 0.24, h1), (x, sgn * (pd / 2 - 0.12), z0 + 0.2 + h1 / 2), vermilion, bevel=0.03), "glaze")
    for i in range(8):  # (white shoji walls between them, their dark lattice)
        x0 = px - pw / 2 + 0.2 + i * (pw - 0.4) / 8
        x1 = x0 + (pw - 0.4) / 8
        for sgn in (-1, 1):
            box(f"Shoji1_{sgn}_{i}", (x1 - x0 - 0.26, 0.05, h1 - 0.9), ((x0 + x1) / 2, sgn * (pd / 2 - 0.16), z0 + 0.2 + h1 / 2 + 0.15),
                rgb(244, 236, 212), bevel=0.005)
            for g in range(4):
                box(f"Lattice1_{sgn}_{i}_{g}", (0.03, 0.06, h1 - 0.9), (x0 + 0.13 + (g + 1) * (x1 - x0 - 0.26) / 5, sgn * (pd / 2 - 0.13),
                    z0 + 0.2 + h1 / 2 + 0.15), rgb(60, 44, 34), bevel=0)
            box(f"Rail1_{sgn}_{i}", (x1 - x0 - 0.26, 0.08, 0.08), ((x0 + x1) / 2, sgn * (pd / 2 - 0.13), z0 + 0.2 + h1 / 2 + 0.15 + (h1 - 0.9) / 2),
                rgb(60, 44, 34), bevel=0)
            box(f"Kick1_{sgn}_{i}", (x1 - x0 - 0.26, 0.06, 0.5), ((x0 + x1) / 2, sgn * (pd / 2 - 0.14), z0 + 0.48), lacquer, bevel=0.01)
    for sgn in (-1, 1):  # (the ends: wood panels with a gold crest disk)
        pat(box(f"End1_{sgn}", (0.08, pd - 0.3, h1 - 0.2), (px + sgn * (pw / 2 - 0.1), 0, z0 + 0.2 + h1 / 2), rgb(130, 96, 66), bevel=0.01),
            "grain", axis="y")
        cyl(f"Crest1_{sgn}", 0.55, 0.06, (px + sgn * (pw / 2 - 0.04), 0, z0 + 1.9), gold, verts=32, rot=(0, math.pi / 2, 0))
    _roof(rnd, "Roof1", px, 0.0, pw + 1.2, pd + 1.4, z0 + h1 + 0.25, 1.3, roof_tile, gold)
    z1 = z0 + h1 + 1.1
    pw2, pd2, h2 = 9.0, 5.2, 2.3
    pat(box("Floor2", (pw2 + 1.6, pd2 + 1.4, 0.18), (px, 0, z1), rgb(120, 92, 66), bevel=0.03), "grain", axis="x")
    for i in range(6):
        x = px - pw2 / 2 + i * pw2 / 5
        for sgn in (-1, 1):
            pat(box(f"Post2_{sgn}_{i}", (0.2, 0.2, h2), (x, sgn * pd2 / 2, z1 + h2 / 2), vermilion, bevel=0.03), "glaze")
            box(f"Baluster2_{sgn}_{i}", (0.1, 0.1, 0.7), (x, sgn * (pd2 / 2 + 0.6), z1 + 0.4), vermilion, bevel=0.01)
    for sgn in (-1, 1):  # (the gallery's railing round the upper floor)
        _tube(f"Gallery{sgn}", [(px - pw2 / 2 - 0.7, sgn * (pd2 / 2 + 0.6), z1 + 0.78), (px + pw2 / 2 + 0.7, sgn * (pd2 / 2 + 0.6), z1 + 0.78)],
              [0.06, 0.06], vermilion, ring=6, smooth=1)
        for i in range(5):
            x0 = px - pw2 / 2 + i * pw2 / 5
            box(f"Shoji2_{sgn}_{i}", (pw2 / 5 - 0.24, 0.05, h2 - 0.5), (x0 + pw2 / 10, sgn * (pd2 / 2 - 0.02), z1 + h2 / 2 + 0.1),
                rgb(246, 238, 216), bevel=0.005)
            box(f"Blind2_{sgn}_{i}", (pw2 / 5 - 0.24, 0.06, 0.55), (x0 + pw2 / 10, sgn * (pd2 / 2 + 0.02), z1 + h2 - 0.4),
                rgb(178, 150, 96), bevel=0.01)
    _roof(rnd, "Roof2", px, 0.0, pw2 + 1.6, pd2 + 1.8, z1 + h2 + 0.1, 1.5, roof_tile, gold)
    # red paper lanterns along every eave
    for (zz, ww, dd, n) in ((z0 + h1 + 0.05, pw + 1.6, pd + 1.8, 9), (z1 + h2 - 0.1, pw2 + 1.8, pd2 + 2.0, 5)):
        for i in range(n):
            x = px - ww / 2 + 0.4 + i * (ww - 0.8) / (n - 1)
            for sgn in (-1, 1):
                _tube(f"LanternCord{zz:.0f}{sgn}{i}", [(x, sgn * dd / 2, zz), (x, sgn * dd / 2, zz - 0.35)], [0.012, 0.012],
                      rgb(40, 32, 28), ring=4, cap=False, smooth=1)
                pat(lath(f"Lantern{zz:.0f}{sgn}{i}", [(0.0, -0.36), (0.16, -0.33), (0.22, -0.18), (0.22, 0.02), (0.16, 0.14), (0.0, 0.17)],
                         (x, sgn * dd / 2, zz - 0.72), rgb(210, 56, 40), verts=16), "fibre")
                box(f"LanternCap{zz:.0f}{sgn}{i}", (0.2, 0.2, 0.05), (x, sgn * dd / 2, zz - 0.53), rgb(30, 26, 24), bevel=0.01)
    # banners at the stern and a pennant at the bow
    for j, (x, y) in enumerate(((-15.5, -3.0), (-15.5, 3.0), (-13.8, -3.4), (-13.8, 3.4))):
        _tube(f"BannerPole{j}", [(x, y, 2.1), (x, y, 11.5)], [0.07, 0.05], rgb(60, 46, 36), ring=6, smooth=1)
        cloth = (vermilion, rgb(240, 232, 214), rgb(52, 64, 110), rgb(240, 232, 214))[j]
        pts = [(x + 0.06 + 0.12 * math.sin(r_ * 0.9 + j), y, 11.2 - r_ * 0.9) for r_ in range(8)]
        _tube(f"Banner{j}", pts, [0.45] * 8, cloth, ring=4, flat=0.05, cap=False, smooth=3)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
    # the mast forward, its yards and sail: white strips with a vermilion crest
    mx = 10.5
    _tube("Mast", [(mx, 0, 2.0), (mx, 0, 12.0), (mx, 0, 21.0)], [0.4, 0.34, 0.22], rgb(150, 118, 80), ring=14)
    pat(cp.PARTS[-1][0], "grain", axis="z")
    _tube("YardTop", [(mx + 0.5, -8.0, 19.6), (mx + 0.5, 0, 20.0), (mx + 0.5, 8.0, 19.6)], [0.16, 0.2, 0.16], rgb(140, 108, 74), ring=10)
    _tube("YardFoot", [(mx + 0.6, -7.6, 7.2), (mx + 0.6, 0, 7.1), (mx + 0.6, 7.6, 7.2)], [0.12, 0.14, 0.12], rgb(140, 108, 74), ring=10)
    strips = 14
    for k_ in range(strips):
        y0 = -7.6 + k_ * (15.2 / strips)
        y1 = y0 + 15.2 / strips
        pts = []
        for r_ in range(9):
            z = 19.4 - r_ * (12.0 / 8)
            belly = 1.2 * math.sin(math.pi * r_ / 8) * math.cos(math.pi * ((y0 + y1) / 2) / 17.0)
            pts.append((mx + 0.7 + belly, (y0 + y1) / 2, z))
        _tube(f"Sail{k_}", pts, [(y1 - y0) / 2] * 9, rgb(246, 240, 226), ring=4, flat=0.04, cap=False, smooth=3)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
        _tube(f"SailSeam{k_}", [(p_[0] + 0.03, y0, p_[2]) for p_ in pts], [0.025] * 9, rgb(176, 166, 146), ring=5, cap=False, smooth=3)
    cyl("SailCrest", 2.6, 0.08, (mx + 2.05, 0, 13.4), vermilion, verts=48, rot=(0, math.pi / 2, 0))
    cyl("SailCrestRing", 2.0, 0.09, (mx + 2.1, 0, 13.4), rgb(246, 240, 226), verts=48, rot=(0, math.pi / 2, 0))
    cyl("SailCrestCore", 1.2, 0.1, (mx + 2.15, 0, 13.4), vermilion, verts=40, rot=(0, math.pi / 2, 0))
    for sgn in (-1, 1):
        _tube(f"Shroud{sgn}", [(mx, 0, 19.0), (mx, sgn * (B / 2 - 0.3), 2.3)], [0.035, 0.035], rgb(120, 100, 70), ring=5, smooth=1)
        _tube(f"Brace{sgn}", [(mx + 0.5, sgn * 7.8, 19.4), (2.0, sgn * 3.6, 7.0)], [0.03, 0.03], rgb(120, 100, 70), ring=5, smooth=1)
    _tube("Forestay", [(mx, 0, 20.5), (20.6, 0, 5.6)], [0.04, 0.04], rgb(120, 100, 70), ring=5, smooth=1)
    # a few things on deck: a drum, a tea set's low table under a parasol, coils of rope
    lath("Drum", [(0.0, 0.0), (0.55, 0.0), (0.62, 0.35), (0.55, 0.7), (0.0, 0.7)], (13.5, 1.8, 2.12), rgb(150, 60, 40))
    for sgn in (-1, 1):  # (coils of rope by the bow)
        for c_ in range(3):
            r_ = 0.5 - c_ * 0.1
            _tube(f"Coil{sgn}{c_}", [(15.5 + r_ * math.cos(a_ / 12 * math.tau), sgn * 2.4 + r_ * math.sin(a_ / 12 * math.tau), 2.2 + c_ * 0.07)
                                     for a_ in range(13)], [0.05] * 13, rgb(170, 140, 96), ring=5, cap=False, smooth=2)
    _plant_finish("ship_gozabune_a")


def _roof(rnd, name, cx, cy, w, d, z, rise, tile, gold):
    """A curved hip roof of dark copper tiles: two long slopes whose eaves lift at the corners, tile ridges down each
    slope, a ridge beam with gold end ornaments (shachi-like knobs)."""
    for sgn in (-1, 1):
        pts = []
        for r_ in range(7):
            t = r_ / 6
            pts.append((cx, cy + sgn * (d / 2) * (1 - t), z + rise * (t ** 0.7)))
        _tube(f"{name}Slope{sgn}", pts, [w / 2] * 7, tile, ring=4, flat=0.06, cap=True, smooth=3)
        pat(cp.PARTS[-1][0], "grain", axis="y")
        for i in range(int(w / 0.6)):  # (the tile rows)
            x = cx - w / 2 + 0.3 + i * 0.6
            lift = 0.22 * (abs(x - cx) / (w / 2)) ** 3
            _tube(f"{name}Tiles{sgn}{i}", [(x, cy + sgn * (d / 2 + 0.05), z + lift + 0.06), (x, cy + sgn * d * 0.25, z + rise * 0.62 + 0.08),
                                            (x, cy, z + rise + 0.1)], [0.1, 0.1, 0.1], rgb(58, 64, 70), ring=6, cap=False, smooth=2)
        _tube(f"{name}Eave{sgn}", [(cx - w / 2 - 0.3, cy + sgn * (d / 2 + 0.1), z + 0.3), (cx, cy + sgn * (d / 2 + 0.1), z),
                                    (cx + w / 2 + 0.3, cy + sgn * (d / 2 + 0.1), z + 0.3)], [0.08] * 3, gold, ring=6)
    _tube(f"{name}Ridge", [(cx - w / 2 + 0.6, cy, z + rise + 0.08), (cx + w / 2 - 0.6, cy, z + rise + 0.08)], [0.22, 0.22], tile, ring=8, smooth=1)
    for sgn in (-1, 1):
        ball(f"{name}Shachi{sgn}", 0.32, (cx + sgn * (w / 2 - 0.5), cy, z + rise + 0.45), gold, sc=(0.7, 0.7, 1.3))
        for sy in (-1, 1):  # (the hips: the slopes' end edges)
            _tube(f"{name}Hip{sgn}{sy}", [(cx + sgn * (w / 2 - 0.6), cy, z + rise + 0.05), (cx + sgn * (w / 2 + 0.3), cy + sy * (d / 2 + 0.1), z + 0.3)],
                  [0.12, 0.1], tile, ring=6, smooth=1)


ALL.update({"ship_gozabune_a": lambda: _world("ship_gozabune_a", ship_gozabune)})


# --- polish-02 #34: goods from other lands -----------------------------------------------------------------------------

def porcelain2():
    """Chinese blue-and-white porcelain: a round-shouldered jar with its lid, a glossy white glaze with cobalt painting
    (bands at the neck and foot, scrolling leaves and flowers round the belly), a ring foot, and a small cup beside it."""
    rnd = _plant_start(371)
    white, blue = rgb(238, 242, 246), rgb(40, 70, 150)
    prof = [(0.0, 0.0), (0.07, 0.0), (0.08, 0.02), (0.13, 0.09), (0.15, 0.17), (0.12, 0.25), (0.07, 0.29), (0.065, 0.32), (0.0, 0.32)]
    jar = lath("Jar", prof, (0.03, 0.0, 0.0), white, verts=64)
    pat(jar, "glaze", rim=0.31, rimc=(0.86, 0.9, 0.96))
    for k_, (z, r_) in enumerate(((0.03, 0.082), (0.06, 0.1), (0.27, 0.085), (0.3, 0.07))):  # (the painted bands)
        bpy.ops.mesh.primitive_torus_add(major_radius=r_ + 0.003, minor_radius=0.004, major_segments=64, minor_segments=6,
                                         location=(0.03, 0, z))
        t = bpy.context.active_object
        t.name = f"Band{k_}"
        t.data.materials.append(M())
        P(t, blue)
    def on_belly(a, z):  # (a point just on the jar's surface at angle a, height z)
        r_ = 0.0
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1 and z1 > z0:
                r_ = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return Vector((0.03 + math.cos(a) * (r_ + 0.002), math.sin(a) * (r_ + 0.002), z))
    vine = [on_belly(k_ / 48 * math.tau, 0.165 + 0.035 * math.sin(k_ / 48 * math.tau * 4)) for k_ in range(49)]
    _tube("Vine", vine, [0.0035] * len(vine), blue, ring=6, cap=False, smooth=2)  # (a scrolling vine all round)
    for k_ in range(24):  # (flowers on its crests and leaves in its troughs, painted on the glaze)
        a = k_ / 24 * math.tau
        z = 0.165 + 0.035 * math.sin(a * 4)
        p_ = on_belly(a, z)
        nrm = Vector((math.cos(a), math.sin(a), 0.0))
        if k_ % 3 == 0:
            for pt in range(6):
                b = pt / 6 * math.tau
                q = p_ + Vector((-math.sin(a), math.cos(a), 0.0)) * math.cos(b) * 0.016 + Vector((0, 0, 1)) * math.sin(b) * 0.016
                cyl(f"Petal{k_}{pt}", 0.009, 0.0015, tuple(q + nrm * 0.001), blue, verts=12, rot=(math.pi / 2, 0, a + math.pi / 2))
            cyl(f"Heart{k_}", 0.006, 0.0016, tuple(p_ + nrm * 0.002), rgb(20, 40, 110), verts=12, rot=(math.pi / 2, 0, a + math.pi / 2))
        else:
            for sgn in (-1, 1):
                q = on_belly(a + sgn * 0.08, z + sgn * 0.02)
                _tube(f"Leaf{k_}{sgn}", [p_, p_.lerp(q, 0.5) + Vector((0, 0, 0.006)), q], [0.002, 0.006, 0.001], blue, ring=6, flat=0.4)
    lid = lath("Lid", [(0.0, 0.0), (0.07, 0.0), (0.075, 0.01), (0.04, 0.03), (0.015, 0.035), (0.016, 0.05), (0.0, 0.055)], (0.03, 0, 0.32),
               white, verts=48)
    pat(lid, "glaze")
    cup = lath("Cup", [(0.0, 0.0), (0.03, 0.0), (0.032, 0.008), (0.06, 0.05), (0.055, 0.05), (0.028, 0.012), (0.0, 0.012)], (-0.16, 0.08, 0.0),
               white, verts=48)
    pat(cup, "glaze", rim=0.048)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.058, minor_radius=0.0025, major_segments=48, minor_segments=6, location=(-0.16, 0.08, 0.044))
    t = bpy.context.active_object
    t.name = "CupBand"
    t.data.materials.append(M())
    P(t, blue)
    _plant_finish("porcelain")


def silk2():
    """A bolt of silk: a long length of crimson cloth folded in soft layers over a roll, a sheen along each fold and a
    woven gold pattern, tied with a braided cord and its tassel."""
    rnd = _plant_start(372)
    crimson, gold = rgb(176, 40, 56), rgb(220, 176, 80)
    roll = _tube("Roll", [(-0.16, 0, 0.07), (0, 0, 0.07), (0.16, 0, 0.07)], [0.07, 0.072, 0.07], crimson, ring=40)
    pat(roll, "fibre", weave=True)
    for k_ in range(4):  # (the folds draped over it, each a little shorter and higher)
        z = 0.13 + k_ * 0.022
        _tube(f"Fold{k_}", [(-0.2 + k_ * 0.02, -0.02 * k_, z), (0, 0.01, z + 0.012), (0.2 - k_ * 0.02, -0.01 * k_, z)],
              [0.03 - k_ * 0.003, 0.034 - k_ * 0.003, 0.03 - k_ * 0.003], tuple(Vector(crimson) * (1.0 + 0.06 * k_)), ring=24, flat=0.35)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
    for sgn in (-1, 1):
        _tube(f"Cord{sgn}", [(sgn * 0.09, 0.0, -0.005), (sgn * 0.09, -0.08, 0.07), (sgn * 0.09, 0.0, 0.2), (sgn * 0.09, 0.08, 0.07),
                             (sgn * 0.09, 0.0, -0.005)], [0.006] * 5, gold, ring=8, cap=False)
    _tube("TasselCord", [(0.09, -0.07, 0.11), (0.12, -0.12, 0.06)], [0.004, 0.004], gold, ring=6)
    for k_ in range(10):
        a = k_ / 10 * math.tau
        rod(f"Tassel{k_}", (0.12, -0.12, 0.06), (0.12 + math.cos(a) * 0.012, -0.12 + math.sin(a) * 0.012, 0.0), 0.0018, gold)
    _plant_finish("silk")


def glassware2():
    """Dutch glassware (vidro): a tall clear-blue decanter with its stopper and a goblet with a twisted stem beside it,
    pale where the glass is thin, deeper where it is thick, with white highlights and a cut-glass band."""
    rnd = _plant_start(373)
    glass, deep = rgb(176, 214, 226), rgb(90, 150, 176)
    dec = lath("Decanter", [(0.0, 0.0), (0.08, 0.0), (0.095, 0.02), (0.1, 0.08), (0.075, 0.15), (0.025, 0.2), (0.022, 0.27), (0.03, 0.28),
                            (0.0, 0.28)], (0.05, 0.0, 0.0), glass, verts=64)
    dec["vgrad"] = [*deep, *glass, 0.0, 0.16]
    pat(dec, "glaze")
    for k_ in range(14):  # (the cut band: facets round the shoulder)
        a = k_ / 14 * math.tau
        box(f"Facet{k_}", (0.012, 0.004, 0.03), (0.05 + math.cos(a) * 0.098, math.sin(a) * 0.098, 0.06), rgb(220, 240, 246),
            bevel=0.002, rot=(0, 0, a + math.pi / 2))
    pat(ball("Stopper", 0.026, (0.05, 0, 0.3), glass, sc=(1, 1, 1.2)), "glaze")
    gob = lath("Goblet", [(0.0, 0.0), (0.045, 0.0), (0.04, 0.006), (0.006, 0.012), (0.006, 0.09), (0.03, 0.11), (0.055, 0.17),
                          (0.05, 0.17), (0.025, 0.115), (0.0, 0.105)], (-0.12, 0.06, 0.0), glass, verts=56)
    gob["vgrad"] = [*deep, *glass, 0.0, 0.17]
    pat(gob, "glaze")
    for k_ in range(8):  # (the twisted stem: a spiral thread inside)
        a = k_ * 1.2
        rod(f"Twist{k_}", (-0.12 + math.cos(a) * 0.004, 0.06 + math.sin(a) * 0.004, 0.015 + k_ * 0.009),
            (-0.12 + math.cos(a + 1.2) * 0.004, 0.06 + math.sin(a + 1.2) * 0.004, 0.024 + k_ * 0.009), 0.0015, rgb(240, 248, 250))
    for k_, (x, y, z, l_) in enumerate(((0.0, -0.09, 0.08, 0.06), (0.035, -0.095, 0.12, 0.04), (-0.17, 0.02, 0.14, 0.03))):
        rod(f"Glint{k_}", (x, y, z), (x, y, z + l_), 0.003, rgb(252, 254, 255))
    _plant_finish("glassware")


def kokuto2():
    """Ryukyu brown sugar (kokutō): rough dark-brown lumps, each its own shape, crystalline and glossy where broken,
    heaped on a dried banana leaf with its ribs."""
    rnd = _plant_start(374)
    leaf = _wing2("Leaf", (-0.2, 0.0), [(-0.2, 0.0), (-0.1, -0.12), (0.08, -0.14), (0.22, -0.04), (0.22, 0.04), (0.08, 0.13),
                                        (-0.1, 0.12), (-0.2, 0.0)], rgb(170, 150, 96), 0.002, tip=rgb(130, 110, 66),
                  veins=[(x, y) for x, y in ((-0.1, -0.12), (0.0, -0.14), (0.1, -0.12), (0.2, -0.04), (0.2, 0.04), (0.1, 0.12),
                                             (0.0, 0.13), (-0.1, 0.12))], pattern="fibre", levels=2)
    for k_ in range(14):
        x, y = rnd.uniform(-0.12, 0.12), rnd.uniform(-0.08, 0.08)
        r_ = rnd.uniform(0.022, 0.04)
        z = 0.012 + r_ * 0.7 + (0.035 if abs(x) < 0.05 and abs(y) < 0.04 else 0.0)
        lump = ball(f"Lump{k_}", r_, (x, y, z), rgb(78 + rnd.randint(-10, 10), 48 + rnd.randint(-6, 6), 26), sc=(rnd.uniform(0.8, 1.3),
                    rnd.uniform(0.8, 1.2), rnd.uniform(0.6, 0.9)), bump=0.35, seed=k_)
        pat(lump, "pores", f=300.0)
        for g_ in range(3):  # (crystals glinting where it broke)
            a = rnd.uniform(0, math.tau)
            ball(f"Crystal{k_}{g_}", 0.0035, (x + math.cos(a) * r_ * 0.8, y + math.sin(a) * r_ * 0.8, z + r_ * 0.4), rgb(150, 96, 52), segs=6)
    _plant_finish("kokuto")


ALL.update({"porcelain": porcelain2, "silk": silk2, "glassware": glassware2, "kokuto": kokuto2})


# --- polish-02 #32: the fisherman's belongings (world models, real size) --------------------------------------------------

def fishing_rod_a():
    """A Japanese bamboo rod (wazao), held at its grip at the origin and pointing along +y: tapering cane with its
    darker nodes, a cord-wrapped grip, the line wound at the tip. 3.6 m."""
    rnd = _plant_start(381)
    pts = [(0, -0.35, 0), (0, 0.0, 0), (0, 1.2, 0.04), (0, 2.4, 0.02), (0, 3.6, -0.08)]
    _tube("Cane", pts, [0.016, 0.015, 0.011, 0.007, 0.003], rgb(196, 168, 100), ring=10, grad=rgb(150, 120, 70))
    pat(cp.PARTS[-1][0], "grain", axis="y")
    for k_ in range(9):  # (the cane's nodes)
        t = 0.05 + k_ * 0.11
        y = -0.35 + 3.95 * t
        r_ = 0.016 * (1.0 - t) + 0.004
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=r_ * 0.22, major_segments=16, minor_segments=6,
                                         location=(0, y, 0.03 * math.sin(t * 3.0)), rotation=(math.pi / 2, 0, 0))
        o = bpy.context.active_object
        o.name = f"Node{k_}"
        o.data.materials.append(M())
        P(o, rgb(130, 100, 58))
    for k_ in range(14):  # (the grip: cord wound round it)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.019, minor_radius=0.004, major_segments=16, minor_segments=6,
                                         location=(0, -0.33 + k_ * 0.022, 0), rotation=(math.pi / 2, 0, 0))
        o = bpy.context.active_object
        o.name = f"Wrap{k_}"
        o.data.materials.append(M())
        P(o, rgb(70, 40, 30))
    _plant_finish("fishing_rod_a")


def fishing_float_a():
    """A float (uki): a slim red and white lacquered body with its bright tip, the line's knot on top. 12 cm."""
    _plant_start(382)
    _tube("Uki", [(0, 0, -0.06), (0, 0, -0.02), (0, 0, 0.02), (0, 0, 0.06)], [0.002, 0.012, 0.011, 0.002], rgb(236, 230, 220), ring=14)
    pat(cp.PARTS[-1][0], "glaze")
    _tube("Red", [(0, 0, 0.018), (0, 0, 0.04), (0, 0, 0.065)], [0.0115, 0.008, 0.0015], rgb(214, 50, 40), ring=14)
    pat(cp.PARTS[-1][0], "glaze")
    _plant_finish("fishing_float_a")


def fish_creel_a():
    """A creel (biku): a round-bellied basket woven of split bamboo with a narrow neck, its woven lid, a carrying cord,
    and two fish tails showing at the mouth."""
    rnd = _plant_start(383)
    body = lath("Basket", [(0.0, 0.0), (0.12, 0.0), (0.17, 0.08), (0.15, 0.2), (0.09, 0.27), (0.08, 0.3), (0.0, 0.3)], (0, 0, 0),
                rgb(186, 156, 96), verts=48)
    pat(body, "fibre", weave=True)
    for k_ in range(6):  # (the weave's rings)
        z = 0.03 + k_ * 0.045
        r_ = [0.13, 0.16, 0.17, 0.16, 0.13, 0.095][k_]
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.005, major_segments=40, minor_segments=6, location=(0, 0, z))
        o = bpy.context.active_object
        o.name = f"Ring{k_}"
        o.data.materials.append(M())
        P(o, rgb(150, 122, 70))
    pat(lath("Lid", [(0.0, 0.0), (0.095, 0.0), (0.09, 0.02), (0.0, 0.03)], (0, 0, 0.3), rgb(176, 146, 88), verts=40), "fibre", weave=True)
    _tube("Cord", [(-0.12, 0, 0.24), (-0.1, 0, 0.42), (0.0, 0, 0.5), (0.1, 0, 0.42), (0.12, 0, 0.24)], [0.006] * 5, rgb(120, 90, 60), ring=8, cap=False)
    for sgn in (-1, 1):
        _membrane(f"Tail{sgn}", [Vector((sgn * 0.03, 0.0, 0.31)), Vector((sgn * 0.034, 0.0, 0.31))],
                  [Vector((sgn * 0.06, 0.0, 0.4)), Vector((sgn * 0.01, 0.0, 0.41))], rgb(150, 160, 150), {"fin_tip": rgb(100, 110, 100)})
    _plant_finish("fish_creel_a")


def net_rack_a():
    """A net drying rack: two weathered posts and a cross pole, a fishing net hung over it in soft folds (its knotted
    mesh), cork floats along its edge, a coil of rope at the foot."""
    rnd = _plant_start(384)
    wood = rgb(138, 116, 88)
    for sgn in (-1, 1):
        rod(f"Post{sgn}", (sgn * 1.2, 0, 0), (sgn * 1.2, 0.05 * sgn, 1.8), 0.05, wood, wood=True)
    rod("Pole", (-1.35, 0, 1.75), (1.35, 0, 1.75), 0.035, wood, wood=True)
    for i in range(13):  # (the net: knotted cords hanging in folds, the meshes between them)
        x = -1.1 + i * (2.2 / 12)
        sway = 0.06 * math.sin(i * 1.7)
        _tube(f"NetV{i}", [(x, 0.02, 1.74), (x + sway, 0.12, 1.2), (x - sway, 0.06, 0.6), (x, 0.1, 0.3)], [0.005] * 4, rgb(150, 136, 108),
              ring=5, cap=False)
    for k_ in range(9):
        z = 1.66 - k_ * 0.16
        pts = [(-1.1 + i * (2.2 / 12) + 0.06 * math.sin(i * 1.7) * min(1.0, (1.74 - z) / 0.5), 0.02 + 0.1 * min(1.0, (1.74 - z) / 0.6), z)
               for i in range(13)]
        _tube(f"NetH{k_}", pts, [0.004] * 13, rgb(140, 126, 98), ring=5, cap=False, smooth=1)
    for i in range(7):  # (cork floats along the bottom edge)
        ball(f"Cork{i}", 0.035, (-1.0 + i * 0.33, 0.1, 0.28), rgb(176, 132, 80), sc=(1.0, 0.8, 0.7), segs=12)
    for k_ in range(4):  # (a coil of rope)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.16 - k_ * 0.01, minor_radius=0.012, major_segments=24, minor_segments=6,
                                         location=(0.7, 0.45, 0.012 + k_ * 0.022))
        o = bpy.context.active_object
        o.name = f"Coil{k_}"
        o.data.materials.append(M())
        P(o, rgb(186, 160, 110))
    _plant_finish("net_rack_a")


ALL.update({n: (lambda f=f, n=n: _world(n, f)) for n, f in (("fishing_rod_a", fishing_rod_a), ("fishing_float_a", fishing_float_a),
                                                            ("fish_creel_a", fish_creel_a), ("net_rack_a", net_rack_a))})


def shovel3():
    """Polish-03 #15: a digging spade (kuwa-style shovel): an ash handle with its grain and a worn D-grip, an iron
    collar with rivets, a slightly dished blade with a rolled tread on top, rust at its edge and dirt on its face."""
    rnd = _plant_start(411)
    rod("Shaft", (0.0, 0.0, 0.1), (0.0, 0.0, 0.42), 0.014, WOODC, wood=True)
    for sgn in (-1, 1):  # (the D-grip)
        rod(f"Grip{sgn}", (0.0, 0.0, 0.42), (sgn * 0.03, 0.0, 0.47), 0.008, WOODC, wood=True)
    rod("GripBar", (-0.032, 0.0, 0.47), (0.032, 0.0, 0.47), 0.01, rgb(122, 86, 52), wood=True)
    pat(cyl("Collar", 0.019, 0.07, (0.0, 0.0, 0.12), rgb(78, 76, 74), verts=20), "metal", rust=True)
    for z in (0.1, 0.14):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.0045, location=(0.0, -0.019, z), segments=10, ring_count=6)
        o = bpy.context.active_object
        o.name = f"Rivet{z}"
        o.data.materials.append(M())
        P(o, rgb(120, 116, 110))
    edge = [(-0.06, 0.0), (-0.065, -0.08), (-0.045, -0.15), (0.0, -0.175), (0.045, -0.15), (0.065, -0.08), (0.06, 0.0)]
    blade("Blade", edge, 0.006, rgb(112, 114, 116), loc=(0.0, 0.0, 0.09), rust=True, bevel=0.002)
    rod("Tread", (-0.062, 0.0, 0.09), (0.062, 0.0, 0.09), 0.007, rgb(96, 96, 98))
    for i in range(14):  # (earth stuck to its face)
        x, z = rnd.uniform(-0.045, 0.045), rnd.uniform(-0.07, 0.04)
        bpy.ops.mesh.primitive_ico_sphere_add(radius=rnd.uniform(0.004, 0.009), subdivisions=1, location=(x, -0.004, z))
        o = bpy.context.active_object
        o.name = f"Dirt{i}"
        o.scale = (1.0, 0.4, 1.0)
        o.data.materials.append(M())
        P(o, rgb(92, 70, 48) if i % 3 else rgb(120, 92, 60))
    _plant_finish("shovel", tilt=0.25)


def basket3():
    """Polish-03 #15: a forager's basket (kago): split bamboo woven round a flat base, a wrapped rim, a bent-cane
    handle tied at both sides, and what the forest gives inside: mushrooms, a few berries, fern tips."""
    rnd = _plant_start(412)
    body = lath("Basket", [(0.0, 0.0), (0.1, 0.0), (0.15, 0.05), (0.17, 0.13), (0.172, 0.15), (0.0, 0.15)], (0, 0, 0),
                rgb(190, 160, 102), verts=48)
    pat(body, "fibre", weave=True)
    for k_ in range(4):
        z = 0.02 + k_ * 0.04
        r_ = [0.11, 0.145, 0.162, 0.17][k_]
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.0045, major_segments=44, minor_segments=6, location=(0, 0, z))
        o = bpy.context.active_object
        o.name = f"Ring{k_}"
        o.data.materials.append(M())
        P(o, rgb(156, 126, 74))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.172, minor_radius=0.01, major_segments=48, minor_segments=8, location=(0, 0, 0.15))
    o = bpy.context.active_object
    o.name = "Rim"
    o.data.materials.append(M())
    P(o, rgb(132, 100, 60))
    _tube("Handle", [(-0.165, 0, 0.15), (-0.15, 0, 0.3), (0.0, 0, 0.37), (0.15, 0, 0.3), (0.165, 0, 0.15)], [0.008] * 5,
          rgb(150, 112, 66), ring=10, cap=False)
    for i in range(6):  # (mushrooms: shiitake caps, brown with pale cracks)
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.02, 0.1)
        x, y = math.cos(a) * d, math.sin(a) * d
        cyl(f"Stem{i}", 0.008, 0.03, (x, y, 0.15), rgb(236, 226, 206), verts=12)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=rnd.uniform(0.026, 0.036), location=(x, y, 0.168), segments=20, ring_count=10)
        cap = bpy.context.active_object
        cap.name = f"Cap{i}"
        cap.scale = (1.0, 1.0, 0.45)
        cap.data.materials.append(M())
        pat(cap, "skin")
        P(cap, rgb(rnd.randint(110, 140), rnd.randint(72, 92), rnd.randint(48, 60)))
    for i in range(8):  # (wild berries)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=rnd.uniform(0.007, 0.01), location=(rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), 0.16),
                                             segments=12, ring_count=8)
        b = bpy.context.active_object
        b.name = f"Berry{i}"
        b.data.materials.append(M())
        P(b, rgb(rnd.randint(150, 190), rnd.randint(20, 40), rnd.randint(40, 70)))
    for i in range(3):  # (fern tips curling over the rim)
        a = 0.6 + i * 1.9
        _tube(f"Fern{i}", [(math.cos(a) * 0.08, math.sin(a) * 0.08, 0.15), (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.22),
                           (math.cos(a) * 0.19, math.sin(a) * 0.19, 0.2)], [0.004, 0.003, 0.002], rgb(96, 140, 60), ring=6, cap=False)
    _plant_finish("basket")


def animal_net3():
    """Polish-03 #15: a small-animal trap: a box of split bamboo bars, its sliding door held up by a cord to the trigger,
    a bundle of greens inside as bait (nothing hurt: the animal is caught to be let go or kept)."""
    rnd = _plant_start(413)
    cane = rgb(196, 168, 108)
    w, d, h = 0.17, 0.11, 0.12
    for x in (-w, w):
        for y in (-d, d):
            rod(f"Post{x}{y}", (x, y, 0.0), (x, y, h), 0.007, rgb(150, 116, 70), wood=True)
    for k_ in range(9):  # (the bars along its sides and top)
        x = -w + k_ * (2 * w / 8)
        for y in (-d, d):
            rod(f"Side{k_}{y}", (x, y, 0.0), (x, y, h), 0.0035, cane)
        rod(f"Top{k_}", (x, -d, h), (x, d, h), 0.0035, cane)
    for z in (0.0, h):
        for y in (-d, d):
            rod(f"Rail{z}{y}", (-w, y, z), (w, y, z), 0.006, rgb(160, 126, 78), wood=True)
    for k_ in range(6):  # (the door, raised)
        y = -d + k_ * (2 * d / 5)
        rod(f"Door{k_}", (w + 0.002, y, h * 0.55), (w + 0.002, y, h * 1.5), 0.0035, cane)
    rod("DoorBar", (w + 0.002, -d, h * 1.5), (w + 0.002, d, h * 1.5), 0.005, rgb(150, 116, 70), wood=True)
    _tube("Cord", [(w, 0, h * 1.5), (0.05, 0, h * 1.55), (-0.05, 0, h + 0.01), (-0.08, 0, 0.04)], [0.0018] * 4, rgb(220, 210, 180),
          ring=5, cap=False)
    for i in range(7):  # (the bait: daikon leaves and clover)
        a = rnd.uniform(0, math.tau)
        _tube(f"Bait{i}", [(-0.08, 0, 0.005), (-0.08 + math.cos(a) * 0.04, math.sin(a) * 0.03, 0.03)], [0.004, 0.001],
              rgb(rnd.randint(70, 110), rnd.randint(130, 170), rnd.randint(50, 70)), ring=6, cap=False)
    _plant_finish("animal_net", tilt=0.2)


def _hare(name, scale=1.0):
    """A Japanese hare sitting up: a soft rounded body in warm grey-brown, paler belly and chin, long ears with a pink
    inside and dark tips, a white tail, big dark eyes with a highlight, whiskers, folded haunches and forepaws."""
    rnd = _plant_start(414)
    fur = rgb(150, 122, 92)
    belly = rgb(214, 200, 178)
    s_ = scale
    pat(_tube("Body", [(0, -0.16 * s_, 0.1 * s_), (0, -0.06 * s_, 0.13 * s_), (0, 0.05 * s_, 0.15 * s_), (0, 0.11 * s_, 0.2 * s_)],
              [0.085 * s_, 0.11 * s_, 0.095 * s_, 0.06 * s_], fur, ring=28, flat=1.05), "speckle")
    pat(ball("Belly", 0.07 * s_, (0, 0.03 * s_, 0.09 * s_), belly, sc=(1.0, 1.2, 0.8)), "speckle")
    for sgn in (-1, 1):  # (the haunches, folded)
        pat(ball(f"Haunch{sgn}", 0.07 * s_, (sgn * 0.065 * s_, -0.1 * s_, 0.08 * s_), fur, sc=(0.8, 1.3, 0.9)), "speckle")
        _tube(f"Foot{sgn}", [(sgn * 0.07 * s_, -0.06 * s_, 0.015 * s_), (sgn * 0.075 * s_, 0.06 * s_, 0.012 * s_)],
              [0.022 * s_, 0.016 * s_], belly, ring=12, flat=0.6)
        _tube(f"Paw{sgn}", [(sgn * 0.035 * s_, 0.1 * s_, 0.13 * s_), (sgn * 0.035 * s_, 0.13 * s_, 0.04 * s_), (sgn * 0.035 * s_, 0.15 * s_, 0.015 * s_)],
              [0.016 * s_, 0.013 * s_, 0.012 * s_], fur, ring=12)
    head = Vector((0, 0.15 * s_, 0.27 * s_))
    pat(ball("Head", 0.07 * s_, tuple(head), fur, sc=(0.9, 1.25, 0.95)), "speckle")
    pat(ball("Muzzle", 0.035 * s_, tuple(head + Vector((0, 0.07, -0.02)) * 1.0), belly, sc=(1.1, 1.0, 0.8)), "speckle")
    ball("Nose", 0.008 * s_, tuple(head + Vector((0, 0.1 * s_, -0.005 * s_))), rgb(150, 96, 96))
    for sgn in (-1, 1):
        ball(f"Eye{sgn}", 0.014 * s_, tuple(head + Vector((sgn * 0.045 * s_, 0.035 * s_, 0.015 * s_))), rgb(28, 20, 16))
        ball(f"Glint{sgn}", 0.004 * s_, tuple(head + Vector((sgn * 0.052 * s_, 0.045 * s_, 0.025 * s_))), rgb(250, 250, 250))
        base = head + Vector((sgn * 0.022 * s_, -0.02 * s_, 0.05 * s_))
        tip = base + Vector((sgn * 0.035 * s_, -0.08 * s_, 0.17 * s_))
        pat(_tube(f"Ear{sgn}", [tuple(base), tuple(base.lerp(tip, 0.5) + Vector((sgn * 0.01 * s_, 0, 0))), tuple(tip)],
                  [0.02 * s_, 0.024 * s_, 0.006 * s_], fur, ring=14, flat=0.45), "speckle")
        _tube(f"EarIn{sgn}", [tuple(base + Vector((0, 0.008 * s_, 0.01 * s_))), tuple(base.lerp(tip, 0.55) + Vector((0, 0.01 * s_, 0)))],
              [0.012 * s_, 0.008 * s_], rgb(226, 170, 160), ring=10, flat=0.3)
        _tube(f"EarTip{sgn}", [tuple(base.lerp(tip, 0.88)), tuple(tip)], [0.008 * s_, 0.004 * s_], rgb(50, 40, 32), ring=8, flat=0.45)
        for w in range(3):  # (whiskers)
            a = head + Vector((sgn * 0.02 * s_, 0.09 * s_, -0.012 * s_))
            _tube(f"Whisk{sgn}{w}", [tuple(a), tuple(a + Vector((sgn * 0.07 * s_, 0.01 * s_, (w - 1) * 0.012 * s_)))],
                  [0.0012 * s_, 0.0005 * s_], rgb(236, 230, 220), ring=4, cap=False)
    ball("Tail", 0.03 * s_, (0, -0.24 * s_, 0.14 * s_), rgb(244, 240, 232), bump=0.05)
    from mathutils import Euler
    turn = Euler((0.0, 0.0, math.pi - 0.7))  # (three-quarters toward the viewer)
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.location.rotate(turn)
            o.rotation_euler.z += turn.z
    _plant_finish(name)


def hare_icon():
    _hare("hare")


def forest_shoots_a():
    """Bamboo shoots in the leaf litter: three young takenoko pushing up, their overlapping husks brown with dark
    speckle and hairy edges, green tips; dry bamboo leaves round them, and a bank of grey-brown clay showing where the
    earth is broken."""
    rnd = _plant_start(415)
    pat(ball("Clay", 0.35, (0.12, -0.08, -0.12), rgb(150, 128, 104), sc=(1.4, 1.0, 0.45), bump=0.06), "speckle", f=40.0)
    for k_ in range(3):
        x, y = [(-0.1, 0.05), (0.1, 0.1), (0.0, -0.12)][k_]
        h = [0.32, 0.22, 0.16][k_]
        for j in range(7):  # (the husks, overlapping up the shoot)
            z0 = j * h / 8
            r_ = (1.0 - j / 8) * 0.06 + 0.012
            c_ = rgb(rnd.randint(120, 150), rnd.randint(84, 104), rnd.randint(50, 64))
            pat(lath(f"Husk{k_}_{j}", [(0.0, 0.0), (r_, 0.0), (r_ * 0.7, h * 0.32), (0.0, h * 0.36)], (x, y, z0), c_, verts=20), "speckle")
        _tube(f"Tip{k_}", [(x, y, h * 0.85), (x + 0.01, y, h * 1.05)], [0.012, 0.002], rgb(110, 140, 60), ring=8)
    for i in range(26):  # (the dry leaves on the ground)
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.05, 0.4)
        x, y = math.cos(a) * d, math.sin(a) * d
        r2 = rnd.uniform(0, math.tau)
        _tube(f"Leaf{i}", [(x, y, 0.005), (x + math.cos(r2) * 0.09, y + math.sin(r2) * 0.09, 0.008)], [0.012, 0.001],
              rgb(rnd.randint(150, 190), rnd.randint(130, 160), rnd.randint(80, 100)), ring=6, flat=0.15)
    _plant_finish("forest_shoots_a")


def clay3():
    """A lump of fresh clay: grey-brown and wet-sheened, finger dents and smears, a few grains of grit."""
    rnd = _plant_start(416)
    lump = pat(ball("Lump", 0.13, (0, 0, 0.08), rgb(150, 132, 112), sc=(1.25, 1.0, 0.7), bump=0.06, segs=48), "pores")
    for k_ in range(4):  # (finger dents)
        a = k_ * 1.6
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.022, location=(math.cos(a) * 0.1, math.sin(a) * 0.07, 0.14), segments=14, ring_count=8)
        o = bpy.context.active_object
        o.name = f"Dent{k_}"
        o.scale = (1.6, 0.8, 0.35)
        o.data.materials.append(M())
        P(o, rgb(128, 110, 92))
    for i in range(16):
        bpy.ops.mesh.primitive_ico_sphere_add(radius=rnd.uniform(0.003, 0.006), subdivisions=1,
                                              location=(rnd.uniform(-0.12, 0.12), rnd.uniform(-0.09, 0.09), rnd.uniform(0.1, 0.15)))
        o = bpy.context.active_object
        o.name = f"Grit{i}"
        o.data.materials.append(M())
        P(o, rgb(rnd.randint(90, 180), rnd.randint(80, 160), rnd.randint(70, 140)))
    _plant_finish("clay")


def iron_ore3():
    """Iron ore: a broken lump of dark rock, rust-red and ochre stains in its cracks, metallic grey-blue flecks that
    catch the light."""
    rnd = _plant_start(417)
    pat(ball("Rock", 0.12, (0, 0, 0.09), rgb(78, 70, 66), sc=(1.3, 1.0, 0.85), bump=0.12, segs=40), "speckle", f=55.0)
    for i in range(10):  # (rust and ochre)
        bpy.ops.mesh.primitive_ico_sphere_add(radius=rnd.uniform(0.02, 0.035), subdivisions=2,
                                              location=(rnd.uniform(-0.12, 0.12), rnd.uniform(-0.08, 0.08), rnd.uniform(0.08, 0.17)))
        o = bpy.context.active_object
        o.name = f"Rust{i}"
        o.scale = (1.0, 1.0, 0.4)
        o.data.materials.append(M())
        P(o, rgb(rnd.randint(140, 180), rnd.randint(70, 100), rnd.randint(40, 50)))
    for i in range(14):  # (metal flecks)
        bpy.ops.mesh.primitive_ico_sphere_add(radius=rnd.uniform(0.006, 0.012), subdivisions=1,
                                              location=(rnd.uniform(-0.13, 0.13), rnd.uniform(-0.09, 0.09), rnd.uniform(0.1, 0.19)))
        o = bpy.context.active_object
        o.name = f"Fleck{i}"
        o.data.materials.append(M())
        pat(o, "metal")
        P(o, rgb(150, 156, 170))
    _plant_finish("iron_ore")


ALL.update({"shovel": shovel3, "basket": basket3, "animal_net": animal_net3, "hare": hare_icon, "clay": clay3,
            "iron_ore": iron_ore3,
            "hare_a": lambda: _world("hare_a", lambda: _hare("hare_a", 1.6)),
            "forest_shoots_a": lambda: _world("forest_shoots_a", forest_shoots_a)})


# --- polish-03 #39: the Mountain's serow and ore veins (world models) ---------------------------------------------------

def _serow(name, scale=1.0):
    """A Japanese serow (kamoshika) standing on the rocks: a stocky goat-antelope, shaggy dark grey-brown coat with a pale
    cream mane and throat, short black horns curving back, big dark eyes, a soft grey muzzle, sturdy legs with neat
    black hooves, a short tail; calm, looking toward the viewer."""
    rnd = _plant_start(439)
    coat = rgb(88, 80, 74)
    pale = rgb(214, 204, 186)
    s_ = scale
    pat(_tube("Body", [(0, -0.3 * s_, 0.42 * s_), (0, -0.12 * s_, 0.47 * s_), (0, 0.1 * s_, 0.49 * s_), (0, 0.28 * s_, 0.53 * s_)],
              [0.15 * s_, 0.2 * s_, 0.21 * s_, 0.17 * s_], coat, ring=32, flat=1.15), "fibre")
    pat(_tube("Neck", [(0, 0.26 * s_, 0.56 * s_), (0, 0.34 * s_, 0.64 * s_), (0, 0.4 * s_, 0.72 * s_)], [0.13 * s_, 0.11 * s_, 0.08 * s_], coat,
              ring=24, flat=1.05), "fibre")
    pat(ball("Throat", 0.07 * s_, (0, 0.38 * s_, 0.6 * s_), pale, sc=(0.9, 0.8, 1.2)), "fibre")
    for i in range(10):  # (shaggy tufts along the back and flanks)
        a = rnd.uniform(-1.2, 1.2)
        pat(ball(f"Shag{i}", 0.06 * s_, (math.sin(a) * 0.17 * s_, rnd.uniform(-0.25, 0.25) * s_, (0.5 + math.cos(a) * 0.14) * s_), coat,
                 sc=(1.0, 1.4, 0.7), bump=0.2, seed=i), "fibre")
    for sx in (-1, 1):
        for sy, h in ((-0.2, 0.34), (0.2, 0.36)):
            pat(_tube(f"Leg{sx}{sy}", [(sx * 0.1 * s_, sy * s_, h * s_), (sx * 0.1 * s_, sy * s_, 0.2 * s_), (sx * 0.095 * s_, (sy + 0.01) * s_, 0.04 * s_)],
                      [0.075 * s_, 0.05 * s_, 0.038 * s_], coat, ring=14), "fibre")
            ball(f"Hoof{sx}{sy}", 0.03 * s_, (sx * 0.08 * s_, (sy + 0.015) * s_, 0.02 * s_), rgb(30, 26, 24), sc=(1, 1.2, 0.7))
    head = Vector((0, 0.42 * s_, 0.74 * s_))
    pat(_tube("Head", [tuple(head), tuple(head + Vector((0, 0.1 * s_, -0.05 * s_))), tuple(head + Vector((0, 0.17 * s_, -0.1 * s_)))],
              [0.075 * s_, 0.06 * s_, 0.045 * s_], coat, ring=20, flat=0.95), "fibre")
    pat(ball("Muzzle", 0.042 * s_, tuple(head + Vector((0, 0.18 * s_, -0.11 * s_))), rgb(150, 144, 138), sc=(1, 1.1, 0.9)), "speckle")
    ball("Nose", 0.016 * s_, tuple(head + Vector((0, 0.215 * s_, -0.1 * s_))), rgb(40, 34, 32))
    for sx in (-1, 1):
        ball(f"Eye{sx}", 0.016 * s_, tuple(head + Vector((sx * 0.055 * s_, 0.06 * s_, 0.01 * s_))), rgb(24, 18, 14))
        ball(f"Glint{sx}", 0.005 * s_, tuple(head + Vector((sx * 0.062 * s_, 0.07 * s_, 0.022 * s_))), rgb(250, 250, 250))
        base = head + Vector((sx * 0.035 * s_, 0.0, 0.06 * s_))
        _tube(f"Horn{sx}", [tuple(base), tuple(base + Vector((sx * 0.01 * s_, -0.04 * s_, 0.08 * s_))), tuple(base + Vector((sx * 0.015 * s_, -0.1 * s_, 0.1 * s_)))],
              [0.014 * s_, 0.01 * s_, 0.003 * s_], rgb(26, 22, 20), ring=10)
        pat(_tube(f"Ear{sx}", [tuple(head + Vector((sx * 0.06 * s_, -0.02 * s_, 0.04 * s_))), tuple(head + Vector((sx * 0.13 * s_, -0.05 * s_, 0.07 * s_)))],
                  [0.025 * s_, 0.008 * s_], coat, ring=10, flat=0.45), "fibre")
    ball("Tail", 0.03 * s_, (0, -0.4 * s_, 0.46 * s_), coat, bump=0.05)
    for i in range(9):  # (rocks under its feet)
        pat(ball(f"Rock{i}", rnd.uniform(0.06, 0.12) * s_, (rnd.uniform(-0.3, 0.3) * s_, rnd.uniform(-0.35, 0.35) * s_, 0.01), rgb(130, 126, 118),
                 sc=(1.3, 1.1, 0.45), bump=0.2, seed=i), "speckle")
    _plant_finish(name)


def mountain_ore_vein_a():
    """An ore vein in a mountain outcrop: grey granite boulders split open, rusty red-brown iron streaks running through
    them with dark glinting flecks, pale clay in the cracks, moss on the shaded side and a few stones at its foot."""
    rnd = _plant_start(445)
    for i, (x, y, r, h) in enumerate(((0, 0, 0.55, 0.5), (0.5, 0.2, 0.38, 0.36), (-0.45, 0.25, 0.34, 0.3), (0.15, -0.45, 0.3, 0.22))):
        pat(ball(f"Rock{i}", r, (x, y, h * 0.55), rgb(134, 130, 124), sc=(1.0, 0.9, h / r), bump=0.18, seed=i), "speckle")
    for i in range(7):
        a = rnd.uniform(0, math.tau)
        pat(ball(f"Vein{i}", 0.08, (math.cos(a) * 0.35, math.sin(a) * 0.3, rnd.uniform(0.2, 0.5)), rgb(150, 74, 44),
                 sc=(2.2, 0.35, 0.45), bump=0.1, seed=10 + i), "metal", rust=True)
    for i in range(10):
        ball(f"Fleck{i}", 0.022, (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), rnd.uniform(0.3, 0.6)), rgb(60, 60, 70))
    for i in range(5):
        pat(ball(f"Clay{i}", 0.08, (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 0.04), rgb(196, 160, 120), sc=(1.4, 1.0, 0.35)), "speckle")
        pat(ball(f"Moss{i}", 0.1, (rnd.uniform(-0.4, 0.0), rnd.uniform(0.2, 0.5), rnd.uniform(0.25, 0.45)), rgb(96, 120, 60), sc=(1.4, 1.0, 0.3)), "mottle")
    _plant_finish("mountain_ore_vein_a")


ALL.update({"serow_a": lambda: _world("serow_a", lambda: _serow("serow_a", 1.3)),
            "mountain_ore_vein_a": lambda: _world("mountain_ore_vein_a", mountain_ore_vein_a)})


# --- polish-03 #17, #19–20: the new goods, each from its own real parts ------------------------------------------------

def _jar(name, fill, lid, label, seed, fill_pat="mottle", spoon=False):
    """A glass jar: its body see-through-looking (the fill's colour, a pale rim of glass), a cloth cap tied with string,
    a paper label with a stamp; a wooden spoon beside it if asked."""
    rnd = _plant_start(seed)
    pat(lath("Fill", [(0.0, 0.0), (0.062, 0.0), (0.066, 0.02), (0.066, 0.15), (0.05, 0.17), (0.0, 0.17)], (0, 0, 0), fill, verts=48),
        fill_pat, amp=0.14, f=60.0)
    for z_, r_ in ((0.0, 0.068), (0.172, 0.056)):  # (the glass: only its rims and a highlight: the fill shows through)
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.004, major_segments=48, minor_segments=8, location=(0, 0, z_))
        g_ = bpy.context.active_object
        g_.name = f"GlassRim{z_}"
        g_.data.materials.append(M())
        P(g_, rgb(226, 236, 236))
    box("Gleam", (0.008, 0.003, 0.11), (-0.035, -0.06, 0.09), rgb(250, 250, 246), bevel=0.003, rot=(0, 0, -0.5))
    pat(ball("Cloth", 0.062, (0, 0, 0.2), lid, sc=(1.05, 1.05, 0.35), bump=0.08), "fibre", weave=True)
    for k_ in range(7):  # (the cloth's folds hanging down)
        a = k_ / 7 * math.tau
        _tube(f"Fold{k_}", [(math.cos(a) * 0.055, math.sin(a) * 0.055, 0.2), (math.cos(a) * 0.072, math.sin(a) * 0.072, 0.17),
                            (math.cos(a) * 0.075, math.sin(a) * 0.075, 0.15)], [0.012, 0.01, 0.006], lid, ring=8, flat=0.4)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.058, minor_radius=0.003, major_segments=40, minor_segments=6, location=(0, 0, 0.18))
    o = bpy.context.active_object
    o.name = "String"
    o.data.materials.append(M())
    P(o, rgb(226, 206, 160))
    pat(box("Label", (0.07, 0.004, 0.06), (0, -0.071, 0.085), label, bevel=0.002), "fibre")
    box("Stamp", (0.016, 0.001, 0.016), (0.018, -0.0735, 0.1), rgb(180, 44, 36), bevel=0.0004)
    if spoon:
        rod("Spoon", (0.09, -0.04, 0.0), (0.11, 0.02, 0.18), 0.005, WOODC, wood=True)
        pat(ball("Bowl", 0.018, (0.088, -0.045, 0.008), WOODC, sc=(1.0, 1.4, 0.4)), "grain")
    _plant_finish(name)


def jam3():
    _jar("jam", rgb(96, 24, 58), rgb(196, 70, 90), rgb(246, 236, 214), 420, spoon=True)


def marmalade3():
    _jar("marmalade", rgb(236, 132, 30), rgb(236, 196, 80), rgb(246, 236, 214), 421, spoon=True)


def honey3():
    """Honey: a jar of golden honey, and a wooden honey dipper laid across its mouth, a drip running down."""
    _jar("honey", rgb(226, 150, 30), rgb(232, 210, 150), rgb(250, 240, 210), 422)
    rod("Dipper", (-0.12, 0.0, 0.24), (0.09, 0.0, 0.2), 0.006, WOODC, wood=True)
    for k_ in range(5):  # (the dipper's grooved head)
        cyl(f"Groove{k_}", 0.016 - (k_ % 2) * 0.004, 0.008, (0.06 + k_ * 0.008, 0.0, 0.205), rgb(176, 130, 80), verts=20, rot=(0, 1.4, 0))
    _tube("Drip", [(0.07, -0.06, 0.19), (0.072, -0.074, 0.15), (0.074, -0.074, 0.12)], [0.006, 0.005, 0.007], rgb(226, 150, 30), ring=10)
    _plant_finish("honey")


def honeycomb3():
    """Honeycomb: a slab of wax comb on a wooden frame edge, its hexagon cells, some capped pale, some open with
    amber honey glinting."""
    rnd = _plant_start(423)
    rod("Frame", (-0.15, 0.0, 0.2), (0.15, 0.0, 0.2), 0.012, WOODC, wood=True)
    pat(box("Slab", (0.26, 0.03, 0.17), (0, 0, 0.11), rgb(222, 168, 60), bevel=0.01), "mottle", amp=0.12)
    for row in range(8):
        for col in range(12):
            x = -0.115 + col * 0.021 + (0.0105 if row % 2 else 0.0)
            z = 0.04 + row * 0.019
            capped = rnd.random() < 0.55
            bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.0105, depth=0.006, location=(x, -0.018, z), rotation=(math.pi / 2, 0, 0))
            c_ = bpy.context.active_object
            c_.name = f"Cell{row}_{col}"
            c_.data.materials.append(M())
            P(c_, rgb(244, 218, 150) if capped else rgb(rnd.randint(200, 226), rnd.randint(130, 160), rnd.randint(30, 50)))
    _plant_finish("honeycomb")


def beeswax3():
    """Beeswax: two cakes of yellow wax, the honeycomb's hex pattern pressed faintly into the top one, a few flakes."""
    rnd = _plant_start(424)
    for i in range(2):
        pat(box(f"Cake{i}", (0.18 - i * 0.03, 0.12 - i * 0.02, 0.045), (0.01 * i, 0.005 * i, 0.025 + i * 0.047), rgb(236, 200, 96 + i * 10), bevel=0.012),
            "pores")
    for row in range(4):
        for col in range(6):
            bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.009, depth=0.003, location=(-0.05 + col * 0.02 + (0.01 if row % 2 else 0), -0.03 + row * 0.018, 0.096))
            c_ = bpy.context.active_object
            c_.name = f"Hex{row}_{col}"
            c_.data.materials.append(M())
            P(c_, rgb(222, 180, 80))
    _plant_finish("beeswax")


def candle3():
    """Beeswax candles: a pair of tapers hung by their joined wicks, warm yellow and a little uneven from dipping, and
    a short one standing in a clay holder."""
    rnd = _plant_start(425)
    for sx in (-1, 1):
        pat(lath(f"Taper{sx}", [(0.0, 0.0), (0.014, 0.0), (0.012, 0.18), (0.009, 0.2), (0.0, 0.205)], (sx * 0.04, 0, 0.06),
                 rgb(240, 214, 130), verts=24), "pores")
    _tube("Wick", [(-0.04, 0, 0.265), (0.0, 0, 0.3), (0.04, 0, 0.265)], [0.0018] * 3, rgb(60, 50, 40), ring=6, cap=False)
    pat(lath("Holder", [(0.0, 0.0), (0.04, 0.0), (0.045, 0.012), (0.02, 0.02), (0.0, 0.02)], (0.11, -0.04, 0), rgb(170, 110, 76), verts=32),
        "glaze", rim=0.3, rimc=(0.6, 0.4, 0.3))
    pat(cyl("Stub", 0.015, 0.07, (0.11, -0.04, 0.055), rgb(240, 214, 130), verts=20), "pores")
    _tube("Flame", [(0.11, -0.04, 0.095), (0.11, -0.04, 0.115)], [0.007, 0.001], rgb(255, 210, 110), ring=10)
    _plant_finish("candle")


def soap3():
    """Goat milk soap: creamy bars stacked, one wrapped in paper tied with twine and a sprig of herb, a cut face."""
    rnd = _plant_start(426)
    for i in range(3):
        pat(box(f"Bar{i}", (0.1, 0.065, 0.035), (0.0, 0.0, 0.02 + i * 0.037), rgb(244, 236, 214 - i * 6), bevel=0.008), "pores")
    pat(box("Wrap", (0.105, 0.07, 0.038), (0.12, 0.02, 0.02), rgb(214, 196, 160), bevel=0.006), "fibre")
    rod("Twine", (0.12, -0.016, 0.04), (0.12, 0.056, 0.04), 0.0025, rgb(200, 170, 120))
    for k_ in range(3):
        leaf(f"Herb{k_}", (0.12, 0.0, 0.042), k_ * 0.6, 0.3, 0.03, 0.01, rgb(96, 140, 80))
    _plant_finish("soap")


def dye3():
    """Hydrangea dye: a stoneware pot of deep blue dye, a skein of dyed thread hanging over its rim dripping, and a
    few hydrangea florets beside it."""
    rnd = _plant_start(427)
    pat(lath("Pot", [(0.0, 0.0), (0.09, 0.0), (0.11, 0.08), (0.1, 0.14), (0.09, 0.15)], (0, 0, 0), rgb(120, 96, 76), verts=48), "glaze",
        rim=0.3, rimc=(0.6, 0.5, 0.4))
    pat(cyl("Dye", 0.088, 0.01, (0, 0, 0.138), rgb(34, 46, 110), verts=40), "mottle", amp=0.1)
    for k_ in range(8):
        a = -0.5 + k_ * 0.06
        _tube(f"Skein{k_}", [(math.cos(a) * 0.08, math.sin(a) * 0.08, 0.14), (math.cos(a) * 0.11, math.sin(a) * 0.11, 0.16),
                             (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.08)], [0.004] * 3, rgb(48, 64, 140), ring=6, cap=False)
    for i in range(5):
        x, y = 0.15 + rnd.uniform(-0.03, 0.03), rnd.uniform(-0.05, 0.05)
        for p_ in range(4):
            a = p_ * math.pi / 2
            ball(f"Petal{i}_{p_}", 0.008, (x + math.cos(a) * 0.008, y + math.sin(a) * 0.008, 0.004), rgb(120, 140, 220), sc=(1, 1, 0.3))
    _plant_finish("dye")


def _bolt(name, colour, seed, pattern=None):
    """A bolt of cloth: rolled, its end folded open in soft layers, the weave in its surface, a paper band."""
    rnd = _plant_start(seed)
    pat(cyl("Roll", 0.06, 0.22, (0, 0, 0.06), colour, verts=40, rot=(0, math.pi / 2, 0)), "fibre", weave=True)
    for k_ in range(3):  # (the loose end in folds)
        pat(box(f"Flap{k_}", (0.2, 0.004, 0.07), (0.0, -0.06 - k_ * 0.02, 0.03 - k_ * 0.008), colour, bevel=0.002,
                rot=(0.4 + k_ * 0.15, 0, 0)), "fibre", weave=True)
    pat(box("Band", (0.05, 0.125, 0.125), (0.05, 0, 0.06), rgb(240, 230, 206), bevel=0.003), "fibre")
    if pattern is not None:
        for i in range(10):
            ball(f"Dot{i}", 0.006, (rnd.uniform(-0.1, 0.1), -0.062 - rnd.uniform(0, 0.04), rnd.uniform(0.0, 0.05)), pattern, sc=(1, 0.2, 1))
    _plant_finish(name)


def cloth3():
    _bolt("cloth", rgb(222, 212, 188), 428)


def dyed_cloth3():
    _bolt("dyed_cloth", rgb(42, 58, 130), 429, pattern=rgb(236, 236, 240))


def charcoal3():
    """Charcoal: split sticks of black charcoal in a little heap, their ends showing the wood's rings and cracks, a
    silvery sheen, and a paper twist of fine charcoal."""
    rnd = _plant_start(430)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        x, y = math.cos(a) * rnd.uniform(0, 0.06), math.sin(a) * rnd.uniform(0, 0.06)
        o = pat(cyl(f"Stick{i}", rnd.uniform(0.018, 0.026), rnd.uniform(0.14, 0.2), (x, y, 0.02 + (i // 4) * 0.035), rgb(34, 32, 32), verts=10,
                    rot=(0, math.pi / 2, rnd.uniform(0, math.tau))), "metal")
        o.data.materials.append(M())
    _plant_finish("charcoal")


def _fleece(name, colour, seed, yarn=False):
    """Wool: a soft fleece bundle of many crimped locks (or, `yarn`, a ball of spun wool with its loose end)."""
    rnd = _plant_start(seed)
    if yarn:
        pat(ball("Ball", 0.09, (0, 0, 0.09), colour), "fibre")
        for k_ in range(14):  # (the strands wound round it)
            a = rnd.uniform(0, math.tau)
            bpy.ops.mesh.primitive_torus_add(major_radius=0.09, minor_radius=0.004, major_segments=40, minor_segments=6, location=(0, 0, 0.09),
                                             rotation=(rnd.uniform(0, 3), rnd.uniform(0, 3), a))
            o = bpy.context.active_object
            o.name = f"Strand{k_}"
            o.data.materials.append(M())
            P(o, tuple(Vector(colour) * rnd.uniform(0.92, 1.0)))
        _tube("End", [(0.08, -0.04, 0.05), (0.14, -0.06, 0.02), (0.18, -0.02, 0.005)], [0.004] * 3, colour, ring=6, cap=False)
    else:
        for i in range(26):
            a = rnd.uniform(0, math.tau)
            d = rnd.uniform(0, 0.11)
            pat(ball(f"Lock{i}", rnd.uniform(0.03, 0.045), (math.cos(a) * d, math.sin(a) * d, 0.04 + rnd.uniform(0, 0.05)),
                     tuple(Vector(colour) * rnd.uniform(0.9, 1.02)), sc=(1.0, 1.0, 0.75), bump=0.12, seed=i), "fibre")
    _plant_finish(name)


def wool3():
    _fleece("wool", rgb(236, 228, 210), 431)


def angora3():
    _fleece("angora", rgb(250, 248, 248), 432, yarn=True)


def goat_milk3():
    """Goat milk: a small earthenware jug of milk, a goat's head drawn on its label, a cloth over the jug's mouth."""
    _plant_start(433)
    pat(lath("Jug", [(0.0, 0.0), (0.06, 0.0), (0.075, 0.07), (0.06, 0.15), (0.045, 0.18), (0.05, 0.19), (0.0, 0.19)], (0, 0, 0),
             rgb(196, 156, 116), verts=48), "glaze", rim=0.3, rimc=(0.8, 0.7, 0.6))
    pat(cyl("Milk", 0.044, 0.004, (0, 0, 0.186), rgb(250, 248, 240), verts=32), "pores")
    _tube("Handle", [(0.06, 0.0, 0.15), (0.1, 0.0, 0.12), (0.07, 0.0, 0.05)], [0.008] * 3, rgb(186, 146, 106), ring=10)
    pat(box("Label", (0.06, 0.004, 0.05), (0, -0.07, 0.08), rgb(246, 240, 226), bevel=0.002), "fibre")
    pat(ball("Goat", 0.012, (0, -0.074, 0.085), rgb(250, 250, 250), sc=(1.3, 0.3, 1)), "speckle", f=200.0, dark=(0.3, 0.25, 0.2))
    _plant_finish("goat_milk")


def duck_egg3():
    """Duck eggs: three big pale blue-green eggs in a nest of straw and a downy feather."""
    rnd = _plant_start(434)
    for i, (x, y) in enumerate(((-0.05, 0.0), (0.05, 0.02), (0.0, -0.06))):
        o = pat(ball(f"Egg{i}", 0.056, (x, y, 0.055), rgb(176, 214, 200), sc=(1.0, 1.0, 1.3)), "speckle", f=200.0, dark=(0.6, 0.72, 0.68), seed=i)
        o.rotation_euler = (0.3 * i, 0.7 if i else 0.0, 0.4 * i)
    for i in range(60):
        a = rnd.uniform(0, math.tau)
        r1, r2 = rnd.uniform(0.07, 0.14), rnd.uniform(0.07, 0.14)
        b = a + rnd.uniform(0.8, 1.8)
        rod(f"Straw{i}", (math.cos(a) * r1, math.sin(a) * r1, rnd.uniform(0.002, 0.02)), (math.cos(b) * r2, math.sin(b) * r2, rnd.uniform(0.002, 0.02)),
            0.0022, tuple(Vector(rgb(214, 186, 112)) * rnd.uniform(0.8, 1.1)))
    _tube("Feather", [(0.08, 0.06, 0.02), (0.12, 0.1, 0.03)], [0.012, 0.002], rgb(240, 236, 226), ring=10, flat=0.2)
    _plant_finish("duck_egg")


def _feed(name, grain, pellet, seed, greens=None):
    """A feed: a wooden pail of the mill's mix heaped up (its grains and pellets), greens tucked in for the grazers."""
    rnd = _plant_start(seed)
    pat(lath("Pail", [(0.0, 0.0), (0.12, 0.0), (0.135, 0.18), (0.125, 0.18)], (0, 0, 0), WOODC, verts=40), "grain", axis="z")
    for z in (0.04, 0.14):
        cyl(f"Hoop{z}", 0.133 + z * 0.08, 0.012, (0, 0, z), rgb(70, 66, 60), verts=28)
    pat(ball("Mix", 0.12, (0, 0, 0.17), grain, sc=(1.0, 1.0, 0.4), bump=0.06), "speckle", f=160.0)
    for i in range(22):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.09)
        cyl(f"Pellet{i}", 0.008, 0.02, (math.cos(a) * d, math.sin(a) * d, 0.2 + rnd.uniform(0, 0.02)), pellet, verts=8,
            rot=(rnd.uniform(0, 3), rnd.uniform(0, 3), 0))
    if greens is not None:
        for k_ in range(5):
            leaf(f"Green{k_}", (rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), 0.21), rnd.uniform(0, 6.3), 0.6, 0.06, 0.03, greens)
    _plant_finish(name)


def duck_feed3():
    _feed("duck_feed", rgb(224, 204, 140), rgb(170, 140, 70), 435)


def goat_feed3():
    _feed("goat_feed", rgb(176, 190, 110), rgb(120, 110, 60), 436, greens=rgb(100, 150, 70))


def sheep_feed3():
    _feed("sheep_feed", rgb(210, 190, 120), rgb(150, 120, 70), 437, greens=rgb(140, 170, 90))


def rabbit_feed3():
    _feed("rabbit_feed", rgb(200, 170, 110), rgb(160, 110, 60), 438, greens=rgb(90, 160, 80))


def tsukemono3():
    """Tsukemono: a wooden pickling tub with its weight stone on a lid, and beside it on a plate slices of yellow
    takuan daikon and green cucumber pickles, glistening."""
    rnd = _plant_start(439)
    pat(lath("Tub", [(0.0, 0.0), (0.09, 0.0), (0.1, 0.12), (0.09, 0.12)], (-0.05, 0.03, 0), WOODC, verts=40), "grain", axis="z")
    pat(cyl("Lid", 0.085, 0.012, (-0.05, 0.03, 0.122), rgb(186, 146, 96), verts=32), "grain")
    pat(ball("Stone", 0.05, (-0.05, 0.03, 0.16), rgb(140, 138, 130), sc=(1.2, 1.0, 0.7), bump=0.15), "speckle")
    pat(cyl("Plate", 0.07, 0.01, (0.1, -0.05, 0.005), rgb(240, 236, 226), verts=40), "glaze", rim=0.4, rimc=(0.4, 0.5, 0.7))
    for i in range(5):
        pat(cyl(f"Takuan{i}", 0.02, 0.006, (0.08 + i * 0.012, -0.06, 0.016 + i * 0.002), rgb(244, 214, 70), verts=20, rot=(0.6, 0, 0)), "pores")
    for i in range(4):
        cyl(f"Cuke{i}", 0.014, 0.008, (0.12, -0.02 + i * 0.012, 0.016), rgb(90, 130, 60), verts=16, rot=(0, 0.3, 0))
    _plant_finish("tsukemono")


def momo3():
    """Peaches: two round fuzzy peaches, blush red over cream-yellow, the crease down one side, a leaf at the stem."""
    rnd = _plant_start(440)
    for i, (x, y) in enumerate(((-0.05, 0.0), (0.06, 0.02))):
        o = pat(ball(f"Peach{i}", 0.07, (x, y, 0.07), rgb(250, 190, 150), sc=(1.0, 0.96, 0.98), bump=0.02, seed=i), "speckle", f=300.0)
        o["vgrad"] = [*rgb(250, 216, 160), *rgb(220, 90, 80), 0.02, 0.13]
        _tube(f"Crease{i}", [(x, y - 0.066, 0.03), (x, y - 0.07, 0.07), (x, y - 0.062, 0.11)], [0.003] * 3, rgb(220, 120, 100), ring=6, cap=False)
    leaf("Leaf", (0.0, 0.0, 0.13), 0.6, 0.4, 0.09, 0.03, rgb(90, 140, 60))
    _plant_finish("momo")


def banana3():
    """Bananas: a hand of five curved bananas joined at a green crown, yellow with brown speckles and dark tips."""
    rnd = _plant_start(441)
    for i in range(5):
        y = -0.06 + i * 0.03
        o = pat(_tube(f"Banana{i}", [(-0.12, y, 0.1), (-0.04, y, 0.05), (0.06, y, 0.04), (0.13, y, 0.08)], [0.016, 0.026, 0.025, 0.01],
                      rgb(246, 214, 70), ring=7, flat=0.9), "speckle", f=200.0, dark=(0.45, 0.3, 0.12))
        _tube(f"Tip{i}", [(0.13, y, 0.08), (0.145, y, 0.09)], [0.007, 0.004], rgb(70, 50, 30), ring=6)
    _tube("Crown", [(-0.16, 0.0, 0.11), (-0.12, 0.0, 0.1)], [0.02, 0.03], rgb(120, 150, 60), ring=10)
    _plant_finish("banana")


def blueberry3():
    """Blueberries: a heap of dusky blue berries, each its own size and bloom, a five-point crown on each, a leaf."""
    rnd = _plant_start(442)
    for i in range(26):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.09)
        z = 0.016 + (0.025 if d < 0.05 else 0.0) + rnd.uniform(0, 0.01)
        r_ = rnd.uniform(0.014, 0.019)
        x, y = math.cos(a) * d, math.sin(a) * d
        pat(ball(f"Berry{i}", r_, (x, y, z), rgb(rnd.randint(54, 80), rnd.randint(66, 90), rnd.randint(130, 170)), seed=i), "speckle", f=400.0,
            dark=(0.5, 0.55, 0.7))
        cyl(f"Crown{i}", r_ * 0.35, 0.003, (x, y, z + r_ * 0.95), rgb(50, 40, 60), verts=5)
    leaf("Leaf", (0.06, 0.06, 0.04), 0.8, 0.3, 0.08, 0.035, rgb(80, 130, 60))
    _plant_finish("blueberry")


def kiku3():
    """Chrysanthemums: three flower heads of many slender incurved petals (golden yellow, one white), green centres,
    short stems with lobed leaves, tied in a bunch."""
    rnd = _plant_start(443)
    for h in range(3):
        cx, cy, cz = [(-0.05, 0.0, 0.16), (0.05, 0.02, 0.17), (0.0, -0.05, 0.13)][h]
        col = rgb(250, 206, 60) if h != 2 else rgb(246, 242, 232)
        rod(f"Stem{h}", (0.0, 0.0, 0.0), (cx, cy, cz - 0.02), 0.004, rgb(80, 120, 60))
        for ring_ in range(3):
            n = 14 + ring_ * 4
            for p_ in range(n):
                a = p_ / n * math.tau + ring_ * 0.2
                l = 0.045 - ring_ * 0.01
                tip = (cx + math.cos(a) * l, cy + math.sin(a) * l, cz + 0.01 + ring_ * 0.012)
                _tube(f"Petal{h}_{ring_}_{p_}", [(cx, cy, cz + ring_ * 0.012), tip], [0.004, 0.0025], tuple(Vector(col) * rnd.uniform(0.9, 1.02)), ring=5)
        ball(f"Centre{h}", 0.01, (cx, cy, cz + 0.03), rgb(180, 170, 60))
    for k_ in range(4):
        leaf(f"Leaf{k_}", (0.0, 0.0, 0.05), k_ * 1.6, 0.5, 0.06, 0.035, rgb(70, 110, 60))
    _plant_finish("kiku")


def ajisai3():
    """Hydrangeas: a big round head of many small four-petalled florets in blues and violets, two broad serrated
    leaves under it."""
    rnd = _plant_start(444)
    for i in range(70):
        u = rnd.uniform(0, math.tau)
        v = rnd.uniform(0.0, 1.3)
        c = Vector((math.cos(u) * math.sin(v), math.sin(u) * math.sin(v), math.cos(v))) * 0.09 + Vector((0, 0, 0.12))
        col = rgb(rnd.randint(90, 150), rnd.randint(110, 150), rnd.randint(200, 240))
        for p_ in range(4):
            a = p_ * math.pi / 2 + rnd.uniform(0, 0.5)
            ball(f"Floret{i}_{p_}", 0.009, tuple(c + Vector((math.cos(a) * 0.009, math.sin(a) * 0.009, 0.0))), col, sc=(1, 1, 0.35))
    for sx in (-1, 1):
        leaf(f"Leaf{sx}", (0.0, 0.0, 0.04), 1.57 + sx * 1.2, 0.2, 0.11, 0.06, rgb(70, 120, 60))
    _plant_finish("ajisai")


ALL.update({"jam": jam3, "marmalade": marmalade3, "honey": honey3, "honeycomb": honeycomb3, "beeswax": beeswax3, "candle": candle3,
            "soap": soap3, "dye": dye3, "cloth": cloth3, "dyed_cloth": dyed_cloth3, "charcoal": charcoal3, "wool": wool3,
            "angora": angora3, "goat_milk": goat_milk3, "duck_egg": duck_egg3, "duck_feed": duck_feed3, "goat_feed": goat_feed3,
            "sheep_feed": sheep_feed3, "rabbit_feed": rabbit_feed3, "tsukemono": tsukemono3, "momo": momo3, "banana": banana3,
            "blueberry": blueberry3, "kiku": kiku3, "ajisai": ajisai3})


# --- D529 (the owner: "the attraction stalls should sell goods"): the umbrella, charm, fortune, mask, goldfish, lantern,
# pottery, sake and fan stalls' goods, made the realistic way (real parts, every surface patterned) ----------------------

def _umbrella(name, canopy, band, seed, janome=False):
    """A Japanese umbrella standing half open on its tip: a ribbed oiled-paper canopy, bamboo ribs under it, a lacquered
    bamboo handle; a janome a dark canopy with a white ring (the snake's eye)."""
    rnd = _plant_start(seed)
    ribs = 24
    for i in range(ribs):  # (the canopy: a cone of panels between the ribs, each its own shade)
        a0 = i * math.tau / ribs
        a1 = (i + 1) * math.tau / ribs
        ring_c = band if (janome and 0.5 < 0.5) else canopy
        pts = []
        for r_, z_ in ((0.0, 0.34), (0.15, 0.28), (0.2, 0.24)):
            pts.append(((r_ * math.cos(a0), r_ * math.sin(a0), z_), (r_ * math.cos(a1), r_ * math.sin(a1), z_)))
        for j in range(2):
            col = canopy if not janome or j == 0 else band
            shade = rnd.uniform(0.92, 1.04)
            me = bpy.data.meshes.new(f"Panel{i}_{j}")
            v = [pts[j][0], pts[j][1], pts[j + 1][1], pts[j + 1][0]]
            me.from_pydata(v, [], [[0, 1, 2, 3]])
            o = bpy.data.objects.new(f"Panel{i}_{j}", me)
            bpy.context.scene.collection.objects.link(o)
            o.modifiers.new("T", "SOLIDIFY").thickness = 0.003
            me.materials.append(M())
            pat(o, "fibre")
            P(o, tuple(Vector(col) * shade))
        rod(f"Rib{i}", (0.0, 0.0, 0.2), (0.19 * math.cos(a0), 0.19 * math.sin(a0), 0.24), 0.0018, rgb(190, 150, 96), wood=True)
    pat(cyl("Cap", 0.022, 0.02, (0, 0, 0.345), rgb(60, 40, 30)), "glaze")
    rod("Shaft", (0.0, 0.0, 0.0), (0.0, 0.0, 0.34), 0.006, rgb(176, 130, 80), wood=True)
    pat(cyl("Grip", 0.009, 0.06, (0, 0, 0.03), rgb(80, 40, 30)), "grain", axis="z")
    rod("Tie", (0.0, 0.0, 0.09), (0.0, 0.0, 0.1), 0.01, rgb(200, 60, 50))
    _plant_finish(name)


def wagasa3():
    _umbrella("wagasa", rgb(214, 72, 58), rgb(214, 72, 58), 1501)


def janome3():
    _umbrella("janome", rgb(46, 56, 110), rgb(236, 232, 220), 1502, janome=True)


def omamori3():
    """An omamori: a small brocade pouch, red with a gold woven pattern and the shrine's characters, tied at its top
    with a looped cord ending in tassels."""
    rnd = _plant_start(1503)
    pat(box("Pouch", (0.11, 0.025, 0.15), (0, 0, 0.08), rgb(196, 40, 52), bevel=0.012), "fibre")
    pat(box("Panel", (0.07, 0.004, 0.09), (0, -0.014, 0.075), rgb(222, 184, 90), bevel=0.003), "fibre")
    for k_ in range(4):
        box(f"Stroke{k_}", (0.035 - k_ * 0.004, 0.002, 0.006), (0, -0.017, 0.1 - k_ * 0.016), rgb(120, 30, 30), bevel=0.001)
    _tube("Cord", [(-0.03, 0, 0.16), (-0.02, 0, 0.2), (0.0, 0, 0.215), (0.02, 0, 0.2), (0.03, 0, 0.16)], [0.004] * 5, rgb(236, 220, 200), ring=8, cap=False)
    for sx in (-1, 1):
        _tube(f"Knot{sx}", [(sx * 0.02, -0.01, 0.16), (sx * 0.03, -0.02, 0.11)], [0.005, 0.003], rgb(236, 220, 200), ring=8)
    _plant_finish("omamori")


def ema3():
    """An ema: a pentagonal wooden plaque with a red cord through its top, a painted horse on it and a wish brushed in
    ink below."""
    rnd = _plant_start(1504)
    blade("Plaque", [(-0.1, 0.0), (0.1, 0.0), (0.1, 0.12), (0.0, 0.17), (-0.1, 0.12)], 0.012, rgb(214, 172, 116), loc=(0, 0, 0.0), kind="grain")
    blade("Horse", [(-0.04, 0.06), (0.03, 0.06), (0.05, 0.09), (0.035, 0.11), (-0.02, 0.1), (-0.05, 0.08)], 0.002, rgb(120, 50, 40), loc=(0, -0.008, 0.0), kind="mottle")
    for k_ in range(3):
        box(f"Ink{k_}", (0.004, 0.002, 0.03), (0.06 - k_ * 0.012, -0.008, 0.035), rgb(30, 26, 24), bevel=0.0)
    _tube("Cord", [(-0.012, 0, 0.15), (0.0, -0.002, 0.2), (0.012, 0, 0.15)], [0.003] * 3, rgb(200, 40, 40), ring=8, cap=False)
    _plant_finish("ema")


def omikuji3():
    """Omikuji: a hexagonal wooden fortune box with its little hole, and three paper slips folded and knotted beside
    it, one open showing printed lines."""
    rnd = _plant_start(1505)
    pat(cyl("Box", 0.05, 0.16, (-0.05, 0, 0.08), rgb(170, 120, 70), verts=6), "grain", axis="z")
    pat(cyl("Top", 0.052, 0.012, (-0.05, 0, 0.165), rgb(120, 80, 50), verts=6), "grain", axis="z")
    cyl("Hole", 0.008, 0.004, (-0.05, 0, 0.172), rgb(30, 20, 16), verts=12)
    for i in range(2):
        pat(box(f"Slip{i}", (0.014, 0.008, 0.09), (0.05 + i * 0.03, 0.02 * i, 0.045), rgb(244, 240, 226), bevel=0.002, rot=(0, 0.15 * (1 - 2 * i), 0)), "fibre")
        box(f"Knot{i}", (0.022, 0.012, 0.014), (0.05 + i * 0.03, 0.02 * i, 0.06), rgb(236, 230, 214), bevel=0.004)
    pat(box("Open", (0.1, 0.004, 0.06), (0.06, -0.06, 0.006), rgb(246, 242, 230), bevel=0.001, rot=(1.45, 0, 0.2)), "fibre")
    for k_ in range(5):
        box(f"Line{k_}", (0.06, 0.002, 0.003), (0.06, -0.06 + k_ * 0.01, 0.012), rgb(60, 50, 50) if k_ else rgb(180, 30, 30), bevel=0.0, rot=(0, 0, 0.2))
    _plant_finish("omikuji")


def daruma3():
    """A daruma: a round red papier-mâché doll, a pale face with bold brows and a moustache, one eye painted in, gold
    characters on its belly."""
    rnd = _plant_start(1506)
    ball("Body", 0.1, (0, 0, 0.1), rgb(206, 34, 34), sc=(1.0, 0.95, 1.05))
    pat(cp.PARTS[-1][0], "glaze", rim=0.2, rimc=(0.9, 0.5, 0.4))
    ball("Face", 0.055, (0, -0.07, 0.12), rgb(246, 236, 220), sc=(1.0, 0.45, 0.9))
    for sx in (-1, 1):
        ball(f"Eye{sx}", 0.016, (sx * 0.022, -0.094, 0.13), rgb(250, 250, 250), sc=(1, 0.4, 1))
        # (D1048, the owner: "where is the other eye?": a daruma is sold with one eye blank, painted in when the wish comes
        # true; the blank one is outlined in ink so it reads as an eye, not as more white face)
        _tube(f"EyeRim{sx}", [(sx * 0.022 + math.cos(a) * 0.017, -0.1, 0.13 + math.sin(a) * 0.017) for a in [t * math.tau / 20 for t in range(21)]],
              [0.0022] * 21, rgb(24, 22, 22), ring=6, cap=False)
        _tube(f"Brow{sx}", [(sx * 0.008, -0.095, 0.155), (sx * 0.035, -0.09, 0.16)], [0.004, 0.003], rgb(20, 20, 20), ring=6)
        _tube(f"Moustache{sx}", [(sx * 0.004, -0.098, 0.104), (sx * 0.03, -0.092, 0.098)], [0.004, 0.002], rgb(20, 20, 20), ring=6)
    ball("Pupil", 0.009, (-0.022, -0.1, 0.13), rgb(20, 20, 20), sc=(1, 0.4, 1))
    for k_ in range(2):
        box(f"Gold{k_}", (0.03, 0.004, 0.012), (0.0, -0.098, 0.055 - k_ * 0.02), rgb(230, 190, 80), bevel=0.002)
    _plant_finish("daruma")


def _mask(name, base, seed, fox=True):
    """A festival mask on its cord: a curved face (a lathed shell turned to face out), painted features."""
    rnd = _plant_start(seed)
    shell = lath("Shell", [(0.0, 0.0), (0.06, 0.004), (0.09, 0.03), (0.095, 0.06)], (0, 0, 0.1), base, verts=40)
    shell.rotation_euler = (math.pi / 2, 0, 0)
    pat(shell, "glaze", rim=0.2, rimc=(0.9, 0.85, 0.8))
    if fox:
        for sx in (-1, 1):
            blade(f"Ear{sx}", [(-0.02, 0.0), (0.02, 0.0), (0.0, 0.06)], 0.01, base, loc=(sx * 0.055, -0.03, 0.17), rot=(0, sx * 0.3, 0), kind="glaze")
            blade(f"Inner{sx}", [(-0.01, 0.0), (0.01, 0.0), (0.0, 0.035)], 0.004, rgb(210, 50, 50), loc=(sx * 0.055, -0.037, 0.175), rot=(0, sx * 0.3, 0), kind="mottle")
            _tube(f"Eye{sx}", [(sx * 0.018, -0.096, 0.115), (sx * 0.05, -0.09, 0.13)], [0.004, 0.002], rgb(200, 30, 30), ring=6)
        ball("Snout", 0.03, (0, -0.1, 0.085), base, sc=(0.8, 1.0, 0.7))
        ball("Nose", 0.009, (0, -0.128, 0.09), rgb(30, 24, 24))
        for k_ in range(3):
            _tube(f"Whisker{k_}", [(0.0, -0.11, 0.07 + k_ * 0.006), (0.05, -0.1, 0.064 + k_ * 0.01)], [0.0015] * 2, rgb(200, 30, 30), ring=5)
    else:  # (hyottoko: puffed cheeks, a pursed mouth to one side, round eyes)
        for sx in (-1, 1):
            ball(f"Cheek{sx}", 0.03, (sx * 0.04, -0.085, 0.085), base, sc=(1, 0.6, 1))
            ball(f"Eye{sx}", 0.011, (sx * 0.026, -0.097, 0.13), rgb(250, 250, 250), sc=(1, 0.4, 1))
            ball(f"Pupil{sx}", 0.005, (sx * 0.026 + 0.004, -0.101, 0.13), rgb(20, 20, 20))
            _tube(f"Brow{sx}", [(sx * 0.012, -0.096, 0.155), (sx * 0.04, -0.09, 0.15)], [0.003, 0.002], rgb(30, 26, 24), ring=6)
        lath("Mouth", [(0.0, 0.0), (0.014, 0.0), (0.012, 0.022), (0.006, 0.03)], (0.02, -0.105, 0.07), base, verts=20).rotation_euler = (math.pi / 2, 0, 0.3)
        ball("Lip", 0.006, (0.026, -0.135, 0.072), rgb(200, 80, 70))
    _tube("Cord", [(-0.09, -0.04, 0.1), (-0.06, 0.02, 0.2), (0.0, 0.04, 0.24), (0.06, 0.02, 0.2), (0.09, -0.04, 0.1)], [0.003] * 5, rgb(200, 40, 40), ring=6, cap=False)
    _plant_finish(name)


def kitsune_mask3():
    _mask("kitsune_mask", rgb(246, 242, 234), 1507, fox=True)


def hyottoko_mask3():
    _mask("hyottoko_mask", rgb(236, 196, 160), 1508, fox=False)


def kingyo_bowl3():
    """A goldfish bowl: an indigo-glazed pottery bowl of clear water, two red goldfish with long fanned tails, a sprig
    of water weed and moss on its rim."""
    rnd = _plant_start(1509)
    pat(lath("Bowl", [(0.0, 0.0), (0.07, 0.0), (0.13, 0.05), (0.15, 0.1), (0.145, 0.11)], (0, 0, 0), rgb(60, 80, 140), verts=56), "glaze",
        rim=0.4, rimc=(0.9, 0.9, 0.95))
    pat(cyl("Water", 0.14, 0.006, (0, 0, 0.095), rgb(120, 180, 210), verts=48), "mottle", amp=0.08)
    for i, (x, y, yaw) in enumerate(((-0.04, 0.02, 0.4), (0.05, -0.03, 2.6))):
        ball(f"Fish{i}", 0.022, (x, y, 0.1), rgb(232, 90, 40), sc=(1.6, 0.8, 0.7))
        cp.PARTS[-1][0].rotation_euler = (0, 0, yaw)
        tail = (x - math.cos(yaw) * 0.045, y - math.sin(yaw) * 0.045, 0.1)
        blade(f"Tail{i}", [(0.0, 0.0), (-0.03, -0.018), (-0.035, 0.0), (-0.03, 0.018)], 0.002, rgb(240, 120, 70), loc=tail, rot=(math.pi / 2, 0, yaw), kind="mottle")
    for k_ in range(3):
        leaf(f"Weed{k_}", (0.08, 0.06, 0.1), k_ * 0.8, 1.1, 0.06, 0.012, rgb(70, 130, 70))
    pat(ball("Moss", 0.03, (-0.1, 0.08, 0.11), rgb(80, 120, 60), sc=(1.2, 1.0, 0.4)), "mottle", amp=0.2)
    _plant_finish("kingyo_bowl")


def furin3():
    """A wind chime: a small cast-iron bell hanging by a cord, its clapper, and a long paper strip under it painted
    with a goldfish, curling a little in the breeze."""
    rnd = _plant_start(1510)
    pat(lath("Bell", [(0.0, 0.0), (0.045, 0.0), (0.04, 0.03), (0.03, 0.055), (0.012, 0.065), (0.0, 0.066)], (0, 0, 0.2), rgb(60, 58, 56), verts=40),
        "metal")
    ball("Knob", 0.008, (0, 0, 0.27), rgb(70, 66, 60))
    _tube("Cord", [(0.0, 0, 0.27), (0.0, 0, 0.32)], [0.002] * 2, rgb(220, 200, 170), ring=6, cap=False)
    _tube("Line", [(0.0, 0, 0.2), (0.0, 0.0, 0.12)], [0.0015] * 2, rgb(220, 200, 170), ring=6, cap=False)
    ball("Clapper", 0.008, (0, 0, 0.205), rgb(200, 170, 90))
    pat(box("Strip", (0.05, 0.003, 0.11), (0.0, 0.0, 0.065), rgb(244, 238, 222), bevel=0.001, rot=(0.15, 0, 0)), "fibre")
    ball("FishPaint", 0.012, (0.0, -0.006, 0.07), rgb(230, 80, 50), sc=(1.4, 0.2, 0.8))
    _plant_finish("furin")


def chochin_lantern3():
    """A paper lantern (chōchin): a ribbed red paper body, black lacquered rings top and bottom, a big character
    brushed on it, a carrying hook."""
    rnd = _plant_start(1511)
    pat(lath("Body", [(0.0, 0.0), (0.06, 0.0), (0.095, 0.05), (0.1, 0.11), (0.09, 0.17), (0.06, 0.21), (0.0, 0.21)], (0, 0, 0.03),
             rgb(212, 60, 44), verts=48), "fibre")
    for k_ in range(9):
        r_ = 0.06 + 0.04 * math.sin(math.pi * (k_ + 0.5) / 9.0)
        cyl(f"Rib{k_}", r_ + 0.002, 0.003, (0, 0, 0.04 + k_ * 0.022), rgb(170, 40, 30), verts=40)
    for z_ in (0.025, 0.245):
        pat(cyl(f"Ring{z_}", 0.066, 0.02, (0, 0, z_), rgb(24, 20, 20), verts=40), "glaze")
    for k_ in range(3):
        box(f"Char{k_}", (0.004, 0.004, 0.06 - k_ * 0.012), (-0.02 + k_ * 0.02, -0.098, 0.14), rgb(24, 20, 20), bevel=0.001)
    _tube("Hook", [(0.0, 0, 0.255), (0.0, 0, 0.29), (0.02, 0, 0.31)], [0.003] * 3, rgb(150, 110, 70), ring=6)
    _plant_finish("chochin_lantern")


def andon_lamp3():
    """An andon: a square wooden frame with paper panels glowing warm, a small dish of oil and a wick inside, a
    carrying handle on top, short legs."""
    rnd = _plant_start(1512)
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod(f"Post{sx}{sy}", (sx * 0.06, sy * 0.06, 0.0), (sx * 0.06, sy * 0.06, 0.24), 0.006, rgb(120, 80, 50), wood=True)
    for z_ in (0.03, 0.235):
        for sx in (-1, 1):
            rod(f"BarX{z_}{sx}", (-0.06, sx * 0.06, z_), (0.06, sx * 0.06, z_), 0.005, rgb(120, 80, 50), wood=True)
            rod(f"BarY{z_}{sx}", (sx * 0.06, -0.06, z_), (sx * 0.06, 0.06, z_), 0.005, rgb(120, 80, 50), wood=True)
    pat(box("Paper", (0.115, 0.115, 0.19), (0, 0, 0.13), rgb(250, 232, 190), bevel=0.002), "fibre")
    for k_ in range(3):
        box(f"Lath{k_}", (0.118, 0.003, 0.004), (0, -0.058, 0.08 + k_ * 0.05), rgb(130, 90, 56), bevel=0.0)
    rod("Handle", (-0.06, 0.0, 0.24), (0.06, 0.0, 0.3), 0.005, rgb(120, 80, 50), wood=True)
    _plant_finish("andon_lamp")


def yunomi3():
    """A yunomi tea cup: a tall hand-thrown stoneware cup, ash glaze running over warm clay, its throwing rings showing,
    a little green tea inside."""
    rnd = _plant_start(1513)
    # (hollow: up the outside, over the lip, down the inside to its floor)
    pat(lath("Cup", [(0.0, 0.0), (0.036, 0.0), (0.042, 0.01), (0.046, 0.07), (0.048, 0.11), (0.043, 0.112), (0.038, 0.07), (0.034, 0.016), (0.0, 0.016)],
             (0, 0, 0), rgb(150, 116, 88), verts=48), "glaze", rim=0.6, rimc=(0.8, 0.76, 0.64))
    pat(cyl("Tea", 0.04, 0.004, (0, 0, 0.09), rgb(140, 160, 70), verts=32), "mottle", amp=0.1)
    pat(lath("Saucer", [(0.0, 0.0), (0.07, 0.0), (0.075, 0.008), (0.0, 0.006)], (0.0, 0.0, -0.006), rgb(110, 80, 56), verts=40), "grain", axis="x")
    _plant_finish("yunomi")


def donburi3():
    """A donburi rice bowl: a deep porcelain bowl with an indigo wave pattern on white, a lid beside it, chopsticks
    resting across."""
    rnd = _plant_start(1514)
    pat(lath("Bowl", [(0.0, 0.0), (0.045, 0.0), (0.05, 0.012), (0.1, 0.07), (0.11, 0.1), (0.104, 0.102)], (0, 0, 0), rgb(240, 238, 230), verts=56),
        "glaze", rim=0.3, rimc=(0.3, 0.4, 0.7))
    for k_ in range(10):
        a = k_ * math.tau / 10
        _tube(f"Wave{k_}", [(math.cos(a) * 0.092, math.sin(a) * 0.092, 0.06), (math.cos(a + 0.3) * 0.098, math.sin(a + 0.3) * 0.098, 0.075)],
              [0.004, 0.003], rgb(50, 70, 140), ring=6)
    pat(lath("Lid", [(0.0, 0.03), (0.09, 0.0), (0.1, 0.004), (0.02, 0.04), (0.0, 0.042)], (0.13, 0.06, 0.0), rgb(240, 238, 230), verts=48), "glaze")
    for sx in (-1, 1):
        rod(f"Chop{sx}", (-0.12, sx * 0.01, 0.105), (0.12, sx * 0.012, 0.11), 0.004, rgb(120, 50, 40), wood=True)
    _plant_finish("donburi")


def sake_bottle3():
    """Sake: a tokkuri flask of white glazed stoneware with an indigo brushed band, and two small ochoko cups."""
    rnd = _plant_start(1515)
    pat(lath("Tokkuri", [(0.0, 0.0), (0.05, 0.0), (0.065, 0.04), (0.06, 0.1), (0.025, 0.15), (0.018, 0.19), (0.026, 0.2), (0.02, 0.205)],
             (0, 0, 0), rgb(240, 236, 226), verts=48), "glaze", rim=0.3, rimc=(0.6, 0.6, 0.7))
    cyl("Band", 0.0615, 0.018, (0, 0, 0.07), rgb(50, 70, 140), verts=48)
    for i, x in enumerate((0.1, 0.06)):
        pat(lath(f"Cup{i}", [(0.0, 0.0), (0.016, 0.0), (0.028, 0.03), (0.025, 0.032)], (x, -0.07 + i * 0.03, 0), rgb(240, 236, 226), verts=32),
            "glaze")
        cyl(f"Sake{i}", 0.024, 0.003, (x, -0.07 + i * 0.03, 0.026), rgb(236, 230, 200), verts=24)
    _plant_finish("sake_bottle")


def umeshu3():
    """Umeshu: a squat glass jar of amber plum wine with round green-gold ume floating in it, a cork lid and a paper
    label."""
    rnd = _plant_start(1516)
    pat(lath("Jar", [(0.0, 0.0), (0.075, 0.0), (0.085, 0.03), (0.085, 0.13), (0.05, 0.16), (0.045, 0.17)], (0, 0, 0), rgb(214, 150, 60), verts=48),
        "glaze", rim=0.5, rimc=(1.0, 0.9, 0.6))
    for i in range(7):
        a = rnd.uniform(0, math.tau)
        ball(f"Ume{i}", 0.02, (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.04 + i * 0.013), rgb(200, 170, 60), bump=0.05, seed=i)
    pat(cyl("Cork", 0.046, 0.03, (0, 0, 0.18), rgb(180, 140, 90)), "pores")
    pat(box("Label", (0.06, 0.004, 0.05), (0, -0.087, 0.08), rgb(244, 236, 214), bevel=0.001), "fibre")
    box("Ink", (0.004, 0.002, 0.03), (0, -0.09, 0.08), rgb(40, 30, 30), bevel=0.0)
    _plant_finish("umeshu")


def uchiwa3():
    """An uchiwa: a round paper fan on fine bamboo ribs spreading from its split bamboo handle, painted with a blue
    wave and a red sun."""
    rnd = _plant_start(1517)
    pts = [(math.cos(a) * 0.11, 0.14 + math.sin(a) * 0.1) for a in [i * math.tau / 40 for i in range(40)]]
    blade("Leaf", pts, 0.004, rgb(232, 236, 244), loc=(0, 0, 0.02), kind="fibre")
    for k_ in range(13):
        a = math.pi * (0.05 + 0.9 * k_ / 12)
        rod(f"Rib{k_}", (0.0, 0.002, 0.08), (math.cos(a) * 0.105, 0.002, 0.16 + math.sin(a) * 0.08), 0.0012, rgb(200, 170, 120), wood=True)
    blade("Wave", [(-0.1, 0.12), (0.1, 0.12), (0.1, 0.16), (0.05, 0.14), (0.0, 0.17), (-0.05, 0.14), (-0.1, 0.16)], 0.002, rgb(50, 90, 170),
          loc=(0, -0.004, 0.02), kind="mottle")
    ball("Sun", 0.022, (0.04, -0.005, 0.24), rgb(214, 50, 40), sc=(1, 0.15, 1))
    rod("Handle", (0.0, 0.0, 0.0), (0.0, 0.0, 0.09), 0.007, rgb(186, 150, 100), wood=True)
    _plant_finish("uchiwa")


def kite3():
    """A kite: a rectangular paper kite on a bamboo cross frame, painted with a bold warrior's face in red and black,
    a long tail of paper streamers and its string."""
    rnd = _plant_start(1518)
    pat(box("Paper", (0.18, 0.004, 0.24), (0, 0, 0.18), rgb(244, 232, 210), bevel=0.002, rot=(0.1, 0, 0)), "fibre")
    for a, b in (((-0.09, -0.006, 0.06), (0.09, -0.006, 0.3)), ((0.09, -0.006, 0.06), (-0.09, -0.006, 0.3))):
        rod(f"Spar{a[0]}", a, b, 0.003, rgb(200, 170, 110), wood=True)
    ball("Face", 0.06, (0, -0.01, 0.19), rgb(214, 60, 44), sc=(1, 0.1, 1.1))
    for sx in (-1, 1):
        _tube(f"Brow{sx}", [(sx * 0.01, -0.016, 0.22), (sx * 0.05, -0.016, 0.24)], [0.005, 0.003], rgb(20, 20, 20), ring=6)
        ball(f"Eye{sx}", 0.01, (sx * 0.025, -0.017, 0.2), rgb(250, 240, 220), sc=(1.2, 0.2, 0.8))
    _tube("Tail", [(0.0, 0.0, 0.06), (0.03, -0.01, 0.0), (-0.02, -0.01, -0.05)], [0.004, 0.003, 0.002], rgb(214, 60, 44), ring=6)
    _plant_finish("kite")


ALL.update({"wagasa": wagasa3, "janome": janome3, "omamori": omamori3, "ema": ema3, "omikuji": omikuji3, "daruma": daruma3,
            "kitsune_mask": kitsune_mask3, "hyottoko_mask": hyottoko_mask3, "kingyo_bowl": kingyo_bowl3, "furin": furin3,
            "chochin_lantern": chochin_lantern3, "andon_lamp": andon_lamp3, "yunomi": yunomi3, "donburi": donburi3,
            "sake_bottle": sake_bottle3, "umeshu": umeshu3, "uchiwa": uchiwa3, "kite": kite3})


# === D674 (the owner: "fishing like Hibi Town: the river's, lake's and sea's fish, creatures, junk too, drawn in the
# realistic style of our fish"): the 55 new catches. The fish are D303's real fish (fish2: a lofted body with its own
# profile, painted skin, membrane fins), each its own species; the creatures and the junk are built part by part in the
# same painted way. ==================================================================================================

SPECIES.update({
    # the river
    "ugui": dict(L=0.3, H=0.075, W=0.036, deep=0.5, stalk=0.22, front=0.55, top=0.56, back=rgb(84, 88, 70), mid=rgb(160, 160, 132),
                 belly=rgb(236, 228, 214), fin=rgb(176, 120, 90), fin_tip=rgb(214, 110, 80), scale=150.0, gill=0.8,
                 dorsal=(0.4, 0.58, 0.05), anal=(0.14, 0.3, 0.035)),
    "oikawa": dict(L=0.28, H=0.08, W=0.032, deep=0.5, stalk=0.2, front=0.5, top=0.55, back=rgb(70, 96, 110), mid=rgb(150, 176, 188),
                   belly=rgb(240, 236, 228), fin=rgb(214, 140, 110), fin_tip=rgb(230, 120, 96), scale=160.0, gill=0.8,
                   spots=rgb(120, 170, 190), dorsal=(0.38, 0.56, 0.05), anal=(0.08, 0.32, 0.06)),
    "dojo": dict(L=0.26, H=0.04, W=0.032, deep=0.55, stalk=0.6, front=0.4, rear=0.6, top=0.5, back=rgb(98, 82, 56),
                 mid=rgb(150, 128, 90), belly=rgb(210, 192, 150), fin=rgb(150, 124, 86), fin_tip=rgb(120, 96, 64), scale=260.0,
                 gill=0.88, spots=rgb(70, 56, 36), barbels=True, dorsal=(0.36, 0.48, 0.02), anal=(0.16, 0.26, 0.016)),
    "yamame": dict(L=0.3, H=0.08, W=0.036, deep=0.52, stalk=0.22, front=0.5, top=0.56, back=rgb(86, 92, 66), mid=rgb(176, 170, 140),
                   belly=rgb(240, 232, 220), fin=rgb(180, 160, 120), fin_tip=rgb(210, 190, 140), scale=170.0, gill=0.8,
                   spots=rgb(70, 80, 72), mark=(*rgb(220, 130, 120), 0.55), adipose=True, dorsal=(0.42, 0.6, 0.05),
                   anal=(0.12, 0.28, 0.035)),
    "kawamutsu": dict(L=0.3, H=0.08, W=0.036, deep=0.5, stalk=0.22, front=0.55, top=0.56, back=rgb(64, 74, 58), mid=rgb(130, 140, 110),
                      belly=rgb(230, 224, 200), fin=rgb(150, 140, 100), fin_tip=rgb(220, 160, 70), scale=150.0, gill=0.8,
                      lat=0.0, mark=(*rgb(40, 50, 60), 0.5), dorsal=(0.4, 0.58, 0.05), anal=(0.1, 0.3, 0.045)),
    "iwana": dict(L=0.34, H=0.085, W=0.04, deep=0.5, stalk=0.24, front=0.5, top=0.56, back=rgb(72, 78, 62), mid=rgb(130, 128, 104),
                  belly=rgb(226, 196, 160), fin=rgb(150, 120, 90), fin_tip=rgb(232, 230, 220), scale=220.0, gill=0.8,
                  spots=rgb(236, 230, 214), adipose=True, dorsal=(0.42, 0.6, 0.05), anal=(0.12, 0.28, 0.035)),
    "unagi": dict(L=0.46, H=0.065, W=0.05, deep=0.6, stalk=0.75, front=0.45, rear=0.4, top=0.5, back=rgb(46, 50, 36),
                  mid=rgb(90, 92, 62), belly=rgb(210, 200, 150), fin=rgb(80, 82, 56), fin_tip=rgb(60, 62, 42), scale=400.0,
                  scale_dark=0.2, gill=0.9, dorsal=(0.02, 0.6, 0.012), anal=(0.02, 0.48, 0.012)),
    "namazu": dict(L=0.42, H=0.085, W=0.07, deep=0.72, stalk=0.3, front=0.75, top=0.5, back=rgb(64, 62, 52), mid=rgb(110, 104, 88),
                   belly=rgb(214, 206, 186), fin=rgb(90, 84, 70), fin_tip=rgb(70, 64, 54), scale=500.0, scale_dark=0.1, gill=0.86,
                   spots=rgb(50, 48, 40), barbels=True, dorsal=(0.62, 0.7, 0.02), anal=(0.04, 0.5, 0.025)),
    "golden_ayu": dict(L=0.32, H=0.072, W=0.034, deep=0.55, stalk=0.2, front=0.5, top=0.55, back=rgb(176, 130, 40),
                       mid=rgb(236, 196, 90), belly=rgb(252, 240, 196), fin=rgb(232, 190, 80), fin_tip=rgb(255, 230, 140),
                       scale=170.0, gill=0.8, mark=(*rgb(255, 236, 150), 0.72), adipose=True, dorsal=(0.42, 0.6, 0.06),
                       anal=(0.12, 0.3, 0.035)),
    # the lake
    "funa": dict(L=0.3, H=0.12, W=0.05, deep=0.5, stalk=0.26, front=0.55, top=0.6, back=rgb(98, 96, 66), mid=rgb(170, 160, 112),
                 belly=rgb(230, 222, 186), fin=rgb(130, 120, 84), fin_tip=rgb(100, 92, 64), scale=95.0, gill=0.8, scale_dark=1.4,
                 dorsal=(0.22, 0.62, 0.04), anal=(0.12, 0.26, 0.035)),
    "wakasagi": dict(L=0.22, H=0.045, W=0.024, deep=0.52, stalk=0.2, front=0.5, top=0.55, back=rgb(130, 150, 140),
                     mid=rgb(200, 210, 206), belly=rgb(244, 244, 240), fin=rgb(200, 206, 200), fin_tip=rgb(230, 232, 228),
                     scale=240.0, gill=0.8, mark=(*rgb(170, 190, 200), 0.5), adipose=True, dorsal=(0.45, 0.58, 0.035),
                     anal=(0.14, 0.3, 0.025)),
    "moroko": dict(L=0.2, H=0.05, W=0.026, deep=0.52, stalk=0.24, front=0.55, top=0.56, back=rgb(110, 104, 80), mid=rgb(170, 164, 136),
                   belly=rgb(236, 230, 216), fin=rgb(180, 170, 140), fin_tip=rgb(210, 200, 170), scale=220.0, gill=0.8,
                   spots=rgb(90, 84, 70), barbels=True, dorsal=(0.42, 0.58, 0.035), anal=(0.16, 0.28, 0.025)),
    "hasu": dict(L=0.34, H=0.08, W=0.036, deep=0.5, stalk=0.2, front=0.45, top=0.55, back=rgb(70, 100, 110), mid=rgb(160, 186, 196),
                 belly=rgb(240, 240, 236), fin=rgb(190, 170, 150), fin_tip=rgb(220, 150, 120), scale=160.0, gill=0.78,
                 dorsal=(0.4, 0.56, 0.05), anal=(0.1, 0.34, 0.05)),
    "biwa_goby": dict(L=0.2, H=0.045, W=0.034, deep=0.65, stalk=0.38, front=0.7, top=0.5, back=rgb(110, 96, 70),
                      mid=rgb(160, 144, 110), belly=rgb(224, 214, 186), fin=rgb(150, 136, 104), fin_tip=rgb(190, 170, 130),
                      scale=220.0, gill=0.78, spots=rgb(80, 66, 46), dorsal=(0.2, 0.62, 0.03), anal=(0.12, 0.36, 0.022)),
    "nishikigoi": dict(L=0.38, H=0.115, W=0.056, deep=0.5, stalk=0.26, front=0.6, top=0.6, back=rgb(226, 90, 46),
                       mid=rgb(244, 236, 224), belly=rgb(250, 246, 238), fin=rgb(240, 232, 220), fin_tip=rgb(250, 244, 236),
                       scale=95.0, gill=0.8, scale_dark=0.6, spots=rgb(230, 80, 40), barbels=True, dorsal=(0.2, 0.62, 0.04),
                       anal=(0.12, 0.26, 0.04)),
    "biwamasu": dict(L=0.4, H=0.1, W=0.046, deep=0.5, stalk=0.22, front=0.5, top=0.56, back=rgb(90, 100, 100), mid=rgb(180, 186, 186),
                     belly=rgb(240, 238, 232), fin=rgb(150, 150, 140), fin_tip=rgb(110, 110, 104), scale=190.0, gill=0.8,
                     spots=rgb(70, 76, 80), mark=(*rgb(220, 150, 140), 0.55), adipose=True, dorsal=(0.42, 0.6, 0.06),
                     anal=(0.12, 0.28, 0.04)),
    "white_koi": dict(L=0.38, H=0.115, W=0.056, deep=0.5, stalk=0.26, front=0.6, top=0.6, back=rgb(250, 250, 248),
                      mid=rgb(248, 248, 246), belly=rgb(252, 252, 250), fin=rgb(246, 244, 240), fin_tip=rgb(252, 250, 248),
                      scale=95.0, gill=0.8, scale_dark=0.5, mark=(*rgb(220, 40, 40), 0.9), barbels=True, dorsal=(0.2, 0.62, 0.04),
                      anal=(0.12, 0.26, 0.04)),
    "lake_namazu": dict(L=0.5, H=0.1, W=0.085, deep=0.72, stalk=0.3, front=0.75, top=0.5, back=rgb(40, 40, 34), mid=rgb(80, 78, 64),
                        belly=rgb(200, 194, 176), fin=rgb(60, 58, 48), fin_tip=rgb(40, 38, 32), scale=500.0, scale_dark=0.1,
                        gill=0.86, spots=rgb(30, 30, 26), barbels=True, dorsal=(0.62, 0.7, 0.02), anal=(0.04, 0.5, 0.03)),
    # the sea
    "aji": dict(L=0.3, H=0.085, W=0.038, deep=0.5, stalk=0.16, front=0.5, top=0.56, back=rgb(90, 110, 106), mid=rgb(186, 196, 190),
                belly=rgb(240, 238, 230), fin=rgb(190, 180, 120), fin_tip=rgb(220, 210, 140), scale=200.0, gill=0.8, lat=0.0,
                dorsal=(0.3, 0.64, 0.05), anal=(0.1, 0.36, 0.035)),
    "iwashi": dict(L=0.24, H=0.055, W=0.03, deep=0.52, stalk=0.2, front=0.5, top=0.55, back=rgb(46, 76, 110), mid=rgb(170, 190, 204),
                   belly=rgb(244, 244, 242), fin=rgb(170, 180, 186), fin_tip=rgb(210, 216, 220), scale=220.0, gill=0.8,
                   mark=(*rgb(30, 40, 60), 0.6), dorsal=(0.42, 0.56, 0.035), anal=(0.12, 0.28, 0.025)),
    "saba": dict(L=0.34, H=0.075, W=0.042, deep=0.52, stalk=0.15, front=0.5, top=0.56, back=rgb(46, 90, 84), mid=rgb(150, 176, 170),
                 belly=rgb(240, 240, 236), fin=rgb(110, 130, 120), fin_tip=rgb(80, 96, 90), scale=300.0, gill=0.8,
                 spots=rgb(30, 50, 48), dorsal=(0.48, 0.66, 0.035), anal=(0.14, 0.3, 0.025)),
    "karei": dict(L=0.3, H=0.17, W=0.026, deep=0.5, stalk=0.2, front=0.5, top=0.5, back=rgb(120, 100, 70), mid=rgb(150, 128, 92),
                  belly=rgb(180, 156, 112), fin=rgb(140, 116, 80), fin_tip=rgb(170, 146, 104), scale=260.0, gill=0.8,
                  spots=rgb(90, 72, 46), dorsal=(0.08, 0.86, 0.025), anal=(0.08, 0.7, 0.025)),
    "kasago": dict(L=0.28, H=0.11, W=0.05, deep=0.6, stalk=0.26, front=0.7, top=0.58, back=rgb(150, 56, 40), mid=rgb(204, 96, 70),
                   belly=rgb(240, 196, 170), fin=rgb(196, 80, 60), fin_tip=rgb(230, 150, 120), scale=150.0, gill=0.72,
                   spots=rgb(110, 40, 30), spines=True, dorsal=(0.2, 0.74, 0.05), anal=(0.12, 0.3, 0.035)),
    "hirame": dict(L=0.4, H=0.2, W=0.03, deep=0.55, stalk=0.18, front=0.5, top=0.5, back=rgb(100, 90, 64), mid=rgb(136, 120, 86),
                   belly=rgb(170, 150, 108), fin=rgb(124, 108, 76), fin_tip=rgb(150, 132, 96), scale=280.0, gill=0.78,
                   spots=rgb(70, 62, 42), dorsal=(0.08, 0.86, 0.03), anal=(0.08, 0.7, 0.03)),
    "fugu": dict(L=0.28, H=0.13, W=0.11, deep=0.6, stalk=0.24, front=0.9, rear=1.0, top=0.55, back=rgb(120, 120, 96),
                 mid=rgb(190, 186, 150), belly=rgb(244, 242, 234), fin=rgb(200, 190, 140), fin_tip=rgb(230, 220, 170),
                 scale=600.0, scale_dark=0.1, gill=0.86, spots=rgb(60, 58, 50), dorsal=(0.26, 0.36, 0.03), anal=(0.2, 0.3, 0.03)),
    "buri": dict(L=0.42, H=0.1, W=0.05, deep=0.5, stalk=0.14, front=0.5, top=0.56, back=rgb(70, 96, 100), mid=rgb(190, 200, 196),
                 belly=rgb(246, 246, 242), fin=rgb(214, 190, 90), fin_tip=rgb(236, 210, 110), scale=300.0, gill=0.8, lat=0.12,
                 mark=(*rgb(226, 200, 80), 0.4), dorsal=(0.5, 0.66, 0.04), anal=(0.12, 0.3, 0.03)),
    "katsuo": dict(L=0.4, H=0.11, W=0.06, deep=0.52, stalk=0.12, front=0.5, top=0.56, back=rgb(40, 50, 80), mid=rgb(120, 136, 160),
                   belly=rgb(232, 236, 240), fin=rgb(60, 70, 96), fin_tip=rgb(40, 48, 70), scale=400.0, scale_dark=0.2, gill=0.8,
                   spots=rgb(60, 70, 96), dorsal=(0.5, 0.66, 0.05), anal=(0.12, 0.28, 0.03)),
    "maguro": dict(L=0.5, H=0.14, W=0.08, deep=0.52, stalk=0.1, front=0.5, top=0.56, back=rgb(26, 36, 66), mid=rgb(110, 126, 150),
                   belly=rgb(232, 236, 240), fin=rgb(220, 196, 80), fin_tip=rgb(240, 220, 110), scale=500.0, scale_dark=0.1,
                   gill=0.8, dorsal=(0.5, 0.68, 0.07), anal=(0.12, 0.3, 0.05)),
})

_NEW_FISH = ["ugui", "oikawa", "dojo", "yamame", "kawamutsu", "iwana", "unagi", "namazu", "golden_ayu", "funa", "wakasagi", "moroko",
             "hasu", "biwa_goby", "nishikigoi", "biwamasu", "white_koi", "lake_namazu", "aji", "iwashi", "saba", "karei", "kasago",
             "hirame", "fugu", "buri", "katsuo", "maguro"]


def _fish_maker(kind):
    def make():
        _plant_start(400 + _NEW_FISH.index(kind))
        sp = SPECIES[kind]
        fish2(kind, zc=0.02 + sp["H"] * 0.62)
        _plant_finish(kind)
    return make


ALL.update({k_: _fish_maker(k_) for k_ in _NEW_FISH})


# --- creatures -----------------------------------------------------------------------------------------------------

def _legs(name, at, n, length, c, spread=0.9, z=0.02, r=0.004, bend=0.4):
    """Jointed legs either side (a crab's, a prawn's): each two segments, the knee raised."""
    for side in (-1, 1):
        for i in range(n):
            a = (i - (n - 1) / 2) * spread / max(1, n - 1)
            hip = Vector(at) + Vector((a * 0.06, side * 0.03, z))
            knee = hip + Vector((a * length * 0.5, side * length * 0.55, length * bend))
            foot = knee + Vector((a * length * 0.6, side * length * 0.5, -length * (bend + 0.25)))
            rod(f"{name}Leg{side}{i}a", tuple(hip), tuple(knee), r, c)
            rod(f"{name}Leg{side}{i}b", tuple(knee), tuple(foot), r * 0.8, c)


def sawagani():
    """A freshwater crab: a wide red-orange shell, two claws held up, four legs each side, stalked eyes."""
    _plant_start(460)
    shell = rgb(196, 86, 46)
    pat(ball("Shell", 0.07, (0, 0, 0.05), shell, sc=(1.0, 1.25, 0.55), bump=0.02), "speckle", f=200.0, dark=tuple(Vector(shell) * 0.7))
    _legs("Crab", (0, 0, 0), 4, 0.08, tuple(Vector(shell) * 0.9), z=0.04)
    for side in (-1, 1):
        rod(f"Arm{side}", (0.05, side * 0.06, 0.05), (0.1, side * 0.1, 0.08), 0.008, shell)
        ball(f"Claw{side}", 0.026, (0.12, side * 0.11, 0.09), rgb(214, 100, 60), sc=(1.3, 0.8, 0.9))
        ball(f"Eye{side}", 0.009, (0.07, side * 0.025, 0.09), rgb(20, 16, 14))
    _plant_finish("sawagani")


def _prawn(name, colour, length, seed, stripes=None):
    """A prawn: a curved body of overlapping segments, the fan tail, long feelers and thin claws."""
    _plant_start(seed)
    segs = 8
    for i in range(segs):
        t = i / (segs - 1)
        a = t * 1.6
        x = math.cos(a) * length * 0.45 - length * 0.1
        z = 0.05 + math.sin(a) * length * 0.25
        r_ = length * (0.16 - 0.08 * t)
        c = colour if not stripes or i % 2 else stripes
        pat(ball(f"Shell{i}", r_, (x, 0, z), c, sc=(1.0, 0.85, 0.9)), "speckle", f=260.0, dark=tuple(Vector(c) * 0.7))
    ball("Fan", length * 0.06, (-length * 0.14, 0, 0.05 + length * 0.25), colour, sc=(0.4, 1.5, 1.0))
    head = Vector((length * 0.45 - length * 0.1, 0, 0.05))
    for side in (-1, 1):
        rod(f"Feeler{side}", tuple(head), tuple(head + Vector((length * 0.6, side * length * 0.25, length * 0.12))), 0.0015, colour,
            curve=True)
        rod(f"Claw{side}", tuple(head - Vector((0, 0, 0.01))), tuple(head + Vector((length * 0.5, side * length * 0.2, -0.02))), 0.003,
            colour)
        ball(f"Eye{side}", 0.006, tuple(head + Vector((0.01, side * 0.012, 0.012))), rgb(16, 14, 12))
    _legs(name, tuple(head - Vector((length * 0.2, 0, 0))), 4, 0.022, tuple(Vector(colour) * 0.85), z=0.03, r=0.0025)
    _plant_finish(name)


def tenagaebi():
    _prawn("tenagaebi", rgb(150, 136, 100), 0.26, 461)


def kurumaebi():
    _prawn("kurumaebi", rgb(214, 120, 86), 0.3, 462, stripes=rgb(80, 60, 50))


def kaeru():
    """A small tree frog: bright green, a pale throat, big round eyes, legs folded, toe pads."""
    _plant_start(463)
    g = rgb(96, 172, 70)
    pat(ball("Body", 0.06, (0, 0, 0.05), g, sc=(1.25, 1.0, 0.75), bump=0.01), "speckle", f=200.0, dark=tuple(Vector(g) * 0.8))
    ball("Throat", 0.04, (0.04, 0, 0.035), rgb(226, 230, 196), sc=(1.0, 1.2, 0.6))
    for side in (-1, 1):
        ball(f"Eye{side}", 0.018, (0.05, side * 0.035, 0.085), rgb(40, 36, 24))
        ball(f"Glint{side}", 0.005, (0.062, side * 0.04, 0.095), rgb(250, 250, 250))
        ball(f"Thigh{side}", 0.03, (-0.05, side * 0.05, 0.03), g, sc=(1.4, 0.8, 0.7))
        ball(f"Hand{side}", 0.014, (0.06, side * 0.045, 0.012), g, sc=(1.2, 1.0, 0.6))
        for j in range(3):
            ball(f"Toe{side}{j}", 0.006, (0.072 + j * 0.006, side * (0.04 + j * 0.008), 0.008), rgb(150, 200, 110))
    _plant_finish("kaeru")


def _turtle(name, shell_c, skin_c, size, seed, flippers=False, soft=False):
    """A turtle: a domed shell (plates, or soft and smooth), the head out front, four legs (or flippers), a short tail."""
    _plant_start(seed)
    dome = ball("Shell", size, (0, 0, size * 0.42), shell_c, sc=(1.25, 1.0, 0.5), bump=0.0 if soft else 0.02)
    pat(dome, "mottle" if soft else "speckle", f=60.0, dark=tuple(Vector(shell_c) * 0.7))
    if not soft:
        for i in range(5):
            a = i * math.tau / 5
            ball(f"Plate{i}", size * 0.3, (math.cos(a) * size * 0.55, math.sin(a) * size * 0.45, size * 0.62), shell_c,
                 sc=(1.0, 1.0, 0.3))
        ball("PlateTop", size * 0.32, (0, 0, size * 0.7), tuple(Vector(shell_c) * 1.1), sc=(1.0, 1.0, 0.3))
    ball("Head", size * 0.26, (size * 1.3, 0, size * 0.4), skin_c, sc=(1.4, 1.0, 0.9))
    for side in (-1, 1):
        ball(f"Eye{side}", size * 0.05, (size * 1.5, side * size * 0.12, size * 0.48), rgb(16, 14, 12))
        for front in (1, -1):
            if flippers:
                ball(f"Flipper{side}{front}", size * 0.3, (front * size * 0.7, side * size * 1.05, size * 0.2), skin_c,
                     sc=(1.8 if front > 0 else 1.0, 0.6, 0.18))
            else:
                ball(f"Leg{side}{front}", size * 0.16, (front * size * 0.75, side * size * 0.85, size * 0.12), skin_c, sc=(1.0, 1.0, 0.8))
    ball("Tail", size * 0.1, (-size * 1.3, 0, size * 0.25), skin_c, sc=(1.6, 0.8, 0.8))
    _plant_finish(name)


def suppon():
    _turtle("suppon", rgb(120, 118, 84), rgb(140, 136, 100), 0.09, 464, soft=True)


def ishigame():
    _turtle("ishigame", rgb(120, 96, 56), rgb(106, 100, 70), 0.085, 465)


def umigame():
    _turtle("umigame", rgb(110, 86, 52), rgb(130, 140, 110), 0.11, 466, flippers=True)


def sanshouo():
    """A giant salamander: a long, flat, wrinkled brown body, a broad flat head with tiny eyes, four stubby legs, a
    paddle tail; mottled darker all over."""
    _plant_start(467)
    skin = rgb(96, 80, 56)
    for i in range(9):
        t = i / 8
        r_ = 0.045 * (1.0 - 0.45 * abs(t - 0.35) * 2) if t < 0.7 else 0.045 * (1.0 - (t - 0.35)) * 0.9
        pat(ball(f"Body{i}", max(0.015, r_), (0.2 - t * 0.42, 0.01 * math.sin(t * 6), 0.03), skin, sc=(1.4, 1.2, 0.55), bump=0.015),
            "mottle", f=90.0, amp=0.18)
    ball("Head", 0.055, (0.22, 0, 0.03), skin, sc=(1.1, 1.3, 0.5), bump=0.01)
    for side in (-1, 1):
        ball(f"Eye{side}", 0.006, (0.25, side * 0.035, 0.05), rgb(20, 18, 14))
        for front in (1, -1):
            rod(f"Leg{side}{front}", (front * 0.1 + 0.02, side * 0.04, 0.02), (front * 0.12 + 0.02, side * 0.08, 0.005), 0.012, skin)
    _plant_finish("sanshouo")


def _snail(name, colour, size, seed, spiky=False):
    """A spiral shell: whorls wound to a point, the opening below, the turban's knobs."""
    _plant_start(seed)
    for i in range(6):
        t = i / 5
        r_ = size * (1.0 - t * 0.8)
        pat(ball(f"Whorl{i}", r_, (math.cos(t * 5) * size * 0.15 * t, math.sin(t * 5) * size * 0.15 * t, size * 0.6 + t * size * 1.1),
                 colour, sc=(1.0, 1.0, 0.7), bump=0.02), "speckle", f=120.0, dark=tuple(Vector(colour) * 0.65))
        if spiky:
            for j in range(6):
                a = j * math.tau / 6 + i
                rod(f"Knob{i}{j}", (math.cos(a) * r_ * 0.9, math.sin(a) * r_ * 0.9, size * 0.6 + t * size * 1.1),
                    (math.cos(a) * r_ * 1.35, math.sin(a) * r_ * 1.35, size * 0.6 + t * size * 1.1 + 0.01), 0.004, colour)
    ball("Opening", size * 0.5, (size * 0.6, 0, size * 0.4), rgb(214, 196, 160), sc=(0.6, 1.0, 1.0))
    _plant_finish(name)


def tanishi():
    _snail("tanishi", rgb(70, 66, 46), 0.05, 468)


def sazae():
    _snail("sazae", rgb(110, 100, 76), 0.065, 469, spiky=True)


def _bivalve(name, colour, size, seed, open_=0.0, inside=rgb(220, 214, 220), pearl=False):
    """Two shells hinged at the back (a mussel, an abalone's one), growth rings across them; open a little to show
    the nacre, a pearl in it."""
    _plant_start(seed)
    lower = ball("Shell", size, (0, 0, size * 0.25), colour, sc=(1.4, 1.0, 0.32), bump=0.01)
    pat(lower, "speckle", f=90.0, dark=tuple(Vector(colour) * 0.7))
    if open_ > 0:
        ball("Nacre", size * 0.9, (0, 0, size * 0.32), inside, sc=(1.3, 0.92, 0.12))
        top = ball("ShellTop", size, (-size * 0.2, 0, size * 0.55 + open_), colour, sc=(1.4, 1.0, 0.3))
        top.rotation_euler = (0, -0.5, 0)
    if pearl:
        pat(ball("Pearl", size * 0.26, (0.0, 0, size * 0.42), rgb(240, 236, 232)), "none")
    _plant_finish(name)


def ikechogai():
    _bivalve("ikechogai", rgb(70, 64, 50), 0.09, 470, open_=0.02)


def awabi():
    """An abalone: one ear-shaped shell, rough outside with a row of holes, the rainbow nacre showing at its rim."""
    _plant_start(471)
    shell = rgb(120, 100, 84)
    pat(ball("Shell", 0.1, (0, 0, 0.035), shell, sc=(1.35, 1.0, 0.38), bump=0.03), "mottle", f=60.0, amp=0.2)
    ball("Nacre", 0.095, (0.0, 0, 0.02), rgb(170, 200, 190), sc=(1.32, 0.98, 0.18))
    for i in range(6):
        ball(f"Hole{i}", 0.007, (-0.08 + i * 0.03, 0.06, 0.05), rgb(30, 26, 22))
    _plant_finish("awabi")


def marimo():
    """A moss ball: a soft round ball of fine green filaments, a little water shine."""
    rnd = _plant_start(472)
    b = pat(ball("Moss", 0.07, (0, 0, 0.07), rgb(60, 120, 56), bump=0.015), "mottle", f=200.0, amp=0.25)
    bpy.context.view_layer.update()
    grains("Fuzz", surface_points(b, 260, rnd), 0.004, rgb(90, 150, 70), rnd, jitter=0.2)
    _plant_finish("marimo")


def ika():
    """A squid: a long pale mantle with its two fins, big eyes, ten arms trailing, a pink-brown speckle."""
    _plant_start(473)
    skin = rgb(236, 222, 214)
    pat(ball("Mantle", 0.07, (-0.08, 0, 0.06), skin, sc=(2.3, 1.0, 0.85)), "speckle", f=200.0, dark=rgb(200, 120, 110))
    ball("Head", 0.04, (0.07, 0, 0.055), skin, sc=(1.0, 1.0, 0.9))
    for side in (-1, 1):
        ball(f"Fin{side}", 0.05, (-0.22, side * 0.045, 0.06), skin, sc=(1.0, 1.2, 0.15))
        ball(f"Eye{side}", 0.014, (0.07, side * 0.03, 0.06), rgb(30, 30, 40))
    for i in range(10):
        a = (i - 4.5) * 0.08
        rod(f"Arm{i}", (0.1, a * 0.2, 0.05), (0.18 + (0.05 if i in (3, 6) else 0), a * 0.6, 0.025 + (i % 3) * 0.008), 0.008, skin,
            curve=True)
    _plant_finish("ika")


def uni():
    """A sea urchin: a dark purple ball bristling with long spines all round."""
    rnd = _plant_start(474)
    pat(ball("Test", 0.06, (0, 0, 0.055), rgb(50, 30, 50), sc=(1.0, 1.0, 0.8)), "speckle", f=100.0)
    for i in range(90):
        a = rnd.uniform(0, math.tau)
        e = rnd.uniform(-0.2, 1.3)
        d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
        rod(f"Spine{i}", tuple(Vector((0, 0, 0.055)) + d * 0.05), tuple(Vector((0, 0, 0.055)) + d * 0.12), 0.0025, rgb(70, 40, 76))
    _plant_finish("uni")


# --- junk ------------------------------------------------------------------------------------------------------------

def zori():
    """A lost straw sandal: a woven sole, its red cloth thong, wet and a little bent."""
    _plant_start(480)
    pat(box("Sole", (0.22, 0.09, 0.014), (0, 0, 0.01), rgb(196, 170, 110), bevel=0.02, rot=(0, 0.06, 0.1)), "fibre")
    for side in (-1, 1):
        rod(f"Strap{side}", (0.05, 0.0, 0.02), (-0.02, side * 0.04, 0.02), 0.005, rgb(180, 50, 44), curve=True)
    ball("Knot", 0.008, (0.05, 0, 0.022), rgb(180, 50, 44))
    _plant_finish("zori")


def driftwood():
    """Driftwood: a pale silvery branch worn smooth, a stub of a side branch, the grain showing."""
    _plant_start(481)
    rod("Wood", (-0.2, 0.0, 0.03), (0.2, 0.03, 0.04), 0.03, rgb(186, 176, 158), wood=True)
    rod("Branch", (0.05, 0.01, 0.04), (0.12, 0.09, 0.06), 0.014, rgb(176, 166, 150), wood=True)
    _plant_finish("driftwood")


def broken_kasa():
    """A broken paper umbrella: its red oiled paper torn, ribs bent out, the bamboo handle snapped."""
    _plant_start(482)
    canopy = ball("Paper", 0.16, (0, 0, 0.05), rgb(186, 60, 46), sc=(1.0, 1.0, 0.25))
    pat(canopy, "fibre")
    for i in range(12):
        a = i * math.tau / 12
        bend = 0.03 if i % 4 == 0 else 0.0
        rod(f"Rib{i}", (0, 0, 0.09), (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.04 + bend), 0.002, rgb(160, 130, 80))
    rod("Handle", (0, 0, 0.07), (0.12, -0.05, 0.02), 0.007, rgb(170, 140, 90), wood=True)
    _plant_finish("broken_kasa")


def koban():
    """A gold koban: an oval coin of soft gold, hammered across in fine lines, its stamps."""
    _plant_start(483)
    coin = ball("Coin", 0.08, (0, 0, 0.012), rgb(232, 196, 90), sc=(1.4, 0.85, 0.12))
    pat(coin, "metal")
    for i in range(7):
        box(f"Line{i}", (0.002, 0.11, 0.002), (-0.06 + i * 0.02, 0, 0.022), rgb(196, 156, 60), bevel=0.0005)
    for s_ in (-1, 1):
        cyl(f"Stamp{s_}", 0.014, 0.003, (s_ * 0.06, 0, 0.024), rgb(180, 140, 50), verts=16)
    _plant_finish("koban")


def old_geta():
    """An old wooden clog: a grey-worn block, two teeth under it, its frayed cloth thong."""
    _plant_start(484)
    box("Board", (0.22, 0.1, 0.022), (0, 0, 0.05), rgb(150, 128, 98), bevel=0.01)
    for x in (-0.06, 0.06):
        box(f"Tooth{x}", (0.02, 0.09, 0.035), (x, 0, 0.02), rgb(130, 110, 84), bevel=0.004)
    for side in (-1, 1):
        rod(f"Strap{side}", (0.06, 0.0, 0.065), (-0.02, side * 0.045, 0.065), 0.005, rgb(70, 60, 80), curve=True)
    _plant_finish("old_geta")


def lost_kanzashi():
    """A lost hairpin: a slim lacquered pin, a cluster of tiny silk flowers and a dangle of beads."""
    _plant_start(485)
    rod("Pin", (-0.17, 0.0, 0.015), (0.08, 0.0, 0.02), 0.004, rgb(60, 30, 26))
    for i in range(5):
        a = i * math.tau / 5
        ball(f"Petal{i}", 0.018, (0.11 + math.cos(a) * 0.022, math.sin(a) * 0.022, 0.03), rgb(236, 140, 160), sc=(1.0, 1.0, 0.4))
    ball("Centre", 0.01, (0.11, 0, 0.035), rgb(240, 210, 100))
    for j in range(4):
        ball(f"Bead{j}", 0.006, (0.11, 0.04 + j * 0.014, 0.012), rgb(220, 60, 60) if j % 2 else rgb(240, 230, 220))
    _plant_finish("lost_kanzashi")


def broken_lantern():
    """A sunken paper lantern: its frame squashed, the paper torn and stained, the dark wooden top."""
    _plant_start(486)
    body = ball("Paper", 0.08, (0, 0, 0.07), rgb(226, 196, 150), sc=(1.0, 1.0, 0.8), bump=0.03)
    pat(body, "fibre")
    for i in range(5):
        cyl(f"Rib{i}", 0.081 * math.sin(math.pi * (0.2 + i * 0.15)), 0.003, (0, 0, 0.02 + i * 0.024), rgb(110, 80, 50), verts=24)
    cyl("Top", 0.035, 0.016, (0, 0, 0.135), rgb(50, 36, 26))
    cyl("Base", 0.035, 0.012, (0, 0, 0.012), rgb(50, 36, 26))
    _plant_finish("broken_lantern")


def pearl():
    """A lake pearl: a round lustrous pearl sitting in its open mussel, the nacre's rainbow sheen."""
    _bivalve("pearl", rgb(80, 72, 56), 0.08, 487, open_=0.03, pearl=True)


def kelp_tangle():
    """A tangle of kelp: long dark olive ribbons, wet and twisted, a few holdfast roots."""
    rnd = _plant_start(488)
    for i in range(6):
        a = rnd.uniform(0, math.tau)
        leaf(f"Kelp{i}", (0, 0, 0.02), a, 0.1, rnd.uniform(0.18, 0.28), 0.05, rgb(70, 76, 36), bend=0.6)
    for i in range(5):
        rod(f"Root{i}", (0, 0, 0.02), (rnd.uniform(-0.04, 0.04), rnd.uniform(-0.04, 0.04), 0.0), 0.003, rgb(96, 80, 50))
    _plant_finish("kelp_tangle")


def ukidama():
    """A glass fishing float: a sea-green glass ball, bubbles in it, held in its knotted rope net."""
    _plant_start(489)
    g = ball("Glass", 0.08, (0, 0, 0.08), rgb(110, 180, 160))
    pat(g, "none")
    for i in range(6):
        a = i * math.pi / 6
        for s_ in range(9):  # (each cord over the ball: short straight pieces round it)
            t0, t1 = s_ / 9 * math.pi, (s_ + 1) / 9 * math.pi
            p0 = Vector((math.cos(a) * math.sin(t0), math.sin(a) * math.sin(t0), math.cos(t0))) * 0.083 + Vector((0, 0, 0.08))
            p1 = Vector((math.cos(a) * math.sin(t1), math.sin(a) * math.sin(t1), math.cos(t1))) * 0.083 + Vector((0, 0, 0.08))
            rod(f"Net{i}_{s_}", tuple(p0), tuple(p1), 0.004, rgb(150, 120, 76))
    rod("Loop", (0, 0, 0.16), (0.02, 0, 0.2), 0.003, rgb(186, 160, 106), curve=True)
    _plant_finish("ukidama")


def old_anchor():
    """An old iron anchor: the shank, the curved arms with their flukes, the ring, rust and a crust of barnacles."""
    _plant_start(490)
    iron = rgb(96, 80, 66)
    rod("Shank", (0, 0, 0.03), (0, 0, 0.24), 0.012, iron)
    for side in (-1, 1):
        rod(f"Arm{side}", (0, 0, 0.03), (side * 0.1, 0, 0.09), 0.011, iron, curve=True)
        ball(f"Fluke{side}", 0.025, (side * 0.11, 0, 0.1), iron, sc=(0.6, 0.3, 1.0))
    rod("Stock", (0, -0.08, 0.21), (0, 0.08, 0.21), 0.008, rgb(110, 90, 70))
    cyl("Ring", 0.025, 0.008, (0, 0, 0.26), iron, rot=(math.pi / 2, 0, 0))
    for i in range(10):
        ball(f"Barnacle{i}", 0.007, (0.012 * ((i % 3) - 1), 0.01, 0.06 + i * 0.016), rgb(214, 206, 190))
    _plant_finish("old_anchor")


def treasure_box():
    """A sunken treasure chest: dark wood bound in iron, its lid ajar, gold coins and a string of pearls spilling."""
    rnd = _plant_start(491)
    box("Box", (0.22, 0.14, 0.1), (0, 0, 0.05), rgb(96, 64, 40), bevel=0.006)
    lid = box("Lid", (0.22, 0.14, 0.04), (-0.03, 0, 0.13), rgb(96, 64, 40), bevel=0.01, rot=(0, -0.5, 0))
    for x in (-0.08, 0.0, 0.08):
        box(f"Hoop{x}", (0.014, 0.145, 0.105), (x, 0, 0.05), rgb(70, 66, 60), bevel=0.002)
    for i in range(14):
        cyl(f"Coin{i}", 0.014, 0.003, (rnd.uniform(-0.08, 0.12), rnd.uniform(-0.05, 0.08), 0.1 + rnd.uniform(0, 0.02)),
            rgb(236, 196, 80), verts=16, rot=(rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 0))
    for j in range(8):
        ball(f"Pearl{j}", 0.008, (0.1 + j * 0.012, -0.06 + j * 0.006, 0.03 + abs(j - 4) * 0.008), rgb(244, 240, 236))
    _plant_finish("treasure_box")


ALL.update({"sawagani": sawagani, "tenagaebi": tenagaebi, "kurumaebi": kurumaebi, "kaeru": kaeru, "suppon": suppon,
            "ishigame": ishigame, "umigame": umigame, "sanshouo": sanshouo, "tanishi": tanishi, "sazae": sazae,
            "ikechogai": ikechogai, "awabi": awabi, "marimo": marimo, "ika": ika, "uni": uni, "zori": zori, "driftwood": driftwood,
            "broken_kasa": broken_kasa, "koban": koban, "old_geta": old_geta, "lost_kanzashi": lost_kanzashi,
            "broken_lantern": broken_lantern, "pearl": pearl, "kelp_tangle": kelp_tangle, "ukidama": ukidama,
            "old_anchor": old_anchor, "treasure_box": treasure_box})
# --- D677 (the owner: "the catches' art isn't realistic like the crops, trees and our fish: make them look real") ---

def _limb(name, pts, r0, r1, c, dark):
    """A jointed limb: tapering segments through the points, each joint a darker knuckle."""
    n = len(pts) - 1
    for i in range(n):
        ra = r0 + (r1 - r0) * i / n
        rb = r0 + (r1 - r0) * (i + 1) / n
        cp.stem(f"{name}{i}", tuple(pts[i]), tuple(pts[i + 1]), ra, rb, c, verts=10, curve=False)
        o = cp.PARTS[-1][0]
        o["vgrad"] = [*dark, *c, min(pts[i].z, pts[i + 1].z) - ra, max(pts[i].z, pts[i + 1].z) + ra]
        pat(o, "speckle", f=320.0, dark=tuple(Vector(dark) * 0.9), seed=i)
        if 0 < i:
            ball(f"{name}Knuckle{i}", ra * 1.05, tuple(pts[i]), dark, segs=12)


def sawagani2():
    """A freshwater crab, sideways on: a broad, slightly squared shell domed in the middle with its grooves and a
    crenellated front, deep red-orange above fading to cream below; two big pincers, each two fingers (the lower fixed,
    the upper hinged) with dark tips; four jointed walking legs a side, bent at the knee, tapering to points; stalked
    eyes."""
    _plant_start(560)
    shell, dark, pale = rgb(186, 74, 38), rgb(120, 40, 22), rgb(238, 214, 176)
    body = ball("Shell", 0.07, (0, 0, 0.055), shell, sc=(1.0, 1.28, 0.5), bump=0.015)
    body["vgrad"] = [*pale, *shell, 0.03, 0.075]
    pat(body, "speckle", f=220.0, dark=dark)
    for side in (-1, 1):  # (the H-shaped grooves and the notched front edge)
        rod(f"Groove{side}", (0.0, side * 0.03, 0.082), (0.035, side * 0.06, 0.075), 0.0018, dark, curve=True)
        for k_ in range(3):
            ball(f"Notch{side}{k_}", 0.008, (0.06 - k_ * 0.012, side * (0.055 + k_ * 0.012), 0.06), shell, sc=(1.0, 1.0, 0.6))
    for side in (-1, 1):
        for i in range(4):  # (walking legs: hip, raised knee, tip on the ground)
            x = 0.03 - i * 0.025
            hip = Vector((x, side * 0.075, 0.05))
            knee = Vector((x - 0.01 * i, side * 0.13, 0.085))
            ankle = Vector((x - 0.02 * i, side * 0.17, 0.04))
            tip = Vector((x - 0.025 * i, side * 0.185, 0.004))
            _limb(f"Leg{side}{i}", [hip, knee, ankle, tip], 0.009, 0.003, shell, dark)
        arm0 = Vector((0.06, side * 0.05, 0.05))
        arm1 = Vector((0.1, side * 0.085, 0.07))
        _limb(f"Arm{side}", [arm0, arm1], 0.011, 0.012, shell, dark)
        palm = ball(f"Palm{side}", 0.026, (0.13, side * 0.095, 0.075), shell, sc=(1.4, 0.75, 0.9), bump=0.01)
        palm["vgrad"] = [*pale, *shell, 0.05, 0.1]
        pat(palm, "speckle", f=260.0, dark=dark)
        base = Vector((0.16, side * 0.095, 0.072))
        cp.stem(f"FixedFinger{side}", tuple(base), tuple(base + Vector((0.045, side * 0.004, -0.012))), 0.009, 0.002, shell, verts=10)
        cp.stem(f"MovingFinger{side}", tuple(base + Vector((0, 0, 0.012))), tuple(base + Vector((0.04, side * 0.006, 0.016))), 0.008, 0.002,
                shell, verts=10)
        ball(f"Tip{side}", 0.004, tuple(base + Vector((0.045, side * 0.004, -0.012))), rgb(40, 24, 18))
        rod(f"EyeStalk{side}", (0.065, side * 0.022, 0.075), (0.075, side * 0.026, 0.1), 0.004, shell)
        ball(f"Eye{side}", 0.008, (0.077, side * 0.026, 0.104), rgb(18, 14, 12))
    _plant_finish("sawagani")


def _scute_shell(size, shell_c, seams, soft=False):
    """A carapace: a dome, its scutes laid on it as low six-sided plates in rings (the centre row, the side rows, the
    marginal ring), each with its growth rings and darker seams; a soft-shell's smooth leathery dome instead."""
    dome = ball("Carapace", size, (0, 0, size * 0.36), shell_c, sc=(1.25, 1.0, 0.48), bump=0.0 if soft else 0.008)
    dome["vgrad"] = [*seams, *shell_c, 0.0, size * 0.85]
    pat(dome, "mottle" if soft else "speckle", f=70.0, amp=0.15, dark=tuple(Vector(shell_c) * 0.7))
    if soft:
        return
    rings = [(0.0, 1, 0.0), (0.42, 6, 0.0), (0.82, 12, 0.26)]
    for rr, n, off in rings:
        for k_ in range(n):
            a = k_ * math.tau / n + off
            x, y = math.cos(a) * size * rr * 1.2, math.sin(a) * size * rr
            # (height on the dome at that point)
            z = size * 0.36 + size * 0.48 * math.sqrt(max(0.0, 1.0 - (x / (size * 1.25)) ** 2 - (y / size) ** 2))
            # (each plate lies on the dome: tilted to its slope only, never spun after: D677)
            nx = x / (size * 1.25)
            ny = y / size
            plate = cyl(f"Scute{rr}_{k_}", size * (0.26 if rr < 0.8 else 0.17), size * 0.025, (x, y, z - size * 0.01), shell_c, verts=6,
                        rot=(-math.asin(max(-0.95, min(0.95, ny))) * 0.85, math.asin(max(-0.95, min(0.95, nx))) * 0.85, 0.0))
            plate["vgrad"] = [*seams, *tuple(Vector(shell_c) * 1.12), z - size * 0.03, z + size * 0.03]
            pat(plate, "speckle", f=160.0, dark=seams, seed=k_)


def _turtle2(name, shell_c, skin_c, size, seed, flippers=False, soft=False):
    _plant_start(seed)
    seams = tuple(Vector(shell_c) * 0.55)
    _scute_shell(size, shell_c, seams, soft)
    skin_dark = tuple(Vector(skin_c) * 0.7)
    neck = [Vector((size * 0.95, 0, size * 0.32)), Vector((size * 1.25, 0, size * 0.4))]
    _limb("Neck", neck, size * 0.15, size * 0.13, skin_c, skin_dark)
    head = ball("HeadSkin", size * 0.17, (size * 1.38, 0, size * 0.43), skin_c, sc=(1.5, 1.0, 0.85), bump=0.005)
    pat(head, "speckle", f=300.0, dark=skin_dark)
    if soft:  # (the soft-shell's snorkel snout)
        cp.stem("Snout", (size * 1.6, 0, size * 0.44), (size * 1.75, 0, size * 0.45), size * 0.05, size * 0.025, skin_c, verts=10)
    for side in (-1, 1):
        ball(f"Eye{side}", size * 0.035, (size * 1.5, side * size * 0.1, size * 0.5), rgb(14, 12, 10))
        ball(f"Glint{side}", size * 0.01, (size * 1.52, side * size * 0.11, size * 0.52), rgb(250, 250, 250))
        for front in (1, -1):
            hip = Vector((front * size * 0.6, side * size * 0.75, size * 0.25))
            if flippers:
                fl = ball(f"Flipper{side}{front}", size * 0.32, tuple(hip + Vector((front * size * 0.15, side * size * 0.3, -size * 0.12))),
                          skin_c, sc=(1.9 if front > 0 else 1.1, 0.55, 0.14))
                fl.rotation_euler = (0, 0, side * front * 0.5)
                pat(fl, "speckle", f=180.0, dark=skin_dark)
            else:
                _limb(f"Leg{side}{front}", [hip, hip + Vector((front * size * 0.12, side * size * 0.22, -size * 0.12)),
                                             hip + Vector((front * size * 0.2, side * size * 0.3, -size * 0.24))], size * 0.11, size * 0.08,
                      skin_c, skin_dark)
                for c_ in range(3):
                    ball(f"Claw{side}{front}{c_}", size * 0.02,
                         tuple(hip + Vector((front * size * (0.24 + c_ * 0.03), side * size * (0.3 + c_ * 0.02), -size * 0.25))), rgb(60, 50, 36))
    cp.stem("Tail", (-size * 1.05, 0, size * 0.25), (-size * 1.3, 0, size * 0.18), size * 0.07, size * 0.02, skin_c, verts=10)
    _plant_finish(name)


def suppon2():
    _turtle2("suppon", rgb(118, 116, 80), rgb(136, 132, 98), 0.09, 564, soft=True)


def ishigame2():
    _turtle2("ishigame", rgb(124, 98, 58), rgb(110, 104, 72), 0.085, 565)


def umigame2():
    _turtle2("umigame", rgb(112, 84, 50), rgb(128, 136, 104), 0.11, 566, flippers=True)


def koban2():
    """A gold koban: a tall oval of soft hammered gold with a raised rim, fine hammered grooves across its face (goza-me),
    two stamped seals and a little wear; warm gold graded light to deep."""
    _plant_start(583)
    gold, deep = rgb(226, 182, 76), rgb(150, 104, 36)
    coin = cyl("Coin", 0.1, 0.012, (0, 0, 0.008), gold, verts=48)
    coin.scale = (1.35, 0.8, 1.0)
    coin["vgrad"] = [*deep, *gold, 0.0, 0.016]
    pat(coin, "metal")
    rim = cyl("Rim", 0.102, 0.004, (0, 0, 0.016), deep, verts=48)
    rim.scale = (1.35, 0.8, 1.0)
    face = cyl("Face", 0.093, 0.004, (0, 0, 0.017), gold, verts=48)
    face.scale = (1.35, 0.8, 1.0)
    pat(face, "metal")
    for i in range(15):  # (the hammered grooves)
        x = -0.11 + i * 0.0157
        hgt = 0.075 * math.sqrt(max(0.0, 1.0 - (x / 0.125) ** 2))
        box(f"Groove{i}", (0.0022, hgt * 2, 0.0015), (x, 0, 0.0195), deep, bevel=0.0006)
    for sx in (-1, 1):  # (two round seals stamped top and bottom)
        seal = cyl(f"Seal{sx}", 0.016, 0.003, (0, sx * 0.045, 0.021), tuple(Vector(gold) * 1.08), verts=24)
        pat(seal, "metal")
        ball(f"SealMark{sx}", 0.007, (0, sx * 0.045, 0.023), deep, sc=(1.0, 1.0, 0.3))
    _plant_finish("koban")


ALL.update({"sawagani": sawagani2, "suppon": suppon2, "ishigame": ishigame2, "umigame": umigame2, "koban": koban2})
def _gloss_parts(prefixes, g):
    for o_, _ in cp.PARTS:
        if o_.name.startswith(prefixes):
            o_["gloss"] = g


NEW_CATCHES = _NEW_FISH + ["sawagani", "tenagaebi", "kurumaebi", "kaeru", "suppon", "ishigame", "umigame", "sanshouo", "tanishi",
                           "sazae", "ikechogai", "awabi", "marimo", "ika", "uni", "zori", "driftwood", "broken_kasa", "koban",
                           "old_geta", "lost_kanzashi", "broken_lantern", "pearl", "kelp_tangle", "ukidama", "old_anchor",
                           "treasure_box"]

# === D678 (the owner: "not enough detail: compare with the real ones and redraw them all, make them look as real as
# possible"): every creature and junk catch rebuilt from real shapes: lofted bodies along their own paths, true spiral
# shells, ridged valves, jointed limbs, dense meshes painted with the real surfaces. =====================================

def _mesh_obj(name, verts, faces, c, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    for f in me.polygons:
        f.use_smooth = smooth
    me.materials.append(M())
    return P(o, c)


def tube(name, pts, prof, c, ring=20, steps=None, shape=None, caps=True, rough=0.0, gloss=0.0):
    """A smooth body lofted along a path (a list of points, smoothed): `prof(t)` gives its half width and half height at
    t (0 the start .. 1 the end); `shape(t, a)` may push the surface in or out (segments, wrinkles, ridges). The section
    keeps its width level (its height up): a body lying on the ground."""
    pts = [Vector(p_) for p_ in pts]
    n = steps or max(24, len(pts) * 10)
    # a Catmull-Rom curve through the points
    def at(t):
        f = t * (len(pts) - 1)
        i = min(int(f), len(pts) - 2)
        u = f - i
        p0, p1, p2, p3 = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u)
    verts, faces = [], []
    for i in range(n + 1):
        t = i / n
        p_ = at(t)
        tan = (at(min(1.0, t + 0.01)) - at(max(0.0, t - 0.01))).normalized()
        side = tan.cross(Vector((0, 0, 1)))
        if side.length < 1e-4:
            side = Vector((0, 1, 0))
        side.normalize()
        up = side.cross(tan).normalized()
        w, h = prof(t)
        for j in range(ring):
            a = j / ring * math.tau
            k_ = 1.0 + (shape(t, a) if shape else 0.0)
            if rough:  # (D679: skin is never perfectly smooth: fine bumps of two sizes)
                q = Vector((t * 37.0, math.cos(a) * 3.1, math.sin(a) * 3.1))
                k_ += rough * (noise.noise(q * 4.0) * 0.6 + noise.noise(q * 13.0) * 0.4)
            verts.append(p_ + side * math.cos(a) * w * k_ + up * math.sin(a) * h * k_)
    for i in range(n):  # (D678: wound so the faces look outward)
        for j in range(ring):
            a_, b_ = i * ring + j, i * ring + (j + 1) % ring
            faces.append([a_, a_ + ring, b_ + ring, b_])
    if caps:
        for end, i in ((0, 0), (1, n)):
            ctr = len(verts)
            verts.append(at(float(end)))
            for j in range(ring):
                a_, b_ = i * ring + j, i * ring + (j + 1) % ring
                faces.append([a_, b_, ctr] if end == 0 else [b_, a_, ctr])
    o = _mesh_obj(name, verts, faces, c)
    if gloss:
        o["gloss"] = gloss
    return o


def spiral_shell(name, c, turns=4.5, r0=0.006, grow=0.11, drop=0.9, tube_k=0.55, loc=(0, 0, 0), knobs=0.0, seed=0, res=26):
    """A gastropod's shell, as it grows: a tube winding round an axis and down it, widening each turn (`grow` per
    radian), its whorls touching; the last whorl ends in the open aperture. `knobs`: the turban's spines along the
    shoulder."""
    verts, faces = [], []
    N = int(turns * 40)
    for i in range(N + 1):
        th = i / N * turns * math.tau
        R = r0 * math.exp(grow * th)
        rt = R * tube_k
        ctr = Vector((math.cos(th) * R, math.sin(th) * R, -drop * R * 1.6))
        out = Vector((math.cos(th), math.sin(th), 0))
        for j in range(res):
            a = j / res * math.tau
            bump = 0.0
            if knobs and math.sin(a) > 0.2:  # (the shoulder: spines in a row, one every so often)
                bump = knobs * max(0.0, math.sin(th * 1.5)) ** 8 * max(0.0, math.sin(a)) ** 3
            ridge = 0.04 * math.sin(th * 14.0) ** 2  # (growth lines across each whorl)
            r_ = rt * (1.0 + bump + ridge)
            verts.append(ctr + out * math.cos(a) * r_ + Vector((0, 0, 1)) * math.sin(a) * r_)
    for i in range(N):
        for j in range(res):
            a_, b_ = i * res + j, i * res + (j + 1) % res
            faces.append([a_, a_ + res, b_ + res, b_])
    o = _mesh_obj(name, verts, faces, c)
    o.location = loc
    return o


def valve(name, c, L=0.12, W=0.08, D=0.025, loc=(0, 0, 0), ridges=40.0, skew=0.25, flip=False, rot=(0, 0, 0)):
    """One half of a bivalve's shell: an oval dome, its hinge (the umbo) pushed toward one end, growth ridges in rings
    round the umbo."""
    verts, faces = [], []
    R, A = 22, 40
    umbo = Vector((-L * skew, 0, 0))
    verts.append(Vector((umbo.x, 0, D * (1.05 if not flip else -1.05))))
    for i in range(1, R + 1):
        r = i / R
        for j in range(A):
            a = j / A * math.tau
            x = umbo.x + math.cos(a) * L * 0.5 * r + L * skew * r
            y = math.sin(a) * W * 0.5 * r
            dome = D * (1.0 - r * r) ** 0.8
            dome *= 1.0 + 0.06 * math.sin(r * ridges) ** 2  # (the rings of growth)
            verts.append(Vector((x, y, -dome if flip else dome)))
    for j in range(A):
        faces.append([0, 1 + j, 1 + (j + 1) % A] if not flip else [0, 1 + (j + 1) % A, 1 + j])
    for i in range(R - 1):
        for j in range(A):
            a_, b_ = 1 + i * A + j, 1 + i * A + (j + 1) % A
            faces.append([a_, a_ + A, b_ + A, b_] if not flip else [a_, b_, b_ + A, a_ + A])
    o = _mesh_obj(name, verts, faces, c)
    o.location = loc
    o.rotation_euler = rot
    o.modifiers.new("T", "SOLIDIFY").thickness = 0.003
    return o


def _vg(o, lo, hi, z0, z1):
    o["vgrad"] = [*lo, *hi, z0, z1]
    return o


# --- the prawns -----------------------------------------------------------------------------------------------------

def _prawn3(name, base, band, seed, L=0.3, clawed=False):
    """A prawn side on, the way it lies: the smooth carapace with its saw-edged rostrum and the eye on its stalk, the
    abdomen's six segments arching down (each its own overlapping plate), the fan tail; five pairs of slender jointed
    walking legs (the river prawn's second pair very long, with pincers), the swimmerets under the abdomen, two long
    whip feelers and two short ones."""
    _plant_start(seed)
    dark = tuple(Vector(base) * 0.6)
    pale = tuple(Vector(base).lerp(Vector((0.95, 0.93, 0.88)), 0.45))
    # the body's path: head (+x) to tail, arching
    path = [(L * 0.42, 0, 0.06), (L * 0.18, 0, 0.068), (-L * 0.05, 0, 0.07), (-L * 0.24, 0, 0.058), (-L * 0.38, 0, 0.038),
            (-L * 0.46, 0, 0.022)]
    def prof(t):
        w = L * (0.075 if t < 0.35 else 0.075 * (1.0 - (t - 0.35) * 0.95))
        return w, w * 1.15
    def seg(t, a):  # (the abdomen's plates: each overlapping the next, a ridge at its back edge)
        if t < 0.38:
            return 0.0
        u = (t - 0.38) / 0.62 * 6.0
        return 0.07 * (u - math.floor(u)) ** 2
    body = tube("Shell", path, prof, base, ring=28, steps=120, shape=seg, rough=0.012)
    _vg(body, pale, base, 0.02, 0.1)
    if band:
        pat(body, "chitin", f=600.0, bands=[[x_, 0.008, *band] for x_ in (0.02, 0.06, 0.1, 0.14)], cx=0.0, w=0.02, z0=0.04, h=0.05)
    else:
        pat(body, "chitin", f=600.0, cx=0.0, w=0.02, z0=0.04, h=0.05, hi=tuple(Vector(base) * 1.6))
    # rostrum: a thin blade with teeth along its top
    rb = Vector((L * 0.44, 0, 0.075))
    cp.stem("Rostrum", tuple(rb), tuple(rb + Vector((L * 0.2, 0, 0.012))), 0.004, 0.0015, base, verts=8, curve=False)
    for k_ in range(6):
        cp.stem(f"Tooth{k_}", tuple(rb + Vector((L * 0.03 * k_, 0, 0.004))), tuple(rb + Vector((L * 0.03 * k_ + 0.004, 0, 0.011))),
                0.0012, 0.0005, base, verts=6, curve=False)
    for side in (-1, 1):  # (the eye on its stalk)
        cp.stem(f"EyeStalk{side}", (L * 0.42, side * 0.012, 0.075), (L * 0.46, side * 0.028, 0.082), 0.004, 0.004, base, verts=8)
        pat(ball(f"Eye{side}", 0.008, (L * 0.47, side * 0.031, 0.083), rgb(18, 16, 14)), "none")
        pat(ball(f"EyeGlint{side}", 0.002, (L * 0.475, side * 0.035, 0.087), rgb(240, 240, 240)), "none")
        # feelers: two long whips, two short with their flat scale
        whip = [Vector((L * 0.45, side * 0.012, 0.065))]
        for k_ in range(1, 9):
            whip.append(whip[-1] + Vector((L * 0.11, side * L * 0.02 * k_ * 0.4, -0.004 + 0.002 * k_)))
        for k_ in range(8):
            cp.stem(f"Whip{side}{k_}", tuple(whip[k_]), tuple(whip[k_ + 1]), 0.0022 * (1 - k_ / 9) + 0.0008, 0.0008, base, verts=6, curve=False)
        cp.stem(f"Scale{side}", (L * 0.45, side * 0.018, 0.06), (L * 0.6, side * 0.03, 0.058), 0.006, 0.002, pale, verts=8)
        # walking legs: hip under the carapace, knee, foot
        for i in range(5):
            x = L * (0.3 - i * 0.06)
            long_ = clawed and i == 1
            reach = L * (0.42 if long_ else 0.12)
            hip = Vector((x, side * 0.014, 0.035))
            knee = hip + Vector((reach * 0.45, side * 0.022, -0.004 + (0.03 if long_ else 0.0)))
            foot = knee + Vector((reach * 0.55, side * 0.01, -0.03 if not long_ else 0.0))
            _limb(f"Leg{side}{i}", [hip, knee, foot], 0.0028 if not long_ else 0.004, 0.0015, base, dark)
            if long_ or (not clawed and i < 2):
                for f_ in (-1, 1):
                    cp.stem(f"Pincer{side}{i}{f_}", tuple(foot), tuple(foot + Vector((0.018 if long_ else 0.008, 0, f_ * 0.004))),
                            0.0026 if long_ else 0.0014, 0.0008, base, verts=6, curve=False)
        for i in range(5):  # (swimmerets under the abdomen)
            x = -L * (0.05 + i * 0.07)
            cp.stem(f"Swim{side}{i}", (x, side * 0.01, 0.035), (x - 0.006, side * 0.016, 0.018), 0.0025, 0.001, pale, verts=6)
    # the tail fan: a middle spike and two pairs of paddles
    t0 = Vector((-L * 0.46, 0, 0.022))
    for k_, (dy, ln) in enumerate(((0.0, 0.05), (0.018, 0.045), (-0.018, 0.045), (0.032, 0.04), (-0.032, 0.04))):
        fan = ball(f"Fan{k_}", ln * 0.5, tuple(t0 + Vector((-ln * 0.5, dy, -0.006))), base if k_ == 0 else band or base,
                   sc=(1.0, 0.36, 0.08))
        fan.rotation_euler = (0, 0.25, math.atan2(dy, -ln) + math.pi)
        pat(fan, "rays", ox=t0.x, oz=t0.z, n=60.0)
    _plant_finish(name)


def tenagaebi3():
    _prawn3("tenagaebi", rgb(132, 120, 86), None, 661, L=0.3, clawed=True)


def kurumaebi3():
    _prawn3("kurumaebi", rgb(214, 170, 140), (*rgb(96, 70, 80),), 662, L=0.32)


# --- the frog -------------------------------------------------------------------------------------------------------

def kaeru3():
    """A Japanese tree frog sitting: a smooth rounded body sloping from the head, leaf-green above, a dark brown stripe
    from the nostril through the eye to the shoulder, a creamy white throat and belly; big domed eyes with gold irises
    and a horizontal pupil, the eardrum behind; the hind legs folded (thigh, shin, long foot) with round toe pads, the
    front legs short with four toes."""
    _plant_start(663)
    g, belly, stripe = rgb(88, 158, 62), rgb(232, 230, 200), rgb(76, 60, 40)
    path = [(-0.06, 0, 0.042), (-0.02, 0, 0.05), (0.03, 0, 0.052), (0.065, 0, 0.044), (0.085, 0, 0.034)]
    def prof(t):
        w = 0.042 * math.sin(math.pi * min(1.0, 0.12 + t * 0.92)) ** 0.6
        return w, w * 0.82
    body = tube("Body", path, prof, g, ring=40, steps=90, rough=0.02)
    _vg(body, belly, g, 0.02, 0.05)
    pat(body, "speckle", f=380.0, dark=tuple(Vector(g) * 0.75))
    for side in (-1, 1):
        for k_, (x_, z_) in enumerate(((0.078, 0.045), (0.05, 0.05), (0.03, 0.046))):  # (the dark stripe on its skin)
            st = ball(f"Stripe{side}{k_}", 0.012, (x_, side * (0.03 + 0.004 * k_), z_), stripe, sc=(1.4, 0.25, 0.4))
            pat(st, "speckle", f=400.0)
        eye = ball(f"EyeDome{side}", 0.016, (0.06, side * 0.027, 0.07), g, sc=(1.0, 1.0, 0.9))
        pat(eye, "speckle", f=300.0)
        pat(ball(f"Iris{side}", 0.0125, (0.064, side * 0.036, 0.072), rgb(196, 160, 70), sc=(0.8, 0.6, 0.8)), "speckle", f=900.0,
            dark=rgb(120, 90, 40))
        pat(ball(f"Pupil{side}", 0.007, (0.068, side * 0.041, 0.073), rgb(10, 8, 8), sc=(0.5, 0.4, 0.35)), "none")
        pat(ball(f"Glint{side}", 0.0025, (0.07, side * 0.043, 0.079), rgb(250, 250, 250)), "none")
        pat(ball(f"Drum{side}", 0.006, (0.035, side * 0.036, 0.052), tuple(Vector(stripe) * 1.3), sc=(1.0, 0.3, 1.0)), "none")
        # hind leg folded: thigh forward along the body, shin back, long foot forward on the ground
        hip = Vector((-0.045, side * 0.03, 0.035))
        kn = Vector((0.0, side * 0.048, 0.03))
        an = Vector((-0.04, side * 0.055, 0.01))
        _limb(f"Hind{side}", [hip, kn, an], 0.013, 0.007, g, tuple(Vector(g) * 0.8))
        toe_root = an + Vector((0.015, 0, -0.004))
        cp.stem(f"Foot{side}", tuple(an), tuple(toe_root), 0.006, 0.005, g, verts=8)
        for t_ in range(5):
            a = -0.6 + t_ * 0.3
            tip = toe_root + Vector((math.cos(a) * 0.026, side * math.sin(a) * 0.02 + side * 0.008, -0.002))
            cp.stem(f"Toe{side}{t_}", tuple(toe_root), tuple(tip), 0.0025, 0.002, g, verts=6)
            pat(ball(f"Pad{side}{t_}", 0.0034, tuple(tip), tuple(Vector(g) * 1.15)), "none")
        sh = Vector((0.05, side * 0.03, 0.03))
        hand = Vector((0.07, side * 0.038, 0.004))
        _limb(f"Arm{side}", [sh, sh + Vector((0.01, side * 0.008, -0.014)), hand], 0.007, 0.005, g, tuple(Vector(g) * 0.8))
        for t_ in range(4):
            a = -0.5 + t_ * 0.33
            tip = hand + Vector((math.cos(a) * 0.014, side * (math.sin(a) * 0.012 + 0.004), 0.0))
            cp.stem(f"Finger{side}{t_}", tuple(hand), tuple(tip), 0.0018, 0.0016, g, verts=6)
            pat(ball(f"FPad{side}{t_}", 0.0026, tuple(tip), tuple(Vector(g) * 1.15)), "none")
    pat(ball("Throat", 0.026, (0.068, 0, 0.026), belly, sc=(1.0, 1.2, 0.55)), "speckle", f=500.0)
    rod("Mouth", (0.086, -0.02, 0.036), (0.086, 0.02, 0.036), 0.0012, stripe, curve=True)
    _plant_finish("kaeru")


# --- the salamander -------------------------------------------------------------------------------------------------

def sanshouo3():
    """A Japanese giant salamander: a long, low, flattened body, the head broad and flat with tiny eyes set far forward
    and a wide mouth, loose wrinkled folds of skin along each flank, four stubby legs with blunt toes splayed, the tail
    flattened sideways into a paddle; brown mottled with black blotches, its skin warty."""
    _plant_start(664)
    skin, blot = rgb(104, 86, 58), (0.18, 0.15, 0.10)
    path = [(0.22, 0.0, 0.022), (0.16, 0.004, 0.026), (0.07, -0.01, 0.028), (-0.03, 0.008, 0.026), (-0.12, -0.006, 0.022),
            (-0.2, 0.01, 0.02), (-0.27, 0.0, 0.02)]
    def prof(t):
        if t < 0.18:
            w = 0.05 + 0.01 * math.sin(t / 0.18 * math.pi / 2)
            return w, w * 0.4
        if t < 0.62:
            return 0.058, 0.026
        u = (t - 0.62) / 0.38
        return 0.046 * (1.0 - 0.75 * u) * 0.75, 0.024 + 0.012 * math.sin(u * math.pi)  # (the tail: narrow, deep)
    def folds(t, a):
        side = abs(math.cos(a))
        return 0.08 * side ** 3 * (0.5 + 0.5 * math.sin(t * 90.0)) * (1.0 if 0.18 < t < 0.62 else 0.0) \
            + 0.03 * noise.noise(Vector((t * 40, a * 3, 0.5)))
    body = tube("Body", path, prof, skin, ring=44, steps=180, shape=folds, rough=0.06)
    pat(body, "speckle", f=140.0, dark=blot)
    for side in (-1, 1):
        pat(ball(f"Eye{side}", 0.004, (0.2, side * 0.03, 0.032), rgb(20, 18, 14)), "none")
        for front, x in ((1, 0.13), (-1, -0.08)):
            hip = Vector((x, side * 0.04, 0.02))
            el = hip + Vector((front * 0.012, side * 0.022, -0.006))
            ft = el + Vector((front * 0.006, side * 0.012, -0.012))
            _limb(f"Leg{side}{front}", [hip, el, ft], 0.011, 0.008, skin, tuple(Vector(skin) * 0.7))
            for t_ in range(4 if front > 0 else 5):
                a = -0.7 + t_ * 0.45
                cp.stem(f"Toe{side}{front}{t_}", tuple(ft), tuple(ft + Vector((math.cos(a) * 0.011 * front, side * (0.006 + math.sin(a) * 0.006), -0.001))),
                        0.0035, 0.003, skin, verts=6)
    rod("Mouth", (0.25, -0.032, 0.016), (0.25, 0.032, 0.016), 0.0016, (0.2, 0.15, 0.1), curve=True)
    _plant_finish("sanshouo")


# --- shells -----------------------------------------------------------------------------------------------------------

def tanishi3():
    """A pond snail (tanishi): a tall dark olive-brown conical shell of five rounded whorls with fine growth lines, the
    apex worn pale; the round aperture closed by its horny operculum, the soft grey foot just showing."""
    _plant_start(665)
    c = rgb(78, 70, 46)
    sh = spiral_shell("Shell", c, turns=5.0, r0=0.0035, grow=0.105, drop=0.7, tube_k=0.62)
    rmax = 0.0035 * math.exp(0.105 * 5.0 * math.tau)
    sh.location = (0, 0, 0.7 * 1.6 * rmax + rmax * 0.62)  # (standing on its last whorl, the point up)
    sh.rotation_euler = (0.35, 0, 0)
    _vg(sh, tuple(Vector(c) * 0.8), tuple(Vector(c) * 1.25), 0.0, 0.12)  # (dark olive, the point a little worn)
    pat(sh, "ridges", f=900.0, hinge=(0, 0, 0.12))
    _plant_finish("tanishi")


def sazae3():
    """A turban shell (sazae): heavy and rough, dark greenish-brown, its whorls stepped, a row of curved hollow spines
    standing along the shoulder of the last whorls, a pale pearly lip at the aperture."""
    _plant_start(666)
    c = rgb(98, 92, 70)
    turns, r0, grow, drop, tk = 3.4, 0.009, 0.12, 0.55, 0.66
    sh = spiral_shell("Shell", c, turns=turns, r0=r0, grow=grow, drop=drop, tube_k=tk, res=40)
    rmax = r0 * math.exp(grow * turns * math.tau)
    sh.location = (0, 0, drop * 1.6 * rmax + rmax * tk)
    sh.rotation_euler = (0.3, 0, 0)
    _vg(sh, tuple(Vector(c) * 0.75), tuple(Vector(c) * 1.15), 0.0, 0.12)
    pat(sh, "speckle", f=180.0, dark=(0.22, 0.24, 0.18))
    bpy.context.view_layer.update()
    mw = sh.matrix_world
    spine_c = tuple(Vector(c) * 0.9)
    for k_ in range(14):  # (the spines on the shoulder of the last one and a half whorls)
        th = (turns - 1.5) * math.tau + k_ / 14 * 1.5 * math.tau
        R = r0 * math.exp(grow * th)
        rt = R * tk
        ctr = Vector((math.cos(th) * R, math.sin(th) * R, -drop * R * 1.6))
        out = Vector((math.cos(th), math.sin(th), 0))
        a = 1.05  # (the shoulder: up and out)
        root = ctr + out * math.cos(a) * rt + Vector((0, 0, 1)) * math.sin(a) * rt
        tip = root + (out * 0.8 + Vector((0, 0, 0.6))).normalized() * rt * 0.8
        cp.stem(f"Spine{k_}", tuple(mw @ root), tuple(mw @ tip), rt * 0.16, rt * 0.05, spine_c, verts=8)
        _vg(cp.PARTS[-1][0], tuple(Vector(c) * 0.6), (0.62, 0.6, 0.5), (mw @ root).z, (mw @ tip).z)
    _plant_finish("sazae")


def ikechogai3():
    """A pearl mussel (ikechogai): a long flattened oval shell, dark olive-brown and glossy with close growth rings,
    lying a little open to show the nacre inside, white with blue and pink lustre."""
    _plant_start(667)
    c = rgb(70, 64, 40)
    low = valve("Valve", c, L=0.2, W=0.1, D=0.022, loc=(0, 0, 0.022), ridges=55.0, skew=0.3, flip=True)
    _vg(low, (0.2, 0.18, 0.1), c, 0.0, 0.03)
    pat(low, "ridges", f=700.0, hinge=(-0.06, 0, 0.02))
    nac = valve("Nacre", rgb(226, 222, 232), L=0.19, W=0.093, D=0.018, loc=(0, 0, 0.024), ridges=0.0, skew=0.3, flip=True)
    pat(nac, "speckle", f=200.0, dark=(0.74, 0.8, 0.9))
    up = valve("ValveTop", c, L=0.2, W=0.1, D=0.022, loc=(-0.06, 0, 0.03), ridges=55.0, skew=0.3, rot=(0, -0.35, 0))
    _vg(up, c, (0.42, 0.38, 0.22), 0.03, 0.09)
    pat(up, "ridges", f=700.0, hinge=(-0.09, 0, 0.03))
    _plant_finish("ikechogai")


def pearl3():
    """A lake pearl: a round lustrous pearl, pale with a pink-silver sheen, sitting in the open mussel's nacre."""
    _plant_start(668)
    c = rgb(70, 64, 40)
    low = valve("Valve", c, L=0.18, W=0.1, D=0.022, loc=(0, 0, 0.022), ridges=55.0, skew=0.3, flip=True)
    pat(low, "ridges", f=700.0, hinge=(-0.05, 0, 0.02))
    nac = valve("Nacre", rgb(230, 226, 236), L=0.17, W=0.093, D=0.018, loc=(0, 0, 0.024), ridges=0.0, skew=0.3, flip=True)
    pat(nac, "speckle", f=200.0, dark=(0.76, 0.82, 0.92))
    up = valve("ValveTop", c, L=0.18, W=0.1, D=0.022, loc=(-0.07, 0, 0.034), ridges=55.0, skew=0.3, rot=(0, -0.7, 0))
    pat(up, "ridges", f=700.0, hinge=(-0.09, 0, 0.03))
    pr = ball("Pearl", 0.022, (0.02, 0, 0.042), rgb(246, 240, 236), segs=48)
    _vg(pr, (0.86, 0.8, 0.84), (1.0, 0.98, 0.96), 0.02, 0.065)
    pat(pr, "none")
    pat(ball("PearlGlint", 0.006, (0.026, -0.008, 0.058), rgb(255, 255, 255)), "none")
    _plant_finish("pearl")


def awabi3():
    """An abalone: one ear-shaped shell, a low oval dome with its spire tucked at one end, rough reddish-brown with
    spiral ridges and a crust of tiny growths, a curving row of raised respiratory holes along one side; under its rim
    the rainbow nacre shows."""
    _plant_start(669)
    c = rgb(132, 96, 70)
    nac = valve("Nacre", rgb(150, 196, 196), L=0.215, W=0.155, D=0.006, loc=(0, 0, 0.004), ridges=0.0, skew=0.4)
    pat(nac, "speckle", f=120.0, dark=(0.72, 0.6, 0.78))
    sh = valve("Shell", c, L=0.2, W=0.145, D=0.05, loc=(0, 0, 0.008), ridges=70.0, skew=0.42)
    _vg(sh, (0.36, 0.24, 0.18), c, 0.0, 0.06)
    pat(sh, "ridges", f=500.0, hinge=(-0.084, 0.0, 0.05))
    for i in range(8):  # (the holes, along one side, from the spire outward)
        t = i / 7
        x = -0.07 + t * 0.15
        y = 0.04 + 0.012 * math.sin(t * math.pi)
        r = 1.0 - ((x - 0.0) / 0.1) ** 2 - (y / 0.0725) ** 2
        z = 0.008 + 0.05 * max(0.0, r) ** 0.8
        pat(cyl(f"HoleRim{i}", 0.0055, 0.006, (x, y, z), tuple(Vector(c) * 1.1), verts=16), "speckle", f=300.0)
        pat(cyl(f"Hole{i}", 0.0032, 0.007, (x, y, z + 0.001), rgb(30, 22, 20), verts=12), "none")
    _plant_finish("awabi")


def uni3():
    """A purple sea urchin: a flattened dome of a test, its ten bands of pores, bristling all over with long tapering
    spines, purple-black, paler at their tips, the shortest at the top."""
    rnd = _plant_start(670)
    test = ball("Test", 0.055, (0, 0, 0.045), rgb(60, 30, 56), sc=(1.0, 1.0, 0.72), segs=48)
    pat(test, "speckle", f=420.0, dark=(0.12, 0.06, 0.12))
    for i in range(260):
        u = rnd.uniform(-0.25, 1.0)
        a = rnd.uniform(0, math.tau)
        d = Vector((math.cos(a) * math.sqrt(1 - u * u), math.sin(a) * math.sqrt(1 - u * u), u))
        root = Vector((0, 0, 0.045)) + Vector((d.x * 0.055, d.y * 0.055, d.z * 0.04))
        ln = 0.06 + 0.05 * (1.0 - max(0.0, u)) + rnd.uniform(-0.01, 0.01)
        cp.stem(f"Spine{i}", tuple(root), tuple(root + d * ln), 0.0026, 0.0007, rgb(74, 34, 72), verts=6, curve=False)
        _vg(cp.PARTS[-1][0], (0.24, 0.1, 0.24), (0.62, 0.42, 0.62), root.z, root.z + d.z * ln + 0.001)
    _plant_finish("uni")


def marimo3():
    """A marimo moss ball: a soft sphere of fine green filaments: its surface tufted all over (tiny bumps of every size),
    darker green in the hollows, lighter at the tips, a wet glint."""
    _plant_start(671)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=6, radius=0.065, location=(0, 0, 0.066))
    o = bpy.context.active_object
    o.name = "Moss"
    for v in o.data.vertices:
        d = v.co.normalized()
        tuft = 0.5 * noise.noise(d * 18.0) + 0.3 * noise.noise(d * 45.0) + 0.2 * noise.noise(d * 110.0)
        v.co = d * 0.065 * (1.0 + 0.07 * tuft)
    for f in o.data.polygons:
        f.use_smooth = True
    o.data.materials.append(M())
    P(o, rgb(62, 118, 52))
    pat(o, "speckle", f=900.0, dark=(0.12, 0.26, 0.1))
    pat(ball("Glint", 0.01, (-0.025, -0.04, 0.1), rgb(200, 230, 190), sc=(1.0, 0.5, 0.7)), "none")
    _plant_finish("marimo")


def ika3():
    """A spear squid (yari-ika): a long tapering mantle, translucent white flushed with red-brown speckles of
    chromatophores, the two triangular fins at its tip; the head with big silver-ringed eyes; eight arms with rows of
    suckers and two longer tentacles ending in clubs."""
    _plant_start(672)
    skin = rgb(232, 214, 206)
    path = [(0.08, 0, 0.04), (0.0, 0, 0.042), (-0.09, 0, 0.04), (-0.17, 0, 0.034), (-0.22, 0, 0.028)]
    def prof(t):
        w = 0.032 * (1.0 - t ** 1.6 * 0.85)
        return w, w * 0.95
    mantle = tube("Mantle", path, prof, skin, ring=36, steps=110, rough=0.008)
    pat(mantle, "speckle", f=260.0, dark=(0.62, 0.34, 0.3))
    for side in (-1, 1):
        fin = ball(f"Fin{side}", 0.045, (-0.18, side * 0.03, 0.03), skin, sc=(1.0, 0.75, 0.08))
        fin.rotation_euler = (0, 0, side * 0.35)
        pat(fin, "speckle", f=300.0, dark=(0.7, 0.42, 0.38))
        pat(ball(f"EyeRing{side}", 0.014, (0.1, side * 0.022, 0.045), rgb(200, 200, 206)), "none")
        pat(ball(f"Eye{side}", 0.009, (0.102, side * 0.029, 0.046), rgb(16, 14, 22)), "none")
    head = tube("Head", [(0.08, 0, 0.04), (0.11, 0, 0.04), (0.125, 0, 0.038)], lambda t: (0.024, 0.022), skin, ring=24)
    pat(head, "speckle", f=280.0, dark=(0.62, 0.34, 0.3))
    for i in range(10):
        a = (i - 4.5) / 4.5
        long_ = i in (2, 7)
        ln = 0.16 if long_ else 0.075
        pts = [Vector((0.125, a * 0.014, 0.035 + (i % 2) * 0.006))]
        for k_ in range(1, 6):
            pts.append(pts[-1] + Vector((ln / 5, a * 0.012, -0.004 + 0.001 * k_)))
        for k_ in range(5):
            w = 0.0045 * (1 - k_ / 6) + 0.001
            cp.stem(f"Arm{i}{k_}", tuple(pts[k_]), tuple(pts[k_ + 1]), w, w * 0.85, skin, verts=8, curve=False)
            pat(cp.PARTS[-1][0], "speckle", f=400.0, dark=(0.66, 0.38, 0.34))
            if not long_ or k_ >= 3:
                pat(ball(f"Sucker{i}{k_}", w * 0.5, tuple(pts[k_].lerp(pts[k_ + 1], 0.5) - Vector((0, 0, w * 0.8))), rgb(244, 232, 226), segs=8), "none")
        if long_:
            pat(ball(f"Club{i}", 0.008, tuple(pts[-1]), skin, sc=(1.8, 0.8, 0.6)), "speckle", f=400.0, dark=(0.66, 0.38, 0.34))
    _plant_finish("ika")


# --- the junk ---------------------------------------------------------------------------------------------------------

def zori3():
    """A lost straw zori: a flat oval sole of tightly braided rice straw in rows (each row a twisted rope), worn and
    damp-darkened at the heel, a little warped; the thong of red cloth twisted and knotted at the toe."""
    _plant_start(673)
    straw = rgb(196, 168, 106)
    for r_ in range(9):  # (rows of braid across the sole)
        y = -0.045 + r_ * 0.0112
        half = 0.105 * math.sqrt(max(0.05, 1.0 - (y / 0.05) ** 2))
        braid = tube(f"Braid{r_}", [(-half, y, 0.008), (0.0, y, 0.0095 + 0.001 * math.sin(r_)), (half, y, 0.008)],
                     lambda t: (0.006, 0.0045), straw, ring=12, steps=50, shape=lambda t, a: 0.12 * math.sin(t * 60.0 + a) ** 2)
        _vg(braid, (0.5, 0.42, 0.26), straw, 0.0, 0.012)
        pat(braid, "fibre")
    red, dark_red = rgb(186, 48, 40), rgb(120, 26, 24)
    for side in (-1, 1):
        tube(f"Strap{side}", [(0.07, 0, 0.014), (0.04, side * 0.02, 0.03), (-0.01, side * 0.04, 0.026), (-0.03, side * 0.046, 0.012)],
             lambda t: (0.0045, 0.004), red, ring=12, steps=40, shape=lambda t, a: 0.15 * math.sin(t * 40 + a * 2) ** 2)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
    pat(ball("Knot", 0.008, (0.07, 0, 0.016), dark_red, sc=(1.0, 1.0, 0.7)), "fibre", weave=True)
    _plant_finish("zori")


def driftwood3():
    """Driftwood: a weathered branch worn silver-grey by the water, its bark long gone, the grain standing out in
    ridges, a broken stub of a side branch and a knot, the ends rounded."""
    _plant_start(674)
    c = rgb(178, 170, 154)
    path = [(-0.22, -0.01, 0.024), (-0.1, 0.012, 0.03), (0.02, -0.006, 0.032), (0.14, 0.01, 0.028), (0.22, 0.0, 0.022)]
    grain = lambda t, a: 0.06 * math.sin(a * 9.0 + t * 6.0) ** 2 + 0.05 * noise.noise(Vector((t * 30.0, a, 0.3)))
    w = tube("Wood", path, lambda t: (0.026 * (1.0 - 0.3 * t), 0.024 * (1.0 - 0.3 * t)), c, ring=36, steps=160, shape=grain, rough=0.03)
    _vg(w, (0.5, 0.48, 0.44), c, 0.0, 0.05)
    pat(w, "grain", axis="x")
    b = tube("Branch", [(0.04, -0.004, 0.034), (0.08, 0.04, 0.05), (0.1, 0.07, 0.054)], lambda t: (0.012 * (1 - 0.4 * t), 0.011 * (1 - 0.4 * t)),
             c, ring=18, steps=40, shape=grain)
    pat(b, "grain", axis="y")
    pat(ball("Knot", 0.012, (-0.08, 0.0, 0.052), tuple(Vector(c) * 0.7), sc=(1.0, 1.0, 0.4)), "ridges", f=900.0, hinge=(-0.08, 0, 0.052))
    _plant_finish("driftwood")


def broken_kasa3():
    """A broken wagasa: the oiled paper canopy in red, half closed and crumpled, one panel torn away showing the bamboo
    ribs, a few ribs snapped and sticking out; the white central ring, the bamboo shaft snapped with splinters."""
    _plant_start(675)
    paper, rib = rgb(178, 56, 44), rgb(176, 146, 96)
    n = 24
    top = Vector((0, 0, 0.1))
    for i in range(n):
        a0, a1 = i / n * math.tau, (i + 1) / n * math.tau
        torn = i in (5, 6, 7)
        r_out = 0.16 if i % 7 else 0.13
        droop = 0.05 + 0.012 * math.sin(i * 1.7)
        if not torn:
            p0 = top
            p1 = Vector((math.cos(a0) * r_out, math.sin(a0) * r_out, top.z - droop))
            p2 = Vector((math.cos(a1) * r_out, math.sin(a1) * r_out, top.z - droop))
            mid = (p1 + p2) / 2 + Vector((0, 0, 0.012))
            o = _mesh_obj(f"Paper{i}", [p0, p1, mid, p2], [[0, 1, 2], [0, 2, 3]], paper, smooth=False)
            o.modifiers.new("T", "SOLIDIFY").thickness = 0.0015
            _vg(o, tuple(Vector(paper) * 0.7), paper, top.z - 0.06, top.z)
            pat(o, "fibre")
        tip = Vector((math.cos(a0) * (0.17 if i % 6 else 0.2), math.sin(a0) * (0.17 if i % 6 else 0.2), top.z - droop - 0.004))
        cp.stem(f"Rib{i}", tuple(top), tuple(tip), 0.0022, 0.0016, rib, verts=6, curve=False)
    pat(cyl("Ring", 0.022, 0.012, (0, 0, 0.1), rgb(236, 228, 210), verts=24), "fibre")
    pat(cyl("Cap", 0.012, 0.02, (0, 0, 0.115), rgb(40, 30, 24), verts=16), "none")
    cp.stem("Shaft", (0, 0, 0.1), (0.1, -0.05, 0.03), 0.006, 0.006, rib, verts=10, curve=False)
    for k_ in range(4):
        cp.stem(f"Splinter{k_}", (0.1, -0.05, 0.03), (0.11 + 0.008 * k_, -0.052 + 0.004 * k_, 0.022 + 0.004 * (k_ % 2)), 0.0018, 0.0005,
                rgb(210, 186, 140), verts=5, curve=False)
    _plant_finish("broken_kasa")


def old_geta3():
    """An old geta: a block of paulownia wood worn grey-brown, its grain showing, rounded at the corners and scuffed at
    the toe; two tall teeth under it; the hanao thong of faded indigo velvet, its knot at the front hole."""
    _plant_start(676)
    wood, dark = rgb(150, 128, 98), rgb(96, 78, 56)
    board = box("Board", (0.22, 0.095, 0.02), (0, 0, 0.055), wood, bevel=0.01)
    _vg(board, dark, wood, 0.045, 0.066)
    pat(board, "grain", axis="x")
    for x in (-0.06, 0.055):
        t_ = box(f"Tooth{x}", (0.018, 0.09, 0.04), (x, 0, 0.025), tuple(Vector(wood) * 0.9), bevel=0.004)
        _vg(t_, dark, wood, 0.0, 0.045)
        pat(t_, "grain", axis="y")
    ind = rgb(54, 60, 92)
    for side in (-1, 1):
        tube(f"Hanao{side}", [(0.075, 0, 0.066), (0.04, side * 0.03, 0.086), (-0.01, side * 0.046, 0.08), (-0.03, side * 0.047, 0.066)],
             lambda t: (0.006, 0.005), ind, ring=14, steps=40)
        pat(cp.PARTS[-1][0], "fibre", weave=True)
    pat(ball("Knot", 0.007, (0.075, 0, 0.068), tuple(Vector(ind) * 0.7)), "fibre")
    _plant_finish("old_geta")


def broken_lantern3():
    """A sunken chochin: the paper lantern's ribbed body half collapsed, its washi stained and torn open on one side,
    the bamboo rings showing through, a black lacquered cap and base, a little mud."""
    rnd = _plant_start(677)
    paper = rgb(226, 200, 156)
    def prof(t):
        w = 0.07 * math.sin(math.pi * (0.12 + t * 0.76))
        return w, w * (0.85 if t < 0.5 else 0.7)
    def ribs(t, a):
        dent = -0.25 * max(0.0, math.cos(a - 0.6)) ** 6 * math.sin(math.pi * t)  # (the side caved in)
        return 0.035 * math.cos(t * math.pi * 26.0) ** 8 + dent
    body = tube("Paper", [(0, 0, 0.02), (0, 0, 0.07), (0, 0.004, 0.12)], prof, paper, ring=40, steps=110, shape=ribs, caps=False)
    _vg(body, (0.5, 0.4, 0.28), paper, 0.0, 0.13)
    pat(body, "fibre")
    for z in (0.02, 0.122):
        c_ = cyl(f"Cap{z}", 0.034, 0.016, (0, 0, z), rgb(30, 24, 20), verts=28)
        pat(c_, "glaze")
    for k_ in range(6):  # (a few torn flaps)
        a = 0.3 + k_ * 0.12
        p_ = Vector((math.cos(a) * 0.06, math.sin(a) * 0.06, 0.05 + k_ * 0.008))
        o = _mesh_obj(f"Flap{k_}", [p_, p_ + Vector((0.01, 0.004, -0.012)), p_ + Vector((0.004, 0.012, -0.016))], [[0, 1, 2]], paper, smooth=False)
        o.modifiers.new("T", "SOLIDIFY").thickness = 0.001
        pat(o, "fibre")
    _plant_finish("broken_lantern")


def kelp_tangle3():
    """A tangle of kelp (kombu): long broad olive-brown ribbons with ruffled wavy edges, glossy and wet, twisted over
    each other, the paler stipes and a knotted holdfast of root-like claws."""
    rnd = _plant_start(678)
    olive = rgb(84, 82, 38)
    for i in range(7):
        a0 = rnd.uniform(0, math.tau)
        pts = [(0, 0, 0.012)]
        for k_ in range(1, 6):
            a = a0 + 0.35 * math.sin(k_ * 1.3 + i)
            r_ = k_ * 0.03
            pts.append((math.cos(a) * r_, math.sin(a) * r_, 0.006 + 0.012 * abs(math.sin(k_ + i))))
        frond = tube(f"Kelp{i}", pts, lambda t: (0.032 * min(1.0, 0.3 + t * 2.0) * (1.0 - 0.3 * t), 0.002), olive, ring=16, steps=80,
                     shape=lambda t, a, i=i: 0.5 * math.sin(t * 50.0 + i) * abs(math.cos(a)) ** 3)
        _vg(frond, tuple(Vector(olive) * 0.55), tuple(Vector(olive) * 1.25), 0.0, 0.03)
        pat(frond, "speckle", f=200.0, dark=(0.18, 0.18, 0.08))
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        tube(f"Hold{i}", [(0, 0, 0.012), (math.cos(a) * 0.012, math.sin(a) * 0.012, 0.004), (math.cos(a) * 0.024, math.sin(a) * 0.024, 0.0)],
             lambda t: (0.003 * (1 - 0.5 * t), 0.003 * (1 - 0.5 * t)), rgb(110, 96, 60), ring=8, steps=12)
    _plant_finish("kelp_tangle")


def ukidama3():
    """A glass fishing float (ukidama): a ball of hand-blown sea-green glass, a little uneven, tiny bubbles and a darker
    seal button where it was closed, light passing through (a bright side and a dark rim), held in a diamond net of
    knotted hemp rope with a loop on top."""
    rnd = _plant_start(679)
    g = rgb(96, 170, 150)
    glass = ball("Glass", 0.08, (0, 0, 0.08), g, segs=64, bump=0.008)
    _vg(glass, tuple(Vector(g) * 0.55), tuple(Vector(g).lerp(Vector((0.92, 1.0, 0.96)), 0.5)), 0.0, 0.16)
    pat(glass, "none")
    pat(ball("Seal", 0.012, (0.0, -0.076, 0.1), tuple(Vector(g) * 0.75), sc=(1.0, 0.4, 1.0)), "none")
    pat(ball("Shine", 0.016, (-0.028, -0.06, 0.12), rgb(236, 250, 246), sc=(1.0, 0.4, 0.7)), "none")
    rope = rgb(170, 140, 92)
    # a diamond net: rope segments between knots on the sphere
    knots = []
    for i in range(5):
        lat = -0.6 + i * 0.35
        row = []
        for j in range(10):
            lon = j / 10 * math.tau + (0.31 if i % 2 else 0.0)
            row.append(Vector((math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat))) * 0.083 + Vector((0, 0, 0.08)))
        knots.append(row)
    for i in range(4):
        for j in range(10):
            a_ = knots[i][j]
            for b_ in (knots[i + 1][j], knots[i + 1][(j + (1 if i % 2 else -1)) % 10]):
                cp.stem(f"Net{i}{j}{b_.x:.3f}", tuple(a_), tuple(b_), 0.0028, 0.0028, rope, verts=6, curve=False)
                pat(cp.PARTS[-1][0], "fibre")
            pat(ball(f"Knot{i}{j}", 0.004, tuple(a_), tuple(Vector(rope) * 0.8)), "fibre")
    tube("Loop", [(0, 0, 0.16), (0.014, 0, 0.19), (0.0, 0, 0.205), (-0.014, 0, 0.19), (0, 0, 0.16)], lambda t: (0.003, 0.003), rope, ring=8,
         steps=30)
    _plant_finish("ukidama")


def old_anchor3():
    """An old Japanese iron grapnel (yotsume-ikari): a thick shank, four curved arms with spade flukes, the ring at the
    top; heavy rust in orange and brown over black iron, a crust of white barnacles and a strand of weed."""
    rnd = _plant_start(680)
    iron = rgb(84, 70, 60)
    shank = tube("Shank", [(0, 0, 0.03), (0, 0, 0.14), (0, 0, 0.25)], lambda t: (0.011, 0.011), iron, ring=16, steps=40)
    pat(shank, "metal", rust=True)
    for k_ in range(4):
        a = k_ * math.pi / 2 + 0.4
        d = Vector((math.cos(a), math.sin(a), 0))
        arm = tube(f"Arm{k_}", [(0, 0, 0.034), tuple(d * 0.06 + Vector((0, 0, 0.02))), tuple(d * 0.1 + Vector((0, 0, 0.05))),
                                  tuple(d * 0.11 + Vector((0, 0, 0.08)))], lambda t: (0.009 * (1 - 0.3 * t), 0.009 * (1 - 0.3 * t)), iron, ring=14, steps=40)
        pat(arm, "metal", rust=True)
        fl = ball(f"Fluke{k_}", 0.02, tuple(d * 0.112 + Vector((0, 0, 0.085))), iron, sc=(0.5, 0.5, 1.0))
        fl.rotation_euler = (0, 0, a)
        pat(fl, "metal", rust=True)
    ring = tube("Ring", [(0, 0, 0.25), (0.022, 0, 0.268), (0.0, 0, 0.29), (-0.022, 0, 0.268), (0, 0, 0.25)], lambda t: (0.006, 0.006), iron,
                ring=12, steps=40)
    pat(ring, "metal", rust=True)
    for i in range(26):
        z = rnd.uniform(0.04, 0.2)
        a = rnd.uniform(0, math.tau)
        b = lath(f"Barnacle{i}", [(0.0, 0.0), (0.004, 0.0), (0.003, 0.004), (0.0015, 0.006)], (math.cos(a) * 0.011, math.sin(a) * 0.011, z),
                 rgb(214, 208, 192), verts=8)
        b.rotation_euler = (math.pi / 2, 0, a + math.pi / 2)
        pat(b, "ridges", f=2000.0)
    tube("Weed", [(0.0, 0.012, 0.16), (0.03, 0.03, 0.12), (0.02, 0.05, 0.06), (0.04, 0.06, 0.02)], lambda t: (0.004, 0.0012), rgb(60, 90, 50),
         ring=8, steps=30)
    _plant_finish("old_anchor")


def treasure_box3():
    """A sunken treasure chest (sengoku-bune's strongbox): thick dark-brown wood planks with their grain, bound in iron
    bands with round rivets, corner plates and a hasp; the lid ajar, gold koban and coins heaped inside and spilling,
    a string of pearls and a red coral sprig."""
    rnd = _plant_start(681)
    wood, iron, gold = rgb(92, 60, 38), rgb(64, 60, 56), rgb(232, 188, 80)
    for k_ in range(4):
        pl = box(f"Plank{k_}", (0.22, 0.14, 0.026), (0, 0, 0.013 + k_ * 0.026), tuple(Vector(wood) * (0.92 + 0.06 * (k_ % 2))), bevel=0.003)
        pat(pl, "grain", axis="x")
    lid = box("Lid", (0.22, 0.14, 0.04), (-0.05, 0, 0.14), wood, bevel=0.012, rot=(0, -0.65, 0))
    pat(lid, "grain", axis="x")
    for x in (-0.085, 0.0, 0.085):
        band = box(f"Band{x}", (0.016, 0.146, 0.106), (x, 0, 0.052), iron, bevel=0.002)
        pat(band, "metal", rust=True)
        for y in (-0.072, 0.072):
            for z in (0.015, 0.05, 0.085):
                pat(ball(f"Rivet{x}{y}{z}", 0.0035, (x, y, z), tuple(Vector(iron) * 1.2)), "metal")
    pat(box("Hasp", (0.006, 0.03, 0.04), (0.112, 0, 0.08), iron, bevel=0.002), "metal", rust=True)
    for i in range(40):  # (the coins heaped inside and over the edge)
        x, y = rnd.uniform(-0.09, 0.12), rnd.uniform(-0.05, 0.08)
        z = 0.1 + 0.025 * math.exp(-((x - 0.02) ** 2 + y ** 2) * 200) + rnd.uniform(0, 0.008) if x < 0.1 else rnd.uniform(0.004, 0.02)
        if i % 5 == 0:
            c_ = cyl(f"Koban{i}", 0.016, 0.003, (x, y, z), gold, verts=24, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 0))
            c_.scale = (1.4, 0.8, 1.0)
        else:
            c_ = cyl(f"Coin{i}", 0.011, 0.0025, (x, y, z), gold, verts=20, rot=(rnd.uniform(-0.7, 0.7), rnd.uniform(-0.7, 0.7), 0))
        pat(c_, "metal")
    for j in range(14):
        a = j / 13
        pat(ball(f"Pearl{j}", 0.0055, (0.12 + 0.04 * math.sin(a * 3), -0.07 + a * 0.06, 0.006 + 0.02 * math.sin(a * math.pi)),
                 rgb(244, 240, 236)), "none")
    coral = rgb(210, 70, 60)
    for b in range(5):
        a = b * 1.2
        cp.stem(f"Coral{b}", (-0.04, 0.03, 0.11), (-0.04 + math.cos(a) * 0.03, 0.03 + math.sin(a) * 0.02, 0.15 + 0.01 * b), 0.004, 0.002, coral, verts=8)
    _plant_finish("treasure_box")


def _turtle3(name, shell_c, skin_c, size, seed, flippers=False, soft=False):
    """A turtle, seen from above and the side: the carapace a dome lofted from front to back, its scutes (the centre
    row, the side rows, the marginal plates) each a raised plate with growth rings and dark seams between, the edge
    flaring at the back; the head with its scaly skin, beak and eye on a wrinkled neck; legs scaled with claws (or the
    sea turtle's long flippers); the short tail. The soft-shell: a smooth leathery disc, its snorkel snout."""
    _plant_start(seed)
    seams = tuple(Vector(shell_c) * 0.45)
    path = [(size * 1.0, 0, size * 0.26), (size * 0.5, 0, size * 0.3), (-size * 0.3, 0, size * 0.3), (-size * 1.0, 0, size * 0.24)]
    def prof(t):
        w = size * (0.95 * math.sin(math.pi * (0.08 + t * 0.84)) ** 0.5)
        return w, w * (0.62 if not soft else 0.36)
    def plates(t, a):
        if soft:
            return 0.0
        # (the scutes: a grid on the dome, sunk at the seams)
        u = t * 5.0
        v = (a / math.tau) * 10.0
        seam = min(u - math.floor(u), 1 - (u - math.floor(u)), v - math.floor(v), 1 - (v - math.floor(v)))
        top = max(0.0, math.sin(a))  # (the scutes on the top only; the marginal plates round the edge)
        return -0.07 * max(0.0, 1.0 - seam * 10.0) * (0.3 + 0.7 * top) + 0.025 * math.sin(u * math.pi * 2) ** 2 * top
    shell = tube("Carapace", path, prof, shell_c, ring=64, steps=170, shape=plates, rough=0.012)
    _vg(shell, seams, shell_c, 0.0, size * 0.85)
    pat(shell, "ridges" if not soft else "speckle", f=380.0, hinge=(0, 0, size * 0.9), dark=seams)
    plastron = ball("Plastron", size * 0.9, (0, 0, size * 0.22), tuple(Vector(shell_c).lerp(Vector((0.9, 0.82, 0.6)), 0.5)), sc=(1.15, 0.85, 0.18))
    pat(plastron, "speckle", f=200.0)
    skin_dark = tuple(Vector(skin_c) * 0.65)
    neck = tube("Neck", [(size * 0.8, 0, size * 0.28), (size * 1.15, 0, size * 0.36), (size * 1.3, 0, size * 0.4)],
                lambda t: (size * 0.14 * (1 - 0.2 * t), size * 0.12 * (1 - 0.2 * t)), skin_c, ring=20, steps=30,
                shape=lambda t, a: 0.06 * math.sin(t * 40.0) ** 2, rough=0.05)
    pat(neck, "speckle", f=260.0, dark=skin_dark)
    head = tube("HeadSkin", [(size * 1.25, 0, size * 0.4), (size * 1.42, 0, size * 0.43), (size * 1.58, 0, size * 0.41)],
                lambda t: (size * 0.13 * (1.0 - 0.55 * t ** 2), size * 0.11 * (1.0 - 0.5 * t ** 2)), skin_c, ring=24, steps=30)
    pat(head, "speckle", f=340.0, dark=skin_dark)
    if soft:
        cp.stem("Snout", (size * 1.56, 0, size * 0.42), (size * 1.72, 0, size * 0.43), size * 0.04, size * 0.022, skin_c, verts=10)
    else:
        rod("Beak", (size * 1.56, -size * 0.06, size * 0.38), (size * 1.56, size * 0.06, size * 0.38), 0.0016, (0.2, 0.17, 0.12), curve=True)
    for side in (-1, 1):
        pat(ball(f"Eye{side}", size * 0.04, (size * 1.45, side * size * 0.09, size * 0.47), rgb(16, 14, 10)), "none")
        pat(ball(f"Glint{side}", size * 0.012, (size * 1.47, side * size * 0.105, size * 0.49), rgb(250, 250, 250)), "none")
        for front in (1, -1):
            hip = Vector((front * size * 0.55, side * size * 0.72, size * 0.24))
            if flippers:
                fl = tube(f"Flipper{side}{front}", [tuple(hip), tuple(hip + Vector((front * size * 0.25, side * size * 0.45, -size * 0.12))),
                                                    tuple(hip + Vector((front * size * (0.3 if front < 0 else 0.6), side * size * (0.6 if front < 0 else 0.9), -size * 0.18)))],
                          lambda t: (size * 0.16 * (1 - 0.6 * t), size * 0.03), skin_c, ring=16, steps=30)
                pat(fl, "speckle", f=200.0, dark=skin_dark)
            else:
                leg = tube(f"Leg{side}{front}", [tuple(hip), tuple(hip + Vector((front * size * 0.1, side * size * 0.22, -size * 0.12))),
                                                 tuple(hip + Vector((front * size * 0.18, side * size * 0.3, -size * 0.24)))],
                           lambda t: (size * 0.1 * (1 - 0.2 * t), size * 0.09 * (1 - 0.2 * t)), skin_c, ring=16, steps=30,
                           shape=lambda t, a: 0.08 * math.sin(t * 30.0 + a * 4) ** 2, rough=0.06)
                pat(leg, "speckle", f=300.0, dark=skin_dark)
                for c_ in range(4):
                    foot = hip + Vector((front * size * 0.18, side * size * 0.3, -size * 0.24))
                    cp.stem(f"Claw{side}{front}{c_}", tuple(foot), tuple(foot + Vector((front * size * 0.06, side * size * (0.02 * c_ - 0.03), -size * 0.02))),
                            size * 0.015, size * 0.004, (0.22, 0.18, 0.12), verts=6)
    tube("Tail", [(-size * 0.95, 0, size * 0.26), (-size * 1.2, 0, size * 0.2), (-size * 1.32, 0, size * 0.16)],
         lambda t: (size * 0.06 * (1 - 0.8 * t), size * 0.05 * (1 - 0.8 * t)), skin_c, ring=12, steps=20)
    _plant_finish(name)


def suppon3():
    _turtle3("suppon", rgb(112, 112, 78), rgb(130, 128, 96), 0.09, 684, soft=True)


def ishigame3():
    _turtle3("ishigame", rgb(120, 96, 58), rgb(104, 98, 70), 0.085, 685)


def umigame3():
    _turtle3("umigame", rgb(116, 82, 48), rgb(124, 132, 100), 0.11, 686, flippers=True)


ALL.update({"tenagaebi": tenagaebi3, "kurumaebi": kurumaebi3, "kaeru": kaeru3, "sanshouo": sanshouo3, "tanishi": tanishi3,
            "sazae": sazae3, "ikechogai": ikechogai3, "pearl": pearl3, "awabi": awabi3, "uni": uni3, "marimo": marimo3, "ika": ika3,
            "zori": zori3, "driftwood": driftwood3, "broken_kasa": broken_kasa3, "old_geta": old_geta3,
            "broken_lantern": broken_lantern3, "kelp_tangle": kelp_tangle3, "ukidama": ukidama3, "old_anchor": old_anchor3,
            "treasure_box": treasure_box3, "suppon": suppon3, "ishigame": ishigame3, "umigame": umigame3})


def kaeru4():
    """D680 (the owner: "this looks weird", the frog): a Japanese tree frog sitting, as in a photo: one compact smooth
    body, the rump low and the head raised, leaf-green above with fine flecks, creamy white underneath; the dark stripe
    from the nostril through the eye to the shoulder painted on its skin with a pale line under it; big domed eyes on
    top of the head, green-lidded, the gold iris showing on their outer side with its black horizontal pupil; the hind
    legs folded tight against the body, the front legs short, the toes slender with round pads."""
    _plant_start(690)
    g, belly = rgb(92, 146, 58), rgb(234, 230, 204)
    path = [(-0.046, 0, 0.03), (-0.022, 0, 0.04), (0.008, 0, 0.044), (0.038, 0, 0.044), (0.062, 0, 0.04), (0.084, 0, 0.033)]
    def prof(t):  # (the rump narrow, the widest at the hips and again across the broad flat head, the snout rounded)
        if t < 0.3:
            w = 0.026 + 0.012 * math.sin(t / 0.3 * math.pi / 2)
        elif t < 0.85:
            w = 0.038 + 0.003 * math.sin((t - 0.3) / 0.55 * math.pi)
        else:
            u = (t - 0.85) / 0.15
            w = 0.038 * math.sqrt(max(0.0, 1.0 - u * u)) * 0.92 + 0.0015  # (a round snout, never cut flat)
        return w, w * (0.66 if t > 0.5 else 0.72)
    body = tube("Body", path, prof, g, ring=56, steps=110, shape=lambda t, a: -0.1 * max(0.0, -math.sin(a)) ** 3, rough=0.006)
    body["vgrad"] = [*belly, *g, 0.022, 0.04]
    pat(body, "frog", x0=0.078, x1=0.01, z0=0.04, dz=0.006, w=0.0052, y_min=0.012)
    for side in (-1, 1):
        e = Vector((0.05, side * 0.025, 0.06))
        pat(ball(f"Lid{side}", 0.0155, tuple(e), g, sc=(1.0, 1.0, 0.9), segs=48), "frog", x0=0.0, x1=0.0)
        iris = ball(f"Iris{side}", 0.0115, tuple(e + Vector((0.004, side * 0.0075, 0.0))), rgb(196, 162, 70), segs=48)
        pat(iris, "speckle", f=1400.0, dark=rgb(110, 84, 36))
        pat(ball(f"Pupil{side}", 0.0062, tuple(e + Vector((0.0062, side * 0.0175, 0.0))), rgb(10, 8, 8), sc=(1.0, 0.22, 0.42)), "none")
        hip = Vector((-0.032, side * 0.026, 0.028))
        knee = Vector((0.014, side * 0.043, 0.024))
        heel = Vector((-0.026, side * 0.05, 0.011))
        thigh = tube(f"Thigh{side}", [tuple(hip), tuple(hip.lerp(knee, 0.5) + Vector((0, side * 0.006, 0.004))), tuple(knee)],
                     lambda t: (0.016 * (1 - 0.35 * t), 0.0135 * (1 - 0.35 * t)), g, ring=24, steps=24, rough=0.005)
        _vg(thigh, belly, g, 0.012, 0.034)
        pat(thigh, "frog", x0=0.0, x1=0.0)
        shin = tube(f"Shin{side}", [tuple(knee), tuple(knee.lerp(heel, 0.5) + Vector((0, side * 0.005, 0.003))), tuple(heel)],
                    lambda t: (0.0105 * (1 - 0.3 * t), 0.009 * (1 - 0.3 * t)), g, ring=20, steps=20, rough=0.005)
        _vg(shin, belly, g, 0.006, 0.028)
        pat(shin, "frog", x0=0.0, x1=0.0)
        toe_root = heel + Vector((0.02, side * 0.004, -0.006))
        foot = tube(f"Foot{side}", [tuple(heel), tuple(toe_root)], lambda t: (0.0055, 0.0038), g, ring=14, steps=10)
        pat(foot, "frog", x0=0.0, x1=0.0)
        for t_ in range(5):
            a = -0.55 + t_ * 0.27
            tip = toe_root + Vector((math.cos(a) * (0.016 + 0.004 * (t_ == 3)), side * (math.sin(a) * 0.014 + 0.005), -0.001))
            tube(f"Toe{side}{t_}", [tuple(toe_root), tuple(toe_root.lerp(tip, 0.5) + Vector((0, 0, 0.0015))), tuple(tip)],
                 lambda t: (0.0019, 0.0015), g, ring=10, steps=10)
            pat(ball(f"Pad{side}{t_}", 0.003, tuple(tip), tuple(Vector(g) * 1.1), sc=(1.0, 1.0, 0.7)), "none")
        sh = Vector((0.04, side * 0.028, 0.024))
        el = Vector((0.036, side * 0.04, 0.011))
        hand = Vector((0.052, side * 0.042, 0.003))
        arm = tube(f"Arm{side}", [tuple(sh), tuple(el), tuple(hand)], lambda t: (0.0075 * (1 - 0.3 * t), 0.007 * (1 - 0.3 * t)), g,
                   ring=16, steps=20, rough=0.005)
        _vg(arm, belly, g, 0.004, 0.028)
        for t_ in range(4):
            a = -0.45 + t_ * 0.3
            tip = hand + Vector((math.cos(a) * 0.011, side * (math.sin(a) * 0.01 + 0.003), 0.0))
            tube(f"Finger{side}{t_}", [tuple(hand), tuple(tip)], lambda t: (0.0016, 0.0013), g, ring=8, steps=6)
            pat(ball(f"FPad{side}{t_}", 0.0025, tuple(tip), tuple(Vector(g) * 1.1), sc=(1.0, 1.0, 0.7)), "none")
        pat(ball(f"Nostril{side}", 0.0011, (0.073, side * 0.006, 0.041), rgb(30, 26, 20)), "none")
    _plant_finish("kaeru")


ALL.update({"kaeru": kaeru4})
GLOSSY["kaeru"] = [(("Body", "Thigh", "Shin", "Foot", "Arm", "Lid"), 0.6), (("Iris", "Pupil"), 1.0)]

_REAL_NAMES.update(NEW_CATCHES + ["ayu", "carp", "tai", "tako", "shijimi", "nori"])  # (D679: every catch lit as a photo is)

# --- D832: the Lighthouse Island's goods ---------------------------------------------------------------------------

def sea_glass_i():
    """Sea glass: five pebbles of frosted glass worn smooth by the sea, soft green, aqua, brown and white, a small shell."""
    rnd = _plant_start(8321)
    cols = [rgb(150, 205, 180), rgb(130, 190, 200), rgb(170, 140, 90), rgb(230, 236, 232), rgb(120, 180, 150)]
    for i, c in enumerate(cols):
        a = i / 5 * math.tau + rnd.uniform(-0.3, 0.3)
        r = rnd.uniform(0.035, 0.05)
        ball(f"SeaGlass{i}", r, (math.cos(a) * 0.08, math.sin(a) * 0.07, r * 0.5), c, sc=(1.3, 1.0, 0.5), bump=0.15, seed=i)
    ball("Shell", 0.03, (0.0, 0.0, 0.02), rgb(240, 222, 204), sc=(1.0, 1.3, 0.5), bump=0.3, seed=9)
    _plant_finish("sea_glass")


def kombu_i():
    """Kombu: broad dried kelp, dark olive-brown with a pale salt bloom, three ribbons folded over each other, tied."""
    rnd = _plant_start(8322)
    for i in range(3):
        y = -0.05 + i * 0.05
        box(f"Kombu{i}", (0.34, 0.08, 0.012), (rnd.uniform(-0.02, 0.02), y, 0.012 + i * 0.013), rgb(44 + i * 5, 46 + i * 4, 26),
            bevel=0.004, rot=(0, 0, rnd.uniform(-0.12, 0.12)))
    for j in range(14):
        ball(f"Bloom{j}", 0.006, (rnd.uniform(-0.15, 0.15), rnd.uniform(-0.06, 0.06), 0.05), rgb(220, 214, 196), sc=(1.4, 1.0, 0.3))
    cyl("Tie", 0.02, 0.1, (0, 0, 0.03), rgb(196, 168, 110), verts=12, rot=(math.pi / 2, 0, 0))
    _plant_finish("kombu")


def sea_salt_i():
    """Sea salt: a heap of coarse white crystals in a square wooden masu, a little spilt beside it."""
    rnd = _plant_start(8323)
    wood = rgb(196, 160, 112)
    box("MasuBase", (0.2, 0.2, 0.012), (0, 0, 0.006), wood, bevel=0.002)
    for sx, sy, w, d in ((0, -0.094, 0.2, 0.012), (0, 0.094, 0.2, 0.012), (-0.094, 0, 0.012, 0.2), (0.094, 0, 0.012, 0.2)):
        box("MasuSide", (w, d, 0.1), (sx, sy, 0.05), wood, bevel=0.002)
    ball("SaltHeap", 0.09, (0, 0, 0.1), rgb(246, 246, 242), sc=(1.0, 1.0, 0.55), bump=0.25, seed=3)
    pts = [(rnd.uniform(-0.16, 0.16), rnd.uniform(-0.16, -0.11), 0.004) for _ in range(20)]
    grains("Spilt", pts, 0.006, rgb(246, 246, 242), rnd)
    _plant_finish("sea_salt")


def ashitaba_i():
    """Ashitaba: a bunch of the island herb, glossy deep-green divided leaves on pale juicy stems, tied with straw."""
    rnd = _plant_start(8324)
    for i in range(7):
        a = -0.9 + i * 0.3
        leaf(f"Ashitaba{i}", (0, 0, 0.12), a + math.pi / 2, 1.0 - abs(a) * 0.25, 0.22, 0.1, rgb(56, 112, 52), bend=0.35)
    for i in range(5):
        rod(f"Stem{i}", (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), 0.0), (0, 0, 0.13), 0.009, rgb(170, 190, 120))
    cyl("Band", 0.022, 0.022, (0, 0, 0.06), rgb(206, 182, 120), verts=16)
    _plant_finish("ashitaba")


def biwa_i():
    """Biwa (loquats): three small apricot-yellow oval fruit on a twig with a long stiff leaf (D837)."""
    rnd = _plant_start(8371)
    twig_with_fruit(rnd, 0.055, rgb(246, 176, 60), n=3, sc=(1.0, 1.0, 1.15), calyx=None, leaf_c=rgb(52, 92, 50))
    _plant_finish("biwa")


def tsubaki_i():
    """Tsubaki (camellias): two red cup-shaped flowers with gold stamens among glossy dark leaves (D837)."""
    rnd = _plant_start(8372)
    for h, (cx, cy) in enumerate(((-0.07, 0.0), (0.08, 0.03))):
        cz = 0.07
        for ring_ in range(2):
            for p_ in range(5):
                a = p_ * math.tau / 5 + ring_ * 0.6 + rnd.uniform(-0.1, 0.1)
                r = 0.05 - ring_ * 0.015
                ball(f"Petal{h}_{ring_}_{p_}", 0.034 - ring_ * 0.008,
                     (cx + math.cos(a) * r * 0.8, cy + math.sin(a) * r * 0.8, cz + 0.02 + ring_ * 0.02), rgb(200 - ring_ * 20, 28, 42),
                     sc=(1.0, 1.0, 0.95), bump=0.05, seed=p_)
        for s_ in range(9):
            a = s_ * math.tau / 9
            rod(f"Stamen{h}_{s_}", (cx, cy, cz + 0.02), (cx + math.cos(a) * 0.012, cy + math.sin(a) * 0.012, cz + 0.06), 0.003, rgb(250, 214, 80))
    for k_ in range(4):
        leaf(f"Leaf{k_}", (0.0, 0.0, 0.04), k_ * 1.6 + 0.3, 0.3, 0.1, 0.05, rgb(34, 74, 40), bend=0.3)
    _plant_finish("tsubaki")


ALL.update({"biwa": biwa_i, "tsubaki": tsubaki_i})
ALL.update({"sea_glass": sea_glass_i, "kombu": kombu_i, "sea_salt": sea_salt_i, "ashitaba": ashitaba_i})

# D833: the Lighthouse Island's fish (caught from its fishing rocks)
SPECIES.update({
    "isaki": dict(L=0.32, H=0.1, W=0.045, deep=0.5, stalk=0.15, front=0.5, top=0.57, back=rgb(96, 92, 64), mid=rgb(150, 146, 112),
                  belly=rgb(226, 222, 200), fin=rgb(120, 112, 80), fin_tip=rgb(90, 84, 60), scale=260.0, gill=0.8,
                  mark=(*rgb(70, 66, 44), 0.5), dorsal=(0.36, 0.66, 0.05), anal=(0.12, 0.3, 0.035)),
    "kanpachi": dict(L=0.46, H=0.12, W=0.06, deep=0.5, stalk=0.12, front=0.52, top=0.56, back=rgb(70, 96, 120), mid=rgb(176, 186, 196),
                     belly=rgb(240, 240, 236), fin=rgb(214, 190, 90), fin_tip=rgb(236, 212, 110), scale=400.0, gill=0.8,
                     mark=(*rgb(214, 186, 70), 0.6), dorsal=(0.48, 0.66, 0.05), anal=(0.14, 0.3, 0.04)),
    "akamutsu": dict(L=0.34, H=0.1, W=0.05, deep=0.5, stalk=0.16, front=0.5, top=0.57, back=rgb(200, 66, 56), mid=rgb(226, 118, 104),
                     belly=rgb(246, 214, 206), fin=rgb(220, 90, 78), fin_tip=rgb(240, 140, 120), scale=240.0, gill=0.82,
                     dorsal=(0.36, 0.66, 0.06), anal=(0.12, 0.3, 0.04)),
    "kue": dict(L=0.52, H=0.16, W=0.09, deep=0.55, stalk=0.2, front=0.6, top=0.56, back=rgb(92, 72, 52), mid=rgb(136, 110, 80),
                belly=rgb(206, 190, 160), fin=rgb(96, 76, 54), fin_tip=rgb(70, 54, 40), scale=500.0, scale_dark=0.12, gill=0.84,
                spots=rgb(60, 46, 34), dorsal=(0.48, 0.72, 0.06), anal=(0.14, 0.32, 0.05)),
})
_ISLAND_FISH = ["isaki", "kanpachi", "akamutsu", "kue"]


def _island_fish_maker(kind):
    def make():
        _plant_start(800 + _ISLAND_FISH.index(kind))
        fish2(kind, zc=0.02 + SPECIES[kind]["H"] * 0.62)
        _plant_finish(kind)
    return make


ALL.update({k_: _island_fish_maker(k_) for k_ in _ISLAND_FISH})


# === D1045 (the owner: "a lot of shops sell just 1-2 products: at least 3 each"): the 21 new shop goods, made the
# realistic way like their siblings (real parts, every surface patterned), each told apart from its sibling at a glance --

def ebi_gyoza_i():
    """Shrimp gyoza (har gow style): steamed, translucent pleated wrappers flushed pink by the prawn inside, a red tail
    peeking from each, on a bamboo steamer's slatted base."""
    rnd = _plant_start(10451)
    pat(cyl("Steamer", 0.17, 0.05, (0, 0, 0.025), rgb(206, 170, 110), verts=48), "grain", axis="z")
    pat(cyl("SteamerIn", 0.155, 0.004, (0, 0, 0.051), rgb(190, 156, 100), verts=48), "fibre")
    for k_ in range(7):
        box(f"Slat{k_}", (0.3, 0.012, 0.004), (0, -0.09 + k_ * 0.03, 0.055), rgb(214, 182, 124), bevel=0.001)
    z = 0.056
    for i, (x, y, yaw) in enumerate(((-0.07, -0.04, 0.3), (0.06, -0.05, -0.2), (0.0, 0.05, 0.1), (0.09, 0.05, 0.5))):
        o = ball(f"Wrap{i}", 0.042, (x, y, z + 0.022), rgb(242, 206, 196), sc=(1.15, 0.8, 0.7), bump=0.03, seed=i)
        o["vgrad"] = [*rgb(236, 150, 128), *rgb(248, 226, 218), z, z + 0.045]
        for k_ in range(3):  # (the prawn's pink bands showing through the thin wrapper)
            t = -0.022 + k_ * 0.022
            ball(f"Prawn{i}{k_}", 0.014, (x + math.cos(yaw) * t, y + math.sin(yaw) * t - 0.024, z + 0.022), rgb(236, 130, 106), sc=(1.2, 0.35, 0.7))
        o.rotation_euler = (0, 0, yaw)
        pat(o, "mottle", amp=0.08, f=60.0)
        for k_ in range(5):  # (the fine pleats on its crest)
            t = -0.03 + k_ * 0.015
            rod(f"Pleat{i}{k_}", (x + math.cos(yaw) * t, y + math.sin(yaw) * t, z + 0.046), (x + math.cos(yaw) * t + 0.006, y + math.sin(yaw) * t - 0.008, z + 0.036),
                0.003, rgb(248, 234, 228))
        for k_ in (-1, 1):
            leaf(f"Tail{i}{k_}", (x + math.cos(yaw) * 0.044, y + math.sin(yaw) * 0.044, z + 0.026), yaw + k_ * 0.35, 0.5, 0.035, 0.022, rgb(226, 72, 44), bend=0.2)
    _plant_finish("ebi_gyoza")


def harumaki_i():
    """Spring rolls: three golden crackling rolls on a white plate, one cut open showing purple carrot and cabbage
    shreds, a little dish of dark sauce."""
    rnd = _plant_start(10452)
    z = plate(0.17, GLAZE_WHITE)
    for i, (y, ln) in enumerate(((-0.07, 0.19), (0.0, 0.19), (0.07, 0.1))):
        x0 = -0.1
        o = cyl(f"Roll{i}", 0.026, ln, (x0 + ln / 2, y, z + 0.026), rgb(214, 150, 66), verts=24, rot=(0, math.pi / 2, 0))
        pat(o, "char", f=90.0, charc=(0.6, 0.36, 0.12))
        bpy.context.view_layer.update()
        grains(f"Blisters{i}", surface_points(o, 70, rnd, above=z + 0.02), 0.0035, rgb(226, 168, 80), rnd, jitter=0.25)
        for sx in (0, 1):
            ball(f"End{i}{sx}", 0.026, (x0 + ln * sx, y, z + 0.026), rgb(196, 128, 50), sc=(0.35, 1, 1))
    cx = 0.0  # (the cut one's open face: the filling)
    pat(cyl("Cut", 0.024, 0.004, (cx + 0.002, 0.07, z + 0.026), rgb(236, 222, 190), verts=24, rot=(0, math.pi / 2, 0)), "mottle")
    for k_ in range(14):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.016)
        c = (rgb(120, 50, 120), rgb(200, 220, 150), rgb(236, 150, 60))[k_ % 3]
        box(f"Shred{k_}", (0.004, 0.006, 0.0025), (cx + 0.005, 0.07 + math.cos(a) * d, z + 0.026 + math.sin(a) * d), c, bevel=0.0005)
    pat(lath("Dish", [(0.0, 0.0), (0.03, 0.0), (0.04, 0.015), (0.037, 0.016)], (0.12, 0.09, z), GLAZE_INDIGO, verts=32), "glaze")
    pat(cyl("Sauce", 0.035, 0.003, (0.12, 0.09, z + 0.012), rgb(80, 36, 20), verts=24), "mottle")
    _plant_finish("harumaki")


def _shaved_ice(rnd, syrup, extra=None):
    """A cut-glass bowl heaped with shaved ice, its top soaked with syrup and a drizzle of condensed milk."""
    pat(lath("Cup", [(0.0, 0.0), (0.04, 0.0), (0.045, 0.03), (0.1, 0.1), (0.096, 0.1)], (0, 0, 0), rgb(210, 226, 236), verts=48),
        "glaze", rim=0.1)
    for k_ in range(12):  # (its cut facets)
        a = k_ * math.tau / 12
        rod(f"Facet{k_}", (math.cos(a) * 0.045, math.sin(a) * 0.045, 0.032), (math.cos(a) * 0.098, math.sin(a) * 0.098, 0.098), 0.002,
            rgb(236, 244, 250))
    ice = ball("Ice", 0.1, (0, 0, 0.12), rgb(242, 246, 250), sc=(1, 1, 0.85), bump=0.08)
    bpy.context.view_layer.update()
    grains("IceShavings", surface_points(ice, 500, rnd, above=0.1), 0.004, rgb(248, 250, 252), rnd, jitter=0.06)
    syr = ball("Syrup", 0.085, (0.0, 0, 0.165), syrup, sc=(1, 1, 0.38), bump=0.1)
    pat(syr, "mottle", amp=0.15, f=40.0)
    _tube("Milk", [(-0.06, -0.03, 0.2), (-0.02, -0.06, 0.205), (0.03, -0.03, 0.208), (0.06, 0.01, 0.2)], [0.005] * 4, rgb(250, 246, 232), ring=8)


def ichigo_kakigori_i():
    """Strawberry kakigōri: shaved ice soaked in bright strawberry syrup, condensed milk over it, three fresh
    strawberries (seeds and green tops) on the crown."""
    rnd = _plant_start(10453)
    _shaved_ice(rnd, rgb(232, 52, 84))
    for i, (x, y) in enumerate(((-0.03, 0.02), (0.03, 0.03), (0.0, -0.03))):
        b = ball(f"Berry{i}", 0.022, (x, y, 0.215), rgb(214, 30, 44), sc=(1, 1, 1.25), bump=0.04, seed=i)
        b.rotation_euler = (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 0)
        bpy.context.view_layer.update()
        grains(f"Seeds{i}", surface_points(b, 30, rnd, above=0.2), 0.0016, rgb(240, 210, 90), rnd, jitter=0.1)
        for k_ in range(5):
            leaf(f"Calyx{i}{k_}", (x, y, 0.24), k_ * 1.25, 1.2, 0.016, 0.006, rgb(70, 130, 50), bend=0.2)
    _plant_finish("ichigo_kakigori")


def uji_kintoki_i():
    """Uji kintoki: shaved ice under deep green matcha syrup, a mound of sweet azuki beans on one side, two white
    shiratama dumplings and a drizzle of milk."""
    rnd = _plant_start(10454)
    _shaved_ice(rnd, rgb(70, 128, 40))
    pat(ball("Matcha", 0.098, (0, 0, 0.16), rgb(84, 140, 46), sc=(1, 1, 0.55), bump=0.1), "mottle", amp=0.18, f=40.0)
    pts = []
    for i in range(40):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.035)
        pts.append(Vector((0.03 + math.cos(a) * d, -0.01 + math.sin(a) * d, 0.215 + (0.035 - d) * 0.6)))
    grains("Azuki", pts, 0.0065, rgb(84, 30, 34), rnd, jitter=0.2)
    for i, (x, y) in enumerate(((-0.04, 0.03), (-0.035, -0.035))):
        pat(ball(f"Shiratama{i}", 0.018, (x, y, 0.215), rgb(248, 246, 240), sc=(1, 1, 0.85)), "mottle", amp=0.04)
    _plant_finish("uji_kintoki")


def furofuki_daikon_i():
    """Furofuki daikon: a thick round of simmered daikon, pale and translucent, in a dark earthenware bowl, topped with
    glossy sweet miso and threads of yuzu peel."""
    rnd = _plant_start(10455)
    z = bowl(0.13, 0.06, GLAZE_BROWN, rgb(110, 76, 50))
    broth(0.12, z, rgb(214, 190, 130), rnd)
    d = cyl("Daikon", 0.07, 0.05, (0, 0, z + 0.025), rgb(236, 226, 196), verts=40)
    d["vgrad"] = [*rgb(220, 200, 150), *rgb(244, 238, 216), z, z + 0.05]
    pat(d, "mottle", amp=0.08, f=50.0)
    pat(ball("Miso", 0.06, (0, 0, z + 0.052), rgb(160, 86, 36), sc=(1, 1, 0.3), bump=0.04), "mottle", amp=0.12, f=40.0)
    for k_ in range(7):
        a = rnd.uniform(0, math.tau)
        box(f"Yuzu{k_}", (0.018, 0.003, 0.002), (math.cos(a) * 0.015, math.sin(a) * 0.015, z + 0.072), rgb(250, 210, 40), bevel=0.0005,
            rot=(0, 0, rnd.uniform(0, 3)))
    _plant_finish("furofuki_daikon")


def mochi_kinchaku_i():
    """Mochi kinchaku: two golden fried-tofu pouches stuffed with mochi, tied at the neck with a gourd-ribbon, simmered
    in oden broth; one cut open showing the stretchy white mochi."""
    rnd = _plant_start(10456)
    z = bowl(0.15, 0.07, GLAZE_INDIGO)
    broth(0.14, z, rgb(200, 164, 100), rnd)
    for i, (x, y) in enumerate(((-0.045, 0.01), (0.05, -0.01))):
        o = ball(f"Pouch{i}", 0.042, (x, y, z + 0.035), rgb(206, 150, 70), sc=(1, 0.9, 1.05), bump=0.06, seed=i)
        pat(o, "pores", f=200.0)
        ball(f"Neck{i}", 0.018, (x, y, z + 0.08), rgb(196, 140, 64), sc=(1, 1, 0.8), bump=0.05)
        _tube(f"Tie{i}", [(x - 0.016, y, z + 0.072), (x, y - 0.018, z + 0.074), (x + 0.016, y, z + 0.072), (x, y + 0.018, z + 0.07)],
              [0.003] * 4, rgb(150, 110, 60), ring=6, cap=False)
    pat(ball("Mochi", 0.02, (0.05, -0.045, z + 0.03), rgb(250, 248, 240), sc=(1.2, 0.6, 0.8)), "mottle", amp=0.03)
    _plant_finish("mochi_kinchaku")


def hiroshimayaki_i():
    """Hiroshima okonomiyaki: a tall layered cake on the griddle (a crisp noodle layer showing at its side under the
    cabbage, a fried egg on top), brown sauce, mayonnaise lines, green nori; a steel spatula beside."""
    rnd = _plant_start(10457)
    pat(cyl("Griddle", 0.19, 0.02, (0, 0, 0.01), rgb(52, 48, 46), verts=48), "metal")
    z = 0.02
    for k_ in range(70):  # (the noodle layer: crisp tangled strands round its base)
        a = rnd.uniform(0, math.tau)
        r_ = rnd.uniform(0.1, 0.125)
        b = a + rnd.uniform(0.2, 0.5)
        rod(f"Soba{k_}", (math.cos(a) * r_, math.sin(a) * r_, z + rnd.uniform(0.004, 0.02)),
            (math.cos(b) * r_, math.sin(b) * r_, z + rnd.uniform(0.004, 0.02)), 0.0035, rgb(200, 150, 70), curve=True)
    pat(cyl("Cabbage", 0.11, 0.03, (0, 0, z + 0.035), rgb(214, 206, 150), verts=40), "mottle", amp=0.15, f=70.0)
    pat(ball("Egg", 0.115, (0, 0, z + 0.05), rgb(236, 196, 80), sc=(1, 1, 0.14), bump=0.04), "char", f=40.0, charc=(0.7, 0.5, 0.2))
    pat(ball("Sauce", 0.1, (0, 0, z + 0.06), rgb(84, 40, 20), sc=(1, 1, 0.1), bump=0.03), "mottle", amp=0.15, f=60.0)
    for i in range(4):
        _tube(f"Mayo{i}", [(-0.08, -0.06 + i * 0.04, z + 0.072), (0.0, -0.05 + i * 0.04, z + 0.073), (0.08, -0.06 + i * 0.04, z + 0.072)],
              [0.0035] * 3, rgb(250, 244, 220), ring=6)
    _dots(rnd, 60, 0, 0, 0.09, z + 0.075, rgb(70, 120, 40), size=0.0022)
    blade("Spatula", [(0.0, 0.0), (0.08, 0.0), (0.08, 0.05), (0.0, 0.05)], 0.003, rgb(190, 190, 194), loc=(0.11, -0.12, 0.022), rot=(math.pi / 2, 0, 0.4), kind="metal")
    rod("SpatulaHandle", (0.2, -0.08, 0.03), (0.26, -0.03, 0.06), 0.008, rgb(120, 80, 50), wood=True)
    _plant_finish("hiroshimayaki")


def monjayaki_i():
    """Monjayaki: on a black iron griddle, a ring bank of chopped cabbage holding a runny, bubbling brown batter in its
    middle, bits of squid in it, a tiny steel hera spatula pressing at its edge."""
    rnd = _plant_start(10458)
    pat(cyl("Griddle", 0.19, 0.02, (0, 0, 0.01), rgb(40, 38, 38), verts=48), "metal")
    z = 0.02
    pts = []
    for i in range(220):
        a = rnd.uniform(0, math.tau)
        r_ = rnd.uniform(0.09, 0.13)
        pts.append(Vector((math.cos(a) * r_, math.sin(a) * r_, z + rnd.uniform(0.004, 0.024))))
    grains("CabbageBank", pts, 0.009, rgb(214, 220, 170), rnd, jitter=0.3)
    pat(ball("Batter", 0.095, (0, 0, z + 0.004), rgb(150, 100, 50), sc=(1, 1, 0.08), bump=0.04), "mottle", amp=0.18, f=50.0)
    for i in range(12):  # (bubbles)
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.07)
        ball(f"Bubble{i}", rnd.uniform(0.003, 0.007), (math.cos(a) * d, math.sin(a) * d, z + 0.01), rgb(170, 120, 64), sc=(1, 1, 0.6))
    for i in range(5):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.02, 0.07)
        cyl(f"Squid{i}", 0.01, 0.004, (math.cos(a) * d, math.sin(a) * d, z + 0.012), rgb(244, 236, 226), verts=16)
    blade("Hera", [(0.0, 0.0), (0.03, 0.0), (0.03, 0.05), (0.0, 0.05)], 0.002, rgb(196, 196, 200), loc=(0.1, -0.08, 0.04), rot=(1.2, 0, 0.6), kind="metal")
    rod("HeraHandle", (0.12, -0.06, 0.06), (0.17, -0.02, 0.1), 0.004, rgb(190, 190, 194))
    _plant_finish("monjayaki")


def ikayaki_i():
    """Ikayaki: a whole squid grilled on a skewer, lacquered brown with soy, scored and charred across its body, its
    fins and arms crisped, on a paper tray."""
    rnd = _plant_start(10459)
    pat(box("Tray", (0.34, 0.14, 0.008), (0, 0, 0.004), rgb(240, 234, 220), bevel=0.003), "fibre")
    glaze_c = rgb(168, 84, 38)
    path = [(0.1, 0, 0.04), (0.02, 0, 0.042), (-0.07, 0, 0.04), (-0.13, 0, 0.034)]
    mantle = tube("Mantle", path, lambda t: (0.034 * (1.0 - t ** 1.6 * 0.7), 0.026), glaze_c, ring=32, steps=90, rough=0.006)
    pat(mantle, "char", f=60.0, charc=(0.42, 0.18, 0.06))
    for k_ in range(6):  # (the scores across its back)
        box(f"Score{k_}", (0.004, 0.05, 0.003), (-0.08 + k_ * 0.03, 0, 0.068), rgb(110, 46, 20), bevel=0.0)
    for side in (-1, 1):
        fin = ball(f"Fin{side}", 0.04, (-0.13, side * 0.03, 0.035), glaze_c, sc=(1.0, 0.7, 0.08))
        fin.rotation_euler = (0, 0, side * 0.35)
        pat(fin, "char", f=80.0, charc=(0.4, 0.16, 0.05))
    for i in range(8):
        a = (i - 3.5) / 3.5
        pts = [Vector((0.11, a * 0.014, 0.036))]
        for k_ in range(1, 4):
            pts.append(pts[-1] + Vector((0.018, a * 0.01, -0.006 + 0.003 * (k_ % 2))))
        for k_ in range(3):
            cp.stem(f"Arm{i}{k_}", tuple(pts[k_]), tuple(pts[k_ + 1]), 0.005, 0.0035, rgb(150, 66, 28), verts=8, curve=False)
            pat(cp.PARTS[-1][0], "char", f=120.0, charc=(0.35, 0.14, 0.05))
    rod("Skewer", (-0.2, 0.0, 0.03), (0.17, 0.0, 0.05), 0.004, rgb(214, 186, 130), wood=True)
    _plant_finish("ikayaki")


def akashiyaki_i():
    """Akashiyaki: soft, egg-yellow round dumplings (eggier and softer than takoyaki, no sauce) in rows on a tilted
    wooden board, a bowl of clear golden dashi beside with a sprig of mitsuba."""
    rnd = _plant_start(10460)
    pat(box("Board", (0.26, 0.15, 0.02), (-0.03, 0.0, 0.03), rgb(196, 154, 100), bevel=0.004, rot=(0.12, 0, 0)), "grain", axis="x")
    for sx in (-1, 1):
        pat(box(f"Foot{sx}", (0.02, 0.14, 0.03), (-0.03 + sx * 0.1, 0.0, 0.012), rgb(170, 130, 84), bevel=0.003), "grain", axis="y")
    for i in range(8):
        x, y = -0.12 + (i % 4) * 0.06, -0.035 + (i // 4) * 0.07
        b = ball(f"Ball{i}", 0.026, (x, y, 0.062 + y * 0.12), rgb(242, 200, 96), sc=(1, 1, 0.9), bump=0.03, seed=i)
        b["vgrad"] = [*rgb(220, 156, 70), *rgb(246, 214, 120), 0.04, 0.085]
        pat(b, "mottle", amp=0.08, f=50.0)
    z = bowl(0.06, 0.05, GLAZE_WHITE, GLAZE_WHITE, z=0.0)
    for o in bpy.context.scene.objects:
        if o.name.startswith("Bowl"):
            o.location.x += 0.15
            o.location.y += 0.03
    pat(cyl("Dashi", 0.055, 0.004, (0.15, 0.03, z - 0.004), rgb(226, 190, 110), verts=32), "mottle", amp=0.06)
    for k_ in range(3):
        leaf(f"Mitsuba{k_}", (0.15, 0.03, z), k_ * 2.1, 1.3, 0.025, 0.016, rgb(90, 150, 60), bend=0.2)
    _plant_finish("akashiyaki")


def _fried_prawn(name, a, b, rnd, z):
    """A prawn in crisp tempura batter from a to b, its red tail fanned at b."""
    a, b = Vector(a), Vector(b)
    for s_ in range(5):
        p0 = a.lerp(b, s_ / 5)
        p1 = a.lerp(b, (s_ + 1) / 5)
        cp.stem(f"{name}{s_}", tuple(p0), tuple(p1), 0.026 - s_ * 0.003, 0.024 - s_ * 0.003, rgb(230, 186, 100), verts=12, curve=False)
        sh = cp.PARTS[-1][0]
        pat(sh, "char", f=90.0, charc=(0.72, 0.5, 0.22))
        bpy.context.view_layer.update()
        grains(f"{name}Batter{s_}", surface_points(sh, 45, rnd, above=z), 0.0045, rgb(238, 204, 120), rnd, jitter=0.25)
    d = (b - a).normalized()
    for k_ in (-1, 0, 1):
        leaf(f"{name}Tail{k_}", tuple(b), math.atan2(d.y, d.x) + k_ * 0.35, 0.3, 0.035, 0.02, rgb(220, 64, 44), bend=0.15)


def ebi_tempura_i():
    """Shrimp tempura: two long straight prawns in lacy golden batter, bright red tails, on folded paper in a round
    bamboo zaru, a mound of grated daikon with ginger."""
    rnd = _plant_start(10461)
    pat(cyl("Zaru", 0.17, 0.02, (0, 0, 0.01), rgb(196, 160, 100), verts=48), "fibre")
    for k_ in range(10):
        _tube(f"Weave{k_}", [(math.cos(k_ * 0.63) * 0.16, math.sin(k_ * 0.63) * 0.16, 0.021), (math.cos(k_ * 0.63 + 0.6) * 0.16, math.sin(k_ * 0.63 + 0.6) * 0.16, 0.021)],
              [0.003] * 2, rgb(176, 140, 84), ring=6)
    pat(box("Paper", (0.22, 0.17, 0.002), (0, 0, 0.022), rgb(246, 242, 230), bevel=0.001, rot=(0, 0, 0.6)), "fibre")
    z = 0.024
    _fried_prawn("PrawnA", (-0.12, -0.075, z + 0.028), (0.1, -0.035, z + 0.045), rnd, z)
    _fried_prawn("PrawnB", (-0.09, 0.06, z + 0.028), (0.13, 0.1, z + 0.045), rnd, z)
    pat(ball("Oroshi", 0.025, (0.1, -0.11, z + 0.012), rgb(244, 240, 226), sc=(1, 1, 0.6), bump=0.1), "mottle", amp=0.06)
    ball("Ginger", 0.008, (0.1, -0.11, z + 0.03), rgb(236, 190, 80))
    _plant_finish("ebi_tempura")


def kakiage_i():
    """Kakiage: a round, lacy fritter of tangled vegetable strips (purple carrot, eggplant, cabbage) fried golden and
    crisp, on paper on a plate, a cup of tentsuyu dipping sauce."""
    rnd = _plant_start(10462)
    z = plate(0.17, GLAZE_INDIGO)
    pat(box("Paper", (0.2, 0.16, 0.002), (0, 0, z + 0.002), rgb(244, 240, 228), bevel=0.001, rot=(0, 0, -0.3)), "fibre")
    for k_ in range(90):  # (the strips, each battered)
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.075)
        c = (rgb(130, 60, 120), rgb(90, 50, 90), rgb(214, 214, 160), rgb(220, 140, 60))[k_ % 4]
        c = tuple(Vector(c).lerp(Vector(rgb(226, 180, 90)), 0.45))
        cx_, cy_ = math.cos(a) * d - 0.02, math.sin(a) * d
        yaw = rnd.uniform(0, math.pi)
        box(f"Strip{k_}", (0.04, 0.006, 0.005), (cx_, cy_, z + 0.01 + (0.075 - d) * 0.35 + rnd.uniform(0, 0.01)), c, bevel=0.0015,
            rot=(rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), yaw))
    pts = [Vector((math.cos(a) * d - 0.02, math.sin(a) * d, z + 0.012 + (0.075 - d) * 0.35)) for a, d in
           ((rnd.uniform(0, math.tau), rnd.uniform(0, 0.08)) for _ in range(160))]
    grains("Batter", pts, 0.005, rgb(232, 196, 110), rnd, jitter=0.3)
    pat(lath("Tsuyu", [(0.0, 0.0), (0.03, 0.0), (0.038, 0.035), (0.035, 0.036)], (0.12, 0.08, z), GLAZE_WHITE, verts=32), "glaze")
    pat(cyl("Sauce", 0.034, 0.003, (0.12, 0.08, z + 0.03), rgb(110, 60, 30), verts=24), "mottle")
    _plant_finish("kakiage")


def hamaya_i():
    """A hamaya (demon-breaking arrow): a white lacquered shaft with gold bands, three big white feathers, a gilded tip,
    a wooden ema tag and a gold bell tied on with red cord, a folded white paper streamer; leaning across."""
    rnd = _plant_start(10463)
    a, b = Vector((-0.1, 0.0, 0.02)), Vector((0.1, 0.0, 0.32))
    d = (b - a).normalized()
    rod("Shaft", tuple(a), tuple(b), 0.011, rgb(246, 242, 234))
    for t in (0.18, 0.5, 0.82):
        rod(f"Band{t}", tuple(a.lerp(b, t - 0.015)), tuple(a.lerp(b, t + 0.015)), 0.0125, rgb(222, 180, 70))
    tip = b + d * 0.04
    _tube("Tip", [tuple(b), tuple(tip)], [0.013, 0.001], rgb(230, 190, 80), ring=12)
    for k_, roll in enumerate((0.0, 2.09, 4.19)):  # (three feathers round the shaft's foot)
        side = Vector((math.cos(roll), math.sin(roll), 0.0))
        side = (side - d * side.dot(d)).normalized()
        p0 = a + d * 0.015
        pts = [p0, p0 + d * 0.11, p0 + d * 0.1 + side * 0.04, p0 + d * 0.02 + side * 0.035]
        me = bpy.data.meshes.new(f"Feather{k_}")
        me.from_pydata([tuple(q) for q in pts], [], [[0, 1, 2, 3]])
        o = bpy.data.objects.new(f"Feather{k_}", me)
        bpy.context.scene.collection.objects.link(o)
        o.modifiers.new("T", "SOLIDIFY").thickness = 0.002
        me.materials.append(M())
        pat(o, "fibre")
        P(o, rgb(250, 250, 248))
    at = a.lerp(b, 0.62)
    _tube("Cord", [tuple(at), tuple(at + Vector((-0.02, -0.01, -0.04))), tuple(at + Vector((-0.03, -0.012, -0.07)))], [0.003] * 3, rgb(210, 40, 40), ring=6)
    blade("Tag", [(-0.035, 0.0), (0.035, 0.0), (0.035, 0.045), (0.0, 0.065), (-0.035, 0.045)], 0.008, rgb(214, 172, 116),
          loc=tuple(at + Vector((-0.03, -0.015, -0.135))), kind="grain")
    for k_ in range(3):
        box(f"Ink{k_}", (0.004, 0.002, 0.03), (at.x - 0.045 + k_ * 0.015, at.y - 0.021, at.z - 0.11), rgb(30, 26, 24), bevel=0.0)
    pat(ball("Bell", 0.018, tuple(at + Vector((0.03, -0.012, -0.05))), rgb(226, 186, 70)), "metal")
    _tube("BellCord", [tuple(at), tuple(at + Vector((0.03, -0.012, -0.035)))], [0.0025] * 2, rgb(210, 40, 40), ring=6)
    for k_ in range(3):  # (the folded white shide streamer)
        blade(f"Shide{k_}", [(0.0, 0.0), (0.022, 0.0), (0.022, -0.025), (0.0, -0.025)], 0.0015, rgb(250, 250, 246),
              loc=tuple(a.lerp(b, 0.78) + Vector((0.012 + k_ * 0.006, -0.012, -0.025 * k_))), kind="fibre")
    _plant_finish("hamaya")


def sensu_i():
    """A sensu folding fan, open: thin dark-lacquered bamboo slats under pleated indigo paper painted with gold waves,
    a pivot rivet at its base."""
    rnd = _plant_start(10464)
    n = 22
    a0, a1 = math.radians(20), math.radians(160)
    r_in, r_out = 0.06, 0.2
    for i in range(n):
        u0 = a0 + (a1 - a0) * i / n
        u1 = a0 + (a1 - a0) * (i + 1) / n
        shade = 1.0 if i % 2 == 0 else 0.82  # (the pleats: each fold catches the light its own way)
        me = bpy.data.meshes.new(f"Pleat{i}")
        v = [(math.cos(u0) * r_in, 0.0, math.sin(u0) * r_in + 0.01), (math.cos(u1) * r_in, 0.0, math.sin(u1) * r_in + 0.01),
             (math.cos(u1) * r_out, 0.006 * (1 if i % 2 else -1), math.sin(u1) * r_out + 0.01),
             (math.cos(u0) * r_out, 0.006 * (-1 if i % 2 else 1), math.sin(u0) * r_out + 0.01)]
        me.from_pydata(v, [], [[0, 1, 2, 3]])
        o = bpy.data.objects.new(f"Pleat{i}", me)
        bpy.context.scene.collection.objects.link(o)
        o.modifiers.new("T", "SOLIDIFY").thickness = 0.002
        me.materials.append(M())
        pat(o, "fibre")
        P(o, tuple(Vector(rgb(46, 60, 120)) * shade))
    for i in range(n + 1):
        u = a0 + (a1 - a0) * i / n
        rod(f"Slat{i}", (0.0, 0.004, 0.01), (math.cos(u) * r_in * 1.05, 0.004, math.sin(u) * r_in * 1.05 + 0.01), 0.0025, rgb(60, 40, 30), wood=True)
    for k_ in range(3):  # (gold waves across the paper)
        r_ = 0.1 + k_ * 0.03
        pts = [(math.cos(a0 + (a1 - a0) * t / 10) * r_, -0.008, math.sin(a0 + (a1 - a0) * t / 10) * r_ + 0.01 + 0.006 * math.sin(t * 2.0))
               for t in range(11)]
        _tube(f"Wave{k_}", pts, [0.0025] * len(pts), rgb(226, 186, 80), ring=6)
    pat(cyl("Rivet", 0.008, 0.016, (0, 0, 0.01), rgb(200, 170, 90), verts=16, rot=(math.pi / 2, 0, 0)), "metal")
    _plant_finish("sensu")


def maneki_neko_i():
    """A maneki-neko: a white glazed porcelain cat sitting up, its left paw raised beckoning, a red collar with a gold
    bell, a gold koban coin held to its chest, pink-lined ears and painted calico spots."""
    rnd = _plant_start(10465)
    white = rgb(248, 246, 240)
    body = ball("Body", 0.07, (0, 0, 0.07), white, sc=(1.0, 0.85, 1.0))
    pat(body, "glaze", rim=0.3, rimc=(0.95, 0.9, 0.85))
    head = ball("Head", 0.06, (0, -0.005, 0.17), white, sc=(1.1, 0.95, 0.95))
    pat(head, "glaze", rim=0.3)
    for sx in (-1, 1):
        blade(f"Ear{sx}", [(-0.02, 0.0), (0.02, 0.0), (0.0, 0.035)], 0.012, white, loc=(sx * 0.04, 0.0, 0.215), rot=(0, sx * 0.25, 0), kind="glaze")
        blade(f"EarIn{sx}", [(-0.012, 0.0), (0.012, 0.0), (0.0, 0.024)], 0.003, rgb(240, 150, 150), loc=(sx * 0.04, -0.008, 0.218), rot=(0, sx * 0.25, 0), kind="mottle")
        _tube(f"Eye{sx}", [(sx * 0.012, -0.062, 0.18), (sx * 0.032, -0.058, 0.184)], [0.004, 0.003], rgb(30, 26, 24), ring=6)
        for k_ in range(2):
            _tube(f"Whisker{sx}{k_}", [(sx * 0.02, -0.06, 0.16 - k_ * 0.006), (sx * 0.06, -0.05, 0.163 - k_ * 0.01)], [0.0012] * 2, rgb(40, 36, 34), ring=5)
    ball("Nose", 0.006, (0, -0.064, 0.168), rgb(230, 120, 130))
    pat(cyl("Collar", 0.052, 0.012, (0, -0.002, 0.125), rgb(200, 30, 36), verts=36), "glaze")
    pat(ball("Bell", 0.014, (0, -0.052, 0.112), rgb(232, 190, 70)), "metal")
    pat(ball("Koban", 0.03, (0.02, -0.062, 0.07), rgb(230, 190, 76), sc=(0.8, 0.15, 1.2)), "metal")
    ball("Paw", 0.022, (-0.075, -0.02, 0.2), white)  # (the raised one, by its cheek)
    rod("Arm", (-0.055, -0.01, 0.12), (-0.075, -0.02, 0.19), 0.017, white)
    ball("PawDown", 0.02, (0.05, -0.055, 0.05), white)
    for i, (x, z_) in enumerate(((0.05, 0.1), (-0.03, 0.04), (0.035, 0.2))):
        ball(f"Spot{i}", 0.018, (x, -0.05 if z_ < 0.15 else -0.035, z_), (rgb(230, 150, 50), rgb(40, 36, 34))[i % 2], sc=(1, 0.2, 0.8))
    _plant_finish("maneki_neko")


def yoyo_balloon_i():
    """Water yo-yos (mizu yōyō): two round rubber balloons full of water, swirled with bright painted stripes, each
    with its looped elastic band, a few drops of water on the ground."""
    rnd = _plant_start(10466)
    for i, (x, y, c, c2) in enumerate(((-0.06, 0.02, rgb(80, 150, 230), rgb(250, 230, 90)), (0.07, -0.02, rgb(240, 100, 150), rgb(120, 220, 160)))):
        b = ball(f"Balloon{i}", 0.065, (x, y, 0.06), c, sc=(1, 1, 0.92), bump=0.02, seed=i)
        pat(b, "glaze", rim=0.9, rimc=(1.0, 1.0, 1.0))
        for k_ in range(4):  # (the painted swirls)
            a = k_ * math.tau / 4 + i
            pts = [(x + math.cos(a + t * 0.25) * 0.066 * math.sin(0.4 + t * 0.3), y + math.sin(a + t * 0.25) * 0.066 * math.sin(0.4 + t * 0.3) - 0.004,
                    0.06 + 0.06 * math.cos(0.4 + t * 0.3)) for t in range(8)]
            _tube(f"Swirl{i}{k_}", pts, [0.003] * len(pts), c2 if k_ % 2 else rgb(250, 250, 250), ring=5)
        ball(f"Knot{i}", 0.009, (x, y, 0.125), c)
        _tube(f"Band{i}", [(x, y, 0.13), (x + 0.01, y - 0.01, 0.2), (x - 0.01, y - 0.02, 0.27), (x, y - 0.02, 0.29)], [0.0018] * 4,
              rgb(240, 236, 226), ring=5)
        _tube(f"Loop{i}", [(x - 0.012, y - 0.02, 0.29), (x, y - 0.02, 0.305), (x + 0.012, y - 0.02, 0.29)], [0.0018] * 3, rgb(240, 236, 226), ring=5, cap=False)
    for k_ in range(5):
        ball(f"Drop{k_}", rnd.uniform(0.004, 0.008), (rnd.uniform(-0.12, 0.14), rnd.uniform(-0.1, -0.05), 0.002), rgb(170, 210, 236), sc=(1, 1, 0.3))
    _plant_finish("yoyo_balloon")


def toro_nagashi_i():
    """A floating lantern (tōrō nagashi): a small square paper lantern glowing warm on its wooden float, a brushed
    character on its side, set on a patch of dark water with rings spreading round it."""
    rnd = _plant_start(10467)
    pat(cyl("Water", 0.19, 0.006, (0, 0, 0.003), rgb(40, 60, 80), verts=48), "mottle", amp=0.12, f=20.0)
    for k_ in range(3):
        _tube(f"RingW{k_}", [(math.cos(a) * (0.1 + k_ * 0.03), math.sin(a) * (0.1 + k_ * 0.03), 0.008) for a in [t * math.tau / 24 for t in range(25)]],
              [0.0018] * 25, rgb(120, 150, 170), ring=5, cap=False)
    pat(box("Float", (0.13, 0.13, 0.025), (0, 0, 0.02), rgb(150, 110, 70), bevel=0.004), "grain", axis="x")
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod(f"Post{sx}{sy}", (sx * 0.05, sy * 0.05, 0.03), (sx * 0.05, sy * 0.05, 0.17), 0.004, rgb(120, 84, 52), wood=True)
    paper = box("Paper", (0.096, 0.096, 0.13), (0, 0, 0.1), rgb(255, 226, 160), bevel=0.002)
    paper["vgrad"] = [*rgb(255, 196, 110), *rgb(255, 240, 200), 0.04, 0.16]
    pat(paper, "fibre")
    for z_ in (0.035, 0.168):
        pat(box(f"Rim{z_}", (0.11, 0.11, 0.008), (0, 0, z_), rgb(120, 84, 52), bevel=0.002), "grain", axis="x")
    for k_ in range(3):
        box(f"Char{k_}", (0.004, 0.003, 0.05 - k_ * 0.01), (-0.016 + k_ * 0.016, -0.05, 0.1), rgb(40, 30, 30), bevel=0.0)
    ball("Flame", 0.012, (0, 0, 0.09), rgb(255, 220, 120), sc=(1, 1, 1.6))
    _plant_finish("toro_nagashi")


def oni_mask_i():
    """An oni mask: a fierce red face, two curved ivory horns, bristling black brows and wild hair, bulging gold eyes,
    a wide snarling mouth with white fangs; on its red cord."""
    rnd = _plant_start(10468)
    red = rgb(200, 44, 36)
    shell = lath("Shell", [(0.0, 0.0), (0.06, 0.004), (0.095, 0.03), (0.1, 0.065)], (0, 0, 0.11), red, verts=40)
    shell.rotation_euler = (math.pi / 2, 0, 0)
    pat(shell, "glaze", rim=0.2, rimc=(0.9, 0.6, 0.5))
    for sx in (-1, 1):
        _tube(f"Horn{sx}", [(sx * 0.05, -0.05, 0.19), (sx * 0.065, -0.06, 0.23), (sx * 0.06, -0.075, 0.26)], [0.016, 0.01, 0.002],
              rgb(236, 226, 196), ring=12)
        ball(f"Eye{sx}", 0.018, (sx * 0.035, -0.1, 0.13), rgb(232, 190, 60), sc=(1.1, 0.6, 0.9))
        ball(f"Pupil{sx}", 0.007, (sx * 0.035, -0.112, 0.13), rgb(20, 18, 18))
        _tube(f"Brow{sx}", [(sx * 0.012, -0.102, 0.158), (sx * 0.04, -0.1, 0.168), (sx * 0.065, -0.09, 0.172)], [0.008, 0.007, 0.003], rgb(24, 20, 20), ring=6)
        _tube(f"Fang{sx}", [(sx * 0.03, -0.11, 0.075), (sx * 0.032, -0.115, 0.05)], [0.007, 0.001], rgb(248, 246, 236), ring=8)
    ball("Nose", 0.022, (0, -0.115, 0.105), red, sc=(1.2, 0.7, 0.8))
    blade("Mouth", [(-0.05, 0.0), (0.05, 0.0), (0.035, 0.02), (-0.035, 0.02)], 0.004, rgb(70, 16, 16), loc=(0, -0.112, 0.06), kind="mottle")
    for k_ in range(14):  # (wild hair over the brow)
        a = rnd.uniform(-1.2, 1.2)
        rod(f"Hair{k_}", (math.sin(a) * 0.07, -0.04, 0.19 + rnd.uniform(0, 0.01)), (math.sin(a) * 0.1, -0.02 + rnd.uniform(-0.02, 0.02), 0.24 + rnd.uniform(0, 0.03)),
            0.004, rgb(30, 26, 26), curve=True)
    _tube("Cord", [(-0.1, -0.04, 0.11), (-0.07, 0.02, 0.21), (0.0, 0.04, 0.25), (0.07, 0.02, 0.21), (0.1, -0.04, 0.11)], [0.003] * 5, rgb(200, 40, 40), ring=6, cap=False)
    _plant_finish("oni_mask")


def tokkuri_i():
    """A sake flask from the potter: a hand-thrown tokkuri in a dark iron glaze with a pale ash glaze running down its
    shoulder, its throwing rings showing, a matching small guinomi cup, on a wooden board."""
    rnd = _plant_start(10469)
    pat(box("Board", (0.28, 0.16, 0.016), (0.02, 0, 0.008), rgb(170, 124, 80), bevel=0.003), "grain", axis="x")
    z = 0.016
    o = lath("Flask", [(0.0, 0.0), (0.045, 0.0), (0.06, 0.03), (0.064, 0.08), (0.05, 0.12), (0.022, 0.155), (0.016, 0.19), (0.024, 0.2), (0.018, 0.205)],
             (-0.03, 0, z), rgb(80, 50, 34), verts=48)
    o["vgrad"] = [*rgb(70, 44, 30), *rgb(200, 190, 160), z + 0.08, z + 0.15]
    pat(o, "glaze", rim=z + 0.205, rimc=(0.86, 0.82, 0.7))
    for k_ in range(5):
        cyl(f"Throw{k_}", 0.0645 - abs(k_ - 2) * 0.004, 0.002, (-0.03, 0, z + 0.04 + k_ * 0.015), rgb(96, 60, 40), verts=40)
    for k_ in range(5):  # (the ash glaze runs)
        a = -1.9 + k_ * 0.35
        _tube(f"Run{k_}", [(-0.03 + math.cos(a) * 0.05, math.sin(a) * 0.05, z + 0.12), (-0.03 + math.cos(a) * 0.064, math.sin(a) * 0.064, z + 0.07)],
              [0.004, 0.002], rgb(196, 190, 150), ring=6)
    pat(lath("Guinomi", [(0.0, 0.0), (0.02, 0.0), (0.03, 0.035), (0.027, 0.036), (0.0, 0.008)], (0.08, -0.04, z), rgb(84, 54, 36), verts=32),
        "glaze", rim=z + 0.036, rimc=(0.86, 0.82, 0.7))
    _plant_finish("tokkuri")


def yuzushu_i():
    """Yuzu liqueur: a tall clear glass bottle of pale golden yuzu-shu with a paper label and a stopper, two bumpy
    yellow yuzu fruits beside it, one with its glossy leaf."""
    rnd = _plant_start(10470)
    o = lath("Bottle", [(0.0, 0.0), (0.045, 0.0), (0.05, 0.01), (0.05, 0.17), (0.02, 0.22), (0.016, 0.27), (0.019, 0.275)], (-0.03, 0, 0),
             rgb(236, 210, 110), verts=48)
    o["vgrad"] = [*rgb(226, 188, 70), *rgb(246, 232, 170), 0.0, 0.2]
    pat(o, "glaze", rim=0.9, rimc=(1.0, 1.0, 0.95))
    pat(cyl("Stopper", 0.018, 0.03, (-0.03, 0, 0.285), rgb(170, 130, 86), verts=20), "pores")
    pat(box("Label", (0.07, 0.004, 0.08), (-0.03, -0.051, 0.09), rgb(244, 236, 214), bevel=0.001), "fibre")
    for k_ in range(3):
        box(f"Ink{k_}", (0.005, 0.002, 0.04 - k_ * 0.01), (-0.045 + k_ * 0.015, -0.054, 0.095), rgb(40, 30, 30), bevel=0.0)
    ball("Seal", 0.008, (-0.005, -0.054, 0.06), rgb(200, 40, 40), sc=(1, 0.3, 1))
    for i, (x, y) in enumerate(((0.07, -0.04), (0.1, 0.04))):
        f = ball(f"Yuzu{i}", 0.038, (x, y, 0.034), rgb(246, 200, 40), sc=(1, 1, 0.85), bump=0.12, seed=i)
        pat(f, "pores", f=180.0)
        ball(f"Stem{i}", 0.005, (x, y, 0.066), rgb(110, 120, 50))
    leaf("Leaf", (0.07, -0.04, 0.066), 0.6, 0.6, 0.06, 0.03, rgb(50, 100, 50), bend=0.3)
    _plant_finish("yuzushu")


def higasa_i():
    """A sun parasol (higasa): a pale pink silk canopy with a white lace edge, open on fine bamboo ribs, its slim
    lacquered handle."""
    rnd = _plant_start(10471)
    # (the umbrella's own build, a light canopy with a white band at its edge for the lace)
    _umbrella("higasa", rgb(226, 130, 156), rgb(252, 248, 244), 10471, janome=True)


# --- D1105: the dango café's and the taiyaki stall's new dishes ------------------------------------------------------

def mitarashi_dango_i():
    """Mitarashi dango: four toasted rice dumplings on a skewer, scorched at their tops, under a glossy amber soy
    glaze running down them, on a white plate."""
    rnd = _plant_start(11051)
    z = plate(0.17, GLAZE_WHITE)
    skewer((-0.2, 0.0, z + 0.035), (0.2, 0.0, z + 0.035))
    for i in range(4):
        x = -0.11 + i * 0.07
        b = ball(f"Dango{i}", 0.04, (x, 0.0, z + 0.04), rgb(236, 214, 170), sc=(0.92, 1.0, 0.95), bump=0.012, seed=i)
        pat(b, "char", f=80.0, charc=(0.55, 0.32, 0.14))
        g = ball(f"Glaze{i}", 0.0425, (x, 0.0, z + 0.042), rgb(128, 62, 20), sc=(0.94, 1.02, 0.93), bump=0.025, seed=i + 9)
        pat(g, "mottle", amp=0.18, f=45.0)
    pool = ball("GlazePool", 0.09, (0.01, 0.025, z + 0.003), rgb(118, 56, 18), sc=(1.5, 0.45, 0.03), bump=0.06, seed=4)
    pat(pool, "mottle", amp=0.15, f=30.0)
    pat(skewer_part(), "grain", axis="x")
    _plant_finish("mitarashi_dango")


def goma_dango_i():
    """Goma dango: three dumplings rolled in black sesame paste, flecked with seeds, on a skewer on a red lacquer
    plate."""
    rnd = _plant_start(11052)
    z = plate(0.16, LACQUER_RED)
    skewer((-0.17, 0.0, z + 0.035), (0.17, 0.0, z + 0.035))
    for i in range(3):
        b = ball(f"Dango{i}", 0.046, (-0.09 + i * 0.088, 0.0, z + 0.042), rgb(58, 54, 54), sc=(0.92, 1.0, 0.95), bump=0.015, seed=i)
        pat(b, "speckle", f=700.0, dark=(0.86, 0.82, 0.74))  # (the seeds, pale on the dark paste)
    pat(skewer_part(), "grain", axis="x")
    _plant_finish("goma_dango")


def taiyaki_cake(name, c, loc, h=0.032, length=0.25, cut=None, rot=0.0, charc=(0.46, 0.24, 0.08)):
    """D1106 (the owner: "the dish with the fish does not look like a fish at all"): a taiyaki as it comes out of its
    iron mould, lying on its side: a plump cake in a fish's outline seen from above (a round body, a narrow waist, a
    notched fan tail, the back and belly fins as soft lobes), puffed highest in the middle and thin at its edges; the
    head to +x. `cut` (0..1 along it): only the part ahead of it (a broken-off head), its broken face open."""
    L = length
    N_U, N_V = 64, 22

    def half_width(u):  # (u 0 tail end .. 1 nose)
        if u < 0.22:  # (the fan tail, notched at its end)
            fan = 0.075 * L / 0.25 * (1.0 - u / 0.22) ** 0.7 + 0.016 * L / 0.25
            return fan
        if u < 0.3:  # (the waist)
            return 0.018 * L / 0.25 + (u - 0.22) / 0.08 * 0.02 * L / 0.25
        b = (u - 0.3) / 0.7  # (the body: an egg, fullest a third of the way, round at the nose)
        nose = 1.0 if b < 0.78 else math.cos((b - 0.78) / 0.22 * math.pi / 2) ** 0.8  # (the head rounding to the mouth)
        return 0.072 * L / 0.25 * (math.sin(math.pi * min(1.0, b * 0.7 + 0.18)) ** 0.5) * nose * (1.0 + 0.12 * math.sin(math.pi * b)) + 0.004

    def fins(u, v):  # (soft lobes for the back and belly fins along the body's top and bottom edges)
        if 0.38 < u < 0.78:
            return 1.0 + 0.16 * math.sin(math.pi * (u - 0.38) / 0.4)
        return 1.0

    u0 = 0.0 if cut is None else cut
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rows = []
    for i in range(N_U + 1):
        u = u0 + (1.0 - u0) * i / N_U
        hw = half_width(u)
        x = -L / 2 + u * L
        if u < 0.06:  # (the tail's notch)
            notch = 0.6 * (1.0 - u / 0.06)
        else:
            notch = 0.0
        row = []
        for j in range(N_V + 1):
            v = -1.0 + 2.0 * j / N_V
            w = hw * fins(u, v)
            y = v * w
            if notch and abs(v) < notch:
                x_ = x + (notch - abs(v)) * 0.04 * L / 0.25
            else:
                x_ = x
            body = 1.0 if u > 0.3 else (0.45 if u < 0.22 else 0.45 + (u - 0.22) / 0.08 * 0.55)
            nose = 1.0 if u < 0.92 else max(0.2, 1.0 - (u - 0.92) / 0.08 * 0.8)
            z = h * body * nose * (1.0 - v * v) ** 0.55
            row.append(bm.verts.new((x_, y, z)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for j in range(N_V):
            bm.faces.new([a[j], b[j], b[j + 1], a[j + 1]])
    if cut is not None:  # (its broken face: closed up, to be covered by what is inside)
        bm.faces.new(list(reversed(rows[0])))
    for f_ in bm.faces:
        f_.smooth = True
    if cut is not None:  # (closed: Blender turns its faces outward; an open top is wound facing up already)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (0, 0, rot)
    me.materials.append(M())
    pat(o, "taiyaki", h=h, tail_x=-L / 2 + 0.3 * L, head_x=-L / 2 + 0.8 * L, f=95.0 * 0.25 / L, charc=charc)
    P(o, c)
    # (the eye: a round boss; the mouth: a small curved slit)
    if cut is None or cut < 0.8:
        ex = loc[0] + math.cos(rot) * (L * 0.36) - math.sin(rot) * (L * 0.025)
        ey = loc[1] + math.sin(rot) * (L * 0.36) + math.cos(rot) * (L * 0.025)
        ball(name + "Eye", 0.017 * L / 0.25, (ex, ey, loc[2] + h * 0.62), tuple(Vector(c) * 0.86), sc=(1, 1, 0.5))
        ball(name + "EyeDot", 0.008 * L / 0.25, (ex, ey, loc[2] + h * 0.74), tuple(Vector(c) * 0.5), sc=(1, 1, 0.5))
    return o


def _taiyaki_body(name, back, belly, fin, z, x=0.0, rot=0.0):
    b = fish(name, length=0.24, height=0.12, back=back, belly=belly, fin=fin, z=0.0, flat=0.024, tail=0.8)
    pat(b, "scales", f=70.0, mid=999.0)
    for o, _ in cp.PARTS:
        if o.name.startswith((name, "Tail", "Dorsal", "Anal", "Iris", "Pupil", "Glint", "Pectoral")) and o.get("_tb") is None:
            o["_tb"] = 1
            o.rotation_euler = (math.pi / 2, 0, rot)
            o.location.z += z + 0.025
            o.location.x += x
            if not o.name.startswith(("Iris", "Pupil", "Glint", name)):
                pat(o, "char", f=60.0, charc=(0.5, 0.28, 0.1))
    return b


def custard_taiyaki_i():
    """Custard taiyaki: a pale golden fish-shaped cake, and its head broken off beside it, the thick yellow custard
    showing inside."""
    rnd = _plant_start(11053)
    z = plate(0.17, GLAZE_WHITE)
    taiyaki_cake("Taiyaki", rgb(236, 184, 100), (-0.03, 0.04, z), rot=0.3, length=0.2)
    head = taiyaki_cake("Head", rgb(236, 184, 100), (0.02, -0.04, z), rot=-0.6, length=0.18, cut=0.55)
    # (its broken face: the thick custard welling out)
    bx, by = 0.02 + math.cos(-0.6) * (-0.09 + 0.55 * 0.18), -0.04 + math.sin(-0.6) * (-0.09 + 0.55 * 0.18)
    cu = ball("Custard", 0.032, (bx, by, z + 0.016), rgb(250, 212, 96), sc=(0.5, 1.0, 0.6), bump=0.06, seed=3)
    cu.rotation_euler = (0, 0, -0.6)
    pat(cu, "mottle", amp=0.08, f=60.0)
    _plant_finish("custard_taiyaki")


def matcha_taiyaki_i():
    """Matcha taiyaki: a fish-shaped cake of green tea batter, its scales toasted darker, dusted with matcha, on a
    dark plate."""
    rnd = _plant_start(11054)
    z = plate(0.17, LACQUER_BLACK)
    taiyaki_cake("Taiyaki", rgb(112, 140, 62), (0.0, 0.0, z), rot=0.25, charc=(0.28, 0.30, 0.12))
    _plant_finish("matcha_taiyaki")


ALL.update({"mitarashi_dango": mitarashi_dango_i, "goma_dango": goma_dango_i, "custard_taiyaki": custard_taiyaki_i,
            "matcha_taiyaki": matcha_taiyaki_i})


ALL.update({"ebi_gyoza": ebi_gyoza_i, "harumaki": harumaki_i, "ichigo_kakigori": ichigo_kakigori_i, "uji_kintoki": uji_kintoki_i,
            "furofuki_daikon": furofuki_daikon_i, "mochi_kinchaku": mochi_kinchaku_i, "hiroshimayaki": hiroshimayaki_i,
            "monjayaki": monjayaki_i, "ikayaki": ikayaki_i, "akashiyaki": akashiyaki_i, "ebi_tempura": ebi_tempura_i,
            "kakiage": kakiage_i, "hamaya": hamaya_i, "sensu": sensu_i, "maneki_neko": maneki_neko_i,
            "yoyo_balloon": yoyo_balloon_i, "toro_nagashi": toro_nagashi_i, "oni_mask": oni_mask_i, "tokkuri": tokkuri_i,
            "yuzushu": yuzushu_i, "higasa": higasa_i})

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or (list(ALL) + PLANT_CROPS):
        try:
            ALL[n]() if n in ALL else plant_crop(n)
        except Exception as e:  # (one broken icon never stops the rest: it is reported)
            import traceback
            traceback.print_exc()
            print("FAILED", n, e)
