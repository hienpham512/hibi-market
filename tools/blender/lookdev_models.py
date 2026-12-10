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
k.SMALL_KEEP_SEGMENTS = 0.2  # (the chunky pass: pieces under 20 cm keep their own bevel segments; the triangle budget)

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
    """A sweets stall (甘味処の屋台), from the Edo stall references in
    art_source/env/stall_sweets/ref/ (an Utamaro print and a museum soba stall),
    with Hibi Town's kit rules (docs/asset-pipeline.md section 14): two cabinet
    towers joined by a counter and a top beam, slatted lower panels, a checkered
    paper panel, open shelves, a gabled board roof with deep eaves, a paper sign
    lantern; chunky and slightly uneven.
    Ours adds the noren, a red paper lantern and a red-felt bench under a parasol."""
    k.reset()
    rnd = random.Random(7)
    wood = k.mat("Wood", WOOD, grain=True)
    light = k.mat("WoodLight", WOOD_LIGHT, grain=True)
    dark = k.mat("WoodDark", WOOD_DARK, grain=True)
    planks = k.tones("Plank", WOOD, spread=0.1, grain=True)
    pale = k.tones("PlankPale", WOOD_LIGHT, spread=0.08, grain=True)
    stones = k.tones("Stone", STONE, spread=0.1)
    # the footing and a plank deck
    k.stone_band("Footing", (3.0, 1.6, 0.16), (0, 0, 0), stones, rnd)
    for i in range(12):
        x = -1.38 + i * 0.25
        k.box("Deck", (0.235, 1.46 - rnd.uniform(0, 0.04), 0.035), (x, 0, 0.175), rnd.choice(pale), bevel=0)
    top = 2.0
    for side in (-1, 1):  # the two cabinet towers
        cx = side * 1.0
        hw, hd = 0.33, 0.55
        for x in (cx - hw, cx + hw):
            for y in (-hd, hd):
                k.box("Post", (0.1, 0.1, top - 0.18), (x, y, (top + 0.18) / 2), dark, bevel=0.025, rot=(rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01), 0), segments=1)
        k.box("Cap", (0.8, 1.24, 0.08), (cx, 0, top + 0.02), dark, bevel=0.025, segments=1)
        k.box("Sill", (0.74, 1.18, 0.07), (cx, 0, 0.23), dark, bevel=0.02, segments=1)
        outer, inner = cx + side * hw, cx - side * hw
        if side < 0:  # left tower: closed, checkered paper window above slats
            k.box("Core", (0.6, 1.04, top - 0.24), (cx, 0, (top + 0.24) / 2), wood, bevel=0)
            k.slats("Slat", cx - hw + 0.05, cx + hw - 0.05, 0.27, 1.02, -hd, planks, rnd)
            k.box("Rail", (0.62, 0.06, 0.06), (cx, -hd - 0.02, 1.05), dark, bevel=0.015, segments=1)
            k.card("Window", "ichimatsu", (0.56, 0.78), (cx, -hd - 0.035, 1.48), (math.pi / 2, 0, 0))
            k.slats("Slat", -hd + 0.05, hd - 0.05, 0.27, 1.02, outer, planks, rnd, face=side, axis="Y")
            k.card("WindowSide", "ichimatsu", (0.9, 0.78), (outer + side * 0.035, 0, 1.48), (math.pi / 2, 0, -side * math.pi / 2))
            k.slats("Slat", cx - hw + 0.05, cx + hw - 0.05, 0.27, top - 0.06, hd, planks, rnd, face=1)
        else:  # right tower: open shelves in front, slats behind and on the sides
            k.box("Core", (0.6, 0.52, top - 0.24), (cx, 0.27, (top + 0.24) / 2), wood, bevel=0)
            k.slats("Slat", cx - hw + 0.05, cx + hw - 0.05, 0.27, 0.6, -hd, planks, rnd)
            for z in (0.62, 1.06, 1.5):
                k.box("Shelf", (0.62, 0.56, 0.045), (cx, -0.26, z), light, bevel=0.012, segments=1)
            jar = [(0.0, 0), (0.08, 0.0), (0.1, 0.06), (0.09, 0.16), (0.06, 0.19), (0.065, 0.22), (0.0, 0.22)]
            for i, (x, z) in enumerate(((cx - 0.15, 0.645), (cx + 0.12, 0.645), (cx - 0.1, 1.085))):
                k.lathe(f"Jar{i}", jar, (x, -0.28, z), k.mat("Jar", (0.74, 0.58, 0.44) if i % 2 else (0.58, 0.66, 0.56)), verts=8)
            k.cyl("Basket", 0.11, 0.16, (cx + 0.12, -0.26, 1.165), k.mat("Basket", (0.86, 0.72, 0.48), grain=True), verts=12, r2=0.14)
            for j in range(2):
                k.box("Box", (0.22, 0.18, 0.1), (cx - 0.12, -0.26, 1.575 + j * 0.105), k.mat("Lacquer", (0.62, 0.22, 0.18)) if j == 0 else light, bevel=0.012, segments=1)
            k.slats("Slat", -hd + 0.05, hd - 0.05, 0.27, top - 0.06, outer, planks, rnd, face=side, axis="Y")
            k.slats("Slat", cx - hw + 0.05, cx + hw - 0.05, 0.27, top - 0.06, hd, planks, rnd, face=1)
            # the paper sign lantern on its outer front corner, lit at night
            k.box("SignFrame", (0.34, 0.12, 0.42), (outer + 0.08, -hd - 0.1, 1.42), dark, bevel=0.015, segments=1)
            k.card("Sign", "sign_dango", (0.3, 0.38), (outer + 0.08, -hd - 0.165, 1.42), (math.pi / 2, 0, 0), glow=True)
        k.slats("Slat", -hd + 0.05, hd - 0.05, 0.27, 0.9, inner, planks, rnd, face=-side, axis="Y")
    # the counter between the towers
    k.box("Counter", (1.42, 0.7, 0.07), (0, -0.2, 0.98), light, bevel=0.025, segments=1)
    k.box("CounterLip", (1.44, 0.06, 0.05), (0, -0.56, 1.03), dark, bevel=0.015, segments=1)
    k.slats("Slat", -0.62, 0.62, 0.27, 0.94, -0.5, planks, rnd)
    k.box("CounterBack", (1.34, 0.6, 0.6), (0, -0.18, 0.6), wood, bevel=0)
    for y in (-0.56, 0.56):  # the top beams
        k.box("Beam", (1.42, 0.12, 0.13), (0, y, top - 0.04), dark, bevel=0.025, segments=1)
    k.card("Noren", "noren_indigo", (1.3, 0.52), (0, -0.63, 1.7), (math.pi / 2, 0, 0))
    k.box("NorenRod", (1.44, 0.04, 0.04), (0, -0.63, 1.97), dark, bevel=0.012, segments=1)
    # the roof: boards on thick slabs, deep eaves, finished gable ends
    k.board_roof("Roof", 2.66, 1.24, 0.42, (0, 0, top + 0.06), dark, planks, rnd, overhang=0.28)
    for x in (-1.36, 1.36):
        k.prism("Gable", [(-0.6, 0.0), (0.6, 0.0), (0.0, 0.4)], 0.05, (x, 0, top + 0.06), wood, bevel=0.012)
    # a red paper lantern under the front-left eave, lit at night
    paper = k.mat("LanternPaper", PAPER, glow=True)
    k.lathe("Lantern", [(0.0, 0), (0.12, 0.0), (0.18, 0.07), (0.2, 0.19), (0.18, 0.32), (0.12, 0.39), (0.0, 0.39)], (-0.62, -0.86, 1.5), paper, verts=12)
    for z in (1.5, 1.89):
        k.cyl("LanternCap", 0.12, 0.045, (-0.62, -0.86, z), dark, verts=10)
    k.cyl("LanternCord", 0.008, 0.2, (-0.62, -0.86, 2.0), dark, verts=6)
    # sweets on the counter: two trays of mochi, dango skewers, a stack of lacquer boxes
    tray = k.mat("Tray", (0.74, 0.40, 0.28))
    for tx in (-0.4, 0.15):
        k.box("Tray", (0.46, 0.32, 0.03), (tx, -0.3, 1.03), tray, bevel=0.01, segments=1)
        for i, (mx, my) in enumerate(((-0.1, -0.36), (0.1, -0.36), (0.0, -0.23))):
            tint = ((0.98, 0.95, 0.88), (0.98, 0.80, 0.82), (0.72, 0.84, 0.56))[(i + int(tx > 0)) % 3]
            k.blob("Mochi", (0.15, 0.14, 0.085), (tx + mx, my, 1.08), k.mat("Mochi", tint), subdiv=1)
    for i in range(2):
        x = 0.48 + i * 0.08
        k.cyl("Skewer", 0.006, 0.3, (x, -0.32, 1.16), light, verts=6, rot=(0.3, 0, 0))
        for j, tint in enumerate(((0.98, 0.80, 0.82), (0.98, 0.95, 0.88), (0.72, 0.84, 0.56))):
            k.blob("Dango", (0.055, 0.055, 0.055), (x, -0.34 + j * 0.03, 1.08 + j * 0.07), k.mat("Mochi", tint), subdiv=1)
    for j, colour in enumerate(((0.62, 0.22, 0.18), (0.26, 0.18, 0.16), (0.62, 0.22, 0.18))):
        k.box("Jubako", (0.22 - j * 0.01, 0.22 - j * 0.01, 0.08), (-0.52, -0.06, 1.06 + j * 0.085), k.mat("Lacquer" + str(j % 2), colour), bevel=0.012, segments=1)
    # the teahouse touch: a red-felt bench under a big red parasol, by the left tower
    bx, by = -2.55, -0.55  # far enough out that the parasol's shadow misses the roof
    for x in (bx - 0.45, bx + 0.45):
        for y in (by - 0.14, by + 0.14):
            k.box("BenchLeg", (0.06, 0.06, 0.4), (x, y, 0.2), dark, bevel=0.012, segments=1)
    k.box("BenchSeat", (1.1, 0.42, 0.05), (bx, by, 0.42), light, bevel=0.015, segments=1)
    felt = k.mat("Felt", (0.86, 0.26, 0.2))
    k.box("Felt", (1.0, 0.46, 0.02), (bx, by, 0.455), felt, bevel=0.006, segments=1)
    k.box("FeltDrape", (1.0, 0.02, 0.12), (bx, by - 0.23, 0.4), felt, bevel=0.005, segments=1)
    k.cyl("ParasolPole", 0.025, 1.8, (bx + 0.2, by + 0.3, 0.9), dark, verts=8, rot=(0.12, -0.1, 0))
    k.box("ParasolStand", (0.24, 0.24, 0.1), (bx + 0.2, by + 0.3, 0.05), k.mat("StoneDark", STONE_DARK), bevel=0.03, segments=1)
    canopy = (bx + 0.1, by + 0.08, 1.8)
    k.cyl("Parasol", 0.9, 0.32, canopy, felt, verts=14, r2=0.05, rot=(0.12, -0.1, 0))
    k.cyl("ParasolUnder", 0.86, 0.28, (canopy[0], canopy[1], canopy[2] - 0.03), k.mat("ParasolInside", (0.96, 0.84, 0.66)), verts=14, r2=0.05, rot=(0.12, -0.1, 0))
    # clutter by the right tower: crates and a sack
    k.box("Crate", (0.42, 0.36, 0.3), (1.62, -0.1, 0.15), wood, bevel=0.025, segments=1)
    k.box("Crate2", (0.36, 0.32, 0.26), (1.6, -0.08, 0.43), light, bevel=0.025, rot=(0, 0, 0.2), segments=1)
    k.blob("Sack", (0.32, 0.26, 0.36), (1.62, 0.42, 0.18), k.mat("Burlap", BURLAP), subdiv=1)
    pot = k.mat("Pot", (0.80, 0.46, 0.32))
    k.lathe("Pot", [(0.0, 0), (0.12, 0.0), (0.15, 0.2), (0.17, 0.24), (0.0, 0.24)], (-1.42, -0.98, 0.16), pot, verts=12)
    k.crossed_card("PotLeaves", "leaves_c", (0.5, 0.5), (-1.42, -0.98, 0.36))
    k.export(os.path.join(OUT, "stall_sweets_lv1.glb"))


