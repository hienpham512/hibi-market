#!/usr/bin/env python3
"""Writes data/catalog/catalog.tres: the shop's decorations and stalls (DecorCatalog), from the models that exist in
assets/models/world/ and assets/models/. Run again when new decorations or stalls are built.

  python3 tools/data/catalog_data.py
"""
import os

W, M = "assets/models/world/", "assets/models/"
KINDS = {"DECORATION": 0, "BENCH": 1, "RAILING": 2, "LANTERN": 3, "GATE": 4, "TREE": 5}
# id, name, model, cost, atmosphere, piece kind, unlock level
DECOR = [
    ("bench_wood", "Wooden bench", W + "bench_wood_a.glb", 20, 2, "BENCH", 1),
    ("bench_felt", "Red-felt bench", W + "bench_felt_a.glb", 35, 3, "BENCH", 1),
    ("lantern_post", "Street lantern", W + "town_lantern_post.glb", 25, 2, "LANTERN", 1),
    ("andon", "Standing lantern", W + "prop_andon_a.glb", 30, 2, "LANTERN", 1),
    ("toro", "Stone lantern", M + "prop_toro_a.glb", 45, 3, "LANTERN", 2),
    ("keyaki", "Keyaki tree", M + "tree_keyaki_a.glb", 40, 3, "TREE", 1),
    ("sakura", "Cherry tree", W + "tree_sakura_a.glb", 60, 4, "TREE", 1),
    ("pine", "Pine tree", W + "tree_pine_a.glb", 55, 4, "TREE", 2),
    ("willow", "Willow", M + "nature_willow_a.glb", 50, 3, "TREE", 2),
    ("bamboo", "Bamboo", W + "nature_bamboo_a.glb", 35, 3, "TREE", 1),
    ("rocks", "Mossy rocks", W + "nature_rocks_a.glb", 15, 1, "DECORATION", 1),
    ("tea_row", "Tea hedge", W + "nature_tea_row_a.glb", 25, 2, "DECORATION", 1),
    ("well", "Town well", W + "town_well_plaza.glb", 80, 5, "DECORATION", 5),
    ("pavilion", "Rest pavilion", W + "town_tea_pavilion.glb", 120, 6, "DECORATION", 6),
    ("notice_board", "Notice board", W + "town_notice_board.glb", 40, 2, "DECORATION", 2),
]
# decorations from tools/blender/decor_objects.py (added when they exist): id, name, cost, atmosphere, kind, unlock
DECOR_SET = [
    ("fence_bamboo_a", "Bamboo fence", 8, 1, "DECORATION", 1), ("fence_bamboo_tall_a", "Bamboo screen", 12, 1, "DECORATION", 1),
    ("fence_wood_a", "Wooden fence", 8, 1, "DECORATION", 1), ("fence_stone_wall_a", "Stone wall", 14, 1, "DECORATION", 2),
    ("fence_plaster_wall_a", "Plaster wall", 18, 1, "DECORATION", 2), ("hedge_box_a", "Hedge", 10, 1, "DECORATION", 1),
    ("border_stones_a", "Edging stones", 5, 1, "DECORATION", 1), ("gate_small_a", "Garden gate", 40, 3, "DECORATION", 5),
    ("flowerbed_a", "Flower bed", 20, 3, "DECORATION", 1), ("flowerbed_b", "Sunflower bed", 22, 3, "DECORATION", 1),
    ("planter_wood_a", "Flower planter", 15, 2, "DECORATION", 1), ("pot_plant_a", "Bonsai pot", 18, 2, "DECORATION", 1),
    ("pot_plant_b", "Fern pot", 12, 1, "DECORATION", 1), ("pot_cluster_a", "Flower pots", 16, 2, "DECORATION", 1),
    ("hydrangea_bush_a", "Hydrangea", 20, 2, "DECORATION", 1), ("azalea_bush_a", "Azalea", 20, 2, "DECORATION", 1),
    ("grass_tall_a", "Pampas grass", 10, 1, "DECORATION", 1), ("lotus_patch_a", "Lotus", 30, 3, "DECORATION", 4),
    # D509 (the owner: "decorations that float on the water, like floating lanterns"): on the water only
    ("floating_lanterns_a", "Floating lanterns", 45, 4, "LANTERN", 3), ("flower_raft_a", "Flower raft", 35, 3, "DECORATION", 2),
    ("water_torii_a", "Water torii", 120, 6, "DECORATION", 6),
    ("tree_maple_a", "Maple tree", 60, 4, "TREE", 2), ("tree_persimmon_a", "Persimmon tree", 55, 4, "TREE", 2),
    ("tree_ginkgo_a", "Ginkgo tree", 55, 4, "TREE", 4), ("tree_plum_a", "Plum tree", 55, 4, "TREE", 2),
    ("tree_small_round_a", "Small tree", 25, 2, "TREE", 1), ("lantern_string_a", "Lantern string", 60, 5, "LANTERN", 3),
    ("nobori_banner_a", "Red banner", 15, 2, "DECORATION", 1), ("nobori_banner_b", "Indigo banner", 15, 2, "DECORATION", 1),
    ("nobori_banner_c", "White banner", 15, 2, "DECORATION", 1), ("stone_lantern_small_a", "Small lantern", 30, 2, "LANTERN", 1),
    ("stone_lantern_tall_a", "Snow lantern", 50, 3, "LANTERN", 4), ("wind_chime_stand_a", "Wind chimes", 30, 3, "DECORATION", 3),
    ("rain_barrel_a", "Rain barrel", 10, 1, "DECORATION", 1), ("crate_pile_a", "Crates", 8, 1, "DECORATION", 1),
    ("barrel_pile_a", "Barrels", 10, 1, "DECORATION", 1), ("handcart_a", "Handcart", 25, 2, "DECORATION", 1),
    ("bench_stone_a", "Stone bench", 30, 2, "BENCH", 1), ("bench_shogi_red_a", "Tea bench", 45, 3, "BENCH", 3),
    ("koi_pond_a", "Koi pond", 120, 7, "DECORATION", 5), ("stepping_stones_a", "Stepping stones", 10, 1, "DECORATION", 1),
    ("tsukubai_a", "Stone basin", 40, 3, "DECORATION", 5), ("maneki_signboard_a", "Menu board", 12, 1, "DECORATION", 1),
    ("daruma_stand_a", "Daruma shelf", 35, 3, "DECORATION", 4), ("jizo_statue_a", "Jizo statue", 50, 4, "DECORATION", 4),
    ("shrine_mini_a", "Roadside shrine", 90, 6, "DECORATION", 6),
    ("tile_stone_a", "Stone tiles", 4, 0, "DECORATION", 1), ("tile_brick_a", "Brick tiles", 4, 0, "DECORATION", 1),
    ("tile_cobble_a", "Cobbles", 4, 0, "DECORATION", 1), ("tile_grass_a", "Grass tile", 3, 0, "DECORATION", 1),
    ("tile_wood_a", "Deck tile", 5, 0, "DECORATION", 1), ("tile_gravel_a", "Gravel", 3, 0, "DECORATION", 1),
]
# stalls: base id, name, cost, unlock level
STALLS = [
    ("stall_yakitori", "Yakitori stall", 150, 1), ("stall_takoyaki", "Takoyaki stall", 150, 1), ("stall_taiyaki", "Taiyaki stall", 160, 2),
    ("stall_oden", "Oden stall", 180, 2), ("stall_goldfish", "Goldfish scooping", 220, 3), ("stall_masks", "Mask stall", 240, 4),
    ("stall_flowers", "Flower stall", 180, 3), ("stall_sushi", "Sushi stall", 320, 5), ("stall_sake", "Sake shop", 360, 6),
    ("stall_pottery", "Pottery stall", 380, 7), ("stall_fans_kites", "Fans and kites", 300, 5), ("stall_fortune", "Fortune booth", 500, 9),
    ("town_noodle_shop", "Noodle shop", 300, 4), ("town_izakaya", "Izakaya", 420, 7), ("town_dango_shop", "Dango café", 260, 3),
    ("store_umbrella", "Umbrella shop", 240, 4), ("store_lantern", "Lantern shop", 340, 6), ("store_charm", "Charm shop", 420, 8),
    ("store_fishmonger", "Fishmonger", 200, 2), ("store_tofu", "Tofu shop", 260, 5),
]


