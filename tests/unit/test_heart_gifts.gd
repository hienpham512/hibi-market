extends "res://tests/test_case.gd"
## D1220 (the owner 19 Dec: "their hearts stay full, never reset like before, as a citizen's; when they fill, a special
## gift from the customer, according to their profile"): filled once, full for good; the gift once (their keepsake,
## the goods they love, coins and kokorozuke); a late order no longer costs a full customer a heart; an older save's
## filled customers are full again.


func _game() -> Array:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	game.level = 10
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	return [game, backend]


func _order(game: GameState, k: int, ends: int = 600) -> void:
	game.add_item(&"daikon", 1)
	game.taken.append({"id": "o%d" % k, "who": "c01_hana", "items": {"daikon": 1}, "coins": 50, "fox": 0, "xp": 1,
		"started": game.now(), "ends": game.now() + ends})


func test_full_once_and_for_good() -> void:
	var gb: Array = _game()
	var game: GameState = gb[0]
	var backend: LocalBackend = gb[1]
	assert_eq(MarketRules.keepsake_of("c01_hana"), "keepsake_c01_hana", "every customer has a keepsake ema")
	game.hearts["c01_hana"] = MarketRules.HEARTS_FULL - 1
	var coins: int = game.coins
	var kz: int = game.kokorozuke
	_order(game, 0)
	var r: BackendResult = backend.submit(BackendRequest.new(&"deliver_order", {"id": "o0"}))
	assert_true(r.accepted, "delivered")
	assert_eq(int(game.hearts["c01_hana"]), MarketRules.HEARTS_FULL, "full, not back to 0")
	var gift: Dictionary = r.data.heart_gift
	assert_eq(String(gift.kind), "keepsake", "their own keepsake")
	assert_true(int(game.build_inventory.get("keepsake_c01_hana", 0)) == 1, "into the build store")
	assert_true(int(gift.coins) > 0 and int(gift.kokoro) > 0, "coins and kokorozuke")
	assert_true(game.coins >= coins + int(gift.coins) and game.kokorozuke >= kz + int(gift.kokoro), "given")
	assert_false((gift.items as Dictionary).is_empty(), "the goods they love")
	assert_true(MarketRules.hearts_full(game, "c01_hana"), "full")
	_order(game, 1)
	r = backend.submit(BackendRequest.new(&"deliver_order", {"id": "o1"}))
	assert_true(r.accepted and (r.data.heart_gift as Dictionary).is_empty(), "the gift only once")
	assert_eq(int(game.hearts["c01_hana"]), MarketRules.HEARTS_FULL, "still full")
	_order(game, 2, -1)
	backend.submit(BackendRequest.new(&"expire_orders", {}))
	assert_eq(int(game.hearts["c01_hana"]), MarketRules.HEARTS_FULL, "a late order: a full customer stays full")
	assert_eq(game.hearts_total("c01_hana"), 10, "ten, for good")
	game.free()
	UtcClock.set_shared(null)


func test_late_costs_a_heart_before_full() -> void:
	var gb: Array = _game()
	var game: GameState = gb[0]
	var backend: LocalBackend = gb[1]
	game.hearts["c01_hana"] = 4
	_order(game, 0, -1)
	backend.submit(BackendRequest.new(&"expire_orders", {}))
	assert_eq(int(game.hearts["c01_hana"]), 3, "not in time: one heart less")
	game.free()
	UtcClock.set_shared(null)


func test_older_saves_full_again() -> void:
	var gb: Array = _game()
	var game: GameState = gb[0]
	game.lifetime["hearts_full_c02_kenta"] = 2
	game.hearts["c02_kenta"] = 3
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(int(back.hearts["c02_kenta"]), 10, "filled before: full again, for good")
	back.free()
	game.free()
	UtcClock.set_shared(null)


func test_island_customers_can_talk() -> void:
	var gb: Array = _game()
	var game: GameState = gb[0]
	var backend: LocalBackend = gb[1]
	assert_true(MarketRules.profile_of("i03_ami") != null, "the island's customers are customers too")
	assert_true(backend.submit(BackendRequest.new(&"talk_customer", {"who": "i03_ami"})).accepted, "talked")
	assert_true(MarketRules.talked(game, "i03_ami"), "for good")
	game.free()
	UtcClock.set_shared(null)


func test_talks_earn_experience_and_count_for_chapter_three() -> void:
	# D1293: a first talk 10 XP and a "talk" step; again the same day nothing; chapter 3 asks for 3 talks
	var gb: Array = _game()
	var game: GameState = gb[0]
	var backend: LocalBackend = gb[1]
	var goal := load("res://data/goals/c3_talk.tres") as GoalData
	assert_true(goal != null and goal.chapter == 3 and goal.kind == &"talk" and goal.target == 3, "chapter 3: talk to 3 customers")
	var r: BackendResult = backend.submit(BackendRequest.new(&"talk_customer", {"who": "c02_kenta"}))
	assert_eq(int(r.data.xp), 10, "a first talk 10 XP")
	assert_eq(game.goal_have(goal), 1, "one talked to")
	r = backend.submit(BackendRequest.new(&"talk_customer", {"who": "c02_kenta"}))
	assert_eq(int(r.data.xp), 0, "again the same day: nothing more")
	assert_eq(game.goal_have(goal), 1, "still one person")
	game.free()
	UtcClock.set_shared(null)
