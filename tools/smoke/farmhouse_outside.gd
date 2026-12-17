extends SceneTree
var frame: int = 0
var pl
func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 50:
		pl.play._overlay_busy = false
		pl.switch_to(&"farm")
	if frame == 260:
		var farm = pl.places[&"farm"]
		print("KEYS ", farm.building_nodes.keys())
		var house: Node3D = null
		for i in farm.layout.pieces.size():
			var pc = farm.layout.pieces[i]
			if pc.model != null and pc.model.resource_path.ends_with("farm_farmhouse.glb"):
				house = farm.piece_nodes[i]
				print("HOUSE at ", house.global_position)
		if house != null:
			farm.camera.target_position = house.global_position
			farm.camera.target_zoom = 0.35
			farm.camera.snap()
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/farmhouse_outside.png")
		pl.play.build.start()
	if frame == 340:
		root.get_texture().get_image().save_png("res://docs/screenshots/farmhouse_outside_build.png")
		return true
	return false
