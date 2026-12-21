extends "res://tests/test_case.gd"
## The first playable's core loop (MarketRules on a LocalBackend with a fixed clock): plant → wait → harvest → craft
## → collect → stock → sell (coins, kokorozuke tips at random: D250) → upgrade → buy and place a decoration; refusals for
## what isn't allowed; a request id applied once.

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
	game.seeds = {"rice": 9, "daikon": 9, "cabbage": 9}
	game.coins = 100
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_the_whole_loop() -> void:
	_setup()
	assert_true(_ask(&"plant", {"field": "farm:1", "crop": "rice", "paddy": true}).accepted, "rice goes in a paddy")
	assert_eq(int(game.seeds.rice), 8, "a seed packet is used")
	assert_eq(_ask(&"plant", {"field": "farm:1", "crop": "rice", "paddy": true}).error, &"field_busy", "one crop a field")
	assert_eq(_ask(&"plant", {"field": "farm:2", "crop": "rice", "paddy": false}).error, &"wrong_plot", "no rice in a field")
	assert_eq(_ask(&"harvest", {"field": "farm:1"}).error, &"not_ready", "not before it has grown")
	clock.time += 40
	var h: BackendResult = _ask(&"harvest", {"field": "farm:1"})
	assert_true(h.accepted and game.count(&"rice") == 3, "harvested: 3 rice")
	assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": 1}).accepted, "mochi from 3 rice")
	assert_eq(game.count(&"rice"), 0, "the rice is used")
	assert_eq(_ask(&"collect", {"workshop": "sweets_kitchen"}).error, &"not_ready", "not before it is made")
	clock.time += 60
	assert_true(_ask(&"collect", {"workshop": "sweets_kitchen"}).accepted and game.count(&"mochi") == 1, "one mochi")
	assert_eq(_ask(&"stock", {"store": "tea", "item": "mochi", "count": 1, "level": 1}).error, &"wrong_store", "mochi is for the sweets store")
	assert_true(_ask(&"stock", {"store": "sweets", "item": "mochi", "count": 5, "level": 1}).accepted, "stocked")
	assert_eq(game.stock_total(&"sweets"), 1, "one on the shelf (only one owned)")
	var coins: int = game.coins
	var sale: BackendResult = _ask(&"sell", {"store": "sweets", "night": false, "spend": 1.0})
	assert_true(sale.accepted and game.coins == coins + 15, "a day customer pays coins")
	assert_eq(_ask(&"sell", {"store": "sweets", "night": true, "spend": 1.0}).error, &"sold_out", "nothing left")
	game.add_item(&"mochi", 1)
	_ask(&"stock", {"store": "sweets", "item": "mochi", "count": 1, "level": 1})
	var before: int = game.coins
	var night_sale: BackendResult = _ask(&"sell", {"store": "sweets", "night": true, "spend": 1.0})
	assert_true(night_sale.accepted and game.coins == before + 15, "a spirit pays coins too (D250)")
	assert_eq(game.kokorozuke, int(night_sale.data.kokorozuke), "any kokorozuke tip goes in the wallet")
	game.coins = 5000
	for m: String in ["plank", "nail", "rope", "wood", "bamboo", "stone", "clay", "iron_ore"]:  # (D447: upgrades take materials)
		game.add_item(StringName(m), 200)

	assert_true(_ask(&"upgrade", {"key": "market:sweets", "level": 1, "max": 4}).accepted, "upgraded")
	assert_eq(game.building_level(&"market", &"sweets", 1), 2, "level 2 kept")
	assert_eq(_ask(&"upgrade", {"key": "market:sweets", "level": 4, "max": 4}).error, &"max_level", "no level past the last")
	assert_true(_ask(&"buy_decor", {"model": "res://x.glb", "cost": 20}).accepted and int(game.decor_owned["res://x.glb"]) == 1, "bought")
	assert_true(_ask(&"use_decor", {"model": "res://x.glb"}).accepted and not game.decor_owned.has("res://x.glb"), "placed")
	assert_eq(_ask(&"use_decor", {"model": "res://x.glb"}).error, &"none_owned", "not twice")
	UtcClock.set_shared(null)


