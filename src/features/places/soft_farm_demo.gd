class_name SoftFarmDemo
extends Playtest
## The farm in the soft style (D118): run with -- --soft-farm-demo=<dir> --new-game [--toon-world]. A summer day (the
## season tints the light), every field planted: the whole farm with the hills' forest, the fields among the new
## greenery, the farmhouse yard, then dusk and night. Pictures; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(1781517600)  # (15 June 2026, 10:00 UTC: summer)
	UtcClock.set_shared(clock)
	CameraHint.allowed = false
	var game: GameState = places.game
	await _wait(1.0)
	for scene: Node in places.play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.hud.visible = false
	var farm := places.places[&"farm"] as FarmBase
	if farm.weather != null:
		farm.weather.forced = Weather.Kind.CLEAR
		farm.weather._check = 0.0
	for b: int in MarketRules.LAND_BLOCKS.size():
		game.farm_land = maxi(game.farm_land, b + 1)
	var crops: Array[String] = ["daikon", "cabbage", "soybeans", "tea_leaves", "azuki", "wheat", "sweet_potato", "kabocha"]
	var n: int = 0
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD:
			var item: ItemData = game.items[StringName(crops[n % crops.size()])]
			game.fields[GamePlay.field_key(i)] = {"crop": crops[n % crops.size()], "planted_at": game.now() - int(item.grow_seconds * [0.3, 0.7, 1.0][n % 3])}
			n += 1
	game.notify()
	farm.remove_meta(&"land_shown")
	places.play._refresh_land(farm)
	var tag: String = "before" if not ToonMaterials.soft_world else "after"
	farm.set_hour(10.5)
	if places.switch_ui != null:  # (the shots: only what is being worked on, never the place switch: the owner, D181)
		places.switch_ui.visible = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var focused: bool = false
	for arg: String in args:
		focused = focused or arg.begins_with("--piece=")
	for flag: String in ["--pond", "--house", "--trees", "--kit", "--plant", "--factories", "--water", "--hud", "--store", "--windows", "--workshops"]:
		focused = focused or args.has(flag)
	if not focused:  # (the general tour only when no single subject was asked for)
		await _wait(2.0)
		await _view(farm, Vector3(-4, 0, -2), 1.0, 0)
		await _wait(1.5)
		await _shot("f1_farm_wide_%s" % tag)
		await _fps("the whole farm (%s)" % tag)
		await _view(farm, Vector3(-20, 0, -4), 0.42, 0)
		await _wait(1.2)
		await _shot("f2_fields_%s" % tag)
		await _view(farm, Vector3(-14, 0, -18), 0.25, 0)
		await _wait(1.2)
		await _shot("f3_farmhouse_yard_%s" % tag)
		for ws: BuildingSlot in farm.layout.buildings:  # (the workshops at their top level: the richest look)
			if ws.levels.size() >= 3:
				farm.set_building_level(ws.id, 3 if ws.position.x < -15.0 else 2)
		await _wait(UpgradeEffect.SECONDS + 1.5)  # (after the upgrade's light)
		await _view(farm, Vector3(-20, 0, 13), 0.3, 0)
		await _wait(1.2)
		await _shot("f3b_workshops_%s" % tag)
	if OS.get_cmdline_user_args().has("--kit"):  # (D136: the tool bar, bare soil and the hoe)
		for crop: String in ["daikon", "cabbage", "soybeans", "wheat"]:
			game.seeds[crop] = 6
		game.saplings["persimmon"] = 2
		var plot_n: int = 0
		for i: int in farm.layout.pieces.size():
			if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD:
				var key: String = GamePlay.field_key(i)
				if plot_n % 3 == 0:
					game.fields.erase(key)
					game.untilled[key] = true
				plot_n += 1
		game.notify()
		places.hud.visible = true
		places.play.hold("hoe")
		await _view(farm, Vector3(-22, 0, -4.5), 0.3, 0)
		await _wait(1.5)
		await _shot("k_tool_bar_bare_soil")
		places.hud.visible = false
		await _view(farm, Vector3(-26, 0, -6), 0.12, 0)
		await _wait(1.2)
		await _shot("k_crops_close")
		var ripe_crops: Array[String] = ["daikon", "cabbage", "soybeans", "tea_leaves", "azuki", "wheat", "sweet_potato", "sesame", "kabocha", "strawberry"]
		var ri: int = 0
		for i: int in farm.layout.pieces.size():  # (every plot ripe: each crop's last stage)
			if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD:
				var key: String = GamePlay.field_key(i)
				game.untilled.erase(key)
				game.fields[key] = {"crop": ripe_crops[ri % ripe_crops.size()], "planted_at": game.now() - 100000}
				ri += 1
		for i: int in farm.layout.pieces.size():  # (the paddies' rice, ripe: D153)
			if farm.layout.pieces[i].kind == PlacePiece.Kind.PADDY:
				game.fields[GamePlay.field_key(i)] = {"crop": "rice", "planted_at": game.now() - 100000}
		game.notify()
		await _wait(1.5)
		await _shot("k_crops_ripe")
		await _view(farm, Vector3(-27, 0, -7), 0.05, 0)
		await _wait(1.0)
		await _shot("k_crops_macro")
		for i: int in farm.layout.pieces.size():  # (D151: a close look at the tea)
			if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and String(game.fields.get(GamePlay.field_key(i), {}).get("crop", "")) == "tea_leaves":
				await _view(farm, farm.piece_nodes[i].global_position, 0.02, 0)
				await _wait(1.0)
				await _shot("k_tea")
				break
		for i: int in farm.layout.pieces.size():
			if farm.layout.pieces[i].kind == PlacePiece.Kind.PADDY:
				await _view(farm, farm.piece_nodes[i].global_position, 0.05, 0)
				await _wait(1.0)
				await _shot("k_paddy")
				break
		for want: String in ["wheat", "kabocha", "strawberry", "cabbage", "sesame"]:  # (D151: the wheat and the pumpkin close)
			for i: int in farm.layout.pieces.size():
				if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and String(game.fields.get(GamePlay.field_key(i), {}).get("crop", "")) == want:
					await _view(farm, farm.piece_nodes[i].global_position, 0.02, 0)
					await _wait(1.0)
					await _shot("k_" + want)
					break
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--plant"):  # (D129: saplings planted on open grass, at their three stages)
		for t: String in ["persimmon", "mikan", "ume", "yusura", "kuwa"]:
			if game.tree_types.has(StringName(t)):
				game.saplings[t] = 3
		var spots: Array[Vector3] = [Vector3(-5.5, 0, -6.0), Vector3(-2.8, 0, -5.0), Vector3(-0.3, 0, -6.5), Vector3(-4.6, 0, -1.8), Vector3(-1.6, 0, -2.0)]
		var kinds: Array[String] = ["persimmon", "yusura", "ume", "kuwa", "mikan"]
		var planted: int = 0
		for i: int in spots.size():
			places.play.hold("sapling:" + kinds[i])
			_log("spot %s: %s" % [spots[i], places.play.free_ground(farm, spots[i])])
			var before: int = game.orchard.size()
			await places.play._plant_free(farm, spots[i])
			planted += game.orchard.size() - before
			clock.advance(int((game.tree_types[StringName(kinds[i])] as TreeData).first_seconds * 0.3))
		_log("planted %d of %d on open grass" % [planted, spots.size()])
		places.play._show_orchard(farm)
		await _view(farm, Vector3(-3, 0, -4), 0.16, 0)
		await _wait(1.0)
		await _shot("p_planted_stages")
		clock.advance(3600)
		places.play._show_orchard(farm)
		await _wait(1.0)
		await _shot("p_planted_bearing")
		get_tree().quit()
		return
	var piece_arg: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--piece="):
			piece_arg = arg.substr(8)
	if not piece_arg.is_empty():  # (D191: one placed piece close, by its model's name, from two corners)
		for i: int in farm.layout.pieces.size():
			var pc: PlacePiece = farm.layout.pieces[i]
			if pc.model != null and pc.model.resource_path.contains(piece_arg) and farm.piece_nodes[i] != null:
				for c: int in [0, 2]:
					await _view(farm, farm.piece_nodes[i].global_position, 0.06, c)
					await _wait(1.4)
					await _shot("piece_%s_%d" % [piece_arg, c])
				break
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--workshops"):  # (D190: each workshop at work, close)
		for ws: BuildingSlot in farm.layout.buildings:
			if not MarketRules.FACTORY_PRICE.has(String(ws.id)):
				continue
			game.farm_built[String(ws.id)] = true
			if ws.has_meta(&"site"):
				farm.build_on_site(ws.id)
			farm.set_building_level(ws.id, 3)
			for r: RecipeData in game.recipes.values():
				if String(r.workshop) == String(ws.id):
					game.crafting[String(ws.id)] = {"recipe": String(r.id), "start": game.now() - 2, "seconds": 3600}
					break
		await _wait(UpgradeEffect.SECONDS + 2.0)
		for ws: BuildingSlot in farm.layout.buildings:
			if not MarketRules.FACTORY_PRICE.has(String(ws.id)) or not farm.building_nodes.has(ws.id):
				continue
			await _view(farm, (farm.building_nodes[ws.id] as Node3D).global_position, 0.09, 0)
			await _wait(1.6)
			await _shot("ws_" + String(ws.id))
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--windows"):  # (D189: the game's windows in the night look)
		places.hud.visible = true
		for entry: Array in [["storehouse", places.hud.storehouse_pressed], ["today", places.hud.today_pressed],
				["orders", places.hud.orders_pressed], ["staff", places.hud.staff_pressed], ["books", places.hud.book_pressed]]:
			(entry[1] as Signal).emit()
			await _wait(1.2)
			await _shot("win_" + String(entry[0]))
			places.play.close_window()
			places.hud.close_popups()
			await _wait(0.4)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--store"):  # (D188: the store and its buy window)
		places.hud.visible = true
		places.play.open_farm_store(0)
		await _wait(1.0)
		await _shot("store_seeds")
		var crop: ItemData = game.items[&"cabbage"]
		BuyPopup.ask(places.hud, {"icon": "cabbage", "title": tr(crop.display_name), "owned": 2, "price": crop.seed_cost * GamePlay.SEED_PACK,
			"coins": game.coins, "most": 20, "unit": "A packet of %d seeds · %d銭" % [GamePlay.SEED_PACK, crop.seed_cost * GamePlay.SEED_PACK],
			"note": "Grows in 5 min; each plot gives 3 to sell or cook."}, func(_n: int) -> void: pass)
		await _wait(1.6)
		await _shot("store_buy_window")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--hud"):  # (D187: the play screen with its buttons, to judge the layout)
		places.hud.visible = true
		if places.switch_ui != null:
			places.switch_ui.visible = true
		await _view(farm, Vector3(-14, 0, -12), 0.3, 0)
		await _wait(2.0)
		await _shot("hud_farm")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--water"):  # (D186: the clear water and its life, only)
		var life := farm.get_node_or_null("RiverLife") as RiverLife
		if life != null:
			var spots: Array[Vector3] = life.lotus_spots.slice(0, 2) + life.fish_spots.slice(0, 1)
			for i: int in spots.size():
				await _view(farm, spots[i], 0.06, i % 4)
				await _wait(1.5)
				await _shot("water_%d" % i)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--pond"):  # (D181: the real fish pond close, its koi swimming)
		var pond_slot: BuildingSlot = farm.layout.building(&"fish_pond")
		if pond_slot != null:  # (straight to the pond: nothing else shown)
			await _view(farm, pond_slot.position + Vector3(0, 0, 0.3), 0.045, 0)
		if not game.farm_built.has("fish_pond"):
			game.farm_built["fish_pond"] = true
			var site: BuildingSlot = farm.layout.building(&"fish_pond")
			if site != null and site.has_meta(&"site"):
				farm.build_on_site(site.id)
		await _wait(5.0)
		places.hud.visible = false  # (the shot only the pond: the owner, D181)
		if places.switch_ui != null:
			places.switch_ui.visible = false
		var pond: BuildingSlot = farm.layout.building(&"fish_pond")
		if pond != null and farm.building_nodes.has(pond.id):
			var at: Vector3 = (farm.building_nodes[pond.id] as Node3D).global_position
			for c: int in [0, 2]:
				await _view(farm, at + Vector3(0, 0, 0.3), 0.045, c)
				await _wait(1.5)
				await _shot("pond_close_%d" % c)
			await _view(farm, at, 0.07, 0)
			await _wait(1.0)
			await _shot("pond_mid")
			await _view(farm, at + Vector3(1.6, 0, -1.0), 0.018, 0)  # (the blossoms close)
			await _wait(1.0)
			await _shot("pond_blossoms")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--house"):  # (D179: the farmhouse close, its surfaces)
		for i: int in farm.layout.pieces.size():
			var piece: PlacePiece = farm.layout.pieces[i]
			if piece.model != null and piece.model.resource_path.contains("farm_farmhouse") and farm.piece_nodes[i] != null:
				for c: int in [0, 1]:
					await _view(farm, farm.piece_nodes[i].global_position, 0.07, c)
					await _wait(1.0)
					await _shot("h_farmhouse_%d" % c)
				break
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--trees"):  # (D126: the trees close, their limbs into the leaves)
		var spots: Array = [[Vector3(-36, 0, 18), "sakura"], [Vector3(-2, 0, -25), "maple"], [Vector3(2, 0, 18), "small_round"],
			[Vector3(36, 0, -8), "ginkgo"], [Vector3(36, 0, 14), "pine"], [Vector3(-37, 0, -4), "keyaki"], [Vector3(-30.5, 0, -21), "orchard"], [Vector3(-4.4, 0, -11.6), "order_board"]]
		for spot: Array in spots:
			await _view(farm, spot[0], 0.1, 0)
			await _wait(0.8)
			await _shot("t_%s" % spot[1])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--factories"):  # (D124: each factory close, at each look)
		for kind: String in MarketRules.FACTORY_PRICE.keys() + ["fish_pond", "chicken_coop", "cow_barn"]:
			if not game.farm_built.has(kind):
				game.farm_built[kind] = true
				var site: BuildingSlot = farm.layout.building(StringName(kind))
				if site != null and site.has_meta(&"site"):
					farm.build_on_site(site.id)
		await _wait(1.0)
		await _wait(1.5)
		var pond: BuildingSlot = farm.layout.building(&"fish_pond")
		if pond != null and farm.building_nodes.has(pond.id):
			await _view(farm, (farm.building_nodes[pond.id] as Node3D).global_position, 0.13, 0)
			await _wait(1.0)
			await _shot("g_fish_pond")
			await _view(farm, (farm.building_nodes[pond.id] as Node3D).global_position + Vector3(4, 0, -12), 0.55, 0)
			await _wait(1.0)
			await _shot("g_farm_south")
		for id: String in ["chicken_coop", "cow_barn"]:
			var pen: BuildingSlot = farm.layout.building(StringName(id))
			if pen != null and farm.building_nodes.has(pen.id):
				await _view(farm, (farm.building_nodes[pen.id] as Node3D).global_position + Vector3(0, 0, 2), 0.16, 0)
				await _wait(1.0)
				await _shot("g_%s" % id)
		for lv: int in [1, 3]:
			for kind: String in MarketRules.FACTORY_PRICE:
				var ws: BuildingSlot = farm.layout.building(StringName(kind))
				if ws == null or not farm.building_nodes.has(ws.id):
					_log("no %s" % kind)
					continue
				farm.set_building_level(ws.id, lv)
			await _wait(UpgradeEffect.SECONDS + 1.0)
			for kind: String in MarketRules.FACTORY_PRICE:
				var ws: BuildingSlot = farm.layout.building(StringName(kind))
				if ws == null or not farm.building_nodes.has(ws.id):
					continue
				await _view(farm, (farm.building_nodes[ws.id] as Node3D).global_position, 0.13, 0)
				await _wait(0.8)
				await _shot("g_%s_lv%d" % [kind, lv])
		get_tree().quit()
		return
	await _view(farm, Vector3(-6, 0, -19), 0.22, 0)
	await _wait(1.0)
	await _shot("f3c_storehouse_%s" % tag)
	await _view(farm, Vector3(14, 0, 2), 0.35, 1)
	await _wait(1.2)
	await _shot("f4_stream_bridge_%s" % tag)
	if _want_window():  # (the factory window, D123: Make with the queue, then Upgrade)
		var kitchen: BuildingSlot = farm.layout.building(&"sweets_kitchen")
		game.add_item(&"rice", 12)
		game.coins = 5000
		game.level = 6
		for i: int in 2:
			await places.play._craft(farm, kitchen, game.recipes[&"mochi"])
		clock.advance(int((game.crafting["sweets_kitchen"] as Dictionary).seconds) + 1)
		places.hud.visible = true
		await _view(farm, kitchen.position + Vector3(0, 0, 4), 0.3, 0)
		places.play.open_workshop(farm, kitchen)
		await _wait(1.2)
		await _shot("w1_factory_make")
		if places.play._window != null:
			places.play._window.show_tab(1)
		await _wait(1.0)
		await _shot("w2_factory_upgrade")
		places.play.close_window()
		places.hud.visible = false
	await _view(farm, Vector3(-12, 0, -30), 1.0, 0)  # (the hills and their forest behind the farm)
	farm.camera.pitch_offset = -14.0
	farm.camera.snap()
	await _wait(1.5)
	await _shot("f5_hills_forest_%s" % tag)
	UtcClock.set_shared(null)
	get_tree().quit()


func _want_window() -> bool:
	return true


func _fps(where: String) -> void:
	var frames: int = Engine.get_frames_drawn()
	var t0: int = Time.get_ticks_msec()
	await _wait(3.0)
	var fps: float = float(Engine.get_frames_drawn() - frames) / (float(Time.get_ticks_msec() - t0) / 1000.0)
	_log("FPS %s: %.0f (%d draw calls, %d k triangles, %d MB video)" % [where, fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
