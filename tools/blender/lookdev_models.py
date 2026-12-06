"""Milestone 1 look-dev models (docs/mvp-roadmap.md): one stall, one field, one
tree and a few cozy props, built with market_kit and exported to assets/models/.

  blender -b --factory-startup --python tools/blender/lookdev_models.py -- [names]

Run from the project root. Fronts face -Y in Blender (+Z in Godot). Every model
has finished sides and back (the camera rotates and zooms in; art bible "Camera").
Names follow type_name_variant (art bible "Asset naming").
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.abspath("assets/models")

WOOD = (0.86, 0.64, 0.40)
WOOD_LIGHT = (0.96, 0.83, 0.60)
WOOD_DARK = (0.66, 0.46, 0.30)
CREAM = (0.98, 0.92, 0.78)
TILE = (0.34, 0.60, 0.62)      # soft teal kawara (Hibi Town's roof family)
VERMILION = (0.85, 0.30, 0.20)
SOIL = (0.62, 0.43, 0.29)
SOIL_DARK = (0.54, 0.36, 0.24)
STONE = (0.78, 0.76, 0.70)
STONE_DARK = (0.64, 0.62, 0.57)
BURLAP = (0.80, 0.68, 0.48)
PAPER = (0.95, 0.52, 0.34)     # lantern paper: vermilion-orange, glows at night


def stall_sweets():
    """A sweets stall (甘味処の屋台): plank counter, four posts, a tiled gable
    roof, an indigo noren, a red paper lantern, trays of mochi and dango, and
    the clutter that makes it lived in."""
    k.reset()
    rnd = random.Random(7)
    wood = k.mat("Wood", WOOD, grain=True)
    light = k.mat("WoodLight", WOOD_LIGHT, grain=True)
    dark = k.mat("WoodDark", WOOD_DARK, grain=True)
    stone = k.mat("Stone", STONE)
    # a low stone footing and a plank floor
    k.box("Footing", (2.7, 1.5, 0.12), (0, 0, 0.06), stone, bevel=0.04, outline=0.016)
    k.planks("Floor", 2.5, 0.06, (0, 0, 0.15), light, 9, thickness=1.3, rnd=rnd, gap=0.01)
    # the counter: plank panels front and sides, a thick top board
    k.planks("Front", 2.3, 0.8, (0, -0.48, 0.55), wood, 10, rnd=rnd)
    for x in (-1.13, 1.13):
        k.planks("Side", 0.9, 0.8, (x, -0.05, 0.55), wood, 4, axis="Y", rnd=rnd)
    k.box("Skirt", (2.42, 0.08, 0.1), (0, -0.52, 0.2), dark, bevel=0.02)
    k.box("Counter", (2.5, 0.72, 0.07), (0, -0.2, 0.98), light, bevel=0.025, outline=0.016)
    k.box("CounterLip", (2.52, 0.06, 0.05), (0, -0.56, 1.03), dark, bevel=0.015)
    # back wall low shelf with jars
    k.planks("Back", 2.3, 0.9, (0, 0.6, 0.6), wood, 10, rnd=rnd)
    k.box("Shelf", (2.2, 0.28, 0.05), (0, 0.45, 1.25), light, bevel=0.015)
    for i, x in enumerate((-0.8, -0.45, 0.4, 0.8)):
        k.lathe(f"Jar{i}", [(0.0, 0), (0.08, 0.0), (0.1, 0.06), (0.09, 0.16), (0.06, 0.19), (0.065, 0.22), (0.0, 0.22)], (x, 0.45, 1.28),
                k.mat("Jar", (0.72, 0.56, 0.42) if i % 2 else (0.56, 0.62, 0.52)), verts=18, outline=0.01)
    # posts and beams
    for x in (-1.18, 1.18):
        for y in (-0.6, 0.62):
            k.box("Post", (0.11, 0.11, 2.05), (x, y, 1.12), dark, bevel=0.025, rot=(0, rnd.uniform(-0.012, 0.012), 0), outline=0.016)
    for y in (-0.6, 0.62):
        k.box("Beam", (2.55, 0.12, 0.12), (0, y, 2.12), dark, bevel=0.025, outline=0.016)
    for x in (-1.18, 1.18):
        k.box("TieBeam", (0.12, 1.36, 0.1), (x, 0.01, 2.12), dark, bevel=0.025)
    # the roof
    k.gable_roof("Roof", 2.4, 1.3, 0.5, (0, 0.01, 2.18), k.mat("Tile", TILE), rows=6, overhang=0.22, rnd=rnd)
    # gable boards (triangles) so the roof has finished ends
    for x in (-1.2, 1.2):
        k.box("Gable", (0.06, 1.2, 0.36), (x, 0.01, 2.36), wood, bevel=0.02)
    # the noren: three indigo panels hanging from the front beam
    k.card("Noren", "noren_indigo", (2.0, 0.62), (0, -0.67, 1.79), (math.pi / 2, 0, 0))
    k.box("NorenRod", (2.2, 0.04, 0.04), (0, -0.67, 2.08), dark, bevel=0.012, outline=0.01)
    # a red paper lantern at the front-left corner, glowing at night
    paper = k.mat("LanternPaper", PAPER, glow=True)
    k.lathe("Lantern", [(0.0, 0), (0.1, 0.0), (0.15, 0.06), (0.17, 0.16), (0.15, 0.27), (0.1, 0.33), (0.0, 0.33)], (-1.3, -0.72, 1.55), paper, verts=22)
    for z in (1.55, 1.88):
        k.cyl("LanternCap", 0.1, 0.04, (-1.3, -0.72, z), dark, verts=16, outline=0.01)
    k.cyl("LanternCord", 0.008, 0.2, (-1.3, -0.72, 1.98), dark, verts=6, outline=0)
    # sweets on the counter: two trays of mochi and a plate of dango skewers
    tray = k.mat("Tray", (0.74, 0.40, 0.28))
    for tx in (-0.7, 0.05):
        k.box("Tray", (0.5, 0.34, 0.03), (tx, -0.28, 1.03), tray, bevel=0.01, outline=0.01)
        for i in range(3):
            for j in range(2):
                tint = rnd.choice(((0.98, 0.95, 0.88), (0.98, 0.80, 0.82), (0.72, 0.84, 0.56)))
                k.blob("Mochi", (0.11, 0.11, 0.07), (tx - 0.15 + i * 0.15, -0.35 + j * 0.14, 1.08), k.mat("Mochi", tint), outline=0.008, subdiv=2)
    for i in range(4):
        x = 0.62 + i * 0.09
        k.cyl("Skewer", 0.006, 0.32, (x, -0.3, 1.18), light, verts=6, rot=(0.3, 0, 0), outline=0)
        for j, tint in enumerate(((0.98, 0.80, 0.82), (0.98, 0.95, 0.88), (0.72, 0.84, 0.56))):
            k.blob("Dango", (0.055, 0.055, 0.055), (x, -0.32 + j * 0.03, 1.08 + j * 0.075), k.mat("Mochi", tint), outline=0.006, subdiv=2)
    # a hanging wooden sign with a vermilion stamp (no writing yet)
    k.box("Sign", (0.5, 0.04, 0.22), (0.75, -0.72, 1.92), light, bevel=0.015)
    k.box("Stamp", (0.08, 0.02, 0.08), (0.92, -0.745, 1.88), k.mat("Stamp", VERMILION), bevel=0.008, outline=0.006)
    # clutter: crates, a sack, a stool, a potted plant
    k.box("Crate", (0.42, 0.36, 0.3), (1.55, -0.2, 0.15), wood, bevel=0.025)
    k.box("Crate2", (0.36, 0.32, 0.26), (1.52, -0.18, 0.43), light, bevel=0.025, rot=(0, 0, 0.2))
    k.blob("Sack", (0.32, 0.26, 0.36), (1.55, 0.35, 0.18), k.mat("Burlap", BURLAP), outline=0.012)
    k.cyl("Stool", 0.16, 0.05, (-0.4, -0.95, 0.42), light, verts=18, bevel=0.01)
    for a in range(3):
        ang = a * 2 * math.pi / 3
        k.box("StoolLeg", (0.04, 0.04, 0.4), (-0.4 + math.cos(ang) * 0.1, -0.95 + math.sin(ang) * 0.1, 0.2), dark, bevel=0.01, outline=0.008)
    pot = k.mat("Pot", (0.80, 0.46, 0.32))
    k.lathe("Pot", [(0.0, 0), (0.12, 0.0), (0.15, 0.2), (0.17, 0.24), (0.0, 0.24)], (-1.55, -0.45, 0.0), pot, verts=20)
    k.crossed_card("PotLeaves", "leaves_c", (0.5, 0.5), (-1.55, -0.45, 0.2))
    k.export(os.path.join(OUT, "stall_sweets_lv1.glb"))


def field_plot():
    """A farm field: a raised soil bed with plank edges, four ridges of daikon."""
    k.reset()
    rnd = random.Random(3)
    soil = k.mat("Soil", SOIL)
    ridge = k.mat("SoilRidge", SOIL_DARK)
    plank = k.mat("Plank", WOOD, grain=True)
    k.box("Bed", (2.9, 1.9, 0.14), (0, 0, 0.07), soil, bevel=0.04, outline=0.014)
    for x, y, sx, sy in ((0, -1.0, 3.1, 0.1), (0, 1.0, 3.1, 0.1), (-1.5, 0, 0.1, 1.9), (1.5, 0, 0.1, 1.9)):
        k.box("Edge", (sx, sy, 0.22), (x, y, 0.11), plank, bevel=0.025, outline=0.014)
    for x in (-1.5, 1.5):
        for y in (-1.0, 1.0):
            k.box("EdgePost", (0.13, 0.13, 0.28), (x, y, 0.14), k.mat("WoodDark", WOOD_DARK, grain=True), bevel=0.03)
    for r in range(4):
        y = -0.66 + r * 0.44
        k.blob("Ridge", (2.6, 0.3, 0.12), (0, y, 0.16), ridge, outline=0.01, subdiv=2)
        for c in range(6):
            x = -1.1 + c * 0.44 + rnd.uniform(-0.04, 0.04)
            size = rnd.uniform(0.38, 0.46)
            k.crossed_card(f"Daikon{r}_{c}", "daikon", (size, size), (x, y, 0.2), yaw=rnd.uniform(0, math.pi))
    # a watering can and a small hoe resting by the bed
    can = k.mat("Can", (0.48, 0.60, 0.62))
    k.lathe("Can", [(0.0, 0), (0.1, 0), (0.11, 0.18), (0.08, 0.22), (0.0, 0.22)], (1.75, -0.7, 0), can, verts=18)
    k.cyl("Spout", 0.018, 0.22, (1.75, -0.82, 0.16), can, verts=8, rot=(-0.9, 0, 0), outline=0.008)
    k.box("HoeHandle", (0.03, 0.03, 0.9), (-1.75, 0.6, 0.45), k.mat("WoodLight", WOOD_LIGHT, grain=True), bevel=0.01, rot=(0.25, 0, 0), outline=0.008)
    k.box("HoeBlade", (0.16, 0.02, 0.1), (-1.75, 0.49, 0.05), k.mat("Iron", (0.40, 0.38, 0.38)), bevel=0.008, outline=0.008)
    k.export(os.path.join(OUT, "field_plot_a.glb"))


def tree_keyaki():
    """A broadleaf tree (keyaki) the Ghibli way: a 3D trunk and branches, the
    crown made of painted leaf-cluster cards whose normals point out from the
    crown's centre, so the toon light shades it as one soft mass."""
    k.reset()
    rnd = random.Random(11)
    bark = k.mat("Bark", (0.62, 0.48, 0.38), grain=True)
    moss = k.mat("Moss", (0.46, 0.56, 0.32))
    # trunk: tapered sections with a gentle bend
    z = 0.0
    x = 0.0
    radii = [0.22, 0.18, 0.15, 0.12, 0.09]
    for i in range(4):
        h = 0.62
        dx = rnd.uniform(-0.05, 0.05)
        k.cyl(f"Trunk{i}", radii[i], h, (x + dx / 2, 0, z + h / 2), bark, verts=14, r2=radii[i + 1], rot=(0, dx * 1.2, 0), outline=0.016)
        x += dx
        z += h * 0.96
    for i in range(5):  # root flare
        a = i * 2 * math.pi / 5 + rnd.uniform(-0.2, 0.2)
        k.blob("Root", (0.26, 0.12, 0.12), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), bark, rot=(0, 0, a), outline=0.014)
    k.blob("MossFoot", (0.42, 0.42, 0.06), (0, 0, 0.03), moss, outline=0.01)
    centre = Vector((x, 0, 3.15))
    for i, (ax, ay) in enumerate(((0.9, 0.2), (-0.7, -0.5), (0.1, 0.9))):  # branches into the crown
        top = centre + Vector((ax, ay, -0.2)) * 0.7
        start = Vector((x, 0, 2.2 + i * 0.15))
        d = top - start
        length = d.length
        rot = d.to_track_quat("Z", "Y").to_euler()
        k.cyl(f"Branch{i}", 0.07, length, tuple(start + d / 2), bark, verts=10, r2=0.035, rot=rot, outline=0.012)
    textures = ["leaves_a", "leaves_b", "leaves_c"]
    for shell, (count, radii, size) in enumerate(((84, (1.45, 1.35, 1.05), (0.85, 1.15)), (28, (0.85, 0.8, 0.6), (0.9, 1.1)))):
        for i, p in enumerate(k.ellipsoid_points(count, radii, rnd)):
            pos = centre + p
            out = p.normalized()
            rot = out.to_track_quat("Z", "Y").to_euler()
            rot.z += rnd.uniform(-math.pi, math.pi) * 0.3
            s = rnd.uniform(*size)
            k.card(f"Leaves{shell}_{i}", textures[(i + shell) % 3], (s, s), tuple(pos), tuple(rot), normal_from=tuple(centre - Vector((0, 0, 0.35))))
    k.export(os.path.join(OUT, "tree_keyaki_a.glb"))


