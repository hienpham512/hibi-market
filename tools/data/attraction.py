"""Attraction tags (game-flow.md v3 section 11, rarity.md section 3; D91): which decorations carry which tags, which
tags each customer likes, and the decoration sets. Imported by build_pieces.py (pieces' tags) and
customers_from_doc.py (customers' likes); the sets are written by `python3 tools/data/attraction.py` to
data/sets/<id>.tres."""
import os

TAGS = ["lantern", "water", "flowers", "shrine", "fox", "cats", "festive", "calm", "sweets", "nature", "moon", "snow"]

# a piece id (or a part of it) -> its tags; the first matching rules all add up
PIECE_RULES = [
    ("lantern", ["lantern"]), ("toro", ["lantern", "calm"]), ("andon", ["lantern"]),
    ("koi_pond", ["water", "calm"]), ("tsukubai", ["water", "calm"]), ("rain_barrel", ["water"]), ("lotus", ["water", "flowers"]),
    ("well", ["water"]), ("bridge", ["water"]), ("pier", ["water"]), ("boardwalk", ["water"]),
    ("flowerbed", ["flowers"]), ("hydrangea", ["flowers", "nature"]), ("azalea", ["flowers", "nature"]), ("pot_plant", ["flowers"]),
    ("pot_cluster", ["flowers"]), ("planter", ["flowers"]), ("sakura", ["flowers", "nature"]), ("plum", ["flowers", "nature"]),
    ("shrine", ["shrine"]), ("inari", ["shrine", "fox"]), ("jizo", ["shrine", "calm"]), ("gate_small", ["shrine"]), ("temple", ["shrine", "calm"]),
    ("maneki", ["cats", "festive"]), ("bench", ["calm"]), ("pavilion", ["calm", "moon"]), ("rocks", ["calm", "nature"]),
    ("stepping_stones", ["calm"]), ("gravel", ["calm"]), ("nobori", ["festive"]), ("daruma", ["festive"]), ("wind_chime", ["festive", "calm"]),
    ("lantern_string", ["festive", "moon"]), ("stone_lantern", ["moon", "shrine"]),
    ("pine", ["nature", "calm"]), ("maple", ["nature"]), ("ginkgo", ["nature"]), ("willow", ["nature", "water"]), ("keyaki", ["nature"]),
    ("bamboo", ["nature", "calm"]), ("small_round", ["nature"]), ("persimmon", ["nature"]), ("hedge", ["nature"]), ("grass", ["nature"]),
    ("sweets", ["sweets"]), ("dango", ["sweets"]), ("taiyaki", ["sweets", "festive"]), ("goldfish", ["festive", "water"]),
    # polish-02 #39: shelter from the weather (data/weather_rules: covered from rain and snow, shade and cool in the heat;
    # "warm" waits for a brazier piece)
    ("pavilion", ["covered", "shade"]), ("sakura", ["shade"]), ("plum", ["shade"]), ("pine", ["shade"]), ("maple", ["shade"]),
    ("ginkgo", ["shade"]), ("willow", ["shade", "cool"]), ("keyaki", ["shade"]), ("small_round", ["shade"]), ("persimmon", ["shade"]),
    ("bamboo", ["shade"]), ("koi_pond", ["cool"]), ("tsukubai", ["cool"]), ("well", ["cool"]), ("lotus", ["cool"]),
]


def piece_tags(pid):
    out = []
    for key, tags in PIECE_RULES:
        if key in pid:
            for t in tags:
                if t not in out:
                    out.append(t)
    return out


