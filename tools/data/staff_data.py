#!/usr/bin/env python3
"""Writes data/staff/<id>.tres (StaffData, D90): the cast's stall sellers, farm workers and tsukumogami helpers as staff
to hire (game-flow.md v3 section 4). Balance here; the .tres files are rewritten by this script.

  python3 tools/data/staff_data.py
"""
import os

# id, name, role, fixed job, favourite, hire, wage, unlock, description
STAFF = [
    ("s01_okane", "Okane-san", "SELLER", "", "vegetable", 300, 25, 5, "Loud, warm, gives everyone an extra daikon."),
    ("s02_momo", "Momo", "SELLER", "", "sweets", 300, 25, 5, "Sweet and round, tastes everything she makes."),
    ("s03_shizu", "Shizu", "SELLER", "", "tea", 360, 30, 6, "Calm and graceful tea master."),
    ("s04_jiro", "Jiro", "SELLER", "", "tofu", 360, 30, 6, "Old tofu maker, up before dawn every day."),
    ("s05_ryo", "Ryo", "SELLER", "", "sweets", 420, 32, 7, "Young cook proud of his broth."),
    ("s06_masa", "Masa", "SELLER", "", "vegetable", 420, 32, 7, "Booming voice, best fish on the river."),
    ("s07_benji", "Benji", "SELLER", "", "tea", 480, 35, 8, "Old man who fans the charcoal and hums."),
    ("s12_ishida", "Ishida", "SELLER", "", "tofu", 480, 35, 8, "Careful bookkeeper who counts everything twice."),
    ("f01_hiro", "Hiro", "HELPER", "", "fields", 400, 30, 6, "Hard-working young man who sings while hoeing."),
    ("f02_ume", "Ume", "HELPER", "", "fields", 400, 30, 6, "Steady and patient, plants rice in perfect rows."),
    ("f03_kazu", "Kazu", "HELPER", "", "orchard", 450, 32, 7, "Old man who talks to the persimmon trees."),
    ("f04_nana", "Nana", "HELPER", "", "animals", 450, 32, 7, "Girl who names every chicken."),
    ("f06_iwao", "Iwao", "HELPER", "", "gather", 450, 32, 7, "Big, silent, gentle giant of the woodlot."),
    ("h01_broom", "Hōki", "TSUKUMOGAMI", "atmosphere", "atmosphere", 120, 8, 3, "Sweeps the paths: the market's atmosphere rises."),
    ("h05_lantern", "Tōrō", "TSUKUMOGAMI", "atmosphere", "atmosphere", 150, 10, 4, "Lights the paths at dusk: more atmosphere."),
    ("h07_wateringcan", "Jōro", "TSUKUMOGAMI", "fields", "fields", 160, 10, 3, "Waters and harvests the fields, slowly."),
    ("h03_basket", "Kago", "TSUKUMOGAMI", "gather", "gather", 140, 8, 3, "Gathers wood, bamboo and stone at the edge."),
    ("h08_ricetub", "Ohitsu", "TSUKUMOGAMI", "workshop:sweets_kitchen", "workshop:sweets_kitchen", 180, 12, 4, "Keeps the sweets kitchen's queue going."),
    ("h02_teapot", "Kyūsu", "TSUKUMOGAMI", "workshop:tea_roaster", "workshop:tea_roaster", 180, 12, 4, "Keeps the tea roaster's queue going."),
    ("h06_ricebale", "Tawara", "TSUKUMOGAMI", "storehouse", "storehouse", 200, 12, 5, "Packs the storehouse: more room."),
    ("h04_geta", "Geta", "TSUKUMOGAMI", "errands", "errands", 200, 14, 5, "Runs errands: delivers your orders once their goods are ready."),
]


## D501: each seller's and farm helper's special skill (StaffSkills.SKILLS)
SPECIAL = {"s01_okane": "generous", "s02_momo": "sweet_tooth", "s03_shizu": "calm", "s04_jiro": "early_riser",
           "s05_ryo": "crowd_puller", "s06_masa": "booming_voice", "s07_benji": "quick_hands", "s12_ishida": "counts_twice",
           "f01_hiro": "double_plots", "f02_ume": "perfect_rows", "f03_kazu": "tree_talker", "f04_nana": "animal_friend",
           "f06_iwao": "gentle_giant"}


## D446 (the owner 13 Dec): hiring costs ×2.5 (the table keeps the first prices).
def main():
    os.makedirs("data/staff", exist_ok=True)
    for f in os.listdir("data/staff"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/staff", f))
    roles = ["SELLER", "HELPER", "TSUKUMOGAMI"]
    # D500: a dearer seller or farm helper starts at a higher level (the rank of its price in its role; sellers up to
    # 4, farm helpers up to 3); tsukumogami each have their own job: level 1
    caps = {"SELLER": 4, "HELPER": 3}
    def start_level(role, hire):
        if role not in caps:
            return 1
        costs = sorted({h for (_, _, r, _, _, h, _, _, _) in STAFF if r == role})
        return min(caps[role], 1 + costs.index(hire))
    for sid, name, role, job, fav, hire, wage, unlock, desc in STAFF:
        open(f"data/staff/{sid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="StaffData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/staff/staff_data.gd" id="1_s"]

[resource]
script = ExtResource("1_s")
id = &"{sid}"
display_name = "{name}"
role = {roles.index(role)}
fixed_job = "{job}"
favourite = "{fav}"
hire_cost = {int(round(hire * 2.5 / 10)) * 10}
start_level = {start_level(role, hire)}
special = "{SPECIAL.get(sid, "")}"
wage = {wage}
unlock_level = {unlock}
description = "{desc}"
''')
    print(len(STAFF), "staff")


main()
