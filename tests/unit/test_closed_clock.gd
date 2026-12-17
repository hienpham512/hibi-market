extends "res://tests/test_case.gd"
## D1053 (the owner: "the game must stop completely while it is closed: every timer and cooldown"): the time between
## the last save and the next load is added to closed_total, and the game's clock (UtcClock) leaves it out.


func test_closed_time_is_left_out() -> void:
	UtcClock.set_shared(null)  # (the real clock: the one the player's game uses)
	var game := GameState.new()
	game.saving = false
	var d: Dictionary = game.to_dict()
	d["saved_real"] = UtcClock.real_now() - 3600  # (saved, then closed for an hour)
	d["closed_total"] = 600  # (ten minutes closed before)
	game.from_dict(d)
	assert_true(absi(game.closed_total - 4200) <= 2, "the hour away added: %d" % game.closed_total)
	assert_true(absi(UtcClock.shared().now() - (UtcClock.real_now() - game.closed_total)) <= 1, "the game's clock leaves it out")
	var again: Dictionary = game.to_dict()  # (saved and loaded at once: nothing more is added)
	game.from_dict(again)
	assert_true(absi(game.closed_total - 4200) <= 2, "no time away: nothing added")
	var old: Dictionary = game.to_dict()  # (a save from before D1053: no saved_real, its saved_at the real time then)
	old.erase("saved_real")
	old["closed_total"] = 0
	old["saved_at"] = UtcClock.real_now() - 120
	game.from_dict(old)
	assert_true(absi(game.closed_total - 120) <= 2, "an old save: measured from its saved_at")
	UtcClock.closed_seconds = 0
	game.free()
