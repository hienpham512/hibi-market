extends "res://tests/test_case.gd"
## Phase 7 (D92): the waters open in order, at their level, for coins; fishing spots give their water's catch and
## rest; piers and boat stalls need the river, the port the sea; orders ask for fish the pond can raise (D242).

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
	game.level = 12
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_waters_open_in_order() -> void:
	_setup()
	assert_eq(_ask(&"open_water", {"water": "lake"}).error, &"water_closed", "the river first")
	assert_true(_ask(&"open_water", {"water": "river"}).accepted and game.coins == 50000 - int(MarketRules.WATERS["river"][1]), "the river")
	assert_true(_ask(&"open_water", {"water": "lake"}).accepted, "then the lake")
	game.level = 8
	assert_eq(_ask(&"open_water", {"water": "sea"}).error, &"locked", "the sea at level 9 (polish-05)")
	_teardown()


func test_fishing() -> void:
	_setup()
	assert_eq(_ask(&"fish", {"spot": "fishing:1", "water": "river"}).error, &"water_closed", "not before it opens")
	_ask(&"open_water", {"water": "river"})
	var r: BackendResult = _ask(&"fish", {"spot": "fishing:1", "water": "river"})
	var caught: ItemData = game.items.get(StringName(String(r.data.item))) as ItemData if r.accepted else null
	assert_true(caught != null and caught.water == &"river" and game.count(caught.id) >= 1, "D662: one of the river's catches")
	assert_eq(_ask(&"fish", {"spot": "fishing:1", "water": "river"}).error, &"not_ready", "the spot rests")
	clock.time += int(MarketRules.FISH_SECONDS["river"])
	assert_true(_ask(&"fish", {"spot": "fishing:1", "water": "river"}).accepted, "then bites again")
	assert_false(OrderRules.can_make(game, game.items[&"ayu"]), "orders wait for the fish pond (D242)")
	game.farm_built["fish_pond"] = true
	assert_true(OrderRules.can_make(game, game.items[&"ayu"]), "orders may ask for ayu")
	assert_false(OrderRules.can_make(game, game.items[&"tai"]), "not for sea bream yet")
	_teardown()


func test_the_market_needs_its_waters() -> void:
	_setup()
	game.land_plots = MarketGrid.PLOTS.keys()
	var r: BackendResult = _ask(&"place_piece", {"id": "lantern_boat_stall", "x": 30, "z": 30, "turn": 0})
	assert_eq(r.error, &"water_closed", "boat stalls need the river")
	game.land_plots = ["west_town"]
	assert_true(_ask(&"buy_plot", {"plot": "port"}).error != &"water_closed", "D708: the port is land: the sea need not be opened")
	_teardown()


## D259: the ships come and go on their schedule; the cargo ship's crates; the trader ship's goods for kokorozuke.
func test_ships() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var ph: Dictionary = Ships.phase("cargo", clock.time)
	var cycle: int = int(Ships.SCHEDULE.cargo[0]) + int(Ships.SCHEDULE.cargo[1])
	assert_eq(Ships.phase("cargo", clock.time + cycle).visit, int(ph.visit) + 1, "one visit a cycle")
	while not bool(Ships.phase("cargo", clock.time).docked):
		clock.time += 60
	assert_eq(backend.submit(BackendRequest.new(&"fill_crate", {"index": 0})).error, &"not_ready", "not before the sea opens")
	game.waters_open = ["river", "lake", "sea"]
	game.lots["veg"] = "vegetable_store"
	game.level = 10
	assert_eq(backend.submit(BackendRequest.new(&"fill_crate", {"index": 0})).error, &"not_ready", "the port repaired first (polish-05)")
	game.sea["port"] = true
	var list: Array = Ships.crates(game)
	assert_true(list.size() > 0, "a list of crates")
	game.add_item(StringName(String(list[0].item)), int(list[0].count))
	var coins: int = game.coins
	assert_true(backend.submit(BackendRequest.new(&"fill_crate", {"index": 0})).accepted and game.coins > coins, "a crate pays")
	while not bool(Ships.phase("trader", clock.time).docked):
		clock.time += 60
	var stock: Array = Ships.trader_stock(game)
	game.kokorozuke = 100
	assert_true(backend.submit(BackendRequest.new(&"buy_trader", {"index": 0})).accepted, "bought for kokorozuke")
	assert_true(game.kokorozuke < 100, "paid in kokorozuke")
	UtcClock.set_shared(null)
