#!/usr/bin/env python3
"""Writes data/build/<id>.tres (BuildPieceData): everything the player places on the market's grid (D75,
docs/game-flow.md section 9.2). Footprints in 2 m cells, from the models' sizes. Run again after editing.

  python3 tools/data/build_pieces.py
"""
import json
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from attraction import piece_tags  # noqa: E402
import re

W = "res://assets/models/world/"
M = "res://assets/models/"
LAND, SHORE, SHALLOW, DEEP = "land", "shore", "shallow", "deep"


def lv(base, n):
    return [f"{W}{base}_lv{i}.glb" for i in range(1, n + 1)]


# id, name, category, (w, d), models, cost, unlock, cells, extra (dict)
P = [
    # ground and path tiles (paths are where people walk)
    ("dirt_path", "Dirt path", "GROUND", (1, 1), [W + "tile_dirt_a.glb"], 2, 1, [LAND, SHORE], dict(walkable=True, ground=True, icon="dirt_path", paint=0)),
    ("stone_path", "Stone path", "GROUND", (1, 1), [W + "tile_stone_a.glb"], 5, 1, [LAND, SHORE], dict(walkable=True, ground=True, icon="catalog_tile_stone_a", paint=1)),
    ("cobbles", "Cobbles", "GROUND", (1, 1), [W + "tile_cobble_a.glb"], 5, 2, [LAND, SHORE], dict(walkable=True, ground=True, icon="catalog_tile_cobble_a", paint=3)),
    ("brick_path", "Brick path", "GROUND", (1, 1), [W + "tile_brick_a.glb"], 6, 3, [LAND, SHORE], dict(walkable=True, ground=True, icon="catalog_tile_brick_a", paint=2)),
    ("plaza", "Plaza paving", "GROUND", (1, 1), [W + "tile_stone_a.glb"], 6, 2, [LAND], dict(walkable=True, ground=True, icon="catalog_tile_stone_a", paint=5)),
    ("gravel_garden", "Gravel garden", "GROUND", (1, 1), [W + "tile_gravel_a.glb"], 4, 1, [LAND], dict(ground=True, atmosphere=1, icon="catalog_tile_gravel_a", paint=4)),
    ("grass", "Grass", "GROUND", (1, 1), [W + "tile_grass_a.glb"], 3, 1, [LAND], dict(ground=True, atmosphere=1, icon="catalog_tile_grass_a", paint=-2)),
    # water-edge tiles: only on shore and shallow water, and touching land
    ("boardwalk", "Boardwalk", "WATER_EDGE", (1, 1), [W + "tile_wood_a.glb"], 6, 1, [LAND, SHORE, SHALLOW], dict(walkable=True, ground=True, on_water=True, icon="catalog_tile_wood_a")),
    ("stepping_stones", "Stepping stones", "WATER_EDGE", (1, 1), [W + "stepping_stones_a.glb"], 4, 1, [SHORE, SHALLOW], dict(walkable=True, on_water=True, icon="catalog_stepping_stones_a")),
    ("pier", "Pier", "WATER_EDGE", (1, 4), [W + "pier_straight_a.glb"], 30, 2, [SHORE, SHALLOW, DEEP], dict(walkable=True, on_water=True, icon="pier", needs_water="river")),
    ("pier_platform", "Pier platform", "WATER_EDGE", (3, 3), [W + "pier_end_platform.glb"], 60, 3, [SHORE, SHALLOW, DEEP], dict(walkable=True, on_water=True, icon="pier", needs_water="river")),
    # bridges: both ends on land, the middle over water
    ("stone_bridge", "Stone bridge", "BRIDGE", (2, 4), [W + "town_stone_bridge.glb"], 80, 1, [LAND, SHORE, SHALLOW, DEEP], dict(walkable=True, bridge=True, icon="bridge")),
    ("arched_bridge", "Taiko bridge", "BRIDGE", (2, 5), [W + "hero_arched_bridge.glb"], 160, 4, [LAND, SHORE, SHALLOW, DEEP], dict(walkable=True, bridge=True, atmosphere=4, icon="bridge")),
    # stalls 2x2: the front must touch a path
    ("vegetable_stall", "Vegetable stall", "STALL", (2, 2), lv("store_vegetable", 4), 60, 1, [LAND], dict(needs_path=True, town="vegetable_store", icon="town_vegetable_store")),
    ("sweets_stall", "Sweets stall", "STALL", (2, 2), lv("store_sweets", 4), 120, 1, [LAND], dict(needs_path=True, town="sweets_store", icon="town_sweets_store")),
    ("tea_stall", "Tea stall", "STALL", (2, 2), lv("store_tea", 4), 220, 2, [LAND], dict(needs_path=True, town="tea_store", icon="town_tea_store")),
    ("tofu_stall", "Tofu stall", "STALL", (2, 2), lv("store_tofu", 3), 240, 2, [LAND], dict(needs_path=True, town="tofu_shop", icon="town_tofu_shop")),
    ("taiyaki_stall", "Taiyaki stall", "STALL", (2, 2), lv("stall_taiyaki", 3), 200, 4, [LAND], dict(needs_path=True, town="taiyaki_stall", icon="town_taiyaki_stall")),
    ("yakitori_stall", "Yakitori stall", "STALL", (2, 2), lv("stall_yakitori", 3), 150, 1, [LAND], dict(needs_path=True, town="yakitori", icon="town_yakitori")),
    ("takoyaki_stall", "Takoyaki stall", "STALL", (2, 2), lv("stall_takoyaki", 3), 150, 2, [LAND], dict(needs_path=True, town="takoyaki", icon="town_takoyaki")),
    ("oden_stall", "Oden stall", "STALL", (2, 2), lv("stall_oden", 3), 180, 2, [LAND], dict(needs_path=True, town="oden", icon="town_oden")),
    # D253: the new food stalls (placeholder models: an existing stall's)
    ("gyoza_stall", "Gyoza stall", "STALL", (2, 2), lv("stall_takoyaki", 3), 200, 4, [LAND], dict(needs_path=True, town="gyoza", icon="town_takoyaki")),
    ("okonomiyaki_stall", "Okonomiyaki stall", "STALL", (2, 2), lv("stall_yakitori", 3), 260, 5, [LAND], dict(needs_path=True, town="okonomiyaki", icon="town_yakitori")),
    ("tempura_stall", "Tempura stall", "STALL", (2, 2), lv("stall_oden", 3), 300, 6, [LAND], dict(needs_path=True, town="tempura", icon="town_oden")),
    ("kakigori_stand", "Kakigōri stand", "STALL", (2, 2), lv("stall_goldfish", 3), 160, 3, [LAND], dict(needs_path=True, town="kakigori", icon="town_goldfish")),
    ("goldfish_stall", "Goldfish scooping", "STALL", (2, 2), lv("stall_goldfish", 3), 220, 3, [LAND], dict(needs_path=True, town="goldfish", icon="town_goldfish")),
    ("flower_stall", "Flower stall", "STALL", (2, 2), lv("stall_flowers", 3), 180, 3, [LAND], dict(needs_path=True, town="flowers", icon="town_flowers")),
    ("mask_stall", "Mask stall", "STALL", (2, 2), lv("stall_masks", 3), 240, 4, [LAND], dict(needs_path=True, town="masks", icon="town_masks")),
    ("fans_stall", "Fans and kites", "STALL", (2, 2), lv("stall_fans_kites", 3), 300, 5, [LAND], dict(needs_path=True, town="fans_kites", icon="town_fans_kites")),
    ("sushi_stall", "Sushi stall", "STALL", (2, 2), lv("stall_sushi", 3), 320, 5, [LAND], dict(needs_path=True, town="sushi", icon="town_sushi")),
    ("sake_stall", "Sake stall", "STALL", (2, 2), lv("stall_sake", 3), 360, 6, [LAND], dict(needs_path=True, town="sake", icon="town_sake")),
    ("pottery_stall", "Pottery stall", "STALL", (2, 2), lv("stall_pottery", 3), 380, 7, [LAND], dict(needs_path=True, town="pottery", icon="town_pottery")),
    ("charm_stall", "Charm stall", "STALL", (2, 2), lv("store_charm", 3), 420, 8, [LAND], dict(needs_path=True, town="charm_shop", icon="town_charm_shop")),
    ("fortune_stall", "Fortune booth", "STALL", (2, 2), lv("stall_fortune", 3), 500, 9, [LAND], dict(needs_path=True, town="fortune", icon="town_fortune")),
    # stores 3x3
    ("fishmonger", "Fishmonger", "STORE", (3, 3), lv("store_fishmonger", 3), 220, 3, [LAND], dict(needs_path=True, town="fishmonger", icon="town_fishmonger")),
    ("umbrella_shop", "Umbrella shop", "STORE", (3, 3), lv("store_umbrella", 3), 240, 4, [LAND], dict(needs_path=True, town="umbrella", icon="town_umbrella")),
    ("lantern_shop", "Lantern shop", "STORE", (3, 3), lv("store_lantern", 3), 340, 6, [LAND], dict(needs_path=True, town="lantern_shop", icon="town_lantern_shop")),
    ("imported_goods", "Import shop", "STORE", (4, 4), ["res://assets/models/world/store_warehouse_tonya.glb"] * 3, 480, 10, [LAND],
     dict(needs_path=True, town="imported_goods", icon="town_imported_goods")),  # (polish-02 #34)
    # restaurants 4x4: customers sit and eat
    ("noodle_house", "Noodle house", "RESTAURANT", (4, 4), lv("town_noodle_shop", 3), 300, 4, [LAND], dict(needs_path=True, town="noodle", icon="town_noodle")),
    ("dango_cafe", "Dango café", "RESTAURANT", (4, 4), lv("town_dango_shop", 3), 320, 3, [LAND], dict(needs_path=True, town="dango_cafe", icon="town_dango_cafe")),
    ("izakaya", "Izakaya", "RESTAURANT", (4, 4), lv("town_izakaya", 3), 420, 7, [LAND], dict(needs_path=True, town="izakaya", icon="town_izakaya")),
    # boat stalls 2x3 on water, moored by a pier or the bank
    ("lantern_boat_stall", "Lantern boat stall", "BOAT", (3, 2), [W + "boat_stall_a.glb"],  # (D259: the bigger floating shop)
      260, 7, [SHALLOW, DEEP], dict(needs_path=True, on_water=True, town="sushi", icon="boat_stall", needs_water="river")),
    # homes: residents are the daily customers
    ("townhouse", "Townhouse", "HOME", (2, 3), [W + "town_machiya_a.glb"], 80, 1, [LAND], dict(needs_path=True, town="home_machiya_a", icon="home")),
    ("shop_house", "Shop-house", "HOME", (2, 3), [W + "town_machiya_b.glb"], 110, 1, [LAND], dict(needs_path=True, town="home_machiya_b", icon="home")),
    ("garden_house", "Garden house", "HOME", (2, 3), [W + "town_machiya_c.glb"], 150, 2, [LAND], dict(needs_path=True, town="home_machiya_c", icon="home")),
    ("corner_house", "Corner house", "HOME", (2, 3), [W + "town_machiya_d.glb"], 200, 3, [LAND], dict(needs_path=True, town="home_machiya_d", icon="home")),
    # services
    ("rest_pavilion", "Rest pavilion", "SERVICE", (3, 3), [W + "town_tea_pavilion.glb"], 120, 2, [LAND], dict(needs_path=True, atmosphere=5, icon="category_service")),
    ("inari_shrine", "Inari shrine", "SERVICE", (3, 3), [W + "shrine_inari.glb"], 200, 3, [LAND], dict(needs_path=True, atmosphere=6, icon="catalog_shrine_mini_a")),
    ("inn", "Ryokan inn", "SERVICE", (5, 5), [W + "town_ryokan.glb"], 600, 6, [LAND], dict(needs_path=True, town="ryokan", icon="town_ryokan")),
    ("bathhouse", "Bathhouse", "SERVICE", (4, 6), [W + "town_sento.glb"], 500, 8, [LAND], dict(needs_path=True, town="sento", icon="town_sento")),
    ("town_hall", "Town hall", "SERVICE", (7, 6), [W + "town_hall.glb"], 800, 5, [LAND], dict(needs_path=True, atmosphere=8, icon="town_hall")),
    # D216 (the owner: "more default buildings in the market: a pharmacy for the doctor, a school…")
    # D229 (the owner: "a land rent building where the player rents with the map"): the land office's notice board
    ("land_office", "Land office", "SERVICE", (3, 3), [W + "town_land_office.glb"], 0, 1, [LAND], dict(needs_path=True, atmosphere=2, icon="land", fixed=True, keeper="s12_ishida")),  # (D257: Ishida keeps it)
    ("pharmacy", "Pharmacy", "SERVICE", (4, 4), [W + "town_kusuriya.glb"], 450, 4, [LAND], dict(needs_path=True, atmosphere=5, icon="category_service", keeper="c19_midori")),
    # D258: the guard post (番所, bansho) with its fire watchtower: lost belongings are returned here
    ("bansho", "Guard post", "SERVICE", (2, 2), [W + "town_fire_tower.glb"], 0, 1, [LAND], dict(needs_path=True, atmosphere=3, icon="guard", fixed=True)),
    ("school", "Terakoya school", "SERVICE", (5, 5), [W + "town_terakoya.glb"], 550, 5, [LAND], dict(needs_path=True, atmosphere=6, icon="category_service")),
    # the story's ruins and the old road (placed by the game, never moved)
    ("ruin_gate", "Old gate", "RUIN", (3, 1), [W + "hero_market_gate.glb"], 0, 1, [LAND, SHORE], dict(walkable=True, fixed=True, icon="catalog_gate_small_a")),
    ("ruin_pier", "The broken pier", "RUIN", (1, 4), [W + "pier_straight_a.glb"], 0, 1, [SHORE, SHALLOW, DEEP], dict(on_water=True, icon="pier")),
    ("ruin_temple", "The old temple", "RUIN", (8, 8), [W + "temple_main_hall.glb"], 0, 1, [LAND], dict(atmosphere=10, icon="catalog_shrine_mini_a")),
    ("ruin_temple_gate", "The temple gate", "RUIN", (6, 3), [W + "temple_gate.glb"], 0, 1, [LAND], dict(walkable=True, atmosphere=4, icon="catalog_gate_small_a")),
    ("old_bridge", "The old bridge", "RUIN", (1, 5), [W + "hero_arched_bridge.glb"], 0, 1, [LAND, SHORE, SHALLOW, DEEP], dict(walkable=True, bridge=True, fixed=True, icon="bridge")),
    ("old_road", "The old road", "RUIN", (1, 1), [W + "tile_dirt_a.glb"], 0, 1, [LAND, SHORE], dict(walkable=True, ground=True, fixed=True, icon="road", paint=0)),
]

