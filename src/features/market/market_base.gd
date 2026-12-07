class_name MarketBase
extends PlaceBase
## The market base (Phase C): the river street from data/market/market_base.tres (its three stores at any level, the
## gate, railings, lanterns, benches, trees) by the river, with demo visitors walking in by the gate, shopping and
## sitting (MarketVisitors) and a small menu (PlaceMenu).
## Not gameplay yet: stores don't sell and levels are a preview (Milestone 2 brings the core loop).
## Keys: [ ] hour, P fast time, 0 live time, 1 2 3 morning / golden hour / night, B the Customer Book, H the menu.

const LAYOUT: String = "res://data/market/market_base.tres"
const CAMERA_LIMITS: String = "res://data/camera/market_base_camera.tres"
const HOURS: Array[float] = [9.0, 17.2, 21.5]

var visitors: MarketVisitors
var menu: PlaceMenu


func _init() -> void:
	layout_path = LAYOUT
	camera_limits_path = CAMERA_LIMITS


func _ready() -> void:
	super._ready()
	if layout != null:
		var r: Rect2 = layout.street
		ground_material.set_shader_parameter(&"street", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"plaza", Vector4(0, 0, 0.001, 0.001))
	menu = PlaceMenu.new()
	menu.name = "PlaceMenu"
	menu.place = self
	menu.title_text = tr("Market")
	menu.levels_text = tr("Store levels (preview)")
	add_child(menu)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--market-capture="):
			var capture := MarketCapture.new()
			add_child(capture)
			capture.run.call_deferred(self, arg.trim_prefix("--market-capture="))


func _build_place() -> Array[Vector3]:
	_build_river()
	var river := RiverLife.new()
	river.name = "RiverLife"
	river.market = self
	add_child(river)
	return []


func _build_characters() -> void:
	visitors = MarketVisitors.new()
	visitors.name = "MarketVisitors"
	visitors.market = self
	add_child(visitors)


func _no_grass() -> Array[Rect2]:
	var out: Array[Rect2] = super._no_grass()
	out.append(Rect2(-40.0, RIVER_NEAR_Z - 0.3, 80.0, RIVER_FAR_Z - RIVER_NEAR_Z + 0.9))  # (the river and its banks)
	return out


## Shows a store at another level (the menu's preview).
func set_store_level(id: StringName, at_level: int) -> int:
	return set_building_level(id, at_level)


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
