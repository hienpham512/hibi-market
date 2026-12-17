extends "res://tests/test_case.gd"
## D755 (the owner: "with only 1 or 2 fish chosen, Tetsu still catches 12 of them"): the chosen kinds are about half his
## catch; the rest is his usual catch.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend
var was: bool


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 50000
	was = GameState.shifts_on
	GameState.shifts_on = false  # (at work whatever the hour)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	GameState.shifts_on = was
	game.free()
	UtcClock.set_shared(null)


func test_order_is_mixed_in() -> void:
	_setup()
	var parts: Dictionary = MarketRules.water_plots(load(MarketRules.MARKET_TERRAIN) as WorldTerrain)
	var part: String = String(parts.keys()[0])
	game.water_plots.append(part)
	assert_true(backend.submit(BackendRequest.new(&"hire_tetsu", {"part": part})).accepted, "hired")
	var water: String = String((parts[part] as Dictionary).water)
	var pick: String = ""
	for item: ItemData in game.items.values():  # (a common fish of his water, in the Fish Book)
		if item.kind == ItemData.Kind.FISH and String(item.water) == water and CatchRoll.rank(item) == 0:
			pick = String(item.id)
			break
	assert_true(not pick.is_empty(), "his water has a common fish")
	game.lifetime["catch_" + pick] = 1
	assert_true(backend.submit(BackendRequest.new(&"tetsu_order", {"part": part, "fish": [pick]})).accepted, "one kind ordered")
	var chosen: int = 0
	var other: int = 0
	for i: int in 400:  # (many catches, the bag emptied each time)
		clock.time += 61
		game.tetsu[part]["next"] = 0
		game.tetsu[part]["basket"] = {}
		var r: BackendResult = backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part}))
		if not r.accepted:
			continue
		if String(r.data.fish) == pick:
			chosen += 1
		else:
			other += 1
	var share: float = float(chosen) / float(maxi(1, chosen + other))
	assert_true(other > 0, "his usual catch comes too (%d chosen, %d other)" % [chosen, other])
	assert_true(share > 0.4 and share < 0.85, "about half or a little more is the chosen kind (%.2f)" % share)
	_teardown()
