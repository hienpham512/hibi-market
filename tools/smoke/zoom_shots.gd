extends SceneTree
## D456: the market at its default zoom and fully out, to check nothing visible is lost to the distance culling.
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
		pl.switch_to(&"market")
		pl.places[&"market"].set_hour(11.0)
		for n in pl.find_children("*", "CanvasLayer", true, false):
			if String(n.name).contains("Story"):
				n.visible = false
	if frame == 200:
		pl.places[&"market"].camera.target_zoom = 1.0
	if frame == 330:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("zoom_out.jpg"), 0.9)
		pl.places[&"market"].camera.target_zoom = 0.35
	if frame == 460:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("zoom_mid.jpg"), 0.9)
		return true
	return false
