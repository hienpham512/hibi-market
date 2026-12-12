extends "res://tests/test_case.gd"
## Game flow v5, phase E (D223): Hay Day-style materials: drops, upgrades that take materials, deeds for land,
## (the obstacles are gone: polish-01, D295).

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
	game.fox = 100
	game.level = 10
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	Materials.chance_override = -1.0
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_drops_are_rolled_by_the_rules() -> void:
	_setup()
	Materials.chance_override = 1.0
	game.stock["vegetable_stall"] = {"daikon": 2}
	var r: BackendResult = _ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0})
	assert_true((r.data as Dictionary).has("drop"), "a customer served: something dropped")
	assert_eq(game.count(StringName(String(r.data.drop))), 1, "into the storehouse")
	Materials.chance_override = 0.0
	r = _ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0})
	assert_false((r.data as Dictionary).has("drop"), "and sometimes nothing")
	assert_eq(Materials.roll("harvest", "same"), Materials.roll("harvest", "same"), "the same request, the same roll")
	_teardown()


func test_upgrades_take_materials() -> void:
	_setup()
	var r: BackendResult = _ask(&"upgrade", {"key": "market:vegetable_stall", "level": 1, "max": 3})
	assert_eq(r.error, &"not_enough_materials", "coins alone aren't enough")
	var need: Dictionary = Materials.upgrade_items(1)
	assert_true(need.has("wood"), "D447: something gathered far away too")
	for id: Variant in need:
		game.add_item(StringName(String(id)), int(need[id]))
	game.coins = maxi(game.coins, int(GameState.upgrade_cost(1).coins))
	assert_true(_ask(&"upgrade", {"key": "market:vegetable_stall", "level": 1, "max": 3}).accepted, "with its materials")
	for id: Variant in need:
		assert_eq(game.count(StringName(String(id))), 0, "%s used up" % id)
	_teardown()


func test_land_takes_deeds() -> void:
	_setup()
	assert_eq(_ask(&"buy_plot", {"plot": "east_town"}).error, &"not_enough_deeds", "a deed is needed")
	game.add_item(&"land_deed", 1)
	assert_true(_ask(&"buy_plot", {"plot": "east_town"}).accepted, "rented with one deed")
	assert_eq(game.count(&"land_deed"), 0, "the deed used")
	_teardown()



func test_old_obstacles_leave_saves() -> void:  # (polish-01, D295: the market's obstacles removed)
	var g := GameState.new()
	g.from_dict({"market_pieces": [{"uid": "o1", "id": "obstacle_log", "x": 1, "z": 1}, {"uid": "b1", "id": "bench_wood", "x": 2, "z": 2}]})
	assert_eq(g.market_pieces.size(), 1, "the log is gone, the bench stays")
	assert_false(Materials.DROPS.has("axe"), "no axes dropped any more")
	g.free()
