extends SceneTree
## D463: a picture of the HUD on a COPY of the owner's save (user://perf_saves/) after Continue:
## docs/screenshots/hud_<width>x<height>.png (local only). -- --menu also opens the Menu; -- --chips shows five of
## today's extras (the day card wrapping); -- --staff opens the Staff window.
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if OS.get_cmdline_user_args().has("--rest"):  # (D485: a resting farm helper, the camera on them)
		if frame == 60:
			pl.switch_to(&"farm")
		if frame == 150:
			for who in pl.game.staff:
				if pl.places[&"farm"].life.helpers.has(who):
					pl.game.staff[who]["rest_until"] = pl.game.now() + 25
		if frame == 170:
			var f = pl.places[&"farm"]
			for who in f.life.helpers:
				f.camera.target_position = f.life.helpers[who].position
				f.camera.target_zoom = 0.12
				break
	if OS.get_cmdline_user_args().has("--wish"):  # (D492: a customer's wish bubble)
		if frame == 60:
			pl.switch_to(&"market")
		if frame == 240:
			var m = pl.places[&"market"]
			if pl.game.requests.is_empty():  # (a wish to show: the first resident in town asks for a crop)
				for who in m.present_ids:
					pl.game.requests[String(who)] = {"item": "daikon", "count": 3, "coins": 120}
					break
			for who in pl.game.requests:
				var c = m.present_ids.get(StringName(who))
				if c != null:
					m.camera.target_position = c.position
					pl.play.open_request(m, String(who))
					break
	if frame == 200 and OS.get_cmdline_user_args().has("--storehouse"):
		pl.play.open_storehouse()
	if frame == 215 and OS.get_cmdline_user_args().has("--storehouse") and is_instance_valid(pl.play._window):
		pl.play._window.show_tab(4)
	if frame == 200 and OS.get_cmdline_user_args().has("--staff"):
		pl.play.open_staff()
	if frame == 200 and OS.get_cmdline_user_args().has("--kit"):  # (D506: the toolkit opened)
		pl.play.hud.toggle_kit()
	if frame == 200 and OS.get_cmdline_user_args().has("--menu"):
		pl.hud._burger.pressed.emit()
	if frame == 235 and OS.get_cmdline_user_args().has("--chips"):
		pl.play.process_mode = Node.PROCESS_MODE_DISABLED  # (the game's own extras no longer replace the test's)
	if frame >= 240 and OS.get_cmdline_user_args().has("--chips"):
		pl.hud.set_today([["rice", "Special ×2"], ["lantern", "Fair 30/30"], ["kitsunebi", "Blessed"], ["person", "Rush hour"], ["coin", "Market day"]])
	if frame > 120:  # (the story's scenes closed: the picture is of the interface)
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == (300 if OS.get_cmdline_user_args().has("--wish") else 260):
		var s: Vector2i = DisplayServer.window_get_size()
		var suffix: String = ("_menu" if OS.get_cmdline_user_args().has("--menu") else "") + ("_chips" if OS.get_cmdline_user_args().has("--chips") else "") + ("_staff" if OS.get_cmdline_user_args().has("--staff") else "") + ("_storehouse" if OS.get_cmdline_user_args().has("--storehouse") else "") + ("_rest" if OS.get_cmdline_user_args().has("--rest") else "") + ("_wish" if OS.get_cmdline_user_args().has("--wish") else "") + ("_kit" if OS.get_cmdline_user_args().has("--kit") else "")
		root.get_texture().get_image().save_png("res://docs/screenshots/hud_%dx%d%s.png" % [s.x, s.y, suffix])
		return true
	return false