TWO = {"well": (2, 2), "koi_pond_a": (2, 2), "pavilion": (3, 3), "flowerbed": (1, 1), "water_torii": (2, 1)}
# D509: decorations that float (or stand) in the water: on shallow or deep water, sitting on water only
FLOATING = ("lotus", "floating_lanterns", "flower_raft", "water_torii")


def decorations():
    """The shop's decorations become 1x1 pieces (wells and ponds 2x2); its stalls are the STALL pieces above."""
    text = open("data/catalog/catalog.tres").read()
    out = []
    for m in re.finditer(r'\{"id": "([a-z0-9_]+)", "name": "([^"]+)", "kind": "decor", "model": "([^"]+)", "cost": (\d+), "atmosphere": (\d+), "piece_kind": \d+, "unlock": (\d+)\}', text):
        cid, name, model, cost, atm, unlock = m.groups()
        if cid.startswith("tile_") or cid == "pavilion":
            continue
        size = next((v for k, v in TWO.items() if k in cid), (1, 1))
        floats = any(f in cid for f in FLOATING)
        cells = [SHALLOW] if "lotus" in cid else ([SHALLOW, DEEP] if floats else ([LAND, SHORE, SHALLOW] if "stepping_stones" in cid else [LAND, SHORE]))
        out.append((f"decor_{cid}", name, "DECORATION", size, [model], int(cost), int(unlock), cells,
                    dict(atmosphere=int(atm), icon="catalog_" + cid, on_water=floats)))
    return out