def field_plot():
    """A farm field: a raised soil bed with plank edges, four ridges of daikon."""
    k.reset()
    rnd = random.Random(3)
    soil = k.mat("Soil", SOIL)
    ridge = k.mat("SoilRidge", SOIL_DARK)
    plank = k.mat("Plank", WOOD, grain=True)
    k.box("Bed", (2.9, 1.9, 0.14), (0, 0, 0.07), soil, bevel=0.04)
    for x, y, sx, sy in ((0, -1.0, 3.1, 0.1), (0, 1.0, 3.1, 0.1), (-1.5, 0, 0.1, 1.9), (1.5, 0, 0.1, 1.9)):
        k.box("Edge", (sx, sy, 0.22), (x, y, 0.11), plank, bevel=0.025)
    for x in (-1.5, 1.5):
        for y in (-1.0, 1.0):
            k.box("EdgePost", (0.13, 0.13, 0.28), (x, y, 0.14), k.mat("WoodDark", WOOD_DARK, grain=True), bevel=0.03)
    for r in range(4):
        y = -0.66 + r * 0.44
        k.blob("Ridge", (2.6, 0.3, 0.12), (0, y, 0.16), ridge, subdiv=2)
        for c in range(6):
            x = -1.1 + c * 0.44 + rnd.uniform(-0.04, 0.04)
            size = rnd.uniform(0.38, 0.46)
            k.crossed_card(f"Daikon{r}_{c}", "daikon", (size, size), (x, y, 0.2), yaw=rnd.uniform(0, math.pi))
    # a watering can and a small hoe resting by the bed
    can = k.mat("Can", (0.48, 0.60, 0.62))
    k.lathe("Can", [(0.0, 0), (0.1, 0), (0.11, 0.18), (0.08, 0.22), (0.0, 0.22)], (1.75, -0.7, 0), can, verts=18)
    k.cyl("Spout", 0.018, 0.22, (1.75, -0.82, 0.16), can, verts=8, rot=(-0.9, 0, 0))
    k.box("HoeHandle", (0.03, 0.03, 0.9), (-1.75, 0.6, 0.45), k.mat("WoodLight", WOOD_LIGHT, grain=True), bevel=0.01, rot=(0.25, 0, 0))
    k.box("HoeBlade", (0.16, 0.02, 0.1), (-1.75, 0.49, 0.05), k.mat("Iron", (0.40, 0.38, 0.38)), bevel=0.008)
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
        k.cyl(f"Trunk{i}", radii[i], h, (x + dx / 2, 0, z + h / 2), bark, verts=14, r2=radii[i + 1], rot=(0, dx * 1.2, 0))
        x += dx
        z += h * 0.96
    for i in range(5):  # root flare
        a = i * 2 * math.pi / 5 + rnd.uniform(-0.2, 0.2)
        k.blob("Root", (0.26, 0.12, 0.12), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), bark, rot=(0, 0, a))
    k.blob("MossFoot", (0.42, 0.42, 0.06), (0, 0, 0.03), moss)
    centre = Vector((x, 0, 3.15))
    for i, (ax, ay) in enumerate(((0.9, 0.2), (-0.7, -0.5), (0.1, 0.9))):  # branches into the crown
        top = centre + Vector((ax, ay, -0.2)) * 0.7
        start = Vector((x, 0, 2.2 + i * 0.15))
        d = top - start
        length = d.length
        rot = d.to_track_quat("Z", "Y").to_euler()
        k.cyl(f"Branch{i}", 0.07, length, tuple(start + d / 2), bark, verts=10, r2=0.035, rot=rot)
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
    k.box("Base", (0.5, 0.5, 0.12), (0, 0, 0.06), dark, bevel=0.03, segments=1)
    k.cyl("Post", 0.1, 0.5, (0, 0, 0.37), stone, verts=8)
    k.box("Shelf", (0.42, 0.42, 0.08), (0, 0, 0.66), stone, bevel=0.025, segments=1)
    k.box("LightBox", (0.3, 0.3, 0.26), (0, 0, 0.83), stone, bevel=0.02, segments=1)
    for a in range(4):
        ang = a * math.pi / 2
        k.box("Window", (0.16, 0.02, 0.15), (math.sin(ang) * 0.152, -math.cos(ang) * 0.152, 0.83), paper, bevel=0.005, rot=(0, 0, ang), segments=1)
    k.cyl("Cap", 0.34, 0.14, (0, 0, 1.03), dark, verts=6, r2=0.12)
    k.blob("Finial", (0.1, 0.1, 0.12), (0, 0, 1.15), stone, subdiv=1)
    k.export(os.path.join(OUT, "prop_toro_a.glb"))


