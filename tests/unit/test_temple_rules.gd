extends "res://tests/test_case.gd"
## D830: prayers fill a temple's donation box (coins by day, kokorozuke often by night), the player collects it.

func test_donations() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var day_coins: int = 0
	for k: int in 30:
		var r: BackendResult = backend.submit(BackendRequest.new(&"temple_offer", {"temple": "p1", "night": false, "tier": 1}))
		assert_true(r.accepted, "a prayer")
		day_coins += int(r.data.get("coins", 0))
	assert_true(day_coins > 0 and int(TempleRules.box(game, "p1").coins) == day_coins, "the day's coins in the box")
	var kokoro: int = 0
	for k: int in 40:
		var r2: BackendResult = backend.submit(BackendRequest.new(&"temple_offer", {"temple": "p2", "night": true, "tier": 0}))
		kokoro += int(r2.data.get("kokoro", 0))
	assert_true(kokoro > 0, "spirits leave kokorozuke")
	var coins: int = game.coins
	var fox: int = game.fox
	var c: BackendResult = backend.submit(BackendRequest.new(&"temple_collect", {"temple": ""}))
	assert_true(c.accepted, "collected")
	assert_eq(game.coins, coins + int(c.data.coins), "the coins")
	assert_eq(game.fox, fox + int(c.data.kokoro), "the kokorozuke")
	assert_false(TempleRules.has_any(game), "the boxes empty")
	assert_eq(backend.submit(BackendRequest.new(&"temple_collect", {"temple": ""})).error, &"nothing_ready", "nothing left")
	assert_eq(TempleRules.total(game).prayers, 70, "the prayers counted")
	game.free()
