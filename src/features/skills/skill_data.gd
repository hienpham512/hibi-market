class_name SkillData
extends Resource
## Polish-03 #24 (the owner: "a skill system like Stardew Valley's professions: each Town level-up gives a skill point;
## the player picks an upgrade from skill branches; data-driven; the effects applied by the rules"): one skill of a
## branch's tree. Data only (data/skills/<id>.tres, written by tools/data/skills_data.py).

@export var id: StringName = &""
@export var branch: StringName = &""          # farming, orchard, animals, market, crafting, gathering
@export var tier: int = 1                     # 1..3: a tier needs the one before it (`requires`)
@export var display_name: String = ""
@export var description: String = ""
@export var icon: String = ""
@export var requires: StringName = &""
## What it changes (MarketRules.skill_bonus): crop_speed, fruit_speed, animal_speed, craft_speed, patience,
## serve_speed, gather_yield, tool_save; by how much (0.15: 15%).
@export var effect: StringName = &""
@export var amount: float = 0.1
