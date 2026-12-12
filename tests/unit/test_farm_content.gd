extends "res://tests/test_case.gd"
## Polish-03 #17–22: the farm's new content, all in data: plants of every kind with their care, pens and factories with
## their goods, the craft table's tools and decorations, and the three staff roles.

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
	game.coins = 5000
	game.level = 10
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_plants_of_every_kind() -> void:  # (#17)
	_setup()
	var kinds: Dictionary = {}
	for t: Variant in game.tree_types.values():
		var tree: TreeData = t
		kinds[tree.kind] = true
		assert_true(ResourceLoader.exists(tree.model), "%s has its model" % tree.id)
		assert_true(game.items.has(tree.fruit), "%s gives a real good (%s)" % [tree.id, tree.fruit])
		assert_true(String(tree.care) in ["water", "worms", "prune", "clear_shoots"], "%s: a care the player can give" % tree.id)
	for k: String in ["fruit_tree", "flowering_tree", "bush", "tea", "bamboo", "banana", "flower"]:
		assert_true(kinds.has(k), "a %s to plant" % k)
	assert_true(game.tree_types.size() >= 15, "many more plants (%d)" % game.tree_types.size())
	_teardown()


func test_care_after_a_harvest() -> void:  # (#18)
	_setup()
	var t: TreeData = game.tree_types[&"peach_tree"]
	game.saplings["peach_tree"] = 1
	assert_true(_ask(&"plant_tree", {"plot": "orchard:3", "tree": "peach_tree"}).accepted, "planted")
	clock.time += t.first_seconds
	assert_true(_ask(&"pick_fruit", {"plot": "orchard:3"}).accepted, "picked")
	game.orchard["orchard:3"]["care"] = "worms"  # (the roll said it needs its care)
	clock.time += t.regrow_seconds
	assert_eq(MarketRules.fruit_progress(game, "orchard:3"), 0.0, "no fruit while it waits for its care")
	assert_eq(_ask(&"pick_fruit", {"plot": "orchard:3"}).error, &"not_ready", "nothing to pick")
	var r: BackendResult = _ask(&"care_plant", {"plot": "orchard:3"})
	assert_true(r.accepted and String(r.data.care) == "worms", "the worms removed")
	assert_true(MarketRules.care_needed(game, "orchard:3").is_empty(), "no care waiting")
	assert_true(MarketRules.fruit_progress(game, "orchard:3") < 0.01, "late: that cycle's harvest is lost, it starts again now")
	clock.time += t.regrow_seconds
	assert_true(_ask(&"pick_fruit", {"plot": "orchard:3"}).accepted, "and bears again")
	var needed: int = 0
	for k: int in 40:  # (now and then, not every time)
		game.orchard["orchard:3"].erase("care")
		clock.time += t.regrow_seconds + 1
		_ask(&"pick_fruit", {"plot": "orchard:3"})
		needed += 0 if MarketRules.care_needed(game, "orchard:3").is_empty() else 1
	assert_true(needed > 5 and needed < 35, "care comes randomly after a harvest (%d of 40)" % needed)
	_teardown()


func test_pens_and_factories() -> void:  # (#19–20)
	_setup()
	for d: FarmBuildingData in MarketRules.farm_buildings():
		for m: String in d.models:
			assert_true(ResourceLoader.exists(m), "%s: its model %s" % [d.id, m])
		if d.kind == "pen":
			assert_true(game.items.has(d.feed) and game.items.has(d.product), "%s eats %s and gives %s" % [d.id, d.feed, d.product])
		else:
			var any: bool = false
			for r: RecipeData in game.recipes.values():
				any = any or r.workshop == d.id
			assert_true(any, "%s has recipes" % d.id)
	for pen: String in ["duck_house", "bee_hives", "goat_shed", "sheep_fold", "rabbit_hutch"]:
		assert_true(MarketRules.ANIMALS.has(pen), "the %s pen" % pen)
	for ws: String in ["jam_kitchen", "honey_press", "candle_workshop", "pickle_house", "soap_workshop", "dye_house", "loom", "charcoal_kiln", "craft_table"]:
		assert_true(MarketRules.FARM_BUILD.has(ws), "the %s" % ws)
	for feed: String in ["duck_feed", "goat_feed", "sheep_feed", "rabbit_feed"]:
		var made: bool = false
		for r: RecipeData in game.recipes.values():
			made = made or (String(r.output) == feed and r.workshop == &"feed_mill")
		assert_true(made, "the feed mill makes %s" % feed)
	_teardown()


func test_craft_table_makes_tools_and_decorations() -> void:  # (#21)
	_setup()
	game.farm_built["craft_table"] = true
	game.add_item(&"plank", 4)
	game.add_item(&"iron_ore", 2)
	game.add_item(&"nail", 2)
	assert_true(_ask(&"craft", {"workshop": "craft_table", "recipe": "tool_saw"}).accepted, "a saw started")
	clock.time += 1000
	assert_true(_ask(&"collect", {"workshop": "craft_table"}).accepted, "collected")
	assert_eq(int(game.farm_items.get("tool_saw", 0)), 1, "a saw in the tools")
	assert_true(_ask(&"craft", {"workshop": "craft_table", "recipe": "craft_bench"}).accepted, "a bench started")
	clock.time += 1000
	_ask(&"collect", {"workshop": "craft_table"})
	assert_eq(int(game.decor_owned.get("res://assets/models/world/bench_wood_a.glb", 0)), 1, "a bench in the storehouse to place")
	_teardown()


func test_staff_roles_and_order_needs() -> void:  # (#22)
	_setup()
	assert_eq(MarketRules.HELPER_JOBS, ["fields", "animals", "orchard", "factories", "errands"] as Array[String], "the farm roles (D407: + factory keeper, delivery)")
	game.taken = [{"id": "o1", "items": {"daikon": 5, "egg": 2}}]
	game.add_item(&"daikon", 2)
	var want: Dictionary = MarketRules.order_needs(game)
	assert_eq(int(want.get("daikon", 0)), 3, "what the orders still need: daikon")
	assert_eq(int(want.get("egg", 0)), 2, "and eggs")
	game.staff = {"a": {"job": "fields", "level": 1}, "b": {"job": "fields", "level": 1}, "c": {"job": "animals", "level": 1}}
	assert_eq(MarketRules.role_count(game, "fields"), 2, "two crop keepers")
	assert_true(MarketRules.role_speed(game, "fields") > MarketRules.role_speed(game, "animals"), "more keepers: faster")
	_teardown()
