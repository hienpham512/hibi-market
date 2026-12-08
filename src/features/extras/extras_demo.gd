class_name ExtrasDemo
extends Playtest
## Phase 8's showcase (run with -- --extras-demo=<dir> --new-game): a fair day with today's special and a blessing on
## the HUD, achievements earned, their window, and the title on the market gate.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 12000
	game.level = 10
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(12.0)
	game.today = DayRecord.fresh(6)
	play._start_day()
	game.blessing_until = game.now() + 600
	game.lifetime["harvest"] = 120
	game.lifetime["order"] = 3
	game.waters_open = ["river", "lake", "sea"]
	for i: int in 6:
		play._extras_tick()
		await _wait(0.4)
	await _view(market, Vector3(-22, 0, -30), 0.45, 0)
	await _wait(0.8)
	await _shot("e01_fair_special_blessing_rush")
	play.open_achievements()
	await _wait(0.6)
	await _shot("e02_achievements")
	play.close_window()
	for uid: String in market.world.grid.pieces:
		if (market.world.grid.pieces[uid].data as BuildPieceData).id == &"ruin_gate":
			await _view(market, (market.world.nodes[uid] as Node3D).position, 0.22, 0)
	game.town_name = "Hibi"
	places._show_names()
	await _wait(0.8)
	await _shot("e03_title_on_the_gate")
	_log("achievements %s, title %s, special %s" % [game.achievements, Extras.title(game), game.today.get("special", "")])
	get_tree().quit()
