extends "res://tests/test_case.gd"
## Polish-05 §2–§6 (D1244–D1255): the sea at 9, the port, the trade ship's partners and contracts, the Import shop's
## requests, the market mood, the mothership, voyages and the crew.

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


func test_port_and_contract() -> void:
	_setup()
	game.level = 9
	assert_eq((ask(&"repair_port") as BackendResult).error, &"locked", "the sea first")
	game.waters_open.append("sea")
	game.coins = 100000
	_stock({"plank": 100, "stone": 100, "rope": 50})
	assert_true(ask(&"repair_port").accepted, "the port repaired")
	assert_eq(game.coins, 100000 - int(SeaTrade.PORT_COST.coins), "paid once")
	assert_eq(ask(&"repair_port").error, &"already", "once")
	assert_eq(SeaTrade.partners().size(), 3, "three partners")
	# into port
	ask(&"sea_debug_ship", {"ship": "trade"})
	assert_true(bool(Ships.phase("cargo", game.now()).docked), "docked")
	var crates: Array = Ships.crates(game)
	assert_true(crates.size() >= 3 and crates.size() <= 6, "3–6 crates")
	for c: Dictionary in crates:
		assert_true(int(c.count) >= SeaTrade.CRATE_MIN and int(c.count) <= SeaTrade.CRATE_MAX, "30–150 a crate")
		_stock({String(c.item): int(c.count)})
	var partner := String(game.ships.cargo.partner)
	var coins: int = game.coins
	var fox: int = game.kokorozuke
	for i: int in crates.size():
		assert_true(ask(&"fill_crate", {"index": i}).accepted, "a crate filled")
		assert_eq(ask(&"fill_crate", {"index": i}).error, &"bad_request", "each pays once")
	assert_true(game.coins > coins, "paid")
	assert_true(game.kokorozuke >= fox + SeaTrade.BONUS_KOKORO, "the full contract's bonus")
	assert_eq(SeaTrade.friend_count(game, partner), 1, "friendship up once")
	assert_eq(int(game.lifetime.get("export_crate", 0)), crates.size(), "export crates counted")
	_teardown()


func test_import_requests() -> void:
	_setup()
	game.level = 9
	game.waters_open.append("sea")
	game.sea["port"] = true
	assert_true(ImportRequests.make_one(game, true).is_empty(), "no Import shop, no requests")
	game.lots["test_lot"] = "imported_goods"
	assert_eq(game.built_now("imported_goods"), 1, "an Import shop stands")
	_stock({"porcelain": 20, "glassware": 20, "kokuto": 20, "wool": 20, "silk": 20})
	var made: int = 0
	for i: int in 20:
		if not ImportRequests.make_one(game, true).is_empty():
			made += 1
	if game.built_now("imported_goods") > 0:
		assert_eq(made, ImportRequests.WINDOW_MOST, "at most 5 in 48 minutes, 5 open")
		var req: Dictionary = ImportRequests.open_requests(game)[0]
		for item: Variant in req.goods:
			assert_true(SeaTrade.import_goods().has(String(item)), "only imported goods")
		var coins: int = game.coins
		assert_true(ask(&"deliver_import_request", {"id": int(req.id)}).accepted, "delivered in time")
		assert_eq(game.coins, coins + int(req.value), "paid its value")
		# a missed one: 30% back, once
		var miss: Dictionary = ImportRequests.open_requests(game)[0]
		game.coins = 10000
		clock.time = int(miss.due) + 1
		var who := String(miss.who)
		game.hearts[who] = 3
		ImportRequests.tick(game)
		assert_true(game.coins <= 10000 - ImportRequests.payback(miss), "30% paid back")
		if not who.is_empty():
			assert_eq(int(game.hearts.get(who, 0)), 2, "a heart lost")
		assert_true(int(game.lifetime.get("import_request_missed", 0)) >= 1, "counted")
		assert_false(ImportRequests.open_requests(game).has(miss), "settled once")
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


func test_mothership_voyage_crew() -> void:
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
	assert_true(IslandRules.can_go(game), "the island reached by it")
	assert_true(ask(&"travel", {"to": "island"}).data.first, "the first arrival told")
	assert_true(Voyages.on_island(game), "on the island")
	assert_true(ask(&"travel", {"to": "mainland"}).accepted, "back")
	# a voyage with pirates: never more than 10% lost
	game.sea["waiting"] = 20
	ask(&"set_sail", {"ride": false})
	ask(&"voyage_end", {"skip": true})
	clock.time += 100
	ask(&"voyage_end")
	game.sea["waiting"] = 20
	assert_true(ask(&"set_sail", {"ride": false}).accepted, "sailing")
	ask(&"voyage_debug", {"event": "pirates"})
	var income: int = int(game.sea.voyage.income)
	var r: BackendResult = ask(&"voyage_pirates", {"cut": 2})
	assert_true(int(r.data.lost) <= int(ceil(income * 0.1)), "at most 10% lost")
	var coins: int = game.coins
	ask(&"voyage_end", {"skip": true})
	assert_eq(game.coins, coins + income - int(r.data.lost), "the rest paid")
	# the crew: wages at midnight, debt when unpaid, capped
	game.coins = 20000
	_stock({"rope": 100, "plank": 100, "rice": 30})
	assert_eq(ask(&"hire_crew", {"role": "sailor"}).error, &"not_ready", "a captain first")
	assert_true(ask(&"hire_crew", {"role": "captain"}).accepted, "a captain hired")
	clock.time += Voyages.GAME_DAY
	Voyages.tick(game)
	assert_false(bool(game.sea.get("crew_stopped", false)), "the first wage paid")
	game.coins = 0
	game.add_item(&"rice", -game.count(&"rice"))
	clock.time += Voyages.GAME_DAY
	Voyages.tick(game)
	assert_true(bool(game.sea.get("crew_stopped", false)), "unpaid: the crew stops")
	var owed: int = Voyages.debt(game)
	assert_true(owed > 0, "a debt")
	clock.time += Voyages.GAME_DAY * 3
	assert_eq(Voyages.debt(game), int(round(owed * 1.3)), "10% a day")
	clock.time += Voyages.GAME_DAY * 30
	assert_eq(Voyages.debt(game), owed * 2, "capped at +100%")
	game.coins = 100000
	assert_true(ask(&"pay_debt").accepted, "paid")
	assert_true(Voyages.crew_sails(game), "the crew back")
	_teardown()


func test_island_projects() -> void:
	_setup()
	assert_eq(IslandRules.places().size(), 9, "nine projects")
	game.level = 10
	game.coins = 10_000_000
	game.fox = 100000
	assert_eq(ask(&"island_restore", {"place": "port_beach"}).error, &"locked", "the mothership first")
	assert_eq(ask(&"island_charter").error, &"replaced", "the old charter gone")
	game.sea["mothership"] = true
	game.island["ship"] = true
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
