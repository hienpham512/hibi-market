extends "res://tests/test_case.gd"
## The market day, v5 (D219): always open; its day is the game clock's (24 real minutes from midnight) and ends by itself
## with the sellers' wages, the goods staying on the shelves; sales while away only with sellers; saved.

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
	game.coins = 1000
	game.level = 3
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func test_the_market_is_always_open() -> void:
	_setup()
	assert_true(MarketRules.market_open(game), "v5: the market never closes")
	assert_true(_ask(&"open_market", {}).accepted, "today's market day starts")
	assert_eq(game.market_open_at, MarketRules.day_start(MarketRules.game_day(game.now())), "from today's midnight")
	assert_eq(_ask(&"open_market", {}).error, &"already_open", "once")
	assert_eq(MarketRules.market_left(game), MarketRules.day_start(MarketRules.game_day(game.now()) + 1) - game.now(), "until midnight")
	_teardown()


func test_the_days_follow_the_clock() -> void:
	_setup()
	var t: int = game.now()
	var day: int = MarketRules.game_day(t)
	var start: int = MarketRules.day_start(day)
	assert_true(start <= t and t < start + MarketRules.MARKET_SECONDS, "a day is 24 real minutes from its midnight")
	assert_eq(MarketRules.hour_of(start), 0.0, "midnight")
	assert_eq(MarketRules.hour_of(start + 7 * 60), 7.0, "a real minute is a game hour")
	var minutes: float = float(t - GameClock.DEFAULT_EPOCH) + GameClock.DEFAULT_START_MINUTE
	assert_eq(day, int(floor(minutes / 1440.0)) + 1, "the same day as the game clock")
	assert_eq(MarketRules.game_day(start + MarketRules.MARKET_SECONDS), day + 1, "the next day at the next midnight")
	_teardown()


func test_the_day_ends_by_itself_with_wages() -> void:
	_setup()
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "", "level": 1, "xp": 0}
	var wage: int = game.wages()
	game.stock["vegetable_stall"] = {"daikon": 5}
	_ask(&"open_market", {})
	assert_eq(_ask(&"end_day", {}).error, &"not_yet", "the day isn't over")
	var day: int = MarketRules.game_day(game.now())
	clock.time = MarketRules.day_start(day + 1) + 30
	var coins: int = game.coins
	var r: BackendResult = _ask(&"end_day", {})
	assert_true(r.accepted and int(r.data.day) == day, "the day closed")
	assert_eq(int(r.data.wages), wage, "a full day's wages")
	assert_eq(game.coins, coins - wage, "paid")
	assert_eq(game.market_open_at, MarketRules.day_start(day + 1), "the next day started at its midnight")
	assert_eq(int(game.stock.vegetable_stall.daikon), 5, "the goods stay on the shelves")
	assert_true(MarketRules.market_open(game), "still open")
	_teardown()


## D936: one whose day's wage the purse can't pay leaves, named in the result; the others stay, paid.
func test_unpaid_staff_leave() -> void:
	_setup()
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "", "level": 1, "xp": 0}
	_ask(&"open_market", {})
	var day: int = MarketRules.game_day(game.now())
	clock.time = MarketRules.day_start(day + 1) + 30
	game.coins = 0
	var r: BackendResult = _ask(&"end_day", {})
	assert_true(r.accepted, "the day closed")
	assert_false(game.staff.has(who), "unpaid, they left")
	assert_eq((r.data.left as Array).size(), 1, "named in the result")
	assert_eq(game.coins, 0, "no debt")
	_teardown()


## D992: days that ended while the game was closed (before the save was loaded) charge no wages and no rent, and
## nobody leaves; a day ending while it runs pays as usual. A gatherer's contract keeps its time left.
func test_days_missed_while_closed_cost_nothing() -> void:
	_setup()
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "", "level": 1, "xp": 0}
	_ask(&"open_market", {})
	var day: int = MarketRules.game_day(game.now())
	clock.time = MarketRules.day_start(day + 5) + 30  # (five days later: the game opened again now)
	game.loaded_at = game.now()
	game.coins = 0
	for i: int in 5:
		var r: BackendResult = _ask(&"end_day", {})
		assert_true(r.accepted and bool(r.data.away), "a day missed while closed is closed")
		assert_eq(int(r.data.wages), 0, "no wages for it")
	assert_true(game.staff.has(who), "nobody left over the days away")
	game.coins = 1000
	clock.time = MarketRules.day_start(day + 6) + 30  # (a day that ended while the game ran)
	var r2: BackendResult = _ask(&"end_day", {})
	assert_false(bool(r2.data.away), "played through")
	assert_eq(int(r2.data.wages), game.wages(), "its wages paid")
	_teardown()


