extends "res://tests/test_case.gd"
## D420 (the owner 12 Dec): a taken order can be cancelled: a few coins for a day customer, kokorozuke for a night
## customer; no heart lost, the customer not sent away.


func test_cancel_costs_a_little_and_keeps_the_heart() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.coins = 100
	game.fox = 10
	game.hearts["c01_hana"] = 4
	game.taken.append({"id": "a", "who": "c01_hana", "items": {"daikon": 2}, "coins": 120, "fox": 0, "xp": 3, "ends": game.now() + 600})
	game.taken.append({"id": "b", "who": "y03_tanuki", "items": {"daikon": 2}, "coins": 120, "fox": 1, "xp": 3, "tier": 2, "ends": game.now() + 600})
	var day: BackendResult = backend.submit(BackendRequest.new(&"cancel_order", {"id": "a"}))
	assert_true(day.accepted and String(day.data.pay) == "coins", "a day customer's order: paid in coins")
	assert_eq(game.coins, 100 - 12, "a tenth of its coins (12)")
	assert_eq(int(game.hearts["c01_hana"]), 4, "no heart lost")
	assert_false(game.away_until.has("c01_hana"), "not sent away")
	var night: BackendResult = backend.submit(BackendRequest.new(&"cancel_order", {"id": "b"}))
	assert_true(night.accepted and String(night.data.pay) == "fox", "a night customer's order: paid in kokorozuke")
	assert_eq(game.fox, 10 - (MarketRules.CANCEL_TIPS + 1), "a few kokorozuke")
	assert_true(game.taken.is_empty(), "both called off")
	game.free()
	UtcClock.set_shared(null)