# --- the river embankment (docs/world.md "River street", asset-pipeline sections 17 and 20) ---
# Modules 8 m long, placed side by side along the river. Blender -Y is the river side
# (Godot +Z); the origin is the top edge of the wall at street level; water sits 0.75 m down.
EMBANK_LENGTH = 8.0
WALL_DROP = 1.45      # from the street to the wall's foot under the water
WALL_BATTER = 0.2     # how far the foot reaches out into the river (the wall leans back)


def _wall_y(z):
    """The wall face's y at height z (0 at the top, -WALL_DROP at the foot)."""
    return -WALL_BATTER * (-z / WALL_DROP)


def _embankment(steps):
    rnd = random.Random(21 if steps else 17)
    stones = k.tones("WallStone", (0.68, 0.66, 0.6), n=4, spread=0.14)
    paving = k.tones("Paving", (0.82, 0.78, 0.70), n=3, spread=0.08)
    coping = k.mat("Coping", (0.72, 0.70, 0.64))
    dark = k.mat("WoodDark", WOOD_DARK, grain=True)
    half = EMBANK_LENGTH / 2
    gap = (-0.8, 0.8) if steps else None  # the opening for the steps
    # the wall: a dark core, then stones in offset courses following the batter
    k.box("WallCore", (EMBANK_LENGTH, 0.6, WALL_DROP), (0, 0.32, -WALL_DROP / 2), k.mat("StoneCore", STONE_DARK), bevel=0)
    course = 0.24
    rows = int(WALL_DROP / course)
    tilt = math.atan2(WALL_BATTER, WALL_DROP)
    for r in range(rows):
        z = -course * (r + 0.5) - 0.08
        x = -half - (r % 2) * 0.25
        while x < half:
            a, b = max(x, -half), min(x + rnd.uniform(0.38, 0.62), half)
            if gap and b > gap[0] and a < gap[1] and z > -0.95:
                x = b
                continue
            if b - a > 0.08:
                depth = rnd.uniform(0.16, 0.22)
                k.box("WallStone", (b - a - 0.03, depth, course - 0.03), ((a + b) / 2, _wall_y(z) - depth / 2 + 0.06, z), rnd.choice(stones),
                      bevel=0, rot=(-tilt + rnd.uniform(-0.03, 0.03), rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02)))
            x = b
    # coping stones along the top edge
    x = -half
    while x < half - 0.05:
        a, b = x, min(x + rnd.uniform(0.8, 1.1), half)
        if not (gap and b > gap[0] and a < gap[1]):
            k.box("Coping", (b - a - 0.025, 0.42, 0.16), ((a + b) / 2, 0.07, -0.03 + rnd.uniform(-0.008, 0.008)), coping,
                  bevel=0.03, segments=1, rot=(0, rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01)))
        x = b
    # the river street's paving on the land side
    for row, (y0, y1) in enumerate(((0.3, 0.85), (0.85, 1.4))):
        x = -half - row * 0.3
        while x < half:
            a, b = max(x, -half), min(x + rnd.uniform(0.5, 0.9), half)
            k.box("Paving", (b - a - 0.03, y1 - y0 - 0.03, 0.06), ((a + b) / 2, (y0 + y1) / 2, 0.0), rnd.choice(paving), bevel=0)
            x = b
    # a wooden railing along the edge, open at the steps
    posts = [x for x in [-half + 0.25 + i * 1.9 for i in range(5)] if not (gap and gap[0] - 0.1 < x < gap[1] + 0.1)]
    if gap:
        posts += [gap[0] - 0.08, gap[1] + 0.08]
    for x in sorted(posts):
        k.box("RailPost", (0.11, 0.11, 0.78), (x, 0.08, 0.44), dark, bevel=0.02, segments=1,
              rot=(rnd.uniform(-0.015, 0.015), rnd.uniform(-0.015, 0.015), 0))
        k.box("RailCap", (0.15, 0.15, 0.05), (x, 0.08, 0.85), dark, bevel=0.015, segments=1)
    spans = [(-half, half)] if not gap else [(-half, gap[0] - 0.08), (gap[1] + 0.08, half)]
    for a, b in spans:
        for z, h in ((0.74, 0.07), (0.42, 0.05)):
            k.box("Rail", (b - a, 0.06, h), ((a + b) / 2, 0.08, z), dark, bevel=0.012, segments=1)
    if steps:  # stone steps down to the water, with low side walls and a mooring post
        count = 6
        for i in range(count):
            z = -0.12 - i * 0.16
            y = -0.05 - i * 0.24
            k.box("Step", (1.5, 0.3, 0.16), (0, y, z), rnd.choice(stones), bevel=0.025, segments=1,
                  rot=(0, 0, rnd.uniform(-0.01, 0.01)))
        for x in (-0.86, 0.86):
            k.prism("StepWall", [(0.1, 0.0), (0.1, -1.0), (-1.45, -1.0), (-1.45, -0.85)], 0.2, (x, 0, 0.0), coping, bevel=0.02)
        k.cyl("Mooring", 0.06, 1.0, (0.55, -1.45, -0.55), dark, verts=8)
    # a few weeds where the stones meet the street
    for i in range(5):
        x = rnd.uniform(-half + 0.3, half - 0.3)
        if gap and gap[0] - 0.2 < x < gap[1] + 0.2:
            continue
        k.crossed_card(f"Weed{i}", "grass_tuft", (0.32, 0.2), (x, 0.32, 0.03))


