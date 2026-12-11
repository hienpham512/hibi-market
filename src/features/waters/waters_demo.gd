class_name WatersDemo
extends Playtest
## Phase 7's showcase (run with -- --waters-demo=<dir> --new-game): the store's Waters tab, the river opened and
## fished, the lake and the cove's spots, the fishmonger selling fish at the market, a merchant ship crate.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 9000
	game.level = 12
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	play.open_farm_buildings(2)  # (polish-02 #26)
	await _wait(0.6)
	await _shot("v01_store_waters_tab")
	await play._open_water("river")
	var spots: Array[int] = []
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FISHING:
			spots.append(i)
	await _view(farm, farm.piece_nodes[spots[0]].position + Vector3(-2, 0, 1), 0.3, 0)
	await _wait(0.8)
	await _shot("v02_river_spot_bites")
	await play._fishing(farm, spots[0])
	await _wait(0.5)
	await _shot("v03_ayu_caught")
	await play._open_water("lake")
	await play._open_water("sea")
	await _view(farm, Vector3(2, 0, 40), 0.45, 0)
	await _wait(0.8)
	await _shot("v04_lake_and_cove_spots")
	for i: int in spots:
		await play._fishing(farm, i)
	_log("catch: %s, waters %s" % [game.storehouse, game.waters_open])
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.0)
	await _place_near_uid("fishmonger", Vector2i(18, 30), 7)
	market.world.sync()
	await _wait(0.6)
	for slot: BuildingSlot in market.layout.buildings:
		var t: TownBuildingData = slot.get_meta(&"type") as TownBuildingData if slot.has_meta(&"type") else null
		if t != null and t.id == &"fishmonger":
			await play.ask(&"stock", {"store": String(slot.id), "item": "ayu", "count": 9, "level": slot.level})
			await _view(market, slot.position + Vector3(0, 0, 3), 0.3, 0)
	await _wait(0.8)
	await _shot("v05_fishmonger_with_its_sign")
	game.orders.clear()
	game.next_order_at = 0
	for i: int in 6:
		play._refill_orders()
		game.next_order_at = 0
	play.open_orders()
	await _wait(0.6)
	await _shot("v06_merchant_ship_crates")
	_log("orders: %s" % [game.orders.map(func(o: Variant) -> String: return ("ship " if bool((o as Dictionary).get("ship", false)) else "boat ") + str((o as Dictionary).items))])
	UtcClock.set_shared(null)
	get_tree().quit()
