extends "res://tests/test_case.gd"
## D1378: Hoshimi-jima as a town: tourists, shops and tills, the workshop, wishes, helpers, fireworks nights and the
## grand festival.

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
	game.level = 20
	game.sea["mothership"] = true
	game.sea["crew"] = {"captain": {}, "sailors": {}}


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(a: StringName, p: Dictionary = {}) -> BackendResult:
	return backend.submit(BackendRequest.new(a, p))


func _restore(ids: Array) -> void:
	for id: Variant in ids:
		(IslandRules._i(game).restored as Array).append(String(id))


func test_tourists_open_with_the_keeper_house() -> void:
	_setup()
	assert_false(IslandTown.is_open(game), "no tourists before the port and the keeper's house")
	assert_eq(_ask(&"island_stock", {"shop": "souvenir_shop", "item": "shell_charm", "n": 1}).error, &"locked", "its shop shut")
	_restore(["port_beach", "keeper_house"])
	assert_true(IslandTown.is_open(game), "the island's tourists")
	assert_eq(IslandTown.renown(game), 1, "a first star")
	assert_true(IslandTown.shop_open(game, "souvenir_shop"), "the souvenir shop opens with them")
	assert_false(IslandTown.shop_open(game, "tea_house"), "the tea house waits for the fields")
	assert_false(IslandTown.shop_open(game, "import_shop"), "the import shop for the reef pier")
	assert_eq(IslandTown.rate(game), IslandTown.BASE_RATE, "so many an hour")
	_restore(["fields", "onsen"])
	assert_true(absf(IslandTown.rate(game) - (IslandTown.BASE_RATE + 2 * IslandTown.RATE_EACH) * IslandTown.ONSEN_RATE) < 0.01, "more with each project, the onsen")
	_teardown()


func test_shops_sell_to_tourists() -> void:
	_setup()
	_restore(["port_beach", "keeper_house"])
	game.add_item(&"shell_charm", 30)
	game.add_item(&"onigiri", 5)
	assert_eq(_ask(&"island_stock", {"shop": "souvenir_shop", "item": "onigiri", "n": 1}).error, &"wrong_item", "souvenirs only")
	var r: BackendResult = _ask(&"island_stock", {"shop": "souvenir_shop", "item": "shell_charm", "n": 25})
	assert_true(r.accepted and int(r.data.n) == IslandTown.SLOT_SIZE, "a shelf holds ten")
	_ask(&"island_stock", {"shop": "souvenir_shop", "item": "shell_charm", "n": 25})
	assert_eq(game.count(&"shell_charm"), 10, "two shelves from the storehouse")
	assert_eq(_ask(&"island_till", {"shop": "souvenir_shop"}).error, &"not_ready", "an empty till")
	_ask(&"island_tick")
	clock.time += 3 * 3600
	var t: BackendResult = _ask(&"island_tick")
	assert_eq(int(t.data.visitors), 12, "three hours: twelve tourists")
	assert_true(int(t.data.sold) > 6 and int(t.data.sold) <= 12, "most of them buy")
	var price: int = IslandTown.price(game, IslandTown.shop("souvenir_shop"), "shell_charm")
	assert_eq(price, roundi(120 * 1.5), "half again over the market price")
	assert_eq(IslandTown.till(game, "souvenir_shop"), int(t.data.sold) * price, "the takings in its till")
	var coins: int = game.coins
	assert_true(_ask(&"island_till", {"shop": "souvenir_shop"}).accepted, "the till emptied")
	assert_eq(game.coins, coins + int(t.data.sold) * price, "the coins")
	clock.time += 100 * 3600
	t = _ask(&"island_tick")
	assert_true(int(t.data.visitors) <= roundi(IslandTown.BASE_RATE * IslandTown.CATCH_UP) + 1, "long away: ten hours at most")
	var left: int = 0
	var k_full: int = -1
	for k: int in IslandTown.shelves(game, "souvenir_shop").size():
		var s: Array = IslandTown.shelves(game, "souvenir_shop")[k]
		left += int(s[1])
		if int(s[1]) > 0:
			k_full = k
	assert_true(left < 20 - int(t.data.sold) + 1, "sold from its shelves")
	if k_full >= 0:
		var have: int = game.count(&"shell_charm")
		var n: int = int(IslandTown.shelves(game, "souvenir_shop")[k_full][1])
		assert_true(_ask(&"island_unstock", {"shop": "souvenir_shop", "slot": k_full}).accepted, "a shelf taken back")
		assert_eq(game.count(&"shell_charm"), have + n, "to the storehouse")
	_teardown()