def embankment():
    """A straight stretch of stone embankment (ishigaki) with coping, paving and a railing."""
    k.reset()
    _embankment(False)
    k.export(os.path.join(OUT, "water_embankment_a.glb"))


def embankment_steps():
    """The same stretch with stone steps down to the water (world.md: steps on the river side)."""
    k.reset()
    _embankment(True)
    k.export(os.path.join(OUT, "water_embankment_steps_a.glb"))


def far_bank():
    """The far bank: a grassy earth slope into the water with rocks at the waterline."""
    k.reset()
    rnd = random.Random(31)
    grass = k.mat("BankGrass", (0.50, 0.64, 0.38))
    earth = k.mat("BankEarth", (0.62, 0.50, 0.36))
    rocks = k.tones("Rock", STONE, n=3, spread=0.14)
    half = EMBANK_LENGTH / 2
    k.prism("Bank", [(0.0, 0.0), (-0.5, -0.12), (-1.2, -0.62), (-1.7, -1.2), (0.6, -1.2), (0.6, 0.0)], EMBANK_LENGTH, (0, 0, 0), grass, bevel=0)
    k.prism("BankFoot", [(-1.15, -0.55), (-1.75, -1.25), (-1.9, -1.4), (-1.1, -1.4)], EMBANK_LENGTH, (0, 0, 0), earth, bevel=0)
    for i in range(14):
        x = -half + (i + rnd.uniform(0.1, 0.9)) * EMBANK_LENGTH / 14
        size = rnd.uniform(0.28, 0.5)
        k.blob("Rock", (size, size * rnd.uniform(0.7, 1.0), size * rnd.uniform(0.45, 0.7)), (x, -1.3 + rnd.uniform(-0.15, 0.1), -0.72),
               rnd.choice(rocks), rot=(0, 0, rnd.uniform(0, math.pi)), subdiv=1)
    for i in range(10):
        x = rnd.uniform(-half + 0.2, half - 0.2)
        k.crossed_card(f"Reed{i}", "grass_tuft", (0.4, 0.34), (x, -0.9 + rnd.uniform(-0.2, 0.2), -0.42), yaw=rnd.uniform(0, math.pi))
    k.export(os.path.join(OUT, "water_bank_far_a.glb"))


