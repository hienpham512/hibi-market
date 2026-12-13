class_name LiveViewDemo
extends Playtest
## Phase 3 of game-flow v4 (D102): a building's live view. Run with -- --live-view-demo=<dir> --new-game. Two stalls,
## one with a hired seller (Okane) who serves her line on her own, one served by hand; the market open a while; then
## each tab (Sales, Stock, Queue, Staff with and without a seller, Front view), the front view camera by day and at
## night, the photo mode's front views. Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 5000
	game.level = 6
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	game.add_item(&"daikon", 30)
	game.add_item(&"cabbage", 20)
	game.add_item(&"mochi", 20)
	game.add_item(&"dango", 8)
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	market.world.sync()
	await _wait(1.0)
	var stalls: Array[BuildingSlot] = []
	for slot: BuildingSlot in market.layout.buildings:
		if slot.in_menu:
			stalls.append(slot)
	var veg: BuildingSlot = stalls[0]
	var sweets: BuildingSlot = stalls[1]
	var hired: BackendResult = await play.ask(&"hire_staff", {"who": "s01_okane"})
	var placed: BackendResult = await play.ask(&"assign_staff", {"who": "s01_okane", "job": "store:" + String(veg.id)})
	_log("okane hired %s, at the vegetable stall %s (%s)" % [hired.accepted, placed.accepted, placed.error])
	for s: BuildingSlot in stalls:
		await play._restock_all(s)
	await play.open_market()
	await _view(market, (veg.position + sweets.position) / 2.0, 0.34, 0)
	# the market runs a while: Okane serves her line; the sweets stall is served by hand now and then
	for i: int in 45:
		if i % 3 == 0:
			play.serve_line(market, String(sweets.id))
		if i % 10 == 0:
			for s: BuildingSlot in stalls:
				await play._restock_all(s)
		await _wait(1.0)
	_log("sales: veg %d, sweets %d; lines %d / %d" % [MarketRules.sales_at(game, String(veg.id)).size(),
		MarketRules.sales_at(game, String(sweets.id)).size(), market.visitors.line_length(String(veg.id)),
		market.visitors.line_length(String(sweets.id))])
	await _shot("p3_01_market_running_okane_serving")
	for t: Array in [[GamePlay.stall_tab("sales"), "p3_02_sales_tab"], [GamePlay.stall_tab("setup"), "p3_03_stock_tab"], [GamePlay.stall_tab("queue"), "p3_04_queue_tab"], [GamePlay.stall_tab("staff"), "p3_05_staff_tab_okane"], [GamePlay.stall_tab("front"), "p3_07_front_view_tab"]]:
		play.open_store(market, veg, int(t[0]))
		await _wait(0.7)
		await _shot(String(t[1]))
		play.close_window()
	play.open_store(market, sweets, GamePlay.stall_tab("staff"))
	await _wait(0.7)
	await _shot("p3_06_staff_tab_no_seller")
	play.close_window()
	play.open_store(market, sweets, GamePlay.stall_tab("queue"))
	await _wait(0.7)
	await _shot("p3_04b_queue_tab_by_hand")
	play.close_window()
	# the front view camera
	play.open_front_view(market, veg)
	await _wait(2.5)
	await _shot("p3_08_front_view_vegetable_stall")
	play.front._angle = 0.6
	await _wait(1.5)
	await _shot("p3_09_front_view_turned")
	if play.front != null:
		play.front.close()
	await _wait(1.4)
	play.open_front_view(market, sweets)
	await _wait(2.0)
	await _shot("p3_10_front_view_sweets_serve_by_hand")
	if play.front != null:
		play.front.close()
	await _wait(1.4)
	clock.advance(17 * 60)  # (night: spirits in line)
	for s: BuildingSlot in stalls:
		await play._restock_all(s)
	await _wait(14.0)
	play.open_front_view(market, veg)
	await _wait(2.5)
	await _shot("p3_11_front_view_at_night")
	if play.front != null:
		play.front.close()
	await _wait(1.4)
	await _shot("p3_12_back_to_the_market_view")
	clock.advance(-14 * 60)  # (back to the afternoon for the photo mode's front view)
	await _wait(1.0)
	play.open_photo()
	play.photo.folder = folder
	await _wait(0.4)
	play.photo.next_front()
	await _wait(2.0)
	await _shot("p3_13_photo_mode_front_view")
	play.photo.close()
	UtcClock.set_shared(null)
	get_tree().quit()
