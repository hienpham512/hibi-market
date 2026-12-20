extends "res://tests/test_case.gd"
## D1366: gold koban for night coins at a temple; junk for night coins at the junk dealer, 30 pieces a coin.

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
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func _place(id: String) -> void:
	game.market_pieces.append({"id": id, "uid": id + "_1", "x": 0, "z": 0})


func test_koban_for_night_coins_at_a_temple() -> void:
	_setup()
	game.add_item(&"koban", 3)
	var k0: int = game.kokorozuke
	assert_eq(_ask(&"trade_koban", {"n": 1}).error, &"not_built", "a temple first")
	_place(TempleRules.TEMPLES[0])
	assert_eq(_ask(&"trade_koban", {"n": 4}).error, &"not_enough", "only what is in hand")
	var r: BackendResult = _ask(&"trade_koban", {"n": 2})
	assert_true(r.accepted, "traded")
	assert_eq(game.kokorozuke - k0, 2 * ExchangeRules.KOBAN_KOKORO, "30 night coins each")
	assert_eq(game.count(&"koban"), 1, "two koban gone")
	_teardown()


func test_junk_for_night_coins_at_the_dealer() -> void:
	_setup()
	game.add_item(&"zori", 40)
	game.add_item(&"old_anchor", 25)
	game.add_item(&"pearl", 5)
	assert_eq(_ask(&"sell_junk", {"lots": 1}).error, &"not_built", "the dealer first")
	_place("junk_dealer")
	assert_eq(ExchangeRules.junk_count(game), 65, "the pearl is not junk")
	assert_eq(ExchangeRules.junk_lots(game), 2, "65 pieces: two lots")
	assert_eq(_ask(&"sell_junk", {"lots": 3}).error, &"not_enough", "only whole lots there are")
	var k0: int = game.kokorozuke
	var r: BackendResult = _ask(&"sell_junk", {"lots": 1})
	assert_true(r.accepted, "sold")
	assert_eq(game.kokorozuke - k0, 1, "one night coin for 30")
	assert_eq(game.count(&"zori"), 10, "the commonest go first")
	assert_eq(game.count(&"old_anchor"), 25, "the rarer kept")
	assert_eq(game.count(&"pearl"), 5, "the pearl untouched")
	_teardown()
