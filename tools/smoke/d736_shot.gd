extends SceneTree
var frame: int = 0
var pl
var done: bool = false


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
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd") or String(n.get_script().resource_path).ends_with("catalog_window.gd")):
				n.queue_free()
	var m = pl.places.get(&"market")
	if frame == 100:
		pl.switch_to(&"market")
		m.set_hour(12.0)
	if frame > 300 and not done and frame % 20 == 0:
		for key in m.visitors._seats.keys():
			var c = m.visitors._seats[key]
			if (String(key).begins_with("own:") or String(key).begins_with("seat:")) and is_instance_valid(c) and c.action == &"sit":
				m.camera.target_position = c.global_position
				m.camera.target_zoom = 0.04
				pl.play.hud.visible = false
				done = true
				print("SITTING ", key, " ", c.name)
				_snap()
				break
	return frame > 3000


func _snap() -> void:
	for i in 60:
		await process_frame
	root.get_texture().get_image().save_png("res://docs/screenshots/d736_sitting.png")
	quit()
