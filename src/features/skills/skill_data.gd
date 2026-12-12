class_name SkillData
extends Resource
## One node of a branch's skill tree. Polish-03 #24 (Stardew Valley's professions) → polish-04 #40 (the owner: "a skill
## tree like Diablo 4: nodes linked by lines; a tooltip with name, effect, rank, requirements and what it leads to; 3×
## as many nodes; data-driven; effects applied by the backend"). Data only (data/skills/<id>.tres, written by
## tools/data/skills_data.py).

@export var id: StringName = &""
@export var branch: StringName = &""          # farming, orchard, animals, market, crafting, gathering
@export var tier: int = 1                     # its row in the tree, 1..5
@export var display_name: String = ""
@export var description: String = ""
@export var icon: String = ""
## The first node it hangs from (older code); `requires_any`: any one of these learned opens it.
@export var requires: StringName = &""
@export var requires_any: Array[StringName] = []
## Points already spent in its branch before it opens (deeper nodes need more).
@export var branch_points: int = 0
## Ranks: one point each; the effect adds `amount` a rank.
@export var max_rank: int = 1
## Where it sits in its branch's tree (column 0..2, row 0..4).
@export var grid: Vector2i = Vector2i.ZERO
@export var order: int = 0
## What it changes (MarketRules.skill_bonus): crop_speed, fruit_speed, animal_speed, craft_speed, patience,
## serve_speed, gather_yield, tool_save, sell_bonus, order_bonus, rush_discount, tip_bonus, xp_bonus; by how much a
## rank (0.05: 5%).
@export var effect: StringName = &""
@export var amount: float = 0.1
