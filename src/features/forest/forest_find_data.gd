class_name ForestFindData
extends Resource
## Polish-02 #31 (the owner: "no collect points: the player buys tools from Tama's store (clearing tool for trees, rocks
## and bushes; the net for animals) and uses them in the forest; more kinds of animals and materials, each with a
## rarity rank; everything goes to storage; respawn on UTC timers"): one thing found in the forest
## (data/forest/finds/<id>.tres, written by tools/data/forest_finds.py). Each forest spot belongs to a `group` (what
## stands there: a fallen branch, rocks, bamboo, plants, an old tree for the animals); when a spot grows back, the rules
## draw which of its group's finds is there now, rarer ones less often (rarity.md's shares).

@export var id: StringName = &""
@export var display_name: String = ""
@export var group: StringName = &""          # wood, stone, bamboo, plant, critter
@export var tool: StringName = &"cleaning_tool"  # the farm item needed (cleaning_tool, net)
@export var item: StringName = &""           # what it gives (to the storehouse)
@export var amount: Vector2i = Vector2i(1, 1)  # how many, from .. to
@export var tier: RarityTier.Tier = RarityTier.Tier.COMMON
@export var respawn_seconds: int = 600       # how long the spot takes to grow back after it
@export var weight: float = 50.0             # its share among its group's finds
## Polish-04 #22: what stands at its spot while it is there (an animal or a bug, assets/models/animals), "" for the
## spot's own model.
@export var model: String = ""
## D599 (the owner: "picking the stones in the forest and on the mountain can also give iron or clay"): one more thing
## it may give with what it gives: item id -> chance (0..1); at most one of them a time.
@export var extras: Dictionary = {}
