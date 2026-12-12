"""The owner, 12 Dec: "I put a reference for the cow in art_source/ref/cute cow 3d model.glb: redraw it like this". The
owner's own Tripo model (the cast's route: docs/npc-prompts.md) made a game animal: cleaned (its stray floating bits
gone), lightened, sized like the other animals, given the same skeleton as animals_rig.py's (hips, chest, neck, head,
ears, two tail bones, three bones a leg) by automatic weights, and the same keyed actions (walk, idle, eat, sleep), its
painted textures kept. The game plays it like every other animal (AnimalMotion).

  ICON_OUT=assets/models/animals blender -b --factory-startup --python tools/blender/animals_tripo.py -- [ids]

Front -Y in Blender (+Z in Godot), standing on z = 0, metres.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402
import animals_rig as ar  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def _clean(ob, keep_fraction=0.002):
    """Welds the mesh's seams (a Tripo mesh is cut into pieces along its texture's seams), then drops the loose
    islands smaller than `keep_fraction` of it (crumbs floating by a mouth)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0004)
    bm.verts.ensure_lookup_table()
    seen = set()
    islands = []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, part = [v], []
        seen.add(v.index)
        while stack:
            cur = stack.pop()
            part.append(cur)
            for e in cur.link_edges:
                o = e.other_vert(cur)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        islands.append(part)
    total = len(bm.verts)
    big = max(islands, key=len)
    span = max((max(v.co[i] for v in big) - min(v.co[i] for v in big)) for i in range(3))

    def size(part):
        return max((max(v.co[i] for v in part) - min(v.co[i] for v in part)) for i in range(3))
    # (a crumb: a small loose piece, tiny next to the animal)
    drop = [v for part in islands if part is not big and (len(part) < total * keep_fraction or size(part) < span * 0.03) for v in part]
    bmesh.ops.delete(bm, geom=drop, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    return len(drop)


def paint_spots(ob, spots, colour, out_png):
    """Paints patches into the model's own colour texture (the owner, 12 Dec: "the back is too white, add a few black
    patches"): each spot an ellipsoid (centre on the surface, half-sizes) with a gently wavy edge; every triangle it
    touches is filled in the texture's own UV space where its surface lies inside the spot. Saved as a PNG beside the
    script's output and used by the material."""
    import numpy as np
    from mathutils import noise
    mat = ob.data.materials[0]
    tex = next(n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and any(
        l.to_socket.name == "Base Color" for l in n.outputs["Color"].links))
    img = tex.image
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = ob.data.uv_layers.active.data
    ob.data.calc_loop_triangles()
    col = np.array(colour, dtype=np.float32)

    def inside(p):
        best = 0.0
        for i, (c, r) in enumerate(spots):
            d = Vector(((p.x - c.x) / r[0], (p.y - c.y) / r[1], (p.z - c.z) / r[2])).length
            d += 0.12 * noise.noise(p * 9.0 + Vector((i * 3.1, i * 1.7, 0)))
            best = max(best, 1.0 - max(0.0, min(1.0, (d - 0.94) / 0.06)))
        return best
    reach = max(max(r) for _, r in spots) * 1.25
    filled = 0
    for tri in ob.data.loop_triangles:
        vs = [ob.data.vertices[i].co for i in tri.vertices]
        if min(min((v - c).length for c, _ in spots) for v in vs) > reach:
            continue
        uvs = [Vector((uv[l].uv[0] * w, uv[l].uv[1] * h)) for l in tri.loops]
        x0, x1 = int(max(0, min(u.x for u in uvs))), int(min(w - 1, max(u.x for u in uvs) + 1))
        y0, y1 = int(max(0, min(u.y for u in uvs))), int(min(h - 1, max(u.y for u in uvs) + 1))
        a, b, c = uvs
        den = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
        if abs(den) < 1e-9:
            continue
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                l1 = ((b.y - c.y) * (xx + 0.5 - c.x) + (c.x - b.x) * (yy + 0.5 - c.y)) / den
                l2 = ((c.y - a.y) * (xx + 0.5 - c.x) + (a.x - c.x) * (yy + 0.5 - c.y)) / den
                l3 = 1.0 - l1 - l2
                if min(l1, l2, l3) < -0.08:  # (a little past each edge: no light cracks where the texture's pieces meet)
                    continue
                m = inside(vs[0] * l1 + vs[1] * l2 + vs[2] * l3)
                if m > 0.0:
                    px[yy, xx, :3] = px[yy, xx, :3] * (1.0 - m) + col * m
                    filled += 1
    img2 = bpy.data.images.new(img.name + "_spots", w, h, alpha=False)
    img2.pixels.foreach_set(px.ravel())
    img2.filepath_raw = out_png
    img2.file_format = "PNG"
    img2.save()
    tex.image = img2
    print("TRIPO spots painted", filled, "texels")


def from_tripo(name, src, height, act=None, mat_name="Animal__character", spots=None):
    ar.reset()
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    for o in list(bpy.data.objects):  # (only the mesh: the importer's empties go)
        if o != ob:
            bpy.data.objects.remove(o)
    ob.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    dropped = _clean(ob)
    dec = ob.modifiers.new("Lighter", "DECIMATE")  # (~60k triangles: a herd of them costs nothing much)
    dec.ratio = min(1.0, 60000.0 / max(1, sum(len(p.vertices) - 2 for p in ob.data.polygons)))
    bpy.ops.object.modifier_apply(modifier=dec.name)
    pts = [v.co.copy() for v in ob.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    s = height / max(1e-6, hi.z - lo.z)
    for v in ob.data.vertices:  # (sized; centred; standing on z = 0)
        v.co = Vector(((v.co.x - (lo.x + hi.x) * 0.5) * s, (v.co.y - (lo.y + hi.y) * 0.5) * s, (v.co.z - lo.z) * s))
    pts = [v.co.copy() for v in ob.data.vertices]
    H = height
    ymin, ymax = min(p.y for p in pts), max(p.y for p in pts)
    print("TRIPO", name, "dropped", dropped, "verts", len(pts), "tris", sum(len(p.vertices) - 2 for p in ob.data.polygons))

    # landmarks read from the mesh itself
    feet = {}
    for sx, sy, key in ((-1, -1, "FL"), (1, -1, "FR"), (-1, 1, "BL"), (1, 1, "BR")):
        q = [p for p in pts if p.z < 0.05 * H and p.x * sx > 0.01 * H and p.y * sy > 0.0]
        feet[key] = sum(q, Vector()) / max(1, len(q)) if q else Vector((sx * 0.15 * H, sy * 0.2 * H, 0))
    head_q = [p for p in pts if p.y < ymin + 0.3 * (ymax - ymin) and p.z > 0.55 * H]
    HEAD = sum(head_q, Vector()) / max(1, len(head_q))
    body_q = [p for p in pts if 0.3 * H < p.z < 0.6 * H and p.y > ymin + 0.25 * (ymax - ymin)]
    BODY = sum(body_q, Vector()) / max(1, len(body_q))
    belly = min((p.z for p in pts if abs(p.x) < 0.05 * H and abs(p.y - BODY.y) < 0.05 * H), default=0.3 * H)
    ear_q = [p for p in pts if abs(p.z - (HEAD.z + 0.08 * H)) < 0.1 * H and p.y < HEAD.y + 0.15 * H]
    ears = {}
    for sx in (-1, 1):
        side = [p for p in ear_q if p.x * sx > 0]
        tip = max(side, key=lambda p: p.x * sx) if side else HEAD + Vector((sx * 0.3 * H, 0, 0))
        ears[sx] = (Vector((tip.x * 0.55, tip.y, tip.z)), tip)
    tail_q = [p for p in pts if p.y > ymax - 0.06 * (ymax - ymin)]
    tail_end = min(tail_q, key=lambda p: p.z) if tail_q else Vector((0, ymax, 0.4 * H))
    tail_root = Vector((0, BODY.y + 0.75 * (ymax - BODY.y), BODY.z + 0.12 * H))
    print("TRIPO marks head", tuple(round(x, 2) for x in HEAD), "body", tuple(round(x, 2) for x in BODY), "belly", round(belly, 2),
          "feet", {k: tuple(round(x, 2) for x in v) for k, v in feet.items()})

    top = max(belly + 0.03 * H, BODY.z - 0.12 * H)  # (the legs' bones start up inside the body: the whole leg swings)
    chest_y = BODY.y - 0.12 * H
    bones = [("Hips", (0, BODY.y + 0.12 * H, BODY.z), (0, BODY.y - 0.02 * H, BODY.z), None),
             ("Chest", (0, BODY.y - 0.02 * H, BODY.z), (0, chest_y, BODY.z + 0.08 * H), "Hips"),
             ("Neck", (0, chest_y, BODY.z + 0.08 * H), tuple(HEAD + Vector((0, 0.08 * H, -0.12 * H))), "Chest"),
             ("Head", tuple(HEAD + Vector((0, 0.08 * H, -0.12 * H))), tuple(HEAD + Vector((0, -0.16 * H, -0.08 * H))), "Neck"),
             ("EarL", tuple(ears[-1][0]), tuple(ears[-1][1]), "Head"), ("EarR", tuple(ears[1][0]), tuple(ears[1][1]), "Head"),
             ("Tail1", tuple(tail_root), tuple(tail_root.lerp(tail_end, 0.5)), "Hips"), ("Tail2", tuple(tail_root.lerp(tail_end, 0.5)), tuple(tail_end), "Tail1")]
    legs = {"FL": ("ArmL", "ForeL", "HoofFL"), "FR": ("ArmR", "ForeR", "HoofFR"), "BL": ("ThighL", "ShinL", "HoofBL"), "BR": ("ThighR", "ShinR", "HoofBR")}
    for key, (up, lo_, ft) in legs.items():
        f = feet[key]
        parent = "Chest" if key[0] == "F" else "Hips"
        mid = (top + 0.07 * H) * 0.5
        bones += [(up, (f.x, f.y, top + 0.05 * H), (f.x, f.y, mid), parent), (lo_, (f.x, f.y, mid), (f.x, f.y, 0.07 * H), up),
                  (ft, (f.x, f.y, 0.07 * H), (f.x, f.y - 0.02 * H, 0.0), lo_)]
    if spots:  # (patches placed on the real surface: each aimed at a point given in the body's units (H), found from the
        # body's middle; the head, big and overhanging, is never in the way)
        placed = []
        for at, r in spots:
            aim = Vector(at) * H
            centre = ar.surface(ob, Vector((0, BODY.y + 0.1 * H, BODY.z)), aim - Vector((0, BODY.y + 0.1 * H, BODY.z)))
            placed.append((centre, tuple(x * H for x in r)))
        os.makedirs(os.path.join(ROOT, "art_source/build"), exist_ok=True)
        paint_spots(ob, placed, (0.11, 0.105, 0.115), os.path.join(ROOT, "art_source/build", name + "_basecolor.png"))
    rig = ar.armature(bones)
    body = ar.bind(ob, [], rig)
    for m in body.data.materials:
        if m is not None:
            m.name = mat_name  # (ToonMaterials: the textured look of a character; its painted texture kept)
    spec = dict(swing=0.36, lift=0.7, bob=0.012 * H, nod=0.05, eat_drop=0.7, lie=0.24 * H)
    spec.update(act or {})
    ar.quad_actions(rig, legs, spec)
    ar.export(name)


def _load(src, height):
    """The model imported, joined, cleaned, lightened, sized and standing on z = 0; returns it and its points."""
    ar.reset()
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    for o in list(bpy.data.objects):
        if o != ob:
            bpy.data.objects.remove(o)
    ob.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    dropped = _clean(ob)
    dec = ob.modifiers.new("Lighter", "DECIMATE")
    dec.ratio = min(1.0, 60000.0 / max(1, sum(len(p.vertices) - 2 for p in ob.data.polygons)))
    bpy.ops.object.modifier_apply(modifier=dec.name)
    pts = [v.co.copy() for v in ob.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    s = height / max(1e-6, hi.z - lo.z)
    for v in ob.data.vertices:
        v.co = Vector(((v.co.x - (lo.x + hi.x) * 0.5) * s, (v.co.y - (lo.y + hi.y) * 0.5) * s, (v.co.z - lo.z) * s))
    print("TRIPO", os.path.basename(src), "dropped", dropped, "verts", len(ob.data.vertices))
    return ob, [v.co.copy() for v in ob.data.vertices]


def _mean(q, fallback):
    return sum(q, Vector()) / len(q) if q else Vector(fallback)


def from_tripo_bird(name, src, height, mat_name="Animal__character"):
    """A bird from the owner's own model: its feet, hips, head, wings and tail read from the mesh; animals_rig's bird
    skeleton (hips, chest, neck, head, both wings, a tail, three bones a leg) and keyed actions (a waddling walk, an
    idle, pecking, sleeping)."""
    ob, pts = _load(src, height)
    H = height
    ymin, ymax = min(p.y for p in pts), max(p.y for p in pts)
    feet = {}
    for sd, sx in (("L", -1), ("R", 1)):
        feet[sd] = _mean([p for p in pts if p.z < 0.04 * H and p.x * sx > 0.0], (sx * 0.1 * H, 0, 0))
    under = [p.z for p in pts if abs(p.x) < 0.04 * H and 0.08 * H < p.z < 0.5 * H]
    hip_z = (min(under) if under else 0.2 * H) + 0.04 * H  # (where the legs go into the body)
    BODY = _mean([p for p in pts if hip_z < p.z < 0.55 * H], (0, 0, 0.35 * H))
    HEAD = _mean([p for p in pts if p.z > 0.68 * H and p.y < BODY.y + 0.05 * H], (0, -0.05 * H, 0.8 * H))
    wings = {}
    for sd, sx in (("L", -1), ("R", 1)):
        side = [p for p in pts if p.x * sx > 0.0 and 0.25 * H < p.z < 0.6 * H]
        far = max(side, key=lambda p: p.x * sx) if side else Vector((sx * 0.3 * H, 0, 0.4 * H))
        wings[sd] = far
    tail = _mean([p for p in pts if p.y > ymax - 0.08 * (ymax - ymin) and p.z > hip_z], (0, ymax, 0.4 * H))
    print("TRIPO marks head", tuple(round(x, 2) for x in HEAD), "body", tuple(round(x, 2) for x in BODY), "hip", round(hip_z, 2),
          "feet", {k: tuple(round(x, 2) for x in v) for k, v in feet.items()}, "tail", tuple(round(x, 2) for x in tail))
    # (chest, neck and head kept shallow, pointing mostly forward: a near-upright bone gets its roll turned by the
    # armature, which flips its nod; the cow had the same rule)
    neck0 = Vector((0, HEAD.y + 0.12 * H, HEAD.z - 0.2 * H))
    neck1 = Vector((0, HEAD.y - 0.06 * H, HEAD.z - 0.12 * H))
    bones = [("Hips", (0, BODY.y + 0.08 * H, BODY.z), (0, BODY.y - 0.02 * H, BODY.z), None),
             ("Chest", (0, BODY.y + 0.06 * H, BODY.z), (0, BODY.y - 0.12 * H, BODY.z + 0.08 * H), "Hips"),
             ("Neck", tuple(neck0), tuple(neck1), "Chest"),
             ("Head", tuple(neck1), tuple(HEAD + Vector((0, -0.3 * H, -0.06 * H))), "Neck"),
             ("Tail1", (0, tail.y - 0.06 * H, tail.z), tuple(tail + Vector((0, 0.04 * H, 0.03 * H))), "Hips")]
    for sd, sx in (("L", -1), ("R", 1)):
        w = wings[sd]
        bones.append((f"Wing{sd}", (w.x * 0.6, w.y - 0.04 * H, w.z + 0.08 * H), (w.x, w.y + 0.04 * H, w.z - 0.06 * H), "Chest"))
        f = feet[sd]
        knee = (hip_z + 0.06 * H) * 0.5
        bones += [(f"Thigh{sd}", (f.x, f.y, hip_z + 0.06 * H), (f.x, f.y, knee), "Hips"),
                  (f"Shin{sd}", (f.x, f.y, knee), (f.x, f.y, 0.03 * H), f"Thigh{sd}"),
                  (f"Foot{sd}", (f.x, f.y, 0.03 * H), (f.x, f.y - 0.06 * H, 0.0), f"Shin{sd}")]
    rig = ar.armature(bones)
    body = ar.bind(ob, [], rig)
    for m in body.data.materials:
        if m is not None:
            m.name = mat_name
    ar.bird_actions(rig, dict(bob=0.01 * H, lie=hip_z * 0.7))
    ar.export(name)


ITEMS = {
    "a01_chicken": lambda: from_tripo_bird("a01_chicken", os.path.join(ROOT, "art_source/ref/cute chicken 3d model.glb"), 0.45,
                                           mat_name="Hen__character"),
    "a03_shiba": lambda: from_tripo("a03_shiba", os.path.join(ROOT, "art_source/ref/shiba inu 3d model.glb"), 0.5, mat_name="Shiba__character",
                                    act=dict(eat_drop=0.42, eat_head=0.12, sleep_nod=0.3)),
    "a02_cow": lambda: from_tripo("a02_cow", os.path.join(ROOT, "art_source/ref/cute cow 3d model.glb"), 1.05, mat_name="Cow__character",
                                  spots=[((0.06, 0.12, 0.7), (0.11, 0.12, 0.07)),     # (across the top of the back)
                                         ((-0.07, 0.36, 0.62), (0.1, 0.07, 0.1)),    # (over the rump)
                                         ((-0.2, 0.36, 0.45), (0.06, 0.08, 0.08)),   # (the left hip, behind)
                                         ((0.22, 0.24, 0.55), (0.06, 0.1, 0.08)),    # (the right side, towards the back)
                                         ((0.12, 0.42, 0.3), (0.06, 0.05, 0.07))]),  # (the back of the right thigh)
}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ITEMS):
        try:
            ITEMS[name]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
