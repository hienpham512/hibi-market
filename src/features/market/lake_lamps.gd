class_name LakeLamps
extends Node3D
## D255 (the owner: "lamps by the lake so the lakeside isn't dark at night"): lantern posts along the lake's shore,
## a post every SPACING metres on the dry shore cells round the water north of the town. Their lanterns are glowing
## parts like any other (glow_points): RichLight gives the few nearest a real light (its pool, within the budget) and
## every one a cheap warm disc on the ground, and their glow shows in the water. Kept off placed pieces; built once.

const MODEL: String = "res://assets/models/world/town_lantern_post.glb"
const SPACING: float = 9.0
const MAX_LAMPS: int = 18
## The lake: the water north of the town (world z below this), and its rough box.
const LAKE_BOX: Rect2 = Rect2(-60.0, -100.0, 120.0, 56.0)

var market: MarketBase
var lamps: Array[Node3D] = []


func build() -> void:
	if market == null or market.world == null or market.world.grid == null:
		return
	var scene := load(MODEL) as PackedScene
	if scene == null:
		return
	var grid: MarketGrid = market.world.grid
	var spots: Array[Vector2] = []
	for y: int in MarketGrid.SIZE.y:
		for x: int in MarketGrid.SIZE.x:
			var cell := Vector2i(x, y)
			if grid.kind(cell) != "land" or grid.object_at.has(cell) or grid.ground_at.has(cell):
				continue
			var c: Vector2 = grid.center(cell)
			if not LAKE_BOX.has_point(c) or not _by_water(grid, cell):
				continue
			var far: bool = true
			for s: Vector2 in spots:
				if s.distance_to(c) < SPACING:
					far = false
					break
			if far:
				spots.append(c)
				if spots.size() >= MAX_LAMPS:
					break
		if spots.size() >= MAX_LAMPS:
			break
	for s: Vector2 in spots:
		var post: Node3D = scene.instantiate()
		post.name = "LakeLamp"
		add_child(post)
		var y: float = market.terrain.height(s.x, s.y) if market.terrain != null else 0.0
		post.global_position = Vector3(s.x, y, s.y)
		var glows: Array[Vector3] = ToonMaterials.apply(post)
		MeshMerge.merge(post)
		market.glow_points[post] = glows
		lamps.append(post)


## A land cell with shore or water next to it (the lake's edge).
func _by_water(grid: MarketGrid, cell: Vector2i) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var k: String = grid.kind(cell + d)
		if k == "shore" or k == "shallow":
			return true
	return false
