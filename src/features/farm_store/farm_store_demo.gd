class_name FarmStoreDemo
extends Playtest
## Phase 4a's showcase (run with -- --farm-store-demo=<dir> --new-game): Tama's farm store at the farm gate and its
## tabs, seed packets bought and planted by hovering, fertilizer on growing crops, selling surplus, and a workshop's
## queue. Everything through the real requests; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 800
	game.level = 3
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	var store: BuildingSlot = farm.layout.building(&"farm_store")
	await _view(farm, store.position + Vector3(-3, 0, -2), 0.32, 0)
	await _wait(0.8)
	await _shot("s01_tamas_store_at_the_gate")
	for tab: int in [0, 1, 2, 3]:
		play.open_farm_store(tab)
		await _wait(0.6)
		await _shot("s0%d_store_tab_%s" % [tab + 2, ["seeds", "farming_items", "animals", "workshops"][tab]])
	# seeds bought: in hand, planted by hovering
	play.open_farm_store(0)
	await _wait(0.3)
	await play._buy_seeds(game.items[&"soybeans"] as ItemData)
	await _view(farm, Vector3(-22, 0, -4), 0.42, 0)
	await _wait(0.6)
	var cam: Camera3D = farm.get_viewport().get_camera_3d()
	var w: float = farm.get_viewport().get_visible_rect().size.x
	var fields: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, play.field_ordinal(farm, i)):
			var sx: float = cam.unproject_position(farm.piece_nodes[i].global_position).x
			if sx > w * 0.36 and sx < w * 0.88:
				fields.append(i)
	for i: int in fields.slice(0, 5):
		var at: Vector2 = cam.unproject_position(farm.piece_nodes[i].global_position)
		Input.warp_mouse(at)
		play._mouse = at
		play._hover_farm()
		await _wait(0.25)
	await _wait(0.3)
	await _shot("s06_soybean_packets_planted_by_hovering")
	_log("seeds %s, fields planted %d" % [game.seeds, game.fields.size()])
	# fertilizer
	await play._buy_item(game.farm_item_types[&"fertilizer"] as FarmItemData)
	var before: float = MarketRules.growth(game, GamePlay.field_key(fields[0]))
	for i: int in fields.slice(0, 3):
		var at: Vector2 = cam.unproject_position(farm.piece_nodes[i].global_position)
		Input.warp_mouse(at)
		play._mouse = at
		play._hover_farm()
		await _wait(0.3)
	await _shot("s07_fertilizer_on_growing_crops")
	_log("growth %.2f -> %.2f, fertilizer left %s" % [before, MarketRules.growth(game, GamePlay.field_key(fields[0])), game.farm_items])
	play.empty_hands()
	# selling surplus
	game.add_item(&"daikon", 8)
	game.add_item(&"cabbage", 5)
	play.open_farm_store(5)
	await _wait(0.5)
	await _shot("s08_store_sell_surplus")
	await play._sell_goods(game.items[&"daikon"] as ItemData, 3)
	play.hud.panel.hide_panel()
	# a workshop's queue
	game.add_item(&"rice", 12)
	var kitchen: BuildingSlot = farm.layout.building(&"sweets_kitchen")
	for i: int in 2:
		await play.ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi", "level": kitchen.level})
	await _view(farm, kitchen.position + Vector3(0, 0, 2), 0.35, 0)
	play.open_workshop(farm, kitchen)
	await _wait(0.6)
	await _shot("s09_workshop_queue")
	_log("queue: front %s, waiting %d" % [game.crafting.get("sweets_kitchen", {}).get("recipe", ""), MarketRules.queued(game, "sweets_kitchen").size()])
	UtcClock.set_shared(null)
	get_tree().quit()
