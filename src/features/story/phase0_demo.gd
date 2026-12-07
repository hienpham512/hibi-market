class_name Phase0Demo
extends Playtest
## Phase 0's showcase (run with -- --phase0-demo=<dir> --new-game): the naming screen, the tutorial choice, then every
## tutorial step done through the real game (build the vegetable stall, Fumi's order, the farm, daikon, mochi, deliver,
## Hana's order and the level card, the end), the name on the market gate and the farm sign. Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	await _wait(1.0)
	# the old town a new market starts with (movable: the owner, 7 Dec)
	await _view(market, Vector3(-12, 0, -34), 1.0, 0)
	await _wait(1.0)
	await _shot("p00a_new_market_overview")
	await _view(market, Vector3(-20, 0, -28), 0.55, 0)
	await _wait(0.6)
	await _shot("p00b_new_market_closer")
	_log("the old town: %d pieces" % game.market_pieces.size())
	# naming
	places.hud.visible = false
	var screen := NameScreen.new()
	places.add_child(screen)
	await _wait(0.4)
	screen._edit.text = "Hibi"
	screen._refresh()
	await _wait(0.3)
	await _shot("p01_name_your_market")
	screen._confirm()
	await _wait(0.3)
	await _shot("p02_tutorial_choice")
	screen._finish(true)
	game.town_name = "Hibi"
	game.tutorial_step = 0
	places._show_names()
	places.hud.visible = true
	places.start_tutorial()
	var tut: Tutorial = places.tutorial
	await _view(market, Vector3(-26, 0, -27), 0.45, 0)
	await _wait(0.6)
	await _shot("p03_step1_build_the_stall")
	play.builder.toggle()
	await _wait(0.5)
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	play.builder._mouse = cam.unproject_position(Vector3(-25, 0, -30))
	await _wait(0.4)
	await _shot("p04_step1_the_stall_ready_to_place")
	var placed: String = await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	market.world.sync()
	play.builder.toggle()
	_log("stall placed: %s" % placed)
	await _wait(1.5)
	await _shot("p05_step2_fumi_arrives")
	var fumi := market.present_ids.get(&"c04_fumi") as Node3D
	if fumi != null:
		play.open_offer(market, "c04_fumi")
		await _wait(0.5)
		await _shot("p05b_step2_fumis_order")
	await play._take("c04_fumi")
	await _wait(1.0)
	await _shot("p06_step3_go_to_the_farm")
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	await _view(farm, Vector3(-22, 0, -4), 0.45, 0)
	await _wait(0.8)
	await _shot("p07_step4_plant_daikon")
	var fields: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD:
			fields.append(i)
	for i: int in fields.slice(0, 2):
		await play.ask(&"plant", {"field": GamePlay.field_key(i), "crop": "daikon", "paddy": false, "ordinal": play.field_ordinal(farm, i)})
	clock.advance(6)
	await _wait(0.6)
	for i: int in fields.slice(0, 2):
		await play.ask(&"harvest", {"field": GamePlay.field_key(i)})
	await _wait(1.0)
	var kitchen: BuildingSlot = farm.layout.building(&"sweets_kitchen")
	await _view(farm, kitchen.position + Vector3(0, 0, 2), 0.4, 0)
	await _wait(0.4)
	await _shot("p08_step5_make_mochi")
	var made: BackendResult = await play.ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": kitchen.level})
	clock.advance(6)
	var got: BackendResult = await play.ask(&"collect", {"workshop": "sweets_kitchen"})
	_log("craft %s %s, collect %s %s, storehouse %s, step %d" % [made.accepted, made.error, got.accepted, got.error, game.storehouse, places.tutorial.step if places.tutorial != null else -9])
	await _wait(1.0)
	await _shot("p09_step6_back_to_the_market")
	places.switch_to(&"market")
	await places.curtain.finished
	await _view(market, Vector3(-26, 0, -27), 0.45, 0)
	await _wait(1.2)
	await _deliver_for(game, play, "c04_fumi")
	await _wait(2.5)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			for i: int in 6:
				(scene as StoryScene)._text.visible_characters = -1
				(scene as StoryScene)._next()
	await _wait(1.0)
	await _shot("p10_step7_hanas_order")
	await play._take("c01_hana")
	await _wait(0.5)
	await _deliver_for(game, play, "c01_hana")
	await _wait(2.0)
	await _shot("p11_level_up_and_gift")
	for card: Node in play.get_children():
		if card is LevelUpCard:
			(card as LevelUpCard)._close()
	await _wait(1.0)
	await _shot("p12_step8_the_end")
	# the names on the signs
	var gate: Node3D = null
	for uid: String in market.world.grid.pieces:
		if (market.world.grid.pieces[uid].data as BuildPieceData).id == &"ruin_gate":
			gate = market.world.nodes.get(uid) as Node3D
	if gate != null:
		await _view(market, gate.position, 0.25, 0)
		await _wait(0.5)
		await _shot("p13_name_on_the_market_gate")
	places.switch_to(&"farm")
	await places.curtain.finished
	await _view(farm, Vector3(30, 0, 21), 0.25, 0)
	await _wait(0.5)
	await _shot("p14_name_on_the_farm_sign")
	_log("tutorial step %d, name %s, level %d, hearts %s" % [game.tutorial_step, game.town_name, game.level, game.hearts])
	UtcClock.set_shared(null)
	get_tree().quit()


func _deliver_for(game: GameState, play: GamePlay, who: String) -> void:
	for o: Variant in game.taken:
		if String((o as Dictionary).who) == who:
			await play._deliver(String((o as Dictionary).id))
			return
	_log("no taken order for %s (offers %s)" % [who, game.offers.keys()])
