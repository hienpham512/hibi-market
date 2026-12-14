extends SceneTree
## D568: a farm building at levels 1, 2 and 3 (its new looks), seen in the game (a COPY of the owner's save in
## user://perf_saves/): docs/screenshots/farm_lv1.png … farm_lv3.png (local only).
var frame: int = 0
var pl
var id: StringName = &"cow_barn"


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 60:
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	for lv in 3:
		var base: int = 200 + lv * 150
		if frame == base:
			f.set_building_level(id, lv + 1)
			f.set_hour(11.0)
			var n: Node3D = f.building_nodes.get(id)
			if n != null:
				f.camera.target_position = n.global_position
			f.camera.target_zoom = 0.22
			print("FARMLV level ", lv + 1, " node ", n != null)
		if frame == base + 120:
			root.get_texture().get_image().save_png("res://docs/screenshots/farm_lv%d.png" % (lv + 1))
	return frame >= 200 + 3 * 150
