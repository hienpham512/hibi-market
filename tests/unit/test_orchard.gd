extends "res://tests/test_case.gd"
## Phase 4b (D89): orchard trees from saplings (first fruit, then again and again), gathering spots that grow back,
## the storehouse's room and its upgrade with materials.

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
	game.coins = 1000
	game.level = 5
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_a_tree_bears_then_bears_again() -> void:
	_setup()
	var t: TreeData = game.tree_types[&"persimmon"]
	assert_eq(_ask(&"plant_tree", {"plot": "orchard:3", "tree": "persimmon"}).error, &"no_saplings", "a sapling first")
	assert_true(_ask(&"buy_sapling", {"tree": "persimmon"}).accepted and game.coins == 1000 - t.sapling_cost, "bought")
	assert_true(_ask(&"plant_tree", {"plot": "orchard:3", "tree": "persimmon"}).accepted, "planted")
	assert_eq(_ask(&"pick_fruit", {"plot": "orchard:3"}).error, &"not_ready", "not before its first fruit")
	clock.time += t.first_seconds
	var r: BackendResult = _ask(&"pick_fruit", {"plot": "orchard:3"})
	assert_true(r.accepted and game.count(&"persimmon") == t.fruit_count, "the first fruit")
	assert_eq(_ask(&"pick_fruit", {"plot": "orchard:3"}).error, &"not_ready", "it grows again")
	clock.time += t.regrow_seconds
	assert_true(_ask(&"pick_fruit", {"plot": "orchard:3"}).accepted and game.count(&"persimmon") == t.fruit_count * 2, "and bears again")
	assert_true(OrderRules.can_make(game, game.items[&"persimmon"]), "orders may now ask for persimmons")
	assert_false(OrderRules.can_make(game, game.items[&"mikan"]), "but not for fruit without its tree")
	_teardown()


func test_gathering_grows_back() -> void:
	_setup()
	var r: BackendResult = _ask(&"gather", {"spot": "gather:7", "material": "wood"})
	assert_true(r.accepted and game.count(&"wood") >= 2, "wood gathered")
	assert_eq(_ask(&"gather", {"spot": "gather:7", "material": "wood"}).error, &"not_ready", "it grows back first")
	clock.time += MarketRules.GATHER_SECONDS
	assert_true(_ask(&"gather", {"spot": "gather:7", "material": "wood"}).accepted, "then again")
	assert_eq(_ask(&"gather", {"spot": "gather:8", "material": "gold"}).error, &"bad_request", "only wood, bamboo or stone")
	_teardown()


func test_the_storehouse_room() -> void:
	_setup()
	game.seeds = {"daikon": 1}
	game.add_item(&"rice", GameState.storehouse_capacity(1) - 1)
	_ask(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false})
	clock.time += 100
	assert_eq(_ask(&"harvest", {"field": "farm:1"}).error, &"storehouse_full", "no room for 3 more")
	assert_eq(_ask(&"upgrade_storehouse", {}).error, &"missing_ingredients", "materials needed")
	var cost: Array = MarketRules.storehouse_upgrade_cost(1)
	game.add_item(&"rice", -50)
	game.add_item(&"wood", int(cost[1]))
	game.add_item(&"bamboo", int(cost[2]))
	game.add_item(&"stone", int(cost[3]))
	var r: BackendResult = _ask(&"upgrade_storehouse", {})
	assert_true(r.accepted and game.storehouse_level == 2 and game.count(&"wood") == 0, "bigger, the materials used")
	assert_true(_ask(&"harvest", {"field": "farm:1"}).accepted, "room now")
	_teardown()


func test_trees_planted_anywhere() -> void:  # (D129, like Hibi Town)
	_setup()
	game.saplings["persimmon"] = 3
	var here: String = MarketRules.free_tree_key(Vector3(-5.2, 0, 21.4))
	assert_eq(here, "tree:-52:214")
	assert_eq(MarketRules.free_tree_position(here), Vector3(-5.2, 0, 21.4), "the key gives the place back")
	assert_true(_ask(&"plant_tree", {"plot": here, "tree": "persimmon"}).accepted, "planted on open grass")
	assert_eq(_ask(&"plant_tree", {"plot": MarketRules.free_tree_key(Vector3(-4.0, 0, 21.4)), "tree": "persimmon"}).error,
		&"too_close", "room round each tree")
	assert_eq(_ask(&"plant_tree", {"plot": MarketRules.free_tree_key(Vector3(90, 0, 0)), "tree": "persimmon"}).error,
		&"not_here", "only on the farm's meadow")
	clock.time += (game.tree_types[&"persimmon"] as TreeData).first_seconds
	assert_true(_ask(&"pick_fruit", {"plot": here}).accepted, "it bears like an orchard tree")
	_teardown()
