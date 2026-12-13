extends SceneTree
## D533: customers holding the detailed wagasa in different colours (a COPY of the owner's save in user://perf_saves/):
## docs/screenshots/umbrellas.png (local only).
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
	if frame == 300:
		m.set_hour(11.0)
		var n: int = 0
		var at: Vector3 = Vector3.ZERO
		for who in m.present_ids:
			var c = m.present_ids[who]
			if c == null or not is_instance_valid(c) or not c.visible:
				continue
			c.add_child(m.visitors._held_umbrella(1.0))
			if n == 0:
				at = c.global_position
			n += 1
			if n >= 4:
				break
		print("UMB given ", n)
		m.camera.target_position = at
		m.camera.target_zoom = 0.07
	if frame == 400:
		root.get_texture().get_image().save_png("res://docs/screenshots/umbrellas.png")
	return frame >= 410