func test_a_request_is_applied_once() -> void:
	_setup()
	var r := BackendRequest.new(&"buy_decor", {"model": "res://y.glb", "cost": 30})
	backend.submit(r)
	backend.submit(r)
	assert_eq(game.coins, 70, "a retried request is not charged twice")
	UtcClock.set_shared(null)


func test_saving_keeps_the_game() -> void:
	_setup()
	game.add_item(&"daikon", 4)
	game.fields["farm:3"] = {"crop": "daikon", "planted_at": 123}
	var copy := GameState.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(copy.count(&"daikon"), 4, "the storehouse survives a save")
	assert_true(copy.fields.has("farm:3"), "the fields survive a save")
	assert_eq(copy.coins, 100, "the wallet survives a save")
	copy.free()
	game.free()
	UtcClock.set_shared(null)


func test_goals_orders_and_prices() -> void:
	_setup()
	_ask(&"plant", {"field": "farm:a", "crop": "daikon", "paddy": false})
	assert_eq(_ask(&"claim_goal", {"goal": "c1_plant"}).error, &"not_ready", "a goal pays only once its count is reached")
	game.goal_progress["c1_plant"] = 3
	var coins: int = game.coins
	assert_true(_ask(&"claim_goal", {"goal": "c1_plant"}).accepted and game.coins == coins + 20, "the goal's reward")
	assert_eq(_ask(&"claim_goal", {"goal": "c1_plant"}).error, &"bad_request", "claimed once")
	assert_eq(_ask(&"claim_goal", {"goal": "c2_sell"}).error, &"bad_request", "only the current chapter's goals")
	assert_eq(_ask(&"next_chapter", {}).error, &"not_ready", "the chapter goes on until all its goals are claimed")
	for id: String in ["c1_till", "c1_rice", "c1_harvest", "c1_mochi"]:
		game.goal_progress[id] = 9
		_ask(&"claim_goal", {"goal": id})
	assert_true(_ask(&"next_chapter", {}).accepted and game.chapter == 2, "chapter 2")
	game.orders = [{"id": "o1", "items": {"daikon": 2}, "coins": 50, "xp": 5, "fox": 1}]
	assert_eq(_ask(&"fill_order", {"order": "o1"}).error, &"missing_ingredients", "the whole order is needed")
	game.add_item(&"daikon", 2)
	coins = game.coins
	assert_true(_ask(&"fill_order", {"order": "o1"}).accepted and game.coins == coins + 50 and game.fox == 1
		and game.orders.is_empty() and game.count(&"daikon") == 0, "the order filled from the storehouse")
	game.add_item(&"daikon", 2)
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 2, "level": 1})
	_ask(&"set_price", {"item": "daikon", "setting": 1})  # (prices are per good: D102)
	coins = game.coins
	var dear: BackendResult = _ask(&"sell", {"store": "vegetable", "night": false, "spend": 1.0})
	var price: int = (game.items[&"daikon"] as ItemData).price
	assert_eq(int(dear.data.paid), price * MarketRules.special(game, "daikon"), "a fixed price, times its special only (polish-01 item 17)")
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_true(back.goals_done.has("c1_plant") and int(back.prices["daikon"]) == 1 and back.chapter == 2, "goals, prices, the chapter are saved")
	back.free()
	game.free()


func test_sales_while_away() -> void:
	_setup()
	game.add_item(&"daikon", 10)
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 10, "level": 1})
	game.saved_at = clock.time - 5 * MarketRules.AWAY_SALE_SECONDS
	game.staff[String(game.staff_types.keys()[0])] = {"job": "store:vegetable", "level": 1, "xp": 0}  # (v5: only with a seller)
	var coins: int = game.coins
	var r: BackendResult = _ask(&"away_sales", {})
	assert_eq(int(r.data.sold), 5, "one good every %d s while away" % MarketRules.AWAY_SALE_SECONDS)
	assert_eq(game.coins, coins + 5 * MarketRules.sell_price(game, game.items[&"daikon"] as ItemData), "paid at the day's price")
	assert_eq(int(_ask(&"away_sales", {}).data.sold), 0, "counted once")
	game.free()


