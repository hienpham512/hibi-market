class_name RarityTest
extends Node3D
## Customer rarity in the look-dev (the owner's request 7 Dec, Phase B item 3; docs/rarity.md): spawn any customer
## with its tier's arrival (the plate over its head, its idle aura, its arrival effect), or a random one of a tier; open
## the Customer Book mock-up. Not gameplay: spawn logic (weights, conditions, atmosphere) comes in Milestone 2.
## Camera: TestCamera (wheel zoom, right-drag turn, W A S D pan). Keys: 1 2 3 morning / golden hour / night, B the book.

const LOOKDEV: PackedScene = preload("res://src/features/lookdev/lookdev.tscn")
const CUSTOMERS: String = "res://data/customers"
## The way in from the river street, the counter spots, and the way out.
const ENTRY: Vector3 = Vector3(4.2, 0, 4.6)
const COUNTER_SPOTS: Array[Vector3] = [Vector3(-0.55, 0, 1.25), Vector3(0.15, 0, 1.3), Vector3(0.85, 0, 1.25)]
const BUY_SECONDS: float = 4.0
const HOURS: Array[float] = [8.5, 17.0, 21.5]
const TIER_NAMES: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Mythic", "Legendary"]

var world: LookDev
var profiles: Array[CustomerProfile] = []
## Who is in the market now (customer: {profile, state, time, spot}).
var visitors: Dictionary = {}
var free_camera: TestCamera
var _list: ItemList
var _shown: Array[CustomerProfile] = []
var _tier_filter: int = -1
var _next_spot: int = 0
var _book: CustomerBook
var _ui_layer: CanvasLayer


func _ready() -> void:
	world = LOOKDEV.instantiate() as LookDev
	add_child(world)
	for old: MarketCharacter in [world.customer, world.customer_male, world.spirit]:
		old.queue_free()
	profiles = load_profiles()
	world.camera.target_position = Vector3(1.0, 0, 2.2)
	world.camera.target_zoom = 0.3
	world.camera.snap()
	world.camera.input_enabled = false
	free_camera = TestCamera.new()
	free_camera.name = "TestCamera"
	add_child(free_camera)
	_build_ui()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--rarity-capture="):
			_capture.call_deferred(arg.trim_prefix("--rarity-capture="))


## Pictures for the checkpoint: one customer of each tier arriving (a bystander at the counter so Mythic and Legendary
## can turn heads), then the Book; then quits.
func _capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	free_camera.queue_free()
	world.camera.input_enabled = false
	var eye := Camera3D.new()
	eye.fov = 34.0
	add_child(eye)
	eye.current = true
	eye.position = Vector3(3.0, 1.15, 5.6)
	eye.look_at(Vector3(2.8, 0.55, 3.2))
	var bystander: MarketCharacter = spawn(of_tier(0)[0])
	bystander.position = Vector3(2.2, 0, 3.0)
	bystander.walk(PackedVector3Array())
	visitors.erase(bystander)
	var picks: Array[StringName] = [&"c02_kenta", &"c01_hana", &"c13_akane", &"c18_nao", &"c24_yoshi", &"y01_kitsune_lady",
		&"y24_nurarihyon"]
	for n: int in picks.size():
		var profile: CustomerProfile = null
		for p: CustomerProfile in profiles:
			if p.id == picks[n]:
				profile = p
		world.set_hour(21.5 if String(picks[n]).begins_with("y") else 10.0)
		var c: MarketCharacter = spawn(profile)
		c.position = Vector3(3.0, 0, 3.3)
		c.walk(PackedVector3Array())
		visitors.erase(c)
		for f: int in 22:
			await get_tree().process_frame
		await _shot(folder, "arrival_%d_%s" % [int(profile.tier.tier), profile.id])
		c.queue_free()
		for f: int in 10:
			await get_tree().process_frame
	open_book()
	for f: int in 20:
		await get_tree().process_frame
	await _shot(folder, "book")
	get_tree().quit()


func _shot(folder: String, shot_name: String) -> void:
	RenderingServer.force_draw(true, 0.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot_name + ".png"))


## Every customer profile (data/customers), by tier then id.
static func load_profiles() -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	var names: Array = Array(ResourceLoader.list_directory(CUSTOMERS))
	names.sort()
	for file: String in names:
		if file.ends_with(".tres"):
			var p := load(CUSTOMERS.path_join(file)) as CustomerProfile
			if p != null and p.character != null and p.tier != null:
				out.append(p)
	out.sort_custom(func(a: CustomerProfile, b: CustomerProfile) -> bool:
		return a.tier.tier < b.tier.tier if a.tier.tier != b.tier.tier else String(a.id) < String(b.id))
	return out


## The profiles of one tier (-1: all).
func of_tier(tier: int) -> Array[CustomerProfile]:
	return profiles.filter(func(p: CustomerProfile) -> bool: return tier < 0 or int(p.tier.tier) == tier)


