extends "res://tests/test_case.gd"
## The market day (D102): opened by the player, 24 real minutes at most, closed early or when its time is up; wages for
## the time open; orders still waiting let go without a lost heart; sales while away only while it was open; saved.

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


func test_open_and_close_the_market() -> void:
	_setup()
	assert_false(MarketRules.market_open(game), "a new game's market is closed")
	assert_eq(_ask(&"close_market", {}).error, &"closed", "nothing to close")
	assert_true(_ask(&"open_market", {}).accepted, "opened")
	assert_eq(_ask(&"open_market", {}).error, &"already_open", "once")
	assert_eq(MarketRules.market_left(game), MarketRules.MARKET_SECONDS, "24 minutes")
	clock.time += 600
	assert_true(MarketRules.market_open(game) and MarketRules.market_left(game) == 840, "14 minutes left")
	var r: BackendResult = _ask(&"close_market", {})
	assert_true(r.accepted and int(r.data.seconds) == 600, "closed early, after 10 minutes")
	assert_false(MarketRules.market_open(game), "closed")
	assert_eq(int(game.today.open_minutes), 10, "the record knows how long it was open")
	_teardown()


func test_the_session_runs_morning_to_dawn() -> void:
	_setup()
	assert_eq(MarketRules.session_hour(game), MarketRules.CLOSED_HOUR, "a quiet morning while closed")
	_ask(&"open_market", {})
	assert_eq(GameClock.period_at(MarketRules.session_hour(game)), &"morning", "opened in the morning")
	clock.time += 14 * 60
	assert_eq(GameClock.period_at(MarketRules.session_hour(game)), &"omagatoki", "ōmagatoki about minute 14")
	clock.time += 4 * 60
	assert_eq(GameClock.period_at(MarketRules.session_hour(game)), &"night", "then night: the spirits")
	clock.time += 6 * 60
	assert_eq(GameClock.period_at(MarketRules.session_hour(game)), &"dawn", "dawn at 24 minutes")
	_teardown()


func test_the_time_runs_out() -> void:
	_setup()
	_ask(&"open_market", {})
	clock.time += MarketRules.MARKET_SECONDS + 30
	assert_false(MarketRules.market_open(game), "its 24 minutes are up")
	assert_eq(MarketRules.market_left(game), 0, "no time left")
	var r: BackendResult = _ask(&"close_market", {})
	assert_true(r.accepted and int(r.data.seconds) == MarketRules.MARKET_SECONDS, "counted up to 24 minutes, no more")
	_teardown()


func test_wages_for_the_time_open_and_orders_let_go() -> void:
	_setup()
	var who: String = String(game.staff_types.keys()[0])
	game.staff[who] = {"job": "", "level": 1, "xp": 0}
	var wage: int = game.wages()
	_ask(&"open_market", {})
	var fumi: CustomerProfile = load("res://data/customers/c04_fumi.tres")
	game.offers["c04_fumi"] = OrderRules.priced(game, fumi, {"daikon": 2}, 900)
	assert_true(_ask(&"take_order", {"who": "c04_fumi"}).accepted, "an order taken")
	var hearts: int = int(game.hearts.get("c04_fumi", 0))
	clock.time += MarketRules.MARKET_SECONDS / 2
	var coins: int = game.coins
	var r: BackendResult = _ask(&"close_market", {})
	assert_eq(int(r.data.wages), int(ceil(wage / 2.0)), "half a day open: half a day's wages")
	assert_eq(game.coins, coins - int(r.data.wages), "paid")
	assert_true(game.taken.is_empty() and game.offers.is_empty(), "orders still waiting are let go")
	assert_eq(int(game.hearts.get("c04_fumi", 0)), hearts, "no heart lost for it")
	_teardown()


func test_customers_buy_only_while_open() -> void:
	_setup()
	game.stock["vegetable_stall"] = {"daikon": 5}
	assert_false(MarketRules.sold_out(game), "goods on a shelf")
	game.saved_at = game.now()
	clock.time += 3600
	var r: BackendResult = _ask(&"away_sales", {})
	assert_eq(int(r.data.sold), 0, "a closed market sells nothing while you are away")
	_ask(&"open_market", {})
	game.saved_at = game.now()
	clock.time += 3600
	r = _ask(&"away_sales", {})
	assert_eq(int(r.data.seconds), MarketRules.MARKET_SECONDS, "only the 24 minutes it was open count")
	assert_true(int(r.data.sold) > 0, "sold while open")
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
	assert_eq(MarketRules.hour_at_minute(0.0), 7.5, "the log's minute 0 is the morning")
	_teardown()


func test_the_report_by_place_and_sold_out() -> void:
	_setup()
	game.stock["vegetable_stall"] = {"daikon": 2}
	game.stock["sweets_stall"] = {"mochi": 1}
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
	assert_eq(MarketRules.room(game, "vegetable", 1), Vector2i(3, 10), "lv1: three goods, ten of each")
	assert_eq(MarketRules.room(game, "vegetable", 4), Vector2i(6, 40), "lv4: six goods, forty of each")
	var r: BackendResult = _ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["cabbage", 8], ["daikon", 15]]})
	assert_true(r.accepted, "set up")
	assert_eq(game.stock.vegetable, {"cabbage": 4, "daikon": 10}, "as many as there are, at most ten each")
	assert_true(game.count(&"cabbage") == 0 and game.count(&"daikon") == 15, "reserved from the storehouse")
	assert_eq(game.setups.vegetable.order, ["cabbage", "daikon"], "the order kept: cabbage sells first")
	assert_eq(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["mochi", 1]]}).error, &"wrong_store", "mochi is not a vegetable")
	assert_eq(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 1], ["cabbage", 1], ["kabocha", 1], ["rice", 1]]}).error,
		&"too_many_goods", "no more goods than the room")
	_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 6]]})
	assert_eq(game.stock.vegetable, {"daikon": 6}, "lowered and taken off")
	assert_true(game.count(&"cabbage") == 4 and game.count(&"daikon") == 19, "back to the storehouse")
	_ask(&"open_market", {})
	_ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0})
	assert_true(_ask(&"setup_stall", {"store": "vegetable", "level": 1, "goods": [["daikon", 9]]}).accepted, "raised while open")
	assert_eq(int(game.stock.vegetable.daikon), 9, "nine out")
	var out: BackendResult = _ask(&"close_market", {})
	assert_eq(int(out.data.returned), 9, "what wasn't sold goes back after the market")
	assert_true(game.stock.is_empty() and game.count(&"daikon") == 24, "the shelves are empty, the storehouse has it")
	assert_eq(MarketRules.last_setup(game, "vegetable"), [["daikon", 9]], "Same as last market remembers")
	_teardown()


func test_sellers_restock_only_up_to_the_setup() -> void:
	_setup()
	game.add_item(&"daikon", 30)
	_ask(&"setup_stall", {"store": "vegetable", "level": 2, "goods": [["daikon", 5]]})
	_ask(&"sell", {"store": "vegetable", "item": "daikon", "night": false, "spend": 1.0})
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 30, "level": 2, "by": "s01"})
	assert_eq(int(game.stock.vegetable.daikon), 5, "a seller refills to the five asked for")
	_ask(&"stock", {"store": "vegetable", "item": "daikon", "count": 30, "level": 2})
	assert_eq(int(game.stock.vegetable.daikon), 20, "the player may still put out more, up to the room")
	_teardown()
