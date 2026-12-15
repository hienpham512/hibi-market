"""The Lighthouse Island's models (D832, docs/island.md): drawn in the same realistic style as the farm's props
(real_props.py): real parts at their real sizes, planks with gaps, stones one by one, every piece its own shade.
Each place twice: abandoned (_ruin: weathered greys, gaps, a sagging or fallen part) and restored; the lighthouse in
three stages; the market's ship ticket office; the island's nature (a tide pool, seaweed on rocks).

  blender -b --factory-startup --python tools/blender/island_models.py -- [names]     # nothing: all

Writes assets/models/world/<name>.glb (front -Y, base at z 0, metres).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402,F401
from mathutils import Vector  # noqa: E402
import market_kit as k  # noqa: E402
import soft_trees as st  # noqa: E402
import decor_objects as do  # noqa: E402
import real_props as rp  # noqa: E402

OUT = os.path.abspath("assets/models/world")

WOOD = (0.50, 0.36, 0.22)
WOOD_OLD = (0.48, 0.45, 0.40)      # (sun-bleached, grey)
WOOD_DARK = (0.30, 0.21, 0.14)
PLASTER = (0.93, 0.90, 0.82)
PLASTER_OLD = (0.74, 0.71, 0.64)
TILE = (0.30, 0.33, 0.38)
STRAW = (0.78, 0.66, 0.40)
STRAW_OLD = (0.55, 0.50, 0.38)
STONE = (0.60, 0.59, 0.55)
VERMILION = (0.80, 0.24, 0.14)
INDIGO = (0.20, 0.26, 0.42)
SEAWEED = (0.18, 0.24, 0.12)
KOMBU = (0.26, 0.20, 0.10)
ROPE = (0.70, 0.60, 0.42)
WATER = (0.22, 0.42, 0.46)
SALT = (0.96, 0.96, 0.94)


def wood(rnd, old=False):
    return rp.shades("Wood__grain", WOOD_OLD if old else WOOD, rnd, 4, 0.05)


def finish(name):
    return rp.finish(name, vertex_colours=False)


# --- nature -------------------------------------------------------------------------------------------------------

def tide_pool_a():
    """A rock pool on the shore: a ring of dark wet rocks round shallow water, a starfish, shells, sea lettuce."""
    k.reset()
    rnd = random.Random(901)
    mats = rp.shades("StoneRock", (0.42, 0.42, 0.40), rnd, 4, 0.05)
    for i in range(11):
        a = i / 11 * math.tau + rnd.uniform(-0.15, 0.15)
        r = rnd.uniform(0.62, 0.78)
        s = rnd.uniform(0.28, 0.46)
        rp.rock("StoneRock", (s, s * 0.85, s * 0.6), (math.cos(a) * r, math.sin(a) * r * 0.8, 0), rnd.choice(mats), rnd)
    k.cyl("PondWater", 0.62, 0.04, (0, 0, 0.06), k.mat("PondWater", WATER), verts=24)
    star = k.mat("Starfish", (0.86, 0.45, 0.22))
    do.star_disc("Starfish", 5, 0.12, 0.05, 0.025, (0.15, -0.1, 0.09), (0, 0, rnd.uniform(0, 6)), star)
    for i in range(6):
        a = rnd.uniform(0, math.tau)
        k.blob("Shell", (0.05, 0.04, 0.025), (math.cos(a) * 0.45, math.sin(a) * 0.35, 0.09), k.mat("Shell", (0.92, 0.86, 0.78)))
    for i in range(5):
        a = rnd.uniform(0, math.tau)
        k.blob("SeaLettuce", (0.12, 0.08, 0.01), (math.cos(a) * 0.3, math.sin(a) * 0.25, 0.085), k.mat("SeaLettuce", (0.36, 0.56, 0.24)))
    return finish("tide_pool_a")


def seaweed_rocks_a():
    """Rocks at the waterline hung with seaweed: long brown kombu ribbons and dark green tufts."""
    k.reset()
    rnd = random.Random(902)
    mats = rp.shades("StoneRock", (0.45, 0.44, 0.41), rnd, 4, 0.05)
    rp.rock("StoneRock", (0.9, 0.7, 0.55), (0, 0.1, 0), rnd.choice(mats), rnd)
    rp.rock("StoneRock", (0.5, 0.45, 0.35), (-0.55, -0.15, 0), rnd.choice(mats), rnd)
    rp.rock("StoneRock", (0.4, 0.35, 0.3), (0.55, -0.2, 0), rnd.choice(mats), rnd)
    kombu = rp.shades("Kombu", KOMBU, rnd, 3, 0.04)
    weed = rp.shades("Seaweed", SEAWEED, rnd, 3, 0.04)
    for i in range(16):
        a = rnd.uniform(-2.6, -0.5)
        top = Vector((math.cos(a) * 0.45, math.sin(a) * 0.35, rnd.uniform(0.25, 0.45)))
        bot = top + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.25, -0.1), -top.z + 0.02))
        st.tube("Kombu" if i % 2 else "Seaweed", [tuple(top), tuple(top.lerp(bot, 0.5) + Vector((0, -0.05, 0))), tuple(bot)],
                [0.035, 0.03, 0.02], rnd.choice(kombu if i % 2 else weed), ring=3, per=1)
    return finish("seaweed_rocks_a")


# --- the places: ruin and restored --------------------------------------------------------------------------------

def _pier(rnd, old):
    mats = wood(rnd, old)
    posts = rp.shades("Log__grain", WOOD_DARK if not old else (0.36, 0.34, 0.30), rnd, 3, 0.04)
    length, width = 5.0, 1.8
    for x in (-0.8, 0.8):
        for i in range(5):
            y = -length / 2 + i * length / 4
            h = 1.1 if not (old and i == 3 and x > 0) else 0.7
            k.cyl("Post", 0.09, h, (x, y, h / 2 - 0.3), rnd.choice(posts), verts=10)
    n = 18
    for i in range(n):
        if old and i in (4, 9, 10, 15):
            continue  # (boards gone)
        y = -length / 2 + (i + 0.5) * length / n
        tilt = rnd.uniform(-0.08, 0.08) if old else rnd.uniform(-0.01, 0.01)
        rp.plank("Plank", (width, length / n - 0.03, 0.05), (rnd.uniform(-0.02, 0.02), y, 0.6), mats, rnd, rot=(tilt, 0, 0))
    return mats


def island_landing_ruin():
    """The island's old landing: a short pier of grey boards with gaps, a post sunk, a frayed rope, a broken lantern."""
    k.reset()
    rnd = random.Random(911)
    mats = _pier(rnd, True)
    rp.rope_ring("Rope", (-0.8, -2.4, 0.75), 0.11, 0.018, k.mat("Rope", (0.55, 0.50, 0.40)))
    k.box("LanternPost", (0.12, 0.12, 1.0), (0.85, 2.4, 1.1), rnd.choice(mats), rot=(0.25, 0, 0))
    return finish("island_landing_ruin")