# each customer's liked tags (1-3)
LIKES = {
    "c01_hana": ["sweets", "flowers"], "c02_kenta": ["festive", "sweets"], "c03_mio": ["flowers", "cats"], "c04_fumi": ["calm", "nature"],
    "c05_genzo": ["calm", "water"], "c06_yui": ["flowers", "nature"], "c07_sota": ["festive", "water"], "c08_tetsu": ["water", "calm"],
    "c09_kaito": ["water", "festive"], "c10_sakura": ["flowers", "water"], "c11_ren": ["lantern", "water"], "c12_daichi": ["festive"],
    "c13_akane": ["shrine", "festive"], "c14_shun": ["calm", "nature"], "c15_chiyo": ["water", "calm"], "c16_haru": ["water", "nature"],
    "c17_kotaro": ["sweets", "festive"], "c18_nao": ["moon", "calm", "lantern"], "c19_midori": ["flowers", "calm", "nature"],
    "c20_riku": ["calm"], "c21_emi": ["festive", "sweets"], "c22_goro": ["lantern", "calm"], "c23_asa": ["flowers", "cats"],
    "c24_yoshi": ["sweets", "moon", "calm"],
    "y01_kitsune_lady": ["fox", "shrine", "lantern"], "y02_kitsune_kit": ["fox", "sweets"], "y03_tanuki": ["festive", "nature"],
    "y04_bakeneko": ["cats", "water"], "y05_nekomata": ["cats", "moon"], "y06_tsuru": ["water", "calm"], "y07_tengu": ["nature", "shrine"],
    "y08_moon_rabbit": ["moon", "sweets"], "y09_kamaitachi": ["nature"], "y10_mujina": ["nature", "moon"], "y11_kame": ["water", "calm"],
    "y12_komainu": ["shrine", "fox"], "y13_kappa": ["water"], "y14_zashiki": ["lantern", "sweets"], "y15_yuki": ["snow", "calm", "moon"],
    "y16_chochin": ["lantern", "festive"], "y17_karakasa": ["festive", "water"], "y18_ittan": ["festive", "flowers"],
    "y19_hitotsume": ["lantern"], "y20_kodama": ["nature"], "y21_amabie": ["water", "shrine"], "y22_ao_oni": ["festive", "lantern"],
    "y23_aka_oni": ["festive", "lantern"], "y24_nurarihyon": ["moon", "lantern", "calm"],
}

# decoration sets: id, name, {piece id: count}, atmosphere bonus, the customers it draws strongly
SETS = [
    ("fox_shrine", "Fox shrine", {"inari_shrine": 1, "decor_stone_lantern_small_a": 2, "decor_gate_small_a": 1}, 12, ["y01_kitsune_lady", "y02_kitsune_kit", "y12_komainu"]),
    ("tea_garden", "Tea garden", {"rest_pavilion": 1, "decor_tsukubai_a": 1, "decor_stepping_stones_a": 2, "decor_bamboo": 1}, 10, ["c05_genzo", "c18_nao", "c19_midori"]),
    ("festival_street", "Festival street", {"decor_nobori_banner_a": 2, "decor_lantern_string_a": 1, "decor_daruma_stand_a": 1}, 10, ["c21_emi", "y16_chochin", "y03_tanuki"]),
    ("water_garden", "Water garden", {"decor_koi_pond_a": 1, "decor_willow": 1, "decor_rocks": 2}, 10, ["y13_kappa", "y06_tsuru", "c15_chiyo"]),
    ("flower_lane", "Flower lane", {"decor_flowerbed_a": 2, "decor_hydrangea_bush_a": 2, "decor_sakura": 1}, 8, ["c10_sakura", "c06_yui", "c01_hana"]),
    # D261 (the owner's free additions: "more decoration sets for the new buildings: a pharmacy herbs set, a harbour set")
    ("herb_garden", "Pharmacy herb garden", {"pharmacy": 1, "decor_planter_wood_a": 2, "decor_pot_plant_a": 2, "decor_rain_barrel_a": 1}, 10, ["c19_midori", "c23_asa", "y21_amabie"]),
    ("harbour", "Harbour", {"decor_crate_pile_a": 2, "decor_barrel_pile_a": 1, "decor_handcart_a": 1, "decor_lantern_post": 2}, 12, ["c09_kaito", "c08_tetsu", "y11_kame"]),
]


def write_sets():
    os.makedirs("data/sets", exist_ok=True)
    for sid, name, pieces, bonus, draws in SETS:
        d = "{" + ", ".join(f'"{k}": {v}' for k, v in pieces.items()) + "}"
        dr = ", ".join(f'"{c}"' for c in draws)
        open(f"data/sets/{sid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="DecorSetData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/customers/decor_set_data.gd" id="1_s"]

[resource]
script = ExtResource("1_s")
id = &"{sid}"
display_name = "{name}"
pieces = {d}
atmosphere_bonus = {bonus}
draws = PackedStringArray({dr})
''')
    print(len(SETS), "sets")


if __name__ == "__main__":
    write_sets()
