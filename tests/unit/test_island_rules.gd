extends "res://tests/test_case.gd"
## D823: the Lighthouse Island's places restored one after another, each from its Town level, paid, waited, finished.

func test_island_restoration() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var ask := func(a: StringName, p: Dictionary) -> BackendResult: return backend.submit(BackendRequest.new(a, p))
	assert_eq(IslandRules.places().size(), 10, "ten places, the lighthouse's great lamp last")
	assert_eq(String(IslandRules.places().back().id), "lighthouse_lamp", "the finale last")
	game.level = 9
	assert_eq(IslandRules.status(game, "landing"), "level", "the island opens at 10")
	assert_eq((ask.call(&"island_restore", {"place": "landing"}) as BackendResult).error, &"locked", "not yet")
	game.level = 20
	game.coins = 100000
	assert_eq((ask.call(&"island_restore", {"place": "landing"}) as BackendResult).error, &"locked", "the ship first (D832)")
	game.fox = 200
	for id: String in ["plank", "rope", "stone", "clay", "bamboo", "chochin_lantern", "iron_ore", "nail"]:
		game.add_item(StringName(id), 200)
	assert_true((ask.call(&"island_charter", {}) as BackendResult).accepted, "the ship chartered at the ticket office")
	assert_true(IslandRules.can_go(game), "the island open")
	assert_eq((ask.call(&"island_restore", {"place": "salt_house"}) as BackendResult).error, &"not_ready", "the landing first")
	var coins: int = game.coins
	assert_true((ask.call(&"island_restore", {"place": "landing"}) as BackendResult).accepted, "the landing restored")
	assert_eq(game.coins, coins - IslandRules.place("landing").coins, "paid")
	assert_eq(IslandRules.status(game, "landing"), "working", "its wait")
	assert_eq((ask.call(&"island_finish", {"place": "landing"}) as BackendResult).error, &"not_ready", "not before its time")
	clock.time += IslandRules.place("landing").seconds + 1
	var f: BackendResult = ask.call(&"island_finish", {"place": "landing"})
	assert_true(f.accepted and String(f.data.resident) == "i01_isamu", "the ferryman comes back")
	assert_eq(IslandRules.next_place(game), "salt_house", "then the salt house")
	# D836: a restored place makes its goods, collected when its basket is full
	var fish: int = game.count(&"isaki")  # (D926: its first basket full at once)
	assert_true((ask.call(&"island_collect", {"place": "landing"}) as BackendResult).accepted, "the landing's first catch")
	assert_eq(game.count(&"isaki"), fish + IslandRules.place("landing").yield_count, "isaki in the storehouse")
	assert_eq((ask.call(&"island_collect", {"place": "landing"}) as BackendResult).error, &"not_ready", "then not yet full")
	clock.time += int(IslandRules.place("landing").yield_hours * 3600.0)
	assert_true((ask.call(&"island_collect", {"place": "landing"}) as BackendResult).accepted, "full again after its wait")
	assert_eq(IslandRules.yield_left(game, "landing") > 0, true, "then it fills again")
	assert_eq(IslandRules.yield_left(game, "salt_house"), -1, "an unrestored place makes nothing")
	# D839: the sea glass exchange
	game.add_item(&"sea_glass", -game.count(&"sea_glass"))
	assert_eq((ask.call(&"island_trade", {"trade": 0}) as BackendResult).error, &"not_enough_materials", "no sea glass")
	game.add_item(&"sea_glass", 8)
	var pearls: int = game.count(&"pearl")
	assert_true((ask.call(&"island_trade", {"trade": 0}) as BackendResult).accepted, "8 sea glass for a pearl")
	assert_eq(game.count(&"pearl"), pearls + 1, "the pearl")
	assert_eq(game.count(&"sea_glass"), 0, "the glass spent")
	for d: IslandPlaceData in IslandRules.places().slice(1):
		ask.call(&"island_restore", {"place": String(d.id)})
		clock.time += d.seconds + 1
		f = ask.call(&"island_finish", {"place": String(d.id)})
	assert_true(f.accepted and bool(f.data.finale), "the great lamp: the finale")
	game.free()
	UtcClock.set_shared(null)
