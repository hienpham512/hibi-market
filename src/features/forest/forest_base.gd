class_name ForestBase
extends PlaceBase
## The Forest (polish-01 item 26, like Hibi Town's Wildwood): a clearing in the woods above the farm, reached from the
## farm (its plaque at the top, F3). Only gathering here: fallen wood, rocks, bamboo, herbs, mushrooms, and beetles
## with the net (data/forest/forest_base.tres, tools/data/forest_layout.py). Spots grow back (MarketRules.gather_left).

const LAYOUT: String = "res://data/forest/forest_base.tres"
const CAMERA_LIMITS: String = "res://data/camera/forest_camera.tres"
const TERRAIN: String = "res://data/terrain/forest_world.tres"
## The clearing (the forest's own trees stay out of it; its edge is the layout's ring of trees).
const CLEARING: Rect2 = Rect2(-60.0, -48.0, 120.0, 92.0)  # (polish-02 #31: twice as big)


func _init() -> void:
	layout_path = LAYOUT
	camera_limits_path = CAMERA_LIMITS
	place_id = &"forest"


func _terrain() -> WorldTerrain:
	return load(TERRAIN) as WorldTerrain


func _ready() -> void:
	await super._ready()
	if layout != null:  # (the path up the clearing in packed earth; no plaza)
		var r: Rect2 = layout.street
		ground_material.set_shader_parameter(&"street", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"plaza", Vector4(9999.0, 9999.0, 0.01, 0.01))
	if lighting != null:
		lighting.night_lift = DayLighting.NIGHT_LIFT_FARM  # (few lanterns: lighter at night, like the farm)
		_set_air()


## D516 (the owner: "make the woods and the mountain different"): the woods are close and green: lusher colours, a
## green-grey haze, thick mist in the morning (5–10) that thins by noon. (The mountain sets its own: MountainBase.)
func _set_air() -> void:
	lighting.place_saturation = 1.08
	lighting.fog_tint = Color(0.78, 0.88, 0.80, 0.55)
	set_process(true)


var _air_check: float = 0.0


func _process(delta: float) -> void:
	_air_check -= delta
	if _air_check > 0.0 or lighting == null or place_id != &"forest":
		return
	_air_check = 2.0
	var h: float = GameClock.hour()
	var mist: float = 1.0 - clampf(absf(h - 7.0) / 3.0, 0.0, 1.0)  # (most at 7, gone by 10)
	lighting.fog_scale = 1.3 + 2.2 * mist


## Denser woods than the farm's hills, kept off the clearing.
func _grow_forest() -> void:
	if terrain == null:
		return
	var forest := WorldForest.new()
	forest.name = "Forest"
	forest.count = 9000
	forest.keep_clear.append(CLEARING.grow(2.0))
	add_child(forest)
	await forest.grow(terrain, WATER_LEVEL)


func _shape_backdrop(backdrop: WorldBackdrop) -> void:
	backdrop.sea_gap = Vector2.ZERO  # (deep in the hills: no sea)


## Nobody lives in the forest (LookDev's sample people stay out).
func _build_characters() -> void:
	pass
