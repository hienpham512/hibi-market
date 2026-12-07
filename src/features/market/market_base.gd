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
var town_folk: TownFolk
## Who is in the town now (character id -> their node), shared by the shop visitors and the crowd: each once.
var present_ids: Dictionary = {}
var menu: PlaceMenu


func _init() -> void:
	layout_path = LAYOUT
	camera_limits_path = CAMERA_LIMITS


func _ready() -> void:
	super._ready()
	if layout != null:
		var r: Rect2 = layout.street
		ground_material.set_shader_parameter(&"street", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		ground_material.set_shader_parameter(&"plaza", layout.plaza if layout.plaza.z > 0.0 else Vector4(0, 0, 0.001, 0.001))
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


const TERRAIN: String = "res://data/terrain/market_world.tres"
const W: String = "res://assets/models/world/"
## The boats' routes on the water (x, z points; ping-pong unless loop): the ferry across the lake, fishing boats, the
## merchant boat from the sea up the channel to the port, the spirits' lantern boats out of the mist at night.
const BOAT_ROUTES: Array[Dictionary] = [
	{"name": "Ferry", "model": W + "boat_ferry_a.glb", "speed": 1.0, "when": "day",
		"points": [Vector2(12, -50), Vector2(8, -60), Vector2(0, -67)]},
	{"name": "FishingA", "model": W + "boat_fishing_a.glb", "speed": 0.22, "when": "day", "loop": true,
		"points": [Vector2(-14, -44), Vector2(-4, -64), Vector2(14, -62), Vector2(16, -44), Vector2(-14, -44)]},
	{"name": "Rowboat", "model": W + "boat_rowboat_a.glb", "speed": 0.3, "when": "day", "loop": true,
		"points": [Vector2(-16, 9.4), Vector2(40, 9.4), Vector2(56, 0), Vector2(62, -20), Vector2(62, -40), Vector2(56, -60),
			Vector2(40, 9.0), Vector2(-16, 9.4)]},
	{"name": "Merchant", "model": W + "boat_merchant_a.glb", "speed": 1.0, "when": "day",
		"points": [Vector2(150, 110), Vector2(120, 80), Vector2(102, 66)]},
	{"name": "Yakatabune", "model": W + "boat_yakatabune_a.glb", "speed": 0.35, "when": "night", "loop": true,
		"points": [Vector2(-12, -42), Vector2(-14, -60), Vector2(4, -66), Vector2(16, -54), Vector2(8, -40), Vector2(-12, -42)]},
	{"name": "LanternBoatA", "model": W + "boat_lantern_a.glb", "speed": 0.45, "when": "night", "loop": true,
		"points": [Vector2(-48, 9.4), Vector2(48, 9.4), Vector2(60, 0), Vector2(62, -40), Vector2(62, -92), Vector2(50, -105),
			Vector2(-50, -105), Vector2(-62, -92), Vector2(-62, -2), Vector2(-48, 9.4)]},
	{"name": "LanternBoatB", "model": W + "boat_lantern_a.glb", "speed": 0.4, "when": "night", "loop": true,
		"points": [Vector2(50, -105), Vector2(-50, -105), Vector2(-62, -92), Vector2(-62, -2), Vector2(-48, 9.4), Vector2(48, 9.4),
			Vector2(60, 0), Vector2(62, -40), Vector2(62, -92), Vector2(50, -105)]},
]


func _terrain() -> WorldTerrain:
	return load(TERRAIN) as WorldTerrain


func _shape_backdrop(backdrop: WorldBackdrop) -> void:
	backdrop.sea_gap = Vector2(atan2(0.8, 0.6), 0.75)  # (the sea to the south-east, toward +x +z)
	backdrop.volcano = Vector4(-280.0, -470.0, 270.0, 240.0)  # (far to the north-west, over the river's source)


func _river_rect() -> Rect2:
	return Rect2(-48.0, RIVER_NEAR_Z, 96.0, RIVER_FAR_Z - RIVER_NEAR_Z)


func _embankment_xs() -> Array[float]:
	return [-40.0, -32.0, -24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0, 40.0]


func _grass_area() -> Rect2:
	return Rect2(-110, -170, 240, 260)


func _grass_count() -> int:
	return 22000


func _build_place() -> Array[Vector3]:
	_build_river()
	var water := WaterLife.new()
	water.name = "WaterLife"
	water.place = self
	water.routes = BOAT_ROUTES
	water.river_lanterns = true
	add_child(water)
	return []


func _build_characters() -> void:
	visitors = MarketVisitors.new()
	visitors.name = "MarketVisitors"
	visitors.market = self
	add_child(visitors)
	if layout != null and not layout.walk_points.is_empty():
		town_folk = TownFolk.new()
		town_folk.name = "TownFolk"
		town_folk.market = self
		add_child(town_folk)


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
