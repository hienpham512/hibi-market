class_name OrdersDemo
extends Playtest
## Phase 2's showcase (run with -- --orders-demo=<dir> --new-game): stalls built, customers walk in with order
## bubbles, the order bubble (Take / Not today), three taken orders with their patience rings on the HUD, the orders
## window, a fast delivery with a speed tip, an order running out. Everything through the real requests; then quits.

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
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	for scene: Node in play.get_children():  # (the chapter's opening words: out of the way)
		if scene is StoryScene:
			scene.queue_free()
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	market.world.sync()
	await _wait(1.0)
	_log("families built: %s, goods: %s" % [OrderRules.families_built(game), OrderRules.goods_pool(game).map(func(i: ItemData) -> String: return String(i.id))])
	# customers with orders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var whos: Array[String] = []
	for id: String in ["c04_fumi", "c02_kenta", "c10_sakura", "c06_yui"]:
		var pr: CustomerProfile = play._profile(id)
		if pr == null:
			continue
		if not market.present_ids.has(pr.character.id):
			market.visitors.spawn(pr)
		game.offers[id] = OrderRules.make(game, pr, rng)
		whos.append(id)
	await _wait(2.5)
	var first := market.present_ids.get(StringName(whos[0])) as Node3D
	await _view(market, first.position, 0.42, 0)
	await _wait(0.8)
	await _shot("o01_customers_with_order_bubbles")
	play.open_offer(market, whos[0])
	await _wait(0.6)
	await _shot("o02_the_order_bubble_take_or_not_today")
	for i: int in 3:
		await play._take(whos[i])
		clock.advance(25 + i * 15)
	_log("taken %d, offers left %s" % [game.taken.size(), game.offers.keys()])
	await _wait(0.6)
	await _shot("o03_taken_orders_patience_rings")
	play.open_offer(market, whos[3])
	await _wait(0.5)
	await _shot("o04_slots_full")
	await play._decline(whos[3])
	# the goods for the first order, then the orders window
	for id: Variant in game.taken[0].items:
		game.add_item(StringName(id), int(game.taken[0].items[id]))
	play.open_orders()
	await _wait(0.6)
	await _shot("o05_orders_window_deliver")
	var money: int = game.coins
	await play._deliver(String(game.taken[0].id))
	await _wait(0.4)
	await _shot("o06_delivered_with_hearts")
	_log("delivered: coins %d -> %d, hearts %s" % [money, game.coins, game.hearts])
	play.hud.panel.hide_panel()
	clock.advance(600)
	await play._check_expired()
	await _wait(0.6)
	await _shot("o07_an_order_ran_out")
	_log("after the run-out: taken %d, hearts %s, away %s" % [game.taken.size(), game.hearts, game.away_until.keys()])
	UtcClock.set_shared(null)
	get_tree().quit()
