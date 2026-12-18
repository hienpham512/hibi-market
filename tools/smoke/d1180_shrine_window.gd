extends SceneTree
## D1180 (run with -- --no-save): one shrine's window: its own donations (and the others named), its own protection.
var frame: int = 0
var pl
var uid: String = ""


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join(name))


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200:
		if pl.play._window != null and is_instance_valid(pl.play._window):
			pl.play._window.queue_free()
		var g = pl.play.game
		for k in g.donations:
			if load("res://src/features/temple/temple_rules.gd").has_in(g, String(k)) and String(k) != "":
				uid = String(k)
				break
		print("SHRINE ", uid, " boxes with something: ", g.donations.keys().filter(func(k): return load("res://src/features/temple/temple_rules.gd").has_in(g, String(k))))
		pl.play.open_temple("", true, uid)
	if frame == 260:
		_shot("d1180_donations.png")
		pl.play._window.show_tab(2)
	if frame == 300:
		_shot("d1180_protection.png")
		quit()
	return false
