extends SceneTree
## D1178 (run with -- --no-save): a forest cave and a mountain cave with the animals by them (SHOT_DIR).
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _look(place: StringName, x: float, z: float) -> void:
	var p = pl.places[place]
	var cam = p.camera
	var at: Vector3 = p.to_global(Vector3(x, 0, z))
	cam.target_position = Vector3(at.x, cam.target_position.y, at.z)
	cam.target_zoom = 0.3


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "hint_pointer.gd"]:
			n.queue_free()
	if pl.play._window != null and is_instance_valid(pl.play._window):
		pl.play._window.queue_free()
		pl.play._window = null
	if frame == 100:
		pl.switch_to(&"forest")
	if frame == 260:
		_look(&"forest", -42.0, -16.0)
	if frame == 420:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join("d1178_forest_cave.png"))
		pl.switch_to(&"mountain")
	if frame == 580:
		_look(&"mountain", 10.0, 22.0)
	if frame == 740:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join("d1178_mountain_cave.png"))
		quit()
	return false
