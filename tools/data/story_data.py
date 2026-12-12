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
    ], ["x01_kuroda|Listen: children laughing on the river street. It has been a long time."]),
    ("The tea house", [
        "s03_shizu|I am Shizu. My family served tea by this lake for generations.",
        "s03_shizu|Grow tea leaves and roast them at the farm, and I will open the tea house again.",
    ], [
        ("c4_tea_house", "Build your first tea house", "build_tea_store", 1, 80, 2, 15, False),
        ("c4_green_tea", "Make green tea", "make_green_tea", 2, 60, 0, 12, False),
        ("c4_sell", "Sell 25 goods", "sell", 25, 100, 3, 20, False),
    ], ["s03_shizu|Grandpa Genzo came this morning for his cup. He says it tastes like the old days."]),
    ("Lanterns at dusk", [
        "x01_kuroda|In the old days, when the lanterns were lit, the spirits came to market at night.",
        "x01_kuroda|Light the town with lanterns, and stay open after dusk.",
        "x06_ferryman|...",
    ], [
        ("c5_lanterns", "Place 3 lanterns", "place_lantern", 3, 60, 3, 12, False),
        ("c5_night", "Sell 3 goods to spirits at night", "sell_night", 3, 0, 10, 15, False),
        ("c5_atmosphere", "Raise the town's atmosphere to 220", "atmosphere", 220, 120, 5, 20, True),
    ], ["x06_ferryman|(The lantern ferryman bows without a word. The spirits have come home.)"]),
    ("The merchant boat", [
        "x03_kinzo|Kinzo, trader of the seven ports! Word is this market is waking up.",
        "x03_kinzo|Fill my orders and I'll pay well. And raise some chickens: eggs sell in every port.",
    ], [
        ("c6_orders", "Fill 2 merchant boat orders", "order", 2, 120, 5, 20, False),
        ("c6_coop", "Build your first chicken coop", "build_chicken_coop", 1, 100, 3, 20, False),
        ("c6_level", "Reach town level 4", "level", 4, 200, 8, 0, True),
    ], ["x03_kinzo|Fine goods, fine people. I'll be back every week!"]),
    ("The temple bell", [
        "c13_akane|I'm Akane, from the hill shrine. The town feels alive again.",
        "c13_akane|Bring life to every corner: stalls, games, music. The spirits love a lively street.",
    ], [
        ("c7_attractions", "Build 3 attractions in all", "build_attraction", 3, 200, 8, 25, False),
        ("c7_residents", "Have 8 residents", "residents", 8, 200, 8, 25, True),
        ("c7_upgrade", "Upgrade 5 times", "upgrade", 5, 200, 8, 25, False),
    ], ["c13_akane|Did you hear? The temple bell rang by itself last night. The spirits are pleased."]),
    ("The Great Lantern Festival", [
        "x04_matsuri|Matsuri here! The whole town is talking: it's time for the Great Lantern Festival!",
        "x01_kuroda|Make the town as beautiful as it ever was, and we will light the Great Lantern again.",
    ], [
        ("c8_level", "Reach town level 8", "level", 8, 500, 20, 0, True),
        ("c8_residents", "Have 16 residents", "residents", 16, 500, 20, 40, True),
        ("c8_atmosphere", "Raise the town's atmosphere to 450", "atmosphere", 450, 500, 20, 40, True),
        ("c8_sell", "Sell 300 goods", "sell", 300, 800, 30, 60, False),
    ], [
        "x01_kuroda|The Great Lantern burns over the lake again. Thank you. This is your town now.",
        "x04_matsuri|And the festival goes on! Keep growing, keep building. Who knows who will come next?",
    ]),
]


def q(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def main():
    os.makedirs("data/story", exist_ok=True)
    os.makedirs("data/goals", exist_ok=True)
    for f in os.listdir("data/goals"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/goals", f))
    order = 0
    for n, (title, intro, goals, outro) in enumerate(CHAPTERS, 1):
        arr = lambda lines: "PackedStringArray(" + ", ".join(f'"{q(x)}"' for x in lines) + ")"
        open(f"data/story/chapter_{n}.tres", "w").write(f'''[gd_resource type="Resource" script_class="StoryChapter" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/story/story_chapter.gd" id="1_c"]

[resource]
script = ExtResource("1_c")
number = {n}
title = "{q(title)}"
intro = {arr(intro)}
outro = {arr(outro)}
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
