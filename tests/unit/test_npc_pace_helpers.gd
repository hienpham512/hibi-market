extends "res://tests/test_case.gd"
## D402 (the owner 12 Dec): people walk 1.5 times faster, their stride with them; farm helpers walk and work 3 times
## faster; the crop keeper buys the seeds it runs out of, when the player can pay.

var game: GameState


func _setup() -> GamePlay:
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	var play := GamePlay.new()
	play.game = game
	return play


func test_paces() -> void:
	assert_near(MarketCharacter.WALK_PACE, 1.5, 0.001, "people walk 1.5 times their own pace")
	assert_near(MarketCharacter.new().pace, 1.5, 0.001, "a new character starts at that pace")
	assert_near(GamePlay.HELPER_PACE, 2.5, 0.001, "farm helpers 2.5 times (D404, D446)")
	assert_near(GamePlay.HELPER_WORK_SHOW, 1.6 / 2.5, 0.001, "the time shown at the work, over the pace")


func test_walk_stride_plays_faster() -> void:
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	for n: StringName in [&"idle", &"walk"]:
		var a := Animation.new()
		a.length = 1.2
		lib.add_animation(n, a)
	ap.add_animation_library(&"", lib)
	var holder := Node.new()
	holder.add_child(ap)
	tree.root.add_child(holder)
	var t: AnimationTree = MarketCharacter._build_animation_tree(ap, 1.5)
	var walk := (t.tree_root as AnimationNodeStateMachine).get_node(&"walk") as AnimationNodeAnimation
	assert_true(walk.use_custom_timeline and walk.stretch_time_scale, "the walk on a stretched timeline")
	assert_near(walk.timeline_length, 0.8, 0.001, "1.2 s of stride in 0.8 s: 1.5 times faster")
	holder.free()


func test_crop_keeper_buys_seeds_it_ran_out_of() -> void:
	var play: GamePlay = _setup()
	game.field_last["farm:1"] = "daikon"
	game.seeds = {}
	game.coins = 500
	assert_eq(play._seeds_to_buy("farm:1", false, {}), "daikon", "out of daikon seeds, coins enough: buy daikon")
	game.seeds = {"daikon": 3}
	assert_eq(play._seeds_to_buy("farm:1", false, {}), "", "seeds in stock: nothing to buy")
	game.seeds = {}
	game.coins = 0
	assert_eq(play._seeds_to_buy("farm:1", false, {}), "", "no coins: nothing bought")
	play.free()
	game.free()


func test_staff_work_gives_the_player_no_xp() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	game.seeds = {"daikon": 2}
	for k: String in ["farm:1", "farm:2"]:
		game.set_tilled(k, true)
		backend.submit(BackendRequest.new(&"plant", {"field": k, "crop": "daikon", "paddy": false}))
	clock.time += 6000
	var before: int = game.xp
	backend.submit(BackendRequest.new(&"harvest", {"field": "farm:1", "by": "f01_hiro"}))
	assert_eq(game.xp, before, "a helper's harvest: no XP for the player")
	assert_false(game.xp_off, "switched back on after the request")
	backend.submit(BackendRequest.new(&"harvest", {"field": "farm:2"}))
	assert_true(game.xp > before, "the player's own harvest still gives XP")
	game.free()
	UtcClock.set_shared(null)
