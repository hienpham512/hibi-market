extends "res://tests/test_case.gd"
## Game flow v5, phase E (D223): Hay Day-style materials: drops, upgrades that take materials, deeds for land,
## obstacles cleared with tools.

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
	game.add_item(&"plank", 1)
	game.add_item(&"nail", 1)
	assert_true(_ask(&"upgrade", {"key": "market:vegetable_stall", "level": 1, "max": 3}).accepted, "with a plank and a nail")
	assert_true(game.count(&"plank") == 0 and game.count(&"nail") == 0, "used up")
	_teardown()


func test_land_takes_deeds() -> void:
	_setup()
	assert_eq(_ask(&"buy_plot", {"plot": "east_town"}).error, &"not_enough_deeds", "a deed is needed")
	game.add_item(&"land_deed", 1)
	assert_true(_ask(&"buy_plot", {"plot": "east_town"}).accepted, "rented with one deed")
	assert_eq(game.count(&"land_deed"), 0, "the deed used")
	_teardown()


func test_obstacles_need_their_tool_and_your_land() -> void:
	_setup()
	var grid: MarketGrid = (game.rules as MarketRules).market_grid()
	var r: Rect2 = MarketGrid.PLOTS["east_town"][0]
	var cell: Vector2i = grid.cell_of(Vector3(r.get_center().x, 0, r.get_center().y))
	game.market_pieces.append({"uid": "o1", "id": "obstacle_log", "x": cell.x, "z": cell.y, "turn": 0, "bp": false, "paid": 0})
	assert_eq(_ask(&"clear_obstacle", {"uid": "o1"}).error, &"not_your_land", "not on land you don't rent")
	game.land_plots.append("east_town")
	assert_eq(_ask(&"clear_obstacle", {"uid": "o1"}).error, &"needs_tool", "a log needs an axe")
	game.add_item(&"axe", 1)
	var out: BackendResult = _ask(&"clear_obstacle", {"uid": "o1"})
	assert_true(out.accepted, "cleared")
	assert_true(game.count(&"axe") == 0 and game.count(&"wood") >= 3, "the axe used, wood gained")
	assert_true(game.market_pieces.all(func(p: Variant) -> bool: return String(p.uid) != "o1"), "the log is gone")
	_teardown()
