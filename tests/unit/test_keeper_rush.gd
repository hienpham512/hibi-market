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
	assert_eq((ask.call() as BackendResult).error, &"rush_cap", "over his day's limit")
	backend.submit(BackendRequest.new(&"set_keeper_rush", {"who": "h_keeper", "on": true, "cap": 100000}))
	assert_true((ask.call() as BackendResult).accepted, "within the limit: rushed")
	var spent: int = MarketRules.keeper_rush_spent(game, "h_keeper")
	assert_true(spent > 0, "counted in the last 24 minutes (D941)")
	clock.time += MarketRules.WORK_LOG_SECONDS + 1
	assert_eq(MarketRules.keeper_rush_spent(game, "h_keeper"), 0, "24 minutes on: free again")
	_teardown()
