extends "res://tests/test_case.gd"
## D476: a farm helper works 2 game hours (120 s), then rests 30 game minutes (30 s), then works again.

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
	game.staff["f01_hiro"] = {"job": "fields", "level": 1, "xp": 0, "hired": clock.time}


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _tick() -> Array:
	return (backend.submit(BackendRequest.new(&"staff_rest", {"who": ["f01_hiro"]})).data as Dictionary).get("resting", [])


func test_work_then_rest_then_work() -> void:
	_setup()
	assert_true(_tick().is_empty(), "starts at work")
	clock.time += MarketRules.WORK_SECONDS - 1
	assert_true(_tick().is_empty(), "still working just before two game hours")
	clock.time += 1
	assert_eq(_tick(), ["f01_hiro"], "two game hours of work: a rest")
	assert_eq(MarketRules.resting_left(game, "f01_hiro"), MarketRules.REST_SECONDS, "thirty seconds of rest")
	clock.time += MarketRules.REST_SECONDS
	assert_true(_tick().is_empty(), "rested: back to work")
	clock.time += MarketRules.WORK_SECONDS - 1
	assert_true(_tick().is_empty(), "a new stretch of work from the rest's end")
	_teardown()
