extends "res://tests/test_case.gd"
## D757: goods on sale (10–90% off, up to 3 per kind of shop, the discount off the price, sold first) and priority
## making (an extra place in the workshop, faster for coins; Instant for coins and kokorozuke).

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
	game.fox = 500
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_sales() -> void:
	_setup()
	var family: Array = []  # (four goods sold by the same kind of shop)
	var by_family: Dictionary = {}
	for item: ItemData in game.items.values():
		if PriorityRules.can_sell(game, item):
			var f: String = String(item.store)
			by_family[f] = (by_family.get(f, []) as Array) + [String(item.id)]
			if (by_family[f] as Array).size() >= 4:
				family = by_family[f]
				break
	assert_eq(family.size(), 4, "a kind of shop sells four goods")
	var a: String = String(family[0])
	assert_eq(_ask(&"set_sale", {"item": a, "pct": 3}).data.get("pct"), 10, "at least 10% off")
	assert_eq(_ask(&"set_sale", {"item": a, "pct": 99}).data.get("pct"), 90, "at most 90% off")
	assert_eq(_ask(&"set_sale", {"item": a, "pct": 33}).data.get("pct"), 35, "in steps of 5")
	assert_true(_ask(&"set_sale", {"item": String(family[1]), "pct": 20}).accepted, "a second")
	assert_true(_ask(&"set_sale", {"item": String(family[2]), "pct": 50}).accepted, "a third")
	assert_eq(_ask(&"set_sale", {"item": String(family[3]), "pct": 20}).error, &"sale_full", "three per kind of shop")
	assert_true(_ask(&"set_sale", {"item": a, "pct": 60}).accepted, "one already on sale can change")
	assert_eq(PriorityRules.after_sale(game, a, 100), 40, "60% off: 40 of 100")
	assert_eq(PriorityRules.sale_first(game, ["x", String(family[1]), a])[0], a, "the most off first")
	game.stock["test_shop"] = {a: 3}
	assert_true(PriorityRules.draw(game, "test_shop") > 2.0, "a big sale draws more people")
	assert_true(_ask(&"set_sale", {"item": a, "pct": 0}).accepted and PriorityRules.sale_pct(game, a) == 0, "off sale again")
	assert_true(_ask(&"set_sale", {"item": String(family[3]), "pct": 20}).accepted, "room for another")
	assert_eq(_ask(&"set_sale", {"item": "plank", "pct": 20}).error, &"bad_request", "building materials never on sale")
	_teardown()


func test_priority_make() -> void:
	_setup()
	var rc: RecipeData = null
	for r: RecipeData in game.recipes.values():
		if String(r.workshop) != "" and not String(r.output).begins_with("decor:") and game.items.has(r.output) \
				and PriorityRules.recipe_for(game, String(r.output)) == r:
			rc = r
			break
	assert_true(rc != null, "a farm recipe")
	var ws: String = String(rc.workshop)
	game.farm_built[ws] = true
	var count: int = rc.output_count * 3
	assert_eq(_ask(&"priority_make", {"item": String(rc.output), "count": count, "speed": 50}).error, &"missing_ingredients",
		"its ingredients first")
	for k: Variant in rc.inputs:
		game.add_item(StringName(String(k)), int(rc.inputs[k]) * 10)
	var coins: int = game.coins
	var r: BackendResult = _ask(&"priority_make", {"item": String(rc.output), "count": count, "speed": 50})
	assert_true(r.accepted, "ordered")
	assert_true(game.coins < coins, "paid in coins")
	assert_eq(MarketRules.slots_used(game, ws), 0, "its own place: the workshop's places still free")
	var normal: int = PriorityRules.normal_seconds(game, rc, count)
	assert_true(absi(int(r.data.seconds) - normal / 2) <= 1, "50% faster")
	assert_eq(_ask(&"priority_make", {"item": String(rc.output), "count": count, "speed": 25}).error, &"priority_busy", "one at a time")
	assert_true(PriorityRules.price(game, rc, count, 75).x > PriorityRules.price(game, rc, count, 25).x, "faster costs more")
	var have: int = game.count(rc.output)
	clock.time += int(r.data.seconds) + 1
	assert_true(_ask(&"collect", {"workshop": ws}).accepted, "collected")
	assert_eq(game.count(rc.output) - have, count, "all of the order")
	var fox: int = game.fox
	have = game.count(rc.output)
	var i: BackendResult = _ask(&"priority_make", {"item": String(rc.output), "count": rc.output_count, "instant": true})
	assert_true(i.accepted and game.fox < fox, "Instant takes kokorozuke too")
	assert_eq(game.count(rc.output) - have, rc.output_count, "made at once")
	_teardown()
