class_name OrchardDemo
extends Playtest
## Phase 4b's showcase (run with -- --orchard-demo=<dir> --new-game): the store's Trees tab, saplings planted on the
## orchard terrace, the trees grown and bearing, fruit picked, a gathering spot gathered and growing back, the
## storehouse's room and its upgrade. Everything through the real requests; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 2000
	game.level = 5
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	play.open_farm_store(1)
	await _wait(0.6)
	await _shot("r01_store_trees_tab")
	play.close_window()
	var plots: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.ORCHARD:
			plots.append(i)
	var kinds: Array[String] = ["ume", "persimmon", "mikan", "persimmon", "ume", "mikan"]
	for k: int in plots.size():
		await play.ask(&"buy_sapling", {"tree": kinds[k]})
		await play._plant_tree(farm, plots[k], kinds[k])
	await _view(farm, Vector3(-30.5, 0, -21.5), 0.36, 0)
	await _wait(0.8)
	await _shot("r02_saplings_planted")
	clock.advance(250)
	await _wait(0.8)
	await _shot("r03_growing")
	clock.advance(300)
	await _wait(0.8)
	await _shot("r04_bearing_fruit")
	var cam: Camera3D = farm.get_viewport().get_camera_3d()
	play.hold("sickle")
	for i: int in plots:
		var at: Vector2 = cam.unproject_position(farm.piece_nodes[i].global_position + Vector3(0, 1.5, 0))
		play._mouse = at
		Input.warp_mouse(at)
		await play.use_held(farm, i) if play.fits_held(farm, i) else null
		await _wait(0.2)
	play.empty_hands()
	await _wait(0.6)
	await _shot("r05_fruit_picked")
	_log("storehouse after picking: %s" % game.storehouse)
	# gathering
	var spots: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.GATHER:
			spots.append(i)
	await _view(farm, farm.piece_nodes[spots[0]].position + Vector3(2, 0, 2), 0.3, 0)
	await _wait(0.6)
	await _shot("r06_gathering_spot")
	for i: int in spots:
		await play._gather(farm, i)
	await _wait(0.8)
	await _shot("r07_gathered_grows_back")
	_log("materials: wood %d bamboo %d stone %d" % [game.count(&"wood"), game.count(&"bamboo"), game.count(&"stone")])
	clock.advance(MarketRules.GATHER_SECONDS)
	for i: int in spots:
		await play._gather(farm, i)
	play.open_storehouse()
	await _wait(0.4)
	(play._window as CatalogWindow).show_tab(3)
	await _wait(0.5)
	await _shot("r08_storehouse_make_it_bigger")
	await play._upgrade_storehouse()
	_log("storehouse level %d, room %d, used %d" % [game.storehouse_level, GameState.storehouse_capacity(game.storehouse_level), game.storehouse_used()])
	UtcClock.set_shared(null)
	get_tree().quit()
