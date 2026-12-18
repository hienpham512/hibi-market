extends "res://tests/test_case.gd"
## D1003, D1042, D1054: a good marked for the helpers to do first counts what comes in from its marking; at its "Until"
## it leaves the list and its count goes back to 0, also when the limit is set under what it has made already.

var game: GameState
var backend: LocalBackend


func _setup() -> void:
	var clock := FixedUtcClock.new()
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


func test_until_counts_from_marking_and_leaves_at_its_limit() -> void:
	_setup()
	game.add_item(&"azuki", 40)  # (already stored: not counted)
	assert_true(_ask(&"set_helpers_first", {"item": "azuki", "on": true}).accepted, "marked")
	assert_eq(PriorityRules.made_first(game, "azuki"), 0, "counted from now")
	game.add_item(&"azuki", 12)
	assert_eq(PriorityRules.made_first(game, "azuki"), 12, "what came in since")
	assert_true(_ask(&"set_helpers_first", {"item": "azuki", "on": true, "limit": 20}).accepted, "until 20")
	assert_true(game.helpers_first.has("azuki"), "12 of 20: still first")
	game.add_item(&"azuki", 9)
	assert_true(PriorityRules.first_done(game, "azuki"), "21 of 20: done")
	var off: BackendResult = _ask(&"clear_reached_first", {})
	assert_eq((off.data.off as Array).size(), 1, "taken off the list")
	assert_true(not game.helpers_first.has("azuki") and PriorityRules.made_first(game, "azuki") == 0, "off, its count back to 0")
	_ask(&"set_helpers_first", {"item": "wheat", "on": true})
	game.add_item(&"wheat", 51)
	var r: BackendResult = _ask(&"set_helpers_first", {"item": "wheat", "on": true, "limit": 10})
	assert_true(r.accepted and bool(r.data.get("off", false)), "a limit under what it made: reached at once")
	assert_true(not game.helpers_first.has("wheat") and PriorityRules.made_first(game, "wheat") == 0, "off the list, back to 0")
	game.free()


## D1080 (the owner: "clicking Helpers first: 5 by default; Until 0 takes it off the list").
func test_default_five_and_zero_takes_it_off() -> void:
	_setup()
	assert_true(_ask(&"set_helpers_first", {"item": "tofu", "on": true}).accepted, "marked")
	assert_eq(int(game.helpers_first_limit.get("tofu", 0)), PriorityRules.FIRST_LIMIT_DEFAULT, "until 5 by default")
	var r: BackendResult = _ask(&"set_helpers_first", {"item": "tofu", "on": true, "limit": 0})
	assert_true(r.accepted and bool(r.data.get("off", false)), "until 0: off")
	assert_true(not game.helpers_first.has("tofu"), "off the list")
	game.free()
