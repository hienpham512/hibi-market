extends "res://tests/test_case.gd"
## D416 (the owner 12 Dec): restaurants, cafés and drink places don't cook: their shelf holds the ingredients and a
## customer's dish is made when it is bought. The player loads a few portions by level (D442); a seller only 3.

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
	game.today = DayRecord.fresh(0)
	game.level = 10
	game.lots["p1"] = "noodle"
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_ingredients_in_dishes_out() -> void:
	_setup()
	assert_true(StallKitchen.is_kitchen(game, &"noodle"), "the noodle shop is a food stall")
	game.add_item(&"noodle_dough", 40)
	game.add_item(&"soy_sauce", 40)
	assert_eq(_ask(&"stock", {"store": "p1", "item": "rice", "count": 5}).error, &"wrong_store", "not one of its ingredients")
	var r: BackendResult = _ask(&"stock", {"store": "p1", "item": "noodle_dough", "count": 30})
	var cap: int = MarketRules.FOOD_PORTIONS[0] * int(StallKitchen.ingredients(game, &"noodle").get("noodle_dough", 1))
	assert_true(r.accepted and int(game.stock.p1.noodle_dough) == cap, "the player loads up to level 1's portions (D442)")
	var s: BackendResult = _ask(&"stock", {"store": "p1", "item": "soy_sauce", "count": 40, "by": "s05_ryo"})
	assert_eq(int(game.stock.p1.soy_sauce), StallKitchen.SELLER_PORTIONS * 1, "a seller: a few portions' worth only")
	var coins: int = game.coins
	var sale: BackendResult = _ask(&"sell", {"store": "p1", "item": "udon"})
	assert_true(sale.accepted and String(sale.data.item) == "udon", "an udon made and sold")
	assert_eq(int(game.stock.p1.noodle_dough), cap - 1, "its dough used")
	assert_eq(int(game.stock.p1.soy_sauce), StallKitchen.SELLER_PORTIONS - 1, "its soy sauce used")
	assert_true(game.coins > coins, "paid the dish's price")
	for k: int in 5:
		_ask(&"sell", {"store": "p1", "item": "udon"})
	assert_false(game.stock.p1.has("soy_sauce"), "the soy sauce ran out")
	assert_eq(_ask(&"sell", {"store": "p1", "item": "udon"}).error, &"sold_out", "no dish can be made: nothing raw is sold")
	game.free()
	UtcClock.set_shared(null)


func test_a_batch_cooking_goes_onto_the_shelf() -> void:
	_setup()
	game.crafting[StallKitchen.COOKING + "p1"] = {"recipe": "udon", "portions": 3, "start": 0, "seconds": 60}
	StallKitchen.finish_cooking(game)
	assert_false(game.crafting.has(StallKitchen.COOKING + "p1"), "no cooking left")
	assert_eq(int(game.stock.p1.udon), 3, "its three udon on the shelf")
	var sale: BackendResult = _ask(&"sell", {"store": "p1", "item": "udon"})
	assert_true(sale.accepted and int(game.stock.p1.udon) == 2, "and sold as they are")
	game.free()
	UtcClock.set_shared(null)
