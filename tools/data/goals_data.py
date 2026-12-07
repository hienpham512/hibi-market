#!/usr/bin/env python3
"""Writes data/goals/<id>.tres (GoalData): the player's goals, the first ones teaching the loop (farm → workshop →
market → upgrade → decorate), then bigger ones. Run again after editing the table.

  python3 tools/data/goals_data.py
"""
import os

GOALS = [  # id, text, kind, target, coins, fox, xp
    ("plant_3", "Plant 3 crops at the farm", "plant", 3, 20, 0, 5),
    ("harvest_3", "Harvest 3 fields", "harvest", 3, 20, 0, 5),
    ("make_mochi", "Make mochi at the sweets kitchen", "make_mochi", 1, 30, 0, 8),
    ("stock_5", "Stock 5 goods on the market's shelves", "stock", 5, 25, 0, 8),
    ("sell_5", "Sell 5 goods to customers", "sell", 5, 40, 0, 10),
    ("upgrade_1", "Upgrade a building", "upgrade", 1, 50, 3, 12),
    ("buy_decor_1", "Buy a decoration in the shop", "buy_decor", 1, 30, 0, 8),
    ("place_3", "Place 3 decorations", "place_decor", 3, 40, 0, 10),
    ("meet_8", "Meet 8 different customers", "meet", 8, 50, 0, 12),
    ("night_3", "Sell 3 goods to spirits at night", "sell_night", 3, 0, 8, 12),
    ("order_1", "Fill a merchant boat order", "order", 1, 60, 2, 15),
    ("make_tea", "Make green tea at the tea roaster", "make_green_tea", 1, 40, 0, 10),
    ("level_3", "Reach market level 3", "level", 3, 100, 5, 0),
    ("sell_40", "Sell 40 goods", "sell", 40, 120, 5, 20),
    ("upgrade_5", "Upgrade 5 times", "upgrade", 5, 150, 10, 25),
    ("place_15", "Place 15 decorations", "place_decor", 15, 150, 5, 25),
    ("meet_25", "Meet 25 different customers", "meet", 25, 200, 10, 30),
    ("order_5", "Fill 5 merchant boat orders", "order", 5, 250, 10, 30),
    ("level_6", "Reach market level 6", "level", 6, 400, 20, 0),
    ("make_tofu", "Make tofu at the tofu press", "make_tofu", 1, 60, 0, 12),
    ("make_dango", "Make dango with azuki beans", "make_dango", 1, 80, 0, 15),
    ("make_senbei", "Bake senbei rice crackers", "make_senbei", 2, 120, 3, 20),
    ("make_taiyaki", "Make taiyaki", "make_taiyaki", 3, 200, 8, 30),
    ("night_25", "Sell 25 goods to spirits at night", "sell_night", 25, 0, 30, 40),
    ("sell_200", "Sell 200 goods", "sell", 200, 500, 15, 60),
    ("upgrade_15", "Upgrade 15 times", "upgrade", 15, 600, 25, 60),
    ("place_40", "Place 40 decorations", "place_decor", 40, 500, 15, 60),
    ("meet_40", "Meet 40 different customers", "meet", 40, 600, 30, 60),
    ("order_20", "Fill 20 merchant boat orders", "order", 20, 800, 30, 80),
    ("make_daifuku", "Make ichigo daifuku", "make_ichigo_daifuku", 3, 900, 40, 80),
    ("level_10", "Reach market level 10", "level", 10, 1500, 60, 0),
]


def main():
    os.makedirs("data/goals", exist_ok=True)
    for n, (gid, text, kind, target, coins, fox, xp) in enumerate(GOALS):
        open(f"data/goals/{gid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="GoalData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/economy/goal_data.gd" id="1_g"]

[resource]
script = ExtResource("1_g")
id = &"{gid}"
order = {n}
text = "{text}"
kind = &"{kind}"
target = {target}
coins = {coins}
fox = {fox}
xp = {xp}
''')
    print(len(GOALS), "goals")


main()
