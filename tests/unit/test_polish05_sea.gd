extends "res://tests/test_case.gd"
## Polish-05 §2–§6 (D1244–D1255), D1375: the sea at 9, the port, the market mood, the mothership and its crew, the
## island's projects; the big ships, tickets and liner gone.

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


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func ask(a: StringName, p: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(a, p))


func _stock(items: Dictionary) -> void:
	for k: String in items:
		game.add_item(StringName(k), int(items[k]))


func test_levels_moved() -> void:
	assert_eq(MarketRules.MOUNTAIN_LEVEL, 8, "the mountain at 8")
	assert_eq(int(MarketRules.WATERS["sea"][0]), 9, "the sea at 9")
	assert_eq(MarketRules.chapter_level(13), 8, "the mountain path at 8")
	assert_eq(MarketRules.chapter_level(14), 9, "the open sea at 9")
	assert_eq(MarketRules.chapter_level(15), 10, "Grandmother's lantern at 10")


func test_port_repair() -> void:
	_setup()
	game.level = 9
	assert_eq((ask(&"repair_port") as BackendResult).error, &"locked", "the sea first")
	game.waters_open.append("sea")
	game.coins = 100000
	_stock({"plank": 100, "stone": 100, "rope": 50})
	assert_true(ask(&"repair_port").accepted, "the port repaired")
	assert_eq(game.coins, 100000 - int(SeaTrade.PORT_COST.coins), "paid once")
	assert_eq(ask(&"repair_port").error, &"already", "once")
	assert_eq(SeaTrade.partners().size(), 3, "three partners (the goods from far ports)")
	_teardown()


## D1375: the tickets, passengers, liner, contracts and pre-orders gone; only the port's repair and the small boats.
func test_big_ships_gone() -> void:
	_setup()
	for a: StringName in [&"fill_crate", &"buy_trader", &"preorder_import", &"set_sail", &"voyage_end", &"office_upgrade",
			&"pay_debt", &"island_charter", &"sea_debug_ship"]:
		assert_false(ask(a).accepted, "%s is gone" % a)
	assert_true(ask(&"sea_tick").accepted, "the sea's tick still answers")
	_teardown()


## D1375: an old save's ticket office and import shop are taken down: their price back, their shelves to the storehouse.
func test_removed_buildings_refunded() -> void:
	_setup()
	game.coins = 0
	game.market_pieces.append({"uid": "t1", "id": "ship_ticket_office", "x": 0, "z": 0, "turn": 0, "bp": false})
	game.market_pieces.append({"uid": "i1", "id": "imported_goods", "x": 4, "z": 0, "turn": 0, "bp": false})
	game.market_pieces.append({"uid": "i2", "id": "imported_goods", "x": 8, "z": 0, "turn": 0, "bp": true})
	game.lots["i1"] = "imported_goods"
	game.stock["i1"] = {"silk": 3}
	game.build_inventory["imported_goods"] = 1
	game.sea = {"port": true, "waiting": 12, "debt": 400, "office": {"windows": 1}, "crew": {"captain": {}, "cook": {}}}
	var silk: int = game.count(&"silk")
	MarketRules.retire_removed(game)
	assert_eq(game.market_pieces.size(), 0, "all taken down")
	assert_eq(game.coins, 800 + 480, "the built ones' price back (not the blueprint's)")
	assert_eq(game.count(&"silk"), silk + 3, "the shelf's goods to the storehouse")
	assert_false(game.lots.has("i1"), "no shop left")
	assert_false(game.build_inventory.has("imported_goods"), "none kept to place")
	assert_false(game.sea.has("waiting") or game.sea.has("debt") or game.sea.has("office"), "tickets, debt, office dropped")
	assert_true(Voyages.crew_hired(game, "captain") and Voyages.crew_hired(game, "sailors"), "the hired crew kept")
	_teardown()


func test_mood() -> void:
	_setup()
	assert_eq(MarketMood.tier(game), MarketMood.Tier.CALM, "Calm to start")
	for i: int in 3:
		game.record(&"thief_escaped")
	assert_true(MarketMood.value(game) < 0.0, "a thief escaping lowers it")
	game.record(&"festival")
	game.record(&"festival")
	assert_true(MarketMood.value(game) > 0.0, "a festival raises it")
	var v: float = MarketMood.value(game)
	clock.time += 600
	assert_true(MarketMood.value(game) < v, "it drifts back toward Calm")
	game.record(&"harvest")
	assert_eq(MarketMood.history(game).size(), 5, "only the listed sources move it")
	ask(&"mood_debug_set", {"value": -80})
	assert_eq(MarketMood.tier(game), MarketMood.Tier.UPSET, "Upset")
	assert_eq(MarketMood.effect(game, "customers"), 0.7, "fewer customers")
	assert_eq(MarketMood.effect(game, "rare"), 0.0, "no rare customers")
	ask(&"mood_debug_set", {"value": 80})
	assert_eq(MarketMood.effect(game, "tips"), 1.2, "Thriving: +20% tips")
	_teardown()


