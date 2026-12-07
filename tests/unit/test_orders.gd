extends "res://tests/test_case.gd"
## Customers' orders (game-flow v3 section 3): only goods the player can make for stalls that are built; take into a
## slot, deliver with a heart and a speed tip, run out with a lost heart and fewer visits; relaxed mode doubles time.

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
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)
	OrderRules.settings_path = "user://test_orders_settings.cfg"
	OrderRules.set_relaxed(false)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _fumi() -> CustomerProfile:
	return load("res://data/customers/c04_fumi.tres") as CustomerProfile


func test_orders_ask_only_for_what_can_be_made_and_sold() -> void:
	_setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	assert_true(OrderRules.make(game, _fumi(), rng).is_empty(), "no stall built: no orders")
	game.lots = {"p1": "vegetable_store"}
	for i: int in 30:
		var o: Dictionary = OrderRules.make(game, _fumi(), rng)
		assert_false(o.is_empty(), "a vegetable stall: orders come")
		for id: Variant in o.items:
			var item: ItemData = game.items[StringName(id)]
			assert_eq(String(item.store), "vegetable", "only the built stall's goods")
			assert_true(item.unlock_level <= game.level, "only goods unlocked at this level")
	_teardown()


func test_take_deliver_with_a_heart_and_a_speed_tip() -> void:
	_setup()
	game.offers["c04_fumi"] = OrderRules.priced(game, _fumi(), {"daikon": 3}, 200)
	var r: BackendResult = backend.submit(BackendRequest.new(&"take_order", {"who": "c04_fumi"}))
	assert_true(r.accepted and game.taken.size() == 1 and not game.offers.has("c04_fumi"), "taken into a slot")
	var id := String(game.taken[0].id)
	assert_false(backend.submit(BackendRequest.new(&"deliver_order", {"id": id})).accepted, "not without the goods")
	game.add_item(&"daikon", 3)
	var coins: int = game.coins
	clock.time += 30
	r = backend.submit(BackendRequest.new(&"deliver_order", {"id": id}))
	assert_true(r.accepted, "delivered")
	assert_true(int(r.data.tip) > 0, "fast: a speed tip")
	assert_eq(game.coins, coins + int(r.data.coins) + int(r.data.tip), "paid")
	assert_eq(int(game.hearts.get("c04_fumi", 0)), 1, "a heart")
	assert_eq(game.count(&"daikon"), 0, "the goods leave the storehouse")
	_teardown()


func test_slots_and_not_today() -> void:
	_setup()
	for i: int in OrderRules.SLOTS + 1:
		game.offers["w%d" % i] = OrderRules.priced(game, _fumi(), {"daikon": 1}, 200)
	for i: int in OrderRules.SLOTS:
		backend.submit(BackendRequest.new(&"take_order", {"who": "w%d" % i}))
	var r: BackendResult = backend.submit(BackendRequest.new(&"take_order", {"who": "w%d" % OrderRules.SLOTS}))
	assert_eq(r.error, &"no_order_slot", "three slots at the start")
	r = backend.submit(BackendRequest.new(&"decline_order", {"who": "w%d" % OrderRules.SLOTS}))
	assert_true(r.accepted and game.offers.is_empty(), "not today: the offer goes, nothing lost")
	_teardown()


func test_a_run_out_order_costs_a_heart_and_visits() -> void:
	_setup()
	game.hearts["c04_fumi"] = 2
	game.offers["c04_fumi"] = OrderRules.priced(game, _fumi(), {"daikon": 3}, 200)
	backend.submit(BackendRequest.new(&"take_order", {"who": "c04_fumi"}))
	var id := String(game.taken[0].id)
	clock.time += 201
	game.add_item(&"daikon", 3)
	assert_eq(backend.submit(BackendRequest.new(&"deliver_order", {"id": id})).error, &"order_ran_out", "too late")
	var r: BackendResult = backend.submit(BackendRequest.new(&"expire_orders", {}))
	assert_true(r.accepted and game.taken.is_empty(), "the order goes")
	assert_eq(int(game.hearts["c04_fumi"]), 1, "a heart lost")
	assert_true(OrderRules.visit_weight(game, _fumi()) < 1.0, "comes less for a while")
	clock.time += OrderRules.AWAY_SECONDS + 1
	assert_eq(OrderRules.visit_weight(game, _fumi()), 1.0, "and then as before")
	_teardown()


func test_relaxed_mode_doubles_the_time_and_orders_are_saved() -> void:
	_setup()
	OrderRules.set_relaxed(true)
	game.offers["c04_fumi"] = OrderRules.priced(game, _fumi(), {"daikon": 3}, 200)
	backend.submit(BackendRequest.new(&"take_order", {"who": "c04_fumi"}))
	assert_eq(int(game.taken[0].ends) - int(game.taken[0].started), 400, "relaxed: twice the time")
	OrderRules.set_relaxed(false)
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(back.taken.size(), 1, "taken orders are saved")
	back.free()
	_teardown()


func test_rarer_tiers_allow_more_time_and_pay_more() -> void:
	var common: RarityTier = load("res://data/rarity/common.tres")
	var legendary: RarityTier = load("res://data/rarity/legendary.tres")
	assert_true(legendary.order_seconds.x > common.order_seconds.y, "more time")
	assert_true(legendary.order_pay > common.order_pay, "more pay")
