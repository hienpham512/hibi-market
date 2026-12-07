class_name UiFixesDemo
extends Playtest
## The owner's three fixes of 8 Dec (run with -- --ui-fixes-demo=<dir> --new-game): build mode's new layout (a slim
## bar, the catalogue window, the chip while placing, More tools); farming by hovering with a seed and the sickle in
## hand; a level up that waits for the upgrade's light to finish. Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 3000
	game.level = 4
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	await _view(market, Vector3(-20, 0, -28), 0.5, 0)
	# 1. build mode
	play.builder.toggle()
	await _wait(0.6)
	await _shot("f01_build_catalogue_window")
	play.builder._choose_category(3)
	await _wait(0.3)
	await _shot("f02_build_catalogue_stalls")
	play.builder._select(MarketGrid.piece_data(&"tea_stall"))
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	play.builder._mouse = cam.unproject_position(Vector3(-24, 0, -30))
	await _wait(0.5)
	await _shot("f03_build_placing_chip_and_slim_bar")
	play.builder._cancel()
	play.builder._toggle_more()
	await _wait(0.3)
	await _shot("f04_build_more_tools")
	play.builder._toggle_more()
	play.builder.toggle()
	# 2. farming by hovering
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	await _view(farm, Vector3(-22, 0, -4), 0.42, 0)
	await _wait(0.6)
	var fields: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, play.field_ordinal(farm, i)):
			fields.append(i)
	var fcam: Camera3D = farm.get_viewport().get_camera_3d()
	var clear: Array[int] = []
	for i: int in fields:
		var sx: float = fcam.unproject_position(farm.piece_nodes[i].global_position).x
		var w: float = farm.get_viewport().get_visible_rect().size.x
		if sx > w * 0.36 and sx < w * 0.88:  # (clear of the goals card)
			clear.append(i)
	_log("fields %d, clear of the card %d" % [fields.size(), clear.size()])
	fields = clear
	play.hold("daikon")
	var planted: int = 0
	for i: int in fields.slice(0, 6):
		var at: Vector2 = fcam.unproject_position(farm.piece_nodes[i].global_position)
		Input.warp_mouse(at)
		play._mouse = at
		play._hover_farm()
		await _wait(0.25)
		planted += 1 if game.fields.has(GamePlay.field_key(i)) else 0
	await _wait(0.4)
	await _shot("f05_seed_in_hand_hover_planting")
	_log("hover planted %d of 6, held %s" % [planted, play.held])
	clock.advance(400)
	await _wait(0.6)
	play.hold("sickle")
	var cut: int = 0
	for i: int in fields.slice(0, 6):
		var at: Vector2 = fcam.unproject_position(farm.piece_nodes[i].global_position)
		Input.warp_mouse(at)
		play._mouse = at
		play._hover_farm()
		await _wait(0.25)
		cut += 0 if game.fields.has(GamePlay.field_key(i)) else 1
	await _wait(0.3)
	await _shot("f06_sickle_in_hand_hover_harvest")
	_log("hover harvested %d of 6, storehouse %s" % [cut, game.storehouse])
	play.empty_hands()
	# 3. the level-up card waits for the upgrade's light
	var kitchen: BuildingSlot = farm.layout.building(&"sweets_kitchen")
	await _view(farm, kitchen.position + Vector3(0, 0, 2), 0.35, 0)
	game.xp = GameState.xp_for(game.level) - 5
	play.open_workshop(farm, kitchen)
	await _wait(0.4)
	await play._upgrade(farm, kitchen)
	await _wait(1.0)
	await _shot("f07_upgrade_light_plays_first")
	await _wait(2.6)
	await _shot("f08_then_the_level_card")
	_log("level %d" % game.level)
	UtcClock.set_shared(null)
	get_tree().quit()