## D1375: click the mothership: unlock her, hire the captain then the sailors (once), then sail at once.
func test_mothership_crew_travel() -> void:
	_setup()
	game.level = 10
	game.waters_open.append("sea")
	game.sea["port"] = true
	assert_eq(ask(&"unlock_mothership").error, &"not_enough_coins", "88,888 coins")
	game.coins = 100000
	game.kokorozuke = 700
	_stock(Voyages.MOTHERSHIP_COST.items)
	assert_true(ask(&"unlock_mothership").accepted, "unlocked")
	assert_eq(game.coins, 100000 - 88888, "exactly its cost")
	assert_eq(game.kokorozuke, 700 - 666, "666 kokorozuke")
	assert_eq(ask(&"unlock_mothership").error, &"already", "once")
	assert_false(IslandRules.can_go(game), "no crew yet: not to the island")
	assert_eq(ask(&"travel", {"to": "island"}).error, &"no_crew", "the crew first")
	assert_eq(ask(&"hire_crew", {"role": "sailors"}).error, &"captain_first", "the captain first")
	game.coins = 0
	assert_eq(ask(&"hire_crew", {"role": "captain"}).error, &"not_enough_coins", "the captain's pay")
	game.coins = 20000
	_stock({"rope": 100, "plank": 100, "onigiri": 30})
	assert_true(ask(&"hire_crew", {"role": "captain"}).accepted, "the captain hired")
	assert_eq(ask(&"hire_crew", {"role": "captain"}).error, &"already", "once")
	var r: BackendResult = ask(&"hire_crew", {"role": "sailors"})
	assert_true(r.accepted and bool(r.data.ready), "the sailors hired: ready")
	assert_eq(game.coins, 20000 - 5000 - 4000, "both paid once")
	assert_eq(int(game.lifetime.get("crew_ready", 0)), 1, "counted for the chapter")
	assert_true(IslandRules.can_go(game), "the island reached")
	assert_true(ask(&"travel", {"to": "island"}).data.first, "the first arrival told")
	assert_true(Voyages.on_island(game), "on the island")
	assert_false(ask(&"travel", {"to": "island"}).accepted, "already there")
	assert_true(ask(&"travel", {"to": "mainland"}).accepted, "back")
	assert_false(ask(&"travel", {"to": "island"}).data.first, "told once")
	var coins: int = game.coins
	clock.time += 86400 * 5
	assert_eq(game.coins, coins, "no wages, no debt")
	_teardown()


func test_island_projects() -> void:
	_setup()
	assert_eq(IslandRules.places().size(), 9, "nine projects")
	game.level = 10
	game.coins = 10_000_000
	game.fox = 100000
	assert_eq(ask(&"island_restore", {"place": "port_beach"}).error, &"locked", "the mothership first")
	game.sea["mothership"] = true
	game.sea["crew"] = {"captain": {}, "sailors": {}}
	for id: String in ["wood", "rope", "stone", "plank", "nail", "bamboo", "rice", "charcoal", "candle", "iron_ore", "pearl",
			"dyed_cloth", "porcelain", "koban", "beeswax"]:
		game.add_item(StringName(id), 5000)
	var d: IslandPlaceData = IslandRules.place("port_beach")
	for s: int in d.stages:
		assert_true(ask(&"island_restore", {"place": "port_beach"}).accepted, "a stage paid")
		clock.time += d.seconds + 1
		var f: BackendResult = ask(&"island_finish", {"place": "port_beach"})
		assert_eq(int(f.data.stage), s + 1, "its stage")
	assert_true(IslandRules.restored(game, "port_beach"), "restored after its stages")
	assert_eq(IslandRules.started(game), 1, "one project started")
	var last: BackendResult
	for p: IslandPlaceData in IslandRules.places().slice(1):
		for s: int in p.stages:
			ask(&"island_restore", {"place": String(p.id)})
			clock.time += p.seconds + 1
			last = ask(&"island_finish", {"place": String(p.id)})
			if String(p.id) == "lantern_flame" and s == p.stages - 1:
				assert_true(bool(last.data.finale), "the flame relit: the finale")
	assert_eq(int(game.lifetime.get("lantern_relit", 0)), 1, "relit once")
	_teardown()


func test_old_island_save_migrates() -> void:
	_setup()
	game.island = {"restored": ["landing", "salt_house", "drying_racks"], "ship": true}
	assert_eq(IslandRules.next_place(game), "keeper_house", "landing → port, salt house → fields, racks → onsen: the house next")
	assert_true(IslandRules.restored(game, "onsen"), "nothing restored lost")
	assert_true(Voyages.mothership(game), "the old charter kept as the mothership")
	_teardown()
