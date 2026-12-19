extends SceneTree
## D1208 (run with -- --no-save): umbrellas in the hand, sized to clear each holder's head: measured and shot close.
var frame: int = 0
var pl
var held: Array = []
var at: int = 0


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
	if frame == 700:
		pl.play.close_all_modals()
		for c in mk.visitors.walking.keys():
			if is_instance_valid(c) and held.size() < 4 and c.find_children("Held", "", true, false).is_empty():
				var pr = mk.visitors.walking[c].profile
				var u = mk.visitors._held_umbrella(pr.character.height_m)
				c.add_child(u)
				mk.visitors._umbrella_in_hand(c, u, pr.character.height_m)
				held.append([c, u, pr.character.height_m, String(pr.id)])
	if frame >= 860 and frame % 60 == 0 and at < held.size():
		var e: Array = held[at]
		var c = e[0]
		var u = e[1]
		if is_instance_valid(c) and is_instance_valid(u):
			mk.camera.target_position = Vector3(c.global_position.x, mk.camera.target_position.y, c.global_position.z)
			mk.camera.target_zoom = float(OS.get_environment("ZOOM"))
			mk.camera.snap()
			set_meta(&"shot", frame + 3)
	if has_meta(&"shot") and frame == int(get_meta(&"shot")):
		var e2: Array = held[at]
		var c2 = e2[0]
		var u2 = e2[1]
		var bottom: float = INF
		for n in u2.find_children("Canopy*", "MeshInstance3D", true, false):
			bottom = minf(bottom, (n.global_transform * n.get_aabb()).position.y)
		var hp = u2.get_parent()
		print("UMB %s hand=%.2f canopy_bottom=%.2f tall=%.2f model=%.2f scale=%.2f ws=%s" % [e2[3], hp.global_position.y if hp else -1.0, bottom, e2[2], c2.model.scale.y, c2.global_basis.get_scale().y, hp.get(&"world_size") if hp else "-"])
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/umb_far_%d.png" % at)
		remove_meta(&"shot")
		at += 1
	if frame == 1300:
		quit()
	return false
