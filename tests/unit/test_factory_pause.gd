extends "res://tests/test_case.gd"
## D1363 (the owner: "the factory can have a pause button so helpers will not touch it anymore"): a paused factory is
## the player's alone: a helper's make, collect and rush there are refused; the player's own still work.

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
	game.coins = 50000
	game.level = 10
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.staff["f03_keeper"] = {"job": "orders", "level": 1, "xp": 0, "hired": game.now()}


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func _stock() -> void:
	game.add_item(&"plank", 20)
	game.add_item(&"iron_ore", 10)
	game.add_item(&"nail", 10)


func test_paused_factory_is_the_players_alone() -> void:
	_setup()
	_stock()
	var ws: String = "craft_table"
	assert_true(_ask(&"pause_factory", {"workshop": ws, "paused": true}).accepted, "paused")
	assert_true(MarketRules.factory_paused(game, ws), "saved as paused")
	assert_eq(_ask(&"craft", {"workshop": ws, "recipe": "tool_saw", "by": "f03_keeper"}).error, &"paused", "a helper can't make there")
	assert_true(_ask(&"craft", {"workshop": ws, "recipe": "tool_saw"}).accepted, "the player still can")
	assert_eq(_ask(&"rush", {"kind": "craft", "key": ws, "pay": "coins", "by": "f03_keeper"}).error, &"paused", "nor rush it")
	clock.time += 100000
	assert_eq(_ask(&"collect", {"workshop": ws, "by": "f03_keeper"}).error, &"paused", "nor collect")
	assert_true(_ask(&"collect", {"workshop": ws}).accepted, "the player collects")
	assert_true(_ask(&"pause_factory", {"workshop": ws, "paused": false}).accepted, "resumed")
	assert_true(not MarketRules.factory_paused(game, ws), "no longer paused")
	assert_true(_ask(&"craft", {"workshop": ws, "recipe": "tool_saw", "by": "f03_keeper"}).accepted, "helpers work there again")
	_teardown()
