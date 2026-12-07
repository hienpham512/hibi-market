class_name PlaceBase
extends LookDev
## One of the two places (docs/world.md: the farm on the hill, the market on the water), built on the look-dev world
## (sky, sun, grass, lantern light, camera) from a PlaceLayout: its pieces and its buildings at any level.
## MarketBase and FarmBase add what is their own (the river and visitors; the stream and farm life).

## Where the depth fog starts and is full (metres from the camera).
const FOG_BEGIN: float = 70.0
const FOG_END: float = 460.0

## The layout's path (set by the place).
var layout_path: String = ""
var camera_limits_path: String = ""
var layout: PlaceLayout
## building id -> its model node.
var building_nodes: Dictionary = {}


func _ready() -> void:
	layout = load(layout_path) as PlaceLayout if not layout_path.is_empty() else null
	super._ready()
	if layout != null and not layout.streets.is_empty():
		var rects: Array[Vector4] = []
		for r: Rect2 in layout.streets:
			rects.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"streets", rects)
		ground_material.set_shader_parameter(&"street_count", mini(rects.size(), 32))
	if terrain != null:  # (a big world: clear near, misty mountains far away; the camera over the hills)
		camera.ground_height = terrain.height
		var env: Environment = world_environment.environment
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = FOG_BEGIN
		env.fog_depth_end = FOG_END
		env.fog_depth_curve = 1.3
		lighting.depth_fog = true
		lighting.apply_now()


func _build_props() -> Array[Vector3]:
	var glows: Array[Vector3] = []
	glows.append_array(_build_place())
	_grow_forest()
	_build_backdrop()
	if layout == null:
		push_warning("%s: no layout at %s" % [name, layout_path])
		return glows
	for piece: PlacePiece in layout.pieces:
		var at: Transform3D = piece.transform()
		if terrain != null and is_zero_approx(piece.position.y):  # (on the land: its real height)
			at.origin.y = terrain.height(at.origin.x, at.origin.z)
		glows.append_array(_place_scene(piece.model, at, "Piece"))
	for slot: BuildingSlot in layout.buildings:
		glows.append_array(_build_building(slot))
	return glows


## What the place builds before its layout (the market's river, the farm's stream). Returns glowing parts.
func _build_place() -> Array[Vector3]:
	return []


## Far mountain ranges around the place (none without a terrain); the place may open a gap toward its sea.
func _build_backdrop() -> void:
	if terrain == null:
		return
	var backdrop := WorldBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.centre = terrain.centre
	_shape_backdrop(backdrop)
	add_child(backdrop)
	backdrop.build()


## A place's own touches on its far mountains (its sea gap, its volcano).
func _shape_backdrop(_backdrop: WorldBackdrop) -> void:
	pass


## Forests over the place's terrain (none without one), kept off the layout's areas.
func _grow_forest() -> void:
	if terrain == null:
		return
	var forest := WorldForest.new()
	forest.name = "Forest"
	for r: Rect2 in _no_grass():
		forest.keep_clear.append(r.grow(6.0))
	add_child(forest)
	forest.grow(terrain, WATER_LEVEL)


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
	var was: int = slot.level
	slot.level = clampi(at_level, 1, slot.levels.size())
	var old: Node3D = building_nodes.get(id) as Node3D
	if old != null:
		old.queue_free()
	_build_building(slot)
	if slot.level > was:  # (the upgrade moment: light, sparkles, the building springs up)
		var effect := UpgradeEffect.new()
		effect.building = building_nodes[id] as Node3D
		effect.size = _size_of(effect.building)
		effect.position = effect.building.position
		add_child(effect)
	return slot.level


## A model's size (its meshes' bounds, world units).
static func _size_of(node: Node3D) -> Vector3:
	var box := AABB()
	var first: bool = true
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var b: AABB = mesh.get_aabb()
		b = node.global_transform.affine_inverse() * mesh.global_transform * b
		box = b if first else box.merge(b)
		first = false
	return box.size if not first else Vector3(3, 4, 3)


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
