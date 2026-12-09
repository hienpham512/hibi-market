class_name SoftStreetDemo
extends OpenFrontDemo
## The soft style's test street (D115): run with -- --soft-street-demo=<dir> --new-game [--toon-world]. A stone street
## inland with open-front shops on both sides facing it (levels 3 and 4), trees, bamboo, shrubs and flowers behind
## each row, lanterns along it; the market open with customers. Pictures by day and at night, wide and close.
## --toon-world takes the same pictures in the old toon look (before/after). Then quits.

const ROW_A: Array[String] = ["vegetable_stall", "sweets_stall", "tea_stall", "vegetable_stall"]
const ROW_B: Array[String] = ["tea_stall", "sweets_stall", "vegetable_stall"]
const GREEN: Array[String] = ["decor_bamboo", "decor_tree_maple_a", "decor_azalea_bush_a", "decor_bamboo", "decor_pine",
	"decor_hydrangea_bush_a", "decor_tree_small_round_a", "decor_bamboo", "decor_flowerbed_a", "decor_tree_plum_a"]


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	CameraHint.allowed = false
	look_angle = 62.0  # (down the street: the fronts of both rows)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 90000
	game.level = 12
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	for item: String in ["daikon", "cabbage", "sweet_potato", "kabocha", "mochi", "dango", "green_tea", "matcha"]:
		if game.items.has(StringName(item)):
			game.add_item(StringName(item), 120)
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	var at: Vector2i = _find_street(market)
	if at.x < 0:
		_log("no room for the street")
		get_tree().quit()
		return
	_log("street at %s" % at)
	var slots: Array[BuildingSlot] = []
	await _path_line("stone_path", Vector2i(at.x - 1, at.y + 2), Vector2i(at.x + ROW_A.size() * 2, at.y + 2))
	for n: int in ROW_A.size():
		slots.append_array(await _build(market, ROW_A[n], Vector2i(at.x + n * 2, at.y), 0))
	for n: int in ROW_B.size():
		slots.append_array(await _build(market, ROW_B[n], Vector2i(at.x + 1 + n * 2, at.y + 3), 2))
	for x: int in range(at.x - 1, at.x + ROW_A.size() * 2 + 1):  # (green behind both rows)
		await _place(GREEN[(x * 3) % GREEN.size()], Vector2i(x, at.y - 1), 0)
		await _place(GREEN[(x * 7 + 4) % GREEN.size()], Vector2i(x, at.y + 5), 0)
	for x: int in [at.x - 1, at.x + ROW_A.size() * 2]:
		await _place("decor_lantern_post", Vector2i(x, at.y + 3), 0)
		await _place("decor_stone_lantern_tall_a", Vector2i(x, at.y + 1), 0)
	market.world.sync()
	await _wait(1.0)
	_first = String(slots[0].id) if not slots.is_empty() else ""
	for i: int in slots.size():
		market.set_building_level(slots[i].id, 4 if i % 2 == 0 else 3)
	await _wait(1.0)
	for s: BuildingSlot in slots:
		await play._restock_all(s)
	await play.open_market()
	play.hud.visible = false
	var mid: Vector3 = (market.world.grid.piece_center(MarketGrid.piece_data(&"stone_path"), Vector2i(at.x + ROW_A.size(), at.y + 2), 0))
	mid.y = (market.building_nodes[slots[0].id] as Node3D).global_position.y if not slots.is_empty() else 0.0
	var face: int = _corner_facing(Vector3.BACK)
	var tag: String = "before" if not ToonMaterials.soft_world else "after"
	clock.advance(6 * 60)
	await _wait(10.0)
	await _look(market, mid, 0.35, face)
	await _wait(1.5)
	await _shot("t1_street_day_%s" % tag)
	await _look(market, mid + Vector3(-3, 0.5, 0), 0.16, face)
	await _wait(1.0)
	await _shot("t2_street_day_close_%s" % tag)
	await _look(market, mid + Vector3(6, 0, -9), 0.3, face)  # (the river beside the street)
	await _wait(1.2)
	await _shot("t5_water_day_%s" % tag)
	if OS.get_cmdline_user_args().has("--temple"):  # (D147: the temple on its hill)
		var tc: Vector3 = market.world.grid.piece_center(MarketGrid.piece_data(&"ruin_temple"), Vector2i(36, 2), 0)
		await _look(market, tc, 0.32, face)
		await _wait(1.5)
		await _shot("t8_temple_day")
		clock.advance(11 * 60)
		await _wait(5.0)
		await _look(market, tc, 0.32, face)
		await _wait(1.5)
		await _shot("t9_temple_night")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--water-only"):  # (a quick look at the river by day)
		get_tree().quit()
		return
	clock.advance(11 * 60)
	await _wait(6.0)
	await _look(market, mid + Vector3(6, 0, -9), 0.3, face)
	await _wait(1.5)
	await _shot("t6_water_night_%s" % tag)
	await _look(market, mid, 0.35, face)
	await _wait(2.0)
	await _shot("t3_street_night_%s" % tag)
	await _look(market, mid, 0.95, face)  # (D125: lit when zoomed out too)
	await _wait(1.5)
	await _shot("t7_night_wide_%s" % tag)
	await _fps("the test street at night (%s)" % tag)
	await _look(market, mid + Vector3(-3, 0.5, 0), 0.16, face)
	await _wait(1.5)
	await _shot("t4_street_night_close_%s" % tag)
	UtcClock.set_shared(null)
	get_tree().quit()


