class_name BuildDemo
extends Playtest
## Step 2's showcase (run with -- --build-demo=<dir> --new-game): the market's empty map, the build mode (a ghost with
## its reason, the catalogue), then a small market built through the real rules (paths from the old gate, a plaza,
## a lakeside boardwalk, stalls facing the street, homes, decorations, a bridge if one fits, blueprints, a house with
## no road to show the red glow), the overlay, a closer look and the night preview. Screenshots and a log; then quits.

var market: MarketBase
var grid: MarketGrid
var builder: MarketBuilder
var _lonely: String = ""


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var game: GameState = places.game
	game.coins = 20000
	game.level = 8
	await _wait(1.0)
	market = places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	builder = places.play.builder
	grid = market.world.grid
	# 1. the empty map
	await _view(market, Vector3(-4, 0, -30), 1.0, 0)
	await _shot("b01_empty_map")
	await _view(market, Vector3(-26, 0, -26), 0.45, 0)
	await _shot("b02_empty_ground_old_gate")
	builder.toggle()
	builder._choose_category(10)  # (land: the plots and their prices)
	await _view(market, Vector3(-4, 0, -30), 1.0, 0)
	await _wait(0.5)
	await _shot("b03_overlay_land_plots")
	# 2. the ghost and its reason
	builder._choose_category(3)
	builder._select(MarketGrid.piece_data(&"sweets_stall"))
	await _view(market, Vector3(-26, 0, -26), 0.45, 0)
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	builder._mouse = cam.unproject_position(Vector3(-20, 0, -34))
	await _wait(0.4)
	await _shot("b04_ghost_needs_a_path")
	builder._cancel()
	# 3. a small market, built through the rules
	await _build_small_market(game)
	builder.toggle()  # (out of build mode: the market as players see it)
	await _view(market, Vector3(-20, 0, -26), 0.6, 0)
	await _wait(1.0)
	await _shot("b05_small_market")
	await _view(market, Vector3(-22, 0, -28), 0.32, 1)
	await _wait(0.6)
	await _shot("b06_small_market_closer")
	builder.toggle()
	builder._toggle_overlay(true)
	var focus := Vector3(-14, 0, -18)
	if not _lonely.is_empty() and market.world.nodes.has(_lonely):
		focus = (market.world.nodes[_lonely] as Node3D).position + Vector3(-6, 0, -4)
	await _view(market, focus, 0.55, 0)
	await _wait(0.6)
	await _shot("b07_overlay_paths_and_red_glow")
	builder._choose_category(3)
	builder._select(MarketGrid.piece_data(&"takoyaki_stall"))
	builder._mouse = Vector2(800, 520)
	await _wait(0.5)
	await _shot("b08_build_mode_catalogue")
	builder._cancel()
	builder._toggle_night()
	builder._toggle_overlay(false)
	await _view(market, Vector3(-20, 0, -26), 0.5, 0)
	await _wait(1.0)
	await _shot("b09_night_preview")
	builder._toggle_night()
	# copy a corner of the town (two houses and their lane) and paste it beside
	builder._toggle_overlay(false)
	builder._finish_copy(Vector2i(14, 40), Vector2i(21, 47))
	builder._start_paste()
	await _view(market, Vector3(-30, 0, -14), 0.55, 0)
	var pcam: Camera3D = market.get_viewport().get_camera_3d()
	builder._mouse = pcam.unproject_position(Vector3(-36, 0, -16))
	await _wait(0.6)
	await _shot("b10_paste_ghost")
	await builder._paste_here()
	builder._cancel()
	await _wait(1.0)
	await _shot("b11_pasted")
	_log("clipboard %d pieces" % builder.clipboard.size())
	builder.toggle()
	_log("pieces %d, buildings %d, walk points %d, connected %d" % [game.market_pieces.size(), market.layout.buildings.size(),
		market.layout.walk_points.size(), grid.connected().size()])
	get_tree().quit()


