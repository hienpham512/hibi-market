#!/usr/bin/env python3
"""Writes data/skills/<id>.tres (SkillData). Polish-04 #40 (the owner: "a skill tree like Diablo 4: a visual tree of
nodes linked by lines; hovering a node shows its name, effect, rank, requirements and what it leads to; 3× as many
nodes; data-driven; effects applied by the backend"): six branches of nine nodes (54, was 18), each node with ranks
(a point a rank), linked to the node(s) before it (any one learned opens it) and, deeper in, a number of points spent
in its branch. Effects (MarketRules.skill_bonus: amount per rank). Each Town level gives one point (from level 2).

Layout in a branch: col 0..2, row 0..4 (five rows: 1, 2, 3, 2, 1 nodes). The first three ids keep polish-03's
(<branch>_1.._3: saves that learned them keep them).

  python3 tools/data/skills_data.py
"""
import os

# Each node: (suffix, col, row, name, description (with {v}: the amount per rank as %), effect, amount per rank,
#             max rank, [requires (suffixes)], points in branch needed)
BRANCHES = {
    "farming": ("sickle", [
        ("1", 1, 0, "Green thumb", "Crops grow {v} faster a rank.", "crop_speed", 0.05, 3, [], 0),
        ("2", 0, 1, "Rich soil", "Crops grow {v} faster a rank.", "crop_speed", 0.05, 3, ["1"], 2),
        ("b", 2, 1, "Market gardener", "Crops sell for {v} more a rank.", "sell_bonus", 0.02, 3, ["1"], 2),
        ("3", 0, 2, "Master farmer", "Crops grow {v} faster.", "crop_speed", 0.10, 1, ["2"], 5),
        ("c", 1, 2, "Earthworm friend", "Tools last {v} longer a rank.", "tool_save", 0.05, 2, ["2", "b"], 5),
        ("d", 2, 2, "Harvest songs", "{v} more XP from everything a rank.", "xp_bonus", 0.02, 3, ["b"], 5),
        ("e", 0, 3, "Morning dew", "Crops grow {v} faster a rank.", "crop_speed", 0.05, 2, ["3", "c"], 9),
        ("f", 2, 3, "Farm stand", "Goods sell for {v} more a rank.", "sell_bonus", 0.03, 2, ["c", "d"], 9),
        ("g", 1, 4, "Spirit of the rice", "Crops grow {v} faster.", "crop_speed", 0.15, 1, ["e", "f"], 13),
    ]),
    "orchard": ("sapling", [
        ("1", 1, 0, "Pruner", "Trees and bushes fruit {v} faster a rank.", "fruit_speed", 0.05, 3, [], 0),
        ("2", 0, 1, "Grafter", "Trees and bushes fruit {v} faster a rank.", "fruit_speed", 0.05, 3, ["1"], 2),
        ("b", 2, 1, "Fruit basket", "Fruit sells for {v} more a rank.", "sell_bonus", 0.02, 3, ["1"], 2),
        ("3", 0, 2, "Orchard keeper's eye", "Trees fruit {v} faster.", "fruit_speed", 0.10, 1, ["2"], 5),
        ("c", 1, 2, "Bee friend", "{v} more XP from everything a rank.", "xp_bonus", 0.02, 2, ["2", "b"], 5),
        ("d", 2, 2, "Jam maker", "Factories work {v} faster a rank.", "craft_speed", 0.03, 3, ["b"], 5),
        ("e", 0, 3, "Old roots", "Trees fruit {v} faster a rank.", "fruit_speed", 0.05, 2, ["3", "c"], 9),
        ("f", 2, 3, "Blossom viewing", "Customers wait {v} longer a rank.", "patience", 0.05, 2, ["c", "d"], 9),
        ("g", 1, 4, "Sacred grove", "Trees fruit {v} faster.", "fruit_speed", 0.15, 1, ["e", "f"], 13),
    ]),
    "animals": ("egg", [
        ("1", 1, 0, "Gentle hands", "Animals are ready {v} sooner a rank.", "animal_speed", 0.05, 3, [], 0),
        ("2", 0, 1, "Good feed", "Animals are ready {v} sooner a rank.", "animal_speed", 0.05, 3, ["1"], 2),
        ("b", 2, 1, "Fresh eggs", "Goods sell for {v} more a rank.", "sell_bonus", 0.02, 3, ["1"], 2),
        ("3", 0, 2, "Rancher", "Animals are ready {v} sooner.", "animal_speed", 0.10, 1, ["2"], 5),
        ("c", 1, 2, "Barn cat", "Rush costs {v} less a rank.", "rush_discount", 0.05, 3, ["2", "b"], 5),
        ("d", 2, 2, "Dairy", "Factories work {v} faster a rank.", "craft_speed", 0.03, 3, ["b"], 5),
        ("e", 0, 3, "Shepherd", "Animals are ready {v} sooner a rank.", "animal_speed", 0.05, 2, ["3", "c"], 9),
        ("f", 2, 3, "Petting farm", "{v} more XP from everything a rank.", "xp_bonus", 0.02, 2, ["c", "d"], 9),
        ("g", 1, 4, "Herd spirit", "Animals are ready {v} sooner.", "animal_speed", 0.15, 1, ["e", "f"], 13),
    ]),
    "market": ("shop", [
        ("1", 1, 0, "Warm welcome", "Customers wait {v} longer a rank.", "patience", 0.05, 3, [], 0),
        ("2", 0, 1, "Quick hands", "Every stall serves {v} faster a rank.", "serve_speed", 0.07, 3, ["1"], 2),
        ("b", 2, 1, "Good haggler", "Goods sell for {v} more a rank.", "sell_bonus", 0.02, 3, ["1"], 2),
        ("3", 0, 2, "Beloved market", "Customers wait {v} longer.", "patience", 0.10, 1, ["2"], 5),
        ("c", 1, 2, "Lantern light", "Customers are {v} likelier to leave a tip, a rank.", "tip_bonus", 0.05, 3, ["2", "b"], 5),
        ("d", 2, 2, "Trader's word", "Orders pay {v} more a rank.", "order_bonus", 0.04, 3, ["b"], 5),
        ("e", 0, 3, "Busy street", "Every stall serves {v} faster a rank.", "serve_speed", 0.05, 2, ["3", "c"], 9),
        ("f", 2, 3, "Spirit market", "Customers are {v} likelier to leave a tip, a rank.", "tip_bonus", 0.05, 2, ["c", "d"], 9),
        ("g", 1, 4, "Lantern festival", "Goods sell for {v} more.", "sell_bonus", 0.08, 1, ["e", "f"], 13),
    ]),
    "crafting": ("build", [
        ("1", 1, 0, "Apprentice", "Factories and the craft table work {v} faster a rank.", "craft_speed", 0.05, 3, [], 0),
        ("2", 0, 1, "Journeyman", "Factories work {v} faster a rank.", "craft_speed", 0.05, 3, ["1"], 2),
        ("b", 2, 1, "Tidy workshop", "Rush costs {v} less a rank.", "rush_discount", 0.05, 3, ["1"], 2),
        ("3", 0, 2, "Artisan", "Factories work {v} faster.", "craft_speed", 0.10, 1, ["2"], 5),
        ("c", 1, 2, "Fine finish", "Goods sell for {v} more a rank.", "sell_bonus", 0.02, 3, ["2", "b"], 5),
        ("d", 2, 2, "Order book", "Orders pay {v} more a rank.", "order_bonus", 0.04, 3, ["b"], 5),
        ("e", 0, 3, "Master's tools", "Tools last {v} longer a rank.", "tool_save", 0.08, 2, ["3", "c"], 9),
        ("f", 2, 3, "Guild seal", "{v} more XP from everything a rank.", "xp_bonus", 0.02, 2, ["c", "d"], 9),
        ("g", 1, 4, "Living craft", "Factories work {v} faster.", "craft_speed", 0.15, 1, ["e", "f"], 13),
    ]),
    "gathering": ("pickaxe", [
        ("1", 1, 0, "Forager", "{v} more from each thing gathered a rank.", "gather_yield", 0.10, 3, [], 0),
        ("2", 0, 1, "Careful hands", "Tools last {v} longer a rank.", "tool_save", 0.08, 3, ["1"], 2),
        ("b", 2, 1, "Trail map", "{v} more XP from everything a rank.", "xp_bonus", 0.02, 3, ["1"], 2),
        ("3", 0, 2, "Woodsman", "{v} more from each thing gathered.", "gather_yield", 0.20, 1, ["2"], 5),
        ("c", 1, 2, "Mountain legs", "{v} more from each thing gathered a rank.", "gather_yield", 0.10, 2, ["2", "b"], 5),
        ("d", 2, 2, "Herbalist", "Goods sell for {v} more a rank.", "sell_bonus", 0.02, 3, ["b"], 5),
        ("e", 0, 3, "Steady swing", "Tools last {v} longer a rank.", "tool_save", 0.08, 2, ["3", "c"], 9),
        ("f", 2, 3, "Kind to wild things", "Customers are {v} likelier to leave a tip, a rank.", "tip_bonus", 0.05, 2, ["c", "d"], 9),
        ("g", 1, 4, "Friend of the forest", "{v} more from each thing gathered.", "gather_yield", 0.30, 1, ["e", "f"], 13),
    ]),
}
_WORDS = ["Farming", "Orchard", "Animals", "Market", "Crafting", "Gathering"]  # (branch names, translated in the game)


