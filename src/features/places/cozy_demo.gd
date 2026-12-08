class_name CozyDemo
extends Playtest
## The cozy world pass (D106): run with -- --cozy-demo=<dir> --new-game [--only=a,b]. The farm's fields with every
## crop at each stage of growing; the paddies; the market close up with its roofs open and the market running; far
## away with the roofs on. Screenshots; then quits.

const CROPS: Array[String] = ["daikon", "cabbage", "soybeans", "tea_leaves", "azuki", "wheat", "sweet_potato", "sesame",
	"kabocha", "strawberry", "rice"]


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 20000
	game.level = 12
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	for pl: Variant in places.places.values():
		if (pl as PlaceBase).weather != null:
			(pl as PlaceBase).weather.forced = Weather.Kind.CLEAR
			(pl as PlaceBase).weather._check = 0.0
	var farm := places.places[&"farm"] as FarmBase
	# every plot open, each crop at a stage: by columns sprouts, young, ripe
	for b: int in MarketRules.LAND_BLOCKS.size():
		game.farm_land = maxi(game.farm_land, b + 1)
	var fields: Array[int] = []
	var paddies: Array[int] = []
	for i: int in farm.layout.pieces.size():
		var k: int = farm.layout.pieces[i].kind
		if k == PlacePiece.Kind.FIELD:
			fields.append(i)
		elif k == PlacePiece.Kind.PADDY:
			paddies.append(i)
	for n: int in fields.size():
		var crop: String = CROPS[(n / 2) % (CROPS.size() - 1)]
		var item: ItemData = game.items[StringName(crop)]
		var stage: float = [0.15, 0.6, 1.0][n % 3]
		game.fields[GamePlay.field_key(fields[n])] = {"crop": crop, "planted_at": game.now() - int(item.grow_seconds * stage)}
	for n: int in paddies.size():
		var item: ItemData = game.items[&"rice"]
		game.fields[GamePlay.field_key(paddies[n])] = {"crop": "rice", "planted_at": game.now() - int(item.grow_seconds * [0.15, 0.6, 1.0, 1.0][n % 4])}
	game.notify()
	farm.remove_meta(&"land_shown")
	play._refresh_land(farm)
	await _wait(1.5)
	await _view(farm, Vector3(-21, 0, -4), 0.42, 0)
	await _wait(1.5)
	await _shot("c01_farm_fields_all_stages")
	await _fps("the farm, every field planted")
	await _view(farm, Vector3(-17, 0, -2), 0.12, 0)
	await _wait(1.2)
	await _wait(2.0)
	await _shot("c02_crops_close")
	await _view(farm, Vector3(6.5, 0, -4), 0.18, 0)
	await _wait(1.2)
	await _shot("c03_rice_paddies")
	await _view(farm, Vector3(-19, 0, 10), 0.3, 0)
	await _wait(1.5)
	await _shot("c04_farm_workshops_roofs_open")
	await _view(farm, Vector3(-21.5, 0, -3.8), 0.14, 2)
	await _wait(1.2)
	await _shot("c04b_scarecrow_among_the_fields")
	await _view(farm, Vector3(4.0, 0, 0.5), 0.16, 1)
	await _wait(1.2)
	await _shot("c04c_rice_drying_by_the_paddies")
	await _view(farm, Vector3(-3.0, 0, -21.5), 0.2, 0)
	await _wait(1.2)
	await _shot("c04d_shrine_firewood_farmhouse")
	# the market: stalls built, the market open, close up (roofs open) and far (roofs on)
	game.add_item(&"daikon", 30)
	game.add_item(&"cabbage", 20)
	game.add_item(&"mochi", 20)
	game.add_item(&"green_tea", 10)
	places.switch_to(&"market")
	await places.curtain.finished
	var market := places.places[&"market"] as MarketBase
	await _place_near_uid("vegetable_stall", Vector2i(20, 34), 5)
	await _place_near_uid("sweets_stall", Vector2i(20, 31), 6)
	await _place_near_uid("tea_stall", Vector2i(23, 33), 6)
	market.world.sync()
	await _wait(1.0)
	var stalls: Array[BuildingSlot] = []
	for slot: BuildingSlot in market.layout.buildings:
		if slot.in_menu:
			stalls.append(slot)
	for s: BuildingSlot in stalls:
		await play._restock_all(s)
	await play.open_market()
	await _wait(18.0)
	var mid: Vector3 = Vector3.ZERO
	for s: BuildingSlot in stalls:
		mid += s.position / stalls.size()
	await _view(market, mid, 0.25, 0)
	await _wait(1.5)
	await _shot("c05_market_close_roofs_open")
	await _fps("the market open, close up")
	await _view(market, mid + Vector3(-6, 0, -8), 0.3, 1)
	await _wait(1.5)
	await _shot("c06_market_close_other_corner")
	await _view(market, mid, 0.75, 0)
	await _wait(1.5)
	await _shot("c07_market_far_roofs_on")
	clock.advance(16 * 60)  # (night: the lantern strings lit)
	await _wait(6.0)
	await _view(market, mid, 0.4, 0)
	await _wait(2.0)
	await _shot("c08_market_night_lantern_strings")
	await _fps("the market at night, lantern strings and fireflies")
	UtcClock.set_shared(null)
	get_tree().quit()


## Frames a second over three seconds (the Mac's own speed; a release build is faster than this editor binary).
func _fps(where: String) -> void:
	var frames: int = Engine.get_frames_drawn()
	var t0: int = Time.get_ticks_msec()
	await _wait(3.0)
	var fps: float = float(Engine.get_frames_drawn() - frames) / (float(Time.get_ticks_msec() - t0) / 1000.0)
	_log("FPS %s: %.0f (%d draw calls)" % [where, fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
