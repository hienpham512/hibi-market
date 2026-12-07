"""The owner's own model (a Tripo GLB: one textured mesh, about 1.9 million triangles, no skeleton) made into a game
character: reduced to the triangle budget, its painted texture kept, on our rig with our walk, sitting and actions.

  blender -b --factory-startup --python tools/blender/tripo_character.py -- <source.glb> <out.glb> [triangles]

It stands in an A-pose (arms hanging a little out), so the rig's bones are laid along its own limbs (measured by
slicing the model: tools note in docs/decisions.md) before it is weighted; Hibi Town's poses then aim each limb the
same way on it (hibi_body._set_pose). Its body, clothes and hair are one piece: no outfit or hair swapping, and its
face is painted into the texture (no expressions or blinking).
"""
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import market_kit as k  # noqa: E402
import hibi_body as hb  # noqa: E402

HEIGHT = 36.6 * hb.U   # the figure as tall as our characters (Hibi Town's 36.6 px), hair included
TRIANGLES = 7000       # the dressed character's budget, nothing else drawn (its clothes and hair are in the mesh)

# its joints, as fractions of its height (own right r, up, forward f), measured from the model
JOINTS = {
    "shoulder": (0.098, 0.655, 0.0), "elbow": (0.132, 0.500, 0.010), "wrist": (0.140, 0.405, 0.008),
    "hand": (0.145, 0.335, 0.0), "hip": (0.055, 0.400, 0.0), "knee": (0.058, 0.180, 0.0),
    "ankle": (0.068, 0.070, 0.0), "toe": (0.070, 0.020, 0.080),
}


def j(name, sg):
    r, up, f = JOINTS[name]
    return hb.v(sg * r * 36.6, up * 36.6, f * 36.6)


def lay_limbs(rig):
    """The rig's arm and leg bones along the model's own limbs (it stands in an A-pose, not our T)."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for sg, s in ((1, "r"), (-1, "l")):
        sh, el, wr, ha = j("shoulder", sg), j("elbow", sg), j("wrist", sg), j("hand", sg)
        hip, kn, an, toe = j("hip", sg), j("knee", sg), j("ankle", sg), j("toe", sg)
        bones = {f"upperarm.{s}": (sh, el), f"lowerarm.{s}": (el, wr), f"wrist.{s}": (wr, ha),
                 f"hand.{s}": (ha, ha + (ha - wr).normalized() * 0.06),
                 f"upperleg.{s}": (hip, kn), f"lowerleg.{s}": (kn, an), f"foot.{s}": (an, toe),
                 f"toes.{s}": (toe, toe + Vector((0, -0.07, 0)))}
        for name, (head, tail) in bones.items():
            if name in eb:
                eb[name].head, eb[name].tail = head, tail
    bpy.ops.object.mode_set(mode="OBJECT")


def load_model(path, triangles):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for o in [o for o in bpy.data.objects if o not in before and o.type != "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.parent = None
    top = max((obj.matrix_world @ vv.co).z for vv in obj.data.vertices)
    obj.scale = obj.scale * (HEIGHT / top)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")  # the scan's split seams welded, so it reduces cleanly
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0004)
    bpy.ops.object.mode_set(mode="OBJECT")
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    dec = obj.modifiers.new("Budget", "DECIMATE")
    dec.ratio = min(1.0, triangles / tris)
    bpy.ops.object.modifier_apply(modifier="Budget")
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.name = obj.data.name = "Body"
    for m in obj.data.materials:  # an ordinary toon material with its painted texture (ToonMaterials)
        m.name = "TripoBoy"
    print(f"model: {tris} -> {sum(len(p.vertices) - 2 for p in obj.data.polygons)} triangles")
    return obj


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    src, out = args[0], args[1]
    triangles = int(args[2]) if len(args) > 2 else TRIANGLES
    k.reset()
    rig = hb.kaykit_rig()
    lay_limbs(rig)
    body = load_model(src, triangles)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    print("vertex groups:", len(body.vertex_groups))
    hb.hibi_actions(rig)
    k.export(out)


if __name__ == "__main__":
    main()