func _build(market: MarketBase, id: String, cell: Vector2i, turn: int) -> Array[BuildingSlot]:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"place_piece", {"id": id, "x": cell.x, "z": cell.y, "turn": turn}))
	if not r.accepted:
		_log("refused %s at %s: %s" % [id, cell, r.error])
		return []
	market.world.sync()
	var s: BuildingSlot = market.layout.building(StringName(String(r.data.uid)))
	return [s] if s != null else []


## A flat stretch of plain land (no shore within two cells) for the two rows, the street and the green behind them,
## nearest the town's middle.
func _find_street(market: MarketBase) -> Vector2i:
	var grid: MarketGrid = market.world.grid
	for id: String in MarketGrid.PLOTS:
		if not places.game.land_plots.has(id):
			places.game.land_plots.append(id)
	grid.owned = places.game.land_plots.duplicate()
	var w: int = ROW_A.size() * 2
	var spots: Array[Vector2i] = []
	for cy: int in range(14, 60):
		for cx: int in range(2, 50):
			spots.append(Vector2i(cx, cy))
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(Vector2i(20, 30)) < b.distance_squared_to(Vector2i(20, 30)))
	var stall: BuildPieceData = MarketGrid.piece_data(&"vegetable_stall")
	var tree: BuildPieceData = MarketGrid.piece_data(&"decor_pine")
	for s: Vector2i in spots:
		var ok: bool = true
		for y: int in range(s.y - 2, s.y + 7):
			for x: int in range(s.x - 2, s.x + w + 2):
				var k: String = grid.kind(Vector2i(x, y))
				if k != "land":
					ok = false
		if not ok:
			continue
		if not ok:
			continue
		var green_ok: int = 0
		for x: int in range(s.x - 1, s.x + w + 1):
			for y: int in [s.y - 1, s.y + 5]:
				green_ok += 1 if grid.check(tree, Vector2i(x, y), 0) == &"" else 0
			ok = ok and grid.check(MarketGrid.piece_data(&"stone_path"), Vector2i(x, s.y + 2), 0) == &""
		for n: int in ROW_A.size():
			var why: StringName = grid.check(stall, Vector2i(s.x + n * 2, s.y), 0)
			ok = ok and (why == &"" or why == &"no_path")
		for n: int in ROW_B.size():
			var why: StringName = grid.check(stall, Vector2i(s.x + 1 + n * 2, s.y + 3), 2)
			ok = ok and (why == &"" or why == &"no_path")
		if ok and green_ok >= (w + 2) * 2 - 4:  # (most of the green fits; a tree or two may be missing)
			return s
	return Vector2i(-1, -1)