func test_a_contract_keeps_its_time_while_closed() -> void:
	_setup()
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "gather", "level": 1, "xp": 0, "gather_until": game.now() + 600}
	var d: Dictionary = game.to_dict()
	clock.time += 3 * 3600  # (three hours away)
	game.from_dict(d)
	assert_eq(int(game.staff[who].gather_until) - game.now(), 600, "ten minutes left, as when it was closed")
	_teardown()


func test_sales_while_away_only_with_sellers() -> void:
	_setup()
	game.stock["vegetable_stall"] = {"daikon": 5}
	_ask(&"open_market", {})
	game.saved_at = game.now()
	clock.time += 3600
	var r: BackendResult = _ask(&"away_sales", {})
	assert_eq(int(r.data.sold), 0, "no seller: the stall waits for the player")
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "store:vegetable_stall", "level": 1, "xp": 0}
	game.saved_at = game.now()
	clock.time += 3600
	r = _ask(&"away_sales", {})
	assert_true(int(r.data.sold) > 0, "a seller sells while the game is closed")
	game.stock["vegetable_stall"] = {}
	assert_true(MarketRules.sold_out(game), "every shelf empty: sold out")
	_teardown()


func test_the_market_day_is_saved_and_counted() -> void:
	_setup()
	_ask(&"open_market", {})
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(back.market_open_at, game.market_open_at, "an open market stays open over a reload")
	back.free()
	_ask(&"close_market", {})
	var done: Dictionary = game.close_day()
	assert_eq(int(done.day), 0, "the first market day")
	assert_eq(game.market_days, 1, "one held")
	assert_eq(int(game.today.day), 1, "the next is day 2")
	var old := GameState.new()  # (a save from before market days: counted from its records)
	var d: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	d.erase("market_days")
	d.today["day"] = 20431
	old.from_dict(d)
	assert_true(old.market_days == 1 and int(old.today.day) == 1, "an old save's day number follows its records")
	old.free()
	_teardown()


func test_sales_are_logged_for_the_live_view() -> void:
	_setup()
	game.stock["vegetable_stall"] = {"daikon": 3}
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now()))
	_ask(&"open_market", {})
	clock.time += 90
	_ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0, "who": "c04_fumi", "tier": 0})
	clock.time += 30
	_ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0, "who": "c01_hana", "tier": 1})
	var sales: Array = MarketRules.sales_at(game, "vegetable_stall")
	assert_eq(sales.size(), 2, "both sales on the log")
	assert_true(String(sales[0].who) == "c01_hana" and int(sales[0].t) == 120 and int(sales[0].tier) == 1, "newest first, with who, when, tier")
	assert_true(int(sales[1].paid) > 0 and String(sales[1].item) == "daikon", "what and for how much")
	assert_true(MarketRules.sales_at(game, "sweets_stall").is_empty(), "each place its own")
	_teardown()


func test_the_report_by_place_and_sold_out() -> void:
	_setup()
	game.stock["vegetable_stall"] = {"daikon": 2}
	game.stock["sweets_stall"] = {"mochi": 1}
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now()))
	_ask(&"open_market", {})
	clock.time += 60
	_ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0, "who": "c04_fumi", "tier": 0})
	_ask(&"sell", {"store": "vegetable_stall", "item": "daikon", "night": false, "spend": 1.0, "who": "c04_fumi", "tier": 0})
	clock.time += 60
	_ask(&"sell", {"store": "sweets_stall", "item": "mochi", "night": false, "spend": 1.0, "who": "c01_hana", "tier": 1})
	var places: Dictionary = DayRecord.by_place(game.today)
	assert_eq(int(places.vegetable_stall.sold), 2, "each place's sales")
	assert_eq(DayRecord.best_place(game.today), "vegetable_stall" if int(places.vegetable_stall.coins) >= int(places.sweets_stall.coins) else "sweets_stall", "the best place earns most")
	assert_eq(DayRecord.served_by_tier(game.today), {0: 1, 1: 1}, "a customer buying two counts once")
	var out: Dictionary = game.today.sold_out_at
	assert_true(int(out.vegetable_stall) == 60 and int(out.sweets_stall) == 120, "when each place sold out")
	_teardown()


