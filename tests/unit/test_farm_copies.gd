extends "res://tests/test_case.gd"
## D510 (the owner: "the player can have several of the same factory or animal pen, the next one dearer"): a second
## smokehouse costs ×1.5, a third ×2, a fourth ×3, never a fifth; each copy is its own building (its id base@n) that
## makes its base's recipes; a second coop has its own animals.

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
	game.coins = 500000
	game.level = 30
	var rules := MarketRules.new(game)
	backend = LocalBackend.new()
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func _buy_and_place(base: String) -> BackendResult:
	var paid: BackendResult = _ask(&"pay_build_cart", {"items": [{"key": "building:" + base, "qty": 1}]})
	assert_true(paid.accepted, "bought a %s (%s)" % [base, paid.error])
	return _ask(&"place_farm_building", {"id": base, "x": 1.0, "z": 2.0, "yaw": 0.0})


func test_copies_cost_more_and_make_the_same() -> void:
	_setup()
	var base := "smokehouse"
	var cost: int = MarketRules.farm_building(base).cost
	var prices: Array[int] = []
	var ids: Array[String] = []
	for i: int in 4:
		prices.append(MarketRules.copy_price(game, base))
		var placed: BackendResult = _buy_and_place(base)
		assert_true(placed.accepted, "placed copy %d" % (i + 1))
		ids.append(String(placed.data.id))
	assert_eq(ids, ["smokehouse", "smokehouse@2", "smokehouse@3", "smokehouse@4"] as Array[String], "each its own id")
	assert_eq(prices[0], cost, "the first at its price")
	assert_true(prices[1] > prices[0] and prices[2] > prices[1] and prices[3] > prices[2], "each next one dearer")
	assert_eq(MarketRules.copy_price(game, base), -1, "never a fifth")
	var recipe: RecipeData = null
	for r: RecipeData in game.recipes.values():
		if String(r.workshop) == base and r.unlock_level <= game.level:
			recipe = r
	for k: Variant in recipe.inputs:
		game.add_item(StringName(String(k)), int(recipe.inputs[k]) * 2)
	var made: BackendResult = _ask(&"craft", {"workshop": "smokehouse@2", "recipe": String(recipe.id)})
	assert_true(made.accepted, "the second smokehouse makes its base's recipe (%s)" % made.error)
	game.free()


func test_a_second_coop_has_its_own_animals() -> void:
	_setup()
	assert_true(_buy_and_place("chicken_coop").accepted, "a coop")
	var second: BackendResult = _buy_and_place("chicken_coop")
	assert_true(second.accepted and String(second.data.id) == "chicken_coop@2", "a second coop")
	assert_eq(MarketRules.pen(game, "chicken_coop@2").size(), int(MarketRules.ANIMALS["chicken_coop"].caps[0]), "with its own hens")
	game.free()
