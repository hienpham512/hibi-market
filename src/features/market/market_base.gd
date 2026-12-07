class_name MarketBase
extends LookDev
## The market base (Phase C): the river street from data/market/market_base.tres (its three stores at any level, the
## gate, railings, lanterns, benches, trees) in the look-dev world (sky, sun, river, grass, lantern light), with demo
## visitors walking in by the gate, shopping and sitting (MarketVisitors) and a small menu (MarketMenu).
## Not gameplay yet: stores don't sell and levels are a preview (Milestone 2 brings the core loop).
## Keys: [ ] hour, P fast time, 0 live time, 1 2 3 morning / golden hour / night, B the Customer Book.

const LAYOUT: String = "res://data/market/market_base.tres"
const CAMERA_LIMITS: String = "res://data/camera/market_base_camera.tres"
const HOURS: Array[float] = [9.0, 17.2, 21.5]

var layout: MarketLayout
## store id -> its model node.
var store_nodes: Dictionary = {}
var visitors: MarketVisitors
var menu: MarketMenu


func _ready() -> void:
	layout = load(LAYOUT) as MarketLayout
	super._ready()
	if layout != null:
		var r: Rect2 = layout.street
		ground_material.set_shader_parameter(&"street", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"plaza", Vector4(0, 0, 0.001, 0.001))
	menu = MarketMenu.new()
	menu.name = "MarketMenu"
	menu.market = self
	add_child(menu)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--market-capture="):
			var capture := MarketCapture.new()
			add_child(capture)
			capture.run.call_deferred(self, arg.trim_prefix("--market-capture="))


func _build_props() -> Array[Vector3]:
	var glows: Array[Vector3] = []
	_build_river()
	if layout == null:
		push_warning("MarketBase: no layout at %s" % LAYOUT)
		return glows
	for piece: MarketPiece in layout.pieces:
		glows.append_array(_place_scene(piece.model, piece.transform(), "Piece"))
	for slot: MarketStoreSlot in layout.stores:
		glows.append_array(_build_store(slot))
	return glows


func _build_characters() -> void:
	visitors = MarketVisitors.new()
	visitors.name = "MarketVisitors"
	visitors.market = self
	add_child(visitors)


func _camera_limits() -> CameraLimits:
	return load(CAMERA_LIMITS) as CameraLimits


func _camera_start() -> Vector3:
	return layout.camera_start if layout != null else Vector3.ZERO


func _no_grass() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if layout != null:
		out.append(layout.street.grow(0.2))
		out.append_array(layout.no_grass)
	out.append(Rect2(-40.0, RIVER_NEAR_Z - 0.3, 80.0, RIVER_FAR_Z - RIVER_NEAR_Z + 0.9))  # (the river and its banks)
	return out


## Shows a store at another level (the menu's preview; upgrades are Milestone 2). Returns the level shown.
func set_store_level(id: StringName, at_level: int) -> int:
	var slot: MarketStoreSlot = layout.store(id) if layout != null else null
	if slot == null:
		return 0
	slot.level = clampi(at_level, 1, slot.levels.size())
	var old: Node3D = store_nodes.get(id) as Node3D
	if old != null:
		old.queue_free()
	_build_store(slot)
	return slot.level


func _build_store(slot: MarketStoreSlot) -> Array[Vector3]:
	var scene: PackedScene = slot.model_for(slot.level)
	var at: Transform3D = slot.transform_for(slot.level)
	var glows: Array[Vector3] = _place_scene(scene, at, "Store_%s" % slot.id)
	store_nodes[slot.id] = get_child(get_child_count() - 1)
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


## Is it night at the market now (spirits shop, humans have gone home)?
func is_night() -> bool:
	var h: float = lighting.hour()
	return h >= 19.0 or h < 5.0


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			set_hour(HOURS[key.keycode - KEY_1])
		KEY_B:
			menu.open_book()
