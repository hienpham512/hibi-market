#!/usr/bin/env python3
"""Writes data/staff/<id>.tres (StaffData, D90): the cast's stall sellers, farm workers and tsukumogami helpers as staff
to hire (game-flow.md v3 section 4). Balance here; the .tres files are rewritten by this script.

  python3 tools/data/staff_data.py
"""
import os

# D585 (the owner: "the night's sellers at their own size; only those too small at it get x2"): drawn at 1x their
# cast height, except the ones under the chochin's 0.7 m there (teapot 0.45, rice tub 0.5, lantern 0.55): 2x.
SELLER_SIZE = {"h09_chochin": "1.0", "h02_teapot": "2.0", "h08_ricetub": "2.0", "h05_lantern": "2.0"}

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
    ("f01_hiro", "Hiro", "HELPER", "", "fields", 400, 30, 5, "Hard-working young man who sings while hoeing."),
    ("f02_ume", "Ume", "HELPER", "", "fields", 400, 30, 5, "Steady and patient, plants rice in perfect rows."),
    ("f03_kazu", "Kazu", "HELPER", "", "orchard", 450, 32, 6, "Old man who talks to the persimmon trees."),
    ("f04_nana", "Nana", "HELPER", "", "animals", 450, 32, 6, "Girl who names every chicken."),
    ("f06_iwao", "Iwao", "HELPER", "", "gather", 450, 32, 6, "Big, silent, gentle giant of the woodlot."),
    ("h01_broom", "Hōki", "HELPER", "", "orchard", 120, 8, 2, "A broom that sweeps under the fruit trees all night."),
    ("h05_lantern", "Tōrō", "SELLER", "", "sweets", 150, 10, 4, "A stone lantern who lights the counter and keeps the night customers."),
    ("h07_wateringcan", "Jōro", "HELPER", "", "fields", 160, 10, 2, "A watering can who keeps the fields wet all night."),
    ("h03_basket", "Kago", "HELPER", "", "gather", 140, 8, 2, "A basket who gathers wood, bamboo and stone by moonlight."),
    ("h08_ricetub", "Ohitsu", "SELLER", "", "tofu", 180, 12, 4, "A rice tub who serves a full measure, always."),
    ("h02_teapot", "Kyūsu", "SELLER", "", "tea", 180, 12, 4, "A teapot who pours and serves in a blink."),
    ("h06_ricebale", "Tawara", "HELPER", "", "animals", 200, 12, 4, "A rice bale who keeps the animals company at night."),
    ("h04_geta", "Geta", "HELPER", "", "orders", 200, 14, 4, "A pair of sandals who run the night's orders."),
    ("h09_chochin", "Chōchin", "SELLER", "", "vegetable", 180, 12, 5, "A paper lantern who calls the night's spirits to the stall."),
    # D1118: the market events' guards (docs/events.md); D1122: each placed at a guard post (no fixed job)
    ("e02_guard_b", "Kaze", "GUARD", "", "", 160, 22, 5, "A quick young ninja who never loses sight of a thief."),
    ("e01_guard_a", "Captain Gonzaemon", "GUARD", "", "", 240, 30, 6, "A calm samurai captain; his net never misses."),
    # D1290 (the owner: "add guards by night too"): two spirits keep the night watch
    ("y12_komainu", "Komainu", "GUARD", "", "", 168, 24, 5, "A stone guardian lion-dog spirit who keeps the market safe all night."),
    ("y07_tengu", "Tengu", "GUARD", "", "", 248, 32, 6, "A long-nosed mountain spirit; nothing escapes its eyes in the dark."),
]


NIGHT_GUARDS = {"y12_komainu", "y07_tengu"}  # (D1290)

## D501: each seller's and farm helper's special skill (StaffSkills.SKILLS)
SPECIAL = {"s01_okane": "generous", "s02_momo": "sweet_tooth", "s03_shizu": "calm", "s04_jiro": "early_riser",
           "s05_ryo": "crowd_puller", "s06_masa": "booming_voice", "s07_benji": "quick_hands", "s12_ishida": "counts_twice",
           "f01_hiro": "double_plots", "f02_ume": "perfect_rows", "f03_kazu": "tree_talker", "f04_nana": "animal_friend",
           "f06_iwao": "gentle_giant",
           "h05_lantern": "fox_fire", "h09_chochin": "house_luck", "h02_teapot": "cats_eyes", "h08_ricetub": "shrewd_trader",
           "h07_wateringcan": "loves_water", "h01_broom": "trees_listen", "h06_ricebale": "gentle_night", "h03_basket": "strong_arms",
           "h04_geta": "night_owl"}


## D446 (the owner 13 Dec): hiring costs ×2.5 (the table keeps the first prices).
def main():
    os.makedirs("data/staff", exist_ok=True)
    for f in os.listdir("data/staff"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/staff", f))
    roles = ["SELLER", "HELPER", "TSUKUMOGAMI", "GUARD"]
    # D500: a dearer seller or farm helper starts at a higher level (the rank of its price in its role; sellers up to
    # 4, farm helpers up to 3); tsukumogami each have their own job: level 1
    caps = {"SELLER": 4, "HELPER": 3}
    def start_level(role, hire):
        return 1  # (D539, the owner: "every helper starts at level 1: the special skill is enough for the price difference")
        if role not in caps:
            return 1
        costs = sorted({h for (i, _, r, _, _, h, _, _, _) in STAFF if r == role and not i.startswith("h")})
        if hire not in costs:  # (D527: a night spirit ranks among the day staff's prices)
            return min(caps[role], 1 + sum(1 for c in costs if c < hire))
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
shift = "{'night' if sid.startswith('h') or sid in NIGHT_GUARDS else 'day'}"{(chr(10) + 'size = %s' % SELLER_SIZE[sid]) if sid in SELLER_SIZE else ''}
wage = {wage}
unlock_level = {unlock}
description = "{desc}"
''')
    print(len(STAFF), "staff")


main()
