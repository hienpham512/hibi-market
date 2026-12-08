class_name TutorialDemo
extends Playtest
## The v4 tutorial played through (D106): run with -- --tutorial-demo=<dir> --new-game. Each step done the way a player
## would (through the game's own calls), a picture of Kuroda's bubble at each; ends when the tutorial finishes.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var game: GameState = places.game
	var play: GamePlay = places.play
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	game.tutorial_step = 0
	places.start_tutorial()
	await _wait(1.0)
	var tut: Tutorial = places.tutorial
	var farm := places.places[&"farm"] as FarmBase
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	await _view(farm, Vector3(-21, 0, -4), 0.4, 0)
	await _shot("t00_grow_daikon")
	# 0: plant and harvest daikon (seconds in the tutorial)
	var fields: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, play.field_ordinal(farm, i)):
			fields.append(i)
	for i: int in fields.slice(0, 3):
		await play.ask(&"plant", {"field": GamePlay.field_key(i), "crop": "daikon", "paddy": false, "ordinal": play.field_ordinal(farm, i)})
	await _wait(5.0)
	for i: int in fields.slice(0, 3):
		await play.ask(&"harvest", {"field": GamePlay.field_key(i)})
	await _step(tut, 1, "t01_make_mochi")
	await play.ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": 1})
	await _wait(5.0)
	await play.ask(&"collect", {"workshop": "sweets_kitchen"})
	await _step(tut, 2, "t02_go_to_the_market")
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	await _step(tut, 3, "t03_build_the_stall")
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	market.world.sync()
	await _wait(1.0)
	var stall: BuildingSlot = tut._stall()
	await _view(market, stall.position, 0.3, 0)
	await _step(tut, 4, "t04_stock_it")
	play.open_store(market, stall)
	await _wait(0.6)
	await play._restock_all(stall)
	await _wait(0.6)
	play.close_window()
	await _step(tut, 5, "t05_open_market")
	await play.open_market()
	await _step(tut, 6, "t06_serve_the_line", 3.0)
	for i: int in 40:
		if tut.step > 6:
			break
		play.serve_line(market, String(stall.id))
		await _wait(1.0)
	await _step(tut, 7, "t07_look_closer")
	play.open_store(market, stall)
	await _wait(1.2)
	await _step(tut, 8, "t08_fumi_special_request")
	play.close_window()
	for i: int in 20:
		if game.offers.has("c04_fumi"):
			break
		await _wait(0.5)
	await play._take("c04_fumi")
	await _wait(0.5)
	for o: Variant in game.taken:
		if String(o.who) == "c04_fumi":
			await play._deliver(String(o.id))
	await _step(tut, 9, "t09_end_market")
	game.stock[String(stall.id)] = {}
	play._market_button()
	await _wait(0.3)
	play._market_button()  # (the one confirm: goods still in the storehouse)
	await _wait(1.5)
	for n: Node in play.get_children():  # (the level-up card first: a click, then the report shows)
		if n is LevelUpCard:
			(n as LevelUpCard)._close()
	await _wait(2.5)
	await _shot("t10_the_report")
	for n: Node in play.get_children():
		if n is DayRecordScroll:
			(n as DayRecordScroll)._close()
	await _step(tut, 10, "t11_back_at_the_farm", 4.0)
	_log("tutorial at step %d of %d, at %s" % [tut.step, Tutorial.STEPS.size(), places.current])
	tut._end()
	await _wait(0.5)
	_log("tutorial finished: %s" % (game.tutorial_step < 0))
	get_tree().quit()


## Waits for the tutorial to reach `n`, then a picture.
func _step(tut: Tutorial, n: int, shot_name: String, settle: float = 1.0) -> void:
	for i: int in 40:
		if tut.step >= n:
			break
		await _wait(0.4)
	_log("step %d reached: %s" % [n, tut.step >= n])
	for c: Node in places.play.get_children():  # (a level-up card from the early XP: clicked away, as a player would)
		if c is LevelUpCard:
			(c as LevelUpCard)._close()
	await _wait(settle)
	await _shot(shot_name)
