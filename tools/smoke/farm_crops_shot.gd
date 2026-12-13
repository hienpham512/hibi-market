extends SceneTree
## D457: the farm's fields after their plants are merged (a COPY of the owner's save).
var frame: int = 0
var out: String = ""
func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
func _process(_d: float) -> bool:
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
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 120:
		var fb = pl.places[&"farm"]
		fb.set_hour(11.0)
		for n in fb.find_children("Plants3D", "", true, false):
			if (n as Node3D).visible and n.get_child_count() > 0:
				fb.camera.target_position = (n as Node3D).global_position
				break
		fb.camera.target_zoom = 0.12
		for n in pl.find_children("*", "CanvasLayer", true, false):
			if String(n.name).contains("Story"):
				n.visible = false
	if frame == 300:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("farm_crops.jpg"), 0.9)
		return true
	return false
