#!/usr/bin/env python3
"""Writes data/weather_rules/<id>.tres (WeatherRuleData, polish-02 #39): how each weather changes how customers eat and
what they want. Balance here; the .tres files are rewritten by this script.

  python3 tools/data/weather_rules.py
"""
import os

COVER = ["covered"]
SHADE = ["covered", "shade", "cool"]
WARM = ["covered", "warm"]

RULES = [
    dict(id="rain", title="Rain", kinds=["RAIN"], open_seats=False, shelter_tags=COVER, carry_chance=0.15,
         helpers=["umbrella", "sento", "noodle"], helper_carry=0.55, patience=0.6, eat_time=1.0,
         wanted=["udon", "kitsune_udon", "tsukimi_udon", "houtou", "clam_soup", "green_tea", "hojicha"],
         tips=["Open seats can't be used in the rain: customers with an umbrella still eat outside.",
               "An umbrella shop in town means more customers carry one.",
               "Covered rest places (a rest pavilion) keep the others waiting longer.",
               "Hot noodles, soups and tea sell for more."]),
    dict(id="snow", title="Snow", kinds=["SNOW"], open_seats=False, shelter_tags=WARM, carry_chance=0.1,
         helpers=["oden", "sento", "izakaya", "sake"], helper_carry=0.35, patience=0.7, eat_time=1.0,
         wanted=["houtou", "udon", "tsukimi_udon", "clam_soup", "hojicha", "imo_yokan", "sweet_potato"],
         tips=["Open seats are under snow: customers want covered or warm places to eat.",
               "Warm food and drinks sell for more: noodles, soups, roasted tea.",
               "Oden, the bathhouse and the izakaya are busier."]),
    dict(id="cold", title="Cold", kinds=["CLEAR", "CLOUDY", "RAIN", "PETALS", "LEAVES"], temp_max=5, shelter_tags=WARM,
         helpers=["oden", "tea_store", "sento"], helper_carry=0.0, patience=0.8, eat_time=0.85,
         wanted=["hojicha", "green_tea", "udon", "clam_soup", "sweet_potato"],
         tips=["It is cold: customers eat quickly and leave sooner unless they sit somewhere covered or warm.",
               "Warm drinks and hot food sell for more."]),
    dict(id="hot", title="Hot", kinds=["CLEAR", "CLOUDY"], temp_min=27, shelter_tags=SHADE, carry_chance=0.1,
         helpers=["fans_kites", "goldfish", "masks"], helper_carry=0.5, patience=0.7, eat_time=0.7,
         wanted=["kakigori", "matcha_latte", "purin", "watermelon", "cucumber"],
         tips=["It is hot: customers want shade, and seats by the water.",
               "Without shade or a fan they eat faster and leave sooner.",
               "A fan and kite stall in town means more customers carry a fan.",
               "Shaved ice and cool sweets sell for more."]),
    dict(id="wind", title="Wind", kinds=["CLEAR", "CLOUDY", "PETALS", "LEAVES"], heavy_only=True, light_seats=False,
         shelter_tags=["covered"], patience=0.9, eat_time=0.9,
         tips=["It is windy: light seats and parasols can't be used.",
               "Customers look for a bench or a covered place to eat."]),
    dict(id="blossom", title="Blossom breeze", kinds=["PETALS"],
         wanted=["dango", "ichigo_daifuku", "matcha", "onigiri", "strawberry", "sesame_tea"],
         helpers=["dango_cafe", "sake", "flowers"],
         tips=["Petals in the air: dango, strawberry sweets and matcha sell for more."]),
    dict(id="autumn_leaves", title="Falling leaves", kinds=["LEAVES"],
         wanted=["sweet_potato", "imo_yokan", "kabocha", "persimmon", "senbei", "mikan"],
         helpers=["yakitori", "tea_store", "pottery"],
         tips=["Falling leaves: roasted sweet potato, persimmons and rice crackers sell for more."]),
]


def arr(v):
    return "PackedStringArray(" + ", ".join(f'"{x}"' for x in v) + ")"


def main():
    out_dir = "data/weather_rules"
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        if f.endswith(".tres"):
            os.remove(os.path.join(out_dir, f))
    words = []
    for r in RULES:
        lines = ['[gd_resource type="Resource" script_class="WeatherRuleData" load_steps=2 format=3]', "",
                 '[ext_resource type="Script" path="res://src/world/weather/weather_rule_data.gd" id="1_w"]', "",
                 "[resource]", 'script = ExtResource("1_w")', f'id = &"{r["id"]}"', f'title = "{r["title"]}"',
                 f'kinds = {arr(r.get("kinds", []))}']
        for key in ("heavy_only", "open_seats", "light_seats"):
            if key in r:
                lines.append(f"{key} = {'true' if r[key] else 'false'}")
        for key in ("temp_min", "temp_max"):
            if key in r:
                lines.append(f"{key} = {r[key]}")
        for key in ("carry_chance", "helper_carry", "patience", "eat_time"):
            if key in r:
                lines.append(f"{key} = {float(r[key])}")
        for key in ("shelter_tags", "helpers", "wanted", "tips"):
            if r.get(key):
                lines.append(f"{key} = {arr(r[key])}")
        open(os.path.join(out_dir, r["id"] + ".tres"), "w").write("\n".join(lines) + "\n")
        words.append(r["title"])
        words.extend(r.get("tips", []))
    print(f"{len(RULES)} weather rules")


if __name__ == "__main__":
    main()
