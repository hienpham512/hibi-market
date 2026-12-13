#!/usr/bin/env python3
"""Writes data/town/<id>.tres (TownBuildingData): what can be built on the town's lots (docs/game-flow.md).

  python3 tools/data/town_buildings.py
"""
import os

W = "res://assets/models/world/"


def lv(base, n):
    return [f"{W}{base}_lv{i}.glb" for i in range(1, n + 1)]


# id, name, kind, levels, cost, unlock, sells, residents, appeal, keeper, icon, limit
B = [
    # shops: they sell the farm's goods (their keeper restocks from the storehouse)
    ("vegetable_store", "Vegetable store", "SHOP", lv("store_vegetable", 4), 60, 1, "vegetable", 0, 2, "s01_okane", "", 0),
    ("sweets_store", "Sweets store", "SHOP", lv("store_sweets", 4), 120, 1, "sweets", 0, 2, "s02_momo", "", 0),
    ("tea_store", "Tea house", "SHOP", lv("store_tea", 4), 220, 2, "tea", 0, 3, "s03_shizu", "", 0),
    ("tofu_shop", "Tofu shop", "SHOP", lv("store_tofu", 3), 240, 2, "tofu", 0, 2, "s04_jiro", "", 0),
    ("dango_cafe", "Dango café", "SHOP", lv("town_dango_shop", 3), 320, 3, "sweets", 0, 4, "", "", 0),
    ("taiyaki_stall", "Taiyaki stall", "SHOP", lv("stall_taiyaki", 3), 200, 4, "sweets", 0, 3, "", "", 0),
    # homes: residents move in (the daily customers)
    ("home_machiya_a", "Townhouse", "HOME", [W + "town_machiya_a.glb"], 80, 1, "", 2, 1, "", "", 0),
    ("home_machiya_b", "Shop-house", "HOME", [W + "town_machiya_b.glb"], 110, 1, "", 2, 1, "", "", 0),
    ("home_machiya_c", "Garden house", "HOME", [W + "town_machiya_c.glb"], 150, 2, "", 3, 2, "", "", 0),
    ("home_machiya_d", "Corner house", "HOME", [W + "town_machiya_d.glb"], 200, 3, "", 3, 2, "", "", 0),
    ("ryokan", "Ryokan inn", "HOME", [W + "town_ryokan.glb"], 600, 6, "", 6, 5, "", "", 1),
    # attractions: a little from every visitor, and atmosphere
    # D253: food stalls cook their dishes from the farm's ingredients (stall recipes) and sell them
    ("yakitori", "Yakitori stall", "SHOP", lv("stall_yakitori", 3), 150, 1, "grill", 0, 3, "", "", 0),
    ("takoyaki", "Takoyaki stall", "SHOP", lv("stall_takoyaki", 3), 150, 2, "takoyaki", 0, 3, "", "", 0),
    ("oden", "Oden stall", "SHOP", lv("stall_oden", 3), 180, 2, "oden", 0, 3, "", "", 0),
    # D253: new stalls (placeholder art: an existing stall's models with their own signboard; the owner's eye)
    ("gyoza", "Gyoza stall", "SHOP", lv("stall_takoyaki", 3), 200, 4, "gyoza", 0, 3, "", "", 0),
    ("okonomiyaki", "Okonomiyaki stall", "SHOP", lv("stall_yakitori", 3), 260, 5, "okonomiyaki", 0, 3, "", "", 0),
    ("tempura", "Tempura stall", "SHOP", lv("stall_oden", 3), 300, 6, "tempura", 0, 4, "", "", 0),
    ("kakigori", "Kakigōri stand", "SHOP", lv("stall_goldfish", 3), 160, 3, "kakigori", 0, 3, "", "", 0),
    ("goldfish", "Goldfish scooping", "SHOP", lv("stall_goldfish", 3), 220, 3, "goldfish", 0, 4, "", "", 0),
    ("flowers", "Flower stall", "ATTRACTION", lv("stall_flowers", 3), 180, 3, "", 0, 4, "", "", 0),
    ("masks", "Mask stall", "SHOP", lv("stall_masks", 3), 240, 4, "masks", 0, 4, "", "", 0),
    ("umbrella", "Umbrella shop", "SHOP", lv("store_umbrella", 3), 240, 4, "umbrella", 0, 3, "s08_kiku", "", 0),
    ("noodle", "Noodle shop", "SHOP", lv("town_noodle_shop", 3), 300, 4, "noodle", 0, 4, "s05_ryo", "", 0),
    ("fishmonger", "Fishmonger", "SHOP", lv("store_fishmonger", 3), 220, 3, "fish", 0, 3, "s06_masa", "", 0),  # (sells the waters' catch: D92)
    # polish-02 #34: the goods the trader ship brings from other lands (the wholesaler's warehouse, by the port)
    ("imported_goods", "Import shop", "SHOP", ["res://assets/models/world/store_warehouse_tonya.glb"] * 3, 480, 10, "imported", 0, 4, "", "", 0),
    ("sushi", "Sushi stall", "SHOP", lv("stall_sushi", 3), 320, 5, "fish", 0, 4, "", "", 0),
    ("fans_kites", "Fans and kites", "SHOP", lv("stall_fans_kites", 3), 300, 5, "fans", 0, 4, "", "", 0),
    ("lantern_shop", "Lantern shop", "SHOP", lv("store_lantern", 3), 340, 6, "lanterns", 0, 6, "s10_sanzo", "", 0),
    ("sake", "Sake shop", "SHOP", lv("stall_sake", 3), 360, 6, "sake", 0, 4, "", "", 0),
    ("izakaya", "Izakaya", "SHOP", lv("town_izakaya", 3), 420, 7, "sake", 0, 5, "", "", 0),
    ("pottery", "Pottery stall", "SHOP", lv("stall_pottery", 3), 380, 7, "pottery", 0, 4, "", "", 0),
    ("charm_shop", "Charm shop", "SHOP", lv("store_charm", 3), 420, 8, "charms", 0, 6, "s09_toshi", "", 0),
    ("sento", "Bathhouse", "ATTRACTION", [W + "town_sento.glb"], 500, 8, "", 0, 8, "", "", 1),
    ("fortune", "Fortune booth", "SHOP", lv("stall_fortune", 3), 500, 9, "fortune", 0, 7, "", "", 0),
]


