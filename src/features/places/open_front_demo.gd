class_name OpenFrontDemo
extends Playtest
## The open-front shops and the lighting upgrade (D111): run with -- --open-front-demo=<dir> --new-game [--only=a,b].
## The vegetable, sweets and tea stalls side by side at levels 1 to 4 seen from the market camera (roofs always on),
## close-ups of each kind, then the market at night with the old light and with the lighting upgrade. Screenshots;
## then quits.

const KINDS: Array[String] = ["vegetable_stall", "sweets_stall", "tea_stall"]
var _first: String = ""
## How far round from straight in front the camera looks (degrees).
var look_angle: float = 25.0
var only: PackedStringArray = []


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 50000
	game.level = 12
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	for item: String in ["daikon", "cabbage", "sweet_potato", "kabocha", "mochi", "dango", "green_tea", "matcha"]:
		if game.items.has(StringName(item)):
			game.add_item(StringName(item), 40)
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	CameraHint.allowed = false
	var ids: Array[String] = await _row(market)
	if ids.is_empty():
		get_tree().quit()
		return
	market.world.sync()
	await _wait(1.0)
	var slots: Array[BuildingSlot] = []
	for id: String in ids:
		var s: BuildingSlot = market.layout.building(StringName(id))
		if s != null:
			slots.append(s)
	_log("placed: %s" % str(ids))
	_first = ids[0]
	var mid := Vector3.ZERO  # (the models' own positions: they stand on the land's height)
	for s: BuildingSlot in slots:
		mid += (market.building_nodes[s.id] as Node3D).global_position / slots.size()
	if _want("card"):
		await _setup_card(market, play, slots)
	for s: BuildingSlot in slots:
		if game.stock_total(s.id) <= 0:
			await play._restock_all(s)
	await play.open_market()
	if _want("card"):  # (while the market runs: raise a quantity, the sales and how long it lasts)
		play.close_window()
		var veg: BuildingSlot = slots[0]
		market.set_building_level(veg.id, 3)  # (more room at level 3: five goods, thirty of each)
		await _wait(1.0)
		await play._restock_all(veg)
		var who: Array[String] = ["c04_fumi", "c01_hana", "c02_kenta", "c03_yui"]
		for i: int in 14:  # (a few minutes of customers: the card counts down and paces itself on today's sales)
			clock.advance(15)
			var item: String = ["daikon", "daikon", "sweet_potato", "cabbage", "daikon", "kabocha", "cabbage"][i % 7]
			await Backend.submit(BackendRequest.new(&"sell", {"store": String(veg.id), "item": item, "night": false, "spend": 1.0,
				"who": who[i % who.size()], "tier": 0}))
		await _wait(2.0)
		await _look(market, mid + slots[0].front() * 3.0, 0.3, _corner_facing(slots[0].front()))
		play.open_store(market, veg, GamePlay.stall_tab("setup"))
		await _wait(1.2)
		await _shot("s4_setup_card_during_market")
		play.close_window()
	play.hud.visible = false  # (clean pictures of the buildings)
	var face: int = _corner_facing(slots[0].front())
	clock.advance(6 * 60)  # (six minutes into the session: about noon)
	await _wait(8.0)
	for lv: int in [1, 2, 3, 4]:
		for s: BuildingSlot in slots:
			market.set_building_level(s.id, lv)
		await _wait(2.5)
		if _want("lv%d" % lv):
			await _look(market, mid + slots[0].front() * 1.0 + Vector3(0, 1.0, 0), 0.22, face)
			await _wait(1.0)
			await _shot("o%d_three_stalls_lv%d" % [lv, lv])
		if lv >= 3 and _want("close%d" % lv):
			for s: BuildingSlot in slots:
				await _look(market, _at(market, s) + s.front() * 1.0 + Vector3(0, 0.6, 0), 0.16, face)
				await _wait(0.8)
				await _shot("o%d_close_%s_lv%d" % [lv, _kind(market, s), lv])
	# levels mixed (the market as it grows), day and night, old light and new
	var mixed: Array[int] = [4, 3, 2]
	for i: int in slots.size():
		market.set_building_level(slots[i].id, mixed[i])
	await _wait(2.0)
	if _want("day"):
		RichLight.enabled = false
		await _look(market, mid + slots[0].front() * 1.0 + Vector3(0, 1.0, 0), 0.22, face)
		await _wait(1.5)
		await _shot("o5_day_before_light")
		RichLight.enabled = true
		await _wait(1.5)
		await _shot("o5_day_after_light")
	clock.advance(11 * 60)  # (seventeen minutes in: night)
	await _wait(6.0)
	if _want("night"):
		RichLight.enabled = false
		await _look(market, mid + slots[0].front() * 1.0 + Vector3(0, 1.0, 0), 0.22, face)
		await _wait(2.0)
		await _shot("o6_night_before_light")
		await _fps("night, old light")
		RichLight.enabled = true
		await _wait(2.0)
		await _shot("o6_night_after_light")
		await _fps("night, lighting upgrade")
		await _look(market, _at(market, slots[0]) + slots[0].front() * 1.0 + Vector3(0, 0.6, 0), 0.16, face)
		await _wait(1.5)
		await _shot("o7_night_close_after_light")
		RichLight.enabled = false
		await _wait(1.5)
		await _shot("o7_night_close_before_light")
		RichLight.enabled = true
	UtcClock.set_shared(null)
	get_tree().quit()


