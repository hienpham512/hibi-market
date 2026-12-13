extends SceneTree
## A farm building up close on a COPY of the owner's save (user://perf_saves/): -- --building=<id> [--hour=11]
## -> docs/screenshots/building_<id>.png (local only).
var frame: int = 0
var id: String = "bee_hives"
var hour: float = 11.0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--building="):
			id = a.trim_prefix("--building=")
		if a.begins_with("--hour="):
			hour = float(a.trim_prefix("--hour="))
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"farm")
	if frame > 60:
		for n in pl.find_children("*", "CanvasLayer", true, false):  # (the world only: no story scene)
			if n.get_script() != null and String(n.get_script().resource_path).contains("story"):
				n.visible = false
	if frame == 200:
		var f = pl.places[&"farm"]
		var node = f.building_nodes.get(StringName(id))
		if node != null:
			f.camera.target_position = node.position
			f.camera.target_zoom = 0.07
		f.set_hour(hour)
	if frame == 330:
		root.get_texture().get_image().save_png("res://docs/screenshots/building_%s.png" % id)
		return true
	return false
