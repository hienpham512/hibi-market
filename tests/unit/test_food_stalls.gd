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
	var most: int = StallKitchen.ready_most(game, "p1")
	var cap: int = MarketRules.FOOD_PORTIONS[0] * int(StallKitchen.ingredients(game, &"noodle").get("noodle_dough", 1))
	assert_true(_ask(&"stock", {"store": "p1", "item": "noodle_dough", "count": 30}).accepted, "dough loaded")
	assert_eq(int(game.stock.p1.get("udon", 0)), 0, "no soy sauce yet: nothing cooked")
	assert_true(_ask(&"stock", {"store": "p1", "item": "soy_sauce", "count": 40}).accepted, "soy sauce loaded")
	# D1233 (the owner: "a shop with ingredients pre-cooks up to its most; under that they load more")
	assert_eq(int(game.stock.p1.udon), most, "cooked ready up to the stall's most")
	assert_true(_ask(&"stock", {"store": "p1", "item": "noodle_dough", "count": 30}).accepted, "and more ingredients go in below")
	assert_eq(int(game.stock.p1.noodle_dough), cap, "the ingredients' own room full again")
	assert_true(_ask(&"stock", {"store": "p1", "item": "soy_sauce", "count": 40}).accepted, "soy sauce too")
	var coins: int = game.coins
	var sale: BackendResult = _ask(&"sell", {"store": "p1", "item": "udon"})
	assert_true(sale.accepted and String(sale.data.item) == "udon", "a ready udon sold")
	assert_true(game.coins > coins, "paid the dish's price")
	assert_eq(int(game.stock.p1.udon), most, "the next one cooked at once from the ingredients")
	game.free()
	UtcClock.set_shared(null)


## D1233: a dish in the storehouse (a reward, Make now) goes on its stall's shelf cooked, up to the most; Make now cooks
## a stall's dish.
func test_dishes_from_the_storehouse_and_make_now() -> void:
	_setup()
	game.add_item(&"udon", 3)
	assert_true(_ask(&"stock", {"store": "p1", "item": "udon", "count": 3}).accepted, "a stored udon loads in")
	assert_eq(int(game.stock.p1.udon), 3, "on the shelf")
	assert_eq(game.count(&"udon"), 0, "out of the storehouse")
	var rc: RecipeData = PriorityRules.recipe_for(game, "udon")
	assert_true(rc != null and String(rc.stall) == "noodle", "udon can be made now: its stall's recipe")
	game.coins = 100000
	game.kokorozuke = 1000
	game.add_item(&"noodle_dough", 10)
	game.add_item(&"soy_sauce", 10)
	var r: BackendResult = _ask(&"priority_make", {"item": "udon", "count": 2, "speed": 100, "instant": true})
	assert_true(r.accepted and game.count(&"udon") >= 2, "made now, into the storehouse")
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
