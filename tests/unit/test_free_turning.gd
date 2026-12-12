extends "res://tests/test_case.gd"
## D435: every piece but the ground turns all the way round (15° a press); paths and roads a quarter.


func test_stalls_turn_freely_paths_by_quarters() -> void:
	var b := MarketBuilder.new()
	b._ghost_data = load("res://data/build/charm_stall.tres") as BuildPieceData
	for k: int in 3:
		b._turn()
	assert_eq(b.turn, 0, "still its first quarter")
	assert_true(is_equal_approx(b.fine, 45.0), "a stall turned 45°")
	for k: int in 3:
		b._turn()
	assert_eq(b.turn, 1, "past 90°: the next quarter")
	assert_true(is_zero_approx(b.fine), "and no extra")
	b._ghost_data = load("res://data/build/dirt_path.tres") as BuildPieceData
	assert_true(b._ghost_data.ground, "a path is ground")
	b._turn()
	assert_eq(b.turn, 2, "a path turns a quarter")
	assert_true(is_zero_approx(b.fine), "never between")
	b.free()
