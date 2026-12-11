extends "res://tests/test_case.gd"
## Polish-03 #29: the farmhouse twice the size, its rooms opened in steps like Hibi Town's house; the lights switch; the
## furniture's models and pictures; an older save's furniture moved into the bigger house.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 30000
	game.level = 1
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_twice_the_house_rooms_in_steps() -> void:
	_setup()
	var area: float = 0.0
	for id: String in HouseRules.ROOMS:
		area += (HouseRules.RECTS[id] as Rect2).get_area()
	var old_area: float = 0.0
	for id: String in HouseRules.OLD_RECTS:
		old_area += (HouseRules.OLD_RECTS[id] as Rect2).get_area()
	assert_true(area >= 2.0 * old_area, "twice the old house's floor (%.0f m², was %.0f)" % [area, old_area])
	for a: String in HouseRules.ROOMS:  # (the rooms never overlap)
		for b: String in HouseRules.ROOMS:
			if a < b:
				assert_false((HouseRules.RECTS[a] as Rect2).grow(-0.01).intersects(HouseRules.RECTS[b]), "%s and %s apart" % [a, b])
	assert_eq(HouseRules.house_level(game), 1, "a new house")
	assert_true(HouseRules.room_open(game, "living") and not HouseRules.room_open(game, "tea_room"), "the first rooms only")
	var c: Vector2 = (HouseRules.RECTS.tea_room as Rect2).get_center()
	assert_eq(_ask(&"place_furniture", {"piece": "chabudai", "x": c.x, "z": c.y, "turn": 0}).error, &"room_closed", "not in a room not opened yet")
	assert_eq(_ask(&"upgrade_house", {}).error, &"locked", "a Town level first")
	game.level = 10
	var coins: int = game.coins
	assert_true(_ask(&"upgrade_house", {}).accepted, "made bigger")
	assert_eq(game.coins, coins - int(HouseRules.HOUSE_STEPS[0][0]), "for its price")
	assert_true(HouseRules.room_open(game, "tea_room") and HouseRules.room_open(game, "genkan"), "the tea room and the entrance open")
	assert_true(_ask(&"place_furniture", {"piece": "chabudai", "x": c.x, "z": c.y, "turn": 0}).accepted, "furniture in the tea room")
	assert_true(_ask(&"upgrade_house", {}).accepted and _ask(&"upgrade_house", {}).accepted, "the next two steps")
	for id: String in HouseRules.ROOMS:
		assert_true(HouseRules.room_open(game, id), "%s open" % id)
	assert_eq(_ask(&"upgrade_house", {}).error, &"top_level", "every room open")
	_teardown()


func test_lights_switch_is_saved() -> void:
	_setup()
	assert_true(HouseRules.lights_on(game), "on at first")
	assert_true(_ask(&"house_lights", {"on": false}).accepted, "switched off")
	var back := GameState.new()
	back.saving = false
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_false(HouseRules.lights_on(back), "off after loading")
	back.free()
	_teardown()


func test_every_piece_has_its_model_and_picture() -> void:
	var kinds: Dictionary = {}
	for piece: String in HouseRules.FURNITURE:
		assert_true(ResourceLoader.exists("res://assets/models/furniture/%s.glb" % piece), "%s: its model" % piece)
		assert_true(ResourceLoader.exists("res://assets/ui/art/items/furniture_%s.png" % piece), "%s: its picture" % piece)
		kinds[HouseRules.kind_of(piece)] = int(kinds.get(HouseRules.kind_of(piece), 0)) + 1
	assert_true(HouseRules.FURNITURE.size() >= 25, "many pieces (%d)" % HouseRules.FURNITURE.size())
	assert_true(int(kinds.get("light", 0)) >= 4 and int(kinds.get("anim", 0)) >= 4, "glowing ones and moving ones")
	for piece: String in HouseRules.FURNITURE:  # (a moving piece has its moving parts)
		if HouseRules.kind_of(piece) == "anim":
			var n: Node3D = (load("res://assets/models/furniture/%s.glb" % piece) as PackedScene).instantiate()
			assert_false(n.find_children("Anim*", "Node3D", true, false).is_empty(), "%s: something that moves" % piece)
			n.free()


func test_old_house_furniture_moves_in() -> void:
	_setup()
	game.house_rooms = {"_items": [{"id": "h1", "piece": "futon", "x": 5.0, "z": -3.0, "turn": 0, "paid": 0},
		{"id": "h2", "piece": "kamado", "x": -4.5, "z": 0.0, "turn": 0, "paid": 0}], "_next": 3}
	var items: Array = HouseRules.items(game)
	assert_eq(HouseRules.room_at(float(items[0].x), float(items[0].z)), "bedroom", "the futon still in the bedroom")
	assert_eq(HouseRules.room_at(float(items[1].x), float(items[1].z)), "kitchen", "the stove still in the kitchen")
	_teardown()