def esc(s):
    return s.replace('"', '\\"')


def main():
    out = "data/skills"
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".tres"):
            os.remove(os.path.join(out, f))
    n = 0
    order = 0
    for branch, (icon, nodes) in BRANCHES.items():
        for (suf, col, row, name, desc, effect, amount, ranks, req, pts) in nodes:
            sid = f"{branch}_{suf}"
            reqs = ", ".join(f'&"{branch}_{r}"' for r in req)
            text = desc.replace("{v}", f"{int(round(amount * 100))}%")
            tier = 1 + row
            lines = ['[gd_resource type="Resource" script_class="SkillData" load_steps=2 format=3]', "",
                     '[ext_resource type="Script" path="res://src/features/skills/skill_data.gd" id="1_s"]', "",
                     "[resource]", 'script = ExtResource("1_s")', f'id = &"{sid}"', f'branch = &"{branch}"', f"tier = {tier}",
                     f'display_name = "{esc(name)}"', f'description = "{esc(text)}"', f'icon = "{icon}"',
                     f'requires = &"{branch}_{req[0]}"' if req else 'requires = &""',
                     f"requires_any = Array[StringName]([{reqs}])", f"branch_points = {pts}", f"max_rank = {ranks}",
                     f"grid = Vector2i({col}, {row})", f"order = {order}",
                     f'effect = &"{effect}"', f"amount = {amount}"]
            open(os.path.join(out, sid + ".tres"), "w").write("\n".join(lines) + "\n")
            n += 1
            order += 1
    print(n, "skills")


if __name__ == "__main__":
    main()
