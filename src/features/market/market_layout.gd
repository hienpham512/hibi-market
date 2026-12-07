class_name MarketLayout
extends Resource
## The market's layout (data/market/*.tres): its stores, its placed pieces, the street customers walk and the gate
## they come and go by (docs/world.md: the market on the water, a river street with stores along it).

@export var stores: Array[MarketStoreSlot] = []
@export var pieces: Array[MarketPiece] = []
## The street's packed-earth rectangle (x, z, width, depth), painted on the ground.
@export var street: Rect2 = Rect2()
## The line along the street that customers walk (its z), and where they appear and leave (outside the gate).
@export var walk_z: float = 4.0
@export var gate_point: Vector3 = Vector3.ZERO
@export var camera_start: Vector3 = Vector3.ZERO
## Where no grass grows besides the street (store yards, the gate).
@export var no_grass: Array[Rect2] = []


func store(id: StringName) -> MarketStoreSlot:
	for s: MarketStoreSlot in stores:
		if s.id == id:
			return s
	return null


## The pieces of one kind.
func pieces_of(kind: MarketPiece.Kind) -> Array[MarketPiece]:
	return pieces.filter(func(p: MarketPiece) -> bool: return p.kind == kind)