func test_building_the_town() -> void:
	_setup()
	game.coins = 500
	assert_eq(_ask(&"build_lot", {"slot": "lot_a", "type": "tea_store"}).error, &"locked", "the tea house waits for level 2")
	assert_true(_ask(&"build_lot", {"slot": "lot_a", "type": "sweets_store"}).accepted, "a sweets store on an empty lot")
	assert_eq(game.coins, 500 - (game.town_types[&"sweets_store"] as TownBuildingData).cost, "paid")
	assert_eq(_ask(&"build_lot", {"slot": "lot_a", "type": "home_machiya_a"}).error, &"lot_taken", "one building a lot")
	assert_eq(game.family_of("lot_a"), "sweets", "it sells sweets")
	game.add_item(&"mochi", 3)
	assert_true(_ask(&"stock", {"store": "lot_a", "item": "mochi", "count": 3, "level": 1}).accepted, "mochi on its shelves")
	assert_eq(_ask(&"move_in", {"profile": "c01_hana"}).error, &"no_room", "no homes, no residents")
	assert_true(_ask(&"build_lot", {"slot": "lot_b", "type": "home_machiya_a"}).accepted, "a home")
	assert_eq(game.housing(), 2, "a townhouse houses two")
	game.next_move_in = 0
	assert_true(_ask(&"move_in", {"profile": "c01_hana"}).accepted, "Hana moves in")
	assert_eq(_ask(&"move_in", {"profile": "c02_kenta"}).error, &"not_ready", "one at a time")
	game.next_move_in = 0
	assert_true(_ask(&"move_in", {"profile": "c02_kenta"}).accepted, "Kenta moves in")
	game.next_move_in = 0
	assert_eq(_ask(&"move_in", {"profile": "c03_mio"}).error, &"no_room", "the home is full")
	game.free()


