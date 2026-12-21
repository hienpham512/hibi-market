class_name IslandBase
extends ForestBase
## D832 (docs/island.md; the owner: "the island: first unlock the mother ship, the ticket office at the market"): the
## Lighthouse Island, reached by the ship from the market's port once it is chartered (IslandRules). An old fishing
## village round a bay: its places stand where they were, ruined until restored (IslandView), the lighthouse on its
## rocky hill to the north-east. Gathered like the woods (spots "gather:island:<index>", finds in data/island/finds):
## driftwood and sea glass, tide pools (turban shells, urchins, abalone), seaweed (kombu, nori), shore rocks, ashitaba.

const ISLAND_LAYOUT: String = "res://data/island/island_base.tres"
const ISLAND_CAMERA: String = "res://data/camera/island_camera.tres"
const ISLAND_TERRAIN: String = "res://data/terrain/island_world.tres"
const VILLAGE: Rect2 = Rect2(-46.0, -26.0, 82.0, 70.0)

var view: IslandView


func _init() -> void:
	layout_path = ISLAND_LAYOUT
	camera_limits_path = ISLAND_CAMERA
	place_id = &"island"


func _terrain() -> WorldTerrain:
	return load(ISLAND_TERRAIN) as WorldTerrain


func _ready() -> void:
	await super._ready()
	if ground_material != null:  # (sea air: sandier earth, a fresher green)
		ground_material.set_shader_parameter(&"earth", Color(0.82, 0.76, 0.62))
		ground_material.set_shader_parameter(&"earth_dark", Color(0.72, 0.66, 0.54))
	if layout != null and layout.plaza != Vector4.ZERO:  # (D1377: the village square, flagstones)
		ground_material.set_shader_parameter(&"plaza", layout.plaza)
	view = IslandView.new()
	view.name = "IslandView"
	view.place = self
	view.game = game
	add_child(view)
	view.sync()


func _set_air() -> void:
	lighting.place_saturation = 1.04
	lighting.place_brightness = 1.05
	lighting.fog_scale = 0.6
	lighting.fog_tint = Color(0.82, 0.90, 0.96, 0.5)


## Pines on the island's hills, kept off the village and its paths.
func _grow_forest() -> void:
	if terrain == null:
		return
	var forest := WorldForest.new()
	forest.name = "Forest"
	forest.count = 2200
	forest.keep_clear.append(VILLAGE.grow(4.0))
	forest.keep_clear.append(Rect2(24.0, -46.0, 22.0, 20.0))  # (the lighthouse's hill top)
	add_child(forest)
	await forest.grow(terrain, WATER_LEVEL)


func _shape_backdrop(backdrop: WorldBackdrop) -> void:
	backdrop.sea_gap = Vector2(0.0, PI)  # (the open sea all round: far hills only low on the horizon)