def island_landing():
    """The landing restored: warm boards, a mooring post with its rope, a red lantern on a post, a bench, a blank board."""
    k.reset()
    rnd = random.Random(912)
    mats = _pier(rnd, False)
    rope = k.mat("Rope", ROPE)
    k.cyl("Mooring", 0.12, 0.6, (-0.75, -2.3, 0.9), rnd.choice(mats), verts=12)
    rp.rope_ring("Rope", (-0.75, -2.3, 0.95), 0.14, 0.02, rope)
    k.box("LanternPost", (0.12, 0.12, 1.4), (0.8, 2.3, 1.3), rnd.choice(mats))
    rp.chochin(rnd, (0.8, 2.05, 1.75), 0.14, 0.32, k.mat("LanternPaper__glow", (0.92, 0.32, 0.2)), k.mat("WoodDark", WOOD_DARK))
    k.box("Board", (0.8, 0.06, 0.5), (-0.4, 2.45, 1.25), k.mat("PlaqueFace__grain", (0.80, 0.70, 0.52)))
    rp.plank("Bench", (1.0, 0.3, 0.06), (0.35, 1.2, 1.05), mats, rnd)
    for x in (-0.05, 0.75):
        k.box("BenchLeg", (0.06, 0.25, 0.4), (x, 1.2, 0.83), rnd.choice(mats))
    return finish("island_landing")


