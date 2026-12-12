extends "res://tests/test_case.gd"
## D434: out-of-season crops are never offered to sow, nor chosen by the crop keeper.


func test_out_of_season_crops_are_not_sowable() -> void:
	var off: ItemData = null
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	var now: String = Weather.season_of(game.now()).to_lower()
	var any_now: ItemData = null
	for it: ItemData in game.items.values():
		if it.kind == ItemData.Kind.CROP and not it.paddy and it.season != &"" and String(it.season) != now and off == null:
			off = it
		if it.kind == ItemData.Kind.CROP and not it.paddy and it.unlock_level <= 30 and (it.season == &"" or String(it.season) == now) and any_now == null:
			any_now = it
	assert_true(off != null and any_now != null, "a crop out of season and one in")
	var play := GamePlay.new()
	play.game = game
	assert_false(play._sowable(off, false), "out of season: not sowable")
	assert_true(play._sowable(any_now, false), "in season: sowable")
	game.seeds = {String(off.id): 5, String(any_now.id): 2}
	game.field_last["field:0"] = String(off.id)
	assert_eq(play._crop_to_plant("field:0", false, {}), String(any_now.id), "the keeper sows an in-season crop instead")
	play.free()
	game.free()
	UtcClock.set_shared(null)
