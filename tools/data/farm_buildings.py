#!/usr/bin/env python3
"""Writes data/farm_buildings/<id>.tres (FarmBuildingData, polish-03 #14, #19–20): the farm's workshops and animal pens,
bought in Tama's store (Factories, Animal pens) and placed with build mode. MarketRules.FARM_BUILD / ANIMALS read
them. Balance here.

  python3 tools/data/farm_buildings.py
"""
import os

W = "res://assets/models/world/"
# workshops: id, name, description, cost, level, models (by level), icon
WORKSHOPS = [
    ("feed_mill", "Feed mill", "Grinds grain and beans into feed for every animal.", 300, 4,
     ["ws_feed_mill_lv1", "ws_feed_mill_lv2", "ws_feed_mill_lv3"], "cow_feed"),
    ("smokehouse", "Smokehouse", "Smokes fish and eggs slowly over cherry wood.", 800, 9,
     ["ws_smokehouse_lv1", "ws_smokehouse_lv2", "ws_smokehouse_lv3"], "smoked_ayu"),
]
# pens: id, name, description, cost, level, model, icon, feed, product, seconds, caps, expand, price, xp, animal model,
# one animal's name, the bigger pen's name
PENS = [
    ("chicken_coop", "Chicken coop", "Hens lay eggs after a meal of rice.", 180, 2, "farm_chicken_coop", "egg",
     "rice", "egg", 240, [3, 6, 9], [(600, 5), (1500, 8)], 150, 2, "", "A chicken", "Bigger coop"),
    ("cow_barn", "Cow barn", "Cows give milk after their feed.", 450, 4, "farm_cow_barn", "milk",
     "cow_feed", "milk", 480, [2, 4, 6], [(1200, 6), (2800, 9)], 450, 4, "", "A cow", "Bigger barn"),
    ("fish_pond", "Fish pond", "Fish fed soybeans grow into ayu, carp or clams.", 250, 4, "farm_fish_pond", "ayu",
     "soybeans", "ayu", 600, [3, 5, 7], [(900, 6), (2000, 9)], 200, 3, "", "A fish", "Bigger pond"),
]


def tres(fields):
    lines = ['[gd_resource type="Resource" script_class="FarmBuildingData" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://src/features/farm/farm_building_data.gd" id="1_b"]', "",
             "[resource]", 'script = ExtResource("1_b")']
    lines += fields
    return "\n".join(lines) + "\n"


def strs(xs):
    return "Array[String]([" + ", ".join(f'"{x}"' for x in xs) + "])"


def main():
    out = "data/farm_buildings"
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".tres"):
            os.remove(os.path.join(out, f))
    for bid, name, desc, cost, lvl, models, icon in WORKSHOPS:
        open(os.path.join(out, bid + ".tres"), "w").write(tres([
            f'id = &"{bid}"', f'display_name = "{name}"', f'description = "{desc}"', 'kind = "workshop"', f"cost = {cost}",
            f"unlock_level = {lvl}", "models = " + strs([W + m + ".glb" for m in models]), f'icon = "{icon}"']))
    for (bid, name, desc, cost, lvl, model, icon, feed, product, secs, caps, expand, price, xp, animal, one, bigger) in PENS:
        open(os.path.join(out, bid + ".tres"), "w").write(tres([
            f'id = &"{bid}"', f'display_name = "{name}"', f'description = "{desc}"', 'kind = "pen"', f"cost = {cost}",
            f"unlock_level = {lvl}", "models = " + strs([W + model + ".glb"]), f'icon = "{icon}"', f'feed = &"{feed}"',
            f'product = &"{product}"', f"seconds = {secs}", "caps = Array[int]([" + ", ".join(str(c) for c in caps) + "])",
            "expand = Array[Vector2i]([" + ", ".join(f"Vector2i({a}, {b})" for a, b in expand) + "])",
            f"animal_price = {price}", f"xp = {xp}", f'animal_model = "{animal}"', f'animal_name = "{one}"', f'bigger_name = "{bigger}"']))
    print(len(WORKSHOPS) + len(PENS), "farm buildings")


if __name__ == "__main__":
    main()