func _build_small_market(game: GameState) -> void:
	var paths: int = 0
	paths += await _path_line("dirt_path", Vector2i(22, 36), Vector2i(24, 36))       # the road on to the lake
	paths += await _path_line("stone_path", Vector2i(21, 26), Vector2i(21, 35))      # the high street, north
	paths += await _path_line("stone_path", Vector2i(21, 37), Vector2i(21, 48))      # and south
	paths += await _path_line("cobbles", Vector2i(15, 44), Vector2i(20, 44))         # a lane west
	paths += await _path_line("cobbles", Vector2i(22, 30), Vector2i(26, 30))         # a lane to the lakeside
	for y: int in range(38, 41):
		for x: int in range(22, 25):
			if await _place("plaza", Vector2i(x, y), 0):
				paths += 1
	var boards: int = 0
	for y: int in range(31, 42):  # (the lakeside: a boardwalk on the shore and the shallows)
		for x: int in range(24, 29):
			var k: String = grid.kind(Vector2i(x, y))
			if (k == "shore" or k == "shallow") and await _place("boardwalk", Vector2i(x, y), 0):
				boards += 1
	_log("paths %d, boardwalk %d" % [paths, boards])
	var built: Array[String] = []
	for entry: Array in [["vegetable_stall", Vector2i(18, 34)], ["sweets_stall", Vector2i(18, 31)], ["tea_stall", Vector2i(23, 33)],
			["yakitori_stall", Vector2i(18, 39)], ["takoyaki_stall", Vector2i(23, 42)], ["oden_stall", Vector2i(18, 28)],
			["townhouse", Vector2i(16, 41)], ["shop_house", Vector2i(18, 41)], ["garden_house", Vector2i(23, 46)],
			["corner_house", Vector2i(16, 46)], ["noodle_house", Vector2i(16, 24)], ["rest_pavilion", Vector2i(24, 26)],
			["inari_shrine", Vector2i(16, 49)]]:
		if await _place_near(String(entry[0]), entry[1], 7):
			built.append(String(entry[0]))
	_log("built: %s" % [built])
	var decor: int = 0
	for entry: Array in [["decor_lantern_post", Vector2i(20, 33)], ["decor_lantern_post", Vector2i(22, 37)], ["decor_toro", Vector2i(20, 38)],
			["decor_sakura", Vector2i(25, 44)], ["decor_willow", Vector2i(23, 29)], ["decor_bench_felt", Vector2i(25, 39)],
			["decor_bench_wood", Vector2i(22, 41)], ["decor_flowerbed_a", Vector2i(20, 36)], ["decor_pine", Vector2i(17, 37)],
			["decor_lantern_string_a", Vector2i(20, 42)], ["decor_nobori_banner_a", Vector2i(20, 30)], ["decor_well", Vector2i(23, 24)]]:
		if await _place_near(String(entry[0]), entry[1], 5):
			decor += 1
	_log("decorations %d" % decor)
	var bridge: bool = false
	for y: int in range(26, 50):  # (a bridge across any water in the starting land)
		for x: int in range(12, 30):
			for t: int in [0, 1]:
				if not bridge and (places.game.rules as MarketRules).market_grid().check(MarketGrid.piece_data(&"stone_bridge"), Vector2i(x, y), t) == &"":
					bridge = await _place("stone_bridge", Vector2i(x, y), t)
	_log("bridge: %s" % bridge)
	var plans: int = 0  # (blueprints: planned, not paid)
	for entry: Array in [["dango_cafe", Vector2i(24, 47)], ["fishmonger", Vector2i(16, 30)]]:
		if await _place_near(String(entry[0]), entry[1], 8, true):
			plans += 1
	_log("blueprints %d" % plans)
	var island: Vector2i = Vector2i(30, 48)  # (a house with its own bit of path, not joined to the road: the red glow)
	for x: int in range(28, 32):
		await _place("dirt_path", Vector2i(x, 48), 0)
	var lonely: bool = await _place_near("townhouse", Vector2i(29, 45), 3)
	if lonely:
		_lonely = String(game.market_pieces.back().uid)
	_log("an unconnected house: %s" % lonely)
	market.world.sync()
