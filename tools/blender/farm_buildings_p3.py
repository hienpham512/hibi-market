"""Polish-03 #19–21 (the owner: "more animal pens: duck, bees, goat, sheep, rabbit; more farm factories: jam, candles,
honey press, pickles, soap, dye, loom, charcoal kiln; a craft table"): their buildings, made with the farm's factory
kit (world_objects: house shells, straw roofs, posts, lanterns, greenery), so they sit beside the feed mill and the
coop. Each one's shape says what it makes, from the farm camera: the jam kitchen's copper pot and jars, the honey
press's screw press among hive boxes, the candle workshop's racks of hanging tapers, the pickle house's tubs with their
weight stones, the soap workshop's drying racks, the dye house's indigo vats and blue cloth on poles, the loom house's
loom on its porch, the charcoal kiln's clay dome, the craft table's workbench under a straw roof; the pens with their
animals: ducks on a little pond, hives among flowers, goats by their shed, sheep in a stone fold, rabbits at a hutch.

  blender -b --factory-startup --python tools/blender/farm_buildings_p3.py -- [names]     # nothing: all 14

Writes assets/models/world/<name>.glb (ws_<factory>, pen_<pen>). Fronts face -Y in Blender (+Z in Godot), pivot at
the base centre, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import market_kit as k  # noqa: E402
import world_objects as wo  # noqa: E402

OUT = os.path.abspath("assets/models/world")
STONE = (0.56, 0.55, 0.52)
COPPER = (0.72, 0.42, 0.26)
WAX = (0.96, 0.88, 0.62)
INDIGO = (0.16, 0.22, 0.48)


def _jars(kt, x0, y, z, n, fills):
    for i in range(n):
        x = x0 + i * 0.16
        k.lathe(f"Jar{i}", [(0, 0), (0.06, 0), (0.065, 0.14), (0.045, 0.17), (0, 0.17)], (x, y, z),
                k.mat(f"JarFill{i % len(fills)}", fills[i % len(fills)]), verts=12)
        k.cyl(f"JarCloth{i}", 0.055, 0.03, (x, y, z + 0.185), k.mat("JarCloth", (0.88, 0.32, 0.36)), verts=10)


def _tub(kt, name, loc, r, h, stone=True, fill=None):
    x, y, z = loc
    k.lathe(name, [(0, 0), (r, 0), (r * 1.08, h), (0, h)], (x, y, z), kt.wood, verts=14)
    for t in (0.2, 0.75):
        k.cyl(f"{name}Hoop", r * (1.0 + 0.08 * t) + 0.012, 0.035, (x, y, z + h * t), kt.dark, verts=14)
    if fill is not None:
        k.cyl(f"{name}Fill", r * 1.02, 0.02, (x, y, z + h - 0.03), k.mat(f"{name}FillMat", fill), verts=14)
    if stone:
        k.cyl(f"{name}Lid", r * 0.95, 0.04, (x, y, z + h + 0.02), kt.light, verts=14)
        k.blob(f"{name}Stone", (r * 0.8, r * 0.7, r * 0.55), (x, y, z + h + 0.12), k.mat("WeightStone", STONE), subdiv=2)


def _shed(kt, w, d, level, noren="noren_green", roof=None):
    return wo.house_shell(kt, w, d, level, roof_mat=roof, noren_tex=noren)


def ws_jam_kitchen():
    kt = wo.Kit(501)
    with wo.softened():
        _shed(kt, 2.6, 2.2, 2, "noren_pink", k.mat("TileBerry", (0.62, 0.36, 0.46)))
        k.box("Hearth", (0.8, 0.8, 0.35), (1.8, -0.2, 0.17), k.mat("StoneHearth", (0.40, 0.38, 0.36)), bevel=0.04, segments=1)
        k.lathe("CopperPot", [(0, 0), (0.32, 0.0), (0.38, 0.3), (0.36, 0.34), (0, 0.32)], (1.8, -0.2, 0.35), k.mat("Copper", COPPER), verts=16)
        k.cyl("Jam", 0.35, 0.02, (1.8, -0.2, 0.66), k.mat("JamBoil", (0.46, 0.10, 0.24)), verts=16)
        k.box("Table", (1.3, 0.5, 0.06), (-0.3, -0.75, 0.78), kt.light, bevel=0.015, segments=1)
        for sx in (-0.85, 0.25):
            k.box("TableLeg", (0.08, 0.4, 0.75), (sx, -0.75, 0.38), kt.wood, bevel=0.01, segments=1)
        _jars(kt, -0.85, -0.75, 0.81, 8, [(0.40, 0.10, 0.24), (0.92, 0.52, 0.12), (0.30, 0.20, 0.50)])
        for i in range(3):
            wo.basket(kt, "tomato", (-1.5 + i * 0.45, -1.35, 0.0), kt.rnd, r=0.17, h=0.14)
    wo.greenery(kt, "jam_kitchen", 2, 2.6, 2.2)
    return "ws_jam_kitchen"


def ws_honey_press():
    kt = wo.Kit(502)
    with wo.softened():
        _shed(kt, 2.2, 1.9, 1)
        for x in (-0.45, 0.45):  # (the screw press: two posts, a beam, the screw and its plate)
            wo.post(kt, x - 1.6, -0.7, 0.0, 1.5, size=0.12)
        k.box("PressBeam", (1.1, 0.16, 0.16), (-1.6, -0.7, 1.45), kt.dark, bevel=0.02, segments=1)
        k.cyl("Screw", 0.06, 0.9, (-1.6, -0.7, 0.95), k.mat("ScrewWood", (0.52, 0.36, 0.22)), verts=10)
        k.cyl("Plate", 0.3, 0.08, (-1.6, -0.7, 0.5), kt.wood, verts=14)
        k.lathe("PressTub", [(0, 0), (0.36, 0), (0.38, 0.45), (0, 0.45)], (-1.6, -0.7, 0.0), kt.wood, verts=14)
        k.box("Handle", (0.9, 0.05, 0.05), (-1.6, -0.7, 1.32), kt.light, bevel=0.01, segments=1)
        for i in range(3):
            k.lathe(f"HoneyPail{i}", [(0, 0), (0.12, 0), (0.14, 0.2), (0, 0.2)], (0.2 + i * 0.32, -1.25, 0.0), kt.wood, verts=12)
            k.cyl(f"Honey{i}", 0.13, 0.02, (0.2 + i * 0.32, -1.25, 0.19), k.mat("Honey", (0.90, 0.58, 0.12)), verts=12)
        for i in range(3):  # (empty hive boxes stacked by it)
            k.box(f"Hive{i}", (0.5, 0.4, 0.26), (1.55, 0.5, 0.13 + i * 0.27), k.mat("HiveWood", (0.84, 0.72, 0.50)), bevel=0.02, segments=1)
    wo.greenery(kt, "honey_press", 2, 2.2, 1.9)
    return "ws_honey_press"


def ws_candle_workshop():
    kt = wo.Kit(503)
    with wo.softened():
        _shed(kt, 2.6, 2.2, 3, "noren_pink")
        for r_ in range(2):  # (racks of hanging tapers out front)
            y = -1.5 - r_ * 0.4
            for x in (-1.0, 1.0):
                wo.post(kt, x, y, 0.0, 1.5, size=0.08)
            k.cyl(f"RackBar{r_}", 0.03, 2.1, (0, y, 1.45), kt.dark, verts=8, rot=(0, math.pi / 2, 0))
            for i in range(14):
                x = -0.9 + i * 0.14
                k.cyl(f"Taper{r_}_{i}", 0.022, 0.4 + kt.rnd.uniform(-0.04, 0.04), (x, y, 1.18), k.mat("Wax", WAX), verts=8)
        k.lathe("DipVat", [(0, 0), (0.3, 0), (0.32, 0.4), (0, 0.4)], (1.6, -0.6, 0.0), k.mat("VatIron", (0.30, 0.30, 0.32)), verts=14)
        k.cyl("MeltWax", 0.3, 0.02, (1.6, -0.6, 0.39), k.mat("MeltWax", (0.98, 0.86, 0.50)), verts=14)
    wo.greenery(kt, "candle_workshop", 2, 2.6, 2.2)
    return "ws_candle_workshop"


def ws_pickle_house():
    kt = wo.Kit(504)
    with wo.softened():
        _shed(kt, 2.6, 2.2, 2, "noren_green", k.mat("TileSlate", (0.42, 0.46, 0.54)))
        for i in range(5):
            x = -1.6 + (i % 3) * 0.6
            y = -1.4 - (i // 3) * 0.6
            _tub(kt, f"Tub{i}", (x, y, 0.0), 0.24, 0.42, stone=True)
        k.box("DryRack", (1.2, 0.08, 0.08), (1.6, -1.2, 1.2), kt.dark, bevel=0.01, segments=1)
        for i in range(7):  # (daikon drying for takuan)
            k.cyl(f"Daikon{i}", 0.04, 0.45, (1.1 + i * 0.16, -1.2, 0.95), k.mat("DryDaikon", (0.94, 0.90, 0.78)), verts=8)
        for x in (1.0, 2.2):
            wo.post(kt, x, -1.2, 0.0, 1.25, size=0.08)
    wo.greenery(kt, "pickle_house", 2, 2.6, 2.2)
    return "ws_pickle_house"


def ws_soap_workshop():
    kt = wo.Kit(505)
    with wo.softened():
        _shed(kt, 2.4, 2.0, 2, "noren_green")
        for r_ in range(2):  # (drying racks of soap bars)
            x = -1.7 + r_ * 0.7
            for sy in (-1.0, -1.6):
                wo.post(kt, x - 0.25, sy, 0.0, 1.0, size=0.06)
                wo.post(kt, x + 0.25, sy, 0.0, 1.0, size=0.06)
            for z in (0.35, 0.65, 0.95):
                k.box(f"Shelf{r_}_{z}", (0.56, 0.7, 0.03), (x, -1.3, z), kt.light, bevel=0.01, segments=1)
                for i in range(4):
                    k.box(f"Bar{r_}_{z}_{i}", (0.1, 0.07, 0.04), (x - 0.18 + i * 0.12, -1.3 + kt.rnd.uniform(-0.2, 0.2), z + 0.035),
                          k.mat("Soap", (0.96, 0.92, 0.82)), bevel=0.01, segments=1)
        k.lathe("Cauldron", [(0, 0), (0.28, 0.0), (0.34, 0.25), (0.3, 0.36), (0, 0.32)], (1.5, -0.7, 0.2), k.mat("Iron", (0.26, 0.26, 0.28)), verts=14)
        k.box("Stand", (0.6, 0.6, 0.2), (1.5, -0.7, 0.1), k.mat("StoneHearth", (0.40, 0.38, 0.36)), bevel=0.03, segments=1)
    wo.greenery(kt, "soap_workshop", 2, 2.4, 2.0)
    return "ws_soap_workshop"


def ws_dye_house():
    kt = wo.Kit(506)
    with wo.softened():
        _shed(kt, 2.0, 1.8, 1)
        for i in range(3):  # (indigo vats sunk in the yard)
            _tub(kt, f"Vat{i}", (-1.7 + i * 0.6, -1.3, 0.0), 0.26, 0.5, stone=False, fill=INDIGO)
        for x in (0.6, 2.4):
            wo.post(kt, x, -1.2, 0.0, 2.0, size=0.08)
        k.cyl("DryPole", 0.035, 2.0, (1.5, -1.2, 1.95), kt.dark, verts=8, rot=(0, math.pi / 2, 0))
        for i in range(4):  # (long lengths of blue cloth hanging to dry, each its own shade)
            c = (INDIGO[0] + i * 0.06, INDIGO[1] + i * 0.06, INDIGO[2] + i * 0.08)
            k.box(f"Cloth{i}", (0.34, 0.03, 1.4), (0.8 + i * 0.42, -1.2, 1.22), k.mat(f"Indigo{i}", c), bevel=0.01, segments=1)
    wo.greenery(kt, "dye_house", 2, 2.0, 1.8)
    return "ws_dye_house"


def ws_loom():
    kt = wo.Kit(507)
    with wo.softened():
        _shed(kt, 2.8, 2.2, 3, "noren_pink")
        lx, ly = 0.0, -1.55
        for x in (-0.6, 0.6):  # (the loom on the porch: its frame, the warp threads, the woven cloth)
            for y in (-0.35, 0.35):
                wo.post(kt, lx + x, ly + y, 0.0, 1.2, size=0.07)
        k.box("BreastBeam", (1.3, 0.08, 0.08), (lx, ly - 0.35, 0.75), kt.dark, bevel=0.01, segments=1)
        k.box("Beam", (1.3, 0.08, 0.08), (lx, ly + 0.35, 1.0), kt.dark, bevel=0.01, segments=1)
        for i in range(24):
            x = lx - 0.5 + i * (1.0 / 23)
            k.cyl(f"Warp{i}", 0.004, 0.72, (x, ly, 0.88), k.mat("Warp", (0.94, 0.92, 0.86)), verts=4, rot=(math.pi / 2 - 0.35, 0, 0))
        k.box("Woven", (1.0, 0.25, 0.01), (lx, ly - 0.22, 0.79), k.mat("Woven", (0.86, 0.82, 0.74)), bevel=0, segments=1)
        k.box("Bench", (0.7, 0.3, 0.06), (lx, ly - 0.75, 0.45), kt.light, bevel=0.01, segments=1)
        for i in range(2):
            wo.basket(kt, "cabbage", (1.6, -1.2 - i * 0.45, 0.0), kt.rnd, r=0.18, h=0.16)
            k.blob(f"WoolBall{i}", (0.16, 0.16, 0.14), (1.6, -1.2 - i * 0.45, 0.2), k.mat("Wool", (0.94, 0.92, 0.88)), subdiv=2)
    wo.greenery(kt, "loom", 2, 2.8, 2.2)
    return "ws_loom"


def ws_charcoal_kiln():
    kt = wo.Kit(508)
    with wo.softened():
        clay = k.mat("KilnClay", (0.62, 0.46, 0.36))
        k.lathe("Kiln", [(0, 0), (1.1, 0), (1.05, 0.5), (0.8, 1.0), (0.4, 1.3), (0, 1.36)], (0, 0.2, 0), clay, verts=24)
        k.box("Mouth", (0.5, 0.2, 0.45), (0, -0.85, 0.22), k.mat("KilnMouth", (0.12, 0.10, 0.10)), bevel=0.04, segments=1)
        k.cyl("Chimney", 0.14, 1.0, (0.6, 0.7, 1.3), clay, verts=12)
        k.blob("Smoke", (0.3, 0.3, 0.5), (0.6, 0.7, 2.1), k.mat("Smoke", (0.86, 0.86, 0.86)), subdiv=2)
        for x in (-1.4, 1.4):  # (a little roof over it)
            for y in (-1.0, 1.2):
                wo.post(kt, x, y, 0.0, 2.2, size=0.1)
        wo.straw_roof(kt, "Roof", 3.2, 2.6, 0.6, (0, 0.1, 2.2), overhang=0.3, thickness=0.22)
        for i in range(12):  # (the wood waiting, split and stacked)
            k.cyl(f"Log{i}", 0.07, 0.6, (-1.9 + (i % 4) * 0.16, -0.6 + (i // 4) * 0.0, 0.07 + (i // 4) * 0.14), k.mat("LogWood", (0.52, 0.36, 0.22)),
                  verts=8, rot=(math.pi / 2, 0, 0))
        for i in range(3):
            k.blob(f"CharcoalSack{i}", (0.3, 0.26, 0.38), (1.9, -0.6 + i * 0.4, 0.19), k.mat("Burlap", (0.80, 0.70, 0.50)), subdiv=2)
    wo.greenery(kt, "charcoal_kiln", 1, 3.2, 2.6)
    return "ws_charcoal_kiln"


def ws_craft_table():
    kt = wo.Kit(509)
    with wo.softened():
        for x in (-1.2, 1.2):
            for y in (-0.8, 0.8):
                wo.post(kt, x, y, 0.0, 2.0, size=0.1)
        wo.straw_roof(kt, "Roof", 2.8, 2.0, 0.55, (0, 0, 2.0), overhang=0.3, thickness=0.22)
        k.box("Bench", (2.0, 0.8, 0.1), (0, -0.1, 0.85), kt.light, bevel=0.02, segments=1)
        for x in (-0.85, 0.85):
            for y in (-0.4, 0.2):
                k.box("BenchLeg", (0.1, 0.1, 0.82), (x, y, 0.41), kt.wood, bevel=0.01, segments=1)
        k.box("Saw", (0.6, 0.02, 0.14), (-0.4, -0.3, 0.92), k.mat("SawSteel", (0.74, 0.76, 0.78)), bevel=0.005, segments=1)
        k.box("Hammer", (0.06, 0.3, 0.06), (0.3, -0.2, 0.93), kt.wood, bevel=0.01, segments=1)
        k.box("HammerHead", (0.14, 0.06, 0.06), (0.3, -0.36, 0.93), k.mat("Iron", (0.26, 0.26, 0.28)), bevel=0.01, segments=1)
        for i in range(4):  # (planks stacked against it)
            k.box(f"Plank{i}", (0.2, 0.03, 1.4), (1.5 + i * 0.05, 0.3, 0.68), kt.rnd.choice(kt.planks), bevel=0.005, segments=1, rot=(0.25, 0, 0))
        k.cyl("Block", 0.25, 0.45, (-1.6, -0.7, 0.22), k.mat("Stump", (0.56, 0.40, 0.26)), verts=14)
        wo.basket(kt, "carrot", (0.6, 0.6, 0.0), kt.rnd, r=0.2, h=0.18)
    wo.greenery(kt, "craft_table", 1, 2.8, 2.0)
    return "ws_craft_table"


# --- the pens: their homes and their animals ---------------------------------------------------------------------------

## Polish-04 #22: the pens' animals are live now (tools/blender/animals_real.py, FarmLife): the models leave them out.
LIVE_ANIMALS = True


def _duck(name, loc, yaw):
    if LIVE_ANIMALS:
        return
    x, y, z = loc
    white = k.mat("DuckWhite", (0.97, 0.96, 0.94))
    k.blob(f"{name}Body", (0.32, 0.22, 0.2), (x, y, z + 0.14), white, rot=(0, 0, yaw), subdiv=2)
    hx, hy = x + math.cos(yaw) * 0.16, y + math.sin(yaw) * 0.16
    k.blob(f"{name}Head", (0.13, 0.12, 0.13), (hx, hy, z + 0.3), white, subdiv=2)
    k.blob(f"{name}Bill", (0.09, 0.05, 0.03), (hx + math.cos(yaw) * 0.08, hy + math.sin(yaw) * 0.08, z + 0.29), k.mat("Bill", (0.98, 0.64, 0.20)),
           rot=(0, 0, yaw), subdiv=1)


def _duck_pond():
    """D445 (the owner 13 Dec: "redraw the duck lake like the fish pond"): the fish pond's own pieces (real_pond.py), a
    smaller pond in front of the house: the pebble bed, the clear water and its PondArea (the game gives it the pond
    water and a hole in the ground), the stone rim, waterweed, lotus and reeds. D466 (the owner: "make the duck pond
    bigger"): 1.9 × 1.6 m across its half-widths (was 1.25 × 1.05: about 2.3 times the water), a little further out
    from the house so its ramp and posts stay dry."""
    import bpy
    import real_pond as rp
    before = set(bpy.data.objects)
    rp.RX, rp.RY, rp.CY = 1.9, 1.6, 0.0
    rnd = random.Random(445)
    rp.bed(rnd)
    rp.water()
    rp.rim(rnd)
    rp.weeds(rnd)
    rp.lotus(rnd)
    rp.reeds(rnd)
    for o in set(bpy.data.objects) - before:
        if o.parent is None:
            o.location.x += 1.0
            o.location.y -= 0.9


def pen_duck_house():
    kt = wo.Kit(511)
    _duck_pond()
    with wo.softened():
        for x in (-1.6, -0.6):
            for y in (0.4, 1.2):
                wo.post(kt, x, y, 0.0, 0.9, size=0.1)
        k.box("HouseFloor", (1.2, 1.0, 0.1), (-1.1, 0.8, 0.4), kt.light, bevel=0.02, segments=1)
        k.box("HouseBack", (1.2, 0.08, 0.6), (-1.1, 1.25, 0.75), kt.wood, bevel=0.02, segments=1)
        k.box("Ramp", (0.4, 0.9, 0.05), (-1.1, 0.0, 0.2), kt.light, bevel=0.01, rot=(0.45, 0, 0), segments=1)
        wo.straw_roof(kt, "Roof", 1.4, 1.2, 0.45, (-1.1, 0.8, 0.95), overhang=0.2, thickness=0.18)
        for i, (x, y, yaw) in enumerate(((0.3, -0.5, 0.4), (0.9, -0.9, 2.2), (1.1, -0.2, 3.6), (-0.4, -0.4, 1.0))):
            _duck(f"Duck{i}", (x, y, 0.02 if i < 3 else 0.0), yaw)
    wo.greenery(kt, "duck_house", 1, 4.2, 3.6)
    return "pen_duck_house"


def pen_bee_hives():
    kt = wo.Kit(512)
    with wo.softened():
        for i in range(4):  # (box hives on little stands, each with its roof and entrance)
            x = -1.2 + i * 0.8
            y = -0.2 + (0.3 if i % 2 else 0.0)
            for sx in (-0.18, 0.18):
                k.box(f"Stand{i}{sx}", (0.06, 0.4, 0.35), (x + sx, y, 0.17), kt.wood, bevel=0.01, segments=1)
            for b in range(2):
                k.box(f"Box{i}_{b}", (0.5, 0.42, 0.24), (x, y, 0.47 + b * 0.25), k.mat("HiveWood", (0.86, 0.74, 0.52)), bevel=0.02, segments=1)
            k.box(f"HiveRoof{i}", (0.6, 0.52, 0.06), (x, y, 0.85), k.mat("HiveRoof", (0.44, 0.48, 0.52)), bevel=0.02, segments=1)
            k.box(f"Entrance{i}", (0.2, 0.02, 0.03), (x, y - 0.22, 0.4), k.mat("Dark", (0.2, 0.16, 0.12)), bevel=0.005, segments=1)
        flowers = [k.mat("Flower0", (0.98, 0.80, 0.24)), k.mat("Flower1", (0.96, 0.96, 0.92)), k.mat("Flower2", (0.82, 0.36, 0.56))]
        for i in range(40):  # (chrysanthemums and wildflowers all round them)
            x, y = kt.rnd.uniform(-1.8, 1.8), kt.rnd.uniform(-1.2, 1.0)
            k.cyl(f"FStem{i}", 0.01, 0.4, (x, y, 0.2), k.mat("Stem", (0.30, 0.46, 0.22)), verts=4)
            k.blob(f"Flower{i}", (0.09, 0.09, 0.04), (x, y, 0.42), flowers[i % 3], subdiv=1)
    wo.greenery(kt, "bee_hives", 2, 3.6, 2.4)
    return "pen_bee_hives"


def _grazer(name, loc, yaw, coat, horns=False, fluffy=False):
    """A goat or a sheep: a body, a head on a neck, four legs, ears, a goat's beard and horns or a sheep's fleece."""
    if LIVE_ANIMALS:
        return
    x, y, z = loc
    body = k.mat(f"{name}Coat", coat)
    leg = k.mat("Leg", (0.30, 0.26, 0.22) if fluffy else coat)
    c, s = math.cos(yaw), math.sin(yaw)
    if fluffy:
        for i in range(9):
            k.blob(f"{name}Fleece{i}", (0.2, 0.2, 0.18), (x + c * (i % 3 - 1) * 0.18 + s * (i // 3 - 1) * 0.1, y + s * (i % 3 - 1) * 0.18 - c * (i // 3 - 1) * 0.1,
                                                         z + 0.55 + (i % 2) * 0.05), body, subdiv=2)
    else:
        k.blob(f"{name}Body", (0.55, 0.3, 0.3), (x, y, z + 0.55), body, rot=(0, 0, yaw), subdiv=2)
    for fx in (-0.2, 0.2):
        for fy in (-0.1, 0.1):
            k.cyl(f"{name}Leg{fx}{fy}", 0.04, 0.42, (x + c * fx - s * fy, y + s * fx + c * fy, z + 0.21), leg, verts=6)
    hx, hy = x + c * 0.4, y + s * 0.4
    k.blob(f"{name}Head", (0.2, 0.14, 0.16), (hx, hy, z + 0.78), k.mat(f"{name}Face", (0.30, 0.26, 0.22) if fluffy else coat), rot=(0, 0, yaw), subdiv=2)
    for e in (-1, 1):
        k.blob(f"{name}Ear{e}", (0.1, 0.04, 0.03), (hx - s * e * 0.1, hy + c * e * 0.1, z + 0.82), k.mat(f"{name}EarM", (0.30, 0.26, 0.22) if fluffy else coat), subdiv=1)
        if horns:
            k.cyl(f"{name}Horn{e}", 0.02, 0.18, (hx - c * 0.04 - s * e * 0.05, hy - s * 0.04 + c * e * 0.05, z + 0.94), k.mat("Horn", (0.62, 0.56, 0.48)),
                  verts=6, r2=0.005, rot=(0, -0.5, yaw))
    if horns:
        k.blob(f"{name}Beard", (0.04, 0.04, 0.08), (hx + c * 0.08, hy + s * 0.08, z + 0.66), k.mat("Beard", (0.92, 0.90, 0.86)), subdiv=1)


def pen_goat_shed():
    kt = wo.Kit(513)
    with wo.softened():
        _shed(kt, 1.8, 1.4, 1)
        for i in range(10):  # (a low wattle fence round the yard)
            a = math.pi * (0.1 + i * 0.09)
            wo.post(kt, math.cos(a) * 2.2, -0.4 - math.sin(a) * 1.6, 0.0, 0.75, size=0.07)
        for i, (x, y, yaw) in enumerate(((-0.6, -1.2, 0.5), (0.7, -1.4, 2.6))):
            _grazer(f"Goat{i}", (x, y, 0.0), yaw, (0.92, 0.90, 0.86) if i == 0 else (0.56, 0.42, 0.30), horns=True)
        k.box("HayRack", (0.8, 0.3, 0.5), (1.3, -0.3, 0.45), kt.wood, bevel=0.02, segments=1)
        k.blob("Hay", (0.8, 0.3, 0.25), (1.3, -0.3, 0.75), k.mat("Hay", (0.86, 0.76, 0.46)), subdiv=1)
    wo.greenery(kt, "goat_shed", 1, 2.2, 1.8)
    return "pen_goat_shed"


def pen_sheep_fold():
    kt = wo.Kit(514)
    with wo.softened():
        for i in range(22):  # (a dry-stone wall round the fold)
            a = i / 22 * math.tau
            if 4.4 < a < 5.0:
                continue  # (its gate)
            k.blob(f"WallStone{i}", (0.42, 0.3, 0.36), (math.cos(a) * 2.0, math.sin(a) * 1.5, 0.18), k.mat("Stone", STONE), rot=(0, 0, a), subdiv=1)
        for x in (-0.7, 0.7):
            for y in (0.6, 1.2):
                wo.post(kt, x, y, 0.0, 1.3, size=0.08)
        wo.straw_roof(kt, "Shelter", 1.8, 1.0, 0.4, (0, 0.9, 1.3), overhang=0.2, thickness=0.18)
        for i, (x, y, yaw) in enumerate(((-0.7, -0.4, 0.3), (0.6, -0.6, 2.8), (0.1, 0.2, 1.6))):
            _grazer(f"Sheep{i}", (x, y, 0.0), yaw, (0.94, 0.92, 0.86), fluffy=True)
    wo.greenery(kt, "sheep_fold", 1, 4.0, 3.0)
    return "pen_sheep_fold"


def pen_rabbit_hutch():
    kt = wo.Kit(515)
    with wo.softened():
        for x in (-0.8, 0.8):
            for y in (-0.35, 0.35):
                wo.post(kt, x, y, 0.0, 0.6, size=0.08)
        k.box("HutchFloor", (1.8, 0.9, 0.08), (0, 0, 0.62), kt.light, bevel=0.02, segments=1)
        k.box("HutchBack", (1.8, 0.06, 0.7), (0, 0.42, 1.0), kt.wood, bevel=0.02, segments=1)
        for sx in (-1, 1):
            k.box("HutchSide", (0.06, 0.9, 0.7), (sx * 0.88, 0, 1.0), kt.wood, bevel=0.02, segments=1)
        wo.lattice(kt, "Mesh", -0.85, 0.85, 0.66, 1.34, -0.44, bar=0.02, gap=0.08)
        k.box("HutchRoof", (2.0, 1.1, 0.08), (0, 0.0, 1.42), kt.dark, bevel=0.02, segments=1, rot=(0.12, 0, 0))
        for i, (x, y, yaw) in enumerate(() if LIVE_ANIMALS else ((-0.6, -1.0, 0.4), (0.2, -1.2, 2.0), (0.8, -0.8, 3.4))):  # (angora rabbits)
            white = k.mat(f"Angora{i}", (0.98, 0.97, 0.96) if i != 1 else (0.86, 0.80, 0.74))
            k.blob(f"Bunny{i}", (0.26, 0.2, 0.2), (x, y, 0.12), white, rot=(0, 0, yaw), subdiv=2)
            hx, hy = x + math.cos(yaw) * 0.12, y + math.sin(yaw) * 0.12
            k.blob(f"BunnyHead{i}", (0.13, 0.12, 0.12), (hx, hy, 0.24), white, subdiv=2)
            for e in (-1, 1):
                k.blob(f"BunnyEar{i}{e}", (0.04, 0.03, 0.12), (hx - math.sin(yaw) * e * 0.04, hy + math.cos(yaw) * e * 0.04, 0.36), white, subdiv=1)
        for i in range(12):  # (the run's low fence)
            a = math.pi * (1.05 + i * 0.075)
            wo.post(kt, math.cos(a) * 1.5, -0.6 + math.sin(a) * 1.0, 0.0, 0.4, size=0.05)
    wo.greenery(kt, "rabbit_hutch", 1, 2.2, 1.6)
    return "pen_rabbit_hutch"


BUILDERS = {f.__name__: f for f in (ws_jam_kitchen, ws_honey_press, ws_candle_workshop, ws_pickle_house, ws_soap_workshop,
                                       ws_dye_house, ws_loom, ws_charcoal_kiln, ws_craft_table, pen_duck_house, pen_bee_hives,
                                       pen_goat_shed, pen_sheep_fold, pen_rabbit_hutch)}


def build(name):
    k.reset()
    out_id = BUILDERS[name]()
    wo.chunky_tile_ends()
    if name == "pen_duck_house":  # (D445: its pond's lotus and reeds are painted in vertex colours: kept)
        import real_pond as rp
        rp.export(os.path.join(OUT, out_id + ".glb"))
    else:
        k.export(os.path.join(OUT, out_id + ".glb"))
    print("BUILT", out_id)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(BUILDERS):
        try:
            build(name)
        except Exception as e:  # (one broken building never stops the rest: it is reported)
            import traceback
            traceback.print_exc()
            print("FAILED", name, e)