def _hut(rnd, w, d, h, old, roof="straw", wall="planks"):
    """A small island hut: a stone footing, plank or plaster walls, a door, a straw or tiled gable roof."""
    stones = rp.shades("Stone", STONE, rnd, 3, 0.05)
    k.stone_band("Footing", (w + 0.2, d + 0.2, 0.25), (0, 0, 0.12), stones, rnd)
    walls = wood(rnd, old)
    if wall == "planks":
        for side in (-1, 1):
            k.planks("Wall", w, h, (0, side * d / 2, 0.25 + h / 2), rnd.choice(walls), int(w / 0.22), axis="X", rnd=rnd)
            k.planks("Wall", d, h, (side * w / 2, 0, 0.25 + h / 2), rnd.choice(walls), int(d / 0.22), axis="Y", rnd=rnd)
    else:
        plaster = k.mat("Plaster", PLASTER_OLD if old else PLASTER)
        k.box("Walls", (w, d, h), (0, 0, 0.25 + h / 2), plaster, bevel=0.02)
        for x in (-w / 2, w / 2):
            for y in (-d / 2, d / 2):
                k.box("Post", (0.14, 0.14, h + 0.05), (x, y, 0.25 + h / 2), rnd.choice(walls))
    k.box("Door", (0.7, 0.05, 1.3), (0, -d / 2 - 0.03, 0.9), k.mat("WoodDark__grain", WOOD_DARK))
    if roof == "straw":
        mat = k.mat("Straw", STRAW_OLD if old else STRAW)
    else:
        mat = k.mat("Tile", TILE if not old else (0.40, 0.40, 0.40))
    r = k.gable_roof("Roof", w + 0.5, d + 0.5, 0.9, (0, 0, 0.25 + h), mat, rnd=rnd)
    if old and r is not None:
        r.rotation_euler = (0.08, -0.12, 0.03)  # (sagging, slipped)
    return walls


def _ruin_bits(rnd, w, d):
    """Weeds and fallen boards round an abandoned hut."""
    mats = wood(rnd, True)
    for i in range(4):
        rp.plank("Fallen", (rnd.uniform(0.8, 1.4), 0.18, 0.04), (rnd.uniform(-w, w) * 0.6, -d / 2 - rnd.uniform(0.4, 0.9), 0.03),
                 mats, rnd, rot=(0, 0, rnd.uniform(0, 3)))
    for i in range(6):
        rp.weed_clump(f"Weed{i}", rnd.randint(0, 999), 9) if False else None


def island_salt_house_ruin():
    k.reset()
    rnd = random.Random(921)
    _hut(rnd, 3.0, 2.4, 1.6, True)
    _ruin_bits(rnd, 3.0, 2.4)
    k.cyl("Furnace", 0.55, 0.5, (1.9, -0.6, 0.25), k.mat("Clay", (0.55, 0.42, 0.33)), verts=14)
    return finish("island_salt_house_ruin")


def island_salt_house():
    """The salt house: a straw-roofed hut, its clay furnace with an iron pan of boiling brine, troughs of white salt,
    straw sacks."""
    k.reset()
    rnd = random.Random(922)
    walls = _hut(rnd, 3.0, 2.4, 1.6, False)
    k.cyl("Furnace", 0.55, 0.5, (1.9, -0.6, 0.25), k.mat("Clay", (0.62, 0.46, 0.34)), verts=14)
    k.cyl("Pan", 0.5, 0.1, (1.9, -0.6, 0.55), k.mat("Iron", (0.22, 0.22, 0.24)), verts=18)
    k.cyl("Brine", 0.45, 0.02, (1.9, -0.6, 0.6), k.mat("Salt", SALT), verts=18)
    for i in range(2):
        k.box("Trough", (1.2, 0.4, 0.22), (-0.6 + i * 1.3, -1.7, 0.11), rnd.choice(walls))
        k.box("SaltHeap", (1.0, 0.3, 0.06), (-0.6 + i * 1.3, -1.7, 0.24), k.mat("Salt", SALT))
    for i in range(3):
        k.blob("Sack", (0.32, 0.3, 0.42), (-1.9, -0.6 + i * 0.4, 0.2), k.mat("Straw", STRAW))
    return finish("island_salt_house")


