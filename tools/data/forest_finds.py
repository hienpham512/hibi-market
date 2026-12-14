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
# Polish-03 #16 (the owner: "remove every remaining pick-up spot; forest resources are the trees, rocks, plants and
# animals themselves; the right tool gathers from them, then each has a UTC cooldown"): each group is a kind of thing
# standing in the forest, gathered with its own tool (#15): trees and bamboo the saw, rocks the pickaxe, herbs the
# sickle, mushrooms and berries the basket, shoots and clay the shovel, insects the bug net, small animals the trap.
A = "res://assets/models/animals/"
MODELS = {"wild_hare": "res://assets/models/world/hare_a.glb", "squirrel": A + "squirrel_a.glb", "tanuki": A + "tanuki_a.glb",
          "red_fox": A + "fox_a.glb", "sika_deer": A + "deer_a.glb", "bell_cricket": A + "bug_cricket_a.glb",
          "rhinoceros_beetle": A + "bug_beetle_a.glb", "stag_beetle": A + "bug_beetle_a.glb", "firefly": A + "bug_firefly_a.glb",
          "jewel_beetle": A + "bug_beetle_a.glb", "emperor_butterfly": A + "bug_swallowtail_a.glb",
          "wild_duck": A + "a05_duck.glb", "grey_heron": A + "a06_heron.glb"}
FINDS = [
    ("forest_tree", "Forest tree", "tree", "tool_saw", "wood", (2, 3), 0),
    ("old_cedar", "Old cedar", "tree", "tool_saw", "wood", (4, 6), 1),
    ("bamboo_stand", "Bamboo grove", "bamboo", "tool_saw", "bamboo", (2, 3), 0),
    ("rocks", "Rocks", "rock", "tool_pickaxe", "stone", (2, 3), 0),
    ("mossy_rock", "Mossy rock", "rock", "tool_pickaxe", "koke", (1, 2), 1),
    ("iron_vein", "Iron vein", "rock", "tool_pickaxe", "iron_ore", (1, 2), 2),
    ("yomogi_patch", "Yomogi patch", "herb", "tool_sickle", "yomogi", (2, 3), 0),
    ("mulberry_bush", "Wild mulberries", "forage", "tool_basket", "kuwa", (2, 3), 0),
    ("matsutake_ring", "Matsutake ring", "forage", "tool_basket", "matsutake", (1, 2), 2),
    ("bamboo_shoots", "Bamboo shoots", "dig", "tool_shovel", "bamboo_shoot", (1, 2), 0),
    ("clay_bank", "Clay bank", "dig", "tool_shovel", "clay", (2, 3), 1),
    ("wild_hare", "Wild hare", "animal", "tool_trap", "hare", (1, 1), 1),
    # polish-04 #22 (the owner: "more wild animal kinds in the forest and the mountain, with rarity ranks"): caught with
    # the trap and let go: a tuft of fur (wool), or the nuts a squirrel was carrying
    ("squirrel", "Squirrel", "animal", "tool_trap", "chestnut", (1, 2), 0),
    ("tanuki", "Tanuki", "animal", "tool_trap", "wool", (1, 1), 2),
    ("red_fox", "Red fox", "animal", "tool_trap", "wool", (1, 2), 3),
    ("sika_deer", "Sika deer", "animal", "tool_trap", "wool", (2, 3), 4),
    ("bell_cricket", "Bell cricket", "critter", "net", "suzumushi", (1, 1), 0),
    ("rhinoceros_beetle", "Rhinoceros beetle", "critter", "net", "kabutomushi", (1, 1), 1),
    ("stag_beetle", "Stag beetle", "critter", "net", "kuwagata", (1, 1), 2),
    ("firefly", "Firefly", "critter", "net", "hotaru", (1, 1), 3),
    ("jewel_beetle", "Jewel beetle", "critter", "net", "tamamushi", (1, 1), 4),
    ("emperor_butterfly", "Emperor butterfly", "critter", "net", "oomurasaki", (1, 1), 5),
    # D514 (the owner: "a lake in the woods for animal traps"): only ever in a trap at the woods' lake (group "lake")
    ("wild_duck", "Wild duck", "lake", "tool_trap", "duck_egg", (1, 1), 1),
    ("grey_heron", "Grey heron", "lake", "tool_trap", "wool", (1, 1), 3),
    # D515 (the owner: "trees, flowers, bushes, bees with fruit as well, to harvest"): the woods' wild ones
    ("wild_persimmon", "Wild persimmon", "fruit_persimmon", "tool_basket", "persimmon", (3, 5), 0),
    ("wild_ume", "Wild ume", "fruit_ume", "tool_basket", "ume", (3, 5), 1),
    ("wild_yuzu", "Wild yuzu", "fruit_yuzu", "tool_basket", "yuzu", (2, 4), 2),
    ("wild_peach", "Wild peach", "fruit_peach", "tool_basket", "momo", (2, 3), 3),
    ("wild_blueberries", "Wild blueberries", "berry_blueberry", "tool_basket", "blueberry", (3, 6), 0),
    ("wild_yusura", "Wild yusura", "berry_yusura", "tool_basket", "yusura", (3, 5), 1),
    ("wild_hydrangea", "Wild hydrangea", "flower_ajisai", "tool_sickle", "ajisai", (2, 4), 1),
    ("wild_kiku", "Wild chrysanthemum", "flower_kiku", "tool_sickle", "kiku", (2, 4), 1),
    ("wild_hive", "Wild bees' nest", "wild_hive", "tool_basket", "honey", (1, 3), 2),
    ("wild_honeycomb", "Old bees' nest", "wild_hive", "tool_basket", "honeycomb", (1, 2), 3),
]


# D599 (the owner: "picking the stones can also give iron or clay"): one more thing a find may give, with its chance.
EXTRAS = {"rocks": {"iron_ore": 0.12, "clay": 0.18}}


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
                 f"tier = {tier}", f"respawn_seconds = {RESPAWN[tier]}", f"weight = {float(SHARE[tier])}",
                 f'model = "{MODELS.get(fid, "")}"']
        if fid in EXTRAS:  # (D599)
            lines.append("extras = {" + ", ".join(f'"{k}": {v}' for k, v in EXTRAS[fid].items()) + "}")
        open(os.path.join(out, fid + ".tres"), "w").write("\n".join(lines) + "\n")
    print(len(FINDS), "forest finds")


if __name__ == "__main__":
    main()
