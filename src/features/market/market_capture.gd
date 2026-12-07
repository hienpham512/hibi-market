class_name MarketCapture
extends Node
## Pictures of the market base for the checkpoint (run with -- --market-capture=<dir>): the whole street by day,
## each store close up, every level side by side, the gate, the four corners, golden hour and night; then quits.

var market: MarketBase
var folder: String


func run(on: MarketBase, to_folder: String) -> void:
	market = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var cam: MarketCamera = market.camera
	cam.input_enabled = false
	market.menu.layer.visible = false
	market.set_hour(10.0)
	Engine.time_scale = 4.0  # (visitors walk in quickly)
	for i: int in 5:
		var p: CustomerProfile = market.visitors.pick_profile(false)
		if p != null:
			market.visitors.spawn(p)
	await _wait(9.0)
	Engine.time_scale = 1.0
	await _view(Vector3(-1.0, 0, 2.0), 1.0, 0)
	await _shot("01_street_day")
	await _view(Vector3(-1.0, 0, 2.6), 0.55, 0)
	await _shot("02_stores_day")
	for slot: BuildingSlot in market.layout.buildings:
		await _view(slot.position + Vector3(0, 0, 1.2), 0.12, 0)
		await _shot("03_close_%s_lv%d" % [slot.id, slot.level])
	await _view(Vector3(-12.5, 0, 3.6), 0.18, 0)
	await _shot("04_gate")
	for lv: int in range(1, 5):
		for slot: BuildingSlot in market.layout.buildings:
			market.set_store_level(slot.id, lv)
		await _wait(0.3)
		await _view(Vector3(0.0, 0, 1.6), 0.5, 0)
		await _shot("05_all_lv%d" % lv)
		for slot: BuildingSlot in market.layout.buildings:
			await _view(slot.position + Vector3(0, 0, 0.8), 0.1, 0)
			await _shot("06_%s_lv%d" % [slot.id, lv])
	market.set_store_level(&"vegetable", 2)
	market.set_store_level(&"sweets", 3)
	market.set_store_level(&"tea", 4)
	for corner: int in 4:
		await _view(Vector3(0.0, 0, 1.4), 0.45, corner)
		await _shot("07_corner_%d" % corner)
	market.set_hour(17.2)
	await _view(Vector3(-1.0, 0, 2.6), 0.55, 0)
	await _shot("08_golden")
	market.set_hour(21.5)
	Engine.time_scale = 4.0
	for i: int in 4:
		var p: CustomerProfile = market.visitors.pick_profile(true)
		if p != null:
			market.visitors.spawn(p)
	await _wait(8.0)
	Engine.time_scale = 1.0
	await _view(Vector3(-1.0, 0, 2.6), 0.55, 0)
	await _shot("09_night")
	await _view(Vector3(0.0, 0, 1.5), 0.15, 0)
	await _shot("10_night_close")
	for v: Array in [["12_town_lake", Vector3(0, 0, -22), 0.5, 0], ["13_town_whole", Vector3(0, 0, -26), 1.0, 0],
			["14_temple", Vector3(16, 0, -80), 0.4, 0], ["15_shrine", Vector3(54, 0, -27), 0.35, 3],
			["16_port", Vector3(58, 0, 30), 0.55, 2], ["17_canal_north", Vector3(-8, 0, -52), 0.35, 2]]:
		for hour: float in [10.0, 17.4, 21.5]:
			market.set_hour(hour)
			await _view(v[1], v[2], v[3])
			await _shot("%s_%s" % [v[0], "day" if hour < 12.0 else "golden" if hour < 20.0 else "night"])
	market.set_hour(10.0)
	for v: Array in [["18_lake_stalls", Vector3(-12, 0, -14), 0.22, 0], ["19_canal_stalls", Vector3(-28, 0, -16), 0.22, 1],
			["20_town_hall", Vector3(0, 0, -42), 0.3, 0], ["21_temple_close", Vector3(16, 0, -80), 0.3, 0]]:
		for hour: float in [10.0, 21.5]:
			market.set_hour(hour)
			await _view(v[1], v[2], v[3])
			await _shot("%s_%s" % [v[0], "day" if hour < 12.0 else "night"])
	market.set_hour(10.0)
	var others: Array[BuildingSlot] = market.layout.buildings.filter(func(b: BuildingSlot) -> bool: return not b.in_menu)
	for lv: int in [1, 3]:
		for slot: BuildingSlot in others:
			market.set_building_level(slot.id, lv)
		await _wait(3.0)
		await _view(Vector3(0, 0, -24), 0.55, 0)
		await _shot("22_all_stalls_lv%d" % lv)
	for slot: BuildingSlot in others.slice(0, 6):
		market.set_building_level(slot.id, 1)
	await _wait(3.0)
	await _view(others[0].position + Vector3(0, 0, 0), 0.2, 0)
	for slot: BuildingSlot in others.slice(0, 6):
		market.set_building_level(slot.id, 3)
	await _wait(0.7)
	await _shot("23_upgrade_moment")
	market.menu.layer.visible = true
	market.set_hour(10.0)
	await _view(Vector3(-1.0, 0, 2.6), 0.55, 0)
	await _shot("11_menu")
	get_tree().quit()


func _view(at: Vector3, zoom: float, corner: int) -> void:
	var cam: MarketCamera = market.camera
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
