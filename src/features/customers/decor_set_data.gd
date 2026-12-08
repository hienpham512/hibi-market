class_name DecorSetData
extends Resource
## A decoration set (game-flow.md v3 section 11; D91): the pieces it needs (piece id -> how many) placed in the
## market; once complete, its atmosphere bonus and a strong draw (×3) for its customers. Data only (data/sets).

@export var id: StringName = &""
@export var display_name: String = ""
@export var pieces: Dictionary = {}
@export var atmosphere_bonus: int = 10
@export var draws: PackedStringArray = PackedStringArray()
