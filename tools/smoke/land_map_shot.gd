extends SceneTree
## D455: the land office's map, its plots shown then hidden. A COPY of the owner's save (user://perf_saves/).
var frame: int = 0
var out: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 90:
		pl.switch_to(&"market")
	if frame == 150:
		pl.play.open_land_office(pl.places[&"market"])
	if frame == 260:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("land_map_plots.jpg"), 0.88)
		for b in pl.play._window.find_children("*", "Button", true, false):
			if (b as Button).text == pl.play.tr("Hide the plots"):
				(b as Button).pressed.emit()
	if frame == 300:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("land_map_nature.jpg"), 0.88)
		print("LANDMAP saved")
		return true
	return false