func test_the_farm_grows() -> void:
	_setup()
	game.coins = 2000
	assert_true(MarketRules.plot_open(game, 14) and not MarketRules.plot_open(game, 15), "fifteen plots open (polish-04 #18)")
	assert_eq(_ask(&"plant", {"field": "farm:40", "crop": "daikon", "paddy": false, "ordinal": 15}).error, &"land_not_bought", "not on land not bought")
	game.level = 1
	var price0: int = int(MarketRules.LAND_BLOCKS[0][0])
	assert_true(_ask(&"buy_land", {"block": 0}).accepted and MarketRules.plot_open(game, 15) and not MarketRules.plot_open(game, 16), "one more plot")
	assert_eq(_ask(&"buy_land", {"block": 0}).error, &"bad_request", "each once, in order")
	assert_true(int(MarketRules.LAND_BLOCKS[1][0]) > price0, "the next costs more")
	game.level = 2
	assert_true(_ask(&"build_farm", {"id": "chicken_coop"}).accepted, "the chicken coop")
	assert_eq(_ask(&"build_farm", {"id": "cow_barn"}).error, &"locked", "the barn at level 4")
	assert_eq(MarketRules.pen(game, "chicken_coop").size(), 3, "three chickens, hungry")
	game.add_item(&"rice", 2)
	var fed: BackendResult = _ask(&"feed_animal", {"pen": "chicken_coop", "index": -1})
	assert_true(fed.accepted and int(fed.data.count) == 2, "two fed (only two rice)")
	assert_eq(int(game.lifetime.get("feed", 0)), 2, "Feed all counts each animal fed (D851)")
	assert_eq(_ask(&"feed_animal", {"pen": "chicken_coop", "index": 2}).error, &"missing_ingredients", "no rice for the third")
	assert_eq(_ask(&"collect_animal", {"pen": "chicken_coop", "index": -1}).error, &"not_ready", "laying")
	clock.time += 250
	assert_eq(MarketRules.animal_state(game, "chicken_coop", 0), "ready", "an egg to collect")
	assert_true(_ask(&"collect_animal", {"pen": "chicken_coop", "index": 0}).accepted and game.count(&"egg") == 1, "one egg, one chicken")
	assert_true(_ask(&"collect_animal", {"pen": "chicken_coop", "index": -1}).accepted and game.count(&"egg") == 2, "the rest")
	assert_eq(MarketRules.animal_state(game, "chicken_coop", 0), "hungry", "hungry again")
	# (D850: Rush all: every chicken still eating, ready now, for the sum of their prices)
	assert_eq(_ask(&"rush_pen", {"pen": "chicken_coop", "pay": "coins"}).error, &"not_ready", "nobody eating: nothing to rush")
	game.add_item(&"rice", 2)
	_ask(&"feed_animal", {"pen": "chicken_coop", "index": -1})
	var all_price: Vector2i = MarketRules.pen_rush_price(game, "chicken_coop")
	assert_true(all_price.x > 0, "a price for the two eating")
	var before: int = game.coins
	var rushed: BackendResult = _ask(&"rush_pen", {"pen": "chicken_coop", "pay": "coins"})
	assert_true(rushed.accepted and int(rushed.data.count) == 2 and game.coins == before - all_price.x, "both ready, paid once")
	assert_eq(MarketRules.animal_state(game, "chicken_coop", 1), "ready", "ready now")
	_ask(&"collect_animal", {"pen": "chicken_coop", "index": -1})
	var coins: int = game.coins
	var bought: BackendResult = _ask(&"buy_animal", {"pen": "chicken_coop"})
	assert_eq(bought.error, &"pen_full", "three is the coop's room")
	game.level = 5
	game.coins += 10000
	for m: String in ["plank", "nail", "rope", "wood", "bamboo", "stone", "clay", "iron_ore"]:  # (D447: upgrades take materials)
		game.add_item(StringName(m), 200)
	assert_true(_ask(&"expand_pen", {"pen": "chicken_coop"}).accepted and MarketRules.pen_capacity(game, "chicken_coop") == 6, "a bigger coop")
	coins = game.coins
	assert_true(_ask(&"buy_animal", {"pen": "chicken_coop"}).accepted and game.coins == coins - 150, "a chicken for 150")
	assert_eq(MarketRules.next_animal_price(game, "chicken_coop"), 190, "the next costs 25% more (rounded to 5)")
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq((back.animals.chicken_coop as Array).size(), 4, "the animals are saved")
	back.free()
	game.free()


func test_friends() -> void:
	_setup()
	game.requests["c05_genzo"] = {"item": "green_tea", "count": 2, "coins": 150}
	assert_eq(_ask(&"give_request", {"resident": "c05_genzo"}).error, &"missing_ingredients", "the goods are needed")
	game.add_item(&"green_tea", 2)
	var coins: int = game.coins
	var r: BackendResult = _ask(&"give_request", {"resident": "c05_genzo"})
	assert_true(r.accepted and game.coins == coins + 150 and int(game.hearts["c05_genzo"]) == 1, "paid, one heart")
	assert_true(game.requests.is_empty(), "the request is done")
	game.hearts["c05_genzo"] = 9
	game.requests["c05_genzo"] = {"item": "rice", "count": 1, "coins": 10}
	game.add_item(&"rice", 1)
	r = _ask(&"give_request", {"resident": "c05_genzo"})
	assert_true(bool(r.data.gift) and not (r.data.heart_gift as Dictionary).is_empty(), "ten hearts: their gift (D1220)")
	assert_eq(int(game.hearts["c05_genzo"]), 10, "full, and stays full")
	game.requests["c05_genzo"] = {"item": "rice", "count": 1, "coins": 10}
	game.add_item(&"rice", 1)
	r = _ask(&"give_request", {"resident": "c05_genzo"})
	assert_true(r.accepted and not bool(r.data.gift) and int(game.hearts["c05_genzo"]) == 10, "full: no second gift, still full")
	assert_eq(FriendStory.words("c05_genzo", 0), "This tea... my late wife made it just like this.", "Genzo's own words")
	game.free()


