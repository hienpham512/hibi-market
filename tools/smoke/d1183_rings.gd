extends SceneTree
## D1183 (run with -- --no-save): a shrine's ring and a guard post's ring as hovering shows them, on the ground.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1183/" + n)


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
	if frame == 500:
		var gev = pl.play.get_node(^"GiantEvent")
		for e in load("res://src/features/events/giant_rules.gd").placed_defences(pl.play.game):
			if e.def.guardian:
				print("SHRINE ", e.uid, " ", e.def.id, " r ", e.radius)
				gev.set_hover(String(e.uid))
				mk.camera.target_position = Vector3(e.at.x, mk.camera.target_position.y, e.at.y)
				mk.camera.target_zoom = 0.3
				break
	if frame == 620:
		_shot("ring_shrine_hover.png")
		pl.play.get_node(^"GiantEvent").set_hover("")
		var patrol = pl.play.get_node(^"ThiefEvent").patrol
		for uid in patrol.post_at:
			patrol.hover_uid = String(uid)
			patrol.show_rings(mk, true)
			var at: Vector3 = patrol.post_at[uid]
			mk.camera.target_position = Vector3(at.x, mk.camera.target_position.y, at.z)
			mk.camera.target_zoom = 0.45
			print("POST ", uid)
			break
	if frame == 740:
		_shot("ring_post_hover.png")
		quit()
	return false
