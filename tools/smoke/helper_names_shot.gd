extends SceneTree
## D423: helpers' names over their heads and the helper window, on a COPY of the owner's save (user://perf_saves/).
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/helper_names_shot.gd -- --keep-speed --out=<folder>

var frame: int = 0
var out: String = ""
var who: String = ""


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
	if frame == 300:
		var fb = pl.places[&"farm"]
		for k in fb.life.helpers:
			who = String(k)
			break
		pl.play.ask(&"rename_staff", {"who": who, "name": "Rice boy"})
	if frame == 320:
		pl.play._refresh_name_plates()
		var fb = pl.places[&"farm"]
		var c = fb.life.helpers[who]
		fb.camera.target_position = c.global_position
		fb.camera.target_zoom = 0.1
		fb.set_hour(11.0)
	if frame > 320 and frame < 480:  # (the camera stays on them: they walk about)
		var fb = pl.places[&"farm"]
		fb.camera.target_position = fb.life.helpers[who].global_position
		for n in pl.find_children("*", "", true, false):
			if n.get_class() == "CanvasLayer" and String(n.name).contains("Story"):
				n.visible = false
	if frame == 480:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("helper_name_plate.jpg"), 0.88)
		pl.play.open_helper_info(who)
	if frame == 540:
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("helper_window.jpg"), 0.88)
		print("NAMESHOT saved, helper ", who)
		return true
	return false
