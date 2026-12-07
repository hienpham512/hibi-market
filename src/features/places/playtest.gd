class_name Playtest
extends Node
## A scripted play of the first playable through the real game (run with -- --playtest=<dir> --new-game): plant the
## farm's fields, wait (a test clock moves time on), harvest, make mochi and green tea, go to the market, stock the
## stores, let customers buy, upgrade a store (its light moment), buy and place decorations in build mode, save.
## Screenshots at each step and a log line per result; then quits.

var places: Places
var folder: String
var clock: FixedUtcClock


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	await _wait(1.0)
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	var title := TitleOverlay.new()
	title.has_save = true
	places.add_child(title)
	await _view(market, Vector3(0, 0, -20), 0.9, 0)
	await _shot("t00_title")
	title.queue_free()
	play.play_intro()  # (the story's first scene: Kuroda)
	await _wait(1.5)
	await _shot("t00b_story")
	for scene: Node in play.get_children():
		if scene is StoryScene:
			for i: int in 12:
				(scene as StoryScene)._text.visible_characters = -1
				(scene as StoryScene)._next()
	await _wait(0.5)
	_log("chapter %d, intro seen: %s" % [game.chapter, game.story_seen])
	await _view(market, Vector3(0, 0, -6), 0.45, 0)
	await _shot("t01_market_start")
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	await _view(farm, Vector3(-2, 0, -2), 1.0, 0)
	await _shot("t02a_farm_whole")
	await _view(farm, Vector3(-18, 0, -3), 0.5, 0)
	await _shot("t02_farm_start")
	# plant every field and paddy
	var fields: Array[int] = []
	for i: int in farm.layout.pieces.size():
		var k: PlacePiece.Kind = farm.layout.pieces[i].kind
		if k == PlacePiece.Kind.FIELD or k == PlacePiece.Kind.PADDY:
			fields.append(i)
	play.open_field(farm, fields[0], farm.layout.pieces[fields[0]])
	await _wait(0.6)
	await _shot("t03_field_panel")
	for crop_id: String in ["daikon", "cabbage", "rice"]:  # (seed packets from Tama's farm store, game-flow v3 section 7)
		await play.ask(&"buy_seeds", {"crop": crop_id, "count": 10})
	for i: int in fields:
		var paddy: bool = farm.layout.pieces[i].kind == PlacePiece.Kind.PADDY
		var crop: StringName = &"rice" if paddy else (&"daikon" if i % 2 == 0 else &"rice")
		if not paddy and crop == &"rice":
			crop = &"cabbage"
		var r: BackendResult = await play.ask(&"plant", {"field": GamePlay.field_key(i), "crop": String(crop), "paddy": paddy,
			"ordinal": play.field_ordinal(farm, i)})
		_log("plant %s on %d: %s" % [crop, i, r.accepted])
	play.hud.panel.hide_panel()
	await _wait(0.8)
	await _shot("t04_planted")
	clock.advance(90)
	await _wait(0.8)
	await _shot("t05_ready")
	for i: int in fields:
		var r: BackendResult = await play.ask(&"harvest", {"field": GamePlay.field_key(i)})
		_log("harvest %d: %s" % [i, r.accepted])
	_log("storehouse after harvest: %s" % game.storehouse)
	await _wait(0.4)
	await _shot("t05b_goals_ready")
	for g: GoalData in play.goals.duplicate():
		if int(game.goal_progress.get(String(g.id), 0)) >= g.target and not game.goals_done.has(String(g.id)):
			await play._claim(g)
	_log("goals claimed: %s, coins %d" % [game.goals_done, game.coins])
	# the sweets kitchen: mochi
	var kitchen: BuildingSlot = farm.layout.building(&"sweets_kitchen")
	play.open_workshop(farm, kitchen)
	await _view(farm, kitchen.position + Vector3(0, 0, 1), 0.25, 0)
	await _shot("t06_workshop_panel")
	play.hud.bubble.close()
	for i: int in 4:  # (close any level-up cards first: the hover ignores the world behind a card)
		for card: Node in play.get_children():
			if card is LevelUpCard:
				(card as LevelUpCard)._close()
		await _wait(0.2)
	var cam: Camera3D = farm.get_viewport().get_camera_3d()
	play._mouse = cam.unproject_position((farm.building_nodes[&"sweets_kitchen"] as Node3D).position + Vector3(0, 0.5, 0))
	play._hover_wait = 0.0
	play._update_hover(0.1)
	await _wait(0.3)
	await _shot("t06b_hover_glow")
	_log("hover: %s" % (play._hover_node.name if play._hover_node != null else "nothing"))
	play.open_workshop(farm, kitchen)
	var r1: BackendResult = await play.ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": kitchen.level})
	_log("craft mochi: %s" % r1.accepted)
	await _wait(0.6)
	await _shot("t07_crafting")
	clock.advance(80)
	var r2: BackendResult = await play.ask(&"collect", {"workshop": "sweets_kitchen"})
	_log("collect: %s, storehouse %s" % [r2.accepted, game.storehouse])
	game.add_item(&"mochi", 6)  # (a few more for the market test)
	play.open_storehouse()
	await _wait(0.6)
	await _shot("t08_storehouse")
	play.hud.panel.hide_panel()
	# the farm grows: land bought, the chicken coop built, its chickens
	game.level = maxi(game.level, 2)
	game.coins += 400
	var land: BackendResult = await play.ask(&"buy_land", {"block": 0})
	play._refresh_land(farm)
	var coop: BuildingSlot = farm.layout.building(&"chicken_coop")
	play.open_farm_site(farm, coop)
	await _view(farm, coop.position + Vector3(0, 0, 3), 0.4, 0)
	await _shot("t08d_coop_site")
	await play._build_farm(farm, coop)
	await _wait(2.0)
	await _shot("t08e_coop_built")
	_log("land bought: %s (plots open: %d); coop built: %s" % [land.accepted, MarketRules.OPEN_PLOTS + game.farm_land * 4, game.farm_built.has("chicken_coop")])
	# the market: stock the stores, customers buy
	places.switch_to(&"market")
	await places.curtain.finished
	market.set_hour(10.0)
	# the town (D75): a short street from the old gate, the vegetable and sweets stalls on it, a home
	game.coins += 600
	await _path_line("dirt_path", Vector2i(22, 36), Vector2i(24, 36))
	await _path_line("stone_path", Vector2i(21, 30), Vector2i(21, 35))
	await _path_line("stone_path", Vector2i(21, 37), Vector2i(21, 44))
	var veg_id: String = await _place_near_uid("vegetable_stall", Vector2i(18, 34), 7)
	var sweets_id: String = await _place_near_uid("sweets_stall", Vector2i(18, 31), 7)
	await _place_near_uid("townhouse", Vector2i(18, 41), 7)
	market.world.sync()
	var sweets: BuildingSlot = market.layout.building(StringName(sweets_id))
	var veg: BuildingSlot = market.layout.building(StringName(veg_id))
	await _view(market, sweets.position + Vector3(0, 0, 3), 0.3, 0)
	await _wait(1.2)
	await _shot("t08c_built")
	_log("built the vegetable and sweets stalls on the street: %s %s; residents %s, housing %d" % [veg_id, sweets_id, game.residents, game.housing()])
	play.open_store(market, sweets)
	await _view(market, sweets.position + Vector3(0, 0, 3), 0.25, 0)
	await _shot("t09_store_panel")
	var s1: BackendResult = await play.ask(&"stock", {"store": sweets_id, "item": "mochi", "count": 99, "level": sweets.level})
	for item: String in ["daikon", "cabbage", "rice"]:
		await play.ask(&"stock", {"store": veg_id, "item": item, "count": 99, "level": veg.level})
	_log("stocked: %s, shelves sweets %d vegetable %d" % [s1.accepted, game.stock_total(StringName(sweets_id)), game.stock_total(StringName(veg_id))])
	await _wait(0.6)
	await _shot("t10_stocked")
	play.hud.panel.hide_panel()
	var coins_before: int = game.coins
	Engine.time_scale = 4.0
	for i: int in 6:
		var p: CustomerProfile = market.visitors.pick_profile(false)
		if p != null:
			market.visitors.spawn(p)
	await _wait(14.0)
	Engine.time_scale = 1.0
	await _view(market, Vector3(0, 0, 1.5), 0.3, 0)
	await _shot("t11_customers_buying")
	_log("coins before %d after %d; sold %d" % [coins_before, game.coins, game.sold_today])
	# upgrade the sweets store (its light moment)
	game.coins += 800
	game.fox += 20
	play.open_store(market, sweets)
	await _wait(0.4)
	await _shot("t12_upgrade_offer")
	await play._upgrade(market, sweets)
	await _wait(0.8)
	await _shot("t13_upgrade_moment")
	play.hud.panel.hide_panel()
	# the merchant boat's orders: one filled from the storehouse
	game.next_order_at = 0
	play._refill_orders()
	game.next_order_at = 0
	play._refill_orders()
	play._boat_sign()
	var boat: Node3D = play._merchant_boat()
	if boat != null:
		boat.visible = true
		await _view(market, boat.position, 0.6, 0)
		await _shot("t13a_merchant_boat")
		_log("merchant boat at %s, sign %s" % [boat.position, (boat.get_node("OrderSign") as Label3D).text])
	for item: Variant in (game.orders[0] as Dictionary).items:
		game.add_item(StringName(item), int(game.orders[0].items[item]))
	play.open_orders()
	await _wait(0.5)
	await _shot("t13b_orders")
	var filled: BackendResult = await play.ask(&"fill_order", {"order": String(game.orders[0].id)})
	_log("order filled: %s, orders left %d" % [filled.accepted, game.orders.size()])
	play.hud.panel.hide_panel()
	# night: spirits come and pay kitsunebi
	market.set_hour(21.5)
	for item: String in ["daikon", "cabbage"]:
		game.add_item(StringName(item), 6)
		await play.ask(&"stock", {"store": veg_id, "item": item, "count": 99, "level": veg.level})
	var fox_before: int = game.fox
	Engine.time_scale = 4.0
	for i: int in 5:
		var sp: CustomerProfile = market.visitors.pick_profile(true)
		if sp != null:
			market.visitors.spawn(sp)
	await _wait(14.0)
	Engine.time_scale = 1.0
	await _view(market, Vector3(0, 0, 1.5), 0.3, 0)
	await _shot("t13d_night_spirits")
	_log("night: kitsunebi before %d after %d" % [fox_before, game.fox])
	market.set_hour(10.0)
	# a resident's request and a friendship moment
	var who := String(game.residents[0])
	game.requests[who] = {"item": "daikon", "count": 2, "coins": 40}
	game.hearts[who] = 2
	game.add_item(&"daikon", 2)
	play.open_orders()
	await _wait(0.6)
	await _shot("t13e_requests")
	play.hud.panel.hide_panel()
	play._give(who)
	await _wait(2.0)
	await _shot("t13f_heart_moment")
	for scene: Node in play.get_children():
		if scene is StoryScene:
			for i: int in 6:
				(scene as StoryScene)._text.visible_characters = -1
				(scene as StoryScene)._next()
	_log("gave %s their request: hearts %d" % [who, int(game.hearts.get(who, 0))])
	# a level up and its card
	game.add_xp(GameState.xp_for(game.level))
	await _wait(1.2)
	await _shot("t13g_level_up")
	for card: Node in play.get_children():
		if card is LevelUpCard:
			(card as LevelUpCard)._close()
	# the Customer Book from who came
	market.menu.open_book()
	await _wait(0.8)
	await _shot("t13c_book")
	_log("customers met: %d" % game.met.size())
	for c: Node in market.menu.layer.get_children():
		if c is CustomerBook:
			c.queue_free()
	# the shop and build mode: buy a lantern string and a cherry tree, place them
	play.open_shop()
	await _wait(0.5)
	await _shot("t14_shop")
	for id: String in ["sakura", "lantern_post", "flowerbed_a", "lantern_string_a"]:
		var e: Dictionary = play.catalog.entry(id)
		if e.is_empty():
			continue
		await play._buy(e)
		await _wait(0.3)
		var node: Node3D = places.build.held.node
		node.position = Vector3(-6 + randf_range(-1, 1) + id.length(), 0.12, -14.5)
		places.build._valid = true
		await places.build._put_down(market)
		_log("placed %s" % id)
	await _view(market, Vector3(-1, 0, -13), 0.35, 0)
	await _shot("t15_placed_decorations")
	places.build.toggle()
	await _wait(0.4)
	await _shot("t16_build_mode")
	places.build.toggle()
	_log("atmosphere %d, level %d, coins %d, fox %d" % [market.atmosphere(), game.level, game.coins, game.fox])
	places._open_menu()
	await _wait(0.4)
	await _shot("t17_game_menu")
	_log("game menu open: %s" % is_instance_valid(places._menu))
	places._menu.queue_free()
	game.save_game()
	_log("saved: %s" % SaveSystem.has_slot(SaveSystem.MAIN_SLOT))
	UtcClock.set_shared(null)
	get_tree().quit()


