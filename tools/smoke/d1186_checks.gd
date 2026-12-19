extends SceneTree
## D1186 (run with -- --no-save): the chat framed by the model (Chochin), a shrine's ring on hover, the thief's notice
## gone once it got away.
var frame: int = 0
var pl
var ev
var shrine_px: Vector2 = Vector2(-1, -1)


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1186/" + n)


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
	if frame == 200:
		ev = pl.play.get_node(^"ThiefEvent")
		if pl.play.places.current != &"market":
			pl.play.places.switch_to(&"market")
	var mk = pl.play.places.places.get(&"market")
	if frame == 400:
		pl.play.open_chat("y16_chochin")
	if frame == 480:
		_shot("chat_chochin.png")
		pl.play._chat.close()
		for e in load("res://src/features/events/giant_rules.gd").placed_defences(pl.play.game):
			if e.def.guardian and String(e.def.id) != "temple":
				mk.camera.target_position = Vector3(e.at.x, mk.camera.target_position.y, e.at.y)
				mk.camera.target_zoom = 0.35
				print("SHRINE ", e.uid, " ", e.def.id)
				break
	if frame == 560:
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		shrine_px = cam.unproject_position(Vector3(mk.camera.target_position.x, 1.0, mk.camera.target_position.z))
		pl.play._mouse = shrine_px
	if frame > 560 and frame < 640:
		pl.play._mouse = shrine_px
	if frame == 640:
		print("HOVER uid ", pl.play.get_node(^"GiantEvent").hover_uid)
		_shot("shrine_hover_ring.png")
		pl.play._mouse = Vector2(5, 5)
	if frame > 700 and frame % 60 == 0 and ev != null and frame < 700 + 60 * 70:
		var t: Dictionary = pl.play.game.thief
		if not t.is_empty() or pl.play.hud._toast_pill.visible:
			print("T%d phase=%d rec=%s toast_vis=%s toast_t=%.1f '%s'" % [frame / 60, ev.phase, not t.is_empty(), pl.play.hud._toast_pill.visible, pl.play.hud._toast_t, pl.play.hud._toast.text.left(30)])
	if frame == 700 + 60 * 70:
		quit()
	return false
