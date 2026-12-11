#!/usr/bin/env python3
"""Writes data/skills/<id>.tres (SkillData, polish-03 #24): six branches of three tiers. Each Town level gives one
point (from level 2); a tier needs the one before it. Effects (MarketRules.skill_bonus), by how much. Balance here.

  python3 tools/data/skills_data.py
"""
import os

# branch, icon, [(name, description, effect, amount)] for tiers 1..3
BRANCHES = [
    ("farming", "sickle", [
        ("Green thumb", "Crops grow 10% faster.", "crop_speed", 0.10),
        ("Rich soil", "Crops grow 15% faster still.", "crop_speed", 0.15),
        ("Master farmer", "Crops grow 25% faster still.", "crop_speed", 0.25)]),
    ("orchard", "sapling", [
        ("Pruner", "Trees and bushes fruit 10% faster.", "fruit_speed", 0.10),
        ("Grafter", "Trees and bushes fruit 15% faster still.", "fruit_speed", 0.15),
        ("Orchard keeper's eye", "Trees and bushes fruit 25% faster still.", "fruit_speed", 0.25)]),
    ("animals", "egg", [
        ("Gentle hands", "Animals are ready 10% sooner after eating.", "animal_speed", 0.10),
        ("Good feed", "Animals are ready 15% sooner still.", "animal_speed", 0.15),
        ("Rancher", "Animals are ready 25% sooner still.", "animal_speed", 0.25)]),
    ("market", "shop", [
        ("Warm welcome", "Customers wait 15% longer in line.", "patience", 0.15),
        ("Quick hands", "Every stall serves 20% faster.", "serve_speed", 0.20),
        ("Beloved market", "Customers wait 25% longer still.", "patience", 0.25)]),
    ("crafting", "build", [
        ("Apprentice", "Factories and the craft table work 10% faster.", "craft_speed", 0.10),
        ("Journeyman", "Factories and the craft table work 15% faster still.", "craft_speed", 0.15),
        ("Artisan", "Factories and the craft table work 25% faster still.", "craft_speed", 0.25)]),
    ("gathering", "pickaxe", [
        ("Forager", "20% more from each thing gathered in the forest.", "gather_yield", 0.20),
        ("Careful hands", "Tools last a quarter longer.", "tool_save", 0.25),
        ("Woodsman", "30% more from each thing gathered still.", "gather_yield", 0.30)]),
]
_WORDS = ["Farming", "Orchard", "Animals", "Market", "Crafting", "Gathering"]  # (branch names, translated in the game)


def main():
    out = "data/skills"
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".tres"):
            os.remove(os.path.join(out, f))
    n = 0
    for branch, icon, tiers in BRANCHES:
        for t, (name, desc, effect, amount) in enumerate(tiers, 1):
            sid = f"{branch}_{t}"
            req = f'&"{branch}_{t - 1}"' if t > 1 else '&""'
            lines = ['[gd_resource type="Resource" script_class="SkillData" load_steps=2 format=3]', "",
                     '[ext_resource type="Script" path="res://src/features/skills/skill_data.gd" id="1_s"]', "",
                     "[resource]", 'script = ExtResource("1_s")', f'id = &"{sid}"', f'branch = &"{branch}"', f"tier = {t}",
                     f'display_name = "{name}"', f'description = "{desc}"', f'icon = "{icon}"', f"requires = {req}",
                     f'effect = &"{effect}"', f"amount = {amount}"]
            open(os.path.join(out, sid + ".tres"), "w").write("\n".join(lines) + "\n")
            n += 1
    print(n, "skills")


if __name__ == "__main__":
    main()
