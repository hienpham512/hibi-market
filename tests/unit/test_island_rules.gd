extends "res://tests/test_case.gd"
## D823: the Lighthouse Island's places restored one after another, each from its Town level, paid, waited, finished.

func test_island_restoration() -> void:
	# (polish-05 §1, D1257: Hoshimi-jima's nine projects, reached only by the mothership; restoration itself:
	# test_polish05_sea.test_island_projects)
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var ask := func(a: StringName, p: Dictionary) -> BackendResult: return backend.submit(BackendRequest.new(a, p))
	assert_eq(IslandRules.places().size(), 9, "nine projects")
	assert_eq(String(IslandRules.places()[0].id), "port_beach", "the port and beach first")
	game.level = 20
	game.coins = 1000000
	assert_eq((ask.call(&"island_restore", {"place": "port_beach"}) as BackendResult).error, &"locked", "the mothership first")
	game.sea["mothership"] = true
	game.sea["crew"] = {"captain": {}, "sailors": {}}  # (D1375: the island reached once her crew is aboard)
	game.fox = 2000
	for id: String in ["wood", "rope", "stone"]:
		game.add_item(StringName(id), 500)
	assert_eq((ask.call(&"island_restore", {"place": "keeper_house"}) as BackendResult).error, &"not_ready", "the port first")
	var d: IslandPlaceData = IslandRules.place("port_beach")
	for s: int in d.stages:
		assert_true((ask.call(&"island_restore", {"place": "port_beach"}) as BackendResult).accepted, "a stage")
		assert_eq((ask.call(&"island_finish", {"place": "port_beach"}) as BackendResult).error, &"not_ready", "not before its time")
		clock.time += d.seconds + 1
		ask.call(&"island_finish", {"place": "port_beach"})
	assert_eq(IslandRules.next_place(game), "keeper_house", "then the keeper's house")
	var fish: int = game.count(&"reef_fish")
	assert_true((ask.call(&"island_collect", {"place": "port_beach"}) as BackendResult).accepted, "the port's first catch")
	assert_eq(game.count(&"reef_fish"), fish + d.yield_count, "parrotfish in the storehouse")
	assert_eq((ask.call(&"island_collect", {"place": "port_beach"}) as BackendResult).error, &"not_ready", "then not yet full")
	assert_eq(IslandRules.yield_left(game, "fields"), -1, "an unrestored place makes nothing")
	game.add_item(&"sea_glass", 8)
	var pearls: int = game.count(&"pearl")
	assert_true((ask.call(&"island_trade", {"trade": 0}) as BackendResult).accepted, "8 sea glass for a pearl")
	assert_eq(game.count(&"pearl"), pearls + 1, "the pearl")
	game.free()
	UtcClock.set_shared(null)