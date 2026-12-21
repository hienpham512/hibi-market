extends "res://tests/test_case.gd"
## D766: the fishing boats' Import, Export and Requests, and the Import shop's askers (accept or refuse).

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
	game.waters_open.append("sea")
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## Moves the clock until the boats are in (the cargo ship away) or, with `in_port`, the ship docked.
func _until(boats: bool) -> void:
	for i: int in 400:
		if Ships.boats_in(game) == boats:
			return
		clock.time += 30


func test_boats() -> void:
	_setup()
	var goods: Array[String] = Ships.boat_goods(game)
	assert_true(goods.has("tai") and goods.has("silk"), "the sea's catch and the imports")
	_until(false)
	var visit: int = Ships.boat_visit(game)
	assert_eq(Ships.request_visit(game), visit, "while the ship is docked: for the boats coming next")
	assert_eq(_ask(&"boat_request", {"items": ["tai", "silk", "nori", "glassware"]}).error, &"bad_request", "three at most")
	assert_true(_ask(&"boat_request", {"items": ["silk"]}).accepted, "silk asked for")
	_until(true)
	assert_true(Ships.requested_now(game, "silk"), "the boats bring it")
	assert_eq(Ships.boat_left(game, "silk"), Ships.IMPORT_BOAT_LOT * Ships.REQUESTED_LOT, "three times as many")
	assert_true(_ask(&"buy_boat_fish", {"item": "silk", "count": 2}).accepted, "imported")
	assert_eq(game.count(&"silk"), 2, "in the storehouse")
	# export: what they want of what the player makes
	game.lifetime["make_tofu"] = 3
	game.lifetime["grow_daikon"] = 3
	var wants: Array = Ships.boat_wants(game)
	assert_true(not wants.is_empty(), "a list of wants")
	var item: String = String((wants[0] as Array)[0])
	var need: int = int((wants[0] as Array)[1])
	game.add_item(StringName(item), need + 5)
	var coins: int = game.coins
	var kokoro: int = game.kokorozuke
	if need > 1:  # (D1369: part of the line: coins only)
		assert_eq(int(_ask(&"boat_export", {"item": item, "count": 1}).data.kokoro), 0, "no night coins till the line is filled")
	var r: BackendResult = _ask(&"boat_export", {"item": item, "count": need + 5})
	assert_true(r.accepted and int(r.data.count) == need - (1 if need > 1 else 0), "sold up to what they want")
	assert_true(game.coins > coins, "paid")
	assert_eq(game.kokorozuke - kokoro, Ships.export_kokoro(game, item, need), "the filled line pays night coins (D1369)")
	assert_true(Ships.export_kokoro(game, item, need) >= 1, "at least one")
	assert_eq(_ask(&"boat_export", {"item": item, "count": 1}).error, &"bad_request", "no more of it this time")
	_teardown()


func test_shop_asks() -> void:
	_setup()
	assert_eq(_ask(&"shop_ask_new", {"who": "x"}).error, &"not_ready", "no Import shop: nobody comes")
	game.lots["p_import"] = "imported_goods"
	game.lifetime["sold_item_daikon"] = 10
	var r: BackendResult = _ask(&"shop_ask_new", {"who": "x"})
	assert_true(r.accepted and String(r.data.item) == "daikon", "asks for a good the town sells")
	assert_eq(_ask(&"shop_ask_new", {"who": "y"}).error, &"not_ready", "one at a time")
	assert_eq(_ask(&"shop_ask_accept", {}).error, &"missing_ingredients", "the goods first")
	game.add_item(&"daikon", 10)
	var coins: int = game.coins
	assert_true(_ask(&"shop_ask_accept", {}).accepted and game.coins > coins, "given and paid")
	assert_true(game.shop_ask.is_empty() and not ShopAsks.due(game), "the next comes later")
	clock.time += ShopAsks.EVERY + 1
	assert_true(_ask(&"shop_ask_new", {"who": "z"}).accepted, "another one")
	assert_true(_ask(&"shop_ask_refuse", {}).accepted and game.shop_ask.is_empty(), "refused: they go")
	_teardown()
