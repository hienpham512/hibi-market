class_name FarmBuildingData
extends Resource
## Polish-03 #14, #19–20 (the owner: "factories and animal pens are bought in Tama's store and placed with build mode;
## more pens and more farm factories, all in data"): one of the farm's buildings: a workshop (its recipes are the
## recipes whose workshop is this id, data/recipes) or an animal pen. Data only (data/farm_buildings/<id>.tres,
## written by tools/data/farm_buildings.py). MarketRules.FARM_BUILD and ANIMALS are read from these.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export_enum("workshop", "pen") var kind: String = "workshop"
@export var cost: int = 300
@export var unlock_level: int = 1
## Its models by level (a workshop: three levels; a pen: one).
@export var models: Array[String] = []
@export var icon: String = ""
## D894 (the owner: "the cow barn is too big"): the model's size on the farm (1 as made), the same in hand and placed.
@export var model_scale: float = 1.0
@export_group("Pen")
@export var feed: StringName = &""          # what its animals eat (a good, often from the feed mill)
@export var product: StringName = &""       # what they give
@export var seconds: int = 300              # how long after eating
@export var caps: Array[int] = [2, 4, 6]    # how many animals at each pen size
@export var expand: Array[Vector2i] = []    # a bigger pen: (coins, level) each step
@export var animal_price: int = 150         # the next animal (each one 25% dearer)
@export var xp: int = 2                     # a collect's experience
@export var animal_model: String = ""       # one animal, walking in its pen
@export var animal_name: String = ""        # "A chicken": buying one more
@export var bigger_name: String = ""        # "Bigger coop": the next pen size
