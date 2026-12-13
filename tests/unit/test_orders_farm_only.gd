extends "res://tests/test_case.gd"
## D467: every order asks only for what the farm makes: never a stall's dish; a farm workshop's goods once it is built.

var clock: FixedUtcClock
var game: GameState


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func test_stall_dishes_are_never_ordered() -> void:
	_setup()
	for r: RecipeData in game.recipes.values():  # (every stall stands in the town)
		if r.stall != &"":
			game.lots["lot_" + String(r.stall)] = String(r.stall)
	var item: ItemData = null
	for r: RecipeData in game.recipes.values():  # (a dish the stalls can really cook now)
		var it: ItemData = game.items.get(r.output) as ItemData
		if r.stall != &"" and it != null and OrderRules.can_make(game, it):
			item = it
			break
	assert_true(item != null, "a stall dish that can be cooked")
	assert_true(OrderRules.can_make(game, item), "the stall can cook it")
	assert_false(OrderRules.farm_makes(game, item), "but the farm can't make it: no order asks for it")
	assert_false(OrderRules.orderable(game, item), "not orderable")
	_teardown()


func test_farm_workshop_goods_once_built() -> void:
	_setup()
	var made: RecipeData = null
	for r: RecipeData in game.recipes.values():
		if r.stall == &"" and MarketRules.FARM_BUILD.has(String(r.workshop)) and OrderRules._fish_in_reach(game, r):
			var only_here: bool = true  # (no other workshop makes the same good)
			for o: RecipeData in game.recipes.values():
				if o != r and o.output == r.output:
					only_here = false
			if only_here:
				made = r
				break
	assert_true(made != null, "the data has a good only a buildable farm workshop makes")
	var item: ItemData = game.items.get(made.output) as ItemData
	game.farm_built.erase(String(made.workshop))
	assert_false(OrderRules.farm_makes(game, item), "its workshop not built: not asked for")
	game.farm_built[String(made.workshop)] = true
	assert_true(OrderRules.farm_makes(game, item), "built: it may be asked for")
	_teardown()


func test_board_orders_only_farm_goods() -> void:
	_setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 467
	for r: RecipeData in game.recipes.values():  # (every stall in town)
		if r.stall != &"":
			game.lots["lot_" + String(r.stall)] = String(r.stall)
	for i: int in 40:
		var order: Dictionary = OrderRules.make_board_order(game, rng)
		for id: Variant in (order.get("items", {}) as Dictionary):
			var it: ItemData = game.items.get(StringName(String(id))) as ItemData
			assert_true(OrderRules.farm_makes(game, it) or game.count(it.id) > 0, "%s is a farm good" % id)
	_teardown()