def _racks(rnd, old):
    poles = rp.shades("Bamboo", (0.62, 0.62, 0.36) if not old else (0.50, 0.48, 0.38), rnd, 3, 0.04)
    for x in (-1.5, 0.0, 1.5):
        lean = rnd.uniform(-0.25, 0.25) if old else 0.0
        rp.bamboo("Pole", (x, 0, 0), (x + lean, 0, 1.9), 0.04, poles, rnd)
    rp.bamboo("Bar", (-1.6, 0, 1.8), (1.6, 0, 1.8 - (0.5 if old else 0.0)), 0.03, poles, rnd, nodes=False)
    rp.bamboo("Bar", (-1.6, 0, 1.1), (1.6, 0, 1.1), 0.03, poles, rnd, nodes=False)


def island_drying_racks_ruin():
    k.reset()
    rnd = random.Random(931)
    _racks(rnd, True)
    k.box("TornNet", (1.2, 0.02, 0.6), (0.6, 0.02, 0.9), k.mat("Rope", (0.5, 0.46, 0.38)), rot=(0, 0.4, 0))
    k.blob("Basket", (0.4, 0.4, 0.25), (-1.0, -0.6, 0.12), k.mat("Straw", STRAW_OLD), rot=(1.2, 0, 0))
    return finish("island_drying_racks_ruin")


def island_drying_racks():
    """Seaweed drying racks: bamboo frames hung with sheets of nori and ribbons of kombu, baskets below."""
    k.reset()
    rnd = random.Random(932)
    _racks(rnd, False)
    weed = rp.shades("Seaweed", SEAWEED, rnd, 3, 0.03)
    kombu = rp.shades("Kombu", KOMBU, rnd, 3, 0.03)
    for i in range(8):
        x = -1.35 + i * 0.38
        k.box("Nori", (0.3, 0.015, 0.34), (x, 0.0, 1.6), rnd.choice(weed))
        st.tube("Kombu", [(x, 0.03, 1.1), (x + 0.03, 0.05, 0.8), (x, 0.03, 0.55)], [0.05, 0.045, 0.03], rnd.choice(kombu), ring=3, per=1)
    for i in range(3):
        k.cyl("Basket", 0.25, 0.22, (-1.0 + i, -0.7, 0.11), k.mat("Straw", STRAW), verts=14)
    return finish("island_drying_racks")


def island_pearl_raft():
    """A pearl raft: bamboo poles lashed into a square on wooden floats, ropes hanging down with oyster baskets."""
    k.reset()
    rnd = random.Random(941)
    poles = rp.shades("Bamboo", (0.62, 0.60, 0.36), rnd, 3, 0.04)
    for i in range(5):
        y = -1.2 + i * 0.6
        rp.bamboo("Pole", (-1.3, y, 0.3), (1.3, y, 0.3), 0.04, poles, rnd, nodes=False)
        x = -1.2 + i * 0.6
        rp.bamboo("Pole", (x, -1.3, 0.34), (x, 1.3, 0.34), 0.04, poles, rnd, nodes=False)
    for x in (-1.1, 1.1):
        for y in (-1.1, 1.1):
            k.cyl("Float", 0.22, 0.5, (x, y, 0.1), k.mat("WoodDark__grain", WOOD_DARK), verts=12, rot=(0, math.pi / 2, 0))
    rope = k.mat("Rope", ROPE)
    for i in range(6):
        x, y = rnd.uniform(-1, 1), rnd.uniform(-1, 1)
        st.tube("Rope", [(x, y, 0.3), (x, y, -0.2)], [0.012, 0.012], rope, ring=3, per=1)
        k.cyl("OysterBasket", 0.12, 0.18, (x, y, -0.3), k.mat("Net", (0.45, 0.40, 0.32)), verts=10)
    k.box("PearlBox", (0.3, 0.22, 0.14), (0.3, 0.2, 0.42), k.mat("WoodLight__grain", (0.72, 0.56, 0.36)))
    return finish("island_pearl_raft")


