extends "res://tests/test_case.gd"
## D695: the forest's and the mountain's day: forage, digs, a hidden chest, a kodama; made once a game day, each taken
## once; digging needs a shovel.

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
	game.level = 6
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_the_day_is_made_once() -> void:
	_setup()
	assert_true(_ask(&"wilds_new").accepted, "the day's wilds made")
	assert_eq(int(game.wilds.day), WildsRules.today(game), "for today")
	assert_true((game.wilds.forage as Array).size() >= 8, "forage in both places")
	assert_true((game.wilds.digs as Array).size() >= 3, "dig spots")
	assert_false((game.wilds.chest as Dictionary).is_empty(), "a hidden chest")
	assert_eq(_ask(&"wilds_new").error, &"already", "once a game day")
	_teardown()


func test_forage_is_picked_once() -> void:
	_setup()
	_ask(&"wilds_new")
	var e: Dictionary = game.wilds.forage[0]
	var before: int = game.count(StringName(String(e.item)))
	var r: BackendResult = _ask(&"wilds_pick", {"id": String(e.id)})
	assert_true(r.accepted, "picked")
	assert_true(game.count(StringName(String(e.item))) > before, "into the storehouse")
	assert_eq(_ask(&"wilds_pick", {"id": String(e.id)}).error, &"bad_request", "gone once picked")
	_teardown()


func test_digging_needs_a_shovel() -> void:
	_setup()
	_ask(&"wilds_new")
	var d: Dictionary = game.wilds.digs[0]
	game.farm_items.erase("tool_shovel")
	assert_eq(_ask(&"wilds_dig", {"id": String(d.id)}).error, &"no_tool", "no shovel, no dig")
	game.farm_items["tool_shovel"] = 1
	assert_true(_ask(&"wilds_dig", {"id": String(d.id)}).accepted, "dug with a shovel")
	_teardown()


func test_the_chest_opens_once() -> void:
	_setup()
	_ask(&"wilds_new")
	var coins: int = game.coins
	assert_true(_ask(&"wilds_chest").accepted, "opened")
	assert_true(game.coins > coins, "coins in it")
	assert_eq(_ask(&"wilds_chest").error, &"bad_request", "only once")
	_teardown()
