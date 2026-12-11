class_name AttractionDemo
extends Playtest
## Phase 6's showcase (run with -- --attraction-demo=<dir> --new-game): a decoration in hand shows who it draws, the
## fox shrine set built, the sets window, the districts' stars on the overlay. Then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 20000
	game.level = 8
	game.met["y01_kitsune_lady"] = 1
	game.met["c13_akane"] = 1
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	var b: MarketBuilder = play.builder
	b.toggle()
	b._choose_category(10)
	b._select(MarketGrid.piece_data(&"decor_stone_lantern_small_a"))
	await _view(market, Vector3(-22, 0, -24), 0.4, 0)
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	b._mouse = cam.unproject_position(Vector3(-20, 0, -22))
	await _wait(0.6)
	await _shot("a01_a_lantern_draws_these_customers")
	b._cancel()
	b.toggle()
	for entry: Array in [["inari_shrine", Vector2i(26, 30)], ["decor_stone_lantern_small_a", Vector2i(25, 34)],
			["decor_stone_lantern_small_a", Vector2i(28, 34)], ["decor_gate_small_a", Vector2i(26, 35)]]:
		await _place_near(String(entry[0]), entry[1], 8)
	market.world.sync()
	await _view(market, Vector3(-10, 0, -38), 0.35, 0)
	await _wait(0.8)
	await _shot("a02_fox_shrine_set_built")
	play.open_sets()
	await _wait(0.6)
	await _shot("a03_decoration_sets")
	play.close_window()
	b.toggle()
	b.close_catalogue()
	b._toggle_overlay(true)
	await _view(market, Vector3(-4, 0, -30), 1.0, 0)
	await _wait(0.8)
	await _shot("a04_district_stars")
	_log("sets done: %s, atmosphere %d, tags %s" % [Attraction.completed_sets(game).map(func(s: DecorSetData) -> String: return String(s.id)),
		market.atmosphere(), Attraction.tag_counts(game)])
	get_tree().quit()
