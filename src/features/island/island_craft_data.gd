class_name IslandCraftData
extends Resource
## D1378: a souvenir the island workshop makes from island goods (IslandTown): what it takes and how long (UTC).

@export var id: StringName = &""              # the souvenir's item id
@export var order: int = 0
@export var count: int = 1
@export var inputs: Dictionary = {}           # good id -> how many
@export var seconds: int = 1800
@export var opens_after: String = ""          # the island project that teaches it ("" from the start)
