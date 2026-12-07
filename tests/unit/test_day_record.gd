extends "res://tests/test_case.gd"
## The day's record (game-flow v3 section 5): money in and out written by the requests, the day turning at 06:00,
## closing into the records, the profit, the best seller, the week.


func test_the_day_turns_at_six() -> void:
	assert_eq(DayRecord.day_key(360.0), 0, "06:00 on day 1 starts game day 0")
	assert_eq(DayRecord.day_key(360.0 + 1439.0), 0, "05:59 next morning is still the same day")
	assert_eq(DayRecord.day_key(360.0 + 1440.0), 1, "06:00 the next day")


func test_requests_write_the_ledger() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.seeds = {"rice": 9, "daikon": 9, "cabbage": 9}
	game.today = DayRecord.fresh(5)
	game.coins = 500
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	backend.submit(BackendRequest.new(&"buy_seeds", {"crop": "daikon", "count": 5}))
	var seed_cost: int = (game.items[&"daikon"] as ItemData).seed_cost * 5
	assert_eq(int(game.today.spending.seeds), seed_cost, "seeds bought are spending")
	game.stock["s1"] = {"daikon": 3}
	backend.submit(BackendRequest.new(&"sell", {"store": "s1", "item": "daikon", "night": false, "spend": 1.0}))
	backend.submit(BackendRequest.new(&"sell", {"store": "s1", "item": "daikon", "night": false, "spend": 1.0}))
	assert_true(int(game.today.income.sales) > 0, "walk-in sales are income")
	assert_eq(DayRecord.best_seller(game.today), "daikon", "the best seller")
	var fumi: CustomerProfile = load("res://data/customers/c04_fumi.tres")
	game.offers["c04_fumi"] = OrderRules.priced(game, fumi, {"daikon": 1}, 200)
	backend.submit(BackendRequest.new(&"take_order", {"who": "c04_fumi"}))
	game.add_item(&"daikon", 1)
	backend.submit(BackendRequest.new(&"deliver_order", {"id": String(game.taken[0].id)}))
	assert_true(int(game.today.income.orders) > 0 and int(game.today.delivered) == 1 and int(game.today.hearts_won) == 1, "an order delivered")
	var profit: int = DayRecord.profit(game.today)
	assert_eq(profit, DayRecord.income(game.today) - seed_cost, "profit = income - spending")
	var done: Dictionary = game.close_day(6)
	assert_eq(int(done.day), 5, "the closed day")
	assert_eq(game.records.size(), 1, "kept in the records")
	assert_eq(int(game.today.day), 6, "a fresh day")
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(back.records.size(), 1, "the records are saved")
	back.free()
	game.free()
	UtcClock.set_shared(null)


func test_a_week() -> void:
	var records: Array = []
	for i: int in 7:
		var r: Dictionary = DayRecord.fresh(i)
		DayRecord.earn(r, "sales", 100 + i * 10)
		DayRecord.spend(r, "seeds", 20)
		records.append(r)
	assert_true(DayRecord.ends_week(records), "the seventh day ends a week")
	assert_eq(DayRecord.week_profits(records), [80, 90, 100, 110, 120, 130, 140], "the week's profits")
	assert_false(DayRecord.ends_week(records.slice(0, 6)), "six days: not yet")