def island_kitchen_ruin():
    k.reset()
    rnd = random.Random(951)
    _hut(rnd, 3.4, 2.6, 1.8, True, roof="tile", wall="plaster")
    _ruin_bits(rnd, 3.4, 2.6)
    return finish("island_kitchen_ruin")


def island_kitchen():
    """The island kitchen: a small plastered house with a tiled roof, an open counter, a stone stove with a pot,
    grilled fish on skewers, a noren."""
    k.reset()
    rnd = random.Random(952)
    walls = _hut(rnd, 3.4, 2.6, 1.8, False, roof="tile", wall="plaster")
    k.box("Counter", (2.4, 0.5, 0.9), (0, -1.6, 0.45), rnd.choice(walls))
    k.cyl("Stove", 0.4, 0.6, (1.2, -1.7, 0.3), k.mat("Stone", STONE), verts=12)
    k.cyl("Pot", 0.28, 0.3, (1.2, -1.7, 0.75), k.mat("Iron", (0.2, 0.2, 0.22)), verts=14)
    for i in range(4):
        x = -0.9 + i * 0.25
        k.box("Skewer", (0.02, 0.02, 0.4), (x, -1.75, 1.05), k.mat("WoodLight__grain", (0.72, 0.56, 0.36)))
        k.blob("Fish", (0.06, 0.03, 0.16), (x, -1.75, 1.15), k.mat("FishGrilled", (0.62, 0.46, 0.30)))
    k.box("Noren", (1.6, 0.02, 0.5), (0, -1.33, 1.85), k.mat("Noren", INDIGO))
    return finish("island_kitchen")


def island_keeper_house_ruin():
    k.reset()
    rnd = random.Random(961)
    _hut(rnd, 3.8, 3.0, 2.0, True, roof="tile", wall="plaster")
    _ruin_bits(rnd, 3.8, 3.0)
    return finish("island_keeper_house_ruin")


def island_keeper_house():
    """The lighthouse keeper's house: plaster and wood, a tiled roof, a small veranda, a brass ship's lantern, flowers,
    a telescope on a stand."""
    k.reset()
    rnd = random.Random(962)
    walls = _hut(rnd, 3.8, 3.0, 2.0, False, roof="tile", wall="plaster")
    rp.plank("Veranda", (3.6, 0.8, 0.08), (0, -1.95, 0.35), walls, rnd)
    k.cyl("ShipLantern", 0.1, 0.25, (0.7, -1.55, 1.7), k.mat("LanternPaper__glow", (1.0, 0.78, 0.4)), verts=10)
    k.cyl("Pot", 0.16, 0.22, (-1.4, -2.0, 0.5), k.mat("Clay", (0.66, 0.40, 0.28)), verts=12)
    k.blob("Flowers", (0.22, 0.22, 0.18), (-1.4, -2.0, 0.7), k.mat("Flower", (0.92, 0.45, 0.55)))
    k.cyl("Telescope", 0.05, 0.6, (1.4, -2.1, 1.1), k.mat("Brass", (0.75, 0.58, 0.25)), verts=10, rot=(1.1, 0, 0))
    for d in (-0.15, 0.15):
        k.box("TripodLeg", (0.03, 0.03, 0.8), (1.4 + d, -2.1, 0.75), k.mat("WoodDark", WOOD_DARK), rot=(0, d * 2, 0))
    return finish("island_keeper_house")


def island_shrine_ruin():
    """The forgotten islet shrine: a small hokora, its roof faded and peeling, a grey torii with a cracked beam,
    a fallen stone lantern, weeds."""
    k.reset()
    rnd = random.Random(971)
    grey = k.mat("Wood__grain", WOOD_OLD)
    k.box("Base", (1.0, 0.8, 0.3), (0, 0.6, 0.15), k.mat("Stone", STONE))
    k.box("Body", (0.7, 0.55, 0.6), (0, 0.6, 0.6), grey)
    k.gable_roof("Roof", 0.95, 0.8, 0.35, (0, 0.6, 0.9), k.mat("BarkRoof", (0.40, 0.36, 0.32)), rnd=rnd)
    for x in (-0.6, 0.6):
        k.cyl("ToriiLeg", 0.05, 1.5, (x, -0.9, 0.75), grey, verts=10)
    k.box("Kasagi", (1.6, 0.12, 0.1), (0, -0.9, 1.5), grey, rot=(0, 0.06, 0))
    k.box("Nuki", (1.3, 0.08, 0.08), (0.1, -0.9, 1.2), grey, rot=(0, -0.2, 0))
    rp.stone_lantern_small_a if False else None
    k.cyl("FallenLantern", 0.12, 0.6, (0.9, 0.1, 0.12), k.mat("Stone", STONE), verts=8, rot=(math.pi / 2, 0, 0.4))
    return finish("island_shrine_ruin")


