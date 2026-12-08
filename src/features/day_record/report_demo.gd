class_name ReportDemo
extends Playtest
## Phase 4 of game-flow v4 (D102): the market report. Run with -- --report-demo=<dir> --new-game. A market session with
## two stalls (Okane serving one, the other served by hand and selling out), a special request, some farm spending
## before opening; End market: the report with the highlight, each place, the next market. Then six more market days
## and the seventh's report with the chart. Screenshots; then quits.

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
	# at the farm first: seeds bought (spending since the last report)
	await play.ask(&"buy_seeds", {"crop": "daikon", "count": 6})
	game.add_item(&"daikon", 24)
	game.add_item(&"cabbage", 14)
	game.add_item(&"mochi", 6)
	game.add_item(&"dango", 3)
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
	await play.ask(&"hire_staff", {"who": "s01_okane"})
	await play.ask(&"assign_staff", {"who": "s01_okane", "job": "store:" + String(stalls[0].id)})
	for s: BuildingSlot in stalls:
		await play._restock_all(s)
	await play.open_market()
	await _view(market, (stalls[0].position + stalls[1].position) / 2.0, 0.34, 0)
	# a special request delivered
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	game.offers["c04_fumi"] = OrderRules.priced(game, play._profile("c04_fumi"), {"cabbage": 2}, 600)
	await play.ask(&"take_order", {"who": "c04_fumi"})
	await play.ask(&"deliver_order", {"id": String(game.taken[0].id)})
	for i: int in 60:
		if i % 2 == 0:
			play.serve_line(market, String(stalls[1].id))
		if i == 30:
			clock.advance(6 * 60)  # (into the afternoon)
		await _wait(1.0)
	_log("peaks %s" % str(play._peaks.keys()))
	clock.advance(4 * 60)
	play._market_button()
	await _wait(0.3)
	play._market_button()  # (the one confirm)
	await _wait(3.0)
	await _shot("p4_01_the_market_report")
	var r: Dictionary = game.records.back()
	_log("report: sold %d, places %s, best %s, walked %d, sold out %s, highlight %s" % [DayRecord.total(r.get("sold", {})),
		str(DayRecord.by_place(r)), DayRecord.best_place(r), int(r.get("walked_away", 0)), str(r.get("sold_out_at", {})),
		_scroll(play) != null and _scroll(play).highlight != null])
	_close_scrolls(play)
	await _wait(1.5)
	# six more market days as records, then the seventh closes with the chart
	for d: int in range(1, 6):
		var rec: Dictionary = DayRecord.fresh(d)
		DayRecord.earn(rec, "sales", 160 + d * 45)
		DayRecord.earn(rec, "orders", 60 + (d % 3) * 30)
		DayRecord.spend(rec, "seeds", 40 + (d % 2) * 60)
		game.records.append(rec)
	game.market_days = game.records.size()
	game.today = DayRecord.fresh(game.market_days)
	await play.open_market()
	await _wait(1.0)
	await _view(market, (stalls[0].position + stalls[1].position) / 2.0, 0.34, 0)
	for s: BuildingSlot in stalls:
		game.add_item(&"daikon", 10)
		game.add_item(&"mochi", 6)
		await play._restock_all(s)
	for i: int in 30:
		if i % 2 == 0:
			play.serve_line(market, String(stalls[1].id))
		await _wait(1.0)
	clock.advance(MarketRules.MARKET_SECONDS)
	await _wait(6.0)
	await _shot("p4_02_seventh_market_with_the_chart")
	_log("records %d, ends week %s, next day %d moon %s" % [game.records.size(), DayRecord.ends_week(game.records),
		int(game.today.day), MarketRules.MOON_NAMES[MarketRules.moon_phase(int(game.today.day))]])
	_close_scrolls(play)
	UtcClock.set_shared(null)
	get_tree().quit()


func _scroll(play: GamePlay) -> DayRecordScroll:
	for n: Node in play.get_children():
		if n is DayRecordScroll:
			return n
	return null


func _close_scrolls(play: GamePlay) -> void:
	for n: Node in play.get_children():
		if n is DayRecordScroll:
			(n as DayRecordScroll)._close()
