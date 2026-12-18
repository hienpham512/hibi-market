extends "res://tests/test_case.gd"
## D297 (the owner: "the footprint is too large: the player can place very few things on the ground"): small
## decorations take a quarter of a market cell, four to a cell; bigger things still need the whole cell.

var game: GameState
var backend: LocalBackend
var rules: MarketRules


func _setup() -> void:
	MarketGrid.free_placement = false  # (D570: these test the strict rules, still there when free placement is off)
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


func test_old_small_pieces_stay_where_they_were() -> void:  # (polish-02 #1: a half-cell now, still in the cell's middle)
	var g := MarketGrid.new()
	var pot: BuildPieceData = MarketGrid.piece_data(&"decor_pot_plant_a")
	g.add("old", pot, Vector2i(5, 5), 0)
	var c: Vector2 = g.center(Vector2i(5, 5))
	assert_eq(g.piece_center(pot, Vector2i(5, 5), 0, -1), Vector3(c.x, 0, c.y), "no quarter saved: the cell's middle, as before")
	assert_true(g.half_cells.has(Vector2i(5, 5)), "it stands in that cell")


## Polish-02 #1 (the owner: "every footprint hugs the visible base of its model; two items side by side with no gap").
func _open_grid() -> MarketGrid:
	var g := MarketGrid.new()
	g.owned = MarketGrid.PLOTS.keys()
	return g


func test_footprints_hug_the_model() -> void:
	var shop: BuildPieceData = MarketGrid.piece_data(&"umbrella_shop")
	assert_true(shop.half(), "a store stands on half-cells")
	var hs: Vector2i = shop.hsize(0)
	assert_true(hs.x <= 3 and hs.y <= 2, "about its model's base (%s m), not 6 × 6 m" % hs)
	assert_true(float(hs.x) >= shop.base.x - 0.2 and float(hs.y) >= shop.base.y - 0.2, "but never smaller than it")
	assert_eq(MarketGrid.piece_data(&"decor_pot_plant_a").hsize(0), Vector2i.ONE, "a pot: one half-cell")
	assert_false(MarketGrid.piece_data(&"dirt_path").half(), "paths keep their 2 m cells")


func test_side_by_side_with_no_gap() -> void:
	var g := _open_grid()
	var path: BuildPieceData = MarketGrid.piece_data(&"dirt_path")
	for x: int in range(20, 30):
		g.add("path%d" % x, path, Vector2i(x, 32), 0)
	var shop: BuildPieceData = MarketGrid.piece_data(&"umbrella_shop")
	var hs: Vector2i = shop.hsize(0)
	var first: Vector2i = Vector2i(40, 64 - hs.y)  # (its front on the path row at cell y 32)
	var a: Array = MarketGrid.at_q(first)
	assert_eq(g.check(shop, a[0], 0, "", a[1]), &"", "the first shop, its front on the path")
	g.add("shopA", shop, a[0], 0, false, "", "", a[1])
	var b: Array = MarketGrid.at_q(first + Vector2i(hs.x, 0))
	assert_eq(g.check(shop, b[0], 0, "", b[1]), &"", "the next one right beside it: no gap")
	g.add("shopB", shop, b[0], 0, false, "", "", b[1])
	var c: Array = MarketGrid.at_q(first + Vector2i(hs.x - 1, 0))
	assert_eq(g.check(shop, c[0], 0, "", c[1]), &"occupied", "but not overlapping")
	var pa: Vector3 = g.piece_center(shop, a[0], 0, a[1])
	var pb: Vector3 = g.piece_center(shop, b[0], 0, b[1])
	assert_true(absf(pb.x - pa.x - float(hs.x) * MarketGrid.HALF) < 0.01, "their middles one footprint apart")


func test_a_front_meets_a_whole_path_cell() -> void:
	var g := _open_grid()
	var shop: BuildPieceData = MarketGrid.piece_data(&"umbrella_shop")
	for q: int in 4:
		var hc: Vector2i = g.anchor(shop, Vector2i(20, 20), 0, q)
		assert_eq(posmod(hc.y + shop.hsize(0).y, 2), 0, "front edge on a cell line (q %d)" % q)
		for c: Vector2i in g.front_of(shop, Vector2i(20, 20), 0, q):
			assert_false(g.cells_of(shop, Vector2i(20, 20), 0, q).has(c), "the front cells are outside it")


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


func test_repainting_a_tile() -> void:  # (polish-02 #3)
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	assert_true(_ask(&"place_piece", {"id": "dirt_path", "x": c.x, "z": c.y, "turn": 0}).accepted, "an earth path")
	var earth_before: int = int(game.build_inventory.get("dirt_path", 0))
	var r: BackendResult = _ask(&"place_piece", {"id": "stone_path", "x": c.x, "z": c.y, "turn": 0})
	assert_true(r.accepted and r.data.has("replaced"), "painted over with stone")
	var grid: MarketGrid = rules.market_grid()
	assert_eq(String((grid.pieces[grid.ground_at[c]].data as BuildPieceData).id), "stone_path", "stone there now")
	assert_eq(int(game.build_inventory.get("dirt_path", 0)), earth_before + 1, "the earth tile back in storage")
	assert_eq(_ask(&"place_piece", {"id": "stone_path", "x": c.x, "z": c.y, "turn": 0}).error, &"occupied", "the same kind: nothing to repaint")
	game.free()


## D1068 (the owner: "path tiles can be put anywhere, even where there are objects already"): a path tile never goes on
## a cell that a stall, a tree or a big decoration stands on.
func test_no_path_under_things() -> void:
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	var stall: BackendResult = _ask(&"place_piece", {"id": "vegetable_stall", "x": c.x, "z": c.y, "turn": 0, "q": 0, "confirmed": true})
	assert_true(stall.accepted, "a stall: %s" % stall.error)
	var grid: MarketGrid = rules.market_grid()
	var under: Array[Vector2i] = []
	for h: Variant in grid.half_at:
		if String(grid.half_at[h]) == String(stall.data.get("uid", "")):
			under.append(Vector2i(floori(float((h as Vector2i).x) / 2.0), floori(float((h as Vector2i).y) / 2.0)))
	assert_true(not under.is_empty(), "the stall's cells known")
	var p: BackendResult = _ask(&"place_piece", {"id": "stone_path", "x": under[0].x, "z": under[0].y, "turn": 0})
	assert_true(not p.accepted, "no path tile on the stall's cell (got %s)" % ("placed" if p.accepted else p.error))
	game.free()


## D1074 (the owner chose: "only lanterns and banners may stand on a path"): a bench neither goes on a path tile nor lets
## one be painted under it; a lantern still may stand at a path's edge (D300).
func test_only_lanterns_and_banners_on_a_path() -> void:
	_setup()
	var c: Vector2i = _free_cell(rules.market_grid())
	assert_true(_ask(&"place_piece", {"id": "dirt_path", "x": c.x, "z": c.y, "turn": 0}).accepted, "a path tile")
	assert_true(not _ask(&"place_piece", {"id": "decor_bench_wood", "x": c.x, "z": c.y, "turn": 0, "q": 0}).accepted, "no bench on it")
	assert_true(_ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0, "q": 0}).accepted, "a lantern at its edge")
	var d: Vector2i = _free_cell(rules.market_grid())
	assert_true(_ask(&"place_piece", {"id": "decor_bench_wood", "x": d.x, "z": d.y, "turn": 0, "q": 0}).accepted, "a bench on grass")
	assert_true(not _ask(&"place_piece", {"id": "stone_path", "x": d.x, "z": d.y, "turn": 0}).accepted, "no path tile under it")
	game.free()
