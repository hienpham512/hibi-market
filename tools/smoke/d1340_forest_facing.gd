extends SceneTree
## D1340 (run windowed, the forest with -- --no-save): on the mountain, a wild animal clicked again and again: the catch meter over it,
## falling when left alone, caught at 100%; it stays inside its fenced area.
var frame: int = 0
var pl
var mt
var spot_i: int = -1
var busy: bool = false
var clicks: int = 0
var dots: Array = []
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1340/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	print("SHOT ", n, " ", root.get_viewport().get_texture().get_image().save_png(OUT + n))


func _click() -> void:
	busy = true
	clicks += 1
	await pl.play._chase(mt, spot_i)
	busy = false
	var key: String = pl.play.gather_key(spot_i, &"forest")
	var cr = load("res://src/features/forest/catch_rules.gd")
	var mc = load("res://src/features/mountain/mountain_clear_rules.gd")
	var mo = pl.play._motion_of(mt.piece_nodes[spot_i])
	var inside: String = "-"
	if mo != null and mo.model != null and is_instance_valid(mo.model):
		var home: Vector3 = mt.to_local(mt.piece_nodes[spot_i].global_position)
		var at: Vector3 = mt.to_local(mo.model.global_position)
		var r: Rect2 = mc.area_rect(mc.area_at(Vector2(home.x, home.z)))
		inside = str(r.has_point(Vector2(at.x, at.z)))
	print("CLICK ", clicks, " meter ", snappedf(cr.meter(pl.play.game, key), 0.1), " inside its area ", inside, " traps ", pl.play.game.farm_items.get("tool_trap", 0))


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and String(s.resource_path).get_file() in ["story_scene.gd", "day_over_card.gd", "need_card.gd", "pack_pick.gd", "level_up_card.gd", "catch_card.gd", "info_card.gd", "guide_card.gd"]:
			n.queue_free()
	if frame == 100:
		pl.play.game.farm_items["tool_trap"] = 40
		pl.play.places.switch_to(&"forest")
	if frame == 400:
		mt = pl.play.places.places[&"forest"]
		var mr = load("res://src/features/economy/market_rules.gd")
		var mc = load("res://src/features/mountain/mountain_clear_rules.gd")
		for i in mt.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.gather_left(pl.play.game, key) > 0 or mr.forest_group(i, "forest") != "animal":
				continue
			var node = mt.piece_nodes[i]
			if node == null or not node.is_visible_in_tree():
				continue
			var p: Vector3 = mt.to_local(node.global_position)
			print("ANIMAL spot ", i, " area ", mc.area_at(Vector2(p.x, p.z)), " find ", mr.forest_find(pl.play.game, key).id if mr.forest_find(pl.play.game, key) else "-")
			if spot_i < 0:
				spot_i = i
		if spot_i >= 0:
			var at: Vector3 = mt.piece_nodes[spot_i].global_position
			mt.camera.target_position = Vector3(at.x, mt.camera.target_position.y, at.z)
			mt.camera.target_zoom = 0.3
	if spot_i < 0:
		return false
	if frame % 10 == 0 and frame > 560:  # (while it runs: its front along the way it goes?)
		var mo2 = pl.play._motion_of(mt.piece_nodes[spot_i])
		if mo2 != null and mo2.model != null and is_instance_valid(mo2.model) and mo2._run_to != Vector3.INF:
			var f2: Vector3 = mo2.model.global_basis.z
			var g2: Vector3 = mo2._run_to - mo2.model.global_position
			if Vector2(g2.x, g2.z).length() > 0.5:
				dots.append(snappedf(Vector2(f2.x, f2.z).normalized().dot(Vector2(g2.x, g2.z).normalized()), 0.01))
	if frame == 2640:
		print("FACING samples ", dots.size(), " lowest ", dots.min() if not dots.is_empty() else "-", " all ", dots)
	if frame == 560 or frame == 600:
		_click()
	if frame == 700:
		_shot("1_two_clicks_meter.png")
		for m in root.find_children("CatchMeter", "", true, false):
			var cam: Camera3D = m.get_viewport().get_camera_3d()
			print("METER ring px ", m._ring.pixel_size, " label px ", m._label.pixel_size, " fixed ", m._ring.fixed_size, " top ", m.top_level, " scale ", m.global_basis.get_scale(), " cam proj ", cam.projection, " size ", cam.size, " fov ", cam.fov, " dist ", cam.global_position.distance_to(m.global_position), " vh ", m.get_viewport().get_visible_rect().size)
	if frame == 640:  # (D1340: mid-run, facing the way it goes?)
		_shot("0_running.png")
		var mo = pl.play._motion_of(mt.piece_nodes[spot_i])
		if mo != null and mo.model != null:
			var fwd: Vector3 = mo.model.global_basis.z
			var go: Vector3 = mo._run_to - mo.model.global_position if mo._run_to != Vector3.INF else Vector3.ZERO
			print("FACING dot ", snappedf(Vector2(fwd.x, fwd.z).normalized().dot(Vector2(go.x, go.z).normalized()), 0.01), " running ", mo._run_to != Vector3.INF)
	if frame == 1100:  # (alone a while: falling)
		_shot("2_left_alone_falling.png")
	if frame > 1450 and frame < 2600 and not busy and frame % 45 == 0 and clicks < 20:
		var key2: String = pl.play.gather_key(spot_i, &"forest")
		if load("res://src/features/economy/market_rules.gd").gather_left(pl.play.game, key2) <= 0:
			_click()
			if clicks == 4:
				pass
	if frame == 1600:
		_shot("3_clicking_again.png")
	if frame == 2650:
		_shot("4_caught.png")
		quit()
	return false