# --- the lighthouse ----------------------------------------------------------------------------------------------

def _tower(rnd, stage):
    """The lighthouse tower: a rocky base, a tapering round plaster tower with a vermilion band, an iron gallery, and a
    lamp room (stage 0: dark, broken panes; 1: glazed, dark, bamboo scaffold; 2: lit)."""
    stones = rp.shades("StoneRock", STONE, rnd, 4, 0.05)
    for i in range(7):
        a = i / 7 * math.tau
        s = rnd.uniform(0.9, 1.3)
        rp.rock("StoneRock", (s, s * 0.8, s * 0.6), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0), rnd.choice(stones), rnd)
    plaster = k.mat("Plaster", PLASTER_OLD if stage == 0 else PLASTER)
    k.lathe("Tower", [(1.35, 0.3), (1.25, 2.0), (1.05, 5.0), (0.9, 7.2), (0.001, 7.2)], (0, 0, 0), plaster, verts=28)
    k.cyl("Band", 1.13, 0.5, (0, 0, 4.4), k.mat("Vermilion", VERMILION if stage else (0.55, 0.35, 0.30)), verts=28)
    k.cyl("Gallery", 1.25, 0.12, (0, 0, 7.25), k.mat("Iron", INDIGO if stage else (0.35, 0.30, 0.28)), verts=28)
    for i in range(20):
        a = i / 20 * math.tau
        if stage == 0 and i in (3, 4, 11):
            continue
        k.box("Rail", (0.03, 0.03, 0.5), (math.cos(a) * 1.2, math.sin(a) * 1.2, 7.55), k.mat("Iron", INDIGO if stage else (0.35, 0.30, 0.28)))
    if stage == 2:
        k.cyl("Lamp", 0.55, 1.0, (0, 0, 7.85), k.mat("LampGlass__glow", (1.0, 0.86, 0.45)), verts=20)
    else:
        k.cyl("LampRoom", 0.58, 1.0, (0, 0, 7.85), k.mat("Glass", (0.25, 0.30, 0.34) if stage else (0.18, 0.20, 0.22)), verts=20)
    k.lathe("Cap", [(0.7, 0.0), (0.5, 0.35), (0.08, 0.6), (0.001, 0.6)], (0, 0, 8.35), k.mat("Tile", TILE), verts=20)
    k.box("Door", (0.55, 0.1, 1.1), (0, -1.28, 0.85), k.mat("WoodDark__grain", WOOD_DARK))


def island_lighthouse_ruin():
    k.reset()
    rnd = random.Random(981)
    _tower(rnd, 0)
    vines = rp.shades("Ivy", (0.30, 0.42, 0.20), rnd, 3, 0.04)
    for i in range(10):
        a = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.5, 4.5)
        st.tube("Ivy", [(math.cos(a) * 1.3, math.sin(a) * 1.3, z), (math.cos(a + 0.1) * 1.25, math.sin(a + 0.1) * 1.25, z + 1.0)],
                [0.05, 0.03], rnd.choice(vines), ring=3, per=1)
    return finish("island_lighthouse_ruin")


def island_lighthouse_repaired():
    k.reset()
    rnd = random.Random(982)
    _tower(rnd, 1)
    poles = rp.shades("Bamboo", (0.62, 0.62, 0.36), rnd, 3, 0.04)
    for i in range(6):
        a = i / 6 * math.tau
        rp.bamboo("Scaffold", (math.cos(a) * 1.0, math.sin(a) * 1.0, 6.6), (math.cos(a) * 0.9, math.sin(a) * 0.9, 8.6), 0.035, poles, rnd)
    return finish("island_lighthouse_repaired")


