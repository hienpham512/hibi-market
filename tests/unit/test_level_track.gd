extends "res://tests/test_case.gd"
## D820: the level cap at 30, XP past it into gifts, and the reward levels 21–30 claimed once.

func test_level_track() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.level = LevelTrack.MAX_LEVEL - 1
	game.xp = 0
	game.add_xp(GameState.xp_for(LevelTrack.MAX_LEVEL - 1) + 10)
	assert_eq(game.level, LevelTrack.MAX_LEVEL, "the top level reached")
	game.add_xp(GameState.xp_for(LevelTrack.MAX_LEVEL) * 3)
	assert_eq(game.level, LevelTrack.MAX_LEVEL, "never past the top")
	var fox: int = game.fox
	game.xp = 0
	game.add_xp(LevelTrack.GIFT_XP)
	assert_eq(game.fox, fox + LevelTrack.GIFT_KOKORO, "past the cap: XP turns into a gift")
	var coins: int = game.coins
	var r: BackendResult = backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 16}))
	assert_true(r.accepted, "a reward level claimed")
	assert_eq(game.coins, coins + int(LevelTrack.REWARDS[16].coins), "its coins")
	assert_eq(backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 16})).error, &"already_claimed", "once")
	game.level = 14
	assert_eq(backend.submit(BackendRequest.new(&"claim_level_reward", {"level": 17})).error, &"bad_request", "not reached yet")
	game.free()
