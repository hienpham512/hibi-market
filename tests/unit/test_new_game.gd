extends "res://tests/test_case.gd"
## Starting a new game (game-flow v3 section 0): the name's rules, the name saved, the tutorial's fast timers.


func test_the_name_rules() -> void:
	assert_eq(NameScreen.check("Hibi"), &"", "a plain name")
	assert_eq(NameScreen.check("ひびの"), &"", "kana")
	assert_eq(NameScreen.check("Đà Lạt"), &"", "letters with marks, a space inside")
	assert_eq(NameScreen.check("시장"), &"", "hangul")
	assert_eq(NameScreen.check("H"), &"too_short", "at least 2")
	assert_eq(NameScreen.check("A very long market name"), &"too_long", "at most 16")
	assert_eq(NameScreen.check("Hibi!!"), &"letters_only", "letters only")
	assert_eq(NameScreen.check("shitville"), &"not_allowed", "a gentle filter")


func test_the_name_and_tutorial_are_saved() -> void:
	var game := GameState.new()
	game.saving = false
	game.town_name = "Hibi"
	game.tutorial_step = 3
	var back := GameState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_true(back.town_name == "Hibi" and back.tutorial_step == 3, "the name and the tutorial's step are saved")
	game.free()
	back.free()


## Polish-03 #35: the first chapter (a new game's quick start) grows in seconds; from the second, the normal time.
func test_the_first_chapter_grows_in_seconds() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.seeds = {"rice": 9, "daikon": 9, "cabbage": 9}
	game.coins = 100
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.quick_start = true
	game.chapter = 1
	game.set_tilled("farm:1", true)  # (polish-04 #17: plots start bare; tilled for this test)
	backend.submit(BackendRequest.new(&"plant", {"field": "farm:1", "crop": "daikon", "paddy": false, "ordinal": 0}))
	clock.time += 9
	assert_eq(MarketRules.growth(game, "farm:1"), 1.0, "daikon ready in seconds in the first chapter")
	game.chapter = 2
	assert_true(MarketRules.growth(game, "farm:1") < 1.0, "the normal time from the second chapter")
	game.free()
