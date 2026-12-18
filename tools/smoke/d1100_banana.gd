extends SceneTree
## D1100: the redrawn banana plant on the owner's farm (or one put down to see), close up, by day.
var frame: int = 0
var pl
var target: Node3D


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 240:
		var farm = pl.places[&"farm"]
		for n in farm.find_children("*", "Node3D", true, false):
			if n.scene_file_path.ends_with("plant_banana_a.glb"):
				target = n
				break
		if target == null:  # (none planted: one put down by the farm's centre, to see)
			target = (load("res://assets/models/world/plant_banana_a.glb") as PackedScene).instantiate()
			farm.add_child(target)
			target.global_position = farm.camera.target_position
			target.global_position.y = farm.terrain.height(target.global_position.x, target.global_position.z) if farm.terrain != null else 0.0
		print("BANANA at ", target.global_position, " planted=", target.get_parent() != farm)
		farm.camera.target_position = target.global_position + Vector3(0, 1.2, 0)
		farm.camera.target_zoom = 0.0
		if farm.has_method("set_hour"):
			farm.set_hour(11.0)
		for c in root.find_children("*", "CanvasLayer", true, false):
			c.visible = false
	if frame == 420:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1100_banana_game.png")
		return true
	return false
