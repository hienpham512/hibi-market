class_name PlaceLayout
extends Resource
## A place's layout (data/market/*.tres, data/farm/*.tres): its buildings with levels (the market's stores, the
## farm's workshops), its placed pieces, and for the market the street customers walk and the gate they come and go
## by (docs/world.md: the market on the water, the farm on the hill).

@export var buildings: Array[BuildingSlot] = []
@export var pieces: Array[PlacePiece] = []
## The street's packed-earth rectangle (x, z, width, depth), painted on the ground.
@export var street: Rect2 = Rect2()
## The line along the street that customers walk (its z), and where they appear and leave (outside the gate).
@export var walk_z: float = 4.0
@export var gate_point: Vector3 = Vector3.ZERO
@export var camera_start: Vector3 = Vector3.ZERO
## Where no grass grows besides the street (store yards, the gate).
@export var no_grass: Array[Rect2] = []


func building(id: StringName) -> BuildingSlot:
	for s: BuildingSlot in buildings:
		if s.id == id:
			return s
	return null


## The pieces of one kind.
func pieces_of(kind: PlacePiece.Kind) -> Array[PlacePiece]:
	return pieces.filter(func(p: PlacePiece) -> bool: return p.kind == kind)
