extends "res://tests/test_case.gd"
## D297 (the owner: "the footprint is too large: the player can place very few things on the ground"): small
## decorations take a quarter of a market cell, four to a cell; bigger things still need the whole cell.

var game: GameState
var backend: LocalBackend
var rules: MarketRules


func _setup() -> void:
	var clock := FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.coins = 50000
	game.level = 20
	MarketWorld.seed_new_game(game)
	backend = LocalBackend.new()
	rules = MarketRules.new(game)
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func _free_cell(grid: MarketGrid) -> Vector2i:
	for y: int in range(10, MarketGrid.SIZE.y - 2):
		for x: int in range(10, MarketGrid.SIZE.x - 2):
			var c := Vector2i(x, y)
			if grid.kind(c) == "land" and grid.owned_cell(c) and not grid.taken(c):
				return c
	return Vector2i(-1, -1)


func test_four_small_things_share_a_cell() -> void:
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	assert_true(c.x >= 0, "a free cell")
	assert_true(MarketGrid.piece_data(&"decor_pot_plant_a").is_small(), "a pot is small")
	assert_false(MarketGrid.piece_data(&"sweets_stall").is_small(), "a stall is not")
	var uids: Array = []
	for q: int in 4:
		var r: BackendResult = _ask(&"place_piece", {"id": "decor_pot_plant_a", "x": c.x, "z": c.y, "turn": 0, "q": q})
		assert_true(r.accepted, "pot %d in its quarter" % q)
		uids.append(String(r.data.uid))
	assert_eq(_ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0, "q": 0}).error, &"occupied",
		"a fifth: no room")
	var grid: MarketGrid = rules.market_grid()
	assert_eq(grid.pieces[uids[3]].q, 3, "the quarter is kept")
	var p3: Vector3 = grid.piece_center(MarketGrid.piece_data(&"decor_pot_plant_a"), c, 0, 3)
	assert_eq(grid.uid_at_point(p3), uids[3], "picked by the quarter under the mouse")
	assert_eq(_ask(&"place_piece", {"id": "dirt_path", "x": c.x, "z": c.y, "turn": 0}).error, &"occupied", "no path under them")
	assert_true(_ask(&"store_piece", {"uid": uids[1]}).accepted, "one stored")
	assert_true(_ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0}).accepted,
		"its quarter is free again (chosen by the rules when none is asked)")
	game.free()


func test_a_big_piece_needs_the_whole_cell() -> void:
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	assert_true(_ask(&"place_piece", {"id": "decor_pot_plant_a", "x": c.x, "z": c.y, "turn": 0, "q": 2}).accepted, "a pot")
	var grid: MarketGrid = rules.market_grid()
	assert_eq(grid.check(MarketGrid.piece_data(&"sweets_stall"), c, 0), &"occupied", "a stall can't stand on the pot")
	assert_false(grid.walkable(c), "nobody walks through the pot")
	game.free()


func test_old_small_pieces_keep_their_whole_cell() -> void:
	var g := MarketGrid.new()
	g.add("old", MarketGrid.piece_data(&"decor_pot_plant_a"), Vector2i(5, 5), 0)
	assert_true(g.object_at.has(Vector2i(5, 5)), "no quarter saved: the whole cell, as before")
	assert_false(g.quarter_at.has(Vector2i(5, 5)), "and no quarters there")


func test_lanterns_by_a_path_leave_it_walkable() -> void:  # (D300: "path" as a surface)
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	assert_true(_ask(&"place_piece", {"id": "dirt_path", "x": c.x, "z": c.y, "turn": 0}).accepted, "a path tile")
	assert_true(_ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0, "q": 0}).accepted, "a lantern at its side")
	assert_true(_ask(&"place_piece", {"id": "decor_toro", "x": c.x, "z": c.y, "turn": 0, "q": 1}).accepted, "a toro at its other side")
	assert_true(rules.market_grid().walkable(c), "people still walk the path")
	assert_eq(_ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0, "q": 2}).error, &"blocks_path",
		"a third would block it")
	var d: Vector2i = _free_cell(rules.market_grid())
	var dp: BackendResult = _ask(&"place_piece", {"id": "dirt_path", "x": d.x, "z": d.y, "turn": 0})
	assert_true(dp.accepted, "another path tile: %s" % dp.error)
	assert_eq(_ask(&"place_piece", {"id": "decor_flowerbed_a", "x": d.x, "z": d.y, "turn": 0, "q": 0}).error, &"blocks_path",
		"a flowerbed never stands on a path (its data)")
	game.free()