func test_old_saves_keep_their_soil() -> void:  # (polish-04 #17: an older save's plots stay as they were)
	_setup()
	game.soil_v2 = false
	game.seeds["daikon"] = 1
	assert_true(_ask(&"plant", {"field": "farm:41", "crop": "daikon", "paddy": false, "ordinal": 0}).accepted, "an old save's plot: planted at once")
	game.free()


func test_till_plant_harvest_like_hibi_town() -> void:  # (D136)
	_setup()
	game.seeds["daikon"] = 3
	var item: ItemData = game.items[&"daikon"]
	assert_eq(_ask(&"plant", {"field": "farm:40", "crop": "daikon", "paddy": false, "ordinal": 0}).error, &"not_tilled", "polish-04 #17: a new plot starts untilled")
	assert_true(_ask(&"till", {"field": "farm:40", "ordinal": 0}).accepted, "tilled first")
	assert_true(_ask(&"plant", {"field": "farm:40", "crop": "daikon", "paddy": false, "ordinal": 0}).accepted, "then planted")
	clock.time += item.grow_seconds
	assert_true(_ask(&"harvest", {"field": "farm:40"}).accepted, "harvested")
	assert_true(game.is_untilled("farm:40"), "bare soil after the harvest")
	assert_eq(_ask(&"plant", {"field": "farm:40", "crop": "daikon", "paddy": false, "ordinal": 0}).error, &"not_tilled", "the hoe first")
	assert_true(_ask(&"till", {"field": "farm:40", "ordinal": 0}).accepted, "tilled")
	assert_eq(_ask(&"till", {"field": "farm:40", "ordinal": 0}).error, &"already_tilled", "once")
	assert_true(_ask(&"plant", {"field": "farm:40", "crop": "daikon", "paddy": false, "ordinal": 0}).accepted, "then the seed")
	game.free()


## D242 (the owner: "the pond raises them"): the fish pond raises the fish of each open water, chosen by the player;
## a fish fed raises the choice of that moment; orders and recipes wait for a fish the pond can raise.
func test_the_pond_raises_each_open_waters_fish() -> void:
	_setup()
	game.farm_built["fish_pond"] = true
	game.level = 12
	game.coins = 50000
	game.add_item(&"soybeans", 10)
	var nori: ItemData = game.items[&"nori"]
	var onigiri: ItemData = game.items[&"onigiri"]
	game.lots["sushi_1"] = "sushi"  # (D253: onigiri is the sushi stall's)
	assert_false(OrderRules.can_make(game, nori), "no nori before the sea is open")
	assert_false(OrderRules.can_make(game, onigiri), "no onigiri without nori")
	assert_eq(_ask(&"set_pond_fish", {"fish": "carp"}).error, &"water_closed", "carp waits for the lake")
	assert_true(_ask(&"feed_animal", {"pen": "fish_pond", "index": 0}).accepted, "ayu by default")
	assert_true(_ask(&"open_water", {"water": "river"}).accepted and _ask(&"open_water", {"water": "lake"}).accepted, "the lake opens")
	assert_true(_ask(&"set_pond_fish", {"fish": "carp"}).accepted, "now carp")
	assert_true(_ask(&"feed_animal", {"pen": "fish_pond", "index": 1}).accepted, "a carp fed")
	assert_eq(MarketRules.animal_seconds(game, "fish_pond", 1), 900, "a carp takes longer than an ayu")
	clock.time += 900
	var r: BackendResult = _ask(&"collect_animal", {"pen": "fish_pond", "index": -1})
	assert_true(r.accepted, "both collected")
	assert_eq(int(r.data.items.get("ayu", 0)), 1, "the first still an ayu (fed before the choice)")
	assert_eq(int(r.data.items.get("carp", 0)), 1, "the second a carp")
	assert_eq(game.count(&"carp"), 1, "a carp in the storehouse")
	assert_true(_ask(&"open_water", {"water": "sea"}).accepted, "the sea opens")
	assert_true(OrderRules.can_make(game, nori) and OrderRules.can_make(game, onigiri), "nori and onigiri, now")
	var saved: Dictionary = game.to_dict()
	assert_eq(String(saved.pond_fish), "carp", "the choice is saved")


