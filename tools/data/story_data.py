#!/usr/bin/env python3
"""Writes the story (docs/game-flow.md section 1, the Lantern Market): data/story/chapter_<n>.tres (StoryChapter) and
each chapter's goals, data/goals/<id>.tres (GoalData; replaces the old goal list). Run again after editing.

  python3 tools/data/story_data.py

Goal kinds are what GameState.happened records (plant, harvest, make_<item>, stock, sell, sell_night, build_<type or
farm building id>, build_home, build_shop, build_attraction, resident, place_decor, place_lantern, order, upgrade, meet)
or, with state=True, a value of the game (level, residents, atmosphere).
"""
import os

# (title, intro lines, goals [(id, text, kind, target, coins, fox, xp, state)], outro lines)
CHAPTERS = [
    ("Grandmother's farm", [
        "x01_kuroda|So you came. Your grandmother's farm has been waiting for you.",
        "x01_kuroda|The town below has gone quiet since the lantern festival stopped. Shops closed, people moved away.",
        "x01_kuroda|Start here. Grow something. A town lives on what its fields give.",
        "f01_hiro|I'm Hiro! I help in the fields. Click a field to plant, and come back when it's ready.",
    ], [
        # polish-03 #35 (the owner: "the chapters are the tutorial: fewer, quicker steps early on"): two plots, then
        # mochi; while the first chapter lasts, crops and jobs take seconds (GameState.quick)
        # polish-04 #17 (the owner: "plots start untilled; add chapter tasks for till a plot and plant rice")
        ("c1_till", "Till a plot with the hoe", "till", 1, 10, 0, 3, False),
        ("c1_plant", "Plant 2 crops at the farm", "plant", 2, 20, 0, 5, False),
        ("c1_rice", "Plant rice in a paddy", "plant_rice", 1, 20, 0, 5, False),
        ("c1_harvest", "Harvest 2 fields", "harvest", 2, 20, 0, 5, False),
        ("c1_mochi", "Make mochi at the sweets kitchen", "make_mochi", 1, 40, 0, 10, False),
    ], ["f05_tama|The kitchen smells of mochi again! Take it to the market: Okane-san is waiting."]),
    ("The first stall", [
        "s01_okane|Oh! You're the new farmer? I've kept my vegetable store open all these years.",
        "s01_okane|Bring your goods and I'll sell them to whoever still comes. My shelves fill from your storehouse.",
        "s01_okane|And that empty lot beside me, where the sweets store was... someone should build it again.",
    ], [
        # polish-03 #36 (the owner: "'Put 5 goods in a stall' comes before 'Sell 5 goods'"): place, stock, sell, build
        ("c2_stall", "Place your vegetable stall at the market (Build)", "build_vegetable_store", 1, 30, 0, 8, False),
        ("c2_stock", "Put 5 goods in a stall", "stock", 5, 30, 0, 8, False),
        ("c2_sell", "Sell 5 goods to customers", "sell", 5, 40, 0, 10, False),
        ("c2_sweets", "Build your first sweets store", "build_sweets_store", 1, 60, 0, 15, False),
    ], ["s02_momo|A sweets store again! I'm Momo. I'll keep its shelves full of your treats."]),
    ("Neighbours", [
        "x01_kuroda|Shops need customers, and customers need homes.",
        "x01_kuroda|Build houses wherever you like. People will come back to live by the lake.",
    ], [
        ("c3_home", "Build your first home", "build_home", 1, 50, 0, 12, False),
        ("c3_residents", "Welcome your first 2 residents", "resident", 2, 60, 0, 15, False),
        ("c3_decor", "Place 3 decorations", "place_decor", 3, 40, 0, 10, False),
        ("c3_talk", "Talk to 3 customers", "talk", 3, 30, 0, 10, False),  # (D1293; data/goals/c3_talk.tres, order 11)
    ], ["x01_kuroda|Listen: children laughing on the river street. It has been a long time."]),
    ("The tea house", [
        "s03_shizu|I am Shizu. My family served tea by this lake for generations.",
        "s03_shizu|Grow tea leaves and roast them at the farm, and I will open the tea house again.",
    ], [
        ("c4_tea_house", "Build your first tea house", "build_tea_store", 1, 80, 2, 15, False),
        # D624 (the owner: "add planting tea leaves too, so the player harvests them and makes tea")
        ("c4_plant_tea", "Plant tea leaves on 2 plots", "plant_tea_leaves", 2, 40, 0, 10, False),
        ("c4_rush_tea", "Rush the growing tea", "rush_field", 1, 30, 0, 8, False),  # (D625: the owner: "use rush too")
        ("c4_harvest_tea", "Harvest 6 tea leaves", "grow_tea_leaves", 6, 50, 0, 10, False),
        ("c4_green_tea", "Make green tea", "make_green_tea", 2, 60, 0, 12, False),
        ("c4_rush_make", "Rush the green tea being made", "rush_make", 1, 30, 0, 8, False),
        ("c4_sell", "Sell 15 goods", "sell", 15, 100, 3, 20, False),
    ], ["s03_shizu|Grandpa Genzo came this morning for his cup. He says it tastes like the old days."]),
    ("Lanterns at dusk", [
        "x01_kuroda|In the old days, when the lanterns were lit, the spirits came to market at night.",
        "x01_kuroda|Light the town with lanterns, and stay open after dusk.",
        "x06_ferryman|...",
    ], [
        ("c5_lanterns", "Place 3 lanterns", "place_lantern", 3, 60, 3, 12, False),
        ("c5_night", "Sell 3 goods to spirits at night", "sell_night", 3, 0, 10, 15, False),
    ], ["x06_ferryman|(The lantern ferryman bows without a word. The spirits have come home.)"]),
    ("The merchant boat", [
        "x03_kinzo|Kinzo, trader of the seven ports! Word is this market is waking up.",
        "x03_kinzo|Fill my orders and I'll pay well. And raise some chickens: eggs sell in every port.",
    ], [
        ("c6_orders", "Fill 2 merchant boat orders", "order", 2, 120, 5, 20, False),
        ("c6_coop", "Build your first chicken coop", "build_chicken_coop", 1, 100, 3, 20, False),
        ("c6_level", "Reach town level 4", "level", 4, 200, 8, 0, True),
        # D1296 (hand-made in data/goals, order 29): ("c6_helper", "Hire a farm helper by day", "helpers_day", 1, 60, 0, 15)
        # and ("c6_seller", "Hire a seller", "sellers", 1, 60, 0, 15)
    ], ["x03_kinzo|Fine goods, fine people. I'll be back every week!"]),
    ("The temple bell", [
        "c13_akane|I'm Akane, from the hill shrine. The town feels alive again.",
        "c13_akane|Bring life to every corner: stalls, games, music. The spirits love a lively street.",
    ], [
        ("c7_attractions", "Build 3 attractions in all", "build_attraction", 3, 200, 8, 25, False),
        ("c7_residents", "Have 8 residents", "residents", 8, 200, 8, 25, True),
        # D583 (the owner): one stall raised all the way, not five upgrades of anything; the atmosphere goals removed
        ("c7_upgrade", "Upgrade the vegetable stall to level 2", "stall_level", 2, 200, 8, 25, True),  # (D644: level 2 is enough)
        ("c7_trees", "Plant 3 trees at the farm", "plant_tree", 3, 150, 5, 20, False),  # (D606)
    ], ["c13_akane|Did you hear? The temple bell rang by itself last night. The spirits are pleased."]),
    # D606 (the owner: "from chapter 7 to 8 is too short for level 5 to 8: more chapters: animal pens, more plots, day
    # and night farm helpers, trees, harvests, a restaurant, more land, a bridge, a fisherman"): chapters 8 to 11, then
    # the festival (12). Ids "ch<n>_…" (the festival keeps its c8_ ids, so a save that claimed them keeps them).
    ("The farm grows", [
        "f05_tama|Tama from the farm store! The market eats everything your fields give. Time to grow the farm.",
        "f05_tama|Animals give every day, and more plots mean more crops. Hands to help would not hurt either.",
        "f01_hiro|I can't till all of it alone! Hire a few of us for the day.",
    ], [
        ("ch8_pens", "Have 2 animal pens", "pens", 2, 250, 8, 30, True),
        ("ch8_plots", "Buy 2 more field plots", "farm_plots", 2, 200, 6, 25, True),
        ("ch8_helpers", "Hire 2 farm helpers for the day", "helpers_day", 2, 200, 6, 25, True),
        ("ch8_harvest", "Harvest 30 times", "harvest", 30, 250, 8, 30, False),
    ], ["f05_tama|Look at that: hens, rows of green, and people to tend them. Your grandmother would laugh out loud."],
        ["f05_tama", "f01_hiro", "f02_ume"], ["egg", "milk", "daikon", "persimmon"]),
    ("Lanterns all night", [
        "x01_kuroda|The spirits have heard of you. They come after dusk, and the town must not sleep.",
        "x01_kuroda|The little tool spirits, the tsukumo, work the night shift. Let them keep the farm and the stalls.",
    ], [
        ("ch9_day", "Have 3 farm helpers by day", "helpers_day", 3, 250, 8, 30, True),
        ("ch9_night", "Have 3 farm helpers by night", "helpers_night", 3, 300, 12, 30, True),
        ("ch9_spirits", "Sell 40 goods to spirits at night", "sell_night", 40, 300, 15, 35, False),
        ("ch9_level", "Reach town level 6", "level", 6, 300, 10, 0, True),
    ], ["x06_ferryman|(The ferryman's lantern dips once, a bow. The night market is alive.)"],
        ["x01_kuroda", "x06_ferryman"], ["catalog_andon", "catalog_lantern_string_a", "dango", "mochi"]),
    ("Down to the river", [
        "x06_ferryman|...The river remembers the boats. Open the water, and the fish will come to your nets.",
        "x02_funaki|Funaki, of the boats. A good fisherman feeds a whole street. Hire one, and build a bridge to the far bank.",
    ], [
        ("ch10_water", "Open the river", "waters", 1, 250, 8, 30, True),
        ("ch10_fisher", "Hire a fisherman (a helper on Fishing)", "fishers", 1, 250, 8, 30, True),
        ("ch10_fish", "Catch 10 fish", "fish", 10, 300, 10, 35, False),
        ("ch10_bridge", "Build a bridge", "bridges", 1, 300, 10, 35, True),
    ], ["x02_funaki|Boats on the river again, and a bridge to cross it. Now the town can grow past the water."],
        ["x06_ferryman", "x02_funaki"], ["ayu", "smoked_ayu", "catalog_arched_bridge", "catalog_lantern_boat_stall"]),
    ("A bigger town", [
        "x03_kinzo|Kinzo again! Every port asks about your market. Give them somewhere to sit and eat, and room to stay.",
        "x01_kuroda|Rent more land by the water, and make every building the best it can be.",
    ], [
        ("ch11_restaurant", "Build a restaurant", "restaurants", 1, 400, 12, 40, True),
        ("ch11_land", "Buy 2 more plots of market land", "market_land", 3, 400, 12, 40, True),
        ("ch11_upgrade", "Upgrade 5 times", "upgrade", 5, 400, 12, 40, False),
        ("ch11_level", "Reach town level 7", "level", 7, 400, 15, 0, True),
    ], ["x03_kinzo|Food, beds, streets full of people. The ships will be lining up to reach you."],
        ["x03_kinzo", "x01_kuroda"], ["town_noodle", "town_sushi", "town_dango_cafe", "udon"]),
    ("The Great Lantern Festival", [
        "x04_matsuri|Matsuri here! The whole town is talking: it's time for the Great Lantern Festival!",
        "x01_kuroda|Make the town as beautiful as it ever was, and we will light the Great Lantern again.",
    ], [
        ("c8_level", "Reach town level 8", "level", 8, 500, 20, 0, True),
        ("c8_residents", "Have 16 residents", "residents", 16, 500, 20, 40, True),
        ("c8_sell", "Sell 300 goods", "sell", 300, 800, 30, 60, False),
    ], [
        "x01_kuroda|The Great Lantern burns over the lake again. Thank you. This is your town now.",
        "x04_matsuri|And the festival goes on! Keep growing, keep building. Who knows who will come next?",
    ]),
]


