class_name TreeData
extends Resource
## An orchard tree (game-flow.md v3 section 6, world.md 4.2; D89): its sapling's price and level, how long until its
## first fruit, how long it takes to bear again after each picking, how many fruit each time, its model. Data only
## (data/orchard/<id>.tres, written by tools/data/economy_data.py).

@export var id: StringName = &""
@export var display_name: String = ""
@export var fruit: StringName = &""
@export var sapling_cost: int = 60
@export var unlock_level: int = 2
@export var first_seconds: int = 300
@export var regrow_seconds: int = 180
@export var fruit_count: int = 4
@export var model: String = ""
## Polish-03 #17–18: what kind of plant it is (fruit_tree, flowering_tree, bush, tea, bamboo, banana, flower) and the
## care it may need after a harvest before it bears again (water, worms, prune, clear_shoots).
@export var kind: String = "fruit_tree"
@export var care: StringName = &"worms"
## D583 (the owner: "the bamboo grove can also give bamboo"): a second thing each picking gives, and how many.
@export var also: StringName = &""
@export var also_count: int = 0
