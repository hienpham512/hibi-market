extends SceneTree
## D1195 (run with -- --no-save): umbrellas zoomed out keep their shape.
var frame: int = 0
var pl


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
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var mk = pl.play.places.places.get(&"market")
	if frame == 1200:
		var held: int = 0
		for c in mk.visitors.walking.keys():
			if is_instance_valid(c) and c.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.lod_bias >= 99.0):
				held += 1
				if held == 1:
					mk.camera.target_position = Vector3(c.global_position.x, mk.camera.target_position.y, c.global_position.z)
		print("UMBRELLAS ", held)
		mk.camera.target_zoom = 1.0
	if frame == 1320:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/umbrella_far.png")
		quit()
	return false
