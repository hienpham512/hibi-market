extends "res://tests/test_case.gd"
## Polish-03 #30: plot buying like Hibi Town's: the field's next plot one at a time, each dearer; once the field is all
## yours, plots placed anywhere in build mode, the cart paid on Done (one request), then each set down from it.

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
	game.coins = 100000
	game.level = 12
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_one_plot_at_a_time_each_dearer() -> void:
	_setup()
	var last: int = 0
	for k: int in MarketRules.LAND_BLOCKS.size():
		var coins: int = game.coins
		var r: BackendResult = _ask(&"buy_land", {"plot": MarketRules.first_unbought(game, false), "confirmed": true})
		assert_true(r.accepted, "plot %d bought" % k)
		var paid: int = coins - game.coins
		assert_true(paid >= last, "each plot costs at least the last (%d ≥ %d)" % [paid, last])
		last = paid
	assert_true(FarmLandRules.can_place_more(game, false), "the field all yours: more go anywhere")
	game.free()


func test_plots_from_the_cart() -> void:
	_setup()
	game.farm_land = MarketRules.LAND_BLOCKS.size()
	var price: int = FarmLandRules.price(game, false, "plot").x
	var coins: int = game.coins
	assert_true(_ask(&"pay_build_cart", {"items": [{"key": "plot:plot", "qty": 2}]}).accepted, "two plots paid in one request")
	assert_eq(coins - game.coins, price * 2, "the price of two")
	var c2: int = game.coins
	var r: BackendResult = _ask(&"place_extra_plot", {"x": -5.0, "z": -20.0, "kind": "plot", "owned": true})
	assert_true(r.accepted and game.coins == c2, "set down from the cart: no second payment")
	assert_eq(int(game.decor_owned.get("plot:plot", 0)), 1, "one left to place")
	game.paddy_land = 0
	assert_eq(_ask(&"pay_build_cart", {"items": [{"key": "plot:paddy", "qty": 1}]}).error, &"bad_request", "paddies only once the paddies are all yours")
	game.free()
