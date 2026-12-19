extends "res://tests/test_case.gd"
## D499: trees can be rushed; the order keeper rushes only when allowed, with coins, up to his day's limit.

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
	game.level = 30
	game.coins = 100000
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _tree() -> String:
	var t: TreeData = game.tree_types.values()[0]
	game.orchard["orchard:0"] = {"tree": String(t.id), "planted_at": game.now(), "picked_at": 0}
	return "orchard:0"


func test_a_tree_can_be_rushed() -> void:
	_setup()
	var key: String = _tree()
	assert_true(MarketRules.rush_left(game, "tree", key) > 0, "a young tree has time left")
	var r: BackendResult = backend.submit(BackendRequest.new(&"rush", {"kind": "tree", "key": key, "pay": "coins"}))
	assert_true(r.accepted, "rushed")
	assert_true(MarketRules.fruit_progress(game, key) >= 1.0, "its fruit ripe now")
	_teardown()


func test_keeper_rushes_only_when_allowed_and_within_the_limit() -> void:
	_setup()
	game.staff["h_keeper"] = {"job": "orders", "level": 1, "xp": 0, "hired": clock.time}
	var key: String = _tree()
	var ask := func() -> BackendResult:
		return backend.submit(BackendRequest.new(&"rush", {"kind": "tree", "key": key, "pay": "coins", "by": "h_keeper"}))
	backend.submit(BackendRequest.new(&"set_keeper_rush", {"who": "h_keeper", "on": false, "cap": 1}))  # (D817: on by default)
	assert_eq((ask.call() as BackendResult).error, &"not_allowed", "not allowed when turned off")
	assert_true(backend.submit(BackendRequest.new(&"set_keeper_rush", {"who": "h_keeper", "on": true, "cap": 1})).accepted, "allowed")
	# (D1187, the owner: "no limit, as long as the player has coins and night coins; with neither they wait")
	game.coins = 0
	game.kokorozuke = 0
	assert_eq((ask.call() as BackendResult).error, &"not_enough_coins", "no coins, no kokorozuke: he waits")
	game.kokorozuke = 100
	var kz: int = MarketRules.rush_price(game, "tree", key).y
	assert_true((ask.call() as BackendResult).accepted, "no coins: rushed with kokorozuke (no cap)")
	assert_eq(game.kokorozuke, 100 - kz, "its kokorozuke price")
	_tree()
	game.coins = 100000
	assert_true((ask.call() as BackendResult).accepted, "with coins: rushed with coins, no daily limit")
	assert_eq(game.kokorozuke, 100 - kz, "kokorozuke kept while coins last")
	_teardown()
