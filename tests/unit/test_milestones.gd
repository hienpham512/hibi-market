extends "res://tests/test_case.gd"
## D819: the milestones count against the game's own totals and are earned when everything of a kind is had.

func test_milestones() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	for kind: String in Extras.MILESTONES:
		var m: Vector2i = Extras.milestone(game, kind)
		assert_true(m.y >= 1, "%s: a total from the game's content (%d)" % [kind, m.y])
	var farm: Vector2i = Extras.milestone(game, "all_farm_land")
	assert_eq(farm, Vector2i(0, FarmLandRules.AREAS.size()), "no meadow yet")
	for a: Variant in FarmLandRules.AREAS:
		game.farm_areas.append(String(a))
	assert_eq(Extras.milestone(game, "all_farm_land").x, FarmLandRules.AREAS.size(), "every meadow")
	for a: Array in Extras.ACHIEVEMENTS:
		if String(a[0]) == "all_farm_land":
			var p: Vector2i = Extras.progress(game, a)
			assert_true(p.x >= p.y, "the whole farm: earned")
	var pens: Vector2i = Extras.milestone(game, "all_pens")
	assert_true(pens.y >= 5, "every kind of pen counted (%d)" % pens.y)
	game.free()
