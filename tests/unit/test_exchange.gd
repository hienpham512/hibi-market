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
	# (D1371: each kind at its own rate, by rarity: common 30, uncommon 10, rare 3 for one night coin)
	_setup()
	game.add_item(&"zori", 40)
	game.add_item(&"old_anchor", 7)
	game.add_item(&"pearl", 5)
	assert_eq(_ask(&"sell_junk", {"item": "zori", "lots": 1}).error, &"not_built", "the dealer first")
	_place("junk_dealer")
	assert_eq(ExchangeRules.junk_rate(game, "zori"), 30, "a common one: 30 for 1")
	assert_eq(ExchangeRules.junk_rate(game, "old_anchor"), 3, "a rare one: 3 for 1")
	assert_eq(ExchangeRules.junk_rate(game, "pearl"), 0, "the pearl is not junk")
	assert_eq(_ask(&"sell_junk", {"item": "pearl", "lots": 1}).error, &"bad_request", "not taken")
	assert_eq(_ask(&"sell_junk", {"item": "zori", "lots": 2}).error, &"not_enough", "40 sandals: one lot")
	var k0: int = game.kokorozuke
	assert_true(_ask(&"sell_junk", {"item": "zori", "lots": 1}).accepted, "sandals sold")
	assert_eq(game.count(&"zori"), 10, "30 taken")
	assert_true(_ask(&"sell_junk", {"item": "old_anchor", "lots": 2}).accepted, "anchors sold")
	assert_eq(game.count(&"old_anchor"), 1, "6 taken")
	assert_eq(game.kokorozuke - k0, 3, "1 + 2 night coins")
	assert_eq(game.count(&"pearl"), 5, "the pearl untouched")
	_teardown()


## D1372: Old Tetsu sells the junk in his bag at the dealer; what is short of a night coin goes to the storehouse.
func test_tetsu_sells_his_junk() -> void:
	_setup()
	game.tetsu["river_0"] = {"level": 3, "basket": {"ayu": 4, "zori": 31, "old_anchor": 3}}
	assert_eq(_ask(&"tetsu_sell_junk", {"part": "river_0"}).error, &"not_built", "the dealer first")
	_place("junk_dealer")
	var k0: int = game.kokorozuke
	var r: BackendResult = _ask(&"tetsu_sell_junk", {"part": "river_0"})
	assert_true(r.accepted, "sold")
	assert_eq(game.kokorozuke - k0, 2, "30 sandals: 1, 3 anchors: 1")
	assert_eq(game.count(&"zori"), 1, "the odd sandal to the storehouse")
	assert_eq((game.tetsu["river_0"].basket as Dictionary), {"ayu": 4}, "only his fish left in the bag")
	assert_eq(_ask(&"tetsu_sell_junk", {"part": "river_0"}).error, &"nothing_ready", "no junk left")
	_teardown()
