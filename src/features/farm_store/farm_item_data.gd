class_name FarmItemData
extends Resource
## Something sold at the farm store that isn't a seed or a building (game-flow.md v3 section 7, "Farming items"):
## what it is, its price, the level that unlocks it and what it does. Data only (data/farm_items/<id>.tres).

enum Effect { SPEED_CROP, TRAP, TOOL }  # (TRAP: set at a fishing spot, D99; TOOL: polish-03 #15, worn out after `uses`)

@export var id: StringName = &""
@export var display_name: String = ""
@export var icon: String = ""
@export var price: int = 10
@export var unlock_level: int = 1
@export var effect: Effect = Effect.SPEED_CROP
## SPEED_CROP: the share of a growing crop's remaining time it takes away. TRAP: its wait, in minutes.
@export var amount: float = 0.5
## Polish-03 #15 (the owner: "tools are consumables, not one-time purchases; each tool has a number of uses and is
## bought in stacks"): how many times one tool is used before it wears out (TOOL only).
@export var uses: int = 0
## What it is for, in a few words (its details card and the store).
@export var description: String = ""
