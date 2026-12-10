class_name RecipeData
extends Resource
## A workshop recipe (docs/economy.md): ingredients in, one product out, after some seconds. Data only
## (data/recipes/<id>.tres).

@export var id: StringName = &""
@export var workshop: StringName = &""
@export var inputs: Dictionary = {}   # item id -> count
@export var output: StringName = &""
@export var output_count: int = 1
@export var seconds: int = 60
@export var unlock_level: int = 1
## D253: a stall recipe names the town building type that cooks it (its workshop is empty): cooked at the stall from the
## storehouse's ingredients, straight onto its shelf.
@export var stall: StringName = &""
