#!/usr/bin/env python3
"""Writes data/forest/finds/<id>.tres (ForestFindData, polish-02 #31): what the forest's spots hold, by group, with
the tool each needs, what it gives, its rarity tier (rarity.md: Common .. Legendary) and how long the spot takes to
grow back. Shares within a group follow rarity.md (50, 25, 13, 7, 4, 1). Balance here.

  python3 tools/data/forest_finds.py
"""
import os

TIERS = ["COMMON", "UNCOMMON", "RARE", "EPIC", "MYTHIC", "LEGENDARY"]
SHARE = [50, 25, 13, 7, 4, 1]
RESPAWN = [600, 900, 1800, 3600, 7200, 14400]  # (seconds: rarer finds leave their spot empty longer)

# id, name, group, tool, item, (from, to), tier
FINDS = [
    ("fallen_branch", "Fallen branch", "wood", "cleaning_tool", "wood", (2, 3), 0),
    ("old_cedar_log", "Old cedar log", "wood", "cleaning_tool", "wood", (4, 6), 1),
    ("rocks", "Rocks", "stone", "cleaning_tool", "stone", (2, 3), 0),
    ("mossy_rock", "Mossy rock", "stone", "cleaning_tool", "koke", (1, 2), 1),
    ("bamboo_stand", "Bamboo stand", "bamboo", "cleaning_tool", "bamboo", (2, 3), 0),
    ("yomogi_patch", "Yomogi patch", "plant", "cleaning_tool", "yomogi", (2, 3), 0),
    ("matsutake_ring", "Matsutake ring", "plant", "cleaning_tool", "matsutake", (1, 2), 2),
    ("bell_cricket", "Bell cricket", "critter", "net", "suzumushi", (1, 1), 0),
    ("rhinoceros_beetle", "Rhinoceros beetle", "critter", "net", "kabutomushi", (1, 1), 1),
    ("stag_beetle", "Stag beetle", "critter", "net", "kuwagata", (1, 1), 2),
    ("firefly", "Firefly", "critter", "net", "hotaru", (1, 1), 3),
    ("jewel_beetle", "Jewel beetle", "critter", "net", "tamamushi", (1, 1), 4),
    ("emperor_butterfly", "Emperor butterfly", "critter", "net", "oomurasaki", (1, 1), 5),
]


def main():
    out = "data/forest/finds"
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".tres"):
            os.remove(os.path.join(out, f))
    for fid, name, group, tool, item, (a, b), tier in FINDS:
        lines = ['[gd_resource type="Resource" script_class="ForestFindData" load_steps=2 format=3]', "",
                 '[ext_resource type="Script" path="res://src/features/forest/forest_find_data.gd" id="1_f"]', "",
                 "[resource]", 'script = ExtResource("1_f")', f'id = &"{fid}"', f'display_name = "{name}"',
                 f'group = &"{group}"', f'tool = &"{tool}"', f'item = &"{item}"', f"amount = Vector2i({a}, {b})",
                 f"tier = {tier}", f"respawn_seconds = {RESPAWN[tier]}", f"weight = {float(SHARE[tier])}"]
        open(os.path.join(out, fid + ".tres"), "w").write("\n".join(lines) + "\n")
    print(len(FINDS), "forest finds")


if __name__ == "__main__":
    main()