func test_the_moon_follows_the_market_days() -> void:
	assert_true(MarketRules.full_moon(4) and MarketRules.full_moon(12), "full every eighth market day")
	assert_false(MarketRules.full_moon(5), "not every day")
	assert_eq(MarketRules.MOON_NAMES[MarketRules.moon_phase(0)], "New moon", "a new moon to start")


func test_the_setup_card() -> void:
	_setup()
	game.add_item(&"daikon", 25)
	game.add_item(&"cabbage", 4)
	assert_eq(MarketRules.room(game, "vegetable", 1), Vector2i(5, 6), "lv1: five goods, six of each (polish-01 item 15; D442)")
	assert_eq(MarketRules.room(game, "vegetable", 4), Vector2i(10, 15), "lv4: ten goods, fifteen of each")
	var r: BackendResult = _ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["cabbage", 8], ["daikon", 15]]})
	assert_true(r.accepted, "set up")
	assert_eq(game.stock.vegetable, {"cabbage": 4, "daikon": 6}, "as many as there are, at most six each (D442)")
	assert_true(game.count(&"cabbage") == 0 and game.count(&"daikon") == 19, "reserved from the storehouse")
	assert_eq(game.setups.vegetable.order, ["cabbage", "daikon"], "the order kept: cabbage sells first")
	assert_eq(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["mochi", 1]]}).error, &"wrong_store", "mochi is not a vegetable")
	assert_eq(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 1], ["cabbage", 1], ["kabocha", 1], ["rice", 1], ["wheat", 1], ["azuki", 1]]}).error,
		&"too_many_goods", "no more goods than the room")
	_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 4]]})
	assert_eq(game.stock.vegetable, {"daikon": 4}, "lowered and taken off")
	assert_true(game.count(&"cabbage") == 4 and game.count(&"daikon") == 21, "back to the storehouse")
	_ask(&"open_market", {})
	_ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0})
	assert_true(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 6]]}).accepted, "raised while open")
	assert_eq(int(game.stock.vegetable.daikon), 6, "six out")
	clock.time = MarketRules.day_start(MarketRules.game_day(game.now()) + 1) + 5
	assert_true(_ask(&"end_day", {}).accepted, "a day ends")
	assert_eq(int(game.stock.vegetable.daikon), 6, "v5: the goods stay out over the night")
	assert_eq(MarketRules.last_setup(game, "vegetable"), [["daikon", 6]], "Same as last market remembers")
	_teardown()


func test_sellers_restock_only_up_to_the_setup() -> void:
	_setup()
	game.add_item(&"daikon", 30)
	_ask(&"setup_stall", {"store": "vegetable", "level": 2, "goods": [["daikon", 5]]})
	_ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0})
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 30, "level": 2, "by": "s01"})
	assert_eq(int(game.stock.vegetable.daikon), 5, "a seller refills to the five asked for")
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 30, "level": 2})
	assert_eq(int(game.stock.vegetable.daikon), 9, "the player may still put out more, up to the room (9 at level 2: D442)")
	_teardown()


func test_a_paused_shop_sells_and_restocks_nothing() -> void:  # (D1108)
	_setup()
	game.add_item(&"daikon", 30)
	_ask(&"setup_stall", {"store": "vegetable", "level": 2, "goods": [["daikon", 5]]})
	assert_true(_ask(&"set_shop_paused", {"store": "vegetable", "on": true}).accepted, "paused from Setup")
	assert_true(game.shop_paused.has("vegetable"), "kept with the game")
	var r: BackendResult = _ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0})
	assert_eq(r.error, &"paused", "no customer buys at a paused shop")
	assert_eq(int(game.stock.vegetable.daikon), 5, "the shelf stays as it was")
	game.stock.vegetable.daikon = 2
	r = _ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 30, "level": 2, "by": "s01"})
	assert_eq(r.error, &"paused", "its seller puts nothing out")
	assert_eq(int(game.stock.vegetable.daikon), 2, "still two")
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "store:vegetable", "level": 1, "xp": 0}
	_ask(&"open_market", {})
	game.saved_at = game.now()
	clock.time += 3600
	assert_eq(int(_ask(&"away_sales", {}).data.sold), 0, "nothing sold while away either")
	assert_true(_ask(&"set_shop_paused", {"store": "vegetable", "on": false}).accepted, "open again")
	assert_false(game.shop_paused.has("vegetable"), "no longer paused")
	assert_true(_ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0}).accepted, "sells again")
	_teardown()