def toro_stone():
    """A stone lantern (tōrō) for paths: base, post, a light box with paper
    windows that glow at night, a wide cap and a finial."""
    k.reset()
    stone = k.mat("Stone", STONE)
    dark = k.mat("StoneDark", STONE_DARK)
    paper = k.mat("ToroPaper", (0.98, 0.84, 0.56), glow=True)
    k.box("Base", (0.5, 0.5, 0.12), (0, 0, 0.06), dark, bevel=0.03)
    k.cyl("Post", 0.1, 0.5, (0, 0, 0.37), stone, verts=8, bevel=0.015)
    k.box("Shelf", (0.42, 0.42, 0.08), (0, 0, 0.66), stone, bevel=0.025)
    k.box("LightBox", (0.3, 0.3, 0.26), (0, 0, 0.83), stone, bevel=0.02)
    for a in range(4):
        ang = a * math.pi / 2
        k.box("Window", (0.16, 0.02, 0.15), (math.sin(ang) * 0.152, -math.cos(ang) * 0.152, 0.83), paper, bevel=0.005, rot=(0, 0, ang), outline=0.006)
    k.cyl("Cap", 0.34, 0.14, (0, 0, 1.03), dark, verts=6, r2=0.12, bevel=0.02)
    k.blob("Finial", (0.1, 0.1, 0.12), (0, 0, 1.15), stone, outline=0.01)
    k.export(os.path.join(OUT, "prop_toro_a.glb"))


MODELS = {"stall": stall_sweets, "field": field_plot, "tree": tree_keyaki, "toro": toro_stone}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        MODELS[name]()
