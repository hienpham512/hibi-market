extends "res://tests/test_case.gd"
## Polish-03 #25: the market three times the land, every new plot to rent or buy, on flat ground inside the grid, the
## grid reaching past cell (0, 0) so older saves keep their cells.


func test_three_times_the_land() -> void:
	var old_ids: Array[String] = ["west_town", "east_town", "lakeside_north", "far_bank", "east_hill", "temple_hill", "port"]
	var old_area: float = 0.0
	var all_area: float = 0.0
	for id: String in MarketGrid.PLOTS:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		all_area += r.get_area()
		if id in old_ids:
			old_area += r.get_area()
	assert_true(all_area >= 3.0 * old_area, "×3 the land (%.0f m², was %.0f)" % [all_area, old_area])
	for a: String in MarketGrid.PLOTS:  # (the new ones overlap nothing; the far bank and the port always shared 4 m)
		for b: String in MarketGrid.PLOTS:
			if a < b and not (a in old_ids and b in old_ids):
				assert_false((MarketGrid.PLOTS[a][0] as Rect2).grow(-0.1).intersects(MarketGrid.PLOTS[b][0]), "%s and %s apart" % [a, b])


func test_new_plots_inside_the_grid_flat_and_for_rent() -> void:
	var grid := MarketGrid.new(load("res://data/terrain/market_world.tres") as WorldTerrain)
	for id: String in MarketGrid.PLOTS:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		for corner: Vector2 in [r.position, r.end - Vector2(0.1, 0.1)]:
			assert_true(grid.inside(grid.cell_of(Vector3(corner.x, 0, corner.y))), "%s inside the grid" % id)
		if id != "west_town":
			assert_true(LandRent.daily(id) > 0, "%s has a day's rent" % id)
			assert_true(LandSigns.NAMES.has(id), "%s has its name" % id)
		var land: int = 0
		var cells: int = 0
		for y: float in range(int(r.position.y) + 1, int(r.end.y), 2):
			for x: float in range(int(r.position.x) + 1, int(r.end.x), 2):
				cells += 1
				land += 1 if grid.kind(grid.cell_of(Vector3(x, 0, y))) in ["land", "shore"] else 0
		if id in ["west_fields", "west_wood", "north_ridge", "northeast_terraces", "east_terraces"]:
			assert_true(land > cells * 0.6, "%s is mostly land to build on (%d of %d)" % [id, land, cells])


func test_old_cells_keep_their_place() -> void:
	assert_eq(MarketGrid.ORIGIN, Vector2(-64.0, -100.0), "cell (0, 0) where it was")
	var grid := MarketGrid.new(null)
	assert_true(grid.inside(Vector2i(0, 0)) and grid.inside(Vector2i(69, 71)), "the old grid's cells")
	assert_true(grid.inside(MarketGrid.MIN) and not grid.inside(MarketGrid.MIN - Vector2i(1, 0)), "from MIN")
	assert_eq(MarketGrid.all_cells().size(), MarketGrid.SIZE.x * MarketGrid.SIZE.y, "every cell")
