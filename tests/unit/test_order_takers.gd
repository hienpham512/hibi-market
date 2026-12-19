extends "res://tests/test_case.gd"
## D421 (the owner 12 Dec): order takers in the market take the customers' orders for the player, by settings (how many
## goods at most, which first, which never); humans for the day's customers, the tsukumogami Chōchin for the night's.


func test_takers_follow_their_time_and_settings() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 20
	game.coins = 5000
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	assert_true(backend.submit(BackendRequest.new(&"hire_staff", {"who": "s02_momo"})).accepted, "a seller hired")
	assert_true(backend.submit(BackendRequest.new(&"assign_staff", {"who": "s02_momo", "job": "take_orders"})).accepted, "made an order taker")
	assert_true(backend.submit(BackendRequest.new(&"hire_staff", {"who": "h09_chochin"})).accepted, "Chōchin hired (takes orders by night)")
	assert_true(backend.submit(BackendRequest.new(&"assign_staff", {"who": "h09_chochin", "job": "take_orders"})).accepted, "made the night's order taker")
	var day_offer: Dictionary = {"items": {"daikon": 4, "egg": 2}, "coins": 80, "fox": 0, "xp": 3, "seconds": 600, "tier": 0}
	var night_offer: Dictionary = {"items": {"mochi": 3}, "coins": 90, "fox": 1, "xp": 3, "seconds": 600, "tier": 0}
	assert_true(MarketRules.taker_accepts(game, "s02_momo", "c01_hana", day_offer), "the human takes a day customer's order")
	assert_false(MarketRules.taker_accepts(game, "s02_momo", "y03_tanuki", night_offer), "not a night spirit's")
	assert_true(MarketRules.taker_accepts(game, "h09_chochin", "y03_tanuki", night_offer), "Chōchin takes the night spirit's")
	assert_false(MarketRules.taker_accepts(game, "h09_chochin", "c01_hana", day_offer), "not a day customer's")
	assert_true(backend.submit(BackendRequest.new(&"set_taking", {"who": "s02_momo", "max": 5, "prefer": ["egg"], "exclude": []})).accepted, "settings saved")
	assert_false(MarketRules.taker_accepts(game, "s02_momo", "c01_hana", day_offer), "6 goods: over the 5 allowed")
	backend.submit(BackendRequest.new(&"set_taking", {"who": "s02_momo", "max": 10, "prefer": [], "exclude": ["egg"]}))
	assert_false(MarketRules.taker_accepts(game, "s02_momo", "c01_hana", day_offer), "an excluded good: not taken")
	backend.submit(BackendRequest.new(&"set_taking", {"who": "s02_momo", "max": 10, "prefer": [], "exclude": []}))
	game.offers["c01_hana"] = day_offer.duplicate(true)
	var r: BackendResult = backend.submit(BackendRequest.new(&"take_order", {"who": "c01_hana", "taker": "s02_momo"}))
	assert_true(r.accepted, "taken")
	var o: Dictionary = game.taken[0]
	assert_eq(String(o.get("taken_by", "")), "s02_momo", "taken by the taker")
	assert_false(o.has("staff"), "the player's own order (prepared by the order keeper)")
	# (D722: the room is 3, or one more than the takers and keepers together)
	assert_eq(MarketRules.order_room(game), maxi(3, MarketRules.role_count(game, "take_orders") + MarketRules.role_count(game, "orders") + 1), "the room by the staff")
	while game.taken.size() < MarketRules.order_room(game):
		var filler: Dictionary = (game.taken[0] as Dictionary).duplicate(true)
		filler["id"] = "fill%d" % game.taken.size()
		game.taken.append(filler)
	game.offers["c02_kenta"] = day_offer.duplicate(true)
	assert_eq(backend.submit(BackendRequest.new(&"take_order", {"who": "c02_kenta", "taker": "s02_momo"})).error, &"no_order_slot", "within the player's slots")
	# (D1199: the taker leaves two slots for the player's own talked orders)
	while game.taken.size() > MarketRules.order_room(game) - MarketRules.PLAYER_SLOTS:
		game.taken.pop_back()
	assert_eq(backend.submit(BackendRequest.new(&"take_order", {"who": "c02_kenta", "taker": "s02_momo"})).error, &"no_order_slot", "two slots kept for the player")
	assert_true(backend.submit(BackendRequest.new(&"take_order", {"who": "c02_kenta"})).accepted, "the player takes it into one of them")
	game.free()
	UtcClock.set_shared(null)
