#!/usr/bin/env python3
"""Writes the rarity tiers (data/rarity/<tier>.tres) and the 48 customer profiles (data/customers/<id>.tres) from
docs/rarity.md: its tier tables for tiers and favourite goods, and the conditions below (CONDITIONS: its hint column
turned into the fields spawn logic reads). Run again after changing rarity.md; balance edits after that can be made
in the .tres files by hand (this script then overwrites them, so change the doc or this table first).

  python3 tools/data/customers_from_doc.py
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from attraction import LIKES  # noqa: E402
import os
import re

TIERS = {  # name: (enum, kanji, colour, edge, glow, arrival, aura, share, spend, tip, gift)
    "Common": (0, "並", (0.96, 0.92, 0.82), None, False, "", False, 0.50, 1.0, 0.0, 0.0),
    "Uncommon": (1, "稀", (0.52, 0.62, 0.36), None, False, "leaf_swirl", False, 0.25, 1.15, 0.0, 0.0),
    "Rare": (2, "珍", (0.30, 0.38, 0.62), None, False, "blue_sparkle", False, 0.13, 1.3, 0.3, 0.1),
    "Epic": (3, "秘", (0.52, 0.32, 0.52), None, False, "sparkle_chime", False, 0.07, 1.5, 0.6, 0.2),
    "Mythic": (4, "幻", (0.84, 0.30, 0.20), (0.92, 0.76, 0.36), False, "petals_foxfire", True, 0.04, 1.8, 1.0, 0.35),
    "Legendary": (5, "伝説", (0.93, 0.78, 0.36), None, True, "legendary", True, 0.01, 2.5, 1.0, 0.5),
}
VISIT_LIMIT = {"Epic": 1, "Mythic": 2, "Legendary": 3}  # CustomerProfile.VisitLimit

# The hint column as data: times, weather, seasons, moon, festivals, needs, decoration_tags, atmosphere_min,
# needs_in_stock, after_visits, tags (CustomerConditions).
CONDITIONS = {
    "c02_kenta": dict(times=["afternoon"]),
    "c03_mio": dict(tags=["with_family"]),
    "c04_fumi": dict(times=["morning"]),
    "c06_yui": dict(times=["morning"]),
    "c07_sota": dict(times=["afternoon"], tags=["after_school"]),
    "c20_riku": dict(times=["noon"]),
    "c21_emi": dict(times=["afternoon"], festivals=["festival"]),
    "c01_hana": dict(times=["afternoon"], tags=["after_school"]),
    "c09_kaito": dict(needs=["bridge"], tags=["travellers"]),
    "c10_sakura": dict(weather=["clear"], tags=["river_view"]),
    "c11_ren": dict(times=["evening"], needs=["bridge"]),
    "c12_daichi": dict(tags=["after_building"]),
    "c14_shun": dict(times=["morning"]),
    "c16_haru": dict(needs=["ferry"], tags=["travellers"]),
    "c22_goro": dict(weather=["cold", "rain"]),
    "c13_akane": dict(festivals=["festival"], decoration_tags=["shrine"]),
    "c15_chiyo": dict(weather=["rain"]),
    "c05_genzo": dict(times=["morning"], needs=["tea_house"]),
    "c08_tetsu": dict(times=["morning"], needs=["fishmonger"], tags=["river"]),
    "c17_kotaro": dict(times=["noon"]),
    "c18_nao": dict(times=["evening"], needs=["tea_house"], tags=["moon_night"]),
    "c19_midori": dict(times=["afternoon"], atmosphere_min=3),
    "c23_asa": dict(times=["morning"], tags=["errands"]),
    "c24_yoshi": dict(times=["morning"], weather=["fog"], atmosphere_min=5),
    "y13_kappa": dict(tags=["river"]),
    "y16_chochin": dict(decoration_tags=["lanterns"]),
    "y17_karakasa": dict(weather=["rain"]),
    "y20_kodama": dict(decoration_tags=["trees"]),
    "y02_kitsune_kit": dict(decoration_tags=["kitsune_statue"]),
    "y04_bakeneko": dict(needs=["fishmonger"]),
    "y09_kamaitachi": dict(weather=["wind"]),
    "y10_mujina": dict(times=["late_night"], decoration_tags=["benches"]),
    "y18_ittan": dict(weather=["wind"]),
    "y19_hitotsume": dict(),
    "y03_tanuki": dict(decoration_tags=["tanuki_statue"], tags=["haggles"]),
    "y07_tengu": dict(weather=["mist"]),
    "y12_komainu": dict(decoration_tags=["shrine"]),
    "y14_zashiki": dict(atmosphere_min=3, tags=["brings_luck"]),
    "y23_aka_oni": dict(festivals=["setsubun"]),
    "y05_nekomata": dict(times=["late_night"], decoration_tags=["cat_spots"]),
    "y06_tsuru": dict(weather=["clear", "cold"], needs=["lake"]),
    "y11_kame": dict(needs=["pier"]),
    "y22_ao_oni": dict(after_visits={"y23_aka_oni": 5}),
    "y01_kitsune_lady": dict(decoration_tags=["kitsune_statue"], needs_in_stock=["aburaage"], atmosphere_min=4),
    "y08_moon_rabbit": dict(moon="full"),
    "y15_yuki": dict(seasons=["winter"], weather=["snow"]),
    "y21_amabie": dict(needs=["beach"], weather=["storm", "rain"]),
    "y24_nurarihyon": dict(needs=["islet_shrine", "all_store_types"], atmosphere_min=5),
}
FIRST_GIFT = {"y24_nurarihyon": "decor_nurarihyon_lantern"}


def good_id(text):
    return re.sub(r"[^a-z0-9]+", "_", text.lower().strip()).strip("_")


def packed(values):
    return "PackedStringArray(" + ", ".join(f'"{v}"' for v in values) + ")"


def esc(text):
    return text.replace("\\", "\\\\").replace('"', '\\"')


def main():
    rows = {}
    doc = open("docs/rarity.md", encoding="utf-8").read()
    for night, section in ((False, "## 4."), (True, "## 5.")):
        part = doc[doc.index(section):]
        part = part[:part.index("\n## ", 5)]
        for line in part.splitlines():
            m = re.match(r"\| (c\d\d_\w+|y\d\d_\w+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \|", line)
            if m:
                cid, name, tier, hint, goods = (g.strip() for g in m.groups())
                rows[cid] = (night, tier, hint.replace("**", ""), goods)
    os.makedirs("data/rarity", exist_ok=True)
    # orders per tier (game-flow 3.3, D83): goods (lines), real seconds allowed, pay
    # D254 (the owner: "rare customers always bring a long order with a bigger benefit"): Rare and rarer, 3-6 goods,
    # more time, more pay (kokorozuke and a rare seed chance on top: OrderRules.rare_extras)
    orders = {0: ((1, 2), (180, 240), 1.0), 1: ((1, 2), (180, 300), 1.15), 2: ((3, 4), (420, 600), 1.6), 3: ((3, 5), (480, 720), 1.9),
              4: ((4, 6), (600, 840), 2.3), 5: ((5, 6), (720, 960), 3.0)}
    for name, (enum, kanji, col, edge, glow, arrival, aura, share, spend, tip, gift) in TIERS.items():
        og, osec, opay = orders[enum]
        e = f"Color({edge[0]}, {edge[1]}, {edge[2]}, 1)" if edge else "Color(0, 0, 0, 0)"
        open(f"data/rarity/{name.lower()}.tres", "w", encoding="utf-8").write(f'''[gd_resource type="Resource" script_class="RarityTier" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/customers/rarity_tier.gd" id="1_tier"]

[resource]
script = ExtResource("1_tier")
tier = {enum}
display_name = "{name}"
badge = "{kanji}"
colour = Color({col[0]}, {col[1]}, {col[2]}, 1)
edge = {e}
glow = {"true" if glow else "false"}
arrival = &"{arrival}"
idle_aura = {"true" if aura else "false"}
base_share = {share}
spend_multiplier = {spend}
tip_chance = {tip}
gift_chance = {gift}
order_goods = Vector2i({og[0]}, {og[1]})
order_seconds = Vector2({osec[0]}, {osec[1]})
order_pay = {opay}
''')
    os.makedirs("data/customers", exist_ok=True)
    for cid, (night, tier_text, hint, goods) in sorted(rows.items()):
        regular = "regular" in tier_text
        tier = tier_text.split(" ")[0]
        c = CONDITIONS[cid]
        cond = []
        for key in ("times", "weather", "seasons", "festivals", "needs", "decoration_tags", "needs_in_stock", "tags"):
            if c.get(key):
                cond.append(f"{key} = {packed(c[key])}")
        if c.get("moon"):
            cond.append(f'moon = &"{c["moon"]}"')
        if c.get("atmosphere_min"):
            cond.append(f"atmosphere_min = {c['atmosphere_min']}")
        if c.get("after_visits"):
            cond.append("after_visits = {" + ", ".join(f'"{k}": {v}' for k, v in c["after_visits"].items()) + "}")
        favs = [good_id(g) for g in goods.split(",")]
        lines = [f"tier = ExtResource(\"3_tier\")", f"night = {'true' if night else 'false'}",
                 f"regular = {'true' if regular else 'false'}", 'conditions = SubResource("Conditions")',
                 f"favourite_goods = {packed(favs)}", f"visit_limit = {VISIT_LIMIT.get(tier, 0)}",
                 f'book_hint = "{esc(hint[0].upper() + hint[1:])}"']
        if cid in FIRST_GIFT:
            lines.append(f'first_visit_gift = &"{FIRST_GIFT[cid]}"')
        if cid in LIKES:  # (attraction tags it likes: D91)
            lines.append(f"likes = {packed(LIKES[cid])}")
        text = f'''[gd_resource type="Resource" script_class="CustomerProfile" load_steps=6 format=3]

[ext_resource type="Script" path="res://src/features/customers/customer_profile.gd" id="1_profile"]
[ext_resource type="Resource" path="res://data/characters/{cid}.tres" id="2_character"]
[ext_resource type="Resource" path="res://data/rarity/{tier.lower()}.tres" id="3_tier"]
[ext_resource type="Script" path="res://src/features/customers/customer_conditions.gd" id="4_conditions"]

[sub_resource type="Resource" id="Conditions"]
script = ExtResource("4_conditions")
{chr(10).join(cond)}

[resource]
script = ExtResource("1_profile")
character = ExtResource("2_character")
{chr(10).join(lines)}
'''
        open(f"data/customers/{cid}.tres", "w", encoding="utf-8").write(text)
    print(len(rows), "customers,", len(TIERS), "tiers")


main()