def gd_dict(d):
    parts = []
    for k, v in d.items():
        if isinstance(v, str):
            parts.append(f'"{k}": "{v}"')
        elif isinstance(v, list):
            parts.append(f'"{k}": [' + ", ".join(f'"{x}"' for x in v) + "]")
        else:
            parts.append(f'"{k}": {v}')
    return "{" + ", ".join(parts) + "}"


def main():
    entries = []
    for cid, name, model, cost, atm, kind, unlock in DECOR:
        if os.path.exists(model):
            entries.append({"id": cid, "name": name, "kind": "decor", "model": "res://" + model, "cost": cost, "atmosphere": atm,
                            "piece_kind": KINDS[kind], "unlock": unlock})
    for mid, name, cost, atm, kind, unlock in DECOR_SET:
        model = W + mid + ".glb"
        if os.path.exists(model):
            entries.append({"id": mid, "name": name, "kind": "decor", "model": "res://" + model, "cost": cost, "atmosphere": atm,
                            "piece_kind": KINDS[kind], "unlock": unlock})
    for base, name, cost, unlock in STALLS:
        levels = ["res://" + W + f"{base}_lv{n}.glb" for n in (1, 2, 3) if os.path.exists(W + f"{base}_lv{n}.glb")]
        if levels:
            entries.append({"id": base, "name": name, "kind": "stall", "levels": levels, "cost": cost, "atmosphere": 0,
                            "piece_kind": 0, "unlock": unlock})
    os.makedirs("data/catalog", exist_ok=True)
    text = ('[gd_resource type="Resource" script_class="DecorCatalog" load_steps=2 format=3]\n\n'
            '[ext_resource type="Script" path="res://src/features/economy/decor_catalog.gd" id="1_c"]\n\n[resource]\n'
            'script = ExtResource("1_c")\nentries = Array[Dictionary]([' + ", ".join(gd_dict(e) for e in entries) + "])\n")
    open("data/catalog/catalog.tres", "w").write(text)
    print(len(entries), "catalogue entries")


main()
