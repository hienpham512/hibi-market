class_name MountainBase
extends ForestBase
## Polish-03 #39 (docs/mountain.md): the Mountain's first floor, the Foothills: a terrace among steep peaks above the
## woods. Gathered like the Woods (spots "gather:mountain:<index>", finds in data/mountain/finds): rocks and ore veins
## (the pickaxe), herbs (the sickle), mulberries and chestnuts (the basket), serows calmed with goat feed (wool).
## Opens at Town level MarketRules.MOUNTAIN_LEVEL (the world map). Floors 2–5 are a plan, not built.

const MOUNTAIN_LAYOUT: String = "res://data/mountain/mountain_base.tres"
const MOUNTAIN_CAMERA: String = "res://data/camera/mountain_camera.tres"
const MOUNTAIN_TERRAIN: String = "res://data/terrain/mountain_world.tres"
const TERRACE: Rect2 = Rect2(-50.0, -40.0, 100.0, 78.0)


func _init() -> void:
	layout_path = MOUNTAIN_LAYOUT
	camera_limits_path = MOUNTAIN_CAMERA
	place_id = &"mountain"


func _terrain() -> WorldTerrain:
	return load(MOUNTAIN_TERRAIN) as WorldTerrain


func _ready() -> void:
	super._ready()
	if ground_material != null:  # (alpine turf: greyer, cooler greens than the woods, a stony path)
		ground_material.set_shader_parameter(&"grass_light", Color(0.58, 0.64, 0.46))
		ground_material.set_shader_parameter(&"grass_dark", Color(0.44, 0.50, 0.38))
		ground_material.set_shader_parameter(&"earth", Color(0.72, 0.70, 0.64))
		ground_material.set_shader_parameter(&"earth_dark", Color(0.62, 0.60, 0.55))
	if lighting != null:  # (D516: the mountain is open and crisp: clear, cool air, a touch brighter, a little less colour)
		lighting.fog_scale = 0.55
		lighting.fog_tint = Color(0.82, 0.88, 0.98, 0.5)
		lighting.place_saturation = 0.94
		lighting.place_brightness = 1.04


func _set_air() -> void:
	pass  # (its own air, set in _ready)


## Pines on the slopes round the terrace (fewer than the woods: an open mountainside).
func _grow_forest() -> void:
	if terrain == null:
		return
	var forest := WorldForest.new()
	forest.name = "Forest"
	forest.count = 5000
	forest.keep_clear.append(TERRACE.grow(2.0))
	add_child(forest)
	await forest.grow(terrain, WATER_LEVEL)
