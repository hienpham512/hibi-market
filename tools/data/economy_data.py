#!/usr/bin/env python3
"""Writes the economy's data (docs/economy.md; times shortened for the first playable): data/items/<id>.tres (crops and
products) and data/recipes/<id>.tres. Run again after editing the tables (balance edits can also be made in the
.tres files, which this script then overwrites).

  python3 tools/data/economy_data.py
"""
import os

# id, name, kind, price, colour, grow s, seed, harvest, paddy, unlock, xp, store
CROPS = [
    ("rice", "Rice", 3, (0.95, 0.92, 0.80), 40, 1, 3, True, 1, 1, "vegetable"),
    ("daikon", "Daikon", 6, (0.95, 0.95, 0.90), 60, 2, 3, False, 1, 2, "vegetable"),
    ("cabbage", "Cabbage", 7, (0.62, 0.80, 0.44), 80, 2, 3, False, 1, 2, "vegetable"),
    ("soybeans", "Soybeans", 10, (0.86, 0.78, 0.50), 120, 3, 3, False, 2, 4, "vegetable"),
    ("tea_leaves", "Tea leaves", 15, (0.42, 0.62, 0.32), 180, 5, 3, False, 2, 6, "vegetable"),
    ("azuki", "Azuki beans", 22, (0.62, 0.24, 0.24), 240, 6, 3, False, 3, 8, "vegetable"),
    ("wheat", "Wheat", 20, (0.92, 0.80, 0.48), 200, 4, 3, False, 4, 7, "vegetable"),
    ("sweet_potato", "Sweet potato", 30, (0.72, 0.36, 0.48), 270, 5, 3, False, 5, 10, "vegetable"),
    ("sesame", "Sesame", 36, (0.95, 0.90, 0.78), 300, 6, 3, False, 6, 12, "vegetable"),
    ("kabocha", "Kabocha", 46, (0.92, 0.50, 0.17), 360, 8, 3, False, 7, 15, "vegetable"),
    ("strawberry", "Strawberries", 58, (0.90, 0.28, 0.30), 420, 10, 3, False, 8, 19, "vegetable"),
]
PRODUCTS = [
    ("mochi", "Mochi", 15, (0.98, 0.95, 0.90), 1, "sweets"),
    ("dango", "Dango", 45, (0.95, 0.75, 0.80), 3, "sweets"),
    ("green_tea", "Green tea", 38, (0.55, 0.72, 0.42), 2, "tea"),
    ("matcha", "Matcha", 80, (0.42, 0.66, 0.30), 4, "tea"),
    ("tofu", "Tofu", 45, (0.98, 0.97, 0.92), 2, "tofu"),
    ("senbei", "Senbei", 42, (0.80, 0.58, 0.32), 3, "sweets"),
    ("hojicha", "Hōjicha", 58, (0.55, 0.36, 0.22), 3, "tea"),
    ("imo_yokan", "Imo yōkan", 115, (0.92, 0.70, 0.30), 4, "sweets"),
    ("aburaage", "Aburaage", 100, (0.88, 0.66, 0.34), 4, "tofu"),
    ("taiyaki", "Taiyaki", 95, (0.82, 0.56, 0.28), 5, "sweets"),
    ("sesame_tea", "Sesame barley tea", 150, (0.70, 0.55, 0.38), 5, "tea"),
    ("ichigo_daifuku", "Ichigo daifuku", 210, (0.98, 0.86, 0.88), 6, "sweets"),
    ("egg", "Eggs", 12, (0.98, 0.92, 0.80), 1, "vegetable"),
    ("milk", "Milk", 20, (0.98, 0.98, 0.96), 2, "vegetable"),
    ("purin", "Purin", 80, (0.96, 0.82, 0.42), 4, "sweets"),
    ("matcha_latte", "Matcha latte", 85, (0.66, 0.80, 0.52), 4, "tea"),
    ("castella", "Castella", 115, (0.96, 0.78, 0.36), 5, "sweets"),
    ("onigiri", "Nori onigiri", 40, (0.96, 0.95, 0.90), 5, "sweets"),     # dishes from the catch (D94)
    ("clam_soup", "Clam miso soup", 70, (0.78, 0.62, 0.40), 7, "tofu"),
    ("tamagoyaki", "Tamagoyaki", 55, (0.98, 0.84, 0.40), 3, "sweets"),      # the charcoal grill's (D98)
    ("yaki_onigiri", "Yaki onigiri", 42, (0.86, 0.66, 0.40), 3, "sweets"),
    ("grilled_ayu", "Grilled ayu", 50, (0.72, 0.62, 0.50), 4, "fish"),
    ("carp_kabayaki", "Carp kabayaki", 72, (0.62, 0.38, 0.22), 5, "fish"),
    ("tai_shioyaki", "Salt-grilled sea bream", 88, (0.94, 0.62, 0.52), 6, "fish"),
    ("inari", "Inari sushi", 95, (0.86, 0.62, 0.32), 5, "fish"),           # the sushi bench's (D99)
    ("ayu_zushi", "Ayu sushi", 80, (0.70, 0.74, 0.72), 5, "fish"),
    ("tai_nigiri", "Sea bream nigiri", 110, (0.96, 0.66, 0.58), 7, "fish"),
    ("norimaki", "Norimaki", 70, (0.20, 0.30, 0.22), 6, "fish"),
    ("udon", "Udon", 80, (0.97, 0.93, 0.82), 5, "tofu"),                    # the noodle stall's (D101)
    ("tsukimi_udon", "Tsukimi udon", 110, (0.98, 0.86, 0.50), 6, "tofu"),
    ("kitsune_udon", "Kitsune udon", 190, (0.88, 0.66, 0.34), 8, "tofu"),
    ("houtou", "Kabocha hōtō", 150, (0.86, 0.62, 0.30), 8, "tofu"),
    ("iburigakko", "Iburigakko", 45, (0.70, 0.50, 0.28), 5, "fish"),        # the smokehouse's (D101)
    ("kunsei_tamago", "Smoked eggs", 60, (0.72, 0.50, 0.30), 5, "fish"),
    ("smoked_ayu", "Smoked ayu", 65, (0.62, 0.42, 0.24), 6, "fish"),
    ("smoked_carp", "Smoked carp", 85, (0.70, 0.40, 0.22), 8, "fish"),
]
# The orchard's fruit (kind 2, D89): id, name, price, colour, unlock, xp, store
FRUITS = [
    ("ume", "Ume plums", 10, (0.74, 0.84, 0.36), 2, 3, "vegetable"),
    ("persimmon", "Persimmons", 16, (0.98, 0.55, 0.20), 3, 4, "vegetable"),
    ("mikan", "Mikan", 14, (1.0, 0.64, 0.18), 4, 4, "vegetable"),
    ("yusura", "Yusura cherries", 12, (0.90, 0.16, 0.18), 3, 3, "vegetable"),   # (D137: Hibi Town's berry bushes)
    ("kuwa", "Mulberries", 15, (0.34, 0.12, 0.26), 5, 4, "vegetable"),
]
# The gathering edge's materials (kind 3): id, name, price, colour
MATERIALS = [
    ("wood", "Wood", 4, (0.52, 0.36, 0.24)),
    ("bamboo", "Bamboo", 4, (0.62, 0.74, 0.40)),
    ("stone", "Stone", 4, (0.72, 0.70, 0.66)),
    ("cow_feed", "Cow feed", 6, (0.80, 0.70, 0.42)),   # (the feed mill's: D97)
    # D223 (Hay Day-style): building materials and tools, dropped by harvests, workshops and customers (Materials)
    ("plank", "Plank", 12, (0.74, 0.54, 0.32)),
    ("nail", "Nails", 12, (0.44, 0.44, 0.46)),
    ("rope", "Rope", 12, (0.88, 0.76, 0.46)),
    ("land_deed", "Land deed", 30, (0.96, 0.92, 0.82)),
    ("axe", "Axe", 20, (0.62, 0.64, 0.68)),
    ("saw", "Saw", 20, (0.74, 0.76, 0.80)),
    ("pickaxe", "Pickaxe", 20, (0.50, 0.50, 0.54)),
]
# The waters' catch (kind 4, D92): id, name, price, colour, unlock, xp, water
CATCH = [
    ("ayu", "Ayu", 14, (0.62, 0.72, 0.70), 4, 4, "river"),
    ("shijimi", "Shijimi clams", 18, (0.36, 0.30, 0.26), 8, 5, "lake"),
    ("carp", "Carp", 24, (0.86, 0.56, 0.30), 8, 6, "lake"),
    ("nori", "Nori", 20, (0.20, 0.30, 0.22), 12, 6, "sea"),
    ("tai", "Sea bream", 42, (0.94, 0.48, 0.44), 12, 9, "sea"),
]
# Orchard trees: id, name, fruit, sapling cost, unlock, first fruit s, regrow s, fruit each time, model
TREES = [
    # (D137, Hibi Town's fruit trees and bushes: a tree's first fruit 30 min after planting, then every 15; a bush's 20,
    # then every 10; a little more fruit a picking)
    ("ume", "Ume tree", "ume", 60, 2, 1800, 900, 4, "res://assets/models/world/tree_plum_a.glb"),
    ("persimmon", "Persimmon tree", "persimmon", 90, 3, 1800, 900, 4, "res://assets/models/world/tree_persimmon_a.glb"),
    ("mikan", "Mikan tree", "mikan", 110, 4, 1800, 900, 5, "res://assets/models/world/tree_mikan_a.glb"),
    ("yusura", "Yusura bush", "yusura", 50, 3, 1200, 600, 4, "res://assets/models/world/bush_yusura_a.glb"),
    ("kuwa", "Mulberry bush", "kuwa", 70, 5, 1200, 600, 4, "res://assets/models/world/bush_kuwa_a.glb"),
]
# id, workshop, inputs, output, seconds, unlock
RECIPES = [
    ("mochi", "sweets_kitchen", {"rice": 3}, "mochi", 60, 1),
    ("dango", "sweets_kitchen", {"rice": 2, "azuki": 1}, "dango", 120, 3),
    ("green_tea", "tea_roaster", {"tea_leaves": 2}, "green_tea", 90, 2),
    ("matcha", "tea_roaster", {"tea_leaves": 4}, "matcha", 240, 4),
    ("tofu", "tofu_press", {"soybeans": 3}, "tofu", 150, 2),
    ("senbei", "sweets_kitchen", {"rice": 3, "soybeans": 1}, "senbei", 150, 4),
    ("hojicha", "tea_roaster", {"tea_leaves": 3}, "hojicha", 180, 5),
    ("imo_yokan", "sweets_kitchen", {"sweet_potato": 2, "azuki": 1}, "imo_yokan", 210, 5),
    ("aburaage", "tofu_press", {"soybeans": 3, "sesame": 1}, "aburaage", 200, 6),
    ("taiyaki", "sweets_kitchen", {"wheat": 2, "azuki": 1}, "taiyaki", 240, 7),
    ("sesame_tea", "tea_roaster", {"sesame": 2, "wheat": 2}, "sesame_tea", 270, 8),
    ("ichigo_daifuku", "sweets_kitchen", {"strawberry": 2, "rice": 2, "azuki": 1}, "ichigo_daifuku", 300, 9),
    ("cow_feed", "feed_mill", {"cabbage": 2, "daikon": 1}, "cow_feed", 120, 4),
    ("tamagoyaki", "grill", {"egg": 3}, "tamagoyaki", 150, 3),
    ("yaki_onigiri", "grill", {"rice": 2, "soybeans": 1}, "yaki_onigiri", 120, 4),
    ("grilled_ayu", "grill", {"ayu": 2}, "grilled_ayu", 180, 4),
    ("carp_kabayaki", "grill", {"carp": 1, "soybeans": 1}, "carp_kabayaki", 240, 8),
    ("tai_shioyaki", "grill", {"tai": 1}, "tai_shioyaki", 240, 12),
    ("inari", "sushi_bench", {"aburaage": 1, "rice": 2}, "inari", 180, 6),
    ("ayu_zushi", "sushi_bench", {"ayu": 2, "rice": 2}, "ayu_zushi", 210, 6),
    ("tai_nigiri", "sushi_bench", {"tai": 1, "rice": 2}, "tai_nigiri", 240, 12),
    ("norimaki", "sushi_bench", {"nori": 1, "rice": 2, "daikon": 1}, "norimaki", 200, 12),
    ("udon", "noodle_stall", {"wheat": 3}, "udon", 180, 7),
    ("tsukimi_udon", "noodle_stall", {"wheat": 2, "egg": 2}, "tsukimi_udon", 200, 7),
    ("kitsune_udon", "noodle_stall", {"wheat": 2, "aburaage": 1}, "kitsune_udon", 240, 8),
    ("houtou", "noodle_stall", {"wheat": 2, "kabocha": 1, "daikon": 1}, "houtou", 260, 8),
    ("iburigakko", "smokehouse", {"daikon": 4}, "iburigakko", 240, 9),
    ("kunsei_tamago", "smokehouse", {"egg": 3}, "kunsei_tamago", 240, 9),
    ("smoked_ayu", "smokehouse", {"ayu": 3}, "smoked_ayu", 300, 9),
    ("smoked_carp", "smokehouse", {"carp": 2}, "smoked_carp", 300, 9),   # (the animals lay and give by themselves: D97)
    ("purin", "sweets_kitchen", {"milk": 1, "egg": 2}, "purin", 180, 4),
    ("matcha_latte", "tea_roaster", {"tea_leaves": 2, "milk": 1}, "matcha_latte", 200, 4),
    ("castella", "sweets_kitchen", {"egg": 2, "wheat": 2}, "castella", 240, 5),
    ("onigiri", "sweets_kitchen", {"rice": 2, "nori": 1}, "onigiri", 120, 12),
    ("clam_soup", "tofu_press", {"shijimi": 2, "soybeans": 1}, "clam_soup", 180, 8),
]