# Polish-01 item 39: what each piece may sit on, and each host's surfaces (slots), from the owner's tables. The first
# match by id wins; every other piece sits on the ground.
SITS_ON = [
    ("stone_lantern_small", ["ground", "path", "rim", "fence_top"]),
    ("stone_lantern_tall", ["ground", "path", "rim"]),
    ("lantern_post", ["ground", "path", "deck", "rim"]),
    ("andon", ["ground", "path", "deck", "rim"]),
    ("toro", ["ground", "path", "rim"]),
    ("lantern_string", ["wall", "rail"]),
    ("lotus_patch", ["water"]),
    ("floating_lanterns", ["water"]),
    ("flower_raft", ["water"]),
    ("water_torii", ["water"]),
    ("wind_chime", ["ground", "path", "deck"]),
    ("nobori_banner", ["ground", "path", "deck", "wall"]),
    ("pot_plant", ["ground", "path", "deck", "counter", "fence_top"]),
    ("pot_cluster", ["ground", "path", "deck", "counter", "fence_top"]),
    ("planter_wood", ["ground", "path", "deck"]),
    ("flowerbed", ["ground"]),
    ("daruma_stand", ["ground", "path", "counter"]),
    ("maneki_signboard", ["ground", "path", "wall"]),
    ("bench", ["ground", "path", "deck", "rim"]),
    ("crate_pile", ["ground", "path", "deck"]),
    ("barrel_pile", ["ground", "path", "deck"]),
    ("handcart", ["ground", "path"]),
    ("rain_barrel", ["ground", "path"]),
    ("tsukubai", ["ground", "rim"]),
    ("stepping_stones", ["ground", "water"]),
    ("jizo", ["ground"]),
    ("shrine_mini", ["ground"]),
]
SURFACES = [
    ("koi_pond", {"water": 4, "rim": 6}),
    ("arched_bridge", {"deck": 4, "rail": 6}),
    ("old_bridge", {"deck": 4, "rail": 6}),
    ("stone_bridge", {"deck": 4, "rail": 6}),
    ("pier_platform", {"deck": 6, "rail": 6}),
    ("ruin_pier", {"deck": 4}),
    ("pier", {"deck": 4}),
    ("boardwalk", {"deck": 2}),
    ("rest_pavilion", {"deck": 4}),
    ("tea_stall", {"deck": 4, "wall": 4, "counter": 2}),
    ("fence_plaster_wall", {"wall": 2, "fence_top": 1}),
    ("fence_stone_wall", {"wall": 2, "fence_top": 1}),
    ("fence_bamboo_tall", {"wall": 2}),
]


