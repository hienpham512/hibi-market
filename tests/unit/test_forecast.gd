extends "res://tests/test_case.gd"
## D1134 (Phase 4): the weather of a game day is one seeded plan of 3 to 5 spells (2 to 4 changes); what the game
## plays is that plan, its next change is right, and the forecast's giant is the night's giant.


func test_two_to_four_changes_a_day() -> void:
	for day: int in range(100, 160):
		var plan: Array = Weather.day_plan(day)
		assert_true(plan.size() >= 3 and plan.size() <= 5, "3 to 5 spells (day %d: %d)" % [day, plan.size()])
		assert_eq(float(plan[0][0]), 0.0, "the first from midnight")
		for i: int in range(1, plan.size()):
			assert_true(float(plan[i][0]) - float(plan[i - 1][0]) >= 2.5, "each spell 2.5 hours at least")
		assert_eq(str(Weather.day_plan(day)), str(plan), "the same plan whenever asked")


func test_the_game_plays_the_plan() -> void:
	var day: int = 120
	var start: int = MarketRules.day_start(day)
	var plan: Array = Weather.day_plan(day)
	for spell: Array in plan:
		var at: int = start + int(float(spell[0]) * 60.0) + 5
		assert_eq(int(Weather.draw(at)[0]), int(spell[1]), "at %.1f h: the plan's weather" % float(spell[0]))
	var nx: Array = Weather.next_change(start + 1)
	if not nx.is_empty():
		assert_true(int(nx[0]) > start + 1, "the next change is ahead")
		assert_eq(int(Weather.draw(int(nx[0]))[0]), int(nx[1]), "and it is what comes")


func test_the_forecast_giant_is_the_nights() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.level = 9
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var day: int = MarketRules.game_day(game.now())
	var ahead: Dictionary = GiantRules.plan_for(game, day)
	assert_true(backend.submit(BackendRequest.new(&"giant_plan", {})).accepted, "planned")
	assert_eq(String(game.giant_night.giant), String(ahead.giant), "the forecast's giant comes")
	assert_eq(int(game.giant_night.from), int(ahead.from), "in the forecast's window")
	assert_eq(int(game.giant_night.strength), int(ahead.strength), "as strong")
	game.free()
	UtcClock.set_shared(null)
