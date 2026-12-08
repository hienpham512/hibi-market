class_name MarketDayDemo
extends Playtest
## Phase 2 of game-flow v4 (D102): the market session. Run with -- --market-day-demo=<dir> --new-game. The farm first
## with the market closed; the empty market; a stall's Stock tab (shelves, prices per good); Open market; customers
## queueing at the stalls; the player serving; a customer walking away; ōmagatoki and night as the 24 minutes run;
## sold out; End market (one confirm), the people in line served, the report, back at the farm; a second day that runs
## out its 24 minutes. Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 3000
	game.level = 3
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	_log("starts at: %s, market open: %s, hour %.1f" % [places.current, MarketRules.market_open(game), MarketRules.session_hour(game)])
	var farm := places.places[&"farm"] as FarmBase
	for pl: Variant in places.places.values():  # (clear skies for readable pictures: the weather is a look only)
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	await _view(farm, Vector3(-18, 0, 4), 0.5, 0)
	await _wait(1.0)
	await _shot("p2_01_farm_first_market_closed")
	game.add_item(&"daikon", 14)
	game.add_item(&"cabbage", 10)
	game.add_item(&"mochi", 8)
	game.add_item(&"dango", 4)
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	if market.weather != null:
		market.weather.forced = Weather.Kind.CLEAR
		market.weather._check = 0.0
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	market.world.sync()
	await _wait(1.0)
	var stalls: Array[BuildingSlot] = []
	for slot: BuildingSlot in market.layout.buildings:
		if slot.in_menu:
			stalls.append(slot)
	await _view(market, stalls[0].position, 0.32, 0)
	await _wait(3.0)
	await _shot("p2_02_market_closed_no_customers")
	_log("visitors while closed: %d" % market.visitors.walking.size())
	# the Stock tab: restock all, a price set higher and one lower
	play.open_store(market, stalls[1])
	await _wait(0.6)
	await play._restock_all(stalls[1])
	await play.ask(&"set_price", {"item": "dango", "setting": 1})
	await play.ask(&"set_price", {"item": "mochi", "setting": -1})
	await _wait(0.7)
	await _shot("p2_03_stock_tab_shelves_and_prices")
	play.close_window()
	await play._restock_all(stalls[0])
	_log("stock %s, prices %s" % [game.stock, game.prices])
	# open: customers come and queue
	await play.open_market()
	await _view(market, (stalls[0].position + stalls[1].position) / 2.0, 0.34, 0)
	await _wait(1.0)
	await _shot("p2_04_open_market_morning")
	for i: int in 70:
		if market.visitors.line_length(String(stalls[0].id)) + market.visitors.line_length(String(stalls[1].id)) >= 4:
			break
		await _wait(1.0)
	await _shot("p2_05_customers_queueing")
	_log("lines: %s %d, %s %d" % [stalls[0].id, market.visitors.line_length(String(stalls[0].id)), stalls[1].id,
		market.visitors.line_length(String(stalls[1].id))])
	# the player serves (stage 1: no sellers yet)
	var sold_before: int = DayRecord.total(game.today.get("sold", {}))
	for i: int in 6:
		for s: BuildingSlot in stalls:
			play.serve_line(market, String(s.id))
		await _wait(1.6)
	await _shot("p2_06_serving_the_line")
	_log("served: sold %d -> %d, coins %d" % [sold_before, DayRecord.total(game.today.get("sold", {})), game.coins])
	play.open_store(market, stalls[0])
	await _wait(0.6)
	await _shot("p2_07_stall_window_while_open")
	play.close_window()
	# nobody serves for a while: someone walks away
	for i: int in 50:
		if int(game.today.get("walked_away", 0)) > 0:
			break
		await _wait(1.0)
	_log("walked away: %d" % int(game.today.get("walked_away", 0)))
	# the day runs: ōmagatoki, then night (spirits)
	clock.advance(14 * 60)
	await _wait(2.5)
	await _shot("p2_08_omagatoki_minute_14")
	clock.advance(3 * 60 + 30)
	for s: BuildingSlot in stalls:
		await play._restock_all(s)
	await _wait(12.0)
	await _shot("p2_09_night_spirits_queue")
	_log("hour %.1f, night %s, visitors %d" % [MarketRules.session_hour(game), market.is_night(), market.visitors.walking.size()])
	# sold out: everything gone from shelves and storehouse
	for s: BuildingSlot in stalls:
		game.stock[String(s.id)] = {}
	for id: String in ["daikon", "cabbage", "mochi", "dango"]:
		game.add_item(StringName(id), -game.count(StringName(id)))
	await _wait(2.0)
	await _shot("p2_10_sold_out_end_market")
	_log("sold out: %s" % play.market_sold_out())
	play._market_button()  # (not awaited: it waits for the report to be closed)
	await _wait(2.4)
	await _shot("p2_11_the_market_report")
	_log("report: records %d, open %d min, walked %d, sold %d" % [game.records.size(), int(game.records.back().get("open_minutes", 0)),
		int(game.records.back().get("walked_away", 0)), DayRecord.total(game.records.back().get("sold", {}))])
	_close_scrolls(play)
	await _wait(2.0)
	await _shot("p2_12_back_at_the_farm")
	_log("after the report: at %s, market open %s" % [places.current, game.market_open_at > 0])
	# a second day: goods left, End market asks once more; then its 24 minutes run out
	game.add_item(&"daikon", 6)
	await play.open_market()
	await play._restock_all(stalls[0])
	await _wait(1.0)
	await play._market_button()
	await _wait(0.4)
	await _shot("p2_13_end_market_asks_once")
	_log("one press: still open %s" % MarketRules.market_open(game))
	clock.advance(MarketRules.MARKET_SECONDS + 5)
	await _wait(6.5)
	await _shot("p2_14_dawn_time_up_report")
	_log("time up: records %d, open %d min" % [game.records.size(), int(game.records.back().get("open_minutes", 0))])
	_close_scrolls(play)
	UtcClock.set_shared(null)
	get_tree().quit()


func _close_scrolls(play: GamePlay) -> void:
	for n: Node in play.get_children():
		if n is DayRecordScroll:
			(n as DayRecordScroll)._close()
