extends SceneTree
## D428: the duck pen (fence round house and pond, the pond's water), on a COPY of the owner's save.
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
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 200:
		var fb = pl.places[&"farm"]
		for n in fb.find_children("PenFence", "", true, false):
			var m: Node3D = n.get_parent()
			if String(m.scene_file_path).contains("duck") or String(m.name).contains("duck") or String(m.get_parent().name).contains("duck"):
				fb.camera.target_position = m.global_position + m.global_transform.basis * Vector3(0.6, 0, 0.6)
				fb.camera.target_zoom = 0.06
				print("DUCK at ", m.global_position)
		fb.set_hour(11.0)
	if frame > 200 and frame < 360:
		for n in pl.find_children("*", "CanvasLayer", true, false):
			if String(n.name).contains("Story"):
				n.visible = false
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("duck_pen.jpg"), 0.88)
		return true
	return false
