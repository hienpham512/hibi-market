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


func test_order_only_the_chosen_kinds() -> void:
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
	# (D1161: only the chosen kind, or a bit of junk; never another fish; his bag of 12 fills)
	var chosen: int = 0
	var junk: int = 0
	var other: int = 0
	game.tetsu[part]["basket"] = {}
	for i: int in 60:
		clock.time += 61
		game.tetsu[part]["next"] = 0
		var r: BackendResult = backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part}))
		if not r.accepted:
			break
		var it: ItemData = game.items[StringName(String(r.data.fish))]
		if String(r.data.fish) == pick:
			chosen += int(r.data.count)
		elif it.catch_kind == &"junk":
			junk += int(r.data.count)
		else:
			other += 1
	assert_eq(other, 0, "never another fish")
	assert_eq(chosen + junk, 12, "the bag fills: %d chosen, %d junk" % [chosen, junk])
	assert_true(chosen >= 6, "mostly the chosen kind (%d)" % chosen)
	# two kinds: an equal share each (6 and 6, less what junk takes)
	var second: String = ""
	for item: ItemData in game.items.values():
		if item.kind == ItemData.Kind.FISH and String(item.water) == water and CatchRoll.rank(item) == 0 and String(item.id) != pick:
			second = String(item.id)
			break
	if not second.is_empty():
		game.lifetime["catch_" + second] = 1
		game.tetsu[part]["level"] = 2  # (two kinds from his level 2)
		assert_true(backend.submit(BackendRequest.new(&"tetsu_order", {"part": part, "fish": [pick, second]})).accepted, "two kinds")
		game.tetsu[part]["basket"] = {}
		for i: int in 60:
			clock.time += 61
			game.tetsu[part]["next"] = 0
			if not backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part})).accepted:
				break
		var bag: Dictionary = game.tetsu[part]["basket"]
		assert_true(int(bag.get(pick, 0)) <= 6 and int(bag.get(second, 0)) <= 6, "at most 6 of each: %s" % str(bag))
	_teardown()
