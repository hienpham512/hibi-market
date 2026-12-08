class_name StaffDemo
extends Playtest
## Phase 5's showcase (run with -- --staff-demo=<dir> --new-game): the staff window, sellers hired behind their
## stalls taking and delivering common orders, farm helpers and tsukumogami at work, wages on the day's record.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 6000
	game.level = 8
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	market.world.sync()
	game.records.clear()
	game.today = DayRecord.fresh(0)
	play.open_staff()
	await _wait(0.6)
	await _shot("w01_staff_window_sellers")
	for who: String in ["s01_okane", "s02_momo"]:
		await play._hire(game.staff_types[StringName(who)] as StaffData)
	await _wait(0.5)
	await _shot("w02_sellers_hired_and_assigned")
	play.close_window()
	await _view(market, Vector3(-24, 0, -30), 0.3, 0)
	await _wait(1.0)
	await _shot("w03_sellers_behind_their_stalls")
	# a common customer's order, taken and delivered by a seller
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id: String in ["c04_fumi", "c02_kenta"]:
		var pr: CustomerProfile = play._profile(id)
		if not market.present_ids.has(pr.character.id):
			market.visitors.spawn(pr)
		game.offers[id] = OrderRules.make(game, pr, rng)
	for i: int in 2:
		await play._staff_work()
	var staff_orders: int = game.taken.filter(func(o: Variant) -> bool: return (o as Dictionary).has("staff")).size()
	for o: Variant in game.taken:
		for id: Variant in (o as Dictionary).items:
			game.add_item(StringName(id), int((o as Dictionary).items[id]))
	var coins_before: int = game.coins
	for i: int in 3:
		await play._staff_work()
	_log("sellers took %d orders; delivered: coins %d -> %d; staff %s" % [staff_orders, coins_before, game.coins, game.staff])
	# farm helpers
	for who: String in ["f01_hiro", "f04_nana", "f06_iwao", "h03_basket", "h01_broom", "h06_ricebale"]:
		await play._hire(game.staff_types[StringName(who)] as StaffData)
	play.open_staff()
	await _wait(0.3)
	(play._window as CatalogWindow).show_tab(1)
	await _wait(0.5)
	await _shot("w04_farm_helpers")
	(play._window as CatalogWindow).show_tab(2)
	await _wait(0.4)
	await _shot("w05_tsukumogami")
	play.close_window()
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	game.seeds = {"daikon": 20, "cabbage": 20, "rice": 20}
	for i: int in farm.layout.pieces.size():
		var k: PlacePiece.Kind = farm.layout.pieces[i].kind
		if (k == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, play.field_ordinal(farm, i))) or k == PlacePiece.Kind.PADDY:
			await play.ask(&"plant", {"field": GamePlay.field_key(i), "crop": "rice" if k == PlacePiece.Kind.PADDY else "daikon",
				"paddy": k == PlacePiece.Kind.PADDY, "ordinal": play.field_ordinal(farm, i)})
	await play.ask(&"build_farm", {"id": "chicken_coop"})
	game.add_item(&"rice", 10)
	clock.advance(130)
	await _view(farm, Vector3(-20, 0, -3), 0.45, 0)
	for i: int in 16:
		await play._staff_work()
		await _wait(0.1)
	await _wait(0.6)
	await _shot("w06_helpers_harvest_and_replant")
	_log("after the helpers: storehouse %s, fields %d, staff %s" % [game.storehouse, game.fields.size(), game.staff])
	play.close_day(1)
	await _wait(1.4)
	await _shot("w07_wages_on_the_days_record")
	_log("wages %s" % game.records.back().get("spending", {}))
	UtcClock.set_shared(null)
	get_tree().quit()
