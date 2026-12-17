extends SceneTree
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
	if frame == 100:
		pl.switch_to(&"farm")
	if frame == 300:
		var farm = pl.places[&"farm"]
		for n in farm.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("pond_life.gd") and n._hole >= 0:
				var model: Node3D = n._model
				var before: Vector4 = n._ground.get_shader_parameter(&"holes")[n._hole]
				var hidden_before: int = (model.get_meta(&"grass_hidden", []) as Array).size()
				model.global_position += Vector3(5, 0, 0)
				farm.moved(model)
				var after: Vector4 = n._ground.get_shader_parameter(&"holes")[n._hole]
				print("POND hole moved by ", Vector2(after.x - before.x, after.y - before.y).snapped(Vector2.ONE * 0.01), " grass hidden before ", hidden_before)
				break
	if frame == 340:
		var farm2 = pl.places[&"farm"]
		for n in farm2.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("pond_life.gd") and n._hole >= 0:
				print("POND grass hidden at new spot ", (n._model.get_meta(&"grass_hidden", []) as Array).size())
				break
		return true
	return false