def willow():
    """A weeping willow (yanagi) on the river street, leaning out over the water
    (world.md "River street"): a stout trunk leaning toward the river (-Y), a few
    arching branches, and its hanging strands as painted cards falling from a
    dome over the crown; their normals point out from the crown so the toon
    light shades the strands as one soft mass. Never a sphere."""
    k.reset()
    rnd = random.Random(53)
    bark = k.mat("Bark", (0.56, 0.46, 0.38), grain=True)
    lean = 0.26
    pos = Vector((0, 0, 0))
    radii = [0.21, 0.18, 0.15, 0.12, 0.09]
    for i in range(4):
        h = 0.62
        tilt = lean * (0.6 + i * 0.25) + rnd.uniform(-0.04, 0.04)
        axis = Vector((rnd.uniform(-0.05, 0.05), -math.sin(tilt), math.cos(tilt))).normalized()
        k.cyl(f"Trunk{i}", radii[i], h, tuple(pos + axis * h / 2), bark, verts=12, r2=radii[i + 1],
              rot=axis.to_track_quat("Z", "Y").to_euler())
        pos = pos + axis * h * 0.95
    for i in range(5):  # root flare
        a = i * 2 * math.pi / 5 + rnd.uniform(-0.2, 0.2)
        k.blob("Root", (0.28, 0.12, 0.12), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), bark, rot=(0, 0, a), subdiv=1)
    crown = pos + Vector((0, -0.25, 0.35))
    for i, (ax, ay) in enumerate(((0.9, 0.2), (-0.8, -0.1), (0.2, -0.9), (-0.3, 0.7))):  # arching branches
        tip = crown + Vector((ax, ay, 0.15)) * 0.9
        d = tip - pos
        k.cyl(f"Branch{i}", 0.06, d.length, tuple(pos + d / 2), bark, verts=8, r2=0.03, rot=d.to_track_quat("Z", "Y").to_euler())
    textures = ["willow_a", "willow_b"]
    pts = k.ellipsoid_points(46, (1.35, 1.25, 0.55), rnd)
    hung = 0
    for i, p in enumerate(pts):
        if p.z < -0.15:
            continue  # only the upper dome: the strands hang from it
        top = crown + p + Vector((0, -0.2, 0))
        length = rnd.uniform(1.1, 1.8) * (1.0 - 0.25 * max(0.0, p.z / 0.55))
        width = rnd.uniform(0.55, 0.75)
        out = Vector((p.x, p.y, 0)).normalized() if p.xy.length > 0.01 else Vector((0, -1, 0))
        yaw = math.atan2(out.y, out.x) + math.pi / 2 + rnd.uniform(-0.3, 0.3)
        k.card(f"Strands{i}", textures[i % 2], (width, length), tuple(top - Vector((0, 0, length / 2))), (math.pi / 2, 0, yaw),
               normal_from=tuple(crown - Vector((0, 0, 0.6))))
        hung += 1
    for i in range(7):  # a few short strands over the top, so the crown reads full from above
        a = i * 2 * math.pi / 7
        top = crown + Vector((math.cos(a) * 0.45, math.sin(a) * 0.45 - 0.2, 0.55))
        k.card(f"TopStrands{i}", textures[i % 2], (0.6, 0.8), tuple(top - Vector((0, 0, 0.4))), (math.pi / 2, 0, a + math.pi / 2),
               normal_from=tuple(crown - Vector((0, 0, 0.6))))
    print("willow strands:", hung + 7)
    k.export(os.path.join(OUT, "nature_willow_a.glb"))


