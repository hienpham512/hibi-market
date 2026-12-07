class_name DayRecordDemo
extends Playtest
## Phase 3's showcase (run with -- --day-record-demo=<dir> --new-game): a busy first day played through the real
## requests (stalls built, seeds, sales, orders delivered and one run out, a decoration, a land plot), then the day
## closes and its record unrolls; then a week of days and the seventh day's record with the week's chart.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 1500
	game.level = 3
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	game.records.clear()
	game.today = DayRecord.fresh(0)
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	await _place_near_uid("decor_sakura", Vector2i(24, 34), 4)
	market.world.sync()
	for i: int in 3:
		await play.ask(&"plant", {"field": GamePlay.field_key(i), "crop": "daikon", "paddy": false, "ordinal": i})
	var stall: String = ""
	for slot_id: Variant in game.lots:
		stall = String(slot_id)
	game.stock[stall] = {"daikon": 6, "cabbage": 4}
	for i: int in 8:
		await play.ask(&"sell", {"store": stall, "item": "daikon" if i % 3 != 2 else "cabbage", "night": false, "spend": 1.0})
	await play.ask(&"sell", {"store": stall, "item": "daikon", "night": true, "spend": 1.0})
	await play.ask(&"tip", {"spend": 1.0, "night": false})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for id: String in ["c04_fumi", "c02_kenta", "c10_sakura"]:
		game.offers[id] = OrderRules.make(game, play._profile(id), rng)
		await play.ask(&"take_order", {"who": id})
	for o: Variant in game.taken.slice(0, 2):
		for item: Variant in o.items:
			game.add_item(StringName(item), int(o.items[item]))
	for o: Variant in game.taken.slice(0, 2):
		await play.ask(&"deliver_order", {"id": String(o.id)})
	clock.advance(700)
	await play.ask(&"expire_orders", {})
	game.tally_in("served", "0", 14)
	game.tally_in("served", "1", 4)
	game.tally_in("served", "2", 1)
	game.tally("book_new", 3)
	game.tally("harvests", 9)
	game.atmosphere = 34
	await _view(market, Vector3(-20, 0, -28), 0.5, 0)
	play.close_day(1)
	await _wait(1.4)
	await _shot("d01_the_days_record")
	_log("day 1: income %d spending %d profit %d, best %s" % [DayRecord.income(game.records[0]), DayRecord.spending(game.records[0]),
		DayRecord.profit(game.records[0]), DayRecord.best_seller(game.records[0])])
	_close_scrolls(play)
	await _wait(0.5)
	# a week of days: days 2–6 as records, then the seventh closes with the week's chart
	for d: int in range(1, 6):
		var r: Dictionary = DayRecord.fresh(d)
		DayRecord.earn(r, "orders", 120 + d * 35)
		DayRecord.earn(r, "sales", 80 + (d % 3) * 40)
		DayRecord.spend(r, "buildings", 150 if d == 3 else 30)
		DayRecord.count_in(r, "served", "0", 12 + d)
		game.records.append(r)
	game.today = DayRecord.fresh(6)
	game.earn("orders", 260)
	game.earn("sales", 140)
	game.earn("tips", 22)
	game.spend("seeds", 18)
	game.spend("upgrades", 120)
	game.tally("delivered", 4)
	game.tally("hearts_won", 4)
	game.tally_in("sold", "mochi", 7)
	game.tally_in("served", "0", 16)
	game.tally_in("served", "3", 1)
	play.close_day(7)
	await _wait(1.4)
	await _shot("d02_the_seventh_day_with_the_week")
	_log("records %d, week %s" % [game.records.size(), DayRecord.week_profits(game.records)])
	UtcClock.set_shared(null)
	get_tree().quit()


func _close_scrolls(play: GamePlay) -> void:
	for n: Node in play.get_children():
		if n is DayRecordScroll:
			(n as DayRecordScroll)._close()
