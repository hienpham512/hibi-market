class_name PlacesCapture
extends Node
## Pictures of the game base (run with -- --places-capture=<dir>): the market with the place switch, the curtain
## half way, the farm (overview, each workshop at every level, the water wheel, the farmhouse, the fields with the
## farm hands, the corners, golden hour, night), then back to the market; then quits.

var places: Places
var folder: String


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	await _wait(1.0)
	var market := places.places[&"market"] as MarketBase
	market.camera.input_enabled = false
	market.set_hour(10.0)
	await _view(market, Vector3(-1.0, 0, 2.6), 0.55, 0)
	await _shot("p01_market")
	places.curtain.covered.connect(func() -> void: pass, CONNECT_ONE_SHOT)
	places.switch_to(&"farm")
	await _wait(0.3)
	await _shot("p02_curtain")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.camera.input_enabled = false
	farm.set_hour(10.0)
	Engine.time_scale = 3.0
	await _wait(6.0)
	Engine.time_scale = 1.0
	await _view(farm, Vector3(-1.0, 0, 1.5), 1.0, 0)
	await _shot("p03_farm_overview")
	await _view(farm, Vector3(-1.5, 0, 1.0), 0.55, 0)
	await _shot("p04_farm")
	await _view(farm, Vector3(-4.0, 0, -5.8), 0.2, 0)
	await _shot("p05_farmhouse")
	await _view(farm, Vector3(4.5, 0, -1.4), 0.16, 0)
	await _shot("p06_water_wheel")
	await _view(farm, Vector3(-5.5, 0, 1.0), 0.22, 0)
	await _shot("p07_fields")
	for lv: int in range(1, 4):
		for slot: BuildingSlot in farm.layout.buildings:
			farm.set_building_level(slot.id, lv)
		await _wait(0.3)
		for slot: BuildingSlot in farm.layout.buildings:
			await _view(farm, slot.position + Vector3(0, 0, 0.6), 0.12, 0)
			await _shot("p08_%s_lv%d" % [slot.id, lv])
	for slot: BuildingSlot in farm.layout.buildings:
		farm.set_building_level(slot.id, [1, 2, 3][farm.layout.buildings.find(slot)])
	for corner: int in 4:
		await _view(farm, Vector3(-1.5, 0, 1.0), 0.6, corner)
		await _shot("p09_farm_corner_%d" % corner)
	for v: Array in [["p13_waterfall", Vector3(4.0, 0, -16.0), 0.3, 0], ["p14_farm_vista_lake", Vector3(0.0, 0, 14.0), 1.0, 2],
			["p15_farm_vista_mountains", Vector3(0.0, 0, -6.0), 1.0, 0], ["p16_farm_vista_side", Vector3(-6.0, 0, 4.0), 1.0, 1]]:
		for hour: float in [10.0, 17.4]:
			farm.set_hour(hour)
			await _view(farm, v[1], v[2], v[3])
			await _shot("%s_%s" % [v[0], "day" if hour < 12.0 else "golden"])
	farm.set_hour(17.2)
	await _view(farm, Vector3(-1.5, 0, 1.0), 0.6, 0)
	await _shot("p10_farm_golden")
	farm.set_hour(21.5)
	await _view(farm, Vector3(-1.5, 0, 1.0), 0.6, 0)
	await _shot("p11_farm_night")
	farm.set_hour(10.0)
	places.switch_to(&"market")
	await places.curtain.finished
	await _wait(0.5)
	await _shot("p12_back_to_market")
	get_tree().quit()


func _view(place: PlaceBase, at: Vector3, zoom: float, corner: int) -> void:
	var cam: MarketCamera = place.camera
	cam.target_position = at
	cam.target_zoom = zoom
	cam.corner = corner
	cam.snap()
	await _wait(0.25)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	for i: int in 3:
		await get_tree().process_frame
	RenderingServer.force_draw(true, 0.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot_name + ".png"))
