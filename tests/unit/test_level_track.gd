extends "res://tests/test_case.gd"
## D820: the level cap at 30, XP past it into gifts, and the reward levels 21–30 claimed once.

func test_level_track() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.level = 29
	game.xp = 0
	game.add_xp(GameState.xp_for(29) + 10)
	assert_eq(game.level, 30, "level 30 reached")
	game.add_xp(GameState.xp_for(30) * 3)
	assert_eq(game.level, 30, "never past 30")
	var fox: int = game.fox
	game.xp = 0
	game.add_xp(LevelTrack.GIFT_XP)
	assert_eq(game.fox, fox + LevelTrack.GIFT_KOKORO, "past the cap: XP turns into a gift")
	var coins: int = game.coins
	var r: BackendResult = backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 24}))
	assert_true(r.accepted, "a reward level claimed")
	assert_eq(game.coins, coins + int(LevelTrack.REWARDS[24].coins), "its coins")
	assert_eq(backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 24})).error, &"already_claimed", "once")
	game.level = 22
	assert_eq(backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 25})).error, &"bad_request", "not reached yet")
	game.free()