def island_lighthouse_lit():
    k.reset()
    rnd = random.Random(983)
    _tower(rnd, 2)
    rope = k.mat("Rope", ROPE)
    rp.rope_ring("Shimenawa", (0, 0, 0.9), 1.32, 0.05, rope)
    for i in range(8):
        a = i / 8 * math.tau
        k.box("Shide", (0.08, 0.01, 0.2), (math.cos(a) * 1.36, math.sin(a) * 1.36, 0.75), k.mat("LanternPaperWhite__glow", (1, 1, 0.96)))
    return finish("island_lighthouse_lit")


# --- the market: the ship ticket office ---------------------------------------------------------------------------

def ship_ticket_office():
    """The ship's ticket office at the port: a small wooden booth with a tiled roof, a ticket window with a counter, a
    timetable board, a ship's bell and a lantern."""
    k.reset()
    rnd = random.Random(991)
    walls = _hut(rnd, 2.4, 1.8, 1.9, False, roof="tile", wall="planks")
    k.box("Window", (1.0, 0.05, 0.6), (0, -0.93, 1.4), k.mat("Shoji__glow", (0.98, 0.92, 0.78)))
    k.box("Counter", (1.4, 0.4, 0.08), (0, -1.1, 1.0), rnd.choice(walls))
    k.box("Timetable", (0.8, 0.05, 1.0), (1.55, -0.6, 1.3), k.mat("PlaqueFace__grain", (0.80, 0.70, 0.52)))
    k.box("BoardPost", (0.1, 0.1, 1.8), (1.55, -0.55, 0.9), rnd.choice(walls))
    k.lathe("Bell", [(0.001, 0.0), (0.14, 0.02), (0.11, 0.18), (0.05, 0.26), (0.001, 0.28)], (-1.0, -1.05, 1.8), k.mat("Brass", (0.75, 0.58, 0.25)), verts=16)
    rp.chochin(rnd, (0.9, -1.05, 2.0), 0.12, 0.28, k.mat("LanternPaper__glow", (0.92, 0.32, 0.2)), k.mat("WoodDark", WOOD_DARK))
    return finish("ship_ticket_office")


def fishing_rock_a():
    """A flat shore rock to fish from: a wide weathered stone at the water's edge, a rod resting in a crack, a wooden
    bucket and a coil of line, a small float."""
    k.reset()
    rnd = random.Random(1001)
    mats = rp.shades("StoneRock", (0.48, 0.47, 0.44), rnd, 4, 0.05)
    rp.rock("StoneRock", (1.6, 1.2, 0.45), (0, 0, 0), rnd.choice(mats), rnd)
    rp.rock("StoneRock", (0.6, 0.5, 0.3), (0.85, 0.4, 0), rnd.choice(mats), rnd)
    st.tube("Rod", [(-0.3, 0.2, 0.4), (0.2, -0.6, 1.2), (0.5, -1.3, 1.6)], [0.018, 0.012, 0.006], k.mat("Bamboo", (0.62, 0.6, 0.36)), ring=4, per=1)
    k.cyl("Bucket", 0.14, 0.2, (-0.45, -0.2, 0.42), k.mat("Wood__grain", WOOD), verts=14)
    k.cyl("Float", 0.04, 0.08, (0.5, -1.4, 0.05), k.mat("Vermilion", VERMILION), verts=10)
    return finish("fishing_rock_a")


MODELS = {f.__name__: f for f in (fishing_rock_a, tide_pool_a, seaweed_rocks_a, island_landing_ruin, island_landing, island_salt_house_ruin,
                                   island_salt_house, island_drying_racks_ruin, island_drying_racks, island_pearl_raft,
                                   island_kitchen_ruin, island_kitchen, island_keeper_house_ruin, island_keeper_house,
                                   island_shrine_ruin, island_lighthouse_ruin, island_lighthouse_repaired,
                                   island_lighthouse_lit, ship_ticket_office)}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in args or list(MODELS):
        MODELS[n]()
