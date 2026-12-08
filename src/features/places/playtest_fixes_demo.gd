class_name PlaytestFixesDemo
extends Playtest
## The owner's playtest notes of 8 Dec (run with -- --playtest-fixes-demo=<dir> --new-game; D95): a new game's start
## (more coins, a bigger storehouse), a goal's guide, the ready markers at the farthest zoom, a building placed away
## from the paths (its dirt path laid by itself). Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	await _wait(0.4)
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	_log("start: coins %d, storehouse room %d, seeds %s" % [game.coins, game.storehouse_room(), str(game.seeds)])
	await _shot("p01_new_game_start")
	# 1. a goal's guide
	play.open_goal_guide(0)
	await _wait(0.6)
	await _shot("p02_goal_guide")
	if play._window != null and is_instance_valid(play._window):
		play._window.show_tab(mini(1, play._window.tabs.size() - 1))
		await _wait(0.3)
		await _shot("p03_goal_guide_second")
	play.close_window()
	# 2. ready markers at the farthest zoom
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	var planted: int = 0
	for i: int in farm.layout.pieces.size():
		if planted >= 8:
			break
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, play.field_ordinal(farm, i)):
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"plant", {"field": GamePlay.field_key(i), "crop": "daikon",
				"paddy": false, "ordinal": play.field_ordinal(farm, i)}))
			planted += 1 if r.accepted else 0
	_log("planted %d" % planted)
	clock.advance(3600)
	await _view(farm, Vector3(-22, 0, -4), 1.0, 0)
	await _wait(1.0)
	await _shot("p04_ready_markers_zoomed_out")
	# 3. a building placed away from the paths
	places.switch_to(&"market")
	await places.curtain.finished
	await _view(market, Vector3(-20, 0, -28), 0.5, 0)
	var rules: MarketRules = game.rules as MarketRules
	var grid: MarketGrid = rules.market_grid()
	var d: BuildPieceData = MarketGrid.piece_data(&"sweets_stall")
	var spot := Vector2i(-1, -1)
	for c: Vector2i in grid.connected():
		for at: Vector2i in [c + Vector2i(0, -5), c + Vector2i(4, -2), c + Vector2i(-5, 1), c + Vector2i(0, 3)]:
			if spot.x < 0 and grid.check(d, at, 0) == &"no_path" and grid.route_to_road(d, at, 0).size() >= 2:
				spot = at
	_log("a spot off the paths: %s" % spot)
	var centre: Vector3 = grid.piece_center(d, spot, 0)
	await _view(market, centre, 0.35, 0)
	await _wait(0.5)
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	play.builder.toggle()
	await _wait(0.4)
	play.builder.close_catalogue()
	play.builder._select(d)
	play.builder._mouse = cam.unproject_position(centre)
	await _wait(0.5)
	await _shot("p05_place_anywhere_path_shown")
	var pieces: int = game.market_pieces.size()
	await play.builder._try_place(true)
	await _wait(0.6)
	_log("placed: %d new pieces (the stall and its path)" % (game.market_pieces.size() - pieces))
	for p: Variant in game.market_pieces.slice(pieces):
		_log("  %s at (%d, %d)" % [p.id, int(p.x), int(p.z)])
	play.builder._cancel()
	await _wait(0.3)
	await _shot("p06_placed_with_its_path")
	play.builder.toggle()  # (out of build mode: the path as players see it)
	var last: Dictionary = game.market_pieces.back()
	var c2: Vector2 = grid.center(Vector2i(int(last.x), int(last.z)))
	await _view(market, Vector3(c2.x, 0, c2.y), 0.12, 0)
	await _wait(0.5)
	await _shot("p06b_its_path_close")
	await _wait(0.4)
	play.open_storehouse()
	await _wait(0.5)
	await _shot("p07_storehouse_room")
	get_tree().quit()
