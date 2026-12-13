extends SceneTree
## D416: the owner's noodle shop's Ingredients tab, on a COPY of the owner's save (user://perf_saves/); a picture.
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/food_stall_shot.gd -- --out=<file.jpg> [--store=p293]

var frame: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var store: String = "p293"
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--store="):
			store = a.trim_prefix("--store=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 300:
		pl.switch_to(&"market")
	if frame == 500:
		var m = pl.places[&"market"]
		pl.play.open_store(m, m.layout.building(StringName(store)), 1)
	if frame == 560:
		root.get_viewport().get_texture().get_image().save_jpg(out, 0.88)
		print("FOODSHOT saved ", out)
		return true
	return false