OUT_COUNT = {"cow_feed": 3}  # (the mill grinds a few at a time)


def write(path, script, cls, fields):
    lines = [f'[gd_resource type="Resource" script_class="{cls}" load_steps=2 format=3]', "",
             f'[ext_resource type="Script" path="{script}" id="1_s"]', "", "[resource]", 'script = ExtResource("1_s")']
    lines += [f"{k} = {v}" for k, v in fields.items()]
    open(path, "w").write("\n".join(lines) + "\n")


def main():
    os.makedirs("data/items", exist_ok=True)
    os.makedirs("data/recipes", exist_ok=True)
    col = lambda c: f"Color({c[0]}, {c[1]}, {c[2]}, 1)"
    for cid, name, price, c, grow, seed, harvest, paddy, unlock, xp, store in CROPS:
        write(f"data/items/{cid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{cid}"', "display_name": f'"{name}"', "kind": 0, "price": price, "colour": col(c), "grow_seconds": grow,
               "seed_cost": seed, "harvest": harvest, "paddy": "true" if paddy else "false", "unlock_level": unlock, "xp": xp,
               "store": f'&"{store}"'})
    for pid, name, price, c, xp, store in PRODUCTS:
        write(f"data/items/{pid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{pid}"', "display_name": f'"{name}"', "kind": 1, "price": price, "colour": col(c), "xp": xp,
               "store": f'&"{store}"'})
    for fid, name, price, c, unlock, xp, store in FRUITS:
        write(f"data/items/{fid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{fid}"', "display_name": f'"{name}"', "kind": 2, "price": price, "colour": col(c), "unlock_level": unlock,
               "xp": xp, "store": f'&"{store}"'})
    for mid, name, price, c in MATERIALS:
        write(f"data/items/{mid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{mid}"', "display_name": f'"{name}"', "kind": 3, "price": price, "colour": col(c), "xp": 1, "store": '&""'})
    for cid, name, price, c, unlock, xp, water in CATCH:
        write(f"data/items/{cid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{cid}"', "display_name": f'"{name}"', "kind": 4, "price": price, "colour": col(c), "unlock_level": unlock,
               "xp": xp, "store": '&"fish"', "water": f'&"{water}"'})
    os.makedirs("data/orchard", exist_ok=True)
    for tid, name, fruit, cost, unlock, first, regrow, n, model in TREES:
        write(f"data/orchard/{tid}.tres", "res://src/features/orchard/tree_data.gd", "TreeData",
              {"id": f'&"{tid}"', "display_name": f'"{name}"', "fruit": f'&"{fruit}"', "sapling_cost": cost, "unlock_level": unlock,
               "first_seconds": first, "regrow_seconds": regrow, "fruit_count": n, "model": f'"{model}"'})
    for rid, ws, inputs, out, secs, unlock in RECIPES:
        ins = "{" + ", ".join(f'"{k}": {v}' for k, v in inputs.items()) + "}"
        write(f"data/recipes/{rid}.tres", "res://src/features/economy/recipe_data.gd", "RecipeData",
              {"id": f'&"{rid}"', "workshop": f'&"{ws}"', "inputs": ins, "output": f'&"{out}"', "seconds": secs, "unlock_level": unlock,
               "output_count": OUT_COUNT.get(rid, 1)})
    print(len(CROPS) + len(PRODUCTS), "items,", len(RECIPES), "recipes")


main()
