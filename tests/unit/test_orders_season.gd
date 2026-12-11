extends "res://tests/test_case.gd"
## Polish-02 #40: orders follow the season (the item's own season and its recipe's ingredients, all the way down);
## out-of-season goods only from the storehouse, marked and paid more.

var clock: FixedUtcClock
var game: GameState
const MONTHS: Dictionary = {"spring": 4, "summer": 7, "autumn": 10, "winter": 1}


func _setup(month: int) -> void:
	clock = FixedUtcClock.new()
	clock.time = int(Time.get_unix_time_from_datetime_dict({"year": 2027, "month": month, "day": 10, "hour": 12, "minute": 0, "second": 0}))
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	MarketWorld.seed_new_game(game)


func test_board_orders_in_every_season_are_doable() -> void:
	for season: String in MONTHS:
		_setup(int(MONTHS[season]))
		assert_eq(Weather.season_of(game.now()).to_lower(), season, "the clock is in " + season)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k: int in 40:
			var order: Dictionary = OrderRules.make_board_order(game, rng)
			for id: Variant in order.get("items", {}):
				var item: ItemData = game.items.get(StringName(String(id))) as ItemData
				assert_true(OrderRules.orderable(game, item), "%s: %s can be made now" % [season, id])
		game.free()


func test_seasonal_crops_and_their_dishes() -> void:
	_setup(MONTHS.winter)
	var melon: ItemData = game.items.get(&"watermelon") as ItemData
	assert_false(OrderRules.in_season(game, melon), "no watermelon in winter")
	var dish := RecipeData.new()  # (a made good of a summer crop is out of season with it)
	dish.output = &"test_melon_dish"
	dish.inputs = {"watermelon": 1}
	var out := ItemData.new()
	out.id = &"test_melon_dish"
	game.items[out.id] = out
	game.recipes[&"test_melon_dish"] = dish
	assert_false(OrderRules.in_season(game, out), "its dish neither")
	assert_true(OrderRules.in_season(game, game.items.get(&"rice") as ItemData), "rice all year")
	game.add_item(&"watermelon", 3)
	assert_true(OrderRules.orderable_or_stocked(game, melon), "in the storehouse: it may be asked for")
	assert_eq(OrderRules.off_season(game, {"watermelon": 2}), ["watermelon"], "and is marked")
	assert_true(OrderRules.still_doable(game, {"watermelon": 2}), "an order for 2 still stands with 3 in store")
	assert_false(OrderRules.still_doable(game, {"watermelon": 5}), "one for 5 doesn't")
	game.free()


func test_the_board_counts_what_can_be_filled() -> void:  # (polish-02 #47)
	_setup(MONTHS.spring)
	game.orders = [{"items": {"rice": 2}}, {"items": {"daikon": 50}, "ship": true}]
	game.storehouse = {"rice": 5, "daikon": 1}
	assert_eq(GamePlay.board_ready(game), 1, "one order can be filled now (no ship in port: the sea is closed)")
	game.storehouse["daikon"] = 60
	assert_eq(GamePlay.board_ready(game), 2, "and the ship's crate once its goods are in")
	game.free()
