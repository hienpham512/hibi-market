extends SceneTree
## D1183 (run with -- --no-save): the thief's notice in the middle (clickable), its glow, the camera finding it, and a
## guard's click: on his body yes, beside him no.
var frame: int = 0
var pl
var ev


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
	if frame == 200:
		ev = pl.play.get_node(^"ThiefEvent")
		pl.play.game.giant = {}
		print("SEND (away) ", ev.send_now("pickpocket"))
	if frame == 500:
		var hud = pl.play.hud
		print("AWAY TOAST: ", hud._toast.text, " clickable ", hud._toast_click.is_valid(), " at ", pl.play.places.current)
		_shot("thief_toast_away.png")
		hud._toast_click.call()  # (the click: to the market)
	if frame == 1100:
		var hud = pl.play.hud
		print("AT MARKET: ", pl.play.places.current, " thief ", ev.thief != null, " glow ", ev._glow != null and ev._glow.visible, " zoom ", pl.play.places.places.market.camera.target_zoom)
		print("TOAST: ", hud._toast.text, " clickable ", hud._toast_click.is_valid())
		_shot("thief_found.png")
	if frame == 1150:
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		var crew: Dictionary = ev.patrol.get(&"guards")
		for who in crew:
			var c: Node3D = crew[who]
			if c == null or not c.is_visible_in_tree():
				continue
			var mid: Vector3 = c.global_position + Vector3(0, 0.8, 0)
			if cam.is_position_behind(mid):
				continue
			var sp: Vector2 = cam.unproject_position(mid)
			var res := []
			for off in [Vector2.ZERO, Vector2(0, -25), Vector2(25, 0), Vector2(45, 0), Vector2(70, 0), Vector2(0, 60)]:
				var p: Vector2 = sp + off
				var d: float = pl.play.body_column_hit(c, cam.project_ray_origin(p), cam.project_ray_normal(p))
				res.append("%s:%s" % [off, "HIT" if d < INF else "miss"])
			print("GUARD ", who, " body px ", sp.round(), " h ", c.get_meta(&"body_h"), " ", " ".join(res))
		quit()
	return false
