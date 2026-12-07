class_name PlaceBase
extends LookDev
## One of the two places (docs/world.md: the farm on the hill, the market on the water), built on the look-dev world
## (sky, sun, grass, lantern light, camera) from a PlaceLayout: its pieces and its buildings at any level.
## MarketBase and FarmBase add what is their own (the river and visitors; the stream and farm life).

## The layout's path (set by the place).
var layout_path: String = ""
var camera_limits_path: String = ""
var layout: PlaceLayout
## building id -> its model node.
var building_nodes: Dictionary = {}


func _ready() -> void:
	layout = load(layout_path) as PlaceLayout if not layout_path.is_empty() else null
	super._ready()


func _build_props() -> Array[Vector3]:
	var glows: Array[Vector3] = []
	glows.append_array(_build_place())
	if layout == null:
		push_warning("%s: no layout at %s" % [name, layout_path])
		return glows
	for piece: PlacePiece in layout.pieces:
		glows.append_array(_place_scene(piece.model, piece.transform(), "Piece"))
	for slot: BuildingSlot in layout.buildings:
		glows.append_array(_build_building(slot))
	return glows


## What the place builds before its layout (the market's river, the farm's stream). Returns glowing parts.
func _build_place() -> Array[Vector3]:
	return []


func _camera_limits() -> CameraLimits:
	return load(camera_limits_path) as CameraLimits if not camera_limits_path.is_empty() else null


func _camera_start() -> Vector3:
	return layout.camera_start if layout != null else Vector3.ZERO


func _no_grass() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if layout != null:
		if layout.street.has_area():
			out.append(layout.street.grow(0.2))
		out.append_array(layout.no_grass)
	return out


## Shows a building at another level (a preview: upgrades are Milestone 2 gameplay). Returns the level shown.
func set_building_level(id: StringName, at_level: int) -> int:
	var slot: BuildingSlot = layout.building(id) if layout != null else null
	if slot == null:
		return 0
	slot.level = clampi(at_level, 1, slot.levels.size())
	var old: Node3D = building_nodes.get(id) as Node3D
	if old != null:
		old.queue_free()
	_build_building(slot)
	return slot.level


func _build_building(slot: BuildingSlot) -> Array[Vector3]:
	var model: Node3D = null
	var glows: Array[Vector3] = _place_scene(slot.model_for(slot.level), slot.transform_for(slot.level), "Building_%s" % slot.id)
	model = get_child(get_child_count() - 1) as Node3D
	building_nodes[slot.id] = model
	return glows


## Places a model with the toon look; returns its glowing parts.
func _place_scene(scene: PackedScene, at: Transform3D, node_name: String) -> Array[Vector3]:
	if scene == null:
		return []
	var model: Node3D = scene.instantiate()
	model.name = node_name
	add_child(model)
	model.transform = at
	return ToonMaterials.apply(model)


## Is it night now (spirits at the market, the farm asleep)?
func is_night() -> bool:
	var h: float = lighting.hour()
	return h >= 19.0 or h < 5.0