# D606: what each chapter's page in the book shows (decorations and things of that chapter), when not given above.
PICTURES = {1: ["daikon", "rice", "cabbage", "mochi"], 2: ["town_vegetable_store", "daikon", "mochi", "castella"],
            3: ["catalog_andon", "catalog_planter_wood_a", "catalog_bench_wood", "catalog_stone_lantern_tall_a"],
            4: ["green_tea", "town_tea_store", "hojicha", "matcha"], 5: ["catalog_andon", "catalog_lantern_string_a", "catalog_toro"],
            6: ["egg", "fac_chicken_coop", "soy_sauce", "tofu"], 7: ["catalog_shrine_mini_a", "persimmon", "tree_peach_tree", "catalog_jizo_statue_a"],
            12: ["catalog_lantern_string_a", "catalog_andon", "mochi", "dango"]}


def q(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def main():
    os.makedirs("data/story", exist_ok=True)
    os.makedirs("data/goals", exist_ok=True)
    for f in os.listdir("data/goals"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/goals", f))
    order = 0
    for n, chapter in enumerate(CHAPTERS, 1):
        title, intro, goals, outro = chapter[:4]
        people = chapter[4] if len(chapter) > 4 else sorted({line.split("|")[0] for line in intro + outro if "|" in line})
        pictures = chapter[5] if len(chapter) > 5 else PICTURES.get(n, [])
        arr = lambda lines: "PackedStringArray(" + ", ".join(f'"{q(x)}"' for x in lines) + ")"
        open(f"data/story/chapter_{n}.tres", "w").write(f'''[gd_resource type="Resource" script_class="StoryChapter" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/story/story_chapter.gd" id="1_c"]

[resource]
script = ExtResource("1_c")
number = {n}
title = "{q(title)}"
intro = {arr(intro)}
outro = {arr(outro)}
people = {arr(people)}
pictures = {arr(pictures)}
''')
        for gid, text, kind, target, coins, fox, xp, state in goals:
            open(f"data/goals/{gid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="GoalData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/economy/goal_data.gd" id="1_g"]

[resource]
script = ExtResource("1_g")
id = &"{gid}"
order = {order}
text = "{q(text)}"
kind = &"{kind}"
target = {target}
coins = {coins}
fox = {fox}
xp = {xp}
chapter = {n}
state = {"true" if state else "false"}
''')
            order += 1
    print(len(CHAPTERS), "chapters,", order, "goals")


main()