func test_workshop_and_helper() -> void:
	_setup()
	_restore(["port_beach", "keeper_house"])
	assert_eq(_ask(&"island_craft", {"recipe": "pearl_kanzashi"}).error, &"locked", "pearls after the reef pier")
	assert_eq(_ask(&"island_craft", {"recipe": "shell_charm"}).error, &"not_enough_materials", "shells and rope")
	game.add_item(&"sazae", 10)
	game.add_item(&"rope", 10)
	var r: BackendResult = _ask(&"island_craft", {"recipe": "shell_charm"})
	assert_eq(int(r.data.ready), clock.time + 1200, "its wait")
	assert_true(_ask(&"island_helper", {"who": "i01_isamu", "job": "workshop"}).accepted, "Isamu helps at the workshop")
	r = _ask(&"island_craft", {"recipe": "shell_charm"})
	assert_eq(int(r.data.ready), clock.time + 1200 + 840, "queued after the first, quicker with a helper")
	_ask(&"island_craft", {"recipe": "shell_charm"})
	assert_eq(_ask(&"island_craft", {"recipe": "shell_charm"}).error, &"queue_full", "three at once")
	assert_eq(_ask(&"island_craft_collect").error, &"not_ready", "nothing done yet")
	clock.time += 1300
	r = _ask(&"island_craft_collect")
	assert_eq(int((r.data.got as Dictionary).get("shell_charm", 0)), 1, "the first charm")
	assert_eq(IslandTown.queue(game).size(), 2, "the others still making")
	assert_eq(_ask(&"island_helper", {"who": "i02_shio", "job": "gather"}).error, &"bad_request", "only islanders home help")
	assert_true(_ask(&"island_helper", {"who": "i01_isamu", "job": "gather"}).accepted, "Isamu gathers instead")
	assert_eq(_ask(&"island_gathered", {"who": "i01_isamu"}).error, &"not_ready", "his basket not full yet")
	clock.time += int(IslandTown.GATHER_HOURS * 3600)
	r = _ask(&"island_gathered", {"who": "i01_isamu"})
	assert_true(r.accepted and not (r.data.got as Dictionary).is_empty(), "a basket of island finds")
	assert_true(_ask(&"island_helper", {"who": "i01_isamu", "job": "shop:souvenir_shop"}).accepted, "then keeps the souvenir shop")
	assert_eq(IslandTown.price(game, IslandTown.shop("souvenir_shop"), "shell_charm"), roundi(120 * 1.5 * IslandTown.HELPER_SHOP), "a keeper sells dearer")
	_teardown()


func test_wishes() -> void:
	_setup()
	_restore(["port_beach", "keeper_house"])
	var w: Array = IslandTown.wishes(game)
	assert_eq(w.size(), IslandTown.WISHES, "three wishes on the board")
	var wish: Dictionary = w[0]
	assert_eq(_ask(&"island_wish", {"wish": 0}).error, &"not_enough_materials", "the good wanted first")
	game.add_item(StringName(String(wish.item)), int(wish.n))
	var coins: int = game.coins
	var glass: int = game.count(&"sea_glass")
	assert_true(_ask(&"island_wish", {"wish": 0}).accepted, "a wish granted")
	assert_eq(game.coins, coins + int(wish.coins), "its coins")
	assert_eq(game.count(&"sea_glass"), glass + int(wish.glass), "and sea glass")
	assert_eq(_ask(&"island_wish", {"wish": 0}).error, &"not_ready", "a new tourist comes later")
	for x: Variant in IslandTown.wishes(game):
		assert_true(IslandTown.craft(String((x as Dictionary).item)) == null or IslandTown.craft_open(game, String((x as Dictionary).item)), "never a souvenir not made yet")
	_teardown()


func test_hanabi_and_grand_festival() -> void:
	_setup()
	_restore(["port_beach", "keeper_house"])
	var day: int = MarketRules.game_day(clock.time)
	assert_false(IslandTown.hanabi_day(game, day - posmod(day, 8)), "no fireworks before the lodge")
	_restore(["lodge"])
	assert_true(IslandTown.hanabi_day(game, day - posmod(day, 8)), "new-moon nights: fireworks")
	assert_false(IslandTown.hanabi_day(game, day - posmod(day, 8) + 4), "full moon: the lantern festival's")
	assert_eq(_ask(&"island_grand_festival").error, &"not_ready", "every project first")
	for d: IslandPlaceData in IslandRules.places():
		if not IslandRules.restored(game, String(d.id)):
			_restore([String(d.id)])
	assert_eq(_ask(&"island_grand_festival").error, &"not_ready", "and the island's renown")
	IslandTown.town(game)["visitors"] = IslandTown.RENOWN[IslandTown.RENOWN_FESTIVAL - 1]
	assert_eq(IslandTown.renown(game), IslandTown.RENOWN_FESTIVAL, "four stars")
	assert_eq(IslandTown.slots(game), IslandTown.SLOTS + 2, "two more shelves")
	var coins: int = game.coins
	assert_true(_ask(&"island_grand_festival").accepted, "the Hoshimi Grand Festival")
	assert_eq(game.coins, coins + IslandTown.FESTIVAL_COINS, "its gift")
	assert_eq(_ask(&"island_grand_festival").error, &"already", "once")
	_teardown()
