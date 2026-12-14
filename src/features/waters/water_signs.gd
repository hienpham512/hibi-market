class_name WaterSigns
extends Node3D
## D619 (the owner: "the water is not bought yet, like the river, the lake, the sea: you buy land, but water also has
## to be bought, then you are allowed to put things on it; plant the water's sale sign in the water"): in the market and
## on the farm, each water the player has not bought (MarketRules.WATER_ORDER) has a tatefuda notice board standing in
## it, at its point nearest the place's middle, with 水 and its price brushed on it (or the level it opens at); clicking
## it opens the waters to buy (GamePlay.open_waters). A board goes once its water is bought.

const MODEL: String = "res://assets/models/world/tatefuda_rent_a.glb"
const REACH: float = 1.8

var place: PlaceBase
var game: GameState
## Which water a point is in ("river", "lake", "sea" or "").
var water_at: Callable
## Where to look for each water's spot from (the town's or the farm's middle).
var middle: Vector2 = Vector2.ZERO
var signs: Dictionary = {}  # water (or, with parts, a part's id) -> its board
## D640: the market's parts of the water (MarketRules.water_plots): a board for each part not bought, at its middle.
var parts: Dictionary = {}
var _spots: Dictionary = {}  # water -> Vector3 (found once)


func refresh() -> void:
	if not parts.is_empty():
		_refresh_parts()
		return
	for water: String in signs.keys():
		if game.waters_open.has(water):
			(signs[water] as Node3D).queue_free()
			signs.erase(water)
		else:
			_write(signs[water] as Node3D, water)
	for water: String in MarketRules.WATER_ORDER:
		if game.waters_open.has(water) or signs.has(water):
			continue
		var at: Vector3 = _spot(water)
		if at == Vector3.INF:
			continue
		var scene := load(MODEL) as PackedScene
		if scene == null:
			return
		var board: Node3D = scene.instantiate()
		board.name = "WaterSign_%s" % water
		add_child(board)
		board.position = at
		board.rotation.y = atan2(middle.x - at.x, middle.y - at.z)  # (its face toward the place's middle)
		ToonMaterials.apply(board)
		_write(board, water)
		signs[water] = board


func _refresh_parts() -> void:
	for id: String in signs.keys():
		if game.water_plots.has(id):
			(signs[id] as Node3D).queue_free()
			signs.erase(id)
	for id: Variant in parts:
		if game.water_plots.has(String(id)) or signs.has(String(id)):
			continue
		var c: Vector2 = parts[id].centre
		var scene := load(MODEL) as PackedScene
		if scene == null:
			return
		var board: Node3D = scene.instantiate()
		board.name = "WaterSign_%s" % String(id)
		add_child(board)
		board.position = Vector3(c.x, LookDev.WATER_LEVEL - 0.25, c.y)
		board.rotation.y = atan2(middle.x - c.x, middle.y - c.y)
		ToonMaterials.apply(board)
		_write(board, String(parts[id].water))
		signs[String(id)] = board


## The water whose board is at `point`, "" for none.
func sign_at(point: Vector3) -> String:
	for water: String in signs:
		var b := signs[water] as Node3D
		if Vector2(point.x - b.global_position.x, point.z - b.global_position.z).length() < REACH:
			return water
	return ""


## A point in `water`, shallow enough for a board's posts, nearest the middle (sought once over the place's ground).
func _spot(water: String) -> Vector3:
	if _spots.has(water):
		return _spots[water]
	var best := Vector3.INF
	var best_d: float = INF
	var terrain: WorldTerrain = place.terrain
	if terrain == null:
		return best
	var half: Vector2 = terrain.size * 0.5
	var x: float = terrain.centre.x - half.x
	while x < terrain.centre.x + half.x:
		var z: float = terrain.centre.y - half.y
		while z < terrain.centre.y + half.y:
			var h: float = terrain.height(x, z)
			if h < LookDev.WATER_LEVEL - 0.15 and h > LookDev.WATER_LEVEL - 1.6 and String(water_at.call(x, z)) == water:
				var d: float = Vector2(x, z).distance_to(middle)
				if d < best_d:
					best_d = d
					best = Vector3(x, LookDev.WATER_LEVEL - 0.25, z)
			z += 3.0
		x += 3.0
	_spots[water] = best
	return best


func _write(board: Node3D, water: String) -> void:
	for old: Node in board.find_children("Words*", "Label3D", false, false):
		old.queue_free()
	var spec: Array = MarketRules.WATERS[water]
	var open: bool = game.level >= int(spec[0])
	var font: Font = PlaceBase._sign_font()
	for line: Array in [["水", 1.38, 64], [(Money.t("%d銭") % int(spec[1])) if open else (tr("Level %d") % int(spec[0])), 1.12, 40]]:
		var l := Label3D.new()
		l.name = "Words%d" % int(line[2])
		l.text = String(line[0])
		l.font = font
		l.font_size = int(line[2])
		l.pixel_size = 0.0042
		l.modulate = Color(0.16, 0.1, 0.08)
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(0, float(line[1]), 0.06)
		board.add_child(l)
	board.set_meta(&"tooltip", tr("Water for sale") + " · " + tr(String(GamePlay.WATER_NAMES.get(water, water))))
