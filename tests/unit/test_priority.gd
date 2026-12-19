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


func test_priority_grow() -> void:  # (D762: crops, trees and animals under way, sped up for coins)
	_setup()
	var crop: ItemData = null
	for it: ItemData in game.items.values():
		if it.kind == ItemData.Kind.CROP and it.grow_seconds > 120:
			crop = it
			break
	assert_true(crop != null, "a crop that takes a while")
	var id: String = String(crop.id)
	assert_eq(PriorityRules.grow_kind(game, id), "crop", "a crop")
	assert_eq(_ask(&"priority_grow", {"item": id, "count": 1, "speed": 50}).error, &"nothing_growing", "something growing first")
	game.fields["t1"] = {"crop": id, "planted_at": clock.time}
	game.fields["t2"] = {"crop": id, "planted_at": clock.time - 60}
	var keys: Array = PriorityRules.grow_keys(game, id)
	assert_eq(keys.size(), 2, "two plots under way")
	assert_eq(String(keys[0][1]), "t2", "the soonest first")
	var before: int = MarketRules.rush_left(game, "field", "t1")
	var coins: int = game.coins
	assert_true(_ask(&"priority_grow", {"item": id, "count": 2, "speed": 50}).accepted, "sped up")
	assert_true(game.coins < coins, "paid")
	assert_true(absi(MarketRules.rush_left(game, "field", "t1") - before / 2) <= 2, "half the time left")
	assert_true(PriorityRules.grow_price(game, id, 2, 75).x >= PriorityRules.grow_price(game, id, 2, 25).x, "faster costs more")
	# (D1206: Instant gives the goods now, growing or not; its kokorozuke steep)
	var fox: int = game.fox
	var have: int = game.count(StringName(id))
	var cost: Vector2i = PriorityRules.instant_price(game, id, 3)
	assert_true(cost.y >= PriorityRules.INSTANT_KOKORO_MIN, "at least the least kokorozuke")
	assert_true(_ask(&"priority_grow", {"item": id, "count": 3, "instant": true}).accepted and game.fox == fox - cost.y, "Instant takes kokorozuke")
	assert_eq(game.count(StringName(id)), have + 3, "three in the storehouse now")
	_teardown()


## D1039 (the owner: "this can be instant, counting the rush for the ingredients as well"): Purin with no milk and one
## egg short: not at a speed, but Instant, priced with the missing goods' time; only what the storehouse has is taken.
func test_instant_rushes_what_is_missing() -> void:
	_setup()
	var rc: RecipeData = PriorityRules.recipe_for(game, "purin")
	assert_true(rc != null, "purin is made in a workshop")
	game.farm_built[String(rc.workshop)] = true
	var need: Dictionary = PriorityRules.needs(rc, rc.output_count)
	var first: String = String(need.keys()[0])
	for k: Variant in need:  # (the first good missing entirely, the others one short)
		if String(k) != first:
			game.add_item(StringName(String(k)), maxi(0, int(need[k]) - 1))
	var short: Dictionary = PriorityRules.short_of(game, rc, rc.output_count)
	assert_true(short.has(first), "short of %s" % first)
	assert_true(PriorityRules.short_seconds(game, rc, rc.output_count) > 0, "the missing goods can be rushed")
	assert_eq(_ask(&"priority_make", {"item": "purin", "count": rc.output_count, "speed": 75}).error, &"missing_ingredients",
		"at a speed: the goods first")
	var plain: Vector2i = Vector2i(PriorityRules.price(game, rc, rc.output_count, 75).x, 0)
	var full: Vector2i = PriorityRules.price(game, rc, rc.output_count, 100)
	assert_true(full.x > plain.x and full.y >= 2, "Instant costs the rush of what is missing too")
	var had: Dictionary = {}
	for k: Variant in need:
		had[k] = game.count(StringName(String(k)))
	var coins: int = game.coins
	var have: int = game.count(&"purin")
	var r: BackendResult = _ask(&"priority_make", {"item": "purin", "count": rc.output_count, "instant": true})
	assert_true(r.accepted, "Instant with what is missing: %s" % r.error)
	assert_eq(game.coins, coins - full.x, "paid its price")
	assert_eq(game.count(&"purin") - have, rc.output_count, "made at once")
	for k: Variant in need:
		assert_eq(game.count(StringName(String(k))), 0, "what the storehouse had of %s taken, no more" % k)
	_teardown()