def sits_on(pid):
    for key, s in SITS_ON:
        if key in pid:
            return s
    return ["ground"]


def surfaces(pid, cat):
    for key, s in SURFACES:
        if key in pid:
            return s
    if cat == "STALL":
        return {"wall": 4, "counter": 2}
    if cat in ("STORE", "RESTAURANT", "HOME", "SERVICE"):
        return {"wall": 4}
    return {}


def gd(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    return f'"{v}"'


# polish-02 #1: each model's visible base (m), measured by tools/data/measure_bases.gd
_BASES_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "piece_bases.json")
BASES = json.load(open(_BASES_PATH)) if os.path.exists(_BASES_PATH) else {}


def main():
    os.makedirs("data/build", exist_ok=True)
    for f in os.listdir("data/build"):
        if f.endswith(".tres") and not f.startswith("keepsake_"):  # (D509: keepsakes are tools/blender/keepsakes.py's)
            os.remove(os.path.join("data/build", f))
    cats = ["GROUND", "WATER_EDGE", "BRIDGE", "STALL", "STORE", "RESTAURANT", "BOAT", "HOME", "SERVICE", "DECORATION", "RUIN"]
    pieces = P + decorations()
    for pid, name, cat, (w, d), models, cost, unlock, cells, extra in pieces:
        lines = [f'[gd_resource type="Resource" script_class="BuildPieceData" load_steps=2 format=3]', "",
                 '[ext_resource type="Script" path="res://src/features/market_build/build_piece_data.gd" id="1_b"]', "",
                 "[resource]", 'script = ExtResource("1_b")', f'id = &"{pid}"', f'display_name = "{name}"',
                 f"category = {cats.index(cat)}", f"size = Vector2i({w}, {d})",
                 "models = PackedStringArray(" + ", ".join(f'"{m}"' for m in models) + ")", f"cost = {cost}",
                 f"unlock_level = {unlock}", "cells = PackedStringArray(" + ", ".join(f'"{c}"' for c in cells) + ")"]
        for k, v in extra.items():
            lines.append(f"{k} = " + (f'&"{v}"' if k in ("town", "keeper") else gd(v)))
        so = sits_on(pid)
        lines.append("sits_on = PackedStringArray(" + ", ".join(f'"{x}"' for x in so) + ")")
        sf = surfaces(pid, cat)
        if sf:
            lines.append("surfaces = {" + ", ".join(f'"{k}": {v}' for k, v in sf.items()) + "}")
        b = BASES.get(pid)
        if b and cat in ("STALL", "STORE", "RESTAURANT", "HOME", "SERVICE", "DECORATION"):
            bx, bz = b
            if cat == "RESTAURANT":  # (its guests sit in two little rows beside its front: room for them)
                bx = max(bx, 5.9)
            lines.append(f"base = Vector2({bx}, {bz})")
        tags = piece_tags(pid) if cat in ("DECORATION", "SERVICE", "BRIDGE", "WATER_EDGE", "RUIN") else []
        if tags:  # (attraction tags: D91)
            lines.append("tags = PackedStringArray(" + ", ".join(f'"{t}"' for t in tags) + ")")
        open(f"data/build/{pid}.tres", "w").write("\n".join(lines) + "\n")
    missing = [m for p in pieces for m in p[4] if not os.path.exists(m.replace("res://", ""))]
    print(len(pieces), "build pieces; missing models:", missing)


main()