## D860: a pen sold for half of all it cost (the building, its expansions, its animals); the craft table never; a
## workshop not while it is making something.
func test_a_farm_building_sells_for_half() -> void:
	_setup()
	game.level = 10
	game.coins = 100000
	assert_true(_ask(&"build_farm", {"id": "chicken_coop"}).accepted, "a coop")
	var spent: int = MarketRules.farm_building_spent(game, "chicken_coop")
	assert_true(spent > 0, "it cost something")
	var coins: int = game.coins
	var r: BackendResult = _ask(&"sell_farm_building", {"id": "chicken_coop"})
	assert_true(r.accepted and game.coins == coins + int(r.data.coins), "paid back")
	assert_eq(int(r.data.coins), int(round(spent * 0.5 / 10.0)) * 10, "half of what it cost")
	assert_false(game.farm_built.has("chicken_coop") or game.animals.has("chicken_coop"), "gone, its animals too")
	assert_eq(_ask(&"sell_farm_building", {"id": "craft_table"}).error, &"fixed", "the craft table stays")
	_teardown_if_any()


func _teardown_if_any() -> void:
	UtcClock.set_shared(null)


## D863: Rush all in a factory: every job still being made, done now, paid once.
func test_a_factory_rushes_all() -> void:
	_setup()
	game.coins = 5000
	game.add_item(&"rice", 6)
	assert_true(_ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": 1}).accepted, "one mochi")
	assert_eq(_ask(&"collect", {"workshop": "sweets_kitchen"}).error, &"not_ready", "being made")
	var price: Vector2i = MarketRules.factory_rush_price(game, "sweets_kitchen")
	assert_true(price.x > 0, "a price")
	var before: int = game.coins
	assert_true(_ask(&"rush_factory", {"workshop": "sweets_kitchen", "pay": "coins"}).accepted and game.coins == before - price.x, "rushed, paid once")
	assert_true(_ask(&"collect", {"workshop": "sweets_kitchen"}).accepted, "ready now")
	assert_eq(_ask(&"rush_factory", {"workshop": "sweets_kitchen", "pay": "coins"}).error, &"not_ready", "nothing left to rush")
	_teardown_if_any()


## D1099: a chapter's goals all claimed while the next waits for its Town level: its pack waits to be opened at once.
func test_chapter_pack_before_the_next_chapter() -> void:
	_setup()
	game.chapter = 12
	game.level = 8
	assert_eq(_ask(&"chapter_done", {}).error, &"not_ready", "not while a goal is open")
	assert_false(game.chapter_packs.has("12"), "no pack yet")
	for id: String in ["c12_tofu", "c8_harvest", "c8_residents", "c8_orders", "c8_level", "c8_pens", "c8_trees", "c8_sell"]:
		game.goals_done.append(id)
	assert_true(_ask(&"chapter_done", {}).accepted, "every goal claimed")
	assert_eq(String(game.chapter_packs.get("12", "")), "waiting", "chapter 12's pack waits to be opened, at level 8")
	var lv: int = game.level
	game.level = MarketRules.chapter_level(13) - 1
	assert_eq(_ask(&"next_chapter", {}).error, &"locked", "chapter 13 still waits for its Town level (polish-05: 8)")
	game.level = lv
	assert_eq(String(game.chapter_packs.get("12", "")), "waiting", "still waiting, not given twice")
	_teardown_if_any()
