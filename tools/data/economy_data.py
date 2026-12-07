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
    ("daikon", "Daikon", 6, (0.95, 0.95, 0.90), 60, 2, 3, False, 1, 1, "vegetable"),
    ("cabbage", "Cabbage", 7, (0.62, 0.80, 0.44), 80, 2, 3, False, 1, 1, "vegetable"),
    ("soybeans", "Soybeans", 9, (0.86, 0.78, 0.50), 120, 3, 3, False, 2, 2, "vegetable"),
    ("tea_leaves", "Tea leaves", 15, (0.42, 0.62, 0.32), 180, 5, 3, False, 2, 2, "vegetable"),
    ("azuki", "Azuki beans", 18, (0.62, 0.24, 0.24), 240, 6, 3, False, 3, 3, "vegetable"),
]
PRODUCTS = [
    ("mochi", "Mochi", 15, (0.98, 0.95, 0.90), 1, "sweets"),
    ("dango", "Dango", 30, (0.95, 0.75, 0.80), 3, "sweets"),
    ("green_tea", "Green tea", 38, (0.55, 0.72, 0.42), 2, "tea"),
    ("matcha", "Matcha", 80, (0.42, 0.66, 0.30), 4, "tea"),
    ("tofu", "Tofu", 35, (0.98, 0.97, 0.92), 2, "vegetable"),
]
# id, workshop, inputs, output, seconds, unlock
RECIPES = [
    ("mochi", "sweets_kitchen", {"rice": 3}, "mochi", 60, 1),
    ("dango", "sweets_kitchen", {"rice": 2, "azuki": 1}, "dango", 120, 3),
    ("green_tea", "tea_roaster", {"tea_leaves": 2}, "green_tea", 90, 2),
    ("matcha", "tea_roaster", {"tea_leaves": 4}, "matcha", 240, 4),
    ("tofu", "tofu_press", {"soybeans": 3}, "tofu", 150, 2),
]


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
    for rid, ws, inputs, out, secs, unlock in RECIPES:
        ins = "{" + ", ".join(f'"{k}": {v}' for k, v in inputs.items()) + "}"
        write(f"data/recipes/{rid}.tres", "res://src/features/economy/recipe_data.gd", "RecipeData",
              {"id": f'&"{rid}"', "workshop": f'&"{ws}"', "inputs": ins, "output": f'&"{out}"', "seconds": secs, "unlock_level": unlock})
    print(len(CROPS) + len(PRODUCTS), "items,", len(RECIPES), "recipes")


main()
