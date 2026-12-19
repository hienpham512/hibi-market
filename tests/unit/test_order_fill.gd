extends "res://tests/test_case.gd"
## D1223 (the owner 19 Dec: "a Fill on every good of every kind of order; filled, it leaves the storehouse and is in no
## shop; a taken order that runs out undelivered: its filled goods go back to the storehouse, for the staff to put in
## a shop if the order keeper doesn't fill another order with them").

var game: GameState
var backend: LocalBackend


func _setup() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_a_wish_fills_and_gives() -> void:
	_setup()
	game.requests["c05_genzo"] = {"item": "daikon", "count": 3, "coins": 40}
	game.add_item(&"daikon", 2 - game.count(&"daikon"))
	var r: BackendResult = _ask(&"fill_order_item", {"list": "requests", "id": "c05_genzo", "item": "daikon"})
	assert_true(r.accepted and int(r.data.count) == 2 and int(r.data.left) == 1, "two in, one to go")
	assert_eq(game.count(&"daikon"), 0, "out of the storehouse")
	assert_eq(_ask(&"give_request", {"resident": "c05_genzo"}).error, &"missing_ingredients", "one still missing")
	game.add_item(&"daikon", 1)
	assert_true(_ask(&"give_request", {"resident": "c05_genzo"}).accepted, "given: the filled two and one more")
	assert_eq(game.count(&"daikon"), 0, "only the one more taken")
	game.free()
	UtcClock.set_shared(null)


func test_ran_out_gives_back() -> void:
	_setup()
	game.add_item(&"daikon", 4 - game.count(&"daikon"))
	game.taken = [{"id": "o1", "who": "c01_hana", "items": {"daikon": 6}, "coins": 10, "fox": 0, "xp": 1, "ends": game.now() + 600}]
	assert_true(_ask(&"fill_order_item", {"list": "taken", "id": "o1", "item": "daikon"}).accepted, "filled 4")
	assert_eq(game.count(&"daikon"), 0, "none left for a shop")
	game.taken[0]["ends"] = game.now() - 1
	_ask(&"expire_orders", {})
	assert_eq(game.count(&"daikon"), 4, "ran out: the four back in the storehouse")
	assert_true(game.taken.is_empty(), "gone")
	game.free()
	UtcClock.set_shared(null)


func test_nothing_kept_back_unfilled() -> void:
	_setup()
	game.requests["c05_genzo"] = {"item": "daikon", "count": 3, "coins": 40}
	assert_eq(MarketRules.held_for_orders(game, "daikon"), 0, "a good not filled is free for the shops")
	game.free()
	UtcClock.set_shared(null)


## D1227: a sunken treasure chest opens into a reward pack and pearls, worth more than it sells for.
func test_treasure_chest_opens() -> void:
	_setup()
	game.add_item(&"treasure_box", -game.count(&"treasure_box"))
	assert_eq(_ask(&"open_treasure", {}).error, &"missing_ingredients", "none to open")
	game.add_item(&"treasure_box", 1)
	var coins: int = game.coins
	var pearls: int = game.count(&"pearl")
	var r: BackendResult = _ask(&"open_treasure", {})
	assert_true(r.accepted and String(r.data.pack) in ["fine", "grand"], "a fine or grand pack")
	assert_eq(game.count(&"treasure_box"), 0, "the chest is used")
	assert_true(game.coins - coins > 400, "worth more than it sells for")
	assert_true(game.count(&"pearl") - pearls >= 2, "pearls")
	game.free()
	UtcClock.set_shared(null)


## D1236 (the owner: "Make now: ×2 when the storehouse has the ingredients, ×3 when not; Max by the coins and the night
## coins, not the ingredients only").
func test_make_now_price_and_max() -> void:
	_setup()
	var rc: RecipeData = PriorityRules.recipe_for(game, "rope")
	assert_true(rc != null, "rope is made at a workshop")
	var need: Dictionary = PriorityRules.needs(rc, 1)
	for k: Variant in need:
		game.add_item(StringName(String(k)), -game.count(StringName(String(k))))
	var short_p: Vector2i = PriorityRules.instant_price(game, "rope", 1)
	for k: Variant in need:
		game.add_item(StringName(String(k)), int(need[k]))
	var have_p: Vector2i = PriorityRules.instant_price(game, "rope", 1)
	assert_true(have_p.x < short_p.x, "cheaper with everything in the storehouse (×2 against ×3, and nothing to make first)")
	game.coins = have_p.x * 3
	game.kokorozuke = 100000
	var most: int = PriorityRules.most_affordable(game, "rope")
	assert_true(most >= 1, "at least one")
	var p_most: Vector2i = PriorityRules.instant_price(game, "rope", most)
	assert_true(p_most.x <= game.coins, "Max is affordable")
	if most < PriorityRules.MAX_COUNT:
		assert_true(PriorityRules.instant_price(game, "rope", most + 1).x > game.coins, "and one more is not")
	game.free()
	UtcClock.set_shared(null)
