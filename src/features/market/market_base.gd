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
## The interactions (set by the main scene's GamePlay: sales go through it), and the atmosphere, refreshed now and then.
var play: GamePlay
var atmosphere_cached: int = 0
var _atmos_check: float = 0.0
var town_folk: TownFolk
## Who is in the town now (character id -> their node), shared by the shop visitors and the crowd: each once.
var present_ids: Dictionary = {}
## Cast members at work somewhere in the market (the fishermen, D293): they don't also come as customers or stroll.
var busy_ids: Dictionary = {}
var menu: PlaceMenu


func _init() -> void:
	river_willows = false  # (D1213: no willows by default in the market)
	layout_path = LAYOUT
	camera_limits_path = CAMERA_LIMITS
	place_id = &"market"


var lake_lamps: LakeLamps
var gate_lamps: GateLamps
var npc_budget: NpcBudget


func _ready() -> void:
	await super._ready()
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


var water_life: WaterLife
## The market as the player built it (D75).
var world: MarketWorld
var land_signs: LandSigns
const TERRAIN: String = "res://data/terrain/market_world.tres"
const W: String = "res://assets/models/world/"
## The boats' routes on the water (x, z points; ping-pong unless loop): the ferry across the lake, fishing boats, the
## merchant boat from the sea up the channel to the port, the spirits' lantern boats out of the mist at night.
const CANAL: Array[Vector2] = [Vector2(-30, 9.4), Vector2(30, 9.4), Vector2(39, 0), Vector2(39, -54), Vector2(30, -62.6),
	Vector2(-30, -62.6), Vector2(-39, -54), Vector2(-39, 0), Vector2(-30, 9.4)]
const BOAT_ROUTES: Array[Dictionary] = [
	{"name": "Rowboat", "model": W + "boat_rowboat_a.glb", "speed": 0.3, "when": "day", "loop": true,
		"points": [Vector2(-8, -26), Vector2(-2, -35), Vector2(8, -30), Vector2(6, -22), Vector2(-8, -26)]},
	{"name": "Ferry", "model": W + "boat_ferry_a.glb", "speed": 0.6, "when": "day", "loop": true, "points": CANAL},
	{"name": "FishingA", "model": W + "boat_fishing_a.glb", "speed": 0.25, "when": "day", "loop": true,
		"points": [Vector2(80, 60), Vector2(100, 48), Vector2(112, 66), Vector2(90, 74), Vector2(80, 60)]},
	{"name": "Merchant", "model": W + "boat_merchant_a.glb", "speed": 1.0, "when": "day",
		"points": [Vector2(130, 40), Vector2(100, 22), Vector2(70, 36)]},
	{"name": "Yakatabune", "model": W + "boat_yakatabune_a.glb", "speed": 0.35, "when": "night", "loop": true, "points": CANAL},
	{"name": "LanternBoatA", "model": W + "boat_lantern_a.glb", "speed": 0.45, "when": "night", "loop": true,
		"points": [Vector2(-39, -27), Vector2(-39, 0), Vector2(-30, 9.4), Vector2(30, 9.4), Vector2(39, 0), Vector2(39, -54),
			Vector2(30, -62.6), Vector2(-30, -62.6), Vector2(-39, -54), Vector2(-39, -27)]},
	{"name": "LanternBoatB", "model": W + "boat_lantern_a.glb", "speed": 0.25, "when": "night", "loop": true,
		"points": [Vector2(6, -22), Vector2(-8, -26), Vector2(-2, -36), Vector2(9, -30), Vector2(6, -22)]},
]


var harbour: Harbour


func _terrain() -> WorldTerrain:
	return load(TERRAIN) as WorldTerrain


func _shape_backdrop(backdrop: WorldBackdrop) -> void:
	backdrop.sea_gap = Vector2(atan2(0.8, 0.6), 0.75)  # (the sea to the south-east, toward +x +z)
	backdrop.volcano = Vector4(-240.0, -420.0, 260.0, 230.0)  # (far to the north-west, over the river's source)


## D1018 (the owner's screenshot: a darker straight block in the river: "remove it"): the old straight river street's
## rectangle of flowing water (60 × 6.5 m) lay over the canal that winds now, darker than the water round it: gone; the
## whole canal is the world's one water (its fish, lotus and banks as before).
func _river_rect() -> Rect2:
	return Rect2()


