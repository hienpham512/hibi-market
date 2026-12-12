extends "res://tests/test_case.gd"
## D422 (the owner 12 Dec): a full heart starts again at 0 and the customer gives a gift: a decoration, or their own
## keepsake ema (a unique decoration with their portrait, shown on their card); their story keeps every heart given.


func test_full_hearts_give_a_gift_and_start_again() -> void:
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
	assert_eq(MarketRules.keepsake_of("c01_hana"), "keepsake_c01_hana", "every customer has a keepsake ema")
	var keep: BuildPieceData = MarketGrid.piece_data(&"keepsake_c01_hana")
	assert_true(keep.tags.has("gift") and ResourceLoader.exists(keep.models[0]), "a gift, its own model")
	var got: Dictionary = {}
	for k: int in 12:
		game.hearts["c01_hana"] = MarketRules.HEARTS_FULL - 1
		game.add_item(&"daikon", 1)
		game.taken.append({"id": "o%d" % k, "who": "c01_hana", "items": {"daikon": 1}, "coins": 50, "fox": 0, "xp": 1, "started": game.now(), "ends": game.now() + 600})
		var r: BackendResult = backend.submit(BackendRequest.new(&"deliver_order", {"id": "o%d" % k}))
		assert_true(r.accepted, "delivered")
		assert_eq(int(game.hearts["c01_hana"]), 0, "full: back to 0")
		var gift: Dictionary = r.data.heart_gift
		assert_false(gift.is_empty(), "a gift")
		got[String(gift.kind)] = true
		assert_true(int(game.build_inventory.get(String(gift.id), 0)) > 0, "into the build store")
	assert_true(got.has("keepsake") and got.has("decoration"), "sometimes the keepsake, sometimes a decoration")
	assert_eq(int(game.lifetime.get("hearts_full_c01_hana", 0)), 12, "counted")
	assert_eq(game.hearts_total("c01_hana"), 120, "their story keeps every heart given")
	game.free()
	UtcClock.set_shared(null)