## The setup card (game-flow 3.1): the nudge when nothing is put out, the card before anything is chosen, after Fill
## from storehouse, after a change of order and price, and a restaurant-less sweets stall set up from a short plan.
func _setup_card(market: MarketBase, play: GamePlay, slots: Array[BuildingSlot]) -> void:
	var game: GameState = places.game
	var veg: BuildingSlot = slots[0]
	var face: int = _corner_facing(veg.front())
	await _look(market, _at(market, veg) + veg.front() * 3.0, 0.3, face)
	await play.open_market()  # (nothing put out: a nudge, and the first stall's card opens)
	await _wait(1.2)
	await _shot("s0_nothing_put_out")
	play.close_window()
	play.open_store(market, veg, GamePlay.stall_tab("setup"))
	await _wait(1.0)
	await _shot("s1_setup_card_empty")
	await play._restock_all(veg)
	await _wait(1.2)
	await _shot("s2_setup_card_filled")
	var plan: Array = play._plan_of(String(veg.id))
	if plan.size() >= 2:
		var last_g: Array = plan[plan.size() - 1]
		await play._set_plan(veg, [last_g] + plan.slice(0, plan.size() - 1))
		await play.ask(&"set_price", {"item": String(plan[0][0]), "setting": 1})
	await _wait(1.2)
	await _shot("s3_setup_card_order_price")
	play.close_window()
	var sweets: BuildingSlot = slots[1]
	var goods: Array = []
	for item: ItemData in play._sorted_items(-1):
		if String(item.store) == game.family_of(String(sweets.id)) and game.count(item.id) > 0 and goods.size() < 2:
			goods.append([String(item.id), 6])
	await play._set_plan(sweets, goods)


## A street of its own: a stone path and the three stalls side by side along it, facing it (turn 0: fronts to +Z).
func _row(market: MarketBase) -> Array[String]:
	var grid: MarketGrid = market.world.grid
	for id: String in MarketGrid.PLOTS:  # (all the market's land, for a street of its own near the middle)
		if not places.game.land_plots.has(id):
			places.game.land_plots.append(id)
	grid.owned = places.game.land_plots.duplicate()
	(places.game.rules as MarketRules).market_grid().owned = grid.owned
	var spots: Array[Vector2i] = []
	for cy: int in range(20, 56):
		for cx: int in range(2, 44):
			spots.append(Vector2i(cx, cy))
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(Vector2i(19, 33)) < b.distance_squared_to(Vector2i(19, 33)))
	var path_d: BuildPieceData = MarketGrid.piece_data(&"stone_path")
	var why_not: Dictionary = {}
	for spot: Vector2i in spots:
		var cx: int = spot.x
		var cy: int = spot.y
		var ok: bool = true
		for n: int in KINDS.size():
			var why: StringName = grid.check(MarketGrid.piece_data(StringName(KINDS[n])), Vector2i(cx + n * 2, cy), 0)
			ok = ok and (why == &"" or why == &"no_path")
			why_not[why] = int(why_not.get(why, 0)) + 1
		for x: int in range(cx - 1, cx + KINDS.size() * 2 + 1):
			var pw: StringName = grid.check(path_d, Vector2i(x, cy + 2), 0)
			ok = ok and (pw == &"" or (pw == &"occupied" and grid.walkable(Vector2i(x, cy + 2))))
		if not ok:
			continue
		await _path_line("stone_path", Vector2i(cx - 1, cy + 2), Vector2i(cx + KINDS.size() * 2, cy + 2))
		var ids: Array[String] = []
		for n: int in KINDS.size():
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"place_piece", {"id": KINDS[n], "x": cx + n * 2, "z": cy, "turn": 0}))
			if not r.accepted:
				_log("refused %s: %s" % [KINDS[n], r.error])
			ids.append(String(r.data.get("uid", "")))
		_log("a row at %d,%d" % [cx, cy])
		return ids
	_log("no row found: %s" % str(why_not))
	return []


## The camera corner that looks at a building's front (corner 0 looks from +X +Z; each corner 90° more).
func _corner_facing(front: Vector3) -> int:
	var best: int = 0
	var best_dot: float = -2.0
	for c: int in 4:
		var yaw: float = MarketCamera.DEFAULT_YAW + c * PI / 2.0
		var d: float = Vector3(sin(yaw), 0, cos(yaw)).dot(front)
		if d > best_dot:
			best_dot = d
			best = c
	return best


## The view on a point, the camera a little to the side of straight in front of the stalls (25°).
func _look(market: MarketBase, at: Vector3, zoom: float, corner: int) -> void:
	await _view(market, at, zoom, corner)
	var front: Vector3 = market.layout.building(StringName(_first)).front() if not _first.is_empty() else Vector3.BACK
	var want: float = atan2(front.x, front.z) + deg_to_rad(look_angle)
	market.camera.yaw_offset = wrapf(want - (MarketCamera.DEFAULT_YAW + corner * PI / 2.0), -PI, PI)
	market.camera.snap()
	await _wait(0.2)


func _at(market: MarketBase, s: BuildingSlot) -> Vector3:
	var node := market.building_nodes.get(s.id) as Node3D
	return node.global_position if node != null else s.position


func _want(shot: String) -> bool:
	return only.is_empty() or only.has(shot)


func _kind(_market: MarketBase, s: BuildingSlot) -> String:
	var d: Variant = s.get_meta(&"piece") if s.has_meta(&"piece") else null
	return String((d as BuildPieceData).id) if d is BuildPieceData else String(s.id)


func _fps(where: String) -> void:
	var frames: int = Engine.get_frames_drawn()
	var t0: int = Time.get_ticks_msec()
	await _wait(3.0)
	var fps: float = float(Engine.get_frames_drawn() - frames) / (float(Time.get_ticks_msec() - t0) / 1000.0)
	_log("FPS %s: %.0f (%d draw calls, %d k triangles, %d MB video)" % [where, fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
