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
