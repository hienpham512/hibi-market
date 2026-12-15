extends SceneTree
## D715/D714: someone holding what they bought or eating, close (docs/screenshots/hands_*.png); a staff tag.
var frame: int = 0
var pl
var shots: int = 0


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
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	if frame == 100:
		pl.switch_to(&"market")
		pl.places[&"market"].set_hour(11.0)
	if frame > 300 and frame % 40 == 0 and shots < 3:
		var m = pl.places[&"market"]
		for c in m.find_children("*", "", true, false):
			if c.get_script() == null or not String(c.get_script().resource_path).ends_with("market_character.gd") or not (c as Node3D).visible:
				continue
			var held = c.find_child("MealBowl", true, false)
			if held != null and not c.has_meta(&"shot"):
				c.set_meta(&"shot", true)
				m.camera.target_position = c.global_position
				m.camera.target_zoom = 0.035
				pl.play.hud.visible = false
				shots += 1
				_later(c.name, shots)
				break
	return frame > 3000 or shots >= 3 and frame > 1000


func _later(n: String, k: int) -> void:
	for i in 50:
		await process_frame
	root.get_texture().get_image().save_png("res://docs/screenshots/hands_%d.png" % k)
	print("SHOT hands ", k, " ", n)
