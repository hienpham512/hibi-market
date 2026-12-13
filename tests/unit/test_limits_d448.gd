extends "res://tests/test_case.gd"
## D448: many seed packets at once; D449: four order takers, four orders taken by them at a time.


func test_bulk_seeds_and_taker_limits() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	game.coins = 1000000
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	assert_true(backend.submit(BackendRequest.new(&"buy_seeds", {"crop": "daikon", "count": 60})).accepted, "12 packets at once (was 10 at most)")
	for k: int in 5:  # (D530: Chōchin is a night seller now: made an order taker by its job)
		var hired: BackendResult = backend.submit(BackendRequest.new(&"hire_staff", {"who": "h09_chochin"}))
		var made: BackendResult = backend.submit(BackendRequest.new(&"assign_staff", {"who": String(hired.data.who), "job": "take_orders"}))
		if k < 4:
			assert_true(made.accepted, "taker %d" % (k + 1))
		else:
			assert_eq(made.error, &"too_many_takers", "no fifth")
	game.taken = []
	for k: int in 4:
		game.taken.append({"id": "t%d" % k, "who": "x", "items": {}, "taken_by": "h09_chochin"})
	assert_eq(MarketRules.taker_orders(game), 4, "four held by the takers")
	game.free()
