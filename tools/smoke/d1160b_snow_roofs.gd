extends SceneTree
## D1160: real snow on the roofs (the Developer weather: heavy snow), then melting after it stops. Nothing saved.
var frame: int = 0
var pl
var t0: int = 0
var step: int = 0
var W


func _initialize() -> void:
	W = load("res://src/world/weather/weather.gd")
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.places.switch_to(&"market")
	if frame == 160:
		var m = play.places.places[&"market"]
		var GR = load("res://src/features/events/giant_rules.gd")
		var at := Vector2.ZERO
		for p in play.game.market_pieces:
			if String(p.id) in ["town_hall", "land_office", "bansho", "inn", "school"]:
				at = GR.piece_world(p)
				break
		m.camera.target_position = Vector3(at.x - 5.0, m.camera.target_position.y, at.y)
		m.camera.target_zoom = 0.3
		W.set_dev(self, 3, true)
		t0 = Time.get_ticks_msec()
		step = 1
	if step >= 1:  # (the cover there at once: the weather's own value)
		for w in root.find_children("*", "Node3D", true, false):
			if w.get_script() == W:
				w.set(&"cover_snow", 0.52 if step == 1 else 0.2)
	if step >= 1 and Time.get_ticks_msec() - t0 > 2500:
		play.close_window()  # (the weather's tips card)
	if step == 1 and Time.get_ticks_msec() - t0 > 4000:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_roofs_full.png")
		print("FULL cover ", RenderingServer.global_shader_parameter_get(&"snow_cover"))
		W.set_dev(self, 0, false)
		t0 = Time.get_ticks_msec()
		step = 2
	if step == 2 and Time.get_ticks_msec() - t0 > 4000:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1160_roofs_melting.png")
		print("MELTING cover ", RenderingServer.global_shader_parameter_get(&"snow_cover"))
		return true
	return false
