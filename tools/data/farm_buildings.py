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
    ("feed_mill", "Feed mill", "Grinds grain and beans into feed for every animal.", 300, 3,
     ["ws_feed_mill_lv1", "ws_feed_mill_lv2", "ws_feed_mill_lv3"], "cow_feed"),
    ("smokehouse", "Smokehouse", "Smokes fish and eggs slowly over cherry wood.", 800, 9,
     ["ws_smokehouse_lv1", "ws_smokehouse_lv2", "ws_smokehouse_lv3"], "smoked_ayu"),
    # polish-03 #20 (the owner: "more farm factories: jam, candles, honey press, pickles, soap, dye, loom, charcoal kiln")
    ("jam_kitchen", "Jam kitchen", "Cooks berries and citrus into jam and marmalade.", 500, 4, ["ws_jam_kitchen"], "jam"),
    ("honey_press", "Honey press", "Presses honeycomb into honey and beeswax.", 450, 4, ["ws_honey_press"], "honey"),
    ("candle_workshop", "Candle workshop", "Dips beeswax candles.", 550, 5, ["ws_candle_workshop"], "candle"),
    ("pickle_house", "Pickle house", "Pickles daikon and cucumbers in rice bran (tsukemono).", 400, 3, ["ws_pickle_house"], "tsukemono"),
    ("soap_workshop", "Soap workshop", "Makes soap from goat milk and honey.", 650, 6, ["ws_soap_workshop"], "soap"),
    ("dye_house", "Dye house", "Steeps hydrangeas into a deep blue dye.", 600, 6, ["ws_dye_house"], "dye"),
    ("loom", "Loom house", "Weaves wool into cloth, and dyes it.", 700, 6, ["ws_loom"], "cloth"),
    ("charcoal_kiln", "Charcoal kiln", "Burns wood slowly into charcoal.", 500, 5, ["ws_charcoal_kiln"], "charcoal"),
    # polish-03 #21 (the owner: "a craft table where the player crafts tools, decorations and small useful items")
    ("craft_table", "Craft table", "Crafts tools, planks, rope, nails and small decorations from materials.", 250, 2,
     ["ws_craft_table"], "saw"),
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
    # polish-03 #19 (the owner: "more animal pens: duck, bees (hives), goat, sheep, rabbit"): each eats a feed from the mill
    # (the bees, chrysanthemums from the farm)
    ("duck_house", "Duck house", "Ducks paddle in their pond and lay eggs after their feed.", 300, 3, "pen_duck_house", "duck_egg",
     "duck_feed", "duck_egg", 300, [3, 5, 7], [(800, 5), (1800, 8)], 180, 2, "", "A duck", "Bigger duck pond"),
    ("bee_hives", "Bee hives", "Bees fed chrysanthemums fill their combs with honey.", 400, 4, "pen_bee_hives", "honeycomb",
     "kiku", "honeycomb", 420, [2, 4, 6], [(1000, 6), (2200, 9)], 220, 3, "", "A hive", "More hives"),
    ("goat_shed", "Goat shed", "Goats give milk after their feed.", 520, 5, "pen_goat_shed", "goat_milk",
     "goat_feed", "goat_milk", 480, [2, 4, 6], [(1200, 7), (2600, 9)], 300, 3, "", "A goat", "Bigger goat shed"),
    ("sheep_fold", "Sheep fold", "Sheep grow wool to shear after their feed.", 600, 6, "pen_sheep_fold", "wool",
     "sheep_feed", "wool", 540, [2, 4, 6], [(1300, 7), (2800, 10)], 320, 3, "", "A sheep", "Bigger fold"),
    ("rabbit_hutch", "Rabbit hutch", "Angora rabbits give soft wool after their feed.", 380, 4, "pen_rabbit_hutch", "angora",
     "rabbit_feed", "angora", 400, [3, 5, 7], [(900, 6), (2000, 8)], 200, 3, "", "A rabbit", "Bigger hutch"),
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
            f"unlock_level = {lvl}", "models = " + strs([W + m + ".glb" for m in (models if len(models) > 1 else [models[0], models[0] + "_lv2", models[0] + "_lv3"])])  # (D568: every level its look), f'icon = "fac_{bid}"']))  # (polish-04 #21: its own picture)
    for (bid, name, desc, cost, lvl, model, icon, feed, product, secs, caps, expand, price, xp, animal, one, bigger) in PENS:
        open(os.path.join(out, bid + ".tres"), "w").write(tres([
            f'id = &"{bid}"', f'display_name = "{name}"', f'description = "{desc}"', 'kind = "pen"', f"cost = {cost}",
            f"unlock_level = {lvl}", "models = " + strs([W + model + ".glb", W + model + "_lv2.glb", W + model + "_lv3.glb"])  # (D568), f'icon = "fac_{bid}"', f'feed = &"{feed}"',
            f'product = &"{product}"', f"seconds = {max(120, int(round(secs * 0.5)))}",  # (D1175: halved) "caps = Array[int]([" + ", ".join(str(c) for c in caps) + "])",
            "expand = Array[Vector2i]([" + ", ".join(f"Vector2i({a}, {b})" for a, b in expand) + "])",
            f"animal_price = {price}", f"xp = {xp}", f'animal_model = "{animal}"', f'animal_name = "{one}"', f'bigger_name = "{bigger}"']))
    print(len(WORKSHOPS) + len(PENS), "farm buildings")


if __name__ == "__main__":
    main()