func _log(text: String) -> void:
	print("PLAYTEST ", text)


func _view(place: PlaceBase, at: Vector3, zoom: float, corner: int) -> void:
	var cam: MarketCamera = place.camera
	cam.target_position = at
	cam.target_zoom = zoom
	cam.corner = corner
	cam.yaw_offset = 0.0
	cam.snap()
	await _wait(0.3)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	for i: int in 3:
		await get_tree().process_frame
	RenderingServer.force_draw(true, 0.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot_name + ".png"))


# --- placing on the market's grid (D75), through the rules -----------------------------------------------------

func _place(id: String, at: Vector2i, turn: int, bp: bool = false) -> bool:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"place_piece", {"id": id, "x": at.x, "z": at.y, "turn": turn, "blueprint": bp}))
	return r.accepted


## The first spot near `near` where the piece can stand (turned to face a path), placed; true if one was found.
func _place_near(id: String, near: Vector2i, radius: int, bp: bool = false) -> bool:
	return not (await _place_near_uid(id, near, radius, bp)).is_empty()


## The same, giving the placed piece's uid ("" if no spot was found).
func _place_near_uid(id: String, near: Vector2i, radius: int, bp: bool = false) -> String:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
	var r: MarketRules = places.game.rules as MarketRules
	for dist: int in radius:
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				for t: int in 4:
					var at: Vector2i = near + Vector2i(dx, dy)
					var why: StringName = r.market_grid().check(d, at, t)
					if why == &"" or (bp and why == &"no_path"):
						if await _place(id, at, t, bp):
							return String(places.game.market_pieces.back().uid)
	return ""


func _path_line(id: String, a: Vector2i, b: Vector2i) -> int:
	var n: int = 0
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c: Vector2i = a
	while true:
		if await _place(id, c, 0):
			n += 1
		if c == b:
			break
		c += step
	return n