## A customer walks in from the river street with its tier's arrival, goes to the counter, buys, and leaves.
func spawn(profile: CustomerProfile) -> MarketCharacter:
	var data: CastCharacterData = profile.character
	var c := MarketCharacter.new()
	c.name = "%s_%d" % [data.id, Time.get_ticks_msec()]
	c.model_scene = data.model
	c.lighting = world.lighting
	c.walk_speed = data.walk_speed_m_s
	c.still_face = data.still_face
	if not data.special_face.is_empty():
		c.special_face = MarketCharacter.FaceExpression.get(String(data.special_face), MarketCharacter.FaceExpression.HAPPY)
	c.shadow_size = 0.42 * data.height_m
	c.position = ENTRY
	c.shown = MarketCharacter.Shown.ALWAYS  # (a debug scene: spirits come by day too)
	add_child(c)
	if not data.effects.is_empty():
		c.add_child(SpiritEffects.from_data(data))
	var spot: Vector3 = COUNTER_SPOTS[_next_spot % COUNTER_SPOTS.size()] + Vector3(randf_range(-0.15, 0.15), 0, 0)
	_next_spot += 1
	c.walk(PackedVector3Array([spot]))
	visitors[c] = {"profile": profile, "state": &"in", "time": 0.0, "spot": spot}
	_rarity_arrival(profile, c)
	return c


## The tier's look on a customer: its plate, its aura and its arrival effect (RarityEffects).
func _rarity_arrival(profile: CustomerProfile, c: MarketCharacter) -> void:
	var crowd: Array[MarketCharacter] = []
	for other: MarketCharacter in visitors.keys():
		if is_instance_valid(other) and other != c:
			crowd.append(other)
	var ctx := ArrivalContext.for_profile(profile, crowd, world.lighting, world.camera)
	ctx.ui_parent = _ui_layer
	CustomerRarity.present(profile, c, ctx)


func _process(delta: float) -> void:
	for c: MarketCharacter in visitors.keys():
		if not is_instance_valid(c):
			visitors.erase(c)
			continue
		var v: Dictionary = visitors[c]
		v.time = float(v.time) + delta
		match v.state:
			&"in":
				if c.waypoints.is_empty() and c.position.distance_to(v.spot) < 0.3:
					c.play_action(&"buy")
					v.state = &"buy"
					v.time = 0.0
			&"buy":
				if float(v.time) > BUY_SECONDS:
					c.stop_action()
					c.walk(PackedVector3Array([ENTRY + Vector3(0.6, 0, 0.6)]))
					v.state = &"out"
			&"out":
				if c.waypoints.is_empty():
					visitors.erase(c)
					c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			world.set_hour(HOURS[key.keycode - KEY_1])
		KEY_B:
			open_book()


## The Customer Book mock-up over the scene (a demo of who has been met; its Demo / Discover all / Reset buttons).
func open_book() -> void:
	print("OPEN_BOOK ", get_stack())
	if _book != null and is_instance_valid(_book):
		return
	_book = CustomerBook.create(CustomerBookState.demo(profiles))
	_book.debug_tools = true
	_book.profiles = profiles
	_ui_layer.add_child(_book)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui_layer = layer
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.window_frame())
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(300, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 5)
	panel.add_child(box)
	box.add_child(UiStyle.title("Customer rarity", 14))
	var chips := HFlowContainer.new()
	box.add_child(chips)
	for t: int in range(-1, TIER_NAMES.size()):
		var chip: Button = UiStyle.button("All" if t < 0 else tr(TIER_NAMES[t]), 9)
		chip.focus_mode = Control.FOCUS_NONE
		chip.pressed.connect(func() -> void:
			_tier_filter = t
			_fill_list())
		chips.add_child(chip)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(280, 300)
	_list.focus_mode = Control.FOCUS_NONE
	_list.add_theme_color_override(&"font_color", UiStyle.TEXT)
	_list.add_theme_color_override(&"font_selected_color", UiStyle.TITLE)
	_list.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
	_list.item_activated.connect(func(i: int) -> void: spawn(_shown[i]))
	box.add_child(_list)
	var spawn_button: Button = UiStyle.button("Spawn the selected (or double-click)", 10)
	spawn_button.pressed.connect(func() -> void:
		for i: int in _list.get_selected_items():
			spawn(_shown[i]))
	box.add_child(spawn_button)
	box.add_child(UiStyle.label("A random one of a tier:", 9, UiStyle.MUTED))
	var tiers := HFlowContainer.new()
	box.add_child(tiers)
	for t: int in TIER_NAMES.size():
		var b: Button = UiStyle.button(tr(TIER_NAMES[t]), 9)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			var pool: Array[CustomerProfile] = of_tier(t)
			if not pool.is_empty():
				spawn(pool.pick_random()))
		tiers.add_child(b)
	var hours := HFlowContainer.new()
	box.add_child(hours)
	for i: int in HOURS.size():
		var b: Button = UiStyle.button(["Morning", "Golden", "Night"][i], 9)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: world.set_hour(HOURS[i]))
		hours.add_child(b)
	var book: Button = UiStyle.button("Open the Customer Book (B)", 10)
	book.pressed.connect(open_book)
	box.add_child(book)
	_fill_list()


func _fill_list() -> void:
	_list.clear()
	_shown = of_tier(_tier_filter)
	for p: CustomerProfile in _shown:
		var i: int = _list.add_item("%s  %s  %s" % [p.tier.badge, tr(p.character.display_name), p.id])
		_list.set_item_custom_bg_color(i, Color(p.tier.colour.lerp(Color.WHITE, 0.45), 0.9))
