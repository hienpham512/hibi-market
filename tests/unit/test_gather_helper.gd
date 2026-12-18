extends "res://tests/test_case.gd"
## D808: the Gathering job: level 8, a one-day contract that ends on its own, 2 h work and 30 min rest, a pace by the
## spot's kind, the storehouse's tools first, then one bought from the allowance; the allowance back when let go.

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
	game.level = 7
	game.coins = 10000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## A ready forest spot he clears, with its find (a tree if there is one).
func _spot(group: String = "tree") -> Array:
	var any: Array = []
	for i: int in 200:
		var key: String = GamePlay.gather_key(i, &"forest")
		var f: ForestFindData = MarketRules.forest_find(game, key)
		if f != null and GatherHelper.clears(game, f) and MarketRules.gather_left(game, key) <= 0:
			if String(f.group) == group:
				return [key, f]
			if any.is_empty():
				any = [key, f]
	return any


func test_gathering_job() -> void:
	_setup()
	game.level = 5
	assert_true(_ask(&"hire_staff", {"who": "f01_hiro"}).accepted, "a helper hired")
	var who: String = String(game.staff.keys()[0])
	game.level = 7
	assert_eq(_ask(&"assign_staff", {"who": who, "job": "gather"}).error, &"locked", "opens at level 8")
	game.level = 8
	assert_true(_ask(&"assign_staff", {"who": who, "job": "gather"}).accepted, "on the job at level 8")
	assert_eq(GatherHelper.contract_left(game, who), MarketRules.MARKET_SECONDS, "a one-day contract")
	var sp: Array = _spot()
	assert_false(sp.is_empty(), "a forest spot to clear")
	var f: ForestFindData = sp[1]
	game.farm_items.erase(String(f.tool))
	var no: BackendResult = _ask(&"gather_turn", {"by": who, "spot": sp[0]})
	assert_eq(no.error, &"needs_allowance", "no tool, no allowance: refused")
	var purse0: int = game.coins
	assert_true(_ask(&"set_allowance", {"who": who, "coins": 1000}).accepted, "an allowance given")
	assert_eq(game.coins, purse0 - 1000, "taken from the purse")
	var coins_after: int = game.coins
	var t: BackendResult = _ask(&"gather_turn", {"by": who, "spot": sp[0]})
	assert_true(t.accepted and bool(t.data.bought), "a tool bought from the allowance")
	assert_eq(GatherHelper.allowance(game, who), 1000 - (game.farm_item_types[f.tool] as FarmItemData).price, "paid from the allowance")
	assert_eq(game.coins, coins_after, "not from the purse")
	if String(f.group) == "tree":
		assert_eq(int(t.data.seconds), 15, "a tree: 15 s at level 1")
	assert_eq(_ask(&"gather_turn", {"by": who, "spot": sp[0]}).error, &"not_ready", "his pace")
	clock.time += 125  # (2 hours of 60 s each have passed: the rest begins at 120 s)
	assert_eq(GatherHelper.status(game, who), "resting", "after 2 hours, 30 minutes' rest")
	assert_eq(_ask(&"gather_turn", {"by": who, "spot": sp[0]}).error, &"off_shift", "no clearing while resting")
	clock.time += MarketRules.MARKET_SECONDS
	# (D1062: paid by the day like every helper, his job renews itself: a day later he still works his shifts)
	assert_true(GatherHelper.status(game, who) in ["", "resting"], "still on the job a day later")
	assert_true(_ask(&"gather_turn", {"by": who, "spot": sp[0]}).error != &"contract_over", "no contract to run out")
	var left: int = GatherHelper.allowance(game, who)
	var purse: int = game.coins
	assert_true(_ask(&"let_go", {"who": who}).accepted, "let go")
	assert_eq(game.coins, purse + left, "what is left of the allowance comes back")
	_teardown()