## Polish-02 #37 (the owner: "keep the fence only where it makes sense"): the stone quay with its railing only by the
## steps down to the water in front of the river street; the rest of the canal has natural banks (RiverBanks).
func _embankment_xs() -> Array[float]:
	return [-8.0, 0.0, 8.0]


func _bank_clear() -> Array[Rect2]:
	return [Rect2(-13.0, 3.0, 26.0, 6.0)]  # (the stone quay and its steps)


## Polish-03 #25: over the bigger market (the grid's land, x -104..128, z -140..44, and a little round it).
func _grass_area() -> Rect2:
	return Rect2(-110, -146, 244, 196)


func _grass_count() -> int:
	return 14000 if ToonMaterials.soft_world else 23000  # (D120: lighter; polish-03 #25: the same density on more land)


## Polish-03 #25: tiles of the grass, flowers, reeds and stones a camera culls, none drawn past GRASS_RANGE.
const GRASS_TILE: float = 40.0
const GRASS_RANGE: float = 150.0


func _after_grass() -> void:
	for child: Node in get_children():
		var m := child as MultiMeshInstance3D
		if m == null or m.multimesh == null or m.multimesh.instance_count < 200 or m.has_meta(&"chunk_of"):
			continue
		var box: AABB = m.multimesh.get_aabb()
		if maxf(box.size.x, box.size.z) > GRASS_TILE * 1.5:
			MultiMeshChunks.split(m, GRASS_TILE, GRASS_RANGE)


func _process(delta: float) -> void:
	super._process(delta)
	_atmos_check -= delta
	if _atmos_check <= 0.0:
		_atmos_check = 2.0
		atmosphere_cached = atmosphere()


func _build_place() -> Array[Vector3]:
	_build_river()
	var water := WaterLife.new()
	water.name = "WaterLife"
	water_life = water
	water.place = self
	water.routes = BOAT_ROUTES
	water.river_lanterns = true
	add_child(water)
	harbour = Harbour.new()  # (polish-02 #35: the port on the sea)
	harbour.name = "Harbour"
	harbour.market = self
	add_child(harbour)
	await BuildBudget.pause()
	harbour.build()
	await BuildBudget.pause()
	if game != null:  # (the player's market, built on the grid)
		world = MarketWorld.new()
		world.name = "MarketWorld"
		world.market = self
		world.game = game
		add_child(world)
		while world.building:  # (D462: while loading, the market's pieces are placed over several frames)
			await get_tree().process_frame
		land_signs = LandSigns.new()  # (D216: a notice board on each plot of land to rent)
		land_signs.name = "LandSigns"
		land_signs.market = self
		land_signs.game = game
		add_child(land_signs)
		BuildBudget.defer(land_signs.refresh)
		lake_lamps = LakeLamps.new()  # (D255: lanterns along the lake)
		lake_lamps.name = "LakeLamps"
		lake_lamps.market = self
		add_child(lake_lamps)
		BuildBudget.defer(lake_lamps.build)
		gate_lamps = GateLamps.new()  # (polish-03 #26: lanterns along the way in, not a string)
		gate_lamps.name = "GateLamps"
		gate_lamps.market = self
		add_child(gate_lamps)
		BuildBudget.defer(gate_lamps.build)
		npc_budget = NpcBudget.new()  # (polish-03 #25: only the people on screen are drawn)
		npc_budget.name = "NpcBudget"
		npc_budget.market = self
		add_child(npc_budget)
	return []


## A building's model (re)built: at a level change, an upgrade or a construction's end it is a new node. The owner,
## 12 Dec ("a stall of level 2 moved showed level 1, and set down again it disappeared"): the market's world kept the
## old, freed node for the piece; it follows the new one now.
func _build_building(slot: BuildingSlot) -> Array[Vector3]:
	var glows: Array[Vector3] = await super._build_building(slot)
	if world != null and world.nodes.has(String(slot.id)):
		world.nodes[String(slot.id)] = building_nodes.get(slot.id)
	return glows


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


## The market's name over its old gate.
func show_name(town_name: String) -> void:
	if world == null or world.grid == null:
		return
	for uid: String in world.grid.pieces:
		if (world.grid.pieces[uid].data as BuildPieceData).id == &"ruin_gate":
			var t: String = Extras.title(game) if game != null else ""  # (the best title earned, under the name: D93)
			show_sign(NameScreen.sign_texts(town_name)[0] + ("\n" + tr(t) if not t.is_empty() else ""), world.nodes.get(uid) as Node3D, 2.75, 0.32)  # (D210: hung in front of the gate's lintel)
