extends "res://tests/test_case.gd"
## D1200 (the owner's helper flows): the order keeper's queue 2 taken : 1 neighbour : 1 board; the fisher uses the
## storehouse's rods and buys one when none are left (coins, else kokorozuke; neither: he waits).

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
	game.level = 10
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_keeper_queue_two_one_one() -> void:
	_setup()
	for i: int in 5:
		game.taken.append({"id": "t%d" % i, "who": "c0%d" % i, "items": {"daikon": 1}, "ends": game.now() + 100 + i})
	game.requests["c10"] = {"item": "daikon", "count": 1, "coins": 5}
	game.requests["c11"] = {"item": "daikon", "count": 1, "coins": 5}
	game.orders = [{"id": "b0", "items": {"daikon": 1}}, {"id": "b1", "items": {"daikon": 1}}]
	var kinds: Array = MarketRules.keeper_queue(game).map(func(e: Dictionary) -> String: return String(e.kind))
	assert_eq(kinds, ["taken", "taken", "request", "board", "taken", "taken", "request", "board", "taken"], "2 taken, 1 neighbour, 1 board, again")
	game.free()


func test_the_fisher_buys_a_rod() -> void:
	_setup()
	var parts: Dictionary = MarketRules.water_plots(load(MarketRules.MARKET_TERRAIN) as WorldTerrain)
	var part: String = String(parts.keys()[0])
	var water: String = String((parts[part] as Dictionary).water)
	game.water_plots.append(part)
	if not game.waters_open.has(water):
		game.waters_open.append(water)
	game.staff["f02_ume"] = {"job": "fishing", "level": 1, "xp": 0, "hired": game.now()}
	game.farm_items.erase("tool_rod")
	game.coins = 0
	game.kokorozuke = 0
	assert_eq(_ask(&"fish", {"spot": "fishing:" + part, "water": water, "by": "f02_ume"}).error, &"no_tool", "no rod, nothing to pay: he waits")
	game.coins = 10000
	var r: BackendResult = _ask(&"fish", {"spot": "fishing:" + part, "water": water, "by": "f02_ume"})
	assert_true(r.accepted, "a rod bought, a catch")
	assert_true(game.coins < 10000, "paid for the rod")
	assert_true(MarketRules.tool_uses(game, "tool_rod") > 0, "the rod in the storehouse, one use worn")
	game.free()


## D1215 (the owner: "with the switch on, the seller removes the 0-quantity goods from the list and adds them back when
## they are back, except those in priority and on sale").
func test_seller_drops_and_brings_back() -> void:
	_setup()
	game.staff["s03_shizu"] = {"job": "store:veg", "level": 1, "xp": 0, "hired": game.now()}
	var store: String = "veg"
	game.lots[store] = "vegetable_store"
	game.setups[store] = {"order": ["daikon", "cabbage"], "qty": {"daikon": 5, "cabbage": 5}}
	game.stock[store] = {}
	game.add_item(&"daikon", -game.count(&"daikon"))
	game.add_item(&"cabbage", -game.count(&"cabbage"))
	game.helpers_first = ["cabbage"]
	var r: BackendResult = _ask(&"seller_swap", {"store": store, "out": "daikon", "in": "", "by": "s03_shizu"})
	assert_true(r.accepted, "sold out, none stored: off the list")
	assert_false((game.setups[store].order as Array).has("daikon"), "gone from the list")
	assert_true((game.setups[store].dropped as Array).has("daikon"), "remembered")
	assert_eq(_ask(&"seller_swap", {"store": store, "out": "cabbage", "in": "", "by": "s03_shizu"}).error, &"not_allowed", "a priority good stays")
	game.add_item(&"daikon", 3)
	assert_true(_ask(&"seller_swap", {"store": store, "out": "", "in": "daikon", "by": "s03_shizu"}).accepted, "back on the list")
	assert_false((game.setups[store].dropped as Array).has("daikon"), "no longer dropped")
	game.free()
