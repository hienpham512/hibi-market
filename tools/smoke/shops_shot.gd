extends SceneTree
## D540: the market's shops (half open, their signatures on top) from two of the four corners, by day (a COPY of the
## owner's save in user://perf_saves/): docs/screenshots/shops_a.png, shops_b.png (local only).
var frame: int = 0
var pl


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
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 250:
		m.set_hour(11.0)
		m.camera.target_zoom = 0.28
	if frame == 350:
		root.get_texture().get_image().save_png("res://docs/screenshots/shops_a.png")
		m.camera.turn(1)
	if frame == 470:
		root.get_texture().get_image().save_png("res://docs/screenshots/shops_b.png")
	return frame >= 480