## The kanji on each building's hanging signboard (D88).
EMBLEMS = {"imported_goods": "舶", "vegetable_store": "菜", "sweets_store": "菓", "tea_store": "茶", "tofu_shop": "豆", "dango_cafe": "団", "taiyaki_stall": "鯛",
           "fans_kites": "凧", "charm_shop": "守", "fortune": "占", "fishmonger": "魚", "flowers": "花", "goldfish": "金", "masks": "面",
           "lantern_shop": "灯", "noodle": "麺", "izakaya": "酒", "pottery": "陶", "sake": "酒", "sushi": "鮨", "oden": "おでん", "sento": "ゆ",
           "takoyaki": "たこ", "umbrella": "傘", "yakitori": "焼", "ryokan": "宿",
           "gyoza": "餃", "okonomiyaki": "お好", "tempura": "天", "kakigori": "氷"}

## D436 (the owner 13 Dec: "every stall a limit by level so it doesn't take everything from the farm; vegetables high,
## goods that take longer to make low"; D442: "too high: vegetables 20 at most, the others less"): the most of each good on its shelf (or each dish on its menu), levels 1-4.
STOCK_EACH = {"vegetable_store": [8, 12, 16, 20],
              "flowers": [6, 9, 12, 15],
              "fishmonger": [5, 7, 10, 12],
              "tofu_shop": [5, 7, 10, 12],
              "sweets_store": [3, 5, 7, 9],
              "taiyaki_stall": [3, 5, 7, 9],
              "goods_store": [2, 4, 5, 7],
              "imported_goods": [2, 3, 4, 5],
              "tea_store": [4, 6, 8, 10],
              "dango_cafe": [4, 6, 8, 10],
              "sushi": [3, 5, 7, 9]}


## D536: the goods stalls: their goods are carried away and used, never eaten there.
TAKE_AWAY = {"umbrella", "charm_shop", "fortune", "masks", "goldfish", "lantern_shop", "pottery", "sake", "fans_kites"}


def main():
    os.makedirs("data/town", exist_ok=True)
    for f in os.listdir("data/town"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/town", f))
    for (bid, name, kind, levels, cost, unlock, sells, res, appeal, keeper, icon, limit) in B:
        paths = ", ".join(f'"{p}"' for p in levels)
        open(f"data/town/{bid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="TownBuildingData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/town/town_building_data.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
id = &"{bid}"
display_name = "{name}"
kind = {["SHOP", "HOME", "ATTRACTION"].index(kind)}
levels = PackedStringArray({paths})
cost = {cost}
unlock_level = {unlock}
sells = &"{sells}"
residents = {res}
appeal = {appeal}
keeper = &"{keeper}"
icon = "town_{bid}"
limit = {limit}
emblem = "{EMBLEMS.get(bid, "")}"
stock_each = PackedInt32Array({", ".join(str(n) for n in STOCK_EACH.get(bid, []))})
take_away = {"true" if bid in TAKE_AWAY else "false"}
''')
    missing = [p for b in B for p in b[3] if not os.path.exists(p.replace("res://", ""))]
    print(len(B), "town buildings;", "missing models:", missing)


main()
