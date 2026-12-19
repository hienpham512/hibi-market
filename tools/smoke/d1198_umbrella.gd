extends SceneTree
## D1198 (run with -- --no-save): customers holding umbrellas, close up: the canopy over the head.
var frame: int = 0
var pl
var shots: int = 0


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
	if frame == 850:
		var k: int = 0
		for c in mk.visitors.walking.keys():
			if is_instance_valid(c) and k < 4:
				var pr = mk.visitors.walking[c].profile
				var u = mk.visitors._held_umbrella(pr.character.height_m)
				c.add_child(u)
				mk.visitors._umbrella_in_hand(c, u, pr.character.height_m)
				k += 1
	if frame >= 900 and frame % 90 == 0 and shots < 4:
		var list: Array = []
		for c in mk.visitors.walking.keys():
			if is_instance_valid(c) and c.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.lod_bias >= 99.0):
				list.append(c)
		if list.size() > shots:
			var c = list[shots]
			mk.camera.target_position = Vector3(c.global_position.x, mk.camera.target_position.y, c.global_position.z)
			mk.camera.target_zoom = 0.0
			mk.camera.snap()
			set_meta(&"next", frame + 40)
	if has_meta(&"next") and frame == int(get_meta(&"next")):
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/umbrella_%d.png" % shots)
		shots += 1
		remove_meta(&"next")
	if frame == 2000 or shots >= 4:
		print("SHOTS ", shots)
		quit()
	return false