def field_plot_small():
    """D135 (the owner: "mirror Hibi Town's farm, even the plots"): one small square plot of Hibi Town's big field.
    D185, realistic (the owner: "why does the tilled plot look the same as the untilled one?"): a raised bed in a frame
    of rough planks of different widths with stakes at its corners;
      - tilled ("Ridge*", shown when tilled): four deep rounded furrows of dark moist freshly turned soil, lumpy, with
        clods on them;
      - untilled ("Untilled*", shown when not): a flat hard pale dry crust, lumpy, small stones and a few weed tufts."""
    import random as _r
    import world_objects as wo
    k.reset()
    rnd = _r.Random(185)
    soil = k.mat("Soil", SOIL)
    w, d = 1.2, 1.2
    k.box("Bed", (w, d, 0.12), (0, 0, 0.06), soil, bevel=0.05)
    planks = [k.mat(f"Plank{i}", tuple(c * f for c in WOOD), grain=True) for i, f in enumerate((0.92, 1.0, 1.08))]
    for side, (x, y, horiz) in enumerate(((0, -d / 2, True), (0, d / 2, True), (-w / 2, 0, False), (w / 2, 0, False))):
        pos = -0.66
        while pos < 0.62:  # (rough planks of different widths along each side)
            ln = rnd.uniform(0.3, 0.55)
            ln = min(ln, 0.66 - pos)
            c = pos + ln / 2
            h = rnd.uniform(0.17, 0.22)
            size = (ln - 0.01, 0.1, h) if horiz else (0.1, ln - 0.01, h)
            loc = (c, y, h / 2) if horiz else (x, c, h / 2)
            k.box("Edge", size, loc, rnd.choice(planks), bevel=0.025, rot=(0, 0, rnd.uniform(-0.03, 0.03)), segments=2)
            pos += ln
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            k.box("EdgePost", (0.13, 0.13, rnd.uniform(0.26, 0.32)), (x, y, 0.14), k.mat("WoodDark", WOOD_DARK, grain=True), bevel=0.04,
                  rot=(0, 0, rnd.uniform(-0.2, 0.2)))
    moist = [k.mat(f"SoilTurned{i}", c) for i, c in enumerate(((0.36, 0.24, 0.16), (0.32, 0.21, 0.14), (0.40, 0.27, 0.18)))]
    for r in range(4):  # (tilled: deep furrows)
        o = k.blob("Ridge", (w - 0.2, 0.26, 0.09), (0, -0.39 + r * 0.26, 0.13), moist[r % 3], subdiv=3)
        wo.lumpy(o, 0.025, 0.12, levels=1)
        for c in range(6):
            k.blob("RidgeClod", (rnd.uniform(0.03, 0.06),) * 2 + (0.03,), (rnd.uniform(-0.48, 0.48), -0.39 + r * 0.26 + rnd.uniform(-0.06, 0.06), 0.19),
                   moist[rnd.randrange(3)], rot=(0, 0, rnd.uniform(0, 3)), subdiv=1)
    crust = k.mat("SoilCrust", (0.62, 0.50, 0.36))
    o = k.box("UntilledCrust", (w - 0.08, d - 0.08, 0.05), (0, 0, 0.13), crust, bevel=0.02, segments=2)
    wo.lumpy(o, 0.018, 0.1, levels=3)
    for i in range(10):
        k.blob("UntilledStone", (rnd.uniform(0.03, 0.07),) * 2 + (0.03,), (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 0.16),
               k.mat("UntilledPebble", (0.66, 0.62, 0.56)), rot=(0, 0, rnd.uniform(0, 3)), subdiv=2)
    for i in range(4):
        k.crossed_card(f"UntilledWeed{i}", "grass_tuft", (0.22, 0.16), (rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), 0.14),
                       yaw=rnd.uniform(0, 3))
    k.export(os.path.join(OUT, "field_plot_small.glb"))


MODELS = {"stall": stall_sweets, "field": field_plot, "field_small": field_plot_small, "tree": tree_keyaki, "toro": toro_stone,
          "embankment": embankment, "embankment_steps": embankment_steps, "far_bank": far_bank, "willow": willow}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(MODELS):
        MODELS[name]()
