extends SceneTree
## D430: the Taken orders window, on a COPY of the owner's save (user://perf_saves/).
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
	if frame == 120:
		print("ORDERS taken=", pl.play.game.taken.size())
		pl.play.open_farm_store(0)
	if frame == 170:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("tama_store.jpg"), 0.88)
		return true
	return false
