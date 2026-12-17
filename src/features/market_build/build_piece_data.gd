class_name BuildPieceData
extends Resource
## A piece the player places on the market's grid (D75, game-flow.md section 9.2): a ground or path tile, a water-edge
## tile, a bridge, a stall, a store, a restaurant, a boat stall, a home, a service or a decoration. Data only
## (data/build/<id>.tres, written by tools/data/build_pieces.py); the rules in MarketGrid read it.

enum Category { GROUND, WATER_EDGE, BRIDGE, STALL, STORE, RESTAURANT, BOAT, HOME, SERVICE, DECORATION, RUIN }

@export var id: StringName = &""
@export var display_name: String = ""
@export var category: Category = Category.DECORATION
## Footprint in grid cells (2 m), before turning: x across, y deep (the front is the +y side).
@export var size: Vector2i = Vector2i.ONE
## D795 (the owner: "the town hall is too big, the land office and the pharmacy too"): the model drawn this much
## smaller (or larger) than it was made, its footprint (`size`) fitted to match.
@export var model_scale: float = 1.0
## The model for each level (res:// paths); one for most pieces.
@export var models: PackedStringArray = PackedStringArray()
@export var cost: int = 10
@export var unlock_level: int = 1
## Which fixed cells it may cover: "land", "shore", "shallow", "deep" (bridges: the ends on land, the middle any).
@export var cells: PackedStringArray = PackedStringArray(["land"])
## People walk on it (paths, boardwalks, piers, bridges).
@export var walkable: bool = false
## Its front must touch a walkable cell (stalls, stores, restaurants, homes, services).
@export var needs_path: bool = false
## A bridge: both ends on land or shore, the middle over water.
@export var bridge: bool = false
## A ground tile: a flat layer under other pieces' feet (does not block decorations from standing on it? no: one per cell).
@export var ground: bool = false
## The town building it acts as (TownBuildingData id: a shop that sells, a home with residents, an attraction).
@export var town: StringName = &""
@export var atmosphere: int = 0
## D216: who works there and stands at its front by day (a cast id), &"" nobody (the pharmacy: Midori-sensei).
@export var keeper: StringName = &""
## Attraction tags (D91): lantern, water, flowers, shrine, fox, cats, festive, calm, sweets, nature, moon, snow.
@export var tags: PackedStringArray = PackedStringArray()
## A water that must be open first (river, lake, sea: D92), "" none.
@export var needs_water: String = ""
@export var icon: String = ""
## Placed by the game (the story's ruins, the old road): never moved or stored.
@export var fixed: bool = false
## Lifted to the water's surface (piers, boardwalks, boat stalls over water).
@export var on_water: bool = false
## Painted into the ground instead of a model (the owner: "square tiles look unnatural"): the ground shader's paving
## kind (0 earth, 1 stone, 2 brick, 3 cobbles, 4 gravel, 5 plaza stones); -2 natural grass (nothing drawn); -1 a model.
@export var paint: int = -1
## Polish-01 item 39: the surfaces this piece may sit on ("ground", "path", "water", "rim", "deck", "rail", "wall",
## "counter", "fence_top"), and, for a host, its surfaces and how many pieces each holds ({surface: slots}).
@export var sits_on: PackedStringArray = PackedStringArray(["ground"])
@export var surfaces: Dictionary = {}


## The footprint's cells for a turn (0..3, 90° steps), with `at` its first corner.
## The owner (11 Dec: "the footprint is too large: the player can place very few things"): a small decoration (one
## cell, not a host, not a floor or path) takes a quarter of a cell, so four fit on one (MarketGrid.quarter_at).
func is_small() -> bool:
	return category == Category.DECORATION and size == Vector2i.ONE and surfaces.is_empty() and not ground and not walkable \
		and not fixed and not on_water


## Polish-02 #1 (the owner: "every footprint hugs the visible base of its model; two items side by side with no gap"):
## the model's visible base in metres (measured by tools/data/measure_bases.gd into tools/data/piece_bases.json, written
## here by build_pieces.py). Standing pieces sit on a 1 m half-cell grid (MarketGrid.HALF) and take the half-cells their
## base needs; ground tiles, paths, bridges, water edges, boats and the old town keep whole 2 m cells.
@export var base: Vector2 = Vector2.ZERO


## Does it stand on the half-cell grid (polish-02 #1)?
func half() -> bool:
	return not ground and not walkable and not bridge and not fixed and not on_water \
		and category in [Category.STALL, Category.STORE, Category.RESTAURANT, Category.HOME, Category.SERVICE, Category.DECORATION]


## Its size in half-cells for a turn: a small decoration one; else its visible base rounded up (never more than its
## old whole cells).
func hsize(turn: int) -> Vector2i:
	var s: Vector2i = size * 2
	if is_small():
		s = Vector2i.ONE
	elif base != Vector2.ZERO:
		var b: Vector2 = base * model_scale  # (D795: the model as drawn)
		s = Vector2i(clampi(ceili(b.x - 0.15), 1, size.x * 2), clampi(ceili(b.y - 0.15), 1, size.y * 2))
	return s if turn % 2 == 0 else Vector2i(s.y, s.x)


## The half-cells it takes with `hc` its first corner.
func hfoot(hc: Vector2i, turn: int) -> Array[Vector2i]:
	var s: Vector2i = hsize(turn)
	var out: Array[Vector2i] = []
	for y: int in s.y:
		for x: int in s.x:
			out.append(hc + Vector2i(x, y))
	return out


## The half-cells just in front (turn 0: the row past +y), like front_cells.
func hfront(hc: Vector2i, turn: int) -> Array[Vector2i]:
	var s: Vector2i = hsize(turn)
	var out: Array[Vector2i] = []
	match turn % 4:
		0:
			for x: int in s.x:
				out.append(hc + Vector2i(x, s.y))
		1:
			for y: int in s.y:
				out.append(hc + Vector2i(-1, y))
		2:
			for x: int in s.x:
				out.append(hc + Vector2i(x, -1))
		3:
			for y: int in s.y:
				out.append(hc + Vector2i(s.x, y))
	return out


func footprint(at: Vector2i, turn: int) -> Array[Vector2i]:
	var s: Vector2i = size if turn % 2 == 0 else Vector2i(size.y, size.x)
	var out: Array[Vector2i] = []
	for y: int in s.y:
		for x: int in s.x:
			out.append(at + Vector2i(x, y))
	return out


func turned_size(turn: int) -> Vector2i:
	return size if turn % 2 == 0 else Vector2i(size.y, size.x)


## The cells just in front (the side people come from): for turn 0 the row past +y; turned with the piece.
func front_cells(at: Vector2i, turn: int) -> Array[Vector2i]:
	var s: Vector2i = turned_size(turn)
	var out: Array[Vector2i] = []
	match turn % 4:
		0:
			for x: int in s.x:
				out.append(at + Vector2i(x, s.y))
		1:
			for y: int in s.y:
				out.append(at + Vector2i(-1, y))
		2:
			for x: int in s.x:
				out.append(at + Vector2i(x, -1))
		3:
			for y: int in s.y:
				out.append(at + Vector2i(s.x, y))
	return out
