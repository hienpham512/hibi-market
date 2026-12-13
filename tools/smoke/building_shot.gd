extends SceneTree
## A building up close on a COPY of the owner's save (user://perf_saves/): -- --building=<id> [--hour=11]
## [--place=market] [--wait=330] (a market building: its slot id or its town type, e.g. dango_cafe)
## -> docs/screenshots/building_<id>.png (local only).
var frame: int = 0
var id: String = "bee_hives"
var hour: float = 11.0
var place: StringName = &"farm"
var wait: int = 330


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--building="):
			id = a.trim_prefix("--building=")
		if a.begins_with("--hour="):
			hour = float(a.trim_prefix("--hour="))
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))
		if a.begins_with("--wait="):
			wait = int(a.trim_prefix("--wait="))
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
		pl.switch_to(place)
	if frame > 60:
		for n in pl.find_children("*", "CanvasLayer", true, false):  # (the world only: no story scene)
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 200:
		var f = pl.places[place]
		var node = f.building_nodes.get(StringName(id))
		if node == null:  # (a market building by its town type)
			for slot in f.layout.buildings:
				var t = pl.game.lot_type(slot.id)
				if t != null and String(t.id) == id:
					node = f.building_nodes.get(slot.id)
					break
		if node != null:
			f.camera.target_position = node.position
			f.camera.target_zoom = 0.07
		f.set_hour(hour)
	if frame == wait:
		root.get_texture().get_image().save_png("res://docs/screenshots/building_%s.png" % id)
		return true
	return false
