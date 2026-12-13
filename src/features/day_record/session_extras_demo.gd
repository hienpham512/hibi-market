class_name SessionExtrasDemo
extends Playtest
## The rest of game-flow v4's session (D107): run with -- --session-extras-demo=<dir> --new-game. The closed market's
## sign with today's likely visitors; a dango café and a tea house where customers wait for a seat, sit, eat and pay;
## build mode with everyone standing still. Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 20000
	game.level = 6
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	game.met["c04_fumi"] = 3
	game.met["c01_hana"] = 2
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	await _place_near_uid("dango_cafe", Vector2i(20, 34), 6)
	await _place_near_uid("tea_stall", Vector2i(23, 31), 6)
	market.world.sync()
	await _wait(1.5)
	var places_open: Array[BuildingSlot] = []
	for slot: BuildingSlot in market.layout.buildings:
		if slot.in_menu:
			places_open.append(slot)
	_log("restaurants: %s" % str(places_open.map(func(s: BuildingSlot) -> String: return "%s %s" % [s.id, MarketVisitors.is_restaurant(s)])))
	play._preview_at = -1000
	await _wait(1.5)
	var mid: Vector3 = Vector3.ZERO
	for s: BuildingSlot in places_open:
		mid += s.position / maxf(1.0, places_open.size())
	await _view(market, mid, 0.3, 0)
	await _wait(1.0)
	await _shot("e01_closed_sign_likely_today")
	game.add_item(&"mochi", 20)
	game.add_item(&"dango", 10)
	game.add_item(&"green_tea", 12)
	for s: BuildingSlot in places_open:
		await play._restock_all(s)
	await play.open_market()
	for i: int in 50:
		var seated: int = market.visitors._seats.size()
		if seated >= 3:
			break
		await _wait(1.0)
	await _wait(2.0)
	await _shot("e02_restaurant_seats_eating")
	var ids: Array = market.visitors.walking.values().map(func(v: Dictionary) -> String: return String((v.profile as CustomerProfile).id))
	var dupes: int = ids.size() - ids.reduce(func(acc: Array, x: String) -> Array: return acc if acc.has(x) else acc + [x], []).size()
	_log("customers %d, the same person twice: %d" % [ids.size(), dupes])
	_log("seated %d, sales %d" % [market.visitors._seats.size(), DayRecord.total(game.today.get("sold", {}))])
	await _wait(10.0)
	_log("after eating: sales %d" % DayRecord.total(game.today.get("sold", {})))
	play.open_store(market, places_open[0], GamePlay.stall_tab("queue"))
	await _wait(0.6)
	await _shot("e03_restaurant_queue_tab")
	play.close_window()
	play.builder.toggle()
	await _wait(2.0)
	var still: Array = market.visitors.walking.keys().map(func(c: MarketCharacter) -> int: return c.process_mode)
	await _shot("e04_build_mode_everyone_still")
	_log("build mode: walkers paused %s" % str(still.all(func(m: int) -> bool: return m == Node.PROCESS_MODE_DISABLED)))
	play.builder.toggle()
	await _wait(1.0)
	UtcClock.set_shared(null)
	get_tree().quit()
